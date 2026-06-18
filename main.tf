terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
  }
}

locals {
  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "aks-cluster"
  })
}

# ---------------------------------------------------------------------------
# AKS Cluster
# ---------------------------------------------------------------------------

resource "azurerm_kubernetes_cluster" "this" {
  name                = var.cluster_name
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = var.cluster_name
  kubernetes_version  = var.kubernetes_version

  default_node_pool {
    name                = "system"
    vm_size             = var.default_node_pool.vm_size
    node_count          = var.default_node_pool.node_count
    min_count           = var.default_node_pool.enable_auto_scaling ? var.default_node_pool.min_count : null
    max_count           = var.default_node_pool.enable_auto_scaling ? var.default_node_pool.max_count : null
    auto_scaling_enabled = var.default_node_pool.enable_auto_scaling
    vnet_subnet_id      = var.vnet_subnet_id

    # System node pool should only run critical system workloads,
    # not application pods -- this keeps the control-plane-adjacent
    # node pool stable and predictable.
    only_critical_addons_enabled = true
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin = var.network_plugin
    # Azure CNI gives pods real VNet IPs, which is required if you
    # need pods to be directly addressable from on-prem/VPN-connected
    # networks. Kubenet is lighter-weight but pods aren't directly
    # routable outside the cluster.
    load_balancer_sku = "standard"
  }

  # Enable Azure AD integration for RBAC, so cluster access can be
  # managed through Azure AD groups rather than static kubeconfig
  # files passed around between engineers.
  azure_active_directory_role_based_access_control {
    azure_rbac_enabled = true
  }

  oms_agent {
    log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id
  }

  tags = local.common_tags

  lifecycle {
    ignore_changes = [
      default_node_pool[0].node_count, # let the autoscaler own this
    ]
  }
}

# ---------------------------------------------------------------------------
# Additional (user) node pools
# ---------------------------------------------------------------------------

resource "azurerm_kubernetes_cluster_node_pool" "additional" {
  for_each = var.additional_node_pools

  name                  = each.key
  kubernetes_cluster_id = azurerm_kubernetes_cluster.this.id
  vm_size               = each.value.vm_size
  node_count            = each.value.node_count
  min_count             = each.value.enable_auto_scaling ? each.value.min_count : null
  max_count             = each.value.enable_auto_scaling ? each.value.max_count : null
  auto_scaling_enabled  = each.value.enable_auto_scaling
  vnet_subnet_id        = var.vnet_subnet_id
  mode                  = "User"

  tags = local.common_tags

  lifecycle {
    ignore_changes = [node_count]
  }
}

# ---------------------------------------------------------------------------
# Log Analytics workspace for cluster monitoring (Container Insights)
# ---------------------------------------------------------------------------

resource "azurerm_log_analytics_workspace" "this" {
  name                = "${var.cluster_name}-logs"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days    = 30

  tags = local.common_tags
}
