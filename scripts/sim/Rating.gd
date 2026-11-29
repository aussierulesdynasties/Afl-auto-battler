class_name Rating
extends RefCounted
## A player's OVR, read through one door (Director Bible 4.2.30a,
## docs/RATING_REBUILD.md §3): "Make OVR Strictly a Read-Only Derived Output".
## OVR at a position = 70 + K × (Σ weight × attribute ÷ 100 - MU[position]),
## rounded, his AFL position's weights unless a position is named. Worked out
## whenever it is read, never saved, never fed back into anything that sets an
## attribute.
## Only player dictionaries come here. A snapshot that keeps an "overall" of
## its own (a match roster row, a draft read, a retirement or medical summary,
## a pick in the draft history) reads its own key.
## Also the out-of-position cut (§2), which the match applies to Technical and
## Footy IQ attributes. Kept free of every autoload.

const POSITIONS := ["Key Defender", "Gen. Defender", "Midfielder", "Mid-Forward", "Gen. Forward",
		"Key Forward", "Ruck"]

## The locked weights (director, #2344: weights B with the re-checked forward
## weights, signed off 2026-11-29). Each position sums to 100. Durability
## weighs 0 (priced in Worth).
const WEIGHTS := {
	"Key Defender": {"one_on_one": 17, "reading_play": 17, "speed": 11, "handballing": 10, "contested_marking": 10, "strength": 8, "kicking": 8, "marking": 8, "pressure": 5, "discipline": 4, "endurance": 2},
	"Gen. Defender": {"reading_play": 21, "speed": 14, "pressure": 11, "kicking": 11, "one_on_one": 7, "handballing": 7, "discipline": 6, "marking": 6, "vision": 6, "work_rate": 5, "contested_marking": 3, "endurance": 3},
	"Midfielder": {"contested_ball": 21, "handballing": 12, "pressure": 12, "kicking": 11, "speed": 8, "marking": 7, "endurance": 7, "vision": 6, "work_rate": 5, "discipline": 4, "goalkicking": 4, "strength": 3},
	"Mid-Forward": {"forward_craft": 18, "pressure": 12, "vision": 11, "contested_ball": 10, "kicking": 10, "speed": 10, "goalkicking": 9, "work_rate": 6, "marking": 5, "handballing": 4, "discipline": 3, "endurance": 2},
	"Gen. Forward": {"forward_craft": 18, "pressure": 18, "goalkicking": 13, "marking": 9, "speed": 9, "contested_marking": 8, "kicking": 8, "vision": 7, "work_rate": 5, "discipline": 3, "endurance": 2},
	"Key Forward": {"contested_marking": 25, "forward_craft": 22, "goalkicking": 21, "marking": 12, "discipline": 6, "kicking": 5, "strength": 5, "endurance": 2, "pressure": 2},
	"Ruck": {"ruck": 44, "work_rate": 13, "strength": 11, "contested_ball": 8, "pressure": 7, "discipline": 6, "contested_marking": 5, "endurance": 4, "handballing": 2}
}

## Out of position (§2, director 2026-11-25): the share taken off his
## Technical and Footy IQ attributes while he plays at another AFL position.
## 5% a step along KD, GD, Mid, Mid-Fwd, Gen Fwd, KF; into or out of the ruck
## 25%; KD to KF or KF to KD (swingman) 10%; KD or KF moved to Mid 20%.
## Rows are where he is from, columns where he plays (POSITIONS order).
const OUT_OF_POSITION := {
	"Key Defender": [0, 5, 20, 15, 20, 10, 25],
	"Gen. Defender": [5, 0, 5, 10, 15, 20, 25],
	"Midfielder": [10, 5, 0, 5, 10, 15, 25],
	"Mid-Forward": [15, 10, 5, 0, 5, 10, 25],
	"Gen. Forward": [20, 15, 10, 5, 0, 5, 25],
	"Key Forward": [10, 20, 20, 10, 5, 0, 25],
	"Ruck": [25, 25, 25, 25, 25, 25, 0],
}

## His line is his AFL position's (§2, Lines).
const LINE_OF := {"Key Defender": "DEF", "Gen. Defender": "DEF", "Midfielder": "MID", "Mid-Forward": "MID",
		"Gen. Forward": "FWD", "Key Forward": "FWD", "Ruck": "RUCK"}

## The positions a spot in each line can count as (director 2026-11-25,
## question box: "The line decides"): whichever is closest to his own.
const LINE_POSITIONS := {
	"DEF": ["Key Defender", "Gen. Defender"],
	"MID": ["Midfielder", "Mid-Forward"],
	"FWD": ["Mid-Forward", "Gen. Forward", "Key Forward"],
	"RUCK": ["Ruck"],
}

## A player with no AFL position of record takes his line's: key-position
## size (PlayerProfile.KEY_DEF_CM) makes a key defender or key forward.
const KEY_POS_CM := 191.0


## His headline OVR, or `fallback` when he has no attributes: the best of
## his OVR at his AFL position and his OVR in each second or learned line
## (director 2026-11-28, decision 3: "best OVR across his eligible (apos /
## role2 / learned) positions only (never an unplayed line)"). A Unicorn's
## extra lines are not among them. Selection still rates him at the slot
## (at_line). Example: Peter Wright, Ruck 47 with a second line forward,
## reads 64, his Key Forward OVR.
static func ovr(p: Dictionary, fallback: Variant = null) -> Variant:
	var a: Dictionary = p.get("attr", {})
	if a.is_empty():
		return fallback
	var own := apos_of(p)
	var best := of_attrs(a, own)
	if str(p.get("role2", "")) == "" and (p.get("learned", []) as Array).is_empty():
		return best
	for line in second_lines(p):
		best = maxi(best, best_in_line(a, str(line)))
	return best


## His OVR at his own AFL position only (the position of record), or
## `fallback`.
static func ovr_at_own(p: Dictionary, fallback: Variant = null) -> Variant:
	var a: Dictionary = p.get("attr", {})
	if a.is_empty():
		return fallback
	return of_attrs(a, apos_of(p))


## The lines his own AFL position belongs to (LINE_POSITIONS): a
## Mid-Forward's are the midfield and the forward line, everyone else's one.
static func natural_lines(apos: String) -> Array:
	var out := []
	for line in LINE_POSITIONS:
		if (LINE_POSITIONS[line] as Array).has(apos):
			out.append(line)
	return out


## His second line and any learned, other than his position's own lines:
## where he plays with no out-of-position cut and counts as whichever of the
## line's positions he rates best at (director 2026-11-28, decision 2: "0%
## cut in a learned position, and 0% cut in a natural role2 line").
static func second_lines(p: Dictionary) -> Array:
	var own := natural_lines(apos_of(p))
	var out := []
	var r2 := str(p.get("role2", ""))
	if r2 != "" and not own.has(r2):
		out.append(r2)
	for r in p.get("learned", []):
		var l := str(r)
		if l != "" and not own.has(l) and not out.has(l):
			out.append(l)
	return out


## Every line he plays with no cut: his position's lines, then his second
## and learned lines.
static func uncut_lines(p: Dictionary) -> Array:
	return natural_lines(apos_of(p)) + second_lines(p)


## The best OVR these attributes make at any AFL position of `line`, no cut.
static func best_in_line(a: Dictionary, line: String) -> int:
	var best := 0
	for apos in LINE_POSITIONS.get(line, []):
		best = maxi(best, of_attrs(a, str(apos)))
	return best


## His OVR in each line he plays with no cut, {"FWD": 64, "RUCK": 47}: the
## card's per-line ratings (decision 3).
static func line_ovrs(p: Dictionary) -> Dictionary:
	var out := {}
	var a: Dictionary = p.get("attr", {})
	if a.is_empty():
		return out
	var own := apos_of(p)
	for line in natural_lines(own):
		out[line] = of_attrs(a, own)
	for line in second_lines(p):
		out[line] = best_in_line(a, str(line))
	return out


## His OVR at `apos` (one of POSITIONS).
static func at(p: Dictionary, apos: String) -> int:
	return of_attrs(p.get("attr", {}), apos)


## The OVR scale (director, master sign-off on #2344, 2026-11-29): one shared
## league slope, each position on its own average. OVR = 70 + K x (weighted
## sum - MU[position]), rounded, within 25-99. MU is the mean weighted sum of
## that position's 2026 regulars (8+ games) on the locked weights; a position's
## average regular reads 70 and every position climbs at the same rate.
## Example: Max Gawn's Ruck sum of 74.4 reads 70 + 1.15 x 20.0 = 93.
const K := 1.15
const MU := {"Key Defender": 59.9539, "Gen. Defender": 55.9041, "Midfielder": 54.9042, "Mid-Forward": 49.8573,
		"Gen. Forward": 48.9361, "Key Forward": 59.5533, "Ruck": 54.3793}
const OVR_MIN := 25.0
const OVR_MAX := 99.0


## The OVR these attributes make at `apos`.
static func of_attrs(a: Dictionary, apos: String) -> int:
	return int(round(stretch(raw_of(a, apos), apos)))


## The weighted sum the scale reads: Σ weight × attribute ÷ 100.
static func raw_of(a: Dictionary, apos: String) -> float:
	var w: Dictionary = WEIGHTS.get(apos, WEIGHTS["Midfielder"])
	var total := 0.0
	for k in w:
		total += float(w[k]) * float(a.get(k, 0))
	return total / 100.0


## The OVR (unrounded) a weighted sum reads at `apos`.
static func stretch(raw: float, apos := "Midfielder") -> float:
	return clampf(70.0 + K * (raw - float(MU.get(apos, MU["Midfielder"]))), OVR_MIN, OVR_MAX)


## The weighted sum at `apos` that reads `ovr` (the scale run backwards).
static func unstretch(ovr: float, apos := "Midfielder") -> float:
	return float(MU.get(apos, MU["Midfielder"])) + (ovr - 70.0) / K


## OVR a weighted point is worth: K at every level and position.
static func slope(_raw := 0.0) -> float:
	return K


## These attributes moved evenly, whole points, every one but Discipline
## (temperament moves only by XP), by the shift that puts their OVR at `apos`
## nearest `target`: the same footballer a level up or down. Used where a
## director's rule fixes the level and the attributes only reshape: the
## Forge's choices (never buy power), an international's code, a career's
## last falls (Growth.FALL) and "Plays like" at a prospect's POT.
## Example: a Midfielder of OVR 60 to 63 moves every attribute but Discipline
## up 3 (97% of his weights), 60 + 2.9 = 62.9, OVR 63.
static func shift_to(a: Dictionary, apos: String, target: float) -> Dictionary:
	var best := {}
	var best_gap := INF
	var lo := -99
	var hi := 99
	# OVR only rises with the shift: find the first shift that reaches the target.
	while lo < hi:
		var mid := (lo + hi) >> 1
		if of_attrs(_shifted(a, mid), apos) < target:
			lo = mid + 1
		else:
			hi = mid
	for d in [lo - 1, lo]:
		var s := _shifted(a, d)
		var gap := absf(float(of_attrs(s, apos)) - target)
		if gap < best_gap:
			best_gap = gap
			best = s
	return best


static func _shifted(a: Dictionary, d: int) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = int(round(float(a[k]))) if k == "discipline" else clampi(int(round(float(a[k]))) + d, 1, 99)
	return out


## His AFL position: the one of record, else his own line's (a player made
## in game before he has one). A match-day copy's "role" is the line he
## plays in, so his own is "own_role".
static func apos_of(p: Dictionary) -> String:
	var a := str(p.get("apos", ""))
	if a != "":
		return a
	var tall := float(p.get("height_cm", 0.0)) >= KEY_POS_CM
	match str(p.get("own_role", p.get("role", "MID"))):
		"DEF": return "Key Defender" if tall else "Gen. Defender"
		"FWD": return "Key Forward" if tall else "Gen. Forward"
		"RUCK": return "Ruck"
	return "Midfielder"


## The out-of-position cut, 0..0.25, for a player of `from_apos` playing at
## `to_apos`.
static func cut(from_apos: String, to_apos: String) -> float:
	var row = OUT_OF_POSITION.get(from_apos)
	var i := POSITIONS.find(to_apos)
	if row == null or i < 0:
		return 0.0
	return float(row[i]) / 100.0


## The position a player of `own` counts as in a spot of `line`: the line's
## closest to his own ("The line decides"), except that a key defender or
## key forward anywhere in the midfield is a Midfielder (director
## 2026-11-25, question box: "20%, as you ruled"). An unknown line: his own.
static func spot_position(own: String, line: String) -> String:
	var options: Array = LINE_POSITIONS.get(line, [])
	if options.is_empty() or options.has(own):
		return own
	if line == "MID" and own in ["Key Defender", "Key Forward"]:
		return "Midfielder"
	var best := str(options[0])
	for o in options:
		if cut(own, str(o)) < cut(own, best):
			best = str(o)
	return best


## The cut he plays under in a spot of `line` (the match-day copy's "role"):
## none in his position's lines, his second line or a learned one (decision
## 2), else his own position's cut to the spot.
static func line_cut(p: Dictionary, line: String) -> float:
	if uncut_lines(p).has(line):
		return 0.0
	var own := apos_of(p)
	return cut(own, spot_position(own, line))


## His position's weights as shares of 1: each attribute's part of his OVR.
static func shares(p: Dictionary) -> Dictionary:
	var out := {}
	var w: Dictionary = WEIGHTS.get(apos_of(p), WEIGHTS["Midfielder"])
	for k in w:
		out[k] = float(w[k]) / 100.0
	return out


## True when some AFL position of `line` weighs `key` in its OVR.
static func line_weighs(line: String, key: String) -> bool:
	for apos in POSITIONS:
		if LINE_OF[apos] == line and (WEIGHTS[apos] as Dictionary).has(key):
			return true
	return false


## His OVR in a spot of `line`: the position the spot counts as
## (spot_position), with his Technical and Footy IQ attributes at (1 - cut)
## (blueprint: AI selection uses "OVR at the slot"; out of position cuts those
## two groups only). In his own line, his OVR there; in a second or learned
## line, his best OVR at the line's positions with no cut (decision 2).
static func at_line(p: Dictionary, line: String) -> int:
	var a: Dictionary = p.get("attr", {})
	if second_lines(p).has(line):
		return best_in_line(a, line)
	var own := apos_of(p)
	var spot := spot_position(own, line)
	var c := cut(own, spot)
	if c <= 0.0:
		return of_attrs(a, spot)
	var played := a.duplicate()
	for k in Attributes.TECHNICAL + Attributes.FOOTY_IQ:
		played[k] = float(a.get(k, 0)) * (1.0 - c)
	return of_attrs(played, spot)


## His line, from his AFL position.
static func line_of(apos: String) -> String:
	return str(LINE_OF.get(apos, "MID"))
