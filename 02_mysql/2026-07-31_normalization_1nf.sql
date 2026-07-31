-- =====================================================================
-- 정규화 실습 1 : 1정규형(원자값, 반복 컬럼 분리)
-- 날짜 : 2026-07-31   (MySQL Workbench, test 스키마)
--
-- 실습 자료에 있던 오타를 고치며 진행
--   FOREIGN KEY ... REFERENCES student(person_id) → person1(person_id)
--   INSERT INTO student_hobby                     → person1_hobby
--   INSERT 중간에 세미콜론으로 끊긴 부분            → 콤마로 연결
-- Error 1050(이미 존재) 방지를 위해 DROP TABLE IF EXISTS부터 실행
-- =====================================================================


-- ---------------------------------------------------------------------
-- 0. 부서 정보가 직원 테이블에 섞인 구조 (부서명·위치가 직원 수만큼 중복)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS employee;
CREATE TABLE employee (
    emp_no      CHAR(4) PRIMARY KEY,
    emp_name    VARCHAR(20),
    address     VARCHAR(100),
    phone       VARCHAR(20),
    dept_no     CHAR(3),
    dept_name   VARCHAR(30),       -- dept_no가 결정 → 부서 테이블로 분리 대상
    dept_loc    VARCHAR(30)
);


-- ---------------------------------------------------------------------
-- 1. 원자값이 아닌 컬럼 분리 : hobby = '야구,농구'
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS person1_hobby;
DROP TABLE IF EXISTS person1;
DROP TABLE IF EXISTS person;

-- 문제가 되는 원본
CREATE TABLE person (
    person_id   INT PRIMARY KEY,
    person_name VARCHAR(30),
    hobby       VARCHAR(100)
);
INSERT INTO person VALUES
(1001, '홍길동', '야구,농구'),
(1002, '김철수', '독서'),
(1003, '이영희', '영화감상,여행'),
(1004, '박민수', '등산,수영,캠핑'),
(1005, '최지훈', '게임,발야구');

-- 1정규형 : 사람 / 사람-취미
CREATE TABLE person1 (
    person_id   INT PRIMARY KEY,
    person_name VARCHAR(30)
);
INSERT INTO person1 VALUES
(1001,'홍길동'), (1002,'김철수'), (1003,'이영희'), (1004,'박민수'), (1005,'최지훈');

CREATE TABLE person1_hobby (
    person_id INT,
    hobby     VARCHAR(30),
    PRIMARY KEY (person_id, hobby),
    FOREIGN KEY (person_id) REFERENCES person1(person_id)
);
INSERT INTO person1_hobby VALUES
(1001,'야구'), (1001,'농구'),
(1002,'독서'),
(1003,'영화감상'), (1003,'여행'),
(1004,'등산'), (1004,'수영'), (1004,'캠핑'),
(1005,'게임'), (1005,'발야구');


-- ---------------------------------------------------------------------
-- 2. 반복 컬럼 분리 : subject1 / subject2 / subject3
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS student1_subject;
DROP TABLE IF EXISTS student1;
DROP TABLE IF EXISTS student;

CREATE TABLE student (
    student_id   INT PRIMARY KEY,
    student_name VARCHAR(30),
    subject1     VARCHAR(30),
    subject2     VARCHAR(30),
    subject3     VARCHAR(30)
);
INSERT INTO student VALUES
(1001,'홍길동','DB','Python','Power BI'),
(1002,'김철수','Java','SQL',NULL),
(1003,'이영희','Python',NULL,NULL);

-- 1정규형 : 학생 / 학생-과목
CREATE TABLE student1 (
    student_id   INT PRIMARY KEY,
    student_name VARCHAR(30)
);
INSERT INTO student1 VALUES
(1001,'홍길동'), (1002,'김철수'), (1003,'이영희');

CREATE TABLE student1_subject (
    student_id   INT,
    subject_name VARCHAR(30),
    PRIMARY KEY (student_id, subject_name),
    FOREIGN KEY (student_id) REFERENCES student1(student_id)
);
INSERT INTO student1_subject VALUES
(1001,'DB'), (1001,'Python'), (1001,'Power BI'),
(1002,'Java'), (1002,'SQL'),
(1003,'Python');


-- 확인
SELECT p.person_name, GROUP_CONCAT(h.hobby ORDER BY h.hobby SEPARATOR ', ') AS hobbies
FROM person1 p
JOIN person1_hobby h ON p.person_id = h.person_id
GROUP BY p.person_id, p.person_name;

SELECT s.student_name, COUNT(*) AS subject_cnt
FROM student1 s
JOIN student1_subject ss ON s.student_id = ss.student_id
GROUP BY s.student_id, s.student_name;
