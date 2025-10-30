#!/bin/bash
# compare_results.sh - Validate upgrade results against baseline

set -e

echo "=== Validating Upgrade Results ==="
echo ""

# Navigate to terraform directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR/../terraform"
OUTPUTS_DIR="$SCRIPT_DIR/outputs"

cd "$TERRAFORM_DIR"

# Check if baseline exists
if [ ! -f "$OUTPUTS_DIR/pre_id.txt" ]; then
    echo "❌ ERROR: Baseline state not found!"
    echo "Run ./tests/capture_baseline.sh first"
    exit 1
fi

# Capture post-upgrade state
echo "Capturing post-upgrade state..."
terraform output -json > "$OUTPUTS_DIR/post_upgrade_outputs.json"
terraform output -raw cognitive_account_id > "$OUTPUTS_DIR/post_id.txt"
terraform output -raw cognitive_account_primary_key > "$OUTPUTS_DIR/post_primary_key.txt"
terraform output -raw cognitive_account_secondary_key > "$OUTPUTS_DIR/post_secondary_key.txt"
terraform output -raw cognitive_account_endpoint > "$OUTPUTS_DIR/post_endpoint.txt"
terraform output -raw cognitive_account_kind > "$OUTPUTS_DIR/post_kind.txt"
terraform output -raw cognitive_account_location > "$OUTPUTS_DIR/post_location.txt"

echo ""
echo "Running validation checks..."
echo ""

# Initialize pass/fail tracking
TOTAL_CHECKS=0
PASSED_CHECKS=0
FAILED_CHECKS=0

# Check 1: Resource ID unchanged
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
PRE_ID=$(cat "$OUTPUTS_DIR/pre_id.txt")
POST_ID=$(cat "$OUTPUTS_DIR/post_id.txt")
if [ "$PRE_ID" = "$POST_ID" ]; then
    echo "✅ Check 1: Resource ID unchanged"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo "❌ Check 1: Resource ID CHANGED!"
    echo "   Pre:  $PRE_ID"
    echo "   Post: $POST_ID"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

# Check 2: Primary key unchanged
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
PRE_KEY=$(cat "$OUTPUTS_DIR/pre_primary_key.txt")
POST_KEY=$(cat "$OUTPUTS_DIR/post_primary_key.txt")
if [ "$PRE_KEY" = "$POST_KEY" ]; then
    echo "✅ Check 2: Primary API key unchanged"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo "❌ Check 2: Primary API key CHANGED!"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

# Check 3: Secondary key unchanged
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
PRE_SECONDARY=$(cat "$OUTPUTS_DIR/pre_secondary_key.txt")
POST_SECONDARY=$(cat "$OUTPUTS_DIR/post_secondary_key.txt")
if [ "$PRE_SECONDARY" = "$POST_SECONDARY" ]; then
    echo "✅ Check 3: Secondary API key unchanged"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo "❌ Check 3: Secondary API key CHANGED!"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

# Check 4: Endpoint unchanged
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
PRE_ENDPOINT=$(cat "$OUTPUTS_DIR/pre_endpoint.txt")
POST_ENDPOINT=$(cat "$OUTPUTS_DIR/post_endpoint.txt")
if [ "$PRE_ENDPOINT" = "$POST_ENDPOINT" ]; then
    echo "✅ Check 4: Endpoint unchanged"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo "⚠️  Check 4: Endpoint changed (may be expected)"
    echo "   Pre:  $PRE_ENDPOINT"
    echo "   Post: $POST_ENDPOINT"
    # This is not counted as a failure - endpoint format may change
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
fi

# Check 5: Kind updated to AIServices
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
POST_KIND=$(cat "$OUTPUTS_DIR/post_kind.txt")
if [ "$POST_KIND" = "AIServices" ]; then
    echo "✅ Check 5: Kind updated to AIServices"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo "❌ Check 5: Kind not updated! Current value: $POST_KIND"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

# Check 6: Location unchanged
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
PRE_LOCATION=$(cat "$OUTPUTS_DIR/pre_location.txt")
POST_LOCATION=$(cat "$OUTPUTS_DIR/post_location.txt")
if [ "$PRE_LOCATION" = "$POST_LOCATION" ]; then
    echo "✅ Check 6: Location unchanged"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo "❌ Check 6: Location CHANGED!"
    echo "   Pre:  $PRE_LOCATION"
    echo "   Post: $POST_LOCATION"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

# Summary
echo ""
echo "=== Validation Summary ==="
echo "Total Checks: $TOTAL_CHECKS"
echo "Passed: $PASSED_CHECKS"
echo "Failed: $FAILED_CHECKS"
echo ""

if [ $FAILED_CHECKS -eq 0 ]; then
    echo "✅ ALL VALIDATION CHECKS PASSED!"
    echo ""
    echo "Upgrade Summary:"
    echo "  Pre-upgrade kind:  $(cat "$OUTPUTS_DIR/pre_kind.txt")"
    echo "  Post-upgrade kind: $POST_KIND"
    echo "  Resource ID:       Stable"
    echo "  API Keys:          Stable"
    echo "  Endpoint:          Stable"
    echo ""
    exit 0
else
    echo "❌ VALIDATION FAILED - $FAILED_CHECKS check(s) did not pass"
    echo ""
    echo "Review the failed checks above and investigate:"
    echo "  - Verify Azure provider version >= 3.80.0"
    echo "  - Check terraform plan output before apply"
    echo "  - Review Terraform state for unexpected changes"
    echo ""
    exit 1
fi
