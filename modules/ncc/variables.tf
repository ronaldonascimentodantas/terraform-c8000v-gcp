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

variable "vpc_name" {
  description = "Transit VPC name."
  type        = string
}

variable "vpc_self_link" {
  description = "Transit VPC self-link."
  type        = string
}

variable "subnet_self_link" {
  description = "Transit subnet self-link."
  type        = string
}

variable "cloud_router_asn" {
  description = "BGP ASN for the Cloud Router."
  type        = number
}

variable "c8000v_asn" {
  description = "BGP ASN of the C8000V peers."
  type        = number
}

variable "c8000v_instances" {
  description = "Map of C8000V instances for NCC spoke registration."
  type = map(object({
    instance_self_link = string
    ip_address         = string
    zone               = string
  }))
}
