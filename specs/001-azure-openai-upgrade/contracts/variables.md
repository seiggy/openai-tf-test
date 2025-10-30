# Terraform Variables Contract

**Feature**: 001-azure-openai-upgrade  
**Purpose**: Define input variable requirements for Azure OpenAI to AI Foundry upgrade test

## Required Variables

### resource_group_name
```hcl
variable "resource_group_name" {
  type        = string
  description = "Name of the Azure Resource Group where Cognitive Services will be deployed"
  
  validation {
    condition     = length(var.resource_group_name) >= 1 && length(var.resource_group_name) <= 90
    error_message = "Resource group name must be between 1 and 90 characters."
  }
}
```

**Usage**: Must reference an existing resource group or create one in the same Terraform configuration.

---

### location
```hcl
variable "location" {
  type        = string
  description = "Azure region for resource deployment (e.g., eastus, westeurope)"
  
  validation {
    condition     = can(regex("^[a-z]+[a-z0-9]*$", var.location))
    error_message = "Location must be a valid Azure region identifier (lowercase, no spaces)."
  }
}
```

**Recommended Values**: `eastus`, `eastus2`, `westeurope`, `westus`, `centralus`

**Note**: Ensure the region supports Cognitive Services. Most major regions do.

---

### cognitive_account_name
```hcl
variable "cognitive_account_name" {
  type        = string
  description = "Name for the Cognitive Services account (must be globally unique)"
  
  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]{1,62}[a-zA-Z0-9]$", var.cognitive_account_name))
    error_message = "Name must be 3-64 characters, start and end with alphanumeric, and contain only alphanumeric and hyphens."
  }
}
```

**Naming Convention**: `tftest-openai-dev-{region}-{instance}`

**Example**: `tftest-openai-dev-eastus-001`

**Uniqueness**: Must be globally unique across all Azure subscriptions.

---

## Optional Variables

### sku_name
```hcl
variable "sku_name" {
  type        = string
  description = "Pricing tier for Cognitive Services (F0=Free, S0=Standard)"
  default     = "S0"
  
  validation {
    condition     = contains(["F0", "S0", "S1", "S2", "S3"], var.sku_name)
    error_message = "SKU must be one of: F0, S0, S1, S2, S3."
  }
}
```

**Recommendation**: Use `S0` for testing. `F0` limited to one per subscription.

---

### kind
```hcl
variable "kind" {
  type        = string
  description = "Cognitive Services kind: OpenAI for initial deployment, AIServices for upgrade"
  default     = "OpenAI"
  
  validation {
    condition     = contains(["OpenAI", "AIServices"], var.kind)
    error_message = "Kind must be either OpenAI or AIServices."
  }
}
```

**Usage Pattern**:
1. Initial deployment: Use `kind = "OpenAI"` (default)
2. Upgrade: Change to `kind = "AIServices"` in terraform.tfvars or variable override

---

### tags
```hcl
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
```

**Required Tags** (per constitution):
- Environment
- Project
- Purpose
- ManagedBy
- CreatedDate (auto-generated via timestamp function)

---

### public_network_access_enabled
```hcl
variable "public_network_access_enabled" {
  type        = bool
  description = "Enable public network access (set to false for private endpoint only)"
  default     = true
}
```

**Test Configuration**: Keep `true` for simplicity. Production may require `false` with private endpoints.

---

## Variable Files

### terraform.tfvars (example)
```hcl
# terraform.tfvars - User-specific configuration
# DO NOT commit this file to version control

resource_group_name     = "rg-openai-test"
location                = "eastus"
cognitive_account_name  = "tftest-openai-dev-eastus-001"
sku_name                = "S0"
kind                    = "OpenAI"  # Change to "AIServices" for upgrade

tags = {
  Environment = "test"
  Project     = "openai-upgrade-validation"
  Owner       = "your-email@example.com"
  Purpose     = "reproducible-test-case"
}
```

**Security Note**: Add `*.tfvars` to `.gitignore` to prevent accidental credential exposure.

---

## Variable Usage Examples

### Initial Deployment
```bash
terraform apply \
  -var="resource_group_name=rg-openai-test" \
  -var="location=eastus" \
  -var="cognitive_account_name=tftest-openai-dev-eastus-001" \
  -var="kind=OpenAI"
```

### Upgrade Deployment
```bash
# Option 1: Modify terraform.tfvars and re-apply
# Change: kind = "AIServices"
terraform apply

# Option 2: Override via command line
terraform apply -var="kind=AIServices"
```

---

## Validation Requirements

All variables must pass:
1. Type validation (enforced by Terraform)
2. Format validation (via validation blocks)
3. Business logic validation (via custom validation rules)
4. Azure API validation (at apply time)

**Failure Modes**:
- Invalid region → Azure API error during apply
- Duplicate name → Conflict error from Azure
- Invalid SKU → Provider validation error
- Invalid kind (typo) → Variable validation error

---

## Environment-Specific Overrides

### Development
```hcl
sku_name = "S0"
public_network_access_enabled = true
```

### Production (when adapting this test)
```hcl
sku_name = "S1"  # Higher performance tier
public_network_access_enabled = false  # Private endpoint only
```

---

## References

- Terraform Variable Documentation: Input variable syntax
- Azure Naming Conventions: Resource naming rules
- Constitution: Required tagging standards
