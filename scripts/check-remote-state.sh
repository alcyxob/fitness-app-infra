#!/usr/bin/env bash
# Stops with exit code 1 unless Terraform would use the real, saved state.
# Usage: check-remote-state.sh backend   before init: is a remote backend configured?
#        check-remote-state.sh contents  after init: does the state know the live resources?
set -euo pipefail
cd "$(dirname "$0")/../environments/dev"

fail() {
  echo "::error::$1 See state-rebuild/README.md."
  exit 1
}

case "${1:-}" in
  backend)
    grep -Eqs '^[[:space:]]*backend[[:space:]]+"s3"' ./*.tf ||
      fail "No remote Terraform state is configured. An apply would try to create the live environment again."
    ;;
  contents)
    resources=$(terraform state list) || fail "The Terraform state cannot be read."
    for address in aws_lambda_function.api aws_s3_bucket.video_uploads_bucket aws_kms_key.s3_encryption; do
      grep -Fxq "$address" <<<"$resources" ||
        fail "The Terraform state does not contain $address. An apply would try to create it again."
    done
    ;;
  *)
    fail "Unknown check '${1:-}'."
    ;;
esac
echo "Remote state check '$1' passed."
