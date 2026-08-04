import os
import csv
import pymysql

# -----------------------------
# MySQL 연결
# -----------------------------
conn = pymysql.connect(
    host="localhost",
    user="root",
    password=os.getenv("DB_PASSWORD"),
    database="test",
    charset="utf8mb4"
)

cursor = conn.cursor()

# -----------------------------
# 중복 제거용 
# -----------------------------
customer_dict = {}
product_dict = {}

# -----------------------------
# CSV 읽기
# -----------------------------
with open("Sales_All.csv", "r", encoding="utf-8-sig") as f:

    reader = csv.DictReader(f)

    for row in reader:

        # -----------------------------
        # customer 테이블
        # -----------------------------
        customer_id = row["CustomerID"]

        if customer_id not in customer_dict: # 고객 딕셔너리에 없으면(중복제거) INSERT 실행

            sql = """
            INSERT INTO customer
            VALUES (%s,%s,%s,%s)
            """

            cursor.execute(sql, (
                row["CustomerID"],
                row["CustomerName"],
                row["Grade"],
                row["Region"]
            ))

            customer_dict[customer_id] = True # 중복된 customer_id가 입력되지 않도록 customer_id키로 True값(체크값 아무거나)을 입력

        # -----------------------------
        # product 테이블
        # -----------------------------
        product_id = row["ProductID"]

        if product_id not in product_dict: # 제품 딕셔너리에 없으면(중복제거) INSERT

            sql = """
            INSERT INTO product
            VALUES (%s,%s,%s,%s)
            """

            cursor.execute(sql, (
                row["ProductID"],
                row["ProductName"],
                row["Category"],
                int(row["UnitPrice"])
            ))

            product_dict[product_id] = True # 중복된 product_id가 입력되지 않도록 product_id 키로 True값(체크값 아무거나)을 입력

        # -----------------------------
        # sales 테이블
        # -----------------------------
        sql = """
        INSERT INTO sales
        VALUES (%s,%s,%s,%s,%s,%s)
        """

        cursor.execute(sql, (
            row["OrderID"],
            row["OrderDate"],
            row["CustomerID"],
            row["ProductID"],
            int(row["Qty"]),
            int(row["Sales"])
        ))

conn.commit()

cursor.close()
conn.close()

print("데이터 입력 완료")