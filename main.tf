# =============================================================================
# Root Module — Cisco C8000V Hybrid Connectivity on GCP
# =============================================================================

locals {
  base_labels = merge(var.labels, {
    environment = var.environment
    managed_by  = "terraform"
    component   = "hybrid-connectivity"
  })

  # Deterministic IPs within the transit subnet for C8000V and Cloud Router
  # Using cidrhost to compute IPs from the CIDR block
  c8000v_a_ip     = cidrhost(var.transit_vpc_cidr, 10)
  c8000v_b_ip     = cidrhost(var.transit_vpc_cidr, 11)
  cloud_router_ip = cidrhost(var.transit_vpc_cidr, 1)
}

# -----------------------------------------------------------------------------
# Module: Transit VPC
# -----------------------------------------------------------------------------

module "transit_vpc" {
  source = "./modules/transit-vpc"

  project_id     = var.project_id
  region         = var.region
  name_prefix    = var.name_prefix
  environment    = var.environment
  subnet_cidr    = var.transit_vpc_cidr
  labels         = local.base_labels
  allowed_ssh_cidrs = var.allowed_ssh_cidrs

  # Peering (conditional — only if workload VPC is provided)
  workload_vpc_self_link = var.workload_vpc_self_link
  workload_vpc_name      = var.workload_vpc_name
}

# -----------------------------------------------------------------------------
# Module: Cisco Catalyst 8000V HA Pair
# -----------------------------------------------------------------------------

module "c8000v" {
  source = "./modules/c8000v"

  project_id   = var.project_id
  region       = var.region
  zones        = var.zones
  name_prefix  = var.name_prefix
  environment  = var.environment
  labels       = local.base_labels

  # Networking
  vpc_self_link    = module.transit_vpc.vpc_self_link
  subnet_self_link = module.transit_vpc.subnet_self_link
  c8000v_a_ip      = local.c8000v_a_ip
  c8000v_b_ip      = local.c8000v_b_ip

  # Compute
  machine_type = var.c8000v_machine_type
  image        = var.c8000v_image
  disk_size_gb = var.c8000v_disk_size_gb
  disk_type    = var.c8000v_disk_type

  # Bootstrap parameters injected into IOS-XE day-0 config
  c8000v_asn          = var.c8000v_asn
  cloud_router_asn    = var.cloud_router_asn
  cloud_router_ip     = local.cloud_router_ip
  on_prem_peer_ip     = var.on_prem_peer_ip
  ipsec_pre_shared_key = var.ipsec_pre_shared_key
  tunnel_mtu          = var.tunnel_mtu
  tcp_mss             = var.tcp_mss
  advertised_on_prem_cidrs = var.advertised_on_prem_cidrs
}

# -----------------------------------------------------------------------------
# Module: Network Connectivity Center (NCC)
# -----------------------------------------------------------------------------

module "ncc" {
  source = "./modules/ncc"

  project_id  = var.project_id
  region      = var.region
  name_prefix = var.name_prefix
  environment = var.environment
  labels      = local.base_labels

  # Network references
  vpc_name         = module.transit_vpc.vpc_name
  vpc_self_link    = module.transit_vpc.vpc_self_link
  subnet_self_link = module.transit_vpc.subnet_self_link

  # Cloud Router BGP
  cloud_router_asn = var.cloud_router_asn
  c8000v_asn       = var.c8000v_asn

  # C8000V peering endpoints
  c8000v_instances = {
    a = {
      instance_self_link = module.c8000v.instance_self_links["a"]
      ip_address         = local.c8000v_a_ip
      zone               = var.zones[0]
    }
    b = {
      instance_self_link = module.c8000v.instance_self_links["b"]
      ip_address         = local.c8000v_b_ip
      zone               = var.zones[1]
    }
  }
}

# -----------------------------------------------------------------------------
# Module: Internal Passthrough Network Load Balancer
# -----------------------------------------------------------------------------

module "ilb" {
  source = "./modules/ilb"

  project_id  = var.project_id
  region      = var.region
  name_prefix = var.name_prefix
  environment = var.environment
  labels      = local.base_labels

  # Network
  vpc_self_link    = module.transit_vpc.vpc_self_link
  subnet_self_link = module.transit_vpc.subnet_self_link

  # Backend C8000V instances
  instance_groups = module.c8000v.instance_groups

  # Health check
  health_check_port = var.health_check_port
}
