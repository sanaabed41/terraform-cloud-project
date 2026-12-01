variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string
}

variable "force_destroy" {
  description = "Autoriser la suppression du bucket non vide (true en dev/test, false en prod)."
  type        = bool
  default     = false
}

variable "enable_alb_log_delivery" {
  description = "Autoriser l'ALB à écrire ses journaux d'accès dans le bucket."
  type        = bool
  default     = true
}

variable "alb_log_prefix" {
  description = "Préfixe des journaux ALB dans le bucket."
  type        = string
  default     = "logs/alb"
}

variable "log_retention_days" {
  description = "Durée de conservation des journaux (jours)."
  type        = number
  default     = 90

  validation {
    condition     = var.log_retention_days > 30
    error_message = "log_retention_days doit être > 30 (transition STANDARD_IA à 30 jours)."
  }
}

variable "noncurrent_version_days" {
  description = "Durée de conservation des anciennes versions d'objets (jours)."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags supplémentaires."
  type        = map(string)
  default     = {}
}
