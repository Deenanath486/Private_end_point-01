terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.110.0"
    }
  }

  # ---------------------------------------------------------------------------
  # Remote state backend (optional — uncomment and configure for team use)
  # ---------------------------------------------------------------------------
  # backend "azurerm" {
  #   resource_group_name  = "rg-tfstate"
  #   storage_account_name = "sttfstatedeena001"
  #   container_name       = "tfstate"
  #   key                  = "azure-pe-lab/dev/terraform.tfstate"
  # }
}

provider "azurerm" {
  features {
    resource_group {
      # Prevent accidental deletion of non-empty resource groups
      prevent_deletion_if_contains_resources = false
    }

    virtual_machine {
      # Do not delete OS disk automatically when VM is destroyed
      # Set to true if you want clean teardown during lab destroy
      delete_os_disk_on_deletion = true
    }

    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }
  }
}
