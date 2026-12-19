# Azure AI Search & OpenAI: Zero-Trust RAG Networking

[![Terraform Registry](https://img.shields.io/badge/registry-dwoitzik%2Fopenai--rag-844FBA?logo=terraform)](https://registry.terraform.io/modules/dwoitzik/openai-rag/azurerm/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.txt)
[![CI](https://github.com/dwoitzik/terraform-azurerm-openai-rag/actions/workflows/tf-linter.yml/badge.svg)](https://github.com/dwoitzik/terraform-azurerm-openai-rag/actions/workflows/tf-linter.yml)

> **Status: pre-1.0.** CI runs `terraform fmt`, `validate`, `tflint` and Checkov on every push, but this has never been through `terraform plan`/`apply` against a real Azure subscription. That proves syntax, not that it works. Reaching 1.0 needs a real plan-and-apply pass, which needs the operator (an Azure subscription, credentials, and someone watching the apply).

Infrastructure-as-Code for wiring up Azure AI Search and Azure OpenAI for Retrieval-Augmented Generation (RAG) workloads without exposing either service to the public internet or relying on API keys.

Both services sit behind Private Endpoints on a dedicated subnet, with matching Private DNS zones linked to the VNet, and AI Search reaches OpenAI via a System-Assigned Managed Identity with `Cognitive Services OpenAI User` RBAC: no shared keys, no manual Private Endpoint approval step, no public network access enabled anywhere in the path.

```text
                    ┌──────────────────────────┐
                    │   Azure AI Search        │
                    │   (Vector Store)         │
                    └────────────┬─────────────┘
                                 │  RBAC: Cognitive Services OpenAI User
                                 │  (Managed Identity, no keys)
                    ┌────────────▼─────────────┐
                    │   Azure OpenAI Service   │
                    │   (Embeddings / Chat)    │
                    └──────────────────────────┘
          both behind Private Endpoints on snet-private-endpoints,
          both public_network_access_enabled = false
```

## Features

- **VNet-Isolated**: both services reachable only via Private Endpoint; `public_network_access_enabled = false` on both.
- **Identity Chaining, No Keys**: AI Search authenticates to OpenAI via its own Managed Identity and an RBAC role assignment, not a shared access key.
- **Automated Private DNS**: `privatelink.openai.azure.com` and `privatelink.search.windows.net` zones created and linked to the VNet, so name resolution just works.
- **NSG on the Private Endpoints subnet** with an explicit deny for inbound internet traffic. Azure's default rules already drop that traffic; the rule documents the intent.
- **Logging (opt-in)**: set `log_analytics_workspace_id` to send the OpenAI and AI Search resource logs to a workspace.
- **Parametrized Inputs**: clean `variables.tf`, no hardcoded values.

## Prerequisites

- Terraform `>= 1.5.0`
- Azure CLI (`az login`)
- Active Azure Subscription with permissions to create Cognitive Services and AI Search instances

## Usage

The module lives at the repository root and is published on the [Terraform Registry](https://registry.terraform.io/modules/dwoitzik/openai-rag/azurerm/latest). It does not configure the `azurerm` provider itself, so the caller supplies the provider block:

```hcl
provider "azurerm" {
  features {}
}

module "openai_rag" {
  source  = "dwoitzik/openai-rag/azurerm"
  version = "~> 0.3"

  location             = "westeurope"
  resource_group_name  = "rg-rag-blueprint"
  openai_account_name  = "oai-rag-prod-001"   # must be globally unique
  search_service_name  = "srch-rag-prod-001"  # must be globally unique
  search_replica_count = 3                    # 3+ recommended for SLA; 1 for dev/test
}
```

Then deploy:

```bash
terraform init
terraform plan
terraform apply
```

A complete, runnable configuration is in [`examples/basic`](examples/basic).

Since both services are VNet-isolated, you'll need a client inside the VNet (a jumpbox, VPN, or peered network) to actually query them after deploying. That's the point.

## Logging

By default the module creates no diagnostic settings, so neither service keeps a record of who called it. With `log_analytics_workspace_id` set, it sends the Azure OpenAI categories `Audit` and `RequestResponse` and the AI Search category `OperationLogs` (plus metrics for both) to that workspace. The module does not create the workspace or any alerts.

## Known limitations

- "Zero trust" in the title means two things here and nothing more: both services are reachable only through private endpoints, and both have key-based authentication switched off. The NSG still admits all traffic from the `VirtualNetwork` service tag through Azure's default rule, and there are no outbound rules.
- The VNet (`10.0.0.0/16`) and the endpoint subnet (`10.0.1.0/24`) are fixed in the code. The module creates its own VNet and cannot be dropped into an existing hub and spoke without changes.
- The provider constraint is `azurerm ~> 3.100`. A migration to azurerm 4 is open.

## Upgrading from 0.2.x

0.3.0 adds the input `log_analytics_workspace_id`. Its default reproduces 0.2.x, so an existing deployment plans with no changes.

## Upgrading from 0.1.x

- The module moved from the `terraform/` subdirectory to the repository root. Drop the `//terraform` suffix from `source` (for example `git::https://github.com/dwoitzik/terraform-azurerm-openai-rag.git//terraform?ref=v0.1.0` becomes `dwoitzik/openai-rag/azurerm` with `version = "~> 0.2"`).
- The module no longer contains a `provider "azurerm"` block. Callers configure the provider themselves, as in the example above. Provider configuration inside a reusable module prevents `count`, `for_each` and `depends_on` on the module call.
- `terraform.tfvars.example` was removed; its values now live in [`examples/basic/main.tf`](examples/basic/main.tf).
- Resource addresses, inputs and outputs are unchanged, so no `moved` blocks or state operations are needed.

## Repository Structure

```text
.
├── main.tf                  # VNet, Private DNS, OpenAI, AI Search, Private Endpoints, RBAC
├── variables.tf             # Input variable definitions
├── outputs.tf               # Private endpoint IPs & RBAC assignment ID
├── versions.tf              # Terraform and provider version constraints
├── examples/
│   └── basic/               # Minimal runnable example with provider configuration
└── README.md
```

## Reference

Generated with [terraform-docs](https://terraform-docs.io) from `.terraform-docs.yml`.

<!-- BEGIN_TF_DOCS -->
### Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.5.0 |
| azurerm | ~> 3.100 |

### Providers

| Name | Version |
| ---- | ------- |
| azurerm | ~> 3.100 |

### Resources

| Name | Type |
| ---- | ---- |
| [azurerm_cognitive_account.openai](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/cognitive_account) | resource |
| [azurerm_monitor_diagnostic_setting.openai](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_monitor_diagnostic_setting.search](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_network_security_group.endpoints_nsg](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_group) | resource |
| [azurerm_private_dns_zone.openai_dns](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_dns_zone) | resource |
| [azurerm_private_dns_zone.search_dns](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_dns_zone) | resource |
| [azurerm_private_dns_zone_virtual_network_link.openai_vnet_link](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_dns_zone_virtual_network_link) | resource |
| [azurerm_private_dns_zone_virtual_network_link.search_vnet_link](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_dns_zone_virtual_network_link) | resource |
| [azurerm_private_endpoint.pe_openai](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_endpoint) | resource |
| [azurerm_private_endpoint.pe_search](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_endpoint) | resource |
| [azurerm_resource_group.rg](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group) | resource |
| [azurerm_role_assignment.search_to_openai](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_search_service.search](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/search_service) | resource |
| [azurerm_subnet.endpoints](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet) | resource |
| [azurerm_subnet_network_security_group_association.endpoints_nsg](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_network_security_group_association) | resource |
| [azurerm_virtual_network.vnet](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_network) | resource |

### Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | Azure Region for all resources (e.g., westeurope) | `string` | `"westeurope"` | no |
| log\_analytics\_workspace\_id | Resource ID of a Log Analytics workspace. When set, the module sends the Azure OpenAI logs (Audit, RequestResponse) and the AI Search OperationLogs to it. Default null: no diagnostic settings. | `string` | `null` | no |
| openai\_account\_name | Globally unique name for the Azure OpenAI Cognitive Services Account | `string` | `"oai-rag-prod-dw-1337"` | no |
| resource\_group\_name | Name of the resource group | `string` | `"rg-rag-blueprint"` | no |
| search\_replica\_count | Number of AI Search replicas. Minimum 3 recommended for SLA on index updates and queries (CKV\_AZURE\_208/209). Set to 1 for dev/test. | `number` | `3` | no |
| search\_service\_name | Globally unique name for the Azure AI Search Service | `string` | `"srch-rag-prod-dw-1337"` | no |

### Outputs

| Name | Description |
| ---- | ----------- |
| openai\_private\_endpoint\_ip | The internal IP address of the Azure OpenAI instance |
| rbac\_assignment\_id | The ID of the Role Assignment granting Search access to OpenAI |
| search\_private\_endpoint\_ip | The internal IP address of the Azure AI Search instance |
| vnet\_name | The name of the injected Virtual Network |
<!-- END_TF_DOCS -->

## Known Limitations

This module creates its own VNet (`10.0.0.0/16`) rather than injecting into an existing one. If you want this peered into a larger hub-and-spoke topology, peer `azurerm_virtual_network.vnet` manually or adapt the module to accept an existing VNet (see [azure-acme-cert-automation](https://github.com/dwoitzik/azure-acme-cert-automation) for that pattern). It also doesn't provision the client/jumpbox you'll need to actually reach these VNet-isolated endpoints.

---

## Write-up

Read the full technical breakdown (Private DNS automation, Identity Chaining, and why the old Shared-Private-Link-auto-approval approach was replaced with Private Endpoints):

**[Automating Azure OpenAI RAG with Zero-Trust Networking →](https://woitzik.dev/blog/azure-rag-shared-private-link-automation/)**

---

## License

MIT: free to use, modify, and distribute.

*Built by [David Woitzik](https://woitzik.dev) · [LinkedIn](https://linkedin.com/in/david-woitzik)*
