-- #####################################################################
-- SQL 데이터 탐색 (개인)  |  담당: 한지용
-- 담당 항목 : 1. 스키마 및 기본 구조 / 2. 자료형 및 컬럼 명세 / 9. 데이터 품질 이슈
-- 일정      : 11/12(목) 개인 작성 완료 → 11/13(금) 통합본(SQL탐색_통합본.sql)으로 병합
-- 대상      : fertility_kr_jp.region_year  (sql/fertility_db.sql 을 먼저 실행해 DB 생성)
-- 실행 환경 : MySQL 8.0 / MySQL Workbench
--             전체 실행은 번개 아이콘, 쿼리 하나만 실행할 때는 커서를 두고 Ctrl+Enter
-- 결과 메모 : [결과]는 실행해서 나온 값, [해석]은 그걸 보고 판단한 내용
-- #####################################################################

-- [실행 전 꼭 확인]  ※ 이걸 안 하면 오류가 납니다
--  1) sql/fertility_db.sql 을 먼저 열어서 전체 실행(번개 아이콘)해 fertility_kr_jp DB를 만든다
--     안 하면 첫 줄 USE에서  Error Code: 1049. Unknown database 'fertility_kr_jp'  가 뜨고 멈춤
--  2) MySQL 8.0 이상에서 실행한다 (SELECT VERSION(); 으로 확인. 8.0·8.4에서 오류 없이 실행 확인)
--     5.7 이하는 WITH(CTE)·윈도우 함수를 지원하지 않아 Error Code: 1064 가 남
--  3) 파일 전체 실행은 번개 아이콘(Ctrl+Shift+Enter). 커서 달린 번개(Ctrl+Enter)는 커서 위치 쿼리 하나만 실행

USE fertility_kr_jp;


-- =====================================================================
-- 1. 스키마 및 기본 구조
-- =====================================================================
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
-- 9. 데이터 품질 이슈 및 전처리 필요사항
-- =====================================================================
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
