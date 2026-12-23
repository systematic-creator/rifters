#!/usr/bin/env bash
# Type-checks every Rojo place project with luau-lsp (Roblox definitions).
# Usage: studio/tools/typecheck.sh            (from the repo root; needs rojo + luau-lsp)
# Downloads the Roblox type definitions matching the pinned luau-lsp version once.
set -euo pipefail

LSP_VERSION="${LUAU_LSP_VERSION:-1.70.1}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE="${ROOT}/.cache/luau-lsp"
DEFS="${CACHE}/globalTypes-${LSP_VERSION}.d.luau"
mkdir -p "$CACHE"
if [ ! -s "$DEFS" ]; then
	curl -sSfL -o "$DEFS" \
		"https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/${LSP_VERSION}/scripts/globalTypes.d.luau"
fi

status=0
mapfile -t projects < <(cd "$ROOT" && find games -name default.project.json -not -path '*/node_modules/*' | sort)
for project in "${projects[@]}"; do
	dir="$ROOT/$(dirname "$project")"
	echo "== $project"
	# Source dirs referenced by the project ("$path" entries), relative to the project dir.
	mapfile -t paths < <(python3 - "$dir/default.project.json" <<'PY'
import json, os, sys
proj = sys.argv[1]
base = os.path.dirname(proj)
out = set()
def walk(node):
    if isinstance(node, dict):
        p = node.get("$path")
        if isinstance(p, str) and os.path.isdir(os.path.join(base, p)):
            out.add(os.path.normpath(p))
        for k, v in node.items():
            if not k.startswith("$"):
                walk(v)
walk(json.load(open(proj))["tree"])
print("\n".join(sorted(out)))
PY
)
	if [ "${#paths[@]}" -eq 0 ]; then
		echo "   (no source folders)"
		continue
	fi
	(
		cd "$dir"
		rojo sourcemap default.project.json --output "$CACHE/sourcemap.json" >/dev/null
		luau-lsp analyze --platform=roblox --definitions="$DEFS" \
			--sourcemap="$CACHE/sourcemap.json" "${paths[@]}"
	) || status=1
done
exit $status
