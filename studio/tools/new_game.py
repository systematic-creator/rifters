#!/usr/bin/env python3
"""NOT IN USE FOR NOW: the studio is focused on one game (games/extract) plus map
contributions (see games/extract/places/maps/README.md). Kept for later.
Note: it scaffolds the older single-place layout (games/<id>/default.project.json).

Scaffold games/<id>/ as a Rojo project.

    python3 studio/tools/new_game.py <id> --name "Name" --author "You" [--force]

Creates default.project.json, src/{server,client,shared}, tests/, docs/design.md,
docs/DECISIONS.md, HANDOFF.md and README.md. Only touches games/<id>/.
"""
import argparse
import json
import re
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TEMPLATES = ROOT / "studio" / "templates"
ID_RE = re.compile(r"^[a-z][a-z0-9_]{1,40}$")


def pascal(game_id: str) -> str:
    return "".join(part.capitalize() for part in game_id.split("_"))


def render(text: str, values: dict) -> str:
    for key, value in values.items():
        text = text.replace(f"__{key}__", value)
    return text


def write(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8", newline="\n")


def project_file(name: str) -> dict:
    return {
        "name": name,
        "tree": {
            "$className": "DataModel",
            "ReplicatedStorage": {
                "$className": "ReplicatedStorage",
                "Shared": {"$path": "src/shared"},
            },
            "ServerScriptService": {
                "$className": "ServerScriptService",
                "Server": {"$path": "src/server"},
            },
            "StarterPlayer": {
                "$className": "StarterPlayer",
                "StarterPlayerScripts": {
                    "$className": "StarterPlayerScripts",
                    "Client": {"$path": "src/client"},
                },
            },
            "Workspace": {
                "$className": "Workspace",
                "Baseplate": {
                    "$className": "Part",
                    "$properties": {
                        "Anchored": True,
                        "Size": [512, 20, 512],
                        "Position": [0, -10, 0],
                        "Color": [0.388, 0.372, 0.384],
                    },
                },
                "SpawnLocation": {
                    "$className": "SpawnLocation",
                    "$properties": {
                        "Anchored": True,
                        "Size": [12, 1, 12],
                        "Position": [0, 0.5, 0],
                    },
                },
            },
        },
    }


SERVER_MAIN = """--!strict
-- Server entry point for {name}. Put game systems in modules next to this script.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

print(`[{{Config.GameName}}] server started (v{{Config.Version}})`)
"""

CLIENT_MAIN = """--!strict
-- Client entry point for {name}.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

print(`[{{Config.GameName}}] client started`)
"""

SHARED_CONFIG = """--!strict
-- Values shared by server and client. No secrets here: the client can read this.
return {{
	GameName = "{name}",
	Version = "0.1.0",
}}
"""

SMOKE_TEST = """--!strict
-- Smoke test, written to run headless via the Open Cloud Luau Execution API on a
-- TEST place (see studio/docs/testing.md). Returns a table that becomes the JSON result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
assert(type(Config.GameName) == "string" and Config.GameName ~= "", "Config.GameName must be set")
assert(type(Config.Version) == "string", "Config.Version must be set")

return { ok = true, game = Config.GameName, version = Config.Version }
"""

TESTS_README = """# Tests

- `smoke.luau` runs headless through the Open Cloud Luau Execution API against a test
  place (see `studio/docs/testing.md`). Add pure-logic modules under `src/shared/` and test
  them here. Keep game rules in plain modules so they can be tested without physics.
- CI today checks format, lint and `rojo build`. Cloud test runs are optional and need a
  separate TEST place and the Luau Execution scope on the API key.
"""

GAME_README = """# {name}

- **ID:** `{game_id}`
- **Author:** {author}
- **Status:** design (fill in `docs/design.md` before coding)
- **Owner of this branch:** {author}
- **Dev place variable:** `RBX_{var_id}_DEV_PLACE_ID`
- **Prod place variable:** `RBX_{var_id}_PROD_PLACE_ID`

## Layout

```
default.project.json   # Rojo project: maps src/ into the place
src/server/            # ServerScriptService.Server
src/client/            # StarterPlayer.StarterPlayerScripts.Client
src/shared/            # ReplicatedStorage.Shared
tests/                 # smoke tests (headless via Open Cloud Luau Execution)
docs/design.md         # living design doc (peer-review format)
docs/DECISIONS.md      # binding decisions
HANDOFF.md             # kept current before an agent stops
```

Build locally: `rojo build default.project.json -o ../../build/{game_id}.rbxl`
"""


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("game_id", help="lowercase id, letters/digits/underscore, e.g. orb_garden")
    ap.add_argument("--name", help="display name (default: from id)")
    ap.add_argument("--author", default="unknown", help="who owns the game branch")
    ap.add_argument("--force", action="store_true", help="overwrite files in an existing games/<id>/")
    args = ap.parse_args()

    if not ID_RE.match(args.game_id):
        print("error: id must match ^[a-z][a-z0-9_]{1,40}$", file=sys.stderr)
        return 2
    name = args.name or " ".join(p.capitalize() for p in args.game_id.split("_"))
    dest = ROOT / "games" / args.game_id
    if dest.exists() and not args.force:
        print(f"error: {dest.relative_to(ROOT)} exists (use --force)", file=sys.stderr)
        return 2

    var_id = args.game_id.upper()
    values = {
        "GAME_NAME": name,
        "GAME_ID": args.game_id,
        "AUTHOR": args.author,
        "DATE": date.today().isoformat(),
        "VAR_ID": var_id,
    }

    write(dest / "default.project.json", json.dumps(project_file(name), indent=2) + "\n")
    write(dest / "src/server/Main.server.luau", SERVER_MAIN.format(name=name))
    write(dest / "src/client/Main.client.luau", CLIENT_MAIN.format(name=name))
    write(dest / "src/shared/Config.luau", SHARED_CONFIG.format(name=name))
    write(dest / "tests/smoke.luau", SMOKE_TEST)
    write(dest / "tests/README.md", TESTS_README)
    write(dest / "README.md", GAME_README.format(name=name, game_id=args.game_id, author=args.author, var_id=var_id))
    write(dest / "docs/design.md", render((TEMPLATES / "design-doc.md").read_text(encoding="utf-8"), values))
    write(dest / "docs/DECISIONS.md", render((TEMPLATES / "DECISIONS.md").read_text(encoding="utf-8"), values))
    write(dest / "HANDOFF.md", render((TEMPLATES / "HANDOFF.md").read_text(encoding="utf-8"), values))

    print(f"Created games/{args.game_id}/")
    print("Next:")
    print(f"  1. Fill in games/{args.game_id}/docs/design.md and get the plan agreed.")
    print(f"  2. rojo build games/{args.game_id}/default.project.json -o build/{args.game_id}.rbxl")
    print(f"  3. To publish: set repo variable RBX_{var_id}_DEV_PLACE_ID (and the ROBLOX_API_KEY secret).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
