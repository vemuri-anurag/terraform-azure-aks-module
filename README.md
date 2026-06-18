# Terraform Azure AKS Cluster Module

A reusable Terraform module for provisioning a production-ready Azure Kubernetes Service (AKS) cluster, with Azure AD-backed RBAC, Container Insights monitoring, and support for multiple node pools.

## Why this module exists

This reflects the same module design philosophy as the [AWS EKS module](https://github.com/vemuri-anurag/terraform-aws-eks-module) in my other repositories, applied to Azure. I built and maintained Azure infrastructure end-to-end as a Cloud/DevOps Engineer at GCS, including AKS, networking, and IaC migration work, and this module captures the same core patterns I used there, simplified into a shareable example.

A few Azure-specific design choices worth calling out:

- **System node pool is isolated from application workloads** via `only_critical_addons_enabled = true`. This keeps the node pool that AKS itself depends on stable and predictable, separate from the unpredictable resource demands of application pods, which run on the separate user node pools instead.
- **Azure AD RBAC is enabled by default**, not local Kubernetes RBAC alone. This means cluster access can be managed through Azure AD groups and existing organisational identity, rather than distributing static kubeconfig files between engineers, which is both more secure and far easier to audit and revoke.
- **Azure CNI is the default network plugin**, not kubenet. Azure CNI assigns pods real, routable VNet IP addresses, which matters in hybrid environments where on-prem or VPN-connected systems need to talk directly to pods. Kubenet is lighter-weight but pods aren't directly addressable outside the cluster, a trade-off worth understanding rather than defaulting blindly.
- **Container Insights (via Log Analytics) is wired in from creation**, not added later. Observability being available from day one, rather than retrofitted after the first production incident, is a principle I apply consistently across cloud providers.
- **`node_count` is excluded from Terraform's change tracking** on both the system and user node pools, for the same reason as the EKS module: once autoscaling is enabled, the autoscaler and Terraform will otherwise fight over what the "correct" node count is on every plan/apply cycle.

## Usage

```hcl
module "aks_cluster" {
  source = "git::https://github.com/vemuri-anurag/terraform-azure-aks-module.git"

  cluster_name         = "production-platform"
  resource_group_name  = "platform-rg"
  location             = "uksouth"
  environment          = "production"
  vnet_subnet_id        = "/subscriptions/xxxx/resourceGroups/.../subnets/aks-subnet"

  additional_node_pools = {
    workloads = {
      vm_size             = "Standard_D4s_v5"
      node_count          = 3
      min_count           = 2
      max_count           = 10
      enable_auto_scaling = true
    }
  }
}
```

## What this doesn't cover (by design)

This omits Azure Container Registry (ACR) integration, Key Vault CSI driver setup for secrets, and Azure Policy add-on configuration, all of which I'd add in a real production setup but which would add length here without changing the core cluster provisioning patterns this example is meant to demonstrate.

## Requirements

- Terraform >= 1.6.0
- AzureRM provider ~> 3.90
