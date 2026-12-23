#!/usr/bin/env python3
"""Compare each Lune test suite with the current PR base."""

from __future__ import annotations

import argparse
from collections import Counter
from contextlib import contextmanager
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile

SUITE_GLOB = "games/*/tests/run.luau"
# Cases live in sibling specs/*.spec.luau files. They are attributed to the
# suite path so moving a case out of run.luau is not a removal.
SPEC_GLOB = "specs/*.spec.luau"
CASE = re.compile(r"^  (?:ok   |FAIL )(.+)$", re.MULTILINE)
SUMMARY = re.compile(r"^(\d+) passed, (\d+) failed$", re.MULTILINE)
# Literal test() calls may be indented inside a spec's returned function.
# Skip comments and quoted source; runtime names also cover escaped names
# and cases generated in loops.
LITERALS = re.compile(
    r'--\[(?P<comment>=*)\[.*?\](?P=comment)\]|--[^\n]*'
    r'|\[(?P<longstring>=*)\[.*?\](?P=longstring)\]'
    r'''|^[ \t]*test[ \t]*\(\s*["'](?P<name>[^"'\\\r\n]+)["']\s*,'''
    r'''|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|''' +
    r"\x60(?:\\.|[^\x60\\])*\x60",
    re.MULTILINE | re.DOTALL,
)
REMOVAL = re.compile(r"- \x60([^\x60]+)\x60 :: \x60([^\x60]+)\x60 :: (\S.*)")


def declared(text: str) -> Counter[str]:
    return Counter(m["name"] for m in LITERALS.finditer(text) if m["name"])


def declared_in_suite(suite: Path) -> Counter[str]:
    names = declared(suite.read_text(encoding="utf-8"))
    for spec in sorted(suite.parent.glob(SPEC_GLOB)):
        names.update(declared(spec.read_text(encoding="utf-8")))
    return names


def allowances(body: str) -> set[tuple[str, str]]:
    approved = set()
    inside = False
    for line in body.splitlines():
        if re.match(r"^#{1,6}\s", line):
            inside = bool(re.fullmatch(r"#{2,3} Test removals\s*", line))
        if inside:
            match = REMOVAL.fullmatch(line.strip())
            if match and match[3].strip():
                approved.add((match[1], match[2]))
    return approved


def report(
    before: Counter[tuple[str, str]],
    after: Counter[tuple[str, str]],
    base_total: int,
    head_total: int,
    allowed: set[tuple[str, str]],
) -> bool:
    print(f"Lune cases: base {base_total}; PR {head_total}")
    ok = head_total >= base_total
    if not ok:
        print(f"ERROR: test count dropped by {base_total - head_total}.")
    for (path, name), count in sorted((before - after).items()):
        noted = (path, name) in allowed
        print(f"{'Explained' if noted else 'ERROR: unexplained'} removal: {path} :: {name} (x{count})")
        ok = ok and noted
    return ok


def suites(root: Path, *, candidate: bool) -> tuple[Counter[tuple[str, str]], int, bool]:
    cases: Counter[tuple[str, str]] = Counter()
    total = 0
    green = True
    for suite in sorted(root.glob(SUITE_GLOB)):
        path = suite.relative_to(root).as_posix()
        result = subprocess.run(
            ["lune", "run", path], cwd=root, text=True, capture_output=True, check=False,
        )
        runs = Counter(CASE.findall(result.stdout))
        summaries = SUMMARY.findall(result.stdout)
        if candidate:
            print(f"== {path}")
            print(result.stdout, end="")
            print(result.stderr, end="", file=sys.stderr)
        if len(summaries) != 1:
            raise ValueError(f"{path}: expected one Lune summary ({'PR' if candidate else 'base'}).")
        passed, failed = map(int, summaries[0])
        if sum(runs.values()) != passed + failed:
            raise ValueError(f"{path}: Lune reported {passed + failed} tests but listed {sum(runs.values())}.")
        total += passed + failed
        if not candidate and (failed or result.returncode):
            print(f"Note: {path} on base had failures; comparing its reported case count.")
        green = green and not (failed or result.returncode)
        names = runs | declared_in_suite(suite)
        cases.update({(path, name): count for name, count in names.items()})
    return cases, total, green


@contextmanager
def base_tree(root: Path, revision: str):
    sha = subprocess.check_output(
        ["git", "rev-parse", "--verify", "--end-of-options", f"{revision}^{{commit}}"],
        cwd=root, text=True,
    ).strip()
    with tempfile.TemporaryDirectory(prefix="lune-test-base-") as tmp:
        path = Path(tmp) / "base"
        subprocess.run(
            ["git", "worktree", "add", "--quiet", "--detach", str(path), sha],
            cwd=root, check=True,
        )
        try:
            yield path
        finally:
            subprocess.run(
                ["git", "worktree", "remove", "--force", str(path)], cwd=root, check=True,
            )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", required=True, help="PR base SHA or an explicit local base")
    parser.add_argument("--event", type=Path, help="GitHub PR event JSON containing the PR description")
    args = parser.parse_args()
    try:
        root = Path(subprocess.check_output(
            ["git", "rev-parse", "--show-toplevel"], text=True,
        ).strip())
        body = ""
        if args.event:
            event = json.loads(args.event.read_text(encoding="utf-8"))
            body = event["pull_request"].get("body") or ""
        with base_tree(root, args.base) as baseline:
            before, base_total, _ = suites(baseline, candidate=False)
        after, head_total, green = suites(root, candidate=True)
        ok = report(before, after, base_total, head_total, allowances(body))
        return 0 if ok and green else 1
    except (OSError, TypeError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        print(f"Test guard could not compare the suites: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
