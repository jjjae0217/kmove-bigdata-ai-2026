"""Streamlit 기초 2 : 데이터 불러오기, 필터, KPI, 차트, 캐시
날짜 : 2026-12-03   [복습 노트]

실행 : streamlit run 2026-12-03_streamlit_data_chart.py
12/08 BigQuery 대시보드의 구조(사이드바 필터 → KPI → 탭별 차트)를 작은 데이터로 먼저 만들어 본다.
"""
import pandas as pd
import seaborn as sns
import streamlit as st

st.set_page_config(page_title="팁 데이터 대시보드", layout="wide")


@st.cache_data            # 같은 입력이면 다시 불러오지 않고 저장된 결과를 쓴다
def load_data():
    df = sns.load_dataset("tips")
    df["tip_rate"] = df["tip"] / df["total_bill"] * 100
    for col in ["day", "time", "sex", "smoker"]:
        df[col] = df[col].astype(str)
    return df


uploaded = st.sidebar.file_uploader("CSV 업로드 (선택)", type="csv")
df = pd.read_csv(uploaded) if uploaded else load_data()

st.title("레스토랑 팁 데이터 대시보드")

# ---------------------------------------------------------------------
# 사이드바 필터
# ---------------------------------------------------------------------
st.sidebar.header("필터")
days = st.sidebar.multiselect("요일", sorted(df["day"].unique()), default=sorted(df["day"].unique()))
time = st.sidebar.radio("시간대", ["전체", "Lunch", "Dinner"])
bill_min, bill_max = st.sidebar.slider(
    "결제 금액", float(df["total_bill"].min()), float(df["total_bill"].max()),
    (float(df["total_bill"].min()), float(df["total_bill"].max())))

view = df[df["day"].isin(days) & df["total_bill"].between(bill_min, bill_max)]
if time != "전체":
    view = view[view["time"] == time]

if view.empty:
    st.warning("조건에 맞는 데이터가 없습니다.")
    st.stop()

# ---------------------------------------------------------------------
# KPI
# ---------------------------------------------------------------------
k1, k2, k3, k4 = st.columns(4)
k1.metric("주문 수", f"{len(view):,}건")
k2.metric("총 매출", f"${view['total_bill'].sum():,.0f}")
k3.metric("평균 팁 비율", f"{view['tip_rate'].mean():.1f}%",
          f"{view['tip_rate'].mean() - df['tip_rate'].mean():+.1f}%p (전체 대비)")
k4.metric("평균 인원", f"{view['size'].mean():.1f}명")

# ---------------------------------------------------------------------
# 차트
# ---------------------------------------------------------------------
tab1, tab2, tab3 = st.tabs(["요일별", "금액과 팁", "원본 데이터"])

with tab1:
    by_day = view.groupby("day")[["total_bill", "tip"]].sum()
    st.bar_chart(by_day)
    st.caption("요일별 매출과 팁 합계")

with tab2:
    st.scatter_chart(view, x="total_bill", y="tip", color="time")
    st.line_chart(view.groupby("size")["tip_rate"].mean())
    st.caption("위: 결제 금액과 팁 / 아래: 인원수별 평균 팁 비율(%)")

with tab3:
    st.dataframe(view, width="stretch", hide_index=True)
    st.download_button("CSV 다운로드", view.to_csv(index=False).encode("utf-8-sig"),
                       file_name="tips_filtered.csv", mime="text/csv")
