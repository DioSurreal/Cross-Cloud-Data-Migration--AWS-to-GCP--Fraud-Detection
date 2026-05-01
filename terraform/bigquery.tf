resource "google_bigquery_connection" "gcs_connection" {
  connection_id = "gcs-biglake-conn"
  location      = "asia-southeast1"
  friendly_name = "Connection to GCS for BigLake"
  cloud_resource {} 
}
resource "google_storage_bucket_iam_member" "connection_gcs_access" {
  bucket = google_storage_bucket.landing_zone.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_bigquery_connection.gcs_connection.cloud_resource[0].service_account_id}"
}
resource "google_bigquery_dataset" "fraud_dataset" {
  dataset_id                  = "fraud_detection_staging"
  location                    = "asia-southeast1"
  description                 = "Dataset for migrated fraud data from AWS"
}

resource "google_bigquery_table" "external_fraud_data" {
  dataset_id = google_bigquery_dataset.fraud_dataset.dataset_id
  table_id   = "raw_fraud_data_external"
  deletion_protection = false

  schema = <<EOF
[
  {
    "name": "account_id",
    "type": "STRING",
    "mode": "NULLABLE",
    "policyTags": {
      "names": ["${google_data_catalog_policy_tag.masking_tag.id}"]
    }
  },
  { "name": "transaction_id", "type": "STRING", "mode": "NULLABLE" },
  { "name": "device_id", "type": "STRING", "mode": "NULLABLE" },
  { "name": "transaction_type", "type": "STRING", "mode": "NULLABLE" },
  { "name": "amount", "type": "FLOAT", "mode": "NULLABLE" },
  { "name": "currency", "type": "STRING", "mode": "NULLABLE" },
  { "name": "location", "type": "STRING", "mode": "NULLABLE" },
  { "name": "timestamp", "type": "TIMESTAMP", "mode": "NULLABLE" },
  { "name": "is_fraud", "type": "BOOLEAN", "mode": "NULLABLE" },
  { "name": "processed_at", "type": "TIMESTAMP", "mode": "NULLABLE" }
]
EOF

  external_data_configuration {
    autodetect    = true 
    source_format = "NEWLINE_DELIMITED_JSON"
    source_uris   = ["gs://${google_storage_bucket.landing_zone.name}/*"]
    connection_id = google_bigquery_connection.gcs_connection.name
  }
}