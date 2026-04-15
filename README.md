# Azure Kubernetes Service (AKS) Terraform Module

This Terraform project provides a reusable module for deploying Azure Kubernetes Service (AKS) clusters with example configurations.

## Project Structure

```
.
├── modules/
│   └── aks/                    # AKS module
│       ├── main.tf             # Main AKS resources
│       ├── variables.tf        # Module input variables
│       └── outputs.tf          # Module outputs
└── environments/
    ├── main.tf                 # Shared environment stack (module usage)
    ├── variables.tf            # Shared environment variables
    ├── outputs.tf              # Shared outputs
    ├── provider.tf             # Shared provider/backend config
    ├── example1/
    │   └── terraform.tfvars    # Environment-specific values only
    └── example2/
        └── terraform.tfvars    # Environment-specific values only
```

## Module Features

The AKS module supports:

- **Resource Group Management**: Create new or use existing resource groups
- **Node Pool Configuration**: Customizable default node pool with auto-scaling
- **Identity**: System-assigned or user-assigned managed identities
- **Networking**: Azure CNI with configurable network policies
- **RBAC**: Azure AD integration and Kubernetes RBAC
- **High Availability**: Multi-zone deployment support
- **Tagging**: Resource tagging for cost management and organization

## Usage

### Example 1 (Development Environment)

Run from the shared environments directory:

```bash
cd environments
terraform init
terraform plan -var-file=example1/terraform.tfvars
terraform apply -var-file=example1/terraform.tfvars
```

This creates a development AKS cluster with:
- 3-node default pool (auto-scaling 2-5)
- Standard_DS2_v2 VMs
- Kubernetes 1.28.0
- Azure CNI with Azure Network Policy
- System-assigned identity

### Example 2 (Production Environment)

Run from the shared environments directory:

```bash
cd environments
terraform init
terraform plan -var-file=example2/terraform.tfvars
terraform apply -var-file=example2/terraform.tfvars
```

This creates a production AKS cluster with:
- 5-node default pool (auto-scaling 3-10)
- Standard_DS3_v2 VMs (larger)
- Kubernetes 1.29.0
- Azure CNI with Calico Network Policy
- System-assigned identity

## Module Variables

Key variables for the AKS module:

| Variable | Type | Description | Required | Validation |
|----------|------|-------------|----------|------------|
| `cluster_name` | string | Name of the AKS cluster | Yes | - |
| `location` | string | Azure region | Yes | Must be `eastus` or `westus` |
| `resource_group_name` | string | Resource group name | Yes | - |
| `dns_prefix` | string | DNS prefix for cluster | Yes | - |
| `kubernetes_version` | string | Kubernetes version | Yes | - |
| `default_node_pool` | object | Node pool configuration | Yes | - |
| `network_profile` | object | Network configuration | Yes | - |
| `identity_type` | string | Identity type (SystemAssigned/UserAssigned) | Yes | - |
| `enable_azure_ad_rbac` | bool | Enable Azure AD RBAC | Yes | - |
| `tags` | map(string) | Resource tags | Yes | - |
| `git_tag` | string | Git/release tag (auto-populated by pipeline) | No | - |
| `git_user` | string | Git user who triggered deployment (auto-populated by pipeline) | No | - |

**Note:** The `location` validation is an example of enforcing business rules through Terraform validators. Additional validation rules should be added to other variables as required by your organization's policies and compliance requirements.

**Deployment Tracking:** The `git_tag` and `git_user` variables are automatically populated by the Azure DevOps pipeline during plan and apply operations. These values are merged into the resource tags for complete audit trail and deployment tracking. Manual values can be overridden if needed by passing `-var` flags to terraform.

## Outputs

The module provides the following outputs:

- `cluster_id` - AKS cluster ID
- `cluster_name` - AKS cluster name
- `cluster_fqdn` - AKS cluster FQDN
- `kube_config` - Kubernetes configuration (sensitive)
- `node_resource_group` - Auto-generated node resource group
- `principal_id` - System-assigned identity principal ID

## Prerequisites

- Terraform >= 1.0
- Azure CLI configured
- Azure subscription with appropriate permissions
- AzureRM provider ~> 3.0

## Retrieving Kubernetes Config

After deployment, get the cluster credentials:

```bash
az aks get-credentials --resource-group <resource-group-name> --name <cluster-name>
```

Or use the Terraform output:

```bash
terraform output -raw kube_config > ~/.kube/config
```

## Customization

To customize for your environment:

1. Copy one of the example directories under `environments/`
2. Modify only the `terraform.tfvars` file with your values

### Adding Variable Validations

The module includes validation rules to enforce business requirements. For example, the `location` variable is restricted to `eastus` or `westus`:

```hcl
variable "location" {
  description = "Azure region where the AKS cluster will be deployed"
  type        = string
  
  validation {
    condition     = contains(["eastus", "westus"], var.location)
    error_message = "Location must be either 'eastus' or 'westus'."
  }
}
```

Additional validations should be added to enforce your organization's policies, such as:
- VM size restrictions
- Kubernetes version ranges
- Naming conventions
- Tag requirements
- Network CIDR ranges
3. Run from `environments/` with `-var-file=<env>/terraform.tfvars`
4. Keep shared logic in `environments/main.tf`, `variables.tf`, `outputs.tf`, and `provider.tf`

## Security Considerations

- The `kube_config` output is marked as sensitive
- Consider using Azure Key Vault for secrets
- Enable Azure AD integration for production clusters
- Use private clusters for enhanced security
- Implement network policies to restrict pod communication

## License

This project is provided as-is for educational and reference purposes.
