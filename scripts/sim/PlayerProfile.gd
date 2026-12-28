class_name PlayerProfile
extends RefCounted
## A footballer in words, for inspecting him before a pick: what kind of
## player he is, what he is good at, and what he has produced. Read-only -
## nothing here changes a player, a draft or any random stream.
##
## Strengths come from the attributes the match engine rewards in his role
## (Rating.WEIGHTS at his AFL position, the weights his OVR is read with), graded against
## 2026 players of that role. His type is the training archetype
## (GameState.TRAIN_PLANS) his strengths fit best, so the draft and the
## Training screen speak the same language.

## Grades against 2026 players of the same role: [share from the top, word].
const GRADES := [[0.10, "Elite"], [0.30, "Strong"], [0.55, "Good"]]
## The share from the bottom of his role below which an attribute is a weakness.
const WEAK_SHARE := 0.25          # bottom quarter of his role: a weakness
## Only attributes carrying at least this share of the role core count as a
## strength: a midfielder's goalkicking (5%) is not what he is picked for.
const MIN_WEIGHT := 0.10

## Each attribute's words.
const ATTR_LABELS := Attributes.PROSE_LABELS
## Every key a scale is kept for: the labelled attributes, and disposal, which
## Roles grades a midfielder on (is_wing, tag_profile) during a match.
const SCALE_KEYS := ["disposal"]

static var _sorted := {}          # "ROLE|attr" -> sorted values of the loaded league
static var _db: Node = null       # GameDB, looked up once on the main thread


## The loaded league's players of this role (the scale every rating is
## anchored to: 2026 players in a 2026 career, 2010 players in a 2010 one).
## Built again after the league data reloads, so a career reads the same
## scale whatever ran before it in the session. Example: a 2010 career then a
## 2026 one in one session ranked the 2026 players against 2010 players.
static func _values(role: String, key: String) -> Array:
	var k := role + "|" + key
	if not _sorted.has(k):
		var vals := _scale(role, key)
		# Off the main thread (a match on a worker) it is only read: warm()
		# fills it first, and anything missed is worked out, not stored.
		if OS.get_thread_caller_id() != OS.get_main_thread_id():
			return vals
		_sorted[k] = vals
	return _sorted[k]


## Every 2026 player's value of key in role (or in an "apos:" position group), lowest first.
static func _scale(role: String, key: String) -> Array:
	var vals := []
	var apos := role.trim_prefix(APOS_PEERS) if role.begins_with(APOS_PEERS) else ""
	for p in _game_db().players:
		if (str(p.get("apos", "")) == apos) if apos != "" else (str(p.get("role", "")) == role):
			vals.append(Attributes.value(p["attr"], key, 0.0))
	vals.sort()
	return vals


## Forget the graded scales: GameDB.reload calls it, so a career on another
## dataset (a 2026 career after a 1990 one) grades against its own players,
## as it would after a fresh launch (bug bash P1-6).
## The new scales are built in full here, on the main thread, and swapped in
## at once: a match still running on a worker thread then reads a complete
## scale, old or new, and never has to work one out from GameDB while the
## main thread reloads or frees it (CI 45655943455). At launch nothing has
## been graded yet, so the scales stay to be filled as they are asked for.
static func forget_cache() -> void:
	if _sorted.is_empty():
		return
	var fresh := {}
	var keys := _keys()
	for p in _game_db().players:
		var role := str(p.get("role", ""))
		for key in keys:
			var k: String = role + "|" + key
			if not fresh.has(k):
				fresh[k] = []
			fresh[k].append(Attributes.value(p["attr"], key, 0.0))
		var apos := str(p.get("apos", ""))
		if apos != "":
			var ka := APOS_PEERS + apos + "|contested_marking"
			if not fresh.has(ka):
				fresh[ka] = []
			fresh[ka].append(Attributes.value(p["attr"], "contested_marking", 0.0))
	for k in fresh:
		fresh[k].sort()
	# Any other scale already asked for is rebuilt too, so the swap never
	# leaves a match one to work out.
	for k in _sorted:
		if not fresh.has(k):
			var cut := str(k).rfind("|")
			fresh[k] = _scale(str(k).left(cut), str(k).substr(cut + 1))
	_sorted = fresh


## Every key graded: the attributes and the scale keys.
static func _keys() -> Array:
	return ATTR_LABELS.keys() + SCALE_KEYS


## The GameDB autoload, found once.
static func _game_db() -> Node:
	if _db == null:
		_db = Engine.get_main_loop().root.get_node("GameDB")
	return _db


## Fill the cache for every role and attribute, before matches run on
## worker threads (which must only read it).
static func warm() -> void:
	var roles := {}
	for p in _game_db().players:
		roles[str(p.get("role", ""))] = true
	if _sorted.size() > roles.size() * _keys().size():
		return
	for role in roles:
		for key in _keys():
			_values(role, key)
	for p in _game_db().players:
		if str(p.get("apos", "")) != "":
			_values(APOS_PEERS + str(p["apos"]), "contested_marking")


## Share of 2026 players of his role he is at least as good as (0..1): ties
## count for him. `strict` counts only those strictly below him, the measure
## the archetype lines (forward_type, Roles) were calibrated on.
static func percentile(p: Dictionary, key: String, strict := false) -> float:
	var vals := _values(str(p.get("role", "MID")), key)
	if vals.is_empty():
		return 0.5
	var v := Attributes.value(p.get("attr", {}), key, 0.0)
	var below := vals.bsearch(v, strict)
	return float(below) / float(vals.size())


## The grade word for a percentile; empty below every grade.
static func grade(pct: float) -> String:
	for g in GRADES:
		if pct >= 1.0 - float(g[0]):
			return str(g[1])
	return ""


## The attributes his rating rests on: those carrying at least MIN_WEIGHT of
## his OVR at his AFL position (Rating.shares), heaviest first. A midfielder:
## contested ball, kicking, handballing, endurance, vision and pressure.
## Shown in bold on the pre-season meeting's stat focus.
static func rated_on(p: Dictionary) -> Array:
	var core: Dictionary = Rating.shares(p)
	var keys := []
	for key in core:
		if float(core[key]) >= MIN_WEIGHT:
			keys.append(str(key))
	keys.sort_custom(func(a, b): return float(core[a]) > float(core[b]))
	return keys


## Up to three strengths among what his role is judged on, best first:
## [{"key", "label", "grade"}]. Empty when nothing stands out.
static func strengths(p: Dictionary, limit := 3) -> Array:
	var core: Dictionary = Rating.shares(p)
	var rows := []
	for key in core:
		if float(core[key]) < MIN_WEIGHT:
			continue
		var pct := percentile(p, key)
		var g := grade(pct)
		if g != "":
			rows.append({"key": key, "label": str(ATTR_LABELS.get(key, key)), "grade": g, "pct": pct,
					"w": float(core[key])})
	# Best first; level grades go to what matters more to the role.
	rows.sort_custom(func(a, b):
		if str(a["grade"]) != str(b["grade"]):
			return float(a["pct"]) > float(b["pct"])
		return float(a["w"]) > float(b["w"]))
	return rows.slice(0, limit)


## The one thing his role needs that he lacks most, or {}: only the
## attributes that carry real weight in his role (a fifth of the core or
## more), and only if he sits in the bottom quarter of his role.
static func weakness(p: Dictionary) -> Dictionary:
	var core: Dictionary = Rating.shares(p)
	var worst := {}
	for key in core:
		if float(core[key]) < 0.2:
			continue
		var pct := percentile(p, key)
		if pct < WEAK_SHARE and (worst.is_empty() or pct < float(worst["pct"])):
			worst = {"key": key, "label": str(ATTR_LABELS.get(key, key)), "pct": pct}
	return worst


## The football attributes a card ranks for his top three (director,
## 2026-10-07: "EVERY player card must display that player's top THREE rated
## attributes"): all 16 (Attributes.KEYS), in this order, which also breaks
## a tie. Durability and Star power are ranked too (director ruling 2026-11-03).
const TOP_KEYS := Attributes.KEYS


## His attribute as a card prints it.
static func attr_text(p: Dictionary, key: String) -> String:
	return str(int(round(float((p.get("attr", {}) as Dictionary).get(key, 0)))))


## His three highest-rated attributes, whatever their level:
## [{"key", "label", "value"}], best first; level ratings keep TOP_KEYS order.
## Fewer than three only when his sheet lacks them (never made up).
static func top_attributes(p: Dictionary, limit := 3) -> Array:
	var attr: Dictionary = p.get("attr", {}) if p.get("attr") is Dictionary else {}
	var rows := []
	for i in TOP_KEYS.size():
		var key: String = TOP_KEYS[i]
		if attr.has(key):
			rows.append({"key": key, "label": str(ATTR_LABELS[key]), "value": int(attr[key]), "i": i})
	rows.sort_custom(func(a, b):
		if int(a["value"]) != int(b["value"]):
			return int(a["value"]) > int(b["value"])
		return int(a["i"]) < int(b["i"]))
	return rows.slice(0, limit)


## The Needs work line, against 2026 players of his position (the same peer
## benchmark as weakness()): "Needs work: Ruck work is below average for his
## position." When every attribute his position is judged on (weakness's set)
## sits at or above the middle of his peers: "Above average across the
## attributes assessed for his position." Otherwise "" - never a made-up flaw.
static func needs_work_line(p: Dictionary) -> String:
	var weak := weakness(p)
	if not weak.is_empty():
		return "Needs work: %s is below average for his position." % str(weak["label"])
	var core: Dictionary = Rating.shares(p)
	var assessed := 0
	for key in core:
		if float(core[key]) < 0.2:
			continue
		assessed += 1
		if percentile(p, key) < 0.5:
			return ""
	return "Above average across the attributes assessed for his position." if assessed > 0 else ""


## "Inside midfielder", "Key forward", "Ruck"...: the training archetype of
## his role his attributes fit best.
static func player_type(p: Dictionary) -> String:
	var role := str(p.get("role", "MID"))
	if role == "RUCK":
		return "Ruck"
	# A midfielder is a wing or an inside midfielder, the one line the
	# engine draws between them (Roles).
	if role == "MID":
		return "Wing" if Roles.is_wing(p) else "Inside midfielder"
	if role == "FWD":
		return forward_type(p)
	# A defender's type is read from his season; a handful of games cannot
	# tell a key defender from a rebounder, so he is just a Defender.
	if role == "DEF" and not bool(p.get("projected", false)) and float(p.get("gm", 99.0)) < MIN_TYPE_GAMES:
		return "Defender"
	# A real player's AFL position (Wheelo, the AFL's 7 positions: director's
	# interview 2026-11-15, ruling 20) says whether he is a key defender.
	var apos := str(p.get("apos", ""))
	if role == "DEF" and apos == KEY_DEF_APOS:
		return "Key defender" if float(p.get("height_cm", 0.0)) >= KEY_DEF_CM else "Defender"
	var best := ""
	var best_score := -1.0
	for row in GameState.TRAIN_PLANS:
		if not row.has("weights") or not (row["roles"] as Array).has(role):
			continue
		if apos != "" and str(row.get("label", "")) == "Key defender":
			continue
		var w: Dictionary = row["weights"]
		var total := 0.0
		var score := 0.0
		for key in w:
			score += float(w[key]) * percentile(p, key, true)  # engine-facing (Matchups): strict
			total += float(w[key])
		score /= maxf(0.001, total)
		# A small forward stays small: a strong mark reads as a key forward.
		if str(row["key"]) == "small_fwd" and int((p["attr"] as Dictionary).get("contested_marking", 0)) >= Traits.SMALL_MAX_CM:
			score -= 0.15
		if score > best_score:
			best_score = score
			best = str(row["label"])
	# A key defender plays on the opposition's tall forwards: that takes size.
	# A medium defender who stops his man rather than running it out is a
	# Defender, never a key defender.
	if best == "Key defender" and float(p.get("height_cm", 0.0)) < KEY_DEF_CM:
		return "Defender"
	# A small defender is small: the rebounding read (carry and intercept)
	# also fits every ball-playing half-back, so past SMALL_DEF_CM, or with no
	# height on record, he is a general Defender (Tom Stewart, 190 cm).
	if best == "Small defender":
		var hh := float(p.get("height_cm", 0.0))
		if hh <= 0.0 or hh > SMALL_DEF_CM:
			return "Defender"
	return best if best != "" else role_word(role)


## Key forward, Small forward, or just Forward. Goals and output never make
## a key forward: that takes a tall, aerial focal point. Height is evidence,
## not a cut-off - around 192 cm is the rule of thumb - and it is weighed
## with his marking (contested marks included) against other forwards. A
## small forward is short and plays below the pack. Anyone in between, or
## with no height on record, is a Forward: better broad than wrong.
const KEY_FWD_CM := [184.0, 196.0]      # height evidence runs 0 -> 1 across this
## Heights over which small-forward evidence runs from 0 to 1.
const SMALL_FWD_CM := [186.0, 176.0]    # and 0 -> 1 down this
## The score from which a forward is a key forward (less 0.10 for small).
const FWD_TYPE_LINE := 0.70
## The shortest a key defender stands (player_type); under it a defender
## who reads as one is a Defender.
const KEY_DEF_CM := 191.0
## The AFL's own positions (Wheelo) that make a key defender and a key
## forward, and the peer-group prefix for _values: "apos:Gen. Forward".
const KEY_DEF_APOS := "Key Defender"
## The AFL position that makes a key forward.
const KEY_FWD_APOS := "Key Forward"
## The peer-group prefix.
const APOS_PEERS := "apos:"


## How short he is for a small forward, 0 -> 1 down SMALL_FWD_CM.
static func short_of(h: float) -> float:
	return clampf((SMALL_FWD_CM[0] - h) / (SMALL_FWD_CM[0] - SMALL_FWD_CM[1]), 0.0, 1.0)
## The tallest a small defender stands; taller reads as a Defender.
const SMALL_DEF_CM := 186.0
## Fewer games than this and a defender's archetype is noise (player_type).
const MIN_TYPE_GAMES := 6.0


## "Key forward", "Small forward" or "Forward": a real player's AFL position settles key, then size and marking against his peers decide; no height or attributes reads "Forward".
static func forward_type(p: Dictionary) -> String:
	var h := float(p.get("height_cm", 0.0))
	if h <= 0.0 or not p.has("attr"):
		return "Forward"
	# A real player's AFL position settles key or not (ruling 20); his marking
	# is weighed against forwards of that position, the players his skills
	# were rated against (ruling 2). Within a general forward's position the
	# marking spread is narrow, so his size decides most of "small".
	var apos := str(p.get("apos", ""))
	if apos == KEY_FWD_APOS:
		return "Key forward"
	var view := p.duplicate()
	view["role"] = APOS_PEERS + apos if apos != "" else "FWD"
	var aerial := percentile(view, "contested_marking", true)
	if apos != "":
		return "Small forward" if 0.8 * short_of(h) + 0.2 * (1.0 - aerial) >= FWD_TYPE_LINE - 0.10 else "Forward"
	var tall := clampf((h - KEY_FWD_CM[0]) / (KEY_FWD_CM[1] - KEY_FWD_CM[0]), 0.0, 1.0)
	if 0.6 * tall + 0.4 * aerial >= FWD_TYPE_LINE:
		return "Key forward"
	if 0.6 * short_of(h) + 0.4 * (1.0 - aerial) >= FWD_TYPE_LINE - 0.10:
		return "Small forward"
	return "Forward"


## The role's name; "Player" for an unknown role.
static func role_word(role: String) -> String:
	return {"MID": "Midfielder", "DEF": "Defender", "FWD": "Forward", "RUCK": "Ruck"}.get(role, "Player")


## The few numbers that say what he has done, per game, for his role.
## Established players: his real season. Prospects: his U18 / state-league
## season. Returns {"title", "line"}; line is "" when there is nothing to show.
static func production(p: Dictionary) -> Dictionary:
	var role := str(p.get("role", "MID"))
	if bool(p.get("projected", false)):
		var gm := int(p.get("u18_gm", 0))
		var bits: PackedStringArray = []
		var figures := []
		var order := {
			"MID": [["u18_di", "disposals"], ["u18_tk", "tackles"], ["u18_mk", "marks"], ["u18_gl", "goals"]],
			"DEF": [["u18_di", "disposals"], ["u18_mk", "marks"], ["u18_tk", "tackles"]],
			"FWD": [["u18_gl", "goals"], ["u18_mk", "marks"], ["u18_di", "disposals"], ["u18_tk", "tackles"]],
			"RUCK": [["u18_ho", "hit-outs"], ["u18_di", "disposals"], ["u18_mk", "marks"]],
		}
		for pair in order.get(role, order["MID"]):
			var v := float(p.get(pair[0], 0.0))
			if v > 0.0:
				bits.append("%.1f %s" % [v, pair[1]])
				figures.append(["%.1f" % v, pair[1]])
		var where := str(p.get("draft_league", ""))
		var title := "%s season" % (where if where != "" else "U18")
		if InternationalProspects.is_international(p):
			title = "Trial matches"   # not a season of ours: a few games of our rules
		if gm > 0:
			title += ", %d %s" % [gm, "game" if gm == 1 else "games"]
		return {"title": title, "line": " · ".join(bits) + (" a game" if not bits.is_empty() else ""),
				"items": figures, "note": ""}
	var games := maxf(1.0, float(p.get("gm", 0)))
	var per := func(key: String) -> float:
		return float(p.get(key, 0)) / games
	var items := {
		"MID": [["di", "disposals"], ["cl", "clearances"], ["cp", "contested poss."], ["tk", "tackles"]],
		"DEF": [["di", "disposals"], ["rb", "rebound 50s"], ["onepct", "one percenters"], ["mk", "marks"]],
		"FWD": [["gl", "goals"], ["mi", "marks inside 50"], ["ga", "goal assists"], ["di", "disposals"]],
		"RUCK": [["ho", "hit-outs"], ["cl", "clearances"], ["di", "disposals"]],
	}
	var parts: PackedStringArray = []
	var figs := []
	for pair in items.get(role, items["MID"]):
		var v: float = per.call(pair[0])
		if v >= 0.05:
			parts.append("%.1f %s" % [v, pair[1]])
			figs.append(["%.1f" % v, pair[1]])
	var year := str(p.get("src", "2026"))
	var title := "%s season, %d %s" % [year, int(p.get("gm", 0)), "game" if int(p.get("gm", 0)) == 1 else "games"]
	var line := " · ".join(parts) + (" a game" if not parts.is_empty() else "")
	var note := ""
	if int(p.get("br", 0)) > 0:
		note = "%d Brownlow %s" % [int(p["br"]), "vote" if int(p["br"]) == 1 else "votes"]
		line += "  ·  " + note
	return {"title": title, "line": line, "items": figs, "note": note}


## Where a prospect comes from, in one line: "Ranked #4 · Sandringham
## Dragons (Talent League), VIC · 192 cm". "" for established players.
static func pedigree(p: Dictionary) -> String:
	if not bool(p.get("projected", false)):
		return ""
	var bits: PackedStringArray = []
	if int(p.get("draft_rank", 0)) > 0 and not bool(p.get("unranked", false)):
		bits.append("Ranked #%d in the %d class" % [int(p["draft_rank"]), int(p.get("draft_year", 2026))])
	var team := str(p.get("draft_team", ""))
	if team != "":
		var league := str(p.get("draft_league", ""))
		bits.append(team + (" (%s)" % league if league != "" else ""))
	if str(p.get("draft_state", "")) != "":
		bits.append(str(p["draft_state"]))
	if float(p.get("height_cm", 0.0)) > 0.0:
		bits.append("%d cm" % int(p["height_cm"]))
	return " · ".join(bits)
