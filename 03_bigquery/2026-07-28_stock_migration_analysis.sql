-- =============================================================
-- 2026-07-28 | MySQL stock DB → BigQuery 마이그레이션과 주가 분석
-- 프로젝트: k-move-1 / 데이터셋: stock (company, stock_price)
-- 내용: 문자열로 들어온 가격 컬럼 형 변환, ticker 컬럼 추가,
--       전일 대비 등락률(LAG), 이동평균(5·20·60·120일) 윈도 함수
-- =============================================================

-- 1) 테이블 건수 확인
SELECT COUNT(*) AS cnt FROM stock.company;
SELECT COUNT(*) AS cnt FROM stock.stock_price;

-- 2) 컬럼 자료형 확인 (가격 컬럼이 문자열로 들어온 것을 확인)
SELECT
  column_name,
  data_type
FROM `stock.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'stock_price';

-- 3) 종목별 주가 추이와 전일 대비 등락률
--    가격이 STRING이라 SAFE_CAST로 FLOAT64 변환 후 계산
SELECT
    c.ticker,
    c.company_name,
    p.trade_date,
    SAFE_CAST(p.close_price AS FLOAT64) AS close_price,
    LAG(SAFE_CAST(p.close_price AS FLOAT64)) OVER (
        PARTITION BY p.company_id ORDER BY p.trade_date
    ) AS prev_close,
    ROUND(
        (SAFE_CAST(p.close_price AS FLOAT64) - LAG(SAFE_CAST(p.close_price AS FLOAT64)) OVER (
            PARTITION BY p.company_id ORDER BY p.trade_date
        )) / LAG(SAFE_CAST(p.close_price AS FLOAT64)) OVER (
            PARTITION BY p.company_id ORDER BY p.trade_date
        ) * 100,
        2
    ) AS change_pct
FROM stock.stock_price p
JOIN stock.company c ON c.company_id = p.company_id
ORDER BY c.ticker, p.trade_date;

-- 4) stock_price에 ticker 컬럼을 붙여 테이블 재생성 (company와 ticker로 조인하기 위함)
CREATE OR REPLACE TABLE stock.stock_price AS
SELECT
    sp.price_id,
    sp.company_id,
    c.ticker,
    sp.trade_date,
    sp.open_price,
    sp.high_price,
    sp.low_price,
    sp.close_price,
    sp.adj_close_price,
    sp.volume,
    sp.created_at
FROM stock.stock_price sp
JOIN stock.company c
    ON sp.company_id = c.company_id;

-- 5) 재생성 결과 확인
SELECT ticker, company_id, trade_date, close_price
FROM stock.stock_price
LIMIT 10;

SELECT ticker, COUNT(*)
FROM stock.stock_price
GROUP BY ticker;

-- 6) AAPL 이동평균 (5·20·60·120일)
SELECT
    sp.trade_date,
    CAST(sp.close_price AS FLOAT64) AS close_price,
    ROUND(AVG(CAST(sp.close_price AS FLOAT64)) OVER(
        PARTITION BY c.ticker ORDER BY sp.trade_date
        ROWS BETWEEN 4 PRECEDING AND CURRENT ROW), 2) AS avg5,
    ROUND(AVG(CAST(sp.close_price AS FLOAT64)) OVER(
        PARTITION BY c.ticker ORDER BY sp.trade_date
        ROWS BETWEEN 19 PRECEDING AND CURRENT ROW), 2) AS avg20,
    ROUND(AVG(CAST(sp.close_price AS FLOAT64)) OVER(
        PARTITION BY c.ticker ORDER BY sp.trade_date
        ROWS BETWEEN 59 PRECEDING AND CURRENT ROW), 2) AS avg60,
    ROUND(AVG(CAST(sp.close_price AS FLOAT64)) OVER(
        PARTITION BY c.ticker ORDER BY sp.trade_date
        ROWS BETWEEN 119 PRECEDING AND CURRENT ROW), 2) AS avg120
FROM `stock.stock_price` sp
INNER JOIN `stock.company` c
    ON sp.ticker = c.ticker
WHERE c.ticker = 'AAPL'
ORDER BY sp.trade_date;

-- 7) 공개 데이터셋 탐색: thelook 이커머스
SELECT DISTINCT country
FROM `bigquery-public-data.thelook_ecommerce.users`;

SELECT DISTINCT category
FROM `bigquery-public-data.thelook_ecommerce.products`;
