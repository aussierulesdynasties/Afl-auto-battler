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
		out.append({"id": other, "kind": str(t.get("kind", "")), "label": str(t.get("label", "")),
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
## "opinion", "why"}], "respect", "authority" (the moves), "standing" (now)}.
## Each number is what the round will apply (GameState._opinion_after_round).
static func drop_preview(gs: Object, p: Dictionary, rel: Dictionary, final := false) -> Dictionary:
	var id := str(p.get("id", ""))
	var out := {"opinion": 0, "promise": 0, "broken": [], "fallout": [], "respect": 0, "authority": 0,
			"standing": standing(gs)}
	var mark := Opinion.drop_mark(int(Rating.ovr(p, 0)), final, STAR_OVR)
	out["opinion"] = Opinion.preview(rel, Opinion.player_key(id), mark, Temperament.scale(p, "dropped"))
	if gs == null:
		return out
	var pd: Dictionary = Promises.preview_drop(gs, id)
	out["promise"] = int(pd.get("opinion", 0))
	out["broken"] = (pd.get("broken", []) as Array).duplicate()
	out["respect"] = int(pd.get("respect", 0))
	out["authority"] = int(pd.get("authority", 0))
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
		"rival": "Rivals for a spot"}


## Your groups of unhappy players: [{"k", "label", "state", "word" (where it stands, short),
## "ids", "leader", "want" (what they ask for, "" until they ask), "next" (what comes next)}].
static func groups(gs: Object) -> Array:
	if gs == null or not ("factions" in gs):
		return []
	var out := []
	for f in Factions.of_club(gs, str(gs.get("my_club"))):
		var e := Factions.kind_cfg(str(f["k"]))
		var state := str(f["state"])
		var word := "Talking"
		var next := "Pressure %d out of 100. At %d they ask for something." % [int(f["pressure"]), Factions.num("demand_at")]
		match state:
			"demanding":
				word = "Want an answer"
				next = "Pressure %d out of 100. At %d they give their final word." % [int(f["pressure"]), Factions.num("ultimatum_at")]
			"ultimatum":
				word = "Final word"
				var left := maxi(0, Factions.num("ultimatum_rounds") - (int(gs.call("story_week")) - int(f.get("ult", 0))))
				next = "%s left. Then %s asks to be traded after the season." % [
						"1 round" if left == 1 else "%d rounds" % left, _name_of(str(f["leader"]))]
		out.append({"k": str(f["k"]), "label": str(e.get("label", "")), "state": state, "word": word,
				"ids": (f["members"] as Array).duplicate(), "leader": str(f["leader"]),
				"want": "" if state == "forming" else "They want %s." % str(e.get("demand", "")), "next": next})
	return out


## Your players with something to say: an ambition this season, or an opinion of you that has moved.
## The lowest opinion first, then the best player: {"rows": [{"p", "opinion", "word" (the opinion in
## words, "" when level), "want" (his ambition, {} for none)}], "rest": how many are left out}.
static func players(gs: Object) -> Dictionary:
	var rows := []
	var rest := 0
	if gs == null:
		return {"rows": rows, "rest": rest}
	for p in (gs.get("my_list") as Array):
		var trust := Opinion.value(gs.get("relations"), Opinion.player_key(str(p["id"])))
		var want := ambition(gs, p)
		if want.is_empty() and Opinion.opinion(trust) == Opinion.opinion(0):
			rest += 1
			continue
		var word := ""
		for b in Opinion.BANDS:
			if str(b[1]) == Opinion.band(trust):
				word = str(b[2])
		if word == "" and Opinion.opinion(trust) < Contracts.REFUSE_BELOW:
			word = "May not re-sign"
		rows.append({"p": p, "opinion": Opinion.opinion(trust), "word": word, "want": want})
	rows.sort_custom(func(a, b):
		if int(a["opinion"]) != int(b["opinion"]):
			return int(a["opinion"]) < int(b["opinion"])
		var x := int(Rating.ovr(a["p"], 0))
		var y := int(Rating.ovr(b["p"], 0))
		return x > y if x != y else str(a["p"]["id"]) < str(b["p"]["id"]))
	return {"rows": rows, "rest": rest}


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


## A player's name by id.
static func _name_of(id: String) -> String:
	var p := NameLink.find(id)
	return "their leader" if p.is_empty() else GameDB.player_display_name(p)
