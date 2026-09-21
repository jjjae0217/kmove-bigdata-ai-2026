# 08. 이상치 탐지와 데이터 시각화

**기간** 2026.09.18 ~ 09.21 · **도구** pandas, scikit-learn, matplotlib, seaborn

| 날짜 | 파일 | 내용 | 구분 |
|---|---|---|---|
| 09.18 | `2026-09-18_outlier_detection.ipynb` | 수업 데이터로 IQR·Z-score 이상치 판정, 박스플롯, `StandardScaler`·`RobustScaler`, 제거와 capping 비교 | 수업 데이터로 정리 |
| 09.21 | `boston_housing_eda.py` | Boston Housing: 히스토그램·박스플롯 2×3 배치, 집값 등급별 비교, `scatter_matrix`, 상관행렬, `pairplot` | 수업 코드 |
| 09.21 | `tips_seaborn.py` | seaborn tips: `histplot`+KDE, `regplot`, `jointplot`, `violinplot` | 수업 코드 |

## 정리
- 데이터가 적으면 이상치가 평균과 표준편차를 끌어당겨서 Z-score로는 잘 안 잡힌다. 이럴 때는 IQR이 더 안정적이다.
- `fig.add_subplot(2, 3, i)`로 칸을 나눠 같은 형식의 그래프를 반복문으로 그리면 코드가 짧아진다.
- 한글이 깨질 때는 `plt.rcParams['font.family'] = 'Malgun Gothic'`, 마이너스 기호는 `axes.unicode_minus = False`.
