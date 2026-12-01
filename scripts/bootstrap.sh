#!/usr/bin/env bash
# Crée le bucket d'état Terraform (une seule fois). Usage : ./scripts/bootstrap.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="${PROJECT_NAME:-cloud5}"
REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
BUCKET="${PROJECT}-tfstate-${ACCOUNT_ID}"

# 1. Création du bucket par l'AWS CLI (Learner Lab : la ressource aws_s3_bucket est
#    bloquée par une SCP sur s3:GetBucketObjectLockConfiguration).
TAGS_JSON="{\"TagSet\":[{\"Key\":\"Project\",\"Value\":\"${PROJECT}\"},{\"Key\":\"Environment\",\"Value\":\"shared\"},{\"Key\":\"ManagedBy\",\"Value\":\"Terraform\"}]}" \
  bash "$ROOT/modules/storage/scripts/s3-bucket.sh" create "$BUCKET" "$REGION"

# 2. Terraform applique versioning, chiffrement, blocage public, policy et cycle de vie.
cd "$ROOT/bootstrap"
terraform init -input=false
terraform apply -input=false -auto-approve -var="aws_region=${REGION}" -var="project_name=${PROJECT}"
BUCKET=$(terraform output -raw state_bucket)
echo
echo "Bucket d'état : $BUCKET"
echo "-> à déclarer dans GitHub : Settings > Secrets and variables > Actions > Variables > TF_STATE_BUCKET"
