# jenkins
module "sa_role_jenkins" {
  source = "terraform-google-modules/iam/google//modules/custom_role_iam"
  role_id              = try(var.infra_config.common.sa_jenkins_role, "sa_jenkins")
  target_level         = "project"
  target_id            = var.infra_config["project_id"]
  base_roles          = [
    "roles/artifactregistry.reader",
    "roles/artifactregistry.writer",
    "roles/container.admin",
    "roles/logging.viewer",
  ]
  permissions = ["artifactregistry.repositories.deleteArtifacts", "run.jobs.run", "run.jobs.get", "run.executions.get"]
  excluded_permissions = ["resourcemanager.projects.list"]
  members              = ["serviceAccount:${google_service_account.sa_jenkins.email}"]
}

resource "google_service_account" "sa_jenkins" {
  account_id = try(var.infra_config.common.sa_jenkins, "sa-jenkins")
  project    = var.infra_config["project_id"]
}

# cloud function
resource "google_service_account" "sa_cf" {
  project      = var.infra_config["project_id"]
  account_id   = try(var.infra_config.common.sa_cf, "tf-cf-sa")
}