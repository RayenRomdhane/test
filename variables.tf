variable "resource_group_name" {
  type        = string
}

variable "acr_name" {
  type        = string
}

variable "key_vault_name" {
  type        = string
}

variable "storage_account_name" {
  type        = string
}

variable "storage_container_name" {
  type        = string
}

variable "storage_blob_name" {
  type        = string
}

variable "cluster_name" {
  type = string
}

variable "kubernetes_version" {
  type = string
}

variable "node_vm_size" {
  type        = string
}

variable "node_count" {
  type        = number
}

variable "vnet_cidr" {
  type = string
}

variable "aks_subnet_cidr" {
  type= string
}

variable "private_endpoints_subnet_cidr" {
  type        = string
}

variable "uami_name" {
  type        = string
}

variable "kubernetes_namespace" {
  type        = string
}

variable "kubernetes_service_account" {
  type        = string
}

variable "image_name" {
  type = string
}

variable "image_tag" {
  type = string
}

variable "key_vault_secret_name" {
  
  type        = string
}

