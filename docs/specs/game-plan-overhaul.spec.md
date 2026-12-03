# Game plan overhaul: specification

Status: approved by the director 2026-12-03. Interview held 2026-12-03 (feature-forge). Every
decision below is his answer in the question box; section 15 lists the gaps the spec filled, each
of which he checked.
A roadmap is context, not authorisation: nothing here is built until a row is assigned.

His words that started it (2026-12-03): "its a big change, but i feel in my gut its the right call".
"both strategies are viable, depdning on the strengths of your roster".

---

## 1. Overview

**Today.** A coach picks one plan from five (Balanced, Attack Corridor, High Press, Win Contest,
Controlled Tempo). Each is a handful of flat match multipliers, the plans beat each other by a
written triangle, and the last attempt at a custom plan "had seven strengths with no measurable
effect" (TODO row 158: "for now, its important we make sure the gameplans we have actually fucking
work").

**New.** Footy is split into four parts, each with two styles and no middle option:

| Part | Style one | Style two |
|---|---|---|
| How we win the ball | Contest | Turnover |
| How we move the ball | Controlled | Corridor |
| Forward 50 | Tall-small | Territory |
| How we defend | Zone | Man-on-man |

Every coach has a philosophy (plan A: one style per part), a plan B his side is "somewhat"
competent at, and a stubbornness that decides how likely he is to leave plan A. Players learn the
styles they play under (game plan affinity), and that feeds the side's Team Chemistry. The six
Football DNA synergies go: the styles now do their job.

**What the player gets.**
- "You know a Chris Fagan team is going to play like a Chris Fagan team", so you can plan for it.
- Half time is "the major reset": the second half can play out completely differently.
- You build a list for a style, and trade for players who know it.
- Both styles of every part work, depending on the list. Every club gets every option, and no
  option is better on the scoreboard.

**Feature test (design bible).** Agency: you choose four styles and reset them at half time.
Deep sim: styles meet on the ground, and the counters come out of play, not a table. Structural
calls change the 3D picture greatly (ruling 2.3). Risks: too much to take in on a phone, and
styles that don't keep their promise (the row 158 lesson). Every style must make a measurable
difference (section 11).

---

## 2. The eight styles

Where a style uses the director's words, they are quoted. Upsides and costs are what he picked.
How big each one is gets settled later by balance runs, and balance is his call.

### How we win the ball

**Contest** ("contested ball, stoppages, ruck contests, clearances"). "If we win contest we are
setup well to move the ball, but if we lose the contest we can be exposed in defence".
- "Key forwards and leading forwards wait deep in attack, and lead to different spots if their
  team wins the contest up the ground, trying to split the defence up and create avenues where a
  mark or contest inside 50 can occur".
- "Wingmen hover tighter nearer the contest and ruck contests, compressing the space around the
  contest to try to trap the ball in".
- Half-forwards "shouldnt run into the contest, they should hover nearby waiting to help move the
  ball or apply pressure".
- "Backline players defend slightly further up the ground ... to squash the ground"; they "should
  just defend grass/their man around 60-80 from defensive goals".
- Upside: more contested ball and clearances.
- Cost: the backs "can be exposed badly on turnover (this is where defender leg speed pays
  dividends, as they have to sprint back HARD to make up the space they gave up in order to squash the ground)".
- Spare: may name a loose man (Defensive set-up), as today.

**Turnover** ("forced opponent errors, intercept marks, tackles").
- "Almost always have a spare man in defence who attempts to read the play and cut off opponent
  attacks".
- "Content to lose the initial contest/clearance from a ruck contest, hedging their bets that they
  can win the next contest after that/win an intercept".
- "In a ruck contest, turnover team midfielders take defensive positions, their ball movement will
  often spread laterally from a contest before they go forward (they want to clear the pressure
  zone that the contest team has set up, before they move forward)".
- "Turnover teams defend space more than men, they are like a poised cobra, waiting to strike, the
  second the ball is in their hands they leap forward into attack".
- Upside: more intercepts, forced errors and scores from turnover.
- Cost: "lowering their chances of winning contest, so if they fail to win it on turnover they have
  opened themselves up to risk without reward".
- Spare: always plays a loose man: the one named in Defensive set-up, else the best interceptor.

### How we move the ball

**Controlled** ("switches, boundary play, kick-mark").
- Upside: fewer turnovers and clangers; keeps the ball (as today's Controlled Tempo).
- Cost: slower, less ground per possession (as today).

**Corridor** ("play on at all costs, long kicks down the centre of the ground to contests, run and
carry").
- Upside: more ground and more goals, faster (as today's Attack Corridor).
- Cost: more clangers, and exposed when it turns over (as today).

### Forward 50

**Tall-small** ("kick to your big men, let the small forwards feast on the crumbs").
- Upside: more marks and set shots inside 50, plus goals off the crumbs when the talls bring it
  to ground.
- Costs: rebound when the talls lose; long entries turn over more; fewer forward stoppages.

**Territory** ("lock the ball in, repeat entries, prssure pressure pressure, scores from f50
stoppage").
- Upside: more repeat entries, forward-half turnovers and scores from forward-50 stoppages.
- Costs: exposed over the top; legs; scrappier shots.

### How we defend

**Zone.** Defenders hold space, not a man.
- Upside: more intercepts of long kicks into their forward 50; the middle is hard to move through.
- Costs: quick switches beat it; "the zone breaks down" (a forward who stays deep gets a mismatch,
  e.g. their key forward on your small defender); legs.

**Man-on-man.** Every defender minds one forward ("man on man defences can still employ a spare").
- Upside: their best forwards get fewer easy marks on the lead; contests are one against one.
- Costs: decoy leads drag minders away and open space; no help when beaten; needs matching
  defenders (a slow or small defender on a quick or tall forward is exposed).

### How styles meet
"On the ground only": there is no counter table. One side's styles meet the other's in play, and
the result comes out of the play. For example, Tall-small's long entries run into Zone's
intercepts, and Controlled's switches find the side of the ground the zone isn't covering.

---

## 3. What goes, what stays

**Goes:**
- Balanced (no middle option).
- High Press: there is no team-wide press. Pressure lives in Territory.
- The written counter triangle.
- The calls "Throw numbers at it" and "Slow it down" (no card ever offered them).
- Made-up coaches.
- The Strategic coach types (Defence and System, Territory and Attack, Contest and Clearance,
  Possession and Control). Plan A and plan B do their job (section 15).
- The six synergies (Engine room, Tall-small forward line, Intercept wall, Lockdown unit, Supply
  line, Running machine), and everything built on them: the team-sheet synergy guide and
  "Complete synergy", "Synergies within reach" on player sheets, the Unicorn's synergy slot, AI
  training aimed at synergy DNA, the synergy lines in the coach report and match notes, and the
  ladder target for synergy counts.

**Stays:**
- Moment calls as short calls on top of the styles: Stack the centre bounce, Flood behind the
  ball, Push numbers forward, tag a hot forward.
- The loose man and Defensive set-up.
- Play-through, pep talks and the tag at the other breaks.
- The appointment interview.
- The Philosophical archetypes: they affect your relationships with players, staff and
  journalists, and how people see you and speak to you.
- Football DNA: each player's own DNA still does its own thing.
- The Unicorn: still plays forward, midfield and back.
- Pre-season drilling levels.
- Match-day styles.

---

## 4. Coaches

- Every coach has a **philosophy**: plan A and plan B (one style per part each) and a
  **stubbornness**. Before a match you see the rival coach's philosophy, so you can plan for it.
- **Real coaches** get their real style, plan B and stubbornness from research. "Simon Goodwin
  rarely ever adapts his game plan, Chris Scott does almost every game". This applies to every
  era a career can start in.
- **All other coaches are former players**: "All coaches should be former players ... players
  would coach the way they played."
  - Plan A comes from his own game.
  - Plan B comes from the system he played under most (his highest affinity).
  - His stubbornness comes from both his career and his temperament:
    - Career: few systems makes him stubborn; many makes him adaptable.
    - Temperament: Clubman, Professional and Leader lean stubborn. Mercurial and Mercenary lean
      adaptable. Competitor, Fiery and Quiet achiever sit in between.
- **Your coach.** You pick plan A and plan B outright in the appointment interview.
- **Match-day styles stay beside stubbornness** (balanced, stubborn, reactive, gambler, cautious).
  The styles still set when a coach shuts up shop, chases or pulls his loose man during quarters.
- **At the trade table and in contracts** (his ticks):
  - A stubborn coach pays for system players, moves on misfits and holds his list. An adaptable
    coach does the opposite.
  - Gambler trades big. Cautious plays it safe. Reactive chases the fix (he goes after the line
    that let him down). Stubborn backs his own.

### Half time
- The styles are set before the bounce. During a match they change only at half time, and both
  coaches can change them there. Quarter time and three-quarter time keep the other calls.
- Plan A is known "well", plan B "partly", and anything else "barely". These are today's drilling
  levels, kept per style, and drilling still moves them.
- A rival coach decides at half time from what he has seen in the first half, never from your
  plans (no psychic AI). His stubbornness sets how likely he is to leave plan A. Plan B is what
  "may allow them to match up better on teams which beat their plan A".

---

## 5. Players: game plan affinity

- Each player has an affinity for each of the eight styles, and it grows as he plays under that
  style. He plays better in the styles he knows, and goes through "an adjustment period as they
  learn a system that differs from the one they are used to". Knowing 2 of a club's 4 styles
  means half the adjustment.
- It shows in both places: in his own game, and in the side's grip on the style (Team Chemistry,
  section 6).
- Trades: "teams will value players who already know their game plan, players will prefer to be
  traded to teams who play the way they know how to play". The same applies in free agency.
- **List fit.** Whether a list suits a style reads its ratings plus its players' affinity and the
  Team Chemistry.
- At career start, a real player's affinity comes from the real coaches he played under.

---

## 6. Team Chemistry: one meter, each part counted once

Team Chemistry already exists (row 125: players who play together get better; new arrivals take
time to gel; it is the meter above the oval). It now takes in:
- the selected side's affinity for the styles being played;
- how settled the list is (the existing new-arrivals system);
- culture (the club's Togetherness);
- factions in the playing list and among the coaches.

"One meter, counted once": every source works only through chemistry, never on top of it. On
match day, Togetherness no longer changes stoppage wins by itself, and a faction's pull on its
members' morale reaches the match only through chemistry. The chemistry sheet shows each source.
Chemistry is separate from drilling levels ("theyre seperate").

---

## 7. Weather (ruling 2.37)

"contested footy is better in the wet as it's less precise; in dry weather ball handling is easier
and it's easier to mark the ball". Applied to the styles, as directions only (sizes come from
balance runs):
- **Wet:** Contest and Territory go up. Tall-small, Controlled, Corridor and Turnover's
  intercept marking go down.
- **Dry:** the marking styles (Tall-small, Controlled, Zone's intercepts) are easier.
- **Hot:** the styles with a "legs" cost (Territory, Zone) tire faster, and so does Corridor's
  run and carry.
- **Windy:** long kicking (Tall-small entries, Corridor's long kicks down the centre) goes down,
  and Controlled's short kicks hold up (as today).

---

## 8. On the 3D ground (ruling 2.3)

Each style is drawn as its shape, so a style you pick is a style you can see. Section 2 gives the
shapes, in the director's words where he described them:
- Contest: forwards deep, wings tight, half-forwards hovering, backs 60-80 m out.
- Turnover: the spare reading the play, mids goal side at ruck contests, the ball spreading wide
  before it goes forward.
- Controlled: width and the boundary.
- Corridor: lanes down the middle.
- Tall-small: talls deep, smalls at the fall of the ball.
- Territory: the whole side pushed into the forward half.
- Zone: a spaced grid.
- Man-on-man: each defender at his forward's shoulder.

This work waits until ticket 201 (the 3D view's team shapes) lands. Until then, nobody touches
MatchDirector.gd or MatchSim.gd for it. Any change to how it looks waits for the director's look
gate.

---

## 9. Screens (phone, portrait first)

- **Game plan screen.** Four rows, each with two buttons, on one screen with no scrolling. Each
  style shows its upside, downside, size and odds in football words and percentages, never which
  is better (ruling 2.54). Plan A and plan B are one tap each.
- **Rival read (before the match).** Their coach's plan A, plan B and stubbornness, in words.
- **Half-time panel.** Your four styles, with what the rival played in the first half. Styles
  change here and nowhere else in the match.
- **Player sheet.** His affinity for each style, behind a deliberate tap.
- **Chemistry sheet.** Each source of Team Chemistry, drawn more than written (the existing sheet,
  extended).
- **Trade and recruiting.** Whether a player knows your styles, as a fact, never as advice.
- Removed: the synergy guide, "Complete synergy" and "Synergies within reach".

---

## 10. Functional requirements (EARS)

**Styles**
- FR-1 The game shall offer four parts (how we win the ball, how we move the ball, forward 50, how
  we defend), each with exactly two styles, and no middle option.
- FR-2 The match shall play each style with the upside and costs in section 2.
- FR-3 While Turnover is in play, the side shall play a loose man: the one named in Defensive
  set-up, else its best interceptor.
- FR-4 The game shall not use any written counter table. Styles meet only on the ground.
- FR-5 The game shall drop Balanced, High Press, the counter triangle and the calls "Throw numbers
  at it" and "Slow it down", and shall keep Stack, Flood, Push and the tag.

**Changing styles**
- FR-6 When a match starts, each side shall play the styles set before the bounce.
- FR-7 When half time comes, the game shall let both coaches change any of the four styles.
- FR-8 The game shall not change styles at quarter time, three-quarter time or during play.
- FR-9 The match shall apply plan knowledge per style: plan A "well", plan B "partly", anything
  else "barely", moved by drilling.

**Coaches**
- FR-10 Every coach shall carry plan A, plan B and a stubbornness.
- FR-11 Where a coach is real, the game shall use his researched style, plan B and stubbornness.
- FR-12 When a new coach enters the game, he shall be a former player. His plan A comes from his
  game, his plan B from the system he played under most, and his stubbornness from his career and
  temperament (section 4).
- FR-13 The appointment interview shall ask you for plan A and plan B.
- FR-14 Before a match, the game shall show the rival coach's plan A, plan B and stubbornness.
- FR-15 When half time comes, a rival coach shall decide from what he has seen in the first half.
  The higher his stubbornness, the less likely he is to leave plan A.
- FR-16 A coach's stubbornness and match-day style shall shape his trades and contracts as in
  section 4.

**Players**
- FR-17 Each player shall hold an affinity for each style, raised by playing under it.
- FR-18 While a player plays a style he knows little, he shall play below his level until he
  learns it.
- FR-19 When a club weighs a trade or a free agent, it shall value his affinity for its styles,
  and a player shall prefer clubs whose styles he knows.
- FR-20 The game shall read a list's fit for each style from ratings plus affinity and Team
  Chemistry.

**Chemistry**
- FR-21 Team Chemistry shall gather plan affinity, how settled the list is, Togetherness and
  factions (players and coaches).
- FR-22 Each source shall reach the match only through Team Chemistry.
- FR-23 The chemistry sheet shall show every source.

**Synergies**
- FR-24 The game shall remove the six synergies and every screen, call and AI aim built on them.
- FR-25 The Unicorn shall keep forward, midfield and back, without the synergy slot.

**Every club, every mode**
- FR-26 Every rule here shall apply to every club the same way.
- FR-27 Every mode shall host the Club Forge prospect and club. A Forge club's coach shall set
  plan A and plan B.

**Unwanted behaviour**
- FR-28 If a saved career was made before this change, the game shall not open it, shall say so in
  plain words, and shall offer a new career (section 13).
- FR-29 If a rival coach would act on something he has not seen, the game shall not let him.

---

## 11. Non-functional requirements

- **Every style keeps its promise.** Each upside and each cost moves the promised stat in the
  promised direction, measured over 1,000 paired matches (`tools/balance.sh match 1000`) with its
  standard error, and the table goes in the PR. No style is better on the scoreboard on its own.
- **Balance is his call.** Agents report how close the numbers are to real AFL. Balance is
  settled only by his playtest.
- **Phone portrait first.** The game plan screen and the half-time panel fit one phone screen with
  no scroll and thumb-sized targets. Android Back closes them. Nothing relies on hover.
- **No UI vomit.** One job per screen. Each fact appears in one place.
- **Saves.** Old careers do not carry over: "i dont care about old saves / force people to
  restart" (2026-12-03). The itch devlog for that build says so (nothing misleading).
- **Speed.** No new loading waits. The half-time decision is instant.
- **Safety of data.** Saves are checked on load, as today. Nothing goes over the network.
- **Plain words.** Every label is what a coach would say, never an engine term.

---

## 12. Acceptance criteria

- **AC-1** Given a side playing Contest, when 1,000 paired matches are run against the same side
  playing Turnover, then Contest wins more clearances, and Turnover takes more intercepts and
  scores more from turnover.
- **AC-2** Given each of the eight styles, when its paired run is read, then every upside and cost
  in section 2 moves in its promised direction, beyond its standard error.
- **AC-3** Given you are at quarter time, when you open the break panel, then the four styles
  cannot be changed. Given half time, then they can, with a real tap at the control's position.
- **AC-4** Given a rival coach with high stubbornness who trails at half time, when many seeded
  matches are run, then he leaves plan A less often than a low-stubbornness coach in the same
  spot.
- **AC-5** Given a rival coach at half time, when he decides, then his decision uses only what
  the first half showed (checked by a test that changes your hidden plans and sees no change in
  his choice).
- **AC-6** Given a player traded from a Territory club to a Tall-small club, when he plays his
  first games, then he plays below his level, and the gap closes as his Tall-small affinity
  grows.
- **AC-7** Given two equal trade targets, one who knows the club's styles and one who does not,
  when the AI club values them, then it values the one who knows its styles higher (more so for a
  stubborn coach).
- **AC-8** Given a club whose Togetherness is "tight", when its match runs, then that reaches the
  match only through Team Chemistry, and the chemistry sheet lists it.
- **AC-9** Given any screen that used to show synergies, when it is opened, then no synergy
  appears.
- **AC-10** Given a career saved before this change, when you try to continue it, then the game
  says it can't open it and offers a new career, and nothing crashes.
- **AC-11** Given the game plan screen on a 1080x2400 portrait phone, when it opens, then all four
  parts and both styles of each show without scrolling.
- **AC-12** Given each start in every mode, when the Forge prospect and club are taken, then the
  Forge club's coach has a plan A and a plan B (the existing Forge-on-every-start test).

---

## 13. Error handling

| Case | What happens |
|---|---|
| A career saved before this change | It does not open. The game says it is from before the new game plans and offers a new career (the existing "too old" check: raise the save version and the oldest version that loads, as for the new ratings on 2026-11-25). |
| A real coach whose game plan research can't pin down | The former-player rule, from his real playing career. |
| Sim the week | The rival's half-time rule still runs. Your assistant makes your half-time call by the rivals' rule, and anything you have set wins (ruling 2.62). |
| A new draftee | Starts with no affinity and learns his club's styles by playing. |

---

## 14. Tickets (proposed build order, for him to assign)

The order follows row 158: make the styles work first.
1. **Match engine.** The four parts and eight styles, upsides, costs, weather, half-time-only
   changes, plan knowledge per style, the rival's half-time rule, and the removals in section 3
   (not the synergies). Proof: the paired balance table for every style (AC-1, AC-2). Waits for
   ticket 201 to leave MatchSim.gd.
2. **Synergies out.** Remove them from the match and every screen (AC-9). Paired run before and
   after, reported to him.
3. **Coaches.** Philosophy and stubbornness for every coach; research for real coaches in every
   era; the former-player rule; no more made-up coaches; Strategic types out; interview asks for
   plan A and B; rival read.
4. **Game plan screen and half-time panel** (phone first, look gate).
5. **Affinity.** Per player per style, learning, adjustment, career-start seeding, player sheet.
6. **Team Chemistry.** Gathers every source, each counted once, on the extended chemistry sheet.
7. **Trades and contracts.** Affinity in trade value and player preferences; stubbornness and
   match-day styles at the trade table.
8. **3D shapes per style.** After ticket 201 lands; look gate.

The first ticket to change the save raises the save version so old careers stop opening (section
13). Balance passes are his call.

---

## 15. Filled in by this spec (checked by him, 2026-12-03)

These close gaps his answers left. He ticked items 1-5, 7 and 8 as written, and replaced item 6.
1. **Strategic coach types go.** Asked whether the philosophy replaces them, he answered that the
   interview and the Philosophical archetypes stay. Plan A and plan B do the Strategic types' job.
2. **Plan knowledge is kept per style.** A style that is in both plan A and plan B counts as "well".
3. **A rival coach switches only between his plan A and plan B**, part by part, where his plan A
   style is being beaten.
4. **Plan A for a former player whose own game doesn't lean either way in a part.** Example: a
   defender's game says little about forward 50. That part comes from the system he played under
   most.
5. **Weather directions** (section 7), from ruling 2.37.
6. **Old saves: replaced by his answer.** "i dont care about old saves / force people to
   restart": an old career doesn't open (section 13).
7. **Culture means Togetherness.** Standards (recovery) and Ambition (contracts, development)
   keep their own off-field jobs and don't feed chemistry.
8. **Controlled and Corridor keep today's upsides and costs.** He described how they play but not
   what they cost.

---

## 16. Out of scope

- Custom game plans (row 158, stretch goal).
- The Club Forge plan builder (row 41).
- The sizes of every effect: these come from balance runs, which are his call.
- Player personality types (P3 stretch goal).

---

## 17. Notes for the builders

- Today's plans: `GAMEPLANS` in scripts/ui/MatchScene.gd; `PLANS`, `PLAN_UPSIDE`, `WEATHER_PLAN`,
  `PLAN_ALIAS`, `COUNTER`, `BURSTS` (surge and hold go) and `ai_tactics` in scripts/sim/MatchSim.gd;
  `NEEDS` and fit in scripts/sim/PlanFit.gd; drilling in scripts/sim/PreSeason.gd
  (`familiar_mult`); `GateOdds.PLAN_GAIN` / `PLAN_COST`; `CoachReport.PLAN_PARTS`; RivalRead;
  RecruitMeeting ("Suits our %s game").
- Strategic types: `STRATEGIC` and the interview `QUESTIONS` in scripts/sim/Archetypes.gd.
  Philosophical types and their levers stay.
- Coaches: scripts/sim/Coaches.gd (records, `STYLES`, `style_of`), CoachMarket.gd (made-up coaches
  `C_G...` go; former players `C_P_<player id>` stay), data/coaches_2026.csv and
  data/legacy/*/coaches_*.csv for research. Match-day style numbers: `MatchSim.COACH_STYLES`.
- Chemistry: scripts/sim/TeamFamiliarity.gd, scripts/ui/ChemistryMeter.gd; Togetherness in
  scripts/sim/Culture.gd (its stoppage effect moves into chemistry); Factions.gd (its morale pull
  reaches the match only through chemistry) and Council.gd (coaches' loyalty feeds chemistry).
- Synergies: `Traits.SYNERGIES`, `MatchSim._refresh_synergies`, `GameState.complete_synergy`,
  `synergy_fit` and the AI training aim, `WeekPreview.show_synergies`, `PlayerSheet.synergy_fit_block`
  (DraftScene, OffseasonScene), TraitLink, SelectionScene, MatchPreviewScene, MatchNotes, StatGuide,
  TeamBuilder, CareerSave, FootballDNA `POINTS`.
- Saves: `club_plan`, `plan_known`, `plan_idle`, `rival_plans`, `coach_arch` in GameState.
  `CareerSave.VERSION` and `FIRST_LOADABLE`; the "too old" text is `GameState.SAVE_TOO_OLD` (its
  words name the new ratings today and need to name the new game plans).
- Coach supply: `CoachMarket._generate` (the made-up top-up) goes; former players coming through
  `CoachPathway` fill the pool.
- 3D: the P-12 block in scripts/ui/match/MatchDirector.gd and docs/3D_VIEW_PLAN.md. Ticket 201
  owns these until it lands.
- Rulings applied: Director Bible 2.3, 2.25, 2.35, 2.37, 2.45, 2.54, 2.55, 2.56, 2.59, 2.61,
  GUARD 24; design bible (decisions move odds, never say which option is best, rivals never act on
  what they couldn't know).
