output "alb_dns_name" { value = module.platform.alb_dns_name }
output "catalog_bucket" { value = module.platform.catalog_bucket }
output "brand_distributions" { value = module.platform.brand_distributions }
output "session_endpoint" { value = module.platform.session_endpoint sensitive = true }
output "cache_endpoint" { value = module.platform.cache_endpoint sensitive = true }
