resource "google_certificate_manager_dns_authorization" "public" {
  project = var.infra_config["project_id"]
  name    = try(var.infra_config.common.default_certificate, "default-certificate")
  domain  = var.infra_config["main_dns_domain"]
}

resource "google_certificate_manager_certificate" "public" {
  project = var.infra_config["project_id"]
  name    = replace(var.infra_config["main_dns_domain"], ".", "-")
  managed {
    domains = [var.infra_config["main_dns_domain"], "*.${var.infra_config["main_dns_domain"]}"]
    dns_authorizations = [
      google_certificate_manager_dns_authorization.public.id
    ]
  }
}

resource "google_certificate_manager_certificate_map" "public" {
  project = var.infra_config["project_id"]
  name    = replace(var.infra_config["main_dns_domain"], ".", "-")
}

resource "google_certificate_manager_certificate_map_entry" "primary" {
  project      = var.infra_config["project_id"]
  name         = "${replace(var.infra_config["main_dns_domain"], ".", "-")}-primary"
  map          = google_certificate_manager_certificate_map.public.name
  certificates = [google_certificate_manager_certificate.public.id]
  hostname     = var.infra_config["main_dns_domain"]
}

resource "google_certificate_manager_certificate_map_entry" "wildcard" {
  project      = var.infra_config["project_id"]
  name         = "${replace(var.infra_config["main_dns_domain"], ".", "-")}-wildcard"
  description  = "example certificate map entry"
  map          = google_certificate_manager_certificate_map.public.name
  certificates = [google_certificate_manager_certificate.public.id]
  hostname     = "*.${var.infra_config["main_dns_domain"]}"
}