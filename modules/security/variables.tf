variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string
}

variable "vpc_id" {
  description = "VPC dans lequel créer les Security Groups."
  type        = string
}

variable "alb_ingress_ports" {
  description = "Ports ouverts sur l'ALB depuis Internet."
  type        = list(number)
  default     = [80, 443]

  validation {
    condition     = alltrue([for p in var.alb_ingress_ports : contains([80, 443], p)])
    error_message = "Seuls les ports 80 et 443 peuvent être exposés sur Internet."
  }
}

variable "app_port" {
  description = "Port d'écoute de l'application sur les instances."
  type        = number
  default     = 80
}

variable "db_port" {
  description = "Port de la base de données."
  type        = number
  default     = 3306
}

variable "create_instance_role" {
  description = "Créer un rôle IAM dédié (moindre privilège). false dans Learner Lab (iam:CreateRole interdit)."
  type        = bool
  default     = false
}

variable "existing_instance_profile_name" {
  description = "Profil d'instance existant utilisé si create_instance_role = false."
  type        = string
  default     = "LabInstanceProfile"
}

variable "assets_bucket_arn" {
  description = "ARN du bucket S3 dont les instances peuvent lire le préfixe assets/."
  type        = string
}

variable "tags" {
  description = "Tags supplémentaires."
  type        = map(string)
  default     = {}
}
