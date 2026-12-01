variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string
}

variable "db_subnet_ids" {
  description = "Sous-réseaux privés DB (au moins deux AZ, exigence RDS)."
  type        = list(string)

  validation {
    condition     = length(var.db_subnet_ids) >= 2
    error_message = "Un DB subnet group nécessite au moins deux AZ."
  }
}

variable "db_sg_id" {
  description = "Security Group de la base."
  type        = string
}

variable "engine_version" {
  description = "Version majeure MySQL."
  type        = string
  default     = "8.0"
}

variable "instance_class" {
  description = "Classe d'instance RDS."
  type        = string
  default     = "db.t3.micro"

  validation {
    condition     = can(regex("^db\\.t[34]g?\\.(micro|small|medium)$", var.instance_class))
    error_message = "Classes autorisées : db.t3/t4g micro, small ou medium."
  }
}

variable "allocated_storage" {
  description = "Stockage initial (Go)."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20 && var.allocated_storage <= 100
    error_message = "allocated_storage doit être entre 20 et 100 Go."
  }
}

variable "max_allocated_storage" {
  description = "Plafond d'autoscaling du stockage (Go)."
  type        = number
  default     = 50
}

variable "db_name" {
  description = "Nom de la base initiale."
  type        = string
  default     = "appdb"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]{0,63}$", var.db_name))
    error_message = "db_name doit commencer par une lettre (lettres, chiffres, _)."
  }
}

variable "master_username" {
  description = "Utilisateur administrateur (non sensible ; le mot de passe est généré)."
  type        = string
  default     = "dbadmin"

  validation {
    condition     = !contains(["admin", "root", "mysql"], lower(var.master_username))
    error_message = "Évitez les noms d'administrateur prévisibles ou réservés."
  }
}

variable "db_port" {
  description = "Port MySQL."
  type        = number
  default     = 3306
}

variable "multi_az" {
  description = "Instance de secours synchrone dans une 2e AZ (prod)."
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Rétention des sauvegardes automatiques (jours)."
  type        = number
  default     = 1

  validation {
    condition     = var.backup_retention_days >= 0 && var.backup_retention_days <= 35
    error_message = "backup_retention_days doit être entre 0 et 35."
  }
}

variable "deletion_protection" {
  description = "Empêche la suppression accidentelle (prod)."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Ne pas créer de snapshot final à la destruction (dev/test)."
  type        = bool
  default     = true
}

variable "store_password_in_ssm" {
  description = "Publier le mot de passe (SecureString) et l'endpoint dans SSM Parameter Store."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags supplémentaires."
  type        = map(string)
  default     = {}
}
