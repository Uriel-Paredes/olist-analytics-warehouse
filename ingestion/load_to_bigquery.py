import os
from datetime import datetime, timezone

import pandas as pd
from google.cloud import bigquery

os.environ["GOOGLE_APPLICATION_CREDENTIALS"] = os.path.expanduser("~/.gcp/olist-key.json")

PROJECT_ID = "olist-analytics-dw"
DATASET_ID = "raw_olist"
DATA_DIR = "ingestion/data"

client = bigquery.Client(project=PROJECT_ID)

for filename in os.listdir(DATA_DIR):
    if filename.endswith(".csv"):
        table_name = filename.replace("olist_", "").replace("_dataset", "").replace(".csv", "")
        table_id = f"{PROJECT_ID}.{DATASET_ID}.{table_name}"

        df = pd.read_csv(os.path.join(DATA_DIR, filename))
        df["_ingested_at"] = datetime.now(timezone.utc)

        job_config = bigquery.LoadJobConfig(write_disposition="WRITE_TRUNCATE")
        job = client.load_table_from_dataframe(df, table_id, job_config=job_config)
        job.result()
        
        print(f"Loaded {len(df)} rows into {table_id}")