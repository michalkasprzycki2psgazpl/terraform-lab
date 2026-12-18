# Shared settings for environment-specific Terragrunt configurations.
locals {
  common_inputs = {
    location = "westeurope"
    os_type  = "Linux"

    tags = {
      project     = "shopping-list-demo"
      cicd        = "terragrunt"
      managed_by  = "terraform"
    }
  }
}