terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.110.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "a0fec88b-e556-4a85-a713-702ac7f99dde"  # your subscription ID
  tenant_id       = "aef8786e-773f-45c1-981e-97d4839f3a3b"
}