# Security baseline

- Private subnets for ECS and all data services; no public database/cache/search endpoints.
- CloudFront origin access restricted with a secret header or AWS WAF rule; add AWS Shield Advanced for high-risk brands.
- AWS WAF managed rules, bot control, rate limits and checkout/admin-specific rules.
- KMS encryption for Aurora, ElastiCache, OpenSearch, S3, EFS and logs.
- OIDC GitHub Actions roles with environment approval; no long-lived AWS keys.
- Magento admin behind identity-aware access, VPN or verified corporate IP ranges.
- PCI scope minimized through hosted payment fields/tokenization; never store cardholder data in Magento.
- CloudTrail, Config, GuardDuty, Security Hub and centralized log archival recommended at the organization level.
