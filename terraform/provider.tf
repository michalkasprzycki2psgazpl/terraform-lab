# Copyright 2025 TechBrain. All rights reserverd.
#
# Created on: 2025.12.01
# Created by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one
# Modified on: 2026.11.02
# Modified by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one

terraform {
  required_version = ">= 1.11.0, < 2.0.0"
  required_providers { # Azure RM provider version
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.81.0, < 5.0.0"
    }
  }
  # External tfstate location (Azure)
  backend "azurerm" {
    resource_group_name  = "python-terraform-ado"
    storage_account_name = "tfstateforpythonapp"
    container_name       = "tfstate-gha"
    key                  = "terraform.tfstate"
  }
}

# Config for provider
provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
  subscription_id = var.subscription_id
}
