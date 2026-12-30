class_name DraftScouting
extends RefCounted
## Shared National Draft scouting view. Prospects keep one true football model,
## but clubs only see a deterministic estimate of it. The human and AI use the
## same uncertainty rules; future recruiter/scout quality can narrow these
## estimates without changing the prospect underneath.

## The spread of the OVR read.
const OVR_SD := 1.584
## The spread of the POT read.
const POT_SD := 2.52
## The largest error, in spreads.
const ERROR_CLAMP := 2.4
## The spread of a combine ability read.
const COMBINE_NOISE := 4.0


## How wide a club's read on a prospect is once it has seen him play in its
## pre-season match, as a share of its usual read. The size is the pre-season's
## (data/preseason.json "seen_uncertainty"; PreSeason sets it here when
## it reads its data). Kept here, not asked of PreSeason, so this file stays
## free of anything that needs the game's autoloads: test runners name it
## before they exist.
static var seen_uncertainty := 0.7


## How much narrower a club's read is for every week its scouts have watched a
## prospect on its scouting list (row 130, ScoutingList): 3% a week, never
## below half the usual read. Agent's numbers, the director's to change.
const FOCUS_RATE := 0.03
## The narrowest read focus can give, against the usual.
const FOCUS_FLOOR := 0.5


## How tightly `club` reads him: 1.0 for a club that has neither seen him in
## its pre-season match (p["seen"]) nor watched him off its scouting list
## (p["watch"], weeks by club); narrower for each.
static func seen_mult(p: Dictionary, club: String) -> float:
	var m := focus_mult(p, club)
	if (p.get("seen") is Dictionary) and (p["seen"] as Dictionary).has(club):
		m *= clampf(seen_uncertainty, 0.1, 1.0)
	return m


## The scouting list's part of seen_mult: 1.0 until `club`'s scouts have
## watched him for a week (p["watch"][club], weeks).
static func focus_mult(p: Dictionary, club: String) -> float:
	if not (p.get("watch") is Dictionary):
		return 1.0
	var weeks := float((p["watch"] as Dictionary).get(club, 0.0))
	return maxf(FOCUS_FLOOR, 1.0 - FOCUS_RATE * weeks)


## The club's read of a prospect: OVR and POT midpoints and ranges, wider for an unsure prospect, an international or a larger uncertainty, tighter for a club that saw him in its pre-season match.
static func projection(p: Dictionary, club: String, seed: int, uncertainty_mult := 1.0) -> Dictionary:
	var ov := int(Rating.ovr(p, 64))
	var pot := maxi(ov, int(p.get("potential", ov)))
	var certainty := _certainty(p)
	# A club that saw him in its pre-season match reads him more tightly
	# (seen_mult; 1.0 for everyone else).
	var u := maxf(0.25, float(uncertainty_mult) * seen_mult(p, club))
	if p.has("intl"):
		u *= InternationalProspects.SCOUT_UNCERTAINTY   # raw and unfamiliar: a wider read
	var ov_mid := clampi(int(round(float(ov) + _normal(_key(p, club, seed, "ovr")) * OVR_SD * certainty * u)), 1, 99)
	var pot_mid := clampi(int(round(float(pot) + _normal(_key(p, club, seed, "pot")) * POT_SD * certainty * u)), ov_mid, 99)
	# The half widths in OVR points (2|3 and 3|4 before the 12 Dec rescale).
	var base_ov_half := 1.44 if certainty < 0.82 else 2.16
	var base_pot_half := 2.16 if certainty < 0.82 else 2.88
	var ov_half := maxi(1, int(round(base_ov_half * u)))
	var pot_half := maxi(1, int(round(base_pot_half * u)))
	return {
		"overall_mid": ov_mid,
		"potential_mid": pot_mid,
		"overall": [maxi(1, ov_mid - ov_half), mini(99, ov_mid + ov_half)],
		"potential": [maxi(ov_mid, pot_mid - pot_half), mini(99, pot_mid + pot_half)],
	}


## The club's OVR midpoint for him.
static func estimated_overall(p: Dictionary, club: String, seed: int, uncertainty_mult := 1.0) -> int:
	return int(projection(p, club, seed, uncertainty_mult)["overall_mid"])


## The club's POT midpoint for him.
static func estimated_potential(p: Dictionary, club: String, seed: int, uncertainty_mult := 1.0) -> int:
	return int(projection(p, club, seed, uncertainty_mult)["potential_mid"])


## The club's read of his worth: OVR and POT midpoints blended by pot_weight.
static func scouted_worth(p: Dictionary, club: String, seed: int, pot_weight: float, uncertainty_mult := 1.0) -> float:
	var view := projection(p, club, seed, uncertainty_mult)
	var ov := float(view["overall_mid"])
	var pot := maxf(ov, float(view["potential_mid"]))
	return ov * (1.0 - pot_weight) + pot * pot_weight


## Another club's player, read by your recruiters: his potential as a range
## centred on their estimate. Fresh to the league it is as wide as a
## prospect's; every senior game narrows it, to under a third by 150 games,
## and the recruiting budget sharpens or blurs it ({"mid", "range"}).
static func pot_read(p: Dictionary, club: String, seed: int, uncertainty_mult := 1.0) -> Dictionary:
	var ov := int(Rating.ovr(p, 64))
	var sd := _pot_read_sd(p, uncertainty_mult)
	var mid := _pot_read_mid(p, ov, sd, _normal(_key(p, club, seed, "seasonpot")))
	var half := maxi(1, int(round(sd * 0.8)))
	return {"mid": mid, "range": [maxi(ov, mid - half), mini(99, mid + half)]}


## The spread of a club's read of another club's player: a prospect's when he is
## new to the league, narrower with every senior game (pot_read).
static func _pot_read_sd(p: Dictionary, uncertainty_mult: float) -> float:
	var games := float((p.get("career", {}) as Dictionary).get("games", p.get("gm", 0.0)))
	return POT_SD * clampf(1.0 - games / 150.0, 0.3, 1.0) * maxf(0.25, float(uncertainty_mult))


## The middle of that read, for the club's draw `z` on him.
static func _pot_read_mid(p: Dictionary, ov: int, sd: float, z: float) -> int:
	return clampi(int(round(float(maxi(ov, int(p.get("potential", ov)))) + z * sd)), ov, 99)


## A club's scouts, for judging players in a trade (row 219, director
## 2026-12-30: "Same as you"): it knows its own players' POT exactly and reads
## every other club's as you read theirs (pot_read, the same draw, the same
## narrowing with games, its own Recruiting money). {"club", "seed", "mult",
## "draws": {player id: its draw on him}, so a market asks for each once}.
static func eye(club: String, seed: int, uncertainty_mult := 1.0) -> Dictionary:
	return {"club": club, "seed": seed, "mult": uncertainty_mult, "draws": {}}


## Is `p` someone the club behind `scouts` has to read? Never its own player;
## with no scouts given ({}), nobody.
static func reads(p: Dictionary, scouts: Dictionary) -> bool:
	return not scouts.is_empty() and str(p.get("club", "")) != str(scouts["club"])


## The POT the club behind `scouts` (eye) judges `p` on: his own for its
## players, the middle of its read (pot_read's "mid") for anyone else.
static func pot_for(p: Dictionary, scouts: Dictionary) -> int:
	var ov := int(Rating.ovr(p, 64))
	if not reads(p, scouts):
		return maxi(ov, int(p.get("potential", ov)))
	var draws: Dictionary = scouts["draws"]
	var id := str(p.get("id", ""))
	if not draws.has(id):
		draws[id] = _normal(_key(p, str(scouts["club"]), int(scouts["seed"]), "seasonpot"))
	return _pot_read_mid(p, ov, _pot_read_sd(p, float(scouts["mult"])), float(draws[id]))


## A prospect as `club`'s scouts read him (projection): the same kid with every
## ability moved to their OVR and their POT in place of his. What a club prices
## this year's picks on in a trade. The prospect underneath never changes.
static func read_copy(p: Dictionary, club: String, seed: int, uncertainty_mult := 1.0) -> Dictionary:
	if (p.get("attr", {}) as Dictionary).is_empty():
		return p
	var view := projection(p, club, seed, uncertainty_mult)
	var q: Dictionary = p.duplicate()
	var miss := int(view["overall_mid"]) - int(Rating.ovr(p, 64))
	if miss != 0:
		q["attr"] = Rating.shift_to(p["attr"], Rating.apos_of(p), float(Rating.ovr_at_own(p, 0)) + float(miss))
		if (p["attr"] as Dictionary).has("durability"):
			q["attr"]["durability"] = p["attr"]["durability"]
	q["potential"] = int(view["potential_mid"])
	return q


## A range as "low-high"; "-" when there is none.
static func range_text(values: Array) -> String:
	if values.size() < 2:
		return "-"
	return "%d-%d" % [int(values[0]), int(values[1])]


## A short Combine report built only from attributes the football model
## actually uses. We deliberately do not invent fake 20m-sprint seconds or
## vertical-jump centimetres that the simulation does not model.
static func combine_lines(p: Dictionary, club: String, seed: int, uncertainty_mult := 1.0) -> Array:
	var a: Dictionary = p.get("attr", {})
	if a.is_empty():
		return []
	var movement := 0.65 * float(a.get("speed", 50)) + 0.35 * float(a.get("pressure", 50))
	var repeat := 0.65 * float(a.get("pressure", 50)) + 0.35 * float(a.get("endurance", 50))
	var height_score := _height_score(float(p.get("height_cm", 0.0)))
	var aerial := 0.45 * float(a.get("contested_marking", 50)) + 0.35 * float(a.get("contested_ball", 50)) + 0.20 * height_score
	var role := str(p.get("role", "MID"))
	var craft := 50.0
	var craft_label := "Football craft"
	match role:
		"MID":
			craft_label = "Inside work"
			craft = 0.60 * float(a.get("contested_ball", 50)) + 0.25 * Attributes.disposal_of(a) + 0.15 * float(a.get("pressure", 50))
		"DEF":
			craft_label = "Defensive craft"
			craft = 0.55 * float(a.get("reading_play", 50)) + 0.30 * float(a.get("pressure", 50)) + 0.15 * float(a.get("contested_ball", 50))
		"FWD":
			craft_label = "Forward craft"
			craft = 0.45 * float(a.get("forward_craft", 50)) + 0.25 * float(a.get("contested_marking", 50)) + 0.20 * float(a.get("vision", 50)) + 0.10 * float(a.get("goalkicking", 50))
		"RUCK":
			craft_label = "Ruck craft"
			craft = 0.70 * float(a.get("ruck", 50)) + 0.20 * float(a.get("contested_ball", 50)) + 0.10 * height_score
			aerial = 0.45 * float(a.get("ruck", 50)) + 0.30 * float(a.get("contested_ball", 50)) + 0.15 * float(a.get("contested_marking", 50)) + 0.10 * height_score
	return [
		_line("Movement", movement, p, club, seed, "move", uncertainty_mult),
		_line("Repeat effort", repeat, p, club, seed, "repeat", uncertainty_mult),
		_line("Aerial / contest", aerial, p, club, seed, "aerial", uncertainty_mult),
		_line(craft_label, craft, p, club, seed, "craft", uncertainty_mult),
	]


## One scouting line: its label and the club's grade.
static func _line(label: String, score: float, p: Dictionary, club: String, seed: int, suffix: String,
		uncertainty_mult := 1.0) -> Dictionary:
	return {"label": label, "grade": _grade(_seen(score, p, club, seed, suffix, uncertainty_mult))}


## The scouts' read of one ability: the true score plus this club's error.
static func _seen(score: float, p: Dictionary, club: String, seed: int, suffix: String,
		uncertainty_mult := 1.0) -> float:
	return clampf(score + _normal(_key(p, club, seed, suffix)) * COMBINE_NOISE * maxf(0.25, uncertainty_mult), 1.0, 99.0)


## The scouts' read (0-100) of the three abilities the Combine also tests -
## movement, repeat effort, aerial/contest - before it becomes a grade:
## {"move", "repeat", "aerial"}, the same numbers combine_lines grades. {}
## without a football model.
static func combine_seen(p: Dictionary, club: String, seed: int, uncertainty_mult := 1.0) -> Dictionary:
	if (p.get("attr", {}) as Dictionary).is_empty():
		return {}
	var r := Combine.reads(p)
	return {"move": _seen(float(r["move"]), p, club, seed, "move", uncertainty_mult),
			"repeat": _seen(float(r["repeat"]), p, club, seed, "repeat", uncertainty_mult),
			"aerial": _seen(float(r["aerial"]), p, club, seed, "aerial", uncertainty_mult)}


## A score's grade, "Standout" to "Below average".
static func _grade(score: float) -> String:
	if score >= 78.0:
		return "Standout"
	if score >= 68.0:
		return "Strong"
	if score >= 58.0:
		return "Above average"
	if score >= 46.0:
		return "Solid"
	if score >= 36.0:
		return "Developing"
	return "Below average"


## Height on a 1-99 scale from 170 cm; 50 when unknown.
static func _height_score(height: float) -> float:
	if height <= 0.0:
		return 50.0
	return clampf((height - 170.0) / 38.0 * 100.0, 1.0, 99.0)


## Consensus-ranked prospects are better known. The range still exists, but
## the top of the pool is less noisy than a late speculative prospect.
static func _certainty(p: Dictionary) -> float:
	var rank := maxi(1, int(p.get("draft_rank", 40)))
	return lerpf(0.65, 1.0, clampf(float(rank - 1) / 39.0, 0.0, 1.0))


## The key for one of the club's reads.
static func _key(p: Dictionary, club: String, seed: int, suffix: String) -> String:
	return "%d|%s|%s|%s" % [seed, club, str(p.get("id", "")), suffix]


## A repeatable draw in 0-1 from key.
static func _unit(key: String) -> float:
	# Avalanche String.hash() before using it as a random draw. Nearby keys
	# ("ovr" / "pot", adjacent prospect IDs) should not produce nearby errors.
	var h := key.hash() & 0xFFFFFFFF
	h ^= h >> 16
	h = (h * 0x85ebca6b) & 0xFFFFFFFF
	h ^= h >> 13
	h = (h * 0xc2b2ae35) & 0xFFFFFFFF
	h ^= h >> 16
	return float(h & 0xFFFFFF) / float(0x1000000)


## A repeatable standard normal draw from key, within ERROR_CLAMP.
static func _normal(key: String) -> float:
	var u1 := maxf(0.000001, _unit("a|" + key))
	var u2 := _unit("b|" + key)
	var z := sqrt(-2.0 * log(u1)) * cos(TAU * u2)
	return clampf(z, -ERROR_CLAMP, ERROR_CLAMP)