variable "key_vault_id" {
  description = "Key Vault resource ID where the role is assigned."
  type        = string
}

variable "principal_id" {
  description = "Object ID of the App Service managed identity."
  type        = string
}

variable "role_definition_name" {
  description = "Built-in Key Vault data-plane role assigned to the principal."
  type        = string
}
