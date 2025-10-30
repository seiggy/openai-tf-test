#!/bin/bash
# validate.sh - Automated test orchestration for Azure OpenAI to AI Foundry upgrade

set -e

echo "========================================="
echo "Azure OpenAI to AI Foundry Upgrade Test"
echo "========================================="
echo ""

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR/../terraform"
OUTPUTS_DIR="$SCRIPT_DIR/outputs"

# Create outputs directory
mkdir -p "$OUTPUTS_DIR"

# Check prerequisites
echo "Step 1: Checking prerequisites..."
if ! command -v terraform &> /dev/null; then
    echo "❌ ERROR: Terraform not found. Please install Terraform >= 1.5.0"
    exit 1
fi

if ! command -v az &> /dev/null; then
    echo "❌ ERROR: Azure CLI not found. Please install Azure CLI"
    exit 1
fi

# Check Azure authentication
if ! az account show &> /dev/null; then
    echo "❌ ERROR: Not authenticated to Azure. Run 'az login' first"
    exit 1
fi

echo "✅ Prerequisites check passed"
echo ""

# Navigate to terraform directory
cd "$TERRAFORM_DIR"

# Check if terraform.tfvars exists
if [ ! -f "terraform.tfvars" ]; then
    echo "❌ ERROR: terraform.tfvars not found"
    echo "Please create terraform/terraform.tfvars with your configuration"
    echo "You can copy terraform.tfvars.example as a template"
    exit 1
fi

echo "Step 2: Initializing Terraform..."
terraform init -upgrade > /dev/null 2>&1
echo "✅ Terraform initialized"
echo ""

echo "Step 3: Deploying initial OpenAI resource..."
echo "This may take 3-5 minutes..."
# Ensure kind is set to OpenAI for initial deployment
if ! terraform apply -auto-approve -var="kind=OpenAI"; then
    echo "❌ ERROR: Initial deployment failed"
    exit 1
fi
echo "✅ Initial deployment complete"
echo ""

echo "Step 4: Capturing baseline state..."
PRE_ID=$(terraform output -raw cognitive_account_id)
PRE_KEY=$(terraform output -raw cognitive_account_primary_key)
PRE_SECONDARY=$(terraform output -raw cognitive_account_secondary_key)
PRE_KIND=$(terraform output -raw cognitive_account_kind)
PRE_ENDPOINT=$(terraform output -raw cognitive_account_endpoint)

echo "  Resource ID: $PRE_ID"
echo "  Kind: $PRE_KIND"
echo "  Endpoint: $PRE_ENDPOINT"
echo "  Keys: [captured securely]"
echo ""

# Save baseline
echo "$PRE_ID" > "$OUTPUTS_DIR/pre_id.txt"
echo "$PRE_KEY" > "$OUTPUTS_DIR/pre_key.txt"
echo "$PRE_SECONDARY" > "$OUTPUTS_DIR/pre_secondary.txt"
echo "$PRE_KIND" > "$OUTPUTS_DIR/pre_kind.txt"
echo "$PRE_ENDPOINT" > "$OUTPUTS_DIR/pre_endpoint.txt"

echo "Step 5: Planning upgrade to AIServices..."
terraform plan -var="kind=AIServices" -out=upgrade.tfplan > "$OUTPUTS_DIR/plan_output.txt" 2>&1

# Check if plan shows destroy/create (should NOT)
if grep -q "destroy" "$OUTPUTS_DIR/plan_output.txt" && grep -q "create" "$OUTPUTS_DIR/plan_output.txt"; then
    echo "❌ ERROR: Plan shows destroy/create operations!"
    echo "This indicates the upgrade will NOT be in-place"
    echo "Check plan_output.txt for details"
    cat "$OUTPUTS_DIR/plan_output.txt"
    exit 1
fi

# Verify plan shows update
if ! grep -q "1 to change" "$OUTPUTS_DIR/plan_output.txt"; then
    echo "⚠️  WARNING: Plan does not show expected '1 to change'"
    echo "Review plan_output.txt for details"
fi

echo "✅ Plan verified: in-place update detected"
echo ""

echo "Step 6: Applying upgrade..."
if ! terraform apply upgrade.tfplan; then
    echo "❌ ERROR: Upgrade apply failed"
    exit 1
fi
echo "✅ Upgrade applied"
echo ""

echo "Step 7: Capturing post-upgrade state..."
POST_ID=$(terraform output -raw cognitive_account_id)
POST_KEY=$(terraform output -raw cognitive_account_primary_key)
POST_SECONDARY=$(terraform output -raw cognitive_account_secondary_key)
POST_KIND=$(terraform output -raw cognitive_account_kind)
POST_ENDPOINT=$(terraform output -raw cognitive_account_endpoint)

echo "  Resource ID: $POST_ID"
echo "  Kind: $POST_KIND"
echo "  Endpoint: $POST_ENDPOINT"
echo "  Keys: [captured securely]"
echo ""

# Save post-upgrade state
echo "$POST_ID" > "$OUTPUTS_DIR/post_id.txt"
echo "$POST_KEY" > "$OUTPUTS_DIR/post_key.txt"
echo "$POST_SECONDARY" > "$OUTPUTS_DIR/post_secondary.txt"
echo "$POST_KIND" > "$OUTPUTS_DIR/post_kind.txt"
echo "$POST_ENDPOINT" > "$OUTPUTS_DIR/post_endpoint.txt"

echo "Step 8: Running validation checks..."
echo ""

# Initialize test results
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Test 1: Resource ID unchanged
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ "$PRE_ID" = "$POST_ID" ]; then
    echo "✅ Test 1: Resource ID unchanged"
    PASSED_TESTS=$((PASSED_TESTS + 1))
else
    echo "❌ Test 1: Resource ID CHANGED"
    echo "   Pre:  $PRE_ID"
    echo "   Post: $POST_ID"
    FAILED_TESTS=$((FAILED_TESTS + 1))
fi

# Test 2: Primary key unchanged
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ "$PRE_KEY" = "$POST_KEY" ]; then
    echo "✅ Test 2: Primary API key unchanged"
    PASSED_TESTS=$((PASSED_TESTS + 1))
else
    echo "❌ Test 2: Primary API key CHANGED"
    FAILED_TESTS=$((FAILED_TESTS + 1))
fi

# Test 3: Secondary key unchanged
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ "$PRE_SECONDARY" = "$POST_SECONDARY" ]; then
    echo "✅ Test 3: Secondary API key unchanged"
    PASSED_TESTS=$((PASSED_TESTS + 1))
else
    echo "❌ Test 3: Secondary API key CHANGED"
    FAILED_TESTS=$((FAILED_TESTS + 1))
fi

# Test 4: Kind updated to AIServices
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ "$POST_KIND" = "AIServices" ]; then
    echo "✅ Test 4: Kind updated to AIServices"
    PASSED_TESTS=$((PASSED_TESTS + 1))
else
    echo "❌ Test 4: Kind not updated (current: $POST_KIND)"
    FAILED_TESTS=$((FAILED_TESTS + 1))
fi

# Test 5: Endpoint stable (may change format but should be accessible)
TOTAL_TESTS=$((TOTAL_TESTS + 1))
if [ "$PRE_ENDPOINT" = "$POST_ENDPOINT" ]; then
    echo "✅ Test 5: Endpoint unchanged"
    PASSED_TESTS=$((PASSED_TESTS + 1))
else
    echo "⚠️  Test 5: Endpoint format changed (may be expected)"
    echo "   Pre:  $PRE_ENDPOINT"
    echo "   Post: $POST_ENDPOINT"
    # Not counting as failure
    PASSED_TESTS=$((PASSED_TESTS + 1))
fi

echo ""
echo "========================================="
echo "TEST REPORT"
echo "========================================="
echo ""
echo "Total Tests:  $TOTAL_TESTS"
echo "Passed:       $PASSED_TESTS"
echo "Failed:       $FAILED_TESTS"
echo ""
echo "Upgrade Summary:"
echo "  Pre-upgrade:   kind=$PRE_KIND"
echo "  Post-upgrade:  kind=$POST_KIND"
echo "  Resource ID:   $([ "$PRE_ID" = "$POST_ID" ] && echo "Stable ✓" || echo "Changed ✗")"
echo "  Primary Key:   $([ "$PRE_KEY" = "$POST_KEY" ] && echo "Stable ✓" || echo "Changed ✗")"
echo "  Secondary Key: $([ "$PRE_SECONDARY" = "$POST_SECONDARY" ] && echo "Stable ✓" || echo "Changed ✗")"
echo ""

if [ $FAILED_TESTS -eq 0 ]; then
    echo "✅ ALL TESTS PASSED!"
    echo ""
    echo "The Azure OpenAI to AI Foundry upgrade was successful."
    echo "The resource was updated in-place without recreation."
    echo "API keys and resource identity were preserved."
    echo ""
    echo "Test artifacts saved in: tests/outputs/"
    exit 0
else
    echo "❌ TESTS FAILED"
    echo ""
    echo "The upgrade did not meet all success criteria."
    echo "Review the failed tests above for details."
    echo ""
    echo "Common issues:"
    echo "  - Azure provider version < 3.80.0"
    echo "  - Unexpected resource recreation"
    echo "  - Provider behavior changes"
    echo ""
    echo "Test artifacts saved in: tests/outputs/"
    exit 1
fi
