locals {
  k8s_bill_celery = "bill-celery"
}

module "bill_celery" {
  source        = "../../modules/k8s-deployment"
  name                 = local.k8s_bill_celery
  namespace            = kubernetes_namespace.namespace["bill"].metadata.0.name
  image                = var.k8s_config["applications"][local.k8s_bill_celery]["image"]["default"]
  replicas      = var.k8s_config["applications"][local.k8s_bill_celery]["replicas"]
  resources = try(var.k8s_config["applications"][local.k8s_bill_celery]["resources"], {})
  node_selector        = var.k8s_config["applications"][local.k8s_bill_celery]["node_selector"]
  service_account_name = module.bill_workload_identity[local.k8s_bill_celery].service_account_name
  command = ["/start-celery"]
  volume_mount = [
    {
      volume_name = local.k8s_bill_backend
      mount_path  = "/mnt/secrets"
      read_only   = "true"
    },
  ]
  volume_csi_secret_store = [
    {
      volume_name                  = local.k8s_bill_backend
      volume_secret_provider_class = local.k8s_bill_backend
    }
  ]
  env = merge(var.k8s_config["applications"][local.k8s_bill_celery]["env"], {
    REDIS_URL = var.k8s_config["infra"]["redis_url"]
  })
}