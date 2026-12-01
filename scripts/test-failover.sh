#!/usr/bin/env bash
# Test "Panne" : arrête une instance de l'ASG et vérifie que le service reste disponible.
# Usage : ./scripts/test-failover.sh <dev|test|prod> [durée_secondes]
set -euo pipefail
ENV="${1:-dev}"; DURATION="${2:-240}"
cd "$(dirname "$0")/../environments/$ENV"
URL=$(terraform output -raw alb_url)
ASG=$(terraform output -raw asg_name)
TG=$(terraform output -raw target_group_arn)

VICTIM=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[?LifecycleState==`InService`].InstanceId | [0]' --output text)
echo "Instances avant :"; aws elbv2 describe-target-health --target-group-arn "$TG" \
  --query 'TargetHealthDescriptions[].[Target.Id,TargetHealth.State]' --output table
echo ">>> Arrêt de l'instance $VICTIM"
aws ec2 stop-instances --instance-ids "$VICTIM" >/dev/null

OK=0; KO=0; END=$((SECONDS + DURATION))
while (( SECONDS < END )); do
  CODE=$(curl -s -o /tmp/page.html -w '%{http_code}' --max-time 5 "$URL" || echo 000)
  ID=$(grep -o 'i-[0-9a-f]\{8,17\}' /tmp/page.html | head -1 || true)
  if [[ "$CODE" == "200" ]]; then OK=$((OK+1)); else KO=$((KO+1)); fi
  printf '%s  HTTP %s  %s\n' "$(date +%T)" "$CODE" "${ID:--}"
  sleep 2
done
echo "Requêtes réussies : $OK — échouées : $KO"
echo "Instances après (l'ASG remplace l'instance arrêtée) :"
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState,HealthStatus]' --output table
