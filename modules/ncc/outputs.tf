output "hub_id" {
  description = "NCC Hub resource ID."
  value       = google_network_connectivity_hub.main.id
}

output "hub_name" {
  description = "NCC Hub name."
  value       = google_network_connectivity_hub.main.name
}

output "cloud_router_name" {
  description = "Cloud Router name."
  value       = google_compute_router.ncc.name
}

output "cloud_router_self_link" {
  description = "Cloud Router self-link."
  value       = google_compute_router.ncc.self_link
}

output "spoke_ids" {
  description = "Map of NCC spoke IDs."
  value       = { for k, v in google_network_connectivity_spoke.c8000v : k => v.id }
}

output "bgp_peer_names" {
  description = "Map of BGP peer names."
  value       = { for k, v in google_compute_router_peer.c8000v : k => v.name }
}
