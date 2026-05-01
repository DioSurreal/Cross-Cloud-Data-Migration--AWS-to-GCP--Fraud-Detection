resource "google_storage_bucket" "landing_zone" {
  name     = "fraud-data-migrated-target" 
  location = "ASIA-SOUTHEAST1"
  force_destroy = true 
  uniform_bucket_level_access = true
}
resource "google_storage_bucket_iam_member" "transfer_service_account_bucket_access" {
  bucket = google_storage_bucket.landing_zone.name
  role   = "roles/storage.admin"
  member = "serviceAccount:project-139487264017@storage-transfer-service.iam.gserviceaccount.com"
}