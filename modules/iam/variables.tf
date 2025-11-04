variable "resource_group_name" { type = string }

variable "uami_name" { type = string }
variable "aks_oidc_issuer_url" { type = string }
variable "kubernetes_namespace" { type = string }
variable "kubernetes_service_account" { type = string }

variable "key_vault_id" { type = string }
variable "storage_account_id" { type = string }
variable "acr_id" { type = string }
variable "kubelet_identity_principal_id" { type = string }

