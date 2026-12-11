class_name MatchSim
extends RefCounted
## The match engine's shell. The dice that played a match were removed
## (director, 2026-12-10: "remove the dice from the game now so we never have to
## do this again / i dont care if it breaks the game"). Nothing here rolls a
## result: the player brain will play matches (docs/TODO.md row 233). What is
## left is the match's state and the plain rules other systems read.
##
## Began as a port of tools/sim_harness.py::MatchSim; that Python copy is stale
## since 2026-10-08 and is not maintained. This file and Ratings.T are the
## engine. The calibration guard is tests/run_calibration_tests.gd (seeded
## games against real 2026 team totals). Emitting events does not draw from
## the RNG, so the richer log costs nothing in calibration.

## The two sides: [home, away].
var squads: Array = []                 # [Squad home, Squad away]
## Each side's bench at the first bounce: [{id, num, name}]. Presentation only.
var opening_bench: Array = []
## Each side's team totals: [home, away], stat -> value.
var team_stats: Array = [{}, {}]
## Actual effort, accumulated only while a player is on the ground. Kept
## separately from energy, which recovers during a match, and from stats.
var exertion := {}
## player id -> the top of his legs this match (Workload.energy_cap).
var energy_caps := {}
## player id -> his stats this match.
var player_stats := {}                 # player id -> {stat: float}
## The match's event log, in order, for the replay and the readouts.
var events: Array = []
## Goals by quarter: [quarter][side].
var q_goals: Array = [[0, 0], [0, 0], [0, 0], [0, 0]]
## Behinds by quarter: [quarter][side].
var q_behinds: Array = [[0, 0], [0, 0], [0, 0], [0, 0]]
## The minute in play.
var current_minute := 0
## The quarter in play (above 4 in extra time).
var current_quarter := 1
## Where the ball is along the ground.
var fp := 0.0
## The side that gets the next stoppage's ball, -1 when it is contested.
var next_side := -1          # -1 => the stoppage is contested
## Whether the next chain starts with a centre bounce.
var at_centre := true
## Whether the next chain is a kick-in after a behind.
var kick_in := false         # the next chain is a kick-in after a behind
## Whether the next chain restarts with a boundary throw-in.
var boundary_throw_in := false # the next chain restarts with a boundary throw-in
## The goal square's depth in metres; kick-ins are taken from inside it.
const GOAL_SQUARE_DEPTH := 9.0  # metres; kick-ins are taken from inside it
## With no lateral simulation coordinate, boundary exits are rolled as a real
## chain outcome at the ball's current longitudinal position. The rate is
## deliberately modest: roughly the amount needed to produce AFL-like
## boundary stoppages without turning the game into a boundary simulator.
const BOUNDARY_EXIT_P := 0.008
## The extra boundary-exit chance for a rushed disposal (see the comment above BOUNDARY_EXIT_P).
const BOUNDARY_RUSHED_BONUS := 0.004
## The share of kicks over the boundary that go out on the full.
const OUT_ON_FULL_SHARE := 0.12
## The share of other exits that were touched on the way out.
const BOUNDARY_TOUCHED_SHARE := 0.28
## Before 2026 an untouched kick or handball over the line between the arcs
## was a throw-in unless the umpire paid a free for insufficient intent. The
## AFL's 2025 count: of the 3.25 a game that are last-disposal frees from
## 2026, 0.3 were already insufficient-intent frees, so 1 in 11 (director,
## 2026-11-26: "1 in 11 a free"; afl.com.au/news/1464391).
const INSUFFICIENT_INTENT_SHARE := 0.3 / 3.25
## Each side's calls in force: game plan, play-through men, tag and tagger, quarter-time talk.
var tactics := [{}, {}]      # per side: gameplan, focus_mid/fwd/def (focus_id), tag_id, tagger_id, pep
## Tags dropped because the man was no longer a midfielder: {side, id, q}.
var tag_drops: Array = []
## How well each side's match-day players suit each plan (PlanFit): the
## plan's upside is scaled by it, its costs are not.
var plan_fit := [{}, {}]
## Each side's usual game: where an AI club starts, and what it goes back to.
## The plan its coach settled on for the season (Squad.usual_plan), or, with
## none, the one its list suits (PlanFit.standing_plan).
var standing := ["balanced", "balanced"]
## Named match-ups (Matchups, Gate 1.12): per defending side, which defender
## stands on each of the other side's key forwards. {forward id: defender id}.
var duels := [{}, {}]
## Defender given licence to leave his man and hunt aerial balls behind play.
## This is a role/assignment, not an extra player.
var interceptor := ["", ""]
## The defender who took the loose man's job when the loose man moved into the
## midfield (_pillar_switch). He keeps it at the assistant's breaks, under his usual
## bar and after the old loose man is back in defence (director, 2026-12-02: "Best
## defender, no bar", "Keeps it while Ginbey's up", "Bazzo keeps it"), until the
## assistant pulls his loose man to chase the game or he leaves defence. "" = none.
var _stand_in := ["", ""]
## Each change of loose man during the match: {"q", "from" (the quarter it applies from), "side", "from_id", "id"}; a later change for the same side and quarter replaces the earlier one.
var interceptor_changes: Array = []
## His intercepts the moment he was sent loose, per side ({"id", "n"}): the
## "since the call" tally at the break. A record only.
var interceptor_base := [{}, {}]
## Every contest a matched forward and his direct opponent played:
## forward id -> {"side": attacking side, "contests": [[q, defender id,
## forward marked, goal from it]]}.
var duel_log := {}
## The loose defender against the player he met in a roaming contest:
## "roamer id|target id" -> [contests, won by the roamer]. A record only; the
## contests are decided as before (Defensive forward detail at the breaks).
var roam_pairs := {}
## Match-ups changed during the match: [{"q", "side" (defending), "fwd", "def"}].
var duel_changes: Array = []
## The calls a side's coach has made himself (coach_interceptor, his tag
## and the spare's minder): his assistant leaves them alone for the rest of
## the match (Squad.assistant). The match-ups are always the sim's own: key
## match-ups are cut (director, 2026-11-07: "Roles replace match-ups").
var _own := [{"interceptor": false, "tag": false, "minder": false},
		{"interceptor": false, "tag": false, "minder": false}]
## The contest in play, attached to the score or rebound it produces.
var _duel := {}
## The key forward whose named contest inside 50 was just logged, so the mark
## it produced is tagged (event "duel_contest") like the general-play ones.
var _duel_tag := ""
## The injuries planned at the first bounce.
var _injury_plan: Array = []
## The injuries that happened: [{"side", "id", "q", "min", "weeks", "kind",
## "on"}] ("on": who came on for him, "" for none).
var injuries: Array = []
## Reportable incidents that happened in real match contact. The MRO outcome
## is decided here once and applied to league lists after the round.
var reports: Array = []
## Players gone off injured, per side; they take no further part.
var injured_off := [[], []]
## Players the substitute replaced for good (2011-15, EraRules), not hurt:
## they took part, so the box score keeps them.
var subbed_off := [[], []]
## Who won the ball back for the chain being played ({"side", "id"}), so a
## goal from a turnover can say whose intercept it came from.
var _won_back := {}
## Who won the ball back for this chain, kept so a score from it can name him (see the comment above _won_back).
var _chain_from := {}
## True while the ground-ball winner after a spoil is picked.
var _gathering := false
## True while the first man to a centre bounce with no clean clearance is picked.
var _bouncing := false
## The first man to the ball at that centre bounce, null when none is set.
var _centre_first = null
## The coach's set-shot call while it plays out ({"key"}): every event it
## produces carries "choice", and its result also "setshot".
var _set_choice := {}
## The jumper numbers of each side's men at the last centre bounce, until the next event carries
## them ("bounce": [side 0's, side 1's]). Read only: the replay stands these men in the centre
## square; nothing in the match reads it back.
var _bounce_men: Array = []
## Who the last free kick was paid to ({"side", "id"}): inside his forward 50
## he takes it as a set shot (_free_set_shot).
var _free_taker := {}
## The man the free that started this chain was paid to, when it was not a set
## shot: he takes the kick himself (play_chain's first carrier).
var _free_man := {}
## The side whose disposal last went loose (spoiled, smothered) or astray (a
## clanger): a loose-ball win off it in the next chain is an intercept.
var _lost_by := -1
## The side that lost the ball at the end of the last general chain (_lost_by carried over), -1 otherwise.
var _ball_lost_by := -1
# Assistant-coach audit trail. Snapshots never touch the RNG, so calibration
# is unaffected. tactics_history[q] records the plans in force for that
# quarter, and "why" each rival coach played his (ai_why; "" for a side you
# coach, and absent from matches saved before the rival coach read);
# quarter_teams[q] records the cumulative team totals afterwards.
## The plans in force each quarter (see the comment above).
var tactics_history: Array = []
## The team totals after each quarter (see the comment above tactics_history).
var quarter_teams: Array = []
## What each side is playing, for the match view (ARD-M8-003 tactical
## timeline): an entry whenever it changes, applying from the event index `at`.
## {"at", "side", "plan", "bursts" (sorted kinds in force), "tag" (the
## opposition player tagged), "tagger", "loose" (the roaming interceptor),
## "accountable" (a forward sent to the other side's loose man), "duels"
## ({their forward id: our defender id})}. Read only: it draws no dice, so the
## match is the same with or without it.
var timeline: Array = []
## Each side's last timeline entry key, so an unchanged state is not logged again.
var _timeline_last := ["", ""]
## Finals cannot be drawn. With finals_mode on, a level score at the end of
## Q4 leads to extra time instead of the full-time siren.
var finals_mode := false
## Whether this match has already gone to extra time.
var extra_time_played := false
## False for a final the year replayed when drawn (every final in 1990, the
## Grand Final to 2015): level at full time, it ends level (Season.record_final).
var extra_time_allowed := true

## Legs. Every player has energy (0-100): on-ground players tire each chain,
## the bench recovers, and coaches rotate tired players off. Energy scales a
## player's effective attributes (fit()), centred so an average match reads
## the same as before - a fresh player is a touch better, a cooked one worse.
var energy := {}
## fit() by player id, with the energy it was computed at (a changed energy recomputes);
## it is asked about half a million times a round of matches. The same numbers, computed once.
var _fit_cache := {}
## Team familiarity (TeamFamiliarity): the whole-game form cut each man plays with,
## his own plus his side's, by id, and each side's team-wide part (for the harness).
var _fam_cut := {}
## Each side's team-wide familiarity cut (see the comment above _fam_cut).
var team_fam_cut := [0.0, 0.0]
## Each side's rotation policy, a key of ROTATION_POLICIES.
var rotation_policy := ["normal", "normal"]
## A side's season fitness plan when it rotates itself each quarter
## (auto_rotation at every break); "" leaves rotation_policy as set.
## Background matches set both: every club rotates in its own interest.
var season_plans := ["", ""]
## Each side's interchanges this match.
var interchanges := [0, 0]
## Chains played so far; it times the rotations and the gap between moments.
var _chain_no := 0
## Everyone who took the field, by side.
var _played := [{}, {}]      # side -> id -> true: everyone who took the field

## Where the result came from: expected points each cause added (positive
## helps that side). Pure arithmetic on the probabilities already rolled -
## no RNG draws - so it costs the calibration nothing.
## The coach's decisions each have their own cause (DECISION_CAUSES; the
## full-time summary, director 2026-10-11); "legs", "traits" and "form" are
## the players and the bounce of the ball, with whatever no line measures.
var impact := [{}, {}]
## Who earned each named-man call's credit (row 144): side -> {cause: {player
## id: points}} for NAMED_CAUSES, so full time names the man who was actually
## loose, minding or tagged when the points were earned, not the man the plan
## first named. Bookkeeping only, like `impact`.
var impact_by := [{}, {}]
## The causes credited to a named man (see the comment above impact_by).
const NAMED_CAUSES := ["loose", "minder", "tag"]
## The causes that are the coach's own decisions (see the comment above impact).
const DECISION_CAUSES := ["moments", "gameplan", "loose", "tag", "pep", "bursts", "minder"]
## The forward the loose man was on before he was sent loose: def side ->
## {"id": loose man, "fwd": forward id}. Without the call he would be on him.
var _loose_was := [{}, {}]

## Match moments: live matches pause for the coach's call. Only the side in
## moment_side gets them, and they draw from their own RNG, so simulated
## matches (moment_side -1) never see one.
var moment_side := -1
## Quarter-break talks (BreakTalks, director 2026-11-21): every talk so far,
## oldest first: {kind "sit"|"speech", side, q (the quarter it lifts), id ("" for
## a speech), dice [a, b], edge, band, lift}. A side that has nobody at the
## break (an AI club; your club in a match you sim) has its talks made for it
## at the siren (_auto_talks); the coach makes his own (sit_down, give_speech).
var talk_log: Array = []
## Each player's lift for the quarter in play, from the talks (id -> fit).
var _talk_lift := {}
## Sides that make no talks (a balance arm's switch; never set in the game).
var talks_off := [false, false]
## Every kick at goal, for the balance harness (tools/balance): [side, 1 for a
## set shot, metres out (-1 where the sim does not place the shot: general
## play), result "goal" / "behind" / ""]. Measurement only: no roll reads it.
var shot_log: Array = []
## How many spectacular marks this match may have (speccy_quota).
var _speccy_quota := 0
## Spectacular marks so far.
var _speccies := 0
## The last chain ended in a ball-up called in play (a tackle held, a contest
## locked up): the next chain starts at that stoppage.
var _prev_locked := false
## The chain being played: how it began (centre, stoppage, kick_in, free,
## turnover, general) and who touched the ball in it, for score sources and
## score involvements. How the last chain ended decides the next's origin.
var chain_origin := "general"
## Everyone who touched the ball in this chain, by id.
var _chain_touch := {}
## How the last chain ended ("free", "turnover" and so on); it sets the next chain's origin.
var _prev_end := ""
## The moment waiting for the coach's call, {} when none.
var pending_moment := {}
## The moments resolved so far, for the readouts.
var moments: Array = []      # resolved moments, for the readouts
## Each side's short-term calls in force: kind -> chains left.
var bursts := [{}, {}]       # side -> {kind: chains left}: short-term calls
## True while a quarter is being played.
var _q_active := false
## The chain within the quarter being played.
var _q_i := 0
## Chains in a quarter: a quarter of the game's chains.
var _q_count := 0
## Moments offered this quarter.
var _moments_this_q := 0
## The chain the last moment came at.
var _last_moment_chain := -100
## Each side's goals in a row, unanswered.
var _run := [0, 0]           # unanswered goals
## The one-off moment keys already offered.
var _asked := {}             # one-off moment keys already offered
## The tired-star call holds until the break: player id -> "rest" (he stays
## on the bench) or "keep" (the rotations leave him out there).
var _held := {}
## player id -> his traits, worked out once.
var _traits := {}            # player id -> Traits.of(), cached
## player id -> his Football DNA tiers, worked out once.
var _dna_tiers := {}         # player id -> {Football DNA key: tier}, cached
## His attribute before his legs (_skill) by player id, then his line on the
## day, then attribute. It reads only his attributes and his AFL position (his line's when he has none of
## record), and none of them change during a match; the line is in the key
## because the same man can come in as a copy picked to another line
## (Ratings._for_slot). So every result is as it was, only sooner.
var _engine_cache := {}
## Each side's active synergies, from the starting 18.
var synergies := [[], []]    # side -> active synergy keys (the starting 18)
## Each side's synergy levels, 0 to 1 (Traits.levels).
var synergy_levels := [{}, {}]  # side -> {synergy: level 0-1} (Traits.levels)
## Team form (-1..1) from each club's recent results (Season.club_form), set
## from Squad.form. It touches two narrow things: composure (a side in form
## makes a few fewer clangers) and stoppages (a small edge, like a third of
## the home-ground edge at full form). 0 (the default, and every calibration
## match) changes nothing, and it draws nothing from the RNG.
var form := [0.0, 0.0]
## The day's weather (Weather.CONDITIONS, ARD-M4-016): the rates the match is
## played at. "perfect" is the calibrated game, unchanged. Every size is fitted
## (row 61) to real AFL games against a perfect day, 2016-25, in
## tools/balance/afl_weather_rates.json (AFL Tables match stats with Open-Meteo's
## weather in the match window; tools/balance/build_weather_rates.py), and
## checked with tools/balance.sh match 1000 --a "--weather perfect" --b "--weather <c>":
## - wet (0.3 mm of rain or more, 215 games): marks -13%, tackles +12%, clangers
##   +10%, one-percenters +13%, contested ball +7%, disposals and kicks level,
##   bounces -25%, goals -8.5%, accuracy -1.8 points.
## - windy (a mean 20 km/h or more, 179 games): marks -3%, tackles +4%, clangers
##   +2%, goals -5%, accuracy -1 point, and a breeze end (BREEZE_WITH).
## - hot (25 C or more by day, 43 games): tackles -4%, clangers -3%, disposals
##   and scoring within a few per cent; no measurable late fade (HOT_DRAIN).
var weather := "perfect":
	set(v):
		weather = v if WEATHER_RATES.has(v) or v == "perfect" else "perfect"
		_rates_cache = {}
## The day may turn once, at a break (row 160, director 2026-11-12: "Yes, at a
## break"): {"after": the quarter whose break it turns at (1-3), "to": the
## condition from there}, or {} for a day that holds (Weather.turn, from the
## same key as the forecast, so the forecast's odds are the ones played). It is
## announced at that break (weather_turn_now) and played from the next
## quarter's first bounce: begin_quarter switches `weather`, so every rate,
## plan and trait reads the new condition for the quarters left, as the
## starting weather does for the first. The quarter already played keeps its
## own (the oval replays it after the siren). Draws nothing from the RNG.
var weather_turn := {}
## The forecast's odds that the day turns at a break (Weather.turn_chance),
## shown before the first bounce; 0 for a day that can't.
var weather_odds := 0.0


## The day as Season.weather_day gives it ({weather, chance, turn}), or a bare
## condition that holds all match.
func set_day(day: Variant) -> void:
	if day is Dictionary:
		weather = str((day as Dictionary).get("weather", "perfect"))
		weather_odds = float((day as Dictionary).get("chance", 0.0))
		weather_turn = ((day as Dictionary).get("turn", {}) as Dictionary).duplicate()
	else:
		weather = str(day)


## The weather at the first bounce, once a turn has changed `weather`.
var weather_start := ""
## The quarter whose break the weather turned at, once it has (0: not yet).
var weather_turned_after := 0


## The turn announced at the break just reached, or {} (none due here).
func weather_turn_now() -> Dictionary:
	if weather_turn.is_empty() or weather_turned_after > 0 or _q_active:
		return {}
	if int(weather_turn.get("after", 0)) != current_quarter - 1:
		return {}
	return {"after": int(weather_turn["after"]), "from": weather, "to": str(weather_turn.get("to", weather))}


## The weather the next quarter is played in: the turn's at the break it is
## announced, else the day's. A break's gate sizes the plans for it.
func weather_ahead() -> String:
	var t := weather_turn_now()
	return str(t["to"]) if not t.is_empty() else weather


## Applies the weather turn due at this break, if any: keeps the day's start, sets the new weather and the break it came after.
func _apply_weather_turn() -> void:
	var t := weather_turn_now()
	if t.is_empty():
		return
	weather_start = weather
	weather = str(t["to"])
	weather_turned_after = int(t["after"])


## Ratings.T multipliers, applied in _rates() after the match-flow overrides.
## chains_per_game scales the quarter's chains, the bursts and the rotation
## cadence together, so legs per game are unchanged: the wet's shorter chains
## (more turnovers) make about 5% more of them with disposals held level, the
## heat about 2.5% fewer (a slower game: fewer tackles, clangers and stoppages).
## The wet's inside50_goal also lowers set-shot accuracy (WEATHER_SIM set_acc
## is the rest of it); its stoppages come from fumbles (WEATHER_SIM fumble).
## In the wind the ball is held a little more (handball_share), fewer spoils come
## off the entries (one_percenter_share) and fewer of its clangers are paid as a
## free (clanger_is_free), each sized to the real windy games.
const WEATHER_RATES := {
	"wet": {"chains_per_game": 1.05, "handball_share": 0.97,
			"mark_share_of_kicks": 0.81, "clanger_per_chain": 1.06,
			"stoppage_share": 1.0, "inside50_goal": 0.945, "inside50_behind": 0.93,
			"one_percenter_share": 1.11, "metres_gain_mean": 1.04},
	"windy": {"chains_per_game": 1.01, "mark_share_of_kicks": 0.945, "handball_share": 1.01,
			"one_percenter_share": 0.982, "clanger_is_free": 0.907},
	"hot": {"chains_per_game": 0.975, "pressure_base": 0.97, "stoppage_share": 0.95, "clanger_per_chain": 0.97},
}
## Rates for the sim's own named constants, read through _wx (WEATHER_RATES
## holds Ratings.T multipliers only), sized like WEATHER_RATES (row 61). A
## condition with no row, a perfect day included, plays every one at 1.0 and
## draws no extra dice.
## - set_acc: goals per set shot: every band, a free kick, a mark in the
##   goal-square pack and the lead's shot (_set_goal).
## - miss_behind: the share of missed set shots that still score a behind
##   (SET_MISS_BEHIND, _set_behind); the wind carries more of them out of bounds.
## - lockup: LOCKUP_PRESS and LOCKUP_SPOIL, contests locking up for a ball-up.
## - tackle_spill: TACKLE_SPILL, held tackles that are ball-ups.
##   (Both 1.0 in the wet: its extra stoppages come from fumbles, and more
##   would push the chains, and so the disposals, past the real figure.)
## - fumble: the chance a ground ball is fumbled at the gather (_wet_fumble).
## - tackle_share: PRESS_TACKLE_SHARE, more of the pressure a tackle and less
##   a rushed disposal (pressure acts unchanged).
## - aerial: the chance a contested or inside-50 kick is marked, by either side
##   (general play and its intercept mark, the forward's one-on-one, the entry
##   and the defender who marks it coming out), as mark_share_of_kicks does for
##   the uncontested ones: a greasy ball is dropped in a pack too.
## - run: the chance a carry takes a running bounce (cosmetic, the gain unchanged).
const WEATHER_SIM := {
	"wet": {"set_acc": 0.975, "lockup": 1.0, "tackle_spill": 1.0, "fumble": 0.06, "tackle_share": 1.12,
			"aerial": 0.83, "run": 0.76},
	"windy": {"tackle_share": 1.03, "miss_behind": 0.91},
}
## A windy day has a breeze end (the "five-goal breeze"): shots kicked with it
## are a little easier, against it much harder. The sides change ends each
## quarter, so it helps one side in the first and third, the other in the
## second and fourth; which one starts with it comes from the match seed. Sized
## to the real swing: in windy games the margin moves about 3.7 points a quarter
## toward one end (the quarter-by-quarter margins' extra spread against a
## perfect day, afl_weather_rates.json "breeze"), with goals about 5% down.
const BREEZE_WITH := 1.05
## The goal chance against the breeze (see the comment above BREEZE_WITH).
const BREEZE_AGAINST := 0.83
## The side with the breeze in the first and third quarters, from the match seed.
var breeze_side := 0


## Whether `side` kicks with the breeze this quarter (windy days only).
func with_breeze(side: int) -> bool:
	return (side == breeze_side) == (current_quarter % 2 == 1)


## The day's rate for a WEATHER_SIM key: `default` when the condition has no
## row or the row leaves it out. An audit sizes it with tune "WX_<key>".
func _wx(key: String, default := 1.0) -> float:
	var row: Dictionary = WEATHER_SIM.get(weather, {})
	if row.is_empty():
		return default
	return _tv("WX_" + key, float(row.get(key, default)))


## Hot days: legs go faster (the Heat Policy's longer breaks don't undo it).
## Real hot days show no late fade in the scoring (last quarter's share +0.2
## points, se 1.0, afl_weather_rates.json); with the drain the sim's is -0.1
## (se 0.3), the same within the noise.
const HOT_DRAIN := 1.12
## The rates for this match, built on first use by _rates and cleared when the season or weather changes them.
var _rates_cache := {}
## The season this match is played in (legacy mode, row 142 L5): a past season
## plays its era's football (EraFootball, multipliers on Ratings.T applied in
## _rates() before the weather's). 0, and 2026 on, play today's.
var season_year := 0:
	set(v):
		season_year = v
		era_rates = EraFootball.rates_for(v)
		_rates_cache = {}
## The season's era multipliers (EraFootball.rates_for), {} from 2026 on.
var era_rates := {}


## An era multiplier on one of the engine's own umpiring chances (EraFootball.SIM
## keys; 1.0 today): `free_rate` scales the contextual frees (high contact,
## holding the ball, marking contests) the way each era's umpires paid them.
## A harness `--tune free_rate=F` multiplies it too (the fit's step run).
func _era(key: String) -> float:
	return float(era_rates.get(key, 1.0)) * float(tune.get(key, 1.0))


## The match's rates: Ratings.T, then the match-flow values, the tune values, the era multipliers and the weather multipliers, built once.
func _rates() -> Dictionary:
	if _rates_cache.is_empty():
		_rates_cache = Ratings.T.duplicate()
		# Match flow (row 11): stoppages come from contests, a won ball is
		# played on, shorter chains and the turnover mix that goes with them.
		for k in Ratings.FLOW:
			_rates_cache[k] = Ratings.FLOW[k]
		for k in tune:
			if _rates_cache.has(k):
				_rates_cache[k] = tune[k]
		# The season's own football (legacy, row 142 L5): {} from 2026 on.
		for k in era_rates:
			if _rates_cache.has(k):
				_rates_cache[k] = float(_rates_cache[k]) * float(era_rates[k])
		var mult: Dictionary = WEATHER_RATES.get(weather, {})
		for k in mult:
			_rates_cache[k] = float(_rates_cache[k]) * float(mult[k])
	return _rates_cache


## Of the wet-day fumbles, the share where the pack forms on it and the umpire
## calls a ball-up; the rest is a loose ball either side can win off the deck.
const WET_FUMBLE_HELD := 0.5


const LOOSE_TRAVEL := {
	"tackle": [  # Tackle spills: 26 filmed
		[0.0, 0.5, 0.9, 0], [0.0, -0.5, 0.9, 0], [3.9, 1.4, 1.8, 0], [3.9, -1.4, 1.8, 0], [-1.5, 0.3, 1.4, 0], [-1.5, -0.3, 1.4, 0],
		[6.7, 7.4, 2.7, 2], [6.7, -7.4, 2.7, 2], [-1.7, 0.3, 0.9, 0], [-1.7, -0.3, 0.9, 0], [-3.0, 0.5, 0.75, 0],
		[-3.0, -0.5, 0.75, 0], [-3.6, 1.0, 0.8, 0], [-3.6, -1.0, 0.8, 0], [-1.9, 0.8, 0.7, 0], [-1.9, -0.8, 0.7, 0],
		[-6.0, 6.5, 3.0, 1], [-6.0, -6.5, 3.0, 1], [-2.0, 2.2, 0.75, 0], [-2.0, -2.2, 0.75, 0], [0.0, 2.5, 0.2, 0],
		[0.0, -2.5, 0.2, 0], [0.9, 2.1, 1.4, 1], [0.9, -2.1, 1.4, 1], [-5.8, 1.5, 1.7, 1], [-5.8, -1.5, 1.7, 1], [-0.7, 1.4, 1.2, 1],
		[-0.7, -1.4, 1.2, 1], [-9.4, 1.7, 1.4, 0], [-9.4, -1.7, 1.4, 0], [-3.2, 1.1, 2.45, 2], [-3.2, -1.1, 2.45, 2],
		[0.5, 1.0, 2.25, 0], [0.5, -1.0, 2.25, 0], [4.0, 1.5, 2.0, 1], [4.0, -1.5, 2.0, 1], [3.2, 1.8, 1.4, 1], [3.2, -1.8, 1.4, 1],
		[-7.9, 3.0, 1.0, 0], [-7.9, -3.0, 1.0, 0], [2.2, 0.3, 0.5, 0], [2.2, -0.3, 0.5, 0], [-0.5, 2.0, 1.25, 0],
		[-0.5, -2.0, 1.25, 0], [0.7, 1.5, 0.25, 0], [0.7, -1.5, 0.25, 0], [-0.5, 6.0, 2.85, 0], [-0.5, -6.0, 2.85, 0],
		[0.2, 0.7, 0.25, 0], [0.2, -0.7, 0.25, 0], [-0.7, 1.0, 0.8, 0], [-0.7, -1.0, 0.8, 0],
	],
	"fumble": [  # Fumbles: 23 filmed
		[-1.2, 1.0, 2.3, 2], [-1.2, -1.0, 2.3, 2], [1.3, 0.0, 0.4, 0], [-7.6, 1.1, 0.95, 0], [-7.6, -1.1, 0.95, 0],
		[2.0, 1.0, 0.6, 0], [2.0, -1.0, 0.6, 0], [-7.9, 5.4, 1.8, 1], [-7.9, -5.4, 1.8, 1], [-0.6, 0.5, 0.4, 0],
		[-0.6, -0.5, 0.4, 0], [-2.2, 1.5, 1.55, 1], [-2.2, -1.5, 1.55, 1], [-7.5, 1.0, 4.0, 2], [-7.5, -1.0, 4.0, 2],
		[8.0, 3.0, 2.6, 1], [8.0, -3.0, 2.6, 1], [3.6, 1.0, 1.9, 0], [3.6, -1.0, 1.9, 0], [-0.6, 0.9, 1.0, 0], [-0.6, -0.9, 1.0, 0],
		[4.1, 1.0, 0.7, 1], [4.1, -1.0, 0.7, 1], [-4.0, 2.3, 3.05, 2], [-4.0, -2.3, 3.05, 2], [1.5, 1.0, 2.55, 2],
		[1.5, -1.0, 2.55, 2], [4.9, 3.5, 2.3, 2], [4.9, -3.5, 2.3, 2], [-2.4, 0.3, 1.1, 0], [-2.4, -0.3, 1.1, 0],
		[-1.5, 0.7, 0.45, 0], [-1.5, -0.7, 0.45, 0], [-4.0, 2.3, 1.5, 1], [-4.0, -2.3, 1.5, 1], [-1.2, 0.5, 1.2, 0],
		[-1.2, -0.5, 1.2, 0], [4.5, 3.0, 3.2, 2], [4.5, -3.0, 3.2, 2], [-4.2, 2.8, 3.2, 1], [-4.2, -2.8, 3.2, 1],
		[-1.7, 0.9, 0.6, 0], [-1.7, -0.9, 0.6, 0], [-2.0, 1.0, 1.5, 0], [-2.0, -1.0, 1.5, 0],
	],
	"spoil": [  # Spoils: 16 filmed
		[-20.0, 3.0, 3.0, 0], [-20.0, -3.0, 3.0, 0], [-3.3, 0.0, 1.0, 0], [-11.0, 0.5, 1.0, 0], [-11.0, -0.5, 1.0, 0],
		[0.0, 0.0, 1.1, 0], [2.4, 0.0, 0.6, 0], [2.0, -21.0, 2.3, 0], [2.0, 21.0, 2.3, 0], [-2.5, -3.0, 1.6, 1], [-2.5, 3.0, 1.6, 1],
		[-2.4, 0.5, 0.6, 0], [-2.4, -0.5, 0.6, 0], [-7.4, 1.5, 2.05, 3], [-7.4, -1.5, 2.05, 3], [3.5, -1.0, 3.0, 3],
		[3.5, 1.0, 3.0, 3], [-3.0, 1.0, 1.2, 0], [-3.0, -1.0, 1.2, 0], [-1.0, 2.0, 8.5, 6], [-1.0, -2.0, 8.5, 6],
		[0.6, 0.3, 0.25, 0], [0.6, -0.3, 0.25, 0], [12.0, -2.0, 3.5, 0], [12.0, 2.0, 3.5, 0], [-2.0, 3.0, 6.25, 3],
		[-2.0, -3.0, 6.25, 3], [24.0, -10.0, 2.7, 0], [24.0, 10.0, 2.7, 0],
	],
	"smother": [  # Smothers: 10 filmed
		[-6.8, 7.8, 2.25, 0], [-6.8, -7.8, 2.25, 0], [8.0, 14.0, 3.4, 0], [8.0, -14.0, 3.4, 0], [6.0, 3.0, 3.0, 0],
		[6.0, -3.0, 3.0, 0], [-3.0, 0.5, 1.1, 1], [-3.0, -0.5, 1.1, 1], [-6.4, 5.5, 2.1, 0], [-6.4, -5.5, 2.1, 0],
		[0.7, 0.6, 1.6, 1], [0.7, -0.6, 1.6, 1], [-2.5, 1.0, 0.35, 0], [-2.5, -1.0, 0.35, 0], [-1.4, 1.3, 0.5, 0],
		[-1.4, -1.3, 0.5, 0], [12.0, 4.0, 2.0, 0], [12.0, -4.0, 2.0, 0], [9.0, 1.5, 1.67, 1], [9.0, -1.5, 1.67, 1],
	],
	"pack_spill": [  # Pack spills: 16 filmed
		[3.5, 1.0, 0.9, 0], [3.5, -1.0, 0.9, 0], [-0.2, -13.2, 1.75, 1], [-0.2, 13.2, 1.75, 1], [-2.9, -0.9, 0.9, 0],
		[-2.9, 0.9, 0.9, 0], [1.5, 0.3, 0.5, 0], [1.5, -0.3, 0.5, 0], [-0.5, 0.5, 2.0, 0], [-0.5, -0.5, 2.0, 0], [6.0, -2.0, 2.8, 2],
		[6.0, 2.0, 2.8, 2], [2.4, 1.7, 1.3, 0], [2.4, -1.7, 1.3, 0], [4.2, 6.5, 1.6, 0], [4.2, -6.5, 1.6, 0], [-5.3, 3.1, 1.0, 0],
		[-5.3, -3.1, 1.0, 0], [-4.9, -0.9, 1.4, 3], [-4.9, 0.9, 1.4, 3], [2.2, -2.3, 2.0, 3], [2.2, 2.3, 2.0, 3],
		[-6.1, -0.9, 1.0, 1], [-6.1, 0.9, 1.0, 1], [-0.4, -5.0, 1.7, 2], [-0.4, 5.0, 1.7, 2], [-3.4, 0.9, 1.25, 0],
		[-3.4, -0.9, 1.25, 0], [-0.6, 0.3, 0.74, 0], [-0.6, -0.3, 0.74, 0], [11.3, 1.0, 2.25, 0], [11.3, -1.0, 2.25, 0],
	],
}
## A loose ball stays in play: it comes to rest at least this far inside either goal line.
const LOOSE_IN_PLAY := 1.0


var momentum := 0.0
## The contest edge at full momentum (tests set 0 to measure without it).
var momentum_edge := MOMENTUM_EDGE
## The contest edge at full momentum, by default.
const MOMENTUM_EDGE := 0.04
## The momentum swing for a goal.
const MOMENTUM_GOAL := 0.40
## The momentum swing for a behind.
const MOMENTUM_BEHIND := 0.10
## Kept each chain: halves in about nine chains (five or six minutes).
const MOMENTUM_DECAY := 0.93
## The share of momentum kept at a break.
const MOMENTUM_BREAK := 0.5
## Row 78 (T8.Q4): a side on top that is also well
## ahead on the scoreboard can run away with it, as real sides do once the
## other side's heads drop. When the side with the run of play leads by more
## than runaway_lead, its edge grows, up to runaway_gain times more at
## runaway_lead + RUNAWAY_SPAN, its run fades more slowly (runaway_decay), and
## a goal the other way turns it a little less (runaway_hold). Close matches
## (inside runaway_lead) are untouched.
## The knobs are vars so tools/balance.sh can screen values (--set).
var runaway_lead := RUNAWAY_LEAD
## How much more the edge grows at full runaway (see the comment above runaway_lead).
var runaway_gain := RUNAWAY_GAIN
## The momentum kept each chain at full runaway (see the comment above runaway_lead).
var runaway_decay := RUNAWAY_DECAY
## How much less a goal the other way turns momentum at full runaway (see the comment above runaway_lead).
var runaway_hold := RUNAWAY_HOLD
## The default runaway_lead, in points.
const RUNAWAY_LEAD := 24.0
## Points beyond runaway_lead at which the runaway is full.
const RUNAWAY_SPAN := 30.0
## The default runaway_gain.
const RUNAWAY_GAIN := 10.0
## The default runaway_decay.
const RUNAWAY_DECAY := 0.99
## The default runaway_hold.
const RUNAWAY_HOLD := 0.7
## Clanger-rate change at full form: 0.95x at +1, 1.05x at -1.
const FORM_COMPOSURE := 0.05
## Stoppage-win chance at full form (home_ground_bonus is 0.030).
const FORM_CONTEST := 0.010


## Sets up a match between `home` and `away` on `seed`: the opening bench
## rows, each side's form, every dice stream, the game plans, levers, duels,
## energy and morale for both sides, the loose interceptors, and the
## injuries planned for the day.
func _init(home: Squad, away: Squad, seed: int = 0) -> void:
	squads = [home, away]
	_clanger_seed = seed
	# Who starts on the bench, for the match view's bench strip (read only).
	for sq in squads:
		var rows := []
		for p in (sq as Squad).bench:
			rows.append({"id": str(p["id"]), "num": int(p["num"]), "name": GameDB.player_display_name(p)})
		opening_bench.append(rows)
	form = [clampf(home.form, -1.0, 1.0), clampf(away.form, -1.0, 1.0)]
	_speccy_quota = speccy_quota(seed)
	breeze_side = posmod(hash("breeze|%d" % seed), 2)
	for side in range(2):
		arch[side] = (squads[side] as Squad).arch.duplicate()
		var morale := _ar(side, "morale", 0.0)
		if morale != 0.0:
			for q in (squads[side] as Squad).ground + (squads[side] as Squad).bench:
				_arch_form[str(q["id"])] = morale / 1000.0
		_refresh_synergies(side, false)
		standing[side] = (squads[side] as Squad).usual_plan if (squads[side] as Squad).usual_plan != "" \
				else PlanFit.standing_plan((squads[side] as Squad).ground, (squads[side] as Squad).plan_know)
		duels[side] = Matchups.defaults((squads[1 - side] as Squad).ground, (squads[side] as Squad).ground)
		var named: Array = (squads[side] as Squad).ground + (squads[side] as Squad).bench
		team_fam_cut[side] = TeamFamiliarity.team_cut(named)
		_fam_cut.merge(TeamFamiliarity.side_cuts(named))
		for plan in PlanFit.LEAGUE:
			(plan_fit[side] as Dictionary)[plan] = PlanFit.fit((squads[side] as Squad).ground, plan)
		for q in (squads[side] as Squad).ground + (squads[side] as Squad).bench:
			_side_of_id[str(q["id"])] = side
		for p in (squads[side] as Squad).ground:
			energy_caps[str(p["id"])] = Workload.energy_cap(p)
			energy[str(p["id"])] = _start_energy(p)
			_played[side][str(p["id"])] = true
		for p in (squads[side] as Squad).bench:
			energy_caps[str(p["id"])] = Workload.energy_cap(p)
			energy[str(p["id"])] = _start_energy(p)
	# AI clubs with the personnel start with a genuine loose interceptor, and
	# so does your side when your assistant has it; you can change him in the
	# coach box.
	for side in range(2):
		if (squads[side] as Squad).ai_plans:
			var best := loose_pick((squads[side] as Squad).ground, (squads[1 - side] as Squad).ground)
			if not best.is_empty():
				set_interceptor(side, str(best["id"]), false)
		elif _assisted(side):
			set_interceptor(side, _assistant_interceptor(side), false)


## Deterministic spectacular-mark allowance: 30% none, 60% one, 10% two.
## Eligibility still requires a genuine contested mark in the match.
static func speccy_quota(seed: int) -> int:
	var bucket := posmod(hash("speccy|%d" % seed), 10)
	return 0 if bucket < 3 else (1 if bucket < 9 else 2)


## Legs at the first bounce: a heavy week on the track, or playing sore.
## starts him short of fresh.
static func _start_energy(p: Dictionary) -> float:
	var e := 100.0
	if bool(p.get("heavy_legs", false)):
		e = 88.0
	if bool(p.get("sore", false)):
		e = minf(e, ClubLife.SORE_LEGS)
	if bool(p.get("slow_start", false)):
		e = minf(e, ClubLife.SLOW_LEGS)
	return minf(e, Workload.energy_cap(p))


## Put `def_id` (of `def_side`) on the other side's forward `fwd_id`. If he
## was on another forward, that forward gets the defender this one had (a
## swap), as a coach moves his key defenders around. `during` records the
## change for the match story. Returns false for an unknown player.
func set_matchup(def_side: int, fwd_id: String, def_id: String, during := true) -> bool:
	if def_side < 0 or def_side > 1:
		return false
	var att: Squad = squads[1 - def_side]
	var own: Squad = squads[def_side]
	var fwd_ok := false
	for p in att.ground + att.bench:
		if str(p["id"]) == fwd_id:
			fwd_ok = true
	var def_ok := false
	for p in own.ground + own.bench:
		if str(p["id"]) == def_id:
			def_ok = true
	if not fwd_ok or not def_ok:
		return false
	# A defender cannot be both the nominated loose man and a strict direct
	# opponent. Putting him back on someone removes the roaming instruction.
	if str(interceptor[def_side]) == def_id:
		set_interceptor(def_side, "", during)
	var d: Dictionary = duels[def_side]
	if str(d.get(fwd_id, "")) == def_id:
		return true
	var had := str(d.get(fwd_id, ""))
	for other in d.keys():
		if str(d[other]) == def_id and str(other) != fwd_id:
			if had != "":
				d[other] = had
			else:
				d.erase(other)
	d[fwd_id] = def_id
	if during:
		# Between quarters current_quarter is already the next one, so a change
		# at a break starts with it; from a moment card, straight away. A
		# second change at the same break replaces the first.
		var from := maxi(1, current_quarter)
		for i in range(duel_changes.size() - 1, -1, -1):
			var ch: Dictionary = duel_changes[i]
			if int(ch["from"]) == from and int(ch["side"]) == def_side and str(ch["fwd"]) == fwd_id:
				duel_changes.remove_at(i)
		duel_changes.append({"q": maxi(1, current_quarter), "from": from, "side": def_side,
				"fwd": fwd_id, "def": def_id})
	return true


## The coach picks the loose defender himself ("" for none): it stays his
## call for the rest of the match.
func coach_interceptor(side: int, def_id: String) -> bool:
	if side < 0 or side > 1:
		return false
	(_own[side] as Dictionary)["interceptor"] = true
	return set_interceptor(side, def_id, current_quarter > 1 or _q_active)


## Whether the assistant has any routine call left to make for `side`: on
## your side the match-ups always are, and the loose man until you take him.
func assistant_active(side: int) -> bool:
	if not _assisted(side):
		return false
	return not bool((_own[side] as Dictionary)["interceptor"]) or not (duels[side] as Dictionary).is_empty()


## Whether the coach named the loose defender himself, rather than his
## assistant. Always true for a side without an assistant.
func coach_call(side: int) -> bool:
	if side < 0 or side > 1 or not _assisted(side):
		return true
	return bool((_own[side] as Dictionary)["interceptor"])


## Whether `side` takes its assistant's calls: an assistant is on and the
## side does not have the AI picking its plans.
func _assisted(side: int) -> bool:
	var sq: Squad = squads[side]
	return sq.assistant and not sq.ai_plans


## Nominate one defender to roam behind the ball. If he had a direct forward,
## another available defender inherits that job; with nobody spare, that
## forward becomes unassigned. No extra player is created.
func set_interceptor(def_side: int, def_id: String, during := true) -> bool:
	if def_side < 0 or def_side > 1:
		return false
	if def_id != "":
		var found := false
		for p in (squads[def_side] as Squad).ground + (squads[def_side] as Squad).bench:
			if str(p.get("id", "")) == def_id and str(p.get("role", "")) == "DEF":
				found = true
				break
		if not found:
			return false
	if str(interceptor[def_side]) == def_id:
		return true
	var old := str(interceptor[def_side])
	interceptor[def_side] = def_id
	interceptor_base[def_side] = {"id": def_id,
			"n": int(float((player_stats.get(def_id, {}) as Dictionary).get("intercepts", 0.0)))}

	if def_id != "":
		var d: Dictionary = duels[def_side]
		var used := {}
		for fid in d.keys():
			var did := str(d[fid])
			if did != def_id:
				used[did] = true
		for fid in d.keys().duplicate():
			if str(d.get(fid, "")) != def_id:
				continue
			_loose_was[def_side] = {"id": def_id, "fwd": str(fid)}
			var replacement := ""
			for p in Matchups.defenders((squads[def_side] as Squad).ground):
				var pid := str(p.get("id", ""))
				if pid != def_id and not used.has(pid):
					replacement = pid
					used[pid] = true
					break
			if replacement == "":
				d.erase(fid)
			else:
				d[fid] = replacement

	if during:
		var from := maxi(1, current_quarter)
		for i in range(interceptor_changes.size() - 1, -1, -1):
			var ch: Dictionary = interceptor_changes[i]
			if int(ch.get("from", 0)) == from and int(ch.get("side", -1)) == def_side:
				interceptor_changes.remove_at(i)
		interceptor_changes.append({"q": maxi(1, current_quarter), "from": from,
				"side": def_side, "from_id": old, "id": def_id})
	return true


## The loose defender's intercepts since he was sent loose (-1: nobody is).
func intercepts_since_call(side: int) -> int:
	var id := str(interceptor[side])
	if id == "":
		return -1
	var base: Dictionary = interceptor_base[side]
	var was := int(base.get("n", 0)) if str(base.get("id", "")) == id else 0
	return maxi(0, int(float((player_stats.get(id, {}) as Dictionary).get("intercepts", 0.0))) - was)


## The loose man `side` has on the ground, when he is a defender; an empty
## dictionary otherwise.
func _roaming_interceptor(side: int) -> Dictionary:
	if side < 0 or side > 1:
		return {}
	var id := str(interceptor[side])
	if id == "":
		return {}
	var p := _on_ground(side, id)
	if p.is_empty() or str(p.get("role", "")) != "DEF":
		return {}
	return p


## Chance the loose defender actually reaches this aerial contest. A forward
## sent to him drags him away: a Defensive forward keeps him out of most
## contests, any other forward follows him less well (MINDER_ROAM).
func _roam_chance(def_side: int, minded := true) -> float:
	var p := _roaming_interceptor(def_side)
	if p.is_empty():
		return 0.0
	# A strong strategy only with a strong intercepting defender (director,
	# 2026-10-10): a poor reader of the ball seldom gets there at all.
	return _roam_drag(def_side, LOOSE_REACH_MIN + LOOSE_REACH_RANGE * _loose_read(p), minded)


## Chance the loose defender leaves his post for this entry at all, whatever
## his read (LOOSE_GO). Above _roam_chance he goes but is late (director,
## 2026-10-11): a poor reader goes as often as a good one, and pays for it.
func _roam_go_chance(def_side: int, minded := true) -> float:
	if _roaming_interceptor(def_side).is_empty():
		return 0.0
	return _roam_drag(def_side, LOOSE_GO, minded)


## A loose defender's chance cut by what keeps him from the contests: zone
## intercepts share them out (ROAM_REACH), and a forward sent to him drags
## him away (MINDER_ROAM).
func _roam_drag(def_side: int, chance: float, minded := true) -> float:
	if zone_intercepts:
		chance *= ROAM_REACH
	var minder := _spare_minder(1 - def_side) if minded else {}
	if not minder.is_empty():
		chance *= float(MINDER_ROAM["specialist" if Traits.has(minder, "def_forward") else "other"])
	return chance


## The spare arriving as the extra body: how much harder he makes the mark
## (a better reader of the ball, more), never easier.
func _roam_mark_shift(roamer: Dictionary) -> float:
	return -LOOSE_MARK_EDGE * _loose_read(roamer)


func _roam_spoil_p(roamer: Dictionary) -> float:
	return clampf(LOOSE_EXTRA * Matchups.defender_air(roamer) / 70.0
			* (LOOSE_SPOIL_FLOOR + (1.0 - LOOSE_SPOIL_FLOOR) * _loose_read(roamer))
			+ 0.05 * _ds(roamer, "interceptor"), 0.0, 0.6)


## How well the loose defender reads the ball, 0 (a side's worst defender on
## the ground, about 52) to 1 (its best interceptor, about 78): it scales his reach, his edge in
## the contest and his spoil.
func _loose_read(p: Dictionary) -> float:
	return clampf((Matchups.interceptor_score(p) - LOOSE_READ_FLOOR) / LOOSE_READ_SPAN, 0.0, 1.0)


## Making their loose defender accountable is one of your forwards' job
## (ARD-M4-004, director 2026-10-06): he goes up the ground with him, so he is
## seldom a target inside 50 himself (MINDER_INVOLVE) - the cost is that
## forward's game, not a hidden penalty on the whole line.
const MINDER_ROAM := {"specialist": 0.40, "other": 0.70}
## The share of a minder forward's usual chances to be the shooter, the
## carrier or the target while he minds their loose defender (see the
## comment above MINDER_ROAM).
const MINDER_INVOLVE := 0.25
## The stand-in minder each side last picked, per side: {key, id}, so the
## same pick is reused while nothing changes.
var _minder_memo := [{}, {}]

## Add a timeline entry for each side whose calls changed since the last one.
func _note_tactics() -> void:
	for side in range(2):
		var tag := _tag_id(side)
		var tagger := ""
		if tag != "":
			var t = tagger_of(side)
			if t != null:
				tagger = str(t["id"])
		var kinds: Array = (bursts[side] as Dictionary).keys()
		kinds.sort()
		var entry := {"side": side, "plan": _plan(side), "bursts": kinds, "tag": tag,
				"tagger": tagger, "loose": str((_roaming_interceptor(side)).get("id", "")),
				"accountable": _spare_accountable(side),
				"duels": (duels[side] as Dictionary).duplicate()}
		var key := var_to_str(entry)
		if key == str(_timeline_last[side]):
			continue
		_timeline_last[side] = key
		entry["at"] = events.size()
		timeline.append(entry)


## Whether `attacking_side` has a forward minding the other side's loose
## defender.
func _spare_accountable(attacking_side: int) -> bool:
	return not _spare_minder(attacking_side).is_empty()


## The forward `attacking_side` has sent to the opposition's loose defender:
## the one named, or - when he is off the ground or none was named - the next
## a coach would send (Matchups.minder_candidates). {} with no call made or no
## loose defender to go to.
func _spare_minder(attacking_side: int) -> Dictionary:
	if attacking_side < 0 or attacking_side > 1:
		return {}
	var t: Dictionary = tactics[attacking_side]
	if not bool(t.get("spare_accountable", false)) or _roaming_interceptor(1 - attacking_side).is_empty():
		return {}
	var named := _on_ground(attacking_side, str(t.get("spare_minder_id", "")))
	if not named.is_empty() and str(named.get("role", "")) == "FWD":
		return named
	# The stand-in, worked out once and kept while he is still out there and
	# the call is the same (every pick asks; the candidates sort the line).
	var key := str(t.get("spare_minder_id", ""))
	var memo: Dictionary = _minder_memo[attacking_side]
	if str(memo.get("key", "-")) == key:
		var kept := _on_ground(attacking_side, str(memo.get("id", "")))
		if not kept.is_empty() and str(kept.get("role", "")) == "FWD":
			return kept
	var cands := Matchups.minder_candidates((squads[attacking_side] as Squad).ground)
	var pick: Dictionary = {} if cands.is_empty() else cands[0]
	_minder_memo[attacking_side] = {"key": key, "id": str(pick.get("id", ""))}
	return pick


## An AI club moves a key defender when their forward has had the better of
## him: three or more contests last quarter and two in three won.
func _ai_rematch(def_side: int) -> void:
	var held := {}
	if str(interceptor[def_side]) != "":
		held[str(interceptor[def_side])] = true
	for fid in duels[def_side].keys():
		if _beaten(def_side, str(fid)):
			_rematch(def_side, str(fid), held)


## Whether the forward `fid` had the better of his direct opponent last
## quarter: three or more contests and two in three won.
func _beaten(def_side: int, fid: String) -> bool:
	var d: Dictionary = duels[def_side]
	var log: Dictionary = duel_log.get(fid, {})
	var n := 0
	var won := 0
	for c in log.get("contests", []):
		if int(c[0]) == current_quarter - 1 and str(c[1]) == str(d.get(fid, "")):
			n += 1
			if bool(c[2]):
				won += 1
	return n >= 3 and float(won) / float(n) >= 0.67


## Below this a rematch is a rounding tie, not a better pairing.
const REMATCH_MIN_GAIN := 0.0001


## Move a beaten key defender: the defender who gives `fid` the lowest mark
## chance (Matchups.mark_chance), never one in `held` (the loose man, calls
## the coach made himself). A defender already on another forward is swapped
## across only when the two pairings' mark chances fall in sum; a free one
## only when he is better on `fid` than the man there now.
func _rematch(def_side: int, fid: String, held: Dictionary) -> void:
	var d: Dictionary = duels[def_side]
	var fwd := _on_ground(1 - def_side, fid)
	var cur_id := str(d.get(fid, ""))
	var cur := _on_ground(def_side, cur_id)
	if fwd.is_empty() or cur.is_empty():
		return
	var on := {}
	for other in d:
		on[str(d[other])] = str(other)
	var now := Matchups.mark_chance(fwd, cur)
	var cands := []
	for p in Matchups.defenders((squads[def_side] as Squad).ground):
		var pid := str(p["id"])
		if pid != cur_id and not held.has(pid):
			cands.append([Matchups.mark_chance(fwd, p), pid, p])
	cands.sort_custom(func(a, b): return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and str(a[1]) < str(b[1])))
	for c in cands:
		var gain := now - float(c[0])
		var f2_id := str(on.get(str(c[1]), ""))
		if f2_id != "":
			var f2 := _on_ground(1 - def_side, f2_id)
			if f2.is_empty():
				continue
			gain += Matchups.mark_chance(f2, c[2]) - Matchups.mark_chance(f2, cur)
		# A real gain, not a rounding tie: two defenders the engine reads the
		# same (both at the top of the scale) are no reason to move.
		if gain > REMATCH_MIN_GAIN:
			set_matchup(def_side, fid, str(c[1]))
			return


## Your assistant's routine calls for the quarter about to start, made at
## the break so the coach box shows them as your starting point: the pep
## talk and tag a rival coach would call in your position (ai_tactics), the
## loose defender a rival coach would pick, and a key defender moved off a
## forward who has had the better of him (_rematch). He acts in your club's
## best interest, as every coach does. Whatever you have set yourself he
## leaves alone: a loose man you have named, and the tag and the spare's
## minder once you have picked them (set_tactics' tag_set / minder_set).
## The game plan is always the coach's: it stays what you last chose until
## you change it (director, 2026-11-07: "After every quarter it changes my
## gameplan from balanced to controlled tempo").
func _assistant_calls(side: int) -> void:
	var own: Dictionary = _own[side]
	var t: Dictionary = (tactics[side] as Dictionary).duplicate()
	var call := ai_tactics(side)
	call.erase("interceptor_id")
	call.erase("gameplan")
	if bool(own["tag"]):
		call.erase("tag_id")
	if bool(own["minder"]):
		call.erase("spare_accountable")
		call.erase("spare_minder_id")
	t.merge(call, true)
	set_tactics(side, t)
	if not bool(own["interceptor"]):
		var pick := _assistant_interceptor(side)
		var keep := str(_stand_in[side])
		if keep != "" and not _pulls_loose(side) and keep == str(interceptor[side]) 				and _role_in_side(side, keep) == "DEF":
			pick = keep
		else:
			_stand_in[side] = ""
		set_interceptor(side, pick, true)
	var d: Dictionary = duels[side]
	var held := {}
	# The loose man stays loose, whoever named him.
	if str(interceptor[side]) != "":
		held[str(interceptor[side])] = true
	for fid in d.keys():
		if _beaten(side, str(fid)):
			_rematch(side, str(fid), held)


## A player's line while he is on the ground or the bench; "" = not in the side now.
func _role_in_side(side: int, id: String) -> String:
	var sq: Squad = squads[side]
	for p in sq.ground + sq.bench:
		if str(p["id"]) == id:
			return str(p.get("role", ""))
	return ""


## Who takes the loose man's job when he moves into the midfield: the best
## interceptor left in defence, whatever his score (director, 2026-12-02: "Best
## defender takes it", "Best defender, no bar"). "" = no defender on the ground.
func loose_stand_in(side: int) -> String:
	var backs := (squads[side] as Squad).ground.filter(func(p): return str(p.get("role", "")) == "DEF")
	var best := Matchups.interceptor_candidates(backs)
	return str(best[0]["id"]) if not best.is_empty() else ""


## The loose defender a rival coach would use (_ai_interceptor).
func _assistant_interceptor(side: int) -> String:
	return _ai_interceptor(side, (squads[side] as Squad).ground)


## `t` may carry tag_set / minder_set: the coach picked the tag or the
## spare's minder himself, so from then on they are his call, not his
## assistant's (_assistant_calls).
func set_tactics(side: int, t: Dictionary) -> void:
	if side < 0 or side > 1:
		return
	tactics[side] = t.duplicate()
	for key in ["tag", "minder"]:
		if bool((tactics[side] as Dictionary).get(key + "_set", false)):
			(_own[side] as Dictionary)[key] = true
		(tactics[side] as Dictionary).erase(key + "_set")
	if t.has("interceptor_id"):
		set_interceptor(side, str(t.get("interceptor_id", "")), current_quarter > 1 or _q_active)
	if str(t.get("focus_mid_swap", "")) != "":
		_pillar_switch(side, current_quarter > 1 or _q_active)
	# A tag needs its man still in the match, and a midfielder.
	var tag := str(t.get("tag_id", ""))
	if tag != "" and not tag_target_ok(1 - side, tag):
		_drop_tag(side, tag)


## The midfield pillar from another line (director, 2026-12-02: "Yes, move him in";
## who takes his spot: "You choose him"). A man on the ground up forward or down back
## who also plays midfield moves into the midfield, and the midfielder the coach chose
## (focus_mid_swap, no ruck) takes his spot. No dice are drawn. Before the first bounce
## it is the opening line-up; in the match it is a positional switch in the feed. The
## call is spent once made. Match-ups stay as an interchange leaves them: a forward
## rotated into another line plays there until he is back.
func _pillar_switch(side: int, during: bool) -> bool:
	var t: Dictionary = tactics[side]
	var pid := str(t.get("focus_mid", ""))
	var oid := str(t.get("focus_mid_swap", ""))
	t.erase("focus_mid_swap")
	if pid == "" or oid == "":
		return false
	var sq: Squad = squads[side]
	var pi := -1
	var oi := -1
	for i in range(sq.ground.size()):
		var id := str((sq.ground[i] as Dictionary)["id"])
		if id == pid:
			pi = i
		elif id == oid:
			oi = i
	if pi < 0 or oi < 0:
		return false
	var pillar: Dictionary = sq.ground[pi]
	var other: Dictionary = sq.ground[oi]
	var from := str(pillar["role"])
	if not ["FWD", "DEF"].has(from) or not Traits.plays(pillar, "MID"):
		return false
	if str(other["role"]) != "MID" or Traits.plays(other, "RUCK"):
		return false
	var now_mid := Ratings._for_slot(pillar, "MID")
	var now_out := Ratings._for_slot(other, from)
	# He takes the midfielder's place in the midfield: a wing stays a wing.
	now_mid.erase("line")
	if other.has("line"):
		now_mid["line"] = other["line"]
	now_out.erase("line")
	sq.ground[pi] = now_mid
	sq.ground[oi] = now_out
	# The loose man moved into the midfield: the best defender left takes his job at
	# once, the coach's call staying the coach's (director, 2026-12-02: "Best defender
	# takes it", "At the switch").
	if str(interceptor[side]) == pid:
		var own := bool((_own[side] as Dictionary)["interceptor"])
		var by := loose_stand_in(side)
		set_interceptor(side, by, during)
		(_own[side] as Dictionary)["interceptor"] = own
		_stand_in[side] = "" if own else by
	if during:
		var pname := GameDB.player_display_name(now_mid)
		var oname := GameDB.player_display_name(now_out)
		events.append({
			"q": current_quarter, "min": current_minute, "kind": "switch", "side": side, "fp": fp,
			"player_id": pid, "other_id": oid, "name": pname, "other_name": oname,
			"num": int(now_mid.get("num", 0)), "other_num": int(now_out.get("num", 0)),
			"club": _side_club(side, now_mid),
			"text": "Positional switch: %s to the midfield, %s %s" % [pname, oname,
					"forward" if from == "FWD" else "back"],
		})
	_recheck_tags()
	_refresh_synergies(side, during)
	return true


## Gameplan trade-offs. Every plan gives something up, and the main three
## counter each other: Attack Corridor beats Controlled Tempo (no pressure to
## punish it), Controlled Tempo beats the High Press (it plays through
## the pressure), and the press beats Attack Corridor (it squeezes the
## corridor into turnovers). Keys: goal (own conversion), opp_goal (theirs),
## exposed (their conversion when you turn it over), gain (metres),
## clangers, press (pressure you apply), taken (pressure you take),
## contest (stoppage win), pace (how fast legs go).
## What each plan gains (scaled by how well the list suits it, PlanFit); the
## rest of its keys are what it gives up.
const PLAN_UPSIDE := {
	"attacking": ["goal", "gain"],
	"defensive": ["press", "opp_goal"],
	"contest": ["contest"],
	"controlled": ["taken", "clangers", "goal", "pace"],
}
## Each game plan's multipliers on the match rates (see the comment above
## PLAN_UPSIDE), by plan key.
const PLANS := {
	# Bug bash 5 (G1): the corridor won nearly every match-up, so its upside is
	# smaller and its turnovers cost more (exposed: every shot of theirs).
	"attacking": {"goal": 1.04, "gain": 1.05, "clangers": 1.12, "pace": 1.12, "exposed": 1.12},
	# The press's own shots: legs spent chasing, shots taken rushed (0.88;
	# director 2026-10-11, the real cost of winning it high, was 0.96). Bug bash
	# 5 (G2): it lost nearly every match-up, so their shots miss more often and
	# its own ball movement and legs pay less for the press.
	"defensive": {"press": 1.09, "opp_goal": 0.95, "goal": 0.88, "gain": 0.97, "pace": 1.08},
	# G4: more of the ball for less given up, so winning it shows on the scoreboard.
	"contest": {"contest": 0.035, "gain": 0.96, "exposed": 1.02},
	"controlled": {"taken": 0.96, "gain": 0.94, "goal": 1.01, "clangers": 0.93, "pace": 0.95},
}


## How much of a plan's upside the day allows (ARD-M4-016, the director:
## "contested footy is better in the wet as it's less precise; in dry weather
## ball handling is easier and it's easier to mark the ball"). A perfect day is
## the calibrated game, so the dry plans' edge there is what the wet takes
## away. The rule is shown to the player in words, never as a recommendation.
const WEATHER_PLAN := {
	"wet": {"contest": 1.35, "defensive": 1.2, "press": 1.2, "attacking": 0.6, "fast": 0.6,
			"controlled": 0.85},
	"windy": {"controlled": 1.25, "attacking": 0.85, "fast": 0.85},
	"hot": {"attacking": 1.2, "fast": 1.2, "defensive": 0.8, "press": 0.8},
}


## A plan's value for this side. Its upside grows with how well the players
## suit it (PlanFit) and how sharply the coaches execute it
## (Squad.tactics_exec, 1.0 = as written); what it gives up is the plan's
## own and does not move.
func _pv(side: int, key: String, fallback := 1.0) -> float:
	var plan := _plan(side)
	var v := float((PLANS.get(plan, {}) as Dictionary).get(key, fallback))
	var scale := 1.0
	# The coach's Strategic archetype grows his own plan's upside and cost (row 119).
	var amp := 1.0
	if str((arch[side] as Dictionary).get("fplan", "")) == plan:
		amp = _ar(side, "sup") if (PLAN_UPSIDE.get(plan, []) as Array).has(key) else _ar(side, "scost")
	if (PLAN_UPSIDE.get(plan, []) as Array).has(key):
		scale = float((squads[side] as Squad).tactics_exec) \
				* float((plan_fit[side] as Dictionary).get(plan, 1.0)) \
				* float((WEATHER_PLAN.get(weather, {}) as Dictionary).get(plan, 1.0))
		# A plan the side knows less than well gives less of its upside.
		var know: Dictionary = (squads[side] as Squad).plan_know
		if not know.is_empty():
			scale *= float(know.get(plan, 1.0))
	return fallback + (v - fallback) * scale * amp


## How much of `plan`'s written upside a squad carries out today: its list's
## fit, its coaches' execution, how well it knows the plan, the weather and a
## Strategic coach's own plan, the same factors _pv multiplies (the gate's
## "Gain for this list today", director 2026-11-10; tests/test_coach_effects.gd
## holds the two together).
static func upside_scale(sq: Squad, plan: String, weather_key := "perfect") -> float:
	plan = plan_key(plan)
	var s := float(sq.tactics_exec) * PlanFit.fit(sq.ground, plan) \
			* float((WEATHER_PLAN.get(weather_key, {}) as Dictionary).get(plan, 1.0))
	if not sq.plan_know.is_empty():
		s *= float(sq.plan_know.get(plan, 1.0))
	if str(sq.arch.get("fplan", "")) == plan:
		s *= float(sq.arch.get("sup", 1.0))
	return s


## How much of `plan`'s written cost a squad pays: the plan's own, grown only
## by a Strategic coach's own plan (row 119).
static func cost_scale(sq: Squad, plan: String) -> float:
	plan = plan_key(plan)
	if str(sq.arch.get("fplan", "")) == plan:
		return float(sq.arch.get("scost", 1.0))
	return 1.0


## Pressure multiplier `side` faces from the opposition's plan, counters in.
## Controlled Tempo takes the sting out of a press as far as its ball users
## can: a side of ordinary ones or better takes out CONTROLLED_HOLD of it,
## poor ones less (PlanFit, "controlled"). The press is where the ball is
## (PRESS_PLAN_ZONE): numbers pushed up into his back third and taken out
## of our own defensive third. What it pushes up grows with how well the
## list suits the plan; what it leaves at the back does not.
## The share of a press's extra bite Controlled Tempo takes out with ordinary
## ball users or better (bug bash 5, G3: all of it made the counter three
## times any other).
const CONTROLLED_HOLD := 0.4
## Attack Corridor into a press: the extra pressure its runners meet.
const CORRIDOR_PRESSED := 1.10
## ... and the share of its shots' edge it keeps.
const CORRIDOR_PRESS_GOAL := 0.5


## The pressure the other side puts on `side` in `zone`: their plan's press,
## shaped by how well it suits that zone, eased by a Controlled hold and
## lifted for Attack Corridor running into it.
func _press_on(side: int, zone := 1) -> float:
	var m := _pv(1 - side, "press")
	if m > 1.0:
		var suit := (m - 1.0) / (float((PLANS["defensive"] as Dictionary)["press"]) - 1.0)
		var z := float(PRESS_PLAN_ZONE[zone])
		m = 1.0 + (z - 1.0) * suit if z > 1.0 else z
	if m > 1.0 and _plan(side) == "controlled":
		var hold := CONTROLLED_HOLD * clampf(float((plan_fit[side] as Dictionary).get("controlled", 1.0)), 0.0, 1.0)
		m = 1.0 + (m - 1.0) * (1.0 - hold)
	elif m > 1.0 and _plan(side) == "attacking":
		m *= CORRIDOR_PRESSED
	return m


## The side whose chain got out of its back third unpressured against a
## press (PRESS_BROKEN_EXPOSED), or -1. Reset at each chain's start.
var _broke_press := -1


## Morale from the coach's Philosophical archetype, as match form by player id
## (10 morale points = 1%, like ClubLife.form), and the dice for his extra injuries.
var _arch_form := {}
## Each named player's side by id, for a lift that is one side's (big_game).
var _side_of_id := {}
## Whether this is a big game for each side (Season.big_games, director 1 Dec
## 2026, #2344): a final, the club's first home-and-away game, a rivalry, a
## marquee game or Gather Round, or a must-win game. A Big Game player lifts
## all match in it.
var big_game := [false, false]
## Each side's coach archetype levers (Archetypes.levers, from Squad.arch, row 119).
var arch := [{}, {}]


## One of `side`'s archetype levers by `key`, or `d` when it has none.
func _ar(side: int, key: String, d := 1.0) -> float:
	return float((arch[side] as Dictionary).get(key, d))


## The game plan key `side` is playing, after old names are mapped.
func _plan(side: int) -> String:
	return plan_key(str((tactics[side] as Dictionary).get("gameplan", "balanced")))


## ARD-M4-015 (the director, 2026-10-06: "merge the duplicates"): "Fast
## movement" was Attack Corridor and "High press" was Defensive Press under
## older names, the same effects; renamed High Press again (director 2026-11-12:
## "Rename High Press"). Old saves and replays map across.
## Through stars (#874) is cut (director, 2026-11-07: the three play-through
## calls are back instead): an old save or replay on it plays Balanced.
## "custom": the own game plan, removed (director 2026-11-15: "remove custom
## gameplans from the game ... for now"); a save or call that still names it
## plays Balanced.
const PLAN_ALIAS := {"fast": "attacking", "press": "defensive", "through_stars": "balanced",
		"custom": "balanced"}


## Maps a game plan name to the key the match uses (PLAN_ALIAS), or returns
## it unchanged.
static func plan_key(key: String) -> String:
	return str(PLAN_ALIAS.get(key, key))


## The quarter-time message `side` gave; "steady" when none was given.
func _pep(side: int) -> String:
	return str((tactics[side] as Dictionary).get("pep", "steady"))


## The three play-through calls (director, 2026-10-07): a midfield pillar,
## a forward target and a backline distributor, each chosen on its own.
const FOCUS_SLOTS := ["focus_mid", "focus_fwd", "focus_def"]
## The ground roles each call works from: off them (benched, moved) it waits.
const FOCUS_SLOT_ROLES := {"focus_mid": ["MID", "RUCK"], "focus_fwd": ["FWD"], "focus_def": ["DEF"]}


## Who this side plays through, {id: slot}. The single older call (focus_id,
## older saves') counts as the slot his role fills, unless that slot has its
## own call.
func _focus_slots(side: int) -> Dictionary:
	var t: Dictionary = tactics[side]
	var out := {}
	for slot in FOCUS_SLOTS:
		var id := str(t.get(slot, ""))
		if id != "":
			out[id] = slot
	var legacy := str(t.get("focus_id", ""))
	if legacy != "" and not out.has(legacy):
		var p = _ground_player(side, legacy)
		if p != null:
			var slot := focus_slot_for(str(p["role"]))
			if str(t.get(slot, "")) == "":
				out[legacy] = slot
	return out


## The play-through slot a ground role fills.
static func focus_slot_for(role: String) -> String:
	for slot in FOCUS_SLOT_ROLES:
		if (FOCUS_SLOT_ROLES[slot] as Array).has(role):
			return slot
	return "focus_mid"


## The players this side plays through (every pick, working or waiting).
func focus_ids(side: int) -> Array:
	return _focus_slots(side).keys() if side >= 0 and side <= 1 else []


## Whether `slot`'s call is working now: its man is on the ground in a spot
## the call works from (a forward target resting on the bench is not).
func focus_active(side: int, slot: String) -> bool:
	var id := str((tactics[side] as Dictionary).get(slot, ""))
	if id == "":
		return false
	var p = _ground_player(side, id)
	return p != null and (FOCUS_SLOT_ROLES[slot] as Array).has(str(p["role"]))


## The player with id `id` on `side`'s ground, or null when he is not on.
func _ground_player(side: int, id: String):
	for p in (squads[side] as Squad).ground:
		if str(p["id"]) == id:
			return p
	return null


## The id of the player `side` has put a tag on; "" for no tag.
func _tag_id(side: int) -> String:
	return str((tactics[side] as Dictionary).get("tag_id", ""))


## The share of our tagger's game our own tag costs us: he plays the man, not
## the ball.
const TAGGER_COST := 0.4
## His own share of the ball while he tags.
const TAGGER_BALL := 0.6

## A tag in the midfield battle: contest points `side` loses to tags this
## chain. Their tag on one of ours takes that share of his game (1 - the tag
## share) out of our midfield - the better he is, the more it hurts. Our own
## tag costs us TAGGER_COST of our tagger's game: he plays the man, not the
## ball. So a specialist tagger on their star is worth it; your best
## midfielder on an ordinary one is not.
func _tag_drag(side: int) -> float:
	var parts := _tag_parts(side)
	return parts[0] + parts[1]


## _tag_drag in its two halves: [their tag on one of ours, our own tag's
## cost in our tagger's game]. Each half belongs to the coach who called it
## (the tag line of the full-time summary).
func _tag_parts(side: int) -> Array:
	var sq: Squad = squads[side]
	var n_centre := 0
	var n_mids := 0
	for p in sq.ground:
		if str(p["role"]) == "MID":
			n_mids += 1
			if not Roles.on_wing(p):
				n_centre += 1
	if n_mids == 0:
		return [0.0, 0.0]
	var theirs := 0.0
	var ours := 0.0
	var tagged := _on_ground(side, _tag_id(1 - side))
	if not tagged.is_empty() and can_be_tagged(tagged):
		theirs = (1.0 - _tag_share(1 - side)) * _mid_value(tagged, n_centre, n_mids)
	if _tag_id(side) != "" and not _on_ground(1 - side, _tag_id(side)).is_empty():
		var t = tagger_of(side)
		if t != null:
			ours = TAGGER_COST * _mid_value(t, n_centre, n_mids)
	return [theirs, ours]


## One midfielder's part in his side's contest number (Squad._aggregate): his
## contested ball in the centre-square mean, his disposal in the midfield's.
func _mid_value(p: Dictionary, n_centre: int, n_mids: int) -> float:
	var v := 0.25 * _a(p, "disposal") / float(maxi(1, n_mids))
	if not Roles.on_wing(p):
		v += 0.48 * _a(p, "contested_ball") / float(maxi(1, n_centre))
	return v


## How much of the ball the player `side` tags still gets (Roles.tag_keep: the
## Pressure of the man on him and his legs now, so a tiring tagger lets him off
## the leash).
func _tag_share(side: int) -> float:
	var t = tagger_of(side)
	if t == null:
		return Roles.TAG_LOOSEST
	return _tag_keep(t, float(energy.get(str(t["id"]), 100.0)))


## Roles.tag_keep, his fresh hold kept for the match (row 217 speed: the
## assistant's tag order is asked on every possession). Kept by what it reads,
## so a man whose Pressure, role or Tagger DNA changes is worked out again.
## A man with no id or no curated DNA (a test's) is worked out every time.
var _tag_fresh := {}


## Roles.tag_keep for `p` at `legs` (energy out of 100), with his fresh hold
## taken from the match's store (_tag_fresh_of) instead of worked out again.
func _tag_keep(p: Dictionary, legs: float) -> float:
	return _tag_fresh_of(p) + Roles.TAG_TIRED * (1.0 - clampf(legs / 100.0, 0.0, 1.0))


## Roles.tag_fresh for `p`, kept in _tag_fresh under what it reads (id, role,
## Pressure, Tagger DNA, games). A man with no id or no curated Tagger DNA
## is worked out every time.
func _tag_fresh_of(p: Dictionary) -> float:
	var id := str(p.get("id", ""))
	var dc = p.get("dna_curated")
	if id == "" or not (dc is Dictionary) or p.has("traits_fixed"):
		return Roles.tag_fresh(p)
	var tc = (dc as Dictionary).get("tagger", {})
	if not (tc is Dictionary):
		return Roles.tag_fresh(p)
	var ck := "%s|%s|%s|%d|%s|%s|%d" % [id, str(p.get("role", "")), str((p.get("attr", {}) as Dictionary).get("pressure", "")),
			int((tc as Dictionary).get("tier", 0)), str((tc as Dictionary).get("fixed", false)), str(p.has("attr")),
			FootballDNA.career_games(p)]
	var v = _tag_fresh.get(ck)
	if v == null:
		v = Roles.tag_fresh(p)
		_tag_fresh[ck] = v
	return float(v)


# ---------------------------------------------------------------------------
# Stat bookkeeping
# ---------------------------------------------------------------------------
const BREAK_LEAN := 1.2
## The least likely a broken tackle is to go either way (see BREAK_LEAN).
const BREAK_MIN := 0.12


## Adds `n` to `side`'s team stat `key`.
func _t(side: int, key: String, n := 1.0) -> void:
	var d: Dictionary = team_stats[side]
	d[key] = float(d.get(key, 0.0)) + n


## Ground won going forward by this possession: the ball's actual movement
## toward the side's goal. Going backwards earns nothing.
func _metres(side: int, player, m: float) -> void:
	if m <= 0.0:
		return
	_t(side, "metres_gained", m)
	_p(player, "metres_gained", m)


## Counts one effective disposal for `side` and for `player`.
func _effective(side: int, player) -> void:
	_t(side, "effective_disposals")
	_p(player, "effective_disposals")


## The stats a TV stat card can show (rule 2.95).
const CARD_KEYS := ["disposals", "effective_disposals", "goals", "score_involvements", "marks",
		"tackles", "clearances", "contested_possessions", "inside50", "intercepts", "rebounds",
		"spoils", "contested_marks", "hitouts"]

## The numbers a TV stat card can show, for one player as they stand now,
## with his role in this match: {role, disposals, effective_disposals, goals, ...}
## (each stat in CARD_KEYS) as ints.
func card_line(player: Dictionary) -> Dictionary:
	var st: Dictionary = player_stats.get(str(player.get("id", "")), {})
	var out := {"role": str(player.get("role", "MID"))}
	for k in CARD_KEYS:
		out[k] = int(round(float(st.get(k, 0.0))))
	return out


## The fewest disposals at which an event starts noting a man's count (CareerHighs'
## floor for a best with the ball; the card's own bar starts at 25).
const TOUCH_FLOOR := 20
## Player id -> the highest disposal count an event has noted for him.
var _touch_seen := {}
## Player id -> the man, both sides, built on first use by _touch_marks.
var _touch_men := {}


## The men whose disposal count has climbed past the last one noted, TOUCH_FLOOR or
## more: [{"player_id", "n", "name", "club", "card"}], in the order the match met
## them. A count taken back and given again is noted once.
func _touch_marks() -> Array:
	var out := []
	for id in player_stats.keys():
		var n := int(round(float((player_stats[id] as Dictionary).get("disposals", 0.0))))
		if n < TOUCH_FLOOR or n <= int(_touch_seen.get(id, 0)):
			continue
		_touch_seen[id] = n
		if _touch_men.is_empty():
			for sq in squads:
				for q in sq.list + sq.ground + sq.bench:
					_touch_men[str(q["id"])] = q
		if not _touch_men.has(str(id)):
			continue
		var p: Dictionary = _touch_men[str(id)]
		out.append({"player_id": str(id), "n": n, "name": GameDB.player_display_name(p),
				"club": club_of(p), "card": card_line(p)})
	return out


## Disposal efficiency, 0-100: the share of disposals that kept the ball.
static func disposal_efficiency(st: Dictionary) -> int:
	var d := float(st.get("disposals", 0.0))
	if d <= 0.0:
		return 0
	return int(round(100.0 * float(st.get("effective_disposals", 0.0)) / d))


## A roaming contest decided: the roamer's win or loss, and against whom.
func _roam_note(roamer: Dictionary, target, won: bool) -> void:
	_p(roamer, "roam_wins" if won else "roam_losses")
	if target == null or (target is Dictionary and (target as Dictionary).is_empty()):
		return
	var key := "%s|%s" % [str(roamer.get("id", "")), str(target.get("id", ""))]
	var rec: Array = roam_pairs.get(key, [0, 0])
	rec[0] = int(rec[0]) + 1
	if won:
		rec[1] = int(rec[1]) + 1
	roam_pairs[key] = rec


## Adds `n` to `player`'s stat `key`; does nothing for a null player.
func _p(player, key: String, n := 1.0) -> void:
	if player == null:
		return
	var id: String = player["id"]
	if not player_stats.has(id):
		player_stats[id] = {}
	var d: Dictionary = player_stats[id]
	d[key] = float(d.get(key, 0.0)) + n


## A side's Pressure Rating for a match (or part of one), from its own and
## its opponent's team stats: pressure acts per 100 opposition disposals,
## with pressure that stopped their move (a tackle that forced a ball-up, or
## a turnover) counting twice. A typical side lands near 60. Our own game
## measure, read straight from what happened.
static func pressure_rating(team: Dictionary, opp_team: Dictionary) -> int:
	var opp_disposals := float(opp_team.get("disposals", 0.0))
	if opp_disposals <= 0.0:
		return 0
	var acts := float(team.get("pressure_acts", 0.0)) + float(team.get("pressure_wins", 0.0))
	return clampi(roundi(100.0 * acts / opp_disposals), 0, 100)


## `side`'s score in points: six a goal, one a behind.
func score(side: int) -> int:
	return int(goals(side) * 6 + behinds(side))


## The goals `side` has kicked.
func goals(side: int) -> int:
	return int(float(team_stats[side].get("goals", 0.0)))


## The behinds `side` has kicked.
func behinds(side: int) -> int:
	return int(float(team_stats[side].get("behinds", 0.0)))


## The club a player represents in this match: the side whose list he is on,
## never p["club"], which can be his source club (a league re-draft, a trade).
func club_of(p: Dictionary) -> String:
	if _side_of.is_empty():
		for side in range(squads.size()):
			var sq: Squad = squads[side]
			for q in sq.list + sq.ground + sq.bench:
				_side_of[str(q["id"])] = side
	var id := str(p.get("id", ""))
	if _side_of.has(id):
		return _side_club(int(_side_of[id]), p)
	return str(p.get("club", ""))


## Player id to the side he plays for today, built on first use by club_of.
var _side_of := {}       # player id -> the side he plays for today (club_of)


## The club code `side` plays under today, or the player's own club when
## the squad has no code.
func _side_club(side: int, p: Dictionary) -> String:
	var code := str((squads[side] as Squad).code)
	return code if code != "" else str(p.get("club", ""))


## Adds one event to the match log: the quarter and minute, its kind, side
## and field position, the player in it, its text and the score at that
## moment, plus the extras some kinds carry (bounce men, a set-shot choice,
## a goal's stat card, the turnover a score came from, the duel).
func _emit(kind: String, side: int, fp: float, actor, text: String) -> void:
	events.append({
		"q": current_quarter,
		"min": current_minute,
		"kind": kind,
		"side": side,
		"fp": fp,
		"name": "" if actor == null else GameDB.player_display_name(actor),
		"player_id": "" if actor == null else str(actor.get("id", "")),
		"num": 0 if actor == null else int(actor["num"]),
		"club": "" if actor == null else club_of(actor),
		"text": text,
		"score": [score(0), score(1)],
		"goals": [goals(0), goals(1)],
		"behinds": [behinds(0), behinds(1)],
		"mom": snappedf(momentum, 0.01),
	})
	if not _bounce_men.is_empty():
		events[events.size() - 1]["bounce"] = _bounce_men
		_bounce_men = []
	if not _set_choice.is_empty():
		events[events.size() - 1]["choice"] = str(_set_choice["key"])
		if ["goal", "behind", "rebound"].has(kind):
			events[events.size() - 1]["setshot"] = true
			for k in ["passer_id", "to_id"]:
				if _set_choice.has(k):
					events[events.size() - 1][k] = str(_set_choice[k])
	# A goal carries its kicker's numbers as they stand at that goal, for the TV
	# stat card over the 3D picture (row 207, rules 2.94-2.95). Read only: it
	# draws nothing and changes nothing in the match.
	if kind == "goal" and actor != null:
		events[events.size() - 1]["card"] = card_line(actor)
	# A big day with the ball, for the same card (director, 2026-12-08: "The moment he
	# gets his 25th"): each man whose count has climbed since the last event, from
	# TOUCH_FLOOR up. Read only, as the goal's card is.
	var touched := _touch_marks()
	if not touched.is_empty():
		events[events.size() - 1]["touch"] = touched
	# A score from a turnover: whose intercept it came from.
	if (kind == "goal" or kind == "behind") and not _chain_from.is_empty() \
			and int(_chain_from["side"]) == side:
		events[events.size() - 1]["from_id"] = str(_chain_from["id"])
	# A named contest belongs to the score or rebound it produced.
	if not _duel.is_empty() and ["goal", "behind", "rebound"].has(kind) and actor != null \
			and [str(_duel["fwd"]), str(_duel["def"])].has(str(actor.get("id", ""))):
		events[events.size() - 1]["duel"] = _duel.duplicate()
		if kind == "goal" and str(actor.get("id", "")) == str(_duel["fwd"]):
			var c: Array = (duel_log[str(_duel["fwd"])]["contests"] as Array)
			c[c.size() - 1][3] = true
		_duel = {}


# ---------------------------------------------------------------------------
# Selection helpers
# ---------------------------------------------------------------------------
## The players in `group` whose role is one of `roles`.
static func _by_roles(group: Array, roles: Array) -> Array:
	var out := []
	for p in group:
		if roles.has(p["role"]):
			out.append(p)
	return out


## Who can do what, as weights by listed line rather than hard gates: every
## line can make any ordinary play, each leans where it belongs. The lines
## that could always do it keep full weight.
## Carrying by zone (from the carrying side's view).
## Middle zone calibrated 2026-10-06 against real 2026 per-role disposals: a
## forward carries less through the middle than a midfielder (0.6).
## Defenders run on with it (2026-11-08): once they clear the ball out of
## their 50 (D50_KICK_GAIN) a half-back keeps running with the play through
## the middle (0.9) and into the forward half (0.6). At the old 0.45 / 0.2 the
## ball they cleared went almost only to midfielders, wings and small
## forwards: defenders had 32% of their side's disposals (real 35.9%), and
## wings, taggers and small forwards went over the clubs' range. Measured on
## tools/balance.sh match 1000 (league setup): defenders back to 36%, wings
## 22.3, taggers 17.8, small forwards 14.9, all inside the range.
## Realism tune (director, 2026-11-09): midfielders took too much of the ball
## between the arcs and forwards too little (MID 24.7 disposals a game, real
## 20.5; FWD 10.1, real 11.7), so MID comes down here and LEAD_UP_SIZES lets key
## forwards lead up to more. Measured on tools/balance.sh match 1000.
const CARRY_ROLES := {
	"middle": {"MID": 0.7, "RUCK": 0.8, "DEF": 0.75, "FWD": 0.7},
	"attack": {"MID": 0.6, "FWD": 1.0, "DEF": 0.45, "RUCK": 0.22},
	"inside": {"FWD": 1.0, "MID": 0.85, "RUCK": 0.3, "DEF": 0.05},
}
## Back-zone carrying retuned (row 92, T9.Q22, director 2026-11-06: defenders
## carry the ball more than real AFL). A defender still leads the back zone's
## ball, a midfielder drops back to take more of it. The back zone's weights
## (CARRY_ROLES holds the other zones'). Row 92 set them on the intercept
## rating, and they still split the back zone's ball between the lines as
## they did then (_back_roles); unchanged since.
const CARRY_BACK_RETUNED := {"DEF": 0.55, "MID": 1.0, "RUCK": 0.3, "FWD": 0.12}
## The rating a back-zone carrier is picked on (director 2026-11-07): his use
## of the ball, the running game (Work Rate) and kicking blend kick_in_taker uses, not his
## intercepting, so the best spoiler is not also the one the ball goes to.
## Who in a line gets it changes; how much each line gets does not.
## The power on the rating in the carrier pick (2026-11-09). At 2 the ball went
## too much to the better-rated line; at 1.4 and 1.6 midfielders came closer
## still; row 136 settled on 1.5, with key forwards' leads holding margins up.
const CARRY_PICK_POW := 1.5
## The pick key that rates a carrier on his use of the ball (_ball_use)
## rather than on a single rating.
const BALL_USE := "ball_use"
## The weight of Work Rate in the ball-use rating.
const BALL_USE_CARRY := 0.58
## The weight of Kicking in the ball-use rating.
const BALL_USE_DISPOSAL := 0.42
## Forward archetypes (ARD-M3-002), by size as Training's jobs: a key
## forward from 192 cm, a small forward up to 181 cm, a general forward
## between. Key forwards present in the air inside 50 and bring the ball to
## ground; small forwards hunt it at ground level and run up the ground to
## take their marks on the lead; either can still score the other way.
const FWD_KEY_CM := 192.0
## The tallest a small forward can be, in cm (see the comment above FWD_KEY_CM).
const FWD_SMALL_CM := 181.0
## Lead-up work in the middle and attack zones: small half-forwards get to
## more of it, key forwards stay deeper.
const LEAD_UP_SIZES := {"small": 1.25, "general": 1.15, "key": 1.35}
## Who is at the fall of the ball when a contest spills or is spoiled.
const GROUND_SIZES := {"small": 1.8, "general": 1.0, "key": 0.45}
## His own game in the air moves an unmatched entry's mark chance by
## (forward_air - FWD_AIR_CENTRE) / FWD_AIR_SCALE.
const FWD_AIR_CENTRE := 47.2
## The divisor in the shift above (see FWD_AIR_CENTRE).
const FWD_AIR_SCALE := 170.0
## An unmarked, unspoiled entry hits the deck this often (more off a tall
## target), and a ground-ball forward gets the shot instead of the target.
const SPILL_P := {"key": 0.45, "general": 0.30, "small": 0.18}
## Entries are kicked to a target: a key forward is the one they look for
## more often, a small forward less (he gets his off the deck).
const TARGET_SIZES := {"key": 1.12, "general": 1.0, "small": 0.95}
## Whether the first forward to a spill wins it at ground level (by size,
## then his Pressure); lose it and the defence clears it. A forward line of
## talls brings it down with nobody small to win it.
const GROUND_WIN := {"small": 0.85, "general": 0.70, "key": 0.50}


## A forward's size by height: "key" from FWD_KEY_CM, "small" up to
## FWD_SMALL_CM, "general" between or when his height is unknown.
static func fwd_size(p: Dictionary) -> String:
	var h := float(p.get("height_cm", 0.0))
	if h >= FWD_KEY_CM:
		return "key"
	if h > 0.0 and h <= FWD_SMALL_CM:
		return "small"
	return "general"


## Who takes the shot from an entry: a resting ruck or a defender pushed
## forward kicks the odd goal.
const SHOT_ROLES := {"FWD": 1.0, "MID": 1.0, "RUCK": 0.35, "DEF": 0.06}
## Who wins a clearance: forwards and defenders at a stoppage now and then
## (2026-11-09: 0.14, 0.24 and 0.3, against real 2026 by line, from 0.25, 0.12, 0.10).
## A ruck wins a quarter of what a midfielder would around the ground: he
## taps it to them (calibrated 2026-10-06 to 3.8 a game, real 3.6; centre
## bounces pick from the attendees by contested work alone).
const CLEARANCE_ROLES := {"MID": 1.0, "RUCK": 0.14, "FWD": 0.24, "DEF": 0.3}
## A ball-up inside a side's own forward 50 is the forwards' ground: they win
## it as often as a midfielder would, so the stoppages the ruck now taps on
## don't all go to midfielders (item 18, 2026-10-06: keeps rating parity).
const CLEARANCE_ROLES_F50 := {"MID": 1.0, "RUCK": 0.14, "FWD": 1.0, "DEF": 0.3}
## The clearance winner takes the chain's first disposal, as a clearance is
## in real football (director, 2026-10-06; evidence #363). The carrier pick is
## still drawn, so the rest of the chain's dice are where they were. Off only
## as the audit baseline (the old rule: the first carrier from the whole ground).
static var clearance_keeps := true
## Who is credited a one-percenter (a spoil, smother or shepherd).
const ONE_PCT_ROLES := {"DEF": 1.0, "RUCK": 0.5, "MID": 0.3, "FWD": 0.1}


func _pick_ctx(side: int) -> Dictionary:
	var their_tag := _tag_id(1 - side)
	var tagger_id := ""
	if _tag_id(side) != "":
		var tagger = tagger_of(side)
		if tagger != null:
			tagger_id = str(tagger["id"])
	var minder := _spare_minder(side)
	return {"focus": _focus_slots(side), "their_tag": their_tag, "minder": str(minder.get("id", "")),
			"tag_share": _tag_share(1 - side) if their_tag != "" else 1.0,
			"tagger": tagger_id}


## How much more or less likely `p` is to be picked for `purpose`, from the
## calls on him: play through him, tags, minding, ball magnet and wet
## weather, the wing's jobs, the clearance and ruck traits and the usage
## curve. `ctx` is _pick_ctx's result; it is worked out when empty.
func _tactic_player_mult(side: int, p: Dictionary, purpose: String, ctx: Dictionary = {}) -> float:
	if ctx.is_empty():
		ctx = _pick_ctx(side)
	var out := 1.0
	var id: String = p["id"]
	var slot = (ctx["focus"] as Dictionary).get(id)
	# A call works only while he fills a spot it works from.
	var focused := false
	if slot != null and slot != "":
		focused = (FOCUS_SLOT_ROLES[slot] as Array).has(str(p["role"]))
	# "transition" is a carry in the middle of the ground (pick_carrier).
	if purpose == "carrier" or purpose == "transition":
		# The wings run the ball through the middle and are not at the stoppage.
		if purpose == "transition" and Roles.on_wing(p):
			out *= Roles.WING_TRANSITION
		# "Play through him" is a job by the slot he fills (focus_role_text).
		# A midfielder or ruck gets more of the ball in every chain, and is not
		# made the shooter: his forwards still take the shots. A forward gets
		# the ball up forward and the shots at goal; a defender has first use
		# coming out of the back half. A small early boost, then the usage
		# curve fades him back toward a low-30s disposal game.
		if focused:
			out *= _focus_mult(str(slot), purpose, str(ctx.get("zone", "")))
		# Ball magnet (and the wet-weather player in the wet) wins more of the
		# ball: a bigger share, and the usage curve fades the player that much
		# later, so the gain survives a big game (bug bash 5: a pick weight alone
		# was cancelled by the curve).
		var reach := 1.0
		reach *= 1.0 + (BALL_MAGNET - 1.0) * _ds(p, "ball_magnet")
		if weather == "wet" and _trait(p, "wet_weather"):
			reach *= Traits.WET_BALL
		out *= reach
		if id == ctx["their_tag"] and can_be_tagged(p):
			out *= float(ctx["tag_share"])
		# Our tagger is playing the man, not the ball.
		if id == ctx["tagger"]:
			out *= TAGGER_BALL
		# Our forward minding their loose defender is up the ground with him.
		if purpose == "carrier" and id == ctx.get("minder", ""):
			out *= MINDER_INVOLVE
		return out * _usage_mult(p, focused, reach)
	if purpose == "clearance":
		if Roles.on_wing(p):
			out *= Roles.WING_STOPPAGE
		if focused:
			out *= _focus_mult(str(slot), purpose, str(ctx.get("zone", "")))
		var dna := 1.0 + (BULL_CLEARANCE - 1.0) * _ds(p, "bull")
		# A mobile ruck wins it himself; Stoppage Craft is first to the tap.
		if str(p.get("role", "")) == "RUCK":
			dna *= 1.0 + MOBILE_RUCK_CLEAR * _ds(p, "mobile_ruck")
		dna *= 1.0 + STOPPAGE_CRAFT * _ds(p, "stoppage_craft")
		out *= _dna_mult(dna)
		return out
	if focused:
		out *= _focus_mult(str(slot), purpose, str(ctx.get("zone", "")))
	# A Crumber lives at the feet of the pack: he is there when it spills.
	if purpose == "crumb":
		out *= 1.0 + (CRUMBER_AT_FEET - 1.0) * _ds(p, "crumber")
	# A mobile ruck pushes forward as a marking target.
	if purpose == "aerial_target" and str(p.get("own_role", p.get("role", ""))) == "RUCK":
		out *= 1.0 + MOBILE_RUCK_TARGET * _ds(p, "mobile_ruck")
	if (purpose == "shooter" or purpose == "crumb") and id == ctx["their_tag"] and can_be_tagged(p):
		out *= float(ctx["tag_share"])
	if (purpose == "shooter" or purpose == "aerial_target" or purpose == "crumb") and id == ctx.get("minder", ""):
		out *= MINDER_INVOLVE
	return out


## What playing through a player is worth, by the slot he fills and where the
## pick is made. FOCUS_CARRY is the chain bias; a forward also has FOCUS_SHOT
## when the shooter is picked (a redistribution of the shots, not more of them),
## and a defender FOCUS_EXIT for the carrier out of the back half only.
const FOCUS_CARRY := 1.14
## The lift to a played-through forward's share of the shots.
const FOCUS_SHOT := 1.25
## The lift to a played-through defender's carries out of the back half.
const FOCUS_EXIT := 1.25


## The lift a play-through-him call in `slot` gives a pick for `purpose` in
## `zone`; 1 where the call does not work.
func _focus_mult(slot: String, purpose: String, zone: String) -> float:
	var carrying := purpose == "carrier" or purpose == "transition"
	match slot:
		"focus_fwd":
			if purpose == "shooter":
				return FOCUS_SHOT
			if carrying and zone != "back" and zone != "middle":
				return FOCUS_CARRY
		"focus_def":
			if carrying and zone == "back":
				return FOCUS_EXIT
		_:
			if carrying:
				return FOCUS_CARRY
	return 1.0


## The usage curve: disposals before a player's share starts to fade, and how
## fast it fades; a played-through man's runs on longer (GateOdds.focus_texts).
const USAGE_START := 18.0
## Disposals before a played-through man's share starts to fade.
const USAGE_START_FOCUSED := 21.0
## How fast a player's share fades past the start.
const USAGE_WIDTH := 6.4
## How fast a played-through man's share fades past his start.
const USAGE_WIDTH_FOCUSED := 5.4
## Ball magnet's share of the ball (Traits "ball_magnet"), on the pick and the curve.
## Measured to land the copy's 10% more disposals (bug bash 5 audit: a reach
## of 1.10 gave +8.7% and 1.115 gave +8.6%, since part of the ball comes off
## the pick).
const BALL_MAGNET := 1.135


## Soft possession cap. Team disposal volume is unchanged — this only stops one
## player absorbing every chain once they have already had a huge game.
## Must match tools/sim_harness.py::usage_multiplier (the unfocused curve).
func _usage_mult(p: Dictionary, focused: bool, reach := 1.0) -> float:
	var d := 0.0
	var id := str(p["id"])
	if player_stats.has(id):
		d = float((player_stats[id] as Dictionary).get("disposals", 0.0))
	var start := (USAGE_START_FOCUSED if focused else USAGE_START) * reach
	if d <= start:
		return 1.0
	var over := d - start
	var width := (USAGE_WIDTH_FOCUSED if focused else USAGE_WIDTH) * reach
	return maxf(0.02, exp(-(over * over) / (width * width)))


func home_edge() -> float:
	var bonus := float(Ratings.T["home_ground_bonus"])
	return (bonus if (squads[0] as Squad).home else 0.0) \
			- (bonus if (squads[1] as Squad).home else 0.0)


## `side`'s edge at the contest: its game plan, pep talk, calls and traits
## (`stoppage` for a ball-up or throw-in).
func _contest_bonus(side: int, stoppage := false) -> float:
	return _contest_plan(side) + _contest_pep(side) + _contest_calls(side, stoppage) \
			+ _contest_traits(side, stoppage)


## Engine room: at stoppages only (bug bash 5), as its copy says.
func _contest_traits(side: int, stoppage: bool) -> float:
	return _spow(side, "engine_room") if stoppage and synergies[side].has("engine_room") else 0.0


## The contest edge `side`'s game plan gives; nothing when it gives none.
func _contest_plan(side: int) -> float:
	return _pv(side, "contest", 0.0)


## Fire them up lifts a side at the contest only while it is chasing the
## game; level or in front it has nothing to answer, so the lift is gone
## while the costs (legs, tempers: PEP_FIRE) stay.
func _contest_pep(side: int) -> float:
	if not _contest_pep_on(side):
		return 0.0
	return fire_up_contest(side)


## Whether Fire them up is lifting `side` at the contest: it was the call
## and the side is behind.
func _contest_pep_on(side: int) -> bool:
	return _pep(side) == "fire_up" and score(side) < score(1 - side)


## What Fire them up adds at the contest for this side while it chases the
## game, as the gate shows it.
func fire_up_contest(_side: int) -> float:
	return PEP_FIRE_CONTEST


## Calm the group: a quarter-long, milder Slow it down (the "hold" call),
## as Fire them up is a milder Throw numbers at it - fewer clangers, less
## pressure felt and legs that last longer, for less ground gained.
const PEP_CALM := {"clangers": 0.92, "taken": 0.95, "gain": 0.92, "pace": 0.95}
## Fire them up's lift at the contest while chasing the game (_contest_pep).
const PEP_FIRE_CONTEST := 0.018
## Fire them up: legs go quicker and tempers fray.
const PEP_FIRE := {"clangers": 1.10, "pace": 1.20}
## Bring the heat (director, 2026-10-10): harder pressure on their ball carriers, so
## more turnovers forced and tackles laid; legs burn out much faster for it.
## Sized 2026-10-11 on 480 paired matches: margin about even (+1.3 ± 1.9),
## the most pressure of the variants tried, legs burning far quicker.
const PEP_HEAT := {"pace": 1.60}
## Bring the heat's lift to the pressure on their ball carriers (_pep_heat).
const PEP_HEAT_PRESS := 1.08
## Heat on top of the High Press: the same hunting, so the gains overlap and
## only this share of heat's pressure bonus is added (the legs cost stays in full).
const PEP_HEAT_ON_PRESS := 0.5


## The pep talk's multiplier on one chain quantity (1.0 when it has none).
func _pep_mult(side: int, key: String) -> float:
	if _pep(side) == "calm":
		return float(PEP_CALM.get(key, 1.0))
	if _pep(side) == "fire_up":
		return float(PEP_FIRE.get(key, 1.0))
	if _pep(side) == "heat":
		return float(PEP_HEAT.get(key, 1.0))
	return 1.0


## How much harder a side presses the ball carrier this quarter (Bring the heat).
func _pep_heat(side: int) -> float:
	if _pep(side) != "heat":
		return 1.0
	if _pv(side, "press") > 1.0:
		return 1.0 + (PEP_HEAT_PRESS - 1.0) * PEP_HEAT_ON_PRESS
	return PEP_HEAT_PRESS


## The contest edge from `side`'s calls this quarter: a stack at stoppages
## only, and a surge anywhere.
func _contest_calls(side: int, stoppage: bool) -> float:
	var b := 0.0
	if _burst(side, "stack") and stoppage:
		b += STACK_CONTEST
	if _burst(side, "surge"):
		b += SURGE_CONTEST
	return b


## Hothead (Traits): the player gives away this many times their share of
## clangers, on top of their teammates' (so the side gives away more clangers
## and free kicks, not just the player).
const HOTHEAD_ERRORS := 1.5
## ...and this many times their chance of each free kick a temper gives away
## (high contact, holding the ball, marking contests). Larger than
## HOTHEAD_ERRORS because some frees against have nothing to do with temper
## (out on the full, a ruck free paid to the side): measured to land the
## copy's 50% more frees against (bug bash 5 audit: 1.5 gave +33%).
const HOTHEAD_FREES := 1.75
## The benchmark clanger rate is real 2026 play, which already has its
## hotheads in it: the average 2026 side fields about two, which lifts its
## clangers by this much. The base rate is divided by it, so a disciplined
## side gives away fewer than the benchmark and a side of hotheads more,
## while the league-wide clanger and free-kick rates stay calibrated.
const HOTHEAD_BASE := 1.10
## Roughly one 50m penalty every couple of matches at ordinary discipline.
const FIFTY_BASE := 0.012
## A reportable tackle is rare. Poor discipline and Hothead raise the chance,
## but neither can turn ordinary aggression into a weekly suspension machine.
const REPORT_BASE := 0.0035
## Contextual frees replace part of the old generic clanger/free bucket.
const HIGH_CONTACT_BASE := 0.022
## The base chance of a holding-the-ball free when the carrier had no prior
## chance to dispose of it (the chain's first touch).
const HTB_NO_PRIOR := 0.10
## The base chance of a holding-the-ball free later in the chain, when he
## had prior opportunity.
const HTB_PRIOR := 0.24
## The base chance of a free in a marking contest, before each player's
## discipline and the era.
const MARK_FREE_BASE := 0.020
## The share of the clanger-is-a-free rate still paid as a generic free,
## now that contextual frees take the rest.
const GENERIC_FREE_MULT := 0.40


## Who gives away a side's clanger: poor discipline makes it likelier, a
## Hothead HOTHEAD_ERRORS times likelier again. Returns [weights for the
## on-ground players, the side's Hothead uplift] - the uplift is the
## weights' total over what it would be without Hotheads (1.0 with none).
func _clanger_weights(side: int) -> Array:
	var weights := []
	var w_base := 0.0
	var w_all := 0.0
	for p in (squads[side] as Squad).ground:
		var w := float(pow(maxf(1.0, 101.0 - _a(p, "discipline")), 1.6))
		w_base += w
		if _trait(p, "hothead"):
			w *= HOTHEAD_ERRORS
		if weather == "wet" and _trait(p, "wet_weather"):
			w *= Traits.WET_CLANGERS
		w_all += w
		weights.append(w)
	return [weights, w_all / w_base if w_base > 0.0 else 1.0]


const RUCK_FREE_SHARE := 0.90     # of the frees in a chain that began at a ball-up
## A ruck free is paid where the ruckmen contested, so only when the chain
## ended near it: the ball is not brought back up the ground for it.
const RUCK_FREE_REACH := 15.0
## The share of frees in the receiving side's forward 50 paid as a marking
## contest free, defender to forward.
const F50_MARK_FREE_SHARE := 0.85 # of the frees in the receiving side's forward 50


static func fifty_mark(receiving_side: int, mark_fp: float, goal_line: float) -> float:
	var dir := 1.0 if receiving_side == 0 else -1.0
	return clampf(mark_fp + 50.0 * dir, -goal_line, goal_line)


const REPORT_CHARGES := ["rough conduct", "high contact", "a dangerous tackle"]
## The charge a reported tackle is written up as: a dangerous tackle for
## the worst (severity 0.94 and over), otherwise one picked by a hash of
## the offender, quarter and minute, with no match dice.
static func report_charge(offender_id: String, quarter: int, minute: int, severity: float) -> String:
	if severity >= 0.94:
		return "a dangerous tackle"
	var pick := absi(hash("%s|%d|%d" % [offender_id, quarter, minute])) % REPORT_CHARGES.size()
	return str(REPORT_CHARGES[pick])


func _credit_general_loose(side: int, target: Dictionary, defender: Dictionary, roamer: Dictionary) -> void:
	var opp := 1 - side
	var mark0 := _general_mark_chance(target, defender, 0.0)
	var mark_r := _general_mark_chance(target, defender, _roam_mark_shift(roamer))
	var spoil_p := _general_spoil_chance(target, defender)
	var denied := (mark0 - mark_r) + (1.0 - mark_r) * (1.0 - spoil_p) * _roam_spoil_p(roamer)
	var p_r := _roam_chance(opp)
	_credit(opp, "loose", p_r * denied * TURNOVER_VALUE, str(roamer.get("id", "")))
	var minder := _spare_minder(side)
	if not minder.is_empty():
		_credit(side, "minder", (_roam_chance(opp, false) - p_r) * denied * TURNOVER_VALUE, str(minder.get("id", "")))


## A general-play aerial contest (_general_aerial): the loose man reads it
## better (LOOSE_READ), so he is the one who meets it more often. Worth the
## change in the defending side's chance of coming away with the ball (an
## intercept mark, or half the spills), as at a stoppage.
func _credit_aerial_loose(def_side: int, fp: float, receiver: Dictionary) -> void:
	var loose := str(_roaming_interceptor(def_side).get("id", ""))
	var zone := _aerial_zone(def_side, fp)
	if loose == "" or zone == "forward":
		return
	var roles: Dictionary = AERIAL_ROLES[zone]
	var receive := _contest_of(receiver, "contested_marking")
	var w_sum := 0.0
	var wl_sum := 0.0
	var e := 0.0
	var el := 0.0
	var found := false
	for p in (squads[def_side] as Squad).ground:
		var w := float(roles.get(str(p["role"]), 0.0)) * pow(maxf(1.0, _a(p, "reading_play")), AERIAL_READ)
		var wl := w
		if str(p["id"]) == loose:
			wl *= 1.0 + LOOSE_READ * _a(p, "reading_play") / 100.0
			found = true
		var stop := _lead_stop(p)
		var mp := clampf(LEAD_MARK_BASE + (receive - stop) / 240.0
				+ 0.05 * _ds(receiver, "aerial"), 0.16, 0.55) * _wx("aerial")
		var sp := clampf(LEAD_SPOIL_BASE + (stop - receive) / 220.0
				+ 0.07 * _ds(p, "interceptor"), 0.20, 0.65)
		var ip := sp * INTERCEPT_MARK * (0.529 + 0.8 * _a(p, "reading_play") / 100.0) * _wx("aerial")
		var ours := ip + 0.5 * (1.0 - mp - ip)
		w_sum += w
		wl_sum += wl
		e += w * ours
		el += wl * ours
	if found and w_sum > 0.0 and wl_sum > 0.0:
		_credit(def_side, "loose", (el / wl_sum - e / w_sum) * POSSESSION_VALUE, loose)


## An inside-50 entry, before it is played: what the defending coach's loose
## man and his own match-up on this forward, and the attacking coach's
## defensive forward, are each worth in expected points against not having
## made that call. Same rules as the contest in resolve_forward50; the draws
## themselves are untouched. minder_dp: how much more often the defensive
## forward would be the target without the call (_minder_pick_shift).
func _credit_entry(side: int, shooter: Dictionary, feeder, defender, line_def, matched: Dictionary,
		roamer: Dictionary, minder_dp := 0.0) -> void:
	var opp := 1 - side
	var roams := not roamer.is_empty() and str(roamer.get("id", "")) != str(defender.get("id", ""))
	var p_r := _roam_chance(opp) if roams else 0.0
	var p_go := _roam_go_chance(opp) if roams else 0.0
	var actual := _entry_ev(side, shooter, feeder, defender, matched, roamer, p_r, p_go)
	if roams:
		# Without the call: no third man, and the forward he left back with him.
		var lw: Dictionary = _loose_was[opp]
		var bare := 0.0
		if str(lw.get("id", "")) == str(roamer.get("id", "")) and str(lw.get("fwd", "")) == str(shooter.get("id", "")):
			bare = _entry_ev(side, shooter, feeder, roamer, roamer, roamer, 0.0, 0.0)
		else:
			bare = _entry_ev(side, shooter, feeder, defender, matched, roamer, 0.0, 0.0)
		_credit(opp, "loose", bare - actual, str(roamer.get("id", "")))
	var minder := _spare_minder(side)
	if not minder.is_empty():
		# The defensive forward: the entry as played against the same entry
		# without the call. Their loose man is free to roam...
		var unminded := actual
		if roams:
			unminded = _entry_ev(side, shooter, feeder, defender, matched, roamer,
					_roam_chance(opp, false), _roam_go_chance(opp, false))
		var worth := actual - unminded
		# ...and the defensive forward is the target on minder_dp more of the
		# entries, at the others' expense: his entry against theirs (theirs is
		# this entry's, or their average so far when the entry is his).
		var mid := str(minder.get("id", ""))
		var others: Array = _minder_others[side]
		var their_ev := unminded
		if str(shooter.get("id", "")) == mid:
			their_ev = float(others[0]) / float(others[1]) if int(others[1]) > 0 else NAN
		else:
			others[0] = float(others[0]) + unminded
			others[1] = int(others[1]) + 1
		if minder_dp > 0.0 and not is_nan(their_ev):
			var m_def := _on_ground(opp, str((duels[opp] as Dictionary).get(mid, "")))
			var m_roams := not roamer.is_empty() and str(roamer.get("id", "")) != str((m_def if not m_def.is_empty() else line_def).get("id", ""))
			var his := _entry_ev(side, minder, feeder, m_def if not m_def.is_empty() else line_def, m_def, roamer,
					_roam_chance(opp, false) if m_roams else 0.0, _roam_go_chance(opp, false) if m_roams else 0.0)
			worth -= minder_dp * (his - their_ev)
		_credit(side, "minder", worth, mid)


## Running sum and count of the other forwards' entries without the call, by
## side (the defensive forward's cost is his entry against theirs).
var _minder_others := [[0.0, 0], [0.0, 0]]


## How much more often `side`'s defensive forward would be the target of an entry
## without the call (resolve_forward50's pick: the weighted roles, or a key
## target on key_target() of entries): a full target with no MINDER_INVOLVE
## and, with a match-up, one of the key targets again. 0.0 with no call. Pure.
func _minder_pick_shift(side: int, keys: Array, T: Dictionary) -> float:
	var minder := _spare_minder(side)
	if minder.is_empty():
		return 0.0
	var mid := str(minder.get("id", ""))
	var ctx := _pick_ctx(side)
	var w_sum := 0.0
	var w_min := 0.0
	for p in (squads[side] as Squad).ground:
		var w: float = float(SHOT_ROLES.get(str(p["role"]), 0.0)) * pow(maxf(1.0, _a(p, "forward_craft")), float(T["shooter_power"]))
		if str(p["role"]) == "FWD":
			w *= float(TARGET_SIZES.get(fwd_size(p), 1.0))
		w *= _tactic_player_mult(side, p, "shooter", ctx)
		w_sum += w
		if str(p["id"]) == mid:
			w_min = w
	if w_sum <= 0.0:
		return 0.0
	var w_off := w_min / MINDER_INVOLVE
	var keys_off := keys.duplicate()
	if (duels[1 - side] as Dictionary).has(mid):
		keys_off.append(minder)
	var p_on := _shot_pick_p(w_min / w_sum, keys, mid)
	var p_off := _shot_pick_p(w_off / (w_sum - w_min + w_off), keys_off, mid)
	return maxf(0.0, p_off - p_on)


## The chance player `sid` is picked as the shooter: his weighted share
## `p_weighted`, blended with the key-target pick among `keys` (tallest in
## the air first) at the key-target rate.
func _shot_pick_p(p_weighted: float, keys: Array, sid: String) -> float:
	if keys.is_empty():
		return p_weighted
	var ks := keys.duplicate()
	ks.sort_custom(func(a, b): return Matchups.forward_air(a) > Matchups.forward_air(b))
	var k := 0.0
	if str(ks[0].get("id", "")) == sid:
		k = 1.0 if ks.size() == 1 else 0.6
	elif ks.size() > 1 and str(ks[1].get("id", "")) == sid:
		k = 0.4
	return (1.0 - key_target()) * p_weighted + key_target() * k


## Expected points of an inside-50 entry (6 a goal, 1 a behind) with
## `matched` his direct opponent ({} for none) and the loose man arriving in
## time with chance p_roam, leaving his post at all with p_go (late between).
func _entry_ev(side: int, shooter: Dictionary, feeder, defender, matched: Dictionary,
		roamer: Dictionary, p_roam: float, p_go: float) -> float:
	var T := _rates()
	var atk: Squad = squads[side]
	var dfn: Squad = squads[1 - side]
	var dfd = defender
	var duel_shift := 0.0
	if not matched.is_empty():
		dfd = matched
		duel_shift = Matchups.mark_shift(shooter, matched)
	var mark_cap := 0.78 if matched.is_empty() else Matchups.DUEL_CAP
	var base_m := _entry_mark_base(matched) + (atk.fwd_mark - dfn.def_intercept - ENTRY_LINES_CENTRE) / Matchups.MARK_LINES 			+ 0.06 * _ds(shooter, "aerial") + duel_shift
	if matched.is_empty():
		base_m += (Matchups.forward_air(shooter) - FWD_AIR_CENTRE) / FWD_AIR_SCALE
	var spoil_read := dfn.def_intercept
	if not matched.is_empty():
		spoil_read = 0.5 * dfn.def_intercept + 0.5 * Matchups.defender_air(matched)
	var p_sp := clampf(0.269 + 0.35 * spoil_read / 100.0
			+ 0.05 * _ds(dfd, "interceptor") - duel_shift, 0.05, 0.95)
	var beaten := Matchups.BEATEN_SHOT if not matched.is_empty() else 1.0
	var g_m := shot_chance(side, shooter, true, false, false, feeder, dfd)
	var g_s := shot_chance(side, shooter, false, true, false, feeder, dfd)
	var g_c := shot_chance(side, shooter, false, false, false, feeder, dfd)
	var b0 := float(T["inside50_behind"]) * (0.824 + 0.40 * _a(shooter, "forward_craft") / 100.0)
	var p_m0 := clampf(base_m, 0.10, mark_cap)
	# Off the deck: a crumb after a spoil, and (unmatched) the spill to a
	# ground-ball forward when nobody touched it.
	var deck := _deck_ev(side)
	var spill := 0.0
	if matched.is_empty():
		spill = float(SPILL_P.get(fwd_size(shooter) if str(shooter.get("role", "")) == "FWD" else "general", 0.30))
	var ev := (1.0 - p_go) * _entry_mode_ev(p_m0, p_sp, 0.0, 1.0, 1.0, 1.0, g_m, g_s, g_c, b0, beaten,
			deck, spill)
	if p_go > 0.0 and not roamer.is_empty():
		var gap := 1.0 - _loose_read(roamer)
		var p_mr := clampf(base_m + _roam_mark_shift(roamer), 0.10, mark_cap)
		ev += p_roam * _entry_mode_ev(p_mr, p_sp, _roam_spoil_p(roamer), 1.0 + 0.15 * gap,
				1.0 + 0.08 * gap, 1.0 + 0.05 * gap, g_m, g_s, g_c, b0, beaten, deck, spill)
		ev += maxf(0.0, p_go - p_roam) * _entry_mode_ev(p_m0, p_sp, 0.0,
				1.0 + float(LOOSE_LATE_SPACE["marked"]) * gap, 1.0 + float(LOOSE_LATE_SPACE["unmarked"]) * gap,
				1.0 + 0.05 * gap, g_m, g_s, g_c, b0, beaten, deck, spill)
	return ev


## One way the entry plays out: marked with p_m; otherwise spoilt by the man
## in the contest (p_sp) or the extra body (p_extra); space left behind
## (sp_m, sp_u, sp_b) counts only when nobody got a fist to it. Off a spoil
## that does not score, a crumb (deck[0] points); untouched and unmatched,
## the ball spills to a ground-ball forward on `spill` of them (deck[1],
## deck[2]: his goal and behind chances times his chance of winning it).
func _entry_mode_ev(p_m: float, p_sp: float, p_extra: float, sp_m: float, sp_u: float, sp_b: float,
		g_m: float, g_s: float, g_c: float, b0: float, beaten: float, deck: Array = [0.0, 0.0, 0.0],
		spill := 0.0) -> float:
	var clean := 1.0 - p_sp
	var marked := 6.0 * g_m * (p_sp + clean * sp_m) + b0 * (p_sp + clean * sp_b)
	var p_spt := p_sp + clean * p_extra
	var gs := beaten * g_s
	var bs := beaten * b0
	var spoil_v := 6.0 * gs + bs + maxf(0.0, 1.0 - gs - bs) * float(deck[0])
	var kept := beaten * (6.0 * g_c * sp_u + b0 * sp_b)
	var ground := 6.0 * float(deck[1]) * sp_u + float(deck[2]) * sp_b
	var clean_v := (1.0 - spill) * kept + spill * ground
	return p_m * marked + (1.0 - p_m) * (p_spt * spoil_v + (1.0 - p_spt) * clean_v)


## Each side's _deck_ev results, kept per quarter and per minder call.
var _deck_memo := [{}, {}]


## What the ball on the deck inside 50 is worth to `side` (_crumb, and the
## spill in resolve_forward50), over the forwards who get to it as
## _ground_forward picks them: [crumb points off a spoil, goal and behind
## chances of the spill times his chance of winning it]. Kept for the
## quarter (the forwards on the ground move little within one) and per
## minder call. Pure.
func _deck_ev(side: int) -> Array:
	var memo: Dictionary = _deck_memo[side]
	var key := "%d|%s" % [current_quarter, str(tactics[side].get("spare_accountable", false))]
	if str(memo.get("key", "")) == key:
		return memo["v"]
	var T := _rates()
	var ctx := _pick_ctx(side)
	ctx["zone"] = ""
	var w_sum := 0.0
	var crumb := 0.0
	var gg := 0.0
	var gb := 0.0
	for p in (squads[side] as Squad).ground:
		var w: float = float(CRUMB_ROLES.get(str(p["role"]), 0.0)) * pow(maxf(1.0, _a(p, "pressure")), 2.0)
		if str(p["role"]) == "FWD":
			w *= float(GROUND_SIZES.get(fwd_size(p), 1.0))
		w *= _tactic_player_mult(side, p, "crumb", ctx)
		if w <= 0.0:
			continue
		var g := shot_chance(side, p, false, false)
		var b := float(T["inside50_behind"]) * (0.835 + 0.40 * _a(p, "forward_craft") / 100.0)
		var c := CRUMB_P * (0.683 + 0.6 * _a(p, "pressure") / 100.0)
		var size: String = fwd_size(p) if str(p.get("role", "")) == "FWD" else "general"
		var win := float(GROUND_WIN[size]) * _ground_win_skill(p, GROUND_WIN_DECK)
		w_sum += w
		crumb += w * c * (6.0 * g * CRUMB_SNAP + b)
		gg += w * win * g
		gb += w * win * b
	var v := [0.0, 0.0, 0.0] if w_sum <= 0.0 else [crumb / w_sum, gg / w_sum, gb / w_sum]
	_deck_memo[side] = {"key": key, "v": v}
	return v


## A won stoppage is worth about a possession chain's points.
const POSSESSION_VALUE := 1.0
## What a turnover is worth in points, for crediting causes.
const TURNOVER_VALUE := 0.5
## What a clanger is worth in points, for crediting causes.
const CLANGER_VALUE := 0.6


## Credits `side`'s contest edge to its causes: game plan, pep talk, calls
## and traits, each at a possession's worth.
func _credit_contest(side: int, stoppage: bool) -> void:
	_credit(side, "gameplan", _contest_plan(side) * POSSESSION_VALUE)
	var pep_base := PEP_FIRE_CONTEST if _contest_pep_on(side) else 0.0
	_credit(side, "pep", pep_base * POSSESSION_VALUE)
	_credit(side, "bursts", _contest_calls(side, stoppage) * POSSESSION_VALUE)
	_credit(side, "traits", _contest_traits(side, stoppage) * POSSESSION_VALUE)


## Adds `pts` to `side`'s impact under `cause`, and to player `who` under
## it when given; nothing for zero.
func _credit(side: int, cause: String, pts: float, who := "") -> void:
	if pts == 0.0:
		return
	var d: Dictionary = impact[side]
	d[cause] = float(d.get(cause, 0.0)) + pts
	if who != "":
		var by: Dictionary = (impact_by[side] as Dictionary).get_or_add(cause, {})
		by[who] = float(by.get(who, 0.0)) + pts


## Pressure by zone. Where the ball is, from the carrier's end: his back
## third (their forwards press), the middle (their midfield), his forward
## third (their defenders). 2026-11-09: forwards up the ground from the middle,
## midfielders less, on real tackles by line. Each role's share of the pressing there; a
## player's chance to be the one applying it is this times Pressure squared.
const PRESS_ZONES := [
	{"FWD": 1.0, "MID": 0.55, "RUCK": 0.30, "DEF": 0.08},
	{"FWD": 0.70, "MID": 0.80, "RUCK": 0.60, "DEF": 0.25},
	{"FWD": 0.22, "MID": 0.60, "RUCK": 0.30, "DEF": 0.85},
]
## How far from the centre, in metres, the back and forward pressing zones
## begin.
const PRESS_ZONE_EDGE := 20.0
## The High Press by zone, from the carrier's end (PRESS_ZONES order):
## the pressure he meets. Their back third is where we push up and hunt; in
## their forward third our numbers are up the ground, so our own defence
## presses less. About the same pressure overall, moved up the ground.
const PRESS_PLAN_ZONE := [1.40, 1.10, 0.60]
## In their back third a rushed disposal is closed down by two or three at
## once, so it turns over this many times as often against a press.
const PRESS_ZONE_TURNOVER := 1.5
## Out of the back third with nobody on him, a side has broken the press:
## the rest of that chain runs at a defence that is outnumbered, and its
## shot is this much likelier to be a goal. The cost of the plan (bug bash 5,
## G2: 1.25 with the plan's other costs eased; it lost nearly everywhere).
const PRESS_BROKEN_EXPOSED := 1.25
## Non-tackle pressure acts per tackle chance, the share of those that turn
## the ball over outright, and the ground a rushed disposal still gains.
## 2026-11-09: a player's pressure acts ran at 60% of real (median 6.5 a game,
## real 11), so there are more of them, each costing the carrier less
## (PRESS_TURNOVER_FLOW, PRESS_RUSH_GAIN): turnovers and scoring hold.
const PRESS_RUSH_RATIO := 3.3
## The share of a pressure chance that is a tackle; the rest of it is a
## rushed disposal instead (pressure acts unchanged). Calibrated to AFL
## tackle counts (2026-10-06: tackles ran about 6% above). 0.97 -> 1.27 when a
## man taking his kick after a mark or free stopped being tackled (director,
## 2026-12-04, "Yes, back to 57": every real tackle is in open play; 918 paired
## matches had 45.7 a team at 0.97 against the real 57.3; 1.10 gave 50.9, 1.20 54.7).
const PRESS_TACKLE_SHARE := 1.27
## A rusher forces turnovers at this rate (match flow), because a share of them
## lock up into ball-ups and a tackle can spill the ball.
const PRESS_TURNOVER_FLOW := 0.175
## Match flow (director 2026-10-10, MATCH_SHAPE_AUDIT_2026-10-10.md): a ball-up
## comes from a contest that locks up, not from a won ball. Of the turnovers a
## presser forces, the share that lock up instead; of the spoils inside 50 the
## defence would rebound, the share that lock up in the pocket.
const LOCKUP_PRESS := 0.35
## The share of spoils inside 50 that lock up in the pocket (see the
## comment above LOCKUP_PRESS).
const LOCKUP_SPOIL := 0.35
## Of the tackles that stop a carrier without a free, the share where the ball is
## knocked free and the other side gathers it (a turnover); the rest are ball-ups.
const TACKLE_SPILL := 0.5
## Getting it out of defence (director 2026-11-07, "Play change": defenders
## get the ball out of their 50 more often). Inside his own defensive 50 a
## defender clears it rather than chipping it around: his kick goes this much
## further (still within his kick range), he handballs this much less, the
## forwards get to him this much less often, and a rushed disposal there
## turns over this much as often. Breaking a tackle is not how the ball gets
## out: about 2 exits in 100 come through one (kicks 77%, handballs 21%).
## (A note here once credited "no special treatment for a tackle inside 50" to
## the director; he said 2026-11-14 it was never his: see D50_TACKLE_RETAIN.) Measured
## on tools/balance.sh match 1000: team rebound 50s 26.8 -> 37.2 (real 39.3,
## clubs 37.0-41.9), with every other team rate inside the clubs' range once
## marks per kick, one-percenters and goals per entry were recalibrated
## (Ratings, 2026-11-07). Rebound 50s keep the Champion Data definition
## (_rebound_exit).
const D50_KICK_GAIN := 3.0
## The share of his usual handball rate a defender keeps inside his own
## defensive 50 (see the comment above D50_KICK_GAIN).
const D50_HANDBALL := 0.7
## The share of the usual pressure a defender meets inside his own
## defensive 50.
const D50_PRESSURE := 0.50
## The tackle's own share of that discount (director 2026-11-14, "Try the
## tackle-only lever"): equal to D50_PRESSURE it changes nothing; higher lets
## forwards tackle in their 50 while rushed kicks keep the D50 discount.
## 0.80 with the chip and the retain below (paired screen 2026-11-14): forward-50
## tackles 9.2 a game (real 10.8, range 7.7-14.1, was 4.3).
const D50_TACKLE := 0.80
## The share of the usual turnover rate for a rushed disposal inside his
## own defensive 50.
const D50_TURNOVER := 0.15
## A defender tackled in his own 50 still gets it away to a teammate this much
## more often than elsewhere (director 2026-11-14: "do whatever gets rebounds
## in range"). Real defences lay off 11 forward-50 tackles a game and still
## rebound about 91% of the entries that do not score; the sim's tackled
## defender stopped the passage too often. 1.0 is no difference; 4.0 caps
## at 0.95 (FLOW tackle_retention 0.25), and rebound 50s go 36.8 -> 38.4
## (real 39.3, range 37.0-41.9).
const D50_TACKLE_RETAIN := 4.0
## Working it around the back (director 2026-11-14, "Yes, build it"): real
## teams have 75.5 possessions a game in their defensive 50 (Champion Data
## 2026) and about half get it out; the sim had 48, three in four clearing it.
## A defender in his own 50 chips it short this often (metres gained between
## D50_CHIP_MIN and D50_CHIP_MAX), and his teammate marks it D50_CHIP_MARK
## times more often than an ordinary kick. 0.0 is the old one-kick clearance.
## 0.35: defensive-50 possessions 48 -> 66 a game, disposals 390 (club range to 391).
const D50_CHIP := 0.35
## How much more often a teammate marks a defender's chip than an ordinary
## kick.
const D50_CHIP_MARK := 2.8
## Controlled tempo and Slow it down keep the ball between the 50s (rule 2.45:
## "wide, slower"; row 201 gap 8): this share of kicks goes square or back
## (metres gained between KEEP_MIN and KEEP_MAX) and is marked as a chip is.
const KEEP_CONTROLLED := 0.07
## The share of kicks kept square or back under Slow it down.
const KEEP_HOLD := 0.15
## The least ground a kept kick gains, in metres (backwards when negative).
const KEEP_MIN := -10.0
## The most ground a kept kick gains, in metres.
const KEEP_MAX := 5.0
## The share of the usual pressure on a kept kick, played to a loose man.
const KEEP_PRESSURE := 0.3
## The least ground a defender's chip gains, in metres.
const D50_CHIP_MIN := -3.0
## The most ground a defender's chip gains, in metres.
const D50_CHIP_MAX := 6.0
## Ground gained by a kick and by a handball, against the chain's mean gain (row 201
## gap 6). Every disposal gained the same, so a handball went as far as a kick and the
## kicks averaged 18 m (real 25, Spencer 2019). With these, and the shorter run of
## chains in Ratings.FLOW, kicks average about 24 m and a side's kicks and disposals
## a game come back inside real AFL (217 and 351 on a 200-match screen; real 212, 367).
## Shots on goal counted as kicks (2026-11-21) moved some kicks up the ground to
## handballs (HB_ROLL); kicks gain 2.45 so the side still gets the ball inside 50 as often.
const KICK_GAIN := 2.45
## A handball's ground gained against the chain's mean (see KICK_GAIN).
const HANDBALL_GAIN := 0.2


## The handball roll outside the defensive 50 against Ratings.T.handball_share: shots on goal
## count as kicks (Champion Data), so play up the ground hands off a little more for the
## game's kicks and handballs to keep real AFL's split (212 kicks, 155 handballs a team).
## With KICK_GAIN 2.45, 1,000 paired matches gave 227 kicks and 153 handballs (2026-11-21, #1998).
const HB_ROLL := 1.15


## The named constant `key`, or its audit override from `tune`; `value` is
## the constant itself.
static func _tv(key: String, value: float) -> float:
	return float(tune.get(key, value))
## The share of the usual ground a rushed disposal gains.
const PRESS_RUSH_GAIN := 0.96
## Rushed behinds (director, 2026-11-26, P2-1: "Add at the 2026 rate"): a
## defender closed down within RUSH_DEPTH metres of his own goal line rushes it
## through this often, unless he is taking his kick after a mark or free (set_kick in
## _play_one_chain: nobody may close him down then; once he plays on he can). Only when he is backed
## up on the line (director, 2026-11-27: "players only revert to rushing the
## behind if they have no other choice"; asked how close, he chose "Within 5 m"
## and, told that gives fewer than the real 2.12 a team a game, "Fewer is fine").
## Measured over 612 paired matches, every time (1.0): 5 m gives 0.4, 9 m 0.7,
## 20 m 2.2 (afl_team_rates.json "rushed_behinds": real 2.12, AFL Tables).
const RUSH_DEPTH := 5.0
## The chance a defender backed up on his line rushes it through (see the
## comment above RUSH_DEPTH).
const RUSH_THROUGH := 1.0


## `side`'s man, closed down near his own goal, rushes it through: a behind to
## the other side that no one of theirs kicked, and `side` kicks in.
## Whether `carrier` got the ball by a mark or a free: the protected area keeps
## the opposition off him while he takes his kick (no tackle, no rushing him, no
## smother) unless he plays on. His events since he got the ball say whether one
## was a mark or a free.
func _holds_mark(carrier: Dictionary) -> bool:
	var pid := str(carrier.get("id", ""))
	var k := events.size() - 1
	while k >= 0:
		var ev: Dictionary = events[k]
		k -= 1
		# A change off the bench or an injury logged in between is not play (seed 38: the free to
		# WCE_42, a sub, then he rushed it).
		if str(ev.get("kind", "")) in ["sub", "moment", "injury"]:
			continue
		if str(ev.get("player_id", "")) != pid:
			return false
		if str(ev.get("kind", "")) in ["mark", "free", "fifty"]:
			return true
	return false


## A rushed behind by `side`'s `carrier` at `at_fp`: one behind to the
## other side, logged with the rusher and `presser`, and `side` to kick in.
func _rushed_through(side: int, carrier: Dictionary, at_fp: float, presser) -> Dictionary:
	var opp := 1 - side
	_t(opp, "behinds")
	_t(opp, "rushed_behinds")
	_scored(opp, 1, null)
	q_behinds[current_quarter - 1][opp] += 1
	_emit("behind", opp, at_fp, null, _scoreline(opp, "Rushed behind"))
	var ev: Dictionary = events[events.size() - 1]
	ev["rushed"] = true
	ev["setshot"] = false
	ev["rusher_id"] = str(carrier.get("id", ""))
	if presser != null:
		ev["presser_id"] = str(presser.get("id", ""))
	_tag_shot(false)
	_last_disp["end"] = "rushed"
	return {"outcome": "behind", "fp": kick_in_fp(opp), "actor": carrier, "next_side": side}
## A close defender occasionally gets boot to ball. Around one or two per
## match across both sides; pressure and the smotherer's ability move it.
const SMOTHER_BASE := 0.008
## The most a smother chance can be, whatever the pressure and the smotherer.
const SMOTHER_CAP := 0.022
## A subset of genuine 15m+ kicks outside forward 50 become aerial contests.
## 2026-11-09: more of them, spoiled more and marked less (spoils between the
## arcs ran far under real, contested marks over).
## Most ordinary kicks still use the calibrated chain model unchanged.
const GENERAL_AERIAL_P := 0.15
## 2026-11-28 (director review 3, fix b, then option B): re-centred for the new
## edges, so the league's average chance holds (measured over 180 picked-side
## matches: the original mark edge averaged -0.0376 and option B's -0.0723;
## one-on-one less contested marking averaged +11.2 at the spoil, /300 then,
## /220 now).
const GENERAL_SPOIL_BASE := 0.800
## A general-play marking contest's mark chance, level players.
const GENERAL_MARK_P := 0.222
## Clamp bounds, kept well clear of the bases (2026-11-10: the bases had come
## to sit on a bound and the players' edge did nothing on that side).
const GENERAL_MARK_MIN := 0.05
## The highest a general-play mark chance can be.
const GENERAL_MARK_MAX := 0.70
## The lowest a general-play spoil chance can be.
const GENERAL_SPOIL_MIN := 0.30
## The highest a general-play spoil chance can be.
const GENERAL_SPOIL_MAX := 0.95
## Who goes up for a general-play marking contest, by line: forwards most,
## defenders least.
const GENERAL_MARK_ROLES := {"FWD": 1.0, "MID": 0.85, "DEF": 0.65, "RUCK": 0.70}


## Where a pressure act happened, from the presser's end, for the balance
## harness (Champion Data's PressureActsDefensiveHalf and TacklesInside50):
## in his defensive half (the carrier going forward, atk_fp > 0) and a tackle
## inside his forward 50 (the carrier in his own defensive 50). Bookkeeping
## only: no dice.
func _press_where(presser_side: int, atk_fp: float, in_d50: bool, tackle: bool) -> void:
	if atk_fp > 0.0:
		_t(presser_side, "pressure_acts_dhalf")
	if tackle and in_d50:
		_t(presser_side, "tackles_i50")


## The pressing zone from the carrier's end: 0 his back third, 1 the
## middle, 2 his forward third, split at PRESS_ZONE_EDGE.
static func _press_zone(atk_fp: float) -> int:
	if atk_fp < -PRESS_ZONE_EDGE:
		return 0
	if atk_fp > PRESS_ZONE_EDGE:
		return 2
	return 1


## How hard `side` presses in `zone`: its on-ground players' Pressure as
## they are playing now, weighted by who is in that zone.
func _zone_pressure(side: int, zone: int) -> float:
	var w: Dictionary = PRESS_ZONES[zone]
	var total := 0.0
	var weight := 0.0
	for p in (squads[side] as Squad).ground:
		var rw := float(w.get(str(p["role"]), 0.0))
		total += rw * _a(p, "pressure")
		weight += rw
	return total / weight if weight > 0.0 else 45.0


## Work Rate in the match (Bible 4.2.30a: "transition spread, uncontested
## link-up chains, AND repeat defensive pressure"; director 2026-11-28, plan
## step 2). Around the league's average Work Rate (WORK_RATE_LEAGUE) neither
## moves anything, so a side of average runners plays as before. The average is
## the picked sides', not the whole list's (director review 2026-11-28, issue
## #2344): over 36 matches between the 18 clubs' auto-picked sides on the 2026
## lists, _zone_work returned 41.35 on average (32,616 reads, tiredness and
## rotation included); the picked 18's plain Work Rate averages 41.9, all 669
## rated players 33.6. The first anchor, 32.9, was the list mean and pushed every
## side's repeat pressure up about 2.5%.
## Repeat pressure: from a chain's second disposal on, the pressure on the
## ball moves REPEAT_PRESS per point of the pressing side's Work Rate in that
## zone (PRESS_ZONES' weights) above or below the average, per 100.
## Link-up: an uncontested receive ("up") is pressured LINK_UP per point less
## for the carrying side's Work Rate near the ball (PRESS_ZONES with the back
## and forward lines swapped: their forwards press where our defenders run).
## Example: a pressing side averaging Work Rate 43 in the zone, 10 above the
## league, presses a chain's third kick 3% harder.
const REPEAT_PRESS := 0.30
## How much a side's own Work Rate above the league's eases the pressure on
## a carrier who took the ball uncontested.
const LINK_UP := 0.30
## Pressure acts counted once (director, #2344 sign-off, 2026-11-29) took them
## out of Work Rate: the picked sides' 18 now average 39.8 before the day's
## tiredness (was 41.9), so the anchor moved the same 2.1 from 41.4. The 1 Dec
## 2026 attributes (#2344, step 6.2) put the picked sides at 37.2: the anchor
## moved the same 2.6. The 3-season ratings (#2521, 2026-12-04) put them at
## 38.6: the anchor moved the same 1.4.
const WORK_RATE_LEAGUE := 38.1
## The Work Rate multiplier on the pressure `side`'s carrier meets in
## `zone`: harder after the chain's first touch when `opp` works above the
## league, softer when he took it uncontested (`got` "up") and his own side
## works above it.
func _work_press(side: int, opp: int, zone: int, touches: int, got: String) -> float:
	var m := 1.0
	if touches > 1:
		m *= 1.0 + REPEAT_PRESS * (_zone_work(opp, zone, false) - WORK_RATE_LEAGUE) / 100.0
	if got == "up":
		m *= 1.0 - LINK_UP * (_zone_work(side, zone, true) - WORK_RATE_LEAGUE) / 100.0
	return m


## A side's on-ground Work Rate in `zone` (counted from the carrier's end),
## weighted as PRESS_ZONES weights the pressers; `carrying` swaps the back and
## forward lines, for the side with the ball.
func _zone_work(side: int, zone: int, carrying: bool) -> float:
	var w: Dictionary = PRESS_ZONES[zone]
	var total := 0.0
	var weight := 0.0
	for p in (squads[side] as Squad).ground:
		var role := str(p["role"])
		if carrying and role == "DEF":
			role = "FWD"
		elif carrying and role == "FWD":
			role = "DEF"
		var rw := float(w.get(role, 0.0))
		total += rw * _a(p, "work_rate")
		weight += rw
	return total / weight if weight > 0.0 else WORK_RATE_LEAGUE


## Who applies the pressure: zone opportunity x Pressure to this power, so the
## best pressers do more of it without doing all of it. Of 2, 1.75, 1.5 and
## 1.25, 1.5 puts the most tackle rows IN of real AFL (the spread of tackles a
## game among each line's players, 2025-26, 12+ games, and each side's top
## tackler a match, 2023-25), with team tackles unchanged:
## tools/balance.sh match, "Tackles and pressure acts per player".
const PRESS_PICK_POW := 1.5
## Who gets to the ball carrier to make the tackle (director, interview
## 2026-11-15, ruling 25): Pressure 60, speed 20, fitness 20. Fitness is his
## Endurance (RATING_REBUILD §2: "tackling 20%"), not how fresh his legs are in
## the match ("fitness (durability) =/= legs").
const TACKLER_MIX := {"pressure": 0.60, "speed": 0.20, "endurance": 0.20}


## His tackler score (TACKLER_MIX).
func _tackler_score(p: Dictionary) -> float:
	var f := fit(p)
	var s := 0.0
	for k in TACKLER_MIX:
		s += float(TACKLER_MIX[k]) * (_skill(p, k) * f)
	return s


var _tackle_kept := {}


## His tackle pick weight at power `pw`, kept until his fit, line or the
## power changes (see the comment above _tackle_kept).
func _tackle_weight(p: Dictionary, pw: float) -> float:
	var f := fit(p)
	var role = p.get("role")
	var kept = _tackle_kept.get(p["id"])
	if kept != null and kept[0] == f and kept[1] == role and kept[2] == pw:
		return kept[3]
	var v := pow(maxf(1.0, _tackler_score(p)), pw)
	_tackle_kept[p["id"]] = [f, role, pw, v]
	return v


## Who contests a long kick in general play, by where it lands, from the
## defending side's view (ARD-M4-012, the director: "any player can intercept,
## but the loose defender should get more intercepts if he's good at it").
## Champion Data 2025: defenders win about 57% of intercepts, midfielders 23%,
## forwards 15% and rucks 4% (docs/research/INTERCEPT_EVIDENCE.md).
const AERIAL_ROLES := {
	"back": {"DEF": 1.0, "MID": 0.45, "RUCK": 0.3, "FWD": 0.05},
	"middle": {"MID": 1.0, "DEF": 0.6, "RUCK": 0.5, "FWD": 0.35},
	"forward": {"FWD": 1.0, "MID": 0.75, "RUCK": 0.3, "DEF": 0.1},
}
## The named loose defender reads it better in his own half and the middle:
## his weight grows with his intercept rating, up to double.
const LOOSE_READ := 0.2
## The power on intercept when picking who contests a general-play ball
## (AERIAL_ROLES): above 1 the best reader on the ground takes more than his
## share. Champion Data 2025: the best take about 8 a game, a side about 63.
const AERIAL_READ := 1.0
## The director (2026-10-06): the best loose defenders sit near the real best,
## about 8 intercepts a game (Champion Data 2025: Sam Taylor 8.4), not 12.
## Scales how often he reaches an entry's contest.
const ROAM_REACH := 0.7
## The spare as an extra body: his chance, for a league-average aerial
## defender (70), of getting a fist to a ball the man in the contest missed.
const LOOSE_EXTRA := 0.6
## The loose defender's read of the ball (interceptor score) from which he
## starts to matter, and the span over which he reaches full value.
const LOOSE_READ_FLOOR := 52.0
## The span over which the loose defender's read reaches full value.
const LOOSE_READ_SPAN := 26.0
## His chance of reaching an entry's contest: a poor reader's, plus the range
## a top one adds.
const LOOSE_REACH_MIN := 0.06
## The range a top reader adds to the loose man's reach.
const LOOSE_REACH_RANGE := 0.7
## How often he leaves his post for an entry: as often as a top reader gets
## there, so a poor reader goes just as often and arrives late instead.
const LOOSE_GO := LOOSE_REACH_MIN + LOOSE_REACH_RANGE
## The least read of the ball (_loose_read) for which a coach plays a man
## loose: the AI, your assistant and the pre-match facts all use it
## (Matchups.best_interceptor). Below it the call stops paying: with the
## best defender's read pinned, points conceded against no loose man were
## +0.6 at 0.18, 0.29 and 0.41 and -1.9 at 0.52, -2.6 at 0.63 (960 pairs
## each, audit runs 38076174976, 38076182331, 38076189216, 38076195850,
## 38076202407). 14/26 (about 0.54) is exactly the old bar, interceptor score 66.
const LOOSE_AI_MIN_READ := 14.0 / 26.0
## How much more dangerous the entry is when he went and got there late, for
## the poorest reader: {unmarked, marked}. He isn't there at all, so the space
## behind him is bigger than when he flies and loses (0.08 / 0.15).
const LOOSE_LATE_SPACE := {"unmarked": 0.12, "marked": 0.20}
## The most he makes the mark harder, for a top reader.
const LOOSE_MARK_EDGE := 0.5
## The share of his spoil a poor reader still gets.
const LOOSE_SPOIL_FLOOR := 0.25
## The power on intercept when picking the defender who meets an entry (main: 2).
const ENTRY_READ := 0.5
## Of the contests the defender wins, the share he marks (an intercept
## mark, the ball turned over) rather than spoils; a better reader marks more.
const INTERCEPT_MARK := 0.35
## How often a long kick in general play is a real contest (main: 0.22).
const AERIAL_CHANCE := 0.22
## Audits only: false plays the old contest (defenders and midfielders, no
## intercept marks) for a before/after on the same seeds.
static var zone_intercepts := true
## Audit only (intercept_impl): chain starts by origin, the previous chain's end
## and whether the ball changed sides. Off unless an audit turns it on.
## Audit only: tuning values to try without a commit, e.g. {"chains_per_game": 240,
## "LOCKUP_PRESS": 0.6}. Ratings.T keys apply through _rates(); named MatchSim
## constants through _tv(). Empty in play and in every test.
static var tune := {}
static var audit_chains_on := false
static var audit_chains := {}
## The side that started the last chain, for the audit's keep or flip log.
var _audit_last_side := -1


## Where a contest at `fp` is, from `def_side`'s view: its back half, the
## middle, or its forward half (the other side's back half).
func _aerial_zone(def_side: int, fp: float) -> String:
	var x := fp if def_side == 0 else -fp
	if x < -35.0:
		return "back"
	return "middle" if x <= 35.0 else "forward"


const MAN_HELP_AIR := 0.3
## The same for tackles and pressure on the ball carrier.
const MAN_HELP_PRESS := 0.45
## Who minds whom, per defending side: {attacker id: minder id}, kept until the
## grounds, the match-ups, the tag or the loose man change (_guard_signature).
var _guard_kept := [{}, {}]
var _guard_sig := ["", ""]


## The opposite-position pairs: {attacker id: minder id}, for `def_ground`
## minding `atk_ground`. Lines pair in ground order (Ratings.GROUND_SLOTS: the
## full back first, the centre half-back last; the forwards the same), so each
## back meets the forward in his spot. Players left over (lines of different
## sizes) pair in ground order.
static func opponent_pairs(def_ground: Array, atk_ground: Array) -> Dictionary:
	var d := _pair_lines(def_ground)
	var a := _pair_lines(atk_ground)
	var g := {}
	var free_d := []
	var free_a := []
	for pair in [["RUCK", "RUCK"], ["INSIDE", "INSIDE"], ["WING", "WING"], ["DEF", "FWD"], ["FWD", "DEF"]]:
		var dl: Array = d[pair[0]]
		var al: Array = a[pair[1]]
		for i in range(maxi(dl.size(), al.size())):
			if i < dl.size() and i < al.size():
				g[str(al[i]["id"])] = str(dl[i]["id"])
			elif i < dl.size():
				free_d.append(dl[i])
			else:
				free_a.append(al[i])
	for i in range(mini(free_d.size(), free_a.size())):
		g[str(free_a[i]["id"])] = str(free_d[i]["id"])
	return g


## A ground split into the lines that mind each other, in ground order.
static func _pair_lines(ground: Array) -> Dictionary:
	var out := {"RUCK": [], "INSIDE": [], "WING": [], "DEF": [], "FWD": []}
	for p in ground:
		var role := str(p.get("role", ""))
		if role == "MID":
			(out["WING" if Roles.on_wing(p) else "INSIDE"] as Array).append(p)
		elif out.has(role):
			(out[role] as Array).append(p)
	return out


## Puts `minder` on `target` in a pairing (`g` attacker -> minder, `rev` the
## reverse): his old man goes to whoever minded `target`, so it stays one to one.
static func _guard_assign(g: Dictionary, rev: Dictionary, minder: String, target: String) -> void:
	var old_target := str(rev.get(minder, ""))
	var old_minder := str(g.get(target, ""))
	if old_target == target:
		return
	g[target] = minder
	rev[minder] = target
	if old_minder != "":
		if old_target != "":
			g[old_target] = old_minder
			rev[old_minder] = old_target
		else:
			rev.erase(old_minder)
	elif old_target != "":
		g.erase(old_target)


## What who-minds-whom on `def_side` is worked out from; a change rebuilds it.
func _guard_signature(def_side: int) -> String:
	var parts := PackedStringArray()
	for s in [def_side, 1 - def_side]:
		for p in (squads[s] as Squad).ground:
			parts.append("%s:%s:%s" % [p["id"], p.get("role", ""), p.get("line", "")])
		parts.append("|")
	parts.append(str(duels[def_side]))
	parts.append(_tag_id(def_side))
	parts.append(str((tactics[def_side] as Dictionary).get("tagger_id", "")))
	parts.append(str(interceptor[def_side]))
	return "".join(parts)


## Who on `def_side` minds whom on the other side: {attacker id: minder id}.
## An attacker with no entry is free (the loose man's forward).
func _guard(def_side: int) -> Dictionary:
	var sig := _guard_signature(def_side)
	if sig == str(_guard_sig[def_side]):
		return _guard_kept[def_side]
	var atk := 1 - def_side
	var dg: Array = (squads[def_side] as Squad).ground
	var ag: Array = (squads[atk] as Squad).ground
	var g := opponent_pairs(dg, ag)
	var rev := {}
	for t in g:
		rev[g[t]] = t
	var by_id := {}
	for p in dg + ag:
		by_id[str(p["id"])] = p
	# A forward is minded by a back by trade (the Butler ruling; his answer on the
	# interchange, 10 Dec): a non-back on a forward swaps with a back by trade
	# who is minding someone who isn't a forward. With no such back, the forward
	# goes free (as a resting defender's forward always has): never a non-back on him.
	for t in ag:
		if str(t.get("role", "")) != "FWD":
			continue
		var m := str(g.get(str(t["id"]), ""))
		if m != "" and Matchups.is_defender(by_id[m]):
			continue
		var moved := false
		for c in dg:
			var cid := str(c["id"])
			var ct := str(rev.get(cid, ""))
			if Matchups.is_defender(c) and (ct == "" or str((by_id[ct] as Dictionary).get("role", "")) != "FWD"):
				_guard_assign(g, rev, cid, str(t["id"]))
				moved = true
				break
		if not moved and m != "":
			g.erase(str(t["id"]))
			rev.erase(m)
	# The key-forward match-ups. A key defender whose forward is resting picks up
	# the other key forward, and that forward's defender takes his man (10 Dec).
	var taken := {}
	for fid in (duels[def_side] as Dictionary):
		var did := str((duels[def_side] as Dictionary)[fid])
		if not by_id.has(did) or _on_ground(def_side, did).is_empty():
			continue
		var on := str(fid)
		if _on_ground(atk, on).is_empty():
			on = ""
			for f2 in (duels[def_side] as Dictionary):
				if str(f2) != str(fid) and not taken.has(str(f2)) and not _on_ground(atk, str(f2)).is_empty():
					on = str(f2)
					break
		if on == "" or taken.has(on):
			continue
		taken[on] = true
		_guard_assign(g, rev, did, on)
	# The tag: the tagger takes the man he tags.
	var tagged := _tag_id(def_side)
	if tagged != "" and not _on_ground(atk, tagged).is_empty():
		var tg = tagger_of(def_side)
		if tg != null:
			_guard_assign(g, rev, str(tg["id"]), tagged)
	# The loose man minds nobody: his man is left free.
	# Only while he roams (a back on the ground, _roaming_interceptor); moved off
	# the back line he minds his man again.
	var loose := str(_roaming_interceptor(def_side).get("id", ""))
	if loose != "" and rev.has(loose):
		g.erase(rev[loose])
		rev.erase(loose)
	_guard_kept[def_side] = g
	_guard_sig[def_side] = sig
	return g


## The man on `def_side`'s ground who minds `target`; {} when he is free.
func _minder_of(def_side: int, target) -> Dictionary:
	if target == null or (target as Dictionary).is_empty():
		return {}
	var mid := str(_guard(def_side).get(str(target.get("id", "")), ""))
	return {} if mid == "" else _on_ground(def_side, mid)


func _duel_man(side: int, fwd) -> Dictionary:
	if fwd == null:
		return {}
	var d: Dictionary = duels[1 - side]
	var did := str(d.get(str(fwd.get("id", "")), ""))
	if did == "":
		return {}
	# The other key forward resting: the key defender who swapped onto this one
	# is his man now (_guard; Director Bible 2.118, 4).
	var m := _minder_of(1 - side, fwd)
	if not m.is_empty() and d.values().has(str(m["id"])):
		return m
	return _on_ground(1 - side, did)


## One general-play contest between a key forward and his direct opponent, in
## the log the full-time line, the live duel call and the rematch all read
## (resolve_forward50 logs the entries inside 50). `ev` is the event the
## contest produced; it is tagged so the line can be traced to the play. A
## contest nobody won produces no event, so nothing is tagged (as inside 50).
## A marking free from the contest is not logged, as inside 50.
func _log_duel(side: int, fwd: Dictionary, man: Dictionary, marked: bool, ev: Dictionary = {}) -> void:
	var fid := str(fwd["id"])
	if not duel_log.has(fid):
		duel_log[fid] = {"side": side, "contests": []}
	(duel_log[fid]["contests"] as Array).append([current_quarter, str(man["id"]), marked, false])
	ev["duel_contest"] = fid


func key_target() -> float:
	return Matchups.KEY_TARGET_DUELS


var _last_disp := {}
## The match seed, for the clanger-cause share below (a hash, never the dice).
var _clanger_seed := 0
## The weather is blamed only for its own share of clangers: the extra it adds
## over a perfect day, as the paired balance runs measure it (row 61: the wet
## +10%, so 0.10 / 1.10; the wind +2%, so 0.02 / 1.02; the heat makes fewer).
## The extra comes from fumbles, tackles and contests as well as the bad kick
## itself, so it is the day's total, not WEATHER_RATES clanger_per_chain.
## Picked by a hash of seed and event count so the dice are untouched.
const CLANGER_BLAME := {"wet": 0.10, "windy": 0.02}
## The share of the day's clangers the weather `weather_now` is to blame
## for: its rise over a perfect day as a share of the total (see the
## comment above CLANGER_BLAME).
static func clanger_blame_share(weather_now: String) -> float:
	var rise := float(CLANGER_BLAME.get(weather_now, 0.0))
	return rise / (1.0 + rise)
## Why a clanger went astray: the words after the player's name, by cause. The
## cause is the event's "why"; MatchNotes.clanger_caption has the short form.
const CLANGER_WHY := {
	"wet": "%s loses it on the wet ball",
	"wind": "%s's kick is blown off line",
}


## The touch endings after which a turnover may still be blamed on the weather.
const CLANGER_TURNOVER_ENDS := ["", "entry", "pressure"]
## Why a clanger went astray: "wet", "wind" or "". The cause of a clanger from
## the touch that ended the chain (`disp`), in the weather of the day, after a
## chain that ended in `outcome`. "" when nothing real is to blame: a score,
## dry still weather, or a touch that ended in its own event (a tackle, a kick
## read and marked). A ball turned over off an entry or under pressure can be
## the wet ball's or the wind's (director, 2026-11-04: widen it), so a turnover
## counts as well as a plain stoppage.
static func clanger_why(disp: Dictionary, weather_now: String, outcome := "stoppage") -> String:
	if disp.is_empty():
		return ""
	var end := str(disp.get("end", ""))
	if outcome == "stoppage":
		if end != "":
			return ""
	elif outcome != "turnover" or not CLANGER_TURNOVER_ENDS.has(end):
		return ""
	if weather_now == "wet":
		return "wet"
	if weather_now == "windy" and str(disp.get("kind", "")) == "kick":
		return "wind"
	return ""


## Carrier picks per side, "zone|slot role" -> count. Bookkeeping for the
## balance harness (carry share by zone); no dice.
var carry_log := [{}, {}]
## Each side's rebound 50s by how the ball left defensive 50 ("kick",
## "handball", "tackle": carried out through a broken tackle). Bookkeeping
## for the balance harness, not a saved stat; no dice.
var rebound_log := [{}, {}]
## Who takes the ball straight after each rebound 50 (the next touch of the
## same chain), "zone|player id" -> count, the zone where he takes it from his
## side's view. Bookkeeping for the balance harness; no dice.
var exit_rx_log := [{}, {}]
## Whether the chain has just had a rebound 50, so the next touch is logged
## in exit_rx_log.
var _exit_open := false
## Every touch later in a chain that has had a rebound 50, "zone|player id"
## -> count, as exit_rx_log. Bookkeeping for the balance harness; no dice.
var post_exit_log := [{}, {}]
## Whether the chain has had a rebound 50, so its later touches are logged
## in post_exit_log.
var _post_exit := false
## Spoils per side by where they happened, from the spoiling side's end:
## "d50_entry" (a forward-50 entry or goal-square pack), "d50_play", "mid",
## "f50" (general play). Bookkeeping for the balance harness (T2.29); no dice.
var spoil_log := [{}, {}]


## Counts one spoil for `side` in spoil_log by where it was, from its own
## end; `entry` marks a forward-50 entry.
func _log_spoil(side: int, at_fp: float, entry := false) -> void:
	var x := at_fp if side == 0 else -at_fp
	var f50 := float(Ratings.T["forward50_line"])
	var k := "d50_entry" if entry else ("d50_play" if x < -f50 else ("f50" if x > f50 else "mid"))
	spoil_log[side][k] = int((spoil_log[side] as Dictionary).get(k, 0)) + 1
## Kick range (row 10, director 2026-11-03): a kick's receiver must be within
## the kicker's reach, and better kickers reach further.
## Reach in metres: 30 + 0.35 x his disposal (kicking) rating, so a 40 kicker
## reaches 44 m, a 70 kicker 54.5 m, a 95 kicker 63 m. The ground is 170 m
## goal to goal (Ratings goal_line 85), forward 50 at 35 m from the centre.
const KICK_RANGE_BASE := 30.0
## The reach each point of kicking adds, in metres.
const KICK_RANGE_PER := 0.35
## Where each line stands, metres from the centre toward the side's own goal
## (the sim has no player coordinates; a line's home is its spot in the
## structure). Defenders sit at the half-back line, forwards at half-forward.
const LINE_HOME := {"DEF": -50.0, "MID": 0.0, "RUCK": 0.0, "FWD": 50.0}


## How far `kicker` can kick, metres.
static func kick_range(kicker: Dictionary) -> float:
	var r := float((kicker.get("attr", {}) as Dictionary).get("kicking", 50.0))
	return KICK_RANGE_BASE + KICK_RANGE_PER * r


## The teammates `kicker` can reach from `from_fp` (field position). Nobody
## in range: the nearest teammate (the short option). Pure: no dice.
func kick_targets(side: int, from_fp: float, kicker: Dictionary) -> Array:
	var from_atk := from_fp if side == 0 else -from_fp
	var reach := kick_range(kicker)
	var kid := str(kicker.get("id", ""))
	var pool := []
	var nearest = null
	var best := INF
	for p in (squads[side] as Squad).ground:
		if str(p["id"]) == kid:
			continue
		var d := absf(float(LINE_HOME.get(str(p["role"]), 0.0)) - from_atk)
		if d <= reach:
			pool.append(p)
		if d < best:
			best = d
			nearest = p
	if pool.is_empty() and nearest != null:
		pool.append(nearest)
	return pool


const PLAY_ON := 0.256
## The play-on chance under a game plan (director, 2026-12-04, "B: wider split":
## "this should tie directly into the teams gameplan"). Plans not here use PLAY_ON.
const PLAY_ON_PLAN := {"attacking": 0.35, "controlled": 0.15}
## The play-on chance while the side is under the Slow it down call (director, 2026-12-04).
const PLAY_ON_HOLD := 0.10
## The league's average Speed (data/attributes_2026.csv, 724 players: 62.3). Quicker
## men play on more: the chance is scaled by his Speed over this (director,
## 2026-12-04, "Yes, by Speed / 62"): Speed 81 plays on 1.31 times as often.
const PLAY_ON_SPEED := 62.0
## Once he plays on, the pressure on him is the open-play pressure there scaled by
## the Speed of the man on him over his own, kept between these (director,
## 2026-12-04: quicker than the man near him, open grass and less pressure; slower,
## he has backed himself past a quicker man and is likelier caught).
const PLAY_ON_PRESS_MIN := 0.5
## The most the pressure on a man who played on can be scaled (see PLAY_ON_PRESS_MIN).
const PLAY_ON_PRESS_MAX := 2.0


## The primary kick-in player: a defender who can use and carry the ball.
## Deterministic within the match so a club has a recognisable rebounder
## instead of a random player materialising in the goal square after each behind.
func kick_in_taker(side: int):
	var ground: Array = (squads[side] as Squad).ground
	var pool := _by_roles(ground, ["DEF"])
	if pool.is_empty():
		pool = ground
	var best = null
	var best_v := -INF
	for p in pool:
		var v := _ball_use(p)
		if best == null or v > best_v or (is_equal_approx(v, best_v)
				and str(p.get("id", "")) < str(best.get("id", ""))):
			best = p
			best_v = v
	return best


func play_on_chance(side: int, taker: Dictionary) -> float:
	var base := _tv("PLAY_ON", PLAY_ON)
	if _burst(side, "hold"):
		base = _tv("PLAY_ON_HOLD", PLAY_ON_HOLD)
	elif PLAY_ON_PLAN.has(_plan(side)):
		base = float(PLAY_ON_PLAN[_plan(side)])
	return clampf(base * _skill(taker, "speed") / PLAY_ON_SPEED, 0.0, 1.0)


## A general-play marking contest's mark chance. The bounds sit well clear of
## GENERAL_MARK_P so the players' edge (and the loose man's shift) always moves
## it; _credit_general_loose reads the same chance.
## The defender's own marking counts as well as his one-on-one (director
## review 3, 2026-11-28, fix b; option B the same day: one-on-one 0.8 so it
## keeps its per-point weight, contested marking 0.4, over 200).
func _general_mark_chance(target: Dictionary, defender: Dictionary, roam_shift: float) -> float:
	var edge := (_contest_of(target, "contested_marking")
			- (0.8 * _contest_of(defender, "one_on_one") + 0.4 * _contest_of(defender, "contested_marking"))) / 200.0
	edge += 0.05 * _ds(target, "aerial")
	return clampf(_tv("GENERAL_MARK_P", GENERAL_MARK_P) + edge + roam_shift,
			GENERAL_MARK_MIN, GENERAL_MARK_MAX) * _wx("aerial")


## The defender's spoil chance once the mark is not taken. Bounds well clear of
## GENERAL_SPOIL_BASE so defender quality and the Interceptor trait count.
func _general_spoil_chance(target: Dictionary, defender: Dictionary) -> float:
	return clampf(_tv("GENERAL_SPOIL_BASE", GENERAL_SPOIL_BASE)
			+ (_contest_of(defender, "one_on_one") - _contest_of(target, "contested_marking")) / 220.0
			+ 0.06 * _ds(defender, "interceptor"),
			GENERAL_SPOIL_MIN, GENERAL_SPOIL_MAX)


func _contestant(sq: Squad) -> Array:
	# No in-match main ruck call (director, 2026-11-03): the ruck picked at
	# selection stands in the ruck spot and goes up; an old "main_ruck" key
	# in a tactics dict is ignored.
	var in_slot := _by_roles(sq.ground, ["RUCK"])
	if not in_slot.is_empty() and _is_ruckman(in_slot[0]):
		return [in_slot[0]]
	var best = null
	for p in sq.ground:
		if _is_ruckman(p) and (best == null or float(p["attr"]["ruck"]) > float(best["attr"]["ruck"])):
			best = p
	if best != null:
		return [best]
	# No ruck out there: a backup key forward goes up (Ratings.backup_ruck,
	# director 2026-11-26), else the best tap man on the ground.
	for p in sq.ground:
		if _backup_ruck(p) and (best == null or float(p["attr"]["ruck"]) > float(best["attr"]["ruck"])):
			best = p
	if best != null:
		return [best]
	for p in sq.ground:
		if best == null or float(p["attr"]["ruck"]) > float(best["attr"]["ruck"]):
			best = p
	return [] if best == null else [best]


## Ratings.backup_ruck, worked out once a player a match.
var _backup_cache := {}


## Whether `p` can stand in as a ruck (Ratings.backup_ruck), worked out once
## a match.
func _backup_ruck(p: Dictionary) -> bool:
	var id := str(p.get("id", ""))
	if not _backup_cache.has(id):
		_backup_cache[id] = Ratings.backup_ruck(p)
	return bool(_backup_cache[id])


## A ruckman by his own listing (any position he can be picked in), whatever
## spot he is standing in today.
static func _is_ruckman(p: Dictionary) -> bool:
	return Traits.plays(p, "RUCK")


## What a contestant goes up with: his Ruck, cut when he stands in a spot out
## of his position (Rating.cut: into the ruck costs 25%), and his Strength
## (Attributes.STRENGTH_SHARE, never cut).
func _ruck_of(contestant: Array) -> float:
	if contestant.is_empty():
		return 45.0
	var a: Dictionary = contestant[0].get("attr", {})
	return ((1.0 - Attributes.STRENGTH_SHARE) * Attributes.value(a, "ruck") * (1.0 - _spot_cut(contestant[0]))
			+ Attributes.STRENGTH_SHARE * Attributes.value(a, "strength"))


## The ruck's share in Squad.contest.
const RUCK_WEIGHT := 0.27          # Squad.contest's ruck share
## The stoppage edge a tap to advantage adds.
const TAP_ADV_EDGE := 0.22
## The chance a league-average ruck's first tap goes to advantage.
const TAP_ADV_BASE := 0.40         # a league-average ruck's first taps to advantage
## How much each ruck point above 70 adds to that chance.
const TAP_ADV_SLOPE := 0.008       # per ruck point above the league's 70
## Every first tap won is worth a little, to advantage or not (director, option
## B, 2026-11-28: the reserve edge on; even rucks cancel, so the league holds).
const TAP_HIT_EDGE := 0.06
## Ruck king: the ruck's share of the hit-outs, as a relative change (5% more),
## and the share of them that go to advantage (25% more), so the side wins
## more of the clearances that follow (bug bash 5).
const RUCK_KING := 1.05
## Ruck king's lift to the share of his hit-outs that go to advantage.
const RUCK_KING_ADV := 1.25
## Contested bull: his pick for the clearance, and the stoppage edge each bull
## in the side's midfield or ruck gives it, so the side wins the extra
## clearances from the opposition (bug bash 5: the pick alone only moved the
## credit between team-mates).
const BULL_CLEARANCE := 1.15
## The stoppage edge each bull in the side's midfield or ruck gives it.
const BULL_STOPPAGE := 0.015
## The last ruck contest: {side, hits, adv, edge}, read when the ball is won
## out of the stoppage.
var _tap := {}


func _tap_share(ruck: Array) -> float:
	var king0 := _ds(ruck[0][0], "tap_ruck") if not (ruck[0] as Array).is_empty() else 0.0
	var king1 := _ds(ruck[1][0], "tap_ruck") if not (ruck[1] as Array).is_empty() else 0.0
	var share := clampf(0.5 + (_ruck_of(ruck[0]) - _ruck_of(ruck[1])) / 260.0, 0.15, 0.85)
	# Two Tap rucks cancel out, tier against tier.
	var d := king0 - king1
	if d > 0.0:
		share = minf(share * (1.0 + (RUCK_KING - 1.0) * d), 0.9)
	elif d < 0.0:
		share = maxf(1.0 - (1.0 - share) * (1.0 - (RUCK_KING - 1.0) * d), 0.1)
	return share


## Contested bulls on the ground in a side's midfield or ruck, each counted at
## his tier's share (a Hall of Famer is one full bull).
func _bulls(side: int) -> float:
	var n := 0.0
	for p in (squads[side] as Squad).ground:
		if str(p["role"]) in ["MID", "RUCK"]:
			n += _ds(p, "bull")
	return n

static func boundary_restart(cross_fp: float, f50: float, disposal_kind: String,
		out_on_full: bool, touched: bool, last_disposal := true) -> String:
	if out_on_full:
		return "free"
	if absf(cross_fp) < f50 and ["kick", "handball"].has(disposal_kind) and not touched:
		return "free" if last_disposal else "intent"
	return "throwin"


func kick_in_fp(side: int) -> float:
	var dir := 1.0 if side == 0 else -1.0
	return dir * (float(Ratings.T["goal_line"]) - GOAL_SQUARE_DEPTH * 0.5)


## Forward-50 entry resolution: contest the mark, then roll for goal / behind /
## rebound. This is where almost all of the scoring variance lives.
## An entry's marking contest starts from Matchups.MARK_BASE when a defender is
## matched on the forward (the coach's match-up odds), and from far less when he
## is not: an unmatched entry is a lead into space the backs crowd, held only when
## the lines or his own game in the air win it. Together they hold real AFL's
## 12.4 marks inside 50 a team a game (Champion Data 2026; director 2026-11-21:
## "marks i50 need to go back to afl normal"; it was 25 a game).
const ENTRY_LEAD_BASE := 0.10
## The two lines' gap an entry reads (the forwards' marking less the backs'
## reading of the play): -10.6 on average on the old engine scale, -35.2 on the
## attributes as they are (150 matches of 2026 lists, 2026-11-26). The entry
## reads the gap from this centre, so the average entry is marked as often as
## the old tuning had it and each point of the gap still counts the same.
## The same rule moved every fixed number in this file that an attribute is
## read against (the rating rebuild, docs/RATING_REBUILD.md): the number moves
## by its slope x the shift in that spot's mean reading. Example: metres
## gained = average x (0.55 + 0.90 x Speed/100) read Carry before; the ball
## carrier's Speed averages 66 where his Carry averaged 50, so 0.55 is 0.405.
const ENTRY_LINES_CENTRE := -24.6
## A shot off the ground, a snap or a crumb, against one from a mark (1.16). Fewer
## entries are marked, so more goals come off the deck, as in real footy.
const LOOSE_SHOT := 1.0


## The base mark chance of an entry: the match-up's when he has a direct
## opponent, the lead's otherwise.
func _entry_mark_base(matched: Dictionary) -> float:
	return Matchups.MARK_BASE if not matched.is_empty() else _tv("entry_lead", ENTRY_LEAD_BASE)


const I50_GIVE := {"mark": 0.104, "ground": 0.468, "lead": 0.312}
## A ball given off off the deck goes by hand this often; from a mark, by foot.
const I50_HAND_SHARE := 0.70
## How often the pass reaches him, at a 50 kick against a 50 defence.
const I50_GIVE_REACH := 0.86
## A kick to a lead is marked this often (a set shot); otherwise he runs onto it.
const I50_LEAD_MARK := 0.55


const CRUMB_ROLES := {"FWD": 1.0, "MID": 0.15, "RUCK": 0.1, "DEF": 0.03}
## The share of spoils that do not score which are crumbed, before the
## crumber's Pressure.
const CRUMB_P := 0.30     # of spoils that do not score, before the crumber's pressure
## A snap off the deck's goal chance against an unmarked shot.
const CRUMB_SNAP := 0.85  # a snap off the deck, against an unmarked shot
## How much more often a Crumber is the one at the fall of the ball.
const CRUMBER_AT_FEET := 2.0


## Who attends a centre bounce for `side`: the ruck who contests it and the
## three inside midfielders on the ground (the best contested players among
## the mids not on a wing). Deterministic: no dice.
func _centre_attendees(side: int) -> Array:
	var sq: Squad = squads[side]
	var out: Array = _contestant(sq).duplicate()
	var mids := []
	for p in sq.ground:
		if str(p["role"]) == "MID" and not Roles.on_wing(p) and not out.has(p):
			mids.append(p)
	mids.sort_custom(func(a, b): return _a(a, "contested_ball") > _a(b, "contested_ball"))
	for p in mids.slice(0, 3):
		out.append(p)
	return out


## The centre bounce for `side` as MatchSim will play it: the ruck who goes up
## ({} with no one to) and the inside midfielders who attend, best first. The
## centre-bounce scene shows exactly these players and never picks its own.
## Read-only: no dice.
func bounce_attendees(side: int) -> Dictionary:
	var ruck := _contestant(squads[side])
	return {"ruck": ruck[0] if not ruck.is_empty() else {},
			"mids": _centre_attendees(side).slice(ruck.size())}


func _first_gain(carrier, cleared, is_kick_in: bool) -> String:
	if is_kick_in:
		return "up"
	match chain_origin:
		"centre", "stoppage":
			if cleared == null:
				return "gb"
			return "cp" if str(cleared.get("id", "")) == str(carrier.get("id", "")) else "up"
		"free":
			return "cp"
		"turnover":
			if bool(_chain_from.get("marked", false)):
				return "cp" if bool(_chain_from.get("contested", false)) else "up"
			return "gb"
	return "gb"


## One possession: contested or uncontested, and a ground-ball get when it
## was won off the deck. Bookkeeping only.
func _gain(side: int, carrier, how: String) -> void:
	if how == "":
		return
	if how == "up":
		_t(side, "uncontested_possessions")
		_p(carrier, "uncontested_possessions")
		return
	_t(side, "contested_possessions")
	_p(carrier, "contested_possessions")
	if how == "gb":
		_t(side, "ground_ball_gets")
		_p(carrier, "ground_ball_gets")


## Run and carry (director, 2026-10-07: running bounces must be real): a
## carrier with space - not tackled or rushed, not kicking in, going forward
## from outside his forward 50 - sometimes takes on the space and runs with
## it before he disposes of it, likelier and further the better he carries
## it. A run is distance covered with the ball, angled across the ground as
## much as forward, so the ground the disposal gained is unchanged and the
## match plays exactly as before. He bounces it every BOUNCE_EVERY metres.
## The disposal's event carries "run" (metres) for the pitch.
const BOUNCE_EVERY := 15.0
## The base chance a carrier with space runs and carries (see the comment
## above BOUNCE_EVERY).
const RUN_P := 0.03

const RUN_DOWN_P := 0.25
## The shortest run before a run-down tackle, in metres.
const RUN_DOWN_MIN := 8.0
## The longest run before a run-down tackle, in metres.
const RUN_DOWN_MAX := 18.0

func _shot(side: int, shooter, set_shot: bool, result: String, metres := -1.0, spot := "",
		counted := false) -> void:
	if shooter == null:
		return
	shot_log.append([side, 1 if set_shot else 0, metres if set_shot else -1.0, result, spot if set_shot else ""])
	_t(side, "shots")
	_p(shooter, "shots")
	if not counted:
		_t(side, "disposals")
		_t(side, "kicks")
		_p(shooter, "disposals")
		_p(shooter, "kicks")
		# Every disposal is a possession: the ball he shoots with came from a mark or a
		# free kick where no possession was counted, so it counts here, uncontested.
		var st: Dictionary = player_stats[str(shooter["id"])]
		if float(st.get("contested_possessions", 0.0)) + float(st.get("uncontested_possessions", 0.0)) \
				< float(st.get("disposals", 0.0)):
			_gain(side, shooter, "up")
	if result == "goal":
		_effective(side, shooter)
	if set_shot:
		_p(shooter, "set_shots")
		if result == "goal":
			_p(shooter, "set_goals")
		elif result == "behind":
			_p(shooter, "set_behinds")


## A score: its points by how the chain began (score sources), and one score
## involvement for everyone who touched the ball in the chain.
func _scored(side: int, points: int, scorer) -> void:
	_t(side, "score_from_" + chain_origin, float(points))
	_swing_momentum(side, MOMENTUM_GOAL if points >= 6 else MOMENTUM_BEHIND)
	if scorer != null:
		_chain_touch[str(scorer["id"])] = scorer
	for id in _chain_touch:
		var p: Dictionary = _chain_touch[id]
		if _on_ground(side, str(id)).is_empty():
			continue
		_p(p, "score_involvements")


## A score swings momentum to `side`: less the nearer it already is to the
## cap, more when it is turning the other side's run.
func _swing_momentum(side: int, amount: float) -> void:
	var s := 1.0 if side == 0 else -1.0
	if s * momentum < 0.0:
		# Turning a side that has run away with it is harder.
		amount *= 1.0 - runaway_hold * runaway()
	momentum = clampf(momentum + s * amount * (1.0 - s * momentum), -1.0, 1.0)


## How far the side with the run of play has run away with it, 0..1: 0 unless
## that side leads by more than runaway_lead, 1 at runaway_lead + RUNAWAY_SPAN
## or more.
func runaway() -> float:
	if momentum == 0.0:
		return 0.0
	var lead := float(score(0) - score(1)) * signf(momentum)
	return clampf((lead - runaway_lead) / RUNAWAY_SPAN, 0.0, 1.0)


func _assist(side: int, from, to) -> void:
	if from == null or (from as Dictionary).is_empty() or str(from["id"]) == str(to["id"]):
		return
	_t(side, "goal_assists")
	_p(from, "goal_assists")


func _tag_shot(set_shot: bool) -> void:
	(events[events.size() - 1] as Dictionary)["set_shot"] = set_shot


## Shot quality from the inside-50 kick: 0.95x from a poor creator, 1.07x
## from an elite one (1.0 at Vision 44: it was 50 on the old engine scale, moved
## with the feeders' mean as ENTRY_LINES_CENTRE says).
const FEED_BASE := 0.947
## How much the feeder's Vision adds to shot quality (see FEED_BASE).
const FEED_SLOPE := 0.12


## The goal chance for a shot. With `credit`, the tactical, fatigue and
## call multipliers are also logged as expected points in `impact`.
func shot_chance(side: int, shooter: Dictionary, marked: bool, spoilt: bool, credit := false,
		feeder = null, defender = null) -> float:
	var T := _rates()
	var opp := 1 - side
	var atk: Squad = squads[side]
	var dfn: Squad = squads[opp]
	var goal_p := float(T["inside50_goal"])
	if weather == "windy":
		if current_quarter > 4:
			# Extra time is two short halves, an end each: the breeze evens out.
			goal_p *= (BREEZE_WITH + BREEZE_AGAINST) * 0.5
		else:
			goal_p *= BREEZE_WITH if with_breeze(side) else BREEZE_AGAINST
	goal_p *= 0.827 + 0.40 * _a(shooter, "forward_craft") / 100.0
	goal_p *= 1.16 if marked else _tv("loose_shot", LOOSE_SHOT)
	goal_p *= 0.82 + 0.36 * _a(shooter, "goalkicking") / 100.0
	if spoilt and not marked:
		goal_p *= 0.58
	goal_p *= 0.917 + 0.20 * atk.attack / 100.0
	# The delivery inside 50: a creative kick makes the shot a better one.
	if feeder != null:
		goal_p *= FEED_BASE + FEED_SLOPE * _a(feeder, "vision") / 100.0
	goal_p *= 1.06 - 0.12 * dfn.defence / 100.0
	if credit:
		# What fresh legs would have given, for the Legs line.
		var fresh := goal_p * (0.827 + 0.40 * _a_fresh(shooter, "forward_craft") / 100.0) \
				/ (0.827 + 0.40 * _a(shooter, "forward_craft") / 100.0) \
				* (0.82 + 0.36 * _a_fresh(shooter, "goalkicking") / 100.0) \
				/ (0.82 + 0.36 * _a(shooter, "goalkicking") / 100.0)
		_credit(side, "legs", 6.0 * (goal_p - fresh))
	var before := goal_p
	var own := _pv(side, "goal")
	# The press closes the corridor: half the attacking plan's edge.
	if own > 1.0 and _pv(opp, "press") > 1.0:
		own = 1.0 + (own - 1.0) * CORRIDOR_PRESS_GOAL
	goal_p *= own * _ar(side, "goal")
	if credit:
		_credit(side, "gameplan", 6.0 * (goal_p - before))
	before = goal_p
	# Controlled Tempo picks the press apart and is too slow to punish an
	# attacking side on the rebound; everyone else meets both in full.
	if _plan(side) != "controlled":
		goal_p *= _pv(opp, "opp_goal")
		goal_p *= _pv(opp, "exposed") * _ar(opp, "exposed")
	# This chain broke their press: the defence it runs at is outnumbered.
	if _broke_press == side and _pv(opp, "press") > 1.0:
		goal_p *= PRESS_BROKEN_EXPOSED
	if credit:
		_credit(opp, "gameplan", 6.0 * (before - goal_p))
	before = goal_p
	var tr := 1.0
	tr *= 1.0 + 0.06 * _ds(shooter, "sharpshooter")
	if not marked:
		tr *= 1.0 + 0.12 * _ds(shooter, "crumber")
	tr *= 1.0 + 0.05 * _ds(feeder, "playmaker")
	if synergies[side].has("tall_small"):
		tr *= _spow(side, "tall_small")
	goal_p *= tr
	if credit:
		_credit(side, "traits", 6.0 * (goal_p - before))
	before = goal_p
	var dtr := 1.0
	if defender != null and _trait(defender, "lockdown"):
		dtr *= 1.0 - (1.0 - LOCKDOWN) * _ds(defender, "lockdown")
	else:
		dtr *= _lockdown_on(side, shooter)
	if synergies[opp].has("intercept_wall"):
		dtr *= _spow(opp, "intercept_wall")
	goal_p *= dtr
	if credit:
		_credit(opp, "traits", 6.0 * (before - goal_p))
	before = goal_p
	var call_mult := 1.0
	# Throw numbers at it: more of your shots go in. Slow it down: fewer
	# shots at goal, both ends - the game goes quiet. Flood: numbers back.
	if _burst(side, "surge"):
		call_mult *= SURGE_GOAL
	if _burst(side, "hold"):
		call_mult *= HOLD_GOAL
	if _burst(side, "flood"):
		call_mult *= FLOOD_GOAL
	if _burst(side, "push"):
		call_mult *= PUSH_GOAL
	goal_p *= call_mult
	if credit:
		_credit(side, "bursts", 6.0 * (goal_p - before))
	before = goal_p
	var opp_mult := 1.0
	if _burst(opp, "flood"):
		opp_mult *= FLOOD_OPP_GOAL
	if _burst(opp, "hold"):
		opp_mult *= HOLD_OPP_GOAL
	if _burst(opp, "stack"):
		opp_mult *= STACK_OPP_GOAL
	if _burst(opp, "surge"):
		opp_mult *= SURGE_OPP_GOAL
	if _burst(opp, "push"):
		opp_mult *= PUSH_OPP_GOAL
	goal_p *= opp_mult
	if credit:
		_credit(opp, "bursts", 6.0 * (before - goal_p))
	return goal_p


## An event line with `prefix` and the score, `side` first:
## "prefix - Name g.b (pts) def Name g.b (pts)".
func _scoreline(side: int, prefix: String) -> String:
	var opp := 1 - side
	return "%s - %s %d.%d (%d) def %s %d.%d (%d)" % [
			prefix, squads[side].name,
			goals(side), behinds(side), score(side),
			squads[opp].name, goals(opp), behinds(opp), score(opp)]


# ---------------------------------------------------------------------------
# Driver
# ---------------------------------------------------------------------------
func quarter_in_progress() -> bool:
	return _q_active


func can_sit_down(side: int) -> bool:
	return _at_talk_break() and _talk_at(side, "sit").is_empty()


## True at half time before the side's speech.
func can_speak(side: int) -> bool:
	return _at_talk_break() and current_quarter == 3 and _talk_at(side, "speech").is_empty()


## Whether the match is at quarter, half or three-quarter time.
func _at_talk_break() -> bool:
	return not _q_active and current_quarter >= 2 and current_quarter <= 4


## This break's talk of a kind for a side, {} before it is made.
func talk_now(side: int, kind: String) -> Dictionary:
	return _talk_at(side, kind)


## `side`'s talk of `kind` at this break, or an empty dictionary.
func _talk_at(side: int, kind: String) -> Dictionary:
	for t in talk_log:
		if int(t["side"]) == side and str(t["kind"]) == kind and int(t["q"]) == current_quarter:
			return t
	return {}


## The edge a talk has (BreakTalks.edge): a sit-down with `id`, or the speech
## when `id` is "".
func talk_edge(side: int, kind: String, id := "") -> int:
	var sq: Squad = squads[side]
	return BreakTalks.edge(kind, sq.talk_manage, sq.talk_arch, talk_trust(side, id))


## His trust in his coach (Trust.gd), or the group's average for "": your club's
## players only; a rival's are neutral to theirs.
func talk_trust(side: int, id := "") -> int:
	var sq: Squad = squads[side]
	if not sq.talk_trust or CoachEffects.relations.is_empty():
		return 0
	if id != "":
		return Trust.value(CoachEffects.relations, Trust.player_key(id))
	var total := 0
	var n := 0
	for p in sq.ground + sq.bench:
		total += Trust.value(CoachEffects.relations, Trust.player_key(str(p["id"])))
		n += 1
	return roundi(float(total) / float(n)) if n > 0 else 0


## Who can be sat down with: anyone of the side still in the match.
func talk_ok(side: int, id: String) -> bool:
	for p in (squads[side] as Squad).ground + (squads[side] as Squad).bench:
		if str(p["id"]) == id:
			return true
	return false


func needs_extra_time() -> bool:
	return finals_mode and extra_time_allowed and not extra_time_played and current_quarter > 4 \
			and score(0) == score(1)


const GOLDEN_POINT_CHAINS := 60
## The golden-point cap for this match (tests lower it to reach the fallback).
var golden_point_chains := GOLDEN_POINT_CHAINS


## Logs the final siren with `prefix` and both scores.
func _emit_full_time(prefix: String) -> void:
	_emit("final", -1, 0.0, null, "%s - %s %d.%d (%d) | %s %d.%d (%d)" % [
			prefix, squads[0].name, goals(0), behinds(0), score(0),
			squads[1].name, goals(1), behinds(1), score(1)])


const MID_KICK_INTERCEPT := 0.04
## The share of a chain's time a midfield intercept gives back (it cut the
## passage short). Measured: none drops disposals; a whole chain lifts
## clearances and hitouts (more ball-ups).
const MID_GIVE_BACK := 0.5
## The chain time owed back by midfield intercepts; a whole chain is given
## back once it reaches 1.
var _mid_give_back := 0.0


func _kick_marked(side: int, taker, at: float, marked: bool) -> void:
	if not marked:
		return
	_won_back["marked"] = true
	_t(side, "marks")
	_p(taker, "marks")
	_t(side, "intercept_marks")
	_p(taker, "intercept_marks")
	_emit("mark", side, at, taker, "%s intercepts it on the mark" % GameDB.player_display_name(taker))
	var ev: Dictionary = events[events.size() - 1]
	ev["general_play"] = true
	ev["intercept"] = true


## Of the clangers not paid as frees, the share the other side takes outright
## (the rest stay a contest: a fumble, a ball knocked loose), and of those, the
## share taken on the mark by an average reader. Calibrated with
## tools/audit/intercept_impl.gd against Champion Data 2025.
const CLANGER_TAKEN := 1.0
## The share of those taken outright that are marked (see CLANGER_TAKEN).
const CLANGER_MARKED := 0.3
## Of rushed kicks that go straight to the opposition, the share an average
## reader marks (match flow: they replace the clanger after a ball-up, which
## gave defenders most of their intercept marks).
const PRESS_KICK_MARKED := 0.4


## The 18 on-ground players per side, so the pitch view can draw real
## guernseys and the match stats screen can show a real box score.
func rosters() -> Array:
	var out := []
	for sq in squads:
		var r := []
		var side := out.size()
		var on: Array = (sq as Squad).ground.duplicate()
		for p in (sq as Squad).bench:
			if _played[side].has(str(p["id"])):
				on.append(p)
		on.append_array(injured_off[side])
		on.append_array(subbed_off[side])
		for p in on:
			r.append({
				"id": str(p["id"]), "num": int(p["num"]),
				"name": GameDB.player_display_name(p), "role": str(p["role"]),
				# "role" is the slot he filled today; this is his own position.
				"list_role": str(p.get("own_role", p["role"])),
				"club": _side_club(side, p), "overall": int(Rating.ovr(p)),
				# Presentation only: the view puts the named wings on the wings.
				"line": str(p.get("line", "")),
			})
		out.append(r)
	return out


## Every goal and behind in order, small enough to keep for every match of
## the season (the box score's worm, BoxScore): [quarter, minute, side,
## 1 goal / 0 behind, kicker id, 1 set shot / 0].
func scoring_log() -> Array:
	var out := []
	for e in events:
		var kind := str(e.get("kind", ""))
		if kind == "goal" or kind == "behind":
			out.append([int(e["q"]), int(e["min"]), int(e["side"]), 1 if kind == "goal" else 0,
					str(e.get("player_id", "")), 1 if bool(e.get("setshot", false)) or bool(e.get("set", false)) else 0])
	return out


## The match result so far: score, goals, behinds, each quarter's scores,
## winner (-1 for a draw) and margin, the team and player stats, the events,
## and the plans, talks, weather, timeline, impact, duels, injuries and
## reports that make up the match record.
func result() -> Dictionary:
	var s0 := score(0)
	var s1 := score(1)
	var winner := 0 if s0 > s1 else (1 if s1 > s0 else -1)
	var qsc := []
	# Four quarters, then extra time (if played) as a fifth period, so the
	# periods always add up to the final score.
	for q in range(q_goals.size()):
		qsc.append([q_goals[q][0] * 6 + q_behinds[q][0],
				q_goals[q][1] * 6 + q_behinds[q][1]])
	return {
		"roster": rosters(),
		"bench": opening_bench.duplicate(true),
		"score": [s0, s1],
		"goals": [goals(0), goals(1)],
		"behinds": [behinds(0), behinds(1)],
		"quarters": qsc,
		"scoring": scoring_log(),
		"q_goals": q_goals.duplicate(true),
		"q_behinds": q_behinds.duplicate(true),
		"team": [team_stats[0].duplicate(), team_stats[1].duplicate()],
		"players": player_stats.duplicate(true),
		"exertion": exertion.duplicate(),
		"events": events,
		"winner": winner,
		"margin": absi(s0 - s1),
		"home": squads[0].code,
		"away": squads[1].code,
		"tactics_history": tactics_history.duplicate(true),
		"talks": talk_log.duplicate(true),
		"weather": weather,
		# The day's turn at a break, once played (row 160): where it started and
		# which break it turned at; "" and 0 for a day that held.
		"weather_start": weather_start,
		"weather_turned_after": weather_turned_after,
		# Which side kicks with the breeze in the first quarter, for the ground's flags and
		# the big screen's arrow after the match (looks only: set from the seed at the start).
		"breeze_side": breeze_side,
		"timeline": timeline.duplicate(true),
		"quarter_teams": quarter_teams.duplicate(true),
		"extra_time": extra_time_played,
		"impact": impact.duplicate(true),
		"impact_by": impact_by.duplicate(true),
		"moments": moments.duplicate(true),
		"interchanges": interchanges.duplicate(),
		"duels": duel_log.duplicate(true),
		"roam_pairs": roam_pairs.duplicate(true),
		"duel_changes": duel_changes.duplicate(true),
		"matchups": duels.duplicate(true),
		"interceptor": interceptor.duplicate(),
		"interceptor_changes": interceptor_changes.duplicate(true),
		"injuries": injuries.duplicate(true),
		"reports": reports.duplicate(true),
		"synergies": _synergies_played(),
		"synergy_share": _synergy_share(),
		"q4_legs": [snappedf(float(_q4_legs[0][0]) / maxf(1.0, float(_q4_legs[0][1])), 0.1),
				snappedf(float(_q4_legs[1][0]) / maxf(1.0, float(_q4_legs[1][1])), 0.1)],
		"tag_drops": tag_drops.duplicate(true),
	}


# ---------------------------------------------------------------------------
# Legs: fatigue and rotations
# ---------------------------------------------------------------------------
## The energy a player loses each chain on the ground, before his line,
## durability and the pace.
const ENERGY_DRAIN := 0.9            # per chain on the ground, before modifiers
## The energy a player gets back each chain on the bench.
const ENERGY_BENCH_RECOVER := 4.0    # per chain on the bench
## The energy every player gets back at each quarter break.
const ENERGY_BREAK_RECOVER := 20.0   # at each quarter break
## The chains between rotation checks, at CADENCE_CHAINS a game.
const ROTATE_EVERY := 3              # chains between rotation checks, at CADENCE_CHAINS a game
## The chain count the rotation cadence and call lengths were set for: they scale
## with chains_per_game so a match's interchanges and a call's minutes stay the
## same when chains get shorter (match flow, 2026-10-10).
const CADENCE_CHAINS := 200.0


## `n` chains at CADENCE_CHAINS a game, in this match's chains.
func _chains_for(n: int) -> int:
	return maxi(1, roundi(float(n) * float(_rates()["chains_per_game"]) / CADENCE_CHAINS))
## How fast each line tires: midfielders most, defenders least.
const ROLE_DRAIN := {"MID": 1.25, "RUCK": 1.15, "DEF": 0.85, "FWD": 0.9}
## GPS-style distance covered. A full-game player at the base rate covers
## about 14.8 km before role and tactical modifiers; rotations bring the
## typical match-day player into the AFL-like 10-14 km range.
const GPS_METRES_PER_CHAIN := 82.0
## Each line's share of the distance covered.
const GPS_ROLE_MULT := {"MID": 1.08, "RUCK": 1.00, "DEF": 0.95, "FWD": 0.92}
## The extra distance a wing covers.
const GPS_WING_MULT := 1.12
## The extra distance a player who touched the ball covers.
const GPS_TOUCH_MULT := 1.04
## The extra distance a played-through man covers.
const GPS_FOCUS_MULT := 1.06
## The extra distance a tagger covers.
const GPS_TAGGER_MULT := 1.08
## The extra distance a tagged player covers.
const GPS_TAGGED_MULT := 1.06
## The rating from which a player rotates on the policy's star line
## instead of its role line.
const STAR_OVR := 80
## Energy below which a player is rotated off: stars are ridden harder.
const ROTATION_POLICIES := {
	"hard": {"label": "Protect freshness", "role": 80.0, "star": 68.0,
			"text": "Anyone tiring comes off early, our stars included. Fresh legs all day, less time on the ground for our best."},
	"normal": {"label": "Balanced rotations", "role": 70.0, "star": 50.0,
			"text": "Rotate the group. Our stars stay on a little longer than the rest."},
	"stars": {"label": "Prioritise key players", "role": 68.0, "star": 25.0,
			"text": "Our stars stay on until they are cooked. More time on the ground for them, but they fade late."},
}
## fit(): effective-attribute multiplier. 0.80 + 0.25 x energy puts an
## average match (~80 energy) at 1.0: fresh 1.05, cooked (30) 0.875.
const FIT_BASE := 0.80
## How much each point of energy adds to fit (see FIT_BASE).
const FIT_SLOPE := 0.25


## How well `p` is playing right now, as a multiplier on his attributes:
## his energy, Leadership in the last quarter, Big Game in a big game or a
## final, his form, morale and a break talk's lift.
func fit(p: Dictionary) -> float:
	var id: String = p["id"]
	var e: float = energy.get(id, 100.0)
	var hit = _fit_cache.get(id)
	if hit != null and hit[0] == e:
		return hit[1]
	var f := FIT_BASE + FIT_SLOPE * e / 100.0
	# Leadership lifts him in the last quarter (director, 1 Dec 2026: finals
	# moved to Big Game); Big Game all match in a big game or a final.
	if current_quarter >= 4:
		f += LEADERSHIP_LIFT * _ds(p, "leadership")
	if finals_mode or bool(big_game[int(_side_of_id.get(id, 0))]):
		f += BIG_GAME_LIFT * _ds(p, "big_game")
	f += ClubLife.form(p) + float(_arch_form.get(id, 0.0)) + float(_talk_lift.get(id, 0.0))
	f -= float(_fam_cut.get(id, 0.0))
	_fit_cache[id] = [e, f]
	return f


## The trait that played a part in the goal just logged, for the feed: a
## Crumber's goal off the deck, a leader's goal in the last quarter, a Big
## Game player's goal in a big game. Presentation only.
func _trait_note(p) -> void:
	if p == null:
		return
	var ev: Dictionary = events[events.size() - 1]
	if bool(ev.get("crumb", false)) and _trait(p, "crumber"):
		ev["trait"] = "crumber"
	elif (finals_mode or bool(big_game[int(_side_of_id.get(str(p.get("id", "")), 0))])) and _trait(p, "big_game"):
		ev["trait"] = "big_game"
	elif current_quarter >= 4 and _trait(p, "leadership"):
		ev["trait"] = "leadership"


## Skill fixes, director review 3 (2026-11-28, #2344). Each is centred on the
## league's own average at that read, measured over real picked sides
## (180 matches, the Work Rate anchor's method), so the league rates hold and
## only the gap between players moves.
## (b) The lead: reading the ball and one-on-one count the same.
## 0.418 and 0.275 with 0.62 reading + 0.38 one-on-one: option B's 0.40 / 0.60
## stop averages 2.71 below that (one-on-one averages 12.3 under reading).
const LEAD_MARK_BASE := 0.407
## The base spoil chance on a lead (see LEAD_MARK_BASE).
const LEAD_SPOIL_BASE := 0.287
## A defender's rating at stopping a lead: his reading of the play and his
## one-on-one game, the latter weighted more.
func _lead_stop(defender: Dictionary) -> float:
	return 0.40 * _a(defender, "reading_play") + 0.60 * _contest_of(defender, "one_on_one")

## (c) Clean ball use keeps the ball: the chain's last disposer's Disposal
## moves the end-of-chain clanger (CLANGER_SKILL 1.5, option B: 30 v 80 is about 37%
## each way), and moves the pressured turnover more than before.
const CLANGER_SKILL := 1.5
## The chain's last disposer averages 51.5 (180 matches, 28,663 chain ends).
const DISPOSAL_LEAGUE := 51.5
## The clanger multiplier from the chain's last disposer for `side`: higher
## below the league's Disposal, lower above it, and less with Time and
## Space. 1 when no disposer of `side` is known.
func _clanger_ball_use(side: int) -> float:
	if _last_disp.is_empty() or _last_disp.get("carrier") == null:
		return 1.0
	var c = _last_disp["carrier"]
	if not ((squads[side] as Squad).ground.has(c) or (squads[side] as Squad).bench.has(c)):
		return 1.0
	return maxf(0.0, 1.0 + CLANGER_SKILL * (DISPOSAL_LEAGUE - _a(c, "disposal")) / 100.0) \
			* _time_and_space(c)

## Pressured carriers average Disposal 53.1: 1.303 - 0.65 x 0.531 is the old
## 1.170 - 0.40 x 0.531.
const PRESS_USE_BASE := 1.303
## How likely a pressured `carrier` is to turn it over, by his Disposal:
## lower the better he uses it.
func _press_ball_use(carrier: Dictionary) -> float:
	return PRESS_USE_BASE - 0.65 * _a(carrier, "disposal") / 100.0

## (d) Vision: a field kick outside forward 50 finds a better target, so it
## goes further (VISION_GAIN 0.45, option B: 30 v 80 is about 11% a kick each way),
## before his kicking range caps it.
const VISION_GAIN := 0.45
## Field kickers outside forward 50 average Vision 44.3 (43,992 kicks).
const VISION_LEAGUE := 44.3
## The ground a kick gains from the kicker's Vision against the league's.
func _vision_gain(carrier: Dictionary) -> float:
	return 1.0 + VISION_GAIN * (_a(carrier, "vision") - VISION_LEAGUE) / 100.0

## (e) The forward's ground ball at the fall: Pressure and Speed, half each.
## Was 0.841 and 0.808 with 0.30 x Pressure: the forwards at these reads average
## 6.5 (deck) and 7.8 (spill) points more Speed than Pressure.
const GROUND_WIN_DECK := 0.831
## The base for winning a spill at ground level (see GROUND_WIN_DECK).
const GROUND_WIN_SPILL := 0.796
## His skill at winning the ball at ground level: `base` plus his Pressure
## and Speed.
func _ground_win_skill(p: Dictionary, base: float) -> float:
	return base + 0.15 * _a(p, "pressure") / 100.0 + 0.15 * _a(p, "speed") / 100.0


## Whether `p` has trait `key`, worked out once a player a match.
func _trait(p: Dictionary, key: String) -> bool:
	var id: String = p.get("id", "")
	var known = _traits.get(id)
	if known == null:
		known = Traits.of(p)
		_traits[id] = known
	return known.has(key)


## His Football DNA tier in `key` (0 none): what he holds (_trait), at his
## tier; a key a test hands him holds at Hall of Fame.
func _tier(p: Dictionary, key: String) -> int:
	if p == null or p.is_empty() or not _trait(p, key):
		return 0
	var id: String = p.get("id", "")
	var tiers = _dna_tiers.get(id)
	if tiers == null:
		tiers = Traits.tier_map(p)
		_dna_tiers[id] = tiers
	return int((tiers as Dictionary).get(key, FootballDNA.HALL_OF_FAME))


## How much of `key`'s full effect he brings: his tier's share (Bronze 25%
## to Legend 115%) of the kind's full size (FootballDNA.FULL, the re-solve).
## 0 when he does not hold it. Example: a Gold Sharpshooter shoots 1 + 0.06 x
## 0.75 x FULL better.
func _ds(p, key: String) -> float:
	if p == null:
		return 0.0
	var t := _tier(p, key)
	return 0.0 if t <= 0 else FootballDNA.share(t) * FootballDNA.full(key)


## One event's DNA change, kept within ±DNA_EVENT_CAP of it (sign-off: "still
## subject to the ±25% single-event cap").
const DNA_EVENT_CAP := 0.25


## A trait multiplier held within DNA_EVENT_CAP either way of 1.
static func _dna_mult(m: float) -> float:
	return clampf(m, 1.0 - DNA_EVENT_CAP, 1.0 + DNA_EVENT_CAP)


## A synergy's effect for `side` at the level its holders bring (Traits.levels;
## a synergy a test switches on runs in full).
func _spow(side: int, key: String) -> float:
	return Traits.power_at(key, float((synergy_levels[side] as Dictionary).get(key, 1.0)))


## A synergy's second effect (Traits.power2_at) for `side` at the level its
## holders bring, as _spow.
func _spow2(side: int, key: String) -> float:
	return Traits.power2_at(key, float((synergy_levels[side] as Dictionary).get(key, 1.0)))


## Football DNA sizes at Hall of Fame (director, #2344 sign-off, 2026-11-29;
## each holder brings his tier's share: Bronze 25% to Legend 115%).
## Mobile ruck: his pick for the clearance, and as a marking target.
const MOBILE_RUCK_CLEAR := 0.25
## Mobile ruck's lift as a marking target.
const MOBILE_RUCK_TARGET := 0.15
## Stoppage craft: his pick for the clearance (Q5: +20%).
const STOPPAGE_CRAFT := 0.20
## Time and Space: his clangers (Q5: -15%). A Basketball background brings a
## little of it (a twentieth of a Hall of Famer's).
const TIME_AND_SPACE := 0.15
## The share of Time and Space a Basketball background brings.
const BASKETBALL_SPACE := 0.05
## Evasion: the pressure on him (Q5: -15%).
const EVASION := 0.15
## Line-breaker: the ground he gains with it (Q5: +8%).
const LINE_BREAKER := 0.08
## Rebounding defender: the ground he gains out of his defensive 50.
const REBOUNDER := 0.10
## Torpedo specialist: the ground his kicks gain, and how far his shot can
## swing either way.
const TORPEDO_GAIN := 0.10
## How far a Torpedo specialist's shot can swing either way.
const TORPEDO_ACC := 0.06
## Gorilla forward: his mark chance on a key defender. Backline enforcer: a
## key forward's on him. Leading forward: his on the lead, unmatched.
const GORILLA_EDGE := 0.06
## Backline enforcer's cut to a key forward's mark chance on him.
const ENFORCER_EDGE := 0.06
## Leading forward's lift to his mark chance on the lead, unmatched.
const LEADING_EDGE := 0.05
## Leadership: his lift in the last quarter and in finals (today's Big-game
## size).
const LEADERSHIP_LIFT := 0.05
## Big Game's lift to fit for the whole of a big game, at Hall of Fame times
## his tier's share (director, 1 Dec 2026: "+5%", the size of Leadership's).
const BIG_GAME_LIFT := 0.05


## The cut to `c`'s clangers from Time and Space and a Basketball
## background; 1 with neither.
func _time_and_space(c) -> float:
	var s := _ds(c, "time_and_space") + BASKETBALL_SPACE * _ds(c, "basketball")
	return 1.0 if s <= 0.0 else _dna_mult(1.0 - TIME_AND_SPACE * s)


## The ground a disposal gains from the carrier's traits: Line breaker,
## Rebounder in his defensive 50, Torpedo on a kick.
func _dna_gain(carrier, in_d50: bool, kind: String) -> float:
	var m := 1.0 + LINE_BREAKER * _ds(carrier, "line_breaker")
	if in_d50:
		m += REBOUNDER * _ds(carrier, "rebounder")
	if kind == "kick":
		m += TORPEDO_GAIN * _ds(carrier, "torpedo")
	return _dna_mult(m)


## The marking edge a forward's Football DNA gives in an entry: a Gorilla on a
## key defender, a Leading forward with nobody on him; a Backline enforcer on
## a key forward takes it away.
func _forward_dna_edge(shooter: Dictionary, matched: Dictionary) -> float:
	if matched.is_empty():
		return LEADING_EDGE * _ds(shooter, "leading_forward")
	var e := 0.0
	if _trait(shooter, "gorilla") and Rating.apos_of(matched) == "Key Defender":
		e += GORILLA_EDGE * _ds(shooter, "gorilla")
	if _trait(matched, "backline_enforcer") and Rating.apos_of(shooter) == "Key Forward":
		e -= ENFORCER_EDGE * _ds(matched, "backline_enforcer")
	return e


## A player's attribute as he is playing right now: his fitness and form
## (fit), and out of position his Technical and Footy IQ attributes cut by
## the director's share for the spot (Rating.line_cut, RATING_REBUILD §2).
## Physical and Mental attributes are never cut.
func _a(p: Dictionary, key: String) -> float:
	return _skill(p, key) * fit(p)


## His side of a one-on-one contest in the air: the contest attribute
## (Contested marking going for it, One-on-one defence stopping it) with his
## Strength (Attributes.STRENGTH_SHARE).
func _contest_of(p: Dictionary, key: String) -> float:
	return (1.0 - Attributes.STRENGTH_SHARE) * _a(p, key) + Attributes.STRENGTH_SHARE * _a(p, "strength")


## His attribute before his legs on the day (fit), out-of-position cut included
## (_a_fresh), kept the first time a match asks. A pick that reads several of his
## attributes multiplies each by one fit(p), the same number _a would ask for
## every time (bug bash M-10).
func _skill(p: Dictionary, key: String) -> float:
	var id: String = p["id"]
	var mine = _engine_cache.get(id)
	if mine == null:
		mine = {}
		_engine_cache[id] = mine
	var role = p.get("role")
	var row = mine.get(role)
	if row == null:
		row = {}
		mine[role] = row
	var v = row.get(key)
	if v == null:
		v = _a_fresh(p, key)
		row[key] = v
	return v


## His attribute in this spot on fresh legs: the out-of-position cut only
## (the Legs line compares it with _a).
func _a_fresh(p: Dictionary, key: String) -> float:
	var v := Attributes.value(p.get("attr", {}), key)
	if Attributes.CUT_BY_POSITION.has(key):
		v *= 1.0 - _spot_cut(p)
	return v


## His out-of-position cut in the line he is playing now, 0 in his own line
## (cached by id and line: a rotation that moves him re-reads it).
var _spot_cuts := {}
## His out-of-position cut in the line he plays now (see the comment above
## _spot_cuts).
func _spot_cut(p: Dictionary) -> float:
	var line := str(p.get("role", "MID"))
	var k := str(p.get("id", "")) + "|" + line
	var c = _spot_cuts.get(k)
	if c == null:
		c = Rating.line_cut(p, line)
		_spot_cuts[k] = c
	return c


## The back zone's role weights for a pick on ball use among `group`: each
## line's CARRY_BACK_RETUNED weight scaled by its players' intercept^2 over
## their ball use^2, so each line takes the share of the ball row 92's
## intercept pick gave it, and within a line the better ball user gets more.
## Pure: no dice, no tuned number.
func _back_roles(group: Array) -> Dictionary:
	var by_int := {}
	var by_use := {}
	for p in group:
		var r := str(p["role"])
		by_int[r] = float(by_int.get(r, 0.0)) + pow(maxf(1.0, _a(p, "reading_play")), 2.0)
		by_use[r] = float(by_use.get(r, 0.0)) + pow(maxf(1.0, _ball_use(p)), 2.0)
	var out := {}
	for r in CARRY_BACK_RETUNED:
		var w := float(CARRY_BACK_RETUNED[r])
		out[r] = w * float(by_int[r]) / float(by_use[r]) if by_use.has(r) else w
	return out


## Rebound 50 (Champion Data: moving the ball from the defensive 50 into the
## midfield), director 2026-11-07 "credit rebounds": every exit counts, by
## whoever takes it out, his kick, his handball or his run through a tackle.
## `from_atk` and `to_atk` are the ball's spot before and after, from the
## side's own view; `how` is the exit route (rebound_log). The one place a
## rebound 50 is credited.
func _rebound_exit(side: int, carrier, from_atk: float, to_atk: float, how: String) -> void:
	var f50 := float(Ratings.T["forward50_line"])
	if from_atk <= -f50 and to_atk > -f50:
		_t(side, "rebounds")
		_p(carrier, "rebounds")
		rebound_log[side][how] = int((rebound_log[side] as Dictionary).get(how, 0)) + 1
		_exit_open = true
		_post_exit = true


## His use of the ball as he is playing right now: the kick-in taker's and
## the back-zone carrier's rating (BALL_USE).
func _ball_use(p: Dictionary) -> float:
	var f := fit(p)
	return BALL_USE_CARRY * (_skill(p, "work_rate") * f) + BALL_USE_DISPOSAL * (_skill(p, "kicking") * f)


## Mean fit of the on-ground midfielders and rucks: who wins the stoppages.
func _mid_fit(side: int) -> float:
	var total := 0.0
	var n := 0
	for p in (squads[side] as Squad).ground:
		if str(p["role"]) == "MID" or str(p["role"]) == "RUCK":
			total += fit(p)
			n += 1
	return total / float(n) if n > 0 else 1.0


## The rotations a competent coach runs this quarter (director, 2026-11-03:
## the break call is cut, rotations follow the season plan and the legs).
## A club developing and managing its list protects freshness, as does any
## side on a hot day; a close last quarter, or the second half of a final,
## rides the stars (a star running on empty then brings the "rest him now"
## moment); otherwise balanced rotations.
func auto_rotation(side: int, season_plan := "steady") -> String:
	if side < 0 or side > 1:
		return "normal"
	var close := absi(score(side) - score(1 - side)) <= AUTO_RIDE_MARGIN
	if close and (current_quarter >= 4 or (finals_mode and current_quarter >= 3)):
		return "stars"
	if season_plan == "develop" or weather == "hot":
		return "hard"
	return "normal"


## Within this margin (points) a late quarter is close enough to ride the stars.
const AUTO_RIDE_MARGIN := 18


## Sets `side`'s rotation policy to `key`; ignored for an unknown side or
## policy.
func set_rotation_policy(side: int, key: String) -> void:
	if side >= 0 and side <= 1 and ROTATION_POLICIES.has(key):
		rotation_policy[side] = key


## After every chain: momentum fades, each player's distance, legs and
## recovery move on by the plans and calls in force, the calls count down,
## and the synergies, injuries and rotations are checked.
func _after_chain() -> void:
	momentum *= lerpf(MOMENTUM_DECAY, runaway_decay, runaway())
	# Distance, drain and recovery were set for 180 chains a game: a chain is
	# a share of the game's minutes, so per-game loads stay the same.
	var per_chain := 180.0 / float(_rates()["chains_per_game"])
	for side in range(2):
		var sq: Squad = squads[side]
		# Distance and fatigue both respond to the plan's tempo, pep talk and
		# "throw numbers at it". Running Machine / Engine reduce fatigue only:
		# good runners still log the kilometres they actually cover.
		# Bring the heat burns legs, not extra kilometres: its pace is fatigue only.
		var heat_legs := _pep_mult(side, "pace") if _pep(side) == "heat" else 1.0
		var movement_pace := _pv(side, "pace") * (1.0 if _pep(side) == "heat" else _pep_mult(side, "pace"))
		if _burst(side, "surge"):
			movement_pace *= SURGE_PACE
		var fatigue_pace := movement_pace * heat_legs * _ar(side, "legs")
		if weather == "hot":
			fatigue_pace *= HOT_DRAIN
		if synergies[side].has("running_machine"):
			fatigue_pace *= _spow(side, "running_machine")
		var tagger_id := ""
		if _tag_id(side) != "":
			var tagger = tagger_of(side)
			if tagger != null:
				tagger_id = str(tagger["id"])
		# Asked once a side, not once a player (the same answers every time).
		var focus_now := _focus_slots(side)
		var tagged_id := _tag_id(1 - side)
		var holding := _burst(side, "hold")
		var flooding := _burst(side, "flood")
		var stacking := _burst(side, "stack")
		var pushing := _burst(side, "push")
		for p in sq.ground:
			var id := str(p["id"])
			var role := str(p["role"])
			var gps := GPS_METRES_PER_CHAIN * per_chain * float(GPS_ROLE_MULT.get(role, 1.0)) * movement_pace
			if Roles.on_wing(p):
				gps *= GPS_WING_MULT
			if _chain_touch.has(id):
				gps *= GPS_TOUCH_MULT
			if focus_now.has(id):
				gps *= GPS_FOCUS_MULT
			if id == tagger_id:
				gps *= GPS_TAGGER_MULT
			if id == tagged_id:
				gps *= GPS_TAGGED_MULT
			# Short-term calls move specific lines as football would: slowing
			# down cuts running; a flood asks backs/mids to fold behind the
			# ball; stacking a stoppage pulls mids/rucks into the contest.
			if holding:
				gps *= 0.84
			elif flooding:
				gps *= 1.10 if role == "MID" else (1.07 if role == "DEF" or role == "RUCK" else 0.94)
			elif stacking:
				gps *= 1.08 if role == "MID" or role == "RUCK" else 0.98
			elif pushing:
				# Numbers forward: the midfield and the backs run up past the ball.
				gps *= 1.08 if role == "MID" or role == "DEF" else 1.0
			_t(side, "distance_run", gps)
			_p(p, "distance_run", gps)

			# Endurance (main read the old Durability here: 74.6 on average for a side's
			# 18, Endurance 54.5, so the drain's 1.2 became 1.12 and an average side tires
			# as before; ENTRY_LINES_CENTRE says how each centre moved). The 40/30/30
			# blend (director 2026-11-27) put a side's 18 at 57.5, so 1.12 is 1.132.
			var dur := float((p["attr"] as Dictionary).get("endurance", 70.0))
			var d := ENERGY_DRAIN * per_chain * float(ROLE_DRAIN.get(role, 1.0)) 					* (1.132 - 0.4 * dur / 100.0) * fatigue_pace * Workload.drain_mult(p)
			d *= _dna_mult(1.0 - 0.25 * _ds(p, "engine"))
			exertion[id] = float(exertion.get(id, 0.0)) + d
			energy[id] = maxf(5.0, float(energy.get(id, 100.0)) - d)
		for p in sq.bench:
			var id := str(p["id"])
			energy[id] = minf(float(energy_caps.get(id, 100.0)), float(energy.get(id, 100.0)) + ENERGY_BENCH_RECOVER * per_chain)
		_fit_cache.clear()
		var b: Dictionary = bursts[side]
		for k in b.keys():
			b[k] = int(b[k]) - 1
			if int(b[k]) <= 0:
				b.erase(k)
	_chain_no += 1
	_synergy_tally()
	_check_injuries()
	if _chain_no % _chains_for(ROTATE_EVERY) == 0:
		for side in range(2):
			_auto_rotate(side)


func _check_injuries() -> void:
	# A substitute whose minute came before he did is not hurt (P3-8): checked
	# first, so a man going off hurt at the same moment doesn't bring him on to it.
	for inj in _injury_plan.duplicate():
		var on_yet: bool = _played[int(inj["side"])].has(str(inj["id"]))
		if bool(inj.get("sub", false)) and current_minute >= int(inj["at"]) and not on_yet:
			_injury_plan.erase(inj)
	for inj in _injury_plan.duplicate():
		if current_minute < int(inj["at"]):
			continue
		var side := int(inj["side"])
		var sq: Squad = squads[side]
		var id := str(inj["id"])
		var gi := -1
		for i in range(sq.ground.size()):
			if str((sq.ground[i] as Dictionary)["id"]) == id:
				gi = i
		var bi := -1
		for i in range(sq.bench.size()):
			if str((sq.bench[i] as Dictionary)["id"]) == id:
				bi = i
		if gi < 0 and (bi < 0 or not _played[side].has(id)):
			continue
		_injury_plan.erase(inj)
		var hurt: Dictionary = sq.ground[gi] if gi >= 0 else sq.bench[bi]
		var on := ""
		if gi >= 0 and not sq.sub.is_empty():
			# The substitute takes the hurt man's place; he is off for good.
			on = str((sq.sub[0] as Dictionary)["id"])
			_bring_sub(side, gi, true)
			(injured_off[side] as Array).append(hurt)
			var rec_s := {"side": side, "id": id, "q": current_quarter, "min": current_minute,
					"weeks": int(inj["weeks"]), "kind": str(inj["kind"]), "on": on}
			injuries.append(rec_s)
			_emit("injury", side, fp, hurt, "%s is hurt: %s" % [GameDB.player_display_name(hurt), Injuries.wording(str(inj["kind"]))])
			events[events.size() - 1]["on"] = on
			events[events.size() - 1]["on_sub"] = "medical" if EraRules.medical_sub() else "substitute"
			_refill_duel(side, id)
			_drop_tag_on(id)
			continue
		if gi >= 0:
			var rep := _bench_for(side, str(hurt["role"]), 0.0)
			if rep >= 0:
				on = str((sq.bench[rep] as Dictionary)["id"])
				_swap(side, gi, rep)
				bi = rep
		var gone := false   # none left on the bench: he plays on hurt, match-ups and tag kept
		if bi >= 0 and str((sq.bench[bi] as Dictionary)["id"]) == id:
			sq.bench.remove_at(bi)
			(injured_off[side] as Array).append(hurt)
			gone = true
		var rec := {"side": side, "id": id, "q": current_quarter, "min": current_minute,
				"weeks": int(inj["weeks"]), "kind": str(inj["kind"]), "on": on}
		injuries.append(rec)
		_emit("injury", side, fp, hurt, "%s is hurt: %s" % [GameDB.player_display_name(hurt), Injuries.wording(str(inj["kind"]))])
		events[events.size() - 1]["on"] = on
		if gone:
			_refill_duel(side, id)
			_drop_tag_on(id)


## A tag on a player gone off hurt ends with him: no side keeps a hidden tag
## on someone no longer playing (the next break offers a fresh choice; an AI
## side picks again at its next call).
func _drop_tag_on(id: String) -> void:
	for side in range(2):
		if _tag_id(side) == id:
			var t: Dictionary = (tactics[side] as Dictionary).duplicate()
			t["tag_id"] = ""
			tactics[side] = t


## A tag goes on a midfielder: someone in a midfield slot today who is a
## midfielder by position (midfielder_on_ground), or on the bench by the slot
## he last filled. Anyone gone off hurt or not in the match is not a target.
func tag_target_ok(owner: int, id: String) -> bool:
	var g := _on_ground(owner, id)
	if not g.is_empty():
		return can_be_tagged(g)
	for p in (squads[owner] as Squad).bench:
		if str(p["id"]) == id:
			return can_be_tagged(p)
	return false


## End a tag whose man is still in the match but no longer a midfielder, and
## keep a record for the break to say so. A man gone off hurt is already
## reported as injured, so his tag just ends.
func _drop_tag(side: int, id: String) -> void:
	tactics[side]["tag_id"] = ""
	if taking_part(1 - side, id):
		tag_drops.append({"side": side, "id": id, "q": current_quarter})


## Check both sides' tags again: a rotation or a position change can leave a
## tag on someone who is no longer a midfielder.
func _recheck_tags() -> void:
	for side in range(2):
		var tag := _tag_id(side)
		if tag != "" and not tag_target_ok(1 - side, tag):
			var t: Dictionary = (tactics[side] as Dictionary).duplicate()
			tactics[side] = t
			_drop_tag(side, tag)


## Still taking part in the match: on the ground or on the bench, not gone
## off hurt.
func taking_part(side: int, id: String) -> bool:
	var sq: Squad = squads[side]
	for p in sq.ground + sq.bench:
		if str(p["id"]) == id:
			return true
	return false


## A player gone off hurt leaves the match-ups: a key forward's direct
## opponent is freed, and a matched defender's forward goes to the next
## defender on the ground in the default order (not recorded as a coach's
## change). The order of the match-ups is kept.
func _refill_duel(side: int, gone: String) -> void:
	(duels[1 - side] as Dictionary).erase(gone)
	var d: Dictionary = duels[side]
	for fid in d.keys():
		if str(d[fid]) != gone:
			continue
		var used := {}
		for f in d:
			used[str(d[f])] = true
		# The loose man has no forward of his own.
		used[str(interceptor[side])] = true
		var next := ""
		for p in Matchups.defenders((squads[side] as Squad).ground):
			if not used.has(str(p["id"])):
				next = str(p["id"])
				break
		if next == "":
			d.erase(fid)
		else:
			d[fid] = next


## One interchange per check: the most tired player past his policy's line
## comes off for the freshest bench player who can play the spot.
func _auto_rotate(side: int) -> void:
	var sq: Squad = squads[side]
	var policy: Dictionary = ROTATION_POLICIES.get(rotation_policy[side], ROTATION_POLICIES["normal"])
	var worst := -1
	var worst_e := 101.0
	var named_tagger := str((tactics[side] as Dictionary).get("tagger_id", "")) if _tag_id(side) != "" else ""
	for i in range(sq.ground.size()):
		var p: Dictionary = sq.ground[i]
		if str(_held.get(str(p["id"]), "")) == "keep":
			continue
		# The tagger the coach named stays on the ground while his tag is on
		# (director, 2026-10-14); he still tires, and injuries still apply.
		if named_tagger != "" and str(p["id"]) == named_tagger:
			continue
		var e := float(energy.get(str(p["id"]), 100.0))
		var line := float(policy["star"]) if int(Rating.ovr(p)) >= STAR_OVR else float(policy["role"])
		if e < line and e < worst_e:
			worst = i
			worst_e = e
	if worst < 0:
		_first_stint(side)
		return
	var bi := _bench_for(side, str((sq.ground[worst] as Dictionary)["role"]), 85.0, true)
	if bi >= 0:
		_swap(side, worst, bi)


## Every interchange player gets on the ground in an AFL match. From the second
## quarter, when nobody is past his line (a side whose legs last, such as a
## Running machine line), a bench player who has not yet played goes on for
## the most tired man in a spot he can play; the usual rotations then take
## over. The same for every club; a rest the coach called still holds, and the
## named tagger and play-through picks keep their own rules.
func _first_stint(side: int) -> void:
	if current_quarter < 2:
		return
	var sq: Squad = squads[side]
	var named := str((tactics[side] as Dictionary).get("tagger_id", "")) if _tag_id(side) != "" else ""
	var focus := {}
	for slot in FOCUS_SLOTS:
		var fid := str((tactics[side] as Dictionary).get(slot, ""))
		if fid != "":
			focus[fid] = slot
	for bi in range(sq.bench.size()):
		var on: Dictionary = sq.bench[bi]
		var on_id := str(on["id"])
		if _played[side].has(on_id) or str(_held.get(on_id, "")) == "rest":
			continue
		var best := -1
		var best_e := 101.0
		var best_fits := false
		for gi in range(sq.ground.size()):
			var p: Dictionary = sq.ground[gi]
			var pid := str(p["id"])
			if str(_held.get(pid, "")) == "keep" or (named != "" and pid == named):
				continue
			var role := str(p["role"])
			var focus_slot := str(focus.get(on_id, ""))
			if focus_slot != "" and not (FOCUS_SLOT_ROLES[focus_slot] as Array).has(role):
				continue
			# Played through the midfield: a midfielder's spot, not the ruck's
			# unless he can play ruck (director, 2026-11-27).
			if focus_slot == "focus_mid" and role == "RUCK" and not Traits.plays(on, "RUCK"):
				continue
			if named != "" and on_id == named and role != "MID":
				continue
			var fits := Traits.plays(on, role) or focus_slot != ""
			var e := float(energy.get(pid, 100.0))
			if (fits and not best_fits) or (fits == best_fits and e < best_e):
				best = gi
				best_e = e
				best_fits = fits
		if best >= 0:
			_swap(side, best, bi)
			return


## The freshest bench player (at or above `min_energy`) for a ground role,
## or -1. Natural or secondary role first (his own positions, never the slot
## he last filled); any bench player as a fallback.
## A back slot waits for a defender: one short of `min_energy` (by up to
## DEF_TIRED_GAP) still goes on before a fresh man from another line, and
## while a defender on the bench is more tired than that, a routine change in
## the back line waits. Another line's player goes into the back line only
## with no defender on the bench.
## `rotation`: a routine interchange, which leaves a rested star on the bench.
## The coach's named tagger goes back on only in a midfielder's place, and
## first when one comes off, so he picks the tag up again (tagger_of).
## Each play-through pick (focus_mid/fwd/def) goes back on the same way: only
## in a spot his call works from (FOCUS_SLOT_ROLES), which counts as his own
## line, and first when one does; on every path (a forced change puts him in
## another line only as the last man on the bench).
const DEF_TIRED_GAP := 25.0


## The bench index of the man to go on in `role` for `side`, or -1: fresh
## enough (`min_energy`), able to play there, a named tagger or a
## played-through man first where his call works; `rotation` for a routine
## change, which never puts a man out of his line.
func _bench_for(side: int, role: String, min_energy: float, rotation := false) -> int:
	var sq: Squad = squads[side]
	var named := str((tactics[side] as Dictionary).get("tagger_id", "")) if _tag_id(side) != "" else ""
	var focus := {}
	for slot in FOCUS_SLOTS:
		var fid := str((tactics[side] as Dictionary).get(slot, ""))
		if fid != "":
			focus[fid] = slot
	var best := -1
	var best_score := -INF
	var best_fits := false
	var def_waiting := false
	for i in range(sq.bench.size()):
		var p: Dictionary = sq.bench[i]
		var e := float(energy.get(str(p["id"]), 100.0))
		if rotation and str(_held.get(str(p["id"]), "")) == "rest":
			continue
		# A play-through pick goes back on only in a spot his call works from,
		# and first when one comes up, so the call never waits from a slot in
		# another line (director, 2026-11-12: the play-through midfielder
		# "spent the whole quarter parked in the goal square"). The line his
		# call names counts as his own, so a coach's out-of-position pick (a
		# forward played through the midfield) goes back on there too. A routine
		# change never puts him in another line; a forced one (an injury, a
		# rest the coach called) does only when no one else is on the bench.
		# A man played through the midfield takes the ruck's spot only if he can
		# play ruck (director, 2026-11-27: "Midfield spot only").
		var focus_slot := str(focus.get(str(p["id"]), ""))
		var in_his_line := focus_slot != "" and (FOCUS_SLOT_ROLES[focus_slot] as Array).has(role) \
				and not (role == "RUCK" and focus_slot == "focus_mid" and not Traits.plays(p, "RUCK"))
		var out_of_line := focus_slot != "" and not in_his_line
		if out_of_line and rotation:
			continue
		var fits := Traits.plays(p, role) or in_his_line
		if e < min_energy:
			if role != "DEF" or not fits:
				continue
			if e < min_energy - DEF_TIRED_GAP:
				def_waiting = true
				continue
		var is_named := rotation and named != "" and str(p["id"]) == named
		if is_named and role != "MID":
			continue
		var score := e + (100.0 if fits else 0.0) + (200.0 if is_named or in_his_line else 0.0)
		if out_of_line:
			score -= 1000.0
		if score > best_score:
			best = i
			best_score = score
			best_fits = fits
	if role == "DEF" and def_waiting and not best_fits:
		return -1
	return best


## The substitute of 2011-15 (EraRules, not the medical one) comes on at
## three-quarter time if no injury has called him: the most tired man on the
## ground goes off for good, as clubs used the sub to freshen the last
## quarter. A side with no substitute (every 2026 match) is untouched.
func _three_quarter_sub() -> void:
	if EraRules.medical_sub():
		return
	for side in range(2):
		var sq: Squad = squads[side]
		if sq.sub.is_empty() or sq.ground.is_empty():
			continue
		var gi := 0
		for i in range(1, sq.ground.size()):
			if float(energy.get(str(sq.ground[i]["id"]), 100.0)) < float(energy.get(str(sq.ground[gi]["id"]), 100.0)):
				gi = i
		var off: Dictionary = sq.ground[gi]
		_bring_sub(side, gi)
		(subbed_off[side] as Array).append(off)
		_refill_duel(side, str(off["id"]))
		_drop_tag_on(str(off["id"]))


## The substitute replaces ground player `gi` for the rest of the match (the
## caller decides where the man going off is kept). No interchange counted.
## `injury`: he comes on for a hurt man, whose injury line names him, so his
## own event stays out of the feed (MatchNotes).
func _bring_sub(side: int, gi: int, injury := false) -> void:
	var sq: Squad = squads[side]
	var on: Dictionary = sq.sub[0]
	sq.sub.clear()
	var off: Dictionary = sq.ground[gi]
	var slot := str(off["role"])
	var on_slot: Dictionary = on if str(on["role"]) == slot else Ratings._for_slot(on, slot)
	sq.ground[gi] = on_slot
	var id := str(on["id"])
	energy_caps[id] = Workload.energy_cap(on)
	energy[id] = _start_energy(on)
	_played[side][id] = true
	_fit_cache.clear()
	events.append({
		"q": current_quarter, "min": current_minute, "kind": "sub", "side": side, "fp": fp,
		"name": GameDB.player_display_name(on_slot), "player_id": id,
		"num": int(on["num"]), "off_num": int(off["num"]), "club": _side_club(side, on),
		"substitute": true, "medical": EraRules.medical_sub(), "for_injury": injury,
		"off_name": GameDB.player_display_name(off),
		"text": "%s: %s on for %s" % ["Medical sub" if EraRules.medical_sub() else "Substitute",
				GameDB.player_display_name(on_slot), GameDB.player_display_name(off)],
		"score": [score(0), score(1)], "goals": [goals(0), goals(1)],
		"behinds": [behinds(0), behinds(1)],
	})
	_recheck_tags()
	_refresh_synergies(side)


## Swaps ground player `gi` and bench player `bi` for `side` in the same
## slot: counts the interchange, logs it, and rechecks tags and synergies.
func _swap(side: int, gi: int, bi: int) -> void:
	var sq: Squad = squads[side]
	var off: Dictionary = sq.ground[gi]
	var on: Dictionary = sq.bench[bi]
	var slot := str(off["role"])
	var on_slot: Dictionary = on if str(on["role"]) == slot else Ratings._for_slot(on, slot)
	sq.ground[gi] = on_slot
	sq.bench[bi] = off
	interchanges[side] += 1
	_played[side][str(on["id"])] = true
	events.append({
		"q": current_quarter, "min": current_minute, "kind": "sub", "side": side, "fp": fp,
		"name": GameDB.player_display_name(on_slot), "player_id": str(on["id"]),
		"num": int(on["num"]), "off_num": int(off["num"]), "club": _side_club(side, on),
		"off_name": GameDB.player_display_name(off),
		"text": "Interchange: %s on for %s" % [GameDB.player_display_name(on_slot),
				GameDB.player_display_name(off)],
		"score": [score(0), score(1)], "goals": [goals(0), goals(1)],
		"behinds": [behinds(0), behinds(1)],
	})
	# The man who came on may be filling a slot that is not the midfield.
	_recheck_tags()
	_refresh_synergies(side)


## Audits and tests only: `synergy_forced[side][key]` holds a synergy on
## (true) or off (false) whatever the 18. Empty in play.
var synergy_forced := [{}, {}]
## Chains each synergy was on, per side, and the side's average on-ground legs
## (energy) over the last quarter: the after-match facts (MatchNotes).
var synergy_chains := [{}, {}]
## Per side, the running sum and count of the last quarter's average
## on-ground energy (see synergy_chains).
var _q4_legs := [[0.0, 0], [0.0, 0]]


## Each man's DNA tiers this match, by "id|role" (Traits.levels; row 217 speed).
var _syn_tiers := {}


## Works out which synergies `side`'s 18 on the ground have on, and at what
## level. Synergies follow the 18 on the ground (bug bash 5): a carrier going to the
## bench, off hurt or subbed out takes his part with him, and a player coming
## on can complete one. Asked at the first bounce and after every change of
## the 18 (_swap, _bring_sub), nowhere else. Pure: no dice. `feed`: the
## change of the 18 that switched one on or off says so on its own event
## ("synergy_on"/"synergy_off", labels), for the match feed.
func _refresh_synergies(side: int, feed := true) -> void:
	var lv := Traits.levels((squads[side] as Squad).ground, _syn_tiers)
	var now := []
	for key in Traits.SYNERGIES:
		if lv.has(key):
			now.append(key)
	var forced: Dictionary = synergy_forced[side]
	for key in forced:
		now.erase(key)
		lv.erase(key)
		if bool(forced[key]):
			now.append(key)
			lv[key] = 1.0
	synergy_levels[side] = lv
	var was: Array = synergies[side]
	if feed and not events.is_empty():
		var on := []
		var off := []
		for key in now:
			if not was.has(key):
				on.append(Traits.label(key))
		for key in was:
			if not now.has(key):
				off.append(Traits.label(key))
		if not on.is_empty():
			events[events.size() - 1]["synergy_on"] = on
		if not off.is_empty():
			events[events.size() - 1]["synergy_off"] = off
	synergies[side] = now


## Per chain: which synergies were on, and the last quarter's legs.
func _synergy_tally() -> void:
	for side in range(2):
		var d: Dictionary = synergy_chains[side]
		for key in synergies[side]:
			d[key] = int(d.get(key, 0)) + 1
		if current_quarter == 4:
			var sq: Squad = squads[side]
			var e := 0.0
			for p in sq.ground:
				e += float(energy.get(str(p["id"]), 100.0))
			_q4_legs[side][0] += e / maxf(1.0, sq.ground.size())
			_q4_legs[side][1] += 1


## The synergies each side had on at any time in the match, in SYNERGIES
## order (_synergy_share gives the share of the match's chains each was on).
func _synergies_played() -> Array:
	var out := [[], []]
	for side in range(2):
		for key in Traits.SYNERGIES:
			if (synergy_chains[side] as Dictionary).has(key) or (synergies[side] as Array).has(key):
				out[side].append(key)
	return out


## The share of the match's chains each synergy was on, per side.
func _synergy_share() -> Array:
	var out := [{}, {}]
	for side in range(2):
		for key in synergy_chains[side]:
			out[side][key] = snappedf(float(synergy_chains[side][key]) / maxf(1.0, float(_chain_no)), 0.001)
	return out


## Energy for one side, most tired first: [{id, name, num, role, overall,
## energy, on}] with the bench after the ground.
func legs(side: int) -> Array:
	var sq: Squad = squads[side]
	var out := []
	for group in [[sq.ground, true], [sq.bench, false]]:
		var rows := []
		for p in group[0]:
			rows.append({"id": str(p["id"]), "name": GameDB.player_display_name(p),
					"num": int(p["num"]), "role": str(p["role"]), "overall": int(Rating.ovr(p)),
					"energy": float(energy.get(str(p["id"]), 100.0)), "on": bool(group[1])})
		rows.sort_custom(func(a, b): return float(a["energy"]) < float(b["energy"]))
		out.append_array(rows)
	return out


# ---------------------------------------------------------------------------
# Match moments
# ---------------------------------------------------------------------------
## The most moment cards a quarter can bring.
const MAX_MOMENTS_Q := 2
## The fewest chains between two moment cards.
const MOMENT_GAP := 8                # chains between moments
## A short-term call from a moment card, and how long it lasts (possession
## chains; a quarter is about 45). Long enough to be a passage of play - the
## card says "the next ten minutes" - and every call ends at the break.
## (They lasted 4-8 chains, about two minutes, and measured as no-ops.)
const BURSTS := {
	"stack": {"label": "Stack the centre bounce", "chains": 12, "for": "for the next few centre bounces"},
	"flood": {"label": "Flood behind the ball", "chains": 45, "for": "for the rest of the quarter"},
	"push": {"label": "Push numbers forward", "chains": 45, "for": "for the rest of the quarter"},
	"surge": {"label": "Throw numbers at it", "chains": 15, "for": "for the next ten minutes"},
	"hold": {"label": "Slow it down", "chains": 15, "for": "for the next ten minutes"},
}


## What each call does while it lasts (the cards say these as percentages,
## GateOdds.burst_lines). Throw numbers: points of win chance at every
## contest, your shots and theirs, and the legs. Slow it down: your shots,
## theirs, clangers and the pressure you feel. Stack: points of win chance at
## a centre bounce (the contest clamp still holds) and their shots. Flood:
## yours and theirs. Slow it down and Flood both cost ground (BACK_GAIN).
## Push numbers forward (row 151) is the flood turned round: your shots and the
## ground you make a kick go up, and so do their shots when they win it back.
const SURGE_CONTEST := 0.03
## Throw numbers at it: the lift to your shots.
const SURGE_GOAL := 1.12
## Throw numbers at it: the lift to their shots.
const SURGE_OPP_GOAL := 1.25
## Throw numbers at it: how much faster the legs go.
const SURGE_PACE := 1.3
## Slow it down: the cut to your shots.
const HOLD_GOAL := 0.90
## Slow it down: the cut to their shots.
const HOLD_OPP_GOAL := 0.85
## Slow it down: the cut to your clangers.
const HOLD_CLANGERS := 0.75
## Slow it down: the cut to the pressure you feel.
const HOLD_TAKEN := 0.85
## Stack the centre bounce: the points of win chance at a centre bounce.
const STACK_CONTEST := 0.10
## Stack the centre bounce: the lift to their shots.
const STACK_OPP_GOAL := 1.12
## Flood behind the ball: the cut to your shots.
const FLOOD_GOAL := 0.90
## Flood behind the ball: the cut to their shots.
const FLOOD_OPP_GOAL := 0.80
## The ground a kick gains under Slow it down or a flood.
const BACK_GAIN := 0.85
## Push numbers forward: the lift to your shots.
const PUSH_GOAL := 1.12
## Push numbers forward: the lift to their shots when they win it back.
const PUSH_OPP_GOAL := 1.25
## Push numbers forward: the lift to the ground your kicks gain.
const PUSH_GAIN := 1.15
## A game's minutes on the clock (four quarters of 30).
const GAME_MINUTES := 120


## Whether `side` has the call `kind` on now.
func _burst(side: int, kind: String) -> bool:
	return (bursts[side] as Dictionary).has(kind)


## Whether a moment card can come now: the coach is in this match, the
## quarter has cards left, MOMENT_GAP chains have passed, and it is not
## extra time.
func _moment_ready() -> bool:
	return moment_side >= 0 and _moments_this_q < MAX_MOMENTS_Q \
			and _chain_no - _last_moment_chain >= MOMENT_GAP and current_quarter <= 4


## Raises moment card `m` for the coach's side at this minute, and counts it
## against the quarter's cards.
func _fire(m: Dictionary) -> void:
	m["q"] = current_quarter
	m["min"] = current_minute
	m["side"] = moment_side
	pending_moment = m
	_moments_this_q += 1
	_last_moment_chain = _chain_no


## The late centre-bounce call (the stoppage close games are decided on):
## Q4, the last 20 minutes, at a centre bounce, within two goals, once a
## match (the director's PC playtest, 2026-10-07: it came twice), the
## playtest aid's included.
func _bounce_moment(margin: int) -> bool:
	if current_quarter == 4 and at_centre and current_minute >= 100 and absi(margin) <= 12 \
			and not _asked.has("bounce"):
		_asked["bounce"] = int(_asked.get("bounce", 0)) + 1
		if _asked.has("bounce_playtest"):
			# The playtest aid already asked it. Spend the quarter's call here as
			# the real call would have, so every later call (a set shot most of
			# all) comes exactly as it would have without the aid.
			_moments_this_q += 1
			_last_moment_chain = _chain_no
			return false
		_fire_bounce(margin)
		return true
	return false


## Playtest aid (ARD-M8-007; Settings, "Centre-bounce scene every match"): the
## centre-bounce call comes at the first centre bounce of the last quarter,
## whatever the score or the minute, once a match. It sits outside the
## quarter's calls - their budget and spacing are put back - so every other
## call comes exactly when it would have, and "Play it straight" leaves the
## match as it was. Off by default; set from GameState.
var always_offer_bounce := false


## Raises the playtest centre-bounce card when it is on (see the comment
## above always_offer_bounce), putting the quarter's card count and spacing
## back. Returns whether it came.
func _playtest_bounce() -> bool:
	if not always_offer_bounce or moment_side < 0 or current_quarter != 4 or not at_centre \
			or _asked.has("bounce_playtest") or _asked.has("bounce"):
		return false
	_asked["bounce_playtest"] = true
	var calls := _moments_this_q
	var last := _last_moment_chain
	_fire_bounce(score(moment_side) - score(1 - moment_side))
	_moments_this_q = calls
	_last_moment_chain = last
	return true


## Raises the centre-bounce card at `margin`: Flood behind the ball or Push
## numbers forward, with the score and the time left in its title.
func _fire_bounce(margin: int) -> void:
	var state := "level" if margin == 0 else ("%d up" % margin if margin > 0 else "%d down" % -margin)
	var left: int = current_quarter * 30 - current_minute
	var to_go := EraFootball.clock_minutes(120 - current_minute, season_year)
	var when := "in the last minute" if to_go <= 1 else "with %d minutes left" % to_go
	var title := "Centre bounce · %s %s" % [state, when]
	# Two distinct calls, each with its own upside and downside and no
	# "Play it straight" (row 15): Flood behind the ball and Push numbers
	# forward (row 151, director 2026-11-10). Unanswered (skipped, auto-played)
	# is no call.
	_fire({"kind": "bounce", "default": -1, "title": title,
		"text": "Set up for the rest of the game.",
		"options": _sized([
			{"key": "flood", "label": "Flood behind the ball",
				"detail": "Numbers behind the ball. They score less easily, and so do we."},
			{"key": "push", "label": "Push numbers forward",
				"detail": "Numbers ahead of the ball. We score more easily, and so do they when they win it back."},
		], left, GateOdds.NONE_COST_BOUNCE)})


## The same late centre ball-up for a rival coach (every club gets the two
## moves; Director Bible 2.35: behind late means more aggressive, protecting a
## narrow lead means safer). Same window as the coach's call (the last quarter,
## the last 20 minutes, a centre ball-up, within two goals, once a match): in
## front he floods behind the ball, behind he pushes numbers forward, level he
## makes no call. From the scoreboard only, no dice. A side you coach is asked
## instead (_bounce_moment) and a simulated side of yours makes no call.
func _rival_ballup() -> void:
	if current_quarter != 4 or not at_centre or current_minute < 100:
		return
	for side in range(2):
		if side == moment_side or not (squads[side] as Squad).ai_plans or _asked.has("rival_bounce|%d" % side):
			continue
		var margin := score(side) - score(1 - side)
		if margin == 0 or absi(margin) > 12:
			continue
		_asked["rival_bounce|%d" % side] = true
		var key := "flood" if margin > 0 else "push"
		_set_burst(side, key)
		_emit("moment", side, fp, null, "%s: %s %s." % [squads[side].name, str(BURSTS[key]["label"]), str(BURSTS[key]["for"])])


## Put a short call on. Flood behind the ball and Push numbers forward are
## opposite set-ups: the new one replaces the other.
func _set_burst(side: int, key: String) -> void:
	var b: Dictionary = bursts[side]
	if key == "push":
		b.erase("flood")
	elif key == "flood":
		b.erase("push")
	b[key] = _chains_for(int(BURSTS[key]["chains"]))


## A risk card's options with what each does for you and what it costs, sized
## from the call's own constants and its length (GateOdds.burst_lines; bible
## §4): "gain" and "cost" lines the card shows under each choice. "none" keeps
## the match as it is and says what that leaves (`none_cost`).
func _sized(options: Array, minutes_left: int, none_cost: String) -> Array:
	for o in options:
		var k := str(o["key"])
		var two: Array = [GateOdds.NONE_GAIN, none_cost] if k == "none" else GateOdds.burst_lines(k, minutes_left, current_quarter >= 4)
		o["gain"] = GateOdds.gain(str(two[0]))
		o["cost"] = GateOdds.cost(str(two[1]))
	return options


## Whether the last quarter can still bring a late centre-bounce card after
## the quarter's cards are used, once MOMENT_GAP chains have passed.
func _late_bounce_ready() -> bool:
	return moment_side >= 0 and current_quarter == 4 and _moments_this_q == MAX_MOMENTS_Q \
			and _chain_no - _last_moment_chain >= MOMENT_GAP


## Situations spotted between chains: a hot opposition
## forward, a run of goals against, a tight last-quarter centre bounce.
func _boundary_moment() -> bool:
	if _playtest_bounce():
		return true
	if not _moment_ready():
		# The quarter's calls can be spent before a tight finish arrives: the
		# last quarter keeps one more for the centre bounce, so a close game
		# still gets it (measured: 43% of close finishes got it; 92% now).
		if _late_bounce_ready():
			return _bounce_moment(score(moment_side) - score(1 - moment_side))
		return false
	var me := moment_side
	var opp := 1 - me
	var margin := score(me) - score(opp)
	# No tired-star call: rotations are automatic for both sides (Director Bible
	# 2.60, 2.63 superseded 2026-11-03). Its Keep answer, also the skipped default,
	# held your star on past the line the rival's rotations take theirs off at
	# (fatigue parity, T3.F-defects), so your side now rotates on the same rule.
	# An opposition midfielder kicking a bag: a tag is a midfield job, so
	# only a midfielder can be answered with one.
	for id in player_stats:
		var st: Dictionary = player_stats[id]
		if int(st.get("goals", 0.0)) < 3 or _asked.has("hot|" + str(id)):
			continue
		var hot := _on_ground(opp, str(id))
		if hot.is_empty() or not taggable(hot) or _tag_id(me) == str(id):
			continue
		# The midfielder who would actually go to him (tagger_for). With none of
		# yours on the ground there is no tag to offer: the call waits (not
		# marked asked) until one is back on.
		var minder = tagger_of(me)
		if minder == null:
			continue
		_asked["hot|" + str(id)] = true
		var stopper := GameDB.player_display_name(minder)
		var hot_name := GameDB.player_display_name(hot)
		# The size of the call, from what the sim plays (GateOdds; row 120).
		# Each man's own touches (row 178).
		var on_him: Dictionary = minder
		var legs := float(energy.get(str(on_him.get("id", "")), 100.0))
		var kept := GateOdds.tag_kept(on_him, legs, hot)
		# A tag already on another of theirs moves if the coach says tag: the card
		# says so, and what leaving it where it is keeps (the answer itself is
		# unchanged: resolve_moment sets the tag on this man either way).
		var tagged := _on_ground(opp, _tag_id(me))
		var on_now := "" if tagged.is_empty() else GameDB.player_display_name(tagged)
		var lines := GateOdds.tag_call_lines(hot_name, stopper, kept, GateOdds.usual_touches(hot), on_now,
				GateOdds.usual_touches(tagged), GateOdds.tag_kept(on_him, legs, tagged))
		_fire({"kind": "hot", "player_id": str(id), "default": 1,
			"title": "%s has kicked %d" % [hot_name, int(st["goals"])],
			"text": "Their midfielder is hurting us on the scoreboard.",
			"options": [
				{"key": "tag", "label": ("Tag him with %s" if on_now == "" else "Move %s onto him") % stopper,
					"gain": lines["tag_gain"], "cost": lines["tag_cost"]},
				{"key": "leave", "label": "Back our defenders" if on_now == "" else "Leave the tag on %s" % on_now,
					"gain": lines["leave_gain"], "cost": lines["leave_cost"]},
			]})
		return true
	# Three goals in a row against.
	# Once a run: the key is where the run started (their goals before it),
	# so a fourth or fifth goal in the same run asks nothing new. A new run -
	# after you score - can ask again.
	var run_key := "run|%d" % (goals(opp) - int(_run[opp]))
	if _run[opp] >= 3 and not _asked.has(run_key):
		_asked[run_key] = true
		_fire_run_moves(_run[opp])
		return true
	# A tight last-quarter centre bounce.
	return _bounce_moment(margin)


## The run against you as two concrete moves (row 14):
## stack the next centre bounces to win the ball back from the middle, or flood
## behind the ball to stop the goals. Each carries its gain and cost as
## percentages (GateOdds.burst_lines), and neither is called the better. The
## card has no "ride it out": a side that is not asked (a simulated match)
## makes no call, default -1.
func _fire_run_moves(run: int) -> void:
	_fire({"kind": "momentum", "moves": true, "default": -1,
		"title": "They have kicked %d in a row" % run,
		"text": "Two ways to answer it from the next centre bounce.",
		"options": _sized([
			{"key": "stack", "label": "Stack the centre bounce",
				"detail": "Extra numbers at the centre bounce."},
			{"key": "flood", "label": "Flood behind the ball",
				"detail": "Everyone back, so they cannot run it in."},
		], current_quarter * 30 - current_minute, GateOdds.NONE_COST_RUN)})


## Lockdown: every shot by the player's direct opponent, from anywhere on the
## ground, is this much likelier to miss (bug bash 5: only the shots from the
## forward-50 contest it stood in counted, too few to show in a match).
const LOCKDOWN := 0.96
## ...and a midfielder's opponent's. A midfielder shoots far less often than a
## forward, so at 4% a Lockdown midfielder took 0.00 +/- 0.02 goals a match off
## the opposition (bug bash 5 audit): this is sized to show in a match.
const LOCKDOWN_MID := 0.80


## The goal-chance factor on `shooter` (of `side`) from a Lockdown on the
## ground as direct opponent: a defender's is the forward it is matched on
## (duels), a midfielder's the one `_midfield_minder` gives it. 1.0 for none.
func _lockdown_on(side: int, shooter: Dictionary) -> float:
	var sid := str(shooter.get("id", ""))
	var def_id := str((duels[1 - side] as Dictionary).get(sid, ""))
	if def_id != "":
		var d := _on_ground(1 - side, def_id)
		if not d.is_empty() and _trait(d, "lockdown"):
			return 1.0 - (1.0 - LOCKDOWN) * _ds(d, "lockdown")
	var minder := _midfield_minder(side, shooter)
	return 1.0 if minder.is_empty() else 1.0 - (1.0 - LOCKDOWN_MID) * _ds(minder, "lockdown")


## Lockdown's opponent. A defender's is the forward it is matched on; a
## midfielder's is one of their midfielders: each Lockdown midfielder on the
## ground picks up their best midfielder not already covered (most pressure
## first, best by rating first). Returns the Lockdown midfielder on `shooter`
## (of `side`), or {}.
func _midfield_minder(side: int, shooter: Dictionary) -> Dictionary:
	if str(shooter.get("role", "")) != "MID":
		return {}
	var minders := []
	for p in (squads[1 - side] as Squad).ground:
		if str(p["role"]) == "MID" and _trait(p, "lockdown"):
			minders.append(p)
	if minders.is_empty():
		return {}
	var mids := _by_roles((squads[side] as Squad).ground, ["MID"])
	mids.sort_custom(func(a, b): return int(Rating.ovr(a)) > int(Rating.ovr(b)))
	minders.sort_custom(func(a, b): return _a(a, "pressure") > _a(b, "pressure"))
	for i in range(mini(minders.size(), mids.size())):
		if str(mids[i]["id"]) == str(shooter.get("id", "")):
			return minders[i]
	return {}


## The player with id `id` on `side`'s ground, or an empty dictionary.
func _on_ground(side: int, id: String) -> Dictionary:
	for p in (squads[side] as Squad).ground:
		if str(p["id"]) == id:
			return p
	return {}


const SET_REF := 0.34
## The set-shot share the coach's set-shot call was sized for: the call comes
## up SET_SHOT_SHARE / set_share() as often per marked entry, so it is asked
## about as often in a match as it was at that share.
const SET_SHOT_SHARE := 0.55
## A missed set shot is usually a behind; now and then it falls short or
## goes out on the full.
const SET_MISS_BEHIND := 0.70


## A set shot's goal chance on the day: `goal_p` with the wet's harder kick
## (WEATHER_SIM "set_acc"). Every set shot goes through here: a band from the
## mark, a free kick, a mark in the goal-square pack, the teammate's shot when
## the coach plays on.
func _set_goal(goal_p: float) -> float:
	return clampf(goal_p * _wx("set_acc"), 0.03, 0.97)


## A set shot's behind chance once its goal chance is known: most misses are
## behinds, fewer on a windy day, when more fall short or go out on the full
## (WEATHER_SIM "miss_behind").
func _set_behind(goal_p: float) -> float:
	return (1.0 - goal_p) * SET_MISS_BEHIND * _wx("miss_behind")


## Row 77 (director ruling T8.Q9): real set shots are about 55% of shots
## (Champion Data shot counts, 2026: 5,951 of 10,859; SET_SHOT_EVIDENCE.md
## [WH]), so half the marks inside 50 go back and kick (SET_SHARE_ON), and each
## band converts at the real rate for its distance and angle: goals per set
## shot 2021-25 [ABC], straight in front 20-30 m 85%, 30-40 m 71%, 40-50 m 54%,
## over 50 m 33%; the pocket (10-20 m, wide) the mean of the two wide cells,
## 66% and 55%. Total scoring is held flat by the general-play shot off an
## unmarked entry (SET_GP_SHOT), not by softening the set shot.
const SET_BANDS_ON := [
	{"key": "close", "spot": "from 25 metres, straight in front", "metres": 25.0, "acc": 0.85, "share": 0.20},
	{"key": "front", "spot": "from 35 metres, straight in front", "metres": 35.0, "acc": 0.71, "share": 0.25},
	{"key": "angle", "spot": "from 45 metres on a slight angle", "metres": 45.0, "acc": 0.54, "share": 0.30},
	{"key": "pocket", "spot": "from the pocket, on a tight angle", "metres": 15.0, "acc": 0.605, "share": 0.15},
	{"key": "long", "spot": "from 55 metres out", "metres": 55.0, "acc": 0.33, "share": 0.10},
]
## Tuned on tools/balance.sh match 1000 (2026-11-09): 0.57 and 0.89 put set shots at about 55% of scoring
## shots with total scoring held, after the pressure and carrier changes had moved it to 50%.
const SET_SHARE_ON := 0.57
## The scale on a general-play shot's goal and behind chances (see
## SET_SHARE_ON).
const SET_GP_SHOT := 0.89


## The share of marks inside 50 that end in a set shot from the mark.
func set_share() -> float:
	return _tv("SET_SHARE_ON", SET_SHARE_ON)


## The bands with this shot's chances filled in: {goal, behind} per band.
static func set_bands(goal_p: float) -> Array:
	var out := []
	for b in SET_BANDS_ON:
		var band: Dictionary = b.duplicate()
		band["goal"] = clampf(float(b["acc"]) * goal_p / SET_REF, 0.03, 0.97)
		band["behind"] = (1.0 - float(band["goal"])) * SET_MISS_BEHIND
		out.append(band)
	return out


static func chance_words(p: float) -> String:
	if p >= 0.65:
		return "He kicks these most days"
	if p >= 0.5:
		return "Better than even"
	if p >= 0.35:
		return "A coin toss"
	if p >= 0.2:
		return "A tough shot"
	return "A long shot"


## A pass under pressure in words.
static func pass_words(p: float) -> String:
	if p >= 0.75:
		return "The pass is on"
	if p >= 0.6:
		return "The pass usually sticks"
	return "A risky pass"


## How good a kick for goal he is, from his forward craft and goalkicking.
static func kick_words(p: Dictionary) -> String:
	var a: Dictionary = p.get("attr", {})
	var k := 0.5 * float(a.get("forward_craft", 50)) + 0.5 * float(a.get("goalkicking", 50))
	if k >= 85:
		return "one of our best kicks for goal"
	if k >= 65:
		return "a reliable kick"
	if k >= 50:
		return "a fair kick"
	return "no natural kick for goal"


## His legs in words.
static func legs_words(e: float) -> String:
	if e >= 75.0:
		return "he is fresh"
	if e >= 55.0:
		return "he is tiring"
	return "his legs are gone"


func _option_points(o: Dictionary) -> float:
	var g := float(o.get("goal", 0.0))
	if str(o.get("key", "")) == "pass":
		return g * 6.0 + float(o.get("pass", 0.0)) * (1.0 - float(o.get("mate_goal", 0.0))) * 0.6 * _wx("miss_behind")
	return g * 6.0 + float(o.get("behind", 0.0))


func _closer_spot(side: int, from_fp: float, gain: float) -> float:
	var dir := 1.0 if side == 0 else -1.0
	var gl := float(Ratings.T["goal_line"])
	var out := gl - absf(from_fp)
	return dir * (gl - clampf(out - gain, 10.0, 30.0))


## How far nearer goal a played-on pass finds the teammate, in metres.
const PASS_GAIN := 15.0


func _tag_result(crumb: bool) -> void:
	var ev: Dictionary = events[events.size() - 1]
	ev["set"] = not crumb
	# A snap off the pack is general play, though a set-shot choice led to it.
	ev["setshot"] = not crumb
	if crumb:
		ev["crumb"] = true


func _deck_odds(side: int, exclude: String, ctx: Dictionary) -> Dictionary:
	var pick_ctx := ctx.duplicate()
	pick_ctx["zone"] = ""
	var rows := []
	var total := 0.0
	for p in (squads[side] as Squad).ground:
		if str(p["id"]) == exclude:
			continue
		var w: float = float(CRUMB_ROLES.get(str(p["role"]), 0.0)) * pow(maxf(1.0, _a(p, "pressure")), 2.0)
		if str(p["role"]) == "FWD":
			w *= float(GROUND_SIZES.get(fwd_size(p), 1.0))
		w *= _tactic_player_mult(side, p, "crumb", pick_ctx)
		rows.append([p, w])
		total += w
	if rows.is_empty():
		return {"goal": 0.0, "behind": PACK_RUSHED}
	if total <= 0.0:
		rows = [[rows[0][0], 1.0]]
		total = 1.0
	var goal := 0.0
	var behind := 0.0
	for row in rows:
		var share: float = float(row[1]) / total
		if share <= 0.0:
			continue
		var crumber: Dictionary = row[0]
		var gathers := clampf(PACK_CRUMB * (0.618 + 0.6 * _a(crumber, "pressure") / 100.0), 0.0, 1.0)
		var snap := clampf(shot_chance(side, crumber, false, false) * CRUMB_SNAP, 0.0, 1.0)
		var bh: float = float(_rates()["inside50_behind"]) * (0.836 + 0.40 * _a(crumber, "forward_craft") / 100.0)
		goal += share * gathers * snap
		behind += share * (gathers * minf(bh, 1.0 - snap) + (1.0 - gathers) * PACK_RUSHED)
	return {"goal": goal, "behind": behind}


## A defender in a goal-square pack: reading it first, then marking it.
func _pack_def(p: Dictionary) -> float:
	return 0.6 * _a(p, "reading_play") + 0.4 * _contest_of(p, "one_on_one")


## Logs a goal-square pack event with its `outcome` and the ids of the
## marker, spoiler, crumber and defender in it.
func _pack_event(side: int, at: float, actor, outcome: String, ids: Dictionary, text: String) -> void:
	_emit("pack", side, at, actor, text)
	var ev: Dictionary = events[events.size() - 1]
	ev["outcome"] = outcome
	for k in ["marker_id", "spoiler_id", "crumber_id", "defender_id"]:
		ev[k] = str(ids.get(k, ""))


## A free kick paid inside the forward 50 is a set shot from where it was
## paid (ARD backlog item 24: real set shots are about 55% of shots, and the
## frees in 50 are a big part of them). The taker is whoever it was paid to.
func _free_set_taker(side: int, at_fp: float) -> Dictionary:
	if int(_free_taker.get("side", -1)) != side:
		return {}
	var atk_fp := at_fp if side == 0 else -at_fp
	if atk_fp < float(Ratings.T["forward50_line"]):
		return {}
	return _on_ground(side, str(_free_taker.get("id", "")))


## Set-shot conversion by distance alone (docs/research/SET_SHOT_EVIDENCE.md:
## 97% at 0-15 m falling to 36% beyond 50 m), for an ordinary kick.
const FREE_SET_ACC := [[10.0, 0.97], [20.0, 0.92], [30.0, 0.80], [40.0, 0.62], [50.0, 0.45], [60.0, 0.33]]


## The accuracy of a set shot from `metres` out, read off FREE_SET_ACC
## between its points and held at its ends.
static func free_set_acc(metres: float) -> float:
	var pts: Array = FREE_SET_ACC
	if metres <= float(pts[0][0]):
		return float(pts[0][1])
	for i in range(1, pts.size()):
		if metres <= float(pts[i][0]):
			var t := (metres - float(pts[i - 1][0])) / (float(pts[i][0]) - float(pts[i - 1][0]))
			return lerpf(float(pts[i - 1][1]), float(pts[i][1]), t)
	return float(pts[pts.size() - 1][1])


const PACK_THROUGH := 0.08       # sails over everyone
## The share of kicks over the pack that go through for a goal.
const PACK_THROUGH_GOAL := 0.55  # and through the big sticks, else a behind
## The chance a forward marks it in a level pack.
const PACK_MARK := 0.30          # a forward marks it, level pack
## The chance the defence marks or punches it in a level pack.
const PACK_DEFENCE := 0.25       # the defence marks or punches it, level pack
## The accuracy of a pack mark's shot from the square.
const PACK_MARK_ACC := 0.92      # his shot from the square, an ordinary kick
## The chance a crumber gathers a spoil, before his Pressure.
const PACK_CRUMB := 0.45         # spoiled: a crumber gathers, before pressure
## The chance an ungathered spoil is rushed through; otherwise it is cleared.
const PACK_RUSHED := 0.60        # not gathered: rushed through, else they clear it
## The pack's gap (the marking forward's contest less the best back's pack
## read): -13.7 a bomb on the old engine scale, -29.6 on the attributes as
## they are (3,060 bombs, every pair of 2026 lists, 2026-11-26). Read from
## this centre, so the average pack is marked as often as the old tuning had
## it (ENTRY_LINES_CENTRE's rule). The back who wins it marks from Contested
## marking 51.5, his 60 less the 8.5 the average best back moved.
const PACK_LINES_CENTRE := -15.9


func _end_moment_chain(outcome: String, new_fp: float, side: int) -> void:
	_set_choice = {}
	fp = new_fp
	at_centre = outcome == "score"
	kick_in = outcome == "behind"
	next_side = (1 - side) if outcome == "turnover" or outcome == "behind" else -1
	_prev_end = outcome
	_after_chain()


## Adds a score to `side`'s run and ends the other side's.
func _score_run(side: int) -> void:
	_run[side] += 1
	_run[1 - side] = 0


# ---------------------------------------------------------------------------
# The rival coach (live matches)
# ---------------------------------------------------------------------------
## The opposition's plan for the coming quarter: its usual game (standing:
## the plan its coach settled on for the season), protecting a big lead or chasing
## a big deficit (ai_mood). From the second quarter it reads the plan you ran
## last quarter and, when it is one of the main three, switches to the plan
## that beats it (COUNTER) if that plan is worth nearly as much to it as its
## usual game (COUNTER_GIVE, on PlanFit.plan_score). The scoreboard comes
## first: a big lead or deficit decides before any counter. With a specialist
## tagger on the ground it tags your most influential midfielder; without one
## it does not (a tag by a good midfielder costs more than it takes,
## _tag_drag).
## A sharper tactical group (Squad.tactics_read) reacts to a smaller margin
## (react_margin) and tags from quarter time rather than half time
## (tag_quarter).
## His senior coach's tendency (Squad.coach_style, COACH_STYLES) moves when
## he reacts, never what his players can do.
## The Assistant's report and the break sheet say all of this in football
## words (RivalRead), from these same constants and functions.
## The plan that beats each of the main three (the triangle at PLANS).
const COUNTER := {"controlled": "attacking", "defensive": "controlled", "attacking": "defensive"}
## How much less (PlanFit.plan_score) a counter may be worth than the usual
## game and still be played.
const COUNTER_GIVE := 0.3
## The first quarter a rival coach answers the plan you ran (the one before).
const COUNTER_Q := 2
## The margin (points) that moves a rival coach whose box reads the game
## averagely (Squad.tactics_read 0); a sharper box needs REACT_SPAN less per
## point of read (react_margin).
const REACT_BASE := 18.0
## How much sooner a sharper rival box reacts, per point of read.
const REACT_SPAN := 8.0
## A box this sharp (Squad.tactics_read; CoachEffects.level(STRONG_CUT))
## tags from quarter time (TAG_Q_SHARP); any other waits for half time
## (TAG_Q_SLOW).
const TAG_SHARP_READ := 0.4
## The quarter a sharp rival box can tag from.
const TAG_Q_SHARP := 2
## The quarter any other rival box can tag from.
const TAG_Q_SLOW := 3
## Aerial contests one of your men must have won roaming (player_stats
## "roam_wins") before the rival coach sends a forward to stand him.
const LOOSE_MINDER_WINS := 2


## The margin that moves a coach whose box reads the game at `read`.
static func react_margin(read: float) -> float:
	return REACT_BASE - REACT_SPAN * read


## The first quarter a box reading the game at `read` sends its tagger.
static func tag_quarter(read: float) -> int:
	return TAG_Q_SHARP if read >= TAG_SHARP_READ else TAG_Q_SLOW


## How the scoreboard has `side`'s coach going into the quarter, by the rule
## ai_tactics plays: "protect" (well in front: he shuts up shop), "chase"
## (well behind: he chases), "lost_q" (behind after half time and outscored
## last quarter: he chases), "" (neither: his usual game, or his answer to
## yours). Pure: no dice, nothing set.
func ai_mood(side: int) -> String:
	var margin := score(side) - score(1 - side)
	var react := react_margin(float((squads[side] as Squad).tactics_read))
	var st := _style(side)
	if margin >= react * float(st["protect"]) + float(st["add"]):
		return "protect"
	if margin <= -(react * float(st["chase"]) + float(st["add"])):
		return "chase"
	if margin < 0 and current_quarter >= int(st["lost_q"]) and _lost_quarter(side, current_quarter - 1):
		# Behind after half time and still losing ground: the usual game is
		# not working, so it chases. Only what a coach sees - the scoreboard.
		return "lost_q"
	return ""


## Why `side`'s coach plays the plan ai_tactics gives him this quarter: his
## mood (ai_mood), "counter" (his answer to the plan you ran last quarter),
## or "usual". Pure, like ai_mood.
func ai_why(side: int) -> String:
	var mood := ai_mood(side)
	if mood != "":
		return mood
	return "counter" if _counter_plan(side, _usual(side)) != "" else "usual"


## The plan that beats what the other side ran last quarter, when `side`'s
## coach would play it instead of `plan`; "" when he stays. From the second
## quarter only.
func _counter_plan(side: int, plan: String) -> String:
	if current_quarter < COUNTER_Q or tactics_history.is_empty():
		return ""
	# What they ran last quarter is on show: beat it if that costs little.
	var theirs := plan_key(str(((tactics_history[-1]["plans"] as Array)[1 - side] as Dictionary).get("gameplan", "balanced")))
	var beat := str(COUNTER.get(theirs, ""))
	if beat == "" or beat == plan:
		return ""
	var sq: Squad = squads[side]
	if PlanFit.plan_score(sq.ground, beat, sq.plan_know) >= PlanFit.plan_score(sq.ground, plan, sq.plan_know) - COUNTER_GIVE:
		return beat
	return ""


## The rival coach's calls for `side` this quarter: its usual plan, or
## Controlled to protect a lead, Attacking when chasing, or a counter to
## last quarter's plan; Fire them up when far enough behind late; its loose
## man; a minder once their loose man has shown enough; and a tag on their
## most influential player once it may tag.
func ai_tactics(side: int) -> Dictionary:
	var opp := 1 - side
	var read := float((squads[side] as Squad).tactics_read)
	var margin := score(side) - score(opp)
	var st := _style(side)
	var plan := _usual(side)
	var mood := ai_mood(side)
	if mood == "protect":
		plan = "controlled"
	elif mood != "":
		plan = "attacking"
	else:
		var beat := _counter_plan(side, plan)
		if beat != "":
			plan = beat
	var fire := margin <= float(st["fire_at"]) and current_quarter >= int(st["fire_q"])
	var t := {"gameplan": plan, "pep": "fire_up" if fire else "steady"}
	t["interceptor_id"] = _ai_interceptor(side, (squads[side] as Squad).ground)

	# The AI never reads the opponent's hidden structural call. It only makes
	# the spare accountable after the match log/stats show that player has
	# actually influenced enough aerial contests.
	var observed_spare_wins := 0
	for p in (squads[opp] as Squad).ground:
		var ost: Dictionary = player_stats.get(str(p.get("id", "")), {})
		observed_spare_wins = maxi(observed_spare_wins, int(ost.get("roam_wins", 0)))
	if observed_spare_wins >= LOOSE_MINDER_WINS:
		t["spare_accountable"] = true
		var minders := Matchups.minder_candidates((squads[side] as Squad).ground)
		if not minders.is_empty():
			t["spare_minder_id"] = str(minders[0]["id"])

	var tagger = tagger_of(side)
	if current_quarter >= tag_quarter(read) and tagger != null and Roles.is_tagger(tagger):
		var best := ""
		var best_inf := -1.0
		for p in (squads[opp] as Squad).ground:
			if not taggable(p):
				continue
			var inf := CoachReport.influence(player_stats.get(str(p["id"]), {}))
			if inf > best_inf:
				best_inf = inf
				best = str(p["id"])
		if best != "":
			t["tag_id"] = best
	return t


## The men a rival coach (or your assistant) may send loose, from `ground`:
## a key defender on a key forward stays on him unless a free key defender
## would take the forward, so a key forward is never left to a smaller man
## for the loose man's sake. The coach's own pick of the loose man is his.
func _loose_pool(side: int, ground: Array) -> Array:
	return loose_pool(duels[side], str(interceptor[side]), (squads[side] as Squad).ground,
			(squads[1 - side] as Squad).ground, ground)


## _loose_pool from the match-ups themselves: `d` forward id -> defender id
## for the side picking, `loose` its loose man now, `own` and `opp` the two
## grounds, `ground` the men to pick from.
static func loose_pool(d: Dictionary, loose: String, own: Array, opp: Array, ground: Array) -> Array:
	var on := {}
	for fid in d:
		on[str(d[fid])] = str(fid)
	var free_key := false
	for p in Matchups.defenders(own):
		var pid := str(p["id"])
		if not on.has(pid) and pid != loose \
				and PlayerProfile.player_type(p) == "Key defender":
			free_key = true
	if free_key:
		return ground
	return ground.filter(func(p):
		var fid := str(on.get(str(p["id"]), ""))
		if fid == "" or PlayerProfile.player_type(p) != "Key defender":
			return true
		return not Matchups.is_key_forward(_find(opp, fid)))


## The loose man a rival coach starts a match with, as MatchSim.new picks
## him: his best interceptor among the men he can spare from the default
## match-ups. {} for none. The Assistant's report names him from this.
static func loose_pick(own: Array, opp: Array) -> Dictionary:
	return Matchups.best_interceptor(loose_pool(Matchups.defaults(opp, own), "", own, opp, own))


## The player with id `id` in `group`, or {}.
static func _find(group: Array, id: String) -> Dictionary:
	for p in group:
		if str(p["id"]) == id:
			return p
	return {}


## A rival coach's loose defender for the quarter, from `ground`: his best
## interceptor, unless he is chasing the game late and wants every man on a
## forward. "" for none.
func _ai_interceptor(side: int, ground: Array) -> String:
	var spare := Matchups.best_interceptor(_loose_pool(side, ground))
	if spare.is_empty() or _pulls_loose(side):
		return ""
	return str(spare["id"])


## Far enough behind, late enough, that the coach pulls his loose man to chase.
func _pulls_loose(side: int) -> bool:
	var react := react_margin(float((squads[side] as Squad).tactics_read))
	var margin := score(side) - score(1 - side)
	var st := _style(side)
	return margin <= -react * float(st["loose"]) and current_quarter >= int(st["loose_q"])


## A rival senior coach's match-day tendency (director, 2026-10-11; bounded
## 2026-11-03): the same rule as everyone's, with its margins moved by at most
## a quarter either way, never dice and never a reaction he refuses to make.
## protect / chase: the share of his react margin at which he shuts up shop /
## chases; add: points on both; lost_q: the quarter from which a lost quarter
## makes him chase; loose / loose_q: the share of react behind, and the
## quarter, at which he pulls his loose man to chase; fire_at / fire_q: when
## he fires them up.
##   balanced  the plain rule.
##   stubborn  backs his structure: waits a quarter longer either way.
##   reactive  throws the magnets around: reacts at 75% of the margin.
##   gambler   goes for broke: chases and pulls his loose man at 75% of the
##             margin, fires them up at 9 down.
##   cautious  sits on a lead: shuts up shop at 75% of the margin.
const COACH_STYLES := {
	"balanced": {"protect": 1.0, "chase": 1.0, "add": 0.0, "lost_q": 3, "loose": 1.0, "loose_q": 3, "fire_at": -12.0, "fire_q": 3},
	"stubborn": {"protect": 1.25, "chase": 1.25, "add": 0.0, "lost_q": 3, "loose": 1.25, "loose_q": 3, "fire_at": -12.0, "fire_q": 3},
	"reactive": {"protect": 0.75, "chase": 0.75, "add": 0.0, "lost_q": 3, "loose": 0.75, "loose_q": 3, "fire_at": -12.0, "fire_q": 3},
	"gambler": {"protect": 1.0, "chase": 0.75, "add": 0.0, "lost_q": 3, "loose": 0.75, "loose_q": 3, "fire_at": -9.0, "fire_q": 3},
	"cautious": {"protect": 0.75, "chase": 1.0, "add": 0.0, "lost_q": 3, "loose": 1.0, "loose_q": 3, "fire_at": -12.0, "fire_q": 3},
}


## `side`'s usual game (standing): the plan its coach settled on for the
## season, or the one its list suits. Only an AI club picks its plan this
## way; yours is always your own call.
func _usual(side: int) -> String:
	return str(standing[side])


## `side`'s coach's tendency: his style only for an AI club; your club is you.
func _style(side: int) -> Dictionary:
	var sq: Squad = squads[side]
	var key := sq.coach_style if sq.ai_plans else "balanced"
	return COACH_STYLES.get(key, COACH_STYLES["balanced"])


## Whether `side` was outscored in quarter `q` (1-4).
func _lost_quarter(side: int, q: int) -> bool:
	if q < 1 or q > q_goals.size():
		return false
	var pts := func(s: int) -> int: return int(q_goals[q - 1][s]) * 6 + int(q_behinds[q - 1][s])
	return pts.call(side) < pts.call(1 - side)


## A tag is a midfield job: only a midfielder (centre or wing) is picked for
## one by the AI and the match moments.
static func taggable(p: Dictionary) -> bool:
	return midfielder_on_ground(p) and can_be_tagged(p)


## What the coach may tag: anyone who can play midfield, by his first or
## second position, wherever he lines up today (director, 2026-10-14: a
## mid/forward like Rankine could not be tagged). A ruck or defender with no
## midfield position still cannot, and nor does a ruckman, even one who also
## lists midfield (director, 2026-10-18: "no one tags ruckmen"; "ruckmen can
## be stopped by other ruckmen").
static func can_be_tagged(p: Dictionary) -> bool:
	var pos := Ratings.positions(p)
	return pos.has("MID") and str(pos[0]) != "RUCK"


## Playing in the midfield today and a midfielder by position. The match-day
## copy carries the slot as its role, so a ruck picked in a midfield slot
## would otherwise count; he counts only if midfield is one of his own
## positions (the rare ruck who is also a midfielder). The director's PC
## playtest, 2026-10-07: the team's ruckman was sent to tag.
static func midfielder_on_ground(p: Dictionary) -> bool:
	if str(p.get("role", "")) != "MID":
		return false
	var own := str(p.get("own_role", "MID"))
	return own == "MID" or Ratings.second_positions(p).has("MID")


## Who `side` sends to its tag: the coach's own choice (tactics "tagger_id")
## while he is a midfielder on the ground, otherwise the assistant's man
## (tagger_for: the best hold for the least given up, on starting legs, so
## the job does not hop between players as they tire). A chosen man who
## goes to the bench or out of the midfield hands the job back.
func tagger_of(side: int):
	var ground: Array = (squads[side] as Squad).ground
	var want := str((tactics[side] as Dictionary).get("tagger_id", ""))
	if want != "":
		for p in ground:
			if str(p["id"]) == want and midfielder_on_ground(p):
				return p
	return tagger_for(ground, _tag_keep)


## Who goes to the player a side tags, before the bounce: the first of
## tag_order on starting legs. null with no midfielder on the ground.
## `keep` stands in for Roles.tag_keep (a match's kept one, _tag_keep).
static func tagger_for(ground: Array, keep := Callable()):
	var order := tag_order(ground, {}, keep)
	return null if order.is_empty() else order[0]


## What sending `p` to a tag gives up of his own game: his part in the
## side's midfield contest from his ratings (as _mid_value: disposal, and
## contested ball unless he plays on a wing).
static func tag_give_up(p: Dictionary, ground: Array) -> float:
	var n := _mid_counts(ground)
	return _give_up_of(p, n[0], n[1])


## [midfielders, centre midfielders (not on a wing)] on `ground`.
static func _mid_counts(ground: Array) -> Array:
	var n_mids := 0
	var n_centre := 0
	for q in ground:
		if str(q.get("role", "")) == "MID":
			n_mids += 1
			if not Roles.on_wing(q):
				n_centre += 1
	return [n_mids, n_centre]


## What `p` gives up of his own game by going to a tag, with `n_mids` midfielders
## and `n_centre` of them in the centre: his share of the side's disposal, and of
## its contested ball unless he plays on a wing.
static func _give_up_of(p: Dictionary, n_mids: int, n_centre: int) -> float:
	var a: Dictionary = p.get("attr", {})
	var v := 0.25 * Attributes.disposal_of(a, 0.0) / float(maxi(1, n_mids))
	if not Roles.on_wing(p):
		v += 0.48 * float(a.get("contested_ball", 0)) / float(maxi(1, n_centre))
	return v


## The side's midfielders on the ground in the order a coach would send them
## to a tag: the tightest hold first (Roles.tag_keep, on `legs` by id, else his
## starting legs), then the least given up of his own game. The assistant
## and the AI send the first; the break screen lists them in this order.
static func tag_order(ground: Array, legs: Dictionary = {}, keep := Callable()) -> Array:
	var rows := []
	var n := _mid_counts(ground)
	for p in ground:
		if not midfielder_on_ground(p):
			continue
		var e := float(legs.get(str(p["id"]), _start_energy(p)))
		var hold: float = keep.call(p, e) if keep.is_valid() else Roles.tag_keep(p, e)
		rows.append([hold, _give_up_of(p, int(n[0]), int(n[1])), str(p["id"]), p])
	rows.sort_custom(func(a, b):
		if not is_equal_approx(float(a[0]), float(b[0])):
			return float(a[0]) < float(b[0])
		if not is_equal_approx(float(a[1]), float(b[1])):
			return float(a[1]) < float(b[1])
		return str(a[2]) < str(b[2]))
	return rows.map(func(r): return r[3])


# ---------------------------------------------------------------------------
# No match engine (director, 2026-12-10). The dice are gone; until the player
# brain plays matches (row 233) these stop at once and play nothing.
# ---------------------------------------------------------------------------
## False until the player brain plays a match. Screens read it to say so.
const ENGINE_ON := false
## What the match screen says while there is no engine.
const NO_ENGINE_NOTE := "The match engine is being rebuilt. Matches can't be played yet."


func _no_engine() -> void:
	push_error("MatchSim: no match engine (the dice were removed, director 2026-12-10; row 233)")


func run() -> Dictionary:
	_no_engine()
	return {}


func run_quarter() -> Dictionary:
	_no_engine()
	return {}


func begin_quarter() -> void:
	_no_engine()


func continue_quarter() -> bool:
	_no_engine()
	return false


func end_quarter() -> Dictionary:
	_no_engine()
	return {}


func sit_down(_side: int, _id: String) -> Dictionary:
	_no_engine()
	return {}


func give_speech(_side: int) -> Dictionary:
	_no_engine()
	return {}


func run_extra_time() -> Dictionary:
	_no_engine()
	return {}


func resolve_moment(_choice: int) -> Dictionary:
	_no_engine()
	return {}
