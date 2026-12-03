# 2. (Removed 2026-12-03, Security Sprint) Project-level log sink "datacommons-health-project-sink" and its
#    project-wide bigquery.dataEditor grant: the sink never matched any logs and nothing consumed it.

# 3. Multi-Project Metrics Scope for Cloud Monitoring
# The Hub project becomes a scoping project that can view Spoke projects
resource "google_monitoring_monitored_project" "spoke_projects" {
  for_each      = toset(var.spoke_project_ids)
  metrics_scope = "locations/global/metricsScopes/${var.hub_project_id}"
  name          = each.value
}

data "google_project" "hub_project" {
  project_id = var.hub_project_id
}

# Pub/Sub service agent writes only to the two raw tables (was project-wide bigquery.dataEditor; scoped 2026-12-03).
resource "google_bigquery_table_iam_member" "pubsub_cloud_builds_writer" {
  project    = var.hub_project_id
  dataset_id = google_bigquery_dataset.health_metrics.dataset_id
  table_id   = google_bigquery_table.cloud_build_raw.table_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:service-${data.google_project.hub_project.number}@gcp-sa-pubsub.iam.gserviceaccount.com"
}

resource "google_bigquery_table_iam_member" "pubsub_cloud_deploy_writer" {
  project    = var.hub_project_id
  dataset_id = google_bigquery_dataset.health_metrics.dataset_id
  table_id   = google_bigquery_table.cloud_deploy_raw.table_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:service-${data.google_project.hub_project.number}@gcp-sa-pubsub.iam.gserviceaccount.com"
}

# 4c. Native Subscriptions pulling system topics
resource "google_pubsub_subscription" "cloud_builds_bq_sub" {
  name  = "cloud-builds-bq-sub"
  topic = "projects/${var.hub_project_id}/topics/cloud-builds"

  expiration_policy {
    ttl = "" # never expire
  }

  bigquery_config {
    table          = "${var.hub_project_id}.${google_bigquery_dataset.health_metrics.dataset_id}.${google_bigquery_table.cloud_build_raw.table_id}"
    write_metadata = true
  }

  depends_on = [google_bigquery_table_iam_member.pubsub_cloud_builds_writer, google_bigquery_table_iam_member.pubsub_cloud_deploy_writer]
}

# Force create clouddeploy-operations since GCP failed to do it automatically in this project
resource "google_pubsub_topic" "cloud_deploy_topic" {
  name    = "clouddeploy-operations"
  project = var.hub_project_id
}

resource "google_pubsub_subscription" "cloud_deploy_bq_sub" {
  name  = "clouddeploy-bq-sub"
  topic = google_pubsub_topic.cloud_deploy_topic.id

  expiration_policy {
    ttl = "" # never expire
  }

  bigquery_config {
    table          = "${var.hub_project_id}.${google_bigquery_dataset.health_metrics.dataset_id}.${google_bigquery_table.cloud_deploy_raw.table_id}"
    write_metadata = true
  }

  depends_on = [google_bigquery_table_iam_member.pubsub_cloud_builds_writer, google_bigquery_table_iam_member.pubsub_cloud_deploy_writer]
}
