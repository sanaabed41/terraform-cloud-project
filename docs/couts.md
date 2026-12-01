# Estimation des coûts

Prix à la demande **us-east-1**, indicatifs (vérifier avec [AWS Pricing Calculator](https://calculator.aws/)). Hors trafic sortant significatif.

## Environnement dev (déployé pour la démonstration)

| Ressource | Qté | Prix unitaire | $/heure | $/jour |
|---|---|---|---|---|
| NAT Gateway | 1 | 0,045 $/h (+0,045 $/Go traité) | 0,045 | 1,08 |
| Application Load Balancer | 1 | 0,0225 $/h + LCU (~0,008) | 0,031 | 0,74 |
| EC2 t3.micro | 2 | 0,0104 $/h | 0,021 | 0,50 |
| RDS db.t3.micro MySQL Single-AZ | 1 | 0,017 $/h | 0,017 | 0,41 |
| Stockage RDS gp3 | 20 Go | 0,115 $/Go-mois | 0,003 | 0,08 |
| IPv4 publiques (ALB ×2, NAT ×1) | 3 | 0,005 $/h | 0,015 | 0,36 |
| EBS gp3 | 2 × 10 Go | 0,08 $/Go-mois | 0,002 | 0,05 |
| S3, SSM, endpoint S3 Gateway | — | négligeable / gratuit | ~0 | ~0 |
| **Total dev** | | | **≈ 0,13 $** | **≈ 3,2 $** |

→ Une répétition de 2 h + la démonstration (2 h) ≈ **0,60 $** sur le budget Learner Lab de 50 $. Un oubli d'un mois ≈ **95 $** : d'où la destruction obligatoire.

## Environnement prod (estimation, non déployé)

| Ressource | $/heure |
|---|---|
| 2 NAT Gateways | 0,090 |
| ALB | 0,031 |
| 2 × t3.small | 0,042 |
| RDS db.t3.small Multi-AZ | 0,068 |
| IPv4 (4) | 0,020 |
| Stockage | 0,010 |
| **Total** | **≈ 0,26 $/h ≈ 190 $/mois** |

## Ressources générant des coûts (à surveiller)
1. **NAT Gateway** — le poste le plus cher, facturé même sans trafic.
2. **ALB** — facturé à l'heure.
3. **RDS** — facturé à l'heure ; Multi-AZ double le prix.
4. **EC2** — selon le nombre d'instances de l'ASG.
5. **IPv4 publiques** — 0,005 $/h chacune depuis 2024.

## Optimisations possibles
- dev : `nat_gateway_mode = "none"` + AMI préconstruite (Packer) → −1 $/jour.
- Instances Graviton (t4g) : −20 %.
- Arrêter RDS hors heures de travail ; Savings Plans / Reserved Instances en prod.
- Endpoint S3 Gateway déjà en place : le trafic S3 ne passe pas par la NAT.

## Procédure de nettoyage
```bash
./scripts/tf.sh dev destroy      # puis test s'il a été déployé
aws ec2 describe-nat-gateways --filter Name=state,Values=available --query 'NatGateways[].NatGatewayId'
aws elbv2 describe-load-balancers --query 'LoadBalancers[].LoadBalancerName'
aws rds describe-db-instances --query 'DBInstances[].DBInstanceIdentifier'
```
Les trois listes doivent être vides. Le bucket d'état (quelques Ko) peut être conservé.
