# Configure the Google Cloud provider

provider "google" {
  # credentials = file("<path_to_service_account_key_json>")
  project     = var.k8s_config["infra"]["project_id"]
  region      = var.k8s_config["infra"]["vpc"]["region"]
}

# Define the GKE cluster details
data "google_client_config" "default" {}

provider "kubernetes" {
  host                   = var.k8s_config["gke"]["cluster"]["private_host"]
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(var.k8s_config["gke"]["ca_certificate"])
}

data "google_container_cluster" "cluster" {
  name     = var.k8s_config["gke"]["name"]
  location = var.k8s_config["infra"]["vpc"]["region"]
}