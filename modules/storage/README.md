# Module `storage`

Stockage : bucket S3 privé (Block Public Access, ACL désactivées), versioning, chiffrement SSE-S3, politique TLS obligatoire, cycle de vie (journaux, anciennes versions) et autorisation de livraison des journaux ALB.

## Utilisation

```hcl
module "storage" {
  source        = "../../modules/storage"
  name_prefix   = "cloud5-dev"
  force_destroy = true
}
```

## Entrées

| Nom | Description | Type | Défaut |
|---|---|---|---|
| `name_prefix` | Préfixe de nommage <projet>-<environnement>. | `string` | requis |
| `force_destroy` | Autoriser la suppression du bucket non vide (true en dev/test, false en prod). | `bool` | `false` |
| `enable_alb_log_delivery` | Autoriser l'ALB à écrire ses journaux d'accès dans le bucket. | `bool` | `true` |
| `alb_log_prefix` | Préfixe des journaux ALB dans le bucket. | `string` | `"logs/alb"` |
| `log_retention_days` | Durée de conservation des journaux (jours). | `number` | `90` |
| `noncurrent_version_days` | Durée de conservation des anciennes versions d'objets (jours). | `number` | `30` |
| `tags` | Tags supplémentaires. | `map(string)` | `{}` |

## Sorties

| Nom | Description |
|---|---|
| `bucket_id` | Nom du bucket. |
| `bucket_arn` | ARN du bucket. |
| `alb_log_prefix` | Préfixe des journaux ALB. |

## Versions

Terraform `>= 1.10.0`, provider `hashicorp/aws ~> 5.0`.
