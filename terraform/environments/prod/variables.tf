variable "primary_region" { type = string default = "us-east-1" }
variable "secondary_region" { type = string default = "us-west-2" }
variable "project" { type = string default = "luxury-magento-fleet" }
variable "vpc_cidr" { type = string default = "10.40.0.0/16" }
variable "route53_zone_id" { type = string }
variable "container_image" { type = string }
variable "brands" {
  type = map(object({
    domain                 = string
    store_code             = string
    display_name           = string
    primary_color          = string
    accent_color           = string
    logo_s3_key            = string
    acm_certificate_arn    = string
    secondary_origin       = optional(string)
  }))
}
