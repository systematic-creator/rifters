#!/usr/bin/env python3
"""Decide whether studio/tools/pre_pr.sh and .github/workflows/pr-gate.yml should run the slow economy simulation.

    python3 studio/tools/economy_sim_needed.py [--base origin/main]

Exit 0: run the sim.  Exit 10: skip it (no economy-related file changed).
Any other exit, or any error, means the caller runs the sim (fail safe).

ECONOMY_SIM=1 forces a run.

Changed files are everything that differs between the merge-base of <--base> and HEAD
and the working tree (committed, staged and unstaged), plus untracked files.

Economy-related means:
  * games/extract/tools/economy_sim.luau and every Luau module it loads, followed
    through their requires (shared modules, faction and mob data, map Build/Manifest);
  * every .luau module under games/extract/ whose path names economy, config, faction,
    item, loot, stash, shop, salvage, reward, credit or quest (art, tests and docs excluded);
  * every map source under games/extract/places/maps/*/src/map/ (loot spots come from map builds).
Client UI modules are not matched by name, so a UI-only change can skip the sim.
"""

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

RUN, SKIP = 0, 10
SIM = "games/extract/tools/economy_sim.luau"
SHARED = "games/extract/shared/src/shared/"
SERVER = "games/extract/shared/src/server/"
MAPS = "games/extract/places/maps/"
NAME_WORDS = re.compile(r"econom|config|faction|item|loot|stash|shop|salvage|reward|credit|quest", re.I)

# Modules the sim loads by path (see Sim.load in economy_sim.luau). Kept as a floor in case
# the source scan below misses one; the scan adds anything new the sim starts loading.
SIM_LOADS = [
    SIM,
    SERVER + "RewardTaper.luau",
] + [SHARED + n + ".luau" for n in (
    "Config ItemDb LootTables ContainerRules Weighted Inventory Stash Shop MapList Faction Weapons "
    "WeaponAffix MobRules MobCredit Salvage EnemyLevel LevelBands ContainerTypes LootLayers GenreMatrix"
).split()] + [SHARED + "Quests/init.luau"]
SIM_DIRS = [SHARED + "Factions/", SHARED + "Mobs/"]


def git(*args: str) -> str:
    return subprocess.run(["git", *args], check=True, text=True, capture_output=True).stdout


def changed_files(base: str) -> list[str]:
    mb = git("merge-base", base, "HEAD").strip()
    if not mb:
        raise RuntimeError("no merge-base")
    names = set(git("diff", "--name-only", "--no-renames", "-z", mb).split("\0"))
    names |= set(git("ls-files", "--others", "--exclude-standard", "-z").split("\0"))
    names.discard("")
    return sorted(names)


def _resolve(from_file: str, expr: str, files: set[str]) -> list[str]:
    """Best-effort resolution of a require() expression to repo files."""
    out = []
    # offlineModule("Factions/western") style, relative to the shared folder
    for m in re.finditer(r'offlineModule\(\s*"([^"]+)"', expr):
        out.append(SHARED + m.group(1) + ".luau")
    names = re.findall(r'WaitForChild\(\s*"(\w+)"|FindFirstChild\(\s*"(\w+)"|\.(\w+)', expr)
    chain = [a or b or c for a, b, c in names]
    chain = [c for c in chain if c not in ("Parent", "script", "game", "Shared", "shared")]
    if not chain:
        return out
    name = chain[-1]
    here = Path(from_file).parent
    candidates = [here / (name + ".luau"), here / name / "init.luau"]
    if "Parent" in expr:
        ups = expr.count("Parent")
        p = here
        for _ in range(ups - 1):
            p = p.parent
        # walk the remaining chain names from p
        q = p
        for c in chain[:-1]:
            q = q / c
        candidates += [q / (name + ".luau"), q / name / "init.luau"]
    for c in candidates:
        s = os.path.normpath(str(c))
        if s in files:
            out.append(s)
    # service-style lookups: Shared:WaitForChild("X") -> shared folder, server:WaitForChild -> server folder
    if "Shared" in expr:
        out.append(SHARED + name + ".luau")
    if re.search(r"\bserver\b", expr):
        out.append(SERVER + name + ".luau")
    return out


def economy_files(root: Path) -> set[str]:
    files = set(git("ls-files", "-z").split("\0")) | set(
        git("ls-files", "--others", "--exclude-standard", "-z").split("\0"))
    files.discard("")
    luau = {f for f in files if f.endswith(".luau")}

    deps: set[str] = set()
    todo = [f for f in SIM_LOADS]
    for d in SIM_DIRS:
        todo += [f for f in luau if f.startswith(d)]
    # paths the sim builds itself, e.g. SHARED .. "Config.luau" or GAME .. "/shared/src/server/RewardTaper.luau"
    sim_src = (root / SIM).read_text(encoding="utf-8")
    for m in re.finditer(r'SHARED \.\. "([^"]+\.luau)"', sim_src):
        todo.append(SHARED + m.group(1))
    for m in re.finditer(r'GAME \.\. "(/[^"]+\.luau)"', sim_src):
        todo.append("games/extract" + m.group(1))
    # map sources: the sim loads each map's Manifest and Build, and Build inlines its region builders
    todo += [f for f in luau if f.startswith(MAPS) and "/src/map/" in f]

    while todo:
        f = todo.pop()
        if f in deps or f not in luau:
            continue
        deps.add(f)
        src = (root / f).read_text(encoding="utf-8", errors="replace")
        src = re.sub(r"--[^\n]*", "", src)
        for m in re.finditer(r"require\(([^\n]*)", src):
            # RewardTaper.forPlayer loads ProfileStore lazily; the sim never calls forPlayer
            # (see the comment in Sim.load), so that edge is not a sim dependency.
            if f == SERVER + "RewardTaper.luau" and "ProfileStore" in m.group(1):
                continue
            todo += _resolve(f, m.group(1), luau)

    for f in luau:
        if (f.startswith("games/extract/") and f.endswith(".luau") and "/art/" not in f
                and "/tests/" not in f and "/client/" not in f and NAME_WORDS.search(f)):
            deps.add(f)
    deps |= {f for f in luau if f.startswith(MAPS) and "/src/map/" in f}
    # The check scripts are deliberately not economy files: this PR changes only them.
    return deps


def decide(base: str, root: Path, env: dict) -> tuple[int, str]:
    if env.get("ECONOMY_SIM") == "1":
        return RUN, "economy sim: forced by ECONOMY_SIM=1"
    try:
        changed = changed_files(base)
        econ = economy_files(root)
    except Exception as e:  # fail safe: run the sim
        return RUN, f"economy sim: could not compute the diff against {base} ({e}); running it"
    hits = [f for f in changed if f in econ]
    if hits:
        return RUN, "economy sim: economy-related files changed: " + ", ".join(hits[:8])
    return SKIP, "[SKIP] economy sim (no economy files changed)"


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--base", default="origin/main")
    ap.add_argument("--list", action="store_true", help="print the economy-related files and exit")
    args = ap.parse_args()
    root = Path(git("rev-parse", "--show-toplevel").strip())
    if args.list:
        print("\n".join(sorted(economy_files(root))))
        return 0
    code, msg = decide(args.base, root, dict(os.environ))
    print(msg)
    return code


if __name__ == "__main__":
    sys.exit(main())
