# Test Execution Instructions

## Overview

This directory contains validation scripts for the Azure OpenAI to AI Foundry upgrade test case.

## Prerequisites

- Terraform >= 1.5.0 installed
- Azure CLI installed and authenticated (`az login`)
- Azure subscription with Cognitive Services quota
- Contributor access to target resource group

## Test Scripts

### Manual Testing

1. **Initial Deployment Test**
   ```bash
   cd ../terraform/
   terraform init
   terraform apply
   terraform output -json
   ```

2. **Upgrade Test**
   ```bash
   # Capture baseline
   ../tests/capture_baseline.sh
   
   # Modify terraform.tfvars: kind = "AIServices"
   terraform plan
   terraform apply
   
   # Validate
   ../tests/compare_results.sh
   ```

### Automated Testing

Run the full automated test suite:

```bash
./validate.sh
```

This script will:
- Deploy the initial OpenAI resource
- Capture baseline state
- Perform the upgrade to AIServices
- Validate all success criteria
- Generate a test report

## Expected Outcomes

✅ Resource ID unchanged after upgrade  
✅ API keys unchanged after upgrade  
✅ Kind changed from "OpenAI" to "AIServices"  
✅ Endpoint remains accessible  
✅ Terraform plan shows in-place update (not destroy/create)

## Cleanup

```bash
cd ../terraform/
terraform destroy
```

## Troubleshooting

See the main repository README.md for common issues and solutions.
