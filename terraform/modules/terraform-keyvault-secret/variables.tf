variable "key_vault_id" {
  description = "Key Vault resource ID."
  type        = string
}

variable "name" {
  description = "Secret name."
  type        = string
}

variable "value" {
  description = "Secret value. It is stored in Terraform state."
  type        = string
  sensitive   = true
}
