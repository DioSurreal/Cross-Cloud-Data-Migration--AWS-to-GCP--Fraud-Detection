resource "google_data_catalog_taxonomy" "data_governance_taxonomy" {
  display_name           = "Security Taxonomy for Fraud Data"
  description            = "Taxonomy for PII data masking"
  region                 = "asia-southeast1"
  activated_policy_types = ["FINE_GRAINED_ACCESS_CONTROL"]
}

resource "google_data_catalog_policy_tag" "masking_tag" {
  taxonomy     = google_data_catalog_taxonomy.data_governance_taxonomy.id
  display_name = "Mask Account ID"
  description  = "Policy tag to mask account identifiers"
}

resource "google_bigquery_datapolicy_data_policy" "account_id_mask" {
  location         = "asia-southeast1"
  data_policy_id   = "mask_account_id_policy"
  policy_tag       = google_data_catalog_policy_tag.masking_tag.id
  data_policy_type = "DATA_MASKING_POLICY"

  data_masking_policy {
    predefined_expression = "ALWAYS_NULL" 
  }
}



resource "google_bigquery_datapolicy_data_policy_iam_member" "viewer" {
  project        = "fraud-detection-494608"
  location       = "asia-southeast1"
  data_policy_id = google_bigquery_datapolicy_data_policy.account_id_mask.data_policy_id
  role           = "roles/bigquerydatapolicy.maskedReader"
  member         = "user:suridataya@gmail.com" 
}
# resource "google_data_catalog_taxonomy_iam_member" "bq_taxonomy_viewer" {
#   taxonomy = google_data_catalog_taxonomy.data_governance_taxonomy.id
#   role     = "roles/datacatalog.viewer"
#   member   = "serviceAccount:service-${data.google_project.project.number}@gcp-sa-bigquerydatapolicy.iam.gserviceaccount.com"
# }

# data "google_project" "project" {}