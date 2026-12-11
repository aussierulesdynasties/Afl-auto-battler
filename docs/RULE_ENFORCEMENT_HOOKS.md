# Claude Code hooks in this repo

Setup audit, 12 Dec 2026 (director): keep hooks that prevent real damage; drop hooks that police wording, nag, or
block normal work. What is wired now:

| Hook | Wired in | Refuses |
|---|---|---|
| `.claude/hooks/git_guard.py` | PreToolUse on Bash and PowerShell | force-push (`--force`, `-f`, `--force-with-lease`, `+refspec`), deleting main on GitHub, deleting the local main branch, deleting a GitHub repository (no override); `git reset --hard`, `git clean -f`, `git checkout -- .` / `git restore .` unless the command carries `DESTRUCTIVE_OK=1`, added only after the director says so. Only real commands count: heredoc text and echoes pass |
| `.claude/hooks/pr_guard.py pretool` | PreToolUse on Bash and the GitHub merge tools | merging or arming auto-merge on a PR that conflicts with main (GitHub can never land it); merging a PR that changes a workflow with no green run of that workflow on its head commit |
| `.claude/hooks/pr_guard.py start` | SessionStart | nothing: installs Godot, gdlint and the pre-push hook in cloud sessions (`CLAUDE_CODE_REMOTE=true`) |

Every check fails open: if git, the network or the input errors, the call goes ahead. Tests: `test_git_guard.py` and
`test_pr_guard.py`, run by CI's lint job through `tools/lint/test_lint.py`.

Removed on 12 Dec 2026: `rule_guard.py` (message wording checks and the `GO="..."` gate on long runs) is no longer
wired anywhere; the file and its tests stay in the repo for reference. From `pr_guard.py`: the refusal of a clean
merge of main (`MERGE_MAIN_OK`), of a second push within 20 minutes (`PUSH_AGAIN_OK`), and the Stop check for a push
with no CI watcher (`NO_CI_WATCH`). Those overrides no longer exist. The gate in `tools/test_layer.sh` that refused a
whole test layer locally without `GO` went too.

## Where the hooks run

- **Repo sessions**: `.claude/settings.json`.
- **Project threads and the coordinator** start in the folder above the repo and never load the repo's settings. The
  cloud environment's setup script copies `.claude/hooks/cloud_user_settings.json` to `~/.claude/settings.json` with
  the repo path filled in, so the same hooks load there. Those copies skip themselves when the project folder is the
  repo, so nothing runs twice.
- `pr_guard.py` judges git state from the session's working folder; in the folder above the repo its git checks pass.
