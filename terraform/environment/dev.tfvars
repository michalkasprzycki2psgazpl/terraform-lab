# Copyright 2025 TechBrain. All rights reserverd.
#
# Created on: 2025.12.01
# Created by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one
# Modified on: 2026.11.07
# Modified by: Przemyslaw Chmielecki ceo@techbrain.one https://techbrain.one

subscription_id                      = "63abcf25-b8df-4c76-8b31-5004c9ba37cd" #PAYG
prefix                               = "ghashopdemo"
rg_name                              = "ghashopdemo-rg"
location                             = "westeurope"
retention_in_days                    = 30
key_vault_name                       = "ghashopdemokv"
key_vault_secret_name                = "training-secret"
key_vault_rbac_authorization_enabled = true # Existing vault; do not change its permission model.
# app_service_plan_name = "asp" #< --- in root main during calling ASP module
# app_service_name      = "app" # <--- in root main during calling ASP module
os_type  = "Linux"
sku_name = "F1"

tags = {
  project     = "shopping-list-demo"
  environment = "dev"
  cicd        = "gha"
}
