"""Python에서 MySQL 다루기 (PyMySQL)
날짜 : 2026-07-14   [복습 노트]

- 접속 정보는 .env에 두고 코드에는 쓰지 않는다
- 값은 문자열로 이어 붙이지 말고 %s 자리표시자로 넘긴다 (SQL 인젝션 방지)
- INSERT/UPDATE/DELETE 뒤에는 commit, 오류가 나면 rollback

.env 예시
    DB_HOST=localhost
    DB_PORT=3306
    DB_USER=root
    DB_PASSWORD=비밀번호
    DB_NAME=practice

설치 : pip install pymysql python-dotenv
"""
import os

import pymysql
from dotenv import load_dotenv

load_dotenv()


def get_conn():
    return pymysql.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", 3306)),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_NAME", "practice"),
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,   # 결과를 dict로 받기
    )


def create_table(cur):
    cur.execute("DROP TABLE IF EXISTS member")
    cur.execute("""
        CREATE TABLE member (
            id      INT AUTO_INCREMENT PRIMARY KEY,
            name    VARCHAR(20) NOT NULL,
            age     INT,
            city    VARCHAR(20),
            created DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    """)


def insert_members(cur):
    # 한 건
    cur.execute("INSERT INTO member (name, age, city) VALUES (%s, %s, %s)", ("홍길동", 27, "인천"))
    # 여러 건
    rows = [("김민수", 31, "서울"), ("이지은", 25, "부산"), ("박준호", 29, "서울")]
    cur.executemany("INSERT INTO member (name, age, city) VALUES (%s, %s, %s)", rows)


def select_members(cur, city=None):
    if city:
        cur.execute("SELECT id, name, age, city FROM member WHERE city = %s ORDER BY age", (city,))
    else:
        cur.execute("SELECT id, name, age, city FROM member ORDER BY id")
    return cur.fetchall()


def main():
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            create_table(cur)
            insert_members(cur)
            conn.commit()

            print("[전체]")
            for row in select_members(cur):
                print(row)

            print("[서울]")
            for row in select_members(cur, "서울"):
                print(row["name"], row["age"])

            cur.execute("UPDATE member SET age = age + 1 WHERE name = %s", ("김민수",))
            print("수정된 행:", cur.rowcount)
            cur.execute("DELETE FROM member WHERE city = %s", ("부산",))
            print("삭제된 행:", cur.rowcount)
            conn.commit()

            # 일부러 오류를 내서 rollback 확인 (name은 NOT NULL)
            try:
                cur.execute("INSERT INTO member (name, age) VALUES (%s, %s)", ("최유나", 24))
                cur.execute("INSERT INTO member (name, age) VALUES (%s, %s)", (None, 30))
                conn.commit()
            except pymysql.MySQLError as e:
                conn.rollback()
                print("오류로 rollback:", e.args[0])

            cur.execute("SELECT COUNT(*) AS cnt FROM member")
            print("최종 인원:", cur.fetchone()["cnt"])   # 최유나도 같이 취소돼서 3명
    finally:
        conn.close()


if __name__ == "__main__":
    main()
