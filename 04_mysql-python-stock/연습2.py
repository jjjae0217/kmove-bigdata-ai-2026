import dotenv 
import pymysql
import os

# .env 파일 읽어서 메모리 로드
dotenv.load_dotenv()
# 메모리 .env파일에서 변수 읽기
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")
print(f"DB_USER : {DB_USER}")
print("DB_PASSWORD :", "로드됨" if DB_PASSWORD else "없음")

# MySQL 연결
conn = pymysql.connect(
    host="localhost",
    user=DB_USER,
    password=DB_PASSWORD,
    database="yahoo_stock",
    charset="utf8"
)

cursor = conn.cursor()
sql = """
select
    sp.trade_date,
    sp.ticker,
    c.company_name,
    sp.open_price,
    sp.high_price,
    sp.low_price,
    sp.close_price,
    sp.volume
from company c inner join stock_price sp
on c.ticker = sp.ticker
order by sp.trade_date desc, c.ticker
limit 10
"""

cursor.execute(sql)
rows = cursor.fetchall()

print(f"{'trade_date':<12}{'ticker':<10}{'company_name':<20}{'close_price($)':>10}")
print("-"*60)
for row in rows:
    print(f"{str(row[0]):<12}{row[1]:<10}{row[2]:<20}${row[6]:>10}")

cursor.close()
conn.close()