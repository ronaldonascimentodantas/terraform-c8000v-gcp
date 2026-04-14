output "instance_self_links" {
  description = "Map of C8000V instance self-links keyed by instance ID (a, b)."
  value       = { for k, v in google_compute_instance.c8000v : k => v.self_link }
}

output "instance_names" {
  description = "Map of C8000V instance names."
  value       = { for k, v in google_compute_instance.c8000v : k => v.name }
}

output "internal_ips" {
  description = "Map of C8000V internal IPs."
  value = {
    a = var.c8000v_a_ip
    b = var.c8000v_b_ip
  }
}

output "external_ips" {
  description = "Map of C8000V external (NAT) IPs."
  value       = { for k, v in google_compute_instance.c8000v : k => v.network_interface[0].access_config[0].nat_ip }
}

output "instance_groups" {
  description = "Map of unmanaged instance group self-links for ILB backend."
  value       = { for k, v in google_compute_instance_group.c8000v : k => v.self_link }
}

output "service_account_email" {
  description = "Service account email used by C8000V instances."
  value       = local.sa_email
}
