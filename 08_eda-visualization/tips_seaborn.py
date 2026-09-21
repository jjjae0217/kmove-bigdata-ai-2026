"""
2026-09-21 | seaborn tips 데이터로 분포와 관계 그리기
- histplot(+KDE), regplot(회귀선), jointplot, violinplot
"""
import matplotlib.pyplot as plt
import seaborn as sns

tips = sns.load_dataset("tips")
print(tips.head())

# 1) 총 결제금액 분포: 히스토그램 + KDE
fig = plt.figure(figsize=(8, 5))
axes1 = fig.add_subplot(1, 1, 1)
sns.histplot(data=tips, x="total_bill", bins=10, kde=True, ax=axes1)
axes1.set_title("Total Bill Distribution")
axes1.set_xlabel("Total Bill")
axes1.set_ylabel("Frequency")
fig.tight_layout()
plt.show()

# 2) 결제금액과 팁: 산점도 + 회귀선
#    ci=None → 회귀선 주변 신뢰구간 표시 안 함
fig = plt.figure(figsize=(8, 5))
axes1 = fig.add_subplot(1, 1, 1)
sns.regplot(data=tips, x="total_bill", y="tip", ax=axes1, ci=None)
axes1.set_title("Total Bill vs Tip")
axes1.set_xlabel("Total Bill")
axes1.set_ylabel("Tip")
fig.tight_layout()
plt.show()

# 3) jointplot: 두 변수의 관계(가운데)와 각 변수의 분포(위·오른쪽)를 한 번에
sns.jointplot(data=tips, x="total_bill", y="tip")
plt.show()

# 4) 팁 분포를 바이올린 형태로
fig = plt.figure(figsize=(8, 5))
axes1 = fig.add_subplot(1, 1, 1)
sns.violinplot(data=tips, y="tip", ax=axes1)
axes1.set_title("Tip Violin Plot")
axes1.set_ylabel("Tip")
fig.tight_layout()
plt.show()
