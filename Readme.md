# 🛒 Azure Python Web App + Terraform + GitHub Actions

**Fully automated deployment of a Python Flask web app with Azure App Service, Key Vault integration, Application Insights, and GitHub Actions multi-stage pipeline.**

---

# 📦 What’s inside this repository?

```
.
├── .github/workflows/pipeline.yml
├── app/
│   ├── app.py
│   ├── requirements.txt
│   └── tests/test_app.py
├── terragrunt/
│   ├── root.hcl
│   └── dev/terragrunt.hcl
├── terratest/
│   ├── app_service_test.go
│   ├── go.mod
│   └── go.sum
└── terraform/
   ├── environment/dev.tfvars
   ├── modules/
   ├── tests/appservice.tftest.hcl
   ├── main.tf
   ├── provider.tf
   └── variables.tf
```

---

# 🗺️ Architecture Overview

## 1. Azure and GitHub Actions

```mermaid
flowchart LR
   Dev[Developer] -->|push or manual dispatch| GHA[GitHub Actions]
   GHA --> Build[Build Python package<br/>unittest]
   GHA --> Checks[TFLint<br/>Checkov and tfsec]
   Build --> TF[Terraform job<br/>init, validate, plan, test]
   Checks --> TF
   TF -->|remote state| TfState
   TF -->|optional apply| RG
   TF -->|after native tests| TT[Terratest smoke check]
   TF --> Deploy[Deploy ZIP to App Service]
   Deploy --> App
   Deploy --> TT

   subgraph Azure["Azure subscription"]
     TfState[Storage account<br/>remote Terraform state]
     RG[Application Resource Group]
     Plan[App Service Plan<br/>F1]
     App[Linux App Service]
     Identity[User-assigned managed identity]
     KV[Key Vault<br/>budget secret]
     RBAC[Key Vault Secrets User<br/>role assignment]
     Monitor[Application Insights<br/>Log Analytics]
     AVMRG[AVM example Resource Group<br/>empty, no billable services]

     RG --> Plan --> App
     App --> Identity
     Identity --> RBAC --> KV
     App --> Monitor
   end
```

## 2. Terraform modules, providers, variables, and tfvars

```mermaid
flowchart TB
   Env[terraform/environment/dev.tfvars<br/>subscription, names, region, F1, tags] --> Root[terraform root module]
   Secret[GitHub Actions secret<br/>DEMO_SECRET_VALUE] --> TFVAR[TF_VAR_demo_secret_value]
   TFVAR --> Root
   Root --> AzureRM[AzureRM provider<br/>application resources and local modules]
   Root --> AVM[AVM Resource Group module<br/>isolated empty example RG]
   Root --> LocalRG[Local Resource Group module<br/>existing application RG]
   Root --> LocalKV[Local Key Vault module<br/>existing Key Vault]
   Root --> LocalSecret[Local Key Vault Secret module]
   Root --> LocalRBAC[Local Key Vault RBAC module]
   Root --> Web[App Service and managed identity]
   AVM --> AzAPI[AzAPI provider used internally by AVM]
   Root --> Backend[azurerm backend block]
   Backend --> State[Azure Storage container<br/>tfstate-gha]
   LocalKV --> LocalSecret
   LocalKV --> LocalRBAC
   Web --> LocalRBAC
```

## 3. Flask application and Key Vault secret

```mermaid
sequenceDiagram
   actor Visitor
   participant Browser
   participant Flask as Flask app
   participant Env as App Service environment
   participant Identity as User-assigned identity
   participant KV as Azure Key Vault

   Visitor->>Browser: Open shopping list
   Browser->>Flask: GET /
   Flask-->>Browser: Page without budget value
   Visitor->>Browser: Click Reveal budget
   Browser->>Flask: POST /reveal-budget
   Flask->>Env: Read TRAINING_SECRET
   Note over Env,KV: App Service resolves the versionless Key Vault reference
   Env->>Identity: Authenticate as managed identity
   Identity->>KV: Read secret (Key Vault Secrets User)
   KV-->>Env: budget=100USD
   Env-->>Flask: Resolved environment variable
   Flask-->>Browser: HTML response with budget, Cache-Control: no-store
```
---

# 🧩 Components

### 🐍 **Python Web App**

* Built with **Flask**
* Simple shopping list UI (+ item add)

---

### ☁️ **Azure Infrastructure (Terraform)**

All Azure resources are **Free tier**:

| Resource                     | Azure Tier | Description                |
| ---------------------------- | ---------- | -------------------------- |
| **App Service Plan**         | F1 (Free)  | Linux hosting plan         |
| **App Service**              | Free       | Hosts Flask application    |
| **Application Insights**     | Free       | Telemetry & monitoring     |
| **Log Analytics (optional)** | Low-cost   | Diagnostics workspace      |
| **Key Vault (data source)**  | existing   | Reads `secret1`, `secret2` |

### Infrastructure and Versions

- Terraform CLI: `1.17.1` in GitHub Actions; configuration requires Terraform `>=1.11, <2.0`.
- AzureRM: constrained to `>=4.81, <5.0`, required by the current Key Vault AVM module version. The lock file selects `4.81.0`.
- The existing application Resource Group and Key Vault remain managed by the repository's local modules. The AVM example is marked in `terraform/main.tf` and creates a separate empty Resource Group named `<prefix>-avm-example-rg`.
- The AVM example has telemetry disabled and contains no services. An empty Resource Group has no direct resource charge.
- The application App Service Plan uses the `F1` SKU in `terraform/environment/dev.tfvars`.
- The App Service uses a user-assigned managed identity and receives `Key Vault Secrets User` on the existing Key Vault.
- GitHub Actions provides `DEMO_SECRET_VALUE` as `TF_VAR_demo_secret_value`; the value is stored in Terraform state by the current secret resource.
- The remote state backend is configured in `terraform/provider.tf` and uses Azure Storage.

The F1 plan does not make every existing resource free. Key Vault, Log Analytics, Storage, and Application Insights may incur charges depending on use and service limits.

### Tests and Scanners

- Python unit tests cover the initial hidden state, reveal POST, missing secret, and unresolved Key Vault reference.
- Native `terraform test` runs plan-only checks for SKU, HTTPS, managed identity, RBAC, Key Vault reference, AVM module inputs, and resource region.
- Terratest v2 checks the currently deployed app over HTTPS and posts to `/reveal-budget`. In the workflow it runs after native Terraform tests and before the conditional apply. It reads Terraform output and makes HTTP requests; it does not apply or destroy infrastructure. It therefore checks the existing deployment, not the app artifact built by the current run.
- TFLint, Checkov, and tfsec run in the Terraform job. Checkov and tfsec are currently configured `soft_fail` while the initial findings are reviewed.

Run application tests locally:

```bash
cd app
python -m unittest discover -s tests -v
```

Run Terratest locally against the already-deployed environment after authenticating to Azure:

```bash
cd terratest
RUN_TERRATEST=true go test -v ./...
```

### Terragrunt and DRY Example

`terragrunt/root.hcl` holds common location, OS, and tags. `terragrunt/dev/terragrunt.hcl` includes those shared values and declares only development-specific inputs. It wraps the existing `terraform/` root module and uses the same Azure backend configured there; it does not create a second state location.

Render the merged configuration without planning or applying:

```bash
terragrunt render --working-dir terragrunt/dev
```

Use either the direct Terraform workflow or the Terragrunt wrapper for an environment at a time. Keep their inputs aligned because both target the same Terraform state.


---

# 🛠️ GitHub Actions Pipeline (3 Stages)

```
┌─────────────────────────────────────────────────────────────────┐
│       GitHub Actions Multi-Stage YAML Pipeline                    │
└─────────────────────────────────────────────────────────────────┘

1️⃣ Build Stage
   - Install Python
   - Install dependencies
   - Package the Flask app (zip)

2️⃣ Terraform Stage
   - terraform init
   - terraform plan (always runs)
   - terraform apply (manual “run or skip”)
   - terraform destroy (optional manual flag)
   - unlock state if needed

3️⃣ Deployment Stage
   - Retrieve outputs from Terraform
   - Deploy Flask build artifact into Azure App Service
```

---

# 🚀 Deployment Flow Summary

```
git push ➜ Pipeline triggers ➜ Build App ➜ Terraform infra ➜ Deploy App
```

After deployment:

* App Service runs Flask app
* App connects to existing Key Vault
* On UI page load → secrets are fetched live

---

# 🧰 Technologies Used

| Area          | Technology                         |
| ------------- | ---------------------------------- |
| Web App       | Python 3.x, Flask                  |
| Secrets       | Azure Key Vault + Managed Identity |
| Infra as Code | Terraform (azurerm provider)       |
| Hosting       | Azure App Service (Linux F1)       |
| Monitoring    | Application Insights               |
| CI/CD         | GitHub Actions YAML Pipelines        |
| State Backend | Azure Storage (remote tfstate)     |

## Current Demo Notes

- The workflow uses Terraform 1.17.1 and AzureRM 4.x to meet the current AVM module requirements.
- The AVM example creates a separate, empty resource group named `<prefix>-avm-example-rg`; it does not replace the application's existing resource group and contains no billable services.
- The Flask page reveals `TRAINING_SECRET` only after a POST to the Reveal budget button. Configure the GitHub Actions secret `DEMO_SECRET_VALUE` with a dummy value such as `budget=100USD`.
- The demo App Service is public and the button has no user authentication, so never use a real or confidential value. Terraform also stores this secret in its state.
- The existing Key Vault, Log Analytics workspace and Storage account may still incur Azure charges; the F1 App Service Plan does not make the entire stack free.
