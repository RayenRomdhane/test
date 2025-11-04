output "resource_group" {
  value = data.azurerm_resource_group.rg.name
}

output "network" {
  value = {
    vnet_id                      = module.network.vnet_id
    aks_subnet_id                = module.network.aks_subnet_id
    private_endpoints_subnet_id  = module.network.private_endpoints_subnet_id
  }
}

output "aks" {
  value = {
    name         = module.aks.name
    private_fqdn = module.aks.private_fqdn
  }
}

output "aks_oidc_issuer_url" {
  value = module.aks.oidc_issuer_url
}

