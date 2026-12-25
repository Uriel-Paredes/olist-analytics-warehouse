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
- [x] Milestone 3: dbt Staging Layer
- [x] Milestone 4: Intermediate Grain Alignment
- [ ] Milestone 5: Dimensional Marts (Star Schema)
- [ ] Milestone 6: Data Quality Tests & Lineage Docs
- [ ] Milestone 7: CI Pipeline & BI Dashboard

## Architecture & Ingestion Layer
Raw Kaggle CSV files (9 relational tables) are ingested into the `raw_olist` dataset in Google BigQuery via `ingestion/load_to_bigquery.py`:
* **Idempotent Full Loads:** Configured with `WRITE_TRUNCATE` so pipeline re-runs replace existing raw tables cleanly without introducing duplicate records.
* **Ingestion Audit Metadata:** Every row is stamped with a UTC `_ingested_at` timestamp column at load time to support data lineage tracking and freshness debugging.

## Staging Layer (`analytics.stg_*`)
Raw source tables are registered in `_sources.yml` and transformed 1:1 into lightweight BigQuery **views** (`stg_orders`, `stg_order_items`, `stg_order_payments`, `stg_customers`, `stg_products`):
* **Defensive Type Casting:** Uses `SAFE_CAST` to convert raw string timestamps into `TIMESTAMP` (`purchased_at`, `approved_at`, `delivered_at`, `estimated_delivery_at`) and monetary/physical metrics into exact `NUMERIC` types without breaking on malformed values.
* **String Standardization:** Applies `TRIM`, `LOWER`, `UPPER`, and `INITCAP` across order statuses, payment types, state codes, and city names to prevent downstream grouping inconsistencies.
* **Category Enrichment:** Joins `products` with `product_category_name_translation` in `stg_products`, using `COALESCE` to label untranslated items as `'uncategorized'`.
* **Primary Key Testing:** Enforces `unique` and `not_null` schema tests on `order_id`, `customer_id`, and `product_id`.

## Engineering Decisions & Intermediate Layer (`int_*`)
In Olist, a single order can contain multiple line items and multiple payment methods (e.g., voucher + credit card). Joining raw child tables directly to `orders` creates a Cartesian fan-out that duplicates records and inflates Gross Merchandise Value (GMV):
* **Grain Alignment & Fan-Out Prevention:** Pre-aggregates child tables to a strict 1-row-per-`order_id` grain in `int_order_items_enriched` and `int_orders_payments_pivoted` before joining into downstream fact tables.
* **Payment Method Pivoting:** Pivots row-level payment transactions into order-level columns (`credit_card_amount`, `boleto_amount`, `voucher_amount`, `debit_card_amount`, `total_payment_value`, and `max_installments`) for clean order-level financial analysis.
* **Ephemeral Materialization:** Configured as `ephemeral` in `dbt_project.yml` so intermediate transformations compile inline as CTEs inside downstream marts, keeping the BigQuery `analytics` schema uncluttered and reducing storage overhead.
