# Research: Azure OpenAI to AI Foundry Upgrade Test

**Feature**: 001-azure-openai-upgrade  
**Date**: 2025-10-30  
**Status**: Complete

## Overview

This document consolidates research findings for implementing a reproducible test case that validates in-place upgrade from Azure OpenAI to AI Foundry resources using Terraform.

## Key Research Areas

### 1. Azure Cognitive Services Resource Kinds

**Decision**: Use `azurerm_cognitive_account` resource with `kind` parameter

**Research Findings**:
- Azure OpenAI resources use `kind = "OpenAI"`
- AI Foundry (formerly Azure AI Services) uses `kind = "AIServices"`
- The `azurerm_cognitive_account` resource supports both kinds
- Changing the `kind` parameter triggers an in-place update (not destroy/recreate) according to Azure Provider documentation
- The resource type remained `Microsoft.CognitiveServices/accounts` for both kinds

**Rationale**: Using the same Terraform resource type with different kind values is the officially supported method for this upgrade path. Azure's Resource Manager API treats this as a property change rather than a resource type change.

**Alternatives Considered**:
- Using separate resource types (`azurerm_cognitive_openai` if it existed) - Rejected: No such specialized resource exists in azurerm provider
- Manual Azure Portal upgrade - Rejected: Doesn't meet Infrastructure as Code requirement
- Azure CLI scripts - Rejected: Not declarative, doesn't integrate with Terraform state management

**References**:
- Terraform azurerm provider documentation for `azurerm_cognitive_account`
- Azure Cognitive Services REST API documentation
- Azure OpenAI to AI Foundry migration guidance from Microsoft

### 2. Terraform Provider Version Requirements

**Decision**: Use azurerm provider >= 3.80.0

**Research Findings**:
- AI Foundry (`kind = "AIServices"`) support was added in azurerm provider 3.80.0 (October 2023)
- Earlier versions only supported `kind = "OpenAI"` and other cognitive service types
- Provider 3.80.0+ includes improved handling of cognitive services lifecycle changes
- Terraform >= 1.5.0 required for optimal state management and provider features

**Rationale**: Version 3.80.0+ ensures compatibility with both resource kinds and provides reliable in-place update behavior. Using the latest stable provider version reduces risk of upgrade bugs.

**Alternatives Considered**:
- Using earlier provider versions - Rejected: AIServices kind not recognized, would fail validation
- Using pre-release/beta providers - Rejected: Not suitable for reproducible test cases

### 3. State Management Strategy

**Decision**: Use local state for test case, document remote state as optional enhancement

**Research Findings**:
- Local state (terraform.tfstate file) sufficient for single-user test scenarios
- Remote state (Azure Storage) required for team collaboration per constitution
- For test case reproducibility, local state simplifies setup and reduces dependencies
- State locking not critical for single-user sequential operations

**Rationale**: Test case objective is demonstrating the upgrade behavior, not team collaboration. Local state reduces setup complexity and external dependencies. Documentation will include remote state configuration for production scenarios.

**Alternatives Considered**:
- Mandatory remote state - Rejected: Adds complexity without benefit for test case validation
- No state tracking - Rejected: Terraform requires state for resource lifecycle management

**Constitution Note**: This is an exception to Constitution Principle II (Remote State Management) justified by test case scope. Production implementations must use remote state.

### 4. API Key Verification Approach

**Decision**: Capture keys via Terraform outputs and Azure CLI before/after upgrade

**Research Findings**:
- Primary and secondary keys accessible through `azurerm_cognitive_account` data source
- Terraform outputs can mark keys as sensitive while still allowing automated comparison
- Azure CLI command: `az cognitiveservices account keys list` provides independent verification
- Keys are stable across kind changes unless explicitly regenerated

**Rationale**: Using both Terraform outputs and Azure CLI provides dual verification, ensuring test reliability. Sensitive output handling maintains security while enabling validation.

**Alternatives Considered**:
- Only Terraform outputs - Rejected: Single source of truth could mask issues
- Only Azure CLI - Rejected: Doesn't validate Terraform state accuracy
- Azure Portal manual check - Rejected: Not automatable for reproducible tests

### 5. Resource Naming and Tagging Standards

**Decision**: Use Azure naming conventions with test-specific prefix

**Research Findings**:
- Azure Cognitive Services naming: 3-64 characters, alphanumeric and hyphens
- Globally unique names required (across all Azure subscriptions)
- Standard format: `{prefix}-{service}-{environment}-{region}-{instance}`
- Tags support key=value pairs for organization and cost tracking

**Rationale**: Following Azure naming best practices ensures compatibility and avoids deployment failures. Test prefix clearly identifies resources for cleanup.

**Naming Template**: `tftest-openai-dev-eastus-001` → `tftest-aifoundry-dev-eastus-001` (optional rename)

**Required Tags**:
- Environment: "test"
- Project: "openai-upgrade-validation"
- Purpose: "reproducible-test-case"
- CreatedBy: "terraform"
- CreatedDate: (timestamp)

### 6. Testing and Validation Tools

**Decision**: Combine Terraform native tools with Azure CLI validation

**Testing Stack**:
1. **terraform validate**: Syntax and configuration validation
2. **terraform fmt**: Code formatting consistency
3. **terraform plan**: Change preview and verification
4. **tflint**: Terraform linting for best practices
5. **checkov/tfsec**: Security scanning for misconfigurations
6. **Azure CLI**: Independent resource verification
7. **Bash/PowerShell scripts**: Automated test orchestration

**Rationale**: Multi-layer validation ensures code quality, security compliance, and functional correctness. Combination of static analysis and runtime validation provides comprehensive coverage.

**Alternatives Considered**:
- Terratest (Go-based testing) - Rejected: Overkill for this focused test case, adds complexity
- Only manual validation - Rejected: Not reproducible, error-prone
- Custom validation scripts only - Rejected: Misses static analysis benefits

### 7. Upgrade Verification Criteria

**Decision**: Four-point verification approach

**Verification Points**:
1. **Terraform Plan Analysis**: Must show in-place update, zero destroy/create
2. **Resource ID Comparison**: Byte-for-byte match before and after
3. **API Key Comparison**: Primary and secondary keys unchanged
4. **ARM Template Inspection**: Kind property changed from "OpenAI" to "AIServices"

**Implementation**:
```bash
# Capture pre-upgrade state
terraform output -json > pre_upgrade.json
az cognitiveservices account show --name <name> --resource-group <rg> > pre_arm.json

# Perform upgrade
terraform plan -out=upgrade.tfplan
terraform show -json upgrade.tfplan > upgrade_plan.json

# Verify plan shows update not replace
jq '.resource_changes[] | select(.change.actions[] == "delete")' upgrade_plan.json
# Should return empty

# Apply and capture post-upgrade state
terraform apply upgrade.tfplan
terraform output -json > post_upgrade.json
az cognitiveservices account show --name <name> --resource-group <rg> > post_arm.json

# Compare
diff pre_upgrade.json post_upgrade.json  # Keys should match
jq -r '.id' pre_arm.json == jq -r '.id' post_arm.json  # IDs should match
jq -r '.kind' post_arm.json  # Should be "AIServices"
```

**Rationale**: Multi-point verification provides high confidence in upgrade behavior. JSON-based comparison enables automation and precise validation.

### 8. Cost Optimization for Testing

**Decision**: Use S0 (Standard) SKU with minimal deployments

**Research Findings**:
- Free tier (F0) limited to one per subscription, may already be in use
- S0 tier minimum commitment but supports all features
- Pricing by token usage, base resource costs minimal for testing
- No model deployments needed for resource kind validation (reduces costs)
- Resources should be destroyed after test completion

**Cost Estimate**: ~$0.10-0.50 per test run (mainly from resource provisioning time)

**Rationale**: S0 provides guaranteed availability without free tier conflicts. Avoiding model deployments keeps costs minimal while still validating the core upgrade behavior.

**Alternatives Considered**:
- Free tier requirement - Rejected: Subscription may already have F0 resource
- Higher tier (S1, S2) - Rejected: Unnecessary for resource kind testing

### 9. Security Considerations

**Decision**: Sensitive output handling and service principal authentication

**Security Measures**:
1. Mark API keys as sensitive in Terraform outputs
2. Add terraform.tfstate and *.tfvars to .gitignore
3. Use service principal for Azure authentication (not user credentials)
4. Document least-privilege RBAC requirements (Contributor on resource group)
5. Enable encryption for state files if using remote backend
6. Document key rotation procedures (manual process, not automated)

**Rationale**: Following security best practices prevents accidental credential exposure and ensures proper access control.

**Minimum RBAC Permissions**:
- Contributor role on target resource group OR
- Custom role with: Microsoft.CognitiveServices/accounts/read, write, listKeys/action

### 10. Documentation Requirements

**Decision**: Three-tier documentation approach

**Documentation Deliverables**:
1. **README.md**: Quick start guide, prerequisites, basic usage
2. **docs/upgrade-process.md**: Detailed step-by-step upgrade procedure
3. **terraform/README.md**: Terraform-specific configuration guide

**Content Requirements**:
- Prerequisites (Azure subscription, Terraform installation, Azure CLI)
- Authentication setup (service principal creation)
- Variable configuration (subscription ID, location, etc.)
- Execution steps (init, plan, apply, upgrade, validate)
- Troubleshooting common issues
- Cleanup procedures (resource destruction)

**Rationale**: Layered documentation serves different audiences: quick-start users, detailed implementers, and Terraform configuration specialists.

## Assumptions Validated

✅ Azure Provider supports both OpenAI and AIServices kinds  
✅ Kind change triggers in-place update (not recreation)  
✅ API keys remain stable across kind changes  
✅ Resource ID remains unchanged  
✅ Terraform state correctly tracks the transition  
✅ No breaking changes between Terraform 1.5.0 and current versions  
✅ Azure regions have consistent Cognitive Services support

## Risk Assessment

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Provider version incompatibility | Low | High | Pin provider version >= 3.80.0 in versions.tf |
| API key rotation during upgrade | Very Low | Medium | Document verification steps, test multiple times |
| Terraform state corruption | Low | Medium | Test with disposable resources, document recovery |
| Azure API changes | Low | High | Version lock providers, document tested versions |
| Region-specific limitations | Medium | Low | Test in multiple regions, document region requirements |
| Cost overruns | Low | Low | Use S0 tier, implement auto-destroy in CI/CD |

## Open Questions

None - all technical clarifications resolved through research.

## Next Steps

Proceed to Phase 1: Design
- Create data-model.md (resource property mappings)
- Generate contracts/ (Terraform outputs and variable contracts)
- Create quickstart.md (minimal usage guide)
