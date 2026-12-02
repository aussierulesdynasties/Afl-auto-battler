# Priority 1 for the next Claude account: one ball

Set by the director on 1 Dec 2026, 8:14 pm AEDT. His words, verbatim:

> as the number 1 priority for the other acc:
> * the 3d ball and the replay ball must become 1 ball
> * any other method is a fake simulation, just a pre-ordained script, not a real game
> * im sick of this ci failure for something which makes no sense in a footballing sense or in a video game

Status when written: **not started.** This file records the order and maps the code. Nothing in
the engine was changed with it.

## What he means

Today a match is two balls:

1. **The replay ball (MatchSim's).** `MatchSim` plays the football first and writes an event log:
   who had the ball, where up the ground (`fp`, metres), what he did, where a loose ball stops
   (`loose_to`). That log is the result. It is decided before anything is drawn.
2. **The 3D ball (MatchDirector's).** `MatchDirector` then acts the log out: it moves the players
   and its own ball so that each logged event lands on its logged spot. `Oval3D` draws that ball.

The 3D ball has no say in the football. A kick that would really fall short, a pack that would
really spill the ball elsewhere, a man who would really get there first: none of it can change the
result, because the result was written before the ball moved. The director calls this a
pre-ordained script. The order is one ball: the ball on screen is the ball the match is played
with, and what happens to it is the football.

## Where the two balls live

| | File | What to read |
|---|---|---|
| The log is the truth (stated) | `scripts/ui/PitchView.gd` (class header comment) | "MatchSim produces a deterministic event log up front; this view replays it ... the view decides how an event looks, never whether it happens" |
| The director never touches the sim (stated) | `scripts/ui/match/MatchDirector.gd` (class header comment) | "MatchSim decides everything that happens ... It never reads or changes MatchSim, never writes to an event" |
| MatchSim plays the football | `scripts/sim/MatchSim.gd` `play_chain()`, `run()`, `run_quarter()` | Chains of possession decided by ratings and dice, written to `events` (the `events.append` calls throughout MatchSim) |
| The match screen runs the sim ahead of the picture | `scripts/ui/MatchScene.gd` `_ready()` (`GameState.pending_sim.result()`), `_on_skip_to_break()` and `_simulate_remaining()` (`sim.run_quarter()` then `_append_new_events()`) | A quarter (or up to the next coaching moment) is simulated, then handed to the view |
| The sim is built | `scripts/state/GameState.gd` `_build_pending_sim()` (`MatchSim.new(...)`); also `scripts/sim/Season.gd` `match_sim()` for matches nobody watches | |
| The view takes the log | `scripts/ui/PitchView.gd` `setup()`, `play()`; its `var director` (a `MatchDirector`) | |
| The director's ball | `scripts/ui/match/MatchDirector.gd` `var ball`, set in `setup()`, moved by `_update_ball()` | Modes held / flight / carry / loose / dead |
| The director bends its ball to the log | `MatchDirector.gd` `_rest_spot()` (a loose ball goes to MatchSim's `loose_to` and no further; see the comment above `SCRAP_MEN`), `_ball_rest()`, `_log_arrival()` (records where the ball was against the logged spot) | |
| The 3D ball is drawn from the director's | `scripts/ui/match/Oval3D.gd` `sync()` (`director.ball["pos"]`, `director.ball["h"]`), `_roll_ball()`, `_hold_ball()` | Oval3D draws; it holds no ball of its own |

## The CI checks that fail when the two balls disagree

All in the `match_visual` suite (`tests/run_match_visual_tests.gd` runs `tests/test_match_visual.gd`;
PR shard 10 in `tools/ci_shards.txt`, and the long seeded runs in the `match_visual` matrix entry of `.github/workflows/nightly.yml`).

1. **"The ball is at the logged spot when the event is released"** - `tests/test_match_visual.gd` `_full_playback()`.
   At least 99% of releases must have the 3D ball within 3 m (up the ground) of MatchSim's `fp`.
   Measured from `MatchDirector.arrivals` (filled by `_log_arrival()`).
2. **"No release far from the logged spot (worst ... m)"** - `tests/test_match_visual.gd` `_full_playback()`.
   No release more than 15 m from MatchSim's spot.
3. **"No release far from the logged spot on seeds 1-3 either"** - `tests/test_match_visual.gd`
   `_test_tail_seeds()` (worst release from `_worst_release()`).
   This is the one that has gone red: on 29 Nov a chase run-in carried a man 30 m and a release
   landed 16.9 m from its logged spot (fixed by capping the run-in at 8 m, PR #2367, "Fix the five
   nightly test failures", merged 29 Nov 2026 10:49 pm AEDT).
4. **"A ball knocked loose rolls to where MatchSim says it comes to rest, and no further"** -
   `tests/test_match_visual.gd` `_test_contacts()` (its measuring loop checks against `_rest_spot()`
   within 0.3 m). Added by PR #1838, "Loose ball: MatchSim decides where it comes to rest, and the
   replay plays exactly that".
5. **"Every goal and behind is released at the goal line"** - `tests/test_match_visual.gd` `_full_playback()`.
6. **"Playback reaches the end of the log" / "All N events released" / "Events are released in log
   order"** - `tests/test_match_visual.gd` `_full_playback()`, also run per ground by `_test_full_playback()`.

Related pins on the same idea: `tests/test_match_marks.gd` `_test_moves_nobody()` ("the view stops at the end of the
log; so does the match alone"), and `tests/picture_truth.gd` with `tests/test_picture_truth.gd`
(the ball held, flying or loose, never hanging; these check the picture is physical, not that it
matches the log, so they stay useful with one ball).

Each failure of checks 1-4 is the 3D ball being where real football put it and the test demanding
it be where the log said. That is the failure the director is sick of: it punishes the picture for
being football.

## What "done" means

- One ball. The ball the 3D view draws is the ball the match is played with. Where it goes, who
  gets to it and what comes of it decide the play; no event log is written ahead of the ball and
  then acted out.
- The checks above that demand the ball meet a pre-written spot (1-4, and 6 where it assumes a log
  written in advance) are replaced by checks that make sense in footy: the ball moves physically,
  the scoreboard, stats and feed come from what the ball actually did, and the match is still
  repeatable from its seed.
- Coaching still changes the game (Director Bible 2.3, 2.4, 2.9), every club gets the same rules,
  and balance is screened with `tools/balance.sh match 1000` (CLAUDE.md, Verification) because
  this touches the match engine. Balance is the director's to call.
- CI green, with before and after evidence from real runs.

## Before you start

- Read `docs/3D_VIEW_PLAN.md` and the project's decisions log (`decisions/DECISIONS.md` in the
  project files) first.
- Read the Design Bible sections on match day and the visual sim, and search
  `docs/DIRECTOR_BIBLE.md` (2.2-2.9, 2.78). Rulings there that say the view must "marry up to the
  match sim" (quoted in `MatchDirector.gd` above `_rest_spot()` and `SCRAP_MEN`, 17 Nov) point the other way; this 1 Dec order is
  the newer word: the match comes from the ball, not the ball from the match. Report any other
  conflict you find.
- This is a match-engine change: plan it, show the plan, then build it.
