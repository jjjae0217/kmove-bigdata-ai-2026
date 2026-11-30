"""Streamlit 기초 1 : 화면 구성과 입력 위젯
날짜 : 2026-11-30   [복습 노트]

실행 : streamlit run 2026-11-30_streamlit_basics.py
Streamlit은 위젯 값이 바뀔 때마다 스크립트를 위에서부터 다시 실행한다.
그래서 값이 유지돼야 하는 것은 st.session_state에 넣는다.
"""
import datetime as dt

import streamlit as st

st.set_page_config(page_title="Streamlit 기초", layout="wide")

# ---------------------------------------------------------------------
# 1. 텍스트 출력
# ---------------------------------------------------------------------
st.title("Streamlit 기초")
st.header("1. 텍스트")
st.write("`st.write`는 문자열, 숫자, 표, 차트를 알아서 맞게 그려 준다.")
st.markdown("**굵게**, *기울임*, `코드` 같은 마크다운도 된다.")
st.code("import streamlit as st\nst.title('Hello')", language="python")
st.info("안내 메시지")
st.warning("주의 메시지")

# ---------------------------------------------------------------------
# 2. 입력 위젯
# ---------------------------------------------------------------------
st.header("2. 입력 위젯")
name = st.text_input("이름", value="홍길동")
age = st.number_input("나이", min_value=0, max_value=120, value=27)
level = st.selectbox("관심 분야", ["데이터 분석", "머신러닝", "데이터 엔지니어링"])
tools = st.multiselect("써 본 도구", ["Python", "SQL", "Power BI", "BigQuery"], default=["Python", "SQL"])
hours = st.slider("하루 공부 시간", 0, 12, 4)
start = st.date_input("시작일", dt.date(2026, 6, 19))
agree = st.checkbox("결과를 표로 보기")

if st.button("제출"):
    st.success(f"{name}님({age}세), {level} / 하루 {hours}시간 / {start}부터")
    if agree:
        st.table({"항목": ["이름", "도구"], "값": [name, ", ".join(tools)]})

# ---------------------------------------------------------------------
# 3. 레이아웃 : 사이드바, 컬럼, 탭, expander
# ---------------------------------------------------------------------
st.header("3. 레이아웃")
with st.sidebar:
    st.subheader("사이드바")
    theme = st.radio("모드", ["기본", "간단히"])

c1, c2, c3 = st.columns(3)
c1.metric("수강 일수", "120일", "+5")
c2.metric("과제 제출", "18건")
c3.metric("출석률", "97%", "-1%")

tab1, tab2 = st.tabs(["설명", "예시"])
tab1.write("탭은 화면을 나눠서 보여 줄 때 쓴다.")
tab2.write(f"사이드바에서 고른 모드: {theme}")

with st.expander("더 보기"):
    st.write("접었다 펼 수 있는 영역")

# ---------------------------------------------------------------------
# 4. session_state : 다시 실행돼도 값 유지
# ---------------------------------------------------------------------
st.header("4. session_state")
if "count" not in st.session_state:
    st.session_state.count = 0

col_a, col_b = st.columns(2)
if col_a.button("+1"):
    st.session_state.count += 1
if col_b.button("초기화"):
    st.session_state.count = 0
st.write("클릭 수:", st.session_state.count)

# ---------------------------------------------------------------------
# 5. form : 여러 값을 한 번에 제출 (입력할 때마다 다시 실행되지 않음)
# ---------------------------------------------------------------------
st.header("5. form")
with st.form("memo"):
    title = st.text_input("제목")
    body = st.text_area("내용")
    submitted = st.form_submit_button("저장")
if submitted:
    st.write(f"저장됨: {title} ({len(body)}자)")
