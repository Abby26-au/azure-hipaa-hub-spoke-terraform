# ── Settings you fill in (terraform.tfvars) ──
variable "subscription_id" {
  description = "Your Azure subscription ID. Never commit this."
  type        = string
}

variable "yourname" {
  description = "Suffix for resource names. Key Vault and Storage names are global, so add digits."
  type        = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,11}$", var.yourname))
    error_message = "Use 3-12 characters: lowercase letters and numbers, starting with a letter."
  }
}

variable "network_watcher_name" {
  description = "Name of the Network Watcher that already exists in your region."
  type        = string
  default     = "NetworkWatcher_eastus2"
}

variable "network_watcher_rg" {
  description = "Resource group of that Network Watcher."
  type        = string
  default     = "NetworkWatcherRG"
}

# ── Settings with safe lab defaults ──
variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "eastus2"
}

variable "bastion_sku" {
  description = "Basic is enough to reach peered spokes. Standard adds native client and file copy."
  type        = string
  default     = "Basic"
}

variable "purge_protection" {
  description = "false = lab can be destroyed cleanly. true = production. Turning it on cannot be undone."
  type        = bool
  default     = false
}

variable "enable_test_vm" {
  description = "Adds one small VM in Spoke 1 that generates traffic, so the firewall logs show real blocks."
  type        = bool
  default     = false
}

variable "test_vm_size" {
  description = "Change this if your region has no capacity for the default size."
  type        = string
  default     = "Standard_E2bs_v5"
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default = {
    project     = "hipaa-hub-spoke"
    environment = "lab"
    managed_by  = "terraform"
    compliance  = "hipaa"
  }
}

# ── Address plan: no two ranges may overlap ──
variable "hub_address_space" {
  type    = string
  default = "10.0.0.0/16"
}

variable "hub_firewall_subnet" {
  type    = string
  default = "10.0.1.0/26"
}

variable "hub_bastion_subnet" {
  type    = string
  default = "10.0.2.0/26" # Azure requires /26 or larger
}

variable "hub_gateway_subnet" {
  type    = string
  default = "10.0.3.0/27"
}

variable "hub_shared_subnet" {
  type    = string
  default = "10.0.4.0/24"
}

variable "spoke1_address_space" {
  type    = string
  default = "10.1.0.0/16"
}

variable "spoke1_app_subnet" {
  type    = string
  default = "10.1.1.0/24"
}

variable "spoke1_data_subnet" {
  type    = string
  default = "10.1.2.0/24"
}

variable "spoke2_address_space" {
  type    = string
  default = "10.2.0.0/16"
}

variable "spoke2_app_subnet" {
  type    = string
  default = "10.2.1.0/24"
}

variable "spoke2_data_subnet" {
  type    = string
  default = "10.2.2.0/24"
}
