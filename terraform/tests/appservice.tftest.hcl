# Copyright 2025 TechBrain. All rights reserverd.
#
# Created on: 2025.12.01
# Created by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one
# Modified on: 2026.11.07
# Modified by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one

# WORKS!

#1 Testcase
run "app_service_plan_sku" {
  command = plan

  # Needed to be injected for tests needs (cannot get from variables.tf or dev.tfvars)
  variables {
    subscription_id       = "63abcf25-b8df-4c76-8b31-5004c9ba37cd" #PAYG
    rg_name               = "ghashopdemo-rg"
    location              = "westeurope"
    prefix                = "ghashopdemo"
    os_type               = "Linux"
    sku_name              = "F1"
    demo_secret_value     = "test-only-value"
    key_vault_name        = "ghashopdemokv"
    key_vault_secret_name = "training-secret"
  }

  assert {
    condition     = azurerm_service_plan.asp.sku_name == "F1"
    error_message = "App Service Plan must use F1"
  }
}

#2 Testcase
run "app_service_https_only" {
  command = plan

  # Needed to be injected for tests needs (cannot get from variables.tf or dev.tfvars)
  variables {
    subscription_id       = "63abcf25-b8df-4c76-8b31-5004c9ba37cd" #PAYG
    rg_name               = "ghashopdemo-rg"
    location              = "westeurope"
    prefix                = "ghashopdemo"
    os_type               = "Linux"
    sku_name              = "F1"
    demo_secret_value     = "test-only-value"
    key_vault_name        = "ghashopdemokv"
    key_vault_secret_name = "training-secret"
  }

  assert {
    condition     = azurerm_linux_web_app.app.https_only == true
    error_message = "HTTPS must be enabled"
  }
}

run "app_service_uses_managed_identity_and_key_vault_reference" {
  command = plan

  variables {
    subscription_id       = "63abcf25-b8df-4c76-8b31-5004c9ba37cd"
    rg_name               = "ghashopdemo-rg"
    location              = "westeurope"
    prefix                = "ghashopdemo"
    os_type               = "Linux"
    sku_name              = "F1"
    demo_secret_value     = "test-only-value"
    key_vault_name        = "ghashopdemokv"
    key_vault_secret_name = "training-secret"
  }

  override_resource {
    target          = azurerm_user_assigned_identity.app
    override_during = plan
    values = {
      id = "/subscriptions/63abcf25-b8df-4c76-8b31-5004c9ba37cd/resourceGroups/ghashopdemo-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/ghashopdemo-app-identity"
    }
  }

  override_module {
    target          = module.keyvault
    override_during = plan
    outputs = {
      id        = "/subscriptions/63abcf25-b8df-4c76-8b31-5004c9ba37cd/resourceGroups/ghashopdemo-rg/providers/Microsoft.KeyVault/vaults/ghashopdemokv"
      name      = "ghashopdemokv"
      vault_uri = "https://ghashopdemokv.vault.azure.net/"
    }
  }

  override_resource {
    target          = azurerm_application_insights.ai
    override_during = plan
    values = {
      connection_string   = "InstrumentationKey=00000000-0000-0000-0000-000000000000;IngestionEndpoint=https://example.invalid/"
      instrumentation_key = "00000000-0000-0000-0000-000000000000"
    }
  }

  assert {
    condition     = azurerm_linux_web_app.app.identity[0].type == "UserAssigned"
    error_message = "App Service must use a user-assigned managed identity"
  }

  assert {
    condition     = azurerm_linux_web_app.app.key_vault_reference_identity_id == azurerm_user_assigned_identity.app.id
    error_message = "App Service Key Vault references must use its user-assigned identity"
  }

  assert {
    condition     = azurerm_linux_web_app.app.app_settings["TRAINING_SECRET"] == "@Microsoft.KeyVault(SecretUri=https://ghashopdemokv.vault.azure.net/secrets/training-secret/)"
    error_message = "The training secret must use a versionless Key Vault reference"
  }

  assert {
    condition     = module.keyvault_rbac.role_definition_name == "Key Vault Secrets User"
    error_message = "The App Service identity must receive read-only access to Key Vault secrets"
  }

  assert {
    condition     = module.keyvault_secret_writer_rbac.role_definition_name == "Key Vault Secrets Officer"
    error_message = "The Terraform identity must be able to manage the training secret"
  }
}

run "avm_modules_use_expected_resource_names" {
  command = plan

  variables {
    subscription_id       = "63abcf25-b8df-4c76-8b31-5004c9ba37cd"
    rg_name               = "ghashopdemo-rg"
    location              = "westeurope"
    prefix                = "ghashopdemo"
    os_type               = "Linux"
    sku_name              = "F1"
    demo_secret_value     = "test-only-value"
    key_vault_name        = "ghashopdemokv"
    key_vault_secret_name = "training-secret"
  }

  assert {
    condition     = module.avm_example_rg.name == "ghashopdemo-avm-example-rg"
    error_message = "The AVM sandbox Resource Group must use its dedicated name"
  }
}

run "resources_use_configured_region" {
  command = plan

  variables {
    subscription_id       = "63abcf25-b8df-4c76-8b31-5004c9ba37cd"
    rg_name               = "ghashopdemo-rg"
    location              = "northeurope"
    prefix                = "ghashopdemo"
    os_type               = "Linux"
    sku_name              = "F1"
    demo_secret_value     = "test-only-value"
    key_vault_name        = "ghashopdemokv"
    key_vault_secret_name = "training-secret"
  }

  assert {
    condition     = azurerm_service_plan.asp.location == "northeurope"
    error_message = "App Service Plan must use the configured region"
  }

  assert {
    condition     = azurerm_linux_web_app.app.location == "northeurope"
    error_message = "App Service must use the configured region"
  }

  assert {
    condition     = azurerm_log_analytics_workspace.law.location == "northeurope"
    error_message = "Log Analytics must use the configured region"
  }

  assert {
    condition     = azurerm_application_insights.ai.location == "northeurope"
    error_message = "Application Insights must use the configured region"
  }

  assert {
    condition     = module.rg.location == "northeurope"
    error_message = "Resource Group must use the configured region"
  }

  assert {
    condition     = module.avm_example_rg.location == "northeurope"
    error_message = "The AVM sandbox Resource Group must use the configured region"
  }
}
