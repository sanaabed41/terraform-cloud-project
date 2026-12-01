# Module `compute`

Calcul : Launch Template (Amazon Linux 2023, IMDSv2 obligatoire, EBS chiffré, user_data nginx), Auto Scaling Group multi-AZ avec health check ELB, instance refresh et politique de suivi CPU.

## Utilisation

```hcl
module "compute" {
  source                = "../../modules/compute"
  name_prefix           = "cloud5-dev"
  project_name          = "cloud5"
  environment           = "dev"
  app_subnet_ids        = module.network.app_subnet_ids
  app_sg_id             = module.security.app_sg_id
  instance_profile_name = module.security.instance_profile_name
  target_group_arns     = [module.load_balancer.target_group_arn]
}
```

## Entrées

| Nom | Description | Type | Défaut |
|---|---|---|---|
| `name_prefix` | Préfixe de nommage <projet>-<environnement>. | `string` | requis |
| `project_name` | Nom du projet (affiché par l'application). | `string` | requis |
| `environment` | Environnement (affiché par l'application). | `string` | requis |
| `instance_type` | Type d'instance EC2. | `string` | `"t3.micro"` |
| `root_volume_size` | Taille du volume racine (Go). | `number` | `10` |
| `app_subnet_ids` | Sous-réseaux privés applicatifs (au moins deux AZ). | `list(string)` | requis |
| `app_sg_id` | Security Group des instances. | `string` | requis |
| `instance_profile_name` | Profil d'instance IAM. | `string` | requis |
| `target_group_arns` | Target Groups dans lesquels enregistrer les instances. | `list(string)` | requis |
| `min_size` | Nombre minimal d'instances. | `number` | `2` |
| `max_size` | Nombre maximal d'instances. | `number` | `4` |
| `desired_capacity` | Nombre d'instances souhaité à la création. | `number` | `2` |
| `cpu_target_value` | CPU moyen cible (%) de la politique de scaling. | `number` | `50` |
| `tags` | Tags supplémentaires (propagés aux instances). | `map(string)` | `{}` |

## Sorties

| Nom | Description |
|---|---|
| `asg_name` | Nom de l'Auto Scaling Group (utilisé par les scripts de test). |
| `launch_template_id` | Identifiant du Launch Template. |
| `ami_id` | AMI utilisée. |

## Versions

Terraform `>= 1.10.0`, provider `hashicorp/aws ~> 5.0`.
