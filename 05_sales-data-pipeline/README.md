# 05. 판매 데이터 파이프라인 (CSV → MySQL → BigQuery)

**날짜** 2026.08.04 ~ 08.12 · **도구** Python(PyMySQL, pandas-gbq), MySQL, BigQuery, Power BI

Power BI 수업에 쓸 판매 데이터를 MySQL에 넣고, BigQuery GROUP BY 확장 실습용 테이블을 파이썬으로 만들었습니다.

| 파일 | 내용 |
|---|---|
| `Sales_All.csv` | 주문·고객·상품·매출이 들어 있는 연습용 판매 데이터 |
| `csv_mysql.py` | CSV를 읽어 MySQL 테이블에 넣기 (중복 행 제거 포함) |
| `빅쿼리 GROUP_BY확장.py` | BigQuery에 `sales` 테이블을 만들고 지역·상품·연도별 매출 데이터 올리기 (ROLLUP·CUBE 실습용, 쿼리는 `03_bigquery/2026-08-04_*.sql`) |
| `requirements.txt` | 필요한 패키지 |
| `powerbi_basics.md` | 같은 데이터로 Power BI 모델 만들기: MySQL 커넥터, 다대일 관계, Power Query 병합, `COUNTROWS`·`DISTINCTCOUNT` 측정값 (07.30 ~ 08.12) |

> DB 비밀번호는 코드에 쓰지 않고 환경 변수 `DB_PASSWORD`에서 읽습니다.
