# Terraform Outputs Contract

**Feature**: 001-azure-openai-upgrade  
**Purpose**: Define output values exported after deployment for validation and application configuration

## Output Definitions

### cognitive_account_id
```hcl
output "cognitive_account_id" {
  description = "The fully qualified Azure Resource ID of the Cognitive Services account"
  value       = azurerm_cognitive_account.main.id
  sensitive   = false
}
```

**Format**: `/subscriptions/{subscription-id}/resourceGroups/{rg-name}/providers/Microsoft.CognitiveServices/accounts/{account-name}`

**Purpose**: 
- Primary validation reference for upgrade testing
- Confirms resource identity remains unchanged across kind change
- Used for Azure CLI verification commands

**Stability**: Immutable - must remain identical before and after upgrade

**Example Value**: `/subscriptions/12345678-1234-1234-1234-123456789abc/resourceGroups/rg-openai-test/providers/Microsoft.CognitiveServices/accounts/tftest-openai-dev-eastus-001`

---

### cognitive_account_endpoint
```hcl
output "cognitive_account_endpoint" {
  description = "The HTTPS endpoint URL for API access"
  value       = azurerm_cognitive_account.main.endpoint
  sensitive   = false
}
```

**Format**: `https://{account-name}.openai.azure.com/` or `https://{account-name}.cognitiveservices.azure.com/`

**Purpose**:
- Application configuration (base URL for API calls)
- Validation that endpoint remains accessible after upgrade
- Documentation reference

**Stability**: Should remain stable across upgrade (URL may vary slightly but functionality equivalent)

**Example Value**: `https://tftest-openai-dev-eastus-001.openai.azure.com/`

---

### cognitive_account_primary_key
```hcl
output "cognitive_account_primary_key" {
  description = "The primary access key for API authentication"
  value       = azurerm_cognitive_account.main.primary_access_key
  sensitive   = true
}
```

**Format**: 32-character hexadecimal string

**Purpose**:
- API authentication for test calls
- **Critical validation point**: Must remain unchanged after upgrade
- Application secret management

**Sensitivity**: HIGH - This is a credential. Handle securely.

**Stability**: Must remain byte-for-byte identical before and after upgrade

**Security Notes**:
- Marked as `sensitive = true` in Terraform output
- Not displayed in console output by default
- Retrievable via `terraform output -raw cognitive_account_primary_key`
- Should not be logged or committed to version control

**Example Value**: `1a2b3c4d5e6f7g8h9i0j1k2l3m4n5o6p` (fake example)

---

### cognitive_account_secondary_key
```hcl
output "cognitive_account_secondary_key" {
  description = "The secondary access key for API authentication and key rotation"
  value       = azurerm_cognitive_account.main.secondary_access_key
  sensitive   = true
}
```

**Format**: 32-character hexadecimal string

**Purpose**:
- Backup authentication key
- Supports zero-downtime key rotation scenarios
- Additional validation point for upgrade testing

**Sensitivity**: HIGH - This is a credential. Handle securely.

**Stability**: Must remain byte-for-byte identical before and after upgrade

**Security Notes**: Same as primary key

---

### cognitive_account_kind
```hcl
output "cognitive_account_kind" {
  description = "The kind of Cognitive Services account (OpenAI or AIServices)"
  value       = azurerm_cognitive_account.main.kind
  sensitive   = false
}
```

**Values**: `"OpenAI"` | `"AIServices"`

**Purpose**:
- Explicit validation of upgrade operation
- Confirms kind change was applied
- Test report reference

**Expected Behavior**:
- Initial deployment: Returns `"OpenAI"`
- After upgrade: Returns `"AIServices"`

**Example Value**: `"AIServices"`

---

### cognitive_account_location
```hcl
output "cognitive_account_location" {
  description = "The Azure region where the resource is deployed"
  value       = azurerm_cognitive_account.main.location
  sensitive   = false
}
```

**Purpose**: Documentation and validation reference

**Stability**: Immutable

**Example Value**: `"eastus"`

---

## Output Usage Patterns

### Capture Pre-Upgrade State
```bash
# Save all outputs to JSON file
terraform output -json > pre_upgrade_outputs.json

# Extract specific values for comparison
PRE_ID=$(terraform output -raw cognitive_account_id)
PRE_KEY=$(terraform output -raw cognitive_account_primary_key)
PRE_ENDPOINT=$(terraform output -raw cognitive_account_endpoint)
PRE_KIND=$(terraform output -raw cognitive_account_kind)

echo "Pre-upgrade state captured:"
echo "  ID: $PRE_ID"
echo "  Kind: $PRE_KIND"
echo "  Endpoint: $PRE_ENDPOINT"
# Don't echo keys in production scripts
```

### Perform Upgrade and Capture Post-Upgrade State
```bash
# Modify terraform.tfvars: kind = "AIServices"
terraform apply -auto-approve

# Save post-upgrade outputs
terraform output -json > post_upgrade_outputs.json

POST_ID=$(terraform output -raw cognitive_account_id)
POST_KEY=$(terraform output -raw cognitive_account_primary_key)
POST_ENDPOINT=$(terraform output -raw cognitive_account_endpoint)
POST_KIND=$(terraform output -raw cognitive_account_kind)
```

### Validation Script
```bash
#!/bin/bash
# validate_upgrade.sh

echo "Validating upgrade..."

# Check 1: Resource ID unchanged
if [ "$PRE_ID" = "$POST_ID" ]; then
    echo "✅ Resource ID unchanged: $POST_ID"
else
    echo "❌ Resource ID changed! Pre: $PRE_ID, Post: $POST_ID"
    exit 1
fi

# Check 2: API Key unchanged
if [ "$PRE_KEY" = "$POST_KEY" ]; then
    echo "✅ API Key unchanged"
else
    echo "❌ API Key changed!"
    exit 1
fi

# Check 3: Kind updated
if [ "$POST_KIND" = "AIServices" ]; then
    echo "✅ Kind updated to AIServices"
else
    echo "❌ Kind not updated! Current: $POST_KIND"
    exit 1
fi

# Check 4: Endpoint accessible (optional - requires curl)
if curl -s -o /dev/null -w "%{http_code}" "$POST_ENDPOINT" | grep -q "^[23]"; then
    echo "✅ Endpoint accessible"
else
    echo "⚠️  Endpoint check inconclusive (may require API call with auth)"
fi

echo "All validation checks passed!"
```

---

## Output Security Best Practices

### DO:
- Mark credentials as `sensitive = true`
- Use `-raw` flag when extracting sensitive values programmatically
- Store output JSON files securely (not in version control)
- Clear sensitive values from environment variables after use
- Use temporary files with restrictive permissions for keys

### DON'T:
- Echo sensitive outputs to console in scripts
- Commit output JSON files containing keys
- Log sensitive outputs in CI/CD pipelines
- Share output files via insecure channels

### Example Secure Extraction:
```bash
# Create temporary file with restricted permissions
TEMP_KEY=$(mktemp)
chmod 600 "$TEMP_KEY"

# Extract key securely
terraform output -raw cognitive_account_primary_key > "$TEMP_KEY"

# Use the key
API_KEY=$(cat "$TEMP_KEY")
# ... perform API call ...

# Clean up
rm -f "$TEMP_KEY"
unset API_KEY
```

---

## Integration with Test Validation

### Automated Test Flow:
1. **Deploy Initial**: `terraform apply` with `kind = "OpenAI"`
2. **Capture Baseline**: Save all outputs to `baseline.json`
3. **Modify Configuration**: Change `kind = "AIServices"`
4. **Plan Review**: Verify plan shows update only (no destroy/create)
5. **Apply Upgrade**: `terraform apply`
6. **Capture Results**: Save all outputs to `upgraded.json`
7. **Compare**: Run validation script comparing baseline vs upgraded
8. **Report**: Generate test report with pass/fail for each criterion

### Success Criteria Mapping:
- **SC-003**: Compare `cognitive_account_id` values (must match)
- **SC-004**: Compare `cognitive_account_primary_key` values (must match)
- **SC-005**: Verify `cognitive_account_kind` changed to "AIServices"
- **SC-007**: Test `cognitive_account_endpoint` accessibility

---

## PowerShell Equivalent (Windows)

```powershell
# Capture outputs
terraform output -json | ConvertFrom-Json | ConvertTo-Json -Depth 10 > pre_upgrade.json

# Extract values
$PRE_ID = terraform output -raw cognitive_account_id
$PRE_KEY = terraform output -raw cognitive_account_primary_key
$PRE_KIND = terraform output -raw cognitive_account_kind

# After upgrade
$POST_ID = terraform output -raw cognitive_account_id
$POST_KEY = terraform output -raw cognitive_account_primary_key
$POST_KIND = terraform output -raw cognitive_account_kind

# Validation
if ($PRE_ID -eq $POST_ID) {
    Write-Host "✅ Resource ID unchanged" -ForegroundColor Green
} else {
    Write-Host "❌ Resource ID changed!" -ForegroundColor Red
    exit 1
}

if ($PRE_KEY -eq $POST_KEY) {
    Write-Host "✅ API Key unchanged" -ForegroundColor Green
} else {
    Write-Host "❌ API Key changed!" -ForegroundColor Red
    exit 1
}

if ($POST_KIND -eq "AIServices") {
    Write-Host "✅ Kind updated to AIServices" -ForegroundColor Green
} else {
    Write-Host "❌ Kind not updated: $POST_KIND" -ForegroundColor Red
    exit 1
}

Write-Host "All validation checks passed!" -ForegroundColor Green
```

---

## References

- Terraform Output Values: Configuration syntax
- azurerm_cognitive_account: Available output attributes
- Constitution Security Standards: Sensitive data handling requirements
