output "alb_dns_name" { value=aws_lb.this.dns_name }
output "catalog_bucket" { value=aws_s3_bucket.catalog.id }
output "brand_distributions" { value={for k,v in aws_cloudfront_distribution.brand:k=>v.domain_name} }
output "session_endpoint" { value=aws_elasticache_replication_group.sessions.primary_endpoint_address sensitive=true }
output "cache_endpoint" { value=aws_elasticache_replication_group.cache.primary_endpoint_address sensitive=true }
