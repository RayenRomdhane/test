resource "azurerm_kubernetes_cluster" "aks" {
  name                = var.cluster_name
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = "${var.cluster_name}-dns"

  kubernetes_version = var.kubernetes_version


  default_node_pool {
    name                = "system"
    vm_size             = var.node_vm_size
    node_count          = var.node_count
    type                = "VirtualMachineScaleSets"
    only_critical_addons_enabled = true
    vnet_subnet_id      = var.vnet_subnet_id
    os_disk_size_gb     = 64
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin   = "azure"
    load_balancer_sku = "standard"
    outbound_type    = "loadBalancer"
  }

  oidc_issuer_enabled       = true
  workload_identity_enabled = true
}


