output "cognitive_account_id" {
  description = "The fully qualified Azure Resource ID of the Cognitive Services account"
  value       = azurerm_cognitive_account.main.id
  sensitive   = false
}

output "cognitive_account_endpoint" {
  description = "The HTTPS endpoint URL for API access"
  value       = azurerm_cognitive_account.main.endpoint
  sensitive   = false
}

output "cognitive_account_primary_key" {
  description = "The primary access key for API authentication"
  value       = azurerm_cognitive_account.main.primary_access_key
  sensitive   = true
}

output "cognitive_account_secondary_key" {
  description = "The secondary access key for API authentication and key rotation"
  value       = azurerm_cognitive_account.main.secondary_access_key
  sensitive   = true
}

output "cognitive_account_kind" {
  description = "The kind of Cognitive Services account (OpenAI or AIServices)"
  value       = azurerm_cognitive_account.main.kind
  sensitive   = false
}

output "cognitive_account_location" {
  description = "The Azure region where the resource is deployed"
  value       = azurerm_cognitive_account.main.location
  sensitive   = false
}
