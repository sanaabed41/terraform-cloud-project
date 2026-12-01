#!/usr/bin/env bash
# Test "Accès Web" + "Répartition" : N requêtes sur l'ALB, comptage des instances qui répondent.
# Usage : ./scripts/test-load-balancing.sh <dev|test|prod> [nb_requetes]
set -euo pipefail
ENV="${1:-dev}"; N="${2:-20}"
cd "$(dirname "$0")/../environments/$ENV"
URL=$(terraform output -raw alb_url)
echo "URL : $URL ($N requêtes)"
for i in $(seq 1 "$N"); do
  curl -s --max-time 5 "$URL" | grep -o 'i-[0-9a-f]\{8,17\}' | head -1 || echo "ECHEC"
done | sort | uniq -c | tee /tmp/lb-result.txt
HOSTS=$(grep -c ' i-' /tmp/lb-result.txt || true)
echo "Instances distinctes ayant répondu : $HOSTS"
[[ "$HOSTS" -ge 2 ]] && echo "RÉSULTAT : OK (répartition observée)" || echo "RÉSULTAT : KO"
