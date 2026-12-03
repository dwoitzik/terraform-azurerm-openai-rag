provider "azurerm" {
  features {}
}

module "openai_rag" {
  source = "../../"

  location            = "westeurope"
  resource_group_name = "rg-rag-blueprint"

  # Both names must be globally unique.
  openai_account_name  = "oai-rag-prod-001"
  search_service_name  = "srch-rag-prod-001"
  search_replica_count = 3
}
