#!/usr/bin/env bash
# Publish a built place file to Roblox with the Open Cloud Assets API.
#
#   ROBLOX_API_KEY=... PLACE_ID=... studio/tools/publish.sh build/<game>.rbxl [label]
#
# Skips cleanly (exit 0, a notice) when ROBLOX_API_KEY or PLACE_ID is empty.
# Exits non-zero if Roblox rejects the upload or the operation fails.
# The key is only sent in the x-api-key header and is never printed.
set -euo pipefail

file="${1:?usage: publish.sh <place.rbxl> [label]}"
label="${2:-place}"

if [ -z "${ROBLOX_API_KEY:-}" ]; then
  echo "::notice::Skipping publish of ${label}: secret ROBLOX_API_KEY is not set."
  exit 0
fi
if [ -z "${PLACE_ID:-}" ]; then
  echo "::notice::Skipping publish of ${label}: place id variable is not set."
  exit 0
fi
if [ ! -f "$file" ]; then
  echo "::error::Place file not found: $file" >&2
  exit 1
fi
case "$PLACE_ID" in (*[!0-9]*|'') echo "::error::PLACE_ID must be numeric" >&2; exit 1;; esac

base="https://apis.roblox.com/assets/v1"
echo "Uploading $file to place $PLACE_ID ($label)..."
resp="$(curl -sS --fail-with-body --request PATCH "$base/assets/$PLACE_ID" \
  --header "x-api-key: ${ROBLOX_API_KEY}" \
  --form "request={\"assetId\": $PLACE_ID, \"assetType\": \"Place\", \"published\": true}" \
  --form "fileContent=@${file};type=application/octet-stream")" || {
  echo "::error::Roblox rejected the upload: $resp" >&2
  exit 1
}

op="$(printf '%s' "$resp" | python3 -c 'import json,sys; print(json.load(sys.stdin)["path"])')"
echo "Operation: $op"

for i in $(seq 1 30); do
  sleep 4
  status="$(curl -sS --fail-with-body "$base/$op" --header "x-api-key: ${ROBLOX_API_KEY}")" || {
    echo "::error::Polling failed: $status" >&2
    exit 1
  }
  done_flag="$(printf '%s' "$status" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("done", False))')"
  if [ "$done_flag" = "True" ]; then
    printf '%s' "$status" | python3 -c '
import json, sys
d = json.load(sys.stdin)
if "error" in d:
    print("::error::Publish failed: " + json.dumps(d["error"]))
    sys.exit(1)
r = d.get("response", {})
print("Published %s revision %s (isPublished=%s)" % (r.get("path"), r.get("revisionId"), r.get("isPublished")))
'
    exit $?
  fi
done
echo "::error::Timed out waiting for operation $op" >&2
exit 1
