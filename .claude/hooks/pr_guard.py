#!/usr/bin/env python3
"""Claude Code hooks that stop PR merges that cannot land or would break CI for everyone.

  pretool   (PreToolUse)
    - merge or auto-merge of a PR that conflicts with main: refused, with the files. GitHub can never
      land it, and arming auto-merge on it only burns a test run.
    - merge or auto-merge of a PR that changes a workflow under .github/workflows with no successful
      run of that workflow on the PR's head commit: refused. A workflow is only proven by running
      it: pr_cap.yml (#2186) passed review and CI, then failed live on every PR open because its gh
      commands needed a token scope MERGE_TOKEN lacks. Run it from the branch (workflow_dispatch,
      `gh workflow run <file> --ref <branch>`) and link the green run. A workflow with no trigger
      that can run from a branch: label the PR workflow-untestable and say why in its body.
  start     (SessionStart)
    - a cloud session (CLAUDE_CODE_REMOTE=true) gets Godot and gdlint, so it can run the suites
      before pushing instead of using CI as its test runner, and the repo's pre-push hook.

Removed 12 Dec 2026 (director, setup audit: drop hooks that nag or block normal work): the refusal of
a clean merge of main, the refusal of a second push within 20 minutes, and the Stop check for a push
with no CI watcher.

Every check fails open: if git or the network errors, the tool call goes ahead.
"""
import json
import os
import re
import shutil
import subprocess
import sys

GIT_TIMEOUT = 120

GH_MERGE_RE = re.compile(r"\bgh\s+pr\s+merge\s+#?(\d+)")
REPO = "aussierulesdynasties/Afl-auto-battler"


def gh(*args, timeout=30):
    """Run gh. Found by full path, so a gh.cmd/.bat on a Windows PATH works too (CreateProcess finds
    only .exe); a batch file gets every argument quoted, because cmd.exe splits an unquoted & and the
    api paths carry ?a=1&b=2."""
    exe = shutil.which("gh") or "gh"
    cmd = [exe, *args]
    if exe.lower().endswith((".cmd", ".bat")):
        cmd = " ".join('"' + a.replace('"', '""') + '"' for a in cmd)
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def git(cwd, *args, timeout=GIT_TIMEOUT):
    return subprocess.run(["git", "-C", cwd, *args], capture_output=True, text=True, timeout=timeout)


def deny(reason):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse", "permissionDecision": "deny", "permissionDecisionReason": reason}}))
    sys.exit(0)


def merge_conflicts(cwd, base, head):
    """Files that conflict when head merges onto base; [] when clean; None when git can't tell."""
    r = git(cwd, "merge-tree", "--write-tree", "--name-only", "--no-messages", base, head)
    if r.returncode not in (0, 1) and git(cwd, "rev-parse", "--is-shallow-repository").stdout.strip() == "true":
        git(cwd, "fetch", "-q", "--unshallow", "--filter=blob:none", "origin", "main", timeout=300)
        r = git(cwd, "merge-tree", "--write-tree", "--name-only", "--no-messages", base, head)
    if r.returncode == 0:
        return []
    if r.returncode == 1:
        return sorted({l for l in r.stdout.splitlines()[1:] if l.strip()})
    return None


def gh_json(path):
    try:
        r = gh("api", path)
        return json.loads(r.stdout) if r.returncode == 0 else None
    except (OSError, subprocess.TimeoutExpired, ValueError):
        return None


def check_workflows_proven(number, repo):
    pr = gh_json(f"repos/{repo}/pulls/{number}")
    files = gh_json(f"repos/{repo}/pulls/{number}/files?per_page=100")
    if not pr or files is None:
        return
    if any(l.get("name") == "workflow-untestable" for l in pr.get("labels", [])):
        return
    sha = pr.get("head", {}).get("sha", "")
    changed = sorted({f["filename"].split("/")[-1] for f in files
                      if f.get("status") != "removed" and f["filename"].startswith(".github/workflows/")
                      and f["filename"].endswith((".yml", ".yaml"))})
    unproven = []
    for wf in changed:
        runs = gh_json(f"repos/{repo}/actions/workflows/{wf}/runs?head_sha={sha}&status=success&per_page=1")
        if runs is not None and not runs.get("total_count"):
            unproven.append(wf)
    if unproven:
        deny(f"PR #{number} changes {', '.join(unproven)} and none of them has a successful run on its "
             f"head commit {sha[:9]}. Run each from the branch first (`gh workflow run <file> --ref "
             "<branch>`, or the event it listens to), check it went green, and link the run in the PR. "
             "pr_cap.yml merged on green CI and then failed live on every PR. If a workflow cannot "
             "run from a branch, label the PR workflow-untestable and say why. (.claude/hooks/pr_guard.py)")


def check_pr_merge(cwd, number, repo=REPO):
    if git(cwd, "fetch", "-q", "--filter=blob:none", "origin", "main",
           f"+refs/pull/{number}/head:refs/claude-guard/pr-{number}").returncode != 0:
        return
    files = merge_conflicts(cwd, "origin/main", f"refs/claude-guard/pr-{number}")
    if files:
        shown = ", ".join(files[:12]) + (f" and {len(files) - 12} more" if len(files) > 12 else "")
        deny(f"PR #{number} conflicts with main in: {shown}. It cannot merge, and auto-merge on it "
             "never fires, so arming it only wastes a test run. Merge origin/main into the branch, "
             "resolve, run the touched suites, push once, then merge. (.claude/hooks/pr_guard.py)")
    check_workflows_proven(number, repo)


def pretool(data):
    tool = data.get("tool_name", "")
    inp = data.get("tool_input") or {}
    cwd = data.get("cwd") or os.getcwd()
    if tool in ("mcp__github__merge_pull_request", "mcp__github__enable_pr_auto_merge"):
        if inp.get("pullNumber"):
            repo = f"{inp.get('owner')}/{inp.get('repo')}" if inp.get("owner") else REPO
            check_pr_merge(cwd, int(inp["pullNumber"]), repo)
        return
    if tool != "Bash":
        return
    command = inp.get("command", "")
    m = GH_MERGE_RE.search(command)
    if m:
        check_pr_merge(cwd, int(m.group(1)))


def start(data):
    if os.environ.get("CLAUDE_CODE_REMOTE") != "true":
        return
    root = data.get("cwd") or os.getcwd()
    top = git(root, "rev-parse", "--show-toplevel").stdout.strip() or root
    notes = []
    if os.path.exists(os.path.join(top, "tools/hooks/pre-push")):
        git(top, "config", "core.hooksPath", "tools/hooks")
    have_godot = subprocess.run("command -v godot", shell=True, capture_output=True).returncode == 0
    if not have_godot:
        r = subprocess.run(["bash", os.path.join(top, ".claude/hooks/install_godot.sh")],
                           capture_output=True, text=True, timeout=240)
        notes.append(r.stdout.strip() or r.stderr.strip()[-300:])
    else:
        notes.append("Godot is on PATH.")
    notes.append("Run the touched suites (tools/run_tests.sh <suite>) before you push; CI is not your "
                 "test runner. After a push, subscribe to the PR's activity so a red run wakes you.")
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "SessionStart",
                                             "additionalContext": " ".join(n for n in notes if n)}}))


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    try:
        data = json.load(sys.stdin)
    except ValueError:
        data = {}
    try:
        {"pretool": pretool, "start": start}.get(mode, lambda d: None)(data)
    except subprocess.TimeoutExpired:
        pass
