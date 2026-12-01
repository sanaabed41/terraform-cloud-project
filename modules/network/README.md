# Module `network`

Réseau : VPC multi-AZ, sous-réseaux publics / privés app / privés DB, Internet Gateway, NAT Gateway (single ou per_az), tables de routage et endpoint S3 Gateway.

## Utilisation

```hcl
module "network" {
  source              = "../../modules/network"
  name_prefix         = "cloud5-dev"
  vpc_cidr            = "10.20.0.0/16"
  azs                 = ["us-east-1a", "us-east-1b"]
  public_subnet_cidrs = ["10.20.1.0/24", "10.20.2.0/24"]
  app_subnet_cidrs    = ["10.20.11.0/24", "10.20.12.0/24"]
  db_subnet_cidrs     = ["10.20.21.0/24", "10.20.22.0/24"]
  nat_gateway_mode    = "single"
}
```

## Entrées

| Nom | Description | Type | Défaut |
|---|---|---|---|
| `name_prefix` | Préfixe de nommage <projet>-<environnement>. | `string` | requis |
| `vpc_cidr` | Bloc CIDR principal du VPC (ex. 10.20.0.0/16). | `string` | requis |
| `azs` | Zones de disponibilité utilisées (au moins deux pour la haute disponibilité). | `list(string)` | requis |
| `public_subnet_cidrs` | CIDR des sous-réseaux publics (un par AZ, même ordre que azs). | `list(string)` | requis |
| `app_subnet_cidrs` | CIDR des sous-réseaux privés applicatifs (un par AZ). | `list(string)` | requis |
| `db_subnet_cidrs` | CIDR des sous-réseaux privés base de données (un par AZ). | `list(string)` | requis |
| `nat_gateway_mode` | Stratégie de sortie des sous-réseaux privés : single (1 NAT, économique), per_az (1 NAT par AZ, haute dispo) ou none. | `string` | `"single"` |
| `tags` | Tags supplémentaires appliqués aux ressources du module. | `map(string)` | `{}` |

## Sorties

| Nom | Description |
|---|---|
| `vpc_id` | Identifiant du VPC. |
| `vpc_cidr` | CIDR du VPC. |
| `public_subnet_ids` | Sous-réseaux publics (ALB, NAT). |
| `app_subnet_ids` | Sous-réseaux privés applicatifs (Auto Scaling Group). |
| `db_subnet_ids` | Sous-réseaux privés base de données (RDS). |
| `nat_public_ips` | IP publiques de sortie des ressources privées. |

## Versions

Terraform `>= 1.10.0`, provider `hashicorp/aws ~> 5.0`.
