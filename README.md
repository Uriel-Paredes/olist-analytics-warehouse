# Olist E-Commerce Analytics Warehouse

An end-to-end modern data stack project transforming raw Brazilian e-commerce data
into a tested, business-ready star schema for executive reporting.

## Tech Stack
* **Data Warehouse:** Google BigQuery
* **Transformation & Testing:** dbt Core
* **Ingestion:** Python (`pandas`, `google-cloud-bigquery`)
* **CI/CD:** GitHub Actions (`sqlfluff`)
* **BI Visualization:** Google Data Studio (Looker Studio)

## Project Roadmap
- [x] Milestone 1: Cloud & Repository Setup
- [x] Milestone 2: Raw Data Ingestion (Python -> BigQuery)
- [x] Milestone 3: dbt Staging Layer
- [x] Milestone 4: Intermediate Grain Alignment
- [x] Milestone 5: Dimensional Marts (Star Schema)
- [x] Milestone 6: Data Quality Tests & Lineage Docs
- [x] Milestone 7: CI Pipeline & BI Dashboard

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

## Dimensional Marts Layer (`analytics.dim_*` & `analytics.fct_*`)
Models the business domain as a multi-grain **Constellation / Star Schema** materialized as physical BigQuery tables for fast, fan-out-free BI reporting:
* **Customer Identity Resolution (`dim_customers`):** Olist generates a unique `customer_id` per order rather than per person. Aggregates on `customer_unique_id` to accurately compute `lifetime_orders`, `lifetime_spend`, purchase timelines, and `is_repeat_customer` flags.
* **Product Catalog (`dim_products`):** Provides a clean 1-row-per-`product_id` dimension with English category translations and physical dimensions.
* **Multi-Grain Fact Tables (`fct_orders` & `fct_order_items`):** Separates order-level metrics (`order_id` grain, including payment breakdowns, delivery SLAs, and `is_late_delivery` flags) from line-item metrics (`order_item_pk` grain) so BI tools can slice revenue by product category without duplicating order-level totals.
* **BigQuery Storage Optimization & Sandbox Design:** Clusters `fct_orders` by `order_status` and `customer_unique_id` and materializes via `CREATE OR REPLACE TABLE` DDL to avoid BigQuery Sandbox DML (`MERGE`) billing restrictions. Date partitioning on `purchased_at` is intentionally omitted in Sandbox because BigQuery Sandbox enforces a 60-day default partition expiration that immediately purges historical 2016–2018 records.

## Data Quality, CI & Lineage
Every layer is validated end-to-end with **20 automated dbt data tests** (`dbt build` passes with zero warnings or errors) and continuous SQL linting:
* **Generic Schema Tests (`_stg_models.yml` & `_marts_models.yml`):** Enforces `unique` and `not_null` constraints on all staging and mart primary keys, `relationships` referential integrity checks between fact foreign keys (`customer_unique_id`, `product_id`) and dimension tables, and `accepted_values` validation on `order_status`.
* **Custom Business Logic Tests (`tests/assert_positive_order_payment.sql`):** A singular SQL test verifying that `fct_orders.total_payment_value` never contains negative amounts.
* **GitHub Actions CI (`.github/workflows/dbt_ci.yml`):** Automatically triggers `sqlfluff lint` with the BigQuery dialect on every Pull Request targeting `main`.
* **Automated Lineage Documentation:** Interactive model documentation and column-level metadata are generated via `dbt docs generate`.

![dbt Lineage Graph](docs/dbt_lineage.png)

## Executive BI Dashboard
Connected directly to the BigQuery `analytics` marts layer to track executive KPIs, monthly order seasonality, geographic revenue concentration, top categories, and customer retention:

![BI Dashboard](docs/bi_dashboard.png)

## Key Business Findings
* **Revenue & Seasonal Growth:** Processed **R$ 16.01M** (`R$ 16,008,872.12`) in Total GMV across **99,441 orders**, yielding an Average Order Value (AOV) of **R$ 160.99** with a major seasonal peak during Black Friday in **November 2017** (prior to the public dataset cutoff at the end of August 2018).
* **Delivery SLA Performance:** Achieved a **92.13% on-time delivery rate**, with **7.87%** of orders delivered after their estimated delivery date.
* **Geographic Concentration:** **São Paulo (SP)** dominates platform revenue (~R$ 6.0M), far outpacing **Rio de Janeiro (RJ)** and **Minas Gerais (MG)**.
* **Category Leaders & Customer Retention:** **Health & Beauty**, **Watches & Gifts**, and **Bed, Bath & Table** generate the highest item revenue, while **96.9%** of customers are one-time buyers (**3.1%** repeat purchase rate)—highlighting a clear opportunity for post-purchase retention campaigns.
