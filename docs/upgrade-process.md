# Azure OpenAI to AI Foundry Upgrade Process

## Overview

This document provides a step-by-step guide for upgrading an Azure OpenAI resource to an AI Foundry resource using Terraform, validating that the upgrade occurs in-place without resource recreation or API key rotation.

## Prerequisites

- Terraform >= 1.5.0 installed
- Azure CLI installed and authenticated
- Azure subscription with Cognitive Services access
- Contributor role on target resource group
- Existing Azure OpenAI resource deployed via Terraform

## Step-by-Step Upgrade Workflow

### Step 1: Verify Current State

Before performing the upgrade, capture the current resource state:

```bash
cd terraform/

# Display current outputs
terraform output -json > pre_upgrade_outputs.json

# Capture key values
terraform output -raw cognitive_account_id > pre_id.txt
terraform output -raw cognitive_account_primary_key > pre_key.txt
terraform output -raw cognitive_account_kind

# Expected output: "OpenAI"
```

### Step 2: Modify Configuration

Update the Terraform configuration to change the resource kind:

**Option A: Edit terraform.tfvars**
```hcl
# Change this line:
kind = "AIServices"  # Was: "OpenAI"
```

**Option B: Command-line override**
```bash
# No file changes needed, override at apply time
```

### Step 3: Preview the Change

Run Terraform plan to preview the changes:

```bash
terraform plan -out=upgrade.tfplan

# CRITICAL: Verify the plan output shows:
# "Plan: 0 to add, 1 to change, 0 to destroy"
#
# The output should show:
#   # azurerm_cognitive_account.main will be updated in-place
#   ~ resource "azurerm_cognitive_account" "main" {
#       ~ kind = "OpenAI" -> "AIServices"
#         # (other attributes unchanged)
#     }
```

**⚠️ IMPORTANT**: If the plan shows "destroy" and "create" actions, **STOP**. This indicates the upgrade will not be in-place. Verify:
- Azure provider version is >= 3.80.0
- Terraform version is >= 1.5.0
- The `kind` parameter is the only change

### Step 4: Apply the Upgrade

If the plan shows an in-place update, proceed with the upgrade:

```bash
terraform apply upgrade.tfplan
```

The apply should complete in under 3 minutes.

### Step 5: Verify the Upgrade

Capture the post-upgrade state and validate:

```bash
# Capture new outputs
terraform output -json > post_upgrade_outputs.json
terraform output -raw cognitive_account_id > post_id.txt
terraform output -raw cognitive_account_primary_key > post_key.txt
terraform output -raw cognitive_account_kind

# Expected output: "AIServices"
```

### Step 6: Validate Success Criteria

Run validation checks:

```bash
# Check 1: Resource ID unchanged
diff pre_id.txt post_id.txt
# Expected: No differences

# Check 2: API key unchanged
diff pre_key.txt post_key.txt
# Expected: No differences

# Check 3: Kind updated
terraform output -raw cognitive_account_kind
# Expected: "AIServices"

# Check 4: Endpoint accessible (optional)
ENDPOINT=$(terraform output -raw cognitive_account_endpoint)
curl -I "$ENDPOINT"
# Expected: Connection successful (may require authentication)
```

## Automated Validation

Use the provided test script for automated validation:

```bash
cd ../tests/
./validate.sh
```

This script performs all the steps above automatically and generates a test report.

## Rollback Procedure

If the upgrade needs to be reverted:

1. **Modify configuration back to OpenAI**:
   ```hcl
   kind = "OpenAI"
   ```

2. **Plan and apply the rollback**:
   ```bash
   terraform plan
   terraform apply
   ```

3. **Verify rollback**:
   ```bash
   terraform output -raw cognitive_account_kind
   # Expected: "OpenAI"
   ```

**Note**: The same in-place update behavior should occur in reverse.

## Troubleshooting

### Issue: Plan shows destroy/create instead of update

**Cause**: Provider version may not support in-place kind changes.

**Solution**:
1. Verify provider version: `terraform version`
2. Ensure azurerm >= 3.80.0 in `versions.tf`
3. Run `terraform init -upgrade`
4. Retry the plan

### Issue: API keys changed after upgrade

**Cause**: Unexpected behavior - this should not occur.

**Solution**:
1. Document the Azure provider version and Terraform version
2. Capture the terraform plan output
3. Report as a bug to Azure provider maintainers
4. If in production, rotate keys manually to restore old keys (if backed up)

### Issue: Authentication errors during terraform apply

**Cause**: Azure CLI not authenticated or credentials expired.

**Solution**:
```bash
az login
az account set --subscription "your-subscription-id"
terraform apply
```

### Issue: Resource name conflict

**Cause**: Cognitive account name must be globally unique.

**Solution**:
1. Choose a different name in `terraform.tfvars`
2. Follow naming convention: `tftest-openai-{env}-{region}-{instance}`

## Success Criteria Summary

✅ Terraform plan shows exactly "1 to change, 0 to destroy"  
✅ Resource ID unchanged (byte-for-byte identical)  
✅ API keys unchanged (both primary and secondary)  
✅ Kind property changed from "OpenAI" to "AIServices"  
✅ Endpoint remains accessible  
✅ Upgrade completes in < 3 minutes  

## Additional Validation

### Azure Portal Verification

1. Navigate to Azure Portal
2. Find the Cognitive Services resource
3. Check the "Overview" page:
   - Kind should show "AIServices"
   - Resource ID should match the pre-upgrade value
4. Check "Keys and Endpoint":
   - Keys should be accessible
   - Endpoint should be displayed

### Azure CLI Verification

```bash
# Get resource details
az cognitiveservices account show \
  --name "your-resource-name" \
  --resource-group "your-rg-name" \
  --query "{id:id, kind:kind, endpoint:properties.endpoint}"

# List keys
az cognitiveservices account keys list \
  --name "your-resource-name" \
  --resource-group "your-rg-name"
```

## Edge Cases

### Active Model Deployments

If the resource has active model deployments, the upgrade should still work without disruption. The models remain accessible after the kind change.

### Diagnostic Settings

Existing diagnostic settings and monitoring configurations persist across the upgrade.

### RBAC Assignments

Role-based access control assignments on the resource remain intact after the upgrade.

### Network Restrictions

Private endpoints and firewall rules continue to function after the kind change.

## References

- [Research Document](../specs/001-azure-openai-upgrade/research.md)
- [Data Model](../specs/001-azure-openai-upgrade/data-model.md)
- [Quickstart Guide](../specs/001-azure-openai-upgrade/quickstart.md)
- [Azure Cognitive Services Documentation](https://learn.microsoft.com/azure/cognitive-services/)
