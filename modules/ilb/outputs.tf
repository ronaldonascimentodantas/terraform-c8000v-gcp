output "ip_address" {
  description = "ILB forwarding rule IP address — use as next-hop for routes to on-premises."
  value       = google_compute_forwarding_rule.c8000v.ip_address
}

output "forwarding_rule_self_link" {
  description = "ILB forwarding rule self-link."
  value       = google_compute_forwarding_rule.c8000v.self_link
}

output "forwarding_rule_name" {
  description = "ILB forwarding rule name."
  value       = google_compute_forwarding_rule.c8000v.name
}

output "backend_service_self_link" {
  description = "Backend service self-link."
  value       = google_compute_region_backend_service.c8000v.self_link
}

output "health_check_self_link" {
  description = "Health check self-link."
  value       = google_compute_health_check.c8000v.self_link
}
