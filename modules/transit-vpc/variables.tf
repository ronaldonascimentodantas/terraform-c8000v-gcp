variable "project_id" {
  description = "GCP project ID."
  type        = string
}

variable "region" {
  description = "GCP region."
  type        = string
}

variable "name_prefix" {
  description = "Resource naming prefix."
  type        = string
}

variable "environment" {
  description = "Environment label."
  type        = string
}

variable "subnet_cidr" {
  description = "CIDR for the transit subnet."
  type        = string
}

variable "labels" {
  description = "Labels applied to all resources."
  type        = map(string)
  default     = {}
}

variable "allowed_ssh_cidrs" {
  description = "CIDR ranges allowed SSH access to C8000V instances."
  type        = list(string)
  default     = []
}

variable "workload_vpc_self_link" {
  description = "Self-link of the workload VPC for peering. Empty to skip."
  type        = string
  default     = ""
}

variable "workload_vpc_name" {
  description = "Name of the workload VPC for peering resource naming."
  type        = string
  default     = "workload"
}
