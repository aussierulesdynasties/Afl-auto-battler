class_name RelationsView
extends RefCounted
## What the profile and Team selection read about a player's relationships
## (relationship overhaul, Phase 1 UI): his opinion of you and what it is made
## of, his temperament, his bonds and rivalries, your promises to him, and what
## leaving him out this week would cost. Read-only: nothing here changes a save.
##
## It reads the live systems (Opinion, Temperament, Bonds through GameState,
## Promises) directly, so every number is the one the game will apply: a
## drop's mark sized by his temperament, each mate's move sized by the tie and
## by that man's own temperament (GameState.bond_fallout_moves).

## A player rated this or more is "one of our best" when left out (the line
## GameState uses for the morale sting and the Opinion mark).
const STAR_OVR := 84


## His opinion of you: {"shown": 0..100, "marks": [{"text", "points", "weeks"}]
## (what fades, biggest first; weeks -1 when it stays), "reasons": [String]
## (what he remembers, newest first)}.
static func opinion(rel: Dictionary, id: String) -> Dictionary:
	var key := Opinion.player_key(id)
	var out := {"shown": Opinion.opinion(Opinion.value(rel, key)), "marks": [], "reasons": []}
	for b in Opinion.breakdown(rel, key):
		out["marks"].append({"text": Opinion.mark_text(b), "points": int(b.get("points", 0)),
				"weeks": int(b.get("weeks", -1))})
	for r in Opinion.reasons(rel, key):
		out["reasons"].append(Opinion.reason_text(r))
	return out


## His temperament: [{"key", "label", "text", "reactions": [String]}], one or
## two of them, or [] before temperaments exist.
static func temperaments(p: Dictionary) -> Array:
	var react := {}
	for r in Temperament.reactions(p):
		var k := str(r.get("key", ""))
		if not react.has(k):
			react[k] = []
		if str(r.get("text", "")) != "":
			react[k].append(str(r["text"]))
	var out := []
	for k in Temperament.of(p):
		out.append({"key": str(k), "label": Temperament.label(str(k)), "text": Temperament.describe(str(k)),
				"reactions": react.get(str(k), [])})
	return out


## His bonds, strongest first: [{"id", "kind", "label", "name", "club"}].
static func bonds(gs: Object, id: String) -> Array:
	if gs == null or not gs.has_method("bond_ties"):
		return []
	var out := []
	for t in (gs.call("bond_ties", id) as Array):
		var other := str(t.get("id", ""))
		var op = GameDB.player_by_id(other)
		if op == null:
			continue
		var best := str(t.get("kind", "")) == "mate" and MateMoves.best_mate(gs.get("bonds"), id) == other
		out.append({"id": other, "kind": str(t.get("kind", "")), "label": "Best mate" if best else str(t.get("label", "")),
				"what": str(t.get("what", "")),
				"name": GameDB.player_display_name(op), "club": str((op as Dictionary).get("club", ""))})
	return out


## Your word to him, in football words: [String].
static func promises(gs: Object, id: String) -> Array:
	if gs == null:
		return []
	var out := []
	for pr in Promises.of(gs, id):
		if str(pr.get("text", "")) != "":
			out.append(str(pr["text"]))
	return out


## The group of unhappy players he stands with at your club, in words, or ""
## (Factions.gd): who they are, how many, who leads them and what they want.
static func faction(gs: Object, id: String) -> String:
	if gs == null or not ("factions" in gs):
		return ""
	return Factions.profile_line(gs, str(gs.get("my_club")), id, func(pid: String) -> String:
		var q = GameDB.player_by_id(pid)
		return GameDB.player_display_name(q) if q != null else "a teammate")


## What he wants from his season (Ambitions.gd), for his profile:
## {"label", "want", "status", "state"} or {} for none.
static func ambition(gs: Object, p: Dictionary) -> Dictionary:
	if gs == null or gs.get("season") == null:
		return {}
	var season = gs.get("season")
	var left := maxi(0, int(season.regular_rounds()) - int(season.round_index))
	return Ambitions.profile(p, int(gs.get("season_year")), left)


## Your standing as senior coach, live: {"respect", "authority"} out of 100,
## or {} with no game to read.
static func standing(gs: Object) -> Dictionary:
	if gs == null:
		return {}
	var st: Dictionary = Promises.standing(gs)
	return {"respect": int(st.get("respect", Promises.START)), "authority": int(st.get("authority", Promises.START))}


## What leaving a fit player out this week would cost, without doing it:
## {"opinion": his change from being left out, "promise": his change from a
## broken promise, "broken": [promise texts], "fallout": [{"id", "name",
## "opinion", "why"}], "respect", "authority" (the moves), "standing" (now),
## "turns": {cause: the odds it changes him}}.
## Each number is what the round will apply (GameState._opinion_after_round).
static func drop_preview(gs: Object, p: Dictionary, rel: Dictionary, final := false) -> Dictionary:
	var id := str(p.get("id", ""))
	var out := {"opinion": 0, "promise": 0, "broken": [], "fallout": [], "respect": 0, "authority": 0,
			"standing": standing(gs), "turns": {}}
	var mark := Opinion.drop_mark(int(Rating.ovr(p, 0)), final, STAR_OVR)
	out["opinion"] = Opinion.preview(rel, Opinion.player_key(id), mark,
			Temperament.scale(p, "dropped") * (GreatNumbers.heavy(p, int(gs.season_year)) if gs != null else 1.0))
	if gs == null:
		return out
	var pd: Dictionary = Promises.preview_drop(gs, id)
	out["promise"] = int(pd.get("opinion", 0))
	out["broken"] = (pd.get("broken", []) as Array).duplicate()
	out["respect"] = int(pd.get("respect", 0))
	out["authority"] = int(pd.get("authority", 0))
	# What it could make of him: the odds the round rolls (TemperTurns).
	for cause in (["word"] if not (out["broken"] as Array).is_empty() else []) + (["final"] if final else []):
		var risk := TemperTurns.risk_line(gs, p, cause)
		if risk != "":
			out["turns"][cause] = risk
	if gs.has_method("bond_fallout_moves"):
		# Each one named as what he is to the man left out ("his brother").
		var what := {}
		for b in bonds(gs, id):
			what[str(b["id"])] = str(b["what"]) if str(b["what"]) != "" else str(b["label"]).to_lower()
		for f in (gs.call("bond_fallout_moves", id, "drop") as Array):
			var op = GameDB.player_by_id(str(f.get("id", "")))
			if op == null or int(f.get("opinion", 0)) == 0:
				continue
			out["fallout"].append({"id": str(f["id"]), "name": GameDB.player_display_name(op), "what": str(what.get(str(f["id"]), "")),
					"opinion": int(f["opinion"]), "why": str(f.get("why", ""))})
	return out


# ---------------------------------------------------------------------------
# The Inner Circle (InnerCircleScene): the whole club at once
# ---------------------------------------------------------------------------

## The order ties are listed in, and each kind's heading.
const TIE_HEADS := {"family": "Family", "ally": "Leadership allies", "mentor": "Mentors", "mate": "Close mates",
		"feud": "Bitter rivals", "rival": "Rivals for a spot"}


## Your groups of unhappy players: [{"k", "label", "state", "word" (where it stands, short),
## "ids", "leader", "want" (what they ask for, "" until they ask), "next" (what comes next)}].
static func groups(gs: Object) -> Array:
	if gs == null or not ("factions" in gs):
		return []
	var out := []
	for f in Factions.of_club(gs, str(gs.get("my_club"))):
		var e := Factions.kind_cfg(str(f["k"]))
		var state := str(f["state"])
		var word: String = {"demanding": "Want an answer", "ultimatum": "Final word"}.get(state, "Talking")
		if state == "demanding" and bool(f.get("refused", false)):
			word = "Knocked back"
		out.append({"k": str(f["k"]), "label": str(e.get("label", "")), "state": state, "word": word,
				"ids": (f["members"] as Array).duplicate(), "leader": str(f["leader"]),
				"want": "" if state == "forming" else "They want %s." % str(e.get("demand", "")),
				"next": _final_word(gs, f) if state == "ultimatum" else _pressure(f)})
	return out


## How hard a group pushes, and what it does when that reaches its next step.
static func _pressure(f: Dictionary) -> String:
	var forming := str(f["state"]) == "forming"
	var at := Factions.num("demand_at" if forming else "ultimatum_at")
	var now := int(f["pressure"])
	var head := "Pressure %d out of 100. " % now
	# Knocking a group back adds pressure at once; it speaks after the next round.
	if now >= at:
		return head + ("They are about to ask for something." if forming else "Their final word is close.")
	return head + ("At %d they ask for something." if forming else "At %d they give their final word.") % at


## How long a group's final word stands, and what the club loses when nobody answers it. The season's
## end breaks it up whatever is left, and a man on his first contract never asks out (row 225).
static func _final_word(gs: Object, f: Dictionary) -> String:
	var season = gs.get("season")
	var left := maxi(1, Factions.num("ultimatum_rounds") - (int(gs.call("story_week")) - int(f.get("ult", 0))))
	var leader := NameLink.find(str(f["leader"]))
	var then := "they give up on you."
	if not leader.is_empty() and not TradeRequests.first_contract(leader, int(gs.get("season_year"))):
		then = "%s asks to be traded." % GameDB.player_display_name(leader)
	if season != null and season.is_season_over():
		return "The season is over, so " + then
	var rounds := "1 round" if left == 1 else "%d rounds" % left
	if season != null and int(season.round_index) >= int(season.regular_rounds()):
		return "%s to answer, or until the season ends. Then %s" % [rounds, then]
	return "%s to answer. Then %s" % [rounds, then]


## Your players with something to say: an ambition this season, or an opinion of you that has gone
## well past level either way. The lowest opinion first, then the best player: {"rows": [{"p",
## "opinion", "word" (the opinion in words, "" near level), "why" (what moved it most, "" near
## level), "want" (his ambition, {} for none)}], "rest": how many are left out, "low", "high": the
## opinions they sit between}.
static func players(gs: Object) -> Dictionary:
	var rows := []
	var out := {"rows": rows, "rest": 0, "low": 100, "high": 0}
	if gs == null:
		return out
	for p in (gs.get("my_list") as Array):
		var key := Opinion.player_key(str(p["id"]))
		var trust := Opinion.value(gs.get("relations"), key)
		var shown := Opinion.opinion(trust)
		var want := ambition(gs, p)
		var word := ""
		for b in Opinion.BANDS:
			if str(b[1]) == Opinion.band(trust):
				word = str(b[2])
		if want.is_empty() and word == "":
			out["rest"] = int(out["rest"]) + 1
			out["low"] = mini(int(out["low"]), shown)
			out["high"] = maxi(int(out["high"]), shown)
			continue
		rows.append({"p": p, "opinion": shown, "word": word, "why": "" if word == "" else why(gs.get("relations"), key),
				"want": want})
	rows.sort_custom(func(a, b):
		if int(a["opinion"]) != int(b["opinion"]):
			return int(a["opinion"]) < int(b["opinion"])
		var x := int(Rating.ovr(a["p"], 0))
		var y := int(Rating.ovr(b["p"], 0))
		return x > y if x != y else str(a["p"]["id"]) < str(b["p"]["id"]))
	return out


## What moved someone's opinion of you most, and how many other things did ("You went against the
## advice: -4, and 5 more."), or "" with nothing on it now. How long each lasts is on the profile.
static func why(rel: Dictionary, key: String) -> String:
	var marks := Opinion.breakdown(rel, key)
	if marks.is_empty():
		return ""
	var more := "" if marks.size() == 1 else ", and %d more" % (marks.size() - 1)
	return "%s: %+d%s." % [str(marks[0]["why"]), int(marks[0]["points"]), more]


## The ties between two of your own players, each pair once, by kind in TIE_HEADS' order:
## [{"kind", "head", "pairs": [[id, id, "" or what the second is to the first ("brother")]]}]. A
## mentor stands before the man he looks after.
static func club_ties(gs: Object) -> Array:
	if gs == null or not gs.has_method("bond_ties"):
		return []
	var mine := {}
	for p in (gs.get("my_list") as Array):
		mine[str(p["id"])] = true
	var by_kind := {}
	var seen := {}
	for id: String in mine:
		for t in (gs.call("bond_ties", id) as Array):
			var other := str(t["id"])
			var key := "|".join([id, other] if id < other else [other, id])
			if not mine.has(other) or seen.has(key):
				continue
			seen[key] = true
			var kind := str(t["kind"])
			var pair := [id, other, str(t["rel"]) if kind == "family" else ""]
			if kind == "mentor":
				pair = [other, id, ""]
			if kind == "protege":
				kind = "mentor"
			by_kind[kind] = by_kind.get(kind, []) + [pair]
	var out := []
	for k in TIE_HEADS:
		if by_kind.has(k):
			out.append({"kind": k, "head": str(TIE_HEADS[k]), "pairs": by_kind[k]})
	return out
