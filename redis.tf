module "redis" {
  source  = "terraform-google-modules/memorystore/google"
  version = "7.1.3"
  name    = "bill-redis"
  project = var.infra_config["project_id"]
  auth_enabled = false
  authorized_network = module.vpc.network_name
  redis_version = "REDIS_6_X"
  memory_size_gb = "1"
  transit_encryption_mode = "DISABLED"
}
