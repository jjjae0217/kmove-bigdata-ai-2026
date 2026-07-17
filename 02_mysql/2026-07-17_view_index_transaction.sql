-- =====================================================================
-- MySQL 기초 5 : VIEW, INDEX, 트랜잭션
-- 날짜 : 2026-07-17   [복습 노트]
-- practice DB(dept / emp) 사용
-- =====================================================================
USE practice;

-- ---------------------------------------------------------------------
-- VIEW : 자주 쓰는 SELECT를 이름 붙여 저장 (데이터를 복사하지 않음)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_emp_dept AS
SELECT e.empno, e.ename, e.job, e.sal, d.dname, d.loc
FROM emp e
LEFT JOIN dept d ON e.deptno = d.deptno;

SELECT * FROM v_emp_dept WHERE loc = '서울';

CREATE OR REPLACE VIEW v_dept_summary AS
SELECT dname, COUNT(*) AS 인원, ROUND(AVG(sal)) AS 평균급여
FROM v_emp_dept
WHERE dname IS NOT NULL
GROUP BY dname;

SELECT * FROM v_dept_summary ORDER BY 평균급여 DESC;

-- ---------------------------------------------------------------------
-- INDEX : 조회는 빨라지고 INSERT/UPDATE는 조금 느려진다
-- ---------------------------------------------------------------------
EXPLAIN SELECT * FROM emp WHERE ename = '정대리';      -- type = ALL (전체 탐색)
CREATE INDEX idx_emp_ename ON emp (ename);
EXPLAIN SELECT * FROM emp WHERE ename = '정대리';      -- type = ref (인덱스 사용)
SHOW INDEX FROM emp;
DROP INDEX idx_emp_ename ON emp;

-- ---------------------------------------------------------------------
-- 트랜잭션 : 여러 작업을 한 덩어리로 (모두 성공 아니면 모두 취소)
-- ---------------------------------------------------------------------
-- 예) 정대리 급여 300을 한사원에게 옮기기
START TRANSACTION;
UPDATE emp SET sal = sal - 300 WHERE ename = '정대리';
UPDATE emp SET sal = sal + 300 WHERE ename = '한사원';
SELECT ename, sal FROM emp WHERE ename IN ('정대리', '한사원');
ROLLBACK;                                               -- 없던 일로
SELECT ename, sal FROM emp WHERE ename IN ('정대리', '한사원');

-- SAVEPOINT로 일부만 되돌리기
START TRANSACTION;
UPDATE emp SET sal = sal + 100 WHERE job = '사원';
SAVEPOINT after_staff;
UPDATE emp SET sal = sal + 100 WHERE job = '대리';
ROLLBACK TO after_staff;                                -- 대리 인상만 취소
COMMIT;
SELECT job, MIN(sal), MAX(sal) FROM emp GROUP BY job;

-- 자동 커밋 상태 확인 (Workbench 기본값 1 = 문장마다 바로 반영)
SELECT @@autocommit;
