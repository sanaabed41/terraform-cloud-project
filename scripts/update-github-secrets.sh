#!/usr/bin/env bash
# Learner Lab : les identifiants expirent (~4 h). Recopie ceux de ~/.aws/credentials
# dans les secrets GitHub du dépôt (nécessite la CLI gh authentifiée).
# Usage : ./scripts/update-github-secrets.sh [profil]
set -euo pipefail
PROFILE="${1:-default}"
for k in aws_access_key_id aws_secret_access_key aws_session_token; do
  v=$(aws configure get "$k" --profile "$PROFILE")
  [[ -n "$v" ]] || { echo "Valeur manquante : $k" >&2; exit 1; }
  printf '%s' "$v" | gh secret set "$(echo "$k" | tr '[:lower:]' '[:upper:]')"
done
echo "Secrets AWS mis à jour (les valeurs ne sont jamais affichées)."
