# Feature Specification: Azure OpenAI to AI Foundry Upgrade Test

**Feature Branch**: `001-azure-openai-upgrade`  
**Created**: 2025-10-30  
**Status**: Draft  
**Input**: User description: "this project is creating a reproducable test case. We want to accomplish 3 things - 1: create a terraform deployment that creates an Azure OpenAI resource, outputs the endpoint and API key. 2: swap from Azure OpenAI Resource to a AI Foundry resource. This should change the 'kind' on the output ARM template from 'OpenAI' to 'AIServices', 3: Validate that the resouce is not destroyed, but only the ARM template kind value is changed producing an in-place upgrade. Also ensure that the API key has not rotated."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Initial Azure OpenAI Deployment (Priority: P1)

As an infrastructure engineer, I need to deploy an Azure OpenAI resource using Terraform so that I can provision the necessary AI services and capture essential connection details for applications.

**Why this priority**: This is foundational - without the initial deployment, there's nothing to upgrade. It establishes the baseline infrastructure and validates that basic Terraform provisioning works correctly.

**Independent Test**: Can be fully tested by running `terraform apply`, verifying the resource exists in Azure Portal, and confirming that the endpoint URL and API key are successfully output and functional for API calls.

**Acceptance Scenarios**:

1. **Given** no existing Azure OpenAI resources, **When** I run `terraform apply`, **Then** an Azure OpenAI resource is successfully created in Azure
2. **Given** the Terraform deployment completes, **When** I check the outputs, **Then** the endpoint URL and API key are displayed and valid
3. **Given** the Azure OpenAI resource is deployed, **When** I inspect the Azure resource, **Then** the ARM template shows `"kind": "OpenAI"`
4. **Given** the outputs are captured, **When** I make an API call using the endpoint and key, **Then** the Azure OpenAI service responds successfully

---

### User Story 2 - In-Place Upgrade to AI Foundry (Priority: P2)

As an infrastructure engineer, I need to upgrade an existing Azure OpenAI resource to an AI Foundry resource using Terraform so that I can adopt the newer service type without disrupting existing integrations.

**Why this priority**: This tests the core upgrade scenario - the critical behavior that the resource can be upgraded in-place without recreation, which is essential for production environments where downtime must be avoided.

**Independent Test**: Can be fully tested by modifying the Terraform configuration to change the resource kind, running `terraform plan` and `terraform apply`, then verifying the resource ID remains unchanged and the API key is preserved.

**Acceptance Scenarios**:

1. **Given** an existing Azure OpenAI resource deployed via Terraform, **When** I modify the configuration to specify AI Foundry resource type, **Then** `terraform plan` shows an in-place update (not destroy/recreate)
2. **Given** the plan shows in-place update, **When** I run `terraform apply`, **Then** the resource is successfully updated without being destroyed
3. **Given** the upgrade completes, **When** I inspect the Azure resource, **Then** the ARM template shows `"kind": "AIServices"`
4. **Given** the upgrade completes, **When** I retrieve the outputs, **Then** the endpoint URL remains the same
5. **Given** the upgrade completes, **When** I compare the API key before and after, **Then** the API key has not changed

---

### User Story 3 - Automated Validation Testing (Priority: P3)

As an infrastructure engineer, I need automated validation tests that verify the upgrade behavior so that I can confidently reproduce and demonstrate the in-place upgrade capability.

**Why this priority**: Automation ensures reproducibility and reduces manual verification effort, but the manual validation in US2 is sufficient for initial proof of concept.

**Independent Test**: Can be fully tested by running the automated test suite which provisions, upgrades, and validates the resource properties and API key consistency without manual intervention.

**Acceptance Scenarios**:

1. **Given** the Terraform configurations exist, **When** I run the automated test suite, **Then** it deploys the initial OpenAI resource successfully
2. **Given** the initial deployment succeeds, **When** the automated test continues, **Then** it captures the initial resource ID and API key
3. **Given** the initial state is captured, **When** the test performs the upgrade, **Then** it applies the AI Foundry configuration change
4. **Given** the upgrade completes, **When** the test validates the results, **Then** it confirms the resource ID is unchanged, kind is "AIServices", and API key matches the initial value
5. **Given** all validations pass, **When** the test completes, **Then** it produces a comprehensive test report with pass/fail status for each validation

---

### Edge Cases

- What happens when the Azure OpenAI resource has active deployments (models deployed)?
- What happens when the resource has diagnostic settings or monitoring configured?
- What happens when the resource has managed identity assignments?
- What happens when there are existing role-based access control (RBAC) assignments on the resource?
- What happens if the Terraform state becomes corrupted during the upgrade?
- What happens when network restrictions (private endpoints, firewall rules) are configured?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Infrastructure MUST provision an Azure OpenAI resource using declarative Terraform configuration
- **FR-002**: Terraform outputs MUST include the Azure OpenAI endpoint URL and API key after initial deployment
- **FR-003**: Infrastructure configuration MUST support modifying the resource kind from "OpenAI" to "AIServices"
- **FR-004**: Terraform plan MUST show an in-place update (not destroy/recreate) when changing resource kind
- **FR-005**: The Azure resource ID MUST remain unchanged after the upgrade operation
- **FR-006**: The API key MUST remain unchanged after the upgrade operation
- **FR-007**: The ARM template kind property MUST change from "OpenAI" to "AIServices" after upgrade
- **FR-008**: The endpoint URL MUST remain accessible and unchanged after upgrade
- **FR-009**: Infrastructure MUST support verification of resource properties before and after upgrade
- **FR-010**: Terraform state MUST accurately reflect the resource configuration after upgrade

### Infrastructure Requirements *(include for IaC features)*

- **Security**: API keys must be handled securely in Terraform outputs (marked as sensitive), HTTPS endpoints required for all API communication, service principal or managed identity authentication for Terraform operations
- **Compliance**: All infrastructure changes must be tracked in version control, Terraform state must be stored remotely with encryption, audit trail of resource modifications must be maintained
- **Performance**: Terraform plan execution should complete in under 1 minute, Terraform apply for initial deployment should complete in under 5 minutes, In-place upgrade should complete in under 3 minutes
- **Availability**: The upgrade operation should not cause service interruption, API endpoint must remain accessible throughout the upgrade, existing API calls should continue to function after upgrade
- **Cost**: Use the lowest-cost SKU suitable for testing purposes (S0 or Free tier if available), resources should be easily destroyable to avoid ongoing costs, infrastructure should support tags for cost tracking

### Key Entities

- **Azure OpenAI Resource**: The initial cognitive services resource with kind "OpenAI" that provides access to OpenAI models. Key attributes include resource ID, endpoint URL, API keys, location, and kind property.
- **AI Foundry Resource**: The upgraded cognitive services resource with kind "AIServices" that provides broader AI capabilities. Shares the same resource ID and connection details as the original OpenAI resource but with modified kind property in ARM template.
- **Terraform State**: The persistent state file that tracks the Azure resource lifecycle and configuration. Must correctly represent the resource transition without indicating recreation.
- **Terraform Outputs**: The exported values from the deployment including endpoint URL and API key. Must remain consistent across the upgrade operation.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Initial Terraform deployment completes successfully within 5 minutes and produces valid endpoint and API key outputs
- **SC-002**: Terraform plan for upgrade shows exactly one in-place update operation with zero destroy/create operations
- **SC-003**: Resource ID value remains byte-for-byte identical before and after the upgrade operation
- **SC-004**: API key value remains byte-for-byte identical before and after the upgrade operation
- **SC-005**: ARM template kind property changes from "OpenAI" to "AIServices" as verified through Azure Resource Manager API
- **SC-006**: Test case can be executed repeatedly with consistent results (100% reproducibility across 3+ test runs)
- **SC-007**: Endpoint URL remains accessible and returns valid responses after upgrade with zero downtime
- **SC-008**: Complete test execution (deploy, upgrade, validate, destroy) completes within 15 minutes

## Assumptions

- Azure subscription and appropriate permissions are available for resource provisioning
- Terraform backend for remote state storage is pre-configured (or local state is acceptable for this test case)
- Azure provider version supports both OpenAI and AIServices resource kinds
- Service principal or managed identity with Contributor role is available for Terraform authentication
- The upgrade from OpenAI to AIServices kind is supported by Azure Resource Manager
- Test will be executed in a non-production environment where resource recreation would be acceptable if testing fails
- Standard Azure naming conventions and resource group structure will be used
