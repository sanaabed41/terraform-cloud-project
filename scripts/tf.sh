#!/usr/bin/env bash
# Wrapper Terraform par environnement.
# Usage : ./scripts/tf.sh <dev|test|prod> <init|fmt|validate|plan|apply|destroy|output> [args...]
set -euo pipefail
ENV="${1:?environnement requis (dev|test|prod)}"; CMD="${2:?commande requise}"; shift 2
case "$ENV" in dev|test|prod) ;; *) echo "Environnement inconnu : $ENV" >&2; exit 1 ;; esac

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/environments/$ENV"

PROJECT="${PROJECT_NAME:-cloud5}"
if [[ -z "${TF_STATE_BUCKET:-}" ]]; then
  ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
  TF_STATE_BUCKET="${PROJECT}-tfstate-${ACCOUNT_ID}"
fi

case "$CMD" in
  init)     terraform init -input=false -reconfigure -backend-config="bucket=${TF_STATE_BUCKET}" "$@" ;;
  fmt)      terraform fmt -check -recursive "$ROOT" ;;
  validate) terraform validate ;;
  plan)     terraform plan -input=false -out=tfplan "$@" && terraform show -no-color tfplan > plan.txt && echo "Plan lisible : environments/$ENV/plan.txt" ;;
  apply)    if [[ -f tfplan ]]; then terraform apply -input=false tfplan; else terraform apply -input=false "$@"; fi; rm -f tfplan ;;
  destroy)  terraform destroy -input=false "$@" ;;
  output)   terraform output "$@" ;;
  *)        terraform "$CMD" "$@" ;;
esac
