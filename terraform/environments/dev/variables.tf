
variable "location" {
  description = "Azure region"
  type        = string
  default     = "Central India"
}

variable "resource_group_name" {
  description = "Resource group name"
  type        = string
  default     = "rg-terraform-dev"
}

variable "vm_size" {
  description = "Azure VM size"
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "Linux VM administrator"
  type        = string
  default     = "azureadmin"
}

variable "admin_ssh_public_key" {
  description = "SSH public key"
  type        = string
}

variable "allowed_ssh_cidr" {
  description = "Your public IP address in CIDR notation"
  type        = string
}

variable "tags" {
  type = map(string)

  default = {
    environment = "dev"
    project     = "terraform-devops"
    managed_by  = "terraform"
  }
}
