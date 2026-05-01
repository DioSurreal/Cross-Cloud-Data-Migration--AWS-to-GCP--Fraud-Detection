import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from airflow import DAG
from airflow.providers.docker.operators.docker import DockerOperator
from airflow.utils.task_group import TaskGroup
from docker.types import Mount
from datetime import datetime, timedelta
from airflow.operators.python import PythonOperator
from utils.gcp_transfer_utils import run_and_wait_for_transfer, check_bq_data_exists



# =====================================================================
# CONFIGURATION
# =====================================================================
DBT_HOST_PATH = os.environ.get(
    'DBT_HOST_PATH',
    'C:/Users/User/Desktop/Cross-Cloud-Data-Migration-(AWS to GCP)-Fraud-Detection/dbt'
)
GCLOUD_HOST_PATH = os.environ.get(
    'GCLOUD_HOST_PATH',
    'C:/Users/User/AppData/Roaming/gcloud'
)
GCP_PROJECT = 'fraud-detection-494608'
ALERT_EMAIL = 'suridataya@gmail.com'

DBT_MOUNTS = [
    Mount(source=DBT_HOST_PATH,   target='/usr/app',              type='bind'),
    Mount(source=GCLOUD_HOST_PATH, target='/root/.config/gcloud',
          type='bind', read_only=True),
]




def send_error_email(context):
    from airflow.utils.email import send_email

    ti = context['task_instance']
    exception = context.get('exception', 'Unknown error')
    log_url = ti.log_url

    subject = f"🚨 Airflow Failure: {ti.dag_id}.{ti.task_id}"
    body = f"""
    <h3>Task พังว่ะสุริยา! 🔥</h3>
    <table>
        <tr><td><b>DAG</b></td><td>{ti.dag_id}</td></tr>
        <tr><td><b>Task</b></td><td>{ti.task_id}</td></tr>
        <tr><td><b>Logical Date</b></td><td>{context['logical_date']}</td></tr>
        <tr><td><b>Error</b></td><td>{exception}</td></tr>
    </table>
    <p><a href="{log_url}">👉 ไปดู Log ที่นี่เพื่อน</a></p>
    """
    send_email(to=ALERT_EMAIL, subject=subject, html_content=body)


# =====================================================================
# DEFAULT ARGS
# =====================================================================
default_args = {
    'owner': 'Suriya_Supho',
    'depends_on_past': False,
    'email': ['suridataya@gmail.com'],
    'email_on_failure': True,
    'email_on_retry': False,
    'retries': 1,
    'retry_delay': timedelta(minutes=5),
    'on_failure_callback': send_error_email,
}

# =====================================================================
# DAG
# =====================================================================
with DAG(
    dag_id='fraud_detection_s3_to_gcs_v2',
    default_args=default_args,
    description='GCS Sense → BQ Check → dbt run/test | daily',
    schedule='@daily',                  # Airflow 3.x ใช้ schedule แทน schedule_interval
    start_date=datetime(2026, 4, 29),
    catchup=False,
    tags=['medallion', 'gcp', 'bigquery', 'fraud_detection'],
) as dag:

    # ... (ส่วนหัวมึงกูคงไว้เหมือนเดิม)

    transfer_task = PythonOperator(
        task_id='run_s3_to_gcs_transfer',
        python_callable=run_and_wait_for_transfer,
        # ส่งค่า Parameter เข้าไปในฟังก์ชัน
        op_kwargs={
                'project_id': 'your-project-id',
                'job_name': 'transferJobs/11634206461886988699',
        },
        
        retries=2,
        retry_delay=60,
    )


    check_raw_data = PythonOperator(
        task_id='check_bq_raw_data',
        python_callable=check_bq_data_exists,
        op_kwargs={
            'project_id': GCP_PROJECT,
            'dataset_id': 'fraud_detection_staging',
            'table_id': 'raw_fraud_data_external',
            'ds': '{{ ds }}'
        }
    )

# ... (ส่วน TaskGroup มึงกูคงไว้เหมือนเดิม)
    with TaskGroup(group_id='dbt_transformation_layers') as dbt_layers:

        dbt_run = DockerOperator(
            task_id='dbt_run_all',
            image='ghcr.io/dbt-labs/dbt-bigquery:1.7.0',
            command='run --profiles-dir /usr/app --project-dir /usr/app',
            mounts=DBT_MOUNTS,
            docker_url='unix://var/run/docker.sock',
            network_mode='bridge',
            auto_remove='success',
            environment={
                'GOOGLE_APPLICATION_CREDENTIALS': '/root/.config/gcloud/application_default_credentials.json'},
        )

        dbt_test = DockerOperator(
            task_id='dbt_test_all',
            image='ghcr.io/dbt-labs/dbt-bigquery:1.7.0',
            command='test --profiles-dir /usr/app --project-dir /usr/app',
            mounts=DBT_MOUNTS,
            docker_url='unix://var/run/docker.sock',
            network_mode='bridge',
            auto_remove='success',
            environment={
                'GOOGLE_APPLICATION_CREDENTIALS': '/root/.config/gcloud/application_default_credentials.json'},
        )

        dbt_run >> dbt_test

    transfer_task >> check_raw_data >> dbt_layers
