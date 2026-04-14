variable "project_id" {
  type = string
}

variable "region" {
  type = string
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

variable "vpc_self_link" {
  description = "Transit VPC self-link."
  type        = string
}

variable "subnet_self_link" {
  description = "Transit subnet self-link."
  type        = string
}

variable "instance_groups" {
  description = "Map of C8000V unmanaged instance group self-links."
  type        = map(string)
}

variable "health_check_port" {
  description = "TCP port for health check probes."
  type        = number
  default     = 22
}
