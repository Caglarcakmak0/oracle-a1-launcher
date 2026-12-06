#!/bin/bash
# Try to create one Always Free A1.Flex instance; retry capacity errors until DEADLINE seconds pass.
# Needs env: OCI_TENANCY OCI_SUBNET OCI_IMAGE OCI_AD_PREFIX SSH_PUBKEY; ~/.oci/config already written.
set -u
export SUPPRESS_LABEL_WARNING=True PYTHONWARNINGS=ignore
DEADLINE=$((SECONDS + ${RUN_SECONDS:-240}))
echo "$SSH_PUBKEY" > /tmp/key.pub

existing() {
  oci --no-retry compute instance list -c "$OCI_TENANCY" --display-name postiz \
    --query 'data[?"lifecycle-state"!=`TERMINATED` && "lifecycle-state"!=`TERMINATING`].id | [0]' --raw-output 2>/dev/null
}

while (( SECONDS < DEADLINE )); do
  for n in 1 2 3; do
    ex=$(existing)
    if [[ "$ex" == ocid1.instance* ]]; then echo "RESULT=exists" >> "$GITHUB_OUTPUT"; echo "Instance exists: $ex"; exit 0; fi
    AD="${OCI_AD_PREFIX}-${n}"
    out=$(oci --no-retry compute instance launch -c "$OCI_TENANCY" --availability-domain "$AD" \
      --shape VM.Standard.A1.Flex --shape-config '{"ocpus":1,"memoryInGBs":6}' \
      --image-id "$OCI_IMAGE" --subnet-id "$OCI_SUBNET" --assign-public-ip true \
      --boot-volume-size-in-gbs 50 --display-name postiz \
      --ssh-authorized-keys-file /tmp/key.pub --query 'data.id' --raw-output 2>&1)
    if [[ "$out" == ocid1.instance* ]]; then
      echo "RESULT=launched" >> "$GITHUB_OUTPUT"; echo "LAUNCHED in AD-$n"; exit 0
    fi
    msg=$(echo "$out" | grep -oE '"message": "[^"]*"' | head -1)
    echo "$(date -u +%H:%M:%S) AD-$n: ${msg:-$(echo "$out" | tail -1)}"
    if ! echo "$out" | grep -qiE 'capacity|TooManyRequests|InternalError|timed out|Timeout|ConnectionError|Max retries'; then
      echo "Unexpected error:"; echo "$out" | tail -20; exit 1
    fi
    sleep 10
  done
  sleep 20
done
echo "RESULT=none" >> "$GITHUB_OUTPUT"
