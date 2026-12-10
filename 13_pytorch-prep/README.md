# 13. PyTorch 수업 대비 파이썬 문법

**기간** 2026.12.09 ~ 12.10 · **도구** Python, Jupyter

딥러닝 수업에 들어가기 전에, PyTorch 코드에서 자주 나오는 파이썬 문법을 교재 목차 순서대로 직접 연습했습니다. 마지막에는 PyTorch 학습 루프와 같은 순서로 동작하는 순수 파이썬 선형회귀를 만들었습니다.

| 날짜 | 파일 | 내용 | 구분 |
|---|---|---|---|
| 12.09 | `2026-12-09_python_for_pytorch_1.ipynb` | f-string 학습 로그, 슬라이싱·언패킹, 설정 딕셔너리, `enumerate`·`zip` 배치 반복, 컴프리헨션, `*args`·`**kwargs`, import | 연습 노트 |
| 12.10 | `2026-12-10_python_for_pytorch_2.ipynb` | 상속과 `super()`, `__call__`, `__len__`·`__getitem__`(Dataset), 제너레이터(DataLoader), `with` 문, 데코레이터·타입 힌트, 경사하강법 학습 루프 | 연습 노트 |

## 문법 ↔ PyTorch 대응
| 파이썬 문법 | PyTorch에서 |
|---|---|
| 상속, `super().__init__()` | `class Net(nn.Module)` |
| `__call__` | `model(x)` → `forward` |
| `__len__`, `__getitem__` | `Dataset` |
| 제너레이터, `zip(*batch)` | `DataLoader`, collate |
| `with` 문 | `torch.no_grad()` |
| 데코레이터 | `@torch.no_grad()` |
