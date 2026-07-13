-- =====================================================================
-- MySQL 기초 1 : DB·테이블 만들기(DDL)와 데이터 넣고 고치기(DML)
-- 날짜 : 2026-07-13   [복습 노트]
-- 이후 실습에서 계속 쓰는 dept / emp / salgrade 테이블을 여기서 만든다
-- =====================================================================

CREATE DATABASE IF NOT EXISTS practice DEFAULT CHARACTER SET utf8mb4;
USE practice;

-- 다시 실행해도 되도록 자식 테이블부터 지운다
DROP TABLE IF EXISTS emp;
DROP TABLE IF EXISTS dept;
DROP TABLE IF EXISTS salgrade;

-- ---------------------------------------------------------------------
-- 1. CREATE TABLE : 자료형과 제약조건
-- ---------------------------------------------------------------------
CREATE TABLE dept (
    deptno  INT          PRIMARY KEY,               -- 부서 번호
    dname   VARCHAR(20)  NOT NULL UNIQUE,           -- 부서명은 중복 불가
    loc     VARCHAR(20)                             -- 위치
);

CREATE TABLE emp (
    empno     INT          PRIMARY KEY AUTO_INCREMENT,
    ename     VARCHAR(20)  NOT NULL,
    job       VARCHAR(20),
    mgr       INT,                                  -- 상사 사번 (같은 테이블 참조)
    hiredate  DATE,
    sal       INT          CHECK (sal >= 0),
    comm      INT          DEFAULT NULL,            -- 성과급 (없는 사람은 NULL)
    deptno    INT,
    FOREIGN KEY (deptno) REFERENCES dept(deptno)
);

CREATE TABLE salgrade (
    grade  INT PRIMARY KEY,
    losal  INT,
    hisal  INT
);

-- ---------------------------------------------------------------------
-- 2. INSERT
-- ---------------------------------------------------------------------
INSERT INTO dept VALUES
(10, '기획부', '서울'),
(20, '개발부', '판교'),
(30, '영업부', '부산'),
(40, '인사부', '서울');

INSERT INTO emp (empno, ename, job, mgr, hiredate, sal, comm, deptno) VALUES
(1001, '김대표', '대표',   NULL, '2015-03-02', 9000, NULL, 10),
(1002, '이부장', '부장',   1001, '2017-01-09', 6500, NULL, 20),
(1003, '박부장', '부장',   1001, '2017-06-12', 6200, NULL, 30),
(1004, '최과장', '과장',   1002, '2019-04-01', 5000, NULL, 20),
(1005, '정대리', '대리',   1004, '2021-02-15', 4100, NULL, 20),
(1006, '한사원', '사원',   1004, '2023-07-03', 3300, NULL, 20),
(1007, '오과장', '과장',   1003, '2018-11-19', 4800, 500,  30),
(1008, '윤대리', '대리',   1007, '2022-01-10', 3900, 300,  30),
(1009, '강사원', '사원',   1007, '2024-03-04', 3200, 200,  30),
(1010, '서과장', '과장',   1001, '2020-08-24', 4700, NULL, 10),
(1011, '임사원', '사원',   1010, '2025-01-06', 3100, NULL, 10),
(1012, '조인턴', '인턴',   1006, '2026-06-22', 2400, NULL, NULL);   -- 아직 부서 배정 전

INSERT INTO salgrade VALUES
(1, 0, 2999), (2, 3000, 3999), (3, 4000, 4999), (4, 5000, 6999), (5, 7000, 99999);

-- ---------------------------------------------------------------------
-- 3. UPDATE / DELETE  (WHERE를 빼먹으면 전체 행이 바뀐다)
-- ---------------------------------------------------------------------
UPDATE emp SET sal = sal + 200 WHERE job = '사원';
UPDATE emp SET comm = 100 WHERE empno = 1006;

-- 지우기 전에 먼저 SELECT로 대상 확인
SELECT * FROM emp WHERE deptno IS NULL;
-- DELETE FROM emp WHERE deptno IS NULL;     -- 인턴 데이터는 이후 실습에서 쓰므로 주석 처리

-- ---------------------------------------------------------------------
-- 4. ALTER TABLE
-- ---------------------------------------------------------------------
ALTER TABLE emp ADD COLUMN email VARCHAR(50);
ALTER TABLE emp MODIFY COLUMN email VARCHAR(100);
ALTER TABLE emp DROP COLUMN email;

DESC emp;

-- ---------------------------------------------------------------------
-- 5. DELETE vs TRUNCATE vs DROP
--   DELETE   : 행만 지움, WHERE 가능, AUTO_INCREMENT 값 유지
--   TRUNCATE : 행 전체를 한 번에 비움, AUTO_INCREMENT 초기화
--   DROP     : 테이블 자체를 없앰
-- ---------------------------------------------------------------------
CREATE TABLE tmp_log (id INT AUTO_INCREMENT PRIMARY KEY, msg VARCHAR(50));
INSERT INTO tmp_log (msg) VALUES ('a'), ('b'), ('c');
DELETE FROM tmp_log;
INSERT INTO tmp_log (msg) VALUES ('d');
SELECT * FROM tmp_log;                  -- id = 4 부터
TRUNCATE TABLE tmp_log;
INSERT INTO tmp_log (msg) VALUES ('e');
SELECT * FROM tmp_log;                  -- id = 1 부터 다시
DROP TABLE tmp_log;
