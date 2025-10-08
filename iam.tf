locals {
    iam_google_secret_access_roles = [
        "roles/secretmanager.secretAccessor",
        "roles/secretmanager.viewer",
        "roles/storage.admin",
    ]
    iam = {
        bill_ns = {
            "${local.k8s_pod_utils}" = {
                name            = try(var.k8s_config["infra"].common.secret_pod_utils, local.k8s_pod_utils)
                google_roles    = local.iam_google_secret_access_roles
            }
             "${local.k8s_bill_backend}" = {
                name            = try(var.k8s_config["infra"].common.secret_esim_backend, local.k8s_bill_backend)
                google_roles    = local.iam_google_secret_access_roles
            }
             "${local.k8s_bill_beat_flower}" = {
                name            = try(var.k8s_config["infra"].common.secret_esim_beat_flower, local.k8s_bill_beat_flower)
                google_roles    = local.iam_google_secret_access_roles
            }
            "${local.k8s_bill_celery}" = {
                name            = try(var.k8s_config["infra"].common.secret_esim_celery, local.k8s_bill_celery)
                google_roles    = local.iam_google_secret_access_roles
            }
        }
    }
}

module "bill_workload_identity" {
    for_each = local.iam.bill_ns
    source        = "../../modules/gcp-workload-identity"
    name          = each.value.name
    project_id    = var.k8s_config["infra"]["project_id"]
    k8s_namespace = kubernetes_namespace.namespace["bill"].metadata.0.name
    roles         = each.value.google_roles
}