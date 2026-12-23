#!/usr/bin/env bash
# Build every Extract place with Rojo and publish it to the Extract (Dev) universe
# with the Open Cloud Place Publishing API.
#
#   ROBLOX_API_KEY=... studio/tools/publish_dev.sh
#
# Optional env overrides (defaults are the current Extract (Dev) ids):
#   RBX_EXTRACT_UNIVERSE_ID_DEV
#   RBX_EXTRACT_HUB_DEV_PLACE_ID
#   RBX_EXTRACT_MAP_SLASHER_TOWN_DEV_PLACE_ID
#   RBX_EXTRACT_MAP_FOREST_CABIN_DEV_PLACE_ID
#   RBX_EXTRACT_MAP_DUST_CREEK_DEV_PLACE_ID
#
# The key is only sent in the x-api-key header and is never printed.
# Exits non-zero if the key is missing or Roblox rejects an upload.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

if [ -z "${ROBLOX_API_KEY:-}" ]; then
	echo "error: ROBLOX_API_KEY is not set" >&2
	exit 1
fi

UNIVERSE_ID="${RBX_EXTRACT_UNIVERSE_ID_DEV:-10781154263}"
HUB_ID="${RBX_EXTRACT_HUB_DEV_PLACE_ID:-86461897014183}"
SLASHER_ID="${RBX_EXTRACT_MAP_SLASHER_TOWN_DEV_PLACE_ID:-101203462784230}"
CABIN_ID="${RBX_EXTRACT_MAP_FOREST_CABIN_DEV_PLACE_ID:-108261530688573}"
DUST_ID="${RBX_EXTRACT_MAP_DUST_CREEK_DEV_PLACE_ID:-119437572634299}"

for id in "$UNIVERSE_ID" "$HUB_ID" "$SLASHER_ID" "$CABIN_ID" "$DUST_ID"; do
	case "$id" in (*[!0-9]*|'') echo "error: place/universe id must be numeric: $id" >&2; exit 1;; esac
done

mkdir -p build
resp="$(mktemp)"
trap 'rm -f "$resp"' EXIT

publish() {
	local project="$1" out="$2" place_id="$3" label="$4"
	echo "Building $label..."
	rojo build "$project" -o "$out"
	local url="https://apis.roblox.com/universes/v1/${UNIVERSE_ID}/places/${place_id}/versions?versionType=Published"
	echo "Publishing $label to place $place_id (universe $UNIVERSE_ID)..."
	local http
	http="$(curl -sS -o "$resp" -w "%{http_code}" --request POST "$url" \
		--header "x-api-key: ${ROBLOX_API_KEY}" \
		--header "Content-Type: application/octet-stream" \
		--data-binary @"$out")"
	if [ "$http" -lt 200 ] || [ "$http" -ge 300 ]; then
		echo "error: publish of $label failed (HTTP $http)" >&2
		cat "$resp" >&2
		echo >&2
		exit 1
	fi
	echo "Published $label (HTTP $http): $(cat "$resp")"
}

publish games/extract/places/hub/default.project.json \
	build/extract__hub.rbxl "$HUB_ID" "extract__hub (dev)"
publish games/extract/places/maps/slasher_town/default.project.json \
	build/extract__map__slasher_town.rbxl "$SLASHER_ID" "extract__map__slasher_town (dev)"
publish games/extract/places/maps/forest_cabin/default.project.json \
	build/extract__map__forest_cabin.rbxl "$CABIN_ID" "extract__map__forest_cabin (dev)"
publish games/extract/places/maps/dust_creek/default.project.json \
	build/extract__map__dust_creek.rbxl "$DUST_ID" "extract__map__dust_creek (dev)"

echo "All Extract (Dev) places published."
