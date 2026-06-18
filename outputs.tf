output "cluster_id" {
  description = "AKS cluster resource ID"
  value       = azurerm_kubernetes_cluster.this.id
}

output "cluster_fqdn" {
  description = "Fully qualified domain name of the AKS cluster API server"
  value       = azurerm_kubernetes_cluster.this.fqdn
}

output "kube_config_raw" {
  description = "Raw kubeconfig for cluster access (sensitive)"
  value       = azurerm_kubernetes_cluster.this.kube_config_raw
  sensitive   = true
}

output "cluster_identity_principal_id" {
  description = "Principal ID of the AKS system-assigned managed identity, used for granting access to other Azure resources (e.g. Key Vault, ACR)"
  value       = azurerm_kubernetes_cluster.this.identity[0].principal_id
}

output "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID used for Container Insights"
  value       = azurerm_log_analytics_workspace.this.id
}
