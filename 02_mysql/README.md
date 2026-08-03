# 02. MySQL 기초 (DDL·DML → 조회 → JOIN → 설계·정규화)

**기간** 2026.07.13 ~ 08.03 · **도구** MySQL 8.0, MySQL Workbench, PyMySQL

테이블을 만들고 데이터를 넣는 것부터 시작해 조회, 집계, JOIN, 서브쿼리, 윈도 함수, DB 설계와 정규화까지 순서대로 정리했습니다.

| 날짜 | 파일 | 내용 | 구분 |
|---|---|---|---|
| 07.13 | `2026-07-13_ddl_dml_basics.sql` | `CREATE`·제약조건, `INSERT`·`UPDATE`·`DELETE`, `ALTER`, DELETE/TRUNCATE/DROP 차이 | 복습 노트 |
| 07.14 | `2026-07-14_select_where_orderby.sql` | `WHERE`(IN·BETWEEN·LIKE·IS NULL), `ORDER BY`, `LIMIT`, 실행 순서 | 복습 노트 |
| 07.14 | `2026-07-14_python_mysql_crud.py` | PyMySQL로 CRUD, `%s` 자리표시자, commit·rollback, `.env`로 접속 정보 분리 | 복습 노트 |
| 07.15 | `2026-07-15_functions_groupby.sql` | 문자·숫자·날짜 함수, `CASE`, 집계 함수, `GROUP BY`·`HAVING`, `WITH ROLLUP` | 복습 노트 |
| 07.15 | `2026-07-15_join_subquery.sql` | INNER·LEFT·SELF·비등가 JOIN, 단일행·다중행·상관 서브쿼리, `EXISTS` | 복습 노트 |
| 07.16 | `2026-07-16_lms_database.sql` | 학습관리시스템(학생·강사·강의·수강) 설계, PK·FK·CHECK, 조회 쿼리 6개 | 복습 노트 |
| 07.17 | `2026-07-17_view_index_transaction.sql` | VIEW, INDEX와 `EXPLAIN`, 트랜잭션(`ROLLBACK`, `SAVEPOINT`) | 복습 노트 |
| 07.21 | `2026-07-21_sakila_set_case_groupconcat.sql` | `EXCEPT`·`NOT IN`으로 영화 없는 카테고리, `SUM(CASE ...)`, `GROUP_CONCAT` | 실습 |
| 07.22 | `2026-07-22_sakila_join_groupby_16.sql` | Sakila 16문제: 다중 JOIN, `HAVING`, `CASE`, `UNION`, 파생 테이블, TOP N | 실습 |
| 07.24 | `2026-07-24_sakila_window_functions.sql` | `SUM`·`AVG OVER`, `PARTITION BY`, `ROWS BETWEEN`(최근 3건·누적·최근 5일), CTE | 실습 |
| 07.31 | `2026-07-31_normalization_1nf.sql` | 1정규형: 콤마로 묶인 값과 반복 컬럼을 별도 테이블로 분리 | 실습 |
| 08.03 | `2026-08-03_normalization_employee_project.sql` | 수정·삽입·삭제 이상 분석, 1NF → 2NF(부분 종속) → 3NF(이행 종속), 최종 JOIN | 실습 |

## 실행 순서
1. `2026-07-13_ddl_dml_basics.sql`을 먼저 실행하면 `practice` DB에 `dept`·`emp`·`salgrade`가 생깁니다. 07.14 ~ 07.17 SQL 파일은 이 테이블을 씁니다.
2. Sakila 실습은 [Sakila 샘플 DB](https://dev.mysql.com/doc/sakila/en/)를 설치한 뒤 실행합니다.
3. 정규화 실습은 빈 스키마(`test` 등)에서 위에서부터 실행합니다.

모든 SQL 파일은 MySQL 8.0에서 처음부터 끝까지 실행해 오류가 없는 것을 확인했습니다.

## 정리하면서 남긴 메모
- `USE sakila;`를 빼먹으면 `test` 스키마에서 실행돼 `Error 1146 (Table doesn't exist)`가 난다.
- BigQuery식 `` `프로젝트.데이터셋.테이블` `` 표기는 MySQL에서 쓰지 않는다. 테이블명만 쓴다.
- MySQL 기본 설정에서 큰따옴표는 문자열이다. 한글 별칭을 컬럼처럼 다시 쓰려면 따옴표 없이 쓰거나 백틱으로 감싼다.
- `AVG(COUNT(...))`는 바로 못 쓴다. 안쪽 집계를 파생 테이블로 먼저 만든 뒤 바깥에서 평균을 낸다.
- 테이블을 지울 때는 자식(FK를 가진 쪽)부터 지운다.
