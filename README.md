# Private AKS on Azure with Workload Identity, ACR, Key Vault, Storage (Terraform)

This project deploys a cost‑efficient, private‑only AKS cluster into an existing resource group (`rg-demo`) and integrates it with existing ACR (`acrrayendemo`), Key Vault (`kvrayendemo`), and Storage Account (`demorayenstorage`). The application will authenticate via Azure AD Workload Identity and read a Key Vault secret and a blob.

## What gets created
- VNet with two subnets:
  - `snet-aks`: for AKS nodes
  - `snet-private-endpoints`: for Private Endpoints
- Private DNS Zones and links for:
  - `privatelink.vaultcore.azure.net` (Key Vault)
  - `privatelink.blob.core.windows.net` (Storage)
  - AKS API is set to `"System"` (managed by Azure) for private DNS
- Private AKS cluster (private API only) with:
  - System-assigned identity for control plane
  - OIDC + Workload Identity enabled
  - Small system node pool (`Standard_B2s`, 1 node) for cost efficiency
- Private Endpoints for the existing Key Vault and Storage Account
- User-Assigned Managed Identity (UAMI) for workload identity and minimal RBAC:
  - Key Vault Secrets User on the Key Vault
  - Storage Blob Data Reader on the Storage Account
  - AcrPull on the ACR for the AKS kubelet identity

## What is NOT created by Terraform
- Kubernetes Namespace and ServiceAccount were requested to be applied manually. Manifests are provided in `kubernetes/`:
  - `namespace.yaml` (Namespace `demo`)
  - `serviceaccount.yaml` (ServiceAccount `demo` in `demo`)
- The application Deployment/Service manifests are provided as references (`kubernetes/deployment.yaml`, `kubernetes/service.yaml`) but are not applied by Terraform.

## Key design choices
- **Private AKS API**: enforced via `private_cluster_enabled = true` and `private_dns_zone_id = "System"` for simplicity and compliance with recent provider requirements.
- **Workload Identity (OIDC)** over pod-managed identity add-on: modern, simpler permissions, no node-level MSI binding.
- **Least privilege RBAC**:
  - Key Vault Secrets User grants secret get/list without broad vault control
  - Storage Blob Data Reader grants read-only access to blobs
  - AcrPull limited to kubelet identity for image pulls
- **Separate subnets** for AKS and Private Endpoints: avoids policy conflicts and follows networking best practices.
- **Cost efficiency**: small `Standard_B2s` pool, minimal zones/features, and reuse of existing ACR/KV/SA resources.

## Prereqs
- Existing resources in `rg-demo`: ACR `acrrayendemo`, Key Vault `kvrayendemo` (secret `demo`), Storage `demorayenstorage` with container `demo-container` and blob `hello.txt`.
- Terraform >= 1.5, AzureRM provider >= 3.80
- Azure CLI logged in with access to the subscription
- Run Terraform from a network that can reach the private AKS API (e.g., jump box/VPN/peered VNet) once cluster is up and kubectl is needed.

## Deploy steps
1) Build and push the demo image to ACR

```bash
az acr login --name acrrayendemo
docker build -t acrrayendemo.azurecr.io/demo-app:latest ./app
docker push acrrayendemo.azurecr.io/demo-app:latest
```

2) Terraform apply (creates network, AKS, PEs, IAM)

```bash
terraform init -upgrade
terraform apply -auto-approve
```

Outputs include the UAMI client ID. If you use Workload Identity without annotating the SA, set `AZURE_CLIENT_ID` in your pod to that value.

3) Create namespace and ServiceAccount (manual)

```bash
kubectl apply -f kubernetes/namespace.yaml
kubectl apply -f kubernetes/serviceaccount.yaml
```

Ensure these match Terraform variables `kubernetes_namespace=demo` and `kubernetes_service_account=demo` (defaults are already set). If changed, update variables and re-apply Terraform so the federated credential subject matches.

4) (Optional) Deploy the sample app

```bash
kubectl apply -f kubernetes/deployment.yaml
kubectl apply -f kubernetes/service.yaml
kubectl -n demo logs deploy/demo-app -f
```

You should see both the Key Vault secret value and the blob content printed to stdout.

## Troubleshooting
- **Provider schema errors**: stay on AzureRM >= 3.80; this repo uses resource-level `private_cluster_enabled` and `private_dns_zone_id = "System"`.
- **Private DNS zone**: if switching from `"System"` to a custom zone, use the full resource ID in the same region/subscription and link it to the AKS VNet.
- **Private Endpoints**: confirm DNS zone groups are attached and the VNet link exists.
- **Permissions**: if the pod cannot read secret/blob, verify the UAMI role assignments and that the ServiceAccount/namespace names match the federated identity subject.

