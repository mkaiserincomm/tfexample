variable "cluster_name" {
  description = "Name of the AKS cluster"
  type        = string
}

variable "location" {
  description = "Azure region where the AKS cluster will be deployed"
  type        = string
  
  validation {
    condition     = contains(["eastus", "westus"], var.location)
    error_message = "Location must be either 'eastus' or 'westus'."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "create_resource_group" {
  description = "Whether to create a new resource group or use an existing one"
  type        = bool
  default     = true
}

variable "dns_prefix" {
  description = "DNS prefix for the AKS cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version to use for the AKS cluster"
  type        = string
  default     = "1.28.0"
}

variable "default_node_pool" {
  description = "Configuration for the default node pool"
  type = object({
    name                = string
    node_count          = number
    vm_size             = string
    enable_auto_scaling = bool
    min_count           = number
    max_count           = number
    os_disk_size_gb     = number
    availability_zones  = list(string)
  })
}

variable "identity_type" {
  description = "Type of identity to use for the AKS cluster (SystemAssigned or UserAssigned)"
  type        = string
  default     = "SystemAssigned"
}

variable "identity_ids" {
  description = "List of user assigned identity IDs (required if identity_type is UserAssigned)"
  type        = list(string)
  default     = []
}

variable "network_profile" {
  description = "Network configuration for the AKS cluster"
  type = object({
    network_plugin    = string
    network_policy    = string
    dns_service_ip    = string
    service_cidr      = string
    load_balancer_sku = string
  })
}

variable "vnet_subnet_id" {
  description = "ID of the subnet where AKS nodes will be deployed"
  type        = string
  default     = null
}

variable "enable_azure_ad_rbac" {
  description = "Enable Azure AD integration for RBAC"
  type        = bool
  default     = false
}

variable "azure_rbac_enabled" {
  description = "Enable Azure RBAC for Kubernetes authorization"
  type        = bool
  default     = false
}

variable "admin_group_object_ids" {
  description = "List of Azure AD group object IDs that will have admin access to the cluster"
  type        = list(string)
  default     = []
}

variable "rbac_enabled" {
  description = "Enable Kubernetes RBAC"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

variable "git_tag" {
  description = "Git-related tag value (e.g., 'plan' or timestamped release tag)"
  type        = string
  default     = ""
}

variable "git_user" {
  description = "Git user that triggered the deployment"
  type        = string
  default     = ""
}
