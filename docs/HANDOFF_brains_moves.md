# Handoff: the Mobility pack's starts and turns in the brains engine (stopped 2026-12-05)

**Status: stopped by the director. Not to be merged as it stands.** Branch `claude/brains-moves-2`, built on
`claude/player-brains` at `aad449e73` (the brains session's branch, not yet on main). No PR is open: a PR would put
this work and brains' unfinished branch on the road to main.

What the director said of the result (2026-12-05, after a film of the 17 s moment of seed 16, GEE v HAW):

- "theres a million things wrong with that film" / "you dont do qa" / "deliver unwatchable garbage"
- "you have hamfistedly built logic based on nothing (despite the detailed football research you have on hand
  designed for this exact purpose), then tried to fit square animations in circle scenes"
- "not 'how', 'why'. players in your clip are just aimlessly milling about, pivoting, doing 180s, staring up at the
  sky randomly, they look like lobotomised chickens. no one is playing football"
- "all youve done is check that they're making autonomous decisions, not that the decisions mean anything"
- "stop trying to design complex systems in one hit without planning and proving the method works before spending
  time on it"

## What is on the branch

| File | What it does |
|---|---|
| `scripts/sim/brains/BrainsMoves.gd` (new) | Each 0.1 s step, after every man's brain has set `want`, picks a pack clip from geometry: standing and `want` is away from him -> a start (`start_run/jog_f/l45..r180`, nearest 45 degrees); running and `want` swings 70-110 degrees -> `turn_*_90`, 135+ -> `turn_*_180`. Run versions from 5.0 m/s. Turns play at `his speed / clip entry speed` (1.6-2.0x in the film). 1 s rest after a start. No clip if `want` is nearer than the clip's end. |
| `scripts/sim/brains/BrainsEngine.gd` (brains' file) | `step()` calls `BrainsMoves.begin` for every man before `_move()`; `_clip_step` plays a clip at its rate; facing follows the clip's own yaw (`clip_yaw`). |
| `scripts/ui/match/BrainsDirector.gd` (brains' file) | Copies every `start_`/`turn_` clip into `engine.moves`; records each clip's rate; the oval plays it at that rate. |
| `tests/test_brains_moves.gd`, `tests/run_brains_moves_tests.gd` | 22 checks of the angle/speed -> clip mapping with made-up clips. They prove the mapping, nothing about football. |
| `tools/oval3d/brains/moves_log.gd` | Logs every clip a man began in the seed-16 passage (time, id, clip, rate, where, speed). |
| `tools/oval3d/brains/film_moves.gd` | Films a window of that passage on the real oval (BrainsDirector + Oval3D) with a camera worked out from the drawn positions; `CAM_YAW` forces a heading. |

Suites on the branch: brains_moves 22/22, brains 18/18 (brains' tests run with no clips, so they never exercise this).
The clips are private (`assets/oval3d/moves_clips.*`, licence in docs/EPIC_ASSETS.md); without them nobody plays one.

## Every wrong assumption and choice, in the order they were made

1. **Started from the clips, not from football.** I took the pack's list (starts at 45 degree steps, 90 and 180
   turns) and asked "when can each clip fire?" instead of "why does a footballer start, stop or turn here, and what
   does he look like doing it?". The research written for this was never opened: `docs/research/REAL_AFL_GF2026_Q4_STUDY.md`,
   `REAL_AFL_GF2021_HIGHLIGHTS_STUDY.md`, `AFL_MATCH_VISUALISATION_AND_TACTICS_RESEARCH.md`,
   `AFL2004_ANIMATION_STUDY.md`, `ANIMATION_AUDIT_2026-11-22.md`.
2. **Carried the scripted game's rules over unchanged.** The 70-110 / 135 degree bands, 0.6 m/s standing, 2.0 m/s
   running, 5.0 m/s run versions, the 1 s rest, "Same steps, quicker" and "Skip the clip" are all in `MatchMotion.gd`,
   where they were the director's answers about tokens chasing spots in the scripted MatchDirector. I copied them
   into BrainsMoves under the heading "The rules, all his" without asking him whether any of them still mean
   anything when players decide live. They are geometry triggers: any 70 degree swing in a brain's target fires a
   turn clip, whatever the reason for the swing.
3. **Carried over MOVE_QUIT and a per-clip "goal" (a spot).** With live decisions the target moves more than 1 m in
   most steps, so men 19 and 21 restarted a 180 every 0.1 s (5.5-7.3 s). I then asked the director a question framed
   around "his spot". He rejected the framing: "why do players have a 'spot', this seems like you trying to script
   the game ... stop silently trying to regress the design". Removed; clips now play to their end.
4. **Took `want` to be a football intention.** Brains.think recomputes `want` from scratch every 0.1 s. A target that
   swings behind a man for one step is enough to fire a 180. I never measured how often `want` flips, or why, before
   hanging clips off it. That is the "pivoting, doing 180s" in the film.
5. **Proved autonomy, not meaning.** The tests prove the band-to-clip mapping; the log proved clips start from the
   brains' decisions. 203 clips fired in a 23.1 s passage (8.8 a second, about one every 4 s per man) and I read that
   as working. It should have been a red flag. Nothing checked that a turn had a football reason (possession
   changed, a lead into space, a chase).
6. **Built everything in one hit.** Picker, engine facing, rate playback, director plumbing, tests and a film tool
   all went in before proving on one man in one moment that the method produced football.
7. **Sped clips up to fit.** "Same steps, quicker" played `turn_run_r180` at 1.6x for men at 6.5 m/s. That clip
   is a deep crouched reverse; sped up it is still a crouched shuffle, not a sprinting player's turn. I made the
   clip fit the speed instead of asking whether it is the right move for the moment (rule: survey for clips that
   fit, docs/DIRECTOR_BIBLE.md and the survey-sources rule).
8. **Lockstep.** Worpel and Atkins fired the same clip on the same step (17.00 s) because one event moved both
   targets across the same threshold. Nothing in the method lets two men read differently (reaction, footing,
   which foot), so they move as clones.
9. **Changed brains' engine without the football question.** Facing from clip yaw and rate playback are mechanically
   right, but they are edits to the brains session's files made at their request, for a picker that should not
   have existed in this form.
10. **Did not report a behaviour change.** Clips move men, so the passage itself changed: 7.4 s before the t0 fix,
    42 s mid-way, 23.1 s at the end (seed 16). I never reported that or looked at what changed in the play.
11. **QA that was not QA.** My frame check asked only whether the three turning men's poses were anatomically
    possible. It passed a film with men milling, pivoting, staring at the sky, a Hawthorn man hands-on-hips in open
    play, and three Geelong men turning their backs on the ball carrier.
12. **Filmed unasked.** Two camera views, contact sheets and dozens of crops, when no film had been asked for.

## Open, not split

Which of the film's faults come from this branch and which from brains' existing decisions and idle animation
(hands-on-hips, looking up, defenders turning away from the carrier) is not known. A film of the same moment with
the `start_`/`turn_` clips left out of `engine.moves` would separate them.

## What the director asked for instead

Start from why: from the research, what a real player in each situation is trying to do. Plan it, prove the method
on one small case and show it, then build. Clips are chosen to fit the football (a survey of licensed sources when
the pack has nothing that fits), never the football bent to fit the clips.

## Housekeeping

- The `.import` changes and untracked `.uid` files in this worktree came from importing a fresh worktree; they
  are not work and are not committed.
- Private assets copied into `C:\kt\bm2\assets\oval3d` from `D:/afl-wt/brains` are gitignored and were never
  pushed.
