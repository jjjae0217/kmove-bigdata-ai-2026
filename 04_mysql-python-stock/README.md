# 04. Python × MySQL 주가 데이터 수집과 분석

**날짜** 2026.08.04 · **도구** Python(yfinance, PyMySQL, SQLAlchemy, pandas-gbq), MySQL, BigQuery

야후 파이낸스에서 미국 빅테크 10개 종목의 주가를 받아 MySQL에 저장하고, 같은 데이터를 BigQuery(`k-move-1.stock`)로 올렸습니다.

```
yfinance ──▶ MySQL (company, stock_price) ──▶ BigQuery (k-move-1.stock)
```

| 파일 | 내용 |
|---|---|
| `연습.py` ~ `연습5.py` | `.env`로 DB 접속 정보를 분리하고, PyMySQL로 테이블 생성·조회·적재 연습 |
| `이후추가수집.py` | company 테이블의 종목마다 최근 1년 주가를 받아 `INSERT IGNORE`로 중복 없이 적재 |
| `데이터분석1.py` | 주가와 회사명을 조인해 최신 거래일 순으로 조회 |
| `bigquery.py` | MySQL 테이블을 DataFrame으로 읽어 BigQuery에 업로드 |

## 실행 방법
1. `.env.example`을 `.env`로 복사하고 MySQL 계정을 적습니다.
2. `pip install yfinance pymysql python-dotenv sqlalchemy pandas-gbq pydata-google-auth`
3. 순서대로 실행합니다.

> DB 비밀번호는 코드에 쓰지 않고 `.env`에서 읽습니다. `.env`는 저장소에 올리지 않습니다.
