output "bucket_id" {
  description = "Nom du bucket."
  # Référencer la policy crée une dépendance : l'ALB n'active ses logs
  # qu'une fois la policy de livraison en place (sinon erreur Access Denied).
  value = aws_s3_bucket_policy.this.bucket
}

output "bucket_arn" {
  description = "ARN du bucket."
  value       = aws_s3_bucket.this.arn
}

output "alb_log_prefix" {
  description = "Préfixe des journaux ALB."
  value       = var.alb_log_prefix
}
