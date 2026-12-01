output "db_endpoint" {
  description = "Adresse DNS de la base (résout vers une IP privée)."
  value       = aws_db_instance.this.address
}

output "db_port" {
  description = "Port de la base."
  value       = aws_db_instance.this.port
}

output "db_identifier" {
  description = "Identifiant RDS."
  value       = aws_db_instance.this.identifier
}

output "db_password_ssm_parameter" {
  description = "Nom du paramètre SSM contenant le mot de passe (la valeur n'est jamais affichée)."
  value       = var.store_password_in_ssm ? aws_ssm_parameter.db_password[0].name : null
}
