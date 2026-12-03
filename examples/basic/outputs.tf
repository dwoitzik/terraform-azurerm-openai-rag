output "openai_private_endpoint_ip" {
  description = "Internal IP of the Azure OpenAI Private Endpoint"
  value       = module.openai_rag.openai_private_endpoint_ip
}

output "search_private_endpoint_ip" {
  description = "Internal IP of the Azure AI Search Private Endpoint"
  value       = module.openai_rag.search_private_endpoint_ip
}

output "vnet_name" {
  description = "Name of the Virtual Network the Private Endpoints live in"
  value       = module.openai_rag.vnet_name
}
