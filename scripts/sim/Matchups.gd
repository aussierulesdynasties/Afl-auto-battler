class_name Matchups
extends RefCounted
## Key forward v key defender (Gate 1.12): the one named match-up the engine
## plays out. When an entry inside 50 goes to a forward who has a direct
## opponent, the marking contest is between those two men - his marking and
## size against the defender's reading of the ball, his own marking and size -
## on top of the lines' strength (MatchSim.resolve_forward50). Every other
## forward an entry goes to contests it against his own man from the same start
## (director, 2026-12-10, row 240).
##
## Each side sets a direct opponent on the other side's key forwards (at most
## KEY_FORWARDS). The default is how a coach sets up before he looks closely:
## the men in his key posts (full-back, centre half-back) on their best key
## forwards, by rating.
## Reading who is tall and strong overhead can do better - or worse.
##
## Pure rules on match-day sides; no state.

## The key forwards a side names.
const KEY_FORWARDS := 2
## The share of a side's entries inside 50 that look for one of its key
## forwards, into his match-up (the rest go wherever the play takes them).
## Row 94 (T8.Q6): set so a key forward and his direct opponent meet often
## enough. The bar is T8.Q6's own: 6 contests, the minimum it asked the line to
## need. The typical duel clears it (median 7, about 70% of duels on 6 or
## more, against median 6 and 58% at the earlier 0.06). It is held at 0.10 because every
## entry to him is also his shot at goal: a club's top goalkicker then kicks
## 18% of its goals (real 16%, run_calibration_tests allows 18.4%); 0.16 gave
## more contests but 21%, outside it.
const KEY_TARGET_DUELS := 0.10
## The share of general-play marking contests in a side's
## front half that fall to one of its key forwards leading up at the ball,
## into his match-up (MatchSim._key_lead). Few contests up the ground are
## aerial ones, so this adds about 0.2 a match.
const KEY_LEAD := 0.5
## A key forward beaten in the air by his man keeps this share of his chance
## of scoring from the entry (the ball spills or is cleared).
const BEATEN_SHOT := 0.5
## The most any forward can mark from an entry.
const DUEL_CAP := 0.90
## Height evidence runs 0 -> 100 across this range (cm); no height on record
## counts as the middle.
const AIR_CM := [178.0, 200.0]
## How far one match-up moves a marking contest: the gap between the two
## men's aerial games over this many points shifts the mark chance by 1.0.
const DUEL_SCALE := 110.0
## The typical gap between a key forward and the key defender a coach puts on
## him by default: a default match-up leaves the lines to decide on average.
## 8.0 on the old engine scale; the attributes as they are put the matched
## defender 15.6 higher in the air (150 matches, 2026-11-26).
const DUEL_CENTRE := -7.6
## An entry's marking contest before the match-up (MatchSim.resolve_forward50),
## the same start for every forward against his own man (director, 2026-12-10,
## row 240: "yes? obviously? otherwise whats the point?"; it was 0.38 for a key
## forward in a duel and 0.10 for everyone else), moved by the two lines (their
## forwards' marking against your backs' intercepting, over MARK_LINES points),
## a little more for an aerial specialist, and the gap in the air between the two
## men. Set so a team takes as many marks inside 50 as before the change (15.0 to
## 14.6 a game in 1,000 paired matches; real AFL 12.4). The floor is the engine's own.
const MARK_BASE := 0.15
## The line points that move the chance by 1.0.
const MARK_LINES := 240.0
## The extra chance for an aerial forward.
const AERIAL_EDGE := 0.06
## The lowest chance.
const MARK_FLOOR := 0.10


## Height on a 0-100 scale across AIR_CM; 50 when unknown.
static func _height_score(p: Dictionary) -> float:
	var h := float(p.get("height_cm", 0.0))
	if h <= 0.0:
		return 50.0
	return clampf((h - AIR_CM[0]) / (AIR_CM[1] - AIR_CM[0]), 0.0, 1.0) * 100.0


## His attribute key.
static func _a(p: Dictionary, key: String) -> float:
	return Attributes.value(p.get("attr", {}), key)


## A forward's game in the air: his marking and his size.
static func forward_air(p: Dictionary) -> float:
	return 0.7 * _a(p, "contested_marking") + 0.3 * _height_score(p)


## A defender's game in the air: reading the ball, his one-on-one defence, his size.
static func defender_air(p: Dictionary) -> float:
	return 0.45 * _a(p, "reading_play") + 0.30 * _a(p, "one_on_one") + 0.25 * _height_score(p)


## The shift in the forward's chance of marking when these two contest it.
static func mark_shift(fwd: Dictionary, dfn: Dictionary) -> float:
	return (forward_air(fwd) - defender_air(dfn) - DUEL_CENTRE) / DUEL_SCALE


## His chance of marking a contested entry with `dfn` on him: the engine's own
## sum, without a loose man arriving as a third body. `fwd_lines` and
## `def_lines` are the two Squads' fwd_mark and def_intercept (equal lines
## when unknown).
static func mark_chance(fwd: Dictionary, dfn: Dictionary, fwd_lines := 0.0, def_lines := 0.0) -> float:
	var edge := AERIAL_EDGE if Traits.has(fwd, "aerial") else 0.0
	return clampf(MARK_BASE + (fwd_lines - def_lines) / MARK_LINES + edge + mark_shift(fwd, dfn), MARK_FLOOR, DUEL_CAP)


## A key forward and a key defender, as fielded (`p` is a match-day copy:
## his role is the line he plays). The one definition the match, the
## selection's key posts (Roles.key_post_order) and the screens share.
static func is_key_forward(p: Dictionary) -> bool:
	return str(p.get("role", "")) == "FWD" and PlayerProfile.forward_type(p) == "Key forward"


## Whether he is a defender whose type is "Key defender".
static func is_key_defender(p: Dictionary) -> bool:
	return str(p.get("role", "")) == "DEF" and PlayerProfile.player_type(p) == "Key defender"


## Their forwards who get a direct opponent: key forwards first, best rated
## first; with none, their best rated forward.
static func key_forwards(ground: Array) -> Array:
	var keys := []
	var fwds := []
	for p in ground:
		if str(p.get("role", "")) != "FWD":
			continue
		fwds.append(p)
		if is_key_forward(p):
			keys.append(p)
	var by_ovr := func(a, b):
		if int(Rating.ovr(a)) != int(Rating.ovr(b)):
			return int(Rating.ovr(a)) > int(Rating.ovr(b))
		return str(a["id"]) < str(b["id"])
	keys.sort_custom(by_ovr)
	if keys.is_empty() and not fwds.is_empty():
		fwds.sort_custom(by_ovr)
		keys = [fwds[0]]
	return keys.slice(0, KEY_FORWARDS)


## A defender by trade: his own position, a second one or one he has learned
## is in the back line. The match-day slot does not count: a forward or a
## ruck rotated into a back pocket is still a forward or a ruck.
static func is_defender(p: Dictionary) -> bool:
	return Ratings.positions(p).has("DEF")


## The defenders a coach can put on a forward: the defenders by trade standing
## in the back line. Key defenders first, then the best in the air (reading the
## ball, marking, size), then rating.
static func defenders(ground: Array) -> Array:
	var out := []
	for p in ground:
		if str(p.get("role", "")) == "DEF" and is_defender(p):
			out.append(p)
	out.sort_custom(func(a, b):
		var ka := is_key_defender(a)
		var kb := is_key_defender(b)
		if ka != kb:
			return ka
		var aa := defender_air(a)
		var ab := defender_air(b)
		if not is_equal_approx(aa, ab):
			return aa > ab
		if int(Rating.ovr(a)) != int(Rating.ovr(b)):
			return int(Rating.ovr(a)) > int(Rating.ovr(b))
		return str(a["id"]) < str(b["id"]))
	return out


## The defenders in the order the default set-up uses them: the men standing
## in the key posts first (full-back, then centre half-back: the first and
## Roles.SECOND_POST-th defender in ground order, the selection's spot order,
## when he is a defender by trade), then the rest as defenders() ranks them.
static func duel_defenders(ground: Array) -> Array:
	var line := []
	for p in ground:
		if str(p.get("role", "")) == "DEF":
			line.append(p)
	var posts := []
	if not line.is_empty() and is_defender(line[0]):
		posts.append(line[0])
	if line.size() > Roles.SECOND_POST and is_defender(line[Roles.SECOND_POST]):
		posts.append(line[Roles.SECOND_POST])
	var out := posts.duplicate()
	for p in defenders(ground):
		if not posts.has(p):
			out.append(p)
	return out


## The default set-up: the defenders in the key posts (duel_defenders) on
## their key forwards by rating; only defenders by trade, so a forward left
## over goes without a direct opponent. {forward id: defender id}.
static func defaults(attack_ground: Array, defence_ground: Array) -> Dictionary:
	var out := {}
	var defs := duel_defenders(defence_ground)
	var i := 0
	for f in key_forwards(attack_ground):
		if i >= defs.size():
			break
		out[str(f["id"])] = str(defs[i]["id"])
		i += 1
	return out


## Suitability to roam as the spare: reading the ball and marking first,
## defensive pressure second. OVR and height are deliberately not inputs.
static func interceptor_score(p: Dictionary) -> float:
	var score := 0.55 * _a(p, "reading_play") + 0.30 * _a(p, "contested_marking") + 0.15 * _a(p, "pressure")
	var traits: Array = Traits.of(p)
	if traits.has("interceptor"):
		score += 6.0
	return score


## Defenders who can be used loose, best football fit first.
static func interceptor_candidates(ground: Array) -> Array:
	# Each man's score once, not once per comparison (row 217 speed).
	var rows := []
	for p in defenders(ground):
		rows.append([interceptor_score(p), str(p.get("id", "")), p])
	rows.sort_custom(func(a, b):
		if not is_equal_approx(float(a[0]), float(b[0])):
			return float(a[0]) > float(b[0])
		return str(a[1]) < str(b[1]))
	return rows.map(func(r): return r[2])


## Empty when the side has nobody credible enough to justify sacrificing a
## direct assignment for the role: by default a read of the ball of at least
## MatchSim.LOOSE_AI_MIN_READ (where the call starts to pay).
static func best_interceptor(ground: Array, minimum := -1.0) -> Dictionary:
	if minimum < 0.0:
		minimum = MatchSim.LOOSE_READ_FLOOR + MatchSim.LOOSE_READ_SPAN * MatchSim.LOOSE_AI_MIN_READ
	var candidates := interceptor_candidates(ground)
	if candidates.is_empty() or interceptor_score(candidates[0]) < minimum:
		return {}
	return candidates[0]


## Forwards who can be sent to an opposition loose defender: Defensive
## forwards first, then by Pressure (the one stat the job runs on).
static func minder_candidates(ground: Array) -> Array:
	var rows := []
	for p in ground:
		if str(p.get("role", "")) == "FWD":
			rows.append([Traits.has(p, "def_forward"), _a(p, "pressure"), str(p.get("id", "")), p])
	rows.sort_custom(func(a, b):
		if bool(a[0]) != bool(b[0]):
			return bool(a[0])
		if int(a[1]) != int(b[1]):
			return a[1] > b[1]
		return str(a[2]) < str(b[2]))
	return rows.map(func(r): return r[3])


## A player in a coach's words for a match-up: "Key defender, 196 cm".
static func describe(p: Dictionary) -> String:
	var bits := PackedStringArray([PlayerProfile.player_type(p)])
	if float(p.get("height_cm", 0.0)) > 0.0:
		bits.append("%d cm" % int(p["height_cm"]))
	return ", ".join(bits)
