variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "cluster_name" { type = string }
variable "kubernetes_version" { type = string }
variable "node_vm_size" { type = string }
variable "node_count" { type = number }
variable "vnet_subnet_id" { type = string }
variable "private_dns_zone_id_for_api" { type = string }

