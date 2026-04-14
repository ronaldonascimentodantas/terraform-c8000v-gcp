# =============================================================================
# Module: Network Connectivity Center (NCC)
# Creates NCC Hub, Router Appliance spokes for each C8000V, Cloud Router
# with eBGP peering to inject on-prem routes into the Andromeda SDN fabric.
# =============================================================================

# -----------------------------------------------------------------------------
# NCC Hub
# -----------------------------------------------------------------------------

resource "google_network_connectivity_hub" "main" {
  project     = var.project_id
  name        = "${var.name_prefix}-ncc-hub-${var.environment}"
  description = "NCC Hub for C8000V hybrid connectivity (${var.environment})"
  labels      = var.labels
}

# -----------------------------------------------------------------------------
# Cloud Router (NCC route reflector + Andromeda ingestion point)
# -----------------------------------------------------------------------------

resource "google_compute_router" "ncc" {
  project = var.project_id
  name    = "${var.name_prefix}-cr-ncc-${var.environment}"
  region  = var.region
  network = var.vpc_self_link

  bgp {
    asn               = var.cloud_router_asn
    advertise_mode    = "DEFAULT"
    keepalive_interval = 20
  }
}

# -----------------------------------------------------------------------------
# NCC Router Appliance Spokes — one per C8000V instance
# Each spoke registers a C8000V VM as a third-party router appliance
# that the Cloud Router can peer with via eBGP.
# -----------------------------------------------------------------------------

resource "google_network_connectivity_spoke" "c8000v" {
  for_each = var.c8000v_instances

  project  = var.project_id
  name     = "${var.name_prefix}-spoke-c8000v-${each.key}-${var.environment}"
  location = var.region
  hub      = google_network_connectivity_hub.main.id
  labels   = var.labels

  linked_router_appliance_instances {
    instances {
      virtual_machine = each.value.instance_self_link
      ip_address      = each.value.ip_address
    }

    site_to_site_data_transfer = true
  }
}

# -----------------------------------------------------------------------------
# Cloud Router Interface — one per C8000V peer
# Creates a virtual interface on the Cloud Router bound to the transit subnet,
# with a peering IP in the same subnet as the C8000V.
# -----------------------------------------------------------------------------

resource "google_compute_router_interface" "c8000v_a" {
  project    = var.project_id
  name       = "${var.name_prefix}-cr-iface-a-${var.environment}"
  router     = google_compute_router.ncc.name
  region     = var.region
  subnetwork = var.subnet_self_link

  # IP auto-assigned from subnet — this is the Cloud Router's own IP,
  # NOT the C8000V peer IP. The peer IP is configured in the BGP peer resource.
}

resource "google_compute_router_interface" "c8000v_b" {
  project             = var.project_id
  name                = "${var.name_prefix}-cr-iface-b-${var.environment}"
  router              = google_compute_router.ncc.name
  region              = var.region
  subnetwork          = var.subnet_self_link
  redundant_interface = google_compute_router_interface.c8000v_a.name
}

# -----------------------------------------------------------------------------
# BGP Peers — eBGP sessions from Cloud Router to each C8000V
# This is where routes from on-premises (advertised by C8000V) get
# ingested into the VPC route table via Andromeda.
# -----------------------------------------------------------------------------

resource "google_compute_router_peer" "c8000v" {
  for_each = var.c8000v_instances

  project                   = var.project_id
  name                      = "${var.name_prefix}-bgp-peer-${each.key}-${var.environment}"
  router                    = google_compute_router.ncc.name
  region                    = var.region
  interface                 = each.key == "a" ? google_compute_router_interface.c8000v_a.name : google_compute_router_interface.c8000v_b.name
  peer_asn                  = var.c8000v_asn
  peer_ip_address           = each.value.ip_address
  router_appliance_instance = each.value.instance_self_link

  # Advertise all subnets in the VPC back to the C8000V
  advertise_mode = "DEFAULT"

  # BFD for sub-second failure detection
  bfd {
    session_initialization_mode = "ACTIVE"
    min_transmit_interval       = 1000
    min_receive_interval        = 1000
    multiplier                  = 5
  }
}
