# Terraform Infrastructure Architecture - Step-by-Step Creation

## Phase 1: Discovery and Data Source References
• Read existing Azure Resource Group: `rg-demo`
• Read existing Azure Container Registry: `acrrayendemo`
• Read existing Azure Key Vault: `kvrayendemo`
• Read existing Storage Account: `demorayenstorage`
• Read existing Storage Container: `demo-container`
• Read existing Storage Blob: `hello.txt`
• Extract resource group location for all subsequent resources

## Phase 2: Network Foundation (Module: network)
• Create Virtual Network `vnet-aks-private`
  - Address space: `10.10.0.0/16`
  - Location: same as resource group
  - Resource group: `rg-demo`

• Create AKS Subnet `snet-aks`
  - CIDR: `10.10.1.0/24`
  - Parent: `vnet-aks-private`
  - Purpose: hosts AKS node pools

• Create Private Endpoints Subnet `snet-private-endpoints`
  - CIDR: `10.10.2.0/24`
  - Parent: `vnet-aks-private`
  - Private endpoint network policies: Disabled
  - Purpose: hosts private endpoints for Key Vault and Storage

• Create Private DNS Zone for Key Vault
  - Name: `privatelink.vaultcore.azure.net`
  - Resource group: `rg-demo`

• Create Private DNS Zone for Storage Blob
  - Name: `privatelink.blob.core.windows.net`
  - Resource group: `rg-demo`

• Create Private DNS Zone for AKS API (backup, not used with System mode)
  - Name: `privatelink.{location}.azmk8s.io`
  - Resource group: `rg-demo`

• Link Key Vault DNS Zone to VNet
  - DNS zone: `privatelink.vaultcore.azure.net`
  - VNet: `vnet-aks-private`
  - Enables automatic DNS resolution within VNet

• Link Storage Blob DNS Zone to VNet
  - DNS zone: `privatelink.blob.core.windows.net`
  - VNet: `vnet-aks-private`
  - Enables automatic DNS resolution within VNet

• Link AKS DNS Zone to VNet
  - DNS zone: `privatelink.{location}.azmk8s.io`
  - VNet: `vnet-aks-private`
  - Note: AKS uses System-managed DNS zone, this is backup

## Phase 3: Private Endpoints (Module: private_endpoints)
• Create Private Endpoint for Key Vault
  - Name: `pe-keyvault`
  - Subnet: `snet-private-endpoints`
  - Private service connection: connects to existing `kvrayendemo`
  - Subresource: `vault`
  - DNS zone group: links to `privatelink.vaultcore.azure.net`
  - Result: Key Vault accessible only via private IP within VNet

• Create Private Endpoint for Storage Blob
  - Name: `pe-blob`
  - Subnet: `snet-private-endpoints`
  - Private service connection: connects to existing `demorayenstorage`
  - Subresource: `blob`
  - DNS zone group: links to `privatelink.blob.core.windows.net`
  - Result: Storage blob accessible only via private IP within VNet

## Phase 4: AKS Cluster (Module: aks)
• Create AKS Cluster `aks-demo-private`
  - Location: same as resource group
  - Resource group: `rg-demo`
  - DNS prefix: `aks-demo-private-dns`
  - Kubernetes version: `1.29.7`

• Configure System-Assigned Identity
  - Type: SystemAssigned
  - Purpose: control plane identity for Azure API calls
  - Justification: Chose SystemAssigned over User-Assigned because it's automatically managed by Azure, reduces operational overhead, and is sufficient for control plane operations. The kubelet identity (also system-assigned) will be used separately for ACR pull, keeping concerns separated.

• Create Default Node Pool `system`
  - VM size: `Standard_B2s` (cost-efficient)
  - Node count: `1`
  - Type: VirtualMachineScaleSets
  - Subnet: `snet-aks`
  - Only critical addons enabled: true
  - OS disk size: 64 GB
  - Justification: Selected Standard_B2s (2 vCPU, 4GB RAM) for cost optimization in demo environment. Single node is sufficient for testing. Set `only_critical_addons_enabled = true` to reserve this pool for system pods, allowing future user node pools to be added without disrupting system components. VirtualMachineScaleSets provides better scaling and management compared to AvailabilitySet.

• Configure Network Profile
  - Network plugin: `azure` (Azure CNI)
  - Load balancer SKU: `standard`
  - Outbound type: `loadBalancer`
  - Result: pods get private IPs from VNet subnet
  - Justification: Chose Azure CNI over kubenet because pods need direct VNet connectivity for private endpoints to work seamlessly. Azure CNI assigns real VNet IPs to pods, enabling native private endpoint resolution without NAT complications. Standard load balancer is required for private clusters and provides better features than Basic SKU.

• Enable Private Cluster
  - Private cluster enabled: `true`
  - Private DNS zone: `System` (Azure-managed)
  - Result: API server accessible only from VNet or authorized networks
  - Justification: Set private DNS zone to "System" instead of custom zone ID to avoid provider schema issues and reduce complexity. Azure automatically manages the zone lifecycle, ensuring it's correctly linked to the VNet. This eliminates the need for manual zone management and region/subscription matching requirements. The custom zone created in network module serves as backup but isn't required.

• Enable OIDC Issuer
  - OIDC issuer enabled: `true`
  - Purpose: enables workload identity federation

• Enable Workload Identity
  - Workload identity enabled: `true`
  - Purpose: allows pods to authenticate using Azure AD

• Extract OIDC Issuer URL
  - Output: used by IAM module for federated identity credential

• Extract Kubelet Identity Principal ID
  - Output: used by IAM module for ACR pull permissions

• Extract Kube Config (sensitive)
  - Host, client certificate, client key, cluster CA certificate
  - Purpose: for kubectl access (requires network connectivity to private API)

## Phase 5: Identity and Access Management (Module: iam)
• Create User-Assigned Managed Identity
  - Name: `uami-demo-app`
  - Location: same as resource group
  - Resource group: `rg-demo`
  - Purpose: workload identity for application pods
  - Justification: Chose User-Assigned over System-Assigned for workload identity because it's reusable across multiple pods/namespaces, can be created before AKS, and provides better lifecycle management. The identity exists independently of pods, making it easier to update permissions without redeploying workloads. This aligns with Azure AD Workload Identity best practices.

• Create Federated Identity Credential
  - Name: `fic-demo-demo`
  - Parent: User-Assigned Managed Identity
  - Issuer: AKS OIDC issuer URL
  - Subject: `system:serviceaccount:demo:demo`
  - Audience: `api://AzureADTokenExchange`
  - Purpose: binds Kubernetes ServiceAccount to Azure Managed Identity
  - Justification: Federated identity credential eliminates the need for service principal secrets or certificates. The subject string format `system:serviceaccount:namespace:name` must exactly match the Kubernetes ServiceAccount that will be created later. This approach enables zero-secret authentication where pods exchange Kubernetes service account tokens for Azure AD tokens automatically, following OAuth 2.0 token exchange protocol.

• Assign Key Vault Secrets User Role
  - Scope: existing Key Vault `kvrayendemo`
  - Role: `Key Vault Secrets User`
  - Principal: User-Assigned Managed Identity
  - Permissions: get/list secrets, read secret metadata
  - Purpose: allows application to read Key Vault secret `demo`
  - Justification: Selected "Key Vault Secrets User" over broader roles like "Key Vault Secrets Officer" or Key Vault access policies because it follows least-privilege principle. This role grants only read permissions (get/list) without ability to create, update, or delete secrets. More restrictive than access policies, ensuring the application can only retrieve secret values, not modify Key Vault configuration.

• Assign Storage Blob Data Reader Role
  - Scope: existing Storage Account `demorayenstorage`
  - Role: `Storage Blob Data Reader`
  - Principal: User-Assigned Managed Identity
  - Permissions: read blob content and metadata
  - Purpose: allows application to read blob `hello.txt` from container `demo-container`
  - Justification: Chose "Storage Blob Data Reader" instead of "Storage Blob Data Contributor" or "Storage Account Contributor" to enforce read-only access. This role provides just enough permissions to read blob content and properties without ability to write, delete, or manage containers. Scoped to the specific storage account rather than subscription-level, further limiting blast radius.

• Assign AcrPull Role
  - Scope: existing ACR `acrrayendemo`
  - Role: `AcrPull`
  - Principal: AKS kubelet identity (system-assigned)
  - Permissions: pull container images
  - Purpose: allows AKS nodes to pull images from ACR without additional authentication
  - Justification: Assigned AcrPull to the kubelet identity (not the workload identity) because image pulling happens at node level during pod startup, before the application pod runs. This separates node-level operations from application-level permissions. The kubelet identity is automatically created by AKS and is the standard way to grant ACR access without managing admin credentials or service principal secrets. This avoids the need to configure ACR admin or create additional service principals.

• Output Managed Identity Client ID
  - Purpose: reference for Kubernetes ServiceAccount annotation (if needed)

## Phase 6: Post-Terraform Deployment (Manual Steps)
• Create Kubernetes Namespace `demo`
  - Applied via: `kubectl apply -f kubernetes/namespace.yaml`
  - Purpose: isolates application resources

• Create Kubernetes ServiceAccount `demo`
  - Namespace: `demo`
  - Label: `azure.workload.identity/use: "true"`
  - Applied via: `kubectl apply -f kubernetes/serviceaccount.yaml`
  - Purpose: enables workload identity for pods
  - Note: name must match federated identity credential subject

• Build and Push Application Container Image
  - Build: `docker build -t acrrayendemo.azurecr.io/demo-app:latest ./app`
  - Push: `docker push acrrayendemo.azurecr.io/demo-app:latest`
  - ACR: `acrrayendemo` (existing)
  - Purpose: application code that reads Key Vault secret and Storage blob

• Deploy Application Deployment (Optional)
  - Applied via: `kubectl apply -f kubernetes/deployment.yaml`
  - Namespace: `demo`
  - ServiceAccount: `demo`
  - Image: `acrrayendemo.azurecr.io/demo-app:latest`
  - Environment variables: Key Vault name, secret name, Storage account/container/blob names
  - Purpose: runs application that authenticates via workload identity

• Deploy Application Service (Optional)
  - Applied via: `kubectl apply -f kubernetes/service.yaml`
  - Namespace: `demo`
  - Type: ClusterIP
  - Purpose: exposes application internally (if needed)

## Architecture Summary
• Network Isolation: All resources communicate via private endpoints within VNet
• Security: Private AKS API, no public ingress, workload identity for zero-secret authentication
• Least Privilege: Minimal RBAC roles (Key Vault Secrets User, Storage Blob Data Reader, AcrPull)
• Cost Efficiency: Small node pool, Standard_B2s VMs, single node, reuse of existing resources
• Modularity: Separate Terraform modules for network, AKS, private endpoints, and IAM
• Dependency Flow: Network → Private Endpoints → AKS → IAM (with AKS OIDC issuer dependency)

