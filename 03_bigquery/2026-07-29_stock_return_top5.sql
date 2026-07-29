-- =============================================================
-- 2026-07-29 | 주가 데이터 분석 (BigQuery 버전)
-- 프로젝트: k-move-1 / 데이터셋: stock
-- 내용: 최근 3개월 수익률 상위 5종목 (CTE 3단계), 이동평균
-- =============================================================

-- 1) 기업 목록 확인
SELECT * FROM `k-move-1.stock.company` LIMIT 1000;

-- 2) 최근 3개월 수익률 상위 5종목
--    tmp       : 기간의 시작일·종료일
--    start_tmp : 시작일 종가
--    end_tmp   : 종료일 종가
WITH tmp AS (
    SELECT
        MAX(trade_date) - INTERVAL 3 MONTH AS startday,
        MAX(trade_date) AS endday
    FROM stock.stock_price
),
start_tmp AS (
    SELECT sp.ticker, tmp.startday, sp.close_price AS scp
    FROM stock.stock_price sp
    INNER JOIN tmp
        ON sp.trade_date = tmp.startday
),
end_tmp AS (
    SELECT sp.ticker, tmp.endday, sp.close_price AS ecp
    FROM stock.stock_price sp
    INNER JOIN tmp
        ON sp.trade_date = tmp.endday
)
SELECT *, ROUND((ecp - scp) / scp * 100, 1) AS `수익율`
FROM start_tmp s
INNER JOIN end_tmp e
    ON s.ticker = e.ticker
ORDER BY `수익율` DESC
LIMIT 5;

-- 3) AAPL 이동평균 (5·20·60·120일)
SELECT
  sp.trade_date,
  CAST(sp.close_price AS FLOAT64) AS close_price,
  ROUND(AVG(CAST(sp.close_price AS FLOAT64)) OVER(PARTITION BY c.ticker ORDER BY sp.trade_date ROWS BETWEEN 4 PRECEDING AND CURRENT ROW), 2) avg5,
  ROUND(AVG(CAST(sp.close_price AS FLOAT64)) OVER(PARTITION BY c.ticker ORDER BY sp.trade_date ROWS BETWEEN 19 PRECEDING AND CURRENT ROW), 2) avg20,
  ROUND(AVG(CAST(sp.close_price AS FLOAT64)) OVER(PARTITION BY c.ticker ORDER BY sp.trade_date ROWS BETWEEN 59 PRECEDING AND CURRENT ROW), 2) avg60,
  ROUND(AVG(CAST(sp.close_price AS FLOAT64)) OVER(PARTITION BY c.ticker ORDER BY sp.trade_date ROWS BETWEEN 119 PRECEDING AND CURRENT ROW), 2) avg120
FROM stock.stock_price sp
INNER JOIN stock.company c ON sp.ticker = c.ticker
WHERE c.ticker = 'AAPL';
