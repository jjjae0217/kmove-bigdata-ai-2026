-- =====================================================================
-- Sakila DB 실습 16문제 (MySQL Workbench)
-- 날짜 : 2026-07-22
-- 주제 : JOIN, GROUP BY / HAVING, CASE, UNION, 서브쿼리(파생 테이블), GROUP_CONCAT
-- =====================================================================
USE sakila;


-- ---------------------------------------------------------------------
-- 1. 영화가 하나도 없는 카테고리
-- ---------------------------------------------------------------------
SELECT c.category_id, c.name
FROM category AS c                                 -- 카테고리 테이블 기준
LEFT JOIN film_category AS fc                      -- 영화-카테고리 매핑 테이블을 LEFT JOIN
  ON c.category_id = fc.category_id                -- 카테고리 ID로 연결
WHERE fc.film_id IS NULL;                          -- 매칭되는 영화가 없는(NULL) 카테고리만


-- ---------------------------------------------------------------------
-- 2. 평균 길이가 120분 이상인 카테고리 (HAVING)
-- ---------------------------------------------------------------------
SELECT
  c.name        AS category_name,
  AVG(f.length) AS avg_length
FROM category AS c                                 -- 카테고리 테이블 기준
JOIN film_category AS fc                           -- 영화-카테고리 매핑 JOIN
  ON c.category_id = fc.category_id
JOIN film AS f                                     -- 영화 테이블 JOIN
  ON fc.film_id = f.film_id
GROUP BY c.name                                    -- 카테고리별로 묶기
HAVING AVG(f.length) >= 120;                       -- 집계 결과에 조건 → WHERE가 아니라 HAVING


-- ---------------------------------------------------------------------
-- 3. 장르별 영화 수 → 많음(50편 이상) / 보통(30~49편) / 적음(30편 미만)
-- ---------------------------------------------------------------------
SELECT
  c.name           AS category_name,
  COUNT(f.film_id) AS film_count,
  CASE
    WHEN COUNT(f.film_id) >= 50 THEN '많음'
    WHEN COUNT(f.film_id) >= 30 THEN '보통'        -- 50 미만이면서 30 이상
    ELSE '적음'
  END              AS film_count_level
FROM category AS c
JOIN film_category AS fc ON c.category_id = fc.category_id
JOIN film AS f           ON fc.film_id = f.film_id
GROUP BY c.name
ORDER BY film_count DESC;


-- ---------------------------------------------------------------------
-- 4. 30편 이상 출연한 배우 (출연 영화 수 내림차순)
-- ---------------------------------------------------------------------
SELECT
  CONCAT(a.first_name, ' ', a.last_name) AS actor_name,   -- 이름 + 성
  COUNT(fa.film_id)                      AS film_count
FROM actor AS a
JOIN film_actor AS fa ON a.actor_id = fa.actor_id
GROUP BY a.actor_id, a.first_name, a.last_name             -- strict 모드: SELECT 컬럼도 함께
HAVING COUNT(fa.film_id) >= 30
ORDER BY film_count DESC;


-- ---------------------------------------------------------------------
-- 5. 30회 이상 대여한 고객 (대여 횟수 내림차순)
-- ---------------------------------------------------------------------
SELECT
  CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
  COUNT(r.rental_id)                     AS rental_count
FROM customer AS c
JOIN rental AS r ON c.customer_id = r.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(r.rental_id) >= 30
ORDER BY rental_count DESC;


-- ---------------------------------------------------------------------
-- 6. 평균보다 많이 대여된 영화 (film → inventory → rental, 서브쿼리)
-- ---------------------------------------------------------------------
SELECT
  f.title            AS film_title,
  COUNT(r.rental_id) AS rental_count
FROM film AS f
JOIN inventory AS i ON f.film_id = i.film_id               -- 영화는 재고를 거쳐 대여와 연결
JOIN rental AS r    ON i.inventory_id = r.inventory_id
GROUP BY f.film_id, f.title
HAVING COUNT(r.rental_id) > (
  SELECT AVG(rental_count)                                  -- AVG(COUNT())는 바로 못 쓰므로
  FROM (                                                    -- 영화별 대여 횟수를 먼저 집계한 뒤 평균
    SELECT COUNT(r2.rental_id) AS rental_count
    FROM film AS f2
    JOIN inventory AS i2 ON f2.film_id = i2.film_id
    JOIN rental AS r2    ON i2.inventory_id = r2.inventory_id
    GROUP BY f2.film_id
  ) AS film_rental_counts
)
ORDER BY rental_count DESC;


-- ---------------------------------------------------------------------
-- 7. Action 또는 Comedy 영화 (UNION, 중복 제거)
-- ---------------------------------------------------------------------
SELECT f.title AS film_title, c.name AS category_name
FROM film AS f
JOIN film_category AS fc ON f.film_id = fc.film_id
JOIN category AS c       ON fc.category_id = c.category_id
WHERE c.name = 'Action'

UNION                                                      -- UNION ALL과 달리 완전히 같은 행은 한 번만

SELECT f.title, c.name
FROM film AS f
JOIN film_category AS fc ON f.film_id = fc.film_id
JOIN category AS c       ON fc.category_id = c.category_id
WHERE c.name = 'Comedy';


-- ---------------------------------------------------------------------
-- 8. 배우가 10명 이상 출연한 영화
-- ---------------------------------------------------------------------
SELECT
  f.title            AS film_title,
  COUNT(fa.actor_id) AS actor_count
FROM film AS f
JOIN film_actor AS fa ON f.film_id = fa.film_id
GROUP BY f.film_id, f.title
HAVING COUNT(fa.actor_id) >= 10
ORDER BY actor_count DESC;


-- ---------------------------------------------------------------------
-- 9. 국가별 고객 수 (country → city → address → customer)
-- ---------------------------------------------------------------------
SELECT
  co.country             AS country_name,
  COUNT(cu.customer_id)  AS customer_count
FROM country AS co
JOIN city AS ci     ON co.country_id = ci.country_id
JOIN address AS a   ON ci.city_id = a.city_id
JOIN customer AS cu ON a.address_id = cu.address_id
GROUP BY co.country_id, co.country
ORDER BY customer_count DESC;


-- ---------------------------------------------------------------------
-- 10. 고객이 5명 이상인 도시
-- ---------------------------------------------------------------------
SELECT
  ci.city               AS city_name,
  COUNT(cu.customer_id) AS customer_count
FROM city AS ci
JOIN address AS a   ON ci.city_id = a.city_id
JOIN customer AS cu ON a.address_id = cu.address_id
GROUP BY ci.city_id, ci.city
HAVING COUNT(cu.customer_id) >= 5
ORDER BY customer_count DESC;


-- ---------------------------------------------------------------------
-- 11. 국가별 도시당 평균 고객 수 (도시별 집계 → 국가별 평균)
-- ---------------------------------------------------------------------
SELECT
  country_name,
  AVG(customer_count) AS avg_customer_per_city
FROM (
  SELECT
    co.country            AS country_name,
    ci.city_id,
    COUNT(cu.customer_id) AS customer_count            -- 1단계: 도시별 고객 수
  FROM country AS co
  JOIN city AS ci     ON co.country_id = ci.country_id
  JOIN address AS a   ON ci.city_id = a.city_id
  JOIN customer AS cu ON a.address_id = cu.address_id
  GROUP BY co.country_id, co.country, ci.city_id
) AS city_customer_counts
GROUP BY country_name                                  -- 2단계: 국가별 평균
ORDER BY avg_customer_per_city DESC;


-- ---------------------------------------------------------------------
-- 12. 국가별 주소 개수
-- ---------------------------------------------------------------------
SELECT
  co.country          AS country_name,
  COUNT(a.address_id) AS address_count
FROM country AS co
JOIN city AS ci   ON co.country_id = ci.country_id
JOIN address AS a ON ci.city_id = a.city_id
GROUP BY co.country_id, co.country
ORDER BY address_count DESC;


-- ---------------------------------------------------------------------
-- 13. 국가별 도시 수 + 고객 수 (다중 집계)
-- ---------------------------------------------------------------------
SELECT
  co.country                     AS country_name,
  COUNT(DISTINCT ci.city_id)     AS city_count,       -- JOIN으로 행이 늘어나므로 DISTINCT
  COUNT(DISTINCT cu.customer_id) AS customer_count
FROM country AS co
JOIN city AS ci     ON co.country_id = ci.country_id
JOIN address AS a   ON ci.city_id = a.city_id
JOIN customer AS cu ON a.address_id = cu.address_id
GROUP BY co.country_id, co.country
ORDER BY customer_count DESC;


-- ---------------------------------------------------------------------
-- 14. 고객이 가장 많은 국가 TOP 10
-- ---------------------------------------------------------------------
SELECT
  co.country            AS country_name,
  COUNT(cu.customer_id) AS customer_count
FROM country AS co
JOIN city AS ci     ON co.country_id = ci.country_id
JOIN address AS a   ON ci.city_id = a.city_id
JOIN customer AS cu ON a.address_id = cu.address_id
GROUP BY co.country_id, co.country
ORDER BY customer_count DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- 15. 고객이 10명 이상인 도시
-- ---------------------------------------------------------------------
SELECT
  ci.city               AS city_name,
  COUNT(cu.customer_id) AS customer_count
FROM city AS ci
JOIN address AS a   ON ci.city_id = a.city_id
JOIN customer AS cu ON a.address_id = cu.address_id
GROUP BY ci.city_id, ci.city
HAVING COUNT(cu.customer_id) >= 10
ORDER BY customer_count DESC;


-- ---------------------------------------------------------------------
-- 16. 영화별 카테고리를 하나의 문자열로 (GROUP_CONCAT)
-- ---------------------------------------------------------------------
SELECT
  f.title                              AS film_title,
  GROUP_CONCAT(c.name SEPARATOR ', ')  AS category_names   -- 예: Action, Comedy
FROM film AS f
JOIN film_category AS fc ON f.film_id = fc.film_id
JOIN category AS c       ON fc.category_id = c.category_id
GROUP BY f.film_id, f.title
ORDER BY f.title;
