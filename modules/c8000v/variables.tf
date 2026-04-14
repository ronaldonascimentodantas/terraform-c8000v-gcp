variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "zones" {
  type = list(string)
}

variable "name_prefix" {
  type = string
}

variable "environment" {
  type = string
}

variable "labels" {
  type    = map(string)
  default = {}
}

# Networking
variable "vpc_self_link" {
  description = "Transit VPC self-link."
  type        = string
}

variable "subnet_self_link" {
  description = "Transit subnet self-link."
  type        = string
}

variable "c8000v_a_ip" {
  description = "Static internal IP for C8000V instance A."
  type        = string
}

variable "c8000v_b_ip" {
  description = "Static internal IP for C8000V instance B."
  type        = string
}

# Compute
variable "machine_type" {
  type    = string
  default = "n2-standard-8"
}

variable "image" {
  type = string
}

variable "disk_size_gb" {
  type    = number
  default = 16
}

variable "disk_type" {
  type    = string
  default = "pd-ssd"
}

# Bootstrap / IOS-XE config
variable "c8000v_asn" {
  type = number
}

variable "cloud_router_asn" {
  type = number
}

variable "cloud_router_ip" {
  type = string
}

variable "on_prem_peer_ip" {
  type = string
}

variable "ipsec_pre_shared_key" {
  type      = string
  sensitive = true
}

variable "tunnel_mtu" {
  type    = number
  default = 1400
}

variable "tcp_mss" {
  type    = number
  default = 1360
}

variable "advertised_on_prem_cidrs" {
  type    = list(string)
  default = []
}

variable "service_account_email" {
  description = "Service account email. If empty, module creates one."
  type        = string
  default     = ""
}
