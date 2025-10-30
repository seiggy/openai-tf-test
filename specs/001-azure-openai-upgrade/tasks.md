# Tasks: Azure OpenAI to AI Foundry Upgrade Test

**Branch**: `001-azure-openai-upgrade`  
**Date**: 2025-10-30  
**Input**: Design documents from `/specs/001-azure-openai-upgrade/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

## Implementation Strategy

This feature is organized into 3 independently testable user stories:

1. **User Story 1 (P1)**: Initial Azure OpenAI Deployment - MVP deliverable
2. **User Story 2 (P2)**: In-Place Upgrade to AI Foundry - Core validation objective
3. **User Story 3 (P3)**: Automated Validation Testing - Reproducibility enhancement

**MVP Scope**: User Story 1 provides a working Terraform deployment that creates Azure OpenAI resources and outputs credentials. This alone delivers value as a reusable infrastructure template.

**Incremental Delivery**: Each user story can be developed, tested, and delivered independently, enabling early validation and feedback.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Task Summary

- **Total Tasks**: 28
- **User Story 1 Tasks**: 13 (Initial deployment)
- **User Story 2 Tasks**: 8 (Upgrade validation)
- **User Story 3 Tasks**: 5 (Automation)
- **Polish Tasks**: 2 (Documentation)
- **Parallel Opportunities**: 15 tasks can run in parallel

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and Terraform structure

- [x] T001 Create project directory structure per implementation plan
- [x] T002 Create .gitignore file with Terraform state and secrets exclusions
- [x] T003 [P] Create terraform/versions.tf with Terraform >= 1.5.0 and azurerm >= 3.80.0 constraints
- [x] T004 [P] Create terraform/providers.tf with Azure provider configuration
- [x] T005 [P] Create tests/README.md with test execution instructions placeholder

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core Terraform infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [x] T006 Create terraform/variables.tf with all required and optional variable definitions per contracts/variables.md
- [x] T007 Create terraform/outputs.tf with output definitions per contracts/outputs.md (mark keys as sensitive)
- [x] T008 [P] Create terraform/terraform.tfvars.example with sample configuration values
- [x] T009 [P] Create docs/upgrade-process.md with upgrade workflow documentation structure

**Checkpoint**: Foundation ready - user story implementation can now begin in parallel

---

## Phase 3: User Story 1 - Initial Azure OpenAI Deployment (Priority: P1) 🎯 MVP

**Goal**: Deploy Azure OpenAI resource via Terraform and output endpoint/API key

**Independent Test**: Run `terraform init && terraform apply`, verify resource exists in Azure Portal, confirm outputs display endpoint and keys, test API connectivity

### Infrastructure Tasks

- [x] T010 [US1] Create terraform/main.tf with azurerm_resource_group resource (if creating new RG)
- [x] T011 [US1] Add azurerm_cognitive_account resource to terraform/main.tf with kind="OpenAI"
- [x] T012 [US1] Configure cognitive_account resource with location, sku_name, and tags from variables
- [x] T013 [US1] Add output blocks in terraform/outputs.tf for cognitive_account_id
- [x] T014 [US1] Add output blocks in terraform/outputs.tf for cognitive_account_endpoint
- [x] T015 [US1] Add output blocks in terraform/outputs.tf for cognitive_account_primary_key (sensitive)
- [x] T016 [US1] Add output blocks in terraform/outputs.tf for cognitive_account_secondary_key (sensitive)
- [x] T017 [US1] Add output block in terraform/outputs.tf for cognitive_account_kind

### Validation Tasks

- [x] T018 [P] [US1] Run terraform init in terraform/ directory
- [x] T019 [US1] Run terraform validate to verify configuration syntax
- [x] T020 [US1] Run terraform fmt to format all .tf files
- [x] T021 [US1] Create terraform.tfvars with real values (resource_group_name, location, cognitive_account_name)
- [x] T022 [US1] Run terraform plan and review for correctness (should show resource creation)

**Test Execution**:
```bash
cd terraform/
terraform init
terraform apply -auto-approve
terraform output -json > outputs.json
# Verify kind="OpenAI" in Azure Portal
# Test API endpoint accessibility
```

**Success Criteria**: 
- ✅ Resource created in Azure within 5 minutes
- ✅ Outputs display endpoint URL and API keys
- ✅ ARM template shows kind="OpenAI"
- ✅ API endpoint returns successful response

---

## Phase 4: User Story 2 - In-Place Upgrade to AI Foundry (Priority: P2)

**Goal**: Modify resource kind from "OpenAI" to "AIServices" and validate in-place update

**Independent Test**: Change kind variable to "AIServices", run `terraform plan` (verify shows update not replace), run `terraform apply`, compare resource IDs and keys before/after

### Upgrade Configuration Tasks

- [x] T023 [US2] Modify terraform/main.tf to use var.kind instead of hardcoded "OpenAI" for cognitive_account
- [x] T024 [US2] Update terraform.tfvars.example to document kind variable usage (OpenAI vs AIServices)
- [x] T025 [US2] Create tests/capture_baseline.sh script to save pre-upgrade outputs to files
- [x] T026 [US2] Create tests/compare_results.sh script to validate resource ID and key stability

### Validation Tasks

- [x] T027 [US2] Execute capture_baseline.sh to save initial state (IDs, keys, kind)
- [x] T028 [US2] Modify terraform.tfvars to change kind="AIServices"
- [x] T029 [US2] Run terraform plan and verify output shows "1 to change, 0 to destroy"
- [x] T030 [US2] Run terraform apply and capture post-upgrade outputs

**Test Execution**:
```bash
# Capture baseline
tests/capture_baseline.sh

# Perform upgrade
cd terraform/
# Edit terraform.tfvars: kind = "AIServices"
terraform plan -out=upgrade.tfplan
terraform apply upgrade.tfplan

# Validate
cd ../tests/
./compare_results.sh
```

**Success Criteria**:
- ✅ Terraform plan shows exactly "1 to change" (update in-place)
- ✅ Resource ID unchanged (byte-for-byte identical)
- ✅ API keys unchanged (byte-for-byte identical)
- ✅ Kind value changed to "AIServices"
- ✅ Endpoint remains accessible

---

## Phase 5: User Story 3 - Automated Validation Testing (Priority: P3)

**Goal**: Create automated test suite for reproducible validation

**Independent Test**: Run automated test script, verify it deploys, upgrades, validates, and reports pass/fail

### Automation Tasks

- [x] T031 [US3] Create tests/validate.sh automated test orchestration script per quickstart.md
- [x] T032 [US3] Add JSON parsing logic to validate.sh for terraform plan analysis (detect destroy operations)
- [x] T033 [US3] Add comparison logic to validate.sh for resource ID validation
- [x] T034 [US3] Add comparison logic to validate.sh for API key validation
- [x] T035 [US3] Add test report generation to validate.sh with pass/fail summary

**Test Execution**:
```bash
tests/validate.sh
# Should output comprehensive test report
```

**Success Criteria**:
- ✅ Script deploys initial resource automatically
- ✅ Script captures baseline state
- ✅ Script performs upgrade
- ✅ Script validates all criteria (ID stable, key stable, kind changed)
- ✅ Script produces test report with pass/fail status
- ✅ Test executes in <15 minutes

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Documentation, security scanning, and project completion

- [x] T036 Create README.md at repository root with project overview and quickstart guide
- [x] T037 Run security scanning (checkov or tfsec) on Terraform configuration and document results

---

## Dependencies & Execution Order

### User Story Completion Order

```
Phase 1 (Setup) → Phase 2 (Foundation)
                          ↓
                    Phase 3 (US1) ← MVP Complete
                          ↓
                    Phase 4 (US2) ← Core Validation
                          ↓
                    Phase 5 (US3) ← Automation
                          ↓
                    Phase 6 (Polish)
```

### Story Dependencies

- **US1**: No dependencies (can start after Foundation)
- **US2**: Depends on US1 (requires deployed resource to upgrade)
- **US3**: Depends on US1 and US2 (automates both workflows)

### Task Dependencies Within Stories

**US1 Dependencies**:
```
T006-T009 (Foundation) → T010 (Resource Group)
T010 → T011 (Cognitive Account)
T011 → T012 (Configure Resource)
T012 → T013-T017 (Outputs) [Parallel]
T013-T017 → T018-T022 (Validation) [Sequential]
```

**US2 Dependencies**:
```
US1 Complete → T023-T024 (Configuration) [Parallel]
T023-T024 → T025-T026 (Scripts) [Parallel]
T025-T026 → T027-T030 (Execution) [Sequential]
```

**US3 Dependencies**:
```
US2 Complete → T031-T035 (All tasks can be parallel initially)
T031-T035 → Integration testing
```

---

## Parallel Execution Examples

### Phase 1 - Parallel Opportunities
```bash
# Can be done simultaneously by different developers
Developer A: T003 (versions.tf)
Developer B: T004 (providers.tf)
Developer C: T005 (tests/README.md)
```

### Phase 2 - Parallel Opportunities
```bash
Developer A: T006 (variables.tf)
Developer B: T007 (outputs.tf)
Developer C: T008 (terraform.tfvars.example)
Developer D: T009 (upgrade-process.md)
```

### User Story 1 - Parallel Opportunities
```bash
# After T012 completes
Developer A: T013 (output: id)
Developer B: T014 (output: endpoint)
Developer C: T015 (output: primary_key)
Developer D: T016 (output: secondary_key)
Developer E: T017 (output: kind)
# T018 runs after all above complete
```

### User Story 2 - Parallel Opportunities
```bash
# Initial tasks
Developer A: T023 (modify main.tf)
Developer B: T024 (update example)

# Script creation
Developer A: T025 (capture_baseline.sh)
Developer B: T026 (compare_results.sh)
```

### User Story 3 - Parallel Opportunities
```bash
# All automation tasks can be developed in parallel initially
Developer A: T031 (validate.sh structure)
Developer B: T032 (JSON parsing logic)
Developer C: T033 (ID comparison)
Developer D: T034 (key comparison)
Developer E: T035 (report generation)
# Then integrate together
```

---

## Testing Strategy

**Per User Story Testing**:

1. **US1 Testing**: 
   - Manual: Deploy via terraform apply, verify in Portal
   - Validation: Run terraform output, test API endpoint
   - Success: Resource exists, outputs valid, kind="OpenAI"

2. **US2 Testing**:
   - Manual: Modify kind, run plan (verify update), apply
   - Validation: Compare IDs and keys before/after
   - Success: In-place update, no resource recreation, keys stable

3. **US3 Testing**:
   - Automated: Run validate.sh end-to-end
   - Validation: Review test report output
   - Success: All validations pass, reproducible execution

**Security Validation**:
- Run checkov/tfsec on all Terraform files
- Verify sensitive outputs marked correctly
- Confirm .gitignore includes state files and tfvars

---

## File Path Reference

All file paths are relative to repository root:

**Terraform Configuration**:
- `terraform/versions.tf` - Version constraints
- `terraform/providers.tf` - Provider configuration
- `terraform/variables.tf` - Input variables
- `terraform/outputs.tf` - Output definitions
- `terraform/main.tf` - Resource definitions
- `terraform/terraform.tfvars` - Variable values (git-ignored)
- `terraform/terraform.tfvars.example` - Example configuration

**Test Scripts**:
- `tests/README.md` - Test instructions
- `tests/capture_baseline.sh` - Pre-upgrade state capture
- `tests/compare_results.sh` - Validation comparison
- `tests/validate.sh` - Automated test orchestration

**Documentation**:
- `README.md` - Project overview
- `docs/upgrade-process.md` - Upgrade workflow documentation
- `.gitignore` - Git exclusions

---

## Validation Checklist

Before considering any user story complete:

### US1 Checklist
- [ ] Terraform init succeeds
- [ ] Terraform validate passes
- [ ] Terraform fmt applied
- [ ] Terraform plan shows resource creation
- [ ] Terraform apply succeeds within 5 minutes
- [ ] All outputs display correctly
- [ ] Azure Portal shows resource with kind="OpenAI"
- [ ] API endpoint responds to test call

### US2 Checklist
- [ ] Baseline state captured (IDs, keys, kind)
- [ ] Terraform plan shows "1 to change, 0 to destroy"
- [ ] No "delete" or "create" actions in plan
- [ ] Terraform apply succeeds within 3 minutes
- [ ] Resource ID matches pre-upgrade (diff shows no change)
- [ ] API keys match pre-upgrade (diff shows no change)
- [ ] Kind value changed to "AIServices"
- [ ] Endpoint remains accessible

### US3 Checklist
- [ ] Automated script runs without manual intervention
- [ ] Script deploys initial resource
- [ ] Script captures baseline
- [ ] Script performs upgrade
- [ ] Script validates all criteria
- [ ] Script produces test report
- [ ] Test completes within 15 minutes
- [ ] Test can be re-run with consistent results

---

## Time Estimates

| Phase | Estimated Time |
|-------|----------------|
| Phase 1: Setup | 30 minutes |
| Phase 2: Foundation | 1 hour |
| Phase 3: US1 | 2 hours |
| Phase 4: US2 | 1.5 hours |
| Phase 5: US3 | 1 hour |
| Phase 6: Polish | 30 minutes |
| **Total** | **6.5 hours** |

**Note**: Times assume single developer. With parallel execution across multiple developers, total time can be reduced significantly.

---

## Next Steps After Tasks Complete

1. Execute US1 test case to validate MVP
2. Document any deviations from expected behavior
3. Execute US2 to validate upgrade process
4. Run US3 automated tests for reproducibility
5. Test in multiple Azure regions (SC-006)
6. Run security scanning and address findings
7. Create final test report documenting results
8. Tag release and document as reference implementation
