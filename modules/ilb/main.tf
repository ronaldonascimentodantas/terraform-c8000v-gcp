# =============================================================================
# Module: Internal Passthrough Network Load Balancer
# Provides HA next-hop for on-premises routes via the C8000V pair.
# Uses protocol=ALL (L3_DEFAULT) to forward all traffic transparently.
# =============================================================================

# -----------------------------------------------------------------------------
# Health Check — TCP probe against C8000V
# GCP health check probes originate from 35.191.0.0/16 and 130.211.0.0/22.
# Firewall rule must allow these ranges (handled in transit-vpc module).
# -----------------------------------------------------------------------------

resource "google_compute_health_check" "c8000v" {
  project = var.project_id
  name    = "${var.name_prefix}-hc-c8000v-${var.environment}"

  check_interval_sec  = 5
  timeout_sec         = 3
  healthy_threshold   = 2
  unhealthy_threshold = 3

  tcp_health_check {
    port = var.health_check_port
  }

  log_config {
    enable = true
  }
}

# -----------------------------------------------------------------------------
# Regional Backend Service — Internal Passthrough (protocol=ALL)
# connection_draining_timeout protects in-flight sessions during failover.
# -----------------------------------------------------------------------------

resource "google_compute_region_backend_service" "c8000v" {
  project = var.project_id
  name    = "${var.name_prefix}-bes-c8000v-${var.environment}"
  region  = var.region

  protocol              = "UNSPECIFIED"
  load_balancing_scheme = "INTERNAL"
  health_checks         = [google_compute_health_check.c8000v.id]

  # Session affinity ensures return traffic hits the same C8000V that
  # established the IPsec SA, preventing asymmetric routing.
  session_affinity = "CLIENT_IP_PROTO"

  connection_draining_timeout_sec = 30

  dynamic "backend" {
    for_each = var.instance_groups
    content {
      group    = backend.value
      failover = false
    }
  }
}

# -----------------------------------------------------------------------------
# Forwarding Rule — Internal, all ports, all protocols
# This creates the ILB VIP that serves as the next-hop for on-prem routes.
# -----------------------------------------------------------------------------

resource "google_compute_forwarding_rule" "c8000v" {
  project = var.project_id
  name    = "${var.name_prefix}-ilb-c8000v-${var.environment}"
  region  = var.region

  load_balancing_scheme = "INTERNAL"
  backend_service       = google_compute_region_backend_service.c8000v.id
  network               = var.vpc_self_link
  subnetwork            = var.subnet_self_link

  # All ports, all protocols — passthrough mode
  all_ports             = true
  ip_protocol           = "L3_DEFAULT"
  allow_global_access   = true # Enables cross-region access to this ILB

  labels = var.labels
}
