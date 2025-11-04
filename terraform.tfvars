resource_group_name              = "demo-rg"
acr_name                         = "acrrayendemo"
key_vault_name                   = "kvrayendemo"
storage_account_name             = "demorayenstorage"
storage_container_name           = "demo-container"
storage_blob_name                = "hello.txt"

cluster_name                     = "aks-demo-private"
kubernetes_version               = "1.33.3"
node_vm_size                     = "Standard_B2ms"
node_count                       = 1

vnet_cidr                        = "10.10.0.0/16"
aks_subnet_cidr                  = "10.10.1.0/24"
private_endpoints_subnet_cidr    = "10.10.2.0/24"

uami_name                        = "uami-demo-app"
kubernetes_namespace             = "demo"
kubernetes_service_account       = "demo"

image_name                       = "demo-app"
image_tag                        = "latest"

key_vault_secret_name            = "demo"

