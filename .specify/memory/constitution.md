<!--
Sync Impact Report:
Version change: Template → 1.0.0
Modified principles: All principles created for Terraform/IaC/Azure focus
Added sections: Core Principles (5), Azure Standards, Development Workflow, Governance
Removed sections: None (template placeholders replaced)
Templates requiring updates:
  ✅ constitution.md updated
  ✅ plan-template.md updated (constitution check gates + Terraform technical context)
  ✅ spec-template.md updated (infrastructure requirements section added)
  ✅ tasks-template.md updated (Terraform-specific setup and foundational tasks)
Follow-up TODOs: None - all templates aligned with IaC constitution
-->

# OpenAI Terraform Test Constitution

## Core Principles

### I. Infrastructure as Code First
All infrastructure MUST be defined, provisioned, and managed through declarative code. Manual provisioning through Azure Portal, CLI, or PowerShell is prohibited for production resources. Infrastructure changes MUST be version controlled, peer reviewed, and applied through automated pipelines.

**Rationale**: Code-defined infrastructure ensures reproducibility, auditability, and eliminates configuration drift. Manual changes create undocumented dependencies and deployment failures.

### II. Terraform State Management (NON-NEGOTIABLE)
Terraform state MUST be stored remotely in Azure Storage with state locking enabled. Local state files are prohibited. State files MUST be encrypted at rest and in transit. Access to state storage MUST be restricted through RBAC and service principal authentication.

**Rationale**: Remote state enables team collaboration, prevents concurrent modifications, and ensures state consistency. Local state creates single points of failure and prevents proper collaboration.

### III. Modular and Reusable Design
Infrastructure code MUST be organized into reusable Terraform modules with clear interfaces, documentation, and versioning. Modules MUST be self-contained, independently testable, and follow single responsibility principles. Copy-paste infrastructure patterns are prohibited.

**Rationale**: Modular design promotes consistency, reduces duplication, enables testing, and accelerates development through proven patterns.

### IV. Security and Compliance by Default
All Azure resources MUST be deployed with security best practices enabled by default: encryption at rest and in transit, network security groups, private endpoints where applicable, and least-privilege access controls. Security configurations MUST NOT be optional module parameters.

**Rationale**: Security as an afterthought leads to vulnerabilities. Default-secure configurations protect against common attack vectors and ensure compliance requirements are met consistently.

### V. Validation and Testing Pipeline
All Terraform code MUST pass static analysis (terraform validate, terraform fmt, tflint), security scanning (checkov, tfsec), and automated testing before deployment. Changes MUST be validated through terraform plan review in pull requests. Integration tests MUST verify deployed resources meet specifications.

**Rationale**: Automated validation catches errors early, prevents security vulnerabilities, and ensures code quality. Manual reviews alone are insufficient for complex infrastructure changes.

## Azure Standards

### Resource Naming and Tagging
- All resources MUST follow Azure naming conventions with consistent prefixes, environment indicators, and resource type suffixes
- Mandatory tags: Environment, Owner, CostCenter, Project, CreatedDate
- Resource groups MUST be organized by workload and environment boundaries
- Naming MUST be enforced through Terraform validation rules

### Network Security
- Default-deny network security group rules required for all subnets
- Private endpoints MUST be used for PaaS services where available
- Network segmentation MUST separate production and non-production workloads
- Azure Firewall or Network Security Groups MUST control inter-environment traffic

### Identity and Access Management
- Service principals MUST be used for Terraform automation, not user accounts
- RBAC assignments MUST follow least-privilege principles
- Conditional access policies MUST be applied to administrative access
- Managed identities MUST be used for Azure service-to-service authentication

## Development Workflow

### Branch Protection and Review
- Infrastructure changes MUST be made through feature branches and pull requests
- All PRs MUST include terraform plan output for review
- Minimum two approvals required for production environment changes
- Automated checks MUST pass before merge: validation, formatting, security scanning

### Environment Promotion
- Changes MUST be tested in development environment before staging
- Staging environment MUST mirror production configuration
- Production deployments MUST be approved by designated infrastructure team members
- Rollback procedures MUST be documented and tested for all changes

### Documentation Requirements
- All modules MUST include README with usage examples and variable documentation
- Architecture decisions MUST be documented using ADR (Architecture Decision Record) format
- Runbooks MUST be maintained for operational procedures and incident response
- Change logs MUST track module version history and breaking changes

## Governance

This constitution supersedes all other infrastructure practices and policies. All infrastructure code reviews MUST verify compliance with these principles. Exceptions require documented justification and approval from the infrastructure team lead.

Amendment Process:
1. Proposed changes MUST be documented with rationale and impact analysis
2. Changes require consensus from infrastructure team and stakeholder approval
3. Breaking changes require migration plan and timeline
4. All amendments MUST update version number and include effective date

Compliance Review:
- Monthly audits of Terraform code against constitution requirements
- Quarterly security reviews of deployed infrastructure
- Annual review of constitution relevance and effectiveness
- Non-compliance issues MUST be tracked and remediated within defined SLAs

**Version**: 1.0.0 | **Ratified**: 2025-10-30 | **Last Amended**: 2025-10-30
