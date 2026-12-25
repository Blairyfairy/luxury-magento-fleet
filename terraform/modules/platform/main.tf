data "aws_availability_zones" "available" { state = "available" }
data "aws_caller_identity" "current" {}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 3)
  tags = { Project = var.project, ManagedBy = "Terraform" }
}

resource "aws_vpc" "this" {
  cidr_block = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support = true
  tags = merge(local.tags, { Name = var.project })
}

resource "aws_internet_gateway" "this" { vpc_id = aws_vpc.this.id tags = local.tags }

resource "aws_subnet" "public" {
  for_each = { for i, az in local.azs : az => i }
  vpc_id = aws_vpc.this.id
  availability_zone = each.key
  cidr_block = cidrsubnet(var.vpc_cidr, 4, each.value)
  map_public_ip_on_launch = true
  tags = merge(local.tags, { Tier = "public" })
}

resource "aws_subnet" "private" {
  for_each = { for i, az in local.azs : az => i }
  vpc_id = aws_vpc.this.id
  availability_zone = each.key
  cidr_block = cidrsubnet(var.vpc_cidr, 4, each.value + 4)
  tags = merge(local.tags, { Tier = "private" })
}

resource "aws_eip" "nat" { for_each = aws_subnet.public domain = "vpc" tags = local.tags }
resource "aws_nat_gateway" "this" {
  for_each = aws_subnet.public
  allocation_id = aws_eip.nat[each.key].id
  subnet_id = each.value.id
  tags = local.tags
}
resource "aws_route_table" "public" { vpc_id = aws_vpc.this.id tags = local.tags }
resource "aws_route" "public" { route_table_id = aws_route_table.public.id destination_cidr_block = "0.0.0.0/0" gateway_id = aws_internet_gateway.this.id }
resource "aws_route_table_association" "public" { for_each = aws_subnet.public subnet_id = each.value.id route_table_id = aws_route_table.public.id }
resource "aws_route_table" "private" { for_each = aws_subnet.private vpc_id = aws_vpc.this.id tags = local.tags }
resource "aws_route" "private" { for_each = aws_subnet.private route_table_id = aws_route_table.private[each.key].id destination_cidr_block = "0.0.0.0/0" nat_gateway_id = aws_nat_gateway.this[each.key].id }
resource "aws_route_table_association" "private" { for_each = aws_subnet.private subnet_id = each.value.id route_table_id = aws_route_table.private[each.key].id }

resource "aws_security_group" "alb" { name = "${var.project}-alb" vpc_id = aws_vpc.this.id ingress { from_port=80 to_port=80 protocol="tcp" cidr_blocks=["0.0.0.0/0"] } ingress { from_port=443 to_port=443 protocol="tcp" cidr_blocks=["0.0.0.0/0"] } egress { from_port=0 to_port=0 protocol="-1" cidr_blocks=["0.0.0.0/0"] } tags=local.tags }
resource "aws_security_group" "app" { name = "${var.project}-app" vpc_id = aws_vpc.this.id ingress { from_port=8080 to_port=8080 protocol="tcp" security_groups=[aws_security_group.alb.id] } egress { from_port=0 to_port=0 protocol="-1" cidr_blocks=["0.0.0.0/0"] } tags=local.tags }
resource "aws_security_group" "data" { name = "${var.project}-data" vpc_id = aws_vpc.this.id ingress { from_port=3306 to_port=3306 protocol="tcp" security_groups=[aws_security_group.app.id] } ingress { from_port=6379 to_port=6379 protocol="tcp" security_groups=[aws_security_group.app.id] } ingress { from_port=443 to_port=443 protocol="tcp" security_groups=[aws_security_group.app.id] } tags=local.tags }

resource "aws_s3_bucket" "catalog" { bucket = "${var.project}-catalog-${data.aws_caller_identity.current.account_id}" tags = local.tags }
resource "aws_s3_bucket_versioning" "catalog" { bucket = aws_s3_bucket.catalog.id versioning_configuration { status = "Enabled" } }
resource "aws_s3_bucket_server_side_encryption_configuration" "catalog" { bucket=aws_s3_bucket.catalog.id rule { apply_server_side_encryption_by_default { sse_algorithm="aws:kms" } bucket_key_enabled=true } }
resource "aws_s3_bucket_public_access_block" "catalog" { bucket=aws_s3_bucket.catalog.id block_public_acls=true block_public_policy=true ignore_public_acls=true restrict_public_buckets=true }

resource "aws_db_subnet_group" "this" { name=var.project subnet_ids=[for s in aws_subnet.private : s.id] tags=local.tags }
resource "random_password" "db" { length=32 special=true }
resource "aws_rds_cluster" "aurora" {
  cluster_identifier = var.project
  engine = "aurora-mysql"
  engine_mode = "provisioned"
  database_name = "magento"
  master_username = "magento_admin"
  master_password = random_password.db.result
  db_subnet_group_name = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.data.id]
  storage_encrypted = true
  backup_retention_period = 14
  deletion_protection = true
  enabled_cloudwatch_logs_exports = ["audit","error","general","slowquery"]
  serverlessv2_scaling_configuration { min_capacity=2 max_capacity=64 }
  tags=local.tags
}
resource "aws_rds_cluster_instance" "aurora" { count=3 identifier="${var.project}-${count.index}" cluster_identifier=aws_rds_cluster.aurora.id instance_class="db.serverless" engine=aws_rds_cluster.aurora.engine db_subnet_group_name=aws_db_subnet_group.this.name publicly_accessible=false tags=local.tags }

resource "aws_elasticache_subnet_group" "this" { name=var.project subnet_ids=[for s in aws_subnet.private : s.id] }
resource "aws_elasticache_replication_group" "sessions" {
  replication_group_id = "${var.project}-sessions"
  description = "Persistent Magento sessions and carts"
  engine = "valkey"
  node_type = "cache.r7g.large"
  num_cache_clusters = 3
  automatic_failover_enabled = true
  multi_az_enabled = true
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  snapshot_retention_limit = 7
  subnet_group_name = aws_elasticache_subnet_group.this.name
  security_group_ids = [aws_security_group.data.id]
  tags=local.tags
}
resource "aws_elasticache_replication_group" "cache" {
  replication_group_id = "${var.project}-cache"
  description = "Magento default and full-page cache"
  engine = "valkey"
  node_type = "cache.r7g.xlarge"
  num_cache_clusters = 3
  automatic_failover_enabled = true
  multi_az_enabled = true
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  subnet_group_name = aws_elasticache_subnet_group.this.name
  security_group_ids = [aws_security_group.data.id]
  tags=local.tags
}

resource "aws_opensearch_domain" "catalog" {
  domain_name = substr(replace(var.project,"_","-"),0,28)
  engine_version = "OpenSearch_2.19"
  cluster_config { instance_type="r7g.large.search" instance_count=3 zone_awareness_enabled=true zone_awareness_config { availability_zone_count=3 } dedicated_master_enabled=true dedicated_master_type="c7g.large.search" dedicated_master_count=3 }
  ebs_options { ebs_enabled=true volume_size=200 volume_type="gp3" }
  encrypt_at_rest { enabled=true }
  node_to_node_encryption { enabled=true }
  domain_endpoint_options { enforce_https=true tls_security_policy="Policy-Min-TLS-1-2-2019-07" }
  vpc_options { subnet_ids=[for s in aws_subnet.private : s.id] security_group_ids=[aws_security_group.data.id] }
  tags=local.tags
}

resource "aws_ecs_cluster" "this" { name=var.project setting { name="containerInsights" value="enabled" } tags=local.tags }
resource "aws_cloudwatch_log_group" "app" { name="/ecs/${var.project}" retention_in_days=30 tags=local.tags }
resource "aws_lb" "this" { name=substr(var.project,0,32) internal=false load_balancer_type="application" security_groups=[aws_security_group.alb.id] subnets=[for s in aws_subnet.public:s.id] enable_deletion_protection=true tags=local.tags }
resource "aws_lb_listener" "http" { load_balancer_arn=aws_lb.this.arn port=80 protocol="HTTP" default_action { type="forward" target_group_arn=aws_lb_target_group.app.arn } }
resource "aws_lb_target_group" "app" { name=substr("${var.project}-app",0,32) port=8080 protocol="HTTP" vpc_id=aws_vpc.this.id target_type="ip" health_check { path="/healthz" matcher="200-399" } tags=local.tags }

resource "aws_iam_role" "task" { name="${var.project}-task" assume_role_policy=jsonencode({Version="2012-10-17",Statement=[{Effect="Allow",Principal={Service="ecs-tasks.amazonaws.com"},Action="sts:AssumeRole"}]}) tags=local.tags }
resource "aws_iam_role_policy" "task" { role=aws_iam_role.task.id policy=jsonencode({Version="2012-10-17",Statement=[{Effect="Allow",Action=["s3:GetObject","s3:PutObject","s3:ListBucket"],Resource=[aws_s3_bucket.catalog.arn,"${aws_s3_bucket.catalog.arn}/*"]}]}) }
resource "aws_iam_role_policy_attachment" "execution" { role=aws_iam_role.task.name policy_arn="arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy" }

resource "aws_ecs_task_definition" "web" {
  family=var.project network_mode="awsvpc" requires_compatibilities=["FARGATE"] cpu="2048" memory="4096" execution_role_arn=aws_iam_role.task.arn task_role_arn=aws_iam_role.task.arn
  container_definitions=jsonencode([{name="magento",image=var.container_image,essential=true,portMappings=[{containerPort=8080}],environment=[
    {name="DB_HOST",value=aws_rds_cluster.aurora.endpoint},{name="DB_NAME",value="magento"},{name="REDIS_SESSION_HOST",value=aws_elasticache_replication_group.sessions.primary_endpoint_address},{name="REDIS_CACHE_HOST",value=aws_elasticache_replication_group.cache.primary_endpoint_address},{name="OPENSEARCH_HOST",value=aws_opensearch_domain.catalog.endpoint},{name="CATALOG_BUCKET",value=aws_s3_bucket.catalog.id}],logConfiguration={logDriver="awslogs",options={"awslogs-group"=aws_cloudwatch_log_group.app.name,"awslogs-region"=data.aws_availability_zones.available.id,"awslogs-stream-prefix"="web"}}}])
}
resource "aws_ecs_service" "web" { name="web" cluster=aws_ecs_cluster.this.id task_definition=aws_ecs_task_definition.web.arn desired_count=6 launch_type="FARGATE" network_configuration { subnets=[for s in aws_subnet.private:s.id] security_groups=[aws_security_group.app.id] assign_public_ip=false } load_balancer { target_group_arn=aws_lb_target_group.app.arn container_name="magento" container_port=8080 } deployment_circuit_breaker { enable=true rollback=true } tags=local.tags }
resource "aws_appautoscaling_target" "web" { max_capacity=60 min_capacity=6 resource_id="service/${aws_ecs_cluster.this.name}/${aws_ecs_service.web.name}" scalable_dimension="ecs:service:DesiredCount" service_namespace="ecs" }
resource "aws_appautoscaling_policy" "cpu" { name="cpu" policy_type="TargetTrackingScaling" resource_id=aws_appautoscaling_target.web.resource_id scalable_dimension=aws_appautoscaling_target.web.scalable_dimension service_namespace=aws_appautoscaling_target.web.service_namespace target_tracking_scaling_policy_configuration { predefined_metric_specification { predefined_metric_type="ECSServiceAverageCPUUtilization" } target_value=55 scale_in_cooldown=300 scale_out_cooldown=60 } }

resource "aws_cloudfront_distribution" "brand" {
  for_each=var.brands enabled=true aliases=[each.value.domain] price_class="PriceClass_All" http_version="http2and3" is_ipv6_enabled=true
  origin { domain_name=aws_lb.this.dns_name origin_id="alb" custom_origin_config { http_port=80 https_port=443 origin_protocol_policy="http-only" origin_ssl_protocols=["TLSv1.2"] } custom_header { name="X-Magento-Store" value=each.value.store_code } }
  default_cache_behavior { target_origin_id="alb" viewer_protocol_policy="redirect-to-https" allowed_methods=["GET","HEAD","OPTIONS","PUT","POST","PATCH","DELETE"] cached_methods=["GET","HEAD","OPTIONS"] cache_policy_id="413f160f-2d46-4f5c-9a39-8a4d07f38dc2" origin_request_policy_id="216adef6-5c7f-47e4-b989-5492eafa07d3" compress=true }
  ordered_cache_behavior { path_pattern="/media/*" target_origin_id="alb" viewer_protocol_policy="redirect-to-https" allowed_methods=["GET","HEAD","OPTIONS"] cached_methods=["GET","HEAD","OPTIONS"] cache_policy_id="658327ea-f89d-4fab-a63d-7e88639e58f6" compress=true }
  restrictions { geo_restriction { restriction_type="none" } }
  viewer_certificate { acm_certificate_arn=each.value.acm_certificate_arn ssl_support_method="sni-only" minimum_protocol_version="TLSv1.2_2021" }
  tags=merge(local.tags,{Brand=each.key})
}
resource "aws_route53_record" "brand" { for_each=var.brands zone_id=var.route53_zone_id name=each.value.domain type="A" set_identifier="${each.key}-primary" failover_routing_policy { type="PRIMARY" } alias { name=aws_cloudfront_distribution.brand[each.key].domain_name zone_id=aws_cloudfront_distribution.brand[each.key].hosted_zone_id evaluate_target_health=false } }
