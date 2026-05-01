resource "google_storage_transfer_job" "s3_to_gcs_migration" {
  description = "Migration Job from AWS S3 to GCS"
  
  transfer_spec {
    aws_s3_data_source {
      bucket_name = "suriya-bank-fraud-data-lake-947782089250"
      aws_access_key {
        access_key_id     = var.aws_access_key
        secret_access_key = var.aws_secret_key
      }
    }
    gcs_data_sink {
      bucket_name = google_storage_bucket.landing_zone.name
    }
  }

  schedule {
    schedule_start_date {
      year  = 2026
      month = 4
      day   = 27
    }
    # repeat_interval = "86400s"
  }
}