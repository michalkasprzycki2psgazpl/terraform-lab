1. CREATE SPN
- add admin role on subscription level

2. IN KV ADD ADMIN ROLE FOR SPN IN PORTAL
- Azure Portal → Key Vault → Access control (IAM) → Add role assignment → Key Vault Data Access Administrator → choose service principal used by GitHub Actions

3. INSTALL TOOLS FOR LOCAL TROUBLESHOOTING
- brew tap hashicorp/tap
- brew install hashicorp/tap/terraform
- terraform --version
- brew install terraform-linters/tap/tflint
- tflint --version
- brew install terragrunt
- terragrunt --version
- brew install go
- go version