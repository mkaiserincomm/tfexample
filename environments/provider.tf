terraform {
  required_version = ">= 1.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }

  # Backend configuration is provided via command-line flags during terraform init
  # This allows for dynamic configuration per environment
  # The pipeline will provide:
  #   - resource_group_name
  #   - storage_account_name
  #   - container_name
  #   - key (derived from TF_STATE_KEY_PREFIX-{environment}.tfstate)
  backend "azurerm" {}
}

provider "azurerm" {
  features {}
}
