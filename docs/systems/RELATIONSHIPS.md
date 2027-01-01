# Relationships (the relationship overhaul)

## What it is for the player

Every player has an opinion of his coach: a lasting part plus marks that fade. His
temperament sets how he takes your calls. His mates, rivals, mentors and family feel a
drop or trade too. Promises go on the record, and your Respect and Authority move with
what you do. Staff sit on a Council that pitches advice and can turn restless. Unhappy
players form factions that make demands. A player may chase one ambition a season. You
see it on story cards, the profile, Team selection's drop preview and the Staff screen.
Every club runs on the same rules.

## Files

| Path | What it is |
|---|---|
| scripts/sim/Opinion.gd | Opinion of the coach: permanent trust plus fading marks. |
| scripts/sim/Trust.gd | Old name for Opinion (`extends Opinion`). |
| scripts/sim/Temperament.gd | One or two of eight temperaments per player; lever multipliers. |
| scripts/sim/Bonds.gd | Sparse player-to-player ties and their fallout. |
| scripts/sim/Promises.gd | Every promise; Respect and Authority for every senior coach. |
| scripts/sim/Council.gd | Eight-seat Council at every club: agendas, loyalty, pitches, walk-outs. |
| scripts/sim/Factions.gd | Groups of unhappy players: pressure, demands, ultimatums. |
| scripts/sim/Ambitions.gd | One season ambition per eligible player. |
| scripts/sim/StoryEngine.gd | Picks the week's cards; story memory (cooldowns, flags, arcs). |
| scripts/sim/StoryDeck.gd | Loads and validates the decks; caps every effect. |
| scripts/state/ClubStories.gd | Facts a card reads, and choices applied. |
| scripts/core/Rivalries.gd | Clubs, not players: the fixed rivalries and those a career makes, what each pair has done to the other, and the sentences that tell it. |
| scripts/state/ClubRivals.gd | What a rivalry does: the news, your board, the trade page's warning, the Hub and the club page. |
| scripts/core/PlayerRelations.gd | Sourced family ties of real players. Not saved. |
| scripts/core/FamilyTree.gd | Footy families, real and made up, worked out when shown (almanac and profile: scripts/ui/FamilyPage.gd). |
| scripts/ui/RelationsView.gd | Read-only data for profile and drop preview. |
| data/relations/modifiers.json | Every opinion mark: size, fade, tag, words. |
| data/relations/temperaments.json | Temperaments, weights, lever multipliers. |
| scripts/state/Nemesis.gd | Your nemesis: the invented coach who missed out on your job, across your whole career. |
| data/relations/bonds.json | Bond kinds, cap, strengths, mark sizes. |
| scripts/state/OldAssistants.gd | Coaches who worked under you and moved on: how it ended, the news, the week you play them. |
| scripts/state/OldPlayers.gd | Retired players who coach and remember the coaches they played for: who they will work for, whose staff they chase, the news and the cards. |
| scripts/state/Heirs.gd | Your coach's age and son, retiring, and playing on as the son or an old assistant: a share of every player's opinion passes on with one reason. |
| scripts/sim/PlayerManagers.gd | Six made-up player managers: who they look after, what they remember about each senior coach, what it does to price and trade requests. |
| scripts/state/OffseasonCards.gd | The four cards of the trade period and draft night. |
| data/relations/agendas.json | Council agendas. |
| data/relations/factions.json | Faction kinds and thresholds. |
| data/relations/ambitions.json | Ambition kinds and settings. |
| scripts/state/Sons.gd | Sons of men you coached: where their opinion of you starts, who won't nominate, their cards. |
| scripts/state/PlayerBooks.gd | Books retired players write about the coach they had: who writes one, what it says, the news, the card after a bitter one. |
| data/stories/bonding.json | Pre-season Team bonding deck (eight cards). |
| data/player_relations.csv | Sourced family rows, one direction per row. |

## How it works

**Opinion.** `GameState.relations` holds entries keyed `"p:<id>"` (players), `"s:<id>"`
(Council loyalty), `"x:<cid>"` (a coach who used to work for you) `"m:<manager>:<coach>"` (a player manager) and `"k:<club>:<strand>"` (Culture). An entry is `{"t", "log", "mods"}`.
`Opinion.change` moves the permanent `t` (clamped by `STEP_MAX`, range `LOWEST`..`HIGHEST`)
and keeps a reason. `Opinion.add` adds a mark from modifiers.json by key, scaled by the
caller; the same mark from the same source renews rather than stacks; at most `MODS_KEEP`
marks, each capped at `MOD_MAX`. `Opinion.value` is `t` plus the marks times `PER_POINT`;
`Opinion.opinion` turns it into the 0..100 number shown. `Opinion.coach_opinion` gives a
rival club's player 50 plus his live marks only. `Opinion.fade_round` fades every mark each
round; a mark with fade 0 stays. `Opinion.drop_other_clubs` clears marks left at a former
club. A story card's trust op goes through `Opinion.card_move`: a fading mark at
`CARD_FADE`, or a permanent change if the card marks it a scar.

**A player you let go** (`Comebacks.gd`, director 2026-12-31: "a very mild relationship hit, more hurt feelings
than actually angry"). A player his coach traded or delisted, who had not asked to go, takes the `let_go` mark when he
next joins a club that coach is in charge of: `GameState::_join`, and the rollover for a drafted one. Every club by the
same rule, read from `Departures`. The size is the same for every temperament and he is over it within weeks. It is
felt once for each time he is let go (`back` on the departure), it goes when the coach does, a coach who takes over
his club starts level with him (`Comebacks.new_coaches`), and an undone signing takes
it back. Yours is in the news, and his page says so before you bring him back.

**After every round** (`GameState::_after_round` -> `GameState::_opinion_after_round`), at
every club: marks fade; a fit man left out takes `Opinion.drop_mark` (`dropped`,
`dropped_star` at `GameState.OPINION_STAR_OVR` or more, `dropped_final`), a man picked for a
final takes `picked_final`, each sized by `Temperament.scale`; `GameState::apply_bond_fallout`
passes a drop to his tied men; then `GameState::_factions_after_round`, morale drift
(`ClubLife.drift_morale` with `Opinion.coach_opinion` and `Factions.morale_shift`),
`Council.after_round` and `Ambitions.after_round`. `_after_round` also runs
`GameState::_board_after_round` and `GameState::_rival_morale_after_round` (both call
`Promises.after_match`) and `GameState::_card_promises_after_round` (`Promises.check_open`).

**Temperament.** Stored on the player as `p["temperament"]` (an Array). `Temperament.assign`
picks from his record and id, so it is the same every start. `GameState::ensure_temperaments`
fills every list (called from `start_season`, `_start_next_season`, `open_first_offseason`);
`Temperament.of` gives one on first read. Other systems read only `Temperament.scale(p, lever)`
for a lever in `Temperament.LEVERS`.

**Bonds.** `GameState.bonds = {"v", "year", "by": {a: {b: {"k", "s", "y", "rel"}}}}`, both
sides kept (`Bonds.MIRROR`). `GameState::_bonds_refresh` runs `Bonds.refresh` from
`start_season` and `_start_next_season`: drops men who left, ages ties (`_age`), adds family
(`_family`, using PlayerRelations rows and generated `p["family"]`), and tops up every club
from a seeded stream. `Bonds.fallout` turns a drop, trade, delisting or backing into moves for
the tied men; `GameState::bond_fallout_moves` applies them through `Opinion.add`. Callers:
`_opinion_after_round` (drop), `_execute_trade`, `_release`, `_start_backing`. Cards can also
form ties (ClubStories ops `bond`, `bond_seed`).

**Feuds.** `scripts/state/Feuds.gd`: two teammates who are rivals carry a heat on their tie (`"h"`,
with `"g"`, `"why"`, `"told"`); `Feuds.after_round` (from `_opinion_after_round`) warms or cools it,
as do `Feuds.backed`, `Feuds.captain_named` and `Feuds.card_rivals` (card op `bond`, kind `rival`).
At `FEUD_AT` the tie's kind becomes `feud`. `Feuds.season_end` (from `open_offseason`, before any
club settles its contracts) brings each club's worst to a head: yours waits as a card in
`GameState.feuds["card"]` (`FeudSheet.gd` on the off-season page), a rival's coach answers his own.
A man who goes carries `p["feud_out"]`, read by `_collect_trade_requests` and `_settle_expiring`;
one of yours who asks after trades open goes through `GameState::ask_out_now`. `Feuds.close` (from
`_close_free_agency`) settles a promise or an unanswered card.

**Stand-offs over pay.** `scripts/state/Standoffs.gd`: `Standoffs.open` (from `open_preseason`) picks at
most one badly underpaid star in the league who doesn't turn up to training (`gs.standoffs["live"]`,
`p["away_pay"]`, read by `Ratings.available` and `Backing.fit`). Yours is a card at the pre-season's
"story" stop, answered through `resolve_card` (`Standoffs.answered`); a rival's coach answers in
`Standoffs.week`, which also runs the papers and the walk back in. `Standoffs.after_round` counts the
rounds a stubborn one misses and those he is short of fitness for (`p["short_prep"]`, `ListStings.legs`).
One made to wait or promised a trade carries `p["pay_out"]`, read by `trade_ask`; while he asks,
`p["wants_pay"]` is what his new club has to pay him (`Contracts.raise_due`, `Standoffs.joined`).
`Standoffs.close` (from `_close_free_agency`) settles the promise.

**Promises.** Promise state stays where it was (`p["backed"]`, `p["expects_game"]`,
`p["dev_talk"]`, `gs.board["promise"]`); `Promises.made` and `Promises.settle` are the one door.
`GameState.coach_word` = `{"made", "kept", "broken", "lapsed", "log", "open"}`; `"open"` holds
card promises (`Promises.card_made`, kinds in `Promises.CARD_KINDS`). `GameState.coach_standing`
= `{"respect", "authority", "base", "log", "side"}`; `GameState.club_standing` = the same per
rival club. `Promises.standing` starts the scores at `START` plus the archetype's
`ARCH_LEAN`. Sizes per moment are `MADE`, `KEPT`, `BROKEN`, `DROP` (up to `DROP_ROUND_MAX` a
round). `Promises.season_end` (from `GameState::open_offseason`) settles each score `SETTLE` of
the way back to base. `Promises.rebase` exists but nothing calls it.

**Council.** All eight seats are `gs.coaches` records (agenda and manner read from id and job,
`Council.coach_agenda`, `Council.coach_manner`). The List Manager and Head of High Performance
carry `"office": "LM"` or `"HP"` and are hired, paid and poached on the coach market
(`CoachMarket.open_offices`); `Council.ensure` moves the people an older save kept in
`GameState.council["office"]` across. Loyalty is the Opinion entry
`"s:<id>"` (`Council.loyalty`). `Council.pitch_cards` (from `GameState::_next_week_event` and
`_preseason_cards`) adds signed advice; `Council.answered` applies the result. At
`RESTLESS_LINE` or under, a line or development coach withholds his softening
(`Council.withheld`) and acts on cards (`Council.restless`). `Council.season_end` (from
`GameState::_coaching_offseason`) walks out members at `WALK_LINE` or under;
`Council.staff_gone` marks the players attached to a lost coach. `Council.faction_sway` feeds
faction pressure. `Council.ensure` runs at season start, next season, load and off-season.

**Player managers** (director, 2026-12-31: "All players"). The five best players on every list
have one of six managers (`PlayerManagers.ensure`), for good. Each remembers how a senior coach
deals, yours or a rival's, and it goes with the coach (`PlayerManagers.note`): full price paid
with no haggling and no other bidder to a player who would have taken less, a kept or broken promise, a low offer,
talks that broke down, a trade to a club he asked for and, for one of them, games for kids. On
good terms (`GOOD`) his players ask `PRICE` less and he puts the club on a list of clubs a player
asks to be traded to; on bad terms (`BAD`) `PRICE` more, and he leaves it off
(`TradeRequests.choose`). He only brings up what the save records, never a made-up call or
quote. The contract talks sheet shows it. It reaches no match. Sizes are proposals.

**Old assistants** (director, 2026-12-31). `OldAssistants.gone` keeps how a coach of yours left
(`left_you` on his record) and his opinion of you (`"x:<cid>"`, permanent, his own) before his
loyalty is wiped. `OldAssistants.spell` reads where he worked for you and how it ended, from his
stints and your own clubs when nothing was kept. It feeds the news when he becomes a rival's
senior coach (`top_jobs`), the arc `old_assistant` the week you play him (once a season, twice a
coach) and his profile. It reaches no match, trade or coach market.

**Your nemesis** (director, 2026-12-31: "Build him, invented"). One invented coach who missed out on
your job, kept in `coach_arcs["nemesis"]` (`Nemesis.gd` header has the fields) and picked at the
season's start when there is none. He moves by the coach market's own rules; `Nemesis.sync` reads
where he is after the market and after your own moves, and tells the news. Two arcs carry his cards:
`nemesis` (his first senior job, the night he rings) and `nemesis_week` (the week you play him). He can
win the job you leave on the market's hiring score (`for_your_job`), he won't work for you (`shuns`),
and the count is kept by `after_round`. His opinion of you is an `"x:<cid>"` entry like theirs. Never a real coach. It reaches no match or trade.

**Old players who coach** (director, 2027-01-01: "Build it, help one"). `OldPlayers.remember` gives a
retired player who becomes a coach `bosses`, what he thinks of each coach he left, from why he left
(`Departures`, its `view`). `OldPlayers.mark` turns that into `likes`, `wont` and `hunted` on the coach
records for the senior coaches as they stand, and `CoachMarket` reads only those: a small lift in
`hire_score`, a no in `would_take`, points off his own club's hold. `OldPlayers.pull` is the same for an old
teammate in free agency. His opinion of you is an `"x:<cid>"` entry; an heir keeps a share of it. Arcs
`old_player` (a bitter one's first job) and `old_player_week`. One is helped to a senior job
(`coach_arcs["old_star"]`). Every club by the same rules, bar the one who is helped. It reaches no match. Sizes are proposals.

**Factions.** `GameState.factions = {club: [group], "_past": {club: {kind: week}}}`, a group
`{"k", "members", "leader", "pressure", "since", "state", "ult", "refused"}`.
`Factions.round_tick` builds pressure; for your club a demand or ultimatum becomes a story event
(`StoryEngine.note_event`: `faction_demand`, `faction_ultimatum`); a rival answers by
`Factions.ai_answer`. `GameState::faction_answer` applies `Factions.answer`.
`GameState::_factions_season_end` breaks any group still on an ultimatum, then clears all.

**What clubs think of a coach** (director, 2026-12-31). `GameState.club_ties`, `ClubTies.gd`: each
club's marks on you and on each rival senior coach. `GameState::_execute_trade` files a trade
(`ClubTies.traded`), `ClubMoves.apply_move` a walk-out (`ClubTies.walked_out`), `Raids.go`,
`Raids.rivals` and the "star" card a player rung behind his club's back (`ClubTies.rang`), and
`ClubTies.new_offseason` fades them from `open_offseason`. `GameState::evaluate_trade` and
`_club_verdict` weigh every deal through `ClubTies.answer`; no club goes under `TradePrice`.

**Raids** (director, 2026-12-31). When a group of the kinds in `Factions.TURNED` gives up on its
coach or is broken up, `GameState::faction_answer` keeps it (`Raids.note`, `GameState.raids`).
In the off-season you can go after one of a rival's group (`Raids.go`: quiet or through his club),
and one rival rings one of yours (`Raids.trades_open`, from `GameState::open_offseason`). Rivals ring
each other's the same way (`Raids.rivals`), once trades close if there was someone for you to ring
(`Raids.close`), at once if not. `Raids.not_talking`, read by `_trade_ban_breaks`, keeps the two
clubs from any other deal, and the men you could ring from being traded before then. All end as an
ordinary trade request; `Raids.refusal` and `Raids.outbid` are read by `GameState::evaluate_trade`,
`Raids.close` when trades close.

**Off-season cards** (director, 2026-12-31). `OffseasonCards.gd` deals four cards outside the weekly
deck, kept in `GameState.offseason_cards` for the season: a player you tried to trade
(`trades_closed`, from `GameState::_close_free_agency`), a rival's star who has fallen out with his
coach (`trades_open`, from `open_offseason`; a rival rings yours by the same rule), your staff over
your first pick (`first_pick_due`, settled by the kid you take in `settle_first_pick`), and the
veteran who rings about the kid you drafted (`draft_done`). They move opinion, loyalty, bonds and
the "stays" promise through the same calls the weekly cards use. `EventCardView` draws them in
`OffseasonCardSheet`, over the Trade tab and the draft. A club that finds out you rang its star's
manager is shut to you through `Raids.shut`.

**Ambitions.** On the player as `p["ambition"] = {"k", "y", "state", "have", "need", "target",
"c0"}`. `Ambitions.ensure` picks them (`Ambitions.pick`), `Ambitions.after_round` moves them,
`Ambitions.season_end` closes them from `open_offseason`, `Ambitions.contract_signed` from
`GameState::_resign`. A soured one can lead to a trade ask (`Ambitions.asks_out`, read by
`GameState::_collect_trade_requests`).

**Story cards.** `GameState.story` = `StoryEngine.new_state` (`flags`, `last`, `subj`, `cats`,
`seen`, `season`, `arcs`, `events`, `calendar`). `ClubStories.pick` -> `StoryEngine.pick_week`
chooses the week's cards; `ClubStories.bonding_pick` deals the bonding week.
`ClubStories.player_fact` gives cards each player's trust, band, opinion, temperament, faction
and broken-promise scale. `GameState::resolve_card` -> `ClubStories.apply_choice` applies ops,
including `trust` (via `Opinion.card_move`), `council`, `standing`, `faction`, `promise`,
`bond`, `bond_seed`; then `StoryEngine.record_choice`. `StoryDeck.validate` checks every card
and `StoryDeck.CAPS` bounds each effect.

**Sons** (director, 2026-12-31). `Sons.parting` keeps what a man thought of his coach the day he left
(`Departures` row, `view`). When a class is made, and again on draft night, `Sons.class_in` starts
each son of a man you coached at 50 plus half his dad's gap from 50 (15 at most) and 5 for how he
left, as the lasting part of his opinion (`p["son"]`). At 40 or under he won't nominate a club you
coach (`p["no_nomination"]`): he is in the open draft with no tie. A rival's coach is judged the same
way, as a live mark. Cards: data/stories/sons.json. `FamilyTies.first_up` picks a dad from this
career ahead of the past greats until he has had one son.

**Books** (director, 2027-01-01). `PlayerBooks.leave` runs when any career ends: a man with 100 games or
a flag under one coach (50 games if he fell out with him) goes on `player_books["shelf"]` with what the save kept about the two of them
(the `Departures` view, and finals and event cards noted as they happen in `player_books["kept"]`,
because those marks fade). `PlayerBooks.open` brings them out in the pre-season two to five years on, one
about each coach every three seasons at most. His old mates still with that coach take a small mark
(`mate_praised`, `mate_wronged`); a bitter one about you is a pre-season card. An invented player is
quoted; a real one never is, and his family is left out.

**Families** (director, 2026-12-31). `FamilyTree.all` joins the sourced ties (`PlayerRelations`,
`PastFathers`) and `FamilyTies`' made-up ones into trees. A man's card in `departed_names` keeps his
ties (`family`) and his games and goals by club (`played`; `unsure` when part is unknown), so a family
outlives him; a card from an older save has neither and is never guessed at. A real player whose real
father, brother or cousin the game knows is given no made-up brother (`PlayerRelations.has_real_family`).

**Save and load.** `GameState::_save_state` writes `relations`, `coach_word`, `coach_standing`,
`club_standing`, `bonds`, `council`, `factions`, `feuds`, `standoffs`, `story`. `GameState::_restore_career` reads
each with an empty default, runs `Bonds.ensure`, migrates an old story calendar
(`StoryEngine.is_old_calendar`, `migrate_calendar`), then `StoryEngine.ensure`, `Council.ensure`
and `Ambitions.ensure`. Temperament and ambition save with the player dictionary.
The TV show about a club saves as `documentary`, and an older save starts with none.

## What other systems it touches

- Morale: `ClubLife.drift_morale` reads coach opinion and `Factions.morale_shift`.
- Match: `MatchSim::talk_trust` reads `Trust.value` for break-talk edge (`BreakTalks.edge`),
  your club only. Nothing else in this system is read by MatchSim.
- Culture: `Culture.gd` keeps its strands in `relations`; factions move Togetherness
  (`GameState::_culture_move`).
- Captaincy (`Captaincy.gd`, `GameState::set_captaincy`) and press (`GameState::_press_opinion`,
  `press_context`) move or read trust.
- Contracts and trades: `ClubStories.player_fact` gives refuse-to-resign odds from opinion;
  `GameState::_collect_trade_requests` asks out a man with `p["faction_out"]` this season or
  `Ambitions.asks_out`, unless he is a draftee on his first contract (`TradeRequests.first_contract`).
- Staff: `StaffScene.gd` shows Council members, loyalty and Respect/Authority.
- UI: `PlayerSheet.gd` (profile) and `SelectionScene.gd` (drop preview) read `RelationsView`;
  `EventCardView.gd` shows Council pitch lines; `FamilyLine.gd` reads `PlayerRelations`.

## Tests that cover it

| Runner | Covers |
|---|---|
| run_opinion_tests | Permanent part, fading marks, old saves, round marks, morale drift (tests/opinion_body.gd). |
| run_temperament_tests | test_temperament.gd: data, one or two with no clash, same each start, levers, save. |
| run_bonds_tests | Seeding, both sides, cap, fallout, season turn, save, match dice untouched. |
| run_documentary_tests | test_documentary.gd: the TV show about a club, what it films and what it changes. |
| run_feuds_tests | test_feuds.gd: how a feud starts, grows and ends, the card and each answer, rivals, trades closing on a promise, save. |
| run_standoffs_tests | test_standoffs.gd: who stays home and why, the card and each answer, rivals, the walk back in, the season's end, the promise, save. |
| run_promises_tests | test_promises.gd: one door, coach_word, Respect and Authority at every club. |
| run_council_tests | Seats, loyalty, pitches, side reading, walk-outs, sway, save, a real tap, dice untouched. |
| run_factions_tests | test_factions.gd: pressure, demands, ultimatums, answers, cards, morale, trade ask, save. |
| run_ambitions_tests | test_ambitions.gd: ambitions met and soured, Council clash, restless coach, sway, climate. |
| run_story_tests | test_story.gd: deck, engine, player trust, save; also loads test_preseason_cards.gd (bonding deck). Nightly (tools/ci_long_suites.txt). |
| run_story_culture_tests | test_story_culture.gd: culture on and off over full seasons. Nightly. |
| run_relations_ui_tests | RelationsView on the profile and selection preview, real taps at phone size. |
| run_relations_wiring_tests | test_relations_wiring.gd: sized marks, fallout, broken promise vs Authority, preview, leader count. |
| run_family_tests | PlayerRelations: bio family line, both directions, no sim effect. |

## Director rulings

From docs/DIRECTOR_BIBLE.md:

- Section 5.17: rule 5.167 (direction and phases), 5.168 (guardrails), 5.169 (bonds),
  5.170 (decay and scars), 5.171 (temperaments for every player), 5.172 (the temperament set),
  5.173 (Council voices), 5.174 (eight-seat Council), 5.175 (Respect and Authority),
  5.176 (transparency on drill-down), 5.177 (Club Politics screen; no such screen exists in
  scripts/ yet), 5.178 (broken promise and Authority), 5.179 (leader count),
  5.180 (morale drift).
- Superseded by the overhaul: 5.S26 to 5.S32 (including rule 5.8 via 5.S26).
- Section 5.1: rule 5.9 (effects follow the story), 5.12 (real reward and consequence),
  5.14 (decision transparency), 5.16 (unanswered cards).
- Section 5.3: rule 5.36 (interruption pacing), 5.37 (story calendar).
- Section 5.7: rule 5.69a (pre-season rework, including the bonding deck).
