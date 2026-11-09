resource "azurerm_key_vault_secret" "this" {
  name         = var.name
  value        = var.value
  key_vault_id = var.key_vault_id
}

output "secret_uri" {
  value       = azurerm_key_vault_secret.this.id
  description = "Versioned URI of the Key Vault secret."
}
