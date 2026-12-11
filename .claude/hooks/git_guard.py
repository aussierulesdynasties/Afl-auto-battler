"""Claude Code PreToolUse hook: refuse git and gh commands that destroy work for good.

Added 12 Dec 2026 (director, setup audit: "keep hooks that prevent real damage (force-push, destructive git)").

Refused, no override:
  - git push --force / -f / --force-with-lease / --force-if-includes, or a +refspec (rewrites shared history)
  - deleting main on the remote (git push --delete main, git push origin :main)
  - git branch -D main / master
  - gh repo delete
Refused unless the command carries DESTRUCTIVE_OK=1 (put it there only after the director says so):
  - git reset --hard          (drops uncommitted work)
  - git clean -f / -fd / -x   (deletes untracked files)
  - git checkout -- . / git checkout . / git restore . (drops every unstaged change)

Only real commands count: text in a heredoc body, an echo or a quoted string passes. Everything else passes too,
including `git worktree remove --force`, deleting a feature branch, and `git clean -n`.
Fails open: if the input can't be read, the command goes ahead.
"""
import json
import re
import shlex
import sys

# A command starts its segment, after any VAR=value words, a subshell bracket or sudo/command/exec/time.
LEAD = r"^\s*[({]?\s*(?:\w+=\S*\s+)*(?:(?:sudo|command|exec|time)\s+)?"
GIT = LEAD + r"git\s+(?:-C\s+\S+\s+|-c\s+\S+\s+)*"
SEP = re.compile(r"&&|\|\||[;|\n]")
HEREDOC = re.compile(r"<<-?\s*(['\"]?)(\w+)\1[^\n]*\n.*?\n\s*\2\s*(?=\n|$)", re.S)
MAIN = {"main", "master", "refs/heads/main", "refs/heads/master"}


def words(segment):
    try:
        return shlex.split(segment, posix=True)
    except ValueError:
        return segment.split()


def git_args(segment, verb):
    """The words after `git <verb>` in this segment, or None when it isn't that git command."""
    m = re.match(GIT + verb + r"\b(.*)", segment, re.S)
    return words(m.group(1)) if m else None


def check(command):
    """The reason to refuse `command`, or "" to let it run."""
    ok = "DESTRUCTIVE_OK=1" in command
    command = HEREDOC.sub("", command)  # a heredoc body is text, not commands
    for seg in SEP.split(command):
        push = git_args(seg, "push")
        if push is not None:
            for w in push:
                if w in ("-f", "--force") or w.startswith("--force-with-lease") or w == "--force-if-includes" \
                        or (w.startswith("-") and not w.startswith("--") and "f" in w[1:]):
                    return "Force-push rewrites shared history and is never allowed. Push a new commit instead."
                if w.startswith("+") and len(w) > 1:
                    return "A +refspec is a force-push and is never allowed. Push a new commit instead."
                if w.startswith(":") and w[1:] in MAIN:
                    return "Deleting main on GitHub is never allowed."
            if any(w in ("--delete", "-d") for w in push) and MAIN & set(push):
                return "Deleting main on GitHub is never allowed."
        branch = git_args(seg, "branch")
        if branch and any(w in ("-D", "--delete", "-d") for w in branch) and MAIN & set(branch):
            return "Deleting the local main branch is never allowed."
        if re.match(LEAD + r"gh\s+repo\s+delete\b", seg):
            return "Deleting a GitHub repository is never allowed."
        if ok:
            continue
        reset = git_args(seg, "reset")
        if reset is not None and "--hard" in reset:
            return "git reset --hard throws away uncommitted work for good. Ask the director; if he agrees, " \
                   "add DESTRUCTIVE_OK=1 to the command."
        clean = git_args(seg, "clean")
        if clean is not None and not any(w in ("-n", "--dry-run") for w in clean) and \
                any(w == "--force" or (w.startswith("-") and not w.startswith("--") and "f" in w) for w in clean):
            return "git clean -f deletes untracked files for good. Ask the director; if he agrees, add " \
                   "DESTRUCTIVE_OK=1 to the command."
        for verb in ("checkout", "restore"):
            a = git_args(seg, verb)
            if a is not None and "." in a and not any(w.startswith("--source") or w == "--staged" for w in a):
                return "git %s . throws away every unstaged change for good. Ask the director; if he agrees, " \
                       "add DESTRUCTIVE_OK=1 to the command." % verb
    return ""


def deny(reason):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse", "permissionDecision": "deny", "permissionDecisionReason": reason}}))


if __name__ == "__main__":
    try:
        data = json.load(sys.stdin)
        command = (data.get("tool_input") or {}).get("command") or ""
        reason = check(command) if isinstance(command, str) else ""
    except Exception:  # fail open
        reason = ""
    if reason:
        deny(reason)
    sys.exit(0)
