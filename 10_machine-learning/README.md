# 10. 머신러닝 실습 (scikit-learn · Kaggle)

**기간** 2026.10.22 ~ 11.10 · **도구** pandas, scikit-learn, statsmodels, seaborn, MySQL

회귀·분류 모델을 "탐색 → 전처리 → 학습 → 평가 → 예측 저장" 순서로 반복해서 만들고, Kaggle 데이터로 실전처럼 연습했습니다.

| 날짜 | 폴더 / 파일 | 내용 |
|---|---|---|
| 10.22 | `01_deep-learning-intro/RNN_주가예측.ipynb` | yfinance 삼성전자 3년 주가, MinMaxScaler, Keras SimpleRNN으로 다음 날 종가 예측 |
| 10.26 | `02_regression/1026_회귀_가스사용량.ipynb` | 결측·음수 처리, OneHotEncoder, RandomForestRegressor, R²·RMSE, `joblib` 모델 저장 |
| 10.27 | `02_regression/1027_회귀_모델비교.ipynb` | RandomForest·SVR 등 여러 모델 비교, 결과 CSV 저장 |
| 10.28 | `02_regression/1028_회귀_통계적탐색.ipynb` | 피어슨 상관과 p-value로 변수 근거 확인, `SimpleImputer`, 반복문으로 다수 모델 비교 |
| 10.29 | `03_classification/1029_분류_기본.ipynb` | LogisticRegression 다중 분류, 하이퍼파라미터와 모델 파라미터 차이 |
| 10.29 | `03_classification/1029_분류_하이퍼파라미터비교.ipynb` | 학업 결과(졸업·중퇴·재학) 분류, RandomForest 하이퍼파라미터별 성능 비교 |
| 10.30 | `02_regression/1030_회귀분석_statsmodels.ipynb` | OLS 회귀분석: 공부·게임·수면 시간과 시험 점수, 계수와 p-value 해석 |
| 11.02 | `04_kaggle-house-prices/1102_탐색.ipynb` | 구조·자료형 확인, 목표 변수 분포 |
| 11.03 | `04_kaggle-house-prices/1103_결측치_이상치.ipynb` | 결측치·이상치 탐색(박스플롯), 상관 히트맵, RandomForest 첫 학습 |
| 11.04 | `04_kaggle-house-prices/1104_전처리_학습.ipynb` | 구조적 결측(시설 없음)은 None, 나머지는 대표값으로 대체, OneHotEncoder, RandomForest 학습 |
| 11.04 | `05_pandas-api/groupby_map_fillna.ipynb` | `groupby`·`map`·`fillna` 활용 (그룹별 대표값으로 결측 채우기) |
| 11.05 | `06_kaggle-spaceship-titanic/1105_탐색.ipynb` | 변수 설명, 분포·관계 시각화 |
| 11.05 | `06_kaggle-spaceship-titanic/1105_학습.ipynb` | 파생변수(그룹·객실 분리), 로지스틱·결정트리·랜덤포레스트 비교 |
| 11.06 | `06_kaggle-spaceship-titanic/spaceship_titanic_sql_eda.sql` | 같은 데이터를 MySQL로 탐색: 공백→NULL, 형 변환, 결측·분포·파생변수·X와 y의 관계 |
| 11.09 | `05_pandas-api/탐색_전처리_API_요약1.ipynb` | 열·행 선택, 결측치·이상치(IQR, Z-score) 탐색 문법 |
| 11.10 | `05_pandas-api/탐색_전처리_API_요약2.ipynb` | 조건 필터링, `query()`, `isna`·`dropna`·`fillna`, IQR |

## 데이터
- 회귀·분류 실습 데이터는 노트북 안에서 공개 URL로 바로 불러옵니다.
- Kaggle 데이터(House Prices, Spaceship Titanic)는 Kaggle 이용 약관 때문에 저장소에 넣지 않았습니다. 대회 페이지에서 `train.csv`, `test.csv`를 받아 노트북과 같은 폴더에 두면 실행됩니다.

## 참고
수업 시간에 강사님이 공유한 실습 노트북을 함께 실행하며 정리한 것입니다.
