# Azure OpenAI to AI Foundry Upgrade Test

A reproducible test case demonstrating in-place upgrade from Azure OpenAI to AI Foundry resources using Terraform, validating that the upgrade preserves resource identity and API keys.

## Overview

This project validates that Azure Cognitive Services resources can be upgraded from `kind="OpenAI"` to `kind="AIServices"` using Terraform without:
- Destroying and recreating the resource
- Rotating API keys
- Changing the resource ID
- Causing service downtime

## Quick Start

### Prerequisites

- **Terraform** >= 1.5.0 ([Download](https://www.terraform.io/downloads))
- **Azure CLI** ([Install](https://docs.microsoft.com/cli/azure/install-azure-cli))
- **Azure Subscription** with Cognitive Services access
- **Bash shell** (Git Bash on Windows, native on macOS/Linux)

### 5-Minute Setup

1. **Authenticate with Azure**
   ```bash
   az login
   az account set --subscription "your-subscription-id"
   ```

2. **Configure Terraform**
   ```bash
   cd terraform/
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your values
   ```

3. **Deploy and Test**
   ```bash
   # Option A: Automated test
   cd ../tests/
   ./validate.sh

   # Option B: Manual test
   cd ../terraform/
   terraform init
   terraform apply
   ```

## Project Structure

```
.
├── terraform/              # Terraform configuration
│   ├── main.tf            # Resource definitions
│   ├── variables.tf       # Input variables
│   ├── outputs.tf         # Output values
│   ├── providers.tf       # Provider configuration
│   └── versions.tf        # Version constraints
├── tests/                 # Validation scripts
│   ├── validate.sh        # Automated test suite
│   ├── capture_baseline.sh # Pre-upgrade capture
│   └── compare_results.sh  # Post-upgrade validation
├── docs/                  # Documentation
│   └── upgrade-process.md # Detailed upgrade guide
└── specs/                 # Design specifications
    └── 001-azure-openai-upgrade/
```

## Usage

### Automated Testing

Run the complete test suite:

```bash
./tests/validate.sh
```

This script will:
1. Deploy an Azure OpenAI resource
2. Capture baseline state (resource ID, keys, kind)
3. Upgrade to AI Foundry (kind="AIServices")
4. Validate all success criteria
5. Generate a test report

**Expected Duration**: 8-12 minutes

### Manual Testing

#### Step 1: Initial Deployment

```bash
cd terraform/
terraform init
terraform apply
```

#### Step 2: Capture Baseline

```bash
cd ../tests/
./capture_baseline.sh
```

#### Step 3: Perform Upgrade

```bash
cd ../terraform/
# Edit terraform.tfvars: change kind = "AIServices"
terraform plan  # Verify shows "1 to change, 0 to destroy"
terraform apply
```

#### Step 4: Validate Results

```bash
cd ../tests/
./compare_results.sh
```

## Success Criteria

All tests must pass:

- ✅ Terraform plan shows **in-place update** (not destroy/create)
- ✅ Resource ID unchanged (byte-for-byte identical)
- ✅ Primary API key unchanged
- ✅ Secondary API key unchanged
- ✅ Kind property changes from "OpenAI" to "AIServices"
- ✅ Endpoint remains accessible
- ✅ Complete test cycle within 15 minutes

## Configuration

### Required Variables (terraform.tfvars)

```hcl
resource_group_name    = "rg-openai-test"
location               = "eastus"
cognitive_account_name = "tftest-openai-dev-eastus-001"  # Must be globally unique
```

### Optional Variables

```hcl
sku_name = "S0"                    # S0 recommended for testing
kind     = "OpenAI"                # Change to "AIServices" for upgrade
tags     = { Environment = "test" }
public_network_access_enabled = true
```

## Troubleshooting

### "Resource name already exists"

**Cause**: Cognitive account names must be globally unique across all Azure subscriptions.

**Solution**: Choose a different name:
```hcl
cognitive_account_name = "tftest-openai-dev-eastus-002"  # Increment instance number
```

### "Plan shows destroy and create"

**Cause**: Azure provider version may not support in-place kind changes.

**Solution**:
1. Check provider version: `terraform version`
2. Verify `versions.tf` requires azurerm >= 3.80.0
3. Run: `terraform init -upgrade`
4. Retry: `terraform plan`

### "Authentication failed"

**Cause**: Not authenticated to Azure or credentials expired.

**Solution**:
```bash
az login
az account show  # Verify correct subscription
terraform apply
```

### "Permission denied" on scripts

**Cause**: Shell scripts not executable.

**Solution**:
```bash
chmod +x tests/*.sh
./tests/validate.sh
```

## Documentation

- **[Upgrade Process Guide](docs/upgrade-process.md)** - Detailed step-by-step upgrade procedure
- **[Feature Specification](specs/001-azure-openai-upgrade/spec.md)** - Requirements and acceptance criteria
- **[Implementation Plan](specs/001-azure-openai-upgrade/plan.md)** - Technical architecture and decisions
- **[Data Model](specs/001-azure-openai-upgrade/data-model.md)** - Resource properties and state transitions
- **[Quickstart Guide](specs/001-azure-openai-upgrade/quickstart.md)** - Minimal setup instructions

## Cleanup

Remove all deployed resources:

```bash
cd terraform/
terraform destroy
```

**Cost Note**: Using S0 SKU without model deployments costs approximately $0.10-0.50 per test run.

## Technical Details

### Technology Stack

- **Terraform**: >= 1.5.0
- **Azure Provider**: >= 3.80.0 (required for AIServices kind support)
- **Azure Cognitive Services**: Managed PaaS service
- **Bash**: Shell scripting for validation

### Key Azure Resources

- **Resource Type**: `Microsoft.CognitiveServices/accounts`
- **Initial Kind**: `OpenAI`
- **Upgraded Kind**: `AIServices`
- **Resource ID**: Immutable throughout upgrade
- **API Keys**: Persistent across kind changes

### Validation Approach

1. **Static Analysis**: terraform validate, fmt, plan inspection
2. **Pre/Post Comparison**: Resource ID and key byte-level comparison
3. **ARM Template Verification**: Kind property validation via Azure API
4. **Automated Testing**: End-to-end test orchestration

## Contributing

This is a test case project demonstrating Terraform upgrade patterns. To adapt for your use case:

1. Fork the repository
2. Modify `terraform.tfvars` for your environment
3. Adjust tags and naming conventions as needed
4. Update documentation to reflect changes

## License

This project is provided as-is for testing and validation purposes.

## References

- [Azure Cognitive Services Documentation](https://learn.microsoft.com/azure/cognitive-services/)
- [Terraform azurerm Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure OpenAI Service](https://learn.microsoft.com/azure/cognitive-services/openai/)
- [Azure AI Foundry](https://learn.microsoft.com/azure/ai-services/)

## Contact

For questions or issues:
- Review the [troubleshooting section](#troubleshooting)
- Check the [upgrade process guide](docs/upgrade-process.md)
- Examine test output in `tests/outputs/`

---

**Status**: ✅ Ready for Testing  
**Last Updated**: 2025-10-30  
**Branch**: `001-azure-openai-upgrade`
