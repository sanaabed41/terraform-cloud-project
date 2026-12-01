variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement> (max 28 caractères, limite AWS de 32 pour l'ALB)."
  type        = string

  validation {
    condition     = length(var.name_prefix) <= 28
    error_message = "name_prefix trop long pour les noms d'ALB / Target Group (32 caractères max)."
  }
}

variable "vpc_id" {
  description = "VPC du Target Group."
  type        = string
}

variable "public_subnet_ids" {
  description = "Sous-réseaux publics de l'ALB (au moins deux AZ)."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "Un ALB nécessite au moins deux sous-réseaux dans deux AZ."
  }
}

variable "alb_sg_id" {
  description = "Security Group de l'ALB."
  type        = string
}

variable "app_port" {
  description = "Port des instances cibles."
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "Chemin HTTP du health check."
  type        = string
  default     = "/health"
}

variable "certificate_arn" {
  description = "ARN d'un certificat ACM pour activer HTTPS (null = HTTP seul)."
  type        = string
  default     = null
}

variable "access_logs_bucket" {
  description = "Bucket S3 des journaux d'accès (null = désactivé)."
  type        = string
  default     = null
}

variable "access_logs_prefix" {
  description = "Préfixe des journaux dans le bucket."
  type        = string
  default     = "logs/alb"
}

variable "enable_deletion_protection" {
  description = "Protection contre la suppression (recommandé en prod)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags supplémentaires."
  type        = map(string)
  default     = {}
}
