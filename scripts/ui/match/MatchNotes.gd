class_name MatchNotes
extends RefCounted
## What the match screen says, in football words. Presentation only: every
## line is read from MatchSim's event log or its quarter snapshots, never
## decided here, and nothing here reads or writes the simulation.
##
## The feed keeps what a supporter would talk about - goals, behinds, the
## breaks, the coach's calls - and leaves routine possession to the oval.
## Quarter-break facts surface what happened, never what to do about it.

## Event kinds the feed shows. Everything else (marks, kicks, tackles,
## entries, rebounds, clangers, interchanges) plays on the oval only; the
## substitute coming on (a "sub" event flagged "substitute") is called too.
const FEED_KINDS := ["goal", "behind", "quarter", "final", "moment", "switch"]

## A quarter edge worth saying out loud.
const CLEARANCE_EDGE := 4
## The inside 50 gap in a quarter worth a line.
const INSIDE50_EDGE := 5
## A quarter's disposals that make a player worth a line (or STANDOUT_GOALS).
const STANDOUT_DISPOSALS := 9
## A quarter's goals that make a player worth a line (or STANDOUT_DISPOSALS).
const STANDOUT_GOALS := 2
## The most facts a quarter break shows.
const MAX_FACTS := 3
## Pressure-rating gap worth a full-time line (about one match in five).
const PRESSURE_GAP := 8

## Legs in words (MatchSim energy, 0-100).
const FRESH := 75.0
## At or above this energy legs are "tiring" (below FRESH).
const TIRING := 55.0
## Below this energy a player on the ground is named as cooked.
const EMPTY := 50.0

## Each break's name at the head of its line, by quarter.
const BREAK_NAMES := {1: "Quarter time", 2: "Half time", 3: "Three-quarter time", 4: "Full time"}
## The numbers one to ten in words.
const COUNT_WORDS := ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]


## "Melbourne lead by 7", "Scores level". `name` turns a club code into the
## name to show (short on a narrow screen).
static func lead_text(home: String, away: String, score: Array, name: Callable) -> String:
	var h := int(score[0]) if score.size() > 0 else 0
	var a := int(score[1]) if score.size() > 1 else 0
	if h == a:
		return "Scores level"
	return "%s by %d" % [str(name.call(home if h > a else away)), absi(h - a)]


## A full score sentence for a break: "Melbourne 4.2 (26) lead Collingwood
## 3.1 (19) by 7." Never "defeated": that is for a final result only.
## `short` uses the short club names (Bulldogs, Saints), so the line holds on
## one line of a phone's banner.
static func break_score(home: String, away: String, goals: Array, behinds: Array, short := false) -> String:
	var hs := int(goals[0]) * 6 + int(behinds[0])
	var aws := int(goals[1]) * 6 + int(behinds[1])
	var h_name := GameDB.club_short(home) if short else GameDB.club_name(home)
	var a_name := GameDB.club_short(away) if short else GameDB.club_name(away)
	var h_line := "%s %s" % [h_name, UiKit.scoreline(int(goals[0]), int(behinds[0]))]
	var a_line := "%s %s" % [a_name, UiKit.scoreline(int(goals[1]), int(behinds[1]))]
	if hs == aws:
		return "%s and %s: scores level." % [h_line, a_line]
	if hs > aws:
		return "%s lead %s by %d." % [h_line, a_line, hs - aws]
	return "%s lead %s by %d." % [a_line, h_line, aws - hs]


## Why a clanger went astray, short enough to sit over the player on the oval
## (MatchSim.clanger_why's causes). "" for no cause: the oval says nothing.
const CLANGER_CAPTIONS := {"wet": "Slippery ball", "wind": "Blown off line"}


## The caption for a clanger's cause; "" for none.
static func clanger_caption(why: String) -> String:
	return str(CLANGER_CAPTIONS.get(why, ""))


## A goal's headline: the scorer and his club in words ("Goal  Petracca
## (Demons)"), so the club never rests on colour alone; a goal with no
## scorer named is the club's.
static func goal_head(who: String, club: String) -> String:
	var short := GameDB.club_short(club)
	return "Goal  " + ("%s (%s)" % [who, short] if who != "" else short)


## The feed line for an event, or {} to leave it to the oval.
## {"text", "tier"}: tier "goal" (its own row), "break" (bold), "play".
static func feed_line(ev: Dictionary, home: String, away: String) -> Dictionary:
	var kind := str(ev.get("kind", ""))
	# A synergy switched by the substitute (for the rest of the match) is called;
	# one an interchange switches comes and goes with the rotations, so it is
	# left to the break sheet's synergies line.
	if kind == "sub" and bool(ev.get("substitute", false)) and (ev.has("synergy_on") or ev.has("synergy_off")):
		return {"text": synergy_switch_words(ev, home, away), "tier": "play"}
	if kind == "sub" and bool(ev.get("substitute", false)):
		# On for a hurt man: the injury line names him (story_feed_line).
		if bool(ev.get("for_injury", false)):
			return {}
		return {"text": substitute_words(ev, home, away), "tier": "play"}
	if not FEED_KINDS.has(kind):
		return {}
	var side := int(ev.get("side", -1))
	var club := home if side == 0 else away
	var who := str(ev.get("name", ""))
	var score: Array = ev.get("score", [0, 0])
	match kind:
		"goal":
			return {"text": goal_head(who, club), "tier": "goal"}
		"behind":
			var by := who if who != "" else "rushed"
			return {"text": "Behind: %s (%s)" % [by, GameDB.club_short(club)], "tier": "play"}
		"moment":
			return {"text": _call_words(str(ev.get("text", ""))), "tier": "play"}
		"switch":
			# The midfield pillar moved in from another line (MatchSim._pillar_switch).
			return {"text": "Positional switch (%s): %s" % [GameDB.club_short(club),
					str(ev.get("text", "")).trim_prefix("Positional switch: ")], "tier": "play"}
		"final":
			var extra := str(ev.get("text", "")).contains("extra time")
			var res := _result_words(home, away, score)
			return {"text": ("Full time after extra time: " if extra else "Full time: ") + res, "tier": "break"}
		"quarter":
			# The last quarter's siren: the "final" line says full time with the
			# result, so it is not called twice (bug bash 4).
			# The sim writes "End of Q4 · ..." (copy voice pass 3, #1613).
			if str(ev.get("text", "")).begins_with("End of Q") and int(ev.get("q", 1)) == 4:
				return {}
			return {"text": _break_words(ev, home, away), "tier": "break"}
	return {}


## The substitute coming on (Legacy: the 2011-15 substitute, the 2021-25
## medical sub). An interchange stays on the oval; the substitute is for the
## rest of the match, so the feed calls it: "Medical sub: Smith on for Jones
## (Demons)". One on for a hurt man is named in the injury line instead.
static func substitute_words(ev: Dictionary, home: String, away: String) -> String:
	var club := home if int(ev.get("side", -1)) == 0 else away
	return "%s: %s on for %s (%s)" % ["Medical sub" if bool(ev.get("medical", false)) else "Substitute",
			str(ev.get("name", "")), str(ev.get("off_name", "")), GameDB.club_short(club)]


## A change of the 18 that switched a synergy on or off (synergies follow the
## players on the ground): "Engine room off (Dogs): Smith on for Bontempelli".
static func synergy_switch_words(ev: Dictionary, home: String, away: String) -> String:
	var club := home if int(ev.get("side", -1)) == 0 else away
	var bits: PackedStringArray = []
	for l in ev.get("synergy_on", []):
		bits.append("%s on" % str(l))
	for l in ev.get("synergy_off", []):
		bits.append("%s off" % str(l))
	return "%s (%s): %s on for %s" % [", ".join(bits), GameDB.club_short(club),
			str(ev.get("name", "")), str(ev.get("off_name", ""))]


## The tone of a feed line to the coach: a goal for his club is "good", one against
## is "bad", everything else (behinds, breaks, calls) "neutral" (row 9).
static func feed_tone(ev: Dictionary, my_side: int) -> String:
	if str(ev.get("kind", "")) != "goal" or my_side < 0:
		return "neutral"
	return "good" if int(ev.get("side", -1)) == my_side else "bad"


## The result in words: "a draw", or "<club> win by <n>".
static func _result_words(home: String, away: String, score: Array) -> String:
	var h := int(score[0])
	var a := int(score[1])
	if h == a:
		return "a draw"
	return "%s win by %d" % [GameDB.club_name(home if h > a else away), absi(h - a)]


## A break in the feed: "Quarter time: Melbourne lead by 7". The log's own
## text names the break; the words come from the structured score.
static func _break_words(ev: Dictionary, home: String, away: String) -> String:
	var raw := str(ev.get("text", ""))
	var score: Array = ev.get("score", [0, 0])
	var lead := lead_text(home, away, score, func(c): return GameDB.club_name(str(c)))
	if raw.begins_with("End of Q"):
		var q := int(ev.get("q", 1))
		return "%s: %s" % [str(BREAK_NAMES.get(q, "Break")), lead.to_lower() if lead == "Scores level" else lead]
	if raw.begins_with("Scores level"):
		return "Scores level at full time: extra time"
	if raw.begins_with("Extra time, half time"):
		return "Extra-time break: %s" % (lead.to_lower() if lead == "Scores level" else lead)
	if raw.begins_with("Still level"):
		return "Still level: next score wins"
	return raw


## "Coach's call: Throw numbers at it - Throw numbers at it for the next few
## minutes." says the call twice; keep the outcome when it already names it.
static func _call_words(text: String) -> String:
	var prefix := "Coach's call: "
	if not text.begins_with(prefix) or not text.contains(" - "):
		return text
	var body := text.substr(prefix.length())
	var cut := body.find(" - ")
	var choice := body.substr(0, cut)
	var outcome := body.substr(cut + 3)
	return prefix + (outcome if outcome.begins_with(choice) else body)


## A call from the quarter, for the break: "They have kicked 3 in a row:
## Throw numbers at it for the next few minutes."
static func moment_line(m: Dictionary) -> String:
	var choice := str(m.get("choice_label", ""))
	var outcome := str(m.get("outcome", ""))
	var said := outcome if outcome.begins_with(choice) else "%s. %s" % [choice, outcome]
	return "%s: %s" % [str(m.get("title", "")), said]


## The calls made in the moment that still matter at the break: resting a
## tired player (or keeping him out there) and tagging a hot one. A set shot,
## a centre bounce or a run of goals has played out in the feed already.
const LASTING_MOMENTS := ["tired", "hot"]


## The lines at the break for quarter q's lasting calls: for a tired star what came of it when there is something
## to say, otherwise the call's own line.
static func lasting_moment_lines(res: Dictionary, q: int) -> Array:
	var out := []
	for m in res.get("moments", []):
		if int(m.get("q", 0)) == q and LASTING_MOMENTS.has(str(m.get("kind", ""))):
			var t := tired_follow_through(res, m) if str(m.get("kind", "")) == "tired" else ""
			out.append(t if t != "" else moment_line(m))
	return out


## What followed a tired-star call, to the break: who played and what he
## did. Facts only - never whether it was the right call.
static func tired_follow_through(res: Dictionary, m: Dictionary) -> String:
	var q := int(m.get("q", 0))
	var snaps: Array = res.get("quarter_teams", [])
	var at: Dictionary = m.get("disp_at", {})
	if q < 1 or snaps.size() < q or at.is_empty():
		return ""
	var players: Dictionary = (snaps[q - 1] as Dictionary).get("players", {})
	var since := func(id: String) -> int:
		return int(float((players.get(id, {}) as Dictionary).get("disposals", 0.0)) - float(at.get(id, 0.0)))
	var star := str(m.get("player_id", ""))
	var on := str(m.get("on_id", ""))
	if on != "":
		var n: int = since.call(on)
		return "%s rested: %s came on and had %d disposal%s to the break." % [
			_pname(star), _pname(on), n, "" if n == 1 else "s"]
	if str(m.get("outcome", "")).begins_with("He stays"):
		var k: int = since.call(star)
		return "%s stayed out there: %d disposal%s to the break, on empty legs." % [
			_pname(star), k, "" if k == 1 else "s"]
	return ""


## n in words from one to ten, otherwise its figure.
static func count_word(n: int) -> String:
	return COUNT_WORDS[n] if n > 0 and n < COUNT_WORDS.size() else str(n)


## "Carlton have kicked three in a row." for a run of `n` goals.
static func run_line(club: String, n: int) -> String:
	return "%s have kicked %s in a row." % [GameDB.club_name(club), count_word(n)]


## The High Press taking hold (V2, press pilot), said once a side a match.
static func press_line(club: String) -> String:
	return "%s push up to press." % GameDB.club_name(club)


## Does this event open the line: the side pressed by the plan in force is
## now defending, the other side having the ball in open play.
static func press_trigger(timeline: Array, event_index: int, ev: Dictionary, said: Array) -> int:
	var side := int(ev.get("side", 0))
	if not ["handball", "kick", "mark"].has(str(ev.get("kind", ""))):
		return -1
	var presser := 1 - side
	if bool(said[presser]):
		return -1
	var plan := ""
	for e in timeline:
		if int((e as Dictionary).get("at", 0)) > event_index:
			break
		if int((e as Dictionary).get("side", -1)) == presser:
			plan = str((e as Dictionary).get("plan", ""))
	return presser if plan == "defensive" else -1


## The coach's structural calls in the feed (P-12, director 2026-10-18: "the
## oval answers a structural call"): a line when a side's game plan starts,
## carries on over a break or ends, and when a short call (MatchSim.BURSTS)
## runs out. A short call's start already has its line, the coach's call
## ("Coach's call: Flood behind the ball for the rest of the quarter."), so it
## gets no second one. Read from the match's recorded calls (timeline); a plan
## is in force until the next break at least, when the coach can change it.
## Every short call ends at the break (MatchSim.end_quarter). A plan dropped at
## a break was the coach's call at that break (both sides pick their plans on
## the break screen, after the break line is out), so its line names the break
## ("Sydney: Attack Corridor ends at half time.") and comes first at the next
## bounce; state["break_lines"] says how many of the lines are the break's, so
## the feed shows them without the new quarter's clock.
## Note: the lines above describe the game plan lines call_lines() further down gives; this map names what a plan runs until, by quarter (F-036).
const PLAN_UNTIL := {1: "quarter time", 2: "half time", 3: "three-quarter time", 4: "the final siren"}
## Each break's name inside a line, by quarter.
const BREAK_NAME := {1: "quarter time", 2: "half time", 3: "three-quarter time", 4: "full time"}


## A fresh memory for call_lines, one a match.
static func call_state() -> Dictionary:
	return {"i": 0, "plan": ["", ""], "bursts": [[], []], "break": false, "changed": [false, false],
			"break_lines": 0, "break_q": 0}


## The feed lines the event at `event_index` brings ([] for none), in order.
## `state` (call_state) is updated: call once per released event, in order.
static func call_lines(timeline: Array, event_index: int, ev: Dictionary, state: Dictionary,
		home: String, away: String) -> Array:
	var out := []
	var at_break := []  # plans dropped at the break just gone
	state["break_lines"] = 0
	var clubs := [GameDB.club_name(home), GameDB.club_name(away)]
	var named := func(_side: int, plan: String) -> String:
		return CoachReport.plan_label(plan)
	var kind := str(ev.get("kind", ""))
	var q := int(ev.get("q", 1))
	var bursts: Array = state["bursts"]
	var plans: Array = state["plan"]
	if kind == "quarter":
		# The break ends every short call still running.
		for side in range(2):
			for b in (bursts[side] as Array):
				out.append("%s: %s ends at the break." % [clubs[side], _burst_label(str(b))])
			bursts[side] = []
		state["break"] = true
		state["break_q"] = q
		state["changed"] = [false, false]
		return out
	if kind == "final":
		return out
	var changed: Array = state["changed"]
	var in_break := bool(state["break"])  # the break's calls are not said yet
	var first_after_break := in_break and kind != "sub" and kind != "injury" and kind != "switch"
	while int(state["i"]) < timeline.size() 			and int((timeline[int(state["i"])] as Dictionary).get("at", 0)) <= event_index:
		var e: Dictionary = timeline[int(state["i"])]
		state["i"] = int(state["i"]) + 1
		var side := int(e.get("side", 0))
		if side < 0 or side > 1:
			continue
		var plan := MatchSim.plan_key(str(e.get("plan", "balanced")))
		var was := str(plans[side])
		if plan != was:
			changed[side] = true
			if plan != "balanced":
				out.append("%s: %s is on until %s." % [clubs[side], named.call(side, plan), _until(q)])
			elif was != "" and was != "balanced":
				if in_break:
					at_break.append("%s: %s ends at %s." % [clubs[side], named.call(side, was), _break_name(int(state["break_q"]))])
				else:
					out.append("%s: %s ends." % [clubs[side], named.call(side, was)])
			plans[side] = plan
		var now: Array = e.get("bursts", [])
		for b in (bursts[side] as Array):
			if not now.has(b):
				out.append("%s: %s ends." % [clubs[side], _burst_label(str(b))])
		bursts[side] = now.duplicate()
	if first_after_break:
		# The first play after a break: a plan kept on for the new quarter.
		state["break"] = false
		for side in range(2):
			var kept := str(plans[side])
			if not changed[side] and kept != "" and kept != "balanced" and q <= 4:
				out.append("%s: %s stays on until %s." % [clubs[side], named.call(side, kept), _until(q)])
	state["break_lines"] = at_break.size()
	return at_break + out


## The break after quarter q, in words ("the break" past the fourth).
static func _break_name(q: int) -> String:
	return str(BREAK_NAME.get(q, "the break"))


## What a plan set in quarter q runs until ("the end of extra time" past the fourth).
static func _until(q: int) -> String:
	return str(PLAN_UNTIL.get(q, "the end of extra time"))


## A short call's name (MatchSim.BURSTS), or its key when it has none.
static func _burst_label(kind: String) -> String:
	return str((MatchSim.BURSTS.get(kind, {}) as Dictionary).get("label", kind))


# ---------------------------------------------------------------------------
# Quarter-break facts
# ---------------------------------------------------------------------------
## Up to MAX_FACTS things that stood out in quarter `q` (1-4), from the
## quarter snapshots MatchSim records. Problems and strengths, never advice.
## answers: what you can do about their players right now, by player id -
## {"kind": "tagged", "who": your tagger} or {"kind": "tag"} - so a player
## hurting you is named with the lever that reaches him, and one no call
## reaches is stated as a fact.
static func quarter_facts(res: Dictionary, my_side: int, q: int, answers := {}) -> Array:
	var snaps: Array = res.get("quarter_teams", [])
	if q < 1 or snaps.size() < q:
		return []
	var opp := 1 - my_side
	var now: Dictionary = snaps[q - 1]
	var was: Dictionary = snaps[q - 2] if q >= 2 else {}
	var mine := _team_delta(now, was, my_side)
	var theirs := _team_delta(now, was, opp)
	var out := []
	# Three-quarter time leads with where the match stands and why (ComebackTelling).
	if q == 3:
		var story := ComebackTelling.break_line(res, my_side)
		if story != "":
			out.append(story)

	var clr_m := int(mine.get("clearances", 0.0))
	var clr_t := int(theirs.get("clearances", 0.0))
	if clr_t - clr_m >= CLEARANCE_EDGE:
		out.append("Their midfield is on top at the stoppages: clearances %d to %d." % [clr_t, clr_m])
	elif clr_m - clr_t >= CLEARANCE_EDGE:
		out.append("Our midfield is winning the stoppages: clearances %d to %d." % [clr_m, clr_t])

	var i50_m := int(mine.get("inside50", 0.0))
	var i50_t := int(theirs.get("inside50", 0.0))
	if i50_t - i50_m >= INSIDE50_EDGE:
		out.append("They have had most of the ball going forward: %d inside 50s to %d." % [i50_t, i50_m])
	elif i50_m - i50_t >= INSIDE50_EDGE:
		out.append("We have had most of the ball going forward: %d inside 50s to %d." % [i50_m, i50_t])

	var spare := _roamer_quarter_fact(res, now, was, opp)
	if spare != "":
		out.append(spare)

	var standout := _standout(res, now, was, opp, answers)
	if not standout.is_empty():
		out.append(standout)

	for s in [my_side, opp]:
		var g := int((_team_delta(now, was, s)).get("goals", 0.0))
		var b := int((_team_delta(now, was, s)).get("behinds", 0.0))
		if b >= g + 2 and g + b >= 5:
			out.append(("Your kicking has cost you: %d.%d for the quarter." if s == my_side
					else "They have been wayward: %d.%d for the quarter.") % [g, b])
	return out.slice(0, MAX_FACTS)


## Side's team numbers since snapshot was: each stat now less what it was (all of it when was is empty).
static func _team_delta(now: Dictionary, was: Dictionary, side: int) -> Dictionary:
	var t: Dictionary = (now.get("team", [{}, {}]) as Array)[side]
	var b: Dictionary = {} if was.is_empty() else (was.get("team", [{}, {}]) as Array)[side]
	var out := {}
	for k in t:
		out[k] = float(t[k]) - float(b.get(k, 0.0))
	return out


## A loose defender controlling the air is a genuine quarter fact, but only
## once he has actually won multiple roaming contests in that period.
static func _roamer_quarter_fact(res: Dictionary, now: Dictionary, was: Dictionary, side: int) -> String:
	var roster: Array = res.get("roster", [[], []])
	if roster.size() <= side:
		return ""
	var players_now: Dictionary = now.get("players", {})
	var players_was: Dictionary = was.get("players", {}) if not was.is_empty() else {}
	var best := {}
	var wins := 0
	for p in roster[side]:
		var id := str(p.get("id", ""))
		var a: Dictionary = players_now.get(id, {})
		var b: Dictionary = players_was.get(id, {})
		var w := int(a.get("roam_wins", 0)) - int(b.get("roam_wins", 0))
		if w > wins:
			wins = w
			best = p
	if best.is_empty() or wins < 2:
		return ""
	return "%s is controlling the air as their loose defender." % GameDB.player_display_name_by_id(
			str(best.get("id", "")), str(best.get("name", "Player")))


## Their player who hurt you most this quarter, if anyone clearly did. Said
## as "hurting you" only when a call reaches him (the defender on him, your
## tag, or a tag you could put on); otherwise just what he did.
static func _standout(res: Dictionary, now: Dictionary, was: Dictionary, side: int, answers := {}) -> String:
	var roster: Array = res.get("roster", [[], []])
	if roster.size() <= side:
		return ""
	var best := {}
	var best_inf := 0.0
	var players_now: Dictionary = now.get("players", {})
	var players_was: Dictionary = was.get("players", {}) if not was.is_empty() else {}
	for p in roster[side]:
		var id := str(p.get("id", ""))
		var a: Dictionary = players_now.get(id, {})
		var b: Dictionary = players_was.get(id, {})
		var d := {}
		for k in a:
			d[k] = float(a[k]) - float(b.get(k, 0.0))
		var disp := int(d.get("disposals", 0.0))
		var goals := int(d.get("goals", 0.0))
		if disp < STANDOUT_DISPOSALS and goals < STANDOUT_GOALS:
			continue
		var inf := CoachReport.influence(d)
		if inf > best_inf:
			best_inf = inf
			best = {"id": id, "name": str(p.get("name", "")), "disp": disp, "goals": goals}
	if best.is_empty():
		return ""
	var who := GameDB.player_display_name_by_id(str(best["id"]), str(best["name"]))
	var bits := PackedStringArray()
	if int(best["disp"]) > 0:
		bits.append("%d disposals" % int(best["disp"]))
	if int(best["goals"]) > 0:
		bits.append("%d goal%s" % [int(best["goals"]), "" if int(best["goals"]) == 1 else "s"])
	var did := " and ".join(bits)
	var answer: Dictionary = answers.get(str(best["id"]), {})
	match str(answer.get("kind", "")):
		"tagged":
			return "%s is hurting you: %s this quarter, with %s tagging him." % [who, did, str(answer.get("who", ""))]
		"tag":
			return "%s is hurting you: %s this quarter. He can be tagged." % [who, did]
	return "%s was their best this quarter: %s." % [who, did]


## What your calls did in quarter q, one line each, against the quarter
## before where there is one: the stat each call is about, in its own words,
## so a problem at the break and the call you answered it with read the same.
## Facts only - never whether it was the right call.
## Note: the lines above describe calls_lines() below; this is the note under those lines on the break screen (F-035).
const CALLS_DID_NOTE := "Each line is the number that call is about, this quarter against the one before."
## The note under the calls' points at full time.
const CALLS_WORTH_NOTE := "Points are what each call added to our margin or took off it, worked out from where the ball went."


## What your calls did in quarter q, one line each (see the lines above CALLS_DID_NOTE).
static func calls_lines(res: Dictionary, my_side: int, q: int) -> Array:
	return _calls_entries(res, my_side, q).map(func(e): return str(e["line"]))


## Your plan for quarter q (the last one set for it), or {} with none.
static func _plan_for(res: Dictionary, my_side: int, q: int) -> Dictionary:
	var calls: Dictionary = {}
	for h in res.get("tactics_history", []):
		if int(h.get("quarter", 0)) == q:
			calls = ((h["plans"] as Array)[my_side] as Dictionary)
	return calls


## calls_lines with where each line came from: {"key", "value", "line"}, the
## key being "gameplan" or the plan slot (tag_id, focus_mid ...).
static func _calls_entries(res: Dictionary, my_side: int, q: int) -> Array:
	var snaps: Array = res.get("quarter_teams", [])
	if q < 1 or snaps.size() < q:
		return []
	var calls := _plan_for(res, my_side, q)
	if calls.is_empty():
		return []
	var opp := 1 - my_side
	var now: Dictionary = snaps[q - 1]
	var was: Dictionary = snaps[q - 2] if q >= 2 else {}
	var before: Dictionary = snaps[q - 3] if q >= 3 else {}
	var mine := _team_delta(now, was, my_side)
	var theirs := _team_delta(now, was, opp)
	var p_mine := _team_delta(was, before, my_side) if q >= 2 else {}
	var p_theirs := _team_delta(was, before, opp) if q >= 2 else {}
	var prev := (" in the %s" % QUARTER_NAMES[q - 2]) if q >= 2 else ""
	var n := func(d: Dictionary, k: String) -> int: return int(d.get(k, 0.0))
	var out := []
	var plan := MatchSim.plan_key(str(calls.get("gameplan", "balanced")))
	var label := CoachReport.plan_label(plan)
	match plan:
		"attacking":
			out.append(("%s: %s and %s" % [label, _i50_word(n.call(mine, "inside50")), _goals_word(n.call(mine, "goals"))])
					+ ((" (%s and %s%s)." % [_i50_word(n.call(p_mine, "inside50")), _goals_word(n.call(p_mine, "goals")), prev]) if q >= 2 else "."))
		"defensive":
			out.append(("%s: they had %s and kicked %s" % [label, _i50_word(n.call(theirs, "inside50")), _goals_word(n.call(theirs, "goals"))])
					+ ((" (%s and %s%s)." % [_i50_word(n.call(p_theirs, "inside50")), _goals_word(n.call(p_theirs, "goals")), prev]) if q >= 2 else "."))
		"contest":
			out.append(("%s: clearances %d to %d" % [label, n.call(mine, "clearances"), n.call(theirs, "clearances")])
					+ ((" (%d to %d%s)." % [n.call(p_mine, "clearances"), n.call(p_theirs, "clearances"), prev]) if q >= 2 else "."))
		"controlled":
			out.append(("%s: %d clangers" % [label, n.call(mine, "clangers")])
					+ ((", from %d%s." % [n.call(p_mine, "clangers"), prev]) if q >= 2 else "."))
	if not out.is_empty():
		out[0] = {"key": "gameplan", "value": plan, "line": out[0]}
	for key in [["tag_id", "Tag on %s: %d disposal%s", opp], ["focus_mid", "Through %s: %d disposal%s", my_side],
			["focus_fwd", "Through %s: %d disposal%s", my_side], ["focus_def", "Through %s: %d disposal%s", my_side],
			["focus_id", "Through %s: %d disposal%s", my_side]]:
		var id := str(calls.get(key[0], ""))
		if id == "":
			continue
		var d_now := _player_delta(now, was, id, "disposals")
		var line := str(key[1]) % [GameDB.player_display_name_by_id(id, "him"), d_now, "" if d_now == 1 else "s"]
		if q >= 2:
			line += ", from %d%s" % [_player_delta(was, before, id, "disposals"), prev]
		out.append({"key": str(key[0]), "value": id, "line": line + "."})
	return out


## The full-time "Your calls" list: every quarter's calls, at most `cap`
## lines. Taken a quarter at a time in turn (each quarter's first line, then
## each one's second) and shown in quarter order, so Q3 and Q4 are never
## crowded out by Q1 and Q2 (bug: the first five lines were all Q1 and Q2).
## Within a quarter, a call made or changed that quarter comes before one
## carried over from the quarter before, so a Q1 tag still in force does not
## take Q2's place from the call made in Q2.
## A call the Why section already quoted (`told`: "q<n>" and "call:<line>")
## is not said again.
static func full_time_calls(res: Dictionary, my_side: int, told: Dictionary, cap := 5) -> Array:
	var per_q := []
	for q in range(1, 5):
		var earlier := _plan_for(res, my_side, q - 1) if q >= 2 else {}
		var fresh := []
		var carried := []
		for e in _calls_entries(res, my_side, q):
			var t := str(e["line"])
			if told.has("q%d" % q) and told.has("call:" + t):
				continue
			var key := str(e["key"])
			var was := str(earlier.get(key, ""))
			if key == "gameplan" and was != "":
				was = MatchSim.plan_key(was)
			if q >= 2 and was == str(e["value"]):
				carried.append(t)
			else:
				fresh.append(t)
		per_q.append(fresh + carried)
	var take := [0, 0, 0, 0]
	var left := cap
	var row := 0
	while left > 0:
		var any := false
		for i in range(4):
			if left > 0 and row < (per_q[i] as Array).size():
				take[i] += 1
				left -= 1
				any = true
		if not any:
			break
		row += 1
	var out := []
	for i in range(4):
		for t in (per_q[i] as Array).slice(0, take[i]):
			out.append("Q%d  ·  %s" % [i + 1, t])
	return out


## n inside 50s in words: "1 inside 50", "7 inside 50s".
static func _i50_word(n: int) -> String:
	return "1 inside 50" if n == 1 else "%d inside 50s" % n


## g goals in words: "no goals", "1 goal", "3 goals".
static func _goals_word(g: int) -> String:
	return "no goals" if g == 0 else ("1 goal" if g == 1 else "%d goals" % g)


## Player id's stat key since snapshot was, as a whole number.
static func _player_delta(now: Dictionary, was: Dictionary, id: String, key: String) -> int:
	var a: Dictionary = (now.get("players", {}) as Dictionary).get(id, {})
	var b: Dictionary = {} if was.is_empty() else (was.get("players", {}) as Dictionary).get(id, {})
	return int(float(a.get(key, 0.0)) - float(b.get(key, 0.0)))


## A player picked to play through, by the slot he fills: "Matthew Jefferson
## our key forward target". The engine favours him by that job (MatchSim
## _focus_mult): the ball up forward and the shots for a forward, first use out
## of the back half for a defender, the ball in the chain for a midfielder or ruck.
const FOCUS_ROLES := {
	"MID": ["our key midfielder", "the ball goes to him more often through the midfield"],
	"FWD": ["our key forward target", "more of the ball up forward and more of the shots at goal"],
	"DEF": ["our key distributor", "first use of the ball out of the back half"],
	"RUCK": ["our key man in the middle", "the ball goes to him more often"],
}


## The three play-through calls (director, 2026-10-07; back 2026-11-07):
## [heading, his job, what it does, with nobody picked, the spot it works from].
const FOCUS_ORDER := ["focus_fwd", "focus_mid", "focus_def"]  # forward, midfield, back: the order everywhere the coach reads them
## Each play-through call's words, in the order the second line above FOCUS_ORDER gives.
const FOCUS_SLOT_TEXT := {
	"focus_mid": ["Midfield pillar", "our midfield pillar",
			"the ball goes to him more often through the midfield",
			"Nobody: the midfield shares the ball.", "the midfield"],
	"focus_fwd": ["Forward target", "our key forward target",
			"more of the ball up forward and more of the shots at goal",
			"Nobody: the forwards share the entries.", "the forward line"],
	"focus_def": ["Backline distributor", "our backline distributor",
			"first use of the ball out of the back half",
			"Nobody: the backs share the ball out of defence.", "the back line"],
}


## Under a play-through call: his job and what it does; with nobody, what that
## means; and, when he is not in the spot the call works from, that it waits.
static func focus_slot_note(slot: String, name: String, working: bool, benched: bool) -> String:
	var t: Array = FOCUS_SLOT_TEXT[slot]
	if name == "":
		return str(t[3])
	if benched:
		return "%s is on the bench: the call waits until he is back on." % name
	if not working:
		return "%s is not in %s now: the call waits until he is back there." % [name, str(t[4])]
	return "%s is %s: %s." % [name, str(t[1]), str(t[2])]


## A player's name with the job his role gives him ("<name> our key forward target"); the name alone for a role not
## in FOCUS_ROLES.
static func focus_role_text(name: String, role: String) -> String:
	if not FOCUS_ROLES.has(role):
		return name
	return "%s %s" % [name, str(FOCUS_ROLES[role][0])]


## What picking a player in role does to the play (a general line for a role not in FOCUS_ROLES).
## Note: called nowhere (F-037).
static func focus_effect_text(role: String) -> String:
	if not FOCUS_ROLES.has(role):
		return "more of the ball in the chains"
	return str(FOCUS_ROLES[role][1])


## Your quarter-break talks that lifted quarter q (BreakTalks), and what
## followed: the man you sat down with, his disposals and goals in it; the
## speech, the quarter's scoreboard. Facts only.
static func talk_lines(res: Dictionary, my_side: int, q: int) -> Array:
	var out: Array = []
	var snaps: Array = res.get("quarter_teams", [])
	if q < 1 or snaps.size() < q:
		return out
	var now: Dictionary = (snaps[q - 1] as Dictionary).get("players", {})
	var was: Dictionary = (snaps[q - 2] as Dictionary).get("players", {}) if q >= 2 else {}
	var words := {"big": "a big lift", "lift": "a lift", "small": "a small lift", "none": "no change",
			"backfire": "it backfired"}
	for t in res.get("talks", []):
		if int(t.get("side", -1)) != my_side or int(t.get("q", 0)) != q:
			continue
		var band := str(words.get(str(t.get("band", "")), ""))
		if str(t.get("kind", "")) == "sit":
			var id := str(t.get("id", ""))
			var d := int(float((now.get(id, {}) as Dictionary).get("disposals", 0.0))) \
					- int(float((was.get(id, {}) as Dictionary).get("disposals", 0.0)))
			var g := int(float((now.get(id, {}) as Dictionary).get("goals", 0.0))) \
					- int(float((was.get(id, {}) as Dictionary).get("goals", 0.0)))
			var who := GameDB.player_display_name_by_id(id, "Our player")
			var line := "Sat down with %s (%s): %d disposal%s" % [who, band, d, "" if d == 1 else "s"]
			if g > 0:
				line += ", %d goal%s" % [g, "" if g == 1 else "s"]
			out.append(line + " in the quarter.")
		else:
			var sc_now: Array = (snaps[q - 1] as Dictionary).get("score", [0, 0])
			var sc_was: Array = (snaps[q - 2] as Dictionary).get("score", [0, 0]) if q >= 2 else [0, 0]
			var ours := int(sc_now[my_side]) - int(sc_was[my_side])
			var theirs := int(sc_now[1 - my_side]) - int(sc_was[1 - my_side])
			var how := "won the quarter by %d" % (ours - theirs) if ours > theirs else \
					("lost the quarter by %d" % (theirs - ours) if theirs > ours else "drew the quarter")
			out.append("Half-time speech (%s): we %s." % [band, how])
	return out


## Your tag that ended in quarter q because the man was no longer a
## midfielder (a rotation put him in another line): one plain line each.
static func tag_drop_lines(res: Dictionary, my_side: int, q: int) -> Array:
	var out := []
	for d in res.get("tag_drops", []):
		if int(d["side"]) == my_side and int(d["q"]) == q:
			out.append("Your tag on %s ended: he is no longer in the midfield." % GameDB.player_display_name_by_id(str(d["id"]), "their player"))
	return out


## How your tag went in quarter q: "Your tag on Walsh: 4 disposals, no goals."
static func tag_line(res: Dictionary, my_side: int, q: int) -> String:
	var hist: Array = res.get("tactics_history", [])
	var tag_id := ""
	for h in hist:
		if int(h.get("quarter", 0)) != q:
			continue
		tag_id = str(((h["plans"] as Array)[my_side] as Dictionary).get("tag_id", ""))
	if tag_id == "":
		return ""
	var snaps: Array = res.get("quarter_teams", [])
	if snaps.size() < q:
		return ""
	var now: Dictionary = ((snaps[q - 1] as Dictionary)["players"] as Dictionary).get(tag_id, {})
	var was: Dictionary = {}
	if q >= 2:
		was = ((snaps[q - 2] as Dictionary)["players"] as Dictionary).get(tag_id, {})
	var d := int(float(now.get("disposals", 0.0)) - float(was.get("disposals", 0.0)))
	var g := int(float(now.get("goals", 0.0)) - float(was.get("goals", 0.0)))
	var goals := "no goals" if g == 0 else ("1 goal" if g == 1 else "%d goals" % g)
	return "Your tag on %s: %d disposal%s, %s." % [
			GameDB.player_display_name_by_id(tag_id, "their player"), d, "" if d == 1 else "s", goals]


# ---------------------------------------------------------------------------
# Legs
# ---------------------------------------------------------------------------
## Legs in words for an energy: "fresh", "tiring" or "running on empty".
static func legs_word(energy: float) -> String:
	if energy >= FRESH:
		return "fresh"
	if energy >= TIRING:
		return "tiring"
	return "running on empty"


## "Our midfield is fresh; theirs is tiring." from two group energies, or
## "Both midfields are tiring." when they are the same. `reason` (RivalRead.
## legs_reason) follows when theirs are the more tired: "...; theirs is
## tiring: they've pressed since quarter time."
static func legs_line(mine: float, theirs: float, reason := "") -> String:
	if legs_word(mine) == legs_word(theirs):
		return "Both midfields are %s." % legs_word(mine)
	var tail := ": " + reason if reason != "" and _legs_rank(theirs) > _legs_rank(mine) else ""
	return "Our midfield is %s; theirs is %s%s." % [legs_word(mine), legs_word(theirs), tail]


## 0 fresh, 1 tiring, 2 running on empty.
static func _legs_rank(energy: float) -> int:
	return 0 if energy >= FRESH else (1 if energy >= TIRING else 2)


## Names of your on-ground players below EMPTY energy, most tired first.
static func cooked(rows: Array, limit := 3) -> Array:
	var out := []
	var sorted := rows.duplicate()
	sorted.sort_custom(func(a, b): return float(a["energy"]) < float(b["energy"]))
	for r in sorted:
		if bool(r["on"]) and float(r["energy"]) < EMPTY and out.size() < limit:
			out.append(str(r["name"]))
	return out


# ---------------------------------------------------------------------------
# Full time
# ---------------------------------------------------------------------------
## Each quarter's name in a line: "first" to "last", then "extra time".
const QUARTER_NAMES := ["first", "second", "third", "last", "extra time"]
## The most reasons match_factors gives.
const MAX_FACTORS := 3

## Why the result happened, from `my_side`'s point of view, in up to three
## sentences. Facts from the result, most telling first; never advice.
## `said` holds what the screen has already told (MatchStory.told_facts): a
## fact key ("run", "pressure_rating", "q3"...) or "=" + a normalised sentence.
## Those are left out, so full time says each fact once (director's bug report,
## 2026-11-06); [] when everything was said above.
static func match_factors(res: Dictionary, my_side: int, said := {}) -> Array:
	var items := match_factor_items(res, my_side)
	if items.is_empty():
		# The fallback ("no single edge") would contradict a reason told above.
		if not said.is_empty():
			return []
		var score: Array = res.get("score", [0, 0])
		return ["Nothing much between the sides all day." if absi(int(score[0]) - int(score[1])) <= 12
				else "No single edge: the winners were just better across the ground."]
	var out := []
	for it in items:
		if said.has(str(it["fact"])) or said.has("=" + norm_sentence(str(it["text"]))):
			continue
		out.append(str(it["text"]))
	return out.slice(0, MAX_FACTORS)


## A sentence reduced for comparing: lower case, letters, digits and single spaces.
static func norm_sentence(t: String) -> String:
	var out := ""
	for c in t.to_lower():
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else " "
	return " ".join(out.split(" ", false))


## The sentences match_factors chooses from, each tagged with the fact it
## states: [{fact, text}] in order, before the cap and with no fallback. Facts:
## "turn" (the comeback), "turn:lead", "turn:injury", "turn:miss", "run",
## "q<N>" (a quarter that swung it), "clearances", "inside50", "kicking",
## "pressure_rating".
static func match_factor_items(res: Dictionary, my_side: int) -> Array:
	var out := []
	var opp := 1 - my_side
	var codes := [str(res.get("home", "")), str(res.get("away", ""))]
	var score: Array = res.get("score", [0, 0])
	var won := int(score[my_side]) > int(score[opp])
	var lost := int(score[my_side]) < int(score[opp])
	var team: Array = res.get("team", [{}, {}])
	var t_me: Dictionary = team[my_side] if team.size() > my_side else {}
	var t_op: Dictionary = team[opp] if team.size() > opp else {}

	# The comeback first, when the break scores show one (ComebackTelling), then the
	# turning points: the score that put the winners in front for good (not said again
	# when the comeback sentence already names its kicker), a star lost to injury, a
	# late miss in a close loss.
	var turn := ComebackTelling.turn_facts(res, my_side)
	if not turn.is_empty():
		out.append({"fact": "turn", "text": str(turn["text"])})
	out.append_array(turning_point_items(res, my_side, str(turn.get("player", ""))))

	# 1. The run that decided it: four or more goals in a row.
	var run := _longest_run(res.get("events", []))
	if int(run["len"]) >= 4:
		out.append({"fact": "run", "text": run_sentence(res, run)})

	# 2. A quarter that swung it: won by four goals or more.
	var qg: Array = res.get("q_goals", [])
	var qb: Array = res.get("q_behinds", [])
	var best_q := -1
	var best_m := 0
	for i in range(mini(qg.size(), 4)):
		var m := (int(qg[i][0]) * 6 + int(qb[i][0])) - (int(qg[i][1]) * 6 + int(qb[i][1]))
		if absi(m) > absi(best_m):
			best_m = m
			best_q = i
	var told_q: Array = turn.get("quarters", [])
	# Not said again when the run told above (four goals or more) started in that quarter.
	if best_q >= 0 and absi(best_m) >= 24 and (int(run["len"]) < 4 or int(run["q"]) != best_q + 1) \
			and not told_q.has(best_q + 1):
		var s := 0 if best_m > 0 else 1
		out.append({"fact": "q%d" % (best_q + 1), "text": "%s won the %s quarter %d.%d to %d.%d." % [GameDB.club_name(codes[s]),
				QUARTER_NAMES[best_q], int(qg[best_q][s]), int(qb[best_q][s]),
				int(qg[best_q][1 - s]), int(qb[best_q][1 - s])]})

	# 3. The stoppages.
	var clr_m := int(float(t_me.get("clearances", 0.0)))
	var clr_t := int(float(t_op.get("clearances", 0.0)))
	if clr_t - clr_m >= 6:
		out.append({"fact": "clearances", "text": "You were beaten at the stoppages: clearances %d to %d." % [clr_m, clr_t]})
	elif clr_m - clr_t >= 6:
		out.append({"fact": "clearances", "text": "Your midfield won the stoppages: clearances %d to %d." % [clr_m, clr_t]})

	# 4. Territory, read against the result.
	var i50_m := int(float(t_me.get("inside50", 0.0)))
	var i50_t := int(float(t_op.get("inside50", 0.0)))
	if i50_t - i50_m >= 8:
		if won:
			out.append({"fact": "inside50", "text": "Your defence held firm despite losing the inside 50s %d to %d." % [i50_m, i50_t]})
		else:
			out.append({"fact": "inside50", "text": "They had the ball in their forward half far more: %d inside 50s to %d." % [i50_t, i50_m]})
	elif i50_m - i50_t >= 8:
		if lost:
			out.append({"fact": "inside50", "text": "You won the inside 50s %d to %d but could not make it count." % [i50_m, i50_t]})
		else:
			out.append({"fact": "inside50", "text": "You had the ball going forward far more: %d inside 50s to %d." % [i50_m, i50_t]})

	# 5. Kicking for goal.
	var g_m := int(res.get("goals", [0, 0])[my_side])
	var b_m := int(res.get("behinds", [0, 0])[my_side])
	var g_t := int(res.get("goals", [0, 0])[opp])
	var b_t := int(res.get("behinds", [0, 0])[opp])
	if b_m >= g_m + 3 and g_m + b_m >= 12:
		out.append({"fact": "kicking", "text": "Wayward kicking cost you: %d.%d." % [g_m, b_m]})
	elif b_t >= g_t + 3 and g_t + b_t >= 12:
		out.append({"fact": "kicking", "text": "They let you off the hook in front of goal: %d.%d." % [g_t, b_t]})
	elif g_m >= b_m + 8:
		out.append({"fact": "kicking", "text": "You kicked straight: %d.%d." % [g_m, b_m]})

	# 6. Pressure: the pressure rating, which allows for how much of the
	# ball each side had to pressure.
	var pr_m := MatchSim.pressure_rating(t_me, t_op)
	var pr_t := MatchSim.pressure_rating(t_op, t_me)
	if pr_m - pr_t >= PRESSURE_GAP:
		out.append({"fact": "pressure_rating", "text": "Your pressure told: a pressure rating of %d to %d." % [pr_m, pr_t]})
	elif pr_t - pr_m >= PRESSURE_GAP:
		out.append({"fact": "pressure_rating", "text": "Their pressure told: a pressure rating of %d to %d." % [pr_t, pr_m]})

	return out


## The run told in full: who, how many, when it began and the score either
## side of it, as "Carlton kicked four unanswered goals from 8 minutes into the
## third quarter, turning Carlton 20, Geelong 34 into Carlton 44, Geelong 34."
static func run_sentence(res: Dictionary, run: Dictionary) -> String:
	var codes := [str(res.get("home", "")), str(res.get("away", ""))]
	var s := int(run["side"])
	var names := [GameDB.club_name(codes[s]), GameDB.club_name(codes[1 - s])]
	var head := "%s kicked %s unanswered goals" % [names[0], count_word(int(run["len"]))]
	var a: Array = run.get("before", [])
	var b: Array = run.get("after", [])
	if a.size() < 2 or b.size() < 2 or not run.has("start"):
		return head + "."
	var when := _when(run["start"] as Dictionary)
	return "%s from %s, turning %s %d, %s %d into %s %d, %s %d." % [head, when,
			names[0], int(a[s]), names[1], int(a[1 - s]), names[0], int(b[s]), names[1], int(b[1 - s])]


## The longest run of goals by one side: {"side", "len", "q", "one_q", and
## "start" (the first goal), "before"/"after" (the score either side of it)}.
static func _longest_run(events: Array) -> Dictionary:
	var best := {"side": 0, "len": 0, "q": 1, "one_q": true}
	var side := -1
	var n := 0
	var q0 := 1
	var one_q := true
	var start := {}
	var before := []
	for ev in events:
		if str(ev.get("kind", "")) != "goal":
			continue
		var s := int(ev.get("side", 0))
		var q := int(ev.get("q", 1))
		if s == side:
			n += 1
			one_q = one_q and q == q0
		else:
			side = s
			n = 1
			q0 = q
			one_q = true
			start = ev
			var sc0: Array = ev.get("score", [])
			before = []
			if sc0.size() >= 2:
				before = [int(sc0[0]) - (6 if s == 0 else 0), int(sc0[1]) - (6 if s == 1 else 0)]
		if n > int(best["len"]):
			best = {"side": side, "len": n, "q": q0, "one_q": one_q, "start": start,
					"before": before, "after": ev.get("score", [])}
	return best


## A player's game in a few natural words: "31 disposals, 8 clearances".
## Only what stands out, most telling first; never a stat-sheet row.
static func game_line(st: Dictionary) -> String:
	var bits := PackedStringArray()
	var g := int(float(st.get("goals", 0.0)))
	var d := int(float(st.get("disposals", 0.0)))
	if g > 0:
		bits.append("%d goal%s" % [g, "" if g == 1 else "s"])
	if d >= 15 or bits.is_empty():
		bits.append("%d disposal%s" % [d, "" if d == 1 else "s"])
	for row in [["clearances", 5, "clearances"], ["hitouts", 20, "hit-outs"], ["marks", 8, "marks"],
			["tackles", 7, "tackles"], ["pressure_acts", 18, "pressure acts"],
			["spoils", 5, "spoils"], ["intercepts", 6, "intercepts"],
			["rebounds", 6, "rebound 50s"], ["one_percenters", 7, "one percenters"]]:
		var v := int(float(st.get(row[0], 0.0)))
		if v >= int(row[1]) and bits.size() < 3:
			bits.append("%d %s" % [v, row[2]])
	return ", ".join(bits)


## Assign defensive forward (the break): the words around the control.
static func minder_question(opp_name: String, club: String) -> String:
	return "Who covers %s (%s)? He roams behind the ball; your forward goes up the ground with him." % [opp_name, club]


## The line when the other side has no loose defender to cover.
static func minder_none_line() -> String:
	return "They have no loose defender this quarter, so there is nobody to cover."


## Defensive set-up (director, 2026-11-03): one call for the loose defender
## and the forward sent to theirs. The coach picks the shape; the men are
## picked as a coach would (MatchScene).
const DEFENCE_SETUPS := [["man", "Man on man"], ["loose", "Loose defender"],
		["cover", "Cover their loose man"], ["both", "Loose + cover"]]


## The defensive set-up's key from whether you have a loose defender and whether you cover theirs.
static func defence_key(loose: bool, cover: bool) -> String:
	if loose and cover:
		return "both"
	if loose:
		return "loose"
	return "cover" if cover else "man"


## The defensive set-up's question.
static func defence_question() -> String:
	return "How do you set up behind the ball?"


## The break row's answer for the call.
static func defence_answer(key: String) -> String:
	for o in DEFENCE_SETUPS:
		if str(o[0]) == key:
			return str(o[1])
	return "Man on man"


## Under the choices: who does each job and what it costs, in words.
static func defence_setup_line(key: String, loose_name: String, minder_name: String, spare_name: String) -> String:
	var parts := PackedStringArray()
	if key == "loose" or key == "both":
		parts.append("%s plays loose behind the ball to attack aerial balls; if he flies and loses, space opens behind him." % loose_name)
	if key == "cover" or key == "both":
		parts.append("%s goes up the ground with %s and is a target less often himself." % [minder_name, spare_name])
	if parts.is_empty():
		return "Every defender plays on his man; no forward leaves his post."
	return " ".join(parts)


## The question the Tag call asks, over its choices (an assistant tagger is a follow-up).
static func tag_question() -> String:
	return "Tag which player?"


## Your loose man's intercepts this match, in a line: "Jake Lever: 4
## intercepts so far." Nothing hidden: the number is his match stat.
static func loose_tally_line(who: String, n: int) -> String:
	if n <= 0:
		return "%s: no intercepts since the call." % who
	return "%s: %d intercept%s since the call." % [who, n, "" if n == 1 else "s"]


## A forward's card for the job: where he plays, Defensive forward when he
## has the trait, and his Pressure (the one attribute the job runs on).
## `wide` is the list sheet's single line; the grid card puts the trait on
## its own line.
static func minder_card_detail(p: Dictionary, wide: bool) -> String:
	var pressure := roundi(float((p.get("attr", {}) as Dictionary).get("pressure", 0.0)))
	return card_detail(p, "Defensive forward" if Traits.has(p, "def_forward") else "",
			PackedStringArray(["Pressure %d" % pressure]), wide)


## A player card's detail under his name, in groups: where he plays (and the
## trait, when he has it) on one line, the ratings on the next, so a line
## only ever breaks between groups, never at a "·" (BOSS QC 2026-10-11).
## `wide` is the list sheet's single line.
static func card_detail(p: Dictionary, trait_name: String, ratings: PackedStringArray, wide: bool) -> String:
	var places := PackedStringArray()
	for r in Ratings.positions(p):
		places.append(str(UiKit.ROLE_LABEL.get(str(r), str(r))))
	# No-break spaces hold each "·" to the words either side.
	var dot := "\u00a0·\u00a0"
	var where := "/".join(places)
	if trait_name != "":
		where += dot + trait_name
	return where + dot + dot.join(ratings) if wide else where + "\n" + dot.join(ratings)


## A "Who tags" card (director, 2026-10-11, reworked 2026-10-13): the facts
## the tag rule reads, nothing else, as parts so the card can set each in its
## own place. His position ("Tagger" with the trait), his Pressure, his legs
## in the game's words (legs_word, no number; `legs_bad` only when he is
## running on empty), what going to the tag gives up of his own game and what
## their man's touches with him on (GateOdds), with his Player rating for the
## season so far beside the cost (`rating` is -1 before he has played).
## `target` is their man, whose own touches the hold is sized on (row 178).
static func tagger_card(p: Dictionary, legs: float, rating := -1.0, target: Dictionary = {}) -> Dictionary:
	var places := PackedStringArray()
	for r in Ratings.positions(p):
		places.append(str(UiKit.ROLE_LABEL.get(str(r), str(r))))
	var where := "/".join(places)
	if Roles.is_tagger(p):
		where += " · Tagger"
	var a: Dictionary = p.get("attr", {})
	var lw := legs_word(legs)
	# What the job costs him and what it holds their man to, sized from the
	# sim's constants (GateOdds; bible §4). The cost is the same whoever goes;
	# the hold is his Pressure and his legs, in their man's own touches
	# (Roles.tag_touches).
	# His season Player rating stays beside it (director, 2026-10-13).
	var season := " (yet to play this season)"
	if rating >= 0.0:
		season = " (season rating %.1f)" % rating
	return {"where": where, "pressure": str(roundi(float(a.get("pressure", 0)))),
			"legs": lw.left(1).to_upper() + lw.substr(1), "legs_bad": legs < TIRING,
			"gives_label": "Gives up", "gives": GateOdds.tag_gives() + season,
			"holds_label": "Their man", "holds": GateOdds.tag_touches(p, legs, target)}


## The same card in one run of words, for the long list ("Other player...")
## where each man is one tap row: wide puts it on one line.
static func tagger_card_detail(p: Dictionary, legs: float, wide: bool, rating := -1.0, target: Dictionary = {}) -> String:
	var c := tagger_card(p, legs, rating, target)
	# No-break spaces hold each "·" to the words either side, so a line
	# never ends on one.
	var dot := " · "
	var first := "%s%sPressure %s" % [c["where"], dot, c["pressure"]]
	var second := "%s%sGives up %s%sTheir man: %s" % [c["legs"], dot, c["gives"], dot, c["holds"]]
	return (first + dot + second) if wide else (first + "\n" + second)


## The best few players of a side by influence: [{"id", "name", "line"}].
static func standouts(res: Dictionary, side: int, n: int) -> Array:
	var ranked := rated_players(res, side)
	var out := []
	for r in ranked.slice(0, n):
		out.append({"id": r["id"], "name": r["name"], "line": game_line(r["stats"]),
				"rating": r["rating"], "inf": r["rating"]})
	return out


# ---------------------------------------------------------------------------
# Player rating: one number for one match
# ---------------------------------------------------------------------------
## Points per recorded stat, on a fantasy-style scale: an ordinary game is
## 50-80, a strong one 80-105, best on ground 110 and up, a freak game 150+.
## Read from THIS match's box score only - never OVR, value or potential.
##
## Tuned over 400 simulated matches so every position has a path to best on
## ground. The engine gives forwards few touches (about 9 a game), so
## possession counts for less than in AFL Fantasy and scoreboard impact for
## more: a goal is 14. A hit-out is 1, as in AFL Fantasy: in the engine the
## tap itself decides little (under half a point of margin each, measured
## over 1,000 matches), and a ruck with no opposite number can take 60 of
## them - worth recording, not a best-on-ground game on its own.
## An inside 50 is creation (4, what an entry earned before goal assists
## were counted properly); a goal assist - the last kick to a goalkicker - is
## 2 more. A free kick drawn is +1, one given away -1 (plus the clanger).
## A clearance is always followed by the disposal it produces, so it earns
## nothing extra. Every free against is also a clanger: -3 in all.
## Every tackle is also a pressure act, so a tackle is 2 + 1 = 3 in all and
## pressure without a tackle (a rushed disposal, a forced turnover) is 1.
## Defenders rated up (director, 2026-11-10): every spoil is also a one
## percenter, so a spoil is 2 + 1 = 3 in all, the same as a tackle; an
## intercept (the ball won back off the opposition) is 1, before the disposal
## that follows it. Without them a defender's best games sat 39 below a
## forward's at the 90th percentile.
const RATING_POINTS := {
	"kicks": 2, "handballs": 1, "marks": 3, "tackles": 2, "pressure_acts": 1,
	"goals": 14, "behinds": 1, "hitouts": 1,
	"inside50": 4, "goal_assists": 2, "rebounds": 3, "one_percenters": 1,
	"spoils": 2, "intercepts": 1,
	"clangers": -2, "frees_for": 1, "frees_against": -1,
}


## A whole number, never below 0.
static func rating(st: Dictionary) -> int:
	var total := 0.0
	for k in RATING_POINTS:
		total += float(RATING_POINTS[k]) * float(st.get(k, 0.0))
	return maxi(0, int(round(total)))


## A match rating as shown: its whole number.
static func rating_text(r) -> String:
	return str(int(r))


## One player's match rating so far. The single place the Defensive forward
## block reads a rating from, so when Best players becomes coaches' votes
## this is the one line to swap.
static func match_rating(res: Dictionary, id: String) -> int:
	return rating((res.get("players", {}) as Dictionary).get(id, {}))


## How a Defensive forward is going against their loose defender, from the
## sim's own records: the contests between the two (MatchSim.roam_pairs), the
## roamer's intercepts and both match ratings. df_id "" is no Defensive
## forward: then the roamer's roaming contests against anyone stand in.
static func df_duel(res: Dictionary, df_id: String, roamer_id: String) -> Dictionary:
	var players: Dictionary = res.get("players", {})
	var pairs: Dictionary = res.get("roam_pairs", {})
	var out := {"df_id": df_id, "roamer_id": roamer_id,
			"roamer_intercepts": int(float((players.get(roamer_id, {}) as Dictionary).get("intercepts", 0.0))),
			"roamer_rating": match_rating(res, roamer_id),
			"df_rating": match_rating(res, df_id) if df_id != "" else -1,
			"contests": 0, "df_won": 0, "roamer_won": 0}
	if df_id != "":
		var rec: Array = pairs.get("%s|%s" % [roamer_id, df_id], [0, 0])
		out["contests"] = int(rec[0])
		out["roamer_won"] = int(rec[1])
		out["df_won"] = int(rec[0]) - int(rec[1])
	else:
		var st: Dictionary = players.get(roamer_id, {})
		out["contests"] = int(float(st.get("roam_wins", 0.0)) + float(st.get("roam_losses", 0.0)))
		out["roamer_won"] = int(float(st.get("roam_wins", 0.0)))
	return out


## The two lines under the ratings: [contests, intercepts]. Surnames given.
static func df_duel_lines(d: Dictionary, df_name: String, roamer_name: String) -> Array:
	var n := int(d["contests"])
	var contests: String
	if str(d["df_id"]) != "":
		contests = "No contests between them yet" if n == 0 else "%s won %d of their %d contests" % [df_name, int(d["df_won"]), n]
	else:
		contests = "" if n == 0 else "%s won %d of his %d roaming contests" % [roamer_name, int(d["roamer_won"]), n]
	var ic := int(d["roamer_intercepts"])
	return [contests, "%s: %d intercept%s" % [roamer_name, ic, "" if ic == 1 else "s"]]


## Every player of a side who took the field, best rated first:
## [{id, num, name, stats, rating}].
static func rated_players(res: Dictionary, side: int) -> Array:
	var roster: Array = res.get("roster", [[], []])
	var players: Dictionary = res.get("players", {})
	if roster.size() <= side:
		return []
	var out := []
	for p in roster[side]:
		var st: Dictionary = players.get(str(p["id"]), {})
		out.append({"id": str(p["id"]), "num": int(p.get("num", 0)),
				"name": GameDB.player_display_name_by_id(str(p["id"]), str(p.get("name", "Player"))),
				"role": str(p.get("list_role", p.get("role", ""))),
				"stats": st, "rating": rating(st)})
	out.sort_custom(func(a, b):
		if float(a["rating"]) != float(b["rating"]):
			return float(a["rating"]) > float(b["rating"])
		return int(float(a["stats"].get("disposals", 0.0))) > int(float(b["stats"].get("disposals", 0.0))))
	return out


## What a hit-out is worth to a coach picking his five. The match rating gives a
## tap 1, which leaves rucks on 6.9% of the coaches' votes; the AFL's poll 8.4%
## (2025-26). Coaches rate a ruck's tap work above the stat sheet, and this
## number puts their share there. Measured with brownlow_impl.
const COACHES_HITOUT_POINTS := 1.2


## The coaches' votes, as the AFL gives them: each coach names his five best
## players on the ground, from either side, 5-4-3-2-1, so a player can earn up
## to 10. Given once, at full time (the season's Coaches Award adds them up,
## Awards.tally_match). Read from this match's ratings, and from nothing
## the sim decides with: each coach's own taste for a player is a fixed small
## lean, the same all match, so the two coaches can differ on a close call.
## Returns {player id: votes}; a player on neither coach's five is absent.
static func coaches_votes(res: Dictionary, hitout_points := COACHES_HITOUT_POINTS) -> Dictionary:
	# Each player's id, stats and rating (rated_players without the names and
	# its sort: the coaches' own sort below orders them in full).
	var everyone := []
	var roster: Array = res.get("roster", [[], []])
	var players: Dictionary = res.get("players", {})
	for side in [0, 1]:
		if roster.size() <= side:
			continue
		for p in roster[side]:
			var st: Dictionary = players.get(str(p["id"]), {})
			everyone.append({"id": str(p["id"]), "stats": st, "rating": rating(st)})
	var votes := {}
	for coach in [0, 1]:
		var scored := []
		for r in everyone:
			var hitouts := float((r["stats"] as Dictionary).get("hitouts", 0.0))
			var seen := float(r["rating"]) - (float(RATING_POINTS["hitouts"]) - hitout_points) * hitouts
			if seen <= 0.0:
				continue
			var key := "%s|%s|%d|%s" % [res.get("home", ""), res.get("away", ""), coach, r["id"]]
			var lean := float(key.hash() % 1000) / 1000.0 - 0.5   # -0.5..0.5
			scored.append([str(r["id"]), seen * (1.0 + 0.12 * lean)])
		scored.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and str(a[0]) < str(b[0])))
		for i in range(mini(5, scored.size())):
			var id := str(scored[i][0])
			votes[id] = int(votes.get(id, 0)) + (5 - i)
	return votes


## Best so far at a break: the side's n best by match rating so far, in the
## same shape as standouts_by_votes with no votes (the coaches vote once, at
## full time, as the AFL's do): [{id, name, line, rating, inf, votes}].
static func best_so_far(res: Dictionary, side: int, n: int) -> Array:
	var out := []
	for r in rated_players(res, side).slice(0, n):
		out.append({"id": r["id"], "name": r["name"], "line": votes_line(r["stats"]),
				"rating": r["rating"], "inf": r["rating"], "votes": 0})
	return out


## The side's best by the coaches' votes, most votes first and the match
## rating breaking a tie, so the list reads as the ranking the votes make:
## [{id, name, line, rating, inf, votes}]. `line` is votes_line: his two
## best numbers. Players with no vote are left out; n caps the rows (a large
## n lists every player the coaches voted for).
static func standouts_by_votes(res: Dictionary, side: int, n: int, votes: Dictionary) -> Array:
	# Only players a coach voted for: a row with no vote is no row.
	var ranked := rated_players(res, side).filter(func(r): return votes.has(str(r["id"])))
	ranked.sort_custom(func(a, b):
		var va := int(votes.get(str(a["id"]), 0))
		var vb := int(votes.get(str(b["id"]), 0))
		if va != vb:
			return va > vb
		return float(a["rating"]) > float(b["rating"]))
	var out := []
	for r in ranked.slice(0, n):
		out.append({"id": r["id"], "name": r["name"], "line": votes_line(r["stats"]),
				"rating": r["rating"], "inf": r["rating"], "votes": int(votes.get(str(r["id"]), 0))})
	return out


## [stat key, singular, plural, a good game's count]. A player's best two are
## the two furthest above a good game, so a quiet 30 disposals does not hide
## 12 clearances.
const VOTE_STATS := [
	["goals", "goal", "goals", 2.0], ["disposals", "disposal", "disposals", 25.0],
	["marks", "mark", "marks", 8.0], ["tackles", "tackle", "tackles", 6.0],
	["clearances", "clearance", "clearances", 7.0], ["hitouts", "hit-out", "hit-outs", 25.0],
	["pressure_acts", "pressure act", "pressure acts", 20.0], ["spoils", "spoil", "spoils", 6.0],
	["intercepts", "intercept", "intercepts", 8.0], ["rebounds", "rebound 50", "rebound 50s", 6.0],
	["inside50", "inside 50", "inside 50s", 6.0]]


## A player's game as exactly his two best numbers, best first: "3 goals, 12
## disposals". One pattern for every row of the votes lists.
static func votes_line(st: Dictionary) -> String:
	var ranked := []
	for row in VOTE_STATS:
		var n := int(float(st.get(row[0], 0.0)))
		if n > 0:
			ranked.append([float(n) / float(row[3]), n, row[1] if n == 1 else row[2]])
	ranked.sort_custom(func(a, b): return a[0] > b[0])
	var bits := PackedStringArray()
	for r in ranked.slice(0, 2):
		bits.append("%d %s" % [r[1], r[2]])
	return ", ".join(bits)


## "7", or a dash for a player neither coach voted for.
static func votes_text(votes: Dictionary, id: String) -> String:
	return str(int(votes[id])) if votes.has(id) else "–"


## The few team numbers worth a glance at full time: [label, mine, theirs].
const KEY_STATS := [["disposals", "Disposals"], ["inside50", "Inside 50s"],
		["clearances", "Clearances"], ["pressure_rating", "Pressure rating"]]

## KEY_STATS for the match, each [label, yours, theirs] (the pressure rating worked out from both sides).
static func key_stats(res: Dictionary, my_side: int) -> Array:
	var team: Array = res.get("team", [{}, {}])
	var mine: Dictionary = team[my_side]
	var theirs: Dictionary = team[1 - my_side]
	var out := []
	for row in KEY_STATS:
		if str(row[0]) == "pressure_rating":
			out.append([str(row[1]), MatchSim.pressure_rating(mine, theirs),
					MatchSim.pressure_rating(theirs, mine)])
		else:
			out.append([str(row[1]), int(float(mine.get(row[0], 0.0))),
					int(float(theirs.get(row[0], 0.0)))])
	return out


# ---------------------------------------------------------------------------
# Key match-ups (Matchups): the named forward-50 contests, in counts a coach
# would quote. Every line is built from the contests the engine logged.
# ---------------------------------------------------------------------------
## Contests `fid` had: [contests, marked, goals], in quarter q (0 = the whole
## match) and against defender def_id ("" = anyone).
static func duel_tally(res: Dictionary, fid: String, q := 0, def_id := "") -> Array:
	var n := 0
	var won := 0
	var goals := 0
	for c in ((res.get("duels", {}) as Dictionary).get(fid, {}) as Dictionary).get("contests", []):
		if (q > 0 and int(c[0]) != q) or (def_id != "" and str(c[1]) != def_id):
			continue
		n += 1
		if bool(c[2]):
			won += 1
		if bool(c[3]):
			goals += 1
	return [n, won, goals]


## A player's display name by id ("" when unknown).
static func _pname(id: String) -> String:
	return GameDB.player_display_name_by_id(id, "")


## Each quarter in a line: "the first" to "the last".
const QUARTER_WORDS := {1: "the first", 2: "the second", 3: "the third", 4: "the last"}


## "Maynard is on Curnow. Curnow marked 4 of 6 in the first." At a break,
## for the quarter just played.
static func duel_quarter_line(res: Dictionary, fid: String, def_id: String, q: int) -> String:
	var t := duel_tally(res, fid, q)
	var f := _pname(fid)
	var who := matchup_line(f, _pname(def_id))
	var when := str(QUARTER_WORDS.get(q, "that quarter"))
	if int(t[0]) == 0:
		return "%s No contests in %s." % [who, when]
	return "%s %s marked %d of %d in %s." % [who, f, int(t[1]), int(t[0]), when]


## Who is on whom, both named: "Maynard is on Curnow." A defender who cannot
## be named is left out rather than leaving a gap in the line.
static func matchup_line(fwd_name: String, def_name: String) -> String:
	if def_name == "":
		return "Nobody is on %s." % fwd_name
	return "%s is on %s." % [def_name, fwd_name]


## The key match-ups at full time, one honest line each, theirs first:
## who had the better of whom, and - where you moved a defender - whether
## the contests changed. Quiet match-ups (fewer than MIN_DUELS) stay quiet.
## Note: the first two lines above describe duel_story() further down; the last one this constant (F-036).
const MIN_DUELS := 4
## How much the forward's share of contests won against his last defender must differ from his share against
## the first for the line to say it changed.
const CLEAR_EDGE := 0.25

## A roaming defender earns a full-time line only from real contests. No
## structural role is praised merely because it was selected.
static func interceptor_story(res: Dictionary, my_side: int) -> Array:
	var roster: Array = res.get("roster", [[], []])
	var players: Dictionary = res.get("players", {})
	var out := []
	for side in range(mini(2, roster.size())):
		var best := {}
		var best_wins := 0
		for p in roster[side]:
			var st: Dictionary = players.get(str(p.get("id", "")), {})
			var contests := int(st.get("roam_contests", 0))
			var wins := int(st.get("roam_wins", 0))
			if contests >= 3 and wins > best_wins:
				best = p
				best_wins = wins
		if best.is_empty():
			continue
		var st: Dictionary = players.get(str(best.get("id", "")), {})
		var contests := int(st.get("roam_contests", 0))
		var wins := int(st.get("roam_wins", 0))
		var losses := int(st.get("roam_losses", 0))
		var who := GameDB.player_display_name_by_id(str(best.get("id", "")), str(best.get("name", "Player")))
		var ours := side == my_side
		if wins >= 3 and wins > losses:
			out.append(("%s controlled the air as your spare: %d wins from %d roaming contests." if ours
					else "%s controlled the air as their spare: %d wins from %d roaming contests.") % [
					who, wins, contests])
		elif losses >= 3 and losses > wins:
			out.append(("%s was exposed when roaming: %d lost contests." if ours
					else "%s's roaming left space behind him: %d lost contests.") % [who, losses])
	return out


## The key match-ups at full time (see the lines above MIN_DUELS): their forwards (any you moved a defender onto
## first, then by most contests), then at most one of yours.
static func duel_story(res: Dictionary, my_side: int) -> Array:
	# Your changes first (the calls you made), then their key forwards by
	# how many contests they had, then at most one of your own forwards.
	var moved := {}
	for ch in res.get("duel_changes", []):
		if int(ch.get("side", -1)) == my_side:
			moved[str(ch["fwd"])] = true
	var theirs := []
	var ours := []
	var duels: Dictionary = res.get("duels", {})
	for fid in duels:
		var d: Dictionary = duels[fid]
		var all := duel_tally(res, str(fid))
		if int(all[0]) < MIN_DUELS:
			continue
		var line := _duel_line(res, str(fid), int(d.get("side", 0)) != my_side, my_side)
		if line == "":
			continue
		var row := [0 if moved.has(str(fid)) else 1, -int(all[0]), line]
		if int(d.get("side", 0)) != my_side:
			theirs.append(row)
		else:
			ours.append(row)
	theirs.sort()
	ours.sort()
	var out := []
	for r in theirs:
		out.append(r[2])
	if not ours.is_empty():
		out.append(ours[0][2])
	return out


## Forward fid's full-time line: when he met two or more defenders, how the first and the last went; otherwise who
## won it over the match (duel_verdict).
static func _duel_line(res: Dictionary, fid: String, theirs: bool, my_side: int) -> String:
	var fname := _pname(fid)
	# The defenders he met, in the order he met them.
	var order := []
	for c in ((res.get("duels", {}) as Dictionary).get(fid, {}) as Dictionary).get("contests", []):
		if not order.has(str(c[1])):
			order.append(str(c[1]))
	var goals := int(duel_tally(res, fid)[2])
	var kicked := "" if goals == 0 else (", and kicked %d %s from them" % [goals, "goal" if goals == 1 else "goals"])
	if order.size() >= 2:
		# Told in order - who had the better of it first, and after the
		# change - so it never reads as if what was said live was wrong.
		var first := str(order[0])
		var last := str(order[order.size() - 1])
		var a := duel_tally(res, fid, 0, first)
		var b := duel_tally(res, fid, 0, last)
		# "The move" only when a side made one; otherwise the other man just
		# took him (a rotation, an injury).
		var after := "after the move" if _moved_onto(res, fid, last) else "once he took over"
		if int(a[0]) < 3 or int(b[0]) < 3:
			return "%s won %d of %d contests; too few after %s took him to tell." % [
					fname, int(a[1]) + int(b[1]), int(a[0]) + int(b[0]), _pname(last)]
		var ra := float(a[1]) / float(a[0])
		var rb := float(b[1]) / float(b[0])
		var early := "%s had the better of %s early (%d of %d)" % [fname, _pname(first), int(a[1]), int(a[0])] \
				if ra >= 0.5 else "%s held %s early (%d of %d)" % [_pname(first), fname, int(a[1]), int(a[0])]
		if rb <= ra - CLEAR_EDGE and rb <= 0.40:
			return "%s; %s held him %s (%d of %d)." % [early, _pname(last), after, int(b[1]), int(b[0])]
		if rb >= ra + CLEAR_EDGE:
			return "%s; he got on top of %s %s too (%d of %d)." % [early, _pname(last), after, int(b[1]), int(b[0])]
		return "%s; much the same on %s %s (%d of %d)." % [early, _pname(last), after, int(b[1]), int(b[0])]
	var t := duel_tally(res, fid)
	var dname := _pname(str(order[0])) if not order.is_empty() else "his man"
	# A quarter where he was on top of this man (what the live call said):
	# the full-time line keeps that part of the story.
	var hot_q := _on_top_quarter(res, fid, str(order[0]) if not order.is_empty() else "")
	var verdict := duel_verdict(int(t[1]), int(t[0]))
	if verdict > 0:
		return "%s beat %s in the air: %d marks from %d contests%s." % [fname, dname, int(t[1]), int(t[0]), kicked]
	if verdict < 0:
		if hot_q > 0:
			return "%s got on top of %s in %s, but %s held him over the match: %d marks from %d contests%s." % [
					fname, dname, str(QUARTER_WORDS.get(hot_q, "one quarter")), dname, int(t[1]), int(t[0]), kicked]
		return "%s held %s: %d marks from %d contests." % [dname, fname, int(t[1]), int(t[0])]
	return "An even battle, %s and %s: %d marks from %d contests%s." % [fname, dname, int(t[1]), int(t[0]), kicked]


## Who won a key match-up over a whole match, from the forward's marks in
## `n` contests: 1 he beat his man, -1 his man held him, 0 an even battle.
## A side needs two-thirds of the contests and two more than the other to
## win it. Four or five contests is a small sample: on a straight 60/40 cut,
## two evenly matched men produced a winner nearly three times in four, and
## a slight aerial edge read as a forward who "beat" his man most weeks.
static func duel_verdict(won: int, n: int) -> int:
	var lost := n - won
	if won - lost >= 2 and won * 3 >= n * 2:
		return 1
	if lost - won >= 2 and won * 3 <= n:
		return -1
	return 0


## Whether a side actually moved `def_id` onto `fid` (a recorded change,
## not a rotation or an injury).
static func _moved_onto(res: Dictionary, fid: String, def_id: String) -> bool:
	for ch in res.get("duel_changes", []):
		if str(ch.get("fwd", "")) == fid and str(ch.get("def", "")) == def_id:
			return true
	return false


## The first quarter in which `fid` won three or more contests against
## `def_id` - the threshold the live "getting on top" call uses. 0 if none.
static func _on_top_quarter(res: Dictionary, fid: String, def_id: String) -> int:
	var wins := {}
	for c in ((res.get("duels", {}) as Dictionary).get(fid, {}) as Dictionary).get("contests", []):
		if str(c[1]) == def_id and bool(c[2]):
			wins[int(c[0])] = int(wins.get(int(c[0]), 0)) + 1
	for q in [1, 2, 3, 4, 5]:
		if int(wins.get(q, 0)) >= 3:
			return q
	return 0



## The battle in the feed, rarely: the first contest after a defender goes
## to him, or a third contest in a row to the same man. At most MAX_DUEL_LINES a
## quarter, and not twice on one forward inside DUEL_LINE_GAP minutes (a
## change always shows). `mem` is the caller's memory for the match. ""
## when the contest is not worth a line; quiet games stay quiet.
## Note: the lines above describe duel_feed_line() below, not this constant (F-035).
const MAX_DUEL_LINES := 2
## The fewest minutes between two lines on one forward (a change of defender always shows).
const DUEL_LINE_GAP := 6

## The battle in the feed for event ev (see the lines above MAX_DUEL_LINES); "" when it is not worth a line.
static func duel_feed_line(mem: Dictionary, ev: Dictionary) -> String:
	if not ev.has("duel"):
		return ""
	var d: Dictionary = ev["duel"]
	var fid := str(d["fwd"])
	var did := str(d["def"])
	var fwd_won := str(d["won"]) == "fwd"
	var q := int(ev.get("q", 1))
	var mins := int(ev.get("min", 0))
	var seen_all: Dictionary = mem.get("seen", {})
	var seen: Dictionary = seen_all.get(fid, {})
	var changed := not seen.is_empty() and str(seen.get("def", "")) != did
	var streak := 1
	if not changed and str(seen.get("def", "")) == did and bool(seen.get("fwd_won", false)) == fwd_won:
		streak = int(seen.get("streak", 0)) + 1
	var f := _pname(fid)
	var dn := _pname(did)
	var text := ""
	if changed:
		text = ("%s beats %s in the air at the first contest." % [f, dn]) if fwd_won \
				else ("%s gets across %s at the first contest." % [dn, f])
	elif streak == 3:
		text = ("%s is getting on top of %s in the air." % [f, dn]) if fwd_won \
				else ("%s has had the better of %s again." % [dn, f])
	var last_min := int(seen.get("last_min", -99))
	seen_all[fid] = {"def": did, "streak": streak, "fwd_won": fwd_won, "last_min": last_min}
	mem["seen"] = seen_all
	var per_q: Dictionary = mem.get("per_q", {})
	if text == "" or int(per_q.get(q, 0)) >= MAX_DUEL_LINES:
		return ""
	if not changed and mins - last_min < DUEL_LINE_GAP:
		return ""
	seen_all[fid]["last_min"] = mins
	per_q[q] = int(per_q.get(q, 0)) + 1
	mem["per_q"] = per_q
	return text


## The match's other turning points in the feed, from the log: a player going
## off hurt (always), a first AFL goal for one of yours (always, once a player),
## a Big-game player's goal when he lifts (once a side), a goal from an
## intercept that takes or levels the
## lead, and a missed set shot in a close last quarter. At most one of each
## and MAX_STORY_LINES of them a quarter, so quiet games stay quiet. "" to
## leave it to the oval.
## Note: the lines above describe story_feed_line() below, not this constant (F-035).
const MAX_STORY_LINES := 2
## The closest margin (points) a missed set shot or a loss counts as close.
const CLOSE_MISS := 6

## The match's other turning points in the feed for event ev (see the lines above MAX_STORY_LINES); "" for none.
static func story_feed_line(mem: Dictionary, ev: Dictionary) -> String:
	var kind := str(ev.get("kind", ""))
	var who := str(ev.get("name", ""))
	var club := GameDB.club_short(str(ev.get("club", "")))
	if kind == "injury":
		var on := str(ev.get("on", ""))
		var hurt := "%s (%s) is hurt and won't return" % [who, club]
		var sub_word := {"medical": "the medical sub, ", "substitute": "the substitute, "}
		var as_sub := str(sub_word.get(str(ev.get("on_sub", "")), ""))
		if on != "" and as_sub != "":
			return "%s: %s%s, comes on." % [hurt, as_sub, _pname(on)]
		if on != "":
			return "%s: %s comes on." % [hurt, _pname(on)]
		return hurt + "."
	# A first AFL goal for one of yours. mem["first_goal"] holds the ids it would
	# be a first for (GameState.first_goal_candidates), so it is never said of
	# the other side, and each is said once.
	if kind == "goal" and who != "":
		var firsts: Dictionary = mem.get("first_goal", {})
		var kicker := str(ev.get("player_id", ""))
		if kicker != "" and firsts.has(kicker):
			firsts.erase(kicker)
			return "First AFL goal for %s." % who
	var text := ""
	var side := int(ev.get("side", 0))
	var score: Array = ev.get("score", [0, 0])
	var line_kind := ""
	# A leader's goal in the last quarter, or a Big Game player's in a big
	# game: once a match for each side.
	if kind == "goal" and str(ev.get("trait", "")) in ["leadership", "big_game"] and not mem.has("big|%d" % side):
		mem["big|%d" % side] = true
		return ("%s lives for the big stage." if str(ev["trait"]) == "big_game" else "%s lifts when it matters.") % who
	# A goal from an intercept that takes the lead or levels it.
	if kind == "goal" and ev.has("from_id") and str(ev["from_id"]) != str(ev.get("player_id", "")):
		var before := int(score[side]) - 6
		if int(score[side]) >= int(score[1 - side]) and before <= int(score[1 - side]):
			text = "From %s's intercept." % _pname(str(ev["from_id"]))
			line_kind = "intercept"
	elif kind == "behind" and bool(ev.get("set", false)) and int(ev.get("q", 1)) >= 4 and who != "":
		var gap := int(score[1 - side]) - int(score[side])
		if gap >= 0 and gap <= CLOSE_MISS:
			text = "%s misses a set shot: %s." % [who,
					"scores level" if gap == 0 else "%s still %d down" % [club, gap]]
			line_kind = "miss"
	if text == "":
		return ""
	var q := int(ev.get("q", 1))
	var per_q: Dictionary = mem.get("story_q", {})
	var key := "%d|%s" % [q, line_kind]
	if int(per_q.get(q, 0)) >= MAX_STORY_LINES or per_q.has(key):
		return ""
	per_q[q] = int(per_q.get(q, 0)) + 1
	per_q[key] = true
	mem["story_q"] = per_q
	return text


## A career high for one of yours in the feed (CareerHighs, row 121).
## mem["career_high"] holds {id: {stat: best}} for the players whose record
## holds every game (GameState.career_high_candidates), so it is never said of
## the other side. Goals are said at the goal that passes his best; disposals,
## marks and tackles at the break where the quarter's count has passed it
## (`res` is the match so far: its quarter_teams). Each stat once a player a
## match, one line a player an event, at most MAX_HIGH_LINES a quarter. A
## count said before the last siren, or at it when a level final goes to extra
## time (`extra_time`), may still grow: "and counting".
## Note: the lines above describe career_high_lines() below, not this constant (F-035).
const MAX_HIGH_LINES := 2

## The career-high lines event ev brings for your players (see the lines above MAX_HIGH_LINES).
static func career_high_lines(mem: Dictionary, ev: Dictionary, res: Dictionary,
		extra_time := false) -> Array:
	var out := []
	var cands: Dictionary = mem.get("career_high", {})
	if cands.is_empty():
		return out
	var kind := str(ev.get("kind", ""))
	var q := int(ev.get("q", 1))
	var per_q: Dictionary = mem.get("high_q", {})
	var room := func() -> bool:
		return int(per_q.get(q, 0)) < MAX_HIGH_LINES
	var said := func(id: String, stat: String, text: String) -> void:
		(cands[id] as Dictionary).erase(stat)
		per_q[q] = int(per_q.get(q, 0)) + 1
		mem["high_q"] = per_q
		out.append(text)
	if kind == "goal":
		var id := str(ev.get("player_id", ""))
		if id == "" or str(ev.get("name", "")) == "" or not cands.has(id) or not (cands[id] as Dictionary).has("goals"):
			return out
		var kicked: Dictionary = mem.get("high_goals", {})
		kicked[id] = int(kicked.get(id, 0)) + 1
		mem["high_goals"] = kicked
		var n := int(kicked[id])
		if n > int(cands[id]["goals"]) and n >= int(CareerHighs.FLOORS["goals"]) and room.call():
			said.call(id, "goals", CareerHighs.feed_line(str(ev.get("name", "")), "goals", n))
		return out
	if kind != "quarter":
		return out
	var players := {}
	for snap in res.get("quarter_teams", []):
		if int((snap as Dictionary).get("quarter", 0)) == q:
			players = (snap as Dictionary).get("players", {})
	if players.is_empty():
		return out
	for id in cands.keys():
		var st: Dictionary = players.get(id, {})
		var who := _pname(id)
		if who == "":
			continue
		for stat in ["disposals", "marks", "tackles"]:
			if not (cands[id] as Dictionary).has(stat):
				continue
			var n := int(float(st.get(stat, 0)))
			if n > int(cands[id][stat]) and n >= int(CareerHighs.FLOORS[stat]):
				if room.call():
					said.call(id, stat, CareerHighs.feed_line(who, stat, n, q < 4 or extra_time))
				break
	return out


## The moments a match turned on, from the log, as sentences: the score
## that put the winners in front for good (when they had been behind or
## level after the first quarter), a star who went off hurt before the last
## quarter, and your missed set shot late in a close loss. [] for a match
## that never turned.
static func turning_points(res: Dictionary, my_side: int, skip_kicker := "") -> Array:
	return turning_point_items(res, my_side, skip_kicker).map(func(it): return str(it["text"]))


## turning_points, each tagged with its fact: "turn:lead" (with the winners'
## "side" and the "q" they went in front for good), "turn:injury", "turn:miss".
static func turning_point_items(res: Dictionary, my_side: int, skip_kicker := "") -> Array:
	var out := []
	var events: Array = res.get("events", [])
	var codes := [str(res.get("home", "")), str(res.get("away", ""))]
	var score: Array = res.get("score", [0, 0])
	var winner := -1 if int(score[0]) == int(score[1]) else (0 if int(score[0]) > int(score[1]) else 1)
	if winner >= 0:
		var took: Dictionary = {}
		var was_ahead := false
		for ev in events:
			var kind := str(ev.get("kind", ""))
			if kind != "goal" and kind != "behind":
				continue
			var sc: Array = ev.get("score", [0, 0])
			var ahead := int(sc[winner]) > int(sc[1 - winner])
			if ahead and not was_ahead:
				took = ev
			was_ahead = ahead
		if not took.is_empty() and int(took.get("q", 1)) >= 2 and int(took.get("q", 1)) <= 4 \
				and str(took.get("name", "")) != "" and (skip_kicker == "" or str(took.get("player_id", "")) != skip_kicker):
			out.append({"fact": "turn:lead", "side": winner, "q": int(took.get("q", 1)),
					"text": "%s's %s %s put %s in front for good." % [str(took["name"]), str(took["kind"]),
					_when(took), GameDB.club_name(codes[winner])]})
	var overall := {}
	for side in range(2):
		for r in (res.get("roster", [[], []]) as Array)[side]:
			overall[str(r["id"])] = int(r.get("overall", 0))
	for inj in res.get("injuries", []):
		if int(inj.get("q", 4)) >= 4 or int(overall.get(str(inj["id"]), 0)) < MatchSim.STAR_OVR:
			continue
		var whose := "You" if int(inj["side"]) == my_side else GameDB.club_name(codes[int(inj["side"])])
		out.append({"fact": "turn:injury", "text": "%s lost %s to %s in the %s quarter." % [whose, _pname(str(inj["id"])),
				Injuries.wording(str(inj.get("kind", "injury"))), QUARTER_NAMES[int(inj["q"]) - 1]]})
		break
	if winner != my_side and absi(int(score[0]) - int(score[1])) <= CLOSE_MISS:
		for ev in events:
			if str(ev.get("kind", "")) == "behind" and int(ev.get("side", -1)) == my_side \
					and bool(ev.get("set", false)) and int(ev.get("q", 1)) == 4 \
					and int(ev.get("min", 0)) - 90 >= 20 and str(ev.get("name", "")) != "":
				out.append({"fact": "turn:miss", "text": "%s missed a set shot late in the last quarter." % str(ev["name"])})
				break
	return out


## "12 minutes into the last quarter", "early in the second quarter".
static func _when(ev: Dictionary) -> String:
	var q := int(ev.get("q", 1))
	if q > 4:
		return "in extra time"
	var m := EraFootball.clock_minutes(int(ev.get("min", 0)) - (q - 1) * 30, GameState.season_year)
	var qn: String = QUARTER_NAMES[mini(q - 1, 4)]
	if m <= 3:
		return "early in the %s quarter" % qn
	return "%d minutes into the %s quarter" % [m, qn]


## What each synergy you had switched on is about, from this match: the
## stat it shows up in, yours against theirs, as "What your calls did" does for
## calls. Facts only - no claim of what the synergy itself was worth.
static func synergy_lines(res: Dictionary, my_side: int) -> Array:
	var out := []
	var opp := 1 - my_side
	var syn: Array = (res.get("synergies", [[], []]) as Array)[my_side]
	var team: Array = res.get("team", [{}, {}])
	var me: Dictionary = team[my_side]
	var them: Dictionary = team[opp]
	var goals: Array = res.get("goals", [0, 0])
	for key in syn:
		var fact := ""
		match str(key):
			"engine_room":
				fact = "clearances %d to %d." % [int(me.get("clearances", 0)), int(them.get("clearances", 0))]
			"tall_small":
				fact = "%s goals from %d inside 50s." % [str(goals[my_side]), int(me.get("inside50", 0))]
			"intercept_wall":
				fact = "they kicked %s goals from %d inside 50s." % [str(goals[opp]), int(them.get("inside50", 0))]
			"lockdown_unit":
				fact = "a pressure rating of %d to %d." % [MatchSim.pressure_rating(me, them), MatchSim.pressure_rating(them, me)]
			"supply_line":
				fact = "%d inside 50s to %d." % [int(me.get("inside50", 0)), int(them.get("inside50", 0))]
			"running_machine":
				var legs: Array = res.get("q4_legs", [])
				if legs.size() == 2:
					fact = "last-quarter legs %d to %d (out of 100)." % [roundi(float(legs[my_side])), roundi(float(legs[opp]))]
		if fact != "":
			out.append("%s%s: %s" % [Traits.label(str(key)), _synergy_time(res, my_side, str(key)), fact])
	return out


## A synergy on for only part of the match says so (synergies follow the 18 on
## the ground): "" when on all match or the share isn't known.
static func _synergy_time(res: Dictionary, side: int, key: String) -> String:
	var shares: Array = res.get("synergy_share", [])
	if shares.size() != 2 or not (shares[side] as Dictionary).has(key):
		return ""
	var sh := float(shares[side][key])
	if sh >= 0.95:
		return ""
	if sh >= 0.6:
		return " (on for most of the match)"
	if sh >= 0.35:
		return " (on for about half the match)"
	return " (on for part of the match)"


## The standing calls the quarter just played broke, for the break's
## attention pulse (director, 2026-10-11: only what genuinely needs the
## coach): the tag the match ended, or your play-through player, loose
## defender or defensive forward gone off hurt. Picker node names. `injuries`
## is the match's injury log, `last` the calls made at the last break.
static func broken_calls(res: Dictionary, injuries: Array, my_side: int, q: int, last: Dictionary) -> Array:
	var out := []
	if q <= 1:
		return out
	if not tag_drop_lines(res, my_side, q - 1).is_empty():
		out.append("TagPicker")
	var hurt := {}
	for inj in injuries:
		if int(inj.get("side", -1)) == my_side and int(inj.get("q", 0)) == q - 1:
			hurt[str(inj.get("id", ""))] = true
	for key in ["interceptor_id", "spare_minder_id"]:
		var id := str(last.get(key, ""))
		if id != "" and hurt.has(id) and not out.has("DefenceSetupPicker"):
			out.append("DefenceSetupPicker")
	# A play-through pick hurt in the quarter: that picker.
	for slot in FOCUS_ORDER:
		var id := str(last.get(slot, ""))
		if id != "" and hurt.has(id):
			out.append("FocusPicker_" + slot)
	return out
