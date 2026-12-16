# Azure Terraform and Azure DevOps — Project Architecture

## 1. Overview

This project provisions Azure infrastructure using Terraform and automates the plan-and-apply workflow with an Azure DevOps YAML pipeline.

The repository uses two Terraform configurations:

1. **Bootstrap configuration** — creates the Azure Blob Storage resources required to hold the main environment's remote Terraform state.
2. **Development configuration** — uses that remote backend and provisions the development resource group, virtual network, subnets, network security groups, public IP, network interface and Ubuntu virtual machine.

Azure DevOps runs Terraform validation and planning, publishes the generated plan as a pipeline artifact, and then waits for approval on the `terraform-dev-approval` environment before applying the saved plan.

## 2. High-level architecture

```mermaid
flowchart TD
    GH[GitHub repository] --> BOOT[Bootstrap Terraform]
    BOOT --> RGSTATE[rg-terraform-state]
    RGSTATE --> SA[Azure Storage Account]
    SA --> BLOB[Private tfstate container]
    BLOB --> BACKEND[AzureRM remote backend<br/>dev.terraform.tfstate]

    GH --> PIPE[Azure DevOps YAML pipeline]
    PIPE --> PLAN[Terraform Init / Format / Validate / Plan]
    BACKEND <--> PLAN
    PLAN --> ART[Publish terraform-plan artifact]
    ART --> APPROVAL{terraform-dev-approval<br/>Environment check}
    APPROVAL -->|Approved| DOWNLOAD[Download saved plan]
    DOWNLOAD --> APPLY[Terraform Apply]
    BACKEND <--> APPLY
    APPLY --> AZURE[Azure development infrastructure]
    APPROVAL -->|Rejected| STOP[Apply stage does not proceed]
```

## 3. Azure resources

### 3.1 Terraform remote state resources

The bootstrap configuration in `terraform/bootstrap/main.tf` creates:

| Resource | Name | Purpose |
|---|---|---|
| Resource group | `rg-terraform-state` | Holds Terraform state storage |
| Storage account | `tfstatevishal2026` | Stores the remote state |
| Blob container | `tfstate` | Holds the state blob privately |

The development backend is configured in `terraform/environments/dev/backend.tf`:

- Backend type: `azurerm`
- Resource group: `rg-terraform-state`
- Storage account: `tfstatevishal2026`
- Container: `tfstate`
- State key: `dev.terraform.tfstate`
- Authentication: Microsoft Entra ID (`use_azuread_auth = true`)

The storage account name must be globally unique in Azure. If it is changed in the bootstrap configuration, update the backend configuration to use the same name.

### 3.2 Development infrastructure

The development configuration in `terraform/environments/dev/main.tf` provisions:

| Resource | Name | Configuration |
|---|---|---|
| Resource group | `rg-terraform-dev` | Region: Central India |
| Virtual network | `vnet-terraform-dev` | `10.0.0.0/16` |
| Web subnet | `snet-web` | `10.0.1.0/24` |
| App subnet | `snet-app` | `10.0.2.0/24` |
| Web NSG | `nsg-web-dev` | Allows HTTP and restricted SSH |
| App NSG | `nsg-app-dev` | Allows TCP 8080 from Web subnet |
| Public IP | `pip-terraform-web` | Static Standard public IP |
| Network interface | `nic-terraform-web` | Attached to Web subnet |
| Linux VM | `vm-terraform-web` | Ubuntu Server 22.04 LTS |

The VM is deployed into the **Web subnet**. The App subnet and its NSG are created for a future application tier; this version of the project does not deploy an application VM or service into that subnet.

## 4. Network and security architecture

```mermaid
flowchart TB
    INTERNET((Internet))
    subgraph VNET["vnet-terraform-dev — 10.0.0.0/16"]
      subgraph WEB["snet-web — 10.0.1.0/24"]
        WEBNSG["nsg-web-dev"]
        PIP["Static Public IP"]
        NIC["Network Interface"]
        VM["Ubuntu 22.04 VM<br/>vm-terraform-web"]
      end
      subgraph APP["snet-app — 10.0.2.0/24"]
        APPNSG["nsg-app-dev"]
        FUTURE["Reserved for future<br/>application tier"]
      end
    end
    INTERNET -->|HTTP TCP 80| WEBNSG
    INTERNET -->|SSH TCP 22<br/>configured admin CIDR only| WEBNSG
    WEBNSG --> PIP --> NIC --> VM
    WEBNSG -.->|Future app traffic| APPNSG
    APPNSG -->|TCP 8080 from Web subnet| FUTURE
```

### Network Security Group rules

| NSG | Rule | Direction | Protocol / port | Source |
|---|---|---|---|---|
| `nsg-web-dev` | `Allow-HTTP` | Inbound | TCP 80 | Internet |
| `nsg-web-dev` | `Allow-SSH-Admin` | Inbound | TCP 22 | `allowed_ssh_cidr` variable |
| `nsg-app-dev` | `Allow-Web-Subnet` | Inbound | TCP 8080 | `10.0.1.0/24` |

SSH access is restricted by the `allowed_ssh_cidr` Terraform input. Set this to the administrator's current public IP address with a `/32` prefix for a single IPv4 address. Do not open SSH to the entire Internet.

The VM uses SSH public-key authentication and has password authentication disabled. The Terraform configuration provisions the VM but does not install a web server; opening TCP 80 in the NSG does not by itself create a website.

## 5. Azure DevOps CI/CD architecture

The pipeline definition is `pipelines/azure-pipelines.yml`.

### Stage 1 — Terraform Plan

Runs on an Ubuntu Microsoft-hosted agent and:

1. Checks out the repository.
2. Installs Terraform version `1.10.5`.
3. Uses the Azure DevOps service connection `sc-azure-terraform` through the Azure CLI task.
4. Runs `terraform init` to connect to the remote state backend.
5. Runs `terraform fmt -check -recursive`.
6. Runs `terraform validate`.
7. Runs `terraform plan` and writes the plan file to the artifact staging directory.
8. Publishes the plan as the `terraform-plan` pipeline artifact.

### Stage 2 — Approval and Terraform Apply

The deployment job targets the Azure DevOps environment `terraform-dev-approval`.

1. The environment approval/check must be satisfied.
2. The job downloads the `terraform-plan` artifact from the current pipeline run.
3. Terraform is installed and initialized against the same remote backend.
4. The job runs `terraform apply` against the downloaded plan file.
5. Terraform outputs are printed in the pipeline log.

This design allows a reviewer to inspect and approve the proposed infrastructure changes before the apply stage proceeds. Configure the environment approval check in Azure DevOps; the YAML environment reference alone does not create the approval policy.

### Pipeline flow

```mermaid
flowchart TD
    A[Commit / PR to main] --> B[Terraform Plan stage]
    B --> C[Install Terraform]
    C --> D[Terraform init]
    D --> E[Terraform fmt check]
    E --> F[Terraform validate]
    F --> G[Terraform plan]
    G --> H[Publish plan artifact]
    H --> I[Terraform Apply deployment job]
    I --> J{Environment approval check}
    J -->|Approved| K[Download plan artifact]
    K --> L[Terraform init]
    L --> M[Terraform apply saved plan]
    M --> N[Terraform outputs]
    J -->|Rejected| O[Apply is blocked]
```

The current YAML declares both a push trigger and a pull-request trigger for `main`. Review the PR trigger and branch protection settings before using this pipeline in a shared or production environment. A production implementation should normally separate PR validation from the deployment workflow so a PR cannot deploy infrastructure.

## 6. Authentication and permissions

### Local execution

- Sign in using `az login`.
- Select the intended subscription using `az account set`.
- The signed-in identity needs Azure resource permissions to create the development resources.
- The identity also needs Microsoft Entra ID data-plane access to the state blob (for example, Storage Blob Data Contributor at an appropriately scoped storage account or container level).

### Azure DevOps execution

- Configure the service connection named `sc-azure-terraform`.
- Prefer Workload Identity Federation over a long-lived client secret.
- Grant the service-connection identity the required Azure management permissions at the narrowest practical scope.
- Grant the identity Storage Blob Data Contributor for the remote state container/account.
- Configure the `terraform-dev-approval` environment and add an approval check.
- Supply the Terraform inputs through pipeline variables or a linked variable group.

The current YAML defines the service connection and environment names. If using a variable group named `terraform-dev-variables`, link it in the YAML under the top-level `variables:` block and authorize the pipeline to use it. The required Terraform input environment variables are:

- `TF_VAR_admin_username`
- `TF_VAR_admin_ssh_public_key`
- `TF_VAR_allowed_ssh_cidr`

Do not store a private SSH key in GitHub or in pipeline variables.

## 7. Terraform configuration map

| File | Responsibility |
|---|---|
| `terraform/bootstrap/main.tf` | Creates state resource group, storage account and blob container |
| `terraform/environments/dev/backend.tf` | Configures Azure Blob remote backend |
| `terraform/environments/dev/providers.tf` | Declares Terraform and AzureRM provider requirements |
| `terraform/environments/dev/variables.tf` | Declares configurable inputs and defaults |
| `terraform/environments/dev/terraform.tfvars` | Local example values; replace placeholders and keep populated values out of Git |
| `terraform/environments/dev/main.tf` | Defines development Azure resources |
| `terraform/environments/dev/outputs.tf` | Exposes resource group, network, subnet, VM and public IP outputs |
| `pipelines/azure-pipelines.yml` | Defines Terraform plan, artifact, approval and apply stages |

## 8. Deployment sequence

The intended order is:

1. Clone the repository and sign in to Azure.
2. Review the bootstrap storage account name and change it if it is not available.
3. Run Terraform in `terraform/bootstrap` to create the remote state storage.
4. Ensure `backend.tf` uses the same storage account name.
5. Generate an SSH key pair and set the public key and administrator IP CIDR.
6. Run Terraform init, format, validate, plan and apply in `terraform/environments/dev`.
7. Verify the VM, network resources and Terraform outputs.
8. Push the safe source files to GitHub.
9. Configure the Azure DevOps service connection, variable values and approval environment.
10. Run the pipeline, inspect the plan and approve the deployment.
11. Verify the apply result in Azure Portal and Terraform outputs.
12. When finished, destroy the development environment before considering removal of the remote state resources.

## 9. Important operational considerations

- Keep Terraform state in the private remote blob container and protect access to it.
- The bootstrap state is local by default; back it up and keep it safe.
- Do not delete the remote state storage while the development environment still relies on it.
- Do not commit populated `terraform.tfvars`, private keys, state files or plan files.
- Review the Terraform plan before approving an apply.
- Avoid simultaneous applies against the same Terraform state.
- The VM, public IP and storage account can incur Azure charges. Destroy lab resources when they are no longer required.
- This is a learning architecture. Add production-grade monitoring, backup, patching, private access, policy controls and further security measures before adapting it for production.

## 10. Repository

[Azure-Terraform-Devops-Project](https://github.com/vishalgharat19/Azure-Terraform-Devops-Project)
