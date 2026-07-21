-- =====================================================================
-- Sakila DB 실습 (MySQL Workbench)
-- 날짜 : 2026-07-21
-- 주제 : GROUP BY 기초, 집합 연산(EXCEPT), CASE + SUM 조건 집계, GROUP_CONCAT
-- =====================================================================
USE sakila;                                -- test 스키마에서 실행하면 Error 1146 → sakila 지정


-- 등급(rating)별 영화 수
SELECT rating, COUNT(*)
FROM film
GROUP BY rating;


-- 영화가 하나도 없는 카테고리 ① 집합 연산 EXCEPT (MySQL 8.0.31 이상)
SELECT *
FROM category
WHERE category_id IN (
    SELECT category_id FROM category                 -- 전체 카테고리
    EXCEPT
    SELECT DISTINCT category_id FROM film_category    -- 영화가 존재하는 카테고리
);

-- 영화가 하나도 없는 카테고리 ② NOT IN
SELECT *
FROM category
WHERE category_id NOT IN (
    SELECT DISTINCT category_id FROM film_category
);


-- 카테고리별 영화 수를 먼저 구한 뒤, 영화가 있는/없는 카테고리 개수를 한 줄로
SELECT
    SUM(CASE WHEN t.cnt = 0 THEN 1 ELSE 0 END) AS "영화가 존재하지 않는 카테고리",
    SUM(CASE WHEN t.cnt > 0 THEN 1 ELSE 0 END) AS "영화가 존재하는 카테고리"
FROM (
    SELECT c.category_id AS id, COUNT(fc.film_id) AS cnt
    FROM category c
    LEFT JOIN film_category fc ON c.category_id = fc.category_id
    GROUP BY c.category_id
) t;


-- 영화별 출연 배우 이름을 성(last_name) 순으로 한 칸에
SELECT
    f.title,
    GROUP_CONCAT(
        CONCAT(a.first_name, ' ', a.last_name)
        ORDER BY a.last_name
        SEPARATOR ', '
    ) AS actors
FROM film f
INNER JOIN film_actor fa ON f.film_id = fa.film_id
INNER JOIN actor a       ON fa.actor_id = a.actor_id
GROUP BY f.film_id, f.title
ORDER BY f.title;
