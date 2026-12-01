# Module `security`

Sécurité : Security Groups chaînés ALB → App → DB (références de SG, pas de plages IP) et rôle IAM minimal optionnel (SSM + lecture S3 assets/). En Learner Lab, `create_instance_role = false` réutilise `LabInstanceProfile`.

## Utilisation

```hcl
module "security" {
  source            = "../../modules/security"
  name_prefix       = "cloud5-dev"
  vpc_id            = module.network.vpc_id
  assets_bucket_arn = module.storage.bucket_arn
}
```

## Entrées

| Nom | Description | Type | Défaut |
|---|---|---|---|
| `name_prefix` | Préfixe de nommage <projet>-<environnement>. | `string` | requis |
| `vpc_id` | VPC dans lequel créer les Security Groups. | `string` | requis |
| `alb_ingress_ports` | Ports ouverts sur l'ALB depuis Internet. | `list(number)` | `[80, 443]` |
| `app_port` | Port d'écoute de l'application sur les instances. | `number` | `80` |
| `db_port` | Port de la base de données. | `number` | `3306` |
| `create_instance_role` | Créer un rôle IAM dédié (moindre privilège). false dans Learner Lab (iam:CreateRole interdit). | `bool` | `false` |
| `existing_instance_profile_name` | Profil d'instance existant utilisé si create_instance_role = false. | `string` | `"LabInstanceProfile"` |
| `assets_bucket_arn` | ARN du bucket S3 dont les instances peuvent lire le préfixe assets/. | `string` | requis |
| `tags` | Tags supplémentaires. | `map(string)` | `{}` |

## Sorties

| Nom | Description |
|---|---|
| `alb_sg_id` | Security Group de l'ALB. |
| `app_sg_id` | Security Group des instances applicatives. |
| `db_sg_id` | Security Group de la base de données. |
| `instance_profile_name` | Profil d'instance à attacher au Launch Template. |

## Versions

Terraform `>= 1.10.0`, provider `hashicorp/aws ~> 5.0`.
