# Cross-Cloud Data Migration (AWS -> GCP) for Fraud Detection

This project delivers an end-to-end data pipeline for migrating transaction data from AWS to Google Cloud, then transforming it into analytics-ready layers for fraud detection. It is intentionally built around four core pillars:

- Migration: S3 -> GCS via Google Storage Transfer Service
- Governance: Access control and sensitive-data masking (PII)
- Transformation (dbt): Medallion architecture (Bronze/Silver/Gold)
- Orchestration (Airflow): Workflow control, quality gates, and automation

## Why This Project Matters

- It reduces operational friction in cross-cloud data movement.
- It embeds governance from the raw ingestion layer onward.
- It produces dbt models ready for analytics and ML feature pipelines.
- It centralizes reliability with a daily, orchestrated Airflow DAG.

## Architecture Snapshot

1. AWS S3 (source) stores raw fraud transactions.
2. A Google Storage Transfer job migrates files into a GCS landing zone.
3. A BigQuery external table reads raw files directly from GCS.
4. dbt transforms data across Bronze -> Silver -> Gold layers.
5. Airflow orchestrates the full workflow, including quality checks.

## Project Focus (4 Pillars)

### 1) Migration

- Source data lineage: the migrated dataset originates from this upstream AWS project, [Modern-AWS-Data-Stack-Fraud-Detection](https://github.com/DioSurreal/Modern-AWS-Data-Stack-Fraud-Detection).
- Terraform provisions `google_storage_transfer_job` for S3 -> GCS movement.
- Airflow task `run_s3_to_gcs_transfer` triggers the migration process.
- Data lands in GCS bucket `fraud-data-migrated-target`.

### 2) Governance

- Data Catalog taxonomy and policy tag are used (`Mask Account ID`).
- A data masking policy (`ALWAYS_NULL`) is applied to `account_id`.
- IAM is configured for both data policy access and bucket access boundaries.

### 3) Transformation (dbt)

- Bronze: `stg_fraud_data` (view over the external raw source)
- Silver: `int_fraud_transactions_cleaned` (type normalization + deduplication)
- Gold: `fct_fraud_features` (feature engineering with window functions)
- Data quality is enforced with schema tests and custom logic tests.

### 4) Orchestration (Airflow)

Primary DAG: `fraud_detection_s3_to_gcs_v2`

- `run_s3_to_gcs_transfer`
- `check_bq_raw_data`
- `dbt_transformation_layers`
- `dbt_run_all`
- `dbt_test_all`

## Airflow DAG (Screenshot + Interpretation)

![Airflow DAG](images/airflow-dag.png)
![Airflow DAG](images\mail_alert_from_airflow.jpg)

The DAG illustrates a left-to-right execution path:

- It begins with migration.
- It passes through a governance gate that verifies raw data existence in BigQuery.
- It concludes with dbt transformation and validation inside a TaskGroup.

Latest run status from logs (manual run on 2026-05-01):

- `check_bq_raw_data`: passed (527 rows detected)
- `dbt_run_all`: passed (PASS=3)
- `dbt_test_all`: passed (PASS=8)
- `run_s3_to_gcs_transfer`: logged `403 storagetransfer.jobs.run`, but the task was still marked as SUCCESS because exceptions are currently caught without re-raising (recommended: raise on transfer failure).

## Repository Structure

```text
.
|-- dags/
|   |-- fraud_detection_flow.py
|   `-- utils/gcp_transfer_utils.py
|-- dbt/
|   |-- models/bronze/stg_fraud_data.sql
|   |-- models/silver/int_fraud_transactions_cleaned.sql
|   |-- models/gold/fct_fraud_features.sql
|   `-- models/schema.yml
|-- terraform/
|   |-- transfer.tf
|   |-- governance.tf
|   |-- gcs.tf
|   `-- bigquery.tf
`-- images/airflow-dag.png
```

## Quick Start

1. Prepare credentials
- GCP ADC (`gcloud auth application-default login`)
- AWS access key and secret key for Storage Transfer

2. Configure required environment values

```bash
DBT_HOST_PATH=<path-to-project>/dbt
GCLOUD_HOST_PATH=<path-to-gcloud-config>
```

3. Provision infrastructure

```bash
cd terraform
terraform init
terraform apply
```

4. Start Airflow stack

```bash
docker compose up --build
```

5. Open Airflow UI and trigger DAG `fraud_detection_s3_to_gcs_v2`

## Suggested Improvements

- Update `run_and_wait_for_transfer()` to re-raise on transfer failures.
- Add a file-level GCS freshness/prefix check before dbt execution.
- Separate Terraform and dbt configs for staging vs production.

---

Built for real-world, governance-first cross-cloud migration.
