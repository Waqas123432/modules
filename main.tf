locals {
    k8s_pod_utils = "pod-utils"
}

module "pod_utils" {
  source        = "../../modules/k8s-deployment"
  name          = local.k8s_pod_utils
  namespace     = kubernetes_namespace.namespace["bill"].metadata.0.name
  image         = var.k8s_config["applications"][local.k8s_pod_utils]["image"]["default"]
  replicas      = var.k8s_config["applications"][local.k8s_pod_utils]["replicas"]
  node_selector        = var.k8s_config["applications"][local.k8s_pod_utils]["node_selector"]
  service_account_name = module.bill_workload_identity[local.k8s_pod_utils].service_account_name 
  command       = ["tail", "-f", "/dev/null"]
  env = {
    REDIS_URL = var.k8s_config["infra"]["redis_url"]
  }
}