"""SQL 탐색 파일(개인 4개 + 통합본)을 같은 이름의 Markdown 파일로 바꾼다.

SQL 파일의 주석 구조를 그대로 읽어서
  -- ====  사이의 'N. 제목'      -> ## 제목
  -- N.M 제목 ----              -> ### 제목
  -- N-M. 제목                  -> #### 제목 (쿼리 하나)
  -- [결과] / [해석]            -> 인용 블록
  -- [관찰 및 해석] 같은 묶음    -> 굵은 소제목 + 목록/표
  주석이 아닌 줄                -> ```sql 코드 블록
으로 옮긴다. 쿼리 내용과 결과 메모는 한 글자도 바꾸지 않는다.

실행: python scripts/09_sql_to_md.py
"""
import glob
import os
import re

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SQL_DIR = os.path.join(BASE, "sql", "eda_sql")

RE_SUB = re.compile(r"^ (\d+\.\d+) (.+?)\s*-*\s*$")          # 1.2 키 후보와 중복 행 ----
RE_QUERY = re.compile(r"^ (\d+-\d+[a-z]?)\. (.+)$")           # 1-6. (region_id, year) ...
RE_OWNER = re.compile(r"^ (담당|정리): (.+)$")                 # 통합본 장마다 붙은 담당자 줄
RE_NOTE = re.compile(r"^ \[(결과|해석)\]\s?(.*)$")
RE_BRACKET = re.compile(r"^ \[(.+?)\]\s*(.*)$")
RE_NUM = re.compile(r"^\s+(\d+)[).] (.+)$")                   #  1) sql/... 또는 12장의 1. region_year ...


def esc(t):
    """코드 블록 밖 글자에서 마크다운 기호로 읽힐 수 있는 것만 막는다.
    2000~2008년 ... 2000~2003년 처럼 물결표가 두 번 나오면 GitHub·노션에서 취소선이 된다."""
    return t.replace("~", r"\~")


def parse_header(lines):
    """맨 위 ##### 블록에서 담당자와 항목을 읽는다."""
    title = lines[0][2:].strip()
    who = title.split("담당:")[-1].strip() if "담당:" in title else None
    meta, last = [], None
    for ln in lines[1:]:
        c = ln[2:]
        m = re.match(r"^ (\S[^:]*?)\s*: (.+)$", c)
        if m:
            last = [m.group(1).strip(), m.group(2).strip()]
            meta.append(last)
        elif last and c.strip():
            last[1] += "<br>" + c.strip()
    return title, who, meta


class Writer:
    def __init__(self):
        self.out = []
        self.code = []
        self.para = []
        self.note = []      # (label or None, text)
        self.items = []     # 목록
        self.ordered = False
        self.table = []
        self.sub_indent = 0

    # ---- 버퍼 비우기 ----
    def flush_code(self):
        while self.code and not self.code[-1].strip():
            self.code.pop()
        if self.code:
            self.out += ["```sql", *self.code, "```", ""]
        self.code = []

    def flush_text(self):
        if self.para:
            self.out += [esc(" ".join(self.para)), ""]
            self.para = []
        if self.note:
            lines = []
            for label, text in self.note:
                lines.append(f"**{label}** {esc(text)}".rstrip() if label else esc(text))
            self.out += ["> " + "  \n> ".join(lines), ""]
            self.note = []
        if self.items:
            for n, it in enumerate(self.items, 1):
                mark = f"{n}." if self.ordered else "-"
                text, prev_kind = f"{mark} {esc(it[0][1])}", "cont"
                for kind, t in it[1:]:
                    t = esc(t)
                    if kind == "sub":                      # 하위 글머리
                        text += f"\n   - {t}"
                    elif kind == "subcont":                # 하위 글머리가 다음 줄로 이어짐
                        text += f"  \n     {t}"
                    elif prev_kind in ("sub", "subcont"):  # 하위 목록 뒤 상위 항목으로 돌아온 줄
                        text += f"\n\n   {t}"
                    else:
                        text += f"  \n   {t}"
                    prev_kind = kind
                self.out.append(text)
            self.out.append("")
            self.items, self.ordered = [], False
        if self.table:
            self.out += [esc(r) for r in self.table] + [""]
            self.table = []

    def flush(self):
        self.flush_code()
        self.flush_text()

    def heading(self, level, text):
        self.flush()
        self.out += ["#" * level + " " + esc(text), ""]


def convert(path):
    lines = open(path, encoding="utf-8").read().rstrip("\n").split("\n")
    # 헤더 블록: 첫 줄 '-- ####' 부터 다음 '-- ####' 까지
    end = next(i for i in range(1, len(lines)) if lines[i].startswith("-- ####"))
    title, who, meta = parse_header(lines[1:end])

    w = Writer()
    prev = ""
    armed = closing = False      # ==== 두 줄 사이에 있는 장 제목을 잡기 위한 상태
    for ln in lines[end + 1:]:
        if ln.startswith("-- ===="):
            w.flush()
            if closing:
                closing = False
            else:
                armed = True
            prev = ln
            continue

        if not ln.startswith("--"):                         # SQL 또는 빈 줄
            if ln.strip():
                w.flush_text()
                w.code.append(ln)
            else:
                if w.code:
                    w.code.append("")
                else:
                    w.flush_text()
            prev = ln
            continue

        c = ln[2:]
        s = c.strip()
        w.flush_code()

        if armed:                                            # 장 제목
            w.heading(2, s)
            armed, closing = False, True
        elif not s:
            w.flush_text()
        elif s.startswith("[실행 전 꼭 확인]"):
            w.heading(2, "실행 전 꼭 확인")
            rest = s[len("[실행 전 꼭 확인]"):].strip()
            if rest:
                w.para.append(rest)
                w.flush_text()
        elif RE_QUERY.match(c):
            m = RE_QUERY.match(c)
            w.heading(4, f"{m.group(1)}. {m.group(2)}")
        elif RE_SUB.match(c) and not RE_QUERY.match(c):
            m = RE_SUB.match(c)
            w.heading(3, f"{m.group(1)} {m.group(2)}")
        elif RE_OWNER.match(c):
            w.flush_text()
            m = RE_OWNER.match(c)
            w.out += [f"**{m.group(1)}:** {esc(m.group(2))}", ""]
        elif RE_NOTE.match(c):
            if not w.note:
                w.flush_text()
            m = RE_NOTE.match(c)
            w.note.append((m.group(1), m.group(2)))
        elif w.note and c.startswith("  "):                  # 결과·해석 이어지는 줄
            w.note.append((None, s))
        elif RE_BRACKET.match(c):                            # [관찰 및 해석] 같은 묶음 제목
            w.flush_text()
            m = RE_BRACKET.match(c)
            w.out += [f"**{m.group(1)}**" + (f" {m.group(2)}" if m.group(2) else ""), ""]
        elif s.startswith("|"):
            if not w.table:
                w.flush_text()
            w.table.append(s)
        elif RE_NUM.match(c):
            if not w.items:
                w.flush_text()
            w.ordered = True
            w.items.append([("cont", RE_NUM.match(c).group(2).strip())])
        elif c.startswith(" - "):
            if not w.items:
                w.flush_text()
            w.items.append([("cont", c[3:].strip())])
        elif w.items and c.startswith("   "):               # 목록 항목이 다음 줄로 이어짐
            indent = len(c) - len(c.lstrip())
            last = w.items[-1]
            if s.startswith("- "):
                last.append(("sub", s[2:].strip()))
                w.sub_indent = indent
            elif last[-1][0] in ("sub", "subcont") and indent > w.sub_indent:
                last.append(("subcont", s))
            else:
                last.append(("cont", s))
        else:
            if w.items or w.table or w.note:
                w.flush_text()
            w.para.append(s)
        prev = ln
    w.flush()

    body = w.out
    sections = [l[3:] for l in body if l.startswith("## ") and "실행 전" not in l]

    md = [f"# SQL 데이터 탐색 (개인) — {who}" if who else f"# {title}", ""]
    md += [f"원본 SQL: `{os.path.basename(path)}`  ", "MySQL Workbench에서 실행할 때는 원본 .sql 파일을 열어서 쓰고, 이 문서는 읽기·공유용입니다.", ""]
    md += ["| 항목 | 내용 |", "|---|---|"] + ([f"| 담당 | {who} |"] if who else [])
    md += [f"| {k} | {esc(v)} |" for k, v in meta]
    md += ["", "**목차**", ""] + [f"- {t}" for t in sections] + [""]
    md += body
    text = "\n".join(md).rstrip() + "\n"
    text = re.sub(r"\n{3,}", "\n\n", text)
    out = os.path.splitext(path)[0] + ".md"
    open(out, "w", encoding="utf-8").write(text)
    return out


if __name__ == "__main__":
    paths = sorted(glob.glob(os.path.join(SQL_DIR, "0*.sql"))) + [os.path.join(SQL_DIR, "SQL탐색_통합본.sql")]
    for p in paths:
        print(convert(p))
