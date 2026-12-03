# MOVED (2026-12-03): this code now lives in
#   https://github.com/datacommonsorg/tools/tree/main/service_health
# and its Terraform state was migrated to gs://datcom-ci-service-health-tfstate.
#
# Do NOT plan or apply from this repository: its state is retired. The bucket
# name below is intentionally invalid so `terraform init` fails fast.
terraform {
  backend "gcs" {
    bucket = "MOVED-TO-datacommonsorg-tools-service_health"
    prefix = "retired"
  }
}
