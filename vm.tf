resource "google_compute_firewall" "allow_ssh" {
  name        = try(var.infra_config.common.allow_ssh, "gke-allow-ssh")
  project     = var.infra_config["project_id"]
  network     = module.vpc.network_name
  priority    = "1000"
  direction   = "INGRESS"

  source_ranges = ["0.0.0.0/0"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

}

resource "google_compute_instance" "vm_instance_public" {
  project = var.infra_config["project_id"]
  name         = "bill-bastion"
  machine_type = "e2-micro"
  zone         = var.infra_config["vpc"]["zones"][0]

  boot_disk {
    initialize_params {
      #image = "ubuntu-os-cloud/ubuntu-2004-lts"
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
    }
  }

  network_interface {
    network       = module.vpc.network_name
    subnetwork    = module.vpc.subnets["${var.infra_config["vpc"]["region"]}/bill-public-subnet"].self_link
    access_config { }
  }
} 
