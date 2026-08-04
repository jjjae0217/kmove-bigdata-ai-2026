from google.cloud import bigquery
import pandas as pd
import pandas_gbq
import pydata_google_auth

# --------------------------------------------------
# BigQuery 인증
# --------------------------------------------------

scopes = [
    "https://www.googleapis.com/auth/bigquery"
]

credentials = pydata_google_auth.get_user_credentials(
    scopes=scopes
)

project_id = "k-move-1"
dataset_id = "test"
table_id = "sales"

# --------------------------------------------------
# BigQuery Client 생성
# --------------------------------------------------

client = bigquery.Client(
    project=project_id,
    credentials=credentials
)

# --------------------------------------------------
# sales 테이블 생성
# --------------------------------------------------

sql = f"""
CREATE OR REPLACE TABLE `{project_id}.{dataset_id}.{table_id}` (
    region STRING,
    product STRING,
    year INT64,
    amount INT64
)
"""

client.query(sql).result()

print("sales 테이블 생성 완료")

# --------------------------------------------------
# DataFrame 생성
# --------------------------------------------------

df = pd.DataFrame({
    "region": [
        "서울","서울","서울","서울",
        "부산","부산","부산","부산",
        "대전","대전","대전","대전"
    ],
    "product": [
        "노트북","노트북","모니터","모니터",
        "노트북","노트북","모니터","모니터",
        "노트북","노트북","모니터","모니터"
    ],
    "year": [
        2024,2025,2024,2025,
        2024,2025,2024,2025,
        2024,2025,2024,2025
    ],
    "amount": [
        100,120,80,90,
        70,60,50,55,
        40,45,35,38
    ]
})

print(df)

# --------------------------------------------------
# BigQuery 업로드
# --------------------------------------------------

pandas_gbq.to_gbq(
    dataframe=df,
    destination_table=f"{dataset_id}.{table_id}",
    project_id=project_id,
    credentials=credentials,
    if_exists="append"
)

print("데이터 업로드 완료")