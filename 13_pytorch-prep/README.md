# 13. PyTorch 수업 대비 파이썬 문법

**기간** 2026.12.09 ~ 12.15 · **도구** Python, Jupyter

딥러닝 수업에 들어가기 전에, PyTorch 코드에서 자주 나오는 파이썬 문법을 교재 목차 순서대로 직접 연습했습니다. 12.10에는 PyTorch 학습 루프와 같은 순서로 동작하는 순수 파이썬 선형회귀를 만들었고, 12.14~12.15에는 층 클래스를 조립해 모델을 만들고 `with` 문·이터레이터·데코레이터를 수업 코드로 다시 확인했습니다.

| 날짜 | 파일 | 내용 | 구분 |
|---|---|---|---|
| 12.09 | `2026-12-09_python_for_pytorch_1.ipynb` | f-string 학습 로그, 슬라이싱·언패킹, 설정 딕셔너리, `enumerate`·`zip` 배치 반복, 컴프리헨션, `*args`·`**kwargs`, import | 연습 노트 |
| 12.10 | `2026-12-10_python_for_pytorch_2.ipynb` | 상속과 `super()`, `__call__`, `__len__`·`__getitem__`(Dataset), 제너레이터(DataLoader), `with` 문, 데코레이터·타입 힌트, 경사하강법 학습 루프 | 연습 노트 |
| 12.14 | `2026-12-14_layer_composition.ipynb` | `Layer` 부모 클래스와 `Dense`·`ReLU`, 층을 조립한 `MyModel`, `Sequential` 흉내 | 수업 코드 |
| 12.15 | `2026-12-15_with_iter_decorator.ipynb` | `__enter__`·`__exit__`(no_grad 흉내), `__iter__`·`yield`, 배치 로더 제너레이터, 데코레이터 | 수업 코드 |

## 문법 ↔ PyTorch 대응
| 파이썬 문법 | PyTorch에서 |
|---|---|
| 상속, `super().__init__()` | `class Net(nn.Module)` |
| 층 클래스를 속성으로 넣고 `forward`에서 차례로 호출 | `self.fc1 = nn.Linear(...)`, `forward` |
| `__call__` | `model(x)` → `forward` |
| `__len__`, `__getitem__` | `Dataset` |
| 제너레이터, `zip(*batch)` | `DataLoader`, collate |
| `with` 문 | `torch.no_grad()` |
| 데코레이터 | `@torch.no_grad()` |
