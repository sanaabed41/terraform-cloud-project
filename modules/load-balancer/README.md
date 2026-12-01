# Module `load-balancer`

Application Load Balancer public, Target Group avec health check `/health`, listener HTTP (redirection HTTPS si un certificat ACM est fourni) et journaux d'accès S3.

## Utilisation

```hcl
module "load_balancer" {
  source            = "../../modules/load-balancer"
  name_prefix       = "cloud5-dev"
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_id
}
```

## Entrées

| Nom | Description | Type | Défaut |
|---|---|---|---|
| `name_prefix` | Préfixe de nommage <projet>-<environnement> (max 28 caractères, limite AWS de 32 pour l'ALB). | `string` | requis |
| `vpc_id` | VPC du Target Group. | `string` | requis |
| `public_subnet_ids` | Sous-réseaux publics de l'ALB (au moins deux AZ). | `list(string)` | requis |
| `alb_sg_id` | Security Group de l'ALB. | `string` | requis |
| `app_port` | Port des instances cibles. | `number` | `80` |
| `health_check_path` | Chemin HTTP du health check. | `string` | `"/health"` |
| `certificate_arn` | ARN d'un certificat ACM pour activer HTTPS (null = HTTP seul). | `string` | `null` |
| `access_logs_bucket` | Bucket S3 des journaux d'accès (null = désactivé). | `string` | `null` |
| `access_logs_prefix` | Préfixe des journaux dans le bucket. | `string` | `"logs/alb"` |
| `enable_deletion_protection` | Protection contre la suppression (recommandé en prod). | `bool` | `false` |
| `tags` | Tags supplémentaires. | `map(string)` | `{}` |

## Sorties

| Nom | Description |
|---|---|
| `alb_dns_name` | Nom DNS public de l'ALB. |
| `alb_arn_suffix` | Suffixe ARN de l'ALB (métriques CloudWatch). |
| `target_group_arn` | ARN du Target Group (pour l'Auto Scaling Group). |
| `target_group_arn_suffix` | Suffixe ARN du Target Group. |

## Versions

Terraform `>= 1.10.0`, provider `hashicorp/aws ~> 5.0`.
