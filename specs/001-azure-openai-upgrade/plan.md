# Implementation Plan: Azure OpenAI to AI Foundry Upgrade Test

**Branch**: `001-azure-openai-upgrade` | **Date**: 2025-10-30 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/001-azure-openai-upgrade/spec.md`

**Note**: This template is filled in by the `/speckit.plan` command. See `.specify/templates/commands/plan.md` for the execution workflow.

## Summary

Create a reproducible test case demonstrating Azure OpenAI to AI Foundry in-place upgrade using Terraform. The test validates that changing the resource kind from "OpenAI" to "AIServices" results in an in-place update rather than resource recreation, and confirms that the API key and endpoint remain unchanged during the upgrade process. This ensures zero-downtime upgrades for production scenarios.

## Technical Context

**Terraform Version**: >= 1.5.0 (required for modern Azure provider features)  
**Primary Dependencies**: Azure Provider (azurerm) >= 3.80.0, Azure CLI for authentication  
**State Backend**: Local state for test case simplicity (remote state optional for team collaboration)  
**Testing**: terraform validate, terraform fmt, tflint, checkov/tfsec for security scanning, manual verification via Azure Portal and API calls  
**Target Platform**: Azure Cloud, any region supporting Cognitive Services (recommend East US or West Europe for testing)
**Project Type**: infrastructure (single workspace with test configurations)  
**Performance Goals**: Initial deployment <5min, plan execution <30s, in-place upgrade <3min  
**Constraints**: Lowest-cost SKU (S0 or Free tier), test environment only, resources must be easily destroyable  
**Scale/Scope**: Single resource deployment, single environment, focused test case validation

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

**Phase 0 Initial Assessment:**

**Infrastructure as Code First**: ✅ All infrastructure defined in Terraform code  
**State Management**: ⚠️ Local state for test case - **Exception Justified** (see Complexity Tracking)  
**Modular Design**: ✅ Single-purpose test configuration, no module duplication needed  
**Security by Default**: ✅ Sensitive outputs, security scanning configured  
**Validation Pipeline**: ✅ terraform validate, fmt, tflint, checkov/tfsec configured

**Phase 1 Re-Assessment (Post-Design):**

**Infrastructure as Code First**: ✅ PASS - All resources in Terraform configuration, no manual provisioning  
**State Management**: ⚠️ EXCEPTION APPROVED - Local state acceptable for isolated test case  
**Modular Design**: ✅ PASS - Test case structure appropriate for single-resource validation  
**Security by Default**: ✅ PASS - API keys marked sensitive, HTTPS endpoints, minimal permissions documented  
**Validation Pipeline**: ✅ PASS - Multi-layer validation (static analysis + runtime verification) defined

**Overall Assessment**: APPROVED with documented exception for state management

## Project Structure

### Documentation (this feature)

```text
specs/[###-feature]/
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output (/speckit.plan command)
├── data-model.md        # Phase 1 output (/speckit.plan command)
├── quickstart.md        # Phase 1 output (/speckit.plan command)
├── contracts/           # Phase 1 output (/speckit.plan command)
└── tasks.md             # Phase 2 output (/speckit.tasks command - NOT created by /speckit.plan)
```

### Source Code (repository root)

```text
terraform/
├── main.tf                  # Primary resource definitions
├── variables.tf             # Input variables
├── outputs.tf              # Endpoint and API key outputs
├── providers.tf            # Azure provider configuration
├── terraform.tfvars        # Variable values (git-ignored for secrets)
└── versions.tf             # Terraform and provider version constraints

tests/
├── validate.sh             # Validation script for resource properties
└── README.md               # Test execution instructions

docs/
└── upgrade-process.md      # Step-by-step upgrade documentation

.gitignore                  # Terraform state and secrets
README.md                   # Project overview and usage
```

**Structure Decision**: Single infrastructure project layout. All Terraform configuration in dedicated `terraform/` directory following standard Terraform module structure. Tests directory contains validation scripts. This structure supports the test case objective while maintaining clear separation of concerns and following Terraform best practices.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| Local state (Constitution II) | Test case isolation and reproducibility without external dependencies | Remote state adds Azure Storage dependency, service principal setup, and state locking complexity unnecessary for single-user sequential test execution. Test objective is validating upgrade behavior, not team collaboration. Documentation includes remote state setup for production adaptation. |

**Mitigation**: Documentation explicitly notes this is a test-environment exception. Production implementations must follow Constitution Principle II and use remote state with Azure Storage backend.

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| [e.g., 4th project] | [current need] | [why 3 projects insufficient] |
| [e.g., Repository pattern] | [specific problem] | [why direct DB access insufficient] |
