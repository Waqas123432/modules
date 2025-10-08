resource "google_artifact_registry_repository" "registry" {
  project = var.infra_config["project_id"]
  location      = var.infra_config["vpc"]["region"]
  repository_id = var.infra_config["registry"]
  format        = "DOCKER"
}