module "aks" {
  source = "../modules/aks"

  cluster_name           = var.cluster_name
  location               = var.location
  resource_group_name    = var.resource_group_name
  create_resource_group  = var.create_resource_group
  dns_prefix             = var.dns_prefix
  kubernetes_version     = var.kubernetes_version
  default_node_pool      = var.default_node_pool
  identity_type          = var.identity_type
  network_profile        = var.network_profile
  vnet_subnet_id         = var.vnet_subnet_id
  enable_azure_ad_rbac   = var.enable_azure_ad_rbac
  azure_rbac_enabled     = var.azure_rbac_enabled
  admin_group_object_ids = var.admin_group_object_ids
  rbac_enabled           = var.rbac_enabled
  tags                   = var.tags
  git_tag                = var.git_tag
  git_user               = var.git_user
}
