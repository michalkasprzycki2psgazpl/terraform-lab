# 🛒 Azure Python Web App + Terraform + GitHub Actions

**Fully automated deployment of a Python Flask web app with Azure App Service, Key Vault integration, Application Insights, and GitHub Actions multi-stage pipeline.**

---

# 📦 What’s inside this repository?

```
/
├── .github/
│   └── workflows/
│        └── pipeline.yaml   # GitHub Actions pipeline (build + terraform + deploy)
│
├── app/
│   ├── app.py                # Flask application with shopping list + Key Vault secrets
│   └── requirements.txt      # Python dependencies
│
└── terraform/
    └── terraform/
    │  └── dev.tfvars         # Variables values for dev environment
    └── modules/
    │  ├── main.tf            # Main for modules
    │  └── variables.tf       # Variables values for modules
    │
    ├── main.tf               # Core resources (App Service, Plan, App Insights)
    ├── outputs.tf            # Useful Terraform outputs
    ├── variables.tf          # Variables declarations for prefix, location, misc
    └── data.tf               # Reference existing resources in Azure handled by different TF statefile
```

---

# 🗺️ Architecture Overview

```
                     ┌─────────────────────────────┐
                     │        Developers           │
                     │    (push to main branch)    │
                     └──────────────┬──────────────┘
                                    │
                                    ▼
                         ┌────────────────────┐
                         │ Azure DevOps CI/CD │
                         │  Multi-stage YAML  │
                         └───────┬────────────┘
   ┌─────────────────────────────┼─────────────────────────────────────────┐
   │                             │                                         │
   ▼                             ▼                                         ▼
┌──────────┐           ┌──────────────────┐                    ┌────────────────────┐
│ Build    │  builds   │   Terraform      │ deploys infra:     │ Deploy to App      │
│ Python   │──────────▶│ (init/plan/apply)│ App Service Plan,  │ Service (Linux)    │
│ Flask    │           │                  │ App Service,       │ with Managed ID    │
└──────────┘           └──────────────────┘ App Insights, KV   └────────────────────┘
                                                ▲
                                                │ data source (existing KV)
                                                ▼
                                  ┌────────────────────────────┐
                                  │ Azure Key Vault (existing) │
                                  │ secrets: secret1, secret2  │
                                  └────────────────────────────┘
```

---

# 🧩 Components

### 🐍 **Python Web App**

* Built with **Flask**
* Simple shopping list UI (+ item add)
* Dropdown to choose **secret1 / secret2**
* Secrets dynamically loaded from **Azure Key Vault**
* On refresh → updated secret value is displayed instantly
* Uses `DefaultAzureCredential` (MSI-ready)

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

---

## 🔐 Key Vault Integration Diagram

```
╔══════════════════╗       managed identity       ╔══════════════════════════╗
║  Flask Web App   ║ ───────────────────────────▶ ║ Azure Key Vault          ║
║ /app/app.py      ║   DefaultAzureCredential     ║ - secret1                ║
║                  ║                              ║ - secret2                ║
╚══════════════════╝                              ╚══════════════════════════╝
```

---

# 🛠️ Azure DevOps Pipeline (3 Stages)

```
┌─────────────────────────────────────────────────────────────────┐
│       Azure DevOps Multi-Stage YAML Pipeline                    │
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
| CI/CD         | Azure DevOps YAML Pipelines        |
| State Backend | Azure Storage (remote tfstate)     |

## Current Demo Notes

- The workflow uses Terraform 1.17.1 and AzureRM 4.x to meet the current AVM module requirements.
- The AVM example creates a separate, empty resource group named `<prefix>-avm-example-rg`; it does not replace the application's existing resource group and contains no billable services.
- The Flask page reveals `TRAINING_SECRET` only after a POST to the Reveal budget button. Configure the GitHub Actions secret `DEMO_SECRET_VALUE` with a dummy value such as `budget=100USD`.
- The demo App Service is public and the button has no user authentication, so never use a real or confidential value. Terraform also stores this secret in its state.
- The existing Key Vault, Log Analytics workspace and Storage account may still incur Azure charges; the F1 App Service Plan does not make the entire stack free.
