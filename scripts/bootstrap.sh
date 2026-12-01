#!/usr/bin/env bash
# Crée le bucket d'état Terraform (une seule fois). Usage : ./scripts/bootstrap.sh
set -euo pipefail
cd "$(dirname "$0")/../bootstrap"
terraform init -input=false
terraform apply -input=false -auto-approve
BUCKET=$(terraform output -raw state_bucket)
echo
echo "Bucket d'état : $BUCKET"
echo "-> à déclarer dans GitHub : Settings > Secrets and variables > Actions > Variables > TF_STATE_BUCKET"
