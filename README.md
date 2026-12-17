# K-Move 빅데이터 분석 기반 AI 알고리즘 개발자 연수과정 — 학습 기록

메가스터디IT아카데미 「일본 빅데이터 분석 기반 AI 알고리즘 개발자 연수과정」에서 배운 내용을 날짜순으로 정리한 저장소입니다.
Python 기초와 알고리즘부터 SQL, 클라우드 데이터 웨어하우스, 통계, 머신러닝, 대시보드, 팀 프로젝트 2개, PyTorch 기초까지 수업 진도를 따라 커밋했습니다.

| 항목 | 내용 |
|---|---|
| 과정 | 일본 빅데이터 분석 기반 AI 알고리즘 개발자 연수과정 (K-Move) |
| 교육기관 | 메가스터디IT아카데미 |
| 정리 기간 | 2026.06.19 ~ 2026.12.17 |
| 작성자 | 전정재 ([@jjjae0217](https://github.com/jjjae0217)) |

![Python](https://img.shields.io/badge/Python-3776AB?style=flat-square&logo=python&logoColor=white)
![pandas](https://img.shields.io/badge/pandas-150458?style=flat-square&logo=pandas&logoColor=white)
![scikit-learn](https://img.shields.io/badge/scikit--learn-F7931E?style=flat-square&logo=scikitlearn&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-4479A1?style=flat-square&logo=mysql&logoColor=white)
![BigQuery](https://img.shields.io/badge/BigQuery-669DF6?style=flat-square&logo=googlebigquery&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-F2C811?style=flat-square&logo=powerbi&logoColor=black)
![Streamlit](https://img.shields.io/badge/Streamlit-FF4B4B?style=flat-square&logo=streamlit&logoColor=white)
![PyTorch](https://img.shields.io/badge/PyTorch-EE4C2C?style=flat-square&logo=pytorch&logoColor=white)
![Git](https://img.shields.io/badge/Git-F05032?style=flat-square&logo=git&logoColor=white)

## 한눈에 보기

| | 주제 | 기간 | 핵심 내용 |
|---|---|---|---|
| 01 | [Python 기초 · 알고리즘](01_python-basics) | 06.22 ~ 07.10 | 자료형, 문자열, 컬렉션, 제어문, 함수, 모듈, CSV 정제, 탐색·정렬·스택·큐 |
| 02 | [MySQL 기초](02_mysql) | 07.13 ~ 08.03 | DDL·DML, 조회·집계, JOIN·서브쿼리, PyMySQL, LMS 설계, Sakila 실습, 윈도 함수, 정규화 |
| 03 | [Google BigQuery](03_bigquery) | 07.22 ~ 08.05 | 주가 데이터 이관, 윈도 함수, ROLLUP·CUBE, QUALIFY, ARRAY·STRUCT |
| 04 | [Python × MySQL 주가 수집](04_mysql-python-stock) | 08.04 | yfinance → MySQL → BigQuery 적재 |
| 05 | [판매 데이터 파이프라인 · Power BI 기초](05_sales-data-pipeline) | 08.04 ~ 08.12 | CSV → MySQL, BigQuery 테이블 생성, Power BI 관계·병합·DAX |
| 06 | [팀 프로젝트 1: 2호선 역세권 부동산](06_project1_subway-realestate) | 08.18 ~ 09.04 | 역세권 필터링, 데이터 결합, MySQL 정규화 DB·분석 뷰, Power BI 대시보드 |
| 07 | [pandas](07_pandas) | 09.08 ~ 09.17 | Series·DataFrame, 필터·정렬, groupby·merge, 결측·중복 정제, 네트워크 분석 |
| 08 | [이상치 탐지 · 시각화](08_eda-visualization) | 09.18 ~ 09.21 | IQR·Z-score, 스케일러, matplotlib Figure·Axes, seaborn |
| 09 | [통계 · scikit-learn 입문](09_statistics) | 09.22 ~ 10.20 | 기술통계, 확률분포, t검정·ANOVA·카이제곱, 상관·회귀, 첫 회귀·분류 모델 |
| 10 | [머신러닝 실습](10_machine-learning) | 10.22 ~ 11.10 | 회귀·분류, 하이퍼파라미터, Kaggle House Prices·Spaceship Titanic, SQL EDA |
| 11 | [팀 프로젝트 2: 한·일 출산율 ML](11_project2_fertility-kr-jp) | 11.11 ~ 11.27 | 64개 지역 패널, XGBoost·SHAP, 2026년 예측, Power BI·HTML 대시보드·보고서 |
| 12 | [Streamlit 대시보드](12_streamlit) | 11.30 ~ 12.08 | 위젯·레이아웃, 캐시·KPI·차트, BigQuery 실시간 조회 대시보드 |
| 13 | [PyTorch 대비 파이썬 문법](13_pytorch-prep) | 12.09 ~ 12.15 | 클래스·특수 메서드·제너레이터, 순수 파이썬 학습 루프, 층 클래스 조합, with·이터레이터·데코레이터 |
| 14 | [PyTorch 기초](14_pytorch-basics) | 12.16 ~ 12.17 | Tensor 생성·인덱싱·연산, nn.Linear 선형회귀, 키-체중 예측 과제 |

## 대표 프로젝트

### 한국·일본 지역별 합계출산율 비교와 머신러닝 예측 (팀, 2026.11)
한국 17개 시도와 일본 47개 도도부현을 하나의 패널로 묶어 출산율 요인을 비교했습니다. 한국은 결혼(조혼인율·초혼연령)과 도시화, 일본은 고령화와 보육 여건이 크게 작용했고, 내년 예측 모델은 단순 예측보다 오차를 약 19% 줄였습니다. 결과는 [PDF 보고서](11_project2_fertility-kr-jp/한일출산율_보고서.pdf), Power BI, 브라우저용 HTML 대시보드로 정리했습니다.
→ [11_project2_fertility-kr-jp](11_project2_fertility-kr-jp) · 단독 저장소 [kmove-project2-fertility-kr-jp](https://github.com/jjjae0217/kmove-project2-fertility-kr-jp)

### 서울 지하철 2호선 역세권 부동산 분석 (팀, 2026.08 ~ 09)
2호선 33개 역의 승하차 인원과 실거래가(매매·전월세) 약 80만 건을 결합해 "이용객이 많은 역일수록 집값이 높은가"를 분석했습니다. 저는 역세권 필터링, 지하철 데이터 결합, MySQL 정규화 DB와 분석 뷰(z-score 4분면, 피어슨 상관 직접 구현)를 맡았고 결과는 Power BI 대시보드로 정리했습니다.
→ [06_project1_subway-realestate](06_project1_subway-realestate) · 단독 저장소 [kmove-project1-subway-realestate](https://github.com/jjjae0217/kmove-project1-subway-realestate)

### theLook 이커머스 분석 대시보드 (2026.12)
Streamlit에서 기간을 고르면 BigQuery 공개 데이터를 바로 조회해 매출·상품·고객·배송 KPI를 보여줍니다.
→ [12_streamlit](12_streamlit)

## 날짜별 진도표

<details>
<summary><b>6월 ~ 7월</b> · Python 기초 → 알고리즘 → MySQL → BigQuery</summary>

| 날짜 | 내용 | 폴더 |
|---|---|---|
| 06.19 | 과정 시작 | |
| 06.22 ~ 07.03 | Python 기초 2~11일차 (자료형, 문자열, 컬렉션, 제어문, 함수, 모듈, 파일·CSV) | [01](01_python-basics) |
| 07.06 | 알고리즘: 시간 복잡도, 선형·이진 탐색 | [01](01_python-basics) |
| 07.08 | 알고리즘: 정렬 (선택·버블·삽입·병합) | [01](01_python-basics) |
| 07.10 | 알고리즘: 스택, 큐, 재귀, 해시 | [01](01_python-basics) |
| 07.13 | MySQL DDL·DML | [02](02_mysql) |
| 07.14 | SELECT·WHERE·ORDER BY / Python에서 MySQL 다루기 (PyMySQL) | [02](02_mysql) |
| 07.15 | 단일행 함수·GROUP BY / JOIN·서브쿼리 | [02](02_mysql) |
| 07.16 | LMS DB 설계 미니 실습 | [02](02_mysql) |
| 07.17 | VIEW, INDEX, 트랜잭션 | [02](02_mysql) |
| 07.21 | Sakila: 집합 연산, CASE 조건 집계, GROUP_CONCAT | [02](02_mysql) |
| 07.22 | BigQuery 시작 / Sakila 16문제 | [03](03_bigquery) · [02](02_mysql) |
| 07.24 | 윈도 함수 | [02](02_mysql) |
| 07.28 ~ 07.29 | MySQL 주가 데이터 BigQuery 이관, 등락률·이동평균, CTE | [03](03_bigquery) |
| 07.31 | 정규화 1 (1NF) | [02](02_mysql) |

</details>

<details>
<summary><b>8월</b> · 데이터 파이프라인 → Power BI → 팀 프로젝트 1</summary>

| 날짜 | 내용 | 폴더 |
|---|---|---|
| 08.03 | 정규화 2 (이상현상, 1NF → 3NF) | [02](02_mysql) |
| 08.04 | yfinance → MySQL → BigQuery / 판매 데이터 CSV → MySQL / ROLLUP·CUBE | [04](04_mysql-python-stock) · [05](05_sales-data-pipeline) · [03](03_bigquery) |
| 08.05 | QUALIFY, ARRAY·UNNEST·STRUCT | [03](03_bigquery) |
| 08.12 | Power BI 기초: MySQL 연결, 관계, 병합, DAX | [05](05_sales-data-pipeline) |
| 08.18 | 프로젝트 1: 2호선 역세권 거래 필터링 | [06](06_project1_subway-realestate) |
| 08.21 | 프로젝트 1: 부동산 × 지하철 결합 (pandas, MySQL) | [06](06_project1_subway-realestate) |
| 08.24 | 프로젝트 1: MySQL 정규화 DB, 분석 뷰, 상관계수 쿼리 | [06](06_project1_subway-realestate) |
| 08.28 | 프로젝트 1: Power BI DAX 측정값 24개 | [06](06_project1_subway-realestate) |

</details>

<details>
<summary><b>9월</b> · 프로젝트 1 마무리 → pandas → 시각화 → 통계</summary>

| 날짜 | 내용 | 폴더 |
|---|---|---|
| 09.04 | 프로젝트 1 최종 발표 (결과물은 09.08 업로드) | [06](06_project1_subway-realestate) |
| 09.08 ~ 09.09 | pandas Series, DataFrame 만들기와 선택 | [07](07_pandas) |
| 09.10 | DataFrame 필터링, 정렬, 새 열 | [07](07_pandas) |
| 09.11 | groupby, pivot_table, merge, concat | [07](07_pandas) |
| 09.14 | 결측치·중복 정제, apply·map, 문자열·날짜 | [07](07_pandas) |
| 09.16 | pandas 종합 실습 (판매 데이터) | [07](07_pandas) |
| 09.17 | 네트워크 분석 기초 (networkx) | [07](07_pandas) |
| 09.18 | 이상치 탐지 (IQR, Z-score, 스케일러) | [08](08_eda-visualization) |
| 09.21 | matplotlib·seaborn 시각화 | [08](08_eda-visualization) |
| 09.22 | 기술통계 | [09](09_statistics) |
| 09.29 | 확률분포, 중심극한정리 | [09](09_statistics) |

</details>

<details>
<summary><b>10월</b> · 가설검정 → scikit-learn → 머신러닝 실습</summary>

| 날짜 | 내용 | 폴더 |
|---|---|---|
| 10.06 | t검정 | [09](09_statistics) |
| 10.08 | 분산분석, 카이제곱 검정 | [09](09_statistics) |
| 10.13 | 상관분석, 단순 선형회귀 | [09](09_statistics) |
| 10.15 | scikit-learn 첫 회귀 모델, 교차검증 | [09](09_statistics) |
| 10.20 | scikit-learn 분류 기초 | [09](09_statistics) |
| 10.22 | 딥러닝 맛보기: SimpleRNN 주가 예측 | [10](10_machine-learning) |
| 10.26 ~ 10.28 | 회귀: 전처리, 모델 비교, 통계적 탐색 | [10](10_machine-learning) |
| 10.29 | 분류: LogisticRegression, 하이퍼파라미터 비교 | [10](10_machine-learning) |
| 10.30 | statsmodels OLS 회귀분석 | [10](10_machine-learning) |

</details>

<details>
<summary><b>11월 ~ 12월</b> · Kaggle 실전 → 팀 프로젝트 2 → Streamlit → PyTorch</summary>

| 날짜 | 내용 | 폴더 |
|---|---|---|
| 11.02 ~ 11.04 | Kaggle House Prices: 탐색, 결측·이상치, 전처리·학습 | [10](10_machine-learning) |
| 11.05 ~ 11.06 | Kaggle Spaceship Titanic: 탐색·학습, SQL EDA | [10](10_machine-learning) |
| 11.09 ~ 11.10 | 탐색·전처리 API 요약 | [10](10_machine-learning) |
| 11.13 | 프로젝트 2: SQL 데이터 탐색 (개인 분담 + 통합본) | [11](11_project2_fertility-kr-jp) |
| 11.27 | 프로젝트 2: 전처리·모델·예측·보고서 완료 | [11](11_project2_fertility-kr-jp) |
| 11.30 | Streamlit 기초: 위젯, 레이아웃, session_state | [12](12_streamlit) |
| 12.03 | Streamlit: 캐시, 필터, KPI, 차트 | [12](12_streamlit) |
| 12.08 | Streamlit × BigQuery 이커머스 대시보드 | [12](12_streamlit) |
| 12.09 | PyTorch 대비 파이썬 문법 1 | [13](13_pytorch-prep) |
| 12.10 | PyTorch 대비 파이썬 문법 2 | [13](13_pytorch-prep) |
| 12.11 | 프로젝트 2: 결과 보고서·대시보드 제출 (J4 팀) | [11](11_project2_fertility-kr-jp) |
| 12.14 | Layer 클래스를 조합해 모델 만들기 | [13](13_pytorch-prep) |
| 12.15 | with 문, 이터레이터, 제너레이터, 데코레이터 | [13](13_pytorch-prep) |
| 12.16 | PyTorch Tensor 생성·인덱싱·연산 | [14](14_pytorch-basics) |
| 12.17 | nn.Linear 선형회귀, 키-체중 예측 과제 | [14](14_pytorch-basics) |

</details>

## 자료 구분
각 폴더 README의 **구분** 열에 아래처럼 표시했습니다.

| 구분 | 뜻 |
|---|---|
| 수업 코드 | 수업 시간에 작성하거나 강사님이 공유한 코드를 직접 실행하며 정리한 것 |
| 실습 | 수업 실습·과제를 하면서 직접 작성한 SQL·코드 |
| 복습 노트 / 연습 노트 | 그날 수업 자료가 남아 있지 않아서, 강의 흐름에 맞춰 다시 정리한 노트 |

## 정리 원칙
- 커밋 날짜는 수업·실습 날짜에 맞췄습니다. 커밋 기록만 따라가도 진도를 볼 수 있습니다.
- 노트북은 실행 결과까지 저장했고, SQL 파일은 MySQL 8.0에서 처음부터 끝까지 실행해 확인했습니다.
- DB 비밀번호와 클라우드 키는 `.env`, `secrets.toml`로 분리하고 저장소에 올리지 않았습니다. 예시 파일(`*.example`)만 넣었습니다.
- Kaggle 데이터와 프로젝트 원본 데이터는 이용 약관과 용량 때문에 포함하지 않았습니다.
