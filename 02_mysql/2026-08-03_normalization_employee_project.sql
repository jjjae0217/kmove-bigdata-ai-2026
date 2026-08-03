-- =====================================================================
-- 정규화 실습 : (주)메가K무브 직원-프로젝트 테이블 1NF → 2NF → 3NF
-- 날짜 : 2026-08-03   (MySQL Workbench, test 스키마)
--
-- 원본 employee_project(emp_id, project_id 복합키)의 이상현상
--   수정 이상 : 홍길동 전화번호·부서명을 바꾸려면 여러 행을 모두 고쳐야 한다
--   삽입 이상 : 프로젝트에 배정되지 않은 신입은 project_id가 없어 등록할 수 없다
--   삭제 이상 : 강민지(1009)의 유일한 참여 행을 지우면 직원 정보까지 사라진다
--
-- 함수 종속
--   emp_id     → emp_name, dept_code, dept_name   (키의 일부에만 종속 = 부분 함수 종속 → 2NF 위반)
--   project_id → project_name                     (부분 함수 종속)
--   emp_id → dept_code → dept_name               (이행적 함수 종속 → 3NF 위반)
-- =====================================================================


-- 0. 기존 테이블 정리 (자식 → 부모 순서)
DROP TABLE IF EXISTS employee_phone;
DROP TABLE IF EXISTS employee_project;
DROP TABLE IF EXISTS employee_project_1nf;
DROP TABLE IF EXISTS employee;
DROP TABLE IF EXISTS project;
DROP TABLE IF EXISTS department;


-- 1. 원본 테이블 (비정규화)
CREATE TABLE employee_project (
    emp_id          INT,
    emp_name        VARCHAR(30),
    phone_numbers   VARCHAR(100),          -- 콤마로 여러 번호 → 원자값 위반
    project_id      INT,
    project_name    VARCHAR(50),
    dept_code       CHAR(2),
    dept_name       VARCHAR(30),
    PRIMARY KEY (emp_id, project_id)
);

INSERT INTO employee_project VALUES
(1001,'홍길동','010-1111-1111,010-9999-9999',101,'쇼핑몰 구축','D1','개발부'),
(1001,'홍길동','010-1111-1111,010-9999-9999',102,'ERP 구축','D1','개발부'),
(1001,'홍길동','010-1111-1111,010-9999-9999',103,'모바일 앱','D1','개발부'),
(1002,'김철수','010-2222-2222',101,'쇼핑몰 구축','D2','영업부'),
(1002,'김철수','010-2222-2222',104,'CRM 구축','D2','영업부'),
(1003,'이영희','010-3333-3333',103,'모바일 앱','D1','개발부'),
(1003,'이영희','010-3333-3333',105,'AI 챗봇','D1','개발부'),
(1004,'박민수','010-4444-4444',102,'ERP 구축','D3','인사부'),
(1004,'박민수','010-4444-4444',106,'전자결재','D3','인사부'),
(1005,'최지훈','010-5555-5555,010-8888-8888',101,'쇼핑몰 구축','D2','영업부'),
(1005,'최지훈','010-5555-5555,010-8888-8888',107,'데이터웨어하우스','D2','영업부'),
(1006,'한소영','010-6666-6666',105,'AI 챗봇','D1','개발부'),
(1006,'한소영','010-6666-6666',108,'클라우드 전환','D1','개발부'),
(1007,'정우성','010-7777-7777',104,'CRM 구축','D4','마케팅부'),
(1007,'정우성','010-7777-7777',109,'홈페이지 리뉴얼','D4','마케팅부'),
(1008,'오세훈','010-8888-1111',106,'전자결재','D3','인사부'),
(1008,'오세훈','010-8888-1111',108,'클라우드 전환','D3','인사부'),
(1009,'강민지','010-9999-2222',107,'데이터웨어하우스','D5','전략기획부'),
(1010,'윤성호','010-1234-5678',109,'홈페이지 리뉴얼','D4','마케팅부'),
(1010,'윤성호','010-1234-5678',105,'AI 챗봇','D4','마케팅부');


-- 2. 1NF : 다중값 속성(phone_numbers) 분리
CREATE TABLE employee_project_1nf (
    emp_id         INT,
    emp_name       VARCHAR(30),
    project_id     INT,
    project_name   VARCHAR(50),
    dept_code      CHAR(2),
    dept_name      VARCHAR(30),
    PRIMARY KEY (emp_id, project_id)
);

INSERT INTO employee_project_1nf
SELECT emp_id, emp_name, project_id, project_name, dept_code, dept_name
FROM employee_project;

CREATE TABLE employee_phone (
    emp_id         INT,
    phone_number   VARCHAR(20),
    PRIMARY KEY (emp_id, phone_number)
);

-- 콤마로 구분된 번호를 행 단위로 분리 (번호는 최대 2개)
INSERT INTO employee_phone (emp_id, phone_number)
SELECT DISTINCT
       emp_id,
       TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(phone_numbers, ',', n.n), ',', -1)) AS phone_number
FROM employee_project
CROSS JOIN (SELECT 1 AS n UNION SELECT 2) n
WHERE n.n <= 1 + (LENGTH(phone_numbers) - LENGTH(REPLACE(phone_numbers, ',', '')));


-- 3. 2NF : 부분 함수 종속 제거 (직원 / 프로젝트 / 참여 매핑)
CREATE TABLE employee (
    emp_id      INT PRIMARY KEY,
    emp_name    VARCHAR(30),
    dept_code   CHAR(2),
    dept_name   VARCHAR(30)                -- 3NF에서 분리 예정
);
INSERT INTO employee
SELECT DISTINCT emp_id, emp_name, dept_code, dept_name FROM employee_project;

CREATE TABLE project (
    project_id      INT PRIMARY KEY,
    project_name    VARCHAR(50)
);
INSERT INTO project
SELECT DISTINCT project_id, project_name FROM employee_project;

-- 원본 테이블은 참여 매핑 테이블로 다시 만든다 (데이터는 1NF 테이블에서 옮김)
DROP TABLE employee_project;
CREATE TABLE employee_project (
    emp_id      INT,
    project_id  INT,
    PRIMARY KEY (emp_id, project_id),
    FOREIGN KEY (emp_id)     REFERENCES employee(emp_id),
    FOREIGN KEY (project_id) REFERENCES project(project_id)
);
INSERT INTO employee_project
SELECT DISTINCT emp_id, project_id FROM employee_project_1nf;

ALTER TABLE employee_phone
    ADD CONSTRAINT fk_phone_emp FOREIGN KEY (emp_id) REFERENCES employee(emp_id);


-- 4. 3NF : 이행적 함수 종속 제거 (부서 분리)
CREATE TABLE department (
    dept_code   CHAR(2) PRIMARY KEY,
    dept_name   VARCHAR(30)
);
INSERT INTO department
SELECT DISTINCT dept_code, dept_name FROM employee;

ALTER TABLE employee DROP COLUMN dept_name;
ALTER TABLE employee ADD CONSTRAINT fk_emp_dept
    FOREIGN KEY (dept_code) REFERENCES department(dept_code);


-- 5. 최종 확인 : 직원 · 부서 · 프로젝트 JOIN
SELECT
    e.emp_id,
    e.emp_name,
    d.dept_name,
    p.project_name
FROM employee e
JOIN department d        ON e.dept_code = d.dept_code
JOIN employee_project ep ON e.emp_id = ep.emp_id
JOIN project p           ON ep.project_id = p.project_id
ORDER BY e.emp_id, p.project_id;
