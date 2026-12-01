output "vpc_id" {
  description = "Identifiant du VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR du VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Sous-réseaux publics (ALB, NAT)."
  value       = [for az in var.azs : aws_subnet.public[az].id]
}

output "app_subnet_ids" {
  description = "Sous-réseaux privés applicatifs (Auto Scaling Group)."
  value       = [for az in var.azs : aws_subnet.app[az].id]
}

output "db_subnet_ids" {
  description = "Sous-réseaux privés base de données (RDS)."
  value       = [for az in var.azs : aws_subnet.db[az].id]
}

output "nat_public_ips" {
  description = "IP publiques de sortie des ressources privées."
  value       = [for eip in aws_eip.nat : eip.public_ip]
}
