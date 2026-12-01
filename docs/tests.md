# Résultats des tests

À compléter pendant la répétition / la démonstration (date, résultat, capture dans `docs/captures/`).

| # | Test | Procédure | Attendu | Obtenu | Capture |
|---|---|---|---|---|---|
| 1 | Format | `terraform fmt -check -recursive` | Aucune différence | ✅ Aucune différence (01/12/2026) | `01-fmt.png` |
| 2 | Validation | `terraform validate` | Success | ✅ `Success! The configuration is valid.` dans bootstrap, dev, test et prod | `02-validate.png` |
| 3 | Plan | `./scripts/tf.sh dev plan` | Plan sans erreur (`Plan: N to add`) | ✅ `Plan: 54 to add, 0 to change, 0 to destroy`. 1er apply : échec sur la description du SG app (apostrophe refusée par AWS), corrigée, puis `Apply complete! Resources: 10 added` (54/54) | `03-plan.png` |
| 4 | Accès Web | Ouvrir `alb_url` | Page « Terraform Cloud Project » | ✅ Page « Terraform Cloud Project » (titre `cloud5 - dev`) affichant l'Instance ID et l'AZ ; `/health` → HTTP 200 | `04-web.png` |
| 5 | Répartition | `./scripts/test-load-balancing.sh dev 20` | ≥ 2 Instance ID distincts, 2 AZ | ✅ 20 requêtes : 10 sur `i-009867fec92a39a8b`, 10 sur `i-0fef2f1bc77af05d4` (us-east-1b / us-east-1a) | `05-lb.png` |
| 6 | Panne | `./scripts/test-failover.sh dev 180` | HTTP 200 continu ; ASG relance une instance | ⚠️ Service maintenu : 60 requêtes OK / 5 en échec (2 × 502 + 3 timeouts dans les ~35 s qui suivent l'arrêt, le temps que le health check détecte la panne), puis HTTP 200 continu. L'ASG a remplacé l'instance arrêtée (`i-0aea2ee0ee7506155`, us-east-1b, InService/Healthy) en ~3 min | `06-failover.png` |
| 7 | Auto Scaling | `./scripts/test-scaling.sh dev 3 2` | 3 instances InService puis 2 | ✅ 3 instances InService (1a, 1b, 1b), puis retour à 2 (une par AZ) | `07-scaling.png` |
| 8 | Sécurité DB | `./scripts/test-db-security.sh dev` | PubliclyAccessible=False, IP 10.20.21.x/22.x, TCP refusé | ✅ PubliclyAccessible=False, IP privée 10.20.22.128, connexion TCP 3306 refusée/expirée | `08-db.png` |
| 9 | Qualité dépôt | `./scripts/check-repo.sh` | OK | ✅ `Contrôles qualité : OK` | `09-quality.png` |
| 10 | Pipeline | PR → onglet Actions | fmt, validate, plan verts ; plan commenté | _À vérifier sur la PR `fix/s3-learner-lab`_ | `10-pipeline.png` |
| 11 | Destruction | `./scripts/tf.sh dev destroy` | `Destroy complete!` | _À faire en fin de démonstration_ | `11-destroy.png` |

## Captures demandées par le sujet (console AWS)
- [ ] Pipeline avec fmt, validate et plan réussis (GitHub → Actions)
- [ ] VPC et sous-réseaux (VPC → Your VPCs / Subnets, filtrer `cloud5-dev`)
- [ ] Load Balancer et Target Group **healthy** (EC2 → Target Groups → `cloud5-dev-tg` → Targets)
- [ ] Auto Scaling Group et instances (EC2 → Auto Scaling Groups → `cloud5-dev-asg`)
- [ ] RDS dans les sous-réseaux privés (RDS → `cloud5-dev-db` → Connectivity : *Publicly accessible: No*, subnet group)
- [ ] Backend distant (S3 → `cloud5-tfstate-<id>` → `dev/terraform.tfstate`, onglet Properties : versioning + encryption)
- [ ] Page Web accessible (2 onglets montrant 2 Instance ID différents)
- [ ] Résultat du test de panne (terminal + Target Group montrant l'instance draining/unhealthy)
