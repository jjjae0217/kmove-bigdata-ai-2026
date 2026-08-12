# Power BI 기초 실습 메모 (07.30 ~ 08.12)

`Sales_All.csv`를 MySQL(customer / product / fact_sales)에 올린 뒤 Power BI에서 모델을 만들며 막혔던 부분을 정리했습니다.

## 1. 데이터 가져오기
- MySQL 연결은 "SQL Server 데이터베이스"가 아니라 **MySQL 데이터베이스** 커넥터로 한다. 서버는 `localhost:3306`.
  SQL Server 커넥터로 붙으면 Named Pipes Provider error 40이 난다. 목록에 MySQL이 없으면 MySQL Connector/NET부터 설치.
- MySQL 인증은 Windows가 아니라 **데이터베이스** 탭에서 사용자·암호를 넣는다.
- CSV를 불러왔는데 열 이름이 Column1, Column2로 나오면 Power Query 홈 탭 → **첫 행을 머리글로 사용**.

## 2. 관계 설정
| 관계 | 방향 | 확인할 것 |
|---|---|---|
| fact_sales[ProductID] → product[ProductID] | 다대일 (*:1) | fact_sales 쪽에서 OrderID가 아니라 ProductID를 골랐는지 |
| fact_sales[CustomerID] → customer[CustomerID] | 다대일 (*:1) | "일" 쪽 키에 중복이 없는지 (열 품질·열 분포로 확인) |

일 쪽 테이블에 키 중복이 있으면 다대일 관계가 만들어지지 않는다. 카디널리티 오류가 나면 먼저 차원 테이블 키의 중복부터 본다.

## 3. Power Query 병합
고객 테이블과 판매 테이블을 CustomerID로 병합할 때는 위·아래 표에서 **둘 다** 열 머리글을 클릭해 기준 열을 지정해야 확인 버튼이 활성화된다.

## 4. DAX 측정값
```dax
주문건수 = COUNTROWS('판매')                 -- 판매 행 수 = 주문 건수
고객수   = DISTINCTCOUNT('판매'[고객])        -- 한 고객이 여러 번 주문해도 한 번만 센다
```
`COUNT`는 값이 있는 행을 모두 세기 때문에 같은 고객이 여러 번 나오면 중복으로 잡힌다. 고객 수처럼 "몇 명"을 셀 때는 `DISTINCTCOUNT`.
