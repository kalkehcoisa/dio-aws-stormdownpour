#!/bin/bash
set -e

STACK_NAME="dio-lab-cloudformation"
TEMPLATE_FILE="templates/primeira-stack.yaml"
AMBIENTE="${1:-dev}"

echo "Deploying stack: $STACK_NAME (ambiente: $AMBIENTE)"

aws cloudformation deploy \
  --stack-name "$STACK_NAME" \
  --template-file "$TEMPLATE_FILE" \
  --parameter-overrides NomeAmbiente="$AMBIENTE" \
  --capabilities CAPABILITY_NAMED_IAM \
  --no-fail-on-empty-changeset

echo "Outputs:"
aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" \
  --query "Stacks[0].Outputs" \
  --output table
