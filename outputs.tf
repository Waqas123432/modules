output network {
  value = {
    name = module.vpc.network_name
    subnets = module.vpc.subnets
    self_link = module.vpc.network_self_link
  }
}

output public_cert_name {
  value = google_certificate_manager_certificate.public.name
}

output "dns" {
  value = { for key, val in local.k8s_subdomain: "${key}" => "${length(val) > 0 ? "${val}." : ""}${var.infra_config["main_dns_domain"]}" }
}

output redis_url {
  value = "redis://${module.redis.host}:${module.redis.port}"
}
