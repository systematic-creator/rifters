#!/usr/bin/env python3
"""PR gate for rbx-dev-studio (process round 1, D154 and D155).

Checks one pull request against studio/process/handbook.md section 6:
up to date with main, spec file names, allowed paths (the listing's Scope on the
internal board), the PR body template, a test for every fix, and no secrets in
added lines. It also decides whether an out/ PR may carry the automerge-ok label.

The heavy checks (stylua, selene, typecheck, Lune tests, tools, rojo) run in the
workflow's checks job; this script only reports whether non-Markdown files changed.

CI:    pr_gate.py --event "$GITHUB_EVENT_PATH" --base origin/main --head HEAD
Local: pr_gate.py [--body-file body.md] [--title "..."]
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path

BT = chr(96)
SPEC_DIR = "games/extract/tests/specs/"
SPEC_NEW = re.compile(r"^(?:ot-(\d{3,4})|lead|fix)-[a-z0-9][a-z0-9-]*\.spec\.luau$")
SPEC_NUM = re.compile(r"^(\d+)-")
SHARED_TEST_FILES = ("games/extract/tests/run.luau", "games/extract/tests/harness.luau")
OUT_BRANCH = re.compile(r"^out/OT-(\d{3,4})-[A-Za-z0-9._-]+$", re.IGNORECASE)
LEAD_BRANCH = re.compile(r"^(?:lead|fix)/[A-Za-z0-9._/-]+$")
PROTECTED_LIST = os.environ.get("PR_GATE_PROTECTED", "studio/process/automerge-protected.txt")
BACKTICKED = re.compile(BT + r"([^" + BT + r"\s]+)" + BT)

SECRET_PATTERNS = [
    ("GitHub token", re.compile(r"\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{30,}\b|\bgithub_pat_[A-Za-z0-9_]{40,}\b")),
    ("Roblox cookie", re.compile(r"_\|WARNING:-DO-NOT-SHARE-THIS|\.ROBLOSECURITY\s*=\s*\S{20,}", re.IGNORECASE)),
    ("private key", re.compile(r"-----BEGIN (?:[A-Z]+ )?PRIVATE KEY-----")),
    ("AWS key", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),
    ("Slack token", re.compile(r"\bxox[abprs]-[A-Za-z0-9-]{10,}\b")),
    ("OpenAI or Anthropic key", re.compile(r"\bsk-(?:ant-|proj-)?[A-Za-z0-9_-]{32,}\b")),
    ("Google API key", re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b")),
    ("API key assignment", re.compile(
        r"(?i)\b(?:api[_-]?key|secret|token|password|passwd)\b[\"']?\s*[:=]\s*[\"'][A-Za-z0-9/+_=-]{24,}[\"']")),
]
EMAIL = re.compile(r"\b[A-Za-z0-9._%+-]+@([A-Za-z0-9.-]+\.[A-Za-z]{2,})\b")
EMAIL_OK = ("example.com", "example.org", "noreply.github.com")


@dataclass
class Result:
    errors: list = field(default_factory=list)
    notes: list = field(default_factory=list)
    code_changed: bool = False
    automerge: bool = False

    def fail(self, msg):
        self.errors.append(msg)


def git(*args):
    return subprocess.run(["git", *args], check=True, text=True, capture_output=True).stdout


# ---------- pure rules (unit-tested in test_pr_gate.py) ----------

def branch_kind(branch):
    """Return ("out", "NNN"), ("lead", None) or ("other", None)."""
    m = OUT_BRANCH.match(branch)
    if m:
        return "out", m.group(1)
    if LEAD_BRANCH.match(branch):
        return "lead", None
    return "other", None


def same_task(a, b):
    return (a or "").lstrip("0") == (b or "").lstrip("0")


def check_spec_names(added, all_specs, kind, task):
    errors = []
    for path in added:
        name = path.rsplit("/", 1)[-1]
        m = SPEC_NEW.match(name)
        if not m:
            errors.append(f"spec file {name}: new spec files are ot-NNN-<slug>.spec.luau, lead-<slug>.spec.luau "
                          "or fix-<slug>.spec.luau (lower case, no number prefix)")
            continue
        if kind == "out" and not same_task(m.group(1), task):
            errors.append(f"spec file {name}: on this branch new spec files must start with ot-{task}-")
    seen, nums = {}, {}
    for path in all_specs:
        name = path.rsplit("/", 1)[-1]
        low = name.lower()
        if low in seen:
            errors.append(f"spec files {seen[low]} and {name} share a name")
        seen[low] = name
        m = SPEC_NUM.match(name)
        if m:
            if m.group(1) in nums:
                errors.append(f"spec files {nums[m.group(1)]} and {name} share the number prefix {m.group(1)}")
            nums[m.group(1)] = name
    return errors


def scope_globs(listing):
    """Allowed paths: backticked paths in the bullets of the listing's Scope (or Allowed paths) section."""
    globs, inside = [], False
    for line in listing.splitlines():
        if re.match(r"^#{2,4}\s", line):
            inside = bool(re.match(r"^#{2,4}\s+(Scope|Allowed paths)\b", line, re.IGNORECASE))
            continue
        if inside and re.match(r"^\s*[-*]\s", line):
            for g in BACKTICKED.findall(line):
                if "/" in g:
                    globs.append(g.strip())
    return globs


def path_allowed(path, globs):
    for g in globs:
        if g.endswith("/"):
            g += "**"
        if path == g or fnmatch.fnmatchcase(path, g):
            return True
        if "**/" in g and fnmatch.fnmatchcase(path, g.replace("**/", "")):
            return True
    return False


BIBLE_GRACE = 5  # all PRs may cite a Bible revision up to 5 behind main (D397)


def check_body(body, kind, task, bible_rev, notes=None):
    errors = []
    text = re.sub(r"<!--.*?-->", "", body or "", flags=re.DOTALL)
    m = re.search(r"(?im)^[\s*_]*Task[*_]*:[*_]*\s*(OT-(\d{3,4})|lead)\b", text)
    if not m:
        errors.append("PR body: add a line 'Task: OT-NNN' (or 'Task: lead' for lead PRs)")
    elif kind == "out" and not same_task(m.group(2), task):
        errors.append(f"PR body: the Task line must name OT-{task} (the branch's task)")
    rev = re.search(r"(?i)-\s*\[[xX]\]\s*\**Read GAME_BIBLE\s*\(rev\s*(\d+)\)", text)
    if not rev:
        errors.append("PR body: tick '- [x] Read GAME_BIBLE (rev N)' with the revision you read")
    else:
        cited = int(rev.group(1))
        oldest = max(1, bible_rev - BIBLE_GRACE) if bible_rev >= 1 else bible_rev
        if oldest <= cited < bible_rev:
            if notes is not None:
                notes.append(f"PR body: you read Bible rev {cited}, and main is now at rev {bible_rev}; accepted "
                             f"(up to {BIBLE_GRACE} revisions of grace), but read the latest revision before your next claim")
        elif cited != bible_rev:
            reason = ("the cited revision is ahead of main" if cited > bible_rev
                      else f"the cited revision is too old (at most {BIBLE_GRACE} revisions behind is allowed)")
            errors.append(f"PR body: you read Bible rev {cited}, but main is at rev {bible_rev}; {reason}; "
                          f"read the current Bible and cite a revision from {oldest} to {bible_rev} inclusive")
    fit = re.search(r"(?ims)^#{2,3}\s*How this fits the game\s*$(.*?)(?=^#{1,3}\s|\Z)", text)
    if not fit or len(fit.group(1).strip()) < 20:
        errors.append("PR body: fill in '## How this fits the game' (2 to 4 lines)")
    return errors


def needs_fix_test(branch, title, listing):
    if branch.startswith("fix/") or re.match(r"(?i)^\s*fix\b", title or ""):
        return True
    return bool(listing and re.search(r"(?im)^\|\s*\**Type\**\s*\|\s*bug\b", listing))


def scan_added_lines(diff):
    errors, current = [], "?"
    for line in diff.splitlines():
        if line.startswith("+++ "):
            current = line[6:] if line.startswith("+++ b/") else line[4:]
            continue
        if not line.startswith("+"):
            continue
        added = line[1:]
        for label, pat in SECRET_PATTERNS:
            if pat.search(added):
                errors.append(f"possible secret ({label}) added in {current}; remove it (never commit secrets)")
        for m in EMAIL.finditer(added):
            if not m.group(1).lower().endswith(EMAIL_OK):
                errors.append(f"email address added in {current}; no personal emails in the repo")
    return errors


def protected_hit(paths, patterns):
    return [p for p in paths if any(fnmatch.fnmatchcase(p, g) for g in patterns)]


def read_patterns(path):
    p = Path(path)
    if not p.exists():
        return []
    return [ln.strip() for ln in p.read_text().splitlines() if ln.strip() and not ln.lstrip().startswith("#")]


# ---------- git and event plumbing ----------

def bible_revision(ref):
    try:
        text = git("show", f"{ref}:docs/GAME_BIBLE.md")
    except subprocess.CalledProcessError:
        return 0
    m = re.search(r"Revision (\d+)", text)
    return int(m.group(1)) if m else 0


def listing_text(task, ref):
    for name in (f"listings/OT-{task}.md", f"listings/OT-{int(task):03d}.md"):
        try:
            return git("show", f"{ref}:{name}")
        except subprocess.CalledProcessError:
            continue
    return None


def run(base, head, branch, title, body, board_ref):
    res = Result()
    kind, task = branch_kind(branch)
    if kind == "other":
        res.fail(f"branch '{branch}': builders use out/OT-NNN-<slug>; the lead uses lead/<slug> or fix/<slug>")

    base_sha = git("rev-parse", base).strip()
    if subprocess.run(["git", "merge-base", "--is-ancestor", base_sha, head]).returncode != 0:
        res.fail("branch is not up to date with main: merge the latest main into it (no rebase, no force-push) and push again")

    changed, added_specs, spec_touched = [], [], False
    for row in git("diff", "--name-status", "-M", f"{base_sha}...{head}").splitlines():
        parts = row.split("\t")
        code, paths = parts[0], parts[1:]
        new = paths[-1]
        changed.append(new)
        if code.startswith("R"):
            changed.append(paths[0])
        if new.startswith(SPEC_DIR) and new.endswith(".spec.luau"):
            spec_touched = True
            if code[0] in "AR":
                added_specs.append(new)
        if new in SHARED_TEST_FILES and kind != "lead":
            res.fail(f"{new} is shared: only the lead changes it; add a new spec file instead")
    res.code_changed = any(not p.endswith(".md") for p in changed)

    all_specs = [p for p in git("ls-tree", "-r", "--name-only", head, SPEC_DIR).splitlines() if p.endswith(".spec.luau")]
    for e in check_spec_names(added_specs, all_specs, kind, task):
        res.fail(e)

    listing = None
    if kind == "out" and task:
        listing = listing_text(task, board_ref)
        if listing is None:
            res.fail(f"listing OT-{task} not found on the board ({board_ref})")
        else:
            globs = scope_globs(listing)
            if not globs:
                res.fail(f"listing OT-{task} has no Scope file list; ask the lead to add one")
            else:
                for p in changed:
                    if not path_allowed(p, globs):
                        res.fail(f"{p} is outside the Scope of OT-{task}")

    if body is not None:
        for e in check_body(body, kind, task, bible_revision(base_sha), res.notes):
            res.fail(e)
    else:
        res.notes.append("PR body not checked (local run without --body-file)")

    if needs_fix_test(branch, title, listing) and not spec_touched:
        res.fail("this is a fix: add or change a spec file with a test that fails without the fix")

    for e in scan_added_lines(git("diff", "-U0", "--no-color", f"{base_sha}...{head}")):
        res.fail(e)

    if kind == "out" and not res.errors:
        hits = protected_hit(changed, read_patterns(PROTECTED_LIST))
        says_no = bool(listing and re.search(r"(?im)^\|\s*\**Auto-merge\**\s*\|\s*no\b", listing))
        res.automerge = not hits and not says_no
        if hits:
            res.notes.append("not auto-merge eligible (protected files): " + ", ".join(hits[:10]))
        if says_no:
            res.notes.append("not auto-merge eligible: the listing says Auto-merge: no")
    return res


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--event", type=Path)
    ap.add_argument("--base", default="origin/main")
    ap.add_argument("--head", default="HEAD")
    ap.add_argument("--board", default="origin/ops-board")
    ap.add_argument("--body-file", type=Path)
    ap.add_argument("--title", default="")
    ap.add_argument("--branch")
    ap.add_argument("--local", action="store_true", help="pre_pr.sh run: skip PR-only rules")
    args = ap.parse_args()

    body, title, branch = None, args.title, args.branch
    if args.event:
        pr = json.loads(args.event.read_text(encoding="utf-8"))["pull_request"]
        body = pr.get("body") or ""
        title = pr.get("title") or ""
        branch = branch or pr["head"]["ref"]
    if args.body_file:
        body = args.body_file.read_text(encoding="utf-8")
    if not branch:
        branch = git("rev-parse", "--abbrev-ref", "HEAD").strip()

    res = run(args.base, args.head, branch, title, body, args.board)
    for n in res.notes:
        print(f"note: {n}")
    for e in res.errors:
        print(f"FAIL: {e}")
    flags = f"code_changed={'true' if res.code_changed else 'false'}\nautomerge={'true' if res.automerge else 'false'}\n"
    print(flags, end="")
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as f:
            f.write(flags)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write("## PR gate rules\n\n")
            f.write("\n".join(f"- FAIL: {e}" for e in res.errors) or "- All rules pass.")
            f.write("\n\n" + "\n".join(f"- {n}" for n in res.notes) + "\n")
    print("PR gate rules: " + ("FAIL" if res.errors else "PASS"))
    return 1 if res.errors else 0


if __name__ == "__main__":
    sys.exit(main())
