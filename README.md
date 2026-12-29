  # Automated Azure Infrastructure Provisioning Using Terraform and Azure DevOps

  ![Azure](https://img.shields.io/badge/Cloud-Microsoft%20Azure-blue)
  ![Terraform](https://img.shields.io/badge/IaC-Terraform-purple)
  ![Azure DevOps](https://img.shields.io/badge/CI%2FCD-Azure%20DevOps-blue)
  ![GitHub](https://img.shields.io/badge/Source-GitHub-black)
  ![Linux](https://img.shields.io/badge/VM-Ubuntu%2022.04-orange)

  This repository is a hands-on project for provisioning Azure infrastructure with Terraform and deploying approved infrastructure changes through an Azure DevOps YAML pipeline.

  The guide below follows the files and resource definitions currently in this repository.

  ## 1. What this project deploys

  The Terraform configuration provisions:

  | Resource | Name / configuration |
  |---|---|
  | State resource group | `rg-terraform-state` |
  | State storage account | `tfstatevishal2026` (must be globally unique) |
  | Blob container | `tfstate` |
  | Development resource group | `rg-terraform-dev` |
  | Virtual network | `vnet-terraform-dev` — `10.0.0.0/16` |
  | Web subnet | `snet-web` — `10.0.1.0/24` |
  | App subnet | `snet-app` — `10.0.2.0/24` |
  | Web NSG | `nsg-web-dev` |
  | App NSG | `nsg-app-dev` |
  | Public IP | `pip-terraform-web` |
  | Network interface | `nic-terraform-web` |
  | Linux VM | `vm-terraform-web` — Ubuntu 22.04 LTS |

  The VM is attached to the Web subnet. The App subnet and App NSG are created as a foundation for a future application tier; this code does not currently deploy a second VM into that subnet.

  The Web NSG allows HTTP (TCP 80) from the Internet and SSH (TCP 22) only from the administrator CIDR supplied to Terraform. The App NSG allows TCP 8080 from the Web subnet.

  ## 2. Architecture and deployment flow

  1. Clone the GitHub repository.
  2. Use the bootstrap Terraform configuration to create the storage account and private blob container for remote state.
  3. Configure the development environment's Azure Blob backend.
  4. Generate an SSH key pair and set the public key and permitted SSH source IP.
  5. Run Terraform locally to validate, plan and provision the development network and VM.
  6. Push the Terraform repository to GitHub.
  7. Connect the repository to Azure Pipelines and configure the Azure service connection, variable group and approval environment.
  8. The pipeline initializes, formats, validates and plans the Terraform configuration, then publishes the saved plan.
  9. An authorized reviewer approves the `terraform-dev-approval` environment check.
  10. The apply stage downloads and applies that saved plan.

  ```mermaid
  flowchart TD
    A[GitHub repository] --> B[Bootstrap Terraform]
    B --> C[Azure Storage Account + private tfstate container]
    C --> D[Terraform dev environment / AzureRM backend]
    D --> E[Resource Group, VNet, Subnets, NSGs, Ubuntu VM]
    A --> F[Azure DevOps YAML pipeline]
    F --> G[Terraform Init / Format / Validate / Plan]
    G --> H[Publish plan artifact]
    H --> I{Environment approval}
    I -->|Approved| J[Download saved plan]
    J --> K[Terraform Apply]
    K --> L[Verify Azure resources]
    I -->|Rejected| M[Apply stage does not run]
  ```

  ## 3. Repository structure

  ```text
  Azure-Terraform-Devops-Project/
  ├── terraform/
  │   ├── bootstrap/
  │   │   └── main.tf
  │   └── environments/
  │       └── dev/
  │           ├── backend.tf
  │           ├── main.tf
  │           ├── outputs.tf
  │           ├── providers.tf
  │           ├── terraform.tfvars
  │           └── variables.tf
  ├── pipelines/
  │   └── azure-pipelines.yml
  ├── docs/
  │   └── architecture.md
  ├── .gitignore
  ├── LICENSE
  └── README.md
  ```

  ## 4. Prerequisites

  You need:

  - An Azure subscription with permission to create resource groups, networking, storage and virtual machines.
  - A GitHub account with access to this repository.
  - An Azure DevOps organization and project.
  - Git.
  - Terraform CLI (the pipeline installs Terraform 1.10.5).
  - Azure CLI.
  - Visual Studio Code or another text editor.
  - An SSH client (OpenSSH is available on current Windows, Linux and macOS systems).

  Check your local installations:

  ```bash
  git --version
  terraform version
  az version
  ssh -V
  ```

  > **Cost warning:** Azure resources incur charges while they exist. A VM, public IP and storage account may continue to cost money after you finish testing. Use a non-production subscription, review pricing and remove the development resources after testing.

  ## 5. Step-by-step implementation

  ### Step 1 — Clone this repository

  Open PowerShell, Windows Terminal, WSL or a Linux terminal:

  ```bash
  git clone https://github.com/vishalgharat19/Azure-Terraform-Devops-Project.git
  cd Azure-Terraform-Devops-Project
  ```

  Confirm the repository files:

  ```bash
  git status
  ls
  ```

  On PowerShell, use `dir` instead of `ls` if preferred.

  ### Step 2 — Sign in to Azure and select the subscription

  ```bash
  az login
  az account list --output table
  az account set --subscription "<YOUR_SUBSCRIPTION_ID>"
  az account show --output table
  ```

  Check that the selected subscription is the one where you intend to create the lab resources.

  ### Step 3 — Create the remote Terraform state storage

  The bootstrap configuration creates the state resource group, storage account and private blob container. The storage account is created before the main Terraform environment because Terraform cannot initialize a remote backend that does not exist yet.

  Open the bootstrap directory:

  ```bash
  cd terraform/bootstrap
  ```

  **Important: check the storage account name before running Terraform.** The current file uses `tfstatevishal2026`. Azure storage account names must be globally unique, lowercase, 3–24 characters, and contain only letters and numbers. If this name is unavailable, edit the `name` value in `terraform/bootstrap/main.tf` and use the same new name in `terraform/environments/dev/backend.tf`.

  Initialize and validate:

  ```bash
  terraform init
  terraform fmt
  terraform validate
  terraform plan -out=bootstrap.tfplan
  ```

  Review the plan. It should show the state resource group, storage account and blob container. Create them:

  ```bash
  terraform apply bootstrap.tfplan
  ```

  Check the resources in Azure Portal or with:

  ```bash
  az group show --name rg-terraform-state --output table
  az storage account show --name <YOUR_STORAGE_ACCOUNT_NAME> --resource-group rg-terraform-state --output table
  ```

  Keep the bootstrap state file safe. It is local by default, because this configuration creates the backend storage itself. Do not lose that state file or delete the state storage account while the development Terraform state still depends on it. The storage account resource has `prevent_destroy` enabled.

  ### Step 4 — Configure the development Terraform backend

  Open `terraform/environments/dev/backend.tf`. Ensure the storage account name matches the account created in Step 3:

  ```hcl
  terraform {
    backend "azurerm" {
      resource_group_name  = "rg-terraform-state"
      storage_account_name = "YOUR_STORAGE_ACCOUNT_NAME"
      container_name       = "tfstate"
      key                  = "dev.terraform.tfstate"

      use_azuread_auth = true
    }
  }
  ```

  The checked-in file currently uses `tfstatevishal2026`; change it only if you chose a different name in the bootstrap configuration.

  The backend uses Microsoft Entra ID authentication. For local commands, the signed-in Azure CLI identity must be able to access the blob data. For Azure DevOps, grant the pipeline service-connection identity the required blob data permission (see Step 10).

  ### Step 5 — Generate an SSH key pair

  Generate a dedicated key for this lab. Do not upload the private key to GitHub or put it in the Azure DevOps variable group.

  **Linux / WSL / macOS:**

  ```bash
  mkdir -p ~/.ssh
  ssh-keygen -t ed25519 -f ~/.ssh/azure_devops_vm
  cat ~/.ssh/azure_devops_vm.pub
  ```

  **Windows PowerShell:**

  ```powershell
  ssh-keygen -t ed25519 -f "$HOME\.ssh\azure_devops_vm"
  Get-Content "$HOME\.ssh\azure_devops_vm.pub"
  ```

  Copy the entire public-key line from the `.pub` file. Keep the private key file `azure_devops_vm` secure.

  Find your current public IPv4 address using a trusted IP-check service, then use that address with `/32` (for example, `203.0.113.10/32`). Do not use the example address as your real IP.

  ### Step 6 — Configure Terraform input variables

  The development configuration requires:

  - `admin_username`
  - `admin_ssh_public_key`
  - `allowed_ssh_cidr`

  In `terraform/environments/dev/terraform.tfvars`, replace the placeholders with your own values:

  ```hcl
  admin_username      = "azureadmin"
  admin_ssh_public_key = "ssh-ed25519 REPLACE_WITH_YOUR_PUBLIC_KEY"
  allowed_ssh_cidr     = "REPLACE_WITH_YOUR_PUBLIC_IP/32"
  ```

  Use the actual public key from Step 5 and your actual public IP with `/32`. Do not put the private key in this file.

  The repository's `.gitignore` excludes `*.tfvars`. Keep your populated local `terraform.tfvars` untracked. Do not commit credentials, private keys, Terraform state files or plan files.

  ### Step 7 — Initialize and deploy the development infrastructure locally

  From the repository root:

  ```bash
  cd terraform/environments/dev
  terraform init
  terraform fmt -recursive
  terraform validate
  terraform plan -out=tfplan
  ```

  Read the plan carefully. It should include the development resource group, VNet, two subnets, two NSGs and associations, public IP, network interface and Ubuntu VM.

  When the plan is correct, apply the saved plan:

  ```bash
  terraform apply tfplan
  ```

  Review the outputs and state:

  ```bash
  terraform output
  terraform state list
  terraform output -raw vm_public_ip
  ```

  If you previously initialized this directory with a different backend configuration, Terraform may ask you to reconfigure or migrate state. For a new lab setup, use `terraform init -reconfigure` only after confirming the target backend and understanding where any existing state is stored. Do not casually overwrite or discard an existing state file.

  ### Step 8 — Connect to the Ubuntu virtual machine

  Retrieve the VM public IP:

  ```bash
  terraform output -raw vm_public_ip
  ```

  Connect from Linux, WSL or macOS:

  ```bash
  ssh -i ~/.ssh/azure_devops_vm azureadmin@<VM_PUBLIC_IP>
  ```

  Connect from Windows PowerShell:

  ```powershell
  ssh -i "$HOME\.ssh\azure_devops_vm" azureadmin@<VM_PUBLIC_IP>
  ```

  The VM uses SSH public-key authentication; password authentication is disabled. The NSG only permits SSH from the CIDR configured in `allowed_ssh_cidr`. If your public IP changes, update the variable and apply the Terraform change before trying again.

  The current project provisions the VM but does not install a web server. HTTP port 80 is allowed by the Web NSG, but you will not see a web page until you install and configure an HTTP service yourself.

  ### Step 9 — Push your configured code to GitHub

  The provided `terraform.tfvars` contains placeholders and should remain untracked. Confirm that it is ignored:

  ```bash
  git status --short
  git check-ignore terraform/environments/dev/terraform.tfvars
  ```

  Commit only source/configuration files that do not contain secrets:

  ```bash
  git add README.md terraform/bootstrap/main.tf terraform/environments/dev/backend.tf terraform/environments/dev/main.tf terraform/environments/dev/outputs.tf terraform/environments/dev/providers.tf terraform/environments/dev/variables.tf pipelines/azure-pipelines.yml .gitignore
  git commit -m "Document Terraform Azure DevOps deployment steps"
  git push origin main
  ```

  If you make additional safe changes, stage those files as well. Do not use `git add -f` on `terraform.tfvars`, private keys, state files or plan artifacts.

  ## 6. Configure Azure DevOps

  ### Step 10 — Create an Azure DevOps project and connect GitHub

  1. Open [https://dev.azure.com/](https://dev.azure.com/).
  2. Create an organization if you do not already have one.
  3. Create a project, for example `Azure-Terraform-DevOps`.
  4. Open **Pipelines → New pipeline**.
  5. Select **GitHub** and authorize Azure DevOps to access this repository.
  6. Select `vishalgharat19/Azure-Terraform-Devops-Project`.
  7. Choose **Existing Azure Pipelines YAML file**.
  8. Select branch `main` and path `/pipelines/azure-pipelines.yml`.
  9. Save the pipeline.

  The YAML currently has both a `main` push trigger and a `main` pull-request trigger. Review the PR behavior before enabling it in a project where pipeline runs can reach deployment resources. Protect the main branch and use separate validation-only behavior for PRs if you do not want PR validation to start an infrastructure apply workflow.

  ### Step 11 — Create the Azure Resource Manager service connection

  In Azure DevOps:

  1. Open **Project settings → Service connections**.
  2. Select **New service connection → Azure Resource Manager**.
  3. Choose **Workload identity federation** where available.
  4. Select the correct Azure subscription and scope.
  5. Name the connection exactly:

    `sc-azure-terraform`

  6. Complete the federation setup and grant the service connection access to the pipeline.

  The identity needs permission to create and manage the resources in the target development scope (commonly an appropriately scoped **Contributor** role for this learning project) and **Storage Blob Data Contributor** on the Terraform state storage account or container. Azure management-plane Contributor alone does not grant blob data access. Follow your organization's least-privilege policy; avoid granting broad subscription permissions when a narrower scope is sufficient.

  Because the backend has `use_azuread_auth = true`, the identity used by the pipeline must be able to access the state blob through Microsoft Entra ID.

  ### Step 12 — Create the approval environment

  1. Open **Pipelines → Environments**.
  2. Create an environment named exactly:

    `terraform-dev-approval`

  3. Open the environment's **Approvals and checks**.
  4. Add an **Approvals** check.
  5. Select the authorized reviewer(s) and configure the required approval policy.
  6. Save the check.

  The pipeline's deployment job targets this environment. The apply stage should pause for review before executing when the check is configured correctly.

  ### Step 13 — Create the pipeline variable group

  The pipeline YAML reads its service connection from the variable `serviceConnection`, set to `sc-azure-terraform`. Terraform inputs are supplied through environment variables, which Terraform maps to input variables using the `TF_VAR_` prefix.

  In Azure DevOps, open **Pipelines → Library → + Variable group** and create:

  `terraform-dev-variables`

  The current checked-in YAML does not yet reference this variable group. To use the variable group, add the following under the YAML's top-level `variables:` section:

  ```yaml
  variables:
    - group: terraform-dev-variables
    - name: terraformVersion
      value: '1.10.5'
    - name: workingDirectory
      value: '$(System.DefaultWorkingDirectory)/terraform/environments/dev'
    - name: serviceConnection
      value: 'sc-azure-terraform'
    - name: planArtifact
      value: 'terraform-plan'
  ```

  Create these variables in the group:

  | Variable | Value |
  |---|---|
  | `TF_VAR_admin_username` | `azureadmin` |
  | `TF_VAR_admin_ssh_public_key` | Your SSH **public** key line |
  | `TF_VAR_allowed_ssh_cidr` | Your public IPv4 address followed by `/32` |

  Authorize the pipeline to use the variable group. Mark sensitive values as secret where appropriate. A public SSH key is not a private key, but it is still configuration you should manage carefully. Never store your private SSH key in the group.

  > **Pipeline configuration check:** The YAML in this repository currently does not include `- group: terraform-dev-variables`. Add it as shown above before relying on that variable group. Alternatively, define the three `TF_VAR_` variables as pipeline variables. The pipeline also uses `TerraformInstaller@1`; install the Terraform extension in your Azure DevOps organization if the task is not recognized.

  ### Step 14 — Verify the pipeline configuration before running it

  Open `pipelines/azure-pipelines.yml` and verify:

  - Terraform version is `1.10.5`.
  - Working directory is `terraform/environments/dev`.
  - Service connection is `sc-azure-terraform`.
  - Plan artifact name is `terraform-plan`.
  - Apply deployment environment is `terraform-dev-approval`.
  - The variable group or pipeline variables supply all three `TF_VAR_` values.
  - Backend storage account name matches the bootstrap storage account.
  - The pipeline identity has both Azure resource permissions and Blob data permissions.
  - The PR trigger behavior is intentional.

  The YAML uses `AzureCLI@2` to establish an Azure CLI session, then runs Terraform in that authenticated context. The backend uses Entra ID data-plane authentication. The pipeline publishes a saved plan and applies that same plan artifact after approval.

  ### Step 15 — Run and approve the pipeline

  1. Push a change to the `main` branch or manually queue the pipeline.
  2. Open **Pipelines** and select the new run.
  3. In the **Terraform Plan** stage, check that Terraform initializes, formats, validates and generates a plan.
  4. Open the published `terraform-plan` artifact if you need to verify that it was produced.
  5. When the run reaches the `terraform-dev-approval` environment, review the approval request.
  6. Inspect the proposed infrastructure changes and approve or reject the deployment.
  7. After approval, confirm that the **Terraform Apply** stage downloads the plan and applies it successfully.
  8. Review the Terraform outputs in the pipeline log and verify the resources in Azure Portal.

  The pipeline is designed to apply the saved plan artifact rather than generate a different plan after approval. This means the changes applied are the changes that were reviewed, provided the source revision, artifact and state remain suitable for that deployment.

  ## 7. Verify the deployed resources

  From Azure CLI:

  ```bash
  az group list --output table
  az vm list --output table
  az network vnet list --output table
  az network nsg list --output table
  az storage account list --output table
  ```

  From the development Terraform directory:

  ```bash
  terraform state list
  terraform output
  terraform output -raw vm_public_ip
  ```

  Confirm in Azure Portal that:

  - `rg-terraform-state` contains the state storage account and private `tfstate` container.
  - `rg-terraform-dev` contains the VNet, subnets, NSGs, public IP, NIC and VM.
  - The VM is attached to `snet-web`.
  - The Web NSG SSH rule is restricted to your configured IP range.
  - The Azure DevOps run shows a successful plan and approved apply.

  ## 8. Troubleshooting

  | Problem | What to check |
  |---|---|
  | `terraform: command not found` | Install Terraform locally or check PATH. The pipeline installs its own version. |
  | Azure login or subscription error | Run `az login`, then select and verify the correct subscription. |
  | Storage account name unavailable | Change the name in bootstrap and backend files; use a globally unique lowercase name. |
  | `terraform init` backend error | Confirm the state resource group, storage account, container and blob permissions. Run `terraform init -reconfigure` only when you understand the current state location. |
  | Blob authorization failure | Grant the signed-in identity or pipeline service-connection identity Storage Blob Data Contributor on the state container/account. |
  | Azure resource authorization failure | Check the identity's Azure RBAC role and assignment scope. |
  | Missing Terraform input variable | Confirm the matching `TF_VAR_` value or local `terraform.tfvars` value exists. |
  | SSH connection times out | Check the VM public IP, NSG rule, configured source CIDR, VM status and key path. |
  | SSH public-key authentication fails | Confirm the correct public key was passed to Terraform and use the matching private key to connect. |
  | VM size or regional capacity error | Check VM size availability in Central India and choose an available size if necessary. |
  | `TerraformInstaller@1` not found | Install/enable the Terraform task extension in Azure DevOps or update the pipeline to use an approved installation method. |
  | Approval does not appear | Confirm the deployment environment is named exactly `terraform-dev-approval` and has an enabled approval check. |
  | Pipeline cannot find the variable group | Add `- group: terraform-dev-variables` to the YAML and authorize the pipeline to use it. |
  | Plan/apply artifact missing | Check the plan stage completed and published `terraform-plan`; confirm the apply stage downloads that exact artifact. |

  ## 9. Cleanup — avoid ongoing Azure charges

  Destroy the development infrastructure when you have finished testing and no longer need the VM or network resources.

  From the development environment directory:

  ```bash
  cd terraform/environments/dev
  terraform plan -destroy
  ```

  Review the destroy plan carefully and make sure it targets only the development resources. Then run:

  ```bash
  terraform destroy
  ```

  The bootstrap storage account contains the remote state for the development environment. **Do not delete the state resource group, storage account or container before destroying the development resources and confirming that you no longer need the state.** Keep the bootstrap state file and backend storage until the lifecycle of the main environment is complete.

  The bootstrap storage account has `prevent_destroy = true`, so removing it requires an intentional change to the Terraform protection and a separate controlled cleanup. Do not remove that protection just to resolve an ordinary Terraform error.

  ## 10. Security and operational notes

  - Keep private SSH keys, populated `terraform.tfvars`, state files and plan files out of Git.
  - Restrict SSH inbound access to a trusted public IP range; avoid `0.0.0.0/0` for SSH.
  - Keep the state container private and limit Blob data-plane access.
  - Use Workload Identity Federation rather than long-lived client secrets for Azure DevOps where possible.
  - Scope Azure RBAC assignments as narrowly as practical.
  - Protect the main branch and restrict who can approve infrastructure deployment.
  - Protect plan artifacts because they can contain sensitive infrastructure values.
  - Do not run concurrent applies against the same state.
  - Review Terraform plans before applying and review costs before creating Azure resources.
  - The example uses a public IP for a lab VM. For production, assess private networking, controlled administrative access, monitoring, backup, patching and additional security controls.

  ## 11. Skills demonstrated

  - Terraform and Infrastructure as Code
  - Azure Resource Manager and Azure CLI
  - Azure Resource Groups, VNets, subnets and NSGs
  - Azure Linux Virtual Machine provisioning
  - Azure Blob Storage remote Terraform state
  - Git and GitHub version control
  - Azure DevOps YAML pipelines
  - Terraform init, fmt, validate, plan and apply
  - Workload Identity Federation and Azure RBAC
  - Environment-based deployment approvals
  - Infrastructure verification and cleanup

  ## 12. Author

  **Vishal Gharat**  
  System Administrator | Aspiring Azure DevOps Engineer

  **Repository:** [Azure-Terraform-Devops-Project](https://github.com/vishalgharat19/Azure-Terraform-Devops-Project)

  ---

  This is a learning project and should be reviewed and hardened before any production use.
