# Architecture and scaling model

## Shared control plane

The canonical catalogue is authored once, exported to versioned S3 objects, imported into Aurora, indexed in OpenSearch and projected into each Magento website/store view. Brand-specific merchandising remains scoped by website/store view.

## Storefront data plane

CloudFront adds `X-Magento-Store`; the application resolves the matching store code. Static/media objects should be offloaded to S3 and delivered through CloudFront. Dynamic requests reach an ALB and stateless Fargate tasks across three AZs.

## Cache separation

1. **Sessions cluster**: encrypted Multi-AZ Valkey/Redis, snapshots enabled. Holds PHP sessions, quote identifiers and persistent-cart continuity.
2. **Cache cluster**: encrypted Multi-AZ Valkey/Redis, optimized for disposable default cache, full-page cache and locks. No application availability depends on retaining its contents.

## Recommended cellular limit

Terraform supports 100 brands in one map. Operationally, use cells of 10–25 brands when traffic, release cadence, compliance or business ownership differs. Each cell gets its own Aurora, cache pair, OpenSearch and ECS services while still consuming the canonical S3 catalogue.

## Failover

Route 53 failover records are prepared for primary/secondary origins. A full regional DR implementation should replicate S3 with CRR, use Aurora Global Database, duplicate OpenSearch indexes from S3, deploy ECS in the secondary region and promote DNS only after application-level health checks pass.
