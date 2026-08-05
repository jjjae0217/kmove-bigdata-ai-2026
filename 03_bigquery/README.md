# 03. Google BigQuery

**기간** 2026.07.22 ~ 08.05 · **프로젝트** `k-move-1` (데이터셋 `stock`, `test`)

MySQL에서 하던 SQL을 클라우드 데이터 웨어하우스인 BigQuery로 옮겨 연습했습니다. 직접 수집한 주가 데이터(10개 종목)를 BigQuery에 올려 분석하고, BigQuery에만 있는 문법(QUALIFY, ARRAY, STRUCT)도 정리했습니다.

파일에는 콘솔에서 실제로 실행해 성공한 쿼리만 날짜별로 모았습니다.

| 날짜 | 파일 | 내용 |
|---|---|---|
| 07.22 | `2026-07-22_bigquery_start.sql` | 콘솔 사용법, 공개 데이터셋(뉴욕 자전거 대여) 조회 |
| 07.28 | `2026-07-28_stock_migration_analysis.sql` | MySQL 주가 테이블 이관, 문자열 가격 형 변환, 전일 대비 등락률(`LAG`), 5·20·60·120일 이동평균 |
| 07.29 | `2026-07-29_stock_return_top5.sql` | CTE 3단계로 최근 3개월 수익률 상위 5종목 구하기 |
| 08.04 | `2026-08-04_rollup_cube_grouping_sets.sql` | `ROLLUP`, `CUBE`, `GROUPING SETS`로 소계·총계, `GROUPING()`으로 집계 행 구분 |
| 08.05 | `2026-08-05_qualify_array_struct.sql` | `QUALIFY`로 윈도 함수 결과 거르기, 배열 함수, `UNNEST`, `STRUCT` |

## MySQL과 다르게 느꼈던 점
- 테이블 이름은 작은따옴표가 아니라 백틱으로 감쌉니다: `` `k-move-1.test.sales` ``
- 윈도 함수 결과는 `WHERE`에서 거를 수 없지만, BigQuery는 `QUALIFY`로 바로 거를 수 있습니다.
- CSV로 올린 가격 컬럼이 문자열(STRING)로 잡혀서, 계산 전에 `SAFE_CAST(... AS FLOAT64)`가 필요했습니다.
