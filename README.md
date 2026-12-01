# Terraform Cloud Project — Plateforme Web haute disponibilité sur AWS avec CI/CD

Infrastructure AWS modulaire, sécurisée et reproductible, décrite avec Terraform et déployée par un pipeline GitHub Actions. Elle héberge une application Web derrière un Application Load Balancer, sur des instances réparties dans deux zones de disponibilité, avec une base RDS privée.

## Sommaire
1. [Architecture](#1-architecture)
2. [Prérequis](#2-prérequis)
3. [Authentification sans secret en clair](#3-authentification-sans-secret-en-clair)
4. [Déploiement : init, plan, apply, destroy](#4-déploiement)
5. [Modules](#5-modules)
6. [Variables et outputs principaux](#6-variables-et-outputs-principaux)
7. [Pipeline CI/CD](#7-pipeline-cicd)
8. [Tests](#8-tests)
9. [Coûts et limites connus](#9-coûts-et-limites-connus)
10. [Dépannage](#10-dépannage)

---

## 1. Architecture

```mermaid
flowchart TB
    user((Internet)) -->|HTTP 80| alb
    subgraph vpc["VPC 10.20.0.0/16 (us-east-1)"]
      igw[Internet Gateway]
      subgraph aza["AZ A"]
        pubA["Public 10.20.1.0/24<br/>ALB · NAT GW"]
        appA["Privé App 10.20.11.0/24<br/>EC2 nginx"]
        dbA["Privé DB 10.20.21.0/24<br/>RDS MySQL"]
      end
      subgraph azb["AZ B"]
        pubB["Public 10.20.2.0/24<br/>ALB"]
        appB["Privé App 10.20.12.0/24<br/>EC2 nginx"]
        dbB["Privé DB 10.20.22.0/24<br/>(standby si Multi-AZ)"]
      end
      alb[Application Load Balancer]
      asg[[Auto Scaling Group min 2 / max 4]]
      vpce[(VPC Endpoint S3)]
    end
    s3[(S3 assets + logs ALB)]
    state[(S3 tfstate<br/>chiffré · versionné · verrou)]
    alb --> appA & appB
    asg -.gère.-> appA & appB
    appA & appB -->|3306 SG→SG| dbA
    appA & appB -->|sortie contrôlée| pubA --> igw
    appA & appB --> vpce --> s3
    alb -->|access logs| s3
    gh[GitHub Actions] -->|plan / apply| state
```

Détails : [docs/architecture.md](docs/architecture.md) · Sécurité : [docs/securite.md](docs/securite.md)

| Composant | Choix |
|---|---|
| Réseau | VPC /16 sur 2 AZ : 2 subnets publics, 2 privés App, 2 privés DB (isolés, sans route Internet) |
| Sortie privée | NAT Gateway (`single` en dev/test, `per_az` en prod) + endpoint S3 Gateway gratuit |
| Entrée | ALB public, health check `/health`, journaux d'accès dans S3 |
| Calcul | Launch Template AL2023 (IMDSv2, EBS chiffré) + ASG multi-AZ, health check ELB, suivi CPU 50 % |
| Données | RDS MySQL 8.0 privée, chiffrée, TLS imposé, mot de passe généré et stocké en SSM SecureString |
| Stockage | S3 privé, versionné, chiffré, cycle de vie |
| État | Backend S3 chiffré, versionné, verrou natif `use_lockfile`, une clé par environnement |

### Arborescence
```
terraform-cloud-project/
├── .github/workflows/terraform.yml   # pipeline CI/CD
├── bootstrap/                        # création du bucket d'état (une fois)
├── modules/{network,security,load-balancer,compute,database,storage}/
├── environments/{dev,test,prod}/     # mêmes modules, variables et état distincts
├── scripts/                          # wrappers et tests automatisés
├── docs/                             # architecture, sécurité, coûts, tests, guide de démo
├── .gitignore  README.md  LICENSE
```

## 2. Prérequis

| Outil | Version |
|---|---|
| Terraform | ≥ 1.10 (requis pour `use_lockfile`) |
| AWS CLI | v2 |
| Git, bash, curl | — |
| GitHub CLI `gh` (optionnel) | pour `scripts/update-github-secrets.sh` |

Cloud : un compte AWS (ici **AWS Academy Learner Lab**, région `us-east-1`). Contraintes Learner Lab prises en compte :
- création de rôles IAM interdite → les instances utilisent le profil fourni `LabInstanceProfile` (`create_instance_role = false`) ;
- identifiants **temporaires** (≈ 4 h) avec `aws_session_token` ;
- régions limitées à `us-east-1` / `us-west-2`, types d'instance limités (t3.micro/small…).

## 3. Authentification sans secret en clair

**En local** : dans Learner Lab, cliquer *AWS Details → AWS CLI → Show* et coller le bloc dans `~/.aws/credentials` (hors du dépôt). Vérifier :
```bash
aws sts get-caller-identity
```
**Dans le pipeline** : les trois valeurs sont stockées dans les **GitHub Secrets** (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`), masquées dans les journaux. À rafraîchir à chaque session Lab : `./scripts/update-github-secrets.sh`.
Sur un compte AWS standard, on remplace ce mécanisme par la **fédération OIDC GitHub → rôle IAM** (aucune clé longue durée) : voir [docs/securite.md](docs/securite.md#pipeline).

**Mot de passe RDS** : jamais saisi ni versionné. Il est généré par `random_password`, stocké dans l'état (chiffré, bucket privé) et dans SSM Parameter Store :
```bash
aws ssm get-parameter --name /cloud5/dev/db/master-password --with-decryption --query Parameter.Value --output text
```

## 4. Déploiement

### 4.1 Bootstrap du backend (une seule fois)
```bash
./scripts/bootstrap.sh          # crée cloud5-tfstate-<ACCOUNT_ID> (versionné, chiffré, privé)
```

### 4.2 Cycle de vie d'un environnement
```bash
./scripts/tf.sh dev init        # terraform init -backend-config="bucket=cloud5-tfstate-<ACCOUNT_ID>"
./scripts/tf.sh dev fmt         # terraform fmt -check -recursive
./scripts/tf.sh dev validate    # terraform validate
./scripts/tf.sh dev plan        # terraform plan -out=tfplan + plan.txt lisible
./scripts/tf.sh dev apply       # applique le plan enregistré (≈ 10-12 min, RDS est le plus long)
./scripts/tf.sh dev output      # alb_url, asg_name, db_endpoint…
./scripts/tf.sh dev destroy     # suppression complète (≈ 8-10 min)
```
Équivalent Terraform pur :
```bash
cd environments/dev
terraform init -backend-config="bucket=cloud5-tfstate-<ACCOUNT_ID>"
terraform plan -out=tfplan && terraform apply tfplan
terraform destroy
```

## 5. Modules

| Module | Ressources |
|---|---|
| [network](modules/network) | VPC, subnets ×6, IGW, NAT + EIP, tables de routage, endpoint S3 |
| [security](modules/security) | SG ALB / App / DB chaînés, rôle IAM minimal optionnel |
| [load-balancer](modules/load-balancer) | ALB, Target Group + health check, listeners HTTP/HTTPS |
| [compute](modules/compute) | Launch Template, user_data nginx, ASG, politique de scaling |
| [database](modules/database) | RDS MySQL, DB subnet group, parameter group (TLS), paramètres SSM |
| [storage](modules/storage) | S3 versionné, chiffré, privé, cycle de vie, policy logs ALB |

Chaque module contient `main.tf`, `variables.tf` (typées, documentées, validées), `outputs.tf`, `versions.tf` et un `README.md`.

## 6. Variables et outputs principaux

| Variable | dev | test | prod | Description |
|---|---|---|---|---|
| `aws_region` | us-east-1 | us-east-1 | us-east-1 | Région |
| `environment` | dev | test | prod | Validé ∈ {dev,test,prod} |
| `vpc_cidr` | 10.20.0.0/16 | 10.30.0.0/16 | 10.40.0.0/16 | Bloc réseau |
| `nat_gateway_mode` | single | single | per_az | Stratégie de sortie |
| `instance_type` | t3.micro | t3.micro | t3.small | Type d'instance |
| `min_size` / `max_size` | 2 / 4 | 2 / 4 | 2 / 6 | Capacité ASG |
| `db_instance_class` | db.t3.micro | db.t3.micro | db.t3.small | Classe RDS |
| `db_multi_az` | false | false | true | Haute dispo base |
| `db_deletion_protection` | false | false | true | Protection |
| `project_name` | cloud5 | cloud5 | cloud5 | Préfixe de nommage |

Nommage `<projet>-<environnement>-<ressource>` (ex. `cloud5-dev-alb`). Tags obligatoires via `default_tags` : `Project`, `Environment`, `Owner`, `ManagedBy`.

| Output | Usage |
|---|---|
| `alb_url` | URL publique de l'application |
| `asg_name`, `target_group_arn` | Tests de panne et de scaling |
| `db_endpoint` | Endpoint privé RDS |
| `db_password_ssm_parameter` | Emplacement du mot de passe (valeur non affichée) |
| `assets_bucket`, `vpc_id`, `nat_public_ips` | Vérifications |

## 7. Pipeline CI/CD

Fichier : [.github/workflows/terraform.yml](.github/workflows/terraform.yml)

```
PR → main ─► fmt -check ─► init ─► validate ─► plan (dev, test, prod) ─► plan.txt (artefact + commentaire PR)
push main ─► fmt ─► plan dev ─► apply dev (automatique)
manuel    ─► plan ─► [approbation requise test/prod] ─► apply | destroy
```

| Déclencheur | Environnements | Apply |
|---|---|---|
| Pull Request | dev, test, prod | Jamais (plan uniquement) |
| Push sur `main` (protégée) | dev | Automatique |
| `workflow_dispatch` | au choix | test/prod : **approbation manuelle** via GitHub Environments |

Configuration GitHub (une fois) :
1. **Secrets** (*Settings → Secrets and variables → Actions → Secrets*) : `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`.
2. **Variables** : `TF_STATE_BUCKET` = sortie du bootstrap, `AWS_REGION` = `us-east-1`.
3. **Environments** (*Settings → Environments*) : créer `dev`, `test`, `prod` ; pour `test` et `prod` cocher *Required reviewers* et limiter *Deployment branches* à `main`.
4. **Branch protection** sur `main` : PR obligatoire, checks `Format` et `Plan` requis.

> Le plan binaire `tfplan` n'est jamais publié (il contient le mot de passe RDS en clair) ; seul `plan.txt`, où les valeurs sensibles sont masquées, est conservé.

## 8. Tests

| Test | Commande | Attendu |
|---|---|---|
| Format | `terraform fmt -check -recursive` | Aucune différence |
| Validation | `./scripts/tf.sh dev validate` | Success |
| Plan | `./scripts/tf.sh dev plan` | Plan sans erreur |
| Accès Web + répartition | `./scripts/test-load-balancing.sh dev 20` | ≥ 2 instances observées |
| Panne | `./scripts/test-failover.sh dev` | HTTP 200 continu, instance remplacée |
| Auto Scaling | `./scripts/test-scaling.sh dev 3 2` | 3 instances puis retour à 2 |
| Sécurité DB | `./scripts/test-db-security.sh dev` | Connexion refusée, IP privée |
| Qualité dépôt | `./scripts/check-repo.sh` | Aucun secret / état versionné |
| Destruction | `./scripts/tf.sh dev destroy` | Ressources supprimées |

Résultats et captures : [docs/tests.md](docs/tests.md).

## 9. Coûts et limites connus

Estimation dev ≈ **0,13 $/h ≈ 3 $/jour** (détail : [docs/couts.md](docs/couts.md)). Ressources facturées à l'heure même sans trafic : **NAT Gateway, ALB, RDS, EC2, IPv4 publiques**. → `terraform destroy` dès la fin de la démonstration.

Limites :
- HTTP uniquement en dev/test (HTTPS nécessite un domaine + certificat ACM ; prévu via `certificate_arn`).
- Learner Lab : pas de rôle IAM dédié ni d'OIDC ; identifiants à renouveler toutes les 4 h.
- NAT unique en dev/test : point de défaillance unique pour la sortie (accepté pour le coût).
- RDS Single-AZ hors prod.

## 10. Dépannage

| Symptôme | Cause / solution |
|---|---|
| `ExpiredToken` / `InvalidClientTokenId` | Session Lab expirée : relancer *Start Lab*, recopier les identifiants, `./scripts/update-github-secrets.sh` |
| `Error acquiring the state lock` | Un autre plan/apply tourne. Sinon : `terraform force-unlock <ID>` |
| `AccessDenied ... iam:CreateRole` | Laisser `create_instance_role = false` en Learner Lab |
| `AccessDenied ... s3:GetBucketObjectLockConfiguration` (SCP) | Learner Lab bloque cette lecture, faite par la ressource `aws_s3_bucket`. Les buckets sont donc créés et supprimés par l'AWS CLI (`modules/storage/scripts/s3-bucket.sh`) ; Terraform gère tous leurs réglages. `bash` + `aws` requis dans le PATH |
| Targets `unhealthy` | Attendre ~3 min (user_data) ; vérifier la NAT et `curl /health` via Session Manager |
| `Backend configuration changed` | `./scripts/tf.sh dev init` (utilise `-reconfigure`) |
| `BucketAlreadyExists` au bootstrap | Changer `project_name` (le nom inclut l'ID de compte) |
| Destroy bloqué sur le bucket | `storage_force_destroy = true` (dev/test) |
| Destroy prod refusé | `deletion_protection` volontairement actif : passer à `false`, apply, puis destroy |
