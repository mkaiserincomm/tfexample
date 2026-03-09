output "cluster_id" {
  description = "ID of the AKS cluster"
  value       = module.aks.cluster_id
}

output "cluster_name" {
  description = "Name of the AKS cluster"
  value       = module.aks.cluster_name
}

output "cluster_fqdn" {
  description = "FQDN of the AKS cluster"
  value       = module.aks.cluster_fqdn
}

output "kube_config" {
  description = "Kubernetes configuration for connecting to the cluster"
  value       = module.aks.kube_config
  sensitive   = true
}

output "node_resource_group" {
  description = "The auto-generated resource group which contains the resources for this managed Kubernetes cluster"
  value       = module.aks.node_resource_group
}

output "principal_id" {
  description = "The principal ID of the system assigned identity"
  value       = module.aks.principal_id
}
