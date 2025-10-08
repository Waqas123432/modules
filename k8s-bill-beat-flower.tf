locals {
  k8s_bill_beat_flower = "bill-beat-flower"
}

module "bill_beat_flower" {
  source        = "../../modules/k8s-deployment"
  name                 = local.k8s_bill_beat_flower
  namespace            = kubernetes_namespace.namespace["bill"].metadata.0.name
  image                = var.k8s_config["applications"][local.k8s_bill_beat_flower]["image"]["default"]
  replicas             = var.k8s_config["applications"][local.k8s_bill_beat_flower]["replicas"]
  node_selector        = var.k8s_config["applications"][local.k8s_bill_beat_flower]["node_selector"]
  service_account_name = module.bill_workload_identity[local.k8s_bill_beat_flower].service_account_name
  command = ["/start-beat"]
  service_mapping = {
    "${local.k8s_bill_beat_flower}" = {
      type = "ClusterIP"
      port_mapping = [
        {
          name          = "http"
          external_port = 5555
          internal_port = 5555
        }
      ]
    }
  }
  ingress_mapping = {
    "${local.k8s_bill_beat_flower}" = {
      host    = var.k8s_config["infra"]["dns"]["beat"]
      service = local.k8s_bill_beat_flower
      port    = 5555
      paths = ["/"]
    }
  }
  internal_port = [
    {
      name          = "http"
      internal_port = 5555
    },
  ]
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
  env = merge(var.k8s_config["applications"][local.k8s_bill_beat_flower]["env"], {
    REDIS_URL = var.k8s_config["infra"]["redis_url"]
  })
}