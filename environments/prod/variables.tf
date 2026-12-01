# ------------------------------------------------------------ Contexte
variable "aws_region" {
  description = "Région de déploiement (Learner Lab : us-east-1 ou us-west-2)."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.aws_region))
    error_message = "aws_region doit être un code de région AWS valide (ex. us-east-1)."
  }
}

variable "project_name" {
  description = "Préfixe de nommage du projet."
  type        = string
  default     = "cloud5"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,11}$", var.project_name))
    error_message = "project_name : 3 à 12 caractères, minuscules, chiffres et tirets."
  }
}

variable "environment" {
  description = "Nom de l'environnement."
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment doit valoir dev, test ou prod."
  }
}

variable "owner" {
  description = "Responsable de l'infrastructure (tag Owner)."
  type        = string
}

# ------------------------------------------------------------ Réseau
variable "vpc_cidr" {
  description = "Bloc réseau principal."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && endswith(var.vpc_cidr, "/16")
    error_message = "vpc_cidr doit être un /16 valide (le plan d'adressage découpe des /24)."
  }
}

variable "az_count" {
  description = "Nombre de zones de disponibilité utilisées."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count doit valoir 2 ou 3."
  }
}

variable "nat_gateway_mode" {
  description = "single (1 NAT, économique) ou per_az (1 NAT par AZ, haute disponibilité)."
  type        = string
  default     = "single"
}

# ------------------------------------------------------------ Calcul
variable "instance_type" {
  description = "Type d'instance."
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4
}

variable "desired_capacity" {
  description = "Nombre d'instances souhaité à la création."
  type        = number
  default     = 2
}

variable "create_instance_role" {
  description = "Créer un rôle IAM dédié (false dans Learner Lab : iam:CreateRole interdit)."
  type        = bool
  default     = false
}

variable "instance_profile_name" {
  description = "Profil d'instance existant si create_instance_role = false."
  type        = string
  default     = "LabInstanceProfile"
}

# ------------------------------------------------------------ Load Balancer
variable "certificate_arn" {
  description = "Certificat ACM pour HTTPS (null = HTTP seul ; nécessite un domaine)."
  type        = string
  default     = null
}

variable "alb_deletion_protection" {
  description = "Protection de l'ALB contre la suppression."
  type        = bool
  default     = false
}

variable "enable_alb_access_logs" {
  description = "Journaux d'accès de l'ALB dans S3."
  type        = bool
  default     = true
}

# ------------------------------------------------------------ Stockage
variable "storage_force_destroy" {
  description = "Autoriser terraform destroy à vider le bucket."
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Conservation des journaux (jours)."
  type        = number
  default     = 90
}

# ------------------------------------------------------------ Base de données
variable "db_instance_class" {
  description = "Classe RDS."
  type        = string
  default     = "db.t3.micro"
}

variable "db_multi_az" {
  description = "RDS Multi-AZ."
  type        = bool
  default     = false
}

variable "db_backup_retention_days" {
  description = "Rétention des sauvegardes RDS (jours)."
  type        = number
  default     = 1
}

variable "db_deletion_protection" {
  description = "Protection RDS contre la suppression."
  type        = bool
  default     = false
}

variable "db_skip_final_snapshot" {
  description = "Pas de snapshot final à la destruction."
  type        = bool
  default     = true
}
