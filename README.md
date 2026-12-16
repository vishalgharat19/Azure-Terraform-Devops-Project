
# Automated Azure Infrastructure Provisioning Using Terraform and Azure DevOps

![Azure](https://img.shields.io/badge/Cloud-Microsoft%20Azure-blue)
![Terraform](https://img.shields.io/badge/IaC-Terraform-purple)
![Azure DevOps](https://img.shields.io/badge/CI%2FCD-Azure%20DevOps-blue)
![Git](https://img.shields.io/badge/Version%20Control-Git-orange)
![Platform](https://img.shields.io/badge/OS-Ubuntu%20Linux-orange)

## 1. Project Overview

This project demonstrates end-to-end Azure infrastructure provisioning using Terraform (Infrastructure as Code) and Azure DevOps CI/CD pipelines.

The objective is to automate the creation and management of Azure infrastructure using Terraform and implement an approval-based deployment workflow through Azure DevOps.

The project provisions Azure resources, configures remote Terraform state management using Azure Blob Storage, and automates Terraform plan and apply operations through CI/CD pipelines.

## 2. Project Objectives

- Automate Azure infrastructure provisioning using Terraform.
- Maintain Terraform code in a GitHub repository.
- Create and configure Azure Resource Groups.
- Deploy Azure Virtual Networks and subnets.
- Configure Network Security Groups (NSGs).
- Provision an Ubuntu Linux Virtual Machine.
- Configure Azure Storage Account for Terraform remote state.
- Integrate GitHub with Azure DevOps.
- Automate Terraform initialization, validation and planning.
- Implement manual approval before infrastructure deployment.
- Execute Terraform Apply through Azure DevOps pipelines.

## 3. Architecture

The project follows this workflow:

GitHub Repository
        |
        v
Terraform Configuration
        |
        v
Azure Resource Group
        |
        v
Virtual Network (VNet)
        |
        +------------------+
        |                  |
        v                  v
    Web Subnet         App Subnet
        |                  |
        v                  v
    Web NSG             App NSG
        |
        v
    Azure VM
        |
        v
Azure Storage Account
        |
        v
Terraform Remote State
        |
        v
Azure DevOps CI/CD
        |
        v
Terraform Init
        |
        v
Terraform Validate
        |
        v
Terraform Plan
        |
        v
Manual Approval
        |
        v
Terraform Apply
        |
        v
Azure Infrastructure Deployed

Note: The Azure Storage Account and state container are created first through a separate bootstrap Terraform configuration. The main infrastructure then uses this storage account as its remote backend.

## 4. Technologies Used

| Technology | Purpose |
|---|---|
| Microsoft Azure | Cloud Infrastructure |
| Terraform | Infrastructure as Code |
| Azure CLI | Azure Resource Management |
| Git | Version Control |
| GitHub | Source Code Repository |
| Azure DevOps | CI/CD Automation |
| Azure Blob Storage | Terraform Remote State |
| Azure Virtual Network | Network Infrastructure |
| Network Security Group | Network Security |
| Ubuntu Linux | Virtual Machine Operating System |
| YAML | Pipeline Configuration |
| PowerShell / Bash | Command Execution |

## 5. Azure Resources

The following resources are provisioned:

| Resource | Name |
|---|---|
| Resource Group | rg-terraform-dev |
| VNet | vnet-terraform-dev |
| Web Subnet | snet-web |
| App Subnet | snet-app |
| Web NSG | nsg-web-dev |
| App NSG | nsg-app-dev |
| Public IP | pip-terraform-web |
| Network Interface | nic-terraform-web |
| Virtual Machine | vm-terraform-web |
| State Resource Group | rg-terraform-state |
| State Container | tfstate |

Region: Central India

VM Operating System: Ubuntu 22.04 LTS

## 6. Network Configuration

| Component | CIDR / Configuration |
|---|---|
| Virtual Network | 10.0.0.0/16 |
| Web Subnet | 10.0.1.0/24 |
| App Subnet | 10.0.2.0/24 |
| HTTP | TCP 80 |
| SSH | TCP 22 |
| App Communication | TCP 8080 |

SSH access is restricted to an administrator's public IP address.

The App Subnet is provisioned for future application-tier expansion.

## 7. Project Directory Structure

azure-terraform-devops-project/
|
+-- terraform/
|   |
|   +-- bootstrap/
|   |   +-- main.tf
|   |
|   +-- environments/
|       |
|       +-- dev/
|           +-- main.tf
|           +-- variables.tf
|           +-- outputs.tf
|           +-- providers.tf
|           +-- backend.tf
|           +-- terraform.tfvars
|           +-- .terraform.lock.hcl
|
+-- pipelines/
|   +-- azure-pipelines.yml
|
+-- docs/
|   +-- architecture.md
|
+-- .gitignore
+-- README.md

Note: terraform.tfvars contains local configuration and must not be committed if it contains sensitive values. Provide pipeline variables through Azure DevOps.

## 8. Prerequisites

Before starting, install the following tools:

1. Visual Studio Code
2. Terraform
3. Azure CLI
4. Git
5. GitHub Account
6. Azure Subscription
7. Azure DevOps Organization
8. SSH Key Pair

Verify installations:

terraform --version

az --version

git --version

Authenticate with Azure:

az login

Select the required subscription:

az account set --subscription "YOUR_SUBSCRIPTION_ID"

Verify:

az account show

## 9. Implementation Steps

### Step 1: Clone GitHub Repository

git clone https://github.com/YOUR_USERNAME/azure-terraform-devops-project.git

cd azure-terraform-devops-project

### Step 2: Configure Terraform Bootstrap

Navigate to:

cd terraform/bootstrap

Initialize Terraform:

terraform init

Validate Terraform configuration:

terraform validate

Generate execution plan:

terraform plan

Create Azure remote state resources:

terraform apply

This creates:

- Resource Group
- Storage Account
- Blob Container

The Storage Account is used for Terraform remote state management.

### Step 3: Configure Remote Backend

Navigate to:

cd ../environments/dev

Configure backend.tf with the actual Azure Storage Account name.

Example:

terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "YOUR_STORAGE_ACCOUNT_NAME"
    container_name       = "tfstate"
    key                  = "dev.terraform.tfstate"
    use_azuread_auth     = true
  }
}

Initialize the backend:

terraform init

The Terraform state file will be stored in Azure Blob Storage.

### Step 4: Generate SSH Keys

Generate an SSH key pair:

ssh-keygen -t ed25519 -f "$HOME/.ssh/azure_devops_vm"

Retrieve the public key:

Get-Content "$HOME/.ssh/azure_devops_vm.pub"

Configure the public key and administrator IP address in terraform.tfvars.

Never upload your private SSH key to GitHub.

### Step 5: Deploy Azure Infrastructure

Validate configuration:

terraform validate

Format Terraform files:

terraform fmt -recursive

Generate Terraform plan:

terraform plan -out=tfplan

Review the plan.

Apply the configuration:

terraform apply tfplan

Verify deployed resources:

terraform state list

View outputs:

terraform output

### Step 6: Connect to Azure Virtual Machine

Retrieve the VM public IP from Terraform outputs.

Connect using SSH:

ssh -i "$HOME/.ssh/azure_devops_vm" azureadmin@YOUR_VM_PUBLIC_IP

## 10. Azure DevOps CI/CD Configuration

### Step 1: Create Azure DevOps Project

Open:

https://dev.azure.com/

Create an organization and project.

Project name:

Azure-Terraform-DevOps

### Step 2: Create Azure Service Connection

Navigate to:

Project Settings
    |
    v
Service Connections
    |
    v
New Service Connection
    |
    v
Azure Resource Manager

Configure:

- Connection Name: sc-azure-terraform
- Authentication: Workload Identity Federation
- Subscription: Your Azure Subscription

Assign the minimum required permissions to the service connection identity.

Required permissions include:

- Azure Resource Manager Contributor permissions at the appropriate scope.
- Storage Blob Data Contributor for Terraform remote state access.

### Step 3: Create Azure DevOps Environment

Navigate to:

Pipelines
    |
    v
Environments
    |
    v
New Environment

Environment Name:

terraform-dev-approval

Configure an approval check under:

Approvals and Checks

Add the authorized reviewer.

### Step 4: Configure Pipeline Variables

Create a variable group:

terraform-dev-variables

Configure:

TF_VAR_admin_username
TF_VAR_admin_ssh_public_key
TF_VAR_allowed_ssh_cidr

Link the variable group to the pipeline.

Do not store private keys or credentials in the repository.

### Step 5: Configure Pipeline YAML

Pipeline file:

pipelines/azure-pipelines.yml

The pipeline executes the following tasks:

1. Install Terraform.
2. Authenticate with Azure.
3. Initialize Terraform.
4. Format and validate Terraform code.
5. Generate Terraform plan.
6. Publish Terraform plan artifact.
7. Wait for manual approval.
8. Download the approved plan.
9. Execute Terraform Apply.
10. Display Terraform outputs.

### Step 6: Run the Pipeline

Navigate to:

Azure DevOps
    |
    v
Pipelines
    |
    v
New Pipeline

Connect your GitHub repository.

Select:

Existing Azure Pipelines YAML file

Choose:

/pipelines/azure-pipelines.yml

Run the pipeline.

## 11. CI/CD Workflow

### Stage 1: Terraform Plan

The first stage performs:

- Terraform Installation
- Terraform Init
- Terraform Format Check
- Terraform Validate
- Terraform Plan
- Plan Artifact Publication

The generated Terraform plan is published as a pipeline artifact.

### Stage 2: Manual Approval

The pipeline pauses at the deployment environment.

The authorized reviewer checks the proposed infrastructure changes.

Approval:
The pipeline proceeds to deployment.

Rejection:
The deployment stage does not execute.

### Stage 3: Terraform Apply

After approval:

- Download the previously generated Terraform plan.
- Authenticate with Azure.
- Initialize Terraform backend.
- Execute Terraform Apply.
- Display deployment outputs.

The same saved plan is applied to ensure the deployment matches the reviewed plan.

## 12. Verification Commands

Check Azure Resource Groups:

az group list --output table

Check Virtual Machines:

az vm list --output table

Check Virtual Networks:

az network vnet list --output table

Check Network Security Groups:

az network nsg list --output table

Check Storage Accounts:

az storage account list --output table

Check Terraform state:

terraform state list

Check Terraform outputs:

terraform output

## 13. Security Best Practices

- Use Azure Workload Identity Federation for CI/CD authentication.
- Store Terraform state in a private Azure Blob Storage container.
- Enable appropriate Azure RBAC permissions.
- Never commit secrets or private SSH keys.
- Restrict SSH access to trusted IP addresses.
- Protect the main Git branch.
- Enable Azure DevOps pipeline approval checks.
- Restrict access to Terraform plan artifacts.
- Use state locking to prevent concurrent state modifications.
- Enable storage account recovery and appropriate backup protections.
- Use separate Terraform state files for different environments.

## 14. Troubleshooting

| Issue | Solution |
|---|---|
| Terraform not recognized | Install Terraform and configure PATH |
| Azure authentication failed | Run az login and verify subscription |
| Backend initialization error | Run terraform init -reconfigure |
| Storage access denied | Verify Storage Blob Data Contributor |
| Azure authorization failed | Verify Azure RBAC permissions |
| Storage account name unavailable | Use a globally unique name |
| VM deployment failed | Verify VM size and regional availability |
| SSH connection failed | Check NSG, public IP and SSH key |
| Pipeline validation failed | Review Terraform syntax and variables |
| Approval not triggered | Verify Azure DevOps environment checks |

## 15. Cleanup and Destroy Resources

To avoid unnecessary Azure charges, destroy development infrastructure after testing.

Navigate to:

terraform/environments/dev

Execute:

terraform plan -destroy

Review the proposed changes.

Destroy the development infrastructure:

terraform destroy

Confirm the deletion.

Important:

Do not delete the bootstrap state storage account until you no longer need the Terraform state or any further infrastructure management.

The state storage account is protected by prevent_destroy in the bootstrap configuration.

After confirming that the state is no longer needed, remove the bootstrap infrastructure separately through a controlled cleanup procedure.

## 16. Expected Project Outcome

After successful implementation, the project demonstrates:

- Automated Azure infrastructure provisioning.
- Terraform Infrastructure as Code.
- GitHub source control integration.
- Azure Blob Storage remote state management.
- Azure networking and VM provisioning.
- Azure DevOps CI/CD automation.
- Terraform Plan and Apply stages.
- Manual deployment approvals.
- Azure RBAC and identity management.

## 17. Skills Demonstrated

- Microsoft Azure Administration
- Terraform
- Infrastructure as Code
- Azure Resource Manager
- Azure Virtual Networks
- Network Security Groups
- Azure Virtual Machines
- Azure Storage
- Terraform Remote Backend
- Git and GitHub
- Azure DevOps
- YAML Pipelines
- CI/CD
- Workload Identity Federation
- RBAC
- Infrastructure Automation
- Linux Administration

## 18. Future Enhancements

The project can be extended with:

1. Multiple environments (Dev, QA and Production).
2. Terraform reusable modules.
3. Azure Key Vault integration.
4. Private Virtual Machines.
5. Azure Bastion.
6. Azure Monitor and Log Analytics.
7. Terraform security scanning with Checkov.
8. Automated infrastructure testing.
9. Branch policies and pull request validation.
10. Azure Policy and compliance controls.

## 19. Author

**Vishal Gharat**

System Administrator | Aspiring Azure DevOps Engineer

Technical Skills:

- Microsoft Azure
- Terraform
- Azure DevOps
- Git and GitHub
- Docker
- Kubernetes
- Linux
- CI/CD Pipelines

## 20. Conclusion

This project demonstrates how Terraform and Azure DevOps can be integrated to automate Azure infrastructure provisioning.

By implementing remote state management, infrastructure validation, automated planning, approval-based deployment and infrastructure cleanup, this project provides practical experience with real-world DevOps workflows.

It serves as a hands-on portfolio project for Azure DevOps Engineer, Cloud Engineer and Infrastructure Engineer roles.
