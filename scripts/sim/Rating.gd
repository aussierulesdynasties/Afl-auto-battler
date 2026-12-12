class_name Rating
extends RefCounted
## A player's OVR, read through one door (Director Bible 4.2.30a,
## docs/RATING_REBUILD.md §3): "Make OVR Strictly a Read-Only Derived Output".
## OVR at a position = 78 + K × (Σ weight × attribute ÷ 100 - MU[position]),
## rounded, his AFL position's weights unless a position is named. Worked out
## whenever it is read, never saved, never fed back into anything that sets an
## attribute.
## Only player dictionaries come here. A snapshot that keeps an "overall" of
## its own (a match roster row, a draft read, a retirement or medical summary,
## a pick in the draft history) reads its own key.
## Kept free of every autoload.

## The rated positions.
const POSITIONS := ["Key Defender", "Gen. Defender", "Midfielder", "Wing", "Mid-Forward", "Forward-Mid",
		"Gen. Forward", "Key Forward", "Ruck"]

## The role weights (director, #2344, 1 Dec 2026: his per-weight notes,
## recalculated; docs/RATING_REBUILD.md). Each position sums to 100.
## Durability weighs 0 (priced in Worth). The two dual roles are blends
## (BLENDS): a Mid-Forward (Mid/Fwd) is rated 70% as a Midfielder and 30% as
## a Gen. Forward, a Forward-Mid (Fwd/Mid) the other way round (director, 1
## Dec: "70/30"); their rows here are those blends, for the readers that
## want one set of weights (Growth, the card's key attributes).
## A Wing (director, 12 Dec 2026) is a midfielder rated on the running game:
## work rate, endurance and pace, then the kicking and marking that use it.
const WEIGHTS := {
	"Key Defender": {"one_on_one": 17, "reading_play": 17, "kicking": 11, "marking": 11, "strength": 11, "contested_marking": 10, "handballing": 8, "speed": 8, "pressure": 3, "discipline": 2, "endurance": 2},
	"Gen. Defender": {"reading_play": 22, "pressure": 14, "one_on_one": 12, "kicking": 11, "marking": 10, "work_rate": 8, "speed": 6, "handballing": 5, "discipline": 4, "vision": 4, "contested_marking": 2, "endurance": 2},
	"Midfielder": {"contested_ball": 24, "kicking": 14, "handballing": 11, "pressure": 11, "work_rate": 11, "speed": 8, "endurance": 7, "marking": 4, "strength": 3, "vision": 3, "discipline": 2, "goalkicking": 2},
	"Wing": {"work_rate": 22, "endurance": 18, "speed": 14, "kicking": 14, "marking": 8, "vision": 8, "pressure": 6, "handballing": 4, "reading_play": 4, "discipline": 2},
	"Mid-Forward": {"contested_ball": 16.8, "pressure": 13.1, "kicking": 12.2, "work_rate": 9.2, "speed": 8.3, "handballing": 7.7, "endurance": 5.5, "marking": 5.5, "forward_craft": 5.4, "goalkicking": 5.3, "vision": 4.2, "contested_marking": 2.4, "discipline": 2.3, "strength": 2.1},
	"Forward-Mid": {"pressure": 15.9, "forward_craft": 12.6, "kicking": 9.8, "goalkicking": 9.7, "speed": 8.7, "marking": 7.5, "contested_ball": 7.2, "work_rate": 6.8, "vision": 5.8, "contested_marking": 5.6, "endurance": 3.5, "handballing": 3.3, "discipline": 2.7, "strength": 0.9},
	"Gen. Forward": {"forward_craft": 18, "pressure": 18, "goalkicking": 13, "marking": 9, "speed": 9, "contested_marking": 8, "kicking": 8, "vision": 7, "work_rate": 5, "discipline": 3, "endurance": 2},
	"Key Forward": {"forward_craft": 25, "contested_marking": 22, "goalkicking": 22, "marking": 13, "strength": 8, "kicking": 5, "discipline": 2, "endurance": 2, "pressure": 1},
	"Ruck": {"ruck": 29, "contested_ball": 15, "contested_marking": 10, "work_rate": 10, "handballing": 6, "kicking": 6, "vision": 6, "endurance": 5, "marking": 5, "pressure": 4, "strength": 4}
}

## The dual roles: [main position, second position]. His OVR is
## BLEND_MAIN of his OVR at the first and the rest of his OVR at the second.
const BLENDS := {"Mid-Forward": ["Midfielder", "Gen. Forward"], "Forward-Mid": ["Gen. Forward", "Midfielder"]}
## The share of a dual role's OVR taken from its main position.
const BLEND_MAIN := 0.7

## No out-of-position cut (director ruling on #2344, 30 Nov 2026: OVR and play
## are attribute-driven, no out-of-position tax). A player in another line
## plays with his own attributes. The order is only used to find the closest
## position of a line (spot_position).
const ORDER := ["Key Defender", "Gen. Defender", "Midfielder", "Wing", "Mid-Forward", "Forward-Mid",
		"Gen. Forward", "Key Forward"]

## His line is his AFL position's (§2, Lines).
const LINE_OF := {"Key Defender": "DEF", "Gen. Defender": "DEF", "Midfielder": "MID", "Wing": "MID", "Mid-Forward": "MID",
		"Forward-Mid": "FWD", "Gen. Forward": "FWD", "Key Forward": "FWD", "Ruck": "RUCK"}

## The positions a spot in each line can count as (director 2026-11-25,
## question box: "The line decides"): whichever is closest to his own.
const LINE_POSITIONS := {
	"DEF": ["Key Defender", "Gen. Defender"],
	"MID": ["Midfielder", "Wing", "Mid-Forward", "Forward-Mid"],
	"FWD": ["Mid-Forward", "Forward-Mid", "Gen. Forward", "Key Forward"],
	"RUCK": ["Ruck"],
}

## A player with no AFL position of record takes his line's: key-position
## size (PlayerProfile.KEY_DEF_CM) makes a key defender or key forward.
const KEY_POS_CM := 191.0


## His headline OVR, or `fallback` when he has no attributes: his OVR at his
## AFL position (his role), the number the director's list signs off (#2344,
## 1 Dec 2026), plus UTILITY_BONUS for a utility. His OVR in a second or
## learned line is on his card (line_ovrs) and is what selection reads there
## (at_line).
static func ovr(p: Dictionary, fallback: Variant = null) -> Variant:
	var a: Dictionary = p.get("attr", {})
	if a.is_empty():
		return fallback
	return mini(99, of_attrs(a, apos_of(p)) + utility_bonus(p))


## What being a utility adds to his headline OVR (director 2026-12-13: "Each
## gets +2"). Example: Nick Daicos 92 at Midfielder is 94.
const UTILITY_BONUS := 2


## UTILITY_BONUS for a hand-picked utility (GameDB.UTILITIES, p["utility"]),
## else 0.
static func utility_bonus(p: Dictionary) -> int:
	return UTILITY_BONUS if not (p.get("utility", []) as Array).is_empty() else 0


## His OVR at his own AFL position only (the position of record), or
## `fallback`: no utility bonus, so growth and decline move his attributes.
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


## His second line, any learned and a utility's lines, other than his position's own lines:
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
	# A utility's lines (GameDB.UTILITIES), as learned ones.
	for r in p.get("utility", []):
		var l := str(r)
		if not own.has(l) and not out.has(l):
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


## The OVR scale (director, master sign-off on #2344, 2026-11-29; weights and
## averages re-set 1 Dec 2026; rescaled 12 Dec 2026): one shared league slope,
## each position on its own average. OVR = MID + K x FACTOR x (weighted sum -
## MU[position]), rounded, within 46-99. MU is the mean weighted sum of that
## position's 2026 regulars on these weights; a position's average regular
## reads 78. A Key Forward climbs at 0.80 of the slope (director, 30 Nov: key
## forwards were over-rated). A dual role (BLENDS) reads the blend of his two
## OVRs.
## The 12 Dec rescale (director, his 31-player Ratings benchmark: "Use one
## real scale"): every OVR is 78 + 0.72 x (the 1 Dec OVR - 70), so the average
## regular moved from 70 to 78 and a point of the 1 Dec scale is 0.72 of a
## point now. Every threshold, potential and rule on the scale moved by the
## same map, so the game plays as it did.
## Example: Max Gawn's Ruck sum, 20 over the Ruck average, reads 78 + 0.828 x 20 = 95.
const K := 0.828
## The OVR a position's average regular reads.
const MID := 78.0
## Where a rule multiplies an OVR (a worth times a need, a rating to a power),
## it multiplies the part above this, the OVR a 1 Dec rating of 0 maps to
## (78 - 0.72 x 70), so the 12 Dec rescale left every such rule as it was.
const SCALE_ZERO := 27.6
## Each position's average raw sum (it reads OVR 78). The Wing's (12 Dec
## 2026) is its regulars' sum on their three-season skills
## (tools/wheelo/finish_2026.py, step 7).
const MU := {"Key Defender": 55.9478, "Gen. Defender": 48.3399, "Midfielder": 51.5208, "Wing": 50.58, "Mid-Forward": 49.7534,
		"Forward-Mid": 47.3968, "Gen. Forward": 45.6293, "Key Forward": 60.8762, "Ruck": 48.907}
## Positions whose slope is scaled from K.
const FACTOR := {"Key Forward": 0.8}
## The lowest OVR.
const OVR_MIN := 46.0
## The highest OVR.
const OVR_MAX := 99.0


## The OVR these attributes make at `apos`.
static func of_attrs(a: Dictionary, apos: String) -> int:
	if BLENDS.has(apos):
		var pair: Array = BLENDS[apos]
		return int(round(BLEND_MAIN * of_attrs(a, str(pair[0])) + (1.0 - BLEND_MAIN) * of_attrs(a, str(pair[1]))))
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
	return clampf(MID + slope(raw, apos) * (raw - float(MU.get(apos, MU["Midfielder"]))), OVR_MIN, OVR_MAX)


## The weighted sum at `apos` that reads `ovr` (the scale run backwards).
static func unstretch(ovr: float, apos := "Midfielder") -> float:
	return float(MU.get(apos, MU["Midfielder"])) + (ovr - MID) / slope(0.0, apos)


## OVR a weighted point is worth at `apos`: K, times its FACTOR.
static func slope(_raw := 0.0, apos := "Midfielder") -> float:
	return K * float(FACTOR.get(apos, 1.0))


## These attributes moved evenly, whole points, every one but Discipline
## (temperament moves only by XP), by the shift that puts their OVR at `apos`
## nearest `target`: the same footballer a level up or down. Used where a
## director's rule fixes the level and the attributes only reshape: the
## Forge's choices (never buy power), an international's code, a career's
## last falls (Growth.FALL) and "Plays like" at a prospect's POT.
## Example: a Midfielder of OVR 71 to 73 moves every attribute but Discipline
## up 3 (97% of his weights), 71 + 0.828 x 2.9 = 73.4, OVR 73.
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


## a with every attribute but discipline moved by d, rounded and kept within 1-99.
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


## The out-of-position cut: none (ORDER: no out-of-position tax). Kept so
## the readers that ask stay simple.
static func cut(_from_apos: String, _to_apos: String) -> float:
	return 0.0


## The position a player of `own` counts as in a spot of `line`: the line's
## closest to his own ("The line decides"): a key defender up forward is a key
## forward and the other way round, a key player in the midfield a
## Midfielder, anyone else the line's nearest along ORDER; a ruck, the line's
## first. An unknown line: his own.
static func spot_position(own: String, line: String) -> String:
	var options: Array = LINE_POSITIONS.get(line, [])
	if options.is_empty() or options.has(own):
		return own
	if own in ["Key Defender", "Key Forward"]:
		match line:
			"MID": return "Midfielder"
			"FWD": return "Key Forward"
			"DEF": return "Key Defender"
	var i := ORDER.find(own)
	var best := str(options[0])
	if i < 0:
		return best
	for o in options:
		var j := ORDER.find(str(o))
		if j >= 0 and absi(j - i) < absi(ORDER.find(best) - i):
			best = str(o)
	return best


## The cut he plays under in a spot of `line`: none (ORDER).
static func line_cut(_p: Dictionary, _line: String) -> float:
	return 0.0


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


## His OVR in a spot of `line`: in a second or learned line, his best OVR at
## the line's positions; otherwise his OVR at the position the spot counts as
## (spot_position), with no out-of-position cut (blueprint: AI selection uses
## "OVR at the slot").
static func at_line(p: Dictionary, line: String) -> int:
	var a: Dictionary = p.get("attr", {})
	if second_lines(p).has(line):
		return best_in_line(a, line)
	return of_attrs(a, spot_position(apos_of(p), line))


## His line, from his AFL position.
static func line_of(apos: String) -> String:
	return str(LINE_OF.get(apos, "MID"))
