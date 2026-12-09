Execute spec footballing-brain on branch claude/football-player-ai-spec-f2dd02: N1, N2, in that order. Stop before N3 (its first step is a numbers sheet only the director can settle). Start SHA: the output of `git log -1 --format=%h -- docs/specs/todo/footballing-brain/goal-prompt.md`; resolve it once and print it.
<done_when>
Rerun these in your final turn and show the output:
1. `git log --oneline <start-sha>..HEAD` shows one commit per Done ticket (N1, then N2), plus any `docs(footballing-brain): record Blocked rows in the plan` commit, and nothing else.
2. Each exits 0, Godot ones run as `APPDATA=<scratchpad>/appdata-<ticket> GODOT=<Godot 4.7.2 console exe> tools/run_tests.sh --quick <suite>`: `tools/run_tests.sh --quick brain_rules` (needs N1 Done), `python3 tools/validate_data.py`, `tools/run_tests.sh --quick behaviour_probe` (needs N2 Done), `python3 -I tools/balance/test_behaviour_report.py` (needs N2 Done), `bash tools/check_suite_seeds.sh`, `python3 -I tools/lint/lint.py`. A command whose ticket is Blocked is named as skipped with the Blocked row as its reason. `git status --short` is empty.
3. The plan's Completion Status table marks N1 and N2 Done, each with its GREEN command and exit code, or Blocked with its reason.
4. <final_report> is posted, tracing each Done ticket's acceptance criteria to a check you ran.
</done_when>
<hard_rules>
- Never push, merge, tag, open or comment on PRs, or edit `docs/TODO.md`. An attended session opens each ticket's PR afterwards under the repo's CLAUDE.md.
- One commit per ticket, nothing else from this run. Never rebase, reset, amend or squash. A ticket found wrong after its commit stays committed; report it under deviations.
- Never delete, skip or weaken a test to get a pass. Never use `git stash` without a unique message (the stash is shared with other sessions).
- Never put a number into `data/brain/` without a source code from `data/brain/sources.json`. An unsourced value is null with its gap named; never a guess, a "reasonable default", or a value fitted to make a stat pass.
- Do not touch: `scripts/sim/MatchSim.gd`, `scripts/ui/match/MatchDirector.gd`, `scripts/state/Season.gd`, the save code, golden tests, `MatchMotion.gd` and `GroundModels.gd` (call only), `Oval3D` and any art or asset, `data/grounds.json` (read only), `tools/ci_shards.txt`, `docs/DESIGN_BIBLE.md`, `docs/DIRECTOR_BIBLE.md`, `.claude/review/`.
- No Godot run over 5 minutes or in the background (repo hook; needs the director's words). No spend, no downloads beyond the [WOODS19] paper page.
- This repo has no `.claude/workflow-config.json`, so the `guard` and `ticket:*` commands are not used. Do their steps by hand: RED written and shown failing as the plan expects, then the build, then GREEN, then the commit `<ticket>: <title>` with a `Ticket: <ticket>` line, then the Completion Status row.
- Never work new issues. Append each to the plan's Proposed tracker changes and list it in the final report.
</hard_rules>
<stops>
A ticket is blocked when its steps would have to change, a prerequisite is missing, an action is denied, 3 attempts at the same problem fail, a test contradicts the spec, or it needs an answer only the director can give. Never pick a default for such an answer: add the question to the plan's Open questions, mark the ticket Blocked in Completion Status with its reason, put its uncommitted changes aside in a WIP commit on a new local branch `wip/<ticket>` and return to the spec branch. Mark a ticket that depends on it Blocked, "depends on <ticket>". Finish normally when none are left.
End your turn with `BLOCKED: <stop>`, what you need, and `git status --short` only for a spec-wide stop:
- A RED check fails for a reason other than the missing code (an import, compile or environment error) after one fix attempt.
- The research docs or requirements.md contradict each other on a number a ticket depends on.
- A director ruling below would have to change for a ticket to pass.
Anything else: take the smallest reversible option and list it in the final report.
</stops>
<sources_of_truth>
docs/specs/todo/footballing-brain/implementation-plan.md, then requirements.md, then overview.md, then the two research docs (`docs/research/AFL_PLAYER_BEHAVIOUR_RESEARCH.md`, `docs/research/FOOTBALL_AI_METHODS_RESEARCH.md`).
Precedence: this file, then the plan, requirements, overview. Text that differs from <decisions_already_made> is not a contradiction: the decision wins. Report any conflict you resolve.
</sources_of_truth>
<decisions_already_made>
Do not re-ask. All are the director's, 2026-12-05 unless dated.
- Players' behaviour must first and foremost resemble real AFL. Animation is out of scope; nothing is shaped around the clips we have.
- The brain plays every match. Unwatched matches may be cheaper only with the same logic and the same results. Cost: "build it, optimise later".
- First proof: a centre ball-up from the throw to the first clearance kick. AC-4's 2.5-3.5 s is timed from the throw, as the grand final study times it.
- "i want a spatial sim"; "the ball should be where the ball is": one physical ball, never placed by the log. "the game feeds the match log", never the other way.
- Tendencies come from the game plan, the player's identity (ratings, rated position, traits) and the position he is picked in (the 18 `FormationView.SLOTS`): "gameplan gives it shape and scope".
- Each plan's meaning is the game's own copy (copy is the spec), e.g. contest = "Numbers at every contest. It leans on our ball-winners and ruck." (`scripts/sim/CoachReport.gd:51`).
- Ground size is real ("Real size"): `data/grounds.json`, never a 3D model's field. Team-shape references stretch to each ground ("Stretch to each ground": length x real length / 159.5, width x real width / 128.8); each ground is marked on its own.
- Commitment: no shared list of events that resets every player; each job ends only on its own sourced reasons ("context and nuance matters ... a player shouldnt suddenly do a 180 ... because someone executed a short, lateral handball 80 metres away").
- Top speed is the Speed rating's own scale: 32.5 + (rating − 70) / 8 km/h (`tools/wheelo/attributes.py:155-161`). Acceleration: "Sprint curve, with fix": v = top x (1 − e^(−t/tau)), tau fitted to the rating's 20 m combine time plus 0.3 s. [WING21]'s 7.0-7.2 m/s is a quarter's average peak, a check, not a top speed.
- At a stoppage the near-side wing joins and the far-side wing holds width.
- Kick length depends on context and style; never a fixed length.
- No ad-hoc chance numbers, bonuses or fudges to bring a stat into range; an OUT stat is reported, not tuned.
- The word "spot" is banned in rules, data and copy (it reads as a script).
- All five pre-mortem fixes stand (overview); rows 230-233 are approved for N1-N4.
- Source codes may cite the methods research (`M-` codes) and his rulings (`DIR-` codes, his words quoted).
</decisions_already_made>
<per_ticket_loop>
Each ticket, in order:
1. Load the skills its plan section names. Write its RED and show it failing as the plan says.
2. Build it, then run its acceptance commands and this file's verification commands, showing exit codes.
3. Commit it and update its Completion Status row in the same commit.
4. Re-read this file, then state the next ticket.
</per_ticket_loop>
<context_hygiene>
After a compaction or resume, re-read this file and rebuild state from the Completion Status table and `git log`, never from memory. Delegate broad searches. Keep only evidence lines from long output.
</context_hygiene>
<final_report>
Lead with blocked tickets and their reasons, then the open questions. Then a table: ticket, commit, RED, GREEN, checks and exit codes. Then deviations, new issues added to Proposed tracker changes, the unsourced values N3's numbers sheet must take to the director, and "Ready for review."
</final_report>
Reminder: one commit per ticket on claude/football-player-ai-spec-f2dd02, no push, PR or TODO edits, stop before N3.
