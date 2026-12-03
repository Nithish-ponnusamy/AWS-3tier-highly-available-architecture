output "app_url" {
  description = "URL of the application"
  value       = module.compute.app_url
}

output "alb_dns_name" {
  value = module.compute.alb_dns_name
}

output "db_endpoint" {
  value = module.database.address
}

output "vpc_id" {
  value = module.network.vpc_id
}
