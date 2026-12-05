# Awards season: specification and implementation plan

Status: plan only, nothing built (director, 2026-12-05: "plan and research the AFL awards ceremonies / do not
build anything yet"). Interview held 2026-12-05 (game-dev:gamedev + feature-forge). Every decision in section 3
is his answer in the question box. Includes TODO row 223 (the Rising Star sits on the Brownlow count).

His brief (2026-12-05): "a bespoke 'awards season' beat after the conclusion of each home and away season. the
awards should be skippable, but not a throwaway menu item either. each award needs its hero moment, browlow
requires a round by round count that is lightweight and dramatic. do not reinvent the wheel, much of what we
have already can be reworked".

---

## 1. Overview

**Today.** One awards night, opened over the season review after the Grand Final (`SeasonAwards.open`). It
counts the Brownlow round by round, with the Rising Star at the halfway mark and the Coleman named on the
opening card. Then the Golden Fist, the All-Australian team as a list, and your club's best and fairest counted
game by game. Watched live, the Brownlow takes about 7 minutes (216 games x 2 s). The Coaches Award, Coach of
the Year and Norm Smith get no moment at all. Row 223: after "Skip to the result" the Rising Star card sits
between "Brownlow Medal" and "Final count", so the votes read as his.

**New.** Awards season follows the real AFL calendar across three nights, plus the Norm Smith on the dais:

| When | Night | Awards |
|---|---|---|
| The week after Round 24 | AFL Awards night | Coach of the Year, Coaches Award, Golden Fist, Rising Star, Coleman, the All-Australian team (finale) |
| Grand Final week opens | Brownlow night | The Brownlow count, then the medallist on stage |
| Your club's last game is played | Your club's best and fairest night | The club count, game by game, finals included |
| The Grand Final siren | On the dais | The Norm Smith Medal, then the premiership ceremony as now |

**What the player gets.** Each award has its own moment, and the season keeps paying off through September.
The Brownlow is a two-to-three-minute race that stops on the swings, not a seven-minute read-out. Every night
opens by itself and can be skipped from its first frame, with all the results left on one sheet.

**Feature test (design bible).** It serves the coach-as-storyteller intent: your draftee's Brownlow, the
defining moment the bible names ("A player you took with a risky draft pick wins the Brownlow"). It is flavour,
with zero gameplay effect, as rules 20 and 149 require. It reworks the existing night instead of adding a new
system.

## 2. Reused, reworked, new

| Piece | Today | In this plan |
|---|---|---|
| `AwardsCount` (vote record per round) | Built, saved | Reused unchanged. Supplies all three counts' data |
| `AwardsCountView` (the count) | Game by game, Rising Star break | Reworked: rounds at a glance, a slow finish, stops. The break is removed |
| `SeasonAwards` (the night) | One modal over the season review | Split into three nights, each a full-screen occasion page |
| `AwardWinnerVignette` (stage walk-on) | Every single-winner award | Brownlow medallists only (joint winners in turn) |
| `HonoursArt` | Opening card, trophy room | Large art for each short beat |
| `UiKit.count_up`, `reveal`, `Motion` | Built | The short beat's motion. `DUR_MILESTONE` is finally used |
| `CareerTale` medallist story | Brownlow reveal | Kept |
| `CoachOfYear.line` | Coach sheet line | The Coach of the Year beat's context line |
| `Awards.projected_all_australian` (no votes) | Stats projected team | Now the real All-Australian pick |
| `PremiershipCeremony` | GF siren, cup first | Opens after the new Norm Smith beat |
| TODO row V3 (24 gold sparkles) | Unbuilt | Built on the Brownlow reveal |

## 3. Decisions (his answers, 2026-12-05)

1. **Calendar: "Three nights, as real".** AFL Awards night after Round 24, Brownlow night when Grand Final
   week opens, your club's best and fairest once your season ends.
2. **Count pace: "Rounds at a glance, slow finish".** Each round's votes land together, about 3 s a round. The
   last 4 rounds are read game by game, 2 s a game.
3. **Count drama: all four stops.** "A new leader", "He can't be caught", "Your players polling", "Ineligible
   man on top". Each is one line over the board, held about 1.5 s live, with no particles.
4. **Hero beats: "A short beat each".** About 4 to 6 s each: the award's art large, the winner's name big in
   his club's colour, his headline number counting up, and one line of football context. No walk-on and no
   sparkles. The Brownlow medallist keeps the walk-on and the 24 gold sparkles.
5. **Brownlow tie: "Share it, as real".** Every eligible player level on top is a medallist.
6. **Eligibility: "Home-and-away only, as real".** Only a sanction from a home-and-away game makes a player
   ineligible. His existing rule that any MRO sanction counts, not only a suspension, stands
   (`GameState.gd:9023`, "User rule").
7. **Sealed votes: "Average game only".** The All-Australian team and the Rising Star are picked on
   home-and-away average game (`CoachReport.influence` per game), never on Brownlow votes.
8. **AA captain: "Best average game in the team".** Captain: the best average game in the 23. Vice-captain:
   the next best. Nobody's place changes.
9. **Norm Smith: "After the Grand Final, before the cup".**
10. **Golden Fist: "AFL Awards night, home-and-away only".** It stops counting finals.

Unchanged rulings that bind this plan: 5.121 (marquee counts, no countdown for the coaches' votes or the
Coleman); 8.79 and 8.28 (counts use only recorded votes, never rebuilt ones; resume keeps place); 3.57 (Watch,
Pause, Resume, Next round, Skip round, Skip all); 5.119 (Brownlow sealed until the count); style guide: skip from
the first frame, a celebration plays once, particles only for the premiership streamers and the Brownlow
sparkles, headless runs see the final frame.

## 4. How each night plays (the player's view)

### 4.1 Arrival, skipping and replay (all nights)
- A night opens by itself, full screen in the occasion style (style guide 4.7: club wash, big display type,
  large honours art, one beat at a time, building to a final frame). It opens the first time the hub opens in
  its week, or straight after the match for your club's best and fairest. It is not a hub button you might miss.
- Until it has been seen or skipped, the hub's first action reads its name ("AFL Awards night").
- **Continue** goes to the next beat. A **tap anywhere else** puts the current beat at its final frame.
  **Skip the night** is there from the first frame and leads to the night's **results sheet**: one still page
  with every winner and the team, so a skip loses no information. **Android Back** leaves at any time and keeps
  the place. The night resumes there next time, and the hub action stays.
- Playing on past the week without opening it counts as skipped. Its results then appear in Stats > Awards as
  usual.
- **Replay** for every night: Stats > Awards and the season review ("Replay awards" opens a short list of that
  season's nights). A replay starts from the first beat and changes nothing.
- Vignettes off: the Brownlow reveal shows the medallist without the stage. Reduced motion and headless runs:
  each beat opens on its final frame.

### 4.2 The short beat (every award except the Brownlow and the All-Australian team)
A beat reaches its final frame in about 4 s and waits for Continue:
1. The award's art lands large (0.0 s), with the award's name under it.
2. The winner's name in the display cut, in his club's ink (about 1.0 s), with his club under it.
3. His headline number counts up (about 1.4 to 2.3 s, `DUR_MILESTONE`).
4. One line of football context (about 2.8 s).

| Award | Headline number | Context line (from stored facts only) |
|---|---|---|
| Coach of the Year | His home-and-away record ("16-7") | `CoachOfYear.line`, the "why he won it" already written |
| Coaches Award | Coaches' votes ("112 votes") | "Top of the coaches' votes in N of 24 rounds" only if the record holds it; else his games |
| Golden Fist | His lockdown or intercept count | `Awards.golden_fist_line` |
| Rising Star | Average game, as a whole number | "Nominated in Round N, aged N" (from `rising_star_noms`) |
| Coleman | Goals ("83 goals") | "In N games". "A league record" only when `records` says so |
| Norm Smith | His disposals or goals that day | His stat line from `Awards.norm_smith` |

When the winner is one of your players, his name reads in your club's colour, and the line ends with
"One of ours." No particles.

### 4.3 AFL Awards night (the week after Round 24)
The order is Coach of the Year, Coaches Award, Golden Fist, Rising Star, Coleman, then the **All-Australian
unveiling** as the finale:
- A team sheet in four lines, each landing as one beat (about 1.2 s): Defence (6), Midfield and ruck (6),
  Forwards (6), Interchange (5). That is 23, as ruled (2.18). Each name is in his club's ink, and yours are
  bold.
- The final frame names the captain and vice-captain ("Captain: Rowell, Gold Coast · Vice-captain: Dawson,
  Adelaide") and "3 of ours selected".
- An award with no winner that year (era rules: no Rising Star before 1993, no Coaches Award before 2003; a
  Golden Fist with no eligible defender) is left out, not shown empty.

### 4.4 Brownlow night (Grand Final week)
- **Opening card:** the medal art and "The umpires' votes, sealed since Round 1, read round by round." The
  Coleman line and the Rising Star break are gone; both had their moment on AFL Awards night. That ends row
  223 for good.
- **Rounds 1 to 20, at a glance:** each round lands as one beat (3 s live). The board's top 10 re-sorts, with
  rows sliding to their new places (about 0.35 s) and "+3", "+2" or "+1" beside each gain. Under the board, one
  line for your club: "Ours: Smith 2, Jones 1", or nothing.
- **Rounds 21 to 24, the run home:** read game by game as today (2 s a game), with the latest game's three
  votes shown above the board.
- **Stops**, one line over the board, held 1.5 s live (Next round shows the line without the hold):
  - *A new leader:* the board's outright top changes to a different player: "Daicos hits the front." A level
    top does not stop.
  - *He can't be caught:* after a read, the eligible outright leader's total is higher than every other
    eligible player's total plus 3 x the games his club has left to read. Shown once: "Rowell can't be
    caught." The rest is still read. Worked example: after Round 22 of 24, Rowell 36, Daicos 29, everyone
    else 27 or under, each club with 2 games left. Daicos can reach 29 + 6 = 35, under 36, so the count
    stops. Had Daicos been on 30, he could reach 36 and share the medal, so it would not stop yet.
  - *Your players polling:* any of yours polls. Once per round at a glance and once per game in the run
    home: "3 votes: Smith (ours)".
  - *Ineligible man on top:* an ineligible player reaches the top, outright or level, for the first time.
    Once per player: "Smith leads, but he can't win it."
  - When several fire on one beat they play in this order: ineligible, can't be caught, new leader, yours.
- **Live length:** 20 rounds x 3 s + 36 games x 2 s = 132 s, plus about 20 to 30 stops x 1.5 s. Estimate
  2.5 to 3 minutes, to be measured at build over 20 seeded seasons and reported. Next round, Skip round and
  Skip to the result work as now. Skip to the result shows "Final count" and the board alone.
- **The reveal:** "Final count", then Reveal: the medallist walks on stage (`AwardWinnerVignette`) and the 24
  gold sparkles play once (row V3). His name, "N votes" and the medallist story (`CareerTale`) follow. Joint
  medallists walk on in turn, A to Z, under "Joint medallists", and the sparkles play once, after the last.
  An ineligible top poller is named under the board: "Most votes: Smith, 31 (ineligible)."

### 4.5 Your club's best and fairest night (after your last game)
- It opens after the match that ends your season: an elimination, the Grand Final, or Round 24 if you missed
  the finals. When you missed the finals it opens after AFL Awards night that same week, never before it.
- It is today's club count: game by game, finals included, 5-4-3-2-1, with your club's medal name
  (`BestAndFairest.award_name`). It gets the same stops as the Brownlow, except the two that are
  Brownlow-only: *a new leader* and *can't be caught* apply; *ineligible* does not.
- The reveal is the short beat for the winner, with his number in votes, then the top three.
- No night when you have no club when your season ends (sacked).

### 4.6 The Norm Smith on the dais
- At the Grand Final siren, the Norm Smith short beat plays first. Then the premiership ceremony plays exactly
  as now (its final frame already lists the Norm Smith as a fact). This applies on both paths: the match you
  watch (`MatchScene`) and a Grand Final simmed from the hub (`HubScene`).
- The beat obeys the ceremony's own skip rule: Continue and Back leave the beat into the ceremony, and a tap
  jumps to its final frame.

## 5. Functional requirements (EARS)

**Calendar and data**
- FR-01: When the week after the last home-and-away round opens, the system shall settle the home-and-away
  awards once: Brownlow (sealed), Coleman, Coaches Award, Rising Star, Golden Fist, All-Australian team with
  captain and vice-captain. Coach of the Year is already settled that week.
- FR-02: The system shall pick the All-Australian team and the Rising Star on home-and-away average game only,
  never on Brownlow votes (decision 7).
- FR-03: The system shall pick the Golden Fist from home-and-away games only (decision 10).
- FR-04: When a player is sanctioned for a final, the system shall not make him Brownlow-ineligible
  (decision 6).
- FR-05: When two or more eligible players are level on top of the Brownlow, the system shall make each of
  them a medallist, in the season's awards, the honour roll, the trophy room and the almanac (decision 5).
- FR-06: The system shall keep the Brownlow results sealed (the Stats page, news, the hub) until Brownlow night
  has been seen or skipped, or Grand Final week has passed.
- FR-07: When the season closes after the Grand Final, the system shall add the Norm Smith, your club's best
  and fairest, the records and the honour roll as today, reading the home-and-away awards already settled.

**Nights**
- FR-08: When a night's moment arrives, the system shall open that night by itself once (section 4.1).
- FR-09: While a night is unseen and unskipped, the hub's first action shall name it.
- FR-10: When the coach taps Skip the night, Continue or Back on any beat, including its first frame, the
  system shall act at once, and Skip shall lead to the results sheet.
- FR-11: When the coach leaves a night part way, the system shall keep its place in the save and resume there.
- FR-12: When the coach replays a night, the system shall start it from the first beat and change nothing.

**The Brownlow count**
- FR-13: While watched live, the count shall land Rounds 1 to (rounds - 4) one round per beat, and read the
  last 4 rounds game by game.
- FR-14: When a read changes the board as section 4.4 defines, the count shall show that stop once.
- FR-15: The count shall show only votes read so far and shall end on the stored winner(s).
- FR-16: When the winners are revealed, the system shall play the 24 gold sparkles once, and nowhere else on
  any night.

## 6. Non-functional requirements
- **Phone first:** every page at 390 x 844 portrait, controls 48 px or more, words whole, no scrolling on a
  beat. The results sheet may scroll.
- **Timing:** a short beat still by 4 s; the All-Australian finale about 6 s; the Brownlow live 2.5 to 3
  minutes (measured, section 4.4). Every tap answers within one frame. A night opens in under 0.5 s on the
  reference phone (the count's board redraw stays 10 rows; no full-page rebuild per game).
- **Saves:** old saves load. A save already in the finals when this ships finishes that season the old way
  (one night after the Grand Final), and the next season uses the new calendar. Every new save key has a
  default. A W7 lifecycle review is needed (save schema, season close, a shared award rule).
- **Zero gameplay effect.** Nothing on a night reads into a match or the season. Picking the All-Australian
  team and the Rising Star differently changes honours counts (`p["honours"]`), which `CoachPathway` reads
  (`CoachPathway.gd:92`, `:127`). This is disclosed here, and the review checks it. It is not a match-engine
  change, so no balance run is needed.
- **Copy:** the senior coach's voice (style guide 5.1), no engine words, checked by `CopyRules`.

## 7. Acceptance criteria (Given / When / Then)
- **AC-01 (calendar):** Given a new career, when Round 24 is played and the next week opens, then AFL Awards
  night opens by itself, and the Brownlow is not shown anywhere.
- **AC-02 (same winners):** Given a seeded season, when its awards are settled after Round 24, then the
  Brownlow medallist(s), Coleman and Coaches Award are the same as the old close-of-season result for the same
  seed. The All-Australian team, Rising Star and Golden Fist follow decisions 7 and 10.
- **AC-03 (sealed):** Given AFL Awards night has been seen, when the coach opens Stats > Awards during the
  finals, then the Brownlow board still reads as sealed.
- **AC-04 (Brownlow pace):** Given a 24-round season with motion on, when Watch runs to the end, then Rounds
  1 to 20 land one round per beat, Rounds 21 to 24 game by game, and the total time is reported.
- **AC-05 (can't be caught):** Given the worked example in 4.4, when Round 22 is read, then "Rowell can't be
  caught" shows once. Given Daicos on 30 instead, then it does not show.
- **AC-06 (joint):** Given two eligible players level on top, when the reveal plays, then both walk on, the
  sparkles play once, and the honour roll lists both.
- **AC-07 (eligibility):** Given the vote leader is sanctioned in a semi-final only, when Brownlow night
  reveals, then he wins.
- **AC-08 (skip from the first frame):** Given any night at its first frame, when the coach really taps Skip
  the night at its screen position, then the results sheet opens and lists every winner.
- **AC-09 (Back keeps place):** Given the Brownlow at Round 12, when the coach presses Back and opens the
  hub's "Brownlow night", then the count resumes at Round 12.
- **AC-10 (row 223):** Given Skip to the result is tapped at Round 3, then no Rising Star appears between the
  heading and the board (the 390 px capture shows the Brownlow heading, "Final count", then the board).
- **AC-11 (club night):** Given your club is knocked out in an elimination final, when that week's match ends,
  then your best-and-fairest night opens, counting that final.
- **AC-12 (Norm Smith):** Given a watched Grand Final, when the siren goes, then the Norm Smith beat plays,
  then the premiership ceremony, each skippable from its first frame.
- **AC-13 (old save):** Given a save from before this change, loaded in finals week 2, when the Grand Final is
  played, then the old one-night presentation runs and the next season uses the three nights.
- **AC-14 (every mode):** Given each start (career, challenge, Forge club, legacy era), when a season reaches
  Round 24, then the nights follow, with era-absent awards left out.

## 8. Error handling

| Condition | What the coach sees |
|---|---|
| The vote record does not cover the whole season (older save, `AwardsCount.complete` false) | Brownlow night keeps the winner-by-winner reveal (rule 8.79): no count is ever rebuilt from totals |
| An award has no winner that year (era rule, nobody eligible) | The award is left out of the night |
| Every eligible player ineligible or no votes (impossible in play; guarded) | "No medal awarded this year." on the reveal |
| The app is closed mid-night | Resumes at the saved place, never re-awarding |
| A night's week is passed without opening it | Counted as skipped; replayable; results in Stats |
| No club (sacked) when your season ends | No best-and-fairest night; the league nights still run |
| Vignettes off | The Brownlow reveal without the stage |
| A missing honours art id (Coach of the Year, Golden Fist, Norm Smith: none in `assets/honours/honours.json`) | The award's name stands in until the art lands (rule 118) |

## 9. Implementation plan

Each phase is one PR. Phases that change a look wait for his look (CLAUDE.md rule 1, "Look gate stays"),
proven by 390 px captures of the real screens. Phases with no look change merge on green. Suites are run
locally before every push (`tools/run_tests.sh <suite>`).

### Phase 0: row 223, now (look gate)
- [ ] `AwardsCountView.render()` (`:268-273`): after Skip to the result, draw the board under "Final count"
      first, then the Rising Star card under its own "Rising Star" heading.
- [ ] Update `_test_skip_before_the_break` (`tests/run_awards_count_tests.gd:314`): the card comes after the
      board, under its own heading.
- [ ] Before/after captures at 390 px with `tools/visual/capture_awards_count.gd` (the skip-before-break shot).
- [ ] Phase 3 later removes the break altogether. This phase fixes the bug he hit now. Closes row 223.

### Phase 1: the calendar and the award rules (no look change; W7)
- [ ] `GameState`: new `_settle_home_and_away_awards()` run the week `season.is_regular_done()` first holds,
      beside `_award_coach_of_year()` (`:8350`). It writes `season_awards` with `"stage": "home_and_away"`.
      `_close_season_awards()` (`:8526`) keys off `stage != "closed"`, not `year` (`:8369-8370`). It adds the
      Norm Smith and club best and fairest, then records, honours and the honour roll as today.
- [ ] `Awards.season_awards`: `brownlow_winners` (every eligible player level on top). Keep `brownlow_winner`
      as the first of them for old readers. Readers to update: `Almanac.gd`, `GameState.gd` (5),
      `HubScene.gd`, `SeasonAwards.gd`, `SeasonReviewScene.gd` (4), `StatsAwards.gd`, and the honour roll's
      `brownlow` array. Also check `Achievements` and `CareerTale` for a single winner.
- [ ] `Awards._all_australian(..., use_votes=false)` for the real team, and `captain` and `vice` flags by
      average game. The Rising Star nominees are ranked by average game (`Awards.gd:350-360`). Golden Fist from
      the book at the end of home-and-away.
- [ ] Eligibility: add a case only for a home-and-away match (`GameState.gd:9023-9031`, `last_phase ==
      "regular"`).
- [ ] Save: `season_awards.stage`, `season_awards.nights` (`{afl_awards, brownlow, club_bf}`: seen and place),
      `season_awards.calendar` (absent = the old one-night path). Defaults on load (`:1165`, `:1461`).
- [ ] Sealed: `StatsAwards` and the hub hide the Brownlow until `nights.brownlow` is seen or Grand Final week
      has passed.
- [ ] Until Phases 2 to 4 land, the existing night after the Grand Final presents the new fields (joint
      winners named, captain marked).
- [ ] Tests: `tests/test_awards.gd` (no-votes team, captain, Rising Star by average, joint medal, finals
      sanction, Golden Fist home-and-away), `tests/test_save.gd` (old save mid-finals), same-seed winners
      (AC-02). Write the W7 review packet (`afl-lifecycle-review`).

### Phase 2: AFL Awards night (look gate)
- [ ] New route `awards_night` (`Router.gd`) and `scenes/AwardsNightScene.tscn`: a full-screen occasion page
      reusing `ClubBackdrop`, `UiKit` type and motion, and `SkipTap`.
- [ ] `AwardBeat.gd`: the short beat (section 4.2), shared by every night and the Norm Smith.
- [ ] The All-Australian unveiling by line, with captain and vice-captain (4.3), and the results sheet.
- [ ] Hub: the first action names an unseen night, and the night opens by itself on the hub's first arrival
      that week (`HubScene.gd:2054-2060`). Back via `Router.handle_back`.
- [ ] Honours art for Coach of the Year and Golden Fist: Blender honours set, one framing, one light
      (style guide 7.3). The name stands in until then.
- [ ] Tests: real taps at 390 x 844 (first-frame Skip, Continue, tap-to-end, Back keeps place), every mode
      (AC-14), era-absent awards. Captures: each beat's final frame, the AA finale, the results sheet.

### Phase 3: Brownlow night (look gate; closes row V3)
- [ ] `AwardsCountView`: rounds-at-a-glance pacing (`ROUND_BEAT := 3.0`, `SLOW_ROUNDS := 4`), board rows that
      slide to new places, the "Ours" line, the four stops (`STOP_HOLD := 1.5`) with section 4.4's rules.
      Remove the Rising Star break and the Coleman opening line.
- [ ] `SeasonAwards` becomes the Brownlow night alone: opening card, count, reveal. The joint reveal walks
      each medallist on in turn. Add the 24 gold sparkles once (V3).
- [ ] Arrival: the hub's first arrival in Grand Final week.
- [ ] Tests: rework `tests/run_awards_count_tests.gd` (the break tests go; pace, stops, joint, eligibility in),
      `tests/award_count_fixture.gd` (a can't-be-caught case and a level finish), `tests/run_back_nav_tests.gd`
      (`:436-460`). Measure the live length over 20 seeded seasons, and the number of stops of each kind.
- [ ] Clip at game speed for his look (the count is motion, so stills are not enough).

### Phase 4: your club's night and the Norm Smith (look gate)
- [ ] The club best-and-fairest count moves to its own night after your last game (4.5), with the Brownlow's
      stops minus the ineligible one, and a short-beat reveal.
- [ ] Norm Smith beat before `PremiershipCeremony.open` in `MatchScene.gd:4687` and `HubScene.gd:2511`.
- [ ] The season review no longer opens a night (except an old-calendar season). "Replay awards" lists the
      season's nights. Update `tests/run_ui_motion_tests.gd` `_test_review_waits_for_awards` (`:880-907`).
- [ ] Tests and captures as in Phase 2. Clip of the dais to the cup.

### Phase 5: records
- [ ] `docs/systems/STATS_AND_AWARDS.md` (awards night section), `docs/DIRECTOR_BIBLE.md`: record his 10
      answers as rulings, and mark stale text (Q23 and item 84 call the round-by-round count unassigned; 5.121's
      "Rising Star within the Brownlow ceremony" is now AFL Awards night).
- [ ] `docs/TODO.md`: a row for this feature with each phase's finish line; close 223 and V3 when their phases
      land.

## 10. Out of scope
- Mark and Goal of the Year, the AFLPA MVP, the Jim Stynes award, red carpets, speeches as text.
- A betting favourite or media predictor: no fake suspense (rule 20).
- New figure motion: the walk-on is the existing vignette. Any new body motion comes from packs or mocap,
  never hand-keyed.
- The Blender awards-stage plate (row 6.42, on hold).
- The 3D match view. Nights are 2D occasion pages.

## 11. Risks
- **Repeat fatigue** (rule 149: "routine repeats avoid lengthy ceremony"): three nights every season. Each
  opens on a skippable first frame, and the Brownlow is under 3 minutes live. The stop counts are measured in
  Phase 3. If a season gives many leader changes, the numbers go to him, not a new rule.
- **Same-seed check:** a season's Brownlow, Coleman and Coaches Award must not move when they are settled
  earlier. AC-02 pins it.
- **Honours knock-on:** a different All-Australian team changes `p["honours"]` counts, read by `CoachPathway`.
  W7 checks it.
