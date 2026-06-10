data "google_client_config" "this" {}

data "google_project" "this" {}

locals {
  region     = data.google_client_config.this.region
  zone       = data.google_client_config.this.zone
  project_id = data.google_project.this.project_id
}

resource "google_project_service" "cloudscheduler" {
  service                    = "cloudscheduler.googleapis.com"
  disable_dependent_services = false
  disable_on_destroy         = false
}
