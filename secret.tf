locals {
  secrets = {
     "${local.k8s_bill_backend}" = {
      name = try(var.k8s_config["infra"].common.secret_bill_backend, local.k8s_bill_backend)
    }
  }
}

module "secret-manager" {
  source  = "../../modules/terraform-google-secret-manager"
  
  project_id   = var.k8s_config["infra"]["project_id"]

  secrets = [for val in local.secrets: {name=val.name, automatic_replication=true, secret_data="*"}]
  labels = { for val in local.secrets: val.name=>can(val.labels) ? val.labels: {} }
}