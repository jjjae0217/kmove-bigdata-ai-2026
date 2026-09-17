# 07. pandas

**기간** 2026.09.08 ~ 09.17 · **도구** Python 3.11 가상환경, VS Code, Jupyter

Series와 DataFrame 기초부터 필터링, 집계, 병합, 정제까지 다루고, 8월에 MySQL로 했던 판매 데이터 집계를 pandas로 다시 해 봤습니다.

| 날짜 | 파일 | 내용 | 구분 |
|---|---|---|---|
| 09.08 | `ex01.py`, `ex02.ipynb`, `ex03.ipynb` | Series 만들기, 인덱스와 위치(`loc` vs `iloc`), 이름·자료형 지정 | 수업 코드 |
| 09.09 | `ex04.ipynb` | Series 속성(`size`, `shape`, `dtype`)과 기술통계 | 수업 코드 |
| 09.09 | `py0909.ipynb` | 딕셔너리·리스트로 DataFrame 만들기, `info()`, `shape` | 수업 코드 |
| 09.09 | `py0909._1.ipynb` | `loc`·`iloc`으로 행·열 선택과 슬라이싱 | 수업 코드 |
| 09.09 | `py0909._2.ipynb` | seaborn `mpg` 데이터로 열 선택, 조건 필터링 | 수업 코드 |
| 09.10 | `2026-09-10_dataframe_filter_sort.ipynb` | `info`·`describe`, 조건 필터(`&`·`isin`·`between`·`query`), 정렬, `np.where`·`pd.cut`으로 새 열 | 복습 노트 |
| 09.11 | `2026-09-11_groupby_pivot_merge.ipynb` | `groupby().agg()`, `transform`, `pivot_table`·`crosstab`, `merge`(how별 차이), `concat` | 복습 노트 |
| 09.14 | `2026-09-14_missing_duplicates_apply.ipynb` | 그룹별 중앙값으로 결측 채우기, 중복 제거, `map`·`apply`, `.str`·`.dt` | 복습 노트 |
| 09.16 | `2026-09-16_sales_analysis_practice.ipynb` | `Sales_All.csv` 종합 실습: 지역 비중, 카테고리×등급 피벗, 객단가, 누적 매출 | 복습 노트 |
| 09.17 | `2026-09-17_network_analysis_basics.ipynb` | networkx: 연결·매개·근접·고유벡터 중심성, 네트워크 시각화, 커뮤니티 탐지 | 복습 노트 |

## 정리
- `loc`은 **이름(레이블)**, `iloc`은 **위치(번호)** 로 고릅니다. 인덱스가 0, 1, 2…일 때는 둘이 같아 보여서 헷갈리기 쉽습니다.
- 조건을 여러 개 걸 때는 `and`/`or` 대신 `&`/`|`, 조건마다 괄호.
- 결측치는 전체 평균 하나보다 그룹(성별·등급 등)별 대표값으로 채우는 쪽이 덜 왜곡됩니다.
