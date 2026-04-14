# =============================================================================
# Module: Cisco Catalyst 8000V HA Pair
# Deploys two C8000V instances across GCP zones with IOS-XE day-0 bootstrap.
# =============================================================================

locals {
  instances = {
    a = {
      zone = var.zones[0]
      ip   = var.c8000v_a_ip
      name = "${var.name_prefix}-c8000v-a-${var.environment}"
    }
    b = {
      zone = var.zones[1]
      ip   = var.c8000v_b_ip
      name = "${var.name_prefix}-c8000v-b-${var.environment}"
    }
  }

  sa_email = var.service_account_email != "" ? var.service_account_email : google_service_account.c8000v[0].email
}

# -----------------------------------------------------------------------------
# Service Account (least-privilege)
# -----------------------------------------------------------------------------

resource "google_service_account" "c8000v" {
  count = var.service_account_email == "" ? 1 : 0

  project      = var.project_id
  account_id   = "${var.name_prefix}-c8000v-sa-${var.environment}"
  display_name = "C8000V Service Account (${var.environment})"
}

resource "google_project_iam_member" "c8000v_log_writer" {
  count = var.service_account_email == "" ? 1 : 0

  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.c8000v[0].email}"
}

resource "google_project_iam_member" "c8000v_metric_writer" {
  count = var.service_account_email == "" ? 1 : 0

  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.c8000v[0].email}"
}

# -----------------------------------------------------------------------------
# C8000V Compute Instances
# -----------------------------------------------------------------------------

# checkov:skip=CKV_GCP_32:Project-wide SSH keys needed for IOS-XE serial console access
# checkov:skip=CKV_GCP_35:Serial port required for IOS-XE out-of-band troubleshooting
# checkov:skip=CKV_GCP_36:IP forwarding is mandatory for a routing NVA
# checkov:skip=CKV_GCP_39:Cisco C8000V image does not support Shielded VM (vTPM/Secure Boot)
# checkov:skip=CKV_GCP_40:Public IP required as IPsec tunnel source to on-premises
resource "google_compute_instance" "c8000v" {
  for_each = local.instances

  project      = var.project_id
  name         = each.value.name
  zone         = each.value.zone
  machine_type = var.machine_type

  tags = ["c8000v", var.environment]

  labels = merge(var.labels, {
    role     = "network-appliance"
    instance = each.key
  })

  boot_disk {
    initialize_params {
      image = var.image
      size  = var.disk_size_gb
      type  = var.disk_type
    }
  }

  network_interface {
    subnetwork = var.subnet_self_link
    network_ip = each.value.ip

    # External IP required for IPsec tunnel source to on-premises.
    # In production with Dedicated Interconnect / Partner Interconnect,
    # this can be removed and tunnels sourced from the internal IP.
    access_config {
      // Ephemeral public IP
    }
  }

  # Enable IP forwarding — mandatory for a routing appliance
  can_ip_forward = true

  scheduling {
    automatic_restart   = true
    on_host_maintenance = "MIGRATE"
    preemptible         = false
    provisioning_model  = "STANDARD"
  }

  service_account {
    email  = local.sa_email
    scopes = ["cloud-platform"]
  }

  # IOS-XE day-0 configuration injected via instance metadata.
  # The C8000V reads "startup-config" from metadata on first boot.
  metadata = {
    startup-config    = templatefile("${path.module}/templates/ios_xe_bootstrap.tpl", {
      hostname             = each.value.name
      instance_key         = each.key
      local_asn            = var.c8000v_asn
      remote_asn           = var.cloud_router_asn
      cloud_router_peer_ip = var.cloud_router_ip
      local_ip             = each.value.ip
      on_prem_peer_ip      = var.on_prem_peer_ip
      pre_shared_key       = var.ipsec_pre_shared_key
      tunnel_mtu           = var.tunnel_mtu
      tcp_mss              = var.tcp_mss
      advertised_cidrs     = var.advertised_on_prem_cidrs
    })
    serial-port-enable = "true"
  }

  # Ignore changes to metadata items that may be updated externally
  # (e.g., SSH keys managed by OS Login)
  lifecycle {
    ignore_changes = [
      metadata["ssh-keys"],
    ]
  }
}

# -----------------------------------------------------------------------------
# Unmanaged Instance Groups (one per zone, required for ILB backend)
# -----------------------------------------------------------------------------

resource "google_compute_instance_group" "c8000v" {
  for_each = local.instances

  project   = var.project_id
  name      = "${each.value.name}-ig"
  zone      = each.value.zone
  network   = var.vpc_self_link
  instances = [google_compute_instance.c8000v[each.key].self_link]
}
