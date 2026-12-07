# Participant Deployment Guide

Use this guide when deploying an individual copy of the exercise into the shared Azure subscription with the provided service principal (SPN). The GitHub account does not control Azure permissions; the SPN in `AZURE_CREDENTIALS` does.

## Required Permissions

The SPN needs Contributor on the subscription or target scope. It also needs access to read and write Terraform state in the Storage account configured in the backend. No Owner or User Access Administrator role is needed for a new, uniquely named Key Vault when using the settings below.

## 1. Suffix Resource Names

Edit `terraform/environment/dev.tfvars` and append your own short suffix to these values:

- `prefix`: used to name the App Service Plan, App Service, managed identity, monitoring resources, and AVM example Resource Group. It must remain 5-15 lowercase letters, digits, or hyphens.
- `rg_name`: append the suffix to the Resource Group name.
- `key_vault_name`: append the suffix and keep the final name at 24 characters or fewer.
- `storage_account_name`: append the suffix using lowercase letters and digits only; Azure Storage account names cannot contain hyphens and must be at most 24 characters.
- `contianer_storage_account_name`: append the suffix to give the Storage container its own name.

Example values for a learner named Alice:

```hcl
prefix                               = "ghashop-alice"
rg_name                              = "ghashopdemo-rg-alice"
key_vault_name                       = "ghashopdemo-alice-kv"
storage_account_name                 = "demo123sagesalice"
contianer_storage_account_name       = "demo123sages-alice"
key_vault_rbac_authorization_enabled = false
```

Keep `key_vault_secret_name` unchanged if desired; secret names only need to be unique within their own Key Vault. The example prefix is 13 characters and fits the current validation limit.

## 2. Choose the Key Vault Mode

Set `key_vault_rbac_authorization_enabled = false` for your newly named Key Vault. Terraform creates the vault with inline access policies for the App Service managed identity and the Terraform SPN. This avoids creating Azure role assignments, which require `Microsoft.Authorization/roleAssignments/write`.

The checked-in `dev.tfvars` sets this value to `true` because it targets the existing `ghashopdemokv`. Do not change that existing vault to access-policy mode: changing the permission model of an RBAC-enabled vault requires elevated permissions. Use a new Key Vault name and a separate state key for your copy.

## 3. Use a Separate Terraform State

Edit `terraform/provider.tf` and change the `key` in the `azurerm` backend block to a value unique to you, for example:

```hcl
key = "terraform-alice.tfstate"
```

Do not use the existing `terraform.tfstate` key for another deployment. Separate names with a shared state file, or separate state files with shared names, can cause one participant's plan or destroy to affect another participant's resources.

## 4. Configure GitHub Secrets

In your GitHub repository, configure:

- `AZURE_CREDENTIALS`: the provided SPN credentials.
- `DEMO_SECRET_VALUE`: a training-only value such as `budget=100USD`; Terraform stores it in state, so do not use a real secret.

After changing names, Key Vault mode, and backend key, review the Terraform plan before applying it. It should create your uniquely named resources and should not modify the existing `ghashopdemo` deployment.
