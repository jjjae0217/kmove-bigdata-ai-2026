"""
2026-12-08 | theLook eCommerce 분석 보고서 (Streamlit + BigQuery)

BigQuery 공개 데이터셋(thelook_ecommerce)을 조회해 기간별 KPI와 차트를 보여주는 대시보드.
실행: streamlit run app.py
인증: .streamlit/secrets.toml 에 서비스 계정 JSON 문자열을 gcp_service_account_json 으로 저장
      (secrets.toml.example 참고, 실제 키는 저장소에 올리지 않음)
"""
import json
from datetime import date

import streamlit as st
from google.cloud import bigquery
from google.oauth2 import service_account

# -----------------------------------------------------------------
# BigQuery 인증 설정
# -----------------------------------------------------------------
key = json.loads(st.secrets["gcp_service_account_json"])  # JSON 문자열 → dict
credentials = service_account.Credentials.from_service_account_info(key)
client = bigquery.Client(project="k-move-1", credentials=credentials)

TABLE = "`bigquery-public-data.thelook_ecommerce"

# -----------------------------------------------------------------
# 페이지 설정과 사이드바
# -----------------------------------------------------------------
st.set_page_config(layout="wide")
st.title("theLook eCommerce 분석 보고서")
st.caption("BigQuery 샘플 데이터를 활용한 분석 대시보드")

st.sidebar.header("보고서 메뉴")
page = st.sidebar.selectbox(
    "분석 페이지 선택",
    ["종합 요약", "매출 분석", "상품 분석", "고객 분석", "구매 분석", "주문/배송 분석"],
)

# 기간 선택: 기본값은 올해 1월 1일 ~ 오늘
today = date.today()
start_date = st.sidebar.date_input("시작일", value=date(today.year, 1, 1))
end_date = st.sidebar.date_input("종료일", value=today)

if start_date > end_date:
    st.error("시작일은 종료일보다 늦을 수 없습니다")
    st.stop()


def run(query: str):
    """쿼리를 실행해 DataFrame으로 돌려준다."""
    return client.query(query).to_dataframe()


# -----------------------------------------------------------------
# 1. 종합 요약
# -----------------------------------------------------------------
if page == "종합 요약":
    st.header(page)
    st.caption("종합 KPI")

    summary = run(f"""
        SELECT
            SUM(IF(status = 'Complete', sale_price, 0))             AS revenue,
            COUNT(DISTINCT IF(status = 'Complete', order_id, NULL)) AS orders,
            COUNT(DISTINCT IF(status = 'Complete', user_id, NULL))  AS customers,
            COUNTIF(status = 'Returned')                            AS returned_items,
            COUNT(*)                                                AS all_items
        FROM {TABLE}.order_items`
        WHERE DATE(created_at) BETWEEN '{start_date}' AND '{end_date}'
    """)
    row = summary.loc[0]

    c1, c2, c3, c4 = st.columns(4)
    c1.metric("완료된 매출총액", f"${row['revenue']:,.1f}")
    c2.metric("완료된 주문수", f"{row['orders']:,.0f} 건")
    c3.metric("완료된 주문 고객수", f"{row['customers']:,.0f} 명")
    c4.metric("전체 주문 상품수", f"{row['all_items']:,.0f} 개")

    if row["all_items"]:
        st.caption(f"반품된 상품 비율 : {row['returned_items'] / row['all_items'] * 100:.1f}%")

    st.subheader("월별 완료된 거래 건수")
    monthly = run(f"""
        SELECT DATE_TRUNC(DATE(created_at), MONTH) AS d,
               COUNTIF(status = 'Complete')        AS c
        FROM {TABLE}.order_items`
        WHERE DATE(created_at) BETWEEN '{start_date}' AND '{end_date}'
        GROUP BY d
        ORDER BY d
    """)
    st.line_chart(monthly, x="d", y="c")

# -----------------------------------------------------------------
# 2. 매출 분석: 월별 / 국가별(상위 10개국)
# -----------------------------------------------------------------
elif page == "매출 분석":
    st.header("매출 분석")
    st.write("월별, 국가별 매출 분석")

    df2_1 = run(f"""
        SELECT DATE_TRUNC(DATE(created_at), MONTH) AS month,
               SUM(sale_price)                     AS revenue,
               COUNT(*)                            AS orders
        FROM {TABLE}.order_items`
        WHERE status = 'Complete'
          AND DATE(created_at) BETWEEN '{start_date}' AND '{end_date}'
        GROUP BY month
        ORDER BY month
    """)
    if df2_1.empty:
        st.info("선택한 기간의 데이터가 없습니다")
    else:
        st.subheader("월별 매출 테이블")
        st.dataframe(df2_1)
        st.subheader("월별 매출 차트")
        st.line_chart(df2_1, x="month", y="revenue")

    df2_2 = run(f"""
        SELECT u.country        AS country,
               SUM(oi.sale_price) AS revenue,
               COUNT(*)           AS orders
        FROM {TABLE}.order_items` oi
        JOIN {TABLE}.users` u ON oi.user_id = u.id
        WHERE oi.status = 'Complete'
          AND DATE(oi.created_at) BETWEEN '{start_date}' AND '{end_date}'
        GROUP BY u.country
        ORDER BY revenue DESC
        LIMIT 10
    """)
    if df2_2.empty:
        st.info("선택한 기간의 데이터가 없습니다")
    else:
        st.subheader("국가별 매출 테이블 (상위 10개국)")
        st.dataframe(df2_2)
        st.bar_chart(df2_2, x="country", y="revenue", color="#FF0000")
        st.bar_chart(df2_2, x="country", y="orders", color="#00FF00")

# -----------------------------------------------------------------
# 3. 상품 분석: 카테고리 / 브랜드 상위 10개
# -----------------------------------------------------------------
elif page == "상품 분석":
    st.header("상품 분석")
    for col, label in [("category", "카테고리"), ("brand", "브랜드")]:
        df3 = run(f"""
            SELECT p.{col},
                   ROUND(SUM(oi.sale_price), 1) AS revenue,
                   COUNT(*)                     AS orders
            FROM {TABLE}.order_items` oi
            JOIN {TABLE}.products` p ON oi.product_id = p.id
            WHERE oi.status = 'Complete'
              AND DATE(oi.created_at) BETWEEN '{start_date}' AND '{end_date}'
            GROUP BY p.{col}
            ORDER BY revenue DESC
            LIMIT 10
        """)
        st.subheader(f"{label}별 매출 상위 10")
        st.dataframe(df3)
        st.bar_chart(df3, x=col, y="revenue")

# -----------------------------------------------------------------
# 4. 고객 분석: 재구매율, 연령대별 매출
# -----------------------------------------------------------------
elif page == "고객 분석":
    st.header("고객의 지역/연령대별 주문 분석")
    df4 = run(f"""
        SELECT u.id AS user_id,
               oi.order_id,
               u.country,
               u.gender,
               CASE WHEN u.age < 20 THEN '10대이하'
                    WHEN u.age < 30 THEN '20대'
                    WHEN u.age < 40 THEN '30대'
                    WHEN u.age < 50 THEN '40대'
                    ELSE '50대이상' END AS age_group,
               oi.sale_price
        FROM {TABLE}.users` u
        JOIN {TABLE}.order_items` oi ON u.id = oi.user_id
        WHERE oi.status = 'Complete'
          AND DATE(oi.created_at) BETWEEN '{start_date}' AND '{end_date}'
    """)

    user_orders = df4.groupby("user_id")["order_id"].nunique()
    total_user = user_orders.count()
    repeat_user = (user_orders > 1).sum()          # 2번 이상 주문한 고객
    repeat_rate = repeat_user / total_user * 100 if total_user else 0

    st.subheader("고객 구매 분석")
    c1, c2, c3 = st.columns(3)
    c1.metric("총 구매 고객", f"{total_user:,} 명")
    c2.metric("2회 이상 구매 고객", f"{repeat_user:,} 명")
    c3.metric("재구매 비율", f"{repeat_rate:.1f} %")

    # Series로 막대차트를 그리면 인덱스가 x축, 값이 y축
    age_sales = df4.groupby("age_group")["sale_price"].sum()
    st.subheader("연령대별 매출")
    st.bar_chart(age_sales)

# -----------------------------------------------------------------
# 5. 구매 분석 (수업 진행 예정)
# -----------------------------------------------------------------
elif page == "구매 분석":
    st.header("구매 분석")
    st.info("준비 중인 페이지입니다")

# -----------------------------------------------------------------
# 6. 주문/배송 분석: 배송 소요일
# -----------------------------------------------------------------
elif page == "주문/배송 분석":
    st.header("주문/배송 분석")
    df6 = run(f"""
        SELECT DATE_DIFF(delivered_at, created_at, DAY) + 1 AS dday
        FROM {TABLE}.orders`
        WHERE status = 'Complete'
          AND DATE(created_at) BETWEEN '{start_date}' AND '{end_date}'
    """)
    c1, c2, c3 = st.columns(3)
    c1.metric("최소 배송일", f"{df6['dday'].min()} 일")
    c2.metric("최대 배송일", f"{df6['dday'].max()} 일")
    c3.metric("평균 배송일", f"{df6['dday'].mean():.1f} 일")
