class_name ClubLife
extends RefCounted
## The club around the team: the board's expectations, player morale and the
## weekly event card. Pure rules; GameState keeps the state and applies them.
##
## Board: each season the board sets a goal from where your list ranks
## (a top-four list must finish top four; a bottom list must win seven).
## Results move its confidence (0-100). Miss the goal and it drops sharply;
## finish a season under WARN_LINE and you get a final warning, do it again
## and you are sacked. How many poor seasons the board puts up with before
## the warning is the board-patience dial (season_end, data/difficulty_dials.json).
##
## Morale (0-100, 70 is settled): playing and winning lift it, being left out
## while fit drags it down - stars most. It nudges match form (+/-3%) and an
## unhappy player asks 25% more to re-sign.

## A new coach's board starts at 80 (director 2026-11-17: "start board
## approval at 80", after the long tests showed sacking too common).
const START_CONFIDENCE := 80
## The season line a Fair or Patient board uses (the board dial's
## poor_season_below, data/difficulty_dials.json): a season that ends under
## it counts as poor and moves the board towards the final warning or sack.
const WARN_LINE := 30
## Where the hub starts warning the coach, the same on every board type
## (director 2026-10-18, "Warn at 40"). The board's words keep each dial's own
## season line (board_state), so Patient and Fair still read "Under pressure"
## between 40 and 30; Ruthless differs in its season line and in how soon the
## sack follows.
const POOR_LINE := 40
## The settled morale a player starts from and drifts back to.
const MORALE_BASE := 70


## The season's goal from where the list ranks pre-season (`rank`, by
## Squad.strength, among `clubs` clubs) and where the club finished last
## season (`prev`, 0 when there is no last season). Calibrated against
## replayed seasons (ARD-M6-003): a pre-season list ranking is a rough guide -
## the best list averages about fifth - so the bands ask for what a list of
## that rank reaches in most seasons, about four times in five:
##   top four   only a top-two list that also finished top four last year
##              (a list ranking alone makes the top four well under half
##              the time, so it never sets that demand by itself);
##   finals     the top seven lists (three inside the finals places, which
##              are the season's finalists, Season.finalists(), at any
##              number of clubs);
##   out of the bottom six  the rest of the lists above the bottom places,
##              asked to stay out of them: 12th or better of 18 ("the bottom
##              six"), 13th of 20 and 14th of 21 ("the bottom seven"). The
##              words are the director's (T9.Q20, 2026-11-10): "Stay out of
##              the bottom six", never a third of the ladder. Key "top12" kept
##              so old saves still read;
##   seven wins the lists in those bottom places.
const TOP4_LIST_RANK := 2
## The last finish (top four) that, with a top-two list, sets the top-four goal (see the comment above TOP4_LIST_RANK).
const TOP4_LAST_FINISH := 4
## The lowest list ranking that sets the finals goal (see the comment above TOP4_LIST_RANK).
const FINALS_LIST_RANK := 7


## The last ladder place that meets the middle goal: 12 of 18, 13 of 20, 14 of 21.
static func top_two_thirds(clubs: int) -> int:
	return roundi(clubs * 2.0 / 3.0)


## The places below the middle goal, as the board says them: "the bottom six"
## at 18 clubs, "the bottom seven" at 20 and 21. The word always matches the
## ladder place the goal is judged on.
static func bottom_places(clubs: int) -> String:
	const WORDS := ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
	var n := clubs - top_two_thirds(clubs)
	return "the bottom %s" % (WORDS[n] if n >= 0 and n < WORDS.size() else str(n))


## `finalists`: how many make the finals this season (Season.finalists()).
static func board_goal(rank: int, prev := 0, clubs := 18, finalists := Season.FINALISTS) -> Dictionary:
	if rank <= TOP4_LIST_RANK and prev >= 1 and prev <= TOP4_LAST_FINISH:
		return {"key": "top4", "text": "Finish in the top four", "pos": 4}
	if rank <= FINALS_LIST_RANK:
		return {"key": "finals", "text": "Make the finals", "pos": finalists}
	var mid := top_two_thirds(clubs)
	if rank <= mid:
		return {"key": "top12", "text": STAY_OUT + bottom_places(clubs), "pos": mid}
	return {"key": "wins7", "text": "Win at least 7 games", "wins": 7}


## The goals in order, each a step harder than the one before. Above the top four they are
## finals results (director, 2026-12-13): "finish" is how far the club must get
## (FINISH_RANK), and "pos" stands for it where only the ladder is known.
const GOAL_LADDER := ["wins7", "top12", "finals", "top4", "prelim", "grand_final", "flag"]
## How far a season's finish (ClubMoney.finish_of) went.
const FINISH_RANK := {"prelim": 1, "grand_final": 2, "flag": 3}


## The goal `key` of GOAL_LADDER as the board writes it.
static func goal_of(key: String, clubs: int, finalists: int) -> Dictionary:
	var mid := top_two_thirds(clubs)
	var out: Dictionary = {
		"wins7": {"text": "Win at least 7 games", "wins": 7},
		"top12": {"text": STAY_OUT + bottom_places(clubs), "pos": mid},
		"finals": {"text": "Make the finals", "pos": finalists},
		"top4": {"text": "Finish in the top four", "pos": 4},
		"prelim": {"text": "Make a preliminary final", "pos": 4, "finish": "prelim"},
		"grand_final": {"text": "Make the Grand Final", "pos": 4, "finish": "grand_final"},
		"flag": {"text": "Win the flag", "pos": 4, "finish": "flag"},
	}[key]
	out["key"] = key
	return out


## The goal one better than a season's finish (the hardest goal it met): what a board that
## pays extra asks for at least ("Last season sets the step", director 2026-12-13).
static func one_better(position: int, wins: int, clubs: int, finalists: int, finish: String) -> String:
	var best := 0
	for i in GOAL_LADDER.size():
		if goal_met(goal_of(GOAL_LADDER[i], clubs, finalists), position, wins, clubs, finish):
			best = i
	return GOAL_LADDER[mini(best + 1, GOAL_LADDER.size() - 1)]


## `goal` for a season the board paid extra for: one step up, or `least` (one_better) where
## that is harder. The flag has none above it.
static func raised(goal: Dictionary, clubs: int, finalists: int, least := "") -> Dictionary:
	var at := GOAL_LADDER.find(str(goal.get("key", "")))
	if at < 0:
		return goal
	var to := clampi(maxi(at + 1, GOAL_LADDER.find(least)), 0, GOAL_LADDER.size() - 1)
	var out := goal_of(GOAL_LADDER[to], clubs, finalists)
	out["raised"] = true
	return out


## Why the board set `goal`, with where the list ranked
## on paper going into the season (the rank is the pre-season snapshot, so it
## is said in the past tense: it stays true all season) (`rank` of `clubs`; either 0 leaves the rank out, for a board with
## no rank on record).
static func goal_reason(goal: Dictionary, rank: int, clubs: int) -> String:
	if rank <= 0 or clubs <= 0:
		return _no_rank_reason(goal, rank)
	var paper := "Going into the season our list ranked %s of %d on paper" % [PreSeason.ordinal(rank), clubs]
	if bool(goal.get("raised", false)):
		return paper + ": the board gave the club extra money and asks more for it."
	match str(goal.get("key", "")):
		"top4":
			return paper + ", and we finished top four last year: the board expects it again."
		"finals":
			if rank <= TOP4_LIST_RANK:
				return paper + ": the board rates it among the best few in the competition."
			return paper + ": the board sees a list good enough to play finals."
		"top12":
			return paper + ", in the middle of the pack: the board wants it out of %s." % bottom_places(clubs)
	return paper + ": the board knows it is still building."


## The reason as it read before the rank was said aloud (no rank on record).
static func _no_rank_reason(goal: Dictionary, rank: int) -> String:
	if bool(goal.get("raised", false)):
		return "The board gave the club extra money and asks more for it."
	match str(goal.get("key", "")):
		"top4":
			return "One of the best lists in the competition, and top four last year: the board expects it again."
		"finals":
			if rank > 0 and rank <= TOP4_LIST_RANK:
				return "The board rates this list among the best few in the competition."
			return "The board sees a list good enough to play finals."
		"top12":
			return "The board sees a list in the middle of the pack."
	return "The board knows this list is still building."


## Whether the season met its goal: enough wins for a wins goal, otherwise a ladder position at or above the one asked for.
## `finish`: how the finals ended for it (ClubMoney.finish_of), "?" before they are over.
static func goal_met(goal: Dictionary, position: int, wins: int, clubs := 18, finish := "?") -> bool:
	if goal.has("finish") and finish != "?":
		return int(FINISH_RANK.get(finish, 0)) >= int(FINISH_RANK[str(goal["finish"])])
	if goal.has("wins"):
		return wins >= int(goal["wins"])
	return position <= int(goal.get("pos", clubs))


## Where a club with no recorded expectation is taken to sit: mid-table.
static func default_rank(clubs: int) -> int:
	return clubs / 2


## How one result moves the board, by what the season's goal asks: a side
## expected to finish top four gains little for a win and loses more for a
## loss; a side asked to win seven games, the other way round. [win, loss].
const GOAL_STEPS := {"top4": [2, -3], "finals": [2, -2], "top12": [2, -2], "wins7": [3, -1],
		"prelim": [2, -3], "grand_final": [2, -3], "flag": [2, -3]}
## Losses in a row before the board starts to count them extra.
const RESTLESS_AFTER := 3


## The [win, loss] board steps for the season's goal; [2, -2] for an unknown goal.
static func goal_steps(goal: Dictionary) -> Array:
	return GOAL_STEPS.get(str(goal.get("key", "")), [2, -2])


## Confidence after one of your matches (margin from your side), weighed
## against what the goal needs. A thrashing either way counts one extra, and
## a long losing run starts to tell. {"confidence", "delta"}.
static func after_match(confidence: int, margin: int, steps := [2, -2], losses_in_row := 0) -> Dictionary:
	var d := 0
	if margin > 0:
		d = int(steps[0]) + (1 if margin >= 40 else 0)
	elif margin < 0:
		d = int(steps[1]) - (1 if margin <= -40 else 0)
		if losses_in_row >= RESTLESS_AFTER:
			d -= 1
	var c := clampi(confidence + d, 0, 100)
	return {"confidence": c, "delta": c - confidence}


## The board's mood in words; the number stays behind the scenes. `line` is
## the confidence under which the board is "In trouble": the board dial's own
## season line (poor_season_below); the default is the Fair line.
static func board_state(confidence: int, line := WARN_LINE) -> String:
	if confidence >= 80:
		return "Very secure"
	if confidence >= 62:
		return "Secure"
	if confidence >= 45:
		return "Stable"
	if confidence >= line:
		return "Under pressure"
	return "In trouble"


## The goal as the board would put it in a sentence.
const GOAL_PHRASE := {"top4": "a top-four finish", "finals": "a finals spot",
		"top12": "a top-12 finish", "wins7": "seven wins",
		"prelim": "a preliminary final", "grand_final": "a Grand Final", "flag": "the flag"}


## The middle goal's opening words; what follows them names the bottom places.
const STAY_OUT := "Stay out of "


## GOAL_PHRASE for `goal`. The middle band is said in the goal's own words
## ("a finish out of the bottom six"; the goal words are the director's, 2026-11-10), so the weekly board
## line and the goal line name it one way. A goal set before those words (a
## career mid-season) names its ladder place, as its goal line still does.
static func goal_phrase(goal: Dictionary) -> String:
	if str(goal.get("key", "")) == "top12":
		var text := str(goal.get("text", ""))
		if text.begins_with(STAY_OUT):
			return "a finish out of " + text.trim_prefix(STAY_OUT)
		if goal.has("pos"):
			return "a top-%d finish" % int(goal["pos"])
	return str(GOAL_PHRASE.get(str(goal.get("key", "")), "the season's goal"))


## Why the board moved after a match, in a sentence.
static func match_reason(goal: Dictionary, opp_name: String, margin: int, losses_in_row: int) -> String:
	var aim := goal_phrase(goal)
	# The middle goal is to stay out of the bottom places, so its lines name
	# those places (director's words, 2026-11-11), not a finish "in reach".
	var text := str(goal.get("text", ""))
	if str(goal.get("key", "")) == "top12" and text.begins_with(STAY_OUT):
		var bottom := text.trim_prefix(STAY_OUT)
		if margin < 0 and losses_in_row >= RESTLESS_AFTER:
			return "%s losses in a row: the board is getting restless about %s." % [
					MatchNotes.count_word(losses_in_row).capitalize(), bottom]
		if margin > 0:
			return "The win over %s keeps the club clear of %s." % [opp_name, bottom]
		if margin < 0:
			return "The loss to %s drags the club towards %s." % [opp_name, bottom]
	if margin < 0 and losses_in_row >= RESTLESS_AFTER:
		return "%s losses in a row: the board is getting restless about %s." % [
				MatchNotes.count_word(losses_in_row).capitalize(), aim]
	if margin > 0:
		return "The win over %s keeps %s in reach." % [opp_name, aim]
	if margin < 0:
		return "The loss to %s puts %s under threat." % [opp_name, aim]
	return "A draw with %s leaves the board where it was." % opp_name


## The hub's warning once confidence is under POOR_LINE (any board type), "" above it.
## It says what happens next, with the real lines: `season_line` is this
## board's poor_season_below, `before_warning` its poor_seasons_before_warning,
## `poor_seasons` the poor seasons so far. On a final warning the next poor
## season is the sack.
static func board_warning(confidence: int, warned: bool, season_line: int, before_warning := 1, poor_seasons := 0) -> String:
	if confidence >= POOR_LINE:
		return ""
	var head := "Board confidence is poor (%d%%). " % confidence
	if warned:
		return head + "End the season under %d%% and you are sacked." % season_line
	if poor_seasons + 1 >= before_warning:
		return head + "End the season under %d%% and you get a final warning." % season_line
	return head + "End the season under %d%% and the board marks it against you." % season_line


## Confidence after the season: goal met or missed, a flag on top.
static func after_season(confidence: int, met: bool, premier: bool) -> int:
	var c := confidence + (20 if met else -25)
	if premier:
		c += 30
	return clampi(c, 0, 100)


## What the board does at the end of a season, by how patient it is
## (DifficultyDials.step("board_patience", ...)). `conf` is the confidence
## after the season (after_season). A season is poor when it ends under the
## step's poor_season_below. The board warns you on the poor season that
## reaches poor_seasons_before_warning, and the next poor season after the
## warning is the sacking; a season that meets the goal clears both.
## Returns {"confidence", "warned", "sacked", "poor_seasons", "verdict"}.
static func season_end(conf: int, met: bool, warned: bool, poor_seasons: int, patience: Dictionary) -> Dictionary:
	var verdict := "The board is delighted." if met else "The board is disappointed."
	var sacked := false
	var poor_n := poor_seasons
	var c := conf
	if conf < int(patience.get("poor_season_below", WARN_LINE)):
		poor_n += 1
		if warned:
			sacked = true
			verdict = "The board has sacked you."
		elif poor_n >= int(patience.get("poor_seasons_before_warning", 1)):
			warned = true
			c = maxi(conf, WARN_LINE + 5)
			# The sack rides on confidence, not the goal (row T1.R26 C2).
			verdict = "Final warning: end next season with the board's confidence under %d%% and you are gone." % int(patience.get("poor_season_below", WARN_LINE))
		else:
			verdict = "The board is losing patience."
	elif met:
		warned = false
		poor_n = 0
	return {"confidence": c, "warned": warned, "sacked": sacked, "poor_seasons": poor_n, "verdict": verdict}


## His morale as it plays, after any season-long sting (ListStings: re-signed
## under his ask). The stored value moves; the sting sits on top of it.
static func morale(p: Dictionary) -> int:
	return maxi(5, int(p.get("morale", MORALE_BASE)) - ListStings.sting(p))


## Moves a player's stored morale by d, kept between 5 and 100.
static func add_morale(p: Dictionary, d: int) -> void:
	p["morale"] = clampi(int(p.get("morale", MORALE_BASE)) + d, 5, 100)


## A player's own softening of the left-out sting plus the club's culture, kept inside the culture's sting limits; his own softening alone when culture is 0.
static func _sting_share(own: float, culture_s: float) -> float:
	if culture_s == 0.0:
		return own
	var lim: Array = Culture.effects().get("sting_limit", [-0.4, 0.6])
	return clampf(own + culture_s, float(lim[0]), float(lim[1]))


## A player who played: this much morale after a win, MATCH_MORALE_LOSS after
## a loss or a draw (MediaConference.LOSS_LIFT_CAP reads the gap).
const MATCH_MORALE_WIN := 4
## A player's morale lift for playing in a loss or a draw.
const MATCH_MORALE_LOSS := 1


## After your match: who played gets a lift (more for a win), a fit player
## left out loses some - a star left out loses more.
## `soften` (id -> 0..0.4, from your man-managers) spares part of what being
## left out costs; it never adds to it.
## `culture_s` is the club's culture on the same scale (Togetherness: +0.1 softens
## the sting 10%, -0.1 sharpens it), added to each player's own softening.
## `unavailable`: ids who could not play this game (injured or suspended
## before the week ticked down): not picked is not left out.
## `arch_p`: the senior coach's Philosophical archetype (row 119): it sizes
## the left-out sting (Archetypes.STING) and the Gambler's swing.
static func morale_after_match(list: Array, played: Dictionary, won: bool, soften: Dictionary = {}, culture_s := 0.0,
		unavailable: Dictionary = {}, arch_p := "") -> void:
	var swing := 0
	if arch_p == "GAMB":
		swing = Archetypes.SWING_WIN if won else Archetypes.SWING_LOSS
	var sting := float(Archetypes.STING.get(arch_p, 1.0))
	for p in list:
		var id := str(p["id"])
		if played.has(id):
			add_morale(p, (MATCH_MORALE_WIN if won else MATCH_MORALE_LOSS) + swing)
		elif int(p.get("injury_weeks", 0)) <= 0 and not unavailable.has(id):
			var loss := 6 if int(Rating.ovr(p, 0)) >= EXTENSION_MIN_OVR else 3
			add_morale(p, -int(round(sting * CoachEffects.softened(loss, _sting_share(float(soften.get(id, 0.0)), culture_s)))))
		else:
			# Injured players drift back toward settled.
			add_morale(p, signi(MORALE_BASE - morale(p)))


## Morale drifts towards where his opinion of his coach puts it (relationship
## overhaul Phase 1, DIRECTOR_BIBLE 5.167): settled (MORALE_BASE) at an opinion
## of 50, this much higher or lower per point of opinion away from it, never
## more than DRIFT_SPAN either way, one DRIFT_STEP a round. The match still
## reads only morale (form, +/-3%), so opinion reaches the field through this
## one hook. Every club, once a round (GameState._opinion_after_round).
const DRIFT_PER_POINT := 0.3
## The most morale drifts above or below settled for his opinion of his coach.
const DRIFT_SPAN := 15
## The most morale drifts in one round.
const DRIFT_STEP := 1


## Where his morale settles for an opinion of his coach of `opinion` (0..100).
static func morale_target(opinion: int) -> int:
	return MORALE_BASE + clampi(roundi(float(opinion - 50) * DRIFT_PER_POINT), -DRIFT_SPAN, DRIFT_SPAN)


## One round's drift towards that: at most DRIFT_STEP, never past it. An
## injured player is left to the injured rule (morale_after_match). `shift`
## moves where it settles: a group he stands with pushing (Factions.morale_shift).
static func drift_morale(p: Dictionary, opinion: int, shift := 0) -> void:
	if int(p.get("injury_weeks", 0)) > 0:
		return
	var gap := morale_target(opinion) + shift - int(p.get("morale", MORALE_BASE))
	if gap != 0:
		add_morale(p, signi(gap) * mini(DRIFT_STEP, absi(gap)))


## Morale in a word: Flying (85 and up), Settled (65 and up), Flat (40 and up) or Unhappy.
static func mood(m: int) -> String:
	if m >= 85:
		return "Flying"
	if m >= 65:
		return "Settled"
	if m >= 40:
		return "Flat"
	return "Unhappy"


## What his mood is doing to his footy, in a coach's words ("" when it is
## doing nothing worth saying). Mirrors `form`: settled is neutral.
static func mood_effect(m: int) -> String:
	if m >= 85:
		return "It's lifting his footy."
	if m >= 65:
		return ""
	if m >= 40:
		return "It's taking a little off his footy."
	return "It's costing him on the field."


## Match-form nudge from morale: +3% at 100, -3% at 40 and below.
static func form(p: Dictionary) -> float:
	return clampf(float(morale(p) - MORALE_BASE) / 1000.0, -0.03, 0.03)


# ---------------------------------------------------------------------------
# Team form: the club's last five results
# ---------------------------------------------------------------------------
## How much each of the last five results counts, most recent first. They add
## to 1.0, so five straight wins is +1 (the cap) and a sixth adds nothing.
## One loss after five wins drops +1 to +0.40; a second to -0.10.
const FORM_WEIGHTS := [0.30, 0.25, 0.20, 0.15, 0.10]


## Team form, -1..1, from results oldest first ("W", "L" or "D"). Only the
## last five count; a draw counts 0. Every club starts a season at 0.
## Summed in whole hundredths so the label thresholds (0.25, 0.6) are hit
## exactly: in floats, 0.30 - 0.25 + 0.20 comes to 0.2499999...
static func team_form(results: Array) -> float:
	var f := 0
	var n := results.size()
	for i in range(mini(n, FORM_WEIGHTS.size())):
		var r := str(results[n - 1 - i])
		var w := roundi(float(FORM_WEIGHTS[i]) * 100.0)
		if r == "W":
			f += w
		elif r == "L":
			f -= w
	return clampf(float(f) / 100.0, -1.0, 1.0)


## "Hot", "Good", "Steady", "Poor" or "Cold".
static func team_form_label(f: float) -> String:
	if f >= 0.6:
		return "Hot"
	if f >= 0.25:
		return "Good"
	if f > -0.25:
		return "Steady"
	if f > -0.6:
		return "Poor"
	return "Cold"


## The week's card itself is data now (data/stories, StoryDeck, StoryEngine);
## the rules below stay here because the cards and the rest of the game share
## them. The story tests check the deck's sizes against these constants.


## Rounds before the same unhappy player can come to you again.
const UNHAPPY_GAP := 5
## Injury risk for a sore player who plays, and his legs.
const SORE_RISK := 6.0
## The legs a sore player takes into a match (see the comment above SORE_RISK).
const SORE_LEGS := 90.0
## A heavy week's and a recovery week's effect on this week's injury risk.
const HEAVY_RISK := 1.25
## A recovery week's effect on this week's injury risk (see the comment above HEAVY_RISK).
const FRESH_RISK := 0.75
## A slow start (a story card's "small chance"): the legs a player takes to the
## first bounce, a little under a heavy week's, so the first quarter is the
## cost and the rest of the match is his own (energy comes back at each break).
const SLOW_LEGS := 82.0
## XP: a heavy week, a closed session, a development week (between a
## reserves game and a senior game, so playing stays the best teacher).
const HEAVY_XP := 12
## XP for a closed training session (see the comment above HEAVY_XP).
const CLOSED_XP := 8
## XP for a development week (see the comment above HEAVY_XP).
const DEV_WEEK_XP := 26


## Rating from which a player is a star who may ask to extend early (the
## line MatchSim calls a star).
const EXTENSION_MIN_OVR := 85
## The Irish and New Zealand contract cards ask less of him (director 2026-11-09).
const INTL_EXTENSION_MIN_OVR := 82


## Is this player the kind who asks to extend early: a star, out of contract
## at season's end, settled enough to want to stay - and nobody has asked yet
## this season, so most contract calls wait for the off-season.
static func extension_wanted(p: Dictionary, memory: Dictionary, min_ovr: int = EXTENSION_MIN_OVR) -> bool:
	if int(p.get("contract_years", 2)) > 1 or int(Rating.ovr(p, 0)) < min_ovr or morale(p) < 40:
		return false
	for key in memory:
		if str(key).begins_with("extension|"):
			return false
	return true


## Signing now, a season early, costs a certainty premium on today's price:
## at least a cap point, about 15%. Waiting pays whatever his rating is worth
## at season's end - less if he drops, more if he improves. `off`: what our list
## manager takes off his price (GameState.resign_off).
static func early_price(p: Dictionary, off := 0.0) -> int:
	var ask := Contracts.asking_salary(p, off)
	return ask + maxi(1, roundi(float(ask) * 0.15))


## What waiting can cost on the "wants to talk contract" card, worked out
## from the rules (bible §4: the gate says the size): at the off-season he asks
## the price of his rating then, and `lift` is what his development adds by
## then if he plays every game left (Growth.points_per_game). The templates
## hold no figure; tests/test_club.gd checks the line against the price curve.
const WAIT_LIFT := "At the off-season he asks what his rating is worth then. Playing every game from here, his development lifts him about %d %s this season, up to %s a season more than today; less if he misses games or his form drops."
## The waiting-cost line when his development cannot lift his price this season (see the comment above WAIT_LIFT).
const WAIT_FLAT := "At the off-season he asks what his rating is worth then. The season is too far gone for his development to lift his price; less if his form drops."


## What waiting costs on the contract card: the line with his development lift and the extra a season it adds to his ask, or the flat line when there is no lift or no extra.
static func wait_words(p: Dictionary, lift: int) -> String:
	lift = maxi(0, lift)
	var more := Contracts.asking_after(p, lift) - Contracts.asking_salary(p)
	if lift <= 0 or more <= 0:
		return WAIT_FLAT
	return WAIT_LIFT % [lift, "point" if lift == 1 else "points", Contracts.money(more)]


## Seasons an early extension runs, counting this one: younger players sign
## on for longer.
static func early_years(p: Dictionary) -> int:
	return 3 if float(p.get("age", 25.0)) <= 28.0 else 2


## "about a 1 in 4": a risk in words.
static func odds(chance: float) -> String:
	return "about a 1 in %d" % maxi(2, roundi(1.0 / maxf(0.01, chance)))


# --- The sit-down that grows out of what happened (RPG-003 slice 1, director
# 2026-10-09). Three facts open it, in this order:
#   dropped  a veteran (VETERAN_GAMES+) in your last side, fit, left out now
#   back     back from an injury he has not played since, fit, left out now
#   waiting  a fit youngster (YOUNG_AGE or under) without a senior game for
#            WAITING_WEEKS+ of your rounds (a quiet achiever: WAITING_WEEKS_QUIET+)
# `info` per player id (GameState.talk_info): {"games", "in_last_side",
# "selected", "age", "weeks_without" (-1 unknown), "injury" (the injury he
# is back from, "" for none), "kpi" (his season on his job's numbers, "")}.

## Games from which a player counts as a veteran for the dropped sit-down (see the sit-down comment above).
const VETERAN_GAMES := 100
## The oldest a youngster can be for the waiting sit-down.
const YOUNG_AGE := 21.0
## Rounds without a senior game before a youngster has waited long enough to ask.
const WAITING_WEEKS := 5
## The rounds a quiet achiever waits before he asks (he is slower to put his hand up).
const WAITING_WEEKS_QUIET := 7
## Morale for being told why, on the numbers (between the old card's two:
## heard, but nothing promised).
const EXPLAIN_LIFT := 5


## Which fact, if any, he has to talk about: "dropped", "back", "waiting" or "".
## `p` must be fit (the caller passes fit players only).
static func talk_case(p: Dictionary, i: Dictionary) -> String:
	if i.is_empty() or bool(i.get("selected", false)):
		return ""
	if int(i.get("games", 0)) >= VETERAN_GAMES and bool(i.get("in_last_side", false)):
		return "dropped"
	if str(i.get("injury", "")) != "":
		return "back"
	var wait := WAITING_WEEKS_QUIET if Temperament.has(p, "quiet_achiever") else WAITING_WEEKS
	if float(i.get("age", 99.0)) <= YOUNG_AGE and int(i.get("weeks_without", -1)) >= wait:
		return "waiting"
	return ""


## What the card opens on, in a coach's words.
static func talk_text(case: String, i: Dictionary) -> String:
	match case:
		"dropped":
			return "%d games, fit, and dropped from the side this week. He wants to know why." % int(i.get("games", 0))
		"back":
			return "Over the %s and fit again, and still not picked. He wants to know where he stands." % str(i.get("injury", "injury"))
		"waiting":
			var w := int(i.get("weeks_without", 0))
			return "%s weeks without a senior game, and he's fit. He wants to know what he has to do." % MatchNotes.count_word(w).capitalize()
	return ""
