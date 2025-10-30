#!/bin/bash
# capture_baseline.sh - Capture pre-upgrade state for validation

set -e

echo "=== Capturing Baseline State ==="
echo ""

# Navigate to terraform directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR/../terraform"

cd "$TERRAFORM_DIR"

# Create outputs directory if it doesn't exist
mkdir -p "$SCRIPT_DIR/outputs"

# Capture all outputs as JSON
echo "Capturing all outputs to outputs/pre_upgrade_outputs.json..."
terraform output -json > "$SCRIPT_DIR/outputs/pre_upgrade_outputs.json"

# Capture individual values
echo "Capturing individual values..."
terraform output -raw cognitive_account_id > "$SCRIPT_DIR/outputs/pre_id.txt"
terraform output -raw cognitive_account_primary_key > "$SCRIPT_DIR/outputs/pre_primary_key.txt"
terraform output -raw cognitive_account_secondary_key > "$SCRIPT_DIR/outputs/pre_secondary_key.txt"
terraform output -raw cognitive_account_endpoint > "$SCRIPT_DIR/outputs/pre_endpoint.txt"
terraform output -raw cognitive_account_kind > "$SCRIPT_DIR/outputs/pre_kind.txt"
terraform output -raw cognitive_account_location > "$SCRIPT_DIR/outputs/pre_location.txt"

# Display captured values (without sensitive keys)
echo ""
echo "Baseline State Captured:"
echo "  Resource ID: $(cat "$SCRIPT_DIR/outputs/pre_id.txt")"
echo "  Kind: $(cat "$SCRIPT_DIR/outputs/pre_kind.txt")"
echo "  Endpoint: $(cat "$SCRIPT_DIR/outputs/pre_endpoint.txt")"
echo "  Location: $(cat "$SCRIPT_DIR/outputs/pre_location.txt")"
echo "  Primary Key: [CAPTURED - not displayed]"
echo "  Secondary Key: [CAPTURED - not displayed]"
echo ""
echo "✓ Baseline state saved to tests/outputs/"
echo ""
echo "Next steps:"
echo "  1. Edit terraform/terraform.tfvars: change kind = \"AIServices\""
echo "  2. Run: terraform plan"
echo "  3. Verify plan shows 'update in-place' (not destroy/create)"
echo "  4. Run: terraform apply"
echo "  5. Run: ./tests/compare_results.sh"
