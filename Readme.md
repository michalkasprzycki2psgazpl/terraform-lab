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

Add in GitHub the secret of AZURE_CREDENTIALS:

```
{
    "clientSecret":  "****",
    "subscriptionId":  "****",
    "tenantId":  "****",
    "clientId":  "****"
}
```

---

# 🗺️ Architecture Overview

## 1. Azure and GitHub Actions

```mermaid
flowchart LR
   Dev[Developer] -->|push or manual dispatch| GHA[GitHub Actions]
   GHA --> Build[Build Python package<br/>unittest]
   GHA --> Checks[TFLint<br/>Checkov and Trivy]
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
   KV[Key Vault<br/>unique name per learner]
   Roles[Existing RBAC assignments<br/>current dev only]
   NewKVAccess[Inline access policies<br/>new per-learner vault]
     Monitor[Application Insights<br/>Log Analytics]
     AVMRG[AVM example Resource Group<br/>empty, no billable services]

     RG --> Plan --> App
     App --> Identity
   Identity --> Roles --> KV
   Identity --> NewKVAccess --> KV
   TF -->|create new vault without RBAC| NewKVAccess
   TF -.->|no role assignment changes| Roles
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
   Root --> Web[App Service and managed identity]
   AVM --> AzAPI[AzAPI provider used internally by AVM]
   Root --> Backend[azurerm backend block]
   Backend --> State[Azure Storage container<br/>tfstate-gha]
   LocalKV --> LocalSecret
   LocalKV --> KVAuth[Inline access policies for new vault<br/>existing RBAC for current dev]
   KVAuth -.-> Web
   Web --> LocalKV
```

## 3. Flask application and Key Vault secret

```mermaid
sequenceDiagram
   actor Visitor
   actor SmokeTest as HTTP smoke test
   participant Browser
   participant Flask as Flask app
   participant Env as App Service environment
   participant Identity as User-assigned identity
   participant KV as Azure Key Vault

   Visitor->>Browser: Open shopping list
   Browser->>Flask: GET /
   Flask-->>Browser: Page without budget value
   Note over Browser,Flask: The shopping-list page has no Reveal budget button
   SmokeTest->>Flask: POST /reveal-budget (compatibility endpoint)
   Flask->>Env: Read TRAINING_SECRET
   Note over Env,KV: App Service resolves the versionless Key Vault reference
   Env->>Identity: Authenticate as managed identity
   Identity->>KV: Read secret (new vault policy or existing dev RBAC)
   KV-->>Env: budget=100USD
   Env-->>Flask: Resolved environment variable
   Flask-->>Browser: HTML response with budget, Cache-Control: no-store
```
---

# 🧩 Components

### 🐍 **Python Web App**

* Built with **Flask**
* Simple shopping list UI (+ item add); no Reveal budget button

---

### ☁️ **Azure Infrastructure (Terraform)**

The App Service Plan uses the **F1 Free tier**. Other resources may incur charges:

| Resource                     | Azure Tier | Description                |
| ---------------------------- | ---------- | -------------------------- |
| **App Service Plan**         | F1 (Free)  | Linux hosting plan         |
| **App Service**              | Free       | Hosts Flask application    |
| **Application Insights**     | Free       | Telemetry & monitoring     |
| **Log Analytics (optional)** | Low-cost   | Diagnostics workspace      |
| **Key Vault**                | Standard   | Stores the training secret |

### Infrastructure and Versions

- Terraform CLI: `1.17.1` in GitHub Actions; configuration requires Terraform `>=1.11, <2.0`.
- AzureRM: constrained to `>=4.81, <5.0`; the lock file selects `4.81.0`.
- The existing application Resource Group and Key Vault remain managed by the repository's local modules. The AVM example is marked in `terraform/main.tf` and creates a separate empty Resource Group named `<prefix>-avm-example-rg`.
- The AVM example has telemetry disabled and contains no services. An empty Resource Group has no direct resource charge.
- The application App Service Plan uses the `F1` SKU in `terraform/environment/dev.tfvars`.
- The existing Key Vault remains in RBAC authorization mode; Terraform does not attempt to change its permission model.
- Previously-created App Service and Terraform service principal role assignments remain active in Azure but are detached from Terraform state without deletion. Terraform no longer creates or manages role assignments, avoiding the Owner or User Access Administrator permission required for role assignment changes.
- GitHub Actions provides `DEMO_SECRET_VALUE` as `TF_VAR_demo_secret_value`; the value is stored in Terraform state by the current secret resource.
- The remote state backend is configured in `terraform/provider.tf` and uses Azure Storage.

### Deploying a Learner Copy

See [PARTICIPANT_DEPLOYMENT.md](PARTICIPANT_DEPLOYMENT.md) for the per-user naming, Key Vault mode, and state-backend changes needed to deploy a separate copy into the same subscription.

The F1 plan does not make every existing resource free. Key Vault, Log Analytics, Storage, and Application Insights may incur charges depending on use and service limits.

### Tests and Scanners

- Python unit tests cover the initial hidden state, the compatibility reveal POST, missing secret, and unresolved Key Vault reference.
- Native `terraform test` runs plan-only checks for SKU, HTTPS, managed identity, Key Vault reference, AVM module inputs, and resource region.
- Terratest v2 checks that the currently deployed app responds over HTTPS. In the workflow it runs after native Terraform tests and before the conditional apply. It reads Terraform output and makes HTTP requests; it does not apply or destroy infrastructure. It therefore checks the existing deployment, not the app artifact built by the current run.
- TFLint, Checkov, and Trivy IaC run in the Terraform job. Checkov and Trivy findings are non-blocking while the initial findings are reviewed.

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
* App Service resolves the configured Key Vault reference using its managed identity
* The shopping-list UI does not render the training secret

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
- The Flask UI has no Reveal budget button. The unauthenticated `POST /reveal-budget` endpoint remains for compatibility with the existing application tests; it is not linked from the page. Configure `DEMO_SECRET_VALUE` with a dummy value such as `budget=100USD`, never a real or confidential value.
- Terraform stores the training secret in its state. The App Service is public, so treat the compatibility endpoint and demo secret as non-confidential.
- The existing Key Vault, Log Analytics workspace and Storage account may still incur Azure charges; the F1 App Service Plan does not make the entire stack free.
