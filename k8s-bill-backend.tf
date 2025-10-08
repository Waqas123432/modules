locals {
  k8s_bill_backend = "bill-backend"
}

resource "kubernetes_manifest" "bill_backend" {
  manifest = {
    apiVersion = "secrets-store.csi.x-k8s.io/v1alpha1"
    kind       = "SecretProviderClass"
    metadata = {
      name      = local.k8s_bill_backend
      namespace = kubernetes_namespace.namespace["bill"].metadata.0.name
    }
    spec = {
      provider = "gcp"
      parameters = {
        secrets = yamlencode([
          {
            resourceName = "projects/${var.k8s_config["infra"]["project_id"]}/secrets/${local.secrets[local.k8s_bill_backend].name}/versions/latest"
            fileName = "default"
          },
        ])
      }
    }
  }

  depends_on = [ module.secret-manager ]
}

module "bill_backend" {
  source        = "../../modules/k8s-deployment"
  name                 = local.k8s_bill_backend
  namespace            = kubernetes_namespace.namespace["bill"].metadata.0.name
  image                = var.k8s_config["applications"][local.k8s_bill_backend]["image"]["default"]
  replicas      = var.k8s_config["applications"][local.k8s_bill_backend]["autoscaling"]["min_replicas"]
  autoscaling = var.k8s_config["applications"][local.k8s_bill_backend]["autoscaling"]
  resources = try(var.k8s_config["applications"][local.k8s_bill_backend]["resources"], {})
  service_account_name = module.bill_workload_identity[local.k8s_bill_backend].service_account_name
  node_selector        = var.k8s_config["applications"][local.k8s_bill_backend]["node_selector"]
  prevent_deploy_on_the_same_node = true
  service_mapping = {
    "${local.k8s_bill_backend}" = {
      type = "ClusterIP"
      port_mapping = [
        {
          name          = "http"
          external_port = 8080
          internal_port = 8080
        }
      ]
    }
  }
  ingress_mapping = {
    "${local.k8s_bill_backend}" = {
      host    = var.k8s_config["infra"]["dns"]["backend"]
      service = local.k8s_bill_backend
      port    = 8080
      paths = ["/"]
    }
  }
  internal_port = [
    {
      name          = "http"
      internal_port = 8080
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
  env = merge(var.k8s_config["applications"][local.k8s_bill_backend]["env"], {
    REDIS_URL = var.k8s_config["infra"]["redis_url"]
  })
}