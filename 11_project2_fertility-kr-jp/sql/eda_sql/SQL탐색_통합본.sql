-- #####################################################################
-- SQL 데이터 탐색 보고서 (팀 통합본)
-- 프로젝트 : 한국·일본 지역별 합계출산율 비교와 머신러닝 예측
-- 일정     : 11/12(목) 개인 SQL 작성 → 11/13(금) 통합
-- 실행     : MySQL Workbench에서 sql/fertility_db.sql을 먼저 실행한 뒤 이 파일 전체 실행(번개 아이콘)
-- #####################################################################
--
-- [보고서 메타정보]
-- | 항목                      | 내용 |
-- |---------------------------|------|
-- | 작성자                    | 전정재 · 한지용 · 김주영(팀장) · 권준 |
-- | 작성일                    | 2026-11-13 (개인 작성 11/12) |
-- | 데이터셋 / 테이블         | fertility_kr_jp.region_year (지역명·권역은 region 조인, 국가 장기 추이는 national_tfr) |
-- | 데이터 기준 기간          | 2000 ~ 2025년 (national_tfr는 1960 ~ 2025년) |
-- | MySQL 버전 / 실행 환경    | MySQL 8.0 / MySQL Workbench |
-- | 분석 목적 / 업무 질문     | 한·일 지역 출산율을 설명하는 요인을 찾고 다음 해 출산율을 예측하기 전에 데이터 구조·분포·품질을 확인 |
-- | 목표변수                  | tfr (합계출산율, 회귀) |
-- | 사용한 필터 조건          | 기본은 전체 행. 권역·밀도 비교는 2023년, 범주-목표 비교는 2005 ~ 2023년 |
-- | 분석 시 유의사항          | 두 나라 수준 차이가 커서 국가별로 나눠 계산. 지역 단순 평균(인구 가중 아님) |
--
-- [담당 분배]
-- | 담당         | 역할                 | 맡은 장                                                              | 쿼리 수 | 개인 파일 |
-- |--------------|----------------------|----------------------------------------------------------------------|--------:|-----------|
-- | 한지용       | 데이터 구조·품질     | 1. 스키마 및 기본 구조 / 2. 자료형 및 컬럼 명세 / 9. 데이터 품질 이슈 | 22      | 01_한지용_구조_자료형_품질.sql |
-- | 김주영(팀장) | 기술 통계·변수 관계  | 3. 수치형 기술 통계 / 4. 범주형 기술 통계 / 11. 변수 간 중복 정보      | 14      | 02_김주영_기술통계_변수관계.sql |
-- | 권준         | 그룹 비교·시간 흐름  | 5. 그룹별 수치 통계 / 10. 시간 흐름 탐색                               | 11      | 03_권준_그룹비교_시간흐름.sql |
-- | 전정재       | 목표변수·통합        | 6. 목표변수 요약 / 7. 수치형-목표 관계 / 8. 범주형-목표 관계 / 12. 요약 | 12      | 04_전정재_목표변수_관계.sql, 통합본 |
-- | 합계         |                      | 12개 장                                                              | 59      | |
--
-- [팀원별 작업 내용]
-- - 한지용 (1·2·9장, 쿼리 22개)
--   구조: 전체 행·열 수, 국가별 지역 수와 기간, (region_id, year) 키 중복, 지역 마스터 외래키, 빠진 연도 확인
--   컬럼 사전: 자료형·실제 값·단위를 같이 보고 컬럼마다 분석상 역할(식별자·목표·규모·설명변수) 정리
--   데이터 품질: 결측 위치, 값 범위, 논리 모순, 단위, 급변 값, IQR 이상값, 행정구역 변경 검사 → 전처리 후보 목록 작성
-- - 김주영 (3·4·11장, 쿼리 14개, 팀장)
--   수치형: 모든 수치 변수의 유효 수·결측·평균·표준편차·사분위수, 평균과 중앙값 차이로 치우침 확인
--   범주형: 국가·권역·지역 코드별 행 수와 비율, 희소 범주, 공백·대소문자·코드 형식 오류 점검
--   변수 관계: births·조출생률, 인구밀도·인구처럼 겹치는 정보와 공통 변수 7개 중 상관이 큰 쌍 정리
-- - 권준 (5·10장, 쿼리 11개)
--   그룹 비교: 국가×시기, 권역, 한국 수도권·비수도권, 대도시권(인구밀도 상위 25%)별 출산율·혼인 지표 비교
--   시간 흐름: 연도별 지역 수와 변수별 마지막 연도, 지역 평균 추이와 지역 간 편차, 국가 장기 추이(최저 연도, 초저출산 진입)
-- - 전정재 (6·7·8·12장, 쿼리 12개)
--   목표변수: tfr 분포와 상·하위 지역, 목표 누수 후보(births), 내년 예측용 1년 변화량 확인
--   수치형-목표: 국가별 상관계수, 4분위 구간별 평균 tfr, 같은 해 안에서 비교해 시간 효과를 뺀 관계
--   범주형-목표: 권역별 tfr, 2005년과 2025년 지역 순위 상관, 2023 → 2025년 반등 폭이 큰 지역
--   통합: 4명 결과를 하나로 합치고 12장 요약(핵심 발견·다음 단계·분석 한계) 작성
--
-- [실행 전 꼭 확인]  ※ 이걸 안 하면 오류가 납니다
--  1) sql/fertility_db.sql 을 먼저 전체 실행해 fertility_kr_jp DB를 만든다
--     안 하면 첫 줄 USE에서  Error Code: 1049. Unknown database 'fertility_kr_jp'  가 뜨고 멈춤
--  2) 이 통합본은 결과 탭이 62개라 Workbench 기본 제한(50개)을 넘는다. 실행 전에
--     Edit > Preferences > SQL Editor > Query Editor > 'Max number of result sets' 를 50 → 100 으로 바꾸고 OK
--     그냥 실행하면 10장에서 'Maximum result count reached' 창이 뜸
--     - No  : 끝까지 실행되지만 10·11장 결과 탭이 안 보임
--     - Yes : 중단되고 연결이 꼬여서 다음 실행부터 오류(Commands out of sync)
--             → Query > Reconnect to Server 누른 뒤 설정 바꾸고 다시 실행
--     설정을 못 바꾸면 장 단위로 블록을 드래그해서 선택한 뒤 번개 아이콘으로 나눠 실행해도 됨
--  3) MySQL 8.0 이상에서 실행한다 (SELECT VERSION(); 으로 확인. 8.0·8.4에서 오류 없이 실행 확인)
--  4) 파일 전체 실행은 번개 아이콘(Ctrl+Shift+Enter). 커서 달린 번개(Ctrl+Enter)는 커서 위치 쿼리 하나만 실행
--
-- [템플릿과 다르게 쓴 부분]
-- - MySQL 8.0에는 PERCENTILE_CONT 함수가 없어서 분위수는 ROW_NUMBER() 위치값으로 계산했다 (3-2, 9-8)
-- - 템플릿의 year_month는 MySQL 예약어라 별칭으로 쓰면 오류가 난다. 이 데이터는 연 단위라 월별 쿼리는 쓰지 않았다
-- - 테이블에 국가 컬럼이 없어서 국가는 LEFT(region_id, 2)로 구했다
-- - [결과]는 실행해서 나온 값, [해석]은 그걸 보고 판단한 내용

USE fertility_kr_jp;


-- =====================================================================
-- 1. 스키마 및 기본 구조
-- =====================================================================
-- 담당: 한지용
-- 테이블이 한 행에 무엇을 담는지(grain), 행·열 수, 키, 기간을 먼저 확인한다.
-- region_year 는 "지역 1곳의 1년치 지표"가 한 행이라고 보고, 그게 맞는지 검증한다.

-- 1-1. 전체 행 수
SELECT COUNT(*) AS row_count
FROM region_year;
-- [결과] 1,652행

-- 1-2. 컬럼 수
SELECT COUNT(*) AS column_count
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'region_year';
-- [결과] 17개 컬럼

-- 1-3. 컬럼·키·인덱스 목록과 실제 DDL
SHOW FULL COLUMNS FROM region_year;
SHOW INDEX FROM region_year;
SHOW CREATE TABLE region_year;
-- [결과] PK = (region_id, year) 복합키, region_id는 region 테이블 외래키. 그 외 인덱스는 없음
--        컬럼 COMMENT는 비어 있음 (DDL 파일의 -- 주석은 DB에 저장되지 않음)

-- 1-4. 국가별 행 수·지역 수·기간 (region_id 앞 두 글자가 국가 코드)
SELECT LEFT(region_id, 2)        AS country,
       COUNT(*)                  AS row_count,
       COUNT(DISTINCT region_id) AS region_count,
       MIN(year)                 AS first_year,
       MAX(year)                 AS last_year
FROM region_year
GROUP BY LEFT(region_id, 2);
-- [결과] 일본 47개 지역 1,222행, 한국 17개 지역 430행. 두 나라 모두 2000~2025년

-- 1-5. 26개 연도(2000~2025)가 다 있지 않은 지역
SELECT region_id,
       COUNT(*)  AS year_count,
       MIN(year) AS first_year,
       MAX(year) AS last_year
FROM region_year
GROUP BY region_id
HAVING COUNT(*) <> 26;
-- [결과] 세종(KR-29)만 14개 연도(2012~2025). 2012년 출범이라 그 전 행이 없음
--        나머지 63개 지역은 26개 연도가 모두 있음

-- 1.2 키 후보와 중복 행 ------------------------------------------------

-- 1-6. (region_id, year) 조합이 유일한지
SELECT COUNT(*)                                  AS row_count,
       COUNT(DISTINCT region_id, year)           AS distinct_key_count,
       COUNT(*) - COUNT(DISTINCT region_id, year) AS duplicate_gap
FROM region_year;
-- [결과] 전체 1,652행 = 고유 키 1,652개 → 중복 0

-- 1-7. 중복 키 값 목록 (0건이어야 정상)
SELECT region_id, year, COUNT(*) AS records
FROM region_year
GROUP BY region_id, year
HAVING COUNT(*) > 1
ORDER BY records DESC
LIMIT 100;
-- [결과] 0건

-- 1-8. 지역 마스터(region)에 없는 region_id (외래키 확인)
SELECT y.region_id, COUNT(*) AS row_count
FROM region_year AS y
LEFT JOIN region AS r
       ON r.region_id = y.region_id
WHERE r.region_id IS NULL
GROUP BY y.region_id;
-- [결과] 0건 (모든 region_id가 region 마스터에 있음)

-- [관찰 및 해석]
-- - 한 행의 단위: 지역 1곳 × 연도 1개 (예: KR-11 서울의 2023년 값)
-- - 기본키/후보키: (region_id, year). 1-6·1-7에서 중복 0건, 1-8에서 마스터에 없는 코드 0건
-- - 구조 특징: 한·일 자료를 한 테이블에 세로로 쌓은 형태. 국가 컬럼이 따로 없어서 region_id 앞 두 글자로 구분
--              두 나라 고유 변수가 같은 테이블에 있어서 상대 국가 행은 구조적으로 NULL (2-4, 9-1)
-- - 추가 확인: 세종 출범 전(2011년까지)은 충남에 포함돼 있었음 → 충남 2012년 전후 값이 끊기는지 9-10에서 확인


-- =====================================================================
-- 2. 자료형 및 컬럼 명세
-- =====================================================================
-- 담당: 한지용
-- 컬럼 이름만 보고 의미를 단정하지 않고, DB 자료형과 실제 값을 같이 본다.

-- 2-1. 컬럼 사전 원본
SELECT COLUMN_NAME,
       COLUMN_TYPE,
       IS_NULLABLE,
       COLUMN_KEY,
       COLUMN_DEFAULT,
       EXTRA,
       COLUMN_COMMENT
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME = 'region_year'
ORDER BY ORDINAL_POSITION;
-- [결과] region_id만 VARCHAR, 나머지는 SMALLINT·INT·DECIMAL. NULL 불가는 키 2개뿐

-- 2-2. 값 미리보기
SELECT *
FROM region_year
LIMIT 20;

-- 2-3. 같은 해(2023) 한국·일본 행을 5개씩 비교
(SELECT * FROM region_year WHERE region_id LIKE 'KR%' AND year = 2023 ORDER BY region_id LIMIT 5)
UNION ALL
(SELECT * FROM region_year WHERE region_id LIKE 'JP%' AND year = 2023 ORDER BY region_id LIMIT 5);
-- [결과] 한국 행은 job_ratio·waitlist_per10k_child가 NULL, 일본 행은 female_emp_rate·private_edu·house_price_growth가 NULL
--        tfr 소수 자릿수가 다름: 한국 셋째 자리(0.552), 일본 둘째 자리(1.06)

-- 2-4. 국가 고유 변수가 어느 나라 행에 값이 있는지 (값이 있는 행 수)
SELECT LEFT(region_id, 2)            AS country,
       COUNT(female_emp_rate)        AS female_emp_rate,
       COUNT(private_edu)            AS private_edu,
       COUNT(house_price_growth)     AS house_price_growth,
       COUNT(job_ratio)              AS job_ratio,
       COUNT(waitlist_per10k_child)  AS waitlist_per10k_child
FROM region_year
GROUP BY LEFT(region_id, 2);
-- [결과] 한국 고유 3개는 한국 행에만 값이 있음 (425·284·348행)
--        일본 고유 2개는 일본 행에만 값이 있음 (1,222·1,128행)

-- 2.1 컬럼 사전 (쿼리 2-1 ~ 2-4 결과를 정리)
-- | 컬럼명                | DB 자료형     | NULL | 키    | 업무상 의미             | 분석상 역할        | 단위 / 값 예시           | 메모 |
-- |-----------------------|---------------|------|-------|-------------------------|--------------------|--------------------------|------|
-- | region_id             | varchar(10)   | NO   | PK,FK | 지역 코드               | 식별자             | KR-11, JP-13             | 앞 2자리 = 국가 |
-- | year                  | smallint      | NO   | PK    | 연도                    | 시간               | 2000 ~ 2025              | 숫자형이지만 시간 축 |
-- | tfr                   | decimal(5,3)  | YES  |       | 합계출산율              | 목표변수           | 명, 0.552 ~ 1.960        | 일본은 소수 2자리 |
-- | births                | int           | YES  |       | 출생아 수               | 규모 (누수 후보)   | 명, 1,054 ~ 141,704      | 모델 입력 제외 |
-- | population            | decimal(14,1) | YES  |       | 인구                    | 규모               | 명, 103,384 ~ 14,236,627 | 한국은 연앙인구라 .5 있음 |
-- | marriage_rate         | decimal(6,3)  | YES  |       | 조혼인율                | 수치               | 인구 천 명당 건, 3.9     | 일본은 혼인건수÷인구로 계산 |
-- | fm_age_f              | decimal(5,2)  | YES  |       | 여성 평균초혼연령       | 수치               | 세, 32.42                | 일본은 소수 1자리 |
-- | aged_share            | decimal(6,3)  | YES  |       | 65세 이상 인구 비율     | 수치               | %, 18.02                 | |
-- | density               | decimal(10,1) | YES  |       | 인구밀도                | 수치 (치우침 큼)   | 명/km², 15,506           | 모델에는 로그 변환 |
-- | net_mig_rate          | decimal(6,3)  | YES  |       | 순이동률                | 수치               | %, -0.3                  | 세종 극단값 |
-- | income_rel            | decimal(6,4)  | YES  |       | 1인당 소득 (전국 = 1)   | 수치               | 비율, 1.51               | 화폐 단위를 없앤 값 |
-- | daycare_per10k        | decimal(7,3)  | YES  |       | 보육시설 수             | 수치               | 인구 1만 명당 곳, 4.75   | 두 나라 시설 범위가 다름 |
-- | female_emp_rate       | decimal(5,2)  | YES  |       | 여성 고용률             | 수치 (한국)        | %, 54.0                  | |
-- | private_edu           | decimal(6,2)  | YES  |       | 학생 1인당 월 사교육비  | 수치 (한국)        | 만원, 62.8               | 2009년부터 |
-- | house_price_growth    | decimal(7,3)  | YES  |       | 주택매매가격 상승률     | 수치 (한국)        | %, -2.03                 | 2004 ~ 2024년 |
-- | job_ratio             | decimal(5,2)  | YES  |       | 유효구인배율            | 수치 (일본)        | 배, 1.06                 | |
-- | waitlist_per10k_child | decimal(8,3)  | YES  |       | 보육 대기아동           | 수치 (일본)        | 아동 1만 명당 명, 1.2    | 0이 많음 |

-- [해석 메모]
-- - 숫자형이지만 시간으로 다룰 컬럼: year. 날짜형 컬럼은 없음
-- - 분석에서 제외하거나 따로 다룰 컬럼: region_id(식별자), births·population(지역 크기를 나타내는 규모 변수, births는 누수 후보)
-- - 단위·정의 확인이 필요한 컬럼: daycare_per10k(한국 어린이집과 일본 보육소의 범위 차이),
--   tfr 소수 자릿수 차이(한국 3자리, 일본 2자리), density(대구 2023년 행정구역 변경, 9-10)


-- =====================================================================
-- 3. 수치형 변수 기술 통계
-- =====================================================================
-- 담당: 김주영
-- 한국과 일본은 수준 자체가 달라서(예: 인구밀도, 보육시설 정의) 두 나라를 섞은 통계는
-- 해석이 어렵다. 그래서 모든 통계를 국가별로 나눠서 본다.
--
-- 분석 대상 수치형 변수
--   포함 : tfr, marriage_rate, fm_age_f, aged_share, density, net_mig_rate, income_rel,
--          daycare_per10k (공통 8개)
--          female_emp_rate, private_edu, house_price_growth (한국만)
--          job_ratio, waitlist_per10k_child (일본만)
--   별도 : births, population → 규모 변수라 지역 크기에 좌우됨. 3-1에서만 범위 확인
--   제외 : region_id(식별자), year(시간 → 10장에서 다룸)

-- 3-1. 기본 요약 예시 (한 컬럼씩 볼 때 쓰는 형태: tfr)
SELECT LEFT(region_id, 2)          AS country,
       COUNT(*)                    AS total_rows,
       COUNT(tfr)                  AS non_null_count,
       SUM(tfr IS NULL)            AS null_count,
       COUNT(DISTINCT tfr)         AS distinct_count,
       MIN(tfr)                    AS min_value,
       MAX(tfr)                    AS max_value,
       ROUND(AVG(tfr), 3)          AS mean_value,
       ROUND(STDDEV_SAMP(tfr), 3)  AS sample_stddev,
       MIN(births)                 AS min_births,
       MAX(births)                 AS max_births,
       MIN(population)             AS min_population,
       MAX(population)             AS max_population
FROM region_year
GROUP BY LEFT(region_id, 2);
-- [결과] tfr 결측 0. 한국 0.552 ~ 1.893 (평균 1.171, 표준편차 0.247), 일본 0.960 ~ 1.960 (평균 1.411, 표준편차 0.153)
--        고유값 수가 일본 91개, 한국 347개 → 일본은 소수 둘째 자리까지만 공표돼서 값이 많이 겹침
--        출생아 수 1,054 ~ 141,704명, 인구 10만 ~ 1,424만 명으로 지역 규모 차이가 매우 큼

-- 3-2. 모든 수치형 변수 한 번에: 유효 수, 결측, 고유값, 평균, 표준편차, 최소, Q1, 중앙값, Q3, 최대
--      MySQL 8.0에는 PERCENTILE_CONT가 없어서 ROW_NUMBER로 위치를 구하고 선형 보간했다.
--      (pandas quantile 기본값과 같은 방식)
WITH long_v AS (
    SELECT LEFT(region_id, 2) AS country, 'tfr' AS var, tfr AS val FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'marriage_rate',         marriage_rate         FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'fm_age_f',              fm_age_f              FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'aged_share',            aged_share            FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'density',               density               FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'net_mig_rate',          net_mig_rate          FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'income_rel',            income_rel            FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'daycare_per10k',        daycare_per10k        FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'female_emp_rate',       female_emp_rate       FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'private_edu',           private_edu           FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'house_price_growth',    house_price_growth    FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'job_ratio',             job_ratio             FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'waitlist_per10k_child', waitlist_per10k_child FROM region_year
),
basic AS (
    SELECT country, var,
           COUNT(val)          AS non_null_count,
           SUM(val IS NULL)    AS null_count,
           COUNT(DISTINCT val) AS distinct_count,
           AVG(val)            AS mean_value,
           STDDEV_SAMP(val)    AS sample_stddev,
           MIN(val)            AS min_value,
           MAX(val)            AS max_value
    FROM long_v
    GROUP BY country, var
),
ranked AS (
    SELECT country, var, val,
           ROW_NUMBER() OVER (PARTITION BY country, var ORDER BY val) AS rn,
           COUNT(*)     OVER (PARTITION BY country, var)              AS n
    FROM long_v
    WHERE val IS NOT NULL
),
pos AS (
    SELECT country, var, n,
           MAX(CASE WHEN rn = FLOOR(0.25 * (n - 1)) + 1 THEN val END) AS q1_lo,
           MAX(CASE WHEN rn = CEIL(0.25 * (n - 1)) + 1  THEN val END) AS q1_hi,
           MAX(CASE WHEN rn = FLOOR(0.50 * (n - 1)) + 1 THEN val END) AS q2_lo,
           MAX(CASE WHEN rn = CEIL(0.50 * (n - 1)) + 1  THEN val END) AS q2_hi,
           MAX(CASE WHEN rn = FLOOR(0.75 * (n - 1)) + 1 THEN val END) AS q3_lo,
           MAX(CASE WHEN rn = CEIL(0.75 * (n - 1)) + 1  THEN val END) AS q3_hi
    FROM ranked
    GROUP BY country, var, n
)
SELECT b.country,
       b.var,
       b.non_null_count,
       b.null_count,
       b.distinct_count,
       ROUND(b.mean_value, 3)    AS mean_value,
       ROUND(b.sample_stddev, 3) AS sample_stddev,
       ROUND(b.min_value, 3)     AS min_value,
       ROUND(p.q1_lo + (0.25 * (p.n - 1) - FLOOR(0.25 * (p.n - 1))) * (p.q1_hi - p.q1_lo), 3) AS q1,
       ROUND(p.q2_lo + (0.50 * (p.n - 1) - FLOOR(0.50 * (p.n - 1))) * (p.q2_hi - p.q2_lo), 3) AS median_value,
       ROUND(p.q3_lo + (0.75 * (p.n - 1) - FLOOR(0.75 * (p.n - 1))) * (p.q3_hi - p.q3_lo), 3) AS q3,
       ROUND(b.max_value, 3)     AS max_value
FROM basic AS b
INNER JOIN pos AS p
        ON p.country = b.country AND p.var = b.var
ORDER BY b.country DESC, FIELD(b.var, 'tfr', 'marriage_rate', 'fm_age_f', 'aged_share', 'density',
         'net_mig_rate', 'income_rel', 'daycare_per10k', 'female_emp_rate', 'private_edu',
         'house_price_growth', 'job_ratio', 'waitlist_per10k_child');
-- [결과] 국가별 기술 통계 (2026-11-11 실행)
-- | 국가 | 컬럼                  | 유효 수 | 결측 | 고유값 | 평균     | 표준편차 | 최소    | Q1      | 중앙값  | Q3       | 최대      |
-- |------|-----------------------|---------|------|--------|----------|----------|---------|---------|---------|----------|-----------|
-- | KR   | tfr                   | 430     | 0    | 347    | 1.171    | 0.247    | 0.552   | 0.975   | 1.206   | 1.358    | 1.893     |
-- | KR   | marriage_rate         | 430     | 0    | 48     | 5.374    | 1.101    | 3.000   | 4.500   | 5.500   | 6.200    | 8.200     |
-- | KR   | fm_age_f              | 430     | 0    | 316    | 29.206   | 1.663    | 25.350  | 27.858  | 29.470  | 30.543   | 32.440    |
-- | KR   | aged_share            | 430     | 0    | 425    | 13.199   | 5.021    | 3.963   | 9.375   | 12.746  | 16.518   | 27.857    |
-- | KR   | density               | 427     | 3    | 399    | 2171.604 | 3780.027 | 88.200  | 219.550 | 761.300 | 2771.650 | 16364.000 |
-- | KR   | net_mig_rate          | 430     | 0    | 52     | 0.185    | 2.428    | -2.900  | -0.500  | -0.200  | 0.300    | 29.000    |
-- | KR   | income_rel            | 429     | 1    | 391    | 0.910    | 0.229    | 0.661   | 0.777   | 0.837   | 0.921    | 1.800     |
-- | KR   | daycare_per10k        | 414     | 16   | 404    | 6.771    | 1.835    | 3.021   | 5.410   | 6.456   | 7.951    | 11.828    |
-- | KR   | female_emp_rate       | 425     | 5    | 160    | 50.463   | 4.568    | 39.400  | 47.200  | 49.900  | 53.000   | 66.000    |
-- | KR   | private_edu           | 284     | 146  | 181    | 27.662   | 9.491    | 15.500  | 20.375  | 25.050  | 32.500   | 67.300    |
-- | KR   | house_price_growth    | 348     | 82   | 331    | 1.934    | 5.368    | -17.735 | -1.027  | 1.114   | 3.554    | 37.006    |
-- | JP   | tfr                   | 1222    | 0    | 91     | 1.411    | 0.153    | 0.960   | 1.310   | 1.410   | 1.510    | 1.960     |
-- | JP   | marriage_rate         | 1128    | 94   | 947    | 4.807    | 0.832    | 2.519   | 4.274   | 4.790   | 5.323    | 7.278     |
-- | JP   | fm_age_f              | 1128    | 94   | 46     | 28.451   | 0.928    | 26.100  | 27.700  | 28.700  | 29.100   | 30.700    |
-- | JP   | aged_share            | 1222    | 0    | 1180   | 26.168   | 5.08     | 12.842  | 22.474  | 26.043  | 30.141   | 39.681    |
-- | JP   | density               | 1175    | 47   | 1038   | 652.062  | 1166.834 | 64.300  | 175.250 | 269.500 | 486.050  | 6444.700  |
-- | JP   | net_mig_rate          | 1175    | 47   | 115    | -0.142   | 0.204    | -1.580  | -0.270  | -0.160  | -0.050   | 0.740     |
-- | JP   | income_rel            | 1175    | 47   | 863    | 0.896    | 0.156    | 0.620   | 0.808   | 0.883   | 0.945    | 1.860     |
-- | JP   | daycare_per10k        | 1175    | 47   | 922    | 2.180    | 0.711    | 0.518   | 1.625   | 2.082   | 2.675    | 4.484     |
-- | JP   | job_ratio             | 1222    | 0    | 169    | 0.924    | 0.414    | 0.210   | 0.560   | 0.905   | 1.240    | 2.000     |
-- | JP   | waitlist_per10k_child | 1128    | 94   | 864    | 7.857    | 12.98    | 0.000   | 0.383   | 3.535   | 10.292   | 104.476   |

-- 3-3. 치우침 확인: 평균과 중앙값 차이를 표준편차로 나눈 값 (|값|이 0.2를 넘으면 치우친 편)
WITH long_v AS (
    SELECT LEFT(region_id, 2) AS country, 'density' AS var, density AS val FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'net_mig_rate', net_mig_rate FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'income_rel',   income_rel   FROM region_year
    UNION ALL SELECT LEFT(region_id, 2), 'waitlist_per10k_child', waitlist_per10k_child FROM region_year
),
ranked AS (
    SELECT country, var, val,
           ROW_NUMBER() OVER (PARTITION BY country, var ORDER BY val) AS rn,
           COUNT(*)     OVER (PARTITION BY country, var)              AS n
    FROM long_v
    WHERE val IS NOT NULL
)
SELECT country, var,
       ROUND(AVG(val), 3) AS mean_value,
       ROUND(AVG(CASE WHEN rn IN (FLOOR((n + 1) / 2), CEIL((n + 1) / 2)) THEN val END), 3) AS median_value,
       ROUND((AVG(val) - AVG(CASE WHEN rn IN (FLOOR((n + 1) / 2), CEIL((n + 1) / 2)) THEN val END))
             / STDDEV_SAMP(val), 2) AS skew_hint
FROM ranked
GROUP BY country, var
ORDER BY ABS(skew_hint) DESC;
-- [결과] 평균이 중앙값보다 뚜렷이 큰(오른쪽 꼬리) 변수
--        한국 인구밀도 2,172 vs 761, 일본 인구밀도 652 vs 270, 일본 대기아동 7.86 vs 3.54, 한국 소득 0.910 vs 0.837

-- [결과 요약]
-- - 분포가 비대칭이거나 범위가 넓은 변수: 인구밀도(두 나라 모두, 서울·도쿄가 끌어올림) → 로그 변환 필요
--   일본 보육 대기아동은 0이 많고 최대 104.5까지 꼬리가 김
-- - 업무적으로 불가능해 보이는 값: 없음 (9장 범위 검사와 같은 결론)
-- - 두 나라 수준 차이가 큰 변수: 65세 이상 비율(한국 평균 13.2%, 일본 26.2%), 보육시설(한국 6.8, 일본 2.2곳/1만 명)
--   → 보육시설은 시설 범위 정의가 달라 두 나라 수치를 직접 비교하지 않음
-- - 추가 확인: 한국 순이동률 최대 29.0(세종), 일본 소득 최대 1.86(도쿄)


-- =====================================================================
-- 4. 범주형 변수 기술 통계
-- =====================================================================
-- 담당: 김주영
-- region_year 안의 범주 정보는 region_id(지역 코드)뿐이다.
-- 국가는 region_id 앞 두 글자로, 권역·지역명은 region 마스터를 조인해서 본다.
--
-- 분석 대상 범주형 변수
--   region_id (64개 지역 코드) / country (KR, JP) / area_group (한국 2개, 일본 8개 권역)

-- 4-1. 국가별 행 수와 비율 (분모 = 전체 행)
SELECT LEFT(region_id, 2) AS category_value,
       COUNT(*)           AS row_count,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM region_year), 2) AS pct_of_all_rows
FROM region_year
GROUP BY LEFT(region_id, 2)
ORDER BY row_count DESC;
-- [결과] JP 1,222행(73.97%), KR 430행(26.03%) → 그냥 합쳐서 학습하면 일본 패턴이 주도함

-- 4-2. 권역별 행 수와 비율 (분모 = 해당 국가 행)
SELECT r.country,
       r.area_group                AS category_value,
       COUNT(DISTINCT r.region_id) AS region_count,
       COUNT(*)                    AS row_count,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY r.country), 2) AS pct_in_country
FROM region_year AS y
INNER JOIN region AS r
        ON r.region_id = y.region_id
GROUP BY r.country, r.area_group
ORDER BY r.country DESC, row_count DESC;
-- [결과] 한국: 비수도권 14곳 352행(81.86%), 수도권 3곳 78행(18.14%)
--        일본: 中部 9곳(19.15%)이 가장 많고 北海道 1곳(2.13%)이 가장 적음

-- 4-3. 지역 코드별 행 수 (적은 순 10개: 희소 범주 확인)
SELECT y.region_id,
       r.name_ko,
       COUNT(*) AS row_count
FROM region_year AS y
INNER JOIN region AS r
        ON r.region_id = y.region_id
GROUP BY y.region_id, r.name_ko
ORDER BY row_count, y.region_id
LIMIT 10;
-- [결과] 세종 14행이 가장 적고 나머지 지역은 모두 26행

-- 4-4. 결측·공백 값
SELECT SUM(region_id IS NULL)       AS null_count,
       SUM(TRIM(region_id) = '')    AS blank_count
FROM region_year;
-- [결과] NULL 0, 공백 0

-- 4-5. 대소문자·앞뒤 공백을 정리하면 범주가 합쳐지는지
SELECT COUNT(DISTINCT region_id)              AS raw_distinct,
       COUNT(DISTINCT UPPER(TRIM(region_id))) AS normalized_distinct
FROM region_year;
-- [결과] 64 = 64 → 대소문자·공백 표기 차이 없음

-- 4-6. 코드 형식 검사: 'KR-' 또는 'JP-' + 숫자 2자리가 아닌 코드
SELECT region_id, COUNT(*) AS row_count
FROM region_year
WHERE region_id NOT REGEXP '^(KR|JP)-[0-9]{2}$'
GROUP BY region_id;
-- [결과] 0건 (모든 코드가 'KR-00' / 'JP-00' 형식)

-- 4-7. 지역 마스터 표기 확인: 같은 이름이 두 번 이상 나오는지
SELECT name_ko, COUNT(*) AS cnt
FROM region
GROUP BY name_ko
HAVING COUNT(*) > 1;
-- [결과] 0건 (지역명 중복 없음)

-- [결과 요약]
-- | 컬럼                         | 고유 범주 수 | 결측 | 주요 범주와 빈도 / 비율                       | 희소 범주              | 코드 의미 확인 |
-- |------------------------------|-------------:|-----:|-----------------------------------------------|------------------------|----------------|
-- | country (region_id 앞 2자리) | 2            | 0    | JP 1,222 (74.0%), KR 430 (26.0%)              | -                      | - |
-- | area_group (region 조인)     | 10           | 0    | 비수도권 352, 中部 234, 九州・沖縄 208        | 北海道 1곳, 수도권 3곳 | 일본 권역명이 일본어로 저장됨 |
-- | region_id                    | 64           | 0    | 지역당 26행                                   | 세종 14행              | 시도·도도부현 코드와 일치 |
-- - 표기 불일치: 없음. 다만 권역명이 한국은 한글, 일본은 일본어라 보고서·대시보드에서는 한글로 바꿔 표시
-- - 범주 수가 많은 컬럼: region_id(64개) → 모델 입력이 아니라 지역 그룹 교차검증 단위로 사용
-- - 北海道처럼 지역이 1곳인 권역은 권역 비교에서 해석 주의


-- =====================================================================
-- 5. 그룹별 수치 변수 통계량
-- =====================================================================
-- 담당: 권준
-- 분석 질문
--   ① 국가 × 시기(2000년대·2010년대·2020년대)별로 출산·혼인 지표가 어떻게 달라졌나?
--   ② 같은 나라 안에서 권역(한국: 수도권/비수도권, 일본: 8개 권역)별 차이는 얼마나 되나?
--   ③ 인구밀도가 높은 대도시권과 나머지 지역의 차이는?
-- 기준: 그룹 크기가 지역 3곳 미만이면 결과가 불안정하다고 보고 따로 표시한다.
-- 주의: 지역 값의 단순 평균이라 인구 가중 국가 평균과는 다르다.

-- 5-1. 국가 × 시기별 합계출산율·조혼인율·여성 초혼연령
SELECT LEFT(region_id, 2) AS country,
       CASE WHEN year < 2010 THEN '2000s'
            WHEN year < 2020 THEN '2010s'
            ELSE '2020s' END AS period,
       COUNT(*)                            AS row_count,
       ROUND(AVG(tfr), 3)                  AS tfr_mean,
       ROUND(STDDEV_SAMP(tfr), 3)          AS tfr_sd,
       MIN(tfr)                            AS tfr_min,
       MAX(tfr)                            AS tfr_max,
       ROUND(AVG(marriage_rate), 2)        AS marriage_rate_mean,
       ROUND(AVG(fm_age_f), 2)             AS fm_age_f_mean,
       COUNT(marriage_rate)                AS marriage_non_null
FROM region_year
GROUP BY country, period
ORDER BY country DESC, period;
-- [결과] 평균 tfr: 한국 2000년대 1.278 → 2010년대 1.256 → 2020년대 0.862 / 일본 1.389 → 1.485 → 1.324
--        조혼인율: 한국 6.10 → 5.57 → 3.91, 일본 5.41 → 4.65 → 3.68
--        여성 초혼연령: 한국 27.40 → 29.75 → 31.15세, 일본 27.55 → 29.01 → 29.31세
--        일본 2020년대 혼인 값은 2023년까지만 있어서 282행 중 188행 기준

-- 5-2. 권역별 비교 (최근 공통 연도 2023년)
SELECT r.country,
       r.area_group                  AS group_value,
       COUNT(*)                      AS region_count,
       ROUND(AVG(y.tfr), 3)          AS tfr_mean,
       MIN(y.tfr)                    AS tfr_min,
       MAX(y.tfr)                    AS tfr_max,
       ROUND(STDDEV_SAMP(y.tfr), 3)  AS tfr_sd,
       ROUND(AVG(y.marriage_rate), 2) AS marriage_rate_mean,
       ROUND(AVG(y.aged_share), 1)   AS aged_share_mean,
       ROUND(AVG(y.income_rel), 3)   AS income_rel_mean,
       CASE WHEN COUNT(*) < 3 THEN '표본 적음' ELSE '' END AS note
FROM region_year AS y
INNER JOIN region AS r
        ON r.region_id = y.region_id
WHERE y.year = 2023
GROUP BY r.country, r.area_group
ORDER BY r.country DESC, tfr_mean DESC;
-- [결과] (2023년) 한국 비수도권 0.822 > 수도권 0.671
--        일본 九州・沖縄 1.455가 가장 높고 関東 1.151, 北海道 1.060(1곳이라 표본 적음)이 낮음

-- 5-3. 한국 수도권 vs 비수도권 합계출산율 추이 (5년 간격 + 최근)
SELECT y.year,
       ROUND(AVG(CASE WHEN r.area_group = '수도권'   THEN y.tfr END), 3) AS capital_tfr,
       ROUND(AVG(CASE WHEN r.area_group = '비수도권' THEN y.tfr END), 3) AS non_capital_tfr,
       ROUND(AVG(CASE WHEN r.area_group = '비수도권' THEN y.tfr END)
           - AVG(CASE WHEN r.area_group = '수도권'   THEN y.tfr END), 3) AS gap
FROM region_year AS y
INNER JOIN region AS r
        ON r.region_id = y.region_id
WHERE r.country = 'KR'
  AND y.year IN (2000, 2005, 2010, 2015, 2020, 2023, 2024, 2025)
GROUP BY y.year
ORDER BY y.year;
-- [결과] 모든 연도에서 비수도권이 높음. 격차 2000년 0.123 → 2015년 0.244(최대) → 2025년 0.131

-- 5-4. 대도시권(국가 안에서 인구밀도 상위 25%) vs 나머지, 2023년
SELECT country,
       density_group,
       COUNT(*)                         AS region_count,
       ROUND(AVG(tfr), 3)               AS tfr_mean,
       ROUND(AVG(marriage_rate), 2)     AS marriage_rate_mean,
       ROUND(AVG(fm_age_f), 2)          AS fm_age_f_mean,
       ROUND(AVG(income_rel), 3)        AS income_rel_mean,
       GROUP_CONCAT(name_ko ORDER BY density DESC SEPARATOR ', ') AS regions
FROM (
    SELECT LEFT(y.region_id, 2) AS country, r.name_ko, y.tfr, y.marriage_rate, y.fm_age_f,
           y.income_rel, y.density,
           CASE WHEN NTILE(4) OVER (PARTITION BY LEFT(y.region_id, 2) ORDER BY y.density DESC) = 1
                THEN '밀도 상위 25%' ELSE '나머지' END AS density_group
    FROM region_year AS y
    INNER JOIN region AS r
            ON r.region_id = y.region_id
    WHERE y.year = 2023
) AS t
GROUP BY country, density_group
ORDER BY country DESC, density_group DESC;
-- [결과] 인구밀도 상위 25%: 한국 0.681(서울·부산·광주·인천·대전) vs 나머지 0.843
--                          일본 1.230(도쿄·오사카 등 12곳) vs 나머지 1.314

-- [비교 결과 및 해석]
-- | 그룹 변수       | 수치 변수 | 그룹별 차이                                         | 그룹 크기 고려           | 해석 / 후속 질문 |
-- |-----------------|-----------|-----------------------------------------------------|--------------------------|------------------|
-- | 국가 × 시기     | tfr       | 한국 2020년대 급락(-0.39), 일본은 2010년대 오른 뒤 하락 | 2020년대는 6개 연도   | 같은 시기 혼인 감소와 겹치는지 7장에서 확인 |
-- | 권역            | tfr       | 일본 남서부(九州・沖縄, 中国) 높고 関東·東北 낮음    | 北海道 1곳               | 권역 차이가 밀도·소득 차이로 설명되는지 |
-- | 수도권 여부     | tfr       | 비수도권이 0.12 ~ 0.24 높음                         | 수도권 3곳               | 2015년 이후 격차가 줄어든 이유 |
-- | 밀도 상위 25%   | tfr       | 한국 -0.16, 일본 -0.08                              | 한국 5곳, 일본 12곳      | 대도시일수록 낮음. 일본 상위 그룹에 출산율 1위 오키나와가 들어 있어 차이가 작게 나옴 |


-- =====================================================================
-- 6. 목표변수 요약
-- =====================================================================
-- 담당: 전정재
-- 목표 정의
--   목표변수 컬럼        : tfr (합계출산율, 여성 1명이 평생 낳을 것으로 예상되는 자녀 수)
--   예측하고자 하는 값    : ① 같은 해 지역 출산율을 설명하는 요인(모델 A)
--                          ② 다음 해 지역 출산율(모델 B, t년 정보로 t+1년 예측)
--   예측 기준 시점        : t년 말까지 공표된 지표 / 목표는 t+1년 tfr
--   분석 유형            : 회귀 (연속형)

-- 6-1. 연속형 목표 요약 (국가별 + 전체)
SELECT IF(GROUPING(country) = 1, '전체', country) AS country,
       COUNT(*)                    AS total_rows,
       COUNT(tfr)                  AS non_null_count,
       SUM(tfr IS NULL)            AS null_count,
       MIN(tfr)                    AS min_value,
       ROUND(AVG(tfr), 3)          AS mean_value,
       ROUND(STDDEV_SAMP(tfr), 3)  AS sample_stddev,
       MAX(tfr)                    AS max_value
FROM (
    SELECT LEFT(region_id, 2) AS country, tfr
    FROM region_year
) AS t
GROUP BY country WITH ROLLUP;
-- [결과] 결측 0. 한국 0.552 ~ 1.893 (평균 1.171), 일본 0.960 ~ 1.960 (평균 1.411), 전체 평균 1.349

-- 6-2. 분포: 0.1 단위 구간별 행 수 (히스토그램 대용)
SELECT FLOOR(tfr * 10) / 10             AS tfr_bin,
       SUM(region_id LIKE 'KR%')        AS kr_rows,
       SUM(region_id LIKE 'JP%')        AS jp_rows,
       RPAD('', SUM(region_id LIKE 'KR%') / 5, '■') AS kr_bar,
       RPAD('', SUM(region_id LIKE 'JP%') / 10, '□') AS jp_bar
FROM region_year
GROUP BY tfr_bin
ORDER BY tfr_bin;
-- [결과] 한국은 0.5 ~ 1.8에 넓게 퍼져 있고 1.2 구간이 가장 많음. 일본은 1.2 ~ 1.6에 몰려 있고 1.4 구간이 가장 많음
--        한국 0.9 미만 73행에 해당하는 일본 행은 없음

-- 6-3. 2025년 국가별 출산율 상위·하위 3개 지역
SELECT country, rank_type, name_ko, tfr
FROM (
    SELECT r.country, r.name_ko, y.tfr,
           ROW_NUMBER() OVER (PARTITION BY r.country ORDER BY y.tfr DESC) AS rn_desc,
           ROW_NUMBER() OVER (PARTITION BY r.country ORDER BY y.tfr ASC)  AS rn_asc
    FROM region_year AS y
    INNER JOIN region AS r
            ON r.region_id = y.region_id
    WHERE y.year = 2025
) AS t
CROSS JOIN (SELECT '상위' AS rank_type UNION ALL SELECT '하위') AS k
WHERE (k.rank_type = '상위' AND t.rn_desc <= 3)
   OR (k.rank_type = '하위' AND t.rn_asc  <= 3)
ORDER BY country DESC, rank_type, tfr DESC;
-- [결과] 2025년 한국 상위: 전남 1.094, 세종 1.061, 충북 0.960 / 하위: 서울 0.632, 부산 0.739, 광주 0.759
--        2025년 일본 상위: 오키나와 1.52, 미야자키 1.46, 후쿠이 1.45 / 하위: 도쿄 0.96, 미야기 1.00, 홋카이도 1.00

-- 6-4. 타깃 누수 점검: 목표를 거의 그대로 담은 컬럼이 있는지
--      조출생률(births / population)과 tfr의 상관, 같은 해 출생아 수와의 상관
SELECT LEFT(region_id, 2) AS country,
       ROUND((AVG(tfr * cbr) - AVG(tfr) * AVG(cbr)) / (STDDEV_POP(tfr) * STDDEV_POP(cbr)), 3) AS corr_tfr_cbr,
       ROUND((AVG(tfr * births) - AVG(tfr) * AVG(births)) / (STDDEV_POP(tfr) * STDDEV_POP(births)), 3) AS corr_tfr_births
FROM (
    SELECT region_id, tfr, births, births / population * 1000 AS cbr
    FROM region_year
) AS t
GROUP BY LEFT(region_id, 2);
-- [결과] tfr–조출생률 상관 한국 0.822, 일본 0.446 / tfr–출생아 수 한국 -0.022, 일본 -0.427

-- 6-5. 내년 예측(모델 B)용 목표: 다음 해 tfr이 있는 행 수와 1년 변화량 분포
SELECT LEFT(region_id, 2)                    AS country,
       COUNT(next_tfr)                       AS rows_with_target,
       ROUND(AVG(next_tfr - tfr), 3)         AS mean_change,
       ROUND(STDDEV_SAMP(next_tfr - tfr), 3) AS sd_change,
       ROUND(SQRT(AVG(POW(next_tfr - tfr, 2))), 4) AS naive_rmse
FROM (
    SELECT region_id, year, tfr,
           LEAD(tfr) OVER (PARTITION BY region_id ORDER BY year) AS next_tfr
    FROM region_year
) AS t
GROUP BY LEFT(region_id, 2);
-- [결과] 다음 해 값이 있는 행: 한국 413, 일본 1,175. 1년 변화량 표준편차 한국 0.084, 일본 0.042
--        '올해 값 = 내년 값'으로 맞혔을 때(나이브) RMSE 한국 0.088, 일본 0.044 → 내년 예측 모델은 이보다 작아야 의미 있음

-- [결과와 위험 검토]
-- - 목표 분포: 두 나라 평균 차이(1.17 vs 1.41)가 커서 통합 모델에는 국가 구분 변수가 필요
-- - 클래스 불균형: 해당 없음(회귀). 다만 행 수가 일본 74%로 기울어 있음
-- - 목표 정의: 일본 tfr은 일본인 기준 공표값이고 소수 2자리 → 국가 간 수준 비교 시 유의
-- - 타깃 누수 후보: births(조출생률로 바꾸면 한국 상관 0.82) → 입력에서 제외
-- - 예측 시점: 일본 2024·2025 혼인 통계 미공표 → 내년 예측 입력에 쓰면 추정값이라고 표시


-- =====================================================================
-- 7. 수치형 변수와 목표변수의 관계
-- =====================================================================
-- 담당: 전정재
-- SQL 요약은 탐색용이다. 상관이 있다고 원인이라고 말할 수 없다.
-- 두 나라를 섞으면 국가 차이가 관계처럼 보이므로 국가별로 따로 계산한다.

-- 7-1. 목표(tfr)와 각 수치 변수의 상관계수 (국가별)
WITH long_v AS (
    SELECT region_id, tfr, 'marriage_rate' AS var, marriage_rate AS val FROM region_year
    UNION ALL SELECT region_id, tfr, 'fm_age_f',              fm_age_f              FROM region_year
    UNION ALL SELECT region_id, tfr, 'aged_share',            aged_share            FROM region_year
    UNION ALL SELECT region_id, tfr, 'log_density',           LN(density)           FROM region_year
    UNION ALL SELECT region_id, tfr, 'net_mig_rate',          net_mig_rate          FROM region_year
    UNION ALL SELECT region_id, tfr, 'income_rel',            income_rel            FROM region_year
    UNION ALL SELECT region_id, tfr, 'daycare_per10k',        daycare_per10k        FROM region_year
    UNION ALL SELECT region_id, tfr, 'female_emp_rate',       female_emp_rate       FROM region_year
    UNION ALL SELECT region_id, tfr, 'private_edu',           private_edu           FROM region_year
    UNION ALL SELECT region_id, tfr, 'house_price_growth',    house_price_growth    FROM region_year
    UNION ALL SELECT region_id, tfr, 'job_ratio',             job_ratio             FROM region_year
    UNION ALL SELECT region_id, tfr, 'waitlist_per10k_child', waitlist_per10k_child FROM region_year
)
SELECT LEFT(region_id, 2) AS country,
       var,
       COUNT(*)           AS pair_rows,
       ROUND((AVG(tfr * val) - AVG(tfr) * AVG(val)) / (STDDEV_POP(tfr) * STDDEV_POP(val)), 3) AS corr_with_tfr
FROM long_v
WHERE val IS NOT NULL
GROUP BY LEFT(region_id, 2), var
ORDER BY country DESC, ABS(corr_with_tfr) DESC;
-- [결과] 한국: private_edu -0.785, fm_age_f -0.668, marriage_rate 0.667, log_density -0.441, aged_share -0.402, daycare 0.394
--        일본: daycare 0.492, income_rel -0.434, log_density -0.335, net_mig_rate -0.281, fm_age_f -0.107, marriage_rate -0.082
-- [해석] 연도를 섞은 상관이라 시간 추세가 같이 들어감. 한국 사교육비(-0.79)는 사교육비가 오르는 동안 출산율이 떨어진 영향이 큼

-- 7-2. 주요 변수 4분위 구간별 평균 tfr (구간은 국가 안에서 나눔)
WITH long_v AS (
    SELECT region_id, tfr, 'marriage_rate' AS var, marriage_rate AS val FROM region_year
    UNION ALL SELECT region_id, tfr, 'fm_age_f',       fm_age_f       FROM region_year
    UNION ALL SELECT region_id, tfr, 'aged_share',     aged_share     FROM region_year
    UNION ALL SELECT region_id, tfr, 'log_density',    LN(density)    FROM region_year
    UNION ALL SELECT region_id, tfr, 'daycare_per10k', daycare_per10k FROM region_year
),
banded AS (
    SELECT LEFT(region_id, 2) AS country, var, val, tfr,
           NTILE(4) OVER (PARTITION BY LEFT(region_id, 2), var ORDER BY val) AS band
    FROM long_v
    WHERE val IS NOT NULL
)
SELECT country,
       var,
       band,
       COUNT(*)             AS row_count,
       ROUND(MIN(val), 2)   AS band_min,
       ROUND(MAX(val), 2)   AS band_max,
       ROUND(AVG(tfr), 3)   AS mean_target
FROM banded
GROUP BY country, var, band
ORDER BY country DESC, var, band;
-- [결과] 한국 초혼연령 1→4분위 평균 tfr: 1.317 → 1.303 → 1.195 → 0.866 (4분위 30.6세 이상에서 급락)
--        한국 조혼인율 1→4분위: 0.898 → 1.174 → 1.289 → 1.326
--        일본 보육시설 1→4분위: 1.316 → 1.387 → 1.462 → 1.508로 꾸준히 증가. 조혼인율·초혼연령은 한 방향 관계가 아님

-- 7-3. 시간 효과를 빼고 보기: 같은 해 안에서 조혼인율 상·하위 절반의 tfr 차이 (연도별 평균)
SELECT country,
       ROUND(AVG(high_tfr - low_tfr), 3) AS avg_gap_high_minus_low,
       SUM(high_tfr > low_tfr)          AS years_high_greater,
       COUNT(*)                         AS years
FROM (
    SELECT country, year,
           AVG(CASE WHEN half = 2 THEN tfr END) AS high_tfr,
           AVG(CASE WHEN half = 1 THEN tfr END) AS low_tfr
    FROM (
        SELECT LEFT(region_id, 2) AS country, year, tfr,
               NTILE(2) OVER (PARTITION BY LEFT(region_id, 2), year ORDER BY marriage_rate) AS half
        FROM region_year
        WHERE marriage_rate IS NOT NULL
    ) AS a
    GROUP BY country, year
) AS b
GROUP BY country;
-- [결과] 같은 해 안에서 조혼인율 상위 절반 − 하위 절반의 tfr 차이
--        한국 +0.019 (26년 중 21년 상위가 높음) / 일본 -0.052 (24년 중 1년만 상위가 높음)
-- [해석] 일본은 같은 해로 보면 혼인율이 높은 대도시(도쿄 등)가 출산율은 낮음. 혼인 → 출산 관계가 지역 단면에서 뚜렷한 건 한국뿐

-- [관찰 결과]
-- | 수치 변수       | 목표값 / 구간별 차이                           | 결측 / 표본 유의점      | 해석 및 추가 확인 |
-- |-----------------|------------------------------------------------|-------------------------|-------------------|
-- | marriage_rate   | 한국 1분위 0.898 → 4분위 1.326, 일본은 단조 아님 | 일본 2024·25 결측     | 한국은 혼인 감소와 출산율 하락이 직결. 일본은 대도시 효과와 섞임 |
-- | fm_age_f        | 한국 4분위에서 0.866으로 급락                  | 일본 소수 1자리라 동점 많음 | 한국은 30.5세 이후 구간에서 출산율이 크게 낮음 |
-- | daycare_per10k  | 두 나라 모두 분위가 높을수록 tfr 높음          | 한국 2000년 결측        | 시설 효과인지, 출산율 높은 비도시에 시설이 많은 건지 구분 필요 |
-- | log_density     | 두 나라 모두 최상위 분위에서 낮음              | 일본 2025년 결측        | 대도시 효과 |
-- | private_edu     | 한국 상관 -0.785                               | 2009년 이후 284행       | 시간 추세 영향이 커서 연도를 고정한 뒤 다시 확인 |


-- =====================================================================
-- 8. 범주형 변수와 목표변수의 관계
-- =====================================================================
-- 담당: 전정재
-- 회귀 목표이므로 범주별 tfr 요약을 비교한다. 분모(어느 행 기준 평균인지)를 같이 적는다.

-- 8-1. 국가별 tfr 요약 (요인 분석 기간 2005~2023, 분모 = 국가별 지역×연도 행)
SELECT LEFT(region_id, 2)          AS category_value,
       COUNT(tfr)                  AS non_null_count,
       ROUND(AVG(tfr), 3)          AS mean_target,
       MIN(tfr)                    AS min_target,
       MAX(tfr)                    AS max_target
FROM region_year
WHERE year BETWEEN 2005 AND 2023
GROUP BY LEFT(region_id, 2)
ORDER BY non_null_count DESC;
-- [결과] 2005 ~ 2023년 평균 tfr: 일본 1.433 (893행), 한국 1.166 (316행)

-- 8-2. 권역별 tfr 요약 (2005~2023, 분모 = 권역 안 지역×연도 행)
SELECT r.country,
       r.area_group                AS category_value,
       COUNT(DISTINCT r.region_id) AS regions,
       COUNT(y.tfr)                AS non_null_count,
       ROUND(AVG(y.tfr), 3)        AS mean_target,
       MIN(y.tfr)                  AS min_target,
       MAX(y.tfr)                  AS max_target
FROM region_year AS y
INNER JOIN region AS r
        ON r.region_id = y.region_id
WHERE y.year BETWEEN 2005 AND 2023
GROUP BY r.country, r.area_group
ORDER BY r.country DESC, mean_target DESC;
-- [결과] 한국 비수도권 1.197 > 수도권 1.026 / 일본 九州・沖縄 1.597이 가장 높고 関東 1.304, 北海道 1.222가 낮음

-- 8-3. 지역(범주 64개)별 순위가 시간이 지나도 유지되는지: 2005년 vs 2025년 순위 상관
SELECT country,
       COUNT(*) AS regions,
       ROUND(1 - 6 * SUM(POW(CAST(rank_2005 AS SIGNED) - CAST(rank_2025 AS SIGNED), 2))
               / (COUNT(*) * (POW(COUNT(*), 2) - 1)), 3) AS spearman_rank_corr
FROM (
    SELECT LEFT(region_id, 2) AS country, region_id,
           RANK() OVER (PARTITION BY LEFT(region_id, 2) ORDER BY tfr_2005 DESC) AS rank_2005,
           RANK() OVER (PARTITION BY LEFT(region_id, 2) ORDER BY tfr_2025 DESC) AS rank_2025
    FROM (
        SELECT region_id,
               MAX(CASE WHEN year = 2005 THEN tfr END) AS tfr_2005,
               MAX(CASE WHEN year = 2025 THEN tfr END) AS tfr_2025
        FROM region_year
        GROUP BY region_id
        HAVING tfr_2005 IS NOT NULL AND tfr_2025 IS NOT NULL
    ) AS p
) AS rk
GROUP BY country;
-- [결과] 2005년 vs 2025년 지역 순위 상관(스피어만): 한국 0.821 (세종 제외 16곳), 일본 0.713
--        → 출산율이 높은 지역은 20년이 지나도 대체로 높음 (일본은 동점이 많아 근사값)

-- 8-4. 2023 → 2025 반등 폭이 큰 지역 (국가별 상위 5)
SELECT country, name_ko, tfr_2023, tfr_2025, diff
FROM (
    SELECT r.country, r.name_ko,
           MAX(CASE WHEN y.year = 2023 THEN y.tfr END) AS tfr_2023,
           MAX(CASE WHEN y.year = 2025 THEN y.tfr END) AS tfr_2025,
           MAX(CASE WHEN y.year = 2025 THEN y.tfr END) - MAX(CASE WHEN y.year = 2023 THEN y.tfr END) AS diff,
           ROW_NUMBER() OVER (PARTITION BY r.country
                              ORDER BY MAX(CASE WHEN y.year = 2025 THEN y.tfr END)
                                     - MAX(CASE WHEN y.year = 2023 THEN y.tfr END) DESC) AS rn
    FROM region_year AS y
    INNER JOIN region AS r
            ON r.region_id = y.region_id
    WHERE y.year IN (2023, 2025)
    GROUP BY r.country, r.name_ko
) AS t
WHERE rn <= 5
ORDER BY country DESC, diff DESC;
-- [결과] 2023 → 2025 반등: 한국 인천 +0.124, 전남 +0.122, 울산 +0.105, 대구 +0.104, 세종 +0.090
--        일본은 가장 덜 떨어진 가가와가 0.000이고 나머지는 모두 하락

-- [관찰 결과]
-- | 범주 변수   | 범주별 목표 요약 / 비율                                   | 그룹 크기          | 주의점 / 후속 질문 |
-- |-------------|-----------------------------------------------------------|-------------------:|--------------------|
-- | country     | 일본 1.433 vs 한국 1.166 (2005 ~ 2023, 분모 = 국가별 행)  | 893 / 316          | 국가 구분 변수 필요, 국가별 모델도 따로 |
-- | area_group  | 한국 비수도권 +0.17, 일본 九州・沖縄 최고·北海道 최저     | 北海道 1곳, 수도권 3곳 | 권역 차이가 밀도·소득으로 설명되는지 모델에서 확인 |
-- | region_id   | 2005 ↔ 2025 순위 상관 0.71 ~ 0.82                         | 지역당 최대 26행   | 지역 고유 효과가 커서 지역 그룹 교차검증 필요 |


-- =====================================================================
-- 9. 데이터 품질 이슈 및 전처리 필요사항
-- =====================================================================
-- 담당: 한지용
-- 결측, 범위 오류, 논리 모순, 급변 값, 이상값 후보를 찾는다.
-- 극단값은 오류라고 바로 단정하지 않고 원천 통계와 대조할 항목으로 남긴다.

-- 9.1 결측 현황 --------------------------------------------------------

-- 9-1. 국가별 컬럼 결측 수
SELECT LEFT(region_id, 2)                  AS country,
       COUNT(*)                            AS total_rows,
       SUM(tfr IS NULL)                    AS tfr_null,
       SUM(births IS NULL)                 AS births_null,
       SUM(population IS NULL)             AS population_null,
       SUM(marriage_rate IS NULL)          AS marriage_rate_null,
       SUM(fm_age_f IS NULL)               AS fm_age_f_null,
       SUM(aged_share IS NULL)             AS aged_share_null,
       SUM(density IS NULL)                AS density_null,
       SUM(net_mig_rate IS NULL)           AS net_mig_rate_null,
       SUM(income_rel IS NULL)             AS income_rel_null,
       SUM(daycare_per10k IS NULL)         AS daycare_null,
       SUM(female_emp_rate IS NULL)        AS female_emp_null,
       SUM(private_edu IS NULL)            AS private_edu_null,
       SUM(house_price_growth IS NULL)     AS house_price_null,
       SUM(job_ratio IS NULL)              AS job_ratio_null,
       SUM(waitlist_per10k_child IS NULL)  AS waitlist_null
FROM region_year
GROUP BY LEFT(region_id, 2);
-- [결과] tfr·births·population·aged_share는 두 나라 모두 결측 0
--        일본: marriage_rate·fm_age_f·waitlist 94 / density·net_mig_rate·income_rel·daycare 47
--        한국: private_edu 146 / house_price_growth 82 / daycare 16 / female_emp_rate 5 / density 3 / income_rel 1
--        국가 고유 변수는 상대 국가 행 전체가 NULL (일본 1,222 / 한국 430)

-- 9-2. 공통 변수의 결측이 어느 연도에 몰려 있는지
SELECT LEFT(region_id, 2)           AS country,
       year,
       SUM(marriage_rate IS NULL)   AS marriage_rate_null,
       SUM(fm_age_f IS NULL)        AS fm_age_f_null,
       SUM(density IS NULL)         AS density_null,
       SUM(net_mig_rate IS NULL)    AS net_mig_rate_null,
       SUM(income_rel IS NULL)      AS income_rel_null,
       SUM(daycare_per10k IS NULL)  AS daycare_null
FROM region_year
GROUP BY LEFT(region_id, 2), year
HAVING SUM(marriage_rate IS NULL) + SUM(fm_age_f IS NULL) + SUM(density IS NULL)
     + SUM(net_mig_rate IS NULL) + SUM(income_rel IS NULL) + SUM(daycare_per10k IS NULL) > 0
ORDER BY country, year;
-- [결과] 일본: 2024·2025년 조혼인율·초혼연령 전 지역 결측 / 2025년 밀도·순이동률·보육시설 결측 / 2000년 소득 결측
--        한국: 2000년 보육시설 결측(통계 2001년 시작) / 2012~2014년 세종 밀도, 2012년 세종 소득 결측

-- 9-3. 한국 고유 변수의 결측 연도 (사교육비·주택가격은 통계 시작 연도가 늦음)
SELECT year,
       SUM(female_emp_rate IS NULL)     AS female_emp_null,
       SUM(private_edu IS NULL)         AS private_edu_null,
       SUM(house_price_growth IS NULL)  AS house_price_null
FROM region_year
WHERE region_id LIKE 'KR%'
GROUP BY year
HAVING SUM(female_emp_rate IS NULL) + SUM(private_edu IS NULL) + SUM(house_price_growth IS NULL) > 0
ORDER BY year;
-- [결과] 사교육비 2000~2008년 결측(조사 2009년 시작), 주택가격 2000~2003년·2025년 결측, 2012~2016년 세종 일부 결측

-- 결측 정리
-- | 컬럼                              | 결측 수   | 결측 비율       | 결측이 의미하는 바 (추정)          | 처리 후보 / 확인 사항 |
-- |-----------------------------------|----------:|----------------:|------------------------------------|-----------------------|
-- | marriage_rate·fm_age_f (일본)     | 94        | 7.7% (일본 행)  | 2024·2025년 도도부현 혼인 통계 미공표 | 요인 분석은 2023년까지, 내년 예측은 전국 증가율로 추정한 값 사용 |
-- | density·net_mig_rate·daycare (일본)| 47       | 3.8%            | 2025년 미공표                      | 2025년은 직전 연도 값 유지 또는 제외 |
-- | income_rel (일본)                 | 47        | 3.8%            | 2000년 기준년 자료 없음            | 2001년부터 사용 |
-- | private_edu (한국)                | 146       | 34.0% (한국 행) | 2009년 이전 조사 없음              | 확장 모델에서만, 2009년 이후로 한정 |
-- | house_price_growth (한국)         | 82        | 19.1%           | 2003년 이전·2025년 지수 없음       | 확장 모델에서만 사용 |
-- | daycare_per10k (한국)             | 16        | 3.7%            | 2000년 통계 없음                   | 2001년부터 사용 |
-- | density·income·female_emp (세종)  | 1 ~ 5     | 1% 미만         | 출범 초기 통계 미비                | 해당 연도 제외 |
-- | 국가 고유 변수 (상대 국가 행)     | 430·1,222 | 100%            | 구조적 결측 (해당 없음)            | 통합 모델에서 제외, 국가별 모델에서만 사용 |

-- 9.2 중복 및 유효성 검사 ---------------------------------------------

-- 9-4. 값 범위 검사 (기준은 통계 정의상 나올 수 없는 값)
SELECT 'tfr 0.3 ~ 3.0 밖'          AS check_item, COUNT(*) AS rows_found FROM region_year WHERE tfr < 0.3 OR tfr > 3.0
UNION ALL
SELECT 'marriage_rate 0 이하',       COUNT(*) FROM region_year WHERE marriage_rate <= 0
UNION ALL
SELECT 'fm_age_f 20 ~ 40세 밖',      COUNT(*) FROM region_year WHERE fm_age_f < 20 OR fm_age_f > 40
UNION ALL
SELECT 'aged_share 0 ~ 100% 밖',     COUNT(*) FROM region_year WHERE aged_share < 0 OR aged_share > 100
UNION ALL
SELECT 'density 0 이하',             COUNT(*) FROM region_year WHERE density <= 0
UNION ALL
SELECT 'income_rel 0 이하',          COUNT(*) FROM region_year WHERE income_rel <= 0
UNION ALL
SELECT 'births 0 이하',              COUNT(*) FROM region_year WHERE births <= 0
UNION ALL
SELECT 'net_mig_rate 절댓값 5% 초과', COUNT(*) FROM region_year WHERE ABS(net_mig_rate) > 5;
-- [결과] 범위 밖 값 0건. 순이동률 절댓값 5% 초과만 8건 (모두 세종 2012~2019년)

-- 9-5. 논리 모순: 국가 고유 변수가 다른 나라 행에 들어간 경우
SELECT COUNT(*) AS invalid_rows
FROM region_year
WHERE (region_id LIKE 'KR%' AND (job_ratio IS NOT NULL OR waitlist_per10k_child IS NOT NULL))
   OR (region_id LIKE 'JP%' AND (female_emp_rate IS NOT NULL OR private_edu IS NOT NULL
                                 OR house_price_growth IS NOT NULL));
-- [결과] 0건

-- 9-6. 단위 확인: 출생아 수 ÷ 인구 × 1,000 (조출생률)이 상식적인 범위인지
SELECT LEFT(region_id, 2)                       AS country,
       ROUND(MIN(births / population * 1000), 2) AS min_cbr,
       ROUND(AVG(births / population * 1000), 2) AS avg_cbr,
       ROUND(MAX(births / population * 1000), 2) AS max_cbr
FROM region_year
GROUP BY LEFT(region_id, 2);
-- [결과] 조출생률(천 명당) 한국 3.77 ~ 15.97, 일본 3.57 ~ 12.94 → 단위 오류는 없어 보임

-- 9-7. 전년 대비 합계출산율이 0.15 이상 바뀐 행 (급변 = 입력 오류 후보)
SELECT t.region_id,
       r.name_ko,
       t.year,
       t.prev_tfr,
       t.tfr,
       ROUND(t.tfr - t.prev_tfr, 3) AS diff
FROM (
    SELECT region_id, year, tfr,
           LAG(tfr) OVER (PARTITION BY region_id ORDER BY year) AS prev_tfr
    FROM region_year
) AS t
INNER JOIN region AS r
        ON r.region_id = t.region_id
WHERE ABS(t.tfr - t.prev_tfr) >= 0.15
ORDER BY ABS(t.tfr - t.prev_tfr) DESC;
-- [결과] 39건. 한국 2001년 14건, 2007년 8건, 2002년 7건이 대부분이고 일본은 2건뿐
--        최대 변화는 세종 2015년 1.354 → 1.893(+0.539)
-- [해석] 한국 2001년 일제 하락은 전국 값도 같이 움직인 실제 변화(2000년 밀레니엄 출산 효과). 2007년 반등도 전국 공통
--        세종은 인구가 적고 급증하던 시기라 변동이 큼 → 원표(KOSIS)와 한 번 더 대조 권장

-- 9.3 이상값 후보 (국가별 IQR 기준: Q1 - 1.5×IQR 미만, Q3 + 1.5×IQR 초과) -------
-- MySQL 8.0에는 PERCENTILE_CONT 함수가 없어서 ROW_NUMBER로 사분위수를 구했다.

-- 9-8. 변수별 이상값 후보 건수와 해당 지역
WITH long_v AS (
    SELECT region_id, year, 'tfr' AS var, tfr AS val FROM region_year
    UNION ALL SELECT region_id, year, 'marriage_rate',  marriage_rate  FROM region_year
    UNION ALL SELECT region_id, year, 'fm_age_f',       fm_age_f       FROM region_year
    UNION ALL SELECT region_id, year, 'aged_share',     aged_share     FROM region_year
    UNION ALL SELECT region_id, year, 'density',        density        FROM region_year
    UNION ALL SELECT region_id, year, 'net_mig_rate',   net_mig_rate   FROM region_year
    UNION ALL SELECT region_id, year, 'income_rel',     income_rel     FROM region_year
    UNION ALL SELECT region_id, year, 'daycare_per10k', daycare_per10k FROM region_year
),
ranked AS (
    SELECT LEFT(region_id, 2) AS country, region_id, year, var, val,
           ROW_NUMBER() OVER (PARTITION BY LEFT(region_id, 2), var ORDER BY val) AS rn,
           COUNT(*)     OVER (PARTITION BY LEFT(region_id, 2), var)              AS n
    FROM long_v
    WHERE val IS NOT NULL
),
quartile AS (
    SELECT country, var,
           MAX(CASE WHEN rn = CEIL(0.25 * n) THEN val END) AS q1,
           MAX(CASE WHEN rn = CEIL(0.75 * n) THEN val END) AS q3
    FROM ranked
    GROUP BY country, var
)
SELECT k.country,
       k.var,
       COUNT(*)                                 AS outlier_rows,
       MIN(k.val)                               AS min_val,
       MAX(k.val)                               AS max_val,
       GROUP_CONCAT(DISTINCT r.name_ko ORDER BY r.name_ko SEPARATOR ', ') AS regions
FROM ranked AS k
INNER JOIN quartile AS q
        ON q.country = k.country AND q.var = k.var
INNER JOIN region AS r
        ON r.region_id = k.region_id
WHERE k.val < q.q1 - 1.5 * (q.q3 - q.q1)
   OR k.val > q.q3 + 1.5 * (q.q3 - q.q1)
GROUP BY k.country, k.var
ORDER BY k.country, outlier_rows DESC;
-- [결과] 한국: 소득 52건(서울·세종·울산), 밀도 26건(서울), 순이동률 26건(세종·경기 등)
--        일본: 밀도 175건(도쿄·오사카 등 7곳), 순이동률 44건, 소득 31건(도쿄·아이치), tfr 22건(도쿄 낮음, 오키나와 높음)
-- [해석] 대부분 대도시·특수 지역의 실제 값. 삭제보다는 로그 변환(밀도)이나 트리 모델로 영향 줄이는 쪽이 맞음

-- 9-9. 세종시 순이동률 확인 (9-4, 9-8에서 크게 튄 값)
SELECT year, population, net_mig_rate
FROM region_year
WHERE region_id = 'KR-29'
ORDER BY year;
-- [결과] 인구가 10만 → 39만 명으로 늘던 2012~2019년 순이동률 7~29%. 2023년부터 1% 미만으로 안정

-- 9-10. 행정구역 변경 확인: 면적(인구 ÷ 인구밀도)이 전년보다 3% 넘게 바뀐 지역
SELECT t.region_id,
       r.name_ko,
       t.year,
       ROUND(t.prev_area, 1)                            AS prev_area_km2,
       ROUND(t.area, 1)                                 AS area_km2,
       ROUND(100 * (t.area - t.prev_area) / t.prev_area, 1) AS change_pct,
       t.prev_density,
       t.density
FROM (
    SELECT region_id, year, density,
           population / density AS area,
           LAG(population / density) OVER (PARTITION BY region_id ORDER BY year) AS prev_area,
           LAG(density)              OVER (PARTITION BY region_id ORDER BY year) AS prev_density
    FROM region_year
    WHERE density IS NOT NULL
) AS t
INNER JOIN region AS r
        ON r.region_id = t.region_id
WHERE ABS(t.area - t.prev_area) / t.prev_area > 0.03
ORDER BY ABS(t.area - t.prev_area) / t.prev_area DESC;
-- [결과] 대구 2023년 면적 884 → 1,495km²(+69%), 밀도 2,674 → 1,587 (군위군 편입). 같은 해 경북 면적 -3.8%
--        충남 2012년 -4.9%(세종 분리), 세종 2016년 +4.1%
-- [해석] 대구 밀도는 2023년에 실제 인구 변화 없이 40% 떨어짐 → 시계열로 쓸 때 구간이 끊긴다는 점을 표시해야 함

-- [검사 결과 정리]
-- | 검사 항목      | 조건 / 기준                      | 발견 수 | 영향 가능성                                  | 확인 / 조치 제안 |
-- |----------------|----------------------------------|--------:|----------------------------------------------|------------------|
-- | 키 중복        | (region_id, year) 중복           | 0       | 없음                                         | - |
-- | 값 범위        | 9-4 기준                         | 0       | 없음 (순이동률 ±5% 초과 8건은 세종 실제 값)   | 유지, 선형 모델에서 영향 확인 |
-- | 논리 모순      | 국가 고유 변수가 상대 국가 행에  | 0       | 없음                                         | - |
-- | 표기 불일치    | tfr 소수 자릿수 (한 3, 일 2)     | 일본 전체 | 일본 tfr 고유값이 91개뿐                   | 해석 시 정밀도 차이만 유의 |
-- | 급변           | 전년 대비 tfr ±0.15 이상         | 39      | 한국 2001·2007년은 실제 변화                 | 세종 값은 원표 대조 |
-- | 행정구역 변경  | 면적 ±3% 초과 변화               | 4       | 대구 2023년 밀도 단절                        | 2023년 전후 비교 시 주석 표시 |

-- [전처리 후보 목록]
-- | 이슈                          | 근거 (쿼리)     | 제안                                              | 확인이 필요한 정보 |
-- |-------------------------------|-----------------|---------------------------------------------------|--------------------|
-- | 일본 2024·2025 혼인 결측      | 9-2             | 요인 분석은 2005~2023년, 내년 예측만 추정값 사용  | e-Stat 공표 일정 |
-- | 국가 고유 변수 구조적 결측    | 9-1, 2-4        | 통합 모델 제외, 국가별 확장 모델에서만 사용        | - |
-- | 사교육비 2009년 이전 없음     | 9-3             | 확장 모델은 2009년 이후로                          | - |
-- | 인구밀도 치우침·대도시 이상값 | 9-8             | 로그 변환                                         | - |
-- | 대구 2023년 밀도 단절         | 9-10            | 2023년 전후 비교 시 표시, 필요하면 면적 고정 밀도 재계산 | 대구·경북 면적 |
-- | 세종 순이동률 극단값          | 9-4, 9-9        | 유지하되 선형 모델 계수 영향 확인                  | - |
-- | births 목표 누수              | 9-6 (조출생률)  | 모델 입력에서 제외                                | - |


-- =====================================================================
-- 10. 날짜·시간 흐름 탐색
-- =====================================================================
-- 담당: 권준
-- 이 데이터의 시간 단위는 연도(year, SMALLINT)다. 날짜형 컬럼은 없다.
-- 기간, 연도별 행 수, 빠진 연도, 연도별 변수 공급 여부를 보고 시간 분할 기준을 정한다.

-- 10-1. 기간과 행 수
SELECT MIN(year)            AS first_year,
       MAX(year)            AS last_year,
       COUNT(DISTINCT year) AS year_count,
       COUNT(*)             AS row_count,
       SUM(year IS NULL)    AS null_year_count
FROM region_year;
-- [결과] 2000 ~ 2025년, 26개 연도, 1,652행, 연도 결측 0

-- 10-2. 연도별 지역 수 (중간에 빠진 연도가 없는지)
SELECT year,
       SUM(region_id LIKE 'KR%') AS kr_regions,
       SUM(region_id LIKE 'JP%') AS jp_regions,
       COUNT(*)                  AS total_rows
FROM region_year
GROUP BY year
ORDER BY year;
-- [결과] 2000 ~ 2011년은 63개 지역(한국 16), 2012년부터 64개(세종 추가). 빠진 연도 없음

-- 10-3. 연도별로 값이 있는 변수 (예측에 쓸 수 있는 마지막 연도 확인)
SELECT LEFT(region_id, 2)                 AS country,
       MIN(CASE WHEN marriage_rate IS NOT NULL THEN year END)  AS marriage_first,
       MAX(CASE WHEN marriage_rate IS NOT NULL THEN year END)  AS marriage_last,
       MIN(CASE WHEN income_rel IS NOT NULL THEN year END)     AS income_first,
       MAX(CASE WHEN income_rel IS NOT NULL THEN year END)     AS income_last,
       MIN(CASE WHEN daycare_per10k IS NOT NULL THEN year END) AS daycare_first,
       MAX(CASE WHEN daycare_per10k IS NOT NULL THEN year END) AS daycare_last,
       MAX(CASE WHEN density IS NOT NULL THEN year END)        AS density_last,
       MIN(CASE WHEN private_edu IS NOT NULL THEN year END)    AS private_edu_first,
       MAX(CASE WHEN house_price_growth IS NOT NULL THEN year END) AS house_price_last
FROM region_year
GROUP BY LEFT(region_id, 2);
-- [결과] 일본: 조혼인율 2023년까지, 밀도·보육시설 2024년까지, 소득 2001 ~ 2025년(2022년 이후는 2021년 비율 유지값)
--        한국: 대부분 2025년까지, 사교육비 2009년부터, 주택가격 2024년까지

-- 10-4. 연도별 지역 평균 합계출산율과 전년 대비 변화, 지역 간 편차
SELECT country,
       year,
       tfr_mean,
       ROUND(tfr_mean - LAG(tfr_mean) OVER (PARTITION BY country ORDER BY year), 3) AS yoy_change,
       tfr_sd
FROM (
    SELECT LEFT(region_id, 2)          AS country,
           year,
           ROUND(AVG(tfr), 3)          AS tfr_mean,
           ROUND(STDDEV_SAMP(tfr), 3)  AS tfr_sd
    FROM region_year
    GROUP BY LEFT(region_id, 2), year
) AS t
ORDER BY country DESC, year;
-- [결과] 한국 지역 평균: 2000년 1.558 → 2023년 0.795(최저) → 2025년 0.871, 2024·2025년 2년 연속 상승
--        일본 지역 평균: 2015년 1.530(최고) → 2025년 1.232, 2016년부터 10년 연속 하락
--        지역 간 표준편차: 한국 2015년 0.200 → 2023년 0.110으로 줄어듦(모든 지역이 같이 낮아짐), 일본은 0.12 ~ 0.15 유지

-- 10-5. 국가 합계출산율(national_tfr) 장기 추이: 10년 단위 평균
SELECT country,
       FLOOR(year / 10) * 10 AS decade,
       COUNT(*)              AS years,
       ROUND(AVG(tfr), 2)    AS tfr_mean,
       MIN(tfr)              AS tfr_min,
       MAX(tfr)              AS tfr_max
FROM national_tfr
GROUP BY country, decade
ORDER BY country DESC, decade;
-- [결과] 한국 1960년대 평균 5.10 → 1980년대 1.95 → 2020년대 0.78 / 일본 2.02 → 1.73 → 1.23. 한국의 하락 속도가 훨씬 빠름

-- 10-6. 국가별 역대 최저 연도와 초저출산(1.3 미만) 진입 연도
SELECT n.country,
       (SELECT year FROM national_tfr AS m WHERE m.country = n.country ORDER BY m.tfr, m.year LIMIT 1) AS lowest_year,
       MIN(n.tfr)                                     AS lowest_tfr,
       MIN(CASE WHEN n.tfr < 1.3 THEN n.year END)     AS first_below_1_3,
       SUM(n.tfr < 1.3)                               AS years_below_1_3
FROM national_tfr AS n
GROUP BY n.country;
-- [결과] 한국: 최저 2023년 0.721, 1.3 미만 첫 해 2002년(이후 24개 연도 모두 1.3 미만)
--        일본: 최저 2025년 1.140, 1.3 미만 첫 해 2003년(1.3 미만인 해는 7개 연도)

-- 10-7. 최근 6년 국가 합계출산율과 전년 대비 변화
SELECT country,
       year,
       tfr,
       ROUND(tfr - LAG(tfr) OVER (PARTITION BY country ORDER BY year), 3) AS yoy_change
FROM national_tfr
WHERE year >= 2019
ORDER BY country DESC, year;
-- [결과] 한국 2023년 0.721 → 2024년 0.748(+0.027) → 2025년 0.799(+0.051) / 일본은 2019년부터 매년 하락, 2025년 1.140(-0.010)

-- [정리]
-- - 기간·패턴: 연 단위 26년. 한국은 2023년 바닥 뒤 2년 반등, 일본은 2015년 이후 하락이 이어짐
-- - 누락·비정상: 빠진 연도는 없음. 세종 2012년 이전, 일본 2024·2025년 혼인, 일본 2025년 일부 지표가 없음
-- - 시간 분할·누수: 행을 무작위로 섞으면 같은 지역의 앞뒤 연도가 학습·평가에 같이 들어가 성능이 부풀려짐
--   → 시간 기준으로 나눔(예: 2018년까지 학습, 2019년 이후 평가)
--   내년 예측은 t년 값으로 t+1년을 맞히므로 입력은 t년까지 공표된 값만 사용


-- =====================================================================
-- 11. 변수 간 중복 정보와 관계
-- =====================================================================
-- 담당: 김주영
-- 같은 정보를 다른 형태로 담은 컬럼(파생·합계 관계)과 서로 강하게 같이 움직이는 컬럼을 찾는다.
-- 상관계수는 SQL로 계산했지만, 다중공선성 판단은 Python(VIF 등)에서 다시 확인한다.

-- 11-1. births·population과 조출생률(births / population × 1,000)
--       조출생률은 합계출산율과 거의 같은 정보라서 모델 입력에 넣으면 정답을 미리 보는 셈이 된다.
SELECT LEFT(region_id, 2) AS country,
       ROUND((AVG(tfr * cbr) - AVG(tfr) * AVG(cbr)) / (STDDEV_POP(tfr) * STDDEV_POP(cbr)), 3) AS corr_tfr_cbr,
       ROUND((AVG(tfr * births) - AVG(tfr) * AVG(births)) / (STDDEV_POP(tfr) * STDDEV_POP(births)), 3) AS corr_tfr_births
FROM (
    SELECT region_id, tfr, births, births / population * 1000 AS cbr
    FROM region_year
) AS t
GROUP BY LEFT(region_id, 2);
-- [결과] tfr과 조출생률 상관: 한국 0.822, 일본 0.446 / tfr과 출생아 수: 한국 -0.022, 일본 -0.427
-- [해석] 조출생률은 목표와 같은 방향의 정보라 입력으로 쓰면 누수. 출생아 수는 지역 크기만 반영함
--        (일본은 대도시일수록 출생아는 많고 출산율은 낮아서 음의 상관)

-- 11-2. density와 population: 면적이 고정이면 같은 지역 안에서는 비례한다
--       지역별 population / density(= 면적 km²)의 변동계수가 0에 가까우면 사실상 같은 정보
SELECT LEFT(region_id, 2) AS country,
       ROUND(AVG(cv_area), 4) AS avg_cv_of_area,
       ROUND(MAX(cv_area), 4) AS max_cv_of_area
FROM (
    SELECT region_id,
           STDDEV_POP(population / density) / AVG(population / density) AS cv_area
    FROM region_year
    WHERE density IS NOT NULL
    GROUP BY region_id
) AS t
GROUP BY LEFT(region_id, 2);
-- [결과] 일본은 지역별 '인구 ÷ 밀도' 변동계수 평균 0.0005 → 밀도가 사실상 인구 ÷ 고정 면적
--        한국은 평균 0.031, 최대 0.199(대구, 2023년 군위군 편입으로 면적 변경). 밀도와 인구의 기준 자료도 다름

-- 11-3. 국가 고유 변수끼리는 동시에 값이 있는 행이 없다 (서로 배타적)
SELECT SUM(female_emp_rate IS NOT NULL AND job_ratio IS NOT NULL)                AS kr_and_jp_both,
       SUM(private_edu IS NOT NULL AND waitlist_per10k_child IS NOT NULL)         AS edu_and_waitlist_both
FROM region_year;
-- [결과] 0, 0 → 국가 고유 변수는 서로 배타적

-- 11-4. 공통 설명변수 7개 쌍별 상관계수 (국가별, 절댓값 큰 순 상위 12개)
WITH long_v AS (
    SELECT region_id, year, 'marriage_rate' AS var, marriage_rate AS val FROM region_year
    UNION ALL SELECT region_id, year, 'fm_age_f',       fm_age_f       FROM region_year
    UNION ALL SELECT region_id, year, 'aged_share',     aged_share     FROM region_year
    UNION ALL SELECT region_id, year, 'log_density',    LN(density)    FROM region_year
    UNION ALL SELECT region_id, year, 'net_mig_rate',   net_mig_rate   FROM region_year
    UNION ALL SELECT region_id, year, 'income_rel',     income_rel     FROM region_year
    UNION ALL SELECT region_id, year, 'daycare_per10k', daycare_per10k FROM region_year
)
SELECT LEFT(a.region_id, 2) AS country,
       a.var                AS var_a,
       b.var                AS var_b,
       COUNT(*)             AS pair_rows,
       ROUND((AVG(a.val * b.val) - AVG(a.val) * AVG(b.val))
             / (STDDEV_POP(a.val) * STDDEV_POP(b.val)), 3) AS corr
FROM long_v AS a
INNER JOIN long_v AS b
        ON b.region_id = a.region_id
       AND b.year = a.year
       AND a.var < b.var
WHERE a.val IS NOT NULL
  AND b.val IS NOT NULL
GROUP BY LEFT(a.region_id, 2), a.var, b.var
ORDER BY ABS(corr) DESC
LIMIT 12;
-- [결과] 상위 쌍: 일본 aged_share ↔ marriage_rate -0.921, 한국 -0.776
--        일본 log_density ↔ net_mig_rate 0.735, 한국 fm_age_f ↔ marriage_rate -0.621, 한국 aged_share ↔ fm_age_f 0.620
--        일본 income_rel ↔ net_mig_rate 0.614, 일본 aged_share ↔ fm_age_f 0.612

-- [정리]
-- - 중복·파생 정보 후보: births·population(조출생률 → 목표 누수), density와 population(일본은 사실상 같은 정보)
-- - 같이 움직이는 설명변수: 고령인구 비율 ↔ 조혼인율(일본 -0.92, 한국 -0.78), 일본 인구밀도 ↔ 순이동률(0.74)
-- - 모델에 함께 넣을 때: 선형회귀는 계수 부호가 뒤집히거나 불안정해질 수 있어 표준화 계수 해석에 주의
--   트리 모델은 중요도가 두 변수에 나눠 잡힐 수 있음 → Python에서 VIF로 다시 확인


-- =====================================================================
-- 12. 분석 요약 및 다음 단계 제안
-- =====================================================================
-- 정리: 전정재 (11/13 통합 회의 내용 반영)
--
-- [핵심 발견]
-- 1. region_year는 지역 × 연도 1,652행(한국 17곳 430행, 일본 47곳 1,222행)이고 키 중복·범위 오류는 없다.
--    결측은 대부분 구조적이다: 국가 고유 변수, 세종 2012년 이전, 일본 2024·2025년 혼인 통계 미공표 (1장, 9장)
-- 2. 두 나라의 흐름이 다르다. 한국 지역 평균은 2000년 1.56 → 2023년 0.80(최저) → 2025년 0.87로 2년 연속 반등,
--    일본은 2015년 1.53 → 2025년 1.23으로 10년 연속 하락 (10장)
-- 3. 한국은 혼인 관련 변수와 출산율의 관계가 뚜렷하다(조혼인율 0.67, 초혼연령 -0.67, 같은 해 비교에서도 유지).
--    일본은 혼인율과의 관계가 약하고 보육시설(0.49)·소득(-0.43)·인구밀도와의 관계가 더 크다 (7장)
-- 4. 두 나라 모두 대도시일수록 출산율이 낮다. 2023년 인구밀도 상위 25% 지역은 나머지보다 한국 0.16, 일본 0.08 낮다 (5장)
-- 5. 설명변수끼리 강하게 같이 움직이는 쌍이 있고(고령인구 비율 ↔ 조혼인율: 일본 -0.92, 한국 -0.78),
--    births는 목표 누수 후보다 (6장, 11장)
--
-- [데이터에 대해 아직 모르는 점]
-- - 업무 정의·단위 : 보육시설 범위(한국 어린이집 vs 일본 보육소), 일본 tfr 집계 기준
-- - 코드 사전      : 일본 권역명을 한글로 어떻게 표기할지
-- - 수집·측정 방식 : 한국 인구밀도(인구주택총조사)와 인구(주민등록)의 출처 차이, 대구 2023년 면적 변경
-- - 목표·예측 시점 : 일본 2024·2025년 혼인 값을 추정해서 쓸지, 추정 방법
--
-- [다음 단계 제안]
-- - Python EDA에서 볼 것 : 연도를 고정한 산점도, 인구밀도 로그 분포, VIF, 대구 2023년 전후 밀도 그래프
-- - 데이터 담당에게 물을 것 : 일본 2024년 도도부현 혼인 통계 공표 시점
-- - 전처리 후보(확정 전) : 인구밀도 로그 변환, births 제외, 국가 고유 변수는 국가별 모델에서만 사용,
--                         요인 분석 기간 2005 ~ 2023년
-- - 모델링 전에 정할 것 : 검증 방식(시간 분할 + 지역 그룹 K-Fold), 통합 모델의 국가 구분 변수
--
-- [분석 한계]
-- - 사용한 필터·제외 : 권역·밀도 비교는 2023년, 범주-목표 비교는 2005 ~ 2023년만 사용
-- - SQL로 확인하기 어려웠던 부분 : 분포 모양(그래프), 비선형 관계, 다중공선성 수치(VIF)
-- - 해석상 주의 : 지역 평균 사이의 관계라 개인 단위로 해석할 수 없고, 상관은 인과관계가 아니다
