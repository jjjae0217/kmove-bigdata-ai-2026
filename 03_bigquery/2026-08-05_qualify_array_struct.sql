-- =============================================================
-- 2026-08-05 | 윈도 함수 필터(QUALIFY), 배열(ARRAY)과 STRUCT
-- 프로젝트: k-move-1 / 데이터셋: test
-- =============================================================

-- 0) 테이블 이름은 따옴표가 아니라 백틱으로 감싼다
SELECT *
FROM `k-move-1.test.sales`;

SELECT column_name
FROM `k-move-1.test.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'sales';

-- 1) 윈도 함수 결과로 거르기
--    WHERE r = 5 는 오류: WHERE가 윈도 함수보다 먼저 실행되기 때문
--    방법 1) QUALIFY
SELECT product, amount, RANK() OVER(ORDER BY amount) r
FROM `test.sales`
QUALIFY r = 5;

--    방법 2) 서브쿼리
SELECT product, amount, r
FROM (
    SELECT product, amount, RANK() OVER (ORDER BY amount) AS r
    FROM `test.sales`
)
WHERE r = 5;

--    방법 3) CTE
WITH ranked AS (
    SELECT product, amount, RANK() OVER (ORDER BY amount) AS r
    FROM `test.sales`
)
SELECT product, amount, r
FROM ranked
WHERE r = 5;

-- 2) 배열 만들기와 인덱스 접근
WITH tmp AS (
  SELECT ["축구","영화","게임"] AS hobby, '길동' AS name
)
SELECT hobby, name
FROM tmp;

WITH tmp AS (
  SELECT ["축구","영화","게임"] AS hobby, '길동' AS name
)
SELECT hobby[0], name  -- hobby[0]은 hobby[OFFSET(0)] 형태로 변경되어 실행
FROM tmp;

-- 3) UNNEST: 배열을 행으로 펼치기
WITH tmp AS (
  SELECT ["축구","영화","게임"] AS hobby, '길동' AS name
)
SELECT h, name
FROM tmp, UNNEST(hobby) AS h;
-- hobby배열을 h라는 별칭의 행으로 분리된 테이블 만들어 tmp와 CROSS JOIN 한다
-- FROM tmp CROSS JOIN UNNEST(hobby) AS h의 축약형이 FROM tmp, UNNEST(hobby) AS h

-- 4) 쉼표(,) 조인 = INNER JOIN + WHERE
WITH customer AS (
    SELECT 1 AS customer_id, '홍길동' AS customer_name UNION ALL
    SELECT 2, '김철수' UNION ALL
    SELECT 3, '이영희'
),
orders AS (
    SELECT 101 AS order_id, 1 AS customer_id, '노트북' AS product UNION ALL
    SELECT 102, 1, '마우스' UNION ALL
    SELECT 103, 3, '모니터'
)
SELECT *
FROM orders o, customer c
WHERE o.customer_id = c.customer_id;

-- 5) 배열 함수 모음
WITH tmp AS (
  SELECT [10,20,30,40] AS scores
)
SELECT
    scores,
    ARRAY_LENGTH(scores) AS length,
    ARRAY_FIRST(scores) AS first_value,
    ARRAY_LAST(scores) AS last_value,
    scores[OFFSET(0)] AS offset0,
    scores[OFFSET(2)] AS offset2,
    scores[ORDINAL(1)] AS ordinal1,
    scores[ORDINAL(3)] AS ordinal3,
    scores[SAFE_OFFSET(10)] AS safe_offset,
    ARRAY_REVERSE(scores) AS reverse,
    ARRAY_SLICE(scores, 1, 3) AS slice_1_3,
    ARRAY_TO_STRING(
        ARRAY(SELECT CAST(x AS STRING) FROM UNNEST(scores) x),
        ', '
    ) AS to_string
FROM tmp;

WITH tmp AS (
  SELECT ['SQL', 'Python', 'BigQuery', 'Power BI'] AS skills
)
SELECT
    skills,
    ARRAY_LENGTH(skills) AS length,
    ARRAY_FIRST(skills) AS first_skill,
    ARRAY_LAST(skills) AS last_skill,
    skills[OFFSET(1)] AS second,
    skills[ORDINAL(3)] AS third,
    ARRAY_REVERSE(skills) AS reverse,
    ARRAY_SLICE(skills, 1, 3) AS slice,
    ARRAY_TO_STRING(skills, ' | ') AS string_list,
    skills[SAFE_OFFSET(10)] AS safe_value
FROM tmp;

-- 6) 배열 생성 함수
SELECT
  GENERATE_ARRAY(1, 10) AS `1부터 10까지`,
  GENERATE_ARRAY(0, 100, 20) AS `0부터100까지20간격`,
  GENERATE_DATE_ARRAY(DATE '2026-07-01', DATE '2026-07-07') AS `7월1일부터 7월7일까지`;

-- 7) 행을 배열로 모으기: ARRAY_AGG, ARRAY_CONCAT_AGG
WITH tmp AS (
  SELECT 'SQL' subject UNION ALL
  SELECT 'Python' UNION ALL
  SELECT 'BigQuery' UNION ALL
  SELECT 'SQL'
) -- 문자열값 4행 짜리 테이블(ARRAY타입이 아니다)
SELECT
  ARRAY_AGG(subject ORDER BY subject) AS sorted,
  ARRAY_AGG(DISTINCT subject) AS distinct_subjects
FROM tmp;

WITH tmp AS (
  SELECT [1,2] arr UNION ALL
  SELECT [3,4] UNION ALL
  SELECT [5]
)
SELECT ARRAY_CONCAT_AGG(arr) AS result
FROM tmp;

-- 8) STRUCT: 여러 필드를 하나의 컬럼으로 묶기
WITH tmp AS (
  SELECT STRUCT('홍길동' AS name, 20 AS age, '서울' AS city) AS person,
         'KOREA' AS contry
)
SELECT person, contry
FROM tmp;
