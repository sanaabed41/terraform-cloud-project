# Guide pratique : mise en place, répétition et démonstration

> Scripts bash : sous Windows, utilisez **Git Bash** ou **WSL**. Alternative sans rien installer : **AWS CloudShell** (console AWS, icône `>_`) qui a déjà `aws` et `git`.

---

## PARTIE A — Ce soir (≈ 1 h 30)

### A1. Outils (10 min)
```bash
terraform version        # doit afficher >= 1.10  (https://developer.hashicorp.com/terraform/install)
aws --version            # AWS CLI v2
git --version
```
Dans CloudShell, installer Terraform :
```bash
sudo yum install -y yum-utils && sudo yum-config-manager --add-repo https://rpm.releases.hashicorp.com/AmazonLinux/hashicorp.repo && sudo yum -y install terraform
```

### A2. Identifiants Learner Lab (2 min)
1. *Start Lab* → attendre le voyant vert.
2. *AWS Details* → *AWS CLI: Show* → copier le bloc dans `~/.aws/credentials` (section `[default]`).
3. Vérifier : `aws sts get-caller-identity` → noter l'**Account ID**.

### A3. Dépôt GitHub (10 min)
```bash
cd terraform-cloud-project
git init -b main
git add .gitignore LICENSE README.md
git commit -m "chore: initialisation du dépôt (gitignore, licence, README)"
git add bootstrap && git commit -m "feat(bootstrap): bucket S3 chiffré et versionné pour l'état Terraform"
git add modules && git commit -m "feat(modules): network, security, load-balancer, compute, database, storage"
git add environments && git commit -m "feat(env): environnements dev, test et prod avec états séparés"
git add .github && git commit -m "ci: pipeline fmt, validate, plan et apply contrôlé"
git add scripts docs && git commit -m "docs: scripts de test, architecture, sécurité, coûts"
git remote add origin https://github.com/<vous>/terraform-cloud-project.git
git push -u origin main
```
> Créez le dépôt **public** (il ne contient aucun secret) : les *Required reviewers* des Environments sont gratuits sur un dépôt public. Ajoutez l'encadrant en collaborateur.

### A4. Backend distant (3 min)
```bash
./scripts/bootstrap.sh
# -> Bucket d'état : cloud5-tfstate-123456789012
```

### A5. Configuration GitHub (10 min)
*Settings → Secrets and variables → Actions*
- **Secrets** : `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` (ou `./scripts/update-github-secrets.sh` avec `gh auth login`).
- **Variables** : `TF_STATE_BUCKET` = `cloud5-tfstate-<ACCOUNT_ID>`, `AWS_REGION` = `us-east-1`.

*Settings → Environments*
- `dev` : aucune règle.
- `test` et `prod` : **Required reviewers** = vous (et binôme) ; *Deployment branches* = `main`.

*Settings → Branches → Add rule* sur `main` : *Require a pull request* + *Require status checks* (`Format (terraform fmt)`, `Plan (dev)`).

### A6. Premier déploiement via le pipeline (15 min)
```bash
git checkout -b feature/demo-tag
# petite modification visible, ex. dans environments/dev/terraform.tfvars : owner = "<votre nom>"
git commit -am "chore(dev): renseigne le propriétaire"
git push -u origin feature/demo-tag
```
1. Ouvrir la **Pull Request** → Actions : `Format`, `Plan (dev)`, `Plan (test)`, `Plan (prod)` deviennent verts ; le plan est **commenté** dans la PR. 📸
2. **Merge** → le push sur `main` lance `Plan (dev)` puis `Apply (dev)` automatiquement (≈ 12 min, RDS est le plus long). 📸
3. Le résumé du job affiche l'URL de l'ALB.

*Plan B si le pipeline bloque :* `./scripts/tf.sh dev init && ./scripts/tf.sh dev plan && ./scripts/tf.sh dev apply`.

### A7. Tests et captures (25 min)
```bash
./scripts/tf.sh dev init          # en local, pour lire les outputs
./scripts/tf.sh dev output
./scripts/test-load-balancing.sh dev 20
./scripts/test-db-security.sh dev
./scripts/test-scaling.sh dev 3 2
./scripts/test-failover.sh dev 240
./scripts/check-repo.sh
```
Prendre les captures listées dans [tests.md](tests.md) et remplir le tableau.

### A8. Fin de soirée
- **Option recommandée** : `./scripts/tf.sh dev destroy` (ou Actions → *Run workflow* → dev / destroy). Demain on redéploie avant la présentation.
- Coût si vous laissez tourner jusqu'à demain midi : ≈ 2 $. ⚠️ Dans Learner Lab, la fin de session **arrête** les EC2 ; l'ASG les remplace au redémarrage du lab, ce qui peut prendre quelques minutes.

---

## PARTIE B — Demain matin, avant la soutenance (30 min avant)

1. *Start Lab* → recopier les identifiants dans `~/.aws/credentials` **et** dans GitHub (`./scripts/update-github-secrets.sh`). Les jetons expirent après ~4 h.
2. Actions → *Terraform CI/CD* → *Run workflow* → `dev` / `apply` (ou `./scripts/tf.sh dev apply`). Attendre ≈ 12 min.
3. Vérifier `./scripts/test-load-balancing.sh dev 6` : 2 Instance ID différents.
4. Ouvrir à l'avance les onglets : URL de l'ALB, console EC2 (Target Group), ASG, RDS, S3 état, GitHub Actions, la PR de la veille.

---

## PARTIE C — Script de démonstration (≈ 15 min)

| Min | Étape | Ce qu'on montre / dit |
|---|---|---|
| 0-2 | Contexte | Besoin : appli Web HA, sécurisée, reproductible, multi-env. Schéma du README. |
| 2-4 | Code | Arborescence ; un module (`compute`) : variables typées + validations, `locals` de tags, `for_each` dans `network`. Les 3 envs appellent les mêmes modules. |
| 4-6 | Backend | `backend.tf` + bucket S3 : versioning, chiffrement, `dev/`, `test/`, `prod/`, fichier `.tflock` pendant un plan. |
| 6-8 | CI/CD | La PR : jobs verts, plan commenté ; règle d'approbation sur `prod` ; secrets masqués. |
| 8-10 | Infra vivante | URL ALB → rafraîchir : l'Instance ID et l'AZ changent. Target Group : 2 *healthy*. |
| 10-12 | Panne | `./scripts/test-failover.sh dev 120` : HTTP 200 en continu, l'ASG relance une instance. |
| 12-13 | Sécurité DB | `./scripts/test-db-security.sh dev` : IP privée, connexion refusée ; SG DB ← SG app uniquement. |
| 13-14 | Coûts | Tableau [couts.md](couts.md) : ≈ 0,13 $/h, NAT = 1er poste. |
| 14-15 | Destruction | Actions → *Run workflow* → dev / destroy (ou `./scripts/tf.sh dev destroy`) : lancé en direct, se termine pendant les questions. |

### Questions probables
- **Pourquoi une NAT unique en dev ?** Coût (1,08 $/j par NAT) ; en prod `per_az` supprime le point de défaillance unique.
- **Pourquoi `LabInstanceProfile` ?** Learner Lab interdit `iam:CreateRole` ; le module sait créer le rôle minimal (`create_instance_role = true`) sur un compte normal.
- **Comment est géré le mot de passe RDS ?** Généré par Terraform, stocké dans l'état chiffré et SSM SecureString, jamais dans Git ni dans les logs.
- **Pourquoi `use_lockfile` et pas DynamoDB ?** Verrouillage S3 natif depuis Terraform 1.10, DynamoDB est déprécié pour le backend S3.
- **Comment éviter un apply prod accidentel ?** Apply seulement depuis `main` protégée + Environment `prod` avec approbation manuelle + `deletion_protection` sur ALB et RDS.
- **Pourquoi pas d'OIDC ?** Impossible de créer le fournisseur OIDC dans Learner Lab ; c'est la cible documentée (rôle IAM restreint au dépôt et à la branche).
- **HTTPS ?** Prévu (`certificate_arn` → listener 443 + redirection 80→443) ; nécessite un domaine et un certificat ACM.
