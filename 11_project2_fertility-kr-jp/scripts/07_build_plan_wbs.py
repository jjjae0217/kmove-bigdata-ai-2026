"""
07_build_plan_wbs.py
프로젝트 기획서(xlsx)와 WBS(xlsx, 간트차트·진행 현황 대시보드 포함)를 만든다.
분석 수치는 results/ 폴더의 결과 파일에서 읽어 온다.
"""
import json, os, math
import pandas as pd
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter
from openpyxl.formatting.rule import FormulaRule
from openpyxl.worksheet.datavalidation import DataValidation
from openpyxl.chart import BarChart, DoughnutChart, Reference
from openpyxl.chart.label import DataLabelList
from openpyxl.comments import Comment

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
R = lambda *p: os.path.join(BASE, "results", *p)
T = json.load(open(R("report_tables.json"), encoding="utf-8"))
OUT = BASE  # 프로젝트 최상위 폴더에 저장

FONT = "맑은 고딕"
NAVY, GREEN, PALE, GRAY = "1F3864", "2E8B57", "E8F3EC", "BFBFBF"
thin = Side(style="thin", color=GRAY)
BOX = Border(left=thin, right=thin, top=thin, bottom=thin)
INPUT_FILL = PatternFill("solid", fgColor="FFF2CC")

# 팀 구성 (역할 분담은 WBS 담당자 칸에서 바꿀 수 있음)
TEAM = [
    ("전정재", "머신러닝 모델링", "일정·이슈 관리, 기획서·WBS 작성, 요인 분석 모델(모델 A)·SHAP 해석, 내년 예측 모델(모델 B)"),
    ("한지용", "데이터 수집 · 전처리", "데이터 출처 조사, 한국(KOSIS)·국가(World Bank) 데이터 수집, 키 통일, 패널 구축·검증"),
    ("김주영", "팀장 · 일본 데이터 · DB · EDA", "일본(e-Stat) 데이터 수집, 단위 통일·보간, MySQL DB 구축, 탐색적 분석, 노트북 정리"),
    ("권준", "시계열 예측 · 시각화 · 보고", "국가 시계열 예측(ETS·ARIMA), Power BI 대시보드, 결과 보고서, 발표 자료"),
]
TEAM_STR = "전정재 · 한지용 · 김주영(팀장) · 권준"
MEMBERS = [t[0] for t in TEAM] + ["전원"]
OWNER = {
    "1.0": "전정재", "1.1": "전원", "1.2": "한지용", "1.3": "전정재",
    "2.0": "한지용", "2.1": "한지용", "2.2": "김주영", "2.3": "한지용",
    "3.0": "한지용", "3.1": "한지용", "3.2": "김주영", "3.3": "한지용", "3.4": "김주영",
    "4.0": "전정재", "4.1": "김주영", "4.2": "전정재", "4.3": "전정재",
    "5.0": "전정재", "5.1": "전정재", "5.2": "전정재", "5.3": "권준",
    "6.0": "권준", "6.1": "권준", "6.2": "권준",
    "7.0": "권준", "7.1": "권준", "7.2": "김주영", "7.3": "권준",
    "8.0": "전정재", "8.1": "전원", "8.2": "전원",
}


def f(size=10, bold=False, color="000000", italic=False):
    return Font(name=FONT, size=size, bold=bold, color=color, italic=italic)


class Sheet:
    """시트 하나에 위에서 아래로 내용을 쌓는 도우미"""
    def __init__(self, wb, name, widths):
        self.ws = wb.create_sheet(name)
        self.ws.sheet_view.showGridLines = False
        self.widths = widths
        self.ncol = len(widths)
        for i, w in enumerate(widths, 1):
            self.ws.column_dimensions[get_column_letter(i)].width = w
        self.r = 1

    def _merge(self, r, c1=1, c2=None):
        c2 = c2 or self.ncol
        if c2 > c1:
            self.ws.merge_cells(start_row=r, start_column=c1, end_row=r, end_column=c2)

    def _h(self, text, width_chars):
        # 한글은 열 너비 단위로 약 1.9칸, 영문·숫자는 1칸으로 보고 줄 수를 추정
        lines = 0
        for part in str(text).split("\n"):
            w = sum(1.0 if ord(ch) < 128 else 1.9 for ch in part)
            lines += max(1, math.ceil(w * 1.08 / max(width_chars - 1.5, 1)))
        return max(18, 15.5 * lines + 4)

    def title(self, text, sub=None):
        ws = self.ws
        c = ws.cell(self.r, 1, text)
        c.font = f(14, True, "FFFFFF"); c.fill = PatternFill("solid", fgColor=NAVY)
        c.alignment = Alignment(vertical="center", indent=1)
        for j in range(1, self.ncol + 1):
            ws.cell(self.r, j).fill = PatternFill("solid", fgColor=NAVY)
        self._merge(self.r); ws.row_dimensions[self.r].height = 30
        self.r += 1
        if sub:
            c = ws.cell(self.r, 1, sub); c.font = f(9, False, "7F7F7F", True); self._merge(self.r)
            self.r += 1
        self.r += 1

    def section(self, text):
        ws = self.ws
        c = ws.cell(self.r, 1, text); c.font = f(11, True, NAVY)
        for j in range(1, self.ncol + 1):
            ws.cell(self.r, j).fill = PatternFill("solid", fgColor=PALE)
        self._merge(self.r); ws.row_dimensions[self.r].height = 22
        self.r += 1

    def para(self, text, color="000000", bold=False, size=10):
        ws = self.ws
        c = ws.cell(self.r, 1, text); c.font = f(size, bold, color)
        c.alignment = Alignment(wrap_text=True, vertical="top")
        self._merge(self.r)
        ws.row_dimensions[self.r].height = self._h(text, sum(self.widths))
        self.r += 1

    def table(self, headers, rows, spans=None, align=None, fills=None):
        """spans: 각 열이 차지할 시트 열 수 (합 = ncol). align: 'l'/'c' 목록"""
        ws = self.ws
        spans = spans or [1] * len(headers)
        align = align or (["c"] + ["l"] * (len(headers) - 1))
        starts = [1]
        for s in spans[:-1]:
            starts.append(starts[-1] + s)
        def write(r, vals, head=False, fill=None):
            hmax = 18
            for k, v in enumerate(vals):
                c1 = starts[k]; c2 = c1 + spans[k] - 1
                cell = ws.cell(r, c1, v)
                for j in range(c1, c2 + 1):
                    ws.cell(r, j).border = BOX
                    if head:
                        ws.cell(r, j).fill = PatternFill("solid", fgColor=GREEN)
                    elif fill:
                        ws.cell(r, j).fill = PatternFill("solid", fgColor=fill)
                if c2 > c1:
                    ws.merge_cells(start_row=r, start_column=c1, end_row=r, end_column=c2)
                cell.font = f(10, True, "FFFFFF") if head else f(10)
                al = "center" if (head or align[k] == "c") else "left"
                cell.alignment = Alignment(horizontal=al, vertical="center", wrap_text=True)
                w = sum(self.widths[c1 - 1:c2])
                hmax = max(hmax, self._h(v if v is not None else "", w))
            ws.row_dimensions[r].height = hmax
        write(self.r, headers, head=True); self.r += 1
        first = self.r
        for i, row in enumerate(rows):
            write(self.r, row, fill=(fills[i] if fills else None)); self.r += 1
        self.r += 1
        return first

    def gap(self, n=1):
        self.r += n


# =====================================================================
# 1. 기획서
# =====================================================================
wb = Workbook(); wb.remove(wb.active)

# ---------- 0. 표지·기본정보 ----------
s = Sheet(wb, "0.표지·기본정보", [22, 70])
ws = s.ws
ws.cell(2, 1, "데이터 분석 프로젝트 기획서").font = f(20, True, NAVY)
ws.cell(3, 1, "한국·일본 지역별 합계출산율 비교와 머신러닝 예측").font = f(13, True, GREEN)
ws.cell(4, 1, "Project Proposal & Specification   ·   2026.11.10").font = f(9, False, "7F7F7F", True)
for r in (2, 3, 4):
    ws.merge_cells(start_row=r, start_column=1, end_row=r, end_column=2)
    ws.cell(r, 1).alignment = Alignment(horizontal="center")
ws.row_dimensions[2].height = 32
s.r = 6
s.section("프로젝트 기본 정보")
info = [
    ("프로젝트명", "한국·일본 지역별 합계출산율 비교와 머신러닝 예측"),
    ("프로젝트 주제", "한국 17개 시도와 일본 47개 도도부현의 출산·혼인·인구·경제 지표로 출산율 결정 요인을 비교하고, 2026년 지역별 출산율과 2030년까지의 국가 출산율을 예측"),
    ("과제 구분", "머신러닝 과제 (4인 팀 프로젝트)"),
    ("팀원", TEAM_STR),
    ("프로젝트 기간", None),  # 수식으로 채움
    ("사용 기술", "Python · pandas · scikit-learn · XGBoost · SHAP · statsmodels · MySQL · Power BI"),
    ("분석 대상", "한국 17개 시도 · 일본 47개 도도부현 (총 64개 지역)"),
    ("분석 기간", "2000 ~ 2025년 (일본은 1998년부터 수집, 요인 분석은 결측이 없는 2005 ~ 2023년)"),
    ("목표 변수", "합계출산율 (여성 1명이 평생 낳을 것으로 예상되는 자녀 수)"),
    ("데이터 출처", "KOSIS 국가통계포털 · e-Stat 통계 대시보드 API(일본 총무성) · World Bank WDI API"),
    ("최종 산출물", "Python 분석 코드·노트북 · MySQL DB 스크립트 · 머신러닝 모델 · Power BI 대시보드 · 결과 보고서(Word) · 기획서 · WBS"),
]
first = s.table(["항목", "내용"], info, align=["c", "l"])
r_period = first + 4
s.section("팀 구성 및 역할")
tf = s.table(["이름", "역할 · 주요 담당 업무"], [(n, f"{role}\n{work}") for n, role, work in TEAM], align=["c", "l"])
for k in range(len(TEAM)):
    ws.cell(tf + k, 1).font = f(10, True)
    ws.cell(tf + k, 2).font = f(10)
s.section("투입시간 산출 근거  (노란 칸을 바꾸면 기간·시간이 자동 계산됩니다)")
pf = s.table(["파라미터", "값"], [("시작일", None), ("작업일 수 (평일)", 13), ("1인 1일 투입시간", 4), ("투입 인원", None),
                                  ("종료일", None), ("총 투입시간 (인원 × 일수 × 시간)", None)], align=["c", "l"])
ws.cell(pf, 2).value = pd.Timestamp("2026-11-11").to_pydatetime(); ws.cell(pf, 2).number_format = "yyyy-mm-dd"
ws.cell(pf + 3, 2).value = f"=COUNTA(A{tf}:A{tf + len(TEAM) - 1})"; ws.cell(pf + 3, 2).number_format = '0"명"'
ws.cell(pf + 4, 2).value = f"=WORKDAY(B{pf},B{pf+1}-1)"; ws.cell(pf + 4, 2).number_format = "yyyy-mm-dd"
ws.cell(pf + 5, 2).value = f"=B{pf+1}*B{pf+2}*B{pf+3}"; ws.cell(pf + 5, 2).number_format = '0"시간"'
for k in range(3):
    ws.cell(pf + k, 2).fill = INPUT_FILL; ws.cell(pf + k, 2).font = f(10, False, "0000FF")
ws.cell(pf, 2).comment = Comment("프로젝트 시작일 (2026.11.11)", "기획서")
ws.cell(pf + 1, 2).comment = Comment("2026.11.11(수) ~ 11.27(금) 평일 기준 작업일 수", "기획서")
ws.cell(r_period, 2).value = f'=TEXT(B{pf},"yyyy.mm.dd")&" ~ "&TEXT(B{pf+4},"yyyy.mm.dd")&"  (평일 "&B{pf+1}&"일)"'
s.section("데이터 파이프라인")
for t in ["① 수집        KOSIS 통계표 13개 · e-Stat 대시보드 지표 25개 · World Bank 국가 시계열 (원자료 17개 파일)",
          "② 전처리      지역 코드·명칭 통일 → 화폐 단위 제거(전국 대비 비율) → 보간·결측 처리 → 지역×연도 패널 1,746행",
          "③ MySQL       region / region_year / national_tfr / national_forecast / region_forecast_2026 / feature_importance",
          "④ EDA         국가 추이 · 지역 분포 · 연령별 출산율 · 상관분석",
          "⑤ 머신러닝    모델 A(요인 분석: 선형·랜덤포레스트·XGBoost + SHAP) · 모델 B(내년 예측: 변화량 XGBoost)",
          "⑥ 시계열 예측 ETS(감쇠추세) · ARIMA 앙상블로 2026~2030년 국가 출산율 예측",
          "⑦ Power BI    데이터 모델링 → DAX 측정값 → 3페이지 대시보드"]:
    s.para(t)

# ---------- 1. 개요·문제정의 ----------
s = Sheet(wb, "1.개요·문제정의", [14, 80])
s.title("1. 프로젝트 개요 및 문제 정의", "Project Overview")
s.section("1.1  프로젝트 주제")
s.para("본 프로젝트는 한국 17개 시도와 일본 47개 도도부현의 2000~2025년 자료를 지역×연도 패널로 구축해, 합계출산율을 설명하는 요인을 머신러닝으로 비교한다.")
s.para("같은 모델 구조를 두 나라에 각각 적용하고 SHAP으로 변수 중요도를 계산해 요인의 차이를 정량적으로 비교한다. 이후 시차 변수를 이용해 2026년 지역별 출산율을, 시계열 모델로 2030년까지의 국가 출산율을 예측한다.")
s.gap()
s.section("1.2  분석 범위")
s.table(["구분", "내용"], [
    ("분석 지역", "한국 17개 시도, 일본 47개 도도부현 (세종시는 출범한 2012년부터 포함)"),
    ("분석 기간", "2000~2025년 (일본은 1998년부터). 요인 분석은 공통 변수가 모두 있는 2005~2023년 (1,206행)"),
    ("목표 변수", "합계출산율"),
    ("공통 변수", "조혼인율, 여성 평균초혼연령, 65세 이상 비율, 인구밀도(log), 순이동률, 1인당 소득(전국=1), 보육시설(인구 1만명당)"),
    ("국가 고유 변수", "한국: 여성 고용률, 사교육비, 주택가격 상승률, 실업률 / 일본: 유효구인배율, 보육 대기아동"),
    ("예측 범위", "지역별 2026년 (64개 지역), 국가별 2026~2030년"),
    ("제외 범위", "시군구 단위, 개인 단위(미시) 자료, 정책 효과의 인과 추정은 다루지 않는다."),
])
s.section("1.3  기획 배경")
for t in ["한국과 일본은 세계에서 출산율이 가장 낮은 나라에 속하지만 최근 흐름은 다르다. 한국 합계출산율은 2023년 0.72로 역대 최저를 기록한 뒤 2024년 0.75, 2025년 0.80으로 올랐고, 일본은 2025년 1.14로 역대 최저를 다시 경신했다.",
          "국가 전체 출산율은 1년에 숫자가 하나씩만 나와 머신러닝을 적용하기 어렵다. 지역 단위로 쪼개면 64개 지역 × 26년의 관측치를 확보할 수 있고, 같은 나라 안에서 출산율이 크게 다른 지역을 비교할 수 있다.",
          "'결혼이 늦어져서', '집값·교육비 부담 때문에' 같은 설명은 많지만, 두 나라를 같은 기준으로 놓고 어떤 요인이 더 크게 작용하는지 비교한 경우는 많지 않다."]:
    s.para(t)
s.gap()
s.section("1.4  프로젝트 목적")
s.table(["No", "목적"], [
    (1, "한·일 지역별 출산·혼인·인구·경제 지표를 같은 기준의 패널 데이터로 구축한다."),
    (2, "머신러닝 모델로 지역 출산율을 설명하고, 검증 방식에 따른 모델 성능 차이를 확인한다."),
    (3, "SHAP으로 두 나라의 출산율 결정 요인과 그 크기를 비교한다."),
    (4, "2026년 지역별 출산율과 2030년까지의 국가 출산율을 예측한다."),
    (5, "분석 결과를 Power BI 대시보드와 보고서로 정리한다."),
], align=["c", "l"])
s.section("1.5  분석 목표 — 답해야 할 질문")
s.table(["No", "질문"], [
    ("Q1", "한국과 일본에서 지역 출산율을 설명하는 요인은 같은가, 다른가?"),
    ("Q2", "머신러닝 모델은 학습에 쓰지 않은 지역과 연도의 출산율을 얼마나 맞히는가?"),
    ("Q3", "2026년 지역별 출산율과 2030년까지의 국가 출산율은 어떻게 될까?"),
], align=["c", "l"])

# ---------- 2. KPI ----------
s = Sheet(wb, "2.KPI", [6, 20, 30, 34, 18])
s.title("2. 핵심 KPI", "대시보드와 보고서에 고정 노출할 지표")
s.table(["No", "KPI", "정의", "산출 방법", "단위"], [
    (1, "합계출산율 (TFR)", "여성 1명이 평생 낳을 것으로 예상되는 자녀 수", "공표값 (KOSIS, 일본 人口動態統計)", "명"),
    (2, "조혼인율", "인구 천 명당 혼인 건수", "한국 공표값 / 일본: 혼인건수÷총인구×1,000", "건/천명"),
    (3, "여성 평균초혼연령", "아내의 평균 초혼 나이", "공표값", "세"),
    (4, "모델 예측 오차", "실제 출산율과 예측값의 차이", "RMSE = √평균(오차²)", "명"),
    (5, "나이브 대비 오차 개선율", "'올해 값=내년 값' 예측보다 줄어든 오차 비율", "1 − RMSE(모델) ÷ RMSE(나이브)", "%"),
    (6, "변수 중요도 비중", "출산율 예측에 각 변수가 기여한 몫", "변수별 mean|SHAP| ÷ 전체 합", "%"),
], align=["c", "l", "l", "l", "c"])
s.section("KPI별 확인 기준")
s.table(["No", "KPI", "확인하고 싶은 것", "판단 기준", "결과"], [
    (1, "합계출산율", "한국 최고 지역이 일본 평균보다 낮은지", "2025년 한국 지역 최고값 < 일본 전국값이면 '전국적 저출산'으로 본다.", "전남 1.09 < 1.14 (충족)"),
    (2, "조혼인율", "혼인 증가가 출산 반등과 함께 나타나는지", "2023→2025 조혼인율과 출산율이 같은 방향이면 동조로 본다.", "3.8→4.7, 0.72→0.80 (동조)"),
    (3, "여성 평균초혼연령", "결혼이 늦은 지역일수록 출산율이 낮은지", "표준화 회귀계수가 음수이면 '늦은 결혼 → 낮은 출산율' 관계로 본다.", "한국 −0.028, 일본 −0.011 (음의 관계)"),
    (4, "모델 예측 오차", "처음 보는 지역을 맞힐 수 있는지", "지역 그룹 5-Fold RMSE가 같은 해 지역 간 표준편차(평균 0.19)보다 작으면 의미 있는 설명력으로 본다.", "XGBoost 0.126 < 0.19 (충족)"),
    (5, "오차 개선율", "머신러닝이 단순 예측보다 나은지", "백테스트 4개 연도 모두 나이브보다 오차가 작으면 '개선'으로 본다.", "19% 개선, 4/4년"),
    (6, "변수 중요도", "두 나라의 상위 요인이 다른지", "상위 3개 변수 구성이 다르면 '요인 구조가 다르다'로 해석한다.", "한국: 혼인·초혼연령·밀도 / 일본: 고령·보육·혼인"),
], align=["c", "l", "l", "l", "l"])
s.para("※ KPI 6은 모델이 학습한 패턴의 크기이며 인과관계를 뜻하지 않는다. 결과는 '관련이 크다' 수준까지만 해석한다.", "7F7F7F")

# ---------- 3. 데이터수집 ----------
s = Sheet(wb, "3.데이터수집", [5, 30, 18, 34, 12, 16])
s.title("3. 데이터 수집", "Data Specification — 공공 통계 사이트 다운로드 및 공개 API (수집일 2026-11-10)")
s.section("3.1  데이터 출처")
src = [
    (1, "시도별 합계출산율·모의 연령별 출산율", "KOSIS", "DT_1B81A21", "2000~2025", "통계표 다운로드"),
    (2, "시도별 인구동태건수 및 동태율", "KOSIS", "DT_1B8000H", "2000~2025", "통계표 다운로드"),
    (3, "시도별 평균초혼연령", "KOSIS", "DT_1B83A05", "2000~2025", "통계표 다운로드"),
    (4, "시도별 1인당 지역내총생산·지역소득", "KOSIS", "DT_1C96", "2000~2024", "통계표 다운로드"),
    (5, "시도/성별 경제활동인구", "KOSIS", "DT_1DA7014S", "2000~2025", "통계표 다운로드"),
    (6, "시도/출산순위별 모의 평균 출산연령", "KOSIS", "DT_1B81A20", "2000~2025", "통계표 다운로드"),
    (7, "시군구/성/연령별 주민등록연앙인구", "KOSIS", "DT_1B040M5, DT_1B040M5_1", "2000~2025", "통계표 다운로드"),
    (8, "시군구/성/연령별 이동률", "KOSIS", "DT_1B26006", "2000~2025", "통계표 다운로드"),
    (9, "인구밀도(인구주택총조사 기준)", "KOSIS", "DT_1B08024", "2000~2025", "통계표 다운로드"),
    (10, "학교급 및 시도별 1인당 월평균 사교육비", "KOSIS", "DT_1PE105", "2009~2025", "통계표 다운로드"),
    (11, "어린이집 현황(시·도)", "KOSIS (보건복지부)", "DT_15407_NN003", "2001~2025", "통계표 다운로드"),
    (12, "유형별 매매가격지수", "KOSIS (한국부동산원)", "DT_40803_N0001", "2003~2025", "통계표 다운로드"),
    (13, "일본 도도부현 지표 25개", "e-Stat 통계 대시보드", "合計特殊出生率, 婚姻件数, 平均婚姻年齢, 人口推計, 人口密度, 転入超過率, 県民所得, 保育所数, 待機児童数, 有効求人倍率 등", "1998~2025", "API (인증키 불필요)"),
    (14, "국가 합계출산율 및 국가 지표", "World Bank WDI", "SP.DYN.TFRT.IN 외 6개", "1960~2025", "API"),
]
s.table(["No", "데이터", "출처", "통계표 ID / 지표", "기간", "수집 방식"], src, align=["c", "l", "c", "l", "c", "c"])
s.section("3.2  데이터 선정 이유")
for t in ["· 신뢰성 — 각국 통계청·정부 부처가 공표한 공식 통계만 사용했다.",
          "· 비교 가능성 — 두 나라에서 정의가 같은 지표(조혼인율, 초혼연령, 고령인구 비율, 인구밀도, 순이동률)를 공통 변수로 골랐다.",
          "· 기간 — 두 나라 모두 2000년대 초반부터 2025년까지 연도별로 확보할 수 있다.",
          "· 재현성 — 일본 e-Stat 대시보드와 World Bank는 인증키 없이 API로 다시 받을 수 있다."]:
    s.para(t)
s.section("3.3  사용 Python 라이브러리")
s.table(["라이브러리", "용도"], [
    ("pandas / numpy", "데이터 통합, 전처리, 집계"),
    ("scikit-learn", "선형회귀, 랜덤포레스트, GroupKFold 교차검증, 평가 지표"),
    ("xgboost", "XGBoost 회귀 모델"),
    ("shap", "TreeExplainer로 변수 중요도·의존도 계산"),
    ("statsmodels", "ETS(지수평활), ARIMA 시계열 예측"),
    ("matplotlib", "보고서용 차트"),
], spans=[2, 4], align=["c", "l"])

# ---------- 4. 전처리 ----------
s = Sheet(wb, "4.전처리", [5, 22, 52, 26])
s.title("4. 데이터 전처리", "Preprocessing")
s.section("4.1  처리 내용")
s.table(["No", "처리 항목", "내용", "결과"], [
    (1, "형식 변환", "KOSIS 다운로드 형식(1행 시점, 2행 항목)을 지역·항목·연도 long 형식으로 변환", "long 테이블"),
    (2, "지역 키 통일", "국가+지역코드(KR-11, JP-13)로 통일. 강원·전북특별자치도 등 명칭 변경은 코드로 묶음", "region_id"),
    (3, "화폐 단위 제거", "원·엔 금액 대신 '1인당 소득 ÷ 전국 값' 비율 사용", "income_rel"),
    (4, "기준년 연결", "일본 현민소득(2005·2011·2015년 기준)을 비율로 바꾼 뒤 연결, 2022년 이후는 2021년 비율 유지", "끊김 없는 시계열"),
    (5, "보간", "한국 인구밀도(2015년 이전 5년 주기)를 로그 선형 보간", "연도별 density"),
    (6, "파생 변수", "65세 이상 비율, 보육시설(인구 1만명당), 주택가격 상승률(12월 지수 전년 대비), 일본 조혼인율(혼인건수÷인구)", "파생 컬럼 7개"),
    (7, "공표 시차", "일본 도도부현 혼인건수 2024·2025년은 전국 혼인건수 증가율로 추정 (예측 모델에서만 사용)", "추정 여부 표시 컬럼"),
    (8, "결측 처리", "세종시 2012년 이전, 일본 소득 2000년 이전 등 구조적 결측은 해당 분석에서 제외", "요인 분석용 1,206행"),
], align=["c", "l", "l", "l"])
s.section("4.2  최종 데이터 구조 (지역×연도 패널)")
s.table(["구분", "컬럼", "설명", "예시"], [
    ("키", "region_id", "국가+지역코드", "KR-11"),
    ("키", "year", "연도", "2025"),
    ("목표", "tfr", "합계출산율", "0.632"),
    ("공통", "marriage_rate", "조혼인율(천명당)", "5.3"),
    ("공통", "fm_age_f", "여성 평균초혼연령(세)", "32.40"),
    ("공통", "aged_share", "65세 이상 비율(%)", "19.93"),
    ("공통", "log_density", "인구밀도 로그값", "9.64"),
    ("공통", "net_mig_rate", "순이동률(%)", "-0.3"),
    ("공통", "income_rel", "1인당 소득(전국=1)", "1.50"),
    ("공통", "daycare_per10k", "보육시설(인구 1만명당)", "4.34"),
    ("규모", "", "한국 430행 + 일본 1,316행 = 1,746행", ""),
], align=["c", "l", "l", "c"])

# ---------- 5. DB설계 ----------
s = Sheet(wb, "5.DB설계", [22, 26, 14, 50])
s.title("5. MySQL Database 설계", "Database: fertility_kr_jp  (sql/fertility_db.sql)")
s.section("5.1  테이블 구성")
s.table(["테이블", "역할", "단위", "주요 컬럼"], [
    ("region", "지역 마스터", "지역 (64행)", "region_id(PK), country, country_name, name_ko, name_en, area_group"),
    ("region_year", "지역×연도 패널", "지역×연도 (1,652행)", "region_id+year(PK), tfr, marriage_rate, fm_age_f, aged_share, density, net_mig_rate, income_rel, daycare_per10k, 국가 고유 변수"),
    ("national_tfr", "국가 출산율 실적", "국가×연도", "country+year(PK), tfr, source"),
    ("national_forecast", "국가 출산율 예측", "국가×연도 (10행)", "country+year(PK), ets, arima, forecast, lower_80, upper_80"),
    ("region_forecast_2026", "지역별 2026 예측", "지역 (64행)", "region_id(PK), tfr_2025, pred_2026, lower_80, upper_80, change"),
    ("feature_importance", "변수 중요도", "모델×변수", "scope, feature_ko, mean_abs_shap, share_pct, std_coef"),
], align=["l", "l", "c", "l"])
s.section("5.2  관계")
s.para("region (1) ─── (N) region_year / region_forecast_2026   ·   region_id 외래키로 연결")
s.section("5.3  분석용 SQL 예시 (MySQL Workbench)")
for line in ["-- 2025년 국가별 지역 합계출산율 순위",
             "SELECT  r.country_name, r.name_ko, y.tfr,",
             "        RANK() OVER (PARTITION BY r.country ORDER BY y.tfr DESC) AS rnk",
             "FROM        region_year AS y",
             "INNER JOIN  region      AS r  ON r.region_id = y.region_id",
             "WHERE   y.year = 2025",
             "ORDER BY r.country, rnk;"]:
    c = s.ws.cell(s.r, 1, line); c.font = Font(name="Consolas", size=10, color="1F3864")
    s.ws.merge_cells(start_row=s.r, start_column=1, end_row=s.r, end_column=4); s.r += 1
s.gap()
s.para("※ 분석 쿼리 5개(순위, 연도별 평균, 10년 변화, 2026 상승 지역, 변수 중요도 비교)는 SQL 파일 하단에 포함했다.", "7F7F7F")

# ---------- 6. 모델링설계 ----------
s = Sheet(wb, "6.모델링설계", [18, 34, 34, 34])
s.title("6. 머신러닝 모델 설계", "Model A: 요인 분석  ·  Model B: 내년 예측  ·  국가 시계열 예측")
s.table(["구분", "모델 A (요인 분석)", "모델 B (내년 예측)", "국가 시계열"], [
    ("목적", "같은 해 변수로 지역 출산율 설명", "내년 지역 출산율 예측", "2026~2030년 국가 출산율 예측"),
    ("목표", "합계출산율(t)", "합계출산율(t+1) − 합계출산율(t)  (변화량)", "log(합계출산율)"),
    ("입력", "공통 변수 7개 + 국가(일본=1)", "출산율(t, t−1), 출산율 변화, 조혼인율과 변화, 초혼연령, 고령 비율, 순이동률, 상대소득, 국가", "1990~2025년 국가 출산율"),
    ("알고리즘", "선형회귀(표준화) · 랜덤포레스트(500트리) · XGBoost(700트리, 깊이 4, 학습률 0.03)", "나이브(기준) · 선형회귀 · XGBoost(500트리, 깊이 3) → 최종은 XGBoost·선형 평균", "ETS(감쇠 가법추세) · ARIMA(AIC로 차수 선택) → 두 모델 평균"),
    ("데이터", "2005~2023년, 1,206행", "2002~2025년, 64개 지역", "한국·일본 각 36개 연도"),
    ("검증", "① 시간 분할(2005~2018 학습 / 2019~2023 테스트)\n② 지역 그룹 5-Fold", "백테스트: 2021년까지 학습 → 2022~2025년 1년 앞 예측 (256건)", "백테스트: 2019년까지 학습 → 2020~2025년 예측"),
    ("평가 지표", "RMSE · MAE · R²", "RMSE · MAE · R² (나이브 대비 개선율)", "RMSE · MAE"),
    ("해석", "SHAP(TreeExplainer) 중요도·의존도, 표준화 회귀계수", "—", "80% 예측구간"),
], align=["c", "l", "l", "l"])
s.section("설계 시 고려한 점")
for t in ["· 행을 무작위로 나누면 같은 지역의 다른 연도가 학습·테스트에 섞여 성능이 부풀려지므로, 시간 분할과 지역 그룹 분할을 사용했다.",
          "· 출생아 수·조출생률처럼 목표와 사실상 같은 정보를 담은 변수는 입력에서 제외했다(정보 누수 방지).",
          "· 트리 모델은 학습 범위 밖의 값을 만들지 못하므로, 모델 B는 수준 대신 변화량을 예측하도록 설계했다."]:
    s.para(t)

# ---------- 7. 분석결과 ----------
s = Sheet(wb, "7.분석결과", [30, 16, 13, 13, 13])
s.title("7. 분석 결과", "요인 분석(모델 A) 성능과 SHAP 변수 중요도   ·   출처: results/model_A_metrics.csv, feature_importance.csv")
s.section("7.1  모델 성능 (한·일 통합 모델)")
s.table(["검증 방식", "모델", "RMSE", "MAE", "R²"],
        [(r[0], r[1], r[2], r[3], r[4]) for r in T["mA"]], align=["l", "c", "c", "c", "c"],
        fills=[("FFF6E0" if (r[1] == "XGBoost" and r[0].startswith("지역")) or (r[1] == "선형회귀" and r[0].startswith("시간")) else None) for r in T["mA"]])
s.para("처음 보는 지역을 맞히는 지역 그룹 검증에서는 XGBoost가 가장 좋았지만, 미래 연도를 맞히는 시간 분할에서는 선형회귀가 더 나았다. 2019년 이후 한국 출산율이 학습 기간에 없던 수준으로 떨어져 트리 모델의 외삽 한계가 드러난 결과다.")
s.gap()
s.section("7.2  변수 중요도 비중 (XGBoost + SHAP, %)")
cm = {r[0]: r for r in T["coef"]}
s.table(["변수", "한국", "한국 계수", "일본", "일본 계수"],
        [(r[0], round(r[2], 1), round(cm[r[0]][2], 3), round(r[1], 1), round(cm[r[0]][1], 3)) for r in T["imp"]],
        align=["l", "c", "c", "c", "c"])
s.para("한국은 조혼인율·여성 초혼연령·인구밀도 세 변수가 설명력의 78%를 차지했다. 일본은 고령인구 비율, 보육시설, 조혼인율 등이 고르게 나뉘었다. 계수는 같은 데이터의 표준화 선형회귀 계수로, 영향의 방향을 확인하는 용도다.")
s.gap()
s.section("7.3  국가 고유 변수를 추가한 확장 모델")
ext = T["ext"]
kr = [r for r in ext if r[0] == "KR"]; jp = [r for r in ext if r[0] == "JP"]
rows = []
for i in range(max(len(kr), len(jp))):
    a = kr[i] if i < len(kr) else ["", "", None, None]
    b = jp[i] if i < len(jp) else ["", "", None, None]
    rows.append((a[1], round(a[2], 1) if a[2] is not None else "", b[1], round(b[2], 1) if b[2] is not None else "", ""))
s.table(["한국 변수 (R² 0.80)", "비중(%)", "일본 변수 (R² 0.39)", "비중(%)"], [r[:4] for r in rows], spans=[1, 1, 2, 1], align=["l", "c", "l", "c"])
s.para("한국 확장 모델에서 사교육비가 네 번째로 중요한 변수(16%, 계수 −0.10)로 나타났다. 여성 고용률과 주택가격 상승률은 지역 간 차이를 설명하는 힘이 작았다(각 2%).")

# ---------- 8. 예측결과 ----------
s = Sheet(wb, "8.예측결과", [16, 14, 14, 20, 14])
s.title("8. 예측 결과", "출처: results/model_B_backtest_metrics.csv, forecast_region_2026.csv, forecast_national_2026_2030.csv")
s.section("8.1  내년 예측 백테스트 (2022~2025년, 256건)")
CN = {"ALL": "전체", "KR": "한국", "JP": "일본"}
s.table(["모델", "범위", "RMSE", "MAE", "R²"], [(r[0], CN[r[1]], r[2], r[3], r[4]) for r in T["mB"]],
        align=["l", "c", "c", "c", "c"], fills=[("FFF6E0" if r[0] == "XGBoost" else None) for r in T["mB"]])
rB = s.r
s.ws.cell(rB, 1, "오차 개선율 (전체)").font = f(10, True)
s.ws.cell(rB, 3, f"=1-C{rB-4}/C{rB-10}"); s.ws.cell(rB, 3).number_format = "0.0%"; s.ws.cell(rB, 3).font = f(10, True, GREEN)
s.ws.cell(rB, 4, "← 1 − XGBoost RMSE ÷ 나이브 RMSE").font = f(9, False, "7F7F7F")
s.r += 2
s.section("8.2  한국 17개 시도 2026년 예측")
s.table(["시도", "2025 실적", "2026 예측", "80% 예측구간", "변화"],
        [(r[0], r[1], r[2], f"{r[3]:.3f} ~ {r[4]:.3f}", r[5]) for r in T["fr_kr"]], align=["c", "c", "c", "c", "c"],
        fills=[("FFF6E0" if r[5] > 0 else None) for r in T["fr_kr"]])
s.para("17개 시도 중 10곳이 상승할 것으로 예측됐다. 대전·서울·부산처럼 2025년 혼인이 많이 늘어난 지역의 상승 폭이 컸다. 일본은 47개 도도부현 모두 0.001~0.034 소폭 하락으로 예측됐다.")
s.gap()
s.section("8.3  국가 합계출산율 2026~2030 (ETS·ARIMA 앙상블)")
rows = []
for y in range(2026, 2031):
    k = [r for r in T["fn"] if r[0] == "KR" and r[1] == y][0]; j = [r for r in T["fn"] if r[0] == "JP" and r[1] == y][0]
    rows.append((y, round(k[4], 3), f"{k[5]:.2f} ~ {k[6]:.2f}", round(j[4], 3), f"{j[5]:.2f} ~ {j[6]:.2f}"))
s.table(["연도", "한국", "한국 80% 구간", "일본", "일본 80% 구간"], rows, align=["c"] * 5)
s.para("시계열 모델은 출산율 값만 보기 때문에 한국의 최근 반등을 긴 하락 추세 속의 일시적 움직임으로 보고 완만한 하락을 예측했다. 혼인 증가를 반영하는 지역 모델(2026년 +0.02)과 방향이 엇갈린다.")

# ---------- 9. 대시보드구성 ----------
s = Sheet(wb, "9.대시보드구성", [16, 30, 52])
s.title("9. Power BI 설계 및 페이지 구성", "powerbi/한일출산율_대시보드.pbix  ·  데이터 모델 · DAX · 3 Pages")
s.section("9.1  데이터 모델")
for t in ["dim_region (64행: region_id, 국가, 지역, 권역)",
          "      │  1:N  (region_id)",
          "      ├── fact_region_year       지역×연도 패널",
          "      ├── fact_forecast_region   2026 지역 예측 (1:1)",
          "      ├── fact_backtest_region   백테스트 예측값",
          "      └── fact_shap_points       SHAP 값",
          "독립 테이블",
          "      · fact_national_tfr         국가 실적·예측",
          "      · fact_feature_importance   변수 중요도",
          "      · fact_model_metrics        모델 성능"]:
    c = s.ws.cell(s.r, 1, t); c.font = Font(name="Consolas", size=10, color=NAVY)
    s.ws.merge_cells(start_row=s.r, start_column=1, end_row=s.r, end_column=3); s.r += 1
s.gap()
s.section("9.2  주요 DAX 측정값")
s.table(["No", "측정값", "DAX"], [
    ("M1", "한국 실적 / 일본 실적", 'CALCULATE(SUM(fact_national_tfr[tfr_actual]), fact_national_tfr[country] = "KR")'),
    ("M2", "한국 예측 / 일본 예측", 'CALCULATE(SUM(fact_national_tfr[tfr_forecast]), fact_national_tfr[country] = "KR")'),
    ("M3", "한국 2025 합계출산율", 'CALCULATE(SUM(fact_national_tfr[tfr_actual]), fact_national_tfr[country] = "KR", fact_national_tfr[연도] = 2025)'),
    ("M4", "한국 2030 예측", 'CALCULATE(SUM(fact_national_tfr[tfr_forecast]), fact_national_tfr[country] = "KR", fact_national_tfr[연도] = 2030)'),
    ("M5", "평균 합계출산율", "AVERAGE(fact_region_year[합계출산율])"),
    ("M6", "2025 실적 / 2026 예측", "AVERAGE(fact_forecast_region[tfr_2025]) / AVERAGE(fact_forecast_region[pred_2026])"),
    ("M7", "한국 2026 상승 예측 지역", 'VAR up = CALCULATE(COUNTROWS(fact_forecast_region), fact_forecast_region[country] = "KR", fact_forecast_region[change] > 0) + 0\nVAR n = CALCULATE(COUNTROWS(fact_forecast_region), fact_forecast_region[country] = "KR")\nRETURN FORMAT(up, "0") & " / " & FORMAT(n, "0")'),
    ("M8", "XGBoost 오차 개선율(나이브 대비)", '1 - DIVIDE(\n  CALCULATE(AVERAGE(fact_model_metrics[RMSE]), fact_model_metrics[모델] = "XGBoost", fact_model_metrics[분석] = "모델B 내년 예측", fact_model_metrics[scope] = "ALL"),\n  CALCULATE(AVERAGE(fact_model_metrics[RMSE]), fact_model_metrics[모델] = "나이브(올해=내년)", fact_model_metrics[분석] = "모델B 내년 예측", fact_model_metrics[scope] = "ALL"))'),
    ("M9", "중요도(%)", "SUM(fact_feature_importance[중요도 비중])"),
], align=["c", "l", "l"])
s.section("9.3  페이지 구성")
s.table(["페이지", "구성 요소", "표시 내용"], [
    ("① 개요", "KPI 카드 4개", "한국·일본 2025 합계출산율, 2030 예측값"),
    ("", "꺾은선형", "1960~2030년 국가 출산율 실적(진한 색)과 예측(연한 점선)"),
    ("", "누적 가로 막대 + 슬라이서", "2025년 지역별 합계출산율 순위, 국가 선택"),
    ("② 지역 요인 탐색", "분산형(재생 축)", "X 조혼인율 · Y 합계출산율 · 점 = 지역, 2000~2023년 재생"),
    ("", "묶은 가로 막대", "한·일 변수 중요도 비교 (SHAP %)"),
    ("", "꺾은선형", "여성 평균초혼연령 추이"),
    ("③ 머신러닝 예측", "KPI 카드 3개", "한국·일본 2026 상승 예측 지역 수, XGBoost 오차 개선율"),
    ("", "묶은 가로 막대", "지역별 2025 실적 vs 2026 예측"),
    ("", "묶은 세로 막대 + 표", "백테스트 RMSE 비교, 요인 분석 모델 성능"),
], align=["c", "l", "l"])

# ---------- 10. WBS일정 ----------
WBS_ROWS = [
    # id, 대분류, 작업명, 세부 작업, 시작(작업일 offset), 기간(일), 산출물, 상태, 실제 완료일
    ("1.0", "기획", "프로젝트 기획", "분석 주제·방향 설정", 0, 2, "기획서", "완료", "2026-11-10"),
    ("1.1", "기획", "주제 선정", "한·일 출산율 비교 주제와 분석 질문(Q1~Q3) 정의", 0, 1, "분석 질문", "완료", "2026-11-10"),
    ("1.2", "기획", "데이터 조사", "KOSIS·e-Stat·World Bank 통계표·지표 탐색", 0, 1, "출처 목록", "완료", "2026-11-10"),
    ("1.3", "기획", "기획서·WBS 작성", "KPI, 분석 범위, 일정 계획 정리", 1, 1, "기획서 · WBS", "완료", "2026-11-10"),
    ("2.0", "데이터", "데이터 수집", "한·일 지역 통계 및 국가 시계열 수집", 1, 2, "원자료 17개", "완료", "2026-11-10"),
    ("2.1", "데이터", "한국 데이터 수집", "KOSIS 시도별 통계표 13개 다운로드", 1, 1, "raw/KR_*.csv", "완료", "2026-11-10"),
    ("2.2", "데이터", "일본 데이터 수집", "e-Stat 대시보드 API로 도도부현 지표 25개 수집", 2, 1, "raw/JP_*.csv", "완료", "2026-11-10"),
    ("2.3", "데이터", "국가 시계열 수집", "World Bank API 합계출산율 외 지표", 2, 1, "raw/WB_*.csv", "완료", "2026-11-10"),
    ("3.0", "전처리", "데이터 전처리", "분석용 지역×연도 패널 구축", 3, 2, "data/*.csv", "완료", "2026-11-10"),
    ("3.1", "전처리", "형식·키 통일", "long 변환, 지역코드·명칭 통일", 3, 1, "정제 데이터", "완료", "2026-11-10"),
    ("3.2", "전처리", "단위 통일·보간", "상대소득 변환, 기준년 연결, 인구밀도 보간", 3, 1, "파생 변수", "완료", "2026-11-10"),
    ("3.3", "전처리", "패널 구축·검증", "공통 패널 1,746행 생성, 결측·범위 확인", 4, 1, "panel_common.csv", "완료", "2026-11-10"),
    ("3.4", "전처리", "MySQL DB 구축", "테이블 6개 생성 및 데이터 입력 스크립트", 4, 1, "fertility_db.sql", "완료", "2026-11-10"),
    ("4.0", "분석", "EDA·머신러닝", "탐색적 분석 및 요인 분석 모델", 5, 2, "분석 결과", "완료", "2026-11-10"),
    ("4.1", "분석", "탐색적 분석", "국가 추이, 지역 분포, 연령별 출산율, 상관분석", 5, 1, "그림 1~5", "완료", "2026-11-10"),
    ("4.2", "분석", "모델 A 학습·검증", "선형·RF·XGBoost, 시간 분할·지역 그룹 5-Fold", 5, 1, "model_A_metrics.csv", "완료", "2026-11-10"),
    ("4.3", "분석", "SHAP 해석", "한·일 변수 중요도·의존도, 국가별 확장 모델", 6, 1, "feature_importance.csv", "완료", "2026-11-10"),
    ("5.0", "예측", "출산율 예측", "지역 내년 예측 및 국가 시계열 예측", 6, 2, "예측 결과", "완료", "2026-11-10"),
    ("5.1", "예측", "모델 B 백테스트", "2022~2025년 1년 앞 예측, 나이브 대비 비교", 6, 1, "model_B_backtest_*.csv", "완료", "2026-11-10"),
    ("5.2", "예측", "2026 지역 예측", "64개 지역 2026년 예측과 80% 구간", 7, 1, "forecast_region_2026.csv", "완료", "2026-11-10"),
    ("5.3", "예측", "국가 시계열 예측", "ETS·ARIMA 2026~2030년 예측", 7, 1, "forecast_national_*.csv", "완료", "2026-11-10"),
    ("6.0", "시각화", "Power BI 대시보드", "데이터 모델·DAX·페이지 구성", 7, 2, "PBIX", "완료", "2026-11-10"),
    ("6.1", "시각화", "데이터 모델링·DAX", "관계 설정, 측정값 작성", 7, 1, "의미 체계 모델", "완료", "2026-11-10"),
    ("6.2", "시각화", "대시보드 3페이지", "개요 / 지역 요인 탐색 / 머신러닝 예측", 8, 1, "한일출산율_대시보드.pbix", "완료", "2026-11-10"),
    ("7.0", "결과물", "결과물 작성", "보고서·노트북·발표 자료", 8, 2, "최종 결과물", "진행중", None),
    ("7.1", "결과물", "결과 보고서", "분석 과정·결과·한계 정리 (Word)", 8, 1, "한일출산율_보고서.docx", "완료", "2026-11-10"),
    ("7.2", "결과물", "분석 노트북 정리", "전처리~예측 전 과정 노트북", 8, 1, "한일출산율_ML분석.ipynb", "완료", "2026-11-10"),
    ("7.3", "결과물", "발표 자료", "핵심 결과·대시보드 중심 PPT", 9, 1, "발표자료.pptx", "예정", None),
    ("8.0", "마무리", "최종 검토·제출", "결과물 최종 점검 및 제출", 9, 1, "제출본", "예정", None),
    ("8.1", "마무리", "최종 점검", "수치·파일 경로·대시보드 새로 고침 확인", 9, 1, "점검표", "예정", None),
    ("8.2", "마무리", "과제 제출", "결과물 압축·제출", 9, 1, "제출본", "예정", None),
]

# 세부 작업 일정 (시작 offset, 작업일 수) — offset은 시작일 기준 평일 순번
SCHED = {
    "1.1": (0, 1), "1.2": (0, 1), "1.3": (1, 1),
    "2.1": (1, 2), "2.2": (1, 2), "2.3": (2, 1),
    "3.1": (3, 1), "3.2": (3, 1), "3.3": (4, 1), "3.4": (4, 1),
    "4.1": (5, 1), "4.2": (5, 2), "4.3": (7, 1),
    "5.1": (6, 2), "5.2": (8, 1), "5.3": (6, 2),
    "6.1": (8, 1), "6.2": (9, 2),
    "7.1": (9, 2), "7.2": (8, 2), "7.3": (10, 2),
    "8.1": (11, 1), "8.2": (12, 1),
}
_rows = []
for w_ in WBS_ROWS:
    if w_[0].endswith(".0"):
        kids = [k for k in SCHED if k.split(".")[0] == w_[0].split(".")[0]]
        st = min(SCHED[k][0] for k in kids); en = max(SCHED[k][0] + SCHED[k][1] - 1 for k in kids)
        o, dur = st, en - st + 1
    else:
        o, dur = SCHED[w_[0]]
    # 실제 완료일은 프로젝트 진행 중에 직접 입력 (비워 둠)
    _rows.append((w_[0], w_[1], w_[2], w_[3], o, dur, w_[6], w_[7], None))
WBS_ROWS = _rows

s = Sheet(wb, "10.WBS일정", [8, 10, 20, 36, 10, 11, 11, 10])
s.title("10. WBS 일정표", "상위 작업 기준 · 세부 작업별 담당자, 간트차트, 진행 현황은 WBS 파일(한일출산율_WBS.xlsx)에서 관리")
row = s.table(["WBS", "대분류", "작업명", "세부 작업", "책임자", "계획 시작", "계획 종료", "상태"],
        [(r[0], r[1], r[2], r[3], OWNER[r[0]], None, None, r[7]) for r in WBS_ROWS if r[0].endswith(".0")],
        align=["c", "c", "l", "l", "c", "c", "c", "c"])
# 시작/종료일: 0번 시트 시작일 기준 WORKDAY 수식
ws10 = s.ws
for r in WBS_ROWS:
    if not r[0].endswith(".0"):
        continue
    ws10.cell(row, 6, f"=WORKDAY('0.표지·기본정보'!$B${pf},{r[4]})").number_format = "mm/dd"
    ws10.cell(row, 7, f"=WORKDAY('0.표지·기본정보'!$B${pf},{r[4] + r[5] - 1})").number_format = "mm/dd"
    row += 1

# ---------- 11. 산출물·평가 ----------
s = Sheet(wb, "11.산출물·평가", [22, 44, 30, 14])
s.title("11. 최종 산출물 및 평가 기준", "Deliverables & Evaluation")
s.section("11.1  최종 산출물")
s.table(["산출물", "내용", "파일", "형식"], [
    ("원자료", "KOSIS·e-Stat·World Bank 수집 데이터", "raw/", ".csv"),
    ("전처리 데이터", "지역×연도 패널, 국가 시계열, 지역 마스터", "data/", ".csv"),
    ("분석 코드", "전처리·모델링·예측 스크립트와 노트북", "scripts/, notebooks/", ".py / .ipynb"),
    ("MySQL Database", "테이블 6개 + 분석 쿼리 5개", "sql/fertility_db.sql", ".sql"),
    ("머신러닝 모델", "XGBoost 통합·국가별·내년 예측 모델", "models/", ".joblib"),
    ("분석 결과", "성능, 변수 중요도, SHAP 값, 예측값", "results/", ".csv / .json"),
    ("Power BI 대시보드", "3페이지 대시보드", "powerbi/한일출산율_대시보드.pbix", ".pbix"),
    ("결과 보고서", "분석 과정·결과·한계 (18쪽)", "한일출산율_보고서.docx", ".docx"),
    ("기획서 · WBS", "본 문서, 일정·진행 관리", "한일출산율_기획서.xlsx, 한일출산율_WBS.xlsx", ".xlsx"),
], align=["l", "l", "l", "c"])
s.section("11.2  평가 기준  (자체 점수는 노란 칸에 직접 입력)")
ev_first = s.table(["평가 영역", "평가 내용", "배점", "자체 점수"], [
    ("문제 정의", "분석 목적과 질문이 명확한가", 15, None),
    ("데이터 수집/전처리", "공식 통계를 적절하게 수집·정제했는가", 15, None),
    ("모델링", "모델 선택과 검증 방식이 적절한가", 20, None),
    ("해석", "SHAP 등으로 결과를 설명할 수 있는가", 15, None),
    ("예측", "예측과 불확실성을 적절히 제시했는가", 15, None),
    ("시각화/보고서", "대시보드와 보고서의 완성도", 20, None),
    ("합계", "", None, None),
], align=["c", "l", "c", "c"])
ws11 = s.ws
last = ev_first + 6
ws11.cell(last, 3, f"=SUM(C{ev_first}:C{last-1})"); ws11.cell(last, 4, f"=IF(COUNT(D{ev_first}:D{last-1})=0,\"\",SUM(D{ev_first}:D{last-1}))")
for rr in range(ev_first, last):
    ws11.cell(rr, 4).fill = INPUT_FILL; ws11.cell(rr, 4).font = f(10, False, "0000FF")
s.section("11.3  프로젝트 한 줄 요약")
s.para("한국 17개 시도와 일본 47개 도도부현의 2000~2025년 공식 통계로 패널 데이터를 만들고, XGBoost와 SHAP으로 출산율 결정 요인을 비교한 결과 한국은 혼인 관련 변수에, 일본은 고령화·보육 인프라 등 여러 요인에 출산율이 좌우되며, 2026년에는 한국 10개 시도의 반등과 일본 전 지역의 소폭 하락이 예측된다.")
s.section("11.4  분석의 한계")
for t in ["① SHAP 중요도와 회귀계수는 상관 패턴이며 인과관계를 뜻하지 않는다.",
          "② 지역 평균 사이의 관계를 개인에게 그대로 적용할 수 없다(생태학적 오류).",
          "③ 일본 혼인건수(2023년까지)와 현민소득(2021년까지)은 최근 값을 추정하거나 유지했다.",
          "④ 일본 출산율은 일본인 기준이고 보육시설 범위가 두 나라에서 달라, 국가 간 수준보다 국가 안의 지역 차이를 중심으로 해석했다.",
          "⑤ 국가 시계열 백테스트 오차가 0.09~0.13으로 커서 예측값은 구간과 함께 봐야 한다."]:
    s.para(t)

# ---------- 12. 점검표 ----------
s = Sheet(wb, "12.점검표", [12, 44, 10, 10, 26])
s.title("12. 프로젝트 점검표", "완료 칸에 O 입력 시 진행률 자동 계산")
chk = [
    ("데이터", "한국 시도별 통계 13개 표 수집", "한지용", "O", "KOSIS"),
    ("데이터", "일본 도도부현 지표 25개 수집", "김주영", "O", "e-Stat API"),
    ("데이터", "국가 시계열 수집", "한지용", "O", "World Bank"),
    ("데이터", "지역 키·명칭 통일", "한지용", "O", "region_id"),
    ("데이터", "화폐 단위 제거·기준년 연결", "김주영", "O", "income_rel"),
    ("데이터", "공통 패널 구축·검증", "한지용", "O", "1,746행"),
    ("SQL", "MySQL 테이블 6개 생성 스크립트", "김주영", "O", "fertility_db.sql"),
    ("SQL", "분석 쿼리 작성", "김주영", "O", "5개"),
    ("분석", "탐색적 분석 (추이·분포·연령·상관)", "김주영", "O", "그림 1~5"),
    ("분석", "모델 A 학습 (3개 알고리즘)", "전정재", "O", "선형·RF·XGBoost"),
    ("분석", "시간 분할·지역 그룹 검증", "전정재", "O", "표 3"),
    ("분석", "SHAP 중요도·의존도 해석", "전정재", "O", "그림 8~9"),
    ("분석", "국가별 확장 모델", "전정재", "O", "그림 10"),
    ("예측", "모델 B 백테스트 (나이브 대비)", "전정재", "O", "19% 개선"),
    ("예측", "2026 지역별 예측", "전정재", "O", "64개 지역"),
    ("예측", "2026~2030 국가 예측", "권준", "O", "ETS·ARIMA"),
    ("Power BI", "데이터 모델·관계 설정", "권준", "O", ""),
    ("Power BI", "DAX 측정값 작성", "권준", "O", "M1~M9"),
    ("Power BI", "대시보드 3페이지", "권준", "O", ".pbix"),
    ("문서", "기획서", "전정재", "O", ""),
    ("문서", "WBS", "전정재", "O", ""),
    ("문서", "결과 보고서", "권준", "O", ".docx"),
    ("문서", "분석 노트북", "김주영", "O", ".ipynb"),
    ("발표", "발표 자료 작성", "권준", "", ""),
    ("발표", "리허설 및 최종 제출", "전원", "", ""),
]
c0 = s.table(["구분", "점검 항목", "담당", "완료", "비고"], chk, align=["c", "l", "c", "c", "l"])
ws12 = s.ws
c1 = c0 + len(chk) - 1
for rr in range(c0, c1 + 1):
    ws12.cell(rr, 4).fill = INPUT_FILL
ws12.cell(c1 + 1, 1, "진행률").font = f(10, True)
ws12.cell(c1 + 1, 4, f'=COUNTIF(D{c0}:D{c1},"O")/COUNTA(B{c0}:B{c1})').number_format = "0%"
ws12.cell(c1 + 1, 5, f'=COUNTIF(D{c0}:D{c1},"O")&" / "&COUNTA(B{c0}:B{c1})')
for cc in (4, 5):
    ws12.cell(c1 + 1, cc).font = f(10, True, GREEN)
dv = DataValidation(type="list", formula1='"O,X"', allow_blank=True); ws12.add_data_validation(dv); dv.add(f"D{c0}:D{c1}")

for w in wb.worksheets:
    w.sheet_properties.pageSetUpPr.fitToPage = True
    w.page_setup.fitToWidth = 1; w.page_setup.fitToHeight = 0
plan_path = os.path.join(OUT, "한일출산율_기획서.xlsx")
wb.save(plan_path)

# =====================================================================
# 2. WBS
# =====================================================================
wb = Workbook(); ws = wb.active; ws.title = "WBS"; ws.sheet_view.showGridLines = False
# A ID | B 대분류 | C 작업명 | D 세부 작업 | E 담당자 | F 계획 시작 | G 계획 종료 | H 기간 | I 상태 | J 진척률 | K 실제 완료일 | L 산출물 | M 보조(숨김)
widths = [8, 9, 19, 36, 9, 10, 10, 8, 9, 9, 11, 24]
for i, w in enumerate(widths, 1):
    ws.column_dimensions[get_column_letter(i)].width = w
ncol = len(widths)

def band(r, text, color=NAVY, size=12):
    c = ws.cell(r, 1, text); c.font = f(size, True, "FFFFFF")
    for j in range(1, ncol + 1):
        ws.cell(r, j).fill = PatternFill("solid", fgColor=color)
    ws.merge_cells(start_row=r, start_column=1, end_row=r, end_column=ncol); ws.row_dimensions[r].height = 24
    c.alignment = Alignment(vertical="center", indent=1)

def hdr(r, vals):
    for k, v in enumerate(vals):
        c = ws.cell(r, k + 1, v)
        c.font = f(10, True, "FFFFFF"); c.fill = PatternFill("solid", fgColor=GREEN); c.border = BOX
        c.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    ws.row_dimensions[r].height = 22

def cellw(r, c, v, al="center", bold=False, fill=None, fmt=None, color="000000"):
    x = ws.cell(r, c, v); x.font = f(10, bold, color); x.border = BOX
    x.alignment = Alignment(horizontal=al, vertical="center", wrap_text=True)
    if fill: x.fill = PatternFill("solid", fgColor=fill)
    if fmt: x.number_format = fmt
    return x

def merge(r, c1, c2):
    if c2 > c1:
        ws.merge_cells(start_row=r, start_column=c1, end_row=r, end_column=c2)

c = ws.cell(1, 1, "한·일 출산율 머신러닝 분석 프로젝트 WBS"); c.font = f(16, True, NAVY)
merge(1, 1, ncol); ws.row_dimensions[1].height = 30
band(3, "1. 프로젝트 기본 정보")
info = [("프로젝트명", "한국·일본 지역별 합계출산율 비교와 머신러닝 예측"),
        ("시작일", pd.Timestamp("2026-11-11").to_pydatetime()),
        ("종료일(계획)", None), ("팀 구성", TEAM_STR), ("작성일", pd.Timestamp("2026-11-10").to_pydatetime()),
        ("프로젝트 목표", "한·일 지역 패널 데이터로 출산율 요인을 비교하고 2026~2030년 출산율을 예측"),
        ("주요 산출물", "전처리 데이터 · 분석 노트북 · MySQL 스크립트 · Power BI 대시보드 · 보고서 · 발표자료")]
for i, (k, v) in enumerate(info):
    r = 4 + i
    cellw(r, 1, k, bold=True, fill=PALE); merge(r, 1, 2)
    cellw(r, 3, v, al="left")
    for cc in range(4, 9):
        ws.cell(r, cc).border = BOX
    merge(r, 3, 8)
START = "$C$5"
ws["C5"].number_format = "yyyy-mm-dd"; ws["C5"].fill = INPUT_FILL; ws["C5"].font = f(10, True, "0000FF")
ws["C5"].comment = Comment("프로젝트 시작일(2026.11.11). 이 칸만 바꾸면 모든 계획 일정과 간트차트가 함께 바뀝니다.", "WBS")
ws["C8"].number_format = "yyyy-mm-dd"
cellw(4, 10, "상태 요약", bold=True, fill=PALE); ws.cell(4, 11).border = BOX; ws.cell(4, 12).border = BOX; merge(4, 10, 12)
for i, stt in enumerate(["완료", "진행중", "예정", "보류"]):
    cellw(5 + i, 10, stt, bold=True); ws.cell(5 + i, 11).border = BOX; merge(5 + i, 10, 11)
cellw(9, 10, "진행률(세부 작업)", bold=True); ws.cell(9, 11).border = BOX; merge(9, 10, 11)

band(12, "2. WBS")
hdr(13, ["WBS ID", "대분류", "작업명", "세부 작업", "담당자", "계획 시작", "계획 종료", "기간(일)", "상태", "진척률", "실제 완료일", "산출물"])
ws["E13"].comment = Comment("담당자는 목록(전정재·한지용·김주영·권준·전원)에서 고를 수 있습니다. 상위 작업은 단계 책임자입니다.", "WBS")
first = 14
last = first + len(WBS_ROWS) - 1
children = {}
for i, w_ in enumerate(WBS_ROWS):
    if w_[0].endswith(".0"):
        top_i = i; children[i] = []
    else:
        children[top_i].append(i)
leaf_rows = []
for i, w_ in enumerate(WBS_ROWS):
    r = first + i
    top = w_[0].endswith(".0")
    fill = "F2F2F2" if top else None
    cellw(r, 1, w_[0], bold=top, fill=fill); cellw(r, 2, w_[1], fill=fill); cellw(r, 3, w_[2], al="left", bold=top, fill=fill)
    cellw(r, 4, w_[3], al="left", fill=fill)
    cellw(r, 5, OWNER[w_[0]], fill="FFF2CC", color="0000FF", bold=top)
    if top:
        a, b = first + children[i][0], first + children[i][-1]
        cellw(r, 6, f"=MIN(F{a}:F{b})", fill=fill, fmt="mm/dd", bold=True)
        cellw(r, 7, f"=MAX(G{a}:G{b})", fill=fill, fmt="mm/dd", bold=True)
        cellw(r, 10, f"=AVERAGE(J{a}:J{b})", fill=fill, fmt="0%", bold=True)
        cellw(r, 9, f'=IF(J{r}=1,"완료",IF(J{r}>0,"진행중","예정"))', fill=fill, bold=True)
        cellw(r, 11, f'=IF(AND(I{r}="완료",COUNT(K{a}:K{b})>0),MAX(K{a}:K{b}),"")', fill=fill, fmt="mm/dd")
    else:
        leaf_rows.append(r)
        cellw(r, 6, f"=WORKDAY({START},{w_[4]})", fmt="mm/dd")
        cellw(r, 7, f"=WORKDAY({START},{w_[4] + w_[5] - 1})", fmt="mm/dd")
        cellw(r, 9, w_[7], fill="FFF2CC", color="0000FF")
        cellw(r, 10, f'=IF(I{r}="완료",1,IF(I{r}="진행중",0.5,0))', fmt="0%")
        cellw(r, 11, pd.Timestamp(w_[8]).to_pydatetime() if w_[8] else None, fmt="mm/dd", fill="FFF2CC", color="0000FF")
    cellw(r, 8, f"=NETWORKDAYS(F{r},G{r})", fill=fill)
    cellw(r, 12, w_[6], al="left", fill=fill)
    hc = ws.cell(r, 13, None if top else f'=IF(I{r}<>"완료",MAX(M$13:M{r-1})+1,"")'); hc.font = f(8, False, "A6A6A6")
    wlen = max(sum(1.0 if ord(ch) < 128 else 1.9 for ch in w_[3]) / (widths[3] - 2),
               sum(1.0 if ord(ch) < 128 else 1.9 for ch in w_[6]) / (widths[11] - 2))
    ws.row_dimensions[r].height = 20 if wlen <= 1 else 32
dv = DataValidation(type="list", formula1='"예정,진행중,완료,보류"', allow_blank=False)
ws.add_data_validation(dv)
for r in leaf_rows:
    dv.add(f"I{r}")
dv2 = DataValidation(type="list", formula1='"' + ",".join(MEMBERS) + '"', allow_blank=True)
ws.add_data_validation(dv2); dv2.add(f"E{first}:E{last}")
ws.conditional_formatting.add(f"I{first}:I{last}", FormulaRule(formula=[f'I{first}="완료"'], font=Font(name=FONT, color="1E7B34", bold=True)))
ws.conditional_formatting.add(f"I{first}:I{last}", FormulaRule(formula=[f'I{first}="진행중"'], font=Font(name=FONT, color="C55A11", bold=True)))
ws.conditional_formatting.add(f"I{first}:I{last}", FormulaRule(formula=[f'I{first}="보류"'], font=Font(name=FONT, color="7F7F7F", italic=True)))
leaf_flag = f'(RIGHT(A{first}:A{last},2)<>".0")'
for i, stt in enumerate(["완료", "진행중", "예정", "보류"]):
    cellw(5 + i, 12, f'=SUMPRODUCT({leaf_flag}*(I{first}:I{last}="{stt}"))', fmt='0"건"')
cellw(9, 12, f"=SUMPRODUCT({leaf_flag}*J{first}:J{last})/SUMPRODUCT(--{leaf_flag})", fmt="0%", bold=True, color=GREEN)
ws["C8"] = f"=MAX(G{first}:G{last})"
ws.cell(10, 10, "※ 노란 칸(시작일·담당자·상태·실제 완료일)만 수정하세요. 상위 작업의 일정·상태·진척률, 간트차트, 진행 현황은 자동으로 계산됩니다.").font = f(9, False, "7F7F7F")
ws.merge_cells("J10:L11"); ws.cell(10, 10).alignment = Alignment(wrap_text=True, vertical="top")
ws.row_dimensions[10].height = 22; ws.row_dimensions[11].height = 22
ws.cell(13, 13, "남은순번").font = f(8, False, "A6A6A6")
ws.column_dimensions["M"].hidden = True

r = last + 2
band(r, "3. 산출물 관리"); r += 1
# A ID | B:C 산출물명 | D 파일 | E 관련 WBS | F:G 형식 | H:I 상태 | J:K 담당 | L 비고
spans = [(1, 1), (2, 3), (4, 4), (5, 5), (6, 7), (8, 9), (10, 11), (12, 12)]
def row_spans(r, vals, head=False, aligns=None):
    for k, ((c1_, c2_), v) in enumerate(zip(spans, vals)):
        for cc in range(c1_, c2_ + 1):
            ws.cell(r, cc).border = BOX
            if head: ws.cell(r, cc).fill = PatternFill("solid", fgColor=GREEN)
        x = ws.cell(r, c1_, v)
        x.font = f(10, True, "FFFFFF") if head else f(10)
        x.alignment = Alignment(horizontal="center" if head or (aligns and aligns[k] == "c") else "left", vertical="center", wrap_text=True)
        merge(r, c1_, c2_)
row_spans(r, ["ID", "산출물명", "파일", "관련 WBS", "형식", "상태", "담당", "비고"], head=True); r += 1
dels = [("D01", "원자료", "raw/", "2.0", "CSV", "완료", "한지용 · 김주영", "KOSIS·e-Stat·World Bank"),
        ("D02", "전처리 데이터", "data/", "3.0", "CSV", "완료", "한지용", "패널 1,746행"),
        ("D03", "MySQL 스크립트", "sql/fertility_db.sql", "3.4", "SQL", "완료", "김주영", "테이블 6개"),
        ("D04", "분석 결과·모델", "results/, models/", "4.0~5.0", "CSV / JOBLIB", "완료", "전정재", ""),
        ("D05", "Power BI 대시보드", "powerbi/한일출산율_대시보드.pbix", "6.0", "PBIX", "완료", "권준", "3페이지"),
        ("D06", "결과 보고서", "한일출산율_보고서.docx", "7.1", "DOCX", "완료", "권준", "18쪽"),
        ("D07", "분석 노트북", "notebooks/한일출산율_ML분석.ipynb", "7.2", "IPYNB", "완료", "김주영", ""),
        ("D08", "기획서 · WBS", "한일출산율_기획서.xlsx / 한일출산율_WBS.xlsx", "1.3", "XLSX", "완료", "전정재", ""),
        ("D09", "발표 자료", "(작성 예정)", "7.3", "PPTX", "예정", "권준", "")]
for d_ in dels:
    row_spans(r, list(d_), aligns=["c", "l", "l", "c", "c", "c", "c", "l"]); ws.row_dimensions[r].height = 20; r += 1
r += 1
band(r, "4. 진행 상태 정의"); r += 1
for stt, mean in [("예정", "아직 시작하지 않은 작업 (진척률 0%)"), ("진행중", "현재 수행 중인 작업 (진척률 50%로 계산)"),
                  ("완료", "작업과 검증이 끝난 항목 (진척률 100%)"), ("보류", "일시 중단하거나 추후 검토할 항목 (진척률 0%)")]:
    cellw(r, 1, stt, bold=True); ws.cell(r, 2).border = BOX; merge(r, 1, 2)
    cellw(r, 3, mean, al="left")
    for cc in range(4, 9): ws.cell(r, cc).border = BOX
    merge(r, 3, 8); r += 1
ws.freeze_panes = "A14"

# ---------- 간트차트 ----------
g = wb.create_sheet("간트차트"); g.sheet_view.showGridLines = False
for col, wdt in zip("ABCDEF", [7, 20, 8, 8, 7, 7]):
    g.column_dimensions[col].width = wdt
NDAYS = 17   # 시작일부터 달력 17일 표시 (11/11 ~ 11/27)
D0 = 7       # 날짜 열 시작 (G)
for j in range(NDAYS):
    g.column_dimensions[get_column_letter(D0 + j)].width = 4.4
g.cell(1, 1, "간트차트").font = f(14, True, NAVY)
g.cell(2, 1, "WBS 시트의 시작일·상태를 바꾸면 자동으로 다시 그려집니다.   초록 = 완료 · 주황 = 진행중 · 파랑 = 예정 · 회색 열 = 주말 · 빨간 날짜 = 오늘").font = f(9, False, "7F7F7F")
for k, v in enumerate(["ID", "작업명", "담당", "상태", "시작", "종료"]):
    x = g.cell(4, 1 + k, v); x.font = f(10, True, "FFFFFF"); x.fill = PatternFill("solid", fgColor=GREEN); x.border = BOX
    x.alignment = Alignment(horizontal="center", vertical="center")
for j in range(NDAYS):
    col = D0 + j; L = get_column_letter(col)
    d_ = g.cell(4, col, f"=WBS!$C$5+{j}"); d_.number_format = "m/d"
    d_.font = f(8, True, "FFFFFF"); d_.fill = PatternFill("solid", fgColor=GREEN); d_.border = BOX
    d_.alignment = Alignment(horizontal="center", vertical="center", text_rotation=90)
    w_ = g.cell(3, col, f'=MID("일월화수목금토",WEEKDAY({L}4),1)'); w_.font = f(8, False, "7F7F7F"); w_.alignment = Alignment(horizontal="center")
g.row_dimensions[4].height = 34
lastg = 4 + len(WBS_ROWS)
for i in range(len(WBS_ROWS)):
    rr = 5 + i; src = first + i; top = WBS_ROWS[i][0].endswith(".0")
    vals = [f"=WBS!A{src}", f"=WBS!C{src}", f"=WBS!E{src}", f"=WBS!I{src}", f"=WBS!F{src}", f"=WBS!G{src}"]
    for k, v in enumerate(vals):
        x = g.cell(rr, 1 + k, v); x.font = f(9, top)
        x.alignment = Alignment(horizontal="left" if k == 1 else "center", vertical="center")
        if k >= 4: x.number_format = "m/d"
    for cc in range(1, D0 + NDAYS):
        g.cell(rr, cc).border = Border(bottom=Side(style="hair", color=GRAY), left=thin if cc >= D0 else None)
    g.row_dimensions[rr].height = 18
c1 = get_column_letter(D0)
rng = f"{c1}5:{get_column_letter(D0 + NDAYS - 1)}{lastg}"
for status, color in [("완료", "2E8B57"), ("진행중", "F4B183"), ("예정", "9DC3E6"), ("보류", "BFBFBF")]:
    fm = f'AND({c1}$4>=$E5,{c1}$4<=$F5,WEEKDAY({c1}$4,2)<6,$D5="{status}")'
    g.conditional_formatting.add(rng, FormulaRule(formula=[fm], fill=PatternFill("solid", fgColor=color), stopIfTrue=True))
g.conditional_formatting.add(rng, FormulaRule(formula=[f"WEEKDAY({c1}$4,2)>5"], fill=PatternFill("solid", fgColor="EDEDED")))
g.conditional_formatting.add(f"{c1}4:{get_column_letter(D0 + NDAYS - 1)}4", FormulaRule(formula=[f"{c1}$4=TODAY()"], fill=PatternFill("solid", fgColor="C00000")))
g.freeze_panes = f"{c1}5"

# ---------- 진행 현황 대시보드 ----------
d = wb.create_sheet("진행현황"); d.sheet_view.showGridLines = False
for k in range(8):
    d.column_dimensions[get_column_letter(k + 1)].width = 12
d.cell(1, 1, "프로젝트 진행 현황 대시보드").font = f(16, True, NAVY)
d.cell(2, 1, f"팀: {TEAM_STR}   ·   WBS 시트의 담당자·상태 칸을 기준으로 자동 집계됩니다. (세부 작업 기준)").font = f(9, False, "7F7F7F")
cards = [("전체 진척률", "=WBS!L9", "0%", GREEN),
         ("완료 작업", "=WBS!L5", '0"건"', NAVY),
         ("남은 작업", "=WBS!L6+WBS!L7+WBS!L8", '0"건"', "C55A11"),
         ("계획 종료일", "=WBS!C8", "mm/dd", NAVY)]
for k, (lab, fm, nf, colr) in enumerate(cards):
    c_ = 1 + k * 2
    d.merge_cells(start_row=4, start_column=c_, end_row=4, end_column=c_ + 1)
    d.merge_cells(start_row=5, start_column=c_, end_row=5, end_column=c_ + 1)
    a = d.cell(4, c_, lab); a.font = f(10, False, "52514E")
    b = d.cell(5, c_, fm); b.font = f(22, True, colr); b.number_format = nf
    for rr in (4, 5):
        for cc in (c_, c_ + 1):
            d.cell(rr, cc).fill = PatternFill("solid", fgColor="F4F7FB")
            d.cell(rr, cc).border = Border(top=thin if rr == 4 else None, bottom=thin if rr == 5 else None,
                                           left=thin if cc == c_ else None, right=thin if cc == c_ + 1 else None)
        d.cell(rr, c_).alignment = Alignment(horizontal="center", vertical="center")
d.row_dimensions[4].height = 20; d.row_dimensions[5].height = 42

def dhdr(r, c_, vals, color=GREEN):
    for k, h in enumerate(vals):
        x = d.cell(r, c_ + k, h); x.font = f(10, True, "FFFFFF"); x.fill = PatternFill("solid", fgColor=color); x.border = BOX
        x.alignment = Alignment(horizontal="center", vertical="center")

WA = f"WBS!$A${first}:$A${last}"; WB_ = f"WBS!$B${first}:$B${last}"; WE = f"WBS!$E${first}:$E${last}"
WI = f"WBS!$I${first}:$I${last}"; WJ = f"WBS!$J${first}:$J${last}"
LEAF = f'(RIGHT({WA},2)<>".0")'
# 단계별
phases = []
for w_ in WBS_ROWS:
    if w_[1] not in phases: phases.append(w_[1])
dhdr(8, 1, ["단계", "세부 작업", "완료", "진척률"])
P0 = 9
for i, ph in enumerate(phases):
    rr = P0 + i
    d.cell(rr, 1, ph)
    d.cell(rr, 2, f"=SUMPRODUCT(({WB_}=A{rr})*{LEAF})")
    d.cell(rr, 3, f'=SUMPRODUCT(({WB_}=A{rr})*{LEAF}*({WI}="완료"))')
    d.cell(rr, 4, f"=IF(B{rr}=0,0,C{rr}/B{rr})").number_format = "0%"
    for cc in range(1, 5):
        d.cell(rr, cc).border = BOX; d.cell(rr, cc).alignment = Alignment(horizontal="center")
        d.cell(rr, cc).font = f(10, cc == 1)
P1 = P0 + len(phases) - 1
d.conditional_formatting.add(f"D{P0}:D{P1}", FormulaRule(formula=[f"D{P0}=1"], font=Font(name=FONT, color="1E7B34", bold=True)))
# 상태별
dhdr(8, 6, ["상태", "건수"])
for i, stt in enumerate(["완료", "진행중", "예정", "보류"]):
    rr = 9 + i
    d.cell(rr, 6, stt).font = f(10, True)
    d.cell(rr, 7, f"=WBS!L{5 + i}").number_format = "0"
    for cc in (6, 7):
        d.cell(rr, cc).border = BOX; d.cell(rr, cc).alignment = Alignment(horizontal="center")
# 남은 작업
dhdr(14, 6, ["남은 작업", "", ""], color="C55A11"); d.merge_cells("F14:H14")
for n in range(1, 6):
    rr = 14 + n
    d.cell(rr, 6, f'=IFERROR(INDEX(WBS!$A:$A,MATCH({n},WBS!$M:$M,0)),"")')
    d.cell(rr, 7, f'=IFERROR(INDEX(WBS!$C:$C,MATCH({n},WBS!$M:$M,0))&" · "&INDEX(WBS!$E:$E,MATCH({n},WBS!$M:$M,0)),"")')
    d.merge_cells(start_row=rr, start_column=7, end_row=rr, end_column=8)
    for cc in (6, 7, 8):
        d.cell(rr, cc).border = BOX; d.cell(rr, cc).font = f(9)
    d.cell(rr, 6).alignment = Alignment(horizontal="center")
# 팀원별
T0 = 22
d.cell(T0 - 1, 1, "팀원별 담당 현황").font = f(11, True, NAVY)
dhdr(T0, 1, ["이름", "역할", "", "담당 작업", "완료", "남은 작업", "진척률"])
d.merge_cells(start_row=T0, start_column=2, end_row=T0, end_column=3)
roles = {t[0]: t[1] for t in TEAM}; roles["전원"] = "공동 작업"
for i, m in enumerate(MEMBERS):
    rr = T0 + 1 + i
    d.cell(rr, 1, m).font = f(10, True)
    d.cell(rr, 2, roles[m]).font = f(9)
    d.merge_cells(start_row=rr, start_column=2, end_row=rr, end_column=3)
    d.cell(rr, 4, f"=SUMPRODUCT(({WE}=A{rr})*{LEAF})")
    d.cell(rr, 5, f'=SUMPRODUCT(({WE}=A{rr})*{LEAF}*({WI}="완료"))')
    d.cell(rr, 6, f"=D{rr}-E{rr}")
    d.cell(rr, 7, f"=IF(D{rr}=0,0,SUMPRODUCT(({WE}=A{rr})*{LEAF}*{WJ})/D{rr})").number_format = "0%"
    for cc in range(1, 8):
        d.cell(rr, cc).border = BOX
        d.cell(rr, cc).alignment = Alignment(horizontal="left" if cc == 2 else "center", vertical="center")
    for cc in (4, 5, 6, 7):
        d.cell(rr, cc).font = f(10)
T1 = T0 + len(MEMBERS)
rr = T1 + 1
d.cell(rr, 1, "합계").font = f(10, True)
d.merge_cells(start_row=rr, start_column=1, end_row=rr, end_column=3)
for cc, L in ((4, "D"), (5, "E"), (6, "F")):
    d.cell(rr, cc, f"=SUM({L}{T0 + 1}:{L}{T1})").font = f(10, True)
d.cell(rr, 7, "=WBS!L9").number_format = "0%"; d.cell(rr, 7).font = f(10, True, GREEN)
for cc in range(1, 8):
    d.cell(rr, cc).border = BOX; d.cell(rr, cc).fill = PatternFill("solid", fgColor="F2F2F2")
    d.cell(rr, cc).alignment = Alignment(horizontal="center", vertical="center")
d.conditional_formatting.add(f"G{T0 + 1}:G{T1}", FormulaRule(formula=[f"G{T0 + 1}=1"], font=Font(name=FONT, color="1E7B34", bold=True)))

CH = T1 + 4
bc = BarChart(); bc.type = "bar"; bc.style = 10; bc.title = "단계별 진척률"
bc.add_data(Reference(d, min_col=4, min_row=8, max_row=P1), titles_from_data=True)
bc.set_categories(Reference(d, min_col=1, min_row=P0, max_row=P1))
bc.y_axis.scaling.min = 0; bc.y_axis.scaling.max = 1; bc.y_axis.numFmt = "0%"; bc.y_axis.majorGridlines = None
bc.x_axis.scaling.orientation = "maxMin"; bc.legend = None
bc.x_axis.delete = False; bc.y_axis.delete = False
bc.series[0].graphicalProperties.solidFill = "2E8B57"; bc.series[0].graphicalProperties.line.noFill = True
bc.dataLabels = DataLabelList(showVal=True, showSerName=False, showCatName=False, showLegendKey=False, showPercent=False); bc.dataLabels.numFmt = "0%"
bc.height = 8.5; bc.width = 9.5
d.add_chart(bc, f"A{CH}")

tc = BarChart(); tc.type = "bar"; tc.grouping = "stacked"; tc.overlap = 100; tc.style = 10; tc.title = "팀원별 담당 작업"
tc.add_data(Reference(d, min_col=5, max_col=6, min_row=T0, max_row=T1), titles_from_data=True)
tc.set_categories(Reference(d, min_col=1, min_row=T0 + 1, max_row=T1))
tc.x_axis.scaling.orientation = "maxMin"; tc.y_axis.majorGridlines = None
tc.x_axis.delete = False; tc.y_axis.delete = False; tc.y_axis.numFmt = "0"
tc.legend.position = "b"
for ser, colr in zip(tc.series, ["2E8B57", "9DC3E6"]):
    ser.graphicalProperties.solidFill = colr; ser.graphicalProperties.line.noFill = True
tc.dataLabels = DataLabelList(showVal=True, showSerName=False, showCatName=False, showLegendKey=False, showPercent=False); tc.dataLabels.numFmt = "0;;;"
tc.height = 8.5; tc.width = 9.5
d.add_chart(tc, f"E{CH}")

for w in wb.worksheets:
    w.sheet_properties.pageSetUpPr.fitToPage = True
    w.page_setup.orientation = "landscape"; w.page_setup.fitToWidth = 1; w.page_setup.fitToHeight = 0
wbs_path = os.path.join(OUT, "한일출산율_WBS.xlsx")
wb.save(wbs_path)
print(plan_path, wbs_path)
