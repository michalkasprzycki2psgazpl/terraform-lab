terraform {
  required_version = ">= 1.11.0, < 2.0.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.81.0, < 5.0.0"
    }
  }
}

output "role_definition_name" {
  value       = var.role_definition_name
  description = "Compatibility label for the access policy permissions; no RBAC role is assigned."
}
