# Copyright 2025 TechBrain. All rights reserverd.
#
# Created on: 2025.12.01
# Created by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one
# Modified on: 2026.11.02
# Modified by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one

#############################################################################
## SINGLE MAIN.TF WITH ALL RESOURCES, SOME MODULES
#############################################################################

## RG #######################################################################
module "rg" {
  source   = "./modules/terraform-rg"
  rg_name  = var.rg_name
  location = var.location
  tags     = var.tags
}

## KEY VAULT ###############################################################
module "keyvault" {
  source                     = "./modules/terraform-keyvault"
  name                       = var.key_vault_name
  location                   = var.location
  resource_group_name        = module.rg.rg_name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  rbac_authorization_enabled = var.key_vault_rbac_authorization_enabled
  app_principal_id           = azurerm_user_assigned_identity.app.principal_id
  secret_writer_id           = data.azurerm_client_config.current.object_id
  tags                       = var.tags
}

## AVM: SEPARATE EMPTY SANDBOX RESOURCE GROUP (NO BILLABLE RESOURCES) ######
module "avm_example_rg" {
  source  = "Azure/avm-res-resources-resourcegroup/azurerm"
  version = "0.5.0"

  name             = "${var.prefix}-avm-example-rg"
  location         = var.location
  tags             = var.tags
  enable_telemetry = false
}

module "keyvault_secret" {
  source       = "./modules/terraform-keyvault-secret"
  key_vault_id = module.keyvault.id
  name         = var.key_vault_secret_name
  value        = var.demo_secret_value
}

## WEBAPP ##################################################################
locals {
  training_secret_uri = "https://${var.key_vault_name}.vault.azure.net/secrets/${var.key_vault_secret_name}/"
}

resource "azurerm_service_plan" "asp" {
  name                = "${var.prefix}-asp"
  location            = var.location
  resource_group_name = module.rg.rg_name
  os_type             = var.os_type
  sku_name            = var.sku_name
}

resource "azurerm_user_assigned_identity" "app" {
  name                = "${var.prefix}-app-identity"
  location            = var.location
  resource_group_name = module.rg.rg_name
  tags                = var.tags
}

resource "azurerm_linux_web_app" "app" {
  name                = "${var.prefix}-app"
  location            = var.location
  resource_group_name = module.rg.rg_name
  service_plan_id     = azurerm_service_plan.asp.id
  https_only          = true

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.app.id]
  }

  key_vault_reference_identity_id = azurerm_user_assigned_identity.app.id

  site_config {
    always_on = var.sku_name == "F1" ? false : true
    application_stack {
      python_version = "3.11"
    }
  }

  app_settings = {
    "APPLICATIONINSIGHTS_CONNECTION_STRING" = azurerm_application_insights.ai.connection_string
    "WEBSITE_RUN_FROM_PACKAGE"              = "1"
    "APPINSIGHTS_INSTRUMENTATIONKEY"        = azurerm_application_insights.ai.instrumentation_key
    # "APPLICATIONINSIGHTS_CONNECTION_STRING" = "InstrumentationKey=${azurerm_application_insights.ai.instrumentation_key}"
    "PYTHON_VERSION"                 = "3.11"
    "KEYVAULT_URI"                   = module.keyvault.vault_uri
    "TRAINING_SECRET"                = "@Microsoft.KeyVault(SecretUri=${local.training_secret_uri})"
    "SCM_DO_BUILD_DURING_DEPLOYMENT" = true
  }

  tags = var.tags

  depends_on = [azurerm_service_plan.asp, azurerm_application_insights.ai]
}

module "keyvault_rbac" {
  source               = "./modules/terraform-keyvault-rbac"
  role_definition_name = "Key Vault Secrets User"
}

module "keyvault_secret_writer_rbac" {
  source               = "./modules/terraform-keyvault-rbac"
  role_definition_name = "Key Vault Secrets Officer"
}

removed {
  from = module.keyvault_rbac.azurerm_role_assignment.secrets_user

  lifecycle {
    destroy = false
  }
}

removed {
  from = module.keyvault_secret_writer_rbac.azurerm_role_assignment.secrets_user

  lifecycle {
    destroy = false
  }
}

## LAW ####################################################################
resource "azurerm_log_analytics_workspace" "law" {
  name                = "${var.prefix}-law"
  location            = var.location
  resource_group_name = module.rg.rg_name

  sku               = "PerGB2018" #Free <-- not free anymore
  retention_in_days = var.retention_in_days
}

## AI #####################################################################
resource "azurerm_application_insights" "ai" {
  name                = "${var.prefix}-ai"
  location            = var.location
  resource_group_name = module.rg.rg_name

  application_type = "web"
  workspace_id     = azurerm_log_analytics_workspace.law.id

  daily_data_cap_in_gb                 = 0.1
  daily_data_cap_notifications_enabled = false

  depends_on = [azurerm_log_analytics_workspace.law]
}

## SA #####################################################################
module "sa" {
  source                         = "./modules/terraform-storage"
  rg_name                        = module.rg.rg_name
  storage_account_name           = var.storage_account_name
  contianer_storage_account_name = var.contianer_storage_account_name
  location                       = var.location
  tags                           = var.tags
}
