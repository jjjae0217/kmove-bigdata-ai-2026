-- =====================================================================
-- MySQL 기초 4 : JOIN과 서브쿼리
-- 날짜 : 2026-07-15   [복습 노트]
-- =====================================================================
USE practice;

-- ---------------------------------------------------------------------
-- INNER JOIN : 양쪽에 다 있는 행만
-- ---------------------------------------------------------------------
SELECT e.ename, e.job, d.dname, d.loc
FROM emp e
INNER JOIN dept d ON e.deptno = d.deptno;

-- LEFT JOIN : 왼쪽은 전부 (부서 없는 인턴도 나옴)
SELECT e.ename, d.dname
FROM emp e
LEFT JOIN dept d ON e.deptno = d.deptno;

-- 직원이 한 명도 없는 부서 찾기
SELECT d.deptno, d.dname
FROM dept d
LEFT JOIN emp e ON d.deptno = e.deptno
WHERE e.empno IS NULL;

-- SELF JOIN : 같은 테이블을 두 번 → 직원과 상사 이름
SELECT e.ename AS 직원, m.ename AS 상사
FROM emp e
LEFT JOIN emp m ON e.mgr = m.empno;

-- 비등가 JOIN : 급여가 어느 등급 구간에 들어가는지
SELECT e.ename, e.sal, s.grade
FROM emp e
JOIN salgrade s ON e.sal BETWEEN s.losal AND s.hisal
ORDER BY s.grade DESC;

-- 3개 테이블 JOIN + 집계
SELECT d.dname, s.grade, COUNT(*) AS 인원
FROM emp e
JOIN dept d     ON e.deptno = d.deptno
JOIN salgrade s ON e.sal BETWEEN s.losal AND s.hisal
GROUP BY d.dname, s.grade
ORDER BY d.dname, s.grade;

-- ---------------------------------------------------------------------
-- 서브쿼리
-- ---------------------------------------------------------------------
-- 단일행 : 평균보다 많이 받는 직원
SELECT ename, sal
FROM emp
WHERE sal > (SELECT AVG(sal) FROM emp);

-- 다중행 IN : 서울에 있는 부서 직원
SELECT ename, deptno
FROM emp
WHERE deptno IN (SELECT deptno FROM dept WHERE loc = '서울');

-- ALL / ANY : 영업부 누구보다도 많이 받는 사람
SELECT ename, sal
FROM emp
WHERE sal > ALL (SELECT sal FROM emp WHERE deptno = 30);

-- 상관 서브쿼리 : 자기 부서 평균보다 많이 받는 직원
SELECT e.ename, e.deptno, e.sal
FROM emp e
WHERE e.sal > (SELECT AVG(sal) FROM emp WHERE deptno = e.deptno);

-- EXISTS : 부하 직원이 있는 사람(관리자)
SELECT m.ename
FROM emp m
WHERE EXISTS (SELECT 1 FROM emp e WHERE e.mgr = m.empno);

-- FROM 절 서브쿼리(인라인 뷰) : 부서별 평균을 먼저 만들고 JOIN
SELECT e.ename, e.deptno, e.sal, a.avg_sal
FROM emp e
JOIN (SELECT deptno, ROUND(AVG(sal)) AS avg_sal FROM emp GROUP BY deptno) a
  ON e.deptno = a.deptno
ORDER BY e.deptno, e.sal DESC;

-- SELECT 절 서브쿼리(스칼라) : 부서명 붙이기
SELECT ename,
       (SELECT dname FROM dept d WHERE d.deptno = e.deptno) AS dname
FROM emp e;
