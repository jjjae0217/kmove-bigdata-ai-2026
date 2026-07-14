-- =====================================================================
-- MySQL 기초 2 : SELECT, WHERE, ORDER BY, LIMIT
-- 날짜 : 2026-07-14   [복습 노트]
-- 2026-07-13_ddl_dml_basics.sql로 만든 practice DB 사용
-- =====================================================================
USE practice;

-- 원하는 컬럼만, 별칭, 계산식
SELECT ename AS 이름, sal AS 월급, sal * 12 AS 연봉
FROM emp;

-- NULL이 섞인 계산은 결과도 NULL → IFNULL로 0 처리
SELECT ename, sal, comm, sal * 12 + IFNULL(comm, 0) AS 총연봉
FROM emp;

-- 중복 제거
SELECT DISTINCT job FROM emp;

-- 비교 / 논리 연산
SELECT * FROM emp WHERE sal >= 5000;
SELECT * FROM emp WHERE deptno = 20 AND job = '대리';
SELECT * FROM emp WHERE job = '과장' OR job = '부장';

-- IN, BETWEEN, LIKE, IS NULL
SELECT * FROM emp WHERE deptno IN (10, 30);
SELECT * FROM emp WHERE sal BETWEEN 3000 AND 4000;          -- 3000, 4000 포함
SELECT * FROM emp WHERE hiredate BETWEEN '2020-01-01' AND '2022-12-31';
SELECT * FROM emp WHERE ename LIKE '김%';                   -- 김으로 시작
SELECT * FROM emp WHERE ename LIKE '_과장';                 -- 한 글자 + 과장
SELECT * FROM emp WHERE comm IS NOT NULL;                   -- = NULL 은 항상 거짓
SELECT * FROM emp WHERE deptno IS NULL;

-- 정렬 : 기본 오름차순, 여러 기준
SELECT ename, deptno, sal
FROM emp
ORDER BY deptno ASC, sal DESC;

-- 상위 N개, 건너뛰고 가져오기(페이지)
SELECT ename, sal FROM emp ORDER BY sal DESC LIMIT 3;       -- 월급 TOP 3
SELECT ename, sal FROM emp ORDER BY sal DESC LIMIT 3, 3;    -- 4~6위

-- 실행 순서 : FROM → WHERE → SELECT → ORDER BY → LIMIT
-- 그래서 WHERE에서는 SELECT 별칭(연봉)을 못 쓰고 ORDER BY에서는 쓸 수 있다
SELECT ename, sal * 12 AS 연봉
FROM emp
WHERE sal * 12 >= 50000
ORDER BY 연봉 DESC;
