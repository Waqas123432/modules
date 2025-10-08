locals {
  k8s_subdomain = {
    kongadmin       = "api-dashboard"
    metabase        = "metabase"
    beat            = "beat"
    wildcard = "*"
    backend = "backend"
  }

  bucket_subdomain = {  # static files
    bill_media = var.infra_config["gcs"]["bill-media"]
  }
}

module "dns_public_zone" {
  source     = "terraform-google-modules/cloud-dns/google"
  version = "5.1.1"
  project_id = var.infra_config["project_id"]
  type       = "public"
  name       = replace(var.infra_config["main_dns_domain"], ".", "-")
  domain     = "${var.infra_config["main_dns_domain"]}."

  recordsets = concat(
    [
      {
        name = replace(google_certificate_manager_dns_authorization.public.dns_resource_record[0].name, ".${var.infra_config["main_dns_domain"]}.", "")
        type = google_certificate_manager_dns_authorization.public.dns_resource_record[0].type
        ttl  = 300
        records = [
          google_certificate_manager_dns_authorization.public.dns_resource_record[0].data
        ]
      },
    ],
    [
      for subdomain in local.k8s_subdomain: 
      {
        name = subdomain
        type = "A"
        ttl  = 300
        records = [
          google_compute_global_address.alb_ip_address.address
        ]
      }
    ],
  )
}

resource "google_compute_global_address" "alb_ip_address" {
  project       = var.infra_config["project_id"]
  name          = try(var.infra_config.common.alb_ip_address, "global-alb-ip")
  address_type  = "EXTERNAL"
}

# forwarding rule
resource "google_compute_global_forwarding_rule" "https" {
  name                  = try(var.infra_config.common.https_forwarding_rule, "https-forwarding-rule")
  project  = var.infra_config["project_id"]
  provider              = google-beta
  ip_protocol           = "TCP"
  load_balancing_scheme = try(var.infra_config.common.load_balancing_scheme, "EXTERNAL")
  port_range            = "443"
  target                = google_compute_target_https_proxy.https.id
  ip_address            = google_compute_global_address.alb_ip_address.id
}

# forwarding rule
resource "google_compute_global_forwarding_rule" "http" {
  name                  = try(var.infra_config.common.http_forwarding_rule, "http-forwarding-rule-http")
  project               = var.infra_config["project_id"]
  provider              = google-beta
  ip_protocol           = "TCP"
  load_balancing_scheme = try(var.infra_config.common.load_balancing_scheme, "EXTERNAL")
  port_range            = "80"
  target                = google_compute_target_http_proxy.http.id
  ip_address            = google_compute_global_address.alb_ip_address.id
}

# https proxy
resource "google_compute_target_https_proxy" "https" {
  name     = try(var.infra_config.common.https_proxy, "https-proxy")
  project  = var.infra_config["project_id"]
  provider = google
  url_map  = google_compute_url_map.https.id
  certificate_map = "//certificatemanager.googleapis.com/${google_certificate_manager_certificate_map.public.id}"
}

# http proxy
resource "google_compute_target_http_proxy" "http" {
  name     = try(var.infra_config.common.http_proxy, "http-proxy")
  project  = var.infra_config["project_id"]
  provider = google
  url_map  = google_compute_url_map.http.id
}

# url map
resource "google_compute_url_map" "https" {
  name            = try(var.infra_config.common.https, "url-map-https")
  project         = var.infra_config["project_id"]
  provider        = google-beta
  default_service = "${google_compute_backend_service.default.self_link}"

  host_rule {
    hosts        = ["${local.bucket_subdomain.bill_media}.${var.infra_config["main_dns_domain"]}"]
    path_matcher = local.bucket_subdomain.bill_media
  }

  path_matcher {
    name            = local.bucket_subdomain.bill_media
    default_service = google_compute_backend_bucket.bill_media.id
  }
}

resource "google_compute_url_map" "http" {
  name            = try(var.infra_config.common.http, "url-map-http")
  project         = var.infra_config["project_id"]
  provider        = google-beta

  default_url_redirect {
    redirect_response_code = "MOVED_PERMANENTLY_DEFAULT"  // 301 redirect
    strip_query            = false
    https_redirect         = true  // this is the magic
  }
}

resource "google_compute_global_network_endpoint_group" "default" {
  name                  = try(var.infra_config.common.endpoint_sec_group, "default-endpoint-group")
  default_port          = 80
  network_endpoint_type = "INTERNET_IP_PORT"
  project               = var.infra_config["project_id"]
}

resource "google_compute_backend_service" "default" {
  name                            = try(var.infra_config.common.default_be_svc, "default-backend-service")
  project                         = var.infra_config["project_id"]
  protocol                        = "HTTP"
  load_balancing_scheme = try(var.infra_config.common.load_balancing_scheme, "EXTERNAL")
  security_policy = try(var.infra_config.common.gcp_cdn, null) != null ? var.infra_config.common.gcp_cdn : google_compute_security_policy.gcp_cdn[0].id
  custom_request_headers = [
    "second-request-header: second"
  ]
  backend {
    group = google_compute_global_network_endpoint_group.default.id
  }
}

resource "google_compute_global_network_endpoint" "default_proxy" {
  global_network_endpoint_group = google_compute_global_network_endpoint_group.default.name
  project                       = var.infra_config["project_id"]
  ip_address                    = var.infra_config.default_proxy_address
  port                          = 80
}

resource "google_storage_bucket" "bill_media" {
  project                     = var.infra_config["project_id"]
  name                        = var.infra_config["gcs"]["bill-media"]
  location                    = var.infra_config["vpc"]["region"]
  uniform_bucket_level_access = true
  storage_class               = "STANDARD"
  // delete bucket and contents on destroy.
  force_destroy = false
  // Assign specialty files
  website {
    main_page_suffix = "index.html"
    not_found_page   = "index.html"
  }

  cors {
      max_age_seconds = 3600 
          method          = [
              "GET",
            ] 
          origin          = [
              "https://backend.${var.infra_config["main_dns_domain"]}",
            ] 
          response_header = [
              "Content-Type",
            ]
        }
}

resource "google_storage_bucket_iam_member" "bill_media" {
  bucket = var.infra_config["gcs"]["bill-media"]
  role   = "roles/storage.objectViewer"
  member = "allUsers"
  depends_on = [ google_storage_bucket.bill_media ]
}

resource "google_compute_backend_bucket" "bill_media" {
  project     = var.infra_config["project_id"]
  name        = var.infra_config["gcs"]["bill-media"]
  description = var.infra_config["gcs"]["bill-media"]
  bucket_name = var.infra_config["gcs"]["bill-media"]
  enable_cdn  = true
  cdn_policy {
    cache_mode        = "CACHE_ALL_STATIC"
    client_ttl        = 86400
    default_ttl       = 604800
    max_ttl           = 604800
    negative_caching  = true
    serve_while_stale = 604800
  }

  depends_on = [ google_storage_bucket.bill_media ]
}