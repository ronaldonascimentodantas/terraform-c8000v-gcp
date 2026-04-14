# =============================================================================
# Root Outputs
# =============================================================================

# Transit VPC
output "transit_vpc_id" {
  description = "Transit VPC ID."
  value       = module.transit_vpc.vpc_id
}

output "transit_vpc_self_link" {
  description = "Transit VPC self-link."
  value       = module.transit_vpc.vpc_self_link
}

output "transit_subnet_cidr" {
  description = "Transit subnet CIDR."
  value       = var.transit_vpc_cidr
}

# C8000V
output "c8000v_instance_ips" {
  description = "Internal IP addresses of the C8000V HA pair."
  value = {
    a = local.c8000v_a_ip
    b = local.c8000v_b_ip
  }
}

output "c8000v_external_ips" {
  description = "External (ephemeral) IPs of C8000V for IPsec tunnel source. Empty if no external IP."
  value       = module.c8000v.external_ips
}

# NCC
output "ncc_hub_id" {
  description = "NCC Hub resource ID."
  value       = module.ncc.hub_id
}

output "cloud_router_name" {
  description = "Cloud Router name for NCC peering."
  value       = module.ncc.cloud_router_name
}

# ILB
output "ilb_ip_address" {
  description = "ILB forwarding rule IP — use as next-hop for on-prem routes in workload VPC."
  value       = module.ilb.ip_address
}

# Operational
output "bgp_summary" {
  description = "BGP peering summary for operational reference."
  value = {
    c8000v_asn       = var.c8000v_asn
    cloud_router_asn = var.cloud_router_asn
    peer_a_ip        = local.c8000v_a_ip
    peer_b_ip        = local.c8000v_b_ip
    cloud_router_ip  = local.cloud_router_ip
  }
}
