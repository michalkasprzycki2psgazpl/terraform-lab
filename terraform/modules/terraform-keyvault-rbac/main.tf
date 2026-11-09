terraform {
  required_version = ">= 1.11.0, < 2.0.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.81.0, < 5.0.0"
    }
  }
}

resource "azurerm_role_assignment" "secrets_user" {
  name                 = uuidv5("url", "${var.key_vault_id}/${var.principal_id}/${var.role_definition_name}")
  scope                = var.key_vault_id
  role_definition_name = var.role_definition_name
  principal_id         = var.principal_id
  principal_type       = "ServicePrincipal"
}

output "role_definition_name" {
  value       = azurerm_role_assignment.secrets_user.role_definition_name
  description = "Role assigned to the App Service identity."
}
