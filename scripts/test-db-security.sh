#!/usr/bin/env bash
# Test "Sécurité DB" : la base ne doit pas être joignable depuis Internet.
# Usage : ./scripts/test-db-security.sh <dev|test|prod>
set -uo pipefail
ENV="${1:-dev}"
cd "$(dirname "$0")/../environments/$ENV"
EP=$(terraform output -raw db_endpoint)
ID="${EP%%.*}"
echo "Endpoint : $EP"
echo "1) PubliclyAccessible :"; aws rds describe-db-instances --db-instance-identifier "$ID" \
  --query 'DBInstances[0].[PubliclyAccessible,DBSubnetGroup.DBSubnetGroupName]' --output text
echo "2) Résolution DNS (doit être une IP privée 10.x) :"; getent hosts "$EP" || nslookup "$EP" || true
echo "3) Tentative de connexion TCP 3306 depuis ce poste (doit échouer) :"
if timeout 8 bash -c "</dev/tcp/$EP/3306" 2>/dev/null; then
  echo "RÉSULTAT : KO — la base est joignable !"
else
  echo "RÉSULTAT : OK — connexion refusée / expirée (base non exposée)"
fi
