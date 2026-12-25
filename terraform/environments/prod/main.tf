module "platform" {
  source = "../../modules/platform"
  project              = var.project
  vpc_cidr             = var.vpc_cidr
  route53_zone_id      = var.route53_zone_id
  container_image      = var.container_image
  brands               = var.brands
}
