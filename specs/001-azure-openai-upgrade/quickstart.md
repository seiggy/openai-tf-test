# Quick Start: Azure OpenAI to AI Foundry Upgrade Test

**Feature**: 001-azure-openai-upgrade  
**Purpose**: Minimal steps to deploy, upgrade, and validate the test case

## Prerequisites

- Azure subscription with Cognitive Services quota
- Terraform >= 1.5.0 installed
- Azure CLI installed and authenticated
- Contributor access to target resource group

## 5-Minute Setup

### Step 1: Authenticate with Azure
```bash
az login
az account set --subscription "your-subscription-id"
```

### Step 2: Clone and Navigate
```bash
cd terraform/
```

### Step 3: Create Configuration File
Create `terraform.tfvars`:
```hcl
resource_group_name    = "rg-openai-test"
location               = "eastus"
cognitive_account_name = "tftest-openai-dev-eastus-001"
sku_name              = "S0"
kind                  = "OpenAI"
```

**Important**: Replace with your values. Account name must be globally unique.

### Step 4: Initialize Terraform
```bash
terraform init
```

### Step 5: Deploy Initial OpenAI Resource
```bash
terraform plan
terraform apply
```

**Expected Output**:
```
cognitive_account_id = "/subscriptions/.../resourceGroups/.../providers/Microsoft.CognitiveServices/accounts/..."
cognitive_account_endpoint = "https://tftest-openai-dev-eastus-001.openai.azure.com/"
cognitive_account_kind = "OpenAI"
cognitive_account_primary_key = <sensitive>
```

### Step 6: Capture Pre-Upgrade State
```bash
terraform output -json > pre_upgrade.json
terraform output -raw cognitive_account_id > pre_id.txt
terraform output -raw cognitive_account_primary_key > pre_key.txt
```

### Step 7: Perform Upgrade
Edit `terraform.tfvars`, change:
```hcl
kind = "AIServices"  # Changed from "OpenAI"
```

### Step 8: Verify In-Place Update
```bash
terraform plan
```

**Expected Plan Output**:
```
Terraform will perform the following actions:

  # azurerm_cognitive_account.main will be updated in-place
  ~ resource "azurerm_cognitive_account" "main" {
      ~ kind     = "OpenAI" -> "AIServices"
        # (10 unchanged attributes hidden)
    }

Plan: 0 to add, 1 to change, 0 to destroy.
```

**Critical**: Must show `1 to change`, NOT `1 to destroy, 1 to create`.

### Step 9: Apply Upgrade
```bash
terraform apply
```

### Step 10: Validate Results
```bash
# Capture post-upgrade state
terraform output -json > post_upgrade.json
terraform output -raw cognitive_account_id > post_id.txt
terraform output -raw cognitive_account_primary_key > post_key.txt

# Compare
diff pre_id.txt post_id.txt      # Should show no differences
diff pre_key.txt post_key.txt    # Should show no differences

# Verify kind change
terraform output -raw cognitive_account_kind  # Should show "AIServices"
```

---

## Validation Checklist

- [ ] Initial deployment succeeded
- [ ] Pre-upgrade outputs captured
- [ ] Terraform plan shows **update in-place** (not destroy/create)
- [ ] Resource ID unchanged (diff shows no differences)
- [ ] API key unchanged (diff shows no differences)
- [ ] Kind value changed to "AIServices"
- [ ] Endpoint remains accessible

---

## Cleanup

```bash
terraform destroy
rm -f *.txt *.json
```

---

## Troubleshooting

### "Resource name already exists"
- Choose a different `cognitive_account_name` (must be globally unique)
- Or destroy existing resource first

### "Plan shows destroy and create"
- Check Azure provider version: Must be >= 3.80.0
- Verify `versions.tf` constraints
- Run `terraform init -upgrade`

### "Cannot authenticate to Azure"
- Run `az login` again
- Verify subscription: `az account show`
- Check RBAC permissions: Need Contributor role

### "API key changed after upgrade"
- This is the failure case we're testing against
- Document the behavior and provider version
- Open issue with reproduction steps

---

## Success Criteria

All must pass:
- ✅ Deployment completes in <5 minutes
- ✅ Plan shows exactly **1 to change, 0 to destroy**
- ✅ Resource ID identical before/after
- ✅ API key identical before/after
- ✅ Kind changes from "OpenAI" to "AIServices"
- ✅ Endpoint accessible after upgrade

---

## Next Steps

After successful validation:
1. Review `research.md` for detailed technical background
2. Examine `data-model.md` for property change specifications
3. Check `contracts/` for variable and output definitions
4. Run multiple iterations to verify reproducibility (SC-006)
5. Test in different Azure regions
6. Document any deviations or unexpected behaviors

---

## Automation Script

For repeated testing, use this script:

```bash
#!/bin/bash
# run_test.sh - Automated test execution

set -e

echo "=== Azure OpenAI to AI Foundry Upgrade Test ==="

# 1. Initial deployment
echo "Step 1: Deploying initial OpenAI resource..."
terraform apply -auto-approve -var="kind=OpenAI"

# 2. Capture baseline
echo "Step 2: Capturing baseline state..."
PRE_ID=$(terraform output -raw cognitive_account_id)
PRE_KEY=$(terraform output -raw cognitive_account_primary_key)
PRE_KIND=$(terraform output -raw cognitive_account_kind)
echo "  Kind: $PRE_KIND"

# 3. Plan upgrade
echo "Step 3: Planning upgrade to AIServices..."
terraform plan -var="kind=AIServices" -out=upgrade.tfplan

# 4. Verify plan
echo "Step 4: Verifying plan shows update only..."
if terraform show -json upgrade.tfplan | jq -e '.resource_changes[] | select(.change.actions[] == "delete")' > /dev/null; then
    echo "❌ FAIL: Plan shows destroy operation!"
    exit 1
fi
echo "  ✅ Plan shows update only"

# 5. Apply upgrade
echo "Step 5: Applying upgrade..."
terraform apply upgrade.tfplan

# 6. Capture post-upgrade
echo "Step 6: Capturing post-upgrade state..."
POST_ID=$(terraform output -raw cognitive_account_id)
POST_KEY=$(terraform output -raw cognitive_account_primary_key)
POST_KIND=$(terraform output -raw cognitive_account_kind)

# 7. Validate
echo "Step 7: Validating results..."

if [ "$PRE_ID" = "$POST_ID" ]; then
    echo "  ✅ Resource ID unchanged"
else
    echo "  ❌ Resource ID changed!"
    exit 1
fi

if [ "$PRE_KEY" = "$POST_KEY" ]; then
    echo "  ✅ API Key unchanged"
else
    echo "  ❌ API Key changed!"
    exit 1
fi

if [ "$POST_KIND" = "AIServices" ]; then
    echo "  ✅ Kind updated to AIServices"
else
    echo "  ❌ Kind not updated: $POST_KIND"
    exit 1
fi

echo ""
echo "=== ✅ ALL TESTS PASSED ==="
echo ""
echo "Summary:"
echo "  Pre-upgrade:  kind=$PRE_KIND"
echo "  Post-upgrade: kind=$POST_KIND"
echo "  Resource ID:  Stable"
echo "  API Key:      Stable"
```

Save as `tests/validate.sh` and run:
```bash
chmod +x tests/validate.sh
./tests/validate.sh
```

---

## Time Estimates

| Step | Duration |
|------|----------|
| Prerequisites setup | 5 minutes |
| Initial deployment | 3-5 minutes |
| Upgrade execution | 2-3 minutes |
| Validation | 1 minute |
| **Total** | **11-14 minutes** |

Meets SC-008 requirement: Complete test within 15 minutes.
