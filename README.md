# Olist E-Commerce Analytics Warehouse

An end-to-end modern data stack project transforming raw Brazilian e-commerce data
into a tested, business-ready star schema for executive reporting.

## Tech Stack
* **Data Warehouse:** Google BigQuery
* **Transformation & Testing:** dbt Core
* **Ingestion:** Python (`pandas`, `google-cloud-bigquery`)
* **CI/CD:** GitHub Actions
* **BI Visualization:** Looker Studio

## Project Roadmap
- [x] Milestone 1: Cloud & Repository Setup
- [x] Milestone 2: Raw Data Ingestion (Python -> BigQuery)
- [ ] Milestone 3: dbt Staging Layer
- [ ] Milestone 4: Intermediate Grain Alignment
- [ ] Milestone 5: Dimensional Marts (Star Schema)
- [ ] Milestone 6: Data Quality Tests & Lineage Docs
- [ ] Milestone 7: CI Pipeline & BI Dashboard

## Architecture & Ingestion Layer
Raw Kaggle CSV files (9 relational tables) are ingested into the `raw_olist` dataset in Google BigQuery via `ingestion/load_to_bigquery.py`:
* **Idempotent Full Loads:** Configured with `WRITE_TRUNCATE` so pipeline re-runs replace existing raw tables cleanly without introducing duplicate records.
* **Ingestion Audit Metadata:** Every row is stamped with a UTC `_ingested_at` timestamp column at load time to support data lineage tracking and freshness debugging.
