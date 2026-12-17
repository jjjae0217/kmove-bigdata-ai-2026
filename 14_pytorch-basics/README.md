# 14. PyTorch 기초

**기간** 2026.12.16 ~ 12.17 · **도구** PyTorch, NumPy, Matplotlib, Jupyter

PyTorch의 기본 자료구조인 Tensor를 만들고 다루는 법을 익힌 뒤, `nn.Linear`로 첫 선형회귀 모델을 학습했습니다.
12.17 과제에서는 키로 체중을 예측하는 모델을 만들고 학습·테스트 손실과 예측 결과를 그래프로 확인했습니다.

| 날짜 | 파일 | 내용 | 구분 |
|---|---|---|---|
| 12.16 | `2026-12-16_tensor_basics.ipynb` | Tensor 차원·생성·속성(shape, dtype, device), NumPy 변환, `rand`·`randn`, 인덱싱·슬라이싱, 요소별 곱셈과 행렬곱, `view`·`reshape`, `cat`, 확인 문제, 학생 성적 분석 과제 | 실습 |
| 12.17 | `2026-12-17_linear_regression_nn_linear.ipynb` | y = 2x + 1 데이터로 `nn.Linear(1, 1)` 학습, `MSELoss`·`SGD`, 학습·검증 손실과 w·b 변화 기록 | 수업 코드 |
| 12.17 | `2026-12-17_assignment_height_weight.ipynb` | 키 → 체중 예측 과제: 80/20 분할, 키 표준화, 에폭별 손실, 실제 vs 예측 그래프, 170cm 예측(59.6kg) | 실습 |

`data/height_weight.csv`는 과제용으로 수업 Slack에 공유된 데이터(100행)입니다.

## PyTorch 학습 순서
```
데이터 → 모델(nn.Linear) → 손실 함수(nn.MSELoss) → 옵티마이저(torch.optim.SGD)
반복: 예측 → 손실 → optimizer.zero_grad() → loss.backward() → optimizer.step()
검증: model.eval() + with torch.no_grad()
```
