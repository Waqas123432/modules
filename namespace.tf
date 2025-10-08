resource "kubernetes_namespace" "namespace" {
    for_each = var.k8s_config["namespaces"]
    metadata {
        name = each.value
    }
}

resource "kubernetes_manifest" "file_log_kong_plugin" {
  manifest = {
    apiVersion = "configuration.konghq.com/v1"
    kind       = "KongPlugin"
    metadata = {
      name = "file-log"
      namespace = kubernetes_namespace.namespace["bill"].metadata.0.name
    }
    plugin = "file-log"
    config = {
      path = "/dev/stdout"
    }
  }
}