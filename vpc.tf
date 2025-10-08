module "vpc" {
  source = "terraform-google-modules/network/google"
  version = "8.0.0"

  project_id   = var.infra_config["project_id"]
  network_name = var.infra_config["vpc"]["name"]
  routing_mode = "GLOBAL"

  subnets = [
    {
      subnet_name           = "bill-public-subnet"
      subnet_ip             = var.infra_config["vpc"]["cidr"]["public"]
      subnet_region         = var.infra_config["vpc"]["region"]
      subnet_private_access = "true"
    },
    {
      subnet_name           = "bill-private-subnet"
      subnet_ip             = var.infra_config["vpc"]["cidr"]["private"]
      subnet_region         = var.infra_config["vpc"]["region"]
      subnet_private_access = "true"
    },
  ]

  secondary_ranges = {
        bill-private-subnet = [
            {
                range_name    = "${var.infra_config["gke"]["cluster"]["name"]}-pods"
                ip_cidr_range = var.infra_config["vpc"]["cidr"]["gke_pods"]
            },
            {
                range_name    = "${var.infra_config["gke"]["cluster"]["name"]}-services"
                ip_cidr_range = var.infra_config["vpc"]["cidr"]["gke_services"]
            },
        ]
    }
  routes = [
    {
      name              = try(var.infra_config.common.egress_internet, "egress-internet")
      destination_range = "0.0.0.0/0"
      next_hop_internet = "true"
    },
  ]
}

resource "google_compute_global_address" "private_ip_address" {
  project       = var.infra_config["project_id"]
  name          = module.vpc.network_name
  purpose       = "VPC_PEERING"
  address_type = "INTERNAL"
  prefix_length = 16
  network       = module.vpc.network_name
}

resource "google_service_networking_connection" "private_vpc_connection" {
  network       = module.vpc.network_self_link
  service       = "servicenetworking.googleapis.com"
  reserved_peering_ranges = ["${google_compute_global_address.private_ip_address.name}"]
}

resource "google_compute_router" "router" {
  project = var.infra_config["project_id"]
  name    = "bill-nat-router"
  network = module.vpc.network_name
  region  = var.infra_config["vpc"]["region"]
}

resource "google_compute_address" "nat" {
  project = var.infra_config["project_id"]
  name = "bill-nat-address"
}

module "cloud-nat" {
  source                             = "terraform-google-modules/cloud-nat/google"
  version                            = "5.0.0"
  project_id                         = var.infra_config["project_id"]
  region                             = var.infra_config["vpc"]["region"]
  router                             = google_compute_router.router.name
  name                               = "nat-config"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"
  subnetworks = [{
    name                    = module.vpc.subnets["${var.infra_config["vpc"]["region"]}/bill-private-subnet"].id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
    secondary_ip_range_names = []
  }]
  nat_ips                            = [
    google_compute_address.nat.self_link
  ]
}
