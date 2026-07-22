-- =============================================================
-- 2026-07-22 | BigQuery 시작하기
-- 프로젝트: k-move-1
-- 내용: BigQuery 콘솔 사용, 공개 데이터셋 조회, MySQL 실습 DB(sakila) 조회
-- =============================================================

-- 1) 공개 데이터셋: 뉴욕 자전거 대여 기록 미리보기
SELECT *
FROM `bigquery-public-data`.new_york_citibike.citibike_trips
WHERE starttime IS NOT NULL
LIMIT 10;

-- 2) sakila 데이터셋의 카테고리 테이블 조회
SELECT * FROM sakila.category;
