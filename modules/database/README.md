# Module `database`

Base de données : RDS MySQL 8.0 chiffrée, non publique, dans un DB subnet group privé, groupe de paramètres imposant TLS, mot de passe généré (random_password) et publié en SecureString dans SSM.

## Utilisation

```hcl
module "database" {
  source        = "../../modules/database"
  name_prefix   = "cloud5-dev"
  db_subnet_ids = module.network.db_subnet_ids
  db_sg_id      = module.security.db_sg_id
}
```

## Entrées

| Nom | Description | Type | Défaut |
|---|---|---|---|
| `name_prefix` | Préfixe de nommage <projet>-<environnement>. | `string` | requis |
| `db_subnet_ids` | Sous-réseaux privés DB (au moins deux AZ, exigence RDS). | `list(string)` | requis |
| `db_sg_id` | Security Group de la base. | `string` | requis |
| `engine_version` | Version majeure MySQL. | `string` | `"8.0"` |
| `instance_class` | Classe d'instance RDS. | `string` | `"db.t3.micro"` |
| `allocated_storage` | Stockage initial (Go). | `number` | `20` |
| `max_allocated_storage` | Plafond d'autoscaling du stockage (Go). | `number` | `50` |
| `db_name` | Nom de la base initiale. | `string` | `"appdb"` |
| `master_username` | Utilisateur administrateur (non sensible ; le mot de passe est généré). | `string` | `"dbadmin"` |
| `db_port` | Port MySQL. | `number` | `3306` |
| `multi_az` | Instance de secours synchrone dans une 2e AZ (prod). | `bool` | `false` |
| `backup_retention_days` | Rétention des sauvegardes automatiques (jours). | `number` | `1` |
| `deletion_protection` | Empêche la suppression accidentelle (prod). | `bool` | `false` |
| `skip_final_snapshot` | Ne pas créer de snapshot final à la destruction (dev/test). | `bool` | `true` |
| `store_password_in_ssm` | Publier le mot de passe (SecureString) et l'endpoint dans SSM Parameter Store. | `bool` | `true` |
| `tags` | Tags supplémentaires. | `map(string)` | `{}` |

## Sorties

| Nom | Description |
|---|---|
| `db_endpoint` | Adresse DNS de la base (résout vers une IP privée). |
| `db_port` | Port de la base. |
| `db_identifier` | Identifiant RDS. |
| `db_password_ssm_parameter` | Nom du paramètre SSM contenant le mot de passe (la valeur n'est jamais affichée). |

## Versions

Terraform `>= 1.10.0`, provider `hashicorp/aws ~> 5.0`, `hashicorp/random ~> 3.6`.
