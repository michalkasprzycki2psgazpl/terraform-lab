# The dev environment inherits shared values and only declares its differences.
include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

terraform {
  source = "../../terraform"
}

inputs = merge(include.root.locals.common_inputs, {
  subscription_id       = get_env("ARM_SUBSCRIPTION_ID", "63abcf25-b8df-4c76-8b31-5004c9ba37cd")
  prefix                = "ghashopdemo"
  rg_name               = "ghashopdemo-rg"
  retention_in_days     = 30
  key_vault_name        = "ghashopdemokv"
  key_vault_secret_name = "training-secret"
  sku_name              = "F1"
})