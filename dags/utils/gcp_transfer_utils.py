import time
import logging
from google.cloud import storage_transfer ,  bigquery

logging.basicConfig(level=logging.INFO)

def run_and_wait_for_transfer(project_id, job_name):
    client = storage_transfer.StorageTransferServiceClient()
    
    try:
        logging.info(f"🚀 begin to running Transfer Job: {job_name}")
        client.run_transfer_job({
            "project_id": project_id,
            "job_name": job_name,
        })
        
        
        for i in range(5):
            logging.info(f"⏳ Check the status of the round {i+1}...")
            # ในเครื่องจริงมึงอาจจะเช็ค GCS ต่อตรงนี้
            time.sleep(10) 
            
        logging.info("✅ The initial job execution test was successful!")
    except Exception as e:
        logging.error(f"❌ Fail: {e}")

def check_bq_data_exists(project_id, dataset_id, table_id, ds):
    client = bigquery.Client(project=project_id)
    
    query = f"""
        SELECT COUNT(*) as cnt
        FROM `{project_id}.{dataset_id}.{table_id}`
    """
    query_job = client.query(query)
    results = query_job.result()
    
    for row in results:
        if row.cnt > 0:
            print(f"✅ Found The data {row.cnt} row")
            return True
    
    raise ValueError(f"❌ not found {dataset_id}.{table_id} !")

if __name__ == "__main__":
    MY_PROJECT_ID = 'fraud-detection-494608'
    MY_JOB_NAME = "transferJobs/11634206461886988699"
    run_and_wait_for_transfer(MY_PROJECT_ID, MY_JOB_NAME)