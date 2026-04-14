output "vpc_id" {
  description = "Transit VPC ID."
  value       = google_compute_network.transit.id
}

output "vpc_self_link" {
  description = "Transit VPC self-link."
  value       = google_compute_network.transit.self_link
}

output "vpc_name" {
  description = "Transit VPC name."
  value       = google_compute_network.transit.name
}

output "subnet_self_link" {
  description = "Transit subnet self-link."
  value       = google_compute_subnetwork.transit.self_link
}

output "subnet_name" {
  description = "Transit subnet name."
  value       = google_compute_subnetwork.transit.name
}

output "subnet_cidr" {
  description = "Transit subnet CIDR."
  value       = google_compute_subnetwork.transit.ip_cidr_range
}
