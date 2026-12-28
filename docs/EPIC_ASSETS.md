# Epic and MetaHuman files

MetaHuman is the 3D players' body and is a final decision. This page is only about using it the way
Epic's licence allows: **MetaHuman files, and anything made from them, never sit as raw files in this
public repo.** They live in a private repo and are copied in when you build, test or work.

## What is private

`tools/epic_assets.lock` lists every file (68 today) with its sha256, and pins one commit of the
private repo (`gabebartolo-spec/ard-asset-pipeline`, branch `epic-assets`, same paths as here):

| Files | What they are |
| --- | --- |
| `assets/oval3d/player_mh.glb` | the MetaHuman footballer body (with the clips) |
| `assets/oval3d/crew_mh.glb` | umpire, trainer and runner clothes cut from that body's surface |
| `assets/oval3d/cuts/*.res` (20) | each club's guernsey cut from that body |
| `assets/oval3d/skin/*.png` (6) | MetaHuman skin maps (colour, normal, roughness) for head and body |
| `assets/oval3d/heads/MEL_11, MEL_37, MEL_41` (`.glb` and `_tex.jpg`) | MetaHuman heads (Chandler, Cross) |
| `assets/oval3d/injury_clips.glb`, `assets/oval3d/crowd_set.res` | Mixamo motion (injuries) and Mixamo crowd bodies: Mixamo allows them in a game but not shared as raw files, so they are private too (2026-11-28) |
| `assets/oval3d/sprint_clips.glb`, `assets/oval3d/mobility_clips.glb`, `assets/oval3d/moves_clips.glb`, `assets/oval3d/moves_clips.moves.json` | MoCap Online Mobility 27B Pro motion (the sprint; walk, backward gaits, side-steps, run loop, stand; the starts, stops and turns and their ground paths): its licence allows it in a game but not as raw or extractable files, so private (2026-12-04). The 30 starts, stops and turns were baked again on 2026-12-23: each start's ground path keeps up with his hips to its last frame |
| `assets/oval3d/ball_clips.glb` | the short drop punt and standing handball (Rokoko video mocap, 2026-12-21), the drop punt on the run (solved off film, 2026-12-22) and the set shot snap (read off footage, 2026-12-22; `tools/oval3d/add_film_clip.py`), each of the last two with its left-foot mirror, on the MetaHuman skeleton, private like the body |
| `assets/oval3d/mark_turn_clips.glb`, `assets/oval3d/mark_turn_clips.moves.json` | the mark, turn and handball in one take, read off broadcast footage onto the MetaHuman skeleton, and his path on the ground through it, private like the body (2026-12-22) |
| `assets/oval3d/lead_mark_clips.glb`, `assets/oval3d/lead_mark_clips.moves.json` | a key forward's uncontested mark on the lead (solved off film, 2026-12-23) and its ground path, on the MetaHuman skeleton, private like the body; its ball in his hand is numbers, public (`lead_mark_ball.json`) |
| `assets/oval3d/fend_off_01.glb` | the don't argue, palm to chest, both men (solved off footage, 2026-12-23; `tools/oval3d/film_fend_off.py`), on the MetaHuman skeleton, private like the body. Its times, places, contacts and filmed ball are numbers and public: `assets/oval3d/fend_off_pairs.json` |
| `assets/oval3d/speccy_back.glb` | Kysaiah Pickett's speccy off a man's back, both men (solved off footage, 2026-12-23; `tools/oval3d/film_speccy.py`), on the MetaHuman skeleton, private like the body. Its times, places, contacts and filmed ball are numbers and public: `assets/oval3d/speccy_pairs.json` |
| `assets/oval3d/speccy_over.glb` | Isaac Heeney's speccy over a man's shoulder, both men (solved off footage, 2026-12-24; `tools/oval3d/film_speccy.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/speccy_pairs.json` |
| `assets/oval3d/speccy_shoulder.glb` | Jeremy Howe's speccy with his knee on a man's shoulder and his get-up with the ball, both men in one clip (solved off footage, 2026-12-25; `tools/oval3d/film_speccy.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/speccy_pairs.json` |
| `assets/oval3d/loose_ball_swoop_01.glb` | the swoop on a tapped ball: he lets it bounce at his boots, takes it low in two hands, turns and runs on (solved off footage, 2026-12-24; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its moments, places and the ball's path are numbers and public: `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_leap_tap_01.glb` | the leaping tap-on, both men (solved off footage, 2026-12-24; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_scoop_01.glb`, `loose_ball_run_on_01.glb`, `loose_ball_fumble_01.glb`, `loose_ball_tap_on_01.glb` | four more, one man each: Courtenay Dempsey's one-hand scoop on the run, Alex Neal-Bullen taking the ball over his shoulder in stride, Jason Akermanis fumbling it, chasing it and taking it again in two hands, and Kade Chandler's jumping tap-on over his own head (solved off footage, 2026-12-25; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Their numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_smother_01.glb`, `loose_ball_snap_01.glb`, `loose_ball_wait_01.glb`, `loose_ball_watch_01.glb` | four more: a diving smother, the diver and the kicker; Eddie Betts' 2015 goal, one man, from the ground ball to the snap; and one man waiting at a contest and one watching a high ball in, with no ball of their own (solved off footage, 2026-12-25; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Their numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_ruck_fingertips_01.glb` | a ruck contest at a ball-up, both men: one gets the fingers of his right hand to it and it drops at their feet, the other shoves, reaches and misses (solved off footage, 2026-12-26; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json`. Not the centre-bounce contest, which is `ruck_contest_clips.res` |
| `assets/oval3d/loose_ball_ruck_front_01.glb` | a second ruck contest, both men: hands on each other as it starts, one leaps and taps it away in front of him with the fingers of his right hand, the other goes up and misses (solved off footage, 2026-12-26; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_ruck_throw_in_01.glb` | a boundary throw-in ruck contest, both men: they run to the ball, and one leaps off his left boot and taps it away with his right hand (solved off footage of the 2026 Grand Final, 2026-12-26; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_break_out_01.glb` | a man breaks out of a hold low, picks the ball up in traffic and handballs it, with the man who held him and a third who gets to him (solved off footage of the 2026 Grand Final, 2026-12-27; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/sprint_flat_out_clips.glb` | a flat out sprint without the ball, `sprint_flat_out` as filmed and `sprint_flat_out_stride`, its one-stride loop (solved off footage, 2026-12-24; `tools/oval3d/film_run.py`), on the MetaHuman skeleton, private like the body. Beside the bought sprint, not in its place. Metres and speed are public in `assets/oval3d/film_runs.json` |
| `assets/oval3d/loose_ball_ruck_left_01.glb` | a third ruck contest, both men: arms locked and pushing for two seconds while the ball goes up and comes down, then both leap and one taps it away to his left with the fingers of his right hand (solved off footage of a Collingwood session, 2026-12-26; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_push_off_01.glb` | two men hold each other on the move and one pushes the other off, no ball of their own (solved off footage of the 2026 Grand Final, 2026-12-27; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_block_01.glb` | three men: one knocks the ball on to a teammate and keeps his body between them and the opponent, and the teammate takes it (solved off footage of the 2026 Grand Final, 2026-12-27; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_tackle_spill_01.glb` | Dan Butler's tackle from behind, both men: the ball spills, they go to ground and the tackler gets up (solved off footage, 2026-12-28; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_ruck_tap_run_01.glb` | a ruck contest at a centre throw-up, three men: Brisbane's ruck taps it down and a midfielder takes it on the run and handballs (solved off footage of the 2026 Grand Final, 2026-12-28; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_spin_out_01.glb` | Jack Viney runs out of traffic with the ball, spins all the way round off a man's hand and runs clear, both men (solved off footage, 2026-12-28; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_ruck_grab_kick_01.glb` | Max Gawn in the ruck, two men: he takes the ball in both hands as it falls and kicks it off his right boot (solved off footage, 2026-12-28; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_ruck_grab_snap_01.glb` | Tom Hawkins in the ruck, three men: he wrestles his man, grabs the ball out of the ruck, turns and snaps with a second man closing on him (solved off footage, 2026-12-28; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_hold_kick_01.glb` | two mids at a centre bounce, both men: they hold each other, one breaks away to the ball and kicks it off the ground with his left with the other still on him (solved off footage, 2026-12-27; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/loose_ball_pack_mark_01.glb` | Jeff Farmer's mark over a pack, all four men (solved off footage, 2026-12-26; `tools/oval3d/film_loose_ball.py`), on the MetaHuman skeleton, private like the body. Its numbers are public in the same `assets/oval3d/loose_ball_clips.json` |
| `assets/oval3d/handball_clips.glb` | the jogging handball, solved off footage onto the MetaHuman skeleton (`tools/oval3d/add_film_clip.py`), private like the body (2026-12-23) |
| `assets/oval3d/tackle_clips.glb` | the two chase-down tackles (2026-12-23), the sling, the swing and the drag (2026-12-24), both men of each, solved off film (`tools/oval3d/film_tackle.py`), on the MetaHuman skeleton, private like the body. Their times, places and filmed ball are numbers and public: `assets/oval3d/tackle_pairs.json`, `tackle_ball.json` |
| `assets/oval3d/mark_punt_clips.glb`, `assets/oval3d/mark_punt_clips.moves.json` | the mark and drop punt off the spot in one take and its left-foot mirror, read off footage onto the MetaHuman skeleton, and his path on the ground through it, private like the body (2026-12-22) |
| `assets/oval3d/carry_clips.glb` | the run with the ball, `carry` and `carry_fast`: the pack's jog and sprint (`mobility_clips.glb`, `sprint_clips.glb`; build it again when either changes) with a real ball carrier's head, arms and hands off footage, on the MetaHuman skeleton (2026-12-23); `carry_ball.json` beside it is ours and public |
| `assets/oval3d/ruck_clips.res`, `assets/oval3d/ruck_clips.moves.json` | the ruck contest: the winning jump (a take on the MetaHuman body) and the losing swat (Mixamo), baked with their ground paths: private like the clips they come from (2026-12-05) |
| `assets/oval3d/ruck_contest_clips.res`, `assets/oval3d/ruck_contest_clips.moves.json` | the centre-bounce ruck contest, both men, read off footage (2026-12-23; `tools/oval3d/gaits/bake_ruck_pair.py`), each run-up the end of a MoCap Online start: private like the clips they come from. Loaded; nothing plays it yet |

Their `.import` files stay here (Godot's import settings only). For a clip file they must say `optimizer/enabled` false and
`animation/fps` the file's own rate (the film tools in `tools/oval3d/` write both beside every .glb they save): left alone, Godot drops keys as it imports and a boot was up to 2.5 cm off (`loop_clips` checks the loops).
Two older files are left alone on purpose (measured 2026-12-26): `player_mh.glb` (24 keys a second read at 30, joints up to 112 mm off for
an instant), because its six old tackles have a one-key hop of their own at 1.5 to 1.75 s that gets worse read straight; and
`crew_clips.glb` (up to 12 mm off), because putting it right costs about 6 MB of memory. Measurements we took from the body
(`player_mh_builds.json` joint offsets, `heads/socket.json` neck ring) are numbers, not Epic's art, and
stay public. The Tripo heads, the retired placeholder body and crew, hair, guernsey art and turf are not Epic's
(`tools/epic_guard_allow.txt` says where each came from).

## Working with them

- `tools/epic_assets.sh fetch` copies the pinned files into place (seconds; skips files already right).
  `tools/run_tests.sh` and `tools/export_builds.sh` run it for you; an export refuses to go on without them.
- Access: your own GitHub sign-in (the director's PC), or `EPIC_ASSETS_TOKEN`. A cloud Claude session
  attaches `gabebartolo-spec/ard-asset-pipeline` first. CI passes the repo secret `EPIC_ASSETS_TOKEN`
  (falling back to `MERGE_TOKEN`) through `.github/actions/epic-assets`, in every job that draws 3D.
  The files are never cached or uploaded raw by CI; only built games carry them.
- Changed one (a new guernsey cut, a rebuilt body)? `tools/epic_assets.sh publish "why"` commits the
  working copies to the private repo, pushes and updates the pin; commit `tools/epic_assets.lock`.
  A new Epic-derived file: `tools/epic_assets.sh publish "why" PATH...` also adds it to `assets/oval3d/.gitignore` (or the root one for a path elsewhere).
- `tools/check_epic_files.py` (CI lint job) fails if a pinned path, anything in `cuts/` or `skin/`, a
  MetaHuman-named model, a glb naming MetaHuman parts inside, a byte-for-byte copy of any Epic file this
  repo ever held (`tools/epic_blobs.txt`) or an undeclared model or texture under `assets/oval3d/` is
  committed.

## What Epic's licence says (read 2026-11-23)

[metahuman.com/license](https://www.metahuman.com/license?lang=en-US): "MetaHuman is included as part of
your standard Unreal Engine license, meaning it's free to use for anyone making under $1 million USD in
revenue" and "MetaHumans can be used with any engine or creative software."

The Unreal Engine EULA it points to ([unrealengine.com/eula/unreal](https://www.unrealengine.com/eula/unreal))
is behind a bot check from the cloud, so the text below is Epic's own published PDF of the EULA,
version 18.1 of 2023 ([cdn2.unrealengine.com](https://cdn2.unrealengine.com/unreal-engine-end-user-license-agreement-18-1-a8e14000e547.pdf)).
The live page may have changed since; read it on the PC to confirm. That version also predates
MetaHuman joining the engine licence (2025), so reading MetaHuman as "Licensed Technology" follows
metahuman.com's own words, not a clause that names MetaHuman.

- **Section 3:** "Any Product that you Distribute that incorporates Licensed Technology must incorporate
  the Licensed Technology only in object code and only as an inseparable part of the Product."
  A built game (APK, exe, web pack) is that. A public repo of raw `.glb`/`.png` files is not.
- **Section 4:** "You may only Distribute Licensed Technology (including as modified by you) outside of a
  Product as expressly permitted by this Section 4", and its permissions are only to other Unreal
  licensees (engine code), Examples, and code snippets. So MetaHuman files, and files made from them
  ("as modified by you"), may not be shared raw with the public.
- **Section 3(a)(i):** no royalty for "asset files, such as character models and animations ... that you
  developed using the Engine Code, including in Products that use or rely on other video game engines".
  The Royalty Addendum also never applies under US$1,000,000 gross per product, and its release form
  (unrealengine.com/release) is only for a product that will generate royalty-bearing revenue.
- **Section 3(c):** end users may use it only inside the product, "pursuant to an end user license
  agreement that explicitly disclaims any representations, warranties, conditions, and liabilities related
  to the Licensed Technology".
- **Section 6(a), credits:** "If a Product you develop under this Agreement has credits", it must carry
  "[Product name] uses Unreal® Engine. Unreal® is a trademark or registered trademark of Epic Games, Inc.
  in the United States of America and elsewhere." and "Unreal® Engine, Copyright 1998 – xxxx, Epic Games,
  Inc. All rights reserved." The game has no credits screen today; when it gets one, these lines go in.

Not settled from the cloud: the MetaHuman FAQ answers (they load only in a browser), including its AI
question. Our face fit reads player photos, not MetaHuman files.

## The old copies in git history

**Done 2026-11-26** (main was `6939384` after it; docs/HANDOFF_github_ci.md section 2): the history
rewrite removed the Epic/MetaHuman files from every branch, together with the old ground models. A full
mirror from before is in the private repo `aussierulesdynasties/afl-review-archive`. Steps 4 and 5
below were not done: the GitHub Support request was dropped (the director: don't raise it), and the
lint job still runs `tools/check_epic_files.py` without `--commits`. The steps are kept as the record
and for a future purge.

The director chose the purge on 2026-11-23: every commit since #1722 (2026-11-16) held the files. It
rewrites history and force-pushes main and every branch, which cannot be undone.

1. **Freeze.** Every Claude thread and PC worktree pushes its work (or saves a patch); nobody pushes
   until step 6.
2. **Rewrite:** `tools/epic_purge.sh rewrite WORKDIR` (needs `pip install git-filter-repo`). It clones
   every branch (not GitHub's `refs/pull/*`), strips the blob ids in `tools/epic_blobs.txt` (47 today)
   plus any other version of a pinned file, or of a file in `cuts/` or `skin/`, found on any branch at
   the time (a branch opened since the list was written; it names them for the list), keeps every commit and message, and checks that no
   listed blob is left and that no branch tip changed except by losing an Epic file.
   Every commit id changes, back to the first (filter-repo drops GitHub's signatures on its squash
   merges), but every tree, message, author and date stays. Dry run 2026-11-23 on a copy of all 410
   branches: 43 s; 3,786 commits before and after; no Epic blob left; 214 tips differ from before only
   by the Epic files; the push test refused a branch moved after the clone and left it untouched.
3. **Push:** `tools/epic_purge.sh push WORKDIR`, signed in as a repository admin (main's ruleset lets an
   admin bypass; otherwise switch the rule off for the push). Each branch is pushed with a lease on the
   value it had when cloned, so a branch pushed to since then is refused and listed, never lost. Open
   PRs follow their rewritten branches.
4. **GitHub Support:** the `refs/pull/*` refs are GitHub's and cannot be pushed; the ones from #1722 on
   still point at old commits. Ask Support ("Removing sensitive data from a repository") to dereference
   them and run garbage collection, listing the affected PRs.
5. **CI:** turn on the history check in the lint job (`python3 -I tools/check_epic_files.py --commits
   origin/main..HEAD`, with `fetch-depth: 0`), so a branch that still carries the old history fails.
6. **Every clone starts again:** each PC worktree and cloud thread re-clones (or fetches and rebases its
   own commits onto the new main: trees are identical, only commit ids changed). A stale branch merged
   and pushed would put the files back.

The repo has no forks (checked 2026-11-23).
