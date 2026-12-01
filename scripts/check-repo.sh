#!/usr/bin/env bash
# Contrôles qualité : pas d'état, pas de .terraform, pas de clé AWS dans Git.
set -uo pipefail
cd "$(dirname "$0")/.."
FAIL=0
if git ls-files | grep -E '(\.tfstate|/\.terraform/|tfplan$)'; then echo "KO : fichiers d'état/plan versionnés"; FAIL=1; fi
if git grep -nE '(AKIA|ASIA)[A-Z0-9]{16}' -- . ':!scripts/check-repo.sh'; then echo "KO : clé AWS détectée"; FAIL=1; fi
if git grep -niE 'password\s*=\s*"[^"]+"' -- '*.tf' '*.tfvars'; then echo "KO : mot de passe en clair"; FAIL=1; fi
terraform fmt -check -recursive >/dev/null || { echo "KO : terraform fmt"; FAIL=1; }
[[ $FAIL -eq 0 ]] && echo "Contrôles qualité : OK"
exit $FAIL
