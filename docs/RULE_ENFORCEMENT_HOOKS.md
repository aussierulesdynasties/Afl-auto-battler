# Rule-enforcement hooks: what they enforce and what they can't

Director's order, 1 Dec 2026: enforce the standing rules with Claude Code hooks, not promises. This
page says plainly which rules a hook really enforces, so nobody claims more coverage than exists.

Files: `.claude/hooks/rule_guard.py` (the checks), `.claude/hooks/test_rule_guard.py` (run
by CI's lint job through `tools/lint/test_lint.py`), `.claude/settings.json` (repo sessions),
`.claude/hooks/cloud_user_settings.json` (project threads, see "Where the hooks run").
The older PR hooks are in `.claude/hooks/pr_guard.py` (tests: `test_pr_guard.py`); since 1 Dec
it no longer reads `git merge-tree` as a merge of main. Its guard on cancelling runs on main was
removed on 4 Dec (director: "remove the rule"). Its start hook (Godot, gdlint and the
`tools/hooks` pre-push hook) runs only in cloud sessions (`CLAUDE_CODE_REMOTE=true`).

## What a hook can and cannot do

A hook is a script Claude Code runs before a tool call (PreToolUse) or when Claude tries to end its
turn (Stop). It can refuse the call or send Claude back to work, with a reason Claude must act on.
It sees the call's input and the session's transcript (what the session ran and what the person
wrote). It cannot see the screen, judge a render, or know whether a statement is true. So every
check below tests the words of a message against the session's own record.

## Enforced (a breaking call is refused)

| Rule | What the hook checks |
|---|---|
| Never call anything done or 100% while an item is open | A message that says done / finished / complete / 100% and also says still open, logged for later, pending, outstanding, parked, to-do: refused. A named open-items file (OPEN_ITEMS.md, DEFECTS.md) that still has open entries (`- [ ]`, `OPEN`, a table row marked open): refused. Not counted (director, 2026-12-05, "change it"): a definition ("finished when", "done looks like"), a word in quotes, what someone said earlier ("I said it had passed"), and a step along the way finishing ("the run finished"). |
| No claim of a result without evidence | A message stating a result (done, fixed, works, passed, merged, verified, installed, live) with no link, file:line, project file path, attachment, commit sha or test count: refused. |
| Verify before stating what a file holds | A file named in a message that this session never opened, searched, ran or wrote: refused, unless the message says "not checked". An attached file that does not exist: refused. |
| Reading a thread means the whole thread | A message reporting on another thread (a thread link next to done / status / waiting / checked / says) without "read N of N messages" (N equal) and a `read_thread` call on that thread with order oldest_first: refused, unless it says "not checked". |
| 3D work is checked before showing | Images or video of 3D work (stadium, ground, gate, render, orbit, backdrop ...) sent without "checklist passed" and a real-photo side-by-side in the words: refused. |
| No request without an .md | A decision card when no .md in `/mnt/project-files/` (or the folder in `RULE_GUARD_PROJECT_FILES`) has been linked to the person in this session: refused. When that folder does not exist (the desktop, unless the variable is set) the check does nothing. |
| No long test or render without the person's go | The full suite, a balance run over 1,000 matches, an animation render, a movie capture, a long CI dispatch (audit, nightly, capture, ground-shots, fault-scan), an export build, or a Godot/Blender/render run allowed over 5 minutes: refused unless the command starts with `GO="<the person's exact words>"` and those words are in a message the person wrote in this session. Applies on the PC's `device_bash` too. |
| Plain-text replies (PC terminal, Remote Control) | Not checked. The Stop hook that sent Claude back to correct its final reply was removed (director, 2026-12-10: "stop repeating yourself. remove the hook which causes it"): it made Claude resend whole replies. `rule_guard.py stop` still exists but is not wired in. |

Messages checked: `post_message`, `edit_message`, `message_coordinator`, `message_thread` and
`send_message` on any MCP server (so the coordinator's messages to the person are covered too).

## Not enforced, and why

- **Whether a claim is true.** The hook checks that evidence is attached, not that it proves the
  claim. A link to the wrong run passes.
- **Whether a file was read in full.** It checks the file was opened, searched, run or written, not
  that every line was read. A partial read passes.
- **Whether the open-items list is complete.** It reads the list it is shown. Items never written
  down, or a done claim that names no list and no leftovers, pass.
- **Whether a render looks right**, matches the real photo, or the checklist was really
  followed. It checks the words say so.
- **Whether the person's words were a go for that run.** It checks the quoted words are theirs, not
  what they meant. Quoting unrelated words of theirs passes.
- **Wording it does not know.** Pattern matching misses a claim phrased in words it has no pattern
  for, and can flag a message by mistake (the refusal says how to fix it). Reworded claims that dodge
  the patterns pass.
- **The independent reviewer, the Gemini .md's contents, licences, PC disk hygiene, no sound,
  precise words.** These need judgement, not a pattern. Not enforced.
- **Turning the hooks off.** Claude can edit hook files in its own checkout or write the settings
  file from a shell. The cloud settings deny the Edit and Write tools on `~/.claude/settings.json`,
  which stops the plain route, not a determined one.
- **Known ways round the patterns** (found by the independent review, 1 Dec): a claim written
  inside backticks or on a `>` quote line is skipped (quotes are treated as someone else's words); a
  sentence ending in "?" is skipped; a claim right after "once", "if", "when" or "no" in the same
  clause is read as conditional; any hex word with a digit (a commit sha) counts as evidence; the
  thread check accepts any equal "read N of N" and one oldest-first read, without proving every page
  was read; the long-run list is a fixed list of known long commands, so an unlisted long command
  passes.
- **Subagents.** A subagent's own tool calls are in its own transcript, so a file it read does not
  count as read by the session that names it, unless the file's name came back in its report.
- Every check fails open: if the hook itself errors, the call goes ahead (and the error is shown).

## Where the hooks run

- **Repo sessions** (Claude Code opened in the repo): `.claude/settings.json`, as before.
- **Project threads and the coordinator.** These start in the folder above the repo, and run with
  persisted workspace trust ignored, so the repo's `.claude/settings.json` never loads there: before
  1 Dec neither `pr_guard.py` nor any other repo hook ran in a project thread (checked: Godot was
  absent from a fresh thread, and a probe hook in a project settings file never fired; the same probe
  in the user settings file fired at once). The cloud environment's setup script copies
  `.claude/hooks/cloud_user_settings.json` to `~/.claude/settings.json` with the repo path filled in,
  so `pr_guard.py` and `rule_guard.py` load in every new project thread. Godot install
  (`pr_guard.py start`) is left out there, so two installs never race.
- **The director's PC**: the user settings file in the PC account's `.claude` folder runs a copy of
  `rule_guard.py` from that folder's `hooks` subfolder, for every Claude Code session on the PC. The
  copy is taken from main; re-copy it after a change here.
- In a cloud session opened inside the repo, the user-level copies skip themselves when the project
  folder is the repo, so the repo's own settings run the hooks and nothing runs twice.
- `pr_guard.py` judges git state from the session's working folder. In a project thread that is the
  folder above the repo until the session changes into it, and there its git checks pass (fail open).

## Relation to CLAUDE.md

CLAUDE.md says to run the touched suites (`tools/run_tests.sh <suite>`) before pushing. One suite
runs freely in the foreground with a Bash timeout of 5 minutes or less; any Godot, Blender,
run_tests, balance.sh or comfy command run in the background, or given a longer timeout, needs the
go too. The whole suite (`tools/run_tests.sh` with no suite) needs the person's go, from the
project rule "no test or render run longer than a few minutes without the person's go".
