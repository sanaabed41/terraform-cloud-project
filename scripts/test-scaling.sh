#!/usr/bin/env bash
# Test "Auto Scaling" : passe temporairement la capacité à N puis revient à la valeur initiale.
# Usage : ./scripts/test-scaling.sh <dev|test|prod> [capacité] [retour]
set -euo pipefail
ENV="${1:-dev}"; TARGET="${2:-3}"; BACK="${3:-2}"
cd "$(dirname "$0")/../environments/$ENV"
ASG=$(terraform output -raw asg_name)
show() { aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState]' --output table; }
echo ">>> desired-capacity = $TARGET"; aws autoscaling set-desired-capacity --auto-scaling-group-name "$ASG" --desired-capacity "$TARGET"
for _ in $(seq 1 12); do sleep 15; N=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'length(AutoScalingGroups[0].Instances[?LifecycleState==`InService`])' --output text); echo "InService : $N"; [[ "$N" -ge "$TARGET" ]] && break; done
show
read -rp "Revenir à $BACK instances ? [O/n] " a; [[ "${a:-O}" =~ ^[nN] ]] && exit 0
aws autoscaling set-desired-capacity --auto-scaling-group-name "$ASG" --desired-capacity "$BACK"
echo "Capacité ramenée à $BACK."
