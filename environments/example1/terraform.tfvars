# Basic cluster configuration
cluster_name          = "aks-dev-example1"
location              = "eastus"
resource_group_name   = "rg-aks-dev-example1"
create_resource_group = true
dns_prefix            = "aks-dev-example1"
kubernetes_version    = "1.28.0"

# Default node pool configuration
default_node_pool = {
  name                = "system"
  node_count          = 3
  vm_size             = "Standard_DS2_v2"
  enable_auto_scaling = true
  min_count           = 2
  max_count           = 5
  os_disk_size_gb     = 128
  availability_zones  = ["1", "2", "3"]
}

# Identity configuration
identity_type = "SystemAssigned"

# Network configuration
network_profile = {
  network_plugin    = "azure"
  network_policy    = "azure"
  dns_service_ip    = "10.0.0.10"
  service_cidr      = "10.0.0.0/16"
  load_balancer_sku = "standard"
}

vnet_subnet_id = null

# RBAC configuration
enable_azure_ad_rbac   = true
azure_rbac_enabled     = true
admin_group_object_ids = []
rbac_enabled           = true

# Tags
tags = {
  Environment = "development"
  Project     = "example1"
  ManagedBy   = "terraform"
  Owner       = "devops-team"
}
