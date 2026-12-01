variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string
}

variable "project_name" {
  description = "Nom du projet (affiché par l'application)."
  type        = string
}

variable "environment" {
  description = "Environnement (affiché par l'application)."
  type        = string
}

variable "instance_type" {
  description = "Type d'instance EC2."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^t3\\.(nano|micro|small|medium)$", var.instance_type))
    error_message = "Types autorisés (maîtrise des coûts / Learner Lab) : t3.nano, t3.micro, t3.small, t3.medium."
  }
}

variable "root_volume_size" {
  description = "Taille du volume racine (Go)."
  type        = number
  default     = 10
}

variable "app_subnet_ids" {
  description = "Sous-réseaux privés applicatifs (au moins deux AZ)."
  type        = list(string)

  validation {
    condition     = length(var.app_subnet_ids) >= 2
    error_message = "L'Auto Scaling Group doit couvrir au moins deux AZ."
  }
}

variable "app_sg_id" {
  description = "Security Group des instances."
  type        = string
}

variable "instance_profile_name" {
  description = "Profil d'instance IAM."
  type        = string
}

variable "target_group_arns" {
  description = "Target Groups dans lesquels enregistrer les instances."
  type        = list(string)
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 2
    error_message = "min_size doit être >= 2 pour résister à la panne d'une instance."
  }
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size <= 8
    error_message = "max_size limité à 8 (quotas Learner Lab / coûts)."
  }
}

variable "desired_capacity" {
  description = "Nombre d'instances souhaité à la création."
  type        = number
  default     = 2
}

variable "cpu_target_value" {
  description = "CPU moyen cible (%) de la politique de scaling."
  type        = number
  default     = 50

  validation {
    condition     = var.cpu_target_value >= 10 && var.cpu_target_value <= 90
    error_message = "cpu_target_value doit être entre 10 et 90."
  }
}

variable "tags" {
  description = "Tags supplémentaires (propagés aux instances)."
  type        = map(string)
  default     = {}
}
