-- =============================================================
-- 2026-11-06 | Kaggle Spaceship Titanic — MySQL로 하는 탐색적 데이터 분석(EDA)
-- 실행 환경: MySQL Workbench
-- 순서: 테이블 생성 → 공백을 NULL로 정리 → 자료형 변경 → 식별자·타깃 확인
--       → 결측치 → 범주형·수치형 분포 → 논리 검증 → 파생변수(Cabin 분리)
--       → X와 y의 관계
-- =============================================================

CREATE DATABASE IF NOT EXISTS space_titanic;
USE space_titanic;

CREATE TABLE titanic_train (
    PassengerId  VARCHAR(20) PRIMARY KEY,  -- 승객 ID
    HomePlanet   VARCHAR(20),              -- 범주형
    CryoSleep    VARCHAR(10),
    Cabin        VARCHAR(30),
    Destination  VARCHAR(50),
    Age          VARCHAR(20),              -- 수치형 (CSV 공백 때문에 일단 문자열로 입력)
    VIP          VARCHAR(10),
    RoomService  VARCHAR(20),              -- 서비스 이용 금액
    FoodCourt    VARCHAR(20),
    ShoppingMall VARCHAR(20),
    Spa          VARCHAR(20),
    VRDeck       VARCHAR(20),
    Name         VARCHAR(100),             -- 승객 이름
    Transported  VARCHAR(10)               -- 예측 대상 변수(y)
);

-- (Table Data Import Wizard로 train.csv 입력 후)
DESC titanic_train;
SELECT COUNT(*) FROM titanic_train;

-- -------------------------------------------------------------
-- 1. 공백 문자열 → NULL
-- -------------------------------------------------------------
SELECT COUNT(*) FROM titanic_train WHERE Age = '';   -- 179건: 결측이 공백으로 들어옴

-- NULLIF(a, b): a와 b가 같으면 NULL, 아니면 a
SET SQL_SAFE_UPDATES = 0;   -- WHERE 없는 UPDATE 허용

UPDATE titanic_train
SET
    PassengerId  = NULLIF(TRIM(PassengerId), ''),
    HomePlanet   = NULLIF(TRIM(HomePlanet), ''),
    CryoSleep    = NULLIF(TRIM(CryoSleep), ''),
    Cabin        = NULLIF(TRIM(Cabin), ''),
    Destination  = NULLIF(TRIM(Destination), ''),
    Age          = NULLIF(TRIM(Age), ''),
    VIP          = NULLIF(TRIM(VIP), ''),
    RoomService  = NULLIF(TRIM(RoomService), ''),
    FoodCourt    = NULLIF(TRIM(FoodCourt), ''),
    ShoppingMall = NULLIF(TRIM(ShoppingMall), ''),
    Spa          = NULLIF(TRIM(Spa), ''),
    VRDeck       = NULLIF(TRIM(VRDeck), ''),
    Name         = NULLIF(TRIM(Name), ''),
    Transported  = NULLIF(TRIM(Transported), '');

SET SQL_SAFE_UPDATES = 1;

SELECT COUNT(*) FROM titanic_train WHERE Age = '';       -- 0
SELECT COUNT(*) FROM titanic_train WHERE Age IS NULL;    -- 179

-- -------------------------------------------------------------
-- 2. 수치형 컬럼 자료형 변경 (VARCHAR → DOUBLE)
-- -------------------------------------------------------------
ALTER TABLE titanic_train
    MODIFY Age DOUBLE,
    MODIFY RoomService DOUBLE,
    MODIFY FoodCourt DOUBLE,
    MODIFY ShoppingMall DOUBLE,
    MODIFY Spa DOUBLE,
    MODIFY VRDeck DOUBLE;

DESC titanic_train;

-- -------------------------------------------------------------
-- 3. 식별자 검증
-- -------------------------------------------------------------
SELECT COUNT(*), COUNT(DISTINCT PassengerId) FROM titanic_train;

-- 이름 중복 비율(%)
SELECT COUNT(*),
       COUNT(DISTINCT Name),
       (1 - COUNT(DISTINCT Name) / COUNT(*)) * 100 AS dup_name_pct
FROM titanic_train;

-- PassengerId 앞 4자리 = 같이 탑승한 그룹
SELECT LEFT(PassengerId, 4) AS `그룹`, COUNT(*) AS `인원`
FROM titanic_train
GROUP BY LEFT(PassengerId, 4)
ORDER BY COUNT(*) DESC;

SELECT COUNT(*) AS group_cnt
FROM (SELECT LEFT(PassengerId, 4) AS grp
      FROM titanic_train
      GROUP BY LEFT(PassengerId, 4)) t;

-- -------------------------------------------------------------
-- 4. 타깃(y) 분포
-- -------------------------------------------------------------
SELECT Transported, COUNT(*)
FROM titanic_train
GROUP BY Transported;

SELECT ROUND(SUM(Transported = 'True')  / COUNT(*) * 100, 1) AS true_pct,
       ROUND(SUM(Transported = 'False') / COUNT(*) * 100, 1) AS false_pct
FROM titanic_train;

-- -------------------------------------------------------------
-- 5. 결측치 (pandas의 df.isna().sum())
-- -------------------------------------------------------------
SELECT
    COUNT(*)                   AS `전체행의 수`,
    SUM(HomePlanet IS NULL)    AS `HomePlanet 결측`,
    SUM(CryoSleep IS NULL)     AS `CryoSleep 결측`,
    SUM(Cabin IS NULL)         AS `Cabin 결측`,
    SUM(Destination IS NULL)   AS `Destination 결측`,
    SUM(Age IS NULL)           AS `Age 결측`,
    SUM(VIP IS NULL)           AS `VIP 결측`,
    SUM(RoomService IS NULL)   AS `RoomService 결측`,
    SUM(FoodCourt IS NULL)     AS `FoodCourt 결측`,
    SUM(ShoppingMall IS NULL)  AS `ShoppingMall 결측`,
    SUM(Spa IS NULL)           AS `Spa 결측`,
    SUM(VRDeck IS NULL)        AS `VRDeck 결측`,
    SUM(Name IS NULL)          AS `Name 결측`,
    SUM(Transported IS NULL)   AS `Transported 결측`
FROM titanic_train;

-- 결측이 하나라도 있는 행 수
SELECT COUNT(*)
FROM titanic_train
WHERE HomePlanet IS NULL OR CryoSleep IS NULL OR Cabin IS NULL
   OR Destination IS NULL OR Age IS NULL OR VIP IS NULL
   OR RoomService IS NULL OR FoodCourt IS NULL OR ShoppingMall IS NULL
   OR Spa IS NULL OR VRDeck IS NULL;
-- 결측치는 여기서 처리하지 않고 전처리 단계(Python)에서 처리

-- -------------------------------------------------------------
-- 6. 범주형 분포 (고유값, 최빈값) — NULL 표시 방법 3가지
-- -------------------------------------------------------------
SELECT HomePlanet, COUNT(*) FROM titanic_train GROUP BY HomePlanet ORDER BY COUNT(*) DESC;
SELECT CryoSleep,  COUNT(*) FROM titanic_train GROUP BY CryoSleep  ORDER BY COUNT(*) DESC;

SELECT IF(Destination IS NULL, '결측치', Destination) AS Destination, COUNT(*)
FROM titanic_train GROUP BY Destination ORDER BY COUNT(*) DESC;

SELECT CASE WHEN Destination IS NULL THEN '결측치' ELSE Destination END AS Destination, COUNT(*)
FROM titanic_train GROUP BY Destination ORDER BY COUNT(*) DESC;

SELECT COALESCE(VIP, '결측치') AS VIP, COUNT(*)
FROM titanic_train GROUP BY VIP ORDER BY COUNT(*) DESC;

-- -------------------------------------------------------------
-- 7. 수치형 기술통계
-- -------------------------------------------------------------
SELECT COUNT(Age), MIN(Age), ROUND(AVG(Age), 1), MAX(Age),
       ROUND(VARIANCE(Age), 1), ROUND(STDDEV(Age), 1)
FROM titanic_train;

SELECT COUNT(RoomService), MIN(RoomService), ROUND(AVG(RoomService), 1), MAX(RoomService),
       ROUND(VARIANCE(RoomService), 1), ROUND(STDDEV(RoomService), 1)
FROM titanic_train;

SELECT COUNT(VRDeck), MIN(VRDeck), ROUND(AVG(VRDeck), 1), MAX(VRDeck),
       ROUND(VARIANCE(VRDeck), 1), ROUND(STDDEV(VRDeck), 1)
FROM titanic_train;

-- 서비스 사용료 합계 상위 승객
SELECT Name, VIP, (RoomService + FoodCourt + ShoppingMall + VRDeck) AS `서비스 사용료`
FROM titanic_train
ORDER BY `서비스 사용료` DESC;

-- -------------------------------------------------------------
-- 8. 논리 검증: 나이 범위 0 ~ 80
-- -------------------------------------------------------------
SELECT Name, Age
FROM titanic_train
WHERE Age < 0 OR Age > 80;

-- 나이대 분포
SELECT x AS age_group, COUNT(*)
FROM (SELECT CASE WHEN Age IS NULL THEN '결측치'
                  WHEN Age < 10 THEN '어린이'
                  WHEN Age < 20 THEN '10대'
                  WHEN Age < 30 THEN '20대'
                  WHEN Age < 40 THEN '30대'
                  WHEN Age < 50 THEN '40대'
                  WHEN Age < 60 THEN '50대'
                  ELSE '60대이상' END AS x
      FROM titanic_train) t
GROUP BY x
ORDER BY x;

-- -------------------------------------------------------------
-- 9. 파생변수: Cabin = 갑판/호/측면 (예: B/0/P)
-- -------------------------------------------------------------
SELECT
    SUBSTRING_INDEX(Cabin, '/', 1)                           AS deck,   -- B
    SUBSTRING_INDEX(SUBSTRING_INDEX(Cabin, '/', 2), '/', -1) AS num,    -- 0
    SUBSTRING_INDEX(Cabin, '/', -1)                          AS side    -- P
FROM titanic_train
WHERE Cabin IS NOT NULL;

SELECT SUBSTRING_INDEX(Cabin, '/', 1) AS deck, COUNT(*)
FROM titanic_train
GROUP BY deck
ORDER BY deck;

SELECT SUBSTRING_INDEX(Cabin, '/', -1) AS side, COUNT(*)
FROM titanic_train
GROUP BY side
ORDER BY side;

SELECT SUBSTRING_INDEX(Cabin, '/', 1) AS deck, SUBSTRING_INDEX(Cabin, '/', -1) AS side, COUNT(*)
FROM titanic_train
GROUP BY deck, side
ORDER BY deck, side;

-- -------------------------------------------------------------
-- 10. 범주형 변수끼리의 관계
-- -------------------------------------------------------------
SELECT HomePlanet, Destination, COUNT(*) FROM titanic_train GROUP BY HomePlanet, Destination ORDER BY HomePlanet, Destination;
SELECT Destination, CryoSleep, COUNT(*)  FROM titanic_train GROUP BY Destination, CryoSleep  ORDER BY Destination, CryoSleep;
SELECT VIP, CryoSleep, COUNT(*)          FROM titanic_train GROUP BY VIP, CryoSleep          ORDER BY VIP, CryoSleep;
SELECT HomePlanet, CryoSleep, COUNT(*)   FROM titanic_train GROUP BY HomePlanet, CryoSleep   ORDER BY HomePlanet, CryoSleep;

-- -------------------------------------------------------------
-- 11. X와 y의 관계
-- -------------------------------------------------------------
-- 타깃별 서비스 이용 금액·나이 평균
SELECT Transported, COUNT(*),
       ROUND(AVG(RoomService), 1)  AS avg_room,
       ROUND(AVG(FoodCourt), 1)    AS avg_food,
       ROUND(AVG(ShoppingMall), 1) AS avg_mall,
       ROUND(AVG(Spa), 1)          AS avg_spa,
       ROUND(AVG(Age), 1)          AS avg_age,
       MAX(Age), MIN(Age)
FROM titanic_train
GROUP BY Transported;

-- 나이대별 Transported 성공 여부
SELECT Transported,
       CASE WHEN Age < 10 THEN '0대'
            WHEN Age < 20 THEN '10대'
            WHEN Age < 30 THEN '20대'
            WHEN Age < 40 THEN '30대'
            WHEN Age < 50 THEN '40대'
            WHEN Age < 60 THEN '50대'
            ELSE '60대이상' END AS ages,
       COUNT(*)
FROM titanic_train
WHERE Age IS NOT NULL
GROUP BY Transported, ages
ORDER BY ages;
-- 수치형 X와 y의 상관계수, 히트맵은 Python(corr(), heatmap())으로 이어서 확인
