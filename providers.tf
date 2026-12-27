# ── Which plugins Terraform needs, and which Azure account it talks to ──
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.55"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  subscription_id = var.subscription_id # required since provider v4
  features {
    key_vault {
      # Only purge when purge protection is off (the lab default)
      purge_soft_delete_on_destroy    = !var.purge_protection
      recover_soft_deleted_key_vaults = true
    }
  }
}

data "azurerm_client_config" "current" {}
