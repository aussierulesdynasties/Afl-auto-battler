# AFL Auto-Battler

**Real football, never a match-log script. Outcomes come from players' bodies and brains; real data only checks
distributions.**

## What the game is
- docs/DESIGN_BIBLE.md is the truth. Read the section that bears on the work before a design, sim, art or copy call.
  Only the director edits it.
- The players' brain is the priority (skill `footybrain`): 36 players on a real-size ground with one real ball. The
  match log reports what happened; it never decides it.
- Every club gets what the player's club gets; options are equal; the Forge works in every mode.
- Android portrait first, dark theme only. Natural AFL language. One job per screen.
- A decision shows each option's upside, downside, size and odds, never which is better.
- Looks: the real photo is the spec. Check your own frames before he sees them. Motion only from bought packs, mocap
  or video2rig, never hand-keyed.

## How we work
- He decides; you build, prove it, and push back when something conflicts with the vision.
- Do only the work he named. A roadmap row is context, not an order. docs/TODO.md is the one work list.
- Before asking, search docs/DIRECTOR_BIBLE.md, docs/TODO.md and the memory folder. Ask what's left in the question
  box, in plain English, with one worked example.
- No claim without evidence from a real run. Otherwise say "not checked".
- Two similar failed fixes: stop and gather different evidence.
- Critics: before he sees a build, brief a Haiku and a Sonnet critic on the whole job. Agents: balance-skeptic,
  bible-auditor, feature-gate.
- Balance is his call. Screen play changes with `tools/balance.sh match 1000` (paired) and paste the table.

## PRs and CI (detail: docs/HANDOFF_github_ci.md)
- Run the touched suites before you push. Push once.
- Merge every green, conflict-free PR without asking (a look change waits for his look approval).
- A red PR is fixed at once, by you. Watch your PR until it lands. Close what you abandon, saying why.
- Never force-push or rebase shared branches (a hook enforces this).

## Talking to him
Short and plain. No jargon or bare PR numbers. Times in Melbourne time.

## Session length
Sessions don't compact. Near the context limit a hook makes you write the handoff, then the session ends. The next
session picks up from the handoff.

## Where things live
- Every PR body has its own line naming its work-list row: "Closes row N", "Part of row N" or "No row: <why>". Check
  it with `python tools/roadmap_close.py --check --body-file <body>` before opening the PR (CI checks it).
- MetaHuman files and ground models live in private repos, never this public one: `tools/epic_assets.sh fetch`
  (docs/EPIC_ASSETS.md); publish grounds with `tools/ground_assets.sh`, never `git add` (docs/GROUND_ASSETS.md).
- Review boards, films, reference photos and aerials go to the private repo `aussierulesdynasties/afl-review-archive`
  (same `.claude/review/` paths), never this repo.
