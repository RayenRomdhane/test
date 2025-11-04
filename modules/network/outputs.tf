output "vnet_id" { value = azurerm_virtual_network.vnet.id }
output "aks_subnet_id" { value = azurerm_subnet.aks.id }
output "private_endpoints_subnet_id" { value = azurerm_subnet.pe.id }
output "kv_private_dns_zone_id" { value = azurerm_private_dns_zone.kv.id }
output "storage_private_dns_zone_id" { value = azurerm_private_dns_zone.blob.id }
output "aks_private_dns_zone_id" { value = azurerm_private_dns_zone.aks.id }

