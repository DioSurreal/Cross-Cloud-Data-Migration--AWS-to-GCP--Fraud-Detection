FROM apache/airflow:2.9.3-python3.11

USER airflow


RUN pip install --no-cache-dir \
    google-cloud-storage-transfer \
    google-cloud-storage \
    google-cloud-bigquery