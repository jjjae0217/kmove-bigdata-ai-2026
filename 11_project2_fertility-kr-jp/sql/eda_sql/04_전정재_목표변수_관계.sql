-- #####################################################################
-- SQL 데이터 탐색 (개인)  |  담당: 전정재
-- 담당 항목 : 6. 목표변수 요약 / 7. 수치형 변수와 목표변수의 관계 / 8. 범주형 변수와 목표변수의 관계
--             (12. 분석 요약은 11/13 통합 때 팀 전체 결과를 모아 작성)
-- 일정      : 11/12(목) 개인 작성 완료 → 11/13(금) 통합본(SQL탐색_통합본.sql)으로 병합
-- 대상      : fertility_kr_jp.region_year  (지역명·권역은 region 마스터 조인)
-- 실행 환경 : MySQL 8.0 / MySQL Workbench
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
-- 6. 목표변수 요약
-- =====================================================================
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
