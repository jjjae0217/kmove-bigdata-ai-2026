-- =====================================================================
-- Sakila DB 윈도우 함수 실습 (MySQL Workbench)
-- 날짜 : 2026-07-24
-- 주제 : SUM/AVG OVER, PARTITION BY, ROWS BETWEEN 프레임, CTE vs 서브쿼리
-- =====================================================================
USE sakila;


-- ---------------------------------------------------------------------
-- 문제 1. 고객별 최근 3번 결제금액 합계 (현재 결제 포함)
--   sakila 테이블명은 payment(단수). payments로 쓰면 Error 1146
-- ---------------------------------------------------------------------
SELECT
    customer_id,
    payment_date,
    amount,
    SUM(amount) OVER (
        PARTITION BY customer_id                     -- 고객별로
        ORDER BY payment_date                        -- 결제일 순서대로
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW     -- 직전 2건 + 현재 = 최근 3건
    ) AS last_3_amount_sum
FROM payment
ORDER BY customer_id, payment_date;


-- ---------------------------------------------------------------------
-- 문제 2. 카테고리별 영화 길이 누적 평균 (짧은 순)
--   category → film_category → film
-- ---------------------------------------------------------------------
-- (1) JOIN 후 바로 윈도우 함수
SELECT
    c.name   AS category_name,
    f.title  AS film_title,
    f.length AS film_length,
    AVG(f.length) OVER (
        PARTITION BY c.category_id
        ORDER BY f.length
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW   -- 처음 ~ 현재 행
    ) AS cumulative_avg_length
FROM category c
JOIN film_category fc ON c.category_id = fc.category_id
JOIN film f           ON fc.film_id = f.film_id
ORDER BY c.name, f.length;

-- (2) CTE로 JOIN 결과를 먼저 만들고 윈도우 함수 적용
WITH film_with_category AS (
    SELECT c.name AS category_name, f.title, f.length
    FROM category c
    INNER JOIN film_category fc ON c.category_id = fc.category_id
    INNER JOIN film f           ON fc.film_id = f.film_id
)
SELECT
    category_name,
    title,
    length,
    AVG(length) OVER (
        PARTITION BY category_name
        ORDER BY length
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_avg_length
FROM film_with_category
ORDER BY category_name, length;


-- ---------------------------------------------------------------------
-- 문제 3. 직원별 최근 5일 평균 매출
--   하루 매출을 GROUP BY로 먼저 구한 뒤 윈도우 함수 적용
-- ---------------------------------------------------------------------
-- (1) 서브쿼리 버전
SELECT
    staff_id,
    sales_date,
    daily_amount,
    AVG(daily_amount) OVER (
        PARTITION BY staff_id
        ORDER BY sales_date
        ROWS BETWEEN 4 PRECEDING AND CURRENT ROW     -- 직전 4일 + 오늘 = 최근 5일
    ) AS recent_5day_avg
FROM (
    SELECT
        staff_id,
        DATE(payment_date) AS sales_date,
        SUM(amount)        AS daily_amount
    FROM payment
    GROUP BY staff_id, DATE(payment_date)
) AS daily_sales
ORDER BY staff_id, sales_date;

-- (2) CTE 두 단계 + 직원별로 최근 5일 평균이 가장 컸던 값
--   MySQL 기본 설정에서 큰따옴표는 문자열 → 한글 별칭은 따옴표 없이 사용
WITH t1 AS (
    SELECT
        staff_id,
        DATE(payment_date) AS 날짜,
        SUM(amount)        AS 하루총매출액
    FROM payment
    GROUP BY staff_id, DATE(payment_date)
),
t2 AS (
    SELECT
        staff_id,
        날짜,
        하루총매출액,
        AVG(하루총매출액) OVER (
            PARTITION BY staff_id
            ORDER BY 날짜
            ROWS BETWEEN 4 PRECEDING AND CURRENT ROW
        ) AS 최근5일평균
    FROM t1
)
SELECT staff_id, MAX(최근5일평균) AS 최대_최근5일평균
FROM t2
GROUP BY staff_id;
