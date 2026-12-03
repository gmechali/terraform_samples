# Dedicated least-privilege runtime identity for the ingestion function (Security Sprint 2026-12-03).
# Replaces the Default Compute SA (project Editor).
resource "google_service_account" "ingest_sa" {
  account_id   = "health-ingest-sa"
  display_name = "Oncall health metrics ingest (runtime)"
}

# Read Cloud Monitoring time series in the hub metrics scope (incl. monitored spoke projects).
resource "google_project_iam_member" "ingest_monitoring_viewer" {
  project = var.hub_project_id
  role    = "roles/monitoring.viewer"
  member  = "serviceAccount:${google_service_account.ingest_sa.email}"
}

# Streaming inserts into raw_metrics only (insertAll needs tables.get + tables.updateData; no jobUser needed).
resource "google_bigquery_table_iam_member" "ingest_raw_metrics_writer" {
  project    = var.hub_project_id
  dataset_id = google_bigquery_dataset.health_metrics.dataset_id
  table_id   = google_bigquery_table.raw_metrics_table.table_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.ingest_sa.email}"
}
