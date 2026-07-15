-- =====================================================================
-- MySQL 기초 3 : 단일행 함수, CASE, 집계 함수와 GROUP BY / HAVING
-- 날짜 : 2026-07-15   [복습 노트]
-- =====================================================================
USE practice;

-- ---------------------------------------------------------------------
-- 문자 함수
-- ---------------------------------------------------------------------
SELECT ename,
       CHAR_LENGTH(ename)            AS 글자수,     -- LENGTH는 바이트 수(한글 3바이트)
       LENGTH(ename)                 AS 바이트수,
       SUBSTRING(ename, 1, 1)        AS 성,
       CONCAT(ename, '(', job, ')')  AS 이름_직급,
       REPLACE(job, '사원', '팀원')  AS 직급변경,
       LPAD(empno, 6, '0')           AS 사번6자리
FROM emp;

-- ---------------------------------------------------------------------
-- 숫자 함수
-- ---------------------------------------------------------------------
SELECT ROUND(1234.567, 1), ROUND(1234.567, -2),
       TRUNCATE(1234.567, 1), CEIL(3.1), FLOOR(3.9), MOD(17, 5);

-- ---------------------------------------------------------------------
-- 날짜 함수
-- ---------------------------------------------------------------------
SELECT ename, hiredate,
       YEAR(hiredate)                               AS 입사년도,
       DATE_FORMAT(hiredate, '%Y년 %m월')           AS 입사년월,
       TIMESTAMPDIFF(YEAR, hiredate, '2026-07-15')  AS 근속년수,
       DATE_ADD(hiredate, INTERVAL 3 MONTH)         AS 수습종료일
FROM emp;

-- ---------------------------------------------------------------------
-- CASE : 조건에 따라 값 나누기
-- ---------------------------------------------------------------------
SELECT ename, sal,
       CASE
           WHEN sal >= 6000 THEN '고액'
           WHEN sal >= 4000 THEN '중간'
           ELSE '기본'
       END AS 급여구간,
       IF(comm IS NULL, '없음', '있음') AS 성과급여부
FROM emp;

-- ---------------------------------------------------------------------
-- 집계 함수 : NULL은 빼고 계산한다
-- ---------------------------------------------------------------------
SELECT COUNT(*)     AS 전체인원,
       COUNT(comm)  AS 성과급받는인원,
       SUM(sal)     AS 급여합,
       ROUND(AVG(sal)) AS 평균급여,
       MAX(sal), MIN(sal)
FROM emp;

-- ---------------------------------------------------------------------
-- GROUP BY / HAVING
--   WHERE  : 묶기 전에 행을 거름
--   HAVING : 묶은 뒤 집계 결과를 거름
-- ---------------------------------------------------------------------
SELECT deptno, COUNT(*) AS 인원, ROUND(AVG(sal)) AS 평균급여
FROM emp
WHERE deptno IS NOT NULL
GROUP BY deptno
HAVING AVG(sal) >= 4500
ORDER BY 평균급여 DESC;

-- 두 기준으로 묶기 + 소계·총계 (WITH ROLLUP)
SELECT IFNULL(deptno, '합계') AS 부서, IFNULL(job, '소계') AS 직급, SUM(sal) AS 급여합
FROM emp
WHERE deptno IS NOT NULL
GROUP BY deptno, job WITH ROLLUP;

-- 입사년도별 인원
SELECT YEAR(hiredate) AS 입사년도, COUNT(*) AS 인원
FROM emp
GROUP BY YEAR(hiredate)
ORDER BY 입사년도;
