# 09. 통계 분석과 scikit-learn 입문

**기간** 2026.09.22 ~ 10.20 · **도구** scipy, statsmodels, scikit-learn, seaborn

10월 말 머신러닝 실습에서 상관·p-value로 변수를 고르고 모델을 비교하기 전에, 그 바탕이 되는 통계와 scikit-learn 기본 흐름을 정리했습니다.

| 날짜 | 파일 | 내용 | 구분 |
|---|---|---|---|
| 09.22 | `2026-09-22_descriptive_statistics.ipynb` | 평균·중앙값·절사평균, 분산·IQR·변동계수, 왜도·첨도, 그룹별 요약 | 복습 노트 |
| 09.29 | `2026-09-29_probability_distributions.ipynb` | 정규분포 확률·분위수, 표준화, 이항분포, 중심극한정리 시뮬레이션, 신뢰구간 | 복습 노트 |
| 10.06 | `2026-10-06_hypothesis_test_ttest.ipynb` | 일표본·독립·대응 t검정, 정규성(Shapiro)·등분산(Levene) 확인, Mann-Whitney U | 복습 노트 |
| 10.08 | `2026-10-08_anova_chisquare.ipynb` | 일원 분산분석과 Tukey 사후검정, 카이제곱 독립성 검정 | 복습 노트 |
| 10.13 | `2026-10-13_correlation_regression.ipynb` | Pearson·Spearman 상관과 p-value, 단순 선형회귀, 잔차 확인 | 복습 노트 |
| 10.15 | `2026-10-15_sklearn_first_regression.ipynb` | train/test 분리, `LinearRegression`, MAE·RMSE·R², 교차검증 | 복습 노트 |
| 10.20 | `2026-10-20_sklearn_classification_intro.ipynb` | KNN·결정트리, 스케일링 효과, `classification_report`, 혼동행렬, 파이프라인 | 복습 노트 |

## 어떤 검정을 쓸까
| 비교 대상 | 검정 |
|---|---|
| 숫자 × 범주 2개 | t검정 (정규성이 깨지면 Mann-Whitney U) |
| 숫자 × 범주 3개 이상 | 분산분석 → 사후검정 |
| 범주 × 범주 | 카이제곱 |
| 숫자 × 숫자 | 상관분석, 회귀 |
