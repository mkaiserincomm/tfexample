# Basic cluster configuration
cluster_name          = "aks-prod-example2"
location              = "westus2"
resource_group_name   = "rg-aks-prod-example2"
create_resource_group = true
dns_prefix            = "aks-prod-example2"
kubernetes_version    = "1.29.0"

# Default node pool configuration - production sized
default_node_pool = {
  name                = "system"
  node_count          = 5
  vm_size             = "Standard_DS3_v2"
  enable_auto_scaling = true
  min_count           = 3
  max_count           = 10
  os_disk_size_gb     = 256
  availability_zones  = ["1", "2", "3"]
}

# Identity configuration
identity_type = "SystemAssigned"

# Network configuration - different CIDR ranges
network_profile = {
  network_plugin    = "azure"
  network_policy    = "calico"
  dns_service_ip    = "10.1.0.10"
  service_cidr      = "10.1.0.0/16"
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
  Environment = "production"
  Project     = "example2"
  ManagedBy   = "terraform"
  Owner       = "platform-team"
  CostCenter  = "IT-Operations"
}
