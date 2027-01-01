# Live match commentary: specification and implementation plan

Status: planned 28 Dec 2026. The scripts, the recording list and the skill exist. No voice is recorded and no game code is
written. Lines marked PROPOSAL are the builder's: the director says yes or changes them. Section 9 holds the open choices.

His brief (28 Dec 2026): "live match commentary / I would create a handful of voices on Suno / We will write scripts and
record every players names and numbers 1-50, all names of the stadiums etc / The commentary should react in real time to the
events of the match being played."

Read first: skill `aflcommentary`, `docs/DNA.md`, `docs/specs/todo/footballing-brain/`.

---

## 1. Overview

Three voices call the match you're watching. The caller follows the ball. The stats man speaks in the dead time, with one
number and what it means. The boundary rider reports injuries, milestones and the ladder. Every line they say is true of
this match at the moment it plays.

**One example.** Daicos marks forty out and kicks it. The caller says "Daicos.", "Marks.", then as he comes in, "In he
comes." The ball goes through: "It's a goal!", "Daicos!" The crowd has it for three seconds. The caller gives the margin. The
stats man says "Collingwood.", then "They've barely missed. The usual rate is a bit over half." The ball goes up and he stops.

**What it needs first.** No match can be played today: the old engine was switched off on 10 December, and matches come
back when the footballing brain plays them (work-list row 233, after row 232). The voices must call what the brain's players do, so the
code in phases 3 to 5 starts after row 233. Writing, the voice test and all the recording can go ahead now.

**It reverses an earlier ruling.** Rule 51 of the Director Bible says "no spoken commentary", and it was declined again on
18 October 2026. His 28 December brief replaces that part. The rest of rule 51 stands and is built in here: no constant
announcements, important information equally clear when muted, watch, skip and replay never repeat an event, and nothing
heard ever affects the match.

## 2. The parts

| Part | Job |
|---|---|
| `MatchFacts` | Listens to the brain's events and keeps what a caller would know: score, margin, runs, quarter, who has it, his tally |
| `CommentaryDirector` | Turns an event into candidate lines, checks each is true, picks one, and decides who speaks |
| `CommentaryVoice` | Plays the clips: name then action, no gap, one voice at a time |
| `commentary_lines.json` | Built from the line files: id, voice, mood, slot, trigger, conditions, cooldown, clip lengths |
| Clips | One small file for each line and name, by voice |

It's a queue with priorities, driven by data. Adding a line never needs new code. It follows `CrowdSound`: created by the
match screen, told what the picture has shown, never read back by the match.

## 3. Functional requirements

**Calling the match**

- **FR-001** When the match view shows an event that has a line, the caller shall start speaking within 250 ms of the event
  being shown, or not at all. PROPOSAL on the figure.
- **FR-002** The commentary shall take events only when the picture shows them, never earlier, so it can't give away a goal.
- **FR-003** When a line reaches the front of the queue, the system shall check its conditions again and drop it if any is no longer true.
- **FR-004** When a player is named, the system shall play his surname. Where two players on the ground share it, his full name.
- **FR-005** If a player has no recorded name, the caller shall say his number ("Number twenty-four"). If a club has no
  recorded name, "the home side" or "the visitors".
- **FR-006** The caller shall not judge a kick until it has landed, been marked or scored.
- **FR-007** While the ball moves faster than he can speak, the caller shall skip links and name whoever ends up with it.
- **FR-008** The score and margin spoken shall equal the score on the screen when the line starts.

**Who talks**

- **FR-010** One voice shall speak at a time.
- **FR-011** While the ball is live, only the caller shall speak.
- **FR-012** When a goal is kicked, the crowd shall have 2 to 4 seconds alone after the caller's result. PROPOSAL.
- **FR-013** When play restarts, a stats or boundary line shall end at the next gap between clips. A name shall never be cut.
- **FR-014** Where a player is hurt, the boundary rider shall go ahead of any statistic and say only what the game knows at that moment.
- **FR-015** Where a quarter has ended, the stats man may predict from the quarters so far, and shall refer back to it once
  if the next quarter proves him right or wrong.

**Staying fresh**

- **FR-020** The system shall not repeat a line until every other line in its group has been used. The last matches' lines are remembered in
  the game's settings file, outside the career save, so nothing about the voices can reach a match.
- **FR-021** Opening, occasion and Grand Final lines shall play at most once a match.
- **FR-022** The DNA and Game Plan lines shall play only where the holder's DNA shows in play, or the plan is in use, and shall
  never say one plan or one tier is better.
- **FR-023** Between lines the system shall leave quiet with the crowd under it. It shall not fill every gap.

**Past seasons**

- **FR-034** In a Legacy career, an occasion or finals line shall play only if that season's own fixture and finals format has
  it: Queen's Birthday to 2022, no wildcard before 2026. The caller calls what the match shows, so a ball-up is a ball-up in any year.

**The player's control**

- **FR-030** When the match is skipped, paused or left, all voices shall stop, and no skipped event shall be called later.
- **FR-031** When sound is muted, everything a voice would have told you that matters shall still be on the screen.
- **FR-032** The commentary shall have its own on/off switch in Settings (director, 28 Dec 2026). Off silences the voices and leaves the
  crowd on. The game's one Volume and Mute still cover everything.
- **FR-033** The voices shall speak only while the match runs at 1x (director, 28 Dec 2026). At any faster speed only the crowd is
  heard. Speeding up stops the voices. Back at 1x they start with the next thing that happens and never call what was missed.

## 4. Priorities and timing (PROPOSAL, tuned by ear)

| Level | Lines | Dropped if not started in |
|---|---|---|
| 1 | Siren, goal, final result | 4 s |
| 2 | Behind, big mark, injury, set shot | 4 s |
| 3 | Inside 50, turnover, tackle, clearance | 1.5 s |
| 4 | Possession chain | 0.8 s |
| 5 | Stats, boundary, DNA, Game Plan | 20 s, then re-check |
| 6 | Colour | only in quiet |

A line may cut in only on one at least two levels lower. The crowd drops slightly under a voice and rises for the goal.

## 5. What the brain has to report

The brain's log already names gather, kick, handball, mark, free, hitout, throwup, clearance, tackle, spoil, intercept,
turnover, goal, behind, inside50, rebound50, interchange and end. It's written for tests and never read by the game, so the
match view needs the same events as they're shown. A call also needs:

| Missing | For |
|---|---|
| Set shot starting, with distance and angle | "Will have a shot", the stats man's odds |
| Siren, quarter and time left | Every break, every close finish |
| Contested, pack or leaping mark | "Takes it in the pack" |
| Rushed behind, post, out on the full | The right words for a miss |
| Why a free was paid | "Too high", "holding the ball" |
| Smother, fumble, bounce of the ball while running | Live beats |
| Injury and its stages | The boundary rider |
| Goal under review | "They're having another look" |
| Whether a DNA showed in a play | The DNA lines |
| A player's home town | The town recordings. The game holds none today, so these stay silent until it does |

## 6. Non-functional requirements

- **The match is never touched.** Line choice uses its own random numbers, never the match's or the game's shared ones. The same match with commentary on and off gives the same log, tested.
- **Speed.** PROPOSAL: under 0.2 ms a frame on the Android test phone, measured. Choosing a line makes no new objects each frame.
- **Memory.** Load the two teams' names, the ground and the shared lines while the match loads. Never read the disk mid-match.
- **Size.** Mono Ogg. Estimate for all 9,645 clips: under 100 MB, to be measured on the first real takes. The Android build is one offline
  file with room for it (docs/3D_1_0_RELEASE.md). The itch builds carry no 3D match, so they get no voices.
- **Offline.** No network, no text-to-speech at run time, nothing about the player leaves the phone.
- **Clips are data.** The game loads only the clip names in its own list, never a path from a save file.

## 7. Acceptance criteria

- **AC-001** Given a watched match, when a goal is shown, then the caller's result starts within 250 ms and the name is the goalkicker's.
- **AC-002** Given 200 simulated matches with captions only, when every line is checked against the match, then none states a wrong name, score, margin, quarter or player's tally.
- **AC-003** Given the same seed, when it is played with voices on and off, then the two match logs are identical.
- **AC-004** Given a player with no recorded name, when he marks, then the caller says his number and no clip error is logged.
- **AC-005** Given a stats line is waiting, when a goal changes the fact it states, then it is dropped.
- **AC-006** Given a match is skipped to the end, when the result shows, then no line from the skipped part plays.
- **AC-007** Given a full season watched, when the lines are listed, then no group repeated a line before it was used up.
- **AC-010** Given the match runs at 4x, when a goal is kicked, then no voice plays and the crowd does.
- **AC-011** Given commentary is off and sound is on, when a goal is kicked, then the crowd is heard and no voice plays.
- **AC-008** Given Mute is on, when the match is played, then every score, injury and result is on the screen.
- **AC-009** Given a wildcard, elimination, semi or preliminary final, or the Grand Final, when it opens, then the line names that final and no other.

## 8. Error handling

| Problem | What happens | What the player hears |
|---|---|---|
| Clip missing | Use the number or "the home side". Log once | A complete call |
| Whole voice missing | The other voices carry on | Two voices |
| Line file damaged | Commentary off for the match, logged | Crowd only |
| Event arrives late | Dropped | Nothing |
| Two events at once | Higher level plays, the other is dropped if stale | One call |
| Phone call or app in the background | Stop, clear the queue, resume with the next event | No backlog |

## 9. Open choices for the director

Settled 28 December 2026, in the question box:

- **Watching faster than normal:** "Voices at 1x only". Matches open at 4x, so a coach hears the voices only after choosing 1x.
- **Its own switch:** "Yes, its own switch".

Still open: what to do if Suno's voice changes between takes. Three takes of the same test will show whether it does.

## 10. Recording

| What | Takes | Lines |
|---|---|---|
| Caller: lines, clubs, numbers, counting, today's names | 109 | 3,478 |
| Stats man: all lines and clubs | 15 | 324 |
| Boundary rider: lines, numbers, today's names | 39 | 1,350 |
| Coaches since 1990 | 10 | 348 |
| Cities and towns | 27 | 1,060 |
| Made-up players and towns | 32 | 1,205 |
| Past players | 49 | 1,880 |
| **All** | **281** | **9,645** |

The first three rows are 163 takes and make a complete commentary for today's clubs. Suno caps downloads by the month: 60 on
the thirty dollar plan, 20 on the ten dollar plan. That's three months for the first three rows on the bigger plan and five for
everything, before any retakes. The page lets him stop after any part, and what isn't recorded falls back to the number.

**The main risk.** Suno's speech mode can't lock a voice between takes. The voice test costs three takes and settles it.

## 11. Plan

- [x] Research, skill, scripts, recording list, clip cutter. A take in `takes.json` never changes, so later lines and names can't upset a recording
- [ ] **Phase 1, voice test.** The three test takes for each voice. He judges. A footy fan reads the scripts before the rest is recorded
- [ ] **Phase 2, recording.** Lines first, then names. Cut each take, listen to each clip, mark it off
- [ ] **Phase 3, captions (after row 233).** `MatchFacts`, `CommentaryDirector`, `commentary_lines.json`. Lines show as text in a test view. 200 matches checked for false lines
- [ ] **Phase 4, voices.** `CommentaryVoice`, the Commentary bus, crowd dip, name joins, team names loaded with the match. Measured on the phone
- [ ] **Phase 5, tuning.** He watches real matches and says what's late, wrong or too much. Priorities and gaps tuned by ear
- [ ] Check the stats man's real AFL figures against the brain's matches, and swap in the game's own where they differ

**Tests.** `commentary_facts` (score, runs, tallies against the log), `commentary_lines` (every line has a trigger, a clip and no digits),
`commentary_queue` (levels, expiry, repeats, skip), `commentary_silent` (same match on and off).
