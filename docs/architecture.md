# Architecture

## Vue d'ensemble

```mermaid
flowchart LR
    dev[Développeurs] -->|git push / PR| repo[Dépôt GitHub]
    repo --> ci[GitHub Actions<br/>fmt · init · validate · plan · apply]
    ci -->|état| state[(S3 tfstate)]
    ci -->|API AWS| aws
    subgraph aws[AWS us-east-1]
      net[Réseau<br/>VPC · subnets · IGW · NAT]
      lb[Load Balancer<br/>ALB · TG · listeners]
      asg[Auto Scaling<br/>LT · ASG · scaling]
      db[Base de données<br/>RDS MySQL]
      st[Stockage<br/>S3]
    end
```

## Plan d'adressage (dev)

| Subnet | CIDR | AZ | Route par défaut | Contenu |
|---|---|---|---|---|
| public-a | 10.20.1.0/24 | us-east-1a | IGW | ALB, NAT Gateway |
| public-b | 10.20.2.0/24 | us-east-1b | IGW | ALB |
| app-a | 10.20.11.0/24 | us-east-1a | NAT | EC2 (ASG) |
| app-b | 10.20.12.0/24 | us-east-1b | NAT | EC2 (ASG) |
| db-a | 10.20.21.0/24 | us-east-1a | aucune | RDS primaire |
| db-b | 10.20.22.0/24 | us-east-1b | aucune | RDS standby (prod) |

Test et prod utilisent le même découpage dans 10.30.0.0/16 et 10.40.0.0/16 (pas de chevauchement, peering possible).

## Flux réseau

```mermaid
flowchart LR
    I((Internet)) -- "80/443" --> ALB[SG alb]
    ALB -- "80 (SG→SG)" --> APP[SG app]
    APP -- "3306 (SG→SG)" --> DB[SG db]
    APP -- "80/443 via NAT" --> I
    APP -- "S3 via VPC endpoint" --> S3[(S3)]
```

## Dépendances entre modules

```mermaid
flowchart TB
    network --> security
    storage --> security
    network --> load_balancer
    security --> load_balancer
    storage --> load_balancer
    network --> compute
    security --> compute
    load_balancer --> compute
    network --> database
    security --> database
```
Toutes les dépendances sont explicites (sorties de modules passées en entrée) ; la seule dépendance implicite documentée est `storage.bucket_id` qui référence la bucket policy pour que l'ALB n'active ses journaux qu'après sa création.

## Haute disponibilité

| Panne | Comportement |
|---|---|
| Une instance | Health check ALB (2 × 15 s) → retirée du TG ; ASG (health check ELB) la remplace |
| Une AZ (prod) | ALB et ASG multi-AZ ; NAT par AZ ; RDS Multi-AZ bascule automatiquement |
| Charge CPU | Suivi de cible 50 % : l'ASG ajoute des instances jusqu'à `max_size` |

## Différences entre environnements

| | dev | test | prod |
|---|---|---|---|
| But | Essais rapides | Validation fonctionnelle | Production |
| NAT | 1 | 1 | 1 par AZ |
| EC2 | 2-4 × t3.micro | 2-4 × t3.micro | 2-6 × t3.small |
| RDS | db.t3.micro Single-AZ, 1 j de sauvegarde | idem, 3 j | db.t3.small Multi-AZ, 7 j, protection, snapshot final |
| Déploiement | Automatique (push main) | Manuel + approbation | Manuel + approbation |
