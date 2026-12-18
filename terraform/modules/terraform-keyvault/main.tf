terraform {
  required_version = ">= 1.11.0, < 2.0.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.81.0, < 5.0.0"
    }
  }
}

resource "azurerm_key_vault" "this" {
  name                          = var.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  tenant_id                     = var.tenant_id
  sku_name                      = "standard"
  rbac_authorization_enabled    = var.rbac_authorization_enabled
  soft_delete_retention_days    = 7
  purge_protection_enabled      = true
  public_network_access_enabled = true
  tags                          = var.tags

  dynamic "access_policy" {
    for_each = var.rbac_authorization_enabled ? [] : [var.app_principal_id]

    content {
      tenant_id          = var.tenant_id
      object_id          = access_policy.value
      secret_permissions = ["Get", "List"]
    }
  }

  dynamic "access_policy" {
    for_each = var.rbac_authorization_enabled ? [] : [var.secret_writer_id]

    content {
      tenant_id = var.tenant_id
      object_id = access_policy.value
      secret_permissions = [
        "Get",
        "List",
        "Set",
        "Delete",
        "Recover"
      ]
    }
  }
}

output "id" {
  value       = azurerm_key_vault.this.id
  description = "Key Vault resource ID"
}

output "name" {
  value       = azurerm_key_vault.this.name
  description = "Key Vault name"
}

output "location" {
  value       = azurerm_key_vault.this.location
  description = "Key Vault Azure region."
}

output "vault_uri" {
  value       = azurerm_key_vault.this.vault_uri
  description = "Key Vault URI"
}

output "rbac_authorization_enabled" {
  value       = azurerm_key_vault.this.rbac_authorization_enabled
  description = "Whether Key Vault uses Azure RBAC for data-plane access."
}

output "purge_protection_enabled" {
  value       = azurerm_key_vault.this.purge_protection_enabled
  description = "Whether Key Vault purge protection is enabled."
}
