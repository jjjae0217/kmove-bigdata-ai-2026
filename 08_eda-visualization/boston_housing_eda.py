"""
2026-09-21 | Boston Housing 데이터 시각화 탐색
- matplotlib Figure/Axes 구조로 여러 그래프 배치 (add_subplot)
- 히스토그램, 박스플롯, 등급(하·중·상)별 박스플롯
- scatter_matrix, 상관행렬, seaborn pairplot
"""
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
from pandas.plotting import scatter_matrix

# 차트에 한글 깨지지 않도록 차트 폰트변경
plt.rcParams['font.family'] = 'Malgun Gothic'
# 차트에 "-"문자 깨짐 방지
plt.rcParams['axes.unicode_minus'] = False

# ------------------------------------------------------------
# 1. 데이터 불러오기와 기본 탐색
# ------------------------------------------------------------
url = "https://raw.githubusercontent.com/selva86/datasets/master/BostonHousing.csv"
df = pd.read_csv(url)

print(df.shape)              # 데이터 크기
df.info()                    # 정보
print(df.describe())         # 기술통계
print(df.isnull().sum())     # 결측치
print(df.columns)            # 변수명

# 필요한 변수만 선택
df2 = df[["crim", "rm", "dis", "tax", "medv"]].copy()

# ------------------------------------------------------------
# 2. medv(주택가격) 기준 등급 만들기
# ------------------------------------------------------------
df2["grade"] = "하"                          # 기본값
df2.loc[df2["medv"] >= 17, "grade"] = "중"   # 17 이상이면 중
df2.loc[df2["medv"] >= 25, "grade"] = "상"   # 25 이상이면 상
df2["grade"] = df2["grade"].astype("category")
print(df2.grade.value_counts())

cols = ["crim", "rm", "dis", "tax", "medv"]
labels = {"crim": "Crime Rate", "rm": "Average Rooms", "dis": "Distance",
          "tax": "Tax Rate", "medv": "House Value"}

# ------------------------------------------------------------
# 3. 변수별 히스토그램 (2행 3열)
# ------------------------------------------------------------
fig = plt.figure(figsize=(12, 7))
for i, col in enumerate(cols, start=1):
    ax = fig.add_subplot(2, 3, i)
    ax.hist(df2[col])
    ax.set_title(col.upper())
    ax.set_xlabel(labels[col])
    ax.set_ylabel("Frequency")
plt.tight_layout()
plt.show()

# ------------------------------------------------------------
# 4. 변수별 박스플롯
# ------------------------------------------------------------
fig = plt.figure(figsize=(12, 7))
for i, col in enumerate(cols, start=1):
    ax = fig.add_subplot(2, 3, i)
    ax.boxplot(df2[col])
    ax.set_title(col.upper())
    ax.set_ylabel(labels[col])
plt.tight_layout()
plt.show()

# ------------------------------------------------------------
# 5. 등급(하·중·상)별 박스플롯
# ------------------------------------------------------------
low = df2[df2["grade"] == "하"]
middle = df2[df2["grade"] == "중"]
high = df2[df2["grade"] == "상"]

fig = plt.figure(figsize=(14, 8))
for i, col in enumerate(cols, start=1):
    ax = fig.add_subplot(2, 3, i)
    ax.boxplot([low[col], middle[col], high[col]])
    ax.set_title(col.upper())
    ax.set_xticklabels(["하", "중", "상"])
    ax.set_ylabel(labels[col])
plt.tight_layout()
plt.show()

# ------------------------------------------------------------
# 6. 변수 간 관계: scatter_matrix, 상관행렬, pairplot
# ------------------------------------------------------------
# 5개 변수이므로 5 × 5 = 25개의 그래프
# 대각선: 각 변수의 히스토그램 / 대각선 이외: 두 변수 간 산점도
scatter_matrix(df2[cols], figsize=(12, 12), diagonal="hist")
plt.show()

corr = df2[cols].corr()
print(corr)

sns.pairplot(df2[cols + ["grade"]], hue="grade")
plt.show()
