# 12. Streamlit 웹 대시보드

**기간** 2026.11.30 ~ 12.08 · **도구** Streamlit, Google BigQuery, pandas

Streamlit 기본 위젯과 레이아웃을 익히고, 작은 데이터로 필터 → KPI → 차트 구조를 만든 뒤, BigQuery 공개 데이터를 실시간 조회하는 대시보드로 마무리했습니다.

| 날짜 | 파일 | 내용 | 구분 |
|---|---|---|---|
| 11.30 | `2026-11-30_streamlit_basics.py` | 텍스트 출력, 입력 위젯, 사이드바·컬럼·탭, `session_state`, `form` | 복습 노트 |
| 12.03 | `2026-12-03_streamlit_data_chart.py` | `st.cache_data`, 사이드바 필터, `st.metric` KPI, 막대·산점도·선 차트, CSV 다운로드 | 복습 노트 |
| 12.08 | `dashboard/app.py` | BigQuery `thelook_ecommerce` 이커머스 분석 대시보드 | 수업 실습 |

## 12.08 대시보드 페이지 구성
| 페이지 | 보여주는 것 |
|---|---|
| 종합 요약 | 완료 매출·주문 수·고객 수·반품률 KPI, 월별 완료 거래 추이 |
| 매출 분석 | 월별 매출, 국가별 매출 상위 10개국 |
| 상품 분석 | 카테고리·브랜드별 매출 상위 10 |
| 고객 분석 | 재구매 고객 비율, 연령대별 매출 |
| 주문/배송 분석 | 최소·최대·평균 배송 소요일 |

## 실행 방법
```bash
pip install -r dashboard/requirements.txt
streamlit run 2026-11-30_streamlit_basics.py

# 대시보드: dashboard/.streamlit/secrets.toml.example 을 참고해 서비스 계정 키를 secrets.toml에 넣는다
cd dashboard
streamlit run app.py
```

> 서비스 계정 키는 `.streamlit/secrets.toml`에만 두고 저장소에는 올리지 않습니다.
