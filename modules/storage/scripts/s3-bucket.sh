#!/usr/bin/env bash
# Crée ou supprime un bucket S3 avec l'AWS CLI.
# Usage : s3-bucket.sh create <bucket> <region>
#         s3-bucket.sh delete <bucket> <region> <force_destroy:true|false>
# Variable optionnelle TAGS_JSON : '{"TagSet":[{"Key":"k","Value":"v"}]}'
#
# Pourquoi ce script : dans AWS Academy Learner Lab, une SCP interdit
# s3:GetBucketObjectLockConfiguration. La ressource aws_s3_bucket du provider
# lit systématiquement cette configuration et échoue (AccessDenied). Le bucket
# est donc créé hors provider ; tous ses réglages (versioning, chiffrement,
# blocage public, policy, cycle de vie) restent gérés par Terraform.
set -euo pipefail

ACTION="${1:?action requise (create|delete)}"
BUCKET="${2:?nom du bucket requis}"
REGION="${3:-us-east-1}"
FORCE="${4:-false}"

exists() { aws s3api head-bucket --bucket "$BUCKET" --region "$REGION" >/dev/null 2>&1; }

case "$ACTION" in
  create)
    if exists; then
      echo "Bucket $BUCKET déjà présent."
    else
      if [[ "$REGION" == "us-east-1" ]]; then
        aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" >/dev/null
      else
        aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
          --create-bucket-configuration "LocationConstraint=$REGION" >/dev/null
      fi
      aws s3api wait bucket-exists --bucket "$BUCKET" --region "$REGION"
      echo "Bucket $BUCKET créé."
    fi
    if [[ -n "${TAGS_JSON:-}" ]]; then
      aws s3api put-bucket-tagging --bucket "$BUCKET" --region "$REGION" --tagging "$TAGS_JSON"
    fi
    ;;
  delete)
    if ! exists; then
      echo "Bucket $BUCKET absent, rien à supprimer."
      exit 0
    fi
    if [[ "$FORCE" == "true" ]]; then
      # Vide toutes les versions et marqueurs de suppression (bucket versionné).
      TMP="$(mktemp)"
      trap 'rm -f "$TMP"' EXIT
      TMP_CLI="$TMP"
      if command -v cygpath >/dev/null 2>&1; then TMP_CLI="$(cygpath -m "$TMP")"; fi # Git Bash -> aws.exe Windows
      while :; do
        OBJS=$(aws s3api list-object-versions --bucket "$BUCKET" --region "$REGION" --max-items 400 --output json \
          --query '[Versions[].{Key:Key,VersionId:VersionId}, DeleteMarkers[].{Key:Key,VersionId:VersionId}][]')
        if [[ -z "$OBJS" || "$OBJS" == "null" || "$OBJS" == "[]" ]]; then break; fi
        printf '{"Objects":%s,"Quiet":true}' "$OBJS" >"$TMP"
        aws s3api delete-objects --bucket "$BUCKET" --region "$REGION" --delete "file://$TMP_CLI" >/dev/null
      done
    fi
    aws s3api delete-bucket --bucket "$BUCKET" --region "$REGION"
    echo "Bucket $BUCKET supprimé."
    ;;
  *)
    echo "Action inconnue : $ACTION" >&2
    exit 1
    ;;
esac
