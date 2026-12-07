variable "name" {
  description = "Globally unique Key Vault name."
  type        = string
}

variable "location" {
  description = "Azure region for the Key Vault."
  type        = string
}

variable "resource_group_name" {
  description = "Resource Group that contains the Key Vault."
  type        = string
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID."
  type        = string
}

variable "rbac_authorization_enabled" {
  description = "Whether Key Vault uses Azure RBAC instead of access policies."
  type        = bool
}

variable "app_principal_id" {
  description = "Object ID of the App Service managed identity."
  type        = string
}

variable "secret_writer_id" {
  description = "Object ID of the Terraform service principal."
  type        = string
}

variable "tags" {
  description = "Tags applied to the Key Vault."
  type        = map(string)
  default     = {}
}
