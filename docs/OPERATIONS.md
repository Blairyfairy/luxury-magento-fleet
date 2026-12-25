# Operations

- Deploy immutable images; never patch running containers.
- Separate ECS services for web, queue consumers, cron and brand-factory jobs.
- Use RDS Proxy for connection smoothing and Aurora reader endpoint for safe read workloads.
- Run catalog imports as versioned jobs; publish `canonical/current/manifest.json` only after validation.
- Use blue/green ECS deployment, CloudWatch Synthetics per brand and automatic rollback.
- Warm CloudFront and Magento caches after each release.
- Back up Aurora with AWS Backup; retain session snapshots only long enough for operational recovery.
- Rotate database and cache credentials through Secrets Manager.
