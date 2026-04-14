# -----------------------------------------------------------------------------
# Project & Region
# -----------------------------------------------------------------------------

variable "project_id" {
  description = "GCP project ID where all resources will be created."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be a valid GCP project ID (6-30 lowercase alphanumeric + hyphens)."
  }
}

variable "region" {
  description = "GCP region for all regional resources."
  type        = string
  default     = "us-central1"
}

variable "zones" {
  description = "List of exactly 2 GCP zones for HA deployment. Must be in the same region."
  type        = list(string)
  default     = ["us-central1-a", "us-central1-b"]

  validation {
    condition     = length(var.zones) == 2
    error_message = "Exactly 2 zones are required for HA deployment."
  }
}

# -----------------------------------------------------------------------------
# Environment & Naming
# -----------------------------------------------------------------------------

variable "environment" {
  description = "Environment label (dev, staging, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "name_prefix" {
  description = "Prefix applied to all resource names for namespacing."
  type        = string
  default     = "hybrid"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.name_prefix))
    error_message = "name_prefix must be lowercase alphanumeric with hyphens, 2-21 chars."
  }
}

# -----------------------------------------------------------------------------
# Transit VPC
# -----------------------------------------------------------------------------

variable "transit_vpc_cidr" {
  description = "Primary CIDR for the transit VPC subnet where C8000V instances reside."
  type        = string
  default     = "10.10.1.0/24"

  validation {
    condition     = can(cidrhost(var.transit_vpc_cidr, 0))
    error_message = "transit_vpc_cidr must be a valid CIDR block."
  }
}

# -----------------------------------------------------------------------------
# Workload VPC (for peering)
# -----------------------------------------------------------------------------

variable "workload_vpc_self_link" {
  description = "Self-link of the existing workload VPC to peer with the transit VPC. Empty string to skip peering."
  type        = string
  default     = ""
}

variable "workload_vpc_name" {
  description = "Name of the workload VPC (used in peering resource naming)."
  type        = string
  default     = "workload"
}

# -----------------------------------------------------------------------------
# C8000V Configuration
# -----------------------------------------------------------------------------

variable "c8000v_machine_type" {
  description = "GCE machine type for C8000V instances. Minimum n2-standard-4 for production."
  type        = string
  default     = "n2-standard-8"

  validation {
    condition     = can(regex("^(n2|c2|c2d|n2d)-standard-(4|8|16|32)$", var.c8000v_machine_type))
    error_message = "c8000v_machine_type must be a compute-optimized type with at least 4 vCPUs (n2-standard-4 or higher)."
  }
}

variable "c8000v_image" {
  description = "C8000V boot disk image. Use Marketplace image or custom image self-link."
  type        = string
  default     = "projects/cisco-public/global/images/family/cisco-c8k-177"
}

variable "c8000v_disk_size_gb" {
  description = "Boot disk size in GB for C8000V instances."
  type        = number
  default     = 16

  validation {
    condition     = var.c8000v_disk_size_gb >= 16 && var.c8000v_disk_size_gb <= 256
    error_message = "c8000v_disk_size_gb must be between 16 and 256."
  }
}

variable "c8000v_disk_type" {
  description = "Boot disk type for C8000V instances."
  type        = string
  default     = "pd-ssd"

  validation {
    condition     = contains(["pd-ssd", "pd-balanced", "pd-standard"], var.c8000v_disk_type)
    error_message = "c8000v_disk_type must be one of: pd-ssd, pd-balanced, pd-standard."
  }
}

# -----------------------------------------------------------------------------
# BGP / NCC
# -----------------------------------------------------------------------------

variable "c8000v_asn" {
  description = "BGP ASN for the C8000V routers (private range: 64512-65534 or 4200000000-4294967294)."
  type        = number
  default     = 65001

  validation {
    condition     = (var.c8000v_asn >= 64512 && var.c8000v_asn <= 65534) || (var.c8000v_asn >= 4200000000 && var.c8000v_asn <= 4294967294)
    error_message = "c8000v_asn must be a valid private ASN (64512-65534 or 4200000000-4294967294)."
  }
}

variable "cloud_router_asn" {
  description = "BGP ASN for the GCP Cloud Router (NCC Hub). Must differ from c8000v_asn."
  type        = number
  default     = 65002

  validation {
    condition     = (var.cloud_router_asn >= 64512 && var.cloud_router_asn <= 65534) || (var.cloud_router_asn >= 4200000000 && var.cloud_router_asn <= 4294967294)
    error_message = "cloud_router_asn must be a valid private ASN."
  }
}

variable "advertised_on_prem_cidrs" {
  description = "On-premises CIDR blocks that the C8000V will advertise to GCP via eBGP."
  type        = list(string)
  default     = ["172.16.0.0/12", "10.0.0.0/8"]
}

# -----------------------------------------------------------------------------
# IPsec / Tunnel
# -----------------------------------------------------------------------------

variable "on_prem_peer_ip" {
  description = "Public IP address of the on-premises VPN headend / SD-WAN edge."
  type        = string

  validation {
    condition     = can(regex("^(?:[0-9]{1,3}\\.){3}[0-9]{1,3}$", var.on_prem_peer_ip))
    error_message = "on_prem_peer_ip must be a valid IPv4 address."
  }
}

variable "ipsec_pre_shared_key" {
  description = "IPsec pre-shared key. Use a Secret Manager reference in production."
  type        = string
  sensitive   = true
}

variable "tunnel_mtu" {
  description = "MTU for GRE/IPsec tunnel interfaces on the C8000V."
  type        = number
  default     = 1400

  validation {
    condition     = var.tunnel_mtu >= 1200 && var.tunnel_mtu <= 1460
    error_message = "tunnel_mtu must be between 1200 and 1460."
  }
}

variable "tcp_mss" {
  description = "TCP MSS clamping value for tunnel interfaces."
  type        = number
  default     = 1360

  validation {
    condition     = var.tcp_mss >= 1160 && var.tcp_mss <= 1420
    error_message = "tcp_mss must be between 1160 and 1420."
  }
}

# -----------------------------------------------------------------------------
# ILB Health Check
# -----------------------------------------------------------------------------

variable "health_check_port" {
  description = "TCP port for ILB health check probes against C8000V."
  type        = number
  default     = 22

  validation {
    condition     = var.health_check_port >= 1 && var.health_check_port <= 65535
    error_message = "health_check_port must be a valid TCP port."
  }
}

# -----------------------------------------------------------------------------
# Network Tags & Labels
# -----------------------------------------------------------------------------

variable "labels" {
  description = "Labels applied to all resources."
  type        = map(string)
  default     = {}
}

variable "allowed_ssh_cidrs" {
  description = "CIDR ranges allowed to SSH into C8000V for management. Restrict in production."
  type        = list(string)
  default     = []
}
