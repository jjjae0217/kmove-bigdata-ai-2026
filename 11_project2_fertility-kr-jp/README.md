# 11. 팀 프로젝트 2 — 한국·일본 지역별 합계출산율 비교와 머신러닝 예측

**기간** 2026.11.11 ~ 11.27 · **팀원** 전정재, 한지용, 김주영(팀장), 권준
**도구** Python(pandas, scikit-learn, XGBoost, SHAP, statsmodels) · MySQL · Power BI · Excel

한국 17개 시도와 일본 47개 도도부현의 2000~2025년 자료를 하나의 패널로 만들어, 지역 출산율을 설명하는 요인을 찾고 2026년 지역별 출산율과 2030년까지의 국가 출산율을 예측했습니다.

![2025년 지역별 합계출산율](figures/fig02_regional_tfr_2025.png)

## 진행 과정

| 단계 | 내용 | 결과물 |
|---|---|---|
| 수집 | KOSIS 통계표 13개, 일본 e-Stat 대시보드 API 지표 25개, World Bank API | `raw/` |
| 전처리 | 지역 코드 통일, 소득을 '전국=1' 비율로 변환해 화폐 단위 제거, 인구밀도 로그 선형 보간, 두 나라 공통 변수 7개 선정 | `data/`, `scripts/01_preprocess.py` |
| SQL 탐색 | 4명이 12개 장을 나눠 구조·분포·품질·관계를 확인하고 통합본으로 합침 | `sql/eda_sql/` |
| 모델 A (요인 분석) | 선형회귀·랜덤포레스트·XGBoost 비교, 지역 그룹 5-Fold와 시간 분할로 검증, SHAP 해석 | `results/`, `figures/` |
| 모델 B (내년 예측) | 올해 값으로 내년 출산율 변화량 예측, 2022~2025년 백테스트 | `results/model_B_*` |
| 국가 시계열 | ETS·ARIMA로 2026~2030년 국가 출산율 예측 | `results/forecast_national_*` |
| 결과 정리 | Word 보고서 18쪽, Power BI 대시보드 3페이지, HTML 대시보드, 분석 노트북 | `한일출산율_보고서.docx`, `한일출산율_대시보드.html`, `notebooks/` |

## 주요 결과
- **지역 요인**: 같은 XGBoost라도 한국만 학습하면 R² 0.66, 두 나라를 합쳐 학습하면 한국 지역에서 R² 0.71로 더 잘 맞았습니다.
- **중요 변수(SHAP)**: 한국은 조혼인율(27%)·여성 초혼연령(27%)·인구밀도(24%)처럼 결혼과 도시화가 중심입니다. 일본은 65세 이상 비율(21%)·보육시설(19%)·조혼인율(17%)이 고르게 작용합니다.
- **내년 예측**: 2022~2025년 백테스트에서 XGBoost 오차(RMSE 0.045)가 "올해 값 그대로" 예측(0.055)보다 약 19% 작았습니다.
- **2026년 전망**: 한국 0.80(80% 구간 0.76~0.87), 일본 1.11. 한국은 17개 시도 중 10곳이 오르고, 일본은 47곳 모두 내려갈 것으로 나왔습니다.

| 변수 중요도(SHAP) | 내년 예측 백테스트 |
|---|---|
| ![SHAP](figures/fig07_shap_importance.png) | ![backtest](figures/fig10_backtest.png) |

> 변수 중요도는 상관관계이지 인과관계가 아닙니다. 또 지역 평균끼리의 관계라 개인 단위로 해석하지 않습니다.

## HTML 대시보드
`한일출산율_대시보드.html`을 내려받아 브라우저로 열면 Power BI 없이도 결과를 볼 수 있습니다. `powerbi/` 폴더의 표를 그대로 넣어 만들었고, 탭 3개로 나뉩니다.

| 탭 | 내용 |
|---|---|
| 개요 | 1960~2030년 국가 출산율 추이와 전망(80% 구간), 2025년 지역별 순위, 한국 연령별 출산율 변화 |
| 지역 요인 | 두 나라의 SHAP 비중과 상관계수 비교, 변수·연도를 바꿔 보는 지역별 산점도 |
| 머신러닝 예측 | 모델 A 검증 성능, 모델 B 연도별·지역별 백테스트, 2026년 지역별 예측 |

## 폴더 구성
```
raw/          원자료 17개 (KOSIS, e-Stat, World Bank)
data/         전처리 결과: 지역×연도 패널, 국가 시계열, 지역 마스터
scripts/      01 전처리 → 02 모델·SHAP·예측 → 03~07 보고서·DB·노트북·기획서 생성
sql/          fertility_db.sql (MySQL DB 구축 + 분석 쿼리), eda_sql/ (SQL 탐색 개인 4개 + 통합본)
notebooks/    전처리부터 예측까지 한 번에 보는 분석 노트북
results/      모델 성능, 변수 중요도, 백테스트, 예측 결과
figures/      보고서 그림 13개
powerbi/      Power BI 대시보드용 테이블
한일출산율_대시보드.html   브라우저에서 바로 여는 결과 대시보드
```

## 실행 순서
```bash
pip install pandas numpy scikit-learn xgboost shap statsmodels matplotlib
python scripts/01_preprocess.py   # raw → data
python scripts/02_model.py        # data → results, figures
```
MySQL Workbench에서는 `sql/fertility_db.sql`을 먼저 실행한 뒤 `sql/eda_sql/`의 파일을 실행합니다.
