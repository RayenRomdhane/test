terraform {
    backend "azurerm" {
        resource_group_name   = "rg-demo-sg-terraform"
        storage_account_name  = "demosgterraform01"
        container_name        = "tfstate"
        key                   = "demo.terraform.tfstate"
    }
}
