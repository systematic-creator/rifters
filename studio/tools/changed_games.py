#!/usr/bin/env python3
"""Decide which Roblox places a CI run should build/publish; print a GitHub Actions matrix.

    changed_games.py --base <sha> --head <sha>   # places touched by the diff
    changed_games.py --all                        # every place of every game
    changed_games.py --game <id>                  # every place of one game
    changed_games.py --game <key>                 # one place, e.g. extract__hub

Place projects (each is one Roblox place):
    games/<g>/places/hub/default.project.json         key <g>__hub        vars RBX_<G>_HUB_*
    games/<g>/places/maps/<m>/default.project.json    key <g>__map__<m>   vars RBX_<G>_MAP_<M>_*
    games/<g>/default.project.json (single-place)     key <g>             vars RBX_<G>_*
CI reads vars <var_prefix>_DEV_PLACE_ID and <var_prefix>_PROD_PLACE_ID.

Selection: packages/, studio/tools/, studio/ci/, .github/workflows/ and the root tool
configs select every place. Inside games/<g>/: a file under places/hub/ or
places/maps/<m>/ selects only that place; any other non-Markdown file (shared/, tests/...)
selects every place of that game. Markdown-only changes select nothing.
Writes `places=<json>` and `any=true|false` to $GITHUB_OUTPUT when set.
"""
import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SHARED_PREFIXES = ("packages/", "studio/tools/", "studio/ci/", ".github/workflows/")
SHARED_FILES = {"rokit.toml", "selene.toml", "stylua.toml"}
NULL_SHA = "0" * 40


def var_part(s: str) -> str:
    return "".join(c if c.isalnum() else "_" for c in s).upper()


def all_places() -> list[dict]:
    games = ROOT / "games"
    out: list[dict] = []
    if not games.is_dir():
        return out
    for g in sorted(p for p in games.iterdir() if p.is_dir()):
        gid = g.name
        if (g / "default.project.json").is_file():
            out.append(_entry(gid, "game", gid, f"games/{gid}", f"RBX_{var_part(gid)}"))
        if (g / "places/hub/default.project.json").is_file():
            out.append(_entry(gid, "hub", f"{gid}__hub", f"games/{gid}/places/hub", f"RBX_{var_part(gid)}_HUB"))
        maps = g / "places/maps"
        if maps.is_dir():
            for m in sorted(p for p in maps.iterdir() if (p / "default.project.json").is_file()):
                out.append(
                    _entry(
                        gid,
                        f"map:{m.name}",
                        f"{gid}__map__{m.name}",
                        f"games/{gid}/places/maps/{m.name}",
                        f"RBX_{var_part(gid)}_MAP_{var_part(m.name)}",
                    )
                )
    return out


def _entry(game: str, place: str, key: str, path: str, var_prefix: str) -> dict:
    return {
        "game": game,
        "place": place,
        "key": key,
        "project": f"{path}/default.project.json",
        "dir": path,
        "var_prefix": var_prefix,
    }


def changed_files(base: str, head: str) -> list[str] | None:
    if not base or base == NULL_SHA:
        return None
    for cmd in (["git", "diff", "--name-only", f"{base}...{head}"], ["git", "diff", "--name-only", base, head]):
        res = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
        if res.returncode == 0:
            return [line for line in res.stdout.splitlines() if line]
    return None


def select(args, places: list[dict]) -> list[dict]:
    if args.game:
        return [p for p in places if p["game"] == args.game or p["key"] == args.game]
    if args.all:
        return places
    files = changed_files(args.base, args.head)
    if files is None:
        return places
    if any(f in SHARED_FILES or f.startswith(SHARED_PREFIXES) for f in files):
        return places
    keys: set[str] = set()
    for f in files:
        if not f.startswith("games/") or f.endswith(".md"):
            continue
        parts = f.split("/")
        if len(parts) < 3:
            continue
        game_places = [p for p in places if p["game"] == parts[1]]
        owner = [p for p in game_places if f.startswith(p["dir"] + "/") and p["place"] != "game"]
        chosen = owner or game_places
        keys.update(p["key"] for p in chosen)
    return [p for p in places if p["key"] in keys]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--base", default="")
    ap.add_argument("--head", default="HEAD")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--game", default="", help="game id or place key")
    args = ap.parse_args()

    chosen = select(args, all_places())
    payload = json.dumps(chosen, separators=(",", ":"))
    print(payload)
    out = os.environ.get("GITHUB_OUTPUT")
    if out:
        with open(out, "a", encoding="utf-8") as fh:
            fh.write(f"places={payload}\nany={'true' if chosen else 'false'}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
