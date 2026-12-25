variable "project" { type = string }
variable "vpc_cidr" { type = string }
variable "route53_zone_id" { type = string }
variable "container_image" { type = string }
variable "brands" {
  type = map(object({
    domain = string
    store_code = string
    display_name = string
    primary_color = string
    accent_color = string
    logo_s3_key = string
    acm_certificate_arn = string
    secondary_origin = optional(string)
  }))
}
