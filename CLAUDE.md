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
- Critics: before he sees a build, brief one Sonnet critic on the whole job. Agents: balance-skeptic,
  bible-auditor, feature-gate.
- Balance is his call. Screen play changes with `tools/balance.sh match 1000` (paired) and paste the table.

## PRs and CI (detail: docs/HANDOFF_github_ci.md)
- Run the touched suites before you push. Push once.
- Merge every green, conflict-free PR without asking (a look change waits for his look approval).
- A red PR is fixed at once, by you. Watch your PR until it lands. Close what you abandon, saying why.
- Never force-push or rebase shared branches (a hook enforces this).

## Player roles (director, 13 Dec 2026)
Use these words exactly. Never guess a player's role, and never use the old Forward-Mid / Mid-Forward blends.
- Rucks: Tap ruck (Gawn), Mobile ruck (Luke Jackson), Power ruck (Nankervis).
- Mids: Inside mid (Oliver), Wing (Langdon), Playmaker (Wanganeen-Milera), Defensive mid (Dunkley).
- Forwards: Key forward (Hogan), General forward (Fritsch), High half forward (Neal-Bullen), Pressure forward
  (Schultz), Goal sneak (Papley).
- Defenders: Key defender (Weitering), Dashing half back (Jordan Clark), Interceptor (Lever), Lockdown small defender
  (Hardwick), Distributor (Bowey).
- A player holds up to two: Primary/Second ("Wing/Goal sneak", "Key defender/Key forward"). Every player's roles are
  in `data/player_roles_2026.csv` (columns `role` = primary, `role2` = second, "Utility" or blank), loaded into
  `p["roles"]` (e.g. `["Inside mid", "Playmaker"]`; names in `GameDB.PLAYER_ROLES`). `p["role"]` is still the line
  (MID, DEF...). Change a player's roles only on his word.
- Each role should play differently in matches: an Inside mid wins clearances and handballs out, a Wing runs wide and
  links up, a Playmaker hits targets going forward.
- Utilities are Primary/Utility, +2 OVR and pickable in each of their lines. The 20 are `GameDB.UTILITIES`, with
  the lines he set (e.g. Nick Daicos: Playmaker/Utility, half back and general forward). Change them only on his word.
- The 20 utilities' primaries, in his words, each /Utility: Cumming def, Dawson inside mid, Nick Daicos playmaker,
  McGrath lockdown def, Luke Jackson mobile ruck, Blicavs ruck, Petty key fwd, McDonald key back, Lukosius
  distributor, Ed Richards playmaker, Lobb key def, Langdon wing, Rozee playmaker, Wanganeen-Milera playmaker, Curtin
  wing, Sheezel playmaker, O'Meara defensive mid, Mac Andrew full back, Sidebottom wing, Mason Wood wing.
- Unicorns are only Blicavs, Lobb, Luke Jackson and Mac Andrew (`GameDB.UNICORNS`); no draft class makes one.

## DNA (director, 16-17 Dec 2026)
- Each real player's DNA, his 19 in his words (Tap Ruck, Mobile Ruck, Tagger, Contested Bull, Playmaker, Engine,
  Two Way Runner, Sharpshooter, Mosquito, Goalsneak, Gorilla, Ruckcraft, Aerial Threat, Interceptor, Backline
  General, Brick Wall, Dasher, Distributor, Lockdown), each Bronze to Legend, some locked until earned. Stats he
  picked suggested them and he approved every player: `data/player_dna_2026.csv`, loaded into `p["dna"]`. Read
  docs/DNA.md before any brain, player-screen, ratings or DNA work.
- Never call them jobs: "theyre not jobs its DNA"; "it should indicate the way they play"; "it should inform their
  tendencies". His aim: "My plan for the DNA is to directly tie into their onfield behaviours for the Brain". How
  each DNA makes a player play is in his own words in docs/DNA.md (his DNA sheet, 17 Dec): build only from those
  words, never re-ask what they answer, never invent a size. Nothing reads `p["dna"]` yet. What a tier is worth (his
  17 Dec boost ladder, ageing, sons) is there too; the plan is docs/specs/dna-tiers.spec.md.
- They replace the old Football DNA (`dna_curated`, `dna_stats`) and, later, the 13 Dec roles above.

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
