-- =============================================================
-- 2026-08-04 | 다차원 집계: ROLLUP · CUBE · GROUPING SETS
-- 프로젝트: k-move-1 / 데이터셋: test (sales, pirate)
-- =============================================================

CREATE OR REPLACE TABLE `k-move-1.test.sales` (
    region STRING,
    product STRING,
    year INT64,
    amount INT64
);

SELECT * FROM `k-move-1.test.sales`;

-- 1) 기본 GROUP BY
SELECT region, SUM(amount) AS total_sales
FROM test.sales
GROUP BY region;

SELECT product, SUM(amount)
FROM test.sales
GROUP BY product;

SELECT region, product, SUM(amount)
FROM test.sales
GROUP BY region, product;

-- 2) ROLLUP: 소계와 총계
SELECT region, SUM(amount) AS sales
FROM test.sales
GROUP BY ROLLUP(region); -- 총계 조회

SELECT region, product, SUM(amount) AS sales
FROM test.sales
GROUP BY ROLLUP(region, product);
-- 1) region + product 집계
-- 2) region 집계
-- 3) 전체집계를 합친다.

-- 3) CUBE: 모든 조합의 집계
SELECT region, product, SUM(amount)
FROM test.sales
GROUP BY CUBE(region, product);
-- 1) region + product 집계
-- 2) product 집계
-- 3) region 집계
-- 4) 전체집계를 합친다.

-- 4) GROUPING SETS: 원하는 집계만 골라서
SELECT region, product, SUM(amount)
FROM test.sales
GROUP BY GROUPING SETS (region, product);
-- 1) product 집계
-- 2) region 집계

SELECT region, SUM(amount)
FROM test.sales
GROUP BY GROUPING SETS (region, ());

-- 5) GROUPING() 함수: ROLLUP이 만든 NULL과 원래 NULL 구분
CREATE OR REPLACE TABLE `k-move-1.test.pirate` (
    name STRING,
    gender STRING
);

SELECT gender, COUNT(*)
FROM test.pirate
GROUP BY ROLLUP(gender);

-- rollup/cube의 집계값을 구분하는 grouping()함수 사용
SELECT gender, COUNT(*), GROUPING(gender)
FROM test.pirate
GROUP BY ROLLUP(gender);

SELECT CASE WHEN gender IS NOT NULL THEN gender
            WHEN gender IS NULL AND GROUPING(gender) = 0 THEN 'null값'
            WHEN gender IS NULL AND GROUPING(gender) = 1 THEN '전체총계'
       END `성별`, -- BigQuery 별칭은 백틱 사용
       COUNT(*)
FROM test.pirate
GROUP BY ROLLUP(gender);
