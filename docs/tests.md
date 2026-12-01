# Résultats des tests

À compléter pendant la répétition / la démonstration (date, résultat, capture dans `docs/captures/`).

| # | Test | Procédure | Attendu | Obtenu | Capture |
|---|---|---|---|---|---|
| 1 | Format | `terraform fmt -check -recursive` | Aucune différence | | `01-fmt.png` |
| 2 | Validation | `terraform validate` | Success | | `02-validate.png` |
| 3 | Plan | `./scripts/tf.sh dev plan` | Plan sans erreur (`Plan: N to add`) | | `03-plan.png` |
| 4 | Accès Web | Ouvrir `alb_url` | Page « Terraform Cloud Project » | | `04-web.png` |
| 5 | Répartition | `./scripts/test-load-balancing.sh dev 20` | ≥ 2 Instance ID distincts, 2 AZ | | `05-lb.png` |
| 6 | Panne | `./scripts/test-failover.sh dev` | HTTP 200 continu ; ASG relance une instance | | `06-failover.png` |
| 7 | Auto Scaling | `./scripts/test-scaling.sh dev 3 2` | 3 instances InService puis 2 | | `07-scaling.png` |
| 8 | Sécurité DB | `./scripts/test-db-security.sh dev` | PubliclyAccessible=False, IP 10.20.21.x/22.x, TCP refusé | | `08-db.png` |
| 9 | Qualité dépôt | `./scripts/check-repo.sh` | OK | | `09-quality.png` |
| 10 | Pipeline | PR → onglet Actions | fmt, validate, plan verts ; plan commenté | | `10-pipeline.png` |
| 11 | Destruction | `./scripts/tf.sh dev destroy` | `Destroy complete!` | | `11-destroy.png` |

## Captures demandées par le sujet (console AWS)
- [ ] Pipeline avec fmt, validate et plan réussis (GitHub → Actions)
- [ ] VPC et sous-réseaux (VPC → Your VPCs / Subnets, filtrer `cloud5-dev`)
- [ ] Load Balancer et Target Group **healthy** (EC2 → Target Groups → `cloud5-dev-tg` → Targets)
- [ ] Auto Scaling Group et instances (EC2 → Auto Scaling Groups → `cloud5-dev-asg`)
- [ ] RDS dans les sous-réseaux privés (RDS → `cloud5-dev-db` → Connectivity : *Publicly accessible: No*, subnet group)
- [ ] Backend distant (S3 → `cloud5-tfstate-<id>` → `dev/terraform.tfstate`, onglet Properties : versioning + encryption)
- [ ] Page Web accessible (2 onglets montrant 2 Instance ID différents)
- [ ] Résultat du test de panne (terminal + Target Group montrant l'instance draining/unhealthy)
