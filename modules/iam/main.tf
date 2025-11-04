resource "azurerm_user_assigned_identity" "uami" {
  name                = var.uami_name
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = var.resource_group_name
}

data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

# Federated Identity Credential to bind K8s SA -> UAMI
resource "azurerm_federated_identity_credential" "fic" {
  name                = "fic-${var.kubernetes_namespace}-${var.kubernetes_service_account}"
  resource_group_name = var.resource_group_name
  parent_id           = azurerm_user_assigned_identity.uami.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = var.aks_oidc_issuer_url
  subject             = "system:serviceaccount:${var.kubernetes_namespace}:${var.kubernetes_service_account}"
}

# Least-privilege RBAC role assignments
# Fix 1: Use the correct role - "Key Vault Secrets Officer" or use access policies
data "azurerm_role_definition" "kv_secrets_user" {
  name = "Key Vault Secrets User"
  # Remove the scope parameter for built-in roles
}

resource "azurerm_role_assignment" "kv_secret_get" {
  scope              = var.key_vault_id
  role_definition_name = "Key Vault Secrets User"  # Use name instead of ID
  principal_id       = azurerm_user_assigned_identity.uami.principal_id
  
  # Ensure it's applied before moving on
  skip_service_principal_aad_check = false
}

# Same fix for Storage Blob Data Reader
data "azurerm_role_definition" "blob_reader" {
  name = "Storage Blob Data Reader"
  # Remove the scope parameter
}

resource "azurerm_role_assignment" "blob_read" {
  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Reader"  # Use name instead of ID
  principal_id         = azurerm_user_assigned_identity.uami.principal_id
}

# Same for ACR
resource "azurerm_role_assignment" "acr_pull_assign" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"  # Use name instead of ID
  principal_id         = var.kubelet_identity_principal_id
}
