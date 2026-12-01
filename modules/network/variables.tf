variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string
}

variable "vpc_cidr" {
  description = "Bloc CIDR principal du VPC (ex. 10.20.0.0/16)."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && tonumber(split("/", var.vpc_cidr)[1]) <= 20
    error_message = "vpc_cidr doit être un CIDR IPv4 valide de taille /20 ou plus grande."
  }
}

variable "azs" {
  description = "Zones de disponibilité utilisées (au moins deux pour la haute disponibilité)."
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2
    error_message = "Au moins deux zones de disponibilité sont requises."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR des sous-réseaux publics (un par AZ, même ordre que azs)."
  type        = list(string)
}

variable "app_subnet_cidrs" {
  description = "CIDR des sous-réseaux privés applicatifs (un par AZ)."
  type        = list(string)
}

variable "db_subnet_cidrs" {
  description = "CIDR des sous-réseaux privés base de données (un par AZ)."
  type        = list(string)
}

variable "nat_gateway_mode" {
  description = "Stratégie de sortie des sous-réseaux privés : single (1 NAT, économique), per_az (1 NAT par AZ, haute dispo) ou none."
  type        = string
  default     = "single"

  validation {
    condition     = contains(["single", "per_az", "none"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode doit valoir single, per_az ou none."
  }
}

variable "tags" {
  description = "Tags supplémentaires appliqués aux ressources du module."
  type        = map(string)
  default     = {}
}
