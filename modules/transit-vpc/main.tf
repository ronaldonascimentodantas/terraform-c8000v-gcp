# =============================================================================
# Module: Transit VPC
# Creates the transit VPC, subnet, firewall rules, and optional VPC peering.
# =============================================================================

resource "google_compute_network" "transit" {
  project                 = var.project_id
  name                    = "${var.name_prefix}-transit-vpc-${var.environment}"
  auto_create_subnetworks = false
  routing_mode            = "GLOBAL"
  mtu                     = 1460
}

resource "google_compute_subnetwork" "transit" {
  project                  = var.project_id
  name                     = "${var.name_prefix}-transit-subnet-${var.environment}"
  region                   = var.region
  network                  = google_compute_network.transit.id
  ip_cidr_range            = var.subnet_cidr
  private_ip_google_access = true

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

# -----------------------------------------------------------------------------
# Firewall Rules
# -----------------------------------------------------------------------------

# Allow internal traffic within the transit subnet (C8000V <-> Cloud Router eBGP)
resource "google_compute_firewall" "allow_internal" {
  project   = var.project_id
  name      = "${var.name_prefix}-transit-allow-internal-${var.environment}"
  network   = google_compute_network.transit.id
  direction = "INGRESS"
  priority  = 1000

  allow {
    protocol = "tcp"
  }
  allow {
    protocol = "udp"
  }
  allow {
    protocol = "icmp"
  }

  source_ranges = [var.subnet_cidr]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# Allow IPsec (ESP + IKE) from on-premises peer
resource "google_compute_firewall" "allow_ipsec" {
  project   = var.project_id
  name      = "${var.name_prefix}-transit-allow-ipsec-${var.environment}"
  network   = google_compute_network.transit.id
  direction = "INGRESS"
  priority  = 900

  allow {
    protocol = "udp"
    ports    = ["500", "4500"]
  }
  allow {
    protocol = "50" # ESP
  }

  source_ranges = ["0.0.0.0/0"] # Restrict to on-prem public IPs in production

  target_tags = ["c8000v"]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# Allow GRE (protocol 47) from on-premises
resource "google_compute_firewall" "allow_gre" {
  project   = var.project_id
  name      = "${var.name_prefix}-transit-allow-gre-${var.environment}"
  network   = google_compute_network.transit.id
  direction = "INGRESS"
  priority  = 900

  allow {
    protocol = "47" # GRE
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["c8000v"]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# Allow SSH for management (restricted by CIDR)
resource "google_compute_firewall" "allow_ssh" {
  count = length(var.allowed_ssh_cidrs) > 0 ? 1 : 0

  project   = var.project_id
  name      = "${var.name_prefix}-transit-allow-ssh-${var.environment}"
  network   = google_compute_network.transit.id
  direction = "INGRESS"
  priority  = 1000

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = var.allowed_ssh_cidrs
  target_tags   = ["c8000v"]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# Allow GCP health check probe ranges (required for ILB)
resource "google_compute_firewall" "allow_health_check" {
  project   = var.project_id
  name      = "${var.name_prefix}-transit-allow-hc-${var.environment}"
  network   = google_compute_network.transit.id
  direction = "INGRESS"
  priority  = 900

  allow {
    protocol = "tcp"
  }

  # Google Cloud health check probe IP ranges
  source_ranges = ["35.191.0.0/16", "130.211.0.0/22"]
  target_tags   = ["c8000v"]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

# -----------------------------------------------------------------------------
# VPC Peering to Workload VPC (conditional)
# -----------------------------------------------------------------------------

resource "google_compute_network_peering" "transit_to_workload" {
  count = var.workload_vpc_self_link != "" ? 1 : 0

  name                                = "${var.name_prefix}-transit-to-${var.workload_vpc_name}"
  network                             = google_compute_network.transit.self_link
  peer_network                        = var.workload_vpc_self_link
  export_custom_routes                = true  # Export NCC-learned routes to workload VPC
  import_custom_routes                = false
  export_subnet_routes_with_public_ip = false
}
