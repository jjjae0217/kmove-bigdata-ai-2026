-- =====================================================================
-- 미니 실습 : 학습관리시스템(LMS) DB 설계와 조회
-- 날짜 : 2026-07-16   [복습 노트]
--
-- 요구사항
--   학생은 여러 강의를 수강하고, 강의는 강사 한 명이 맡는다
--   수강마다 점수가 있고, 같은 강의를 두 번 신청할 수 없다
--
--   instructor 1 ── N course 1 ── N enrollment N ── 1 student
-- =====================================================================
CREATE DATABASE IF NOT EXISTS lms DEFAULT CHARACTER SET utf8mb4;
USE lms;

DROP TABLE IF EXISTS enrollment;
DROP TABLE IF EXISTS course;
DROP TABLE IF EXISTS instructor;
DROP TABLE IF EXISTS student;

CREATE TABLE student (
    student_id  INT          PRIMARY KEY AUTO_INCREMENT,
    name        VARCHAR(20)  NOT NULL,
    email       VARCHAR(50)  UNIQUE,
    joined_at   DATE         NOT NULL
);

CREATE TABLE instructor (
    instructor_id  INT          PRIMARY KEY AUTO_INCREMENT,
    name           VARCHAR(20)  NOT NULL,
    major          VARCHAR(30)
);

CREATE TABLE course (
    course_id      INT          PRIMARY KEY AUTO_INCREMENT,
    title          VARCHAR(50)  NOT NULL,
    category       VARCHAR(20),
    hours          INT          CHECK (hours > 0),
    instructor_id  INT,
    FOREIGN KEY (instructor_id) REFERENCES instructor(instructor_id)
);

CREATE TABLE enrollment (
    student_id   INT,
    course_id    INT,
    enrolled_at  DATE NOT NULL,
    score        INT  CHECK (score BETWEEN 0 AND 100),
    PRIMARY KEY (student_id, course_id),               -- 같은 강의 중복 신청 방지
    FOREIGN KEY (student_id) REFERENCES student(student_id),
    FOREIGN KEY (course_id)  REFERENCES course(course_id)
);

INSERT INTO student (name, email, joined_at) VALUES
('김하늘', 'sky@lms.kr',   '2026-06-19'),
('이도윤', 'doyun@lms.kr', '2026-06-19'),
('박서연', 'seo@lms.kr',   '2026-06-22'),
('최지호', 'jiho@lms.kr',  '2026-06-22'),
('정민재', 'minjae@lms.kr','2026-07-01');

INSERT INTO instructor (name, major) VALUES
('한교수', '데이터베이스'), ('오교수', '파이썬'), ('윤교수', '통계');

INSERT INTO course (title, category, hours, instructor_id) VALUES
('MySQL 기초',     'DB',     40, 1),
('SQL 고급 쿼리',  'DB',     30, 1),
('파이썬 프로그래밍', '언어', 60, 2),
('데이터 분석 통계', '분석',  40, 3);

INSERT INTO enrollment VALUES
(1, 1, '2026-07-01', 92), (1, 3, '2026-06-22', 85),
(2, 1, '2026-07-01', 78), (2, 2, '2026-07-10', NULL),   -- 아직 점수 없음
(3, 3, '2026-06-22', 95), (3, 4, '2026-07-06', 88),
(4, 1, '2026-07-01', 64);

-- 1. 강의별 수강생 수와 평균 점수 (수강생 없는 강의도 표시)
SELECT c.title, i.name AS 강사,
       COUNT(e.student_id)   AS 수강생수,
       ROUND(AVG(e.score),1) AS 평균점수
FROM course c
JOIN instructor i      ON c.instructor_id = i.instructor_id
LEFT JOIN enrollment e ON c.course_id = e.course_id
GROUP BY c.course_id, c.title, i.name
ORDER BY 수강생수 DESC;

-- 2. 아무 강의도 듣지 않는 학생
SELECT s.name
FROM student s
LEFT JOIN enrollment e ON s.student_id = e.student_id
WHERE e.student_id IS NULL;

-- 3. 학생별 수강 과목과 총 학습 시간
SELECT s.name,
       GROUP_CONCAT(c.title ORDER BY c.title SEPARATOR ', ') AS 수강과목,
       SUM(c.hours) AS 총시간
FROM student s
JOIN enrollment e ON s.student_id = e.student_id
JOIN course c     ON e.course_id = c.course_id
GROUP BY s.student_id, s.name;

-- 4. 점수 등급과 이수 여부
SELECT s.name, c.title, e.score,
       CASE
           WHEN e.score IS NULL THEN '채점 전'
           WHEN e.score >= 90   THEN 'A'
           WHEN e.score >= 80   THEN 'B'
           WHEN e.score >= 70   THEN 'C'
           ELSE 'F'
       END AS 등급,
       IF(e.score >= 70, '이수', '미이수') AS 이수여부
FROM enrollment e
JOIN student s ON e.student_id = s.student_id
JOIN course c  ON e.course_id = c.course_id
ORDER BY c.title, e.score DESC;

-- 5. 강사별 담당 강의 수와 전체 수강생 평균 점수
SELECT i.name,
       COUNT(DISTINCT c.course_id) AS 강의수,
       ROUND(AVG(e.score), 1)      AS 평균점수
FROM instructor i
LEFT JOIN course c     ON i.instructor_id = c.instructor_id
LEFT JOIN enrollment e ON c.course_id = e.course_id
GROUP BY i.instructor_id, i.name;

-- 6. 제약조건 확인 : 아래 두 줄은 일부러 오류가 나는 예
-- INSERT INTO enrollment VALUES (1, 1, '2026-07-16', 90);    -- PK 중복 (Error 1062)
-- INSERT INTO enrollment VALUES (9, 1, '2026-07-16', 90);    -- 없는 학생 (Error 1452)
