-- #####################################################################
-- SQL 데이터 탐색 (개인)  |  담당: 권준
-- 담당 항목 : 5. 그룹별 수치 변수 통계량 / 10. 날짜·시간 흐름 탐색
-- 일정      : 11/12(목) 개인 작성 완료 → 11/13(금) 통합본(SQL탐색_통합본.sql)으로 병합
-- 대상      : fertility_kr_jp.region_year  (+ 10장 국가 추이는 national_tfr)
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
-- 5. 그룹별 수치 변수 통계량
-- =====================================================================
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
-- 10. 날짜·시간 흐름 탐색
-- =====================================================================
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
