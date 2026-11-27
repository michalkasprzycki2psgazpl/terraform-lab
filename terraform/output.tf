# Copyright 2025 TechBrain. All rights reserverd.
#
# Created on: 2026.11.02
# Created by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one
# Modified on: 2026.11.03
# Modified by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one

output "rg_name" {
  value       = module.rg.rg_name
  description = "ResourceGroup name"
}

output "key_vault_name" {
  value       = module.keyvault.name
  description = "Key Vault name"
}

output "key_vault_uri" {
  value       = module.keyvault.vault_uri
  description = "Key Vault URI"
}

output "appservice_plan_name" {
  value       = azurerm_service_plan.asp.name #module.asp
  description = "AppService Plan name"
}

output "appservice_name" {
  value       = azurerm_linux_web_app.app.name #module.asp
  description = "AppService name"
}

output "app_service_url" {
  value       = azurerm_linux_web_app.app.default_hostname
  description = "AppService hostname"
}

output "law_name" {
  value       = azurerm_log_analytics_workspace.law.name
  description = "LogAnalitics Workspace name"
}

output "appinsights_name" {
  value       = azurerm_application_insights.ai.name
  description = "Application Insights name"
}
