# Luxury Magento Fleet on AWS

Production-oriented reference repository for provisioning and branding up to 100 Magento Open Source / Adobe Commerce storefronts from one shared catalogue.

## Architecture

- **ECS Fargate across 3 AZs** for web, consumers and cron; immutable images in ECR.
- **Aurora MySQL Multi-AZ** shared catalogue and commerce data, with RDS Proxy.
- **Two ElastiCache replication groups**:
  - `sessions`: Multi-AZ, automatic failover, encryption, snapshots; persistent carts and PHP sessions.
  - `cache`: Multi-AZ, no persistence dependency; Magento default/page cache and locks.
- **Amazon OpenSearch Service** for catalog search.
- **S3** for canonical catalogue exports, brand assets and media origin.
- **EFS** only for Magento generated/shared runtime files that cannot be externalized.
- **CloudFront + WAF + ACM + Route 53** per brand, including regional failover records.
- **Secrets Manager, KMS, CloudWatch, GuardDuty-ready logging**, AWS Backup hooks and least-privilege IAM.
- **Brand factory** reads YAML manifests and creates Magento websites/store groups/store views, theme tokens and DNS/CDN configuration.

> Magento 2.4.9+ uses Valkey terminology in current Adobe tooling. AWS ElastiCache Valkey remains Redis-protocol compatible. This repository defaults to Valkey while retaining Redis-compatible environment variable names.

## Repository layout

- `terraform/modules/platform`: shared AWS platform and per-brand edge resources.
- `terraform/environments/prod`: production composition and example variables.
- `brands/`: one YAML manifest per storefront.
- `app/`: container entrypoint, Magento configuration and theme generator.
- `scripts/new-brand.py`: idempotently creates a new luxury brand manifest.
- `.github/workflows/`: validation, plan and brand-factory pipelines.
- `docs/`: architecture, operations, security and deployment notes.

## Quick start

1. Copy `terraform/environments/prod/terraform.tfvars.example` to `terraform.tfvars`.
2. Set the Route 53 zone, ACM certificate ARNs, image URI, database credentials secret, and brand manifests.
3. Run `python scripts/new-brand.py --slug maison-aurelia --domain maison-aurelia.example.com`.
4. Run `terraform init && terraform plan` in `terraform/environments/prod`.
5. Build and push the Magento image, then apply Terraform.
6. Run the Brand Factory ECS task to create Magento websites/store views and deploy generated themes.

## Important production decisions

A single Aurora cluster is best when all 100 storefronts intentionally share one catalogue and operational model. For regulatory, merchant, payment, or blast-radius isolation, split brands into multiple cells (for example 10–25 brands per cell) while preserving the same module interface.

This repository is an infrastructure scaffold, not a licensed Adobe Commerce distribution. Supply your own Magento/Adobe Commerce source, Marketplace credentials, payment integrations and legal/compliance configuration.
