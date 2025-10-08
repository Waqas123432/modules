locals {
    k8s_metabase = "metabase"
}

module "metabase" {
  source        = "../../modules/k8s-deployment"
  name          = local.k8s_metabase
  namespace     = kubernetes_namespace.namespace["bill"].metadata.0.name
  image         = var.k8s_config["applications"][local.k8s_metabase]["image"]["default"]
  replicas      = var.k8s_config["applications"][local.k8s_metabase]["replicas"]
  node_selector        = var.k8s_config["applications"][local.k8s_metabase]["node_selector"]
  service_mapping = {
    "${local.k8s_metabase}" = {
      type = "ClusterIP"
      port_mapping = [
        {
          name          = "tcp"
          external_port = 3000
          internal_port = 3000
        }
      ]
    }
  }
  ingress_mapping = {
    "${local.k8s_metabase}" = {
      host    = var.k8s_config["infra"]["dns"]["metabase"]
      service = local.k8s_metabase
      port    = 3000
      paths = ["/"]
    }
  }
  env = merge(var.k8s_config["applications"][local.k8s_metabase]["env"], {
    MB_DB_TYPE = "postgres"
    MB_DB_CONNECTION_URI = "jdbc:postgresql://${var.k8s_config["gke"]["postgresql"]["host"]}:5432/metabase?user=${var.k8s_config["gke"]["postgresql"]["user"]}&password=${var.k8s_config["gke"]["postgresql"]["password"]}"
  })
}