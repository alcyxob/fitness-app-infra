#!/usr/bin/env bash
# Prints a saved plan as actions and addresses only, never values: workflow logs are public.
# Stops with exit code 1 if the plan deletes or replaces a resource, or removes a
# variable from a Lambda (for example one set by hand).
# Usage: check-plan.sh <plan file>, or the output of "terraform show -json" on stdin.
set -euo pipefail

if [ $# -gt 0 ]; then
  json=$(terraform show -json "$1")
else
  json=$(cat)
fi

jq -e '.format_version and (.resource_changes | type == "array")' <<<"$json" >/dev/null 2>&1 || {
  echo "::error::This is not a readable Terraform plan."
  exit 1
}

echo "Planned changes (values are hidden on purpose):"
jq -r '.resource_changes[]
  | (.change.actions - ["no-op", "read"]) as $actions
  | select($actions != [] or .change.importing)
  | "  \(($actions + (if .change.importing then ["import"] else [] end)) | join("+"))  \(.address)"' <<<"$json"

failed=0
deletions=$(jq -r '[.resource_changes[] | select(.change.actions | index("delete")) | .address] | join(", ")' <<<"$json")
if [ -n "$deletions" ]; then
  echo "::error::The plan deletes or replaces: $deletions"
  failed=1
fi

# Names that exist now, are not in the plan and are not "known after apply".
removed=$(jq -r '
  def variables: (.environment // [])[0].variables? // {};
  [.resource_changes[]
    | select(.type == "aws_lambda_function" and .change.before != null and .change.after != null)
    | .address as $address
    | (.change.before | variables | keys) as $before
    | (.change.after | variables | keys) as $after
    | (.change.after_unknown | if . == true or .environment? == true then true else variables end) as $unknown
    | if ($unknown | type) == "object" then $before - $after - ($unknown | keys)
      elif $before == [] then []
      else ["(names not known before the apply)"] end
    | .[] | "\($address): \(.)"] | join(", ")' <<<"$json")
if [ -n "$removed" ]; then
  echo "::error::The plan removes Lambda variables: $removed. Add them to Terraform first."
  failed=1
fi

[ "$failed" -eq 0 ] || exit 1
echo "Plan check passed."
