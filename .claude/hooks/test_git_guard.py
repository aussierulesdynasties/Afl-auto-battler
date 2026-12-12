"""Tests for git_guard.py. Run: python -I .claude/hooks/test_git_guard.py (tools/lint/test_lint.py runs it in CI)."""
import json
import os
import subprocess
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import git_guard  # noqa: E402

REFUSED = [
    "git push --force origin my-branch",
    "cd repo && GIT_TRACE=1 git push --force",
    "cat > a <<'EOF'\nx\nEOF\ngit push -f",
    "git push -f",
    "git push --force-with-lease origin x",
    "git push origin +my-branch",
    "cd repo && git -C . push -uf origin x",
    "git push origin :main",
    "git push --delete origin main",
    "git branch -D main",
    "gh repo delete aussierulesdynasties/x --yes",
    "git reset --hard origin/main",
    "git clean -fd",
    "git checkout -- .",
    "git restore .",
]
ALLOWED = [
    "git push -u origin claude/trim-claude-setup",
    "git push origin --delete claude/old-branch",
    "git branch -D claude/old-branch",
    "git worktree remove --force ../wt",
    "git reset --soft HEAD~1",
    "git clean -n",
    "git checkout main",
    "git restore --staged .",
    "git checkout -- scripts/foo.gd",
    "echo 'never git push --force'",
    "cat > doc.md <<'EOF'\n| `gh repo delete` | refused |\ngit reset --hard\nEOF\ngit status",
]


class GitGuard(unittest.TestCase):
    def test_refused(self):
        for c in REFUSED:
            self.assertTrue(git_guard.check(c), c)

    def test_allowed(self):
        for c in ALLOWED:
            self.assertEqual(git_guard.check(c), "", c)

    def test_override_only_for_local_cleanups(self):
        self.assertEqual(git_guard.check("DESTRUCTIVE_OK=1 git reset --hard HEAD"), "")
        self.assertEqual(git_guard.check("DESTRUCTIVE_OK=1 git clean -fd"), "")
        self.assertTrue(git_guard.check("DESTRUCTIVE_OK=1 git push --force"))

    def test_hook_output_and_fail_open(self):
        script = os.path.join(HERE, "git_guard.py")
        r = subprocess.run([sys.executable, "-I", script], input=json.dumps(
            {"tool_name": "Bash", "tool_input": {"command": "git push -f"}}), capture_output=True, text=True)
        self.assertEqual(r.returncode, 0)
        self.assertEqual(json.loads(r.stdout)["hookSpecificOutput"]["permissionDecision"], "deny")
        r = subprocess.run([sys.executable, "-I", script], input="not json", capture_output=True, text=True)
        self.assertEqual((r.returncode, r.stdout), (0, ""))


if __name__ == "__main__":
    unittest.main(verbosity=1)
