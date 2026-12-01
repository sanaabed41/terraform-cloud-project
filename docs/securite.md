# Choix de sécurité

## 1. Réseau — défense en profondeur

| Règle exigée | Mise en œuvre |
|---|---|
| ALB accepte HTTP/HTTPS depuis Internet | `sg-alb` : entrée 80 (et 443 si certificat) depuis 0.0.0.0/0 ; sortie **uniquement** vers `sg-app` |
| Instances : trafic Web uniquement depuis l'ALB | `sg-app` : entrée 80 avec `referenced_security_group_id = sg-alb` (aucune plage IP) |
| DB : uniquement depuis le SG applicatif | `sg-db` : entrée 3306 depuis `sg-app` ; aucune sortie |
| DB non accessible depuis Internet | `publicly_accessible = false`, subnets DB **sans route** vers Internet, DNS → IP privée |
| Instances non exposées | Subnets privés, `map_public_ip_on_launch = false`, aucune IP publique |

## 2. Accès administratif limité et justifié
- **Aucun port SSH ouvert**, aucune paire de clés. L'administration se fait via **AWS Systems Manager Session Manager** (journalisé dans CloudTrail, authentifié par IAM).
- Justification : le diagnostic des instances (user_data, nginx) est le seul besoin d'accès ; il ne justifie pas d'exposer un port.

## 3. Secrets
| Secret | Traitement |
|---|---|
| Identifiants AWS (pipeline) | GitHub Secrets, masqués dans les logs ; jamais dans le dépôt |
| Identifiants AWS (local) | `~/.aws/credentials`, hors dépôt |
| Mot de passe RDS | `random_password` → état chiffré + SSM SecureString ; sortie Terraform non exposée |
| Plan binaire | Non publié (contient les valeurs sensibles) ; seul `plan.txt` masqué est conservé |
- `.gitignore` exclut `*.tfstate`, `.terraform/`, `tfplan`, `*.secret.tfvars`, `.env`, `*.pem`.
- `scripts/check-repo.sh` recherche les clés `AKIA/ASIA` et mots de passe en clair.

## 4. Chiffrement
| Donnée | Chiffrement |
|---|---|
| État Terraform | SSE-S3 (AES-256) + `encrypt = true` + policy refusant tout accès non TLS |
| RDS | `storage_encrypted = true` (KMS aws/rds) ; `require_secure_transport = 1` (TLS obligatoire) |
| EBS des instances | `encrypted = true` |
| S3 assets/logs | SSE-S3 (seul mode accepté par la livraison des logs ALB) ; policy TLS obligatoire |
| Paramètre mot de passe | SSM SecureString (KMS) |

## 5. S3
- Block Public Access activé sur les 4 options, ACL désactivées (`BucketOwnerEnforced`).
- Versioning activé, cycle de vie : logs → STANDARD_IA à 30 j, expiration à 90 j ; anciennes versions supprimées à 30 j.
- Aucune exception d'accès public.

## 6. IAM — moindre privilège
Le module `security` sait créer un rôle dédié aux instances contenant **uniquement** :
- `AmazonSSMManagedInstanceCore` (Session Manager) ;
- `s3:GetObject` sur `arn:…:bucket/assets/*` et `s3:ListBucket` limité au préfixe `assets/`.

**Contrainte Learner Lab** : `iam:CreateRole` est refusé ; on utilise donc `LabInstanceProfile` (`create_instance_role = false`). Ce rôle est plus large que nécessaire : c'est un écart **connu et documenté**, corrigé en passant `create_instance_role = true` sur un compte standard.

## 7. Durcissement des instances
- IMDSv2 obligatoire (`http_tokens = required`, hop limit 1) : protège contre le vol d'identifiants via SSRF.
- AMI Amazon Linux 2023 la plus récente à chaque plan ; `instance_refresh` remplace progressivement les instances.
- ALB : `drop_invalid_header_fields = true` ; politique TLS 1.3 si HTTPS.

## 8. Pipeline {#pipeline}
- Apply jamais déclenché depuis une PR ni une branche non protégée (`github.ref == refs/heads/main`).
- test/prod : GitHub Environments avec *Required reviewers* → validation manuelle obligatoire.
- `concurrency` par environnement + verrou S3 (`use_lockfile`) → pas de modifications concurrentes.
- Permissions du token GitHub réduites (`contents: read`, `pull-requests: write`).
- **Cible sur compte standard** : OIDC (`token.actions.githubusercontent.com`) → rôle IAM `cloud5-ci` assumable uniquement par `repo:<org>/<repo>:ref:refs/heads/main` (apply) ou `:pull_request` (plan en lecture seule). Supprime toute clé stockée.

## 9. État Terraform
- Bucket dédié, privé, versionné (restauration d'un état corrompu), chiffré, TLS obligatoire.
- Une clé par environnement (`dev/`, `test/`, `prod/terraform.tfstate`) → isolation des états.
- Verrouillage natif S3 (`use_lockfile = true`, fichier `.tflock`) sans table DynamoDB.
- Accès réservé aux principaux IAM du compte (pipeline et administrateurs).
