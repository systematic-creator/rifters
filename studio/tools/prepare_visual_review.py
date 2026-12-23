#!/usr/bin/env python3
"""Build unpublished Extract place copies and a screenshot checklist, not images."""

import argparse
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
PLACES = ROOT / "games/extract/places"
FACTIONS = ("horror", "fantasy", "scifi", "cartoon", "postapoc", "western", "cyberpunk")


def projects():
    hub = PLACES / "hub/default.project.json"
    maps = sorted((PLACES / "maps").glob("*/default.project.json"))
    if not hub.is_file() or not maps:
        raise ValueError("Expected the hub and raid place projects in games/extract/places.")
    return {"hub": hub, **{p.parent.name: p for p in maps}}


def revision():
    short = subprocess.check_output(
        ["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, text=True,
    ).strip()
    dirty = subprocess.check_output(
        ["git", "status", "--porcelain", "--untracked-files=no"], cwd=ROOT, text=True,
    ).strip()
    return short + ("-working-tree" if dirty else "")


def shot_names(place, rev):
    yield f"extract-{rev}-{place}-spawn-01.png"
    if place == "hub":
        for faction in FACTIONS:
            for stage in range(1, 6):
                yield f"extract-{rev}-hub-{faction}-stage-{stage:02}.png"
        yield f"extract-{rev}-hub-evolved-overview.png (only if this revision supports it)"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True, help="A new directory outside the repo")
    parser.add_argument("--place", help="Optional place key; builds all places by default")
    parser.add_argument("--revision", help="Exact built revision label if working from an exported source archive")
    args = parser.parse_args()
    try:
        rev = args.revision or revision()
        if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}", rev):
            raise ValueError("Revision must be a short filename-safe label.")
        plan = projects()
        if args.place:
            if args.place not in plan:
                raise ValueError(f"Unknown place {args.place}; choose from {', '.join(plan)}.")
            plan = {args.place: plan[args.place]}
        out = args.out.resolve()
        if out == ROOT or ROOT in out.parents:
            raise ValueError("Choose a screenshot build directory outside the repo.")
        if not shutil.which("rojo"):
            raise ValueError("Rojo is not on PATH.")
        out.mkdir(parents=True, exist_ok=False)
        names = [f"Extract visual review, revision: {rev}", "No screenshots were taken.", ""]
        for key, project in plan.items():
            copy = out / f"extract-{rev}-{key}.rbxlx"
            subprocess.run(["rojo", "build", str(project), "--output", str(copy)], cwd=ROOT, check=True)
            names.extend([copy.name, *shot_names(key, rev), ""])
        (out / "shot-list.txt").write_text("\n".join(names), encoding="utf-8")
        print(f"Unpublished Studio copies and shot-list.txt are ready in {out}.")
        return 0
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f"Visual review preparation failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
