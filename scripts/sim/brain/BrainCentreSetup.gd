class_name BrainCentreSetup
extends RefCounted
## Where the 36 stand when the umpire throws the ball up (footballing-brain N3,
## TODO row 232, plan fix 1: the only centre-only code is the legal setup
## before the throw). Pure static functions, no static state: everything comes
## in as arguments, so background matches share nothing.
##
## Frame: BrainGround's (origin the goals' midpoint, x along the goals). The
## home side (side 1) attacks the +x goal, the away side (side -1) the -x goal.
## "Left" and "right" are a man's own as he faces his attacking goal; the slot
## names (FormationView.SLOTS: BPL, IR, WR ...) use the same sides.
##
## Sourced (data/brain line ids):
## - Laws: six a side in each 50, four a side in the square with the ruck one
##   of them, one a side in each wing area, the ruck inside the ten metre
##   circle in his defensive half, nobody else inside it (phases P1, LAWS26);
##   the 50 x 50 m square (centre_square_m), the 10 m circle
##   (ten_metre_circle_m), the arc (fifty_arc_m); mids at least 5 m from the
##   middle (mid_nearest_m) and inside the square (mid_furthest_m).
##   The wing areas are shaded on the Laws' Diagram 2 and no line gives their
##   shape, so problems_of checks only what any shape must give: of each
##   side's men outside both 50s and the square, one stands on each side of
##   the line through the goals.
## - The ruck with his heels on the back of the ten metre circle, so his middle
##   is half a body (ruck_half_width_m, GRYKO18) inside its line
##   (ruck_starts, DIR-2026-12-12-RUCKPLACE).
## - Each mid from toes on that circle's edge (his middle half a body outside
##   it) to 3 m further back (mid_back_m, DIR-2026-12-12-MIDPLACE).
## - Each wing on the square's line level with the ball, beside his opponent,
##   each an arm's reach (gather_reach) on his own defensive side (wing_starts,
##   DIR-2026-12-12-WINGPLACE).
##   Nothing here is set from grand final film; its measured places
##   (ruck_at_throw_m, mid_at_throw_m, wing_at_throw_m) are checks only.
## - The five forwards besides the man in the goal square 30-50 m from goal,
##   the highest 40-50 m [SEAK23, AFL-WASH19] (fwd_from_goal_m,
##   fwd_highest_from_goal_m).
## - One mid ahead of the circle, one behind, one level on the ruck's hitting
##   side [ABC24]: the level mid where his ruck taps it, back over the shoulder
##   of the ruck's own hand (DIR-2026-12-09-HAND, left_handed_share):
##   BrainData.hand_of, so a real ruck is right-handed unless a source says
##   otherwise and a new one left-handed about 1 in 10. The three as the
##   director's picked board draws them (c1_places_board, part 2): the one
##   behind straight behind his ruck, at least an arm's reach further back than
##   the edge; the one ahead beside the other ruck. That is a side with no
##   roles; with roles (BrainRoles) each mid starts an arm's reach from the man
##   he minds, as opposing mids do [GF26] (mid_pairs, mid_stance; _mid_places).
## - Each back one arm's reach (gather_reach, TOPEND10) nearer the goal he
##   defends than his man, on the line from his man to that goal's middle
##   ("close", "slightly goalside" [AFL-WASH19, WAFB14]; the distance
##   DIR-2026-12-11-BACKS). Nearer goal keeps him inside the 50 m arc, and on
##   an oval on the ground; on a traced line with a dent near the goal he could
##   step over it, and problems_of names him. Who his man is comes from the game's own
##   team sheet: the forward whose slot mirrors his (FormationView.SLOTS, BPL
##   against FPR, CB against HFF ...).
##
## - The sixth forward (FF) in the middle of the goal square, on the line
##   through the goals, 4.5 m out (fwd_goal_square_m; DIR-2026-12-09-SIXTH,
##   SEAK23). The back who mirrors him (FB) stands an arm's reach goal side of
##   him, nearer the goal line.
## - Nobody stands inside another man: any two middles are at least a shoulder's
##   width apart (twice radius_m, DIR-2026-12-13-SOLID).
##
## NOT RULED (each is an agent's pick inside the sourced limits, listed so the
## director can rule; see PICKS). Nothing here decides who wins anything.

const PICKS := [
	"each mid's distance back, and each forward's from goal, drawn evenly inside its range",
	"with roles: a pair of mids where each ruck taps it, a side with a Playmaker choosing first; the third pair behind one ruck or the other, even chances; a Defensive mid the one beside, goal side of his man",
	"ruck and behind mid on the line through the goals",
	"the level mid halfway round from straight behind his ruck to straight out on the hitting side (45 degrees), where a tap back over that shoulder goes",
	"the ahead mid an arm's reach to the side of the line through the goals, on the side the other ruck taps to",
	"C ahead, the other inside mid behind",
	"HFF is the highest forward",
	"each forward's angle off the line through the goals drawn evenly from 0 to 90 degrees (straight out from goal to square across), on his slot's side; HFF (a middle slot) gets his side by a 50/50 draw",
	"a forward's draw that lands off the ground, outside his 50 or in the square, or that would stand him or his back inside another man, is drawn again (up to 64 times)",
]
## Lines no data/brain file has yet; what each leaves out.
const GAPS := [
	"forwards' angles: tracking's five repeated forward places (left, high, middle, deep, right; SEAK23) have no metres or angles, so the angle is the PICKS draw",
	"wing area's shape (Law 13.1, Diagram 2): only the side of the ground is checked",
]
## Draws allowed to find a forward place before giving up. A sampling
## setting, not football.
const TRIES := 64
## How many ways round his man a mid's place beside him is looked for.
const BESIDE_WAYS := 36
const FORWARDS := ["FF", "HFF", "HFFL", "HFFR", "FPL", "FPR"]
const BACKS := ["FB", "CB", "BPL", "BPR", "HBFL", "HBFR"]
## Slots no line places yet. Empty since the director placed FF in the goal
## square (DIR-2026-12-09-SIXTH); kept so a future gap can leave a man out.
const UNPLACED: Array[String] = []


## Place both sides. `home` and `away` are FormationView.assign() lists (bench
## entries are skipped). Returns {men: Array, problems: Array, left_out:
## Array}; each man is {side, slot, player, at: Vector2}; each left-out man is
## {side, slot, why}. A man is left out when a gap leaves his place unknown;
## a problem means the setup is not legal to play and `men` may be short.
static func place(ground: BrainGround, data: BrainData, home: Array, away: Array,
		rng: RandomNumberGenerator) -> Dictionary:
	var out := {"men": [], "problems": [], "left_out": []}
	var problems: Array = out["problems"]
	var left_out: Array = out["left_out"]
	if not data.ok():
		problems.append("setup: the brain's data did not read clean: %s" % str(data.errors))
		return out
	if not ground.ok():
		problems.append_array(ground.problems)
		return out
	var n := _numbers(data)
	if n.is_empty():
		problems.append("setup: missing sourced lines %s" % str(data.missing))
		return out
	# Both rucks' hands first: each side's mids stand by its own ruck's and the
	# other's.
	var slots := {}
	var hands := {}
	for pair in [[home, 1], [away, -1]]:
		var by_slot := _by_slot(pair[0] as Array)
		var side: int = pair[1]
		if by_slot.size() != 18:
			problems.append("side %d: %d men in slots, not 18" % [side, by_slot.size()])
			return _refused(out)
		var ruck := by_slot["RUCK"] as Dictionary
		var hand := data.hand_of(ruck)
		if hand == "":
			problems.append("side %d: the ruck's hand is not known: %s" % [side, data.hand_unknown_why(ruck)])
			return _refused(out)
		slots[side] = by_slot
		hands[side] = hand
	var forward_at := {}
	var who := _mid_places(slots, hands, rng)
	for side in [1, -1]:
		var placed := _place_side(ground, n, slots[side], side, hands[side], hands[-side], who[side], rng, problems, left_out)
		for man in placed:
			if FORWARDS.has(str(man["slot"])):
				forward_at["%d:%s" % [side, man["slot"]]] = man["at"]
		(out["men"] as Array).append_array(placed)
	# Each back an arm's reach goal side of the forward he mirrors, on the line
	# from that forward to the middle of the goal the back defends.
	var mirror := _mirror_pairs()
	var kept: Array = []
	for man in out["men"]:
		if not BACKS.has(str(man["slot"])):
			kept.append(man)
			continue
		var his_man := str(mirror[str(man["slot"])])
		var key := "%d:%s" % [-int(man["side"]), his_man]
		if forward_at.has(key):
			man["at"] = _back_of(forward_at[key], ground.goal_centre(-int(man["side"])), float(n["reach"]))
			kept.append(man)
		elif UNPLACED.has(his_man):
			left_out.append({"side": man["side"], "slot": man["slot"],
					"why": "his man (%s) is left out" % his_man})
		else:
			problems.append("side %d %s: his man was not placed" % [man["side"], man["slot"]])
	out["men"] = kept
	for side in [1, -1]:
		for slot in who[side]:
			if not str(who[side][slot]).begins_with("beside "):
				continue
			var his := str(who[side][slot]).trim_prefix("beside ")
			var at := _beside(ground, n, kept, side, his)
			if at.is_finite():
				kept.append({"side": side, "slot": slot, "player": slots[side][slot], "at": at})
			else:
				problems.append("side %d %s: no place beside his man (%s)" % [side, slot, his])
	return out


## Where a mid of `side` starts beside the other side's `his_slot`
## among `men`: an arm's reach from him on his own defensive side, as a wing
## stands beside his, or the nearest way round him from there that the Laws and
## the other men leave free. INF when there is none.
static func _beside(ground: BrainGround, n: Dictionary, men: Array, side: int, his_slot: String) -> Vector2:
	var his := Vector2.INF
	var taken: Array = []
	for m in men:
		taken.append(m["at"])
		if int(m["side"]) == -side and str(m["slot"]) == his_slot:
			his = m["at"]
	if not his.is_finite():
		return Vector2.INF
	for k in range(BESIDE_WAYS):
		# Straight behind him first, then a step either way round.
		var turn := PI / float(BESIDE_WAYS) * float((k + 1) / 2 * 2) * (1.0 if k % 2 == 1 else -1.0)
		var at := his + Vector2(-float(side) * float(n["reach"]), 0.0).rotated(turn)
		if at.length() >= float(n["mid"][0]) and at.length() <= float(n["furthest"]) and ground.in_centre_square(at) \
				and not ground.in_ten_metre_circle(at) and _clear_of(taken, [at], float(n["wide"])):
			return at
	return Vector2.INF


## What makes `men` an illegal centre setup on `ground`, as sentences.
## `left_out` (place()'s list) names men a gap kept off the ground: a left-out
## forward or back is not counted against his side's 18 or his 50's six; any
## other left-out man still counts as missing.
static func problems_of(ground: BrainGround, data: BrainData, men: Array, left_out: Array = []) -> Array:
	var out: Array = []
	if not data.ok():
		return ["setup check: the brain's data did not read clean"]
	for side in [1, -1]:
		var mine: Array = men.filter(func(m): return int(m["side"]) == side)
		var gone_fwd := 0
		var gone_back := 0
		for g in left_out:
			if int(g["side"]) != side:
				continue
			if FORWARDS.has(str(g["slot"])):
				gone_fwd += 1
			elif BACKS.has(str(g["slot"])):
				gone_back += 1
		var want_men := int(data.need("players_a_side")) - gone_fwd - gone_back
		if mine.size() != want_men:
			out.append("side %d: %d men on the ground, not %d" % [side, mine.size(), want_men])
		var rucks: Array = mine.filter(func(m): return str(m["slot"]) == "RUCK")
		var want_rucks := int(data.need("rucks_a_side"))
		if rucks.size() != want_rucks:
			out.append("side %d: %d rucks, not %d" % [side, rucks.size(), want_rucks])
		var fifty_for := 0
		var fifty_back := 0
		var square := 0
		var ruck_in_square := false
		var wing_left := 0
		var wing_right := 0
		for m in mine:
			var p: Vector2 = m["at"]
			if not ground.on_ground(p):
				out.append("side %d %s: off the ground at %s" % [side, m["slot"], str(p)])
			var in_for := ground.in_fifty(p, side)
			var in_back := ground.in_fifty(p, -side)
			var in_sq := ground.in_centre_square(p)
			if in_for:
				fifty_for += 1
			if in_back:
				fifty_back += 1
			if in_sq:
				square += 1
				if str(m["slot"]) == "RUCK":
					ruck_in_square = true
			if not in_for and not in_back and not in_sq:
				if p.y > 0.0:
					wing_right += 1
				elif p.y < 0.0:
					wing_left += 1
				else:
					out.append("side %d %s: outside the 50s and the square, on neither wing (%s)" % [side, m["slot"], str(p)])
			if str(m["slot"]) == "RUCK":
				if not ground.in_ten_metre_circle(p) or p.x * float(side) >= 0.0:
					out.append("side %d ruck: not in the ten metre circle in his defensive half (%s)" % [side, str(p)])
			elif ground.in_ten_metre_circle(p):
				out.append("side %d %s: inside the ten metre circle before the throw (%s)" % [side, m["slot"], str(p)])
		var fifty := int(data.need("fifty_a_side"))
		var sq_want := int(data.need("square_a_side"))
		var wing_want := int(data.need("wing_area_a_side"))
		if fifty_for != fifty - gone_fwd or fifty_back != fifty - gone_back:
			out.append("side %d: %d in the forward 50 and %d in the back 50, not %d and %d" % [side, fifty_for,
					fifty_back, fifty - gone_fwd, fifty - gone_back])
		if square != sq_want or not ruck_in_square:
			out.append("side %d: %d in the centre square (ruck in it: %s), not %d with the ruck" % [side, square,
					ruck_in_square, sq_want])
		if wing_left != wing_want or wing_right != wing_want:
			out.append("side %d: %d and %d in the two wing areas, not %d in each" % [side, wing_left, wing_right,
					wing_want])
	var wide := data.need("radius_m") * 2.0
	if is_nan(wide):
		out.append("setup check: no sourced radius_m, so whether two men stand in the same place is not known")
		return out
	for i in men.size():
		for j in range(i + 1, men.size()):
			var gap := (men[i]["at"] as Vector2).distance_to(men[j]["at"])
			if gap < wide:
				out.append("side %d %s and side %d %s: in the same place, %.2f m apart" % [men[i]["side"], men[i]["slot"],
						men[j]["side"], men[j]["slot"], gap])
	return out


static func _numbers(data: BrainData) -> Dictionary:
	var n := {
		"half_sq": data.need("centre_square_m") * 0.5,
		"half_circle": data.need("ten_metre_circle_m") * 0.5,
		"nearest": data.need("mid_nearest_m"),
		"furthest": data.need("mid_furthest_m"),
		"arc": data.need("fifty_arc_m"),
		"half_body": data.need("ruck_half_width_m"),
		"back": data.need_range("mid_back_m"),
		"fwd": data.need_range("fwd_from_goal_m"),
		"high": data.need_range("fwd_highest_from_goal_m"),
		"square": data.need("fwd_goal_square_m"),
		# How far goal side of his man a back stands (DIR-2026-12-11-BACKS), and
		# an arm's length between men in the middle and on the wings.
		"reach": data.need("gather_reach"),
		# How near two men's middles may be (DIR-2026-12-13-SOLID).
		"wide": data.need("radius_m") * 2.0,
		# Read here so a missing line refuses every setup, not only one with a
		# new ruck in it (BrainData.hand_of reads it for each ruck).
		"left_share": data.need("left_handed_share"),
	}
	for k in n:
		var v = n[k]
		if (v is float and is_nan(v)) or (v is Array and (v as Array).is_empty()):
			return {}
	n["ruck"] = n["half_circle"] - n["half_body"]
	# Each range cut to what the Laws allow. The man behind his ruck starts an
	# arm's length further back, so he is off his heels.
	var edge: float = n["nearest"] + n["half_body"]
	n["mid"] = [edge + n["back"][0], minf(edge + n["back"][1], n["furthest"])]
	n["behind"] = [n["mid"][0] + n["reach"], n["mid"][1]]
	n["fwd"] = [n["fwd"][0], minf(n["fwd"][1], n["arc"])]
	n["high"] = [n["high"][0], minf(n["high"][1], n["arc"])]
	for k in ["mid", "behind", "fwd", "high"]:
		if float(n[k][0]) > float(n[k][1]):
			return {}
	return n


## A refused setup places nobody: drop what the home side already placed.
static func _refused(out: Dictionary) -> Dictionary:
	(out["men"] as Array).clear()
	(out["left_out"] as Array).clear()
	return out


static func _by_slot(placed: Array) -> Dictionary:
	var out := {}
	for e in placed:
		if bool(e.get("bench", false)):
			continue
		out[str((e["slot"] as Dictionary)["key"])] = e["player"]
	return out


static func _draw(rng: RandomNumberGenerator, r: Array) -> float:
	return rng.randf_range(float(r[0]), float(r[1]))


## The side of the ground a slot plays: -1 left, 1 right, 0 middle, as he
## faces his attacking goal (FormationView.SLOTS' own "at" across).
static func _slot_side(key: String) -> int:
	for slot in FormationView.SLOTS:
		if str(slot["key"]) == key:
			return int(signf((slot["at"] as Vector2).y))
	return 0


## Each back's man: the forward slot whose team-sheet place mirrors his.
static func _mirror_pairs() -> Dictionary:
	var at := {}
	for slot in FormationView.SLOTS:
		at[str(slot["key"])] = slot["at"]
	var out := {}
	for b in BACKS:
		var best := ""
		var best_d := INF
		for f in FORWARDS:
			var d: float = (-(at[b] as Vector2)).distance_to(at[f] as Vector2)
			if d < best_d:
				best_d = d
				best = f
		out[b] = best
	return out


## Where the back on a forward at `his_at` stands: `reach` from him toward the
## middle of `goal`, which he defends.
static func _back_of(his_at: Vector2, goal: Vector2, reach: float) -> Vector2:
	return his_at + (goal - his_at).normalized() * reach


## True when nobody already at `taken` is nearer than `wide` to any of `places`.
static func _clear_of(taken: Array, places: Array, wide: float) -> bool:
	for p in places:
		for t in taken:
			if (p as Vector2).distance_to(t) < wide:
				return false
	return true


## A man's own side (-1 left, 1 right) on the ground's y for a side attacking
## +x (side 1) or -x (side -1).
static func _world_y(own: float, side: int) -> float:
	return own * float(side)


## Where each mid starts: {1: {slot: place}, -1: {slot: place}}, a place one of
## "level", "ahead", "behind", "over" (in front of the other ruck's back) or
## "beside <slot>" (by the man he goes head to head with).
## With no roles on either side, the men the team sheet has there: the level mid
## on his ruck's hitting side, C ahead, the other inside mid behind.
## With roles each mid stands beside the man he goes head to head with
## (BrainRoles.minded), as opposing mids do [GF26]: a pair where each ruck taps
## to, his own Playmaker there if he has one, and the third pair behind one ruck
## or the other by a 50/50 draw [ABC24: some clubs put two behind or two ahead].
## Of a pair the man whose ruck is there has the place and the other stands
## beside him, but a Defensive mid is always the one beside.
static func _mid_places(slots: Dictionary, hands: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var level := {}
	var out := {}
	for side in [1, -1]:
		level[side] = "IL" if hands[side] == "L" else "IR"
		out[side] = {level[side]: "level", "C": "ahead", ("IR" if level[side] == "IL" else "IL"): "behind"}
	var his := BrainRoles.minded(slots[1], slots[-1], BrainPlayer.opposites())
	if his.is_empty():
		return out
	var parts := {1: BrainRoles.parts_of(slots[1]), -1: BrainRoles.parts_of(slots[-1])}
	var left: Array = BrainRoles.MIDS.map(func(m): return {1: m, -1: his[m]})
	# Who chooses his pair first: a side with a Playmaker, else a 50/50 draw.
	var first := 1 if rng.randf() < 0.5 else -1
	if parts[-first].values().has(BrainRoles.PLAYMAKER) and not parts[first].values().has(BrainRoles.PLAYMAKER):
		first = -first
	var pairs: Array = []
	for side in [first, -first]:
		var order: Array = [level[side], "C", "IR" if level[side] == "IL" else "IL"]
		var best := {}
		for pair in left:
			var part := str(parts[side][pair[side]])
			var worth := (10 if part == BrainRoles.PLAYMAKER else (0 if part == BrainRoles.DEFENSIVE else 5)) - order.find(pair[side])
			if best.is_empty() or worth > int(best["worth"]):
				best = {"worth": worth, "pair": pair}
		pairs.append([side, "level", "ahead", best["pair"]])
		left.erase(best["pair"])
	pairs.append([1 if rng.randf() < 0.5 else -1, "behind", "over", left[0]])
	out = {1: {}, -1: {}}
	for p in pairs:
		var side: int = p[0]
		var pair: Dictionary = p[3]
		# The man whose ruck is there has the place, unless he is the one who tags.
		if parts[side][pair[side]] == BrainRoles.DEFENSIVE and parts[-side][pair[-side]] != BrainRoles.DEFENSIVE:
			out[-side][pair[-side]] = p[2]
			out[side][pair[side]] = "beside " + str(pair[-side])
		else:
			out[side][pair[side]] = p[1]
			out[-side][pair[-side]] = "beside " + str(pair[side])
	return out


## `hand` is the ruck's own hand, "R" or "L" (BrainData.hand_of), `other_hand`
## the other side's ruck's; `places` where each of his mids starts (_mid_places),
## those beside their man placed once everyone else is.
static func _place_side(ground: BrainGround, n: Dictionary, by_slot: Dictionary, side: int, hand: String,
		other_hand: String, places: Dictionary, rng: RandomNumberGenerator, problems: Array, left_out: Array) -> Array:
	var men: Array = []
	var s := float(side)
	var add := func(slot: String, at: Vector2) -> void:
		men.append({"side": side, "slot": slot, "player": by_slot[slot], "at": at})
	# The ruck: his defensive half, on the line through the goals.
	add.call("RUCK", Vector2(-s * float(n["ruck"]), 0.0))
	# The level mid where his ruck taps it: back over the shoulder of the
	# ruck's own hand.
	var hand_y := _world_y(-1.0 if hand == "L" else 1.0, side)
	var who := {}
	for slot in places:
		who[places[slot]] = slot
	if who.has("level"):
		add.call(who["level"], Vector2(-s, hand_y).normalized() * _draw(rng, n["mid"]))
	# The mid ahead: beside the other ruck, on the side that ruck taps to.
	var off: float = n["reach"]
	if who.has("ahead"):
		var out_m := _draw(rng, n["mid"])
		add.call(who["ahead"], Vector2(s * sqrt(out_m * out_m - off * off),
				_world_y(-1.0 if other_hand == "L" else 1.0, -side) * off))
	if who.has("behind"):
		add.call(who["behind"], Vector2(-s * _draw(rng, n["behind"]), 0.0))
	# By the man behind the other ruck, on the side of him the mid ahead is not.
	if who.has("over"):
		var out_o := _draw(rng, n["mid"])
		add.call(who["over"], Vector2(s * sqrt(out_o * out_o - off * off),
				_world_y(1.0 if other_hand == "L" else -1.0, -side) * off))
	# The wings on the square's lines level with the ball, each on his own side
	# of the ground and an arm's length on his own defensive side.
	for w in ["WL", "WR"]:
		add.call(w, Vector2(-s * off, _world_y(float(_slot_side(w)), side) * float(n["half_sq"])))
	# The forwards, measured from the centre of the goal they attack, each with
	# the place his back will take, so no two of them stand inside one another.
	var goal := ground.goal_centre(side)
	var taken: Array = []
	for f in FORWARDS:
		if UNPLACED.has(f):
			left_out.append({"side": side, "slot": f, "why": "no line places him"})
			continue
		if f == "FF":
			var at := goal + Vector2(-s * float(n["square"]), 0.0)
			add.call(f, at)
			taken.append_array([at, _back_of(at, goal, off)])
			continue
		var band: Array = n["high"] if f == "HFF" else n["fwd"]
		var own := float(_slot_side(f))
		var found := false
		for i in TRIES:
			var d := _draw(rng, band)
			var ang := rng.randf_range(0.0, PI * 0.5)
			var across := own if own != 0.0 else (1.0 if rng.randf() < 0.5 else -1.0)
			var p := goal + Vector2(-s * d * cos(ang), _world_y(across, side) * d * sin(ang))
			# Checked as stored: a draw on the 50 m line can round to just past it.
			if not ground.in_fifty(p, side) or ground.in_centre_square(p):
				continue
			var two := [p, _back_of(p, goal, off)]
			if _clear_of(taken, two, float(n["wide"])):
				add.call(f, p)
				taken.append_array(two)
				found = true
				break
		if not found:
			problems.append("side %d %s: no place on the ground %s-%s m from goal" % [side, f, band[0], band[1]])
	# The backs take their places once both sides' forwards stand (place()):
	# added here at the middle, moved there.
	for b in BACKS:
		add.call(b, Vector2.ZERO)
	return men
