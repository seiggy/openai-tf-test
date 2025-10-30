variable "subscription_id" {
  type        = string
  description = "Azure subscription ID where resources will be deployed"

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.subscription_id))
    error_message = "Subscription ID must be a valid GUID format."
  }
}

variable "resource_group_name" {
  type        = string
  description = "Name of the Azure Resource Group where Cognitive Services will be deployed"

  validation {
    condition     = length(var.resource_group_name) >= 1 && length(var.resource_group_name) <= 90
    error_message = "Resource group name must be between 1 and 90 characters."
  }
}

variable "location" {
  type        = string
  description = "Azure region for resource deployment (e.g., eastus, westeurope)"

  validation {
    condition     = can(regex("^[a-z]+[a-z0-9]*$", var.location))
    error_message = "Location must be a valid Azure region identifier (lowercase, no spaces)."
  }
}

variable "cognitive_account_name" {
  type        = string
  description = "Name for the Cognitive Services account (must be globally unique)"

  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]{1,62}[a-zA-Z0-9]$", var.cognitive_account_name))
    error_message = "Name must be 3-64 characters, start and end with alphanumeric, and contain only alphanumeric and hyphens."
  }
}

variable "sku_name" {
  type        = string
  description = "Pricing tier for Cognitive Services (F0=Free, S0=Standard)"
  default     = "S0"

  validation {
    condition     = contains(["F0", "S0", "S1", "S2", "S3"], var.sku_name)
    error_message = "SKU must be one of: F0, S0, S1, S2, S3."
  }
}

variable "kind" {
  type        = string
  description = "Cognitive Services kind: OpenAI for initial deployment, AIServices for upgrade"
  default     = "OpenAI"

  validation {
    condition     = contains(["OpenAI", "AIServices"], var.kind)
    error_message = "Kind must be either OpenAI or AIServices."
  }
}

variable "tags" {
  type        = map(string)
  description = "Resource tags for organization and cost tracking"
  default = {
    Environment = "test"
    Project     = "openai-upgrade-validation"
    Purpose     = "reproducible-test-case"
    ManagedBy   = "terraform"
  }
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Enable public network access (set to false for private endpoint only)"
  default     = true
}
