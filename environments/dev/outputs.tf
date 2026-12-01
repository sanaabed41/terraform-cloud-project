output "alb_url" {
  description = "URL publique de l'application."
  value       = "http://${module.load_balancer.alb_dns_name}"
}

output "vpc_id" {
  description = "VPC créé."
  value       = module.network.vpc_id
}

output "asg_name" {
  description = "Auto Scaling Group (scripts de test)."
  value       = module.compute.asg_name
}

output "target_group_arn" {
  description = "Target Group (vérification de l'état des cibles)."
  value       = module.load_balancer.target_group_arn
}

output "db_endpoint" {
  description = "Endpoint RDS (privé)."
  value       = module.database.db_endpoint
}

output "db_password_ssm_parameter" {
  description = "Paramètre SSM du mot de passe RDS."
  value       = module.database.db_password_ssm_parameter
}

output "assets_bucket" {
  description = "Bucket S3 de ressources et journaux."
  value       = module.storage.bucket_id
}

output "nat_public_ips" {
  description = "IP de sortie des ressources privées."
  value       = module.network.nat_public_ips
}
