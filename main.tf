# -----------------------------
# Data: existing Azure resources
# -----------------------------
data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

data "azurerm_container_registry" "acr" {
  name                = var.acr_name
  resource_group_name = data.azurerm_resource_group.rg.name
}

data "azurerm_key_vault" "kv" {
  name                = var.key_vault_name
  resource_group_name = data.azurerm_resource_group.rg.name
}

data "azurerm_storage_account" "sa" {
  name                = var.storage_account_name
  resource_group_name = data.azurerm_resource_group.rg.name
}

data "azurerm_storage_container" "sac" {
  name                 = var.storage_container_name
  storage_account_name = data.azurerm_storage_account.sa.name
}

data "azurerm_storage_blob" "blob" {
  name                   = var.storage_blob_name
  storage_account_name   = data.azurerm_storage_account.sa.name
  storage_container_name = data.azurerm_storage_container.sac.name
}


# -----------------------------
# Module: network (vnet, subnets, private DNS)
# -----------------------------
module "network" {
  source = "./modules/network"

  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  vnet_cidr                    = var.vnet_cidr
  aks_subnet_cidr              = var.aks_subnet_cidr
  private_endpoints_subnet_cidr = var.private_endpoints_subnet_cidr
}

# -----------------------------
# Module: AKS (private cluster, OIDC, WI)
# -----------------------------
module "aks" {
  source = "./modules/aks"

  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  cluster_name                  = var.cluster_name
  kubernetes_version            = var.kubernetes_version
  node_vm_size                  = var.node_vm_size
  node_count                    = var.node_count
  vnet_subnet_id                = module.network.aks_subnet_id
  private_dns_zone_id_for_api   = "System"

  depends_on = [ module.network , module.private_endpoints]
}

module "private_endpoints" {
  source = "./modules/private_endpoints"

  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name

  subnet_id = module.network.private_endpoints_subnet_id

  key_vault_id                 = data.azurerm_key_vault.kv.id
  key_vault_dns_zone_id        = module.network.kv_private_dns_zone_id

  storage_account_id           = data.azurerm_storage_account.sa.id
  storage_blob_dns_zone_id     = module.network.storage_private_dns_zone_id

  depends_on = [ module.network ]
}

module "iam" {
  source = "./modules/iam"

  resource_group_name = data.azurerm_resource_group.rg.name

  # Workload identity
  uami_name                      = var.uami_name
  aks_oidc_issuer_url            = module.aks.oidc_issuer_url
  kubernetes_namespace           = var.kubernetes_namespace
  kubernetes_service_account     = var.kubernetes_service_account

  # Permissions targets
  key_vault_id                   = data.azurerm_key_vault.kv.id
  storage_account_id             = data.azurerm_storage_account.sa.id
  acr_id                         = data.azurerm_container_registry.acr.id
  kubelet_identity_principal_id  = module.aks.kubelet_identity_principal_id

  depends_on = [ module.aks ]
}


