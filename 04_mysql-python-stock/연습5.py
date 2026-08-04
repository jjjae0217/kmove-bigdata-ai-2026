import pymysql
import csv
from dotenv import load_dotenv
import os

load_dotenv()
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")

conn = pymysql.connect(
    host="localhost",
    user=DB_USER,
    password=DB_PASSWORD,
    database="stock",
    charset="utf8"
)
cursor = conn.cursor()
cursor.execute("SELECT ticker, trade_date, open_price, high_price, low_price, close_price, volume FROM stock_price")
rows = cursor.fetchall()

with open("stock_price.csv", "w", newline="", encoding="utf-8") as f:
    writer = csv.writer(f)
    writer.writerow(["ticker", "trade_date", "open_price", "high_price", "low_price", "close_price", "volume"])
    writer.writerows(rows)

cursor.close()
conn.close()
print(f"{len(rows)}건 CSV로 저장 완료")