class_name MatchDirector
extends RefCounted
## Visual interpretation of a MatchSim event log.
##
## MatchSim decides everything that happens. Its log says who had the ball,
## where along the ground (fp, metres, side 0 attacking +x) and what they did.
## The director decides only how that looks: where across the ground the
## ball goes, how long it is in the air, who leads to it and who chases, how
## the teams hold their shape, and how stoppages and restarts are staged. It
## never reads or changes MatchSim, never writes to an event, and draws from
## its own random stream, so replaying a match cannot change it.
##
## Each event becomes a beat: a short list of phases (a kick in flight, a
## receiver collecting, the event itself, the carrier running on). The event
## is released to the match screen at the phase where it visibly happens: a
## mark when the ball is caught, a goal when it crosses the line.
##
## Shapes follow what real footage shows (see docs/MATCH_VIEW.md): most of the
## ground holds a structure and barely moves while six to ten players work
## around the ball; every player pairs with an opponent and one defender
## sits loose; centre bounces set up 6-6-6; kick-ins face a zone.

## The event kinds that are a disposal or a mark: a man with the ball.
const DISPOSALS := ["handball", "kick", "mark"]
## The events whose man gathers a ball knocked loose: every pick-up the match names (director
## 2026-11-27, "Every pick-up"): a disposal's, a rebound's (the man who wins it back off the
## ground; seed 42, 1482 s: left out, he ran in flat out with the scrap and was upright on top
## of it, too fast to go down for it), and the man who takes it and kicks it inside 50, shoots
## at goal or turns it over. Each comes in at the pace he takes it on the run at (over 8 suite
## matches, 11 men ran over the loose ball with disposals alone, 1 with all of these). A clanger's
## man is not one: on the rating rebuild's seeded match the man named for a clanger after a goal
## was eased in at pick-up pace and never reached it, and the ball lay loose 6.2 s with nobody on
## it (picture_truth, tick 4208).
const GATHERS := ["handball", "kick", "mark", "rebound", "inside50", "goal", "behind"]
## Off-the-ball entries: an interchange, a coach's call, a player going off hurt, a positional
## switch (the midfield pillar moved in from another line, MatchSim._pillar_switch).
const META := ["sub", "moment", "injury", "switch"]
## In-match injuries (row 202 2e). MatchSim hurts a man at a minute of its own and logs it as
## his interchange ("sub", or the substitute coming on) and then the "injury". On TV he goes down
## in the last contest he was in, the play goes on around him, his trainers come out to him and
## he is helped or limps off to the interchange gate; his replacement comes on as he gets there
## (Laws of Australian Football 2026, 7.2(a): interchanges leave and enter through the
## Interchange Area). So the director looks HURT_LOOK events ahead: once the hurt man has had his
## last part in the play before the injury, he goes down where he is and takes no further part
## (_on_feet is false for him, so no phase picks him), lies DOWN_S director seconds, then walks to
## the gate at his kind's pace (HURT_WALK). The 3D oval draws the rest (Oval3DInjury). Looks only:
## it changes no event, and draws nothing from the presentation stream.
const HURT_LOOK := 60
## Director seconds he is down before he walks: a concussion longest (the doctor's check), a
## soft-tissue strain shortest (he is up and limping almost at once).
const DOWN_S := {"concussion": 26.0, "knee": 20.0, "ankle": 16.0, "foot": 16.0, "hip": 12.0,
		"back": 12.0, "shoulder": 12.0, "hand": 9.0, "hamstring": 9.0, "calf": 9.0, "quad": 9.0,
		"groin": 9.0}
## Director seconds he is down for an injury kind not in DOWN_S.
const DOWN_DEFAULT := 12.0
## m/s he walks off at: helped off on one leg slowest.
const HURT_WALK := {"knee": 1.0, "ankle": 1.0, "foot": 1.0, "concussion": 1.1}
## The pace (m/s) he walks off at for an injury kind not in HURT_WALK.
const HURT_WALK_DEFAULT := 1.25
## Director seconds a man running when he is hurt takes to come to a stop (about 2-3 m at a run).
const PULL_UP := 0.8
## Director seconds his two trainers are with him, once both have reached him, before he is up:
## the AFL's own trainers take this long over a man at the minimum (2025 broadcasts: a strain
## is checked and walked off, a knock to the head gets the doctor's questions).
const ATTEND := {"concussion": 14.0, "knee": 12.0, "ankle": 10.0, "foot": 10.0, "shoulder": 8.0}
## Director seconds his trainers are with him for an injury kind not in ATTEND.
const ATTEND_DEFAULT := 6.0
## The interchange gate in the director's metres: on the wing across from the main camera
## (Oval3D._gate; the 3D oval sets it as the ends change).
var gate := Vector2.ZERO
## token id -> {pid, kind, weeks, t0, at, k}: men hurt and going off, until their replacement
## takes the slot (_sub).
var hurt := {}
## The longest movement step (s); advance() splits a frame into steps no longer than this.
const SUBSTEP := 1.0 / 60.0
## Director seconds between refreshes of the teams' structure (_refresh_structure).
const STRUCTURE_EVERY := 0.45
## Presentation time runs this much faster than the movement model's own
## clock: a broadcast pace, so a match fits a few minutes at the default 4x.
const TEMPO := MatchMotion.TEMPO

## Positions in the attacking frame of a side: x toward the goal it attacks.
## Paired names (FB/FF, BPL/FPL, ...) sit on the same ground, so every player
## has a direct opponent.
const SLOTS := {
	"RUCK": [["R", Vector2(-2, 3)]],
	"MID": [["C", Vector2(3, -5)], ["RR", Vector2(-6, 9)], ["RV", Vector2(-9, -9)],
			["WL", Vector2(0, -40)], ["WR", Vector2(0, 40)]],
	# In the selection's spot order (TeamBuilder.SPOTS): the goal-square post,
	# the flanks, the pockets, the centre half post - so the key posts the
	# selection gives its key players are the ones he stands in.
	"DEF": [["FB", Vector2(-68, 0)], ["HBL", Vector2(-40, -30)], ["HBR", Vector2(-40, 30)],
			["BPL", Vector2(-62, -20)], ["BPR", Vector2(-62, 20)], ["CHB", Vector2(-44, 0)]],
	"FWD": [["FF", Vector2(66, 0)], ["HFL", Vector2(38, -30)], ["HFR", Vector2(38, 30)],
			["FPL", Vector2(60, -20)], ["FPR", Vector2(60, 20)], ["CHF", Vector2(42, 0)]],
}
## Spots, in a side's attacking frame, for players past the named slots of their line (slots X0, X1, ...).
const EXTRA_SLOTS := [Vector2(-20, -16), Vector2(20, 16), Vector2(-20, 16),
		Vector2(20, -16), Vector2(-28, 0), Vector2(28, 0), Vector2(0, -24), Vector2(0, 24)]
## Each slot's direct opponent's slot on the other side.
const OPPOSITE := {"FB": "FF", "BPL": "FPL", "BPR": "FPR", "CHB": "CHF", "HBL": "HFL",
		"HBR": "HFR", "FF": "FB", "FPL": "BPL", "FPR": "BPR", "CHF": "CHB", "HFL": "HBL",
		"HFR": "HBR", "C": "C", "RR": "RR", "RV": "RV", "WL": "WL", "WR": "WR", "R": "R"}

## Centre-bounce set-up (attacking frame): at most four per side in the
## centre square, wingers on the wings, six in each 50 m arc. Defenders stand
## goal-side of their forward.
const CENTRE := {
	"R": Vector2(-1.2, 0), "C": Vector2(-5, -5), "RR": Vector2(-5, 5), "RV": Vector2(-9, 0),
	"WL": Vector2(-1, -36), "WR": Vector2(-1, 36),
	"FB": Vector2(-72, 0), "BPL": Vector2(-68, -15), "BPR": Vector2(-68, 15),
	"CHB": Vector2(-47, 0), "HBL": Vector2(-51, -22), "HBR": Vector2(-51, 22),
	"FF": Vector2(70, 0), "FPL": Vector2(66, -15), "FPR": Vector2(66, 15),
	"CHF": Vector2(45, 0), "HFL": Vector2(49, -22), "HFR": Vector2(49, 22),
}
## The slots that start in the centre square at a centre bounce.
const SQUARE := ["R", "C", "RR", "RV"]

## The zone a side sets against a kick-in (attacking frame of the zoning side,
## so these lines sit in the kicking side's back half).
const ZONE := {
	"FWD": [Vector2(50, -30), Vector2(50, -10), Vector2(50, 10), Vector2(50, 30),
			Vector2(64, -12), Vector2(64, 12)],
	"MID": [Vector2(24, -38), Vector2(24, -22), Vector2(24, -7), Vector2(24, 7),
			Vector2(24, 22), Vector2(24, 38)],
	"DEF": [Vector2(-2, -30), Vector2(-2, -10), Vector2(-2, 10), Vector2(-2, 30),
			Vector2(-22, -8), Vector2(-22, 8)],
}

## The match's event log being staged (MatchSim's), never written to.
var events: Array = []
## Every player on the ground as a movement token (MatchMotion.make_token plus side, num, pid,
## slot and the rest); a token's id is its index here.
var tokens: Array = []          # every token; ids index this array
## Where the men lying in a tackle's take have a body part on the turf (the 3D view fills it each
## frame, Oval3DAnim._lying; empty in the flat view): runners keep off them (MatchMotion.keep_off).
var lying_spots := PackedVector2Array()
## The drawn ball: pos, h (height), mode (dead, held, flight, loose, carry), holder, its flight's
## from, to, heights, apex, dur and t, its vel and kind.
var ball := {}
## Who is off the ground now, per side: [{num, pid, name}], from the result's
## opening bench (MatchSim.result "bench") and every interchange since. A player
## coming on leaves his place on the bench to the man he replaces. Empty for a
## result that does not say who was on the bench.
var bench: Array = [[], []]
## The next event to stage.
var cursor := 0                 # next event to stage
## How many events have been released so far.
var emitted := 0                # events released so far
## Director seconds since setup.
var time := 0.0
## The camera hint: centre, stoppage, open, shot, kickin or break.
var mode := "centre"            # camera hint: centre, stoppage, open, shot, kickin, break
## The token id the feed is talking about; -1 for none.
var actor := -1                 # token id the feed is talking about
## A score's flash where the ball is: {pos, left (director seconds), goal}; empty when none.
var flash := {}                 # {pos, left, goal}
## Every time the ball reaches an event's location: {idx, kind, pos, want_x}.
## Kept for the tests and the capture tool; bounded.
var arrivals: Array = []
## The moments a player touches the ball (or the man), for the 3D figures' clips (row 198):
## {who, kind, at, other}, recorded at contact (foot or hand on the ball), only while
## want_contacts is on; the 3D oval drains it every frame. `who` -1 on a bounce is the
## field umpire; `at` is where the ball goes (or the spot of the bounce, the tackle).
var contacts: Array = []
## Record contacts (set by the 3D oval).
var want_contacts := false
## How the last flight left a man (kick, handball, ruck_tap); empty when nobody played it.
var _last_how := &""

## The presentation's own random stream, seeded from the fixture in setup.
var _rng := RandomNumberGenerator.new()
## Which match this is: the same one always plays out the same.
var _fixture := ""
## Per side, shirt number to token id.
var _ids := [{}, {}]            # side -> {num: token id}
## The beat running now: {k, kind}; empty between beats.
var _beat := {}
## The phases of the beat running now.
var _phases: Array = []
## The phase running now (index in _phases).
var _pi := 0
## Director seconds the phase running now has run.
var _pt := 0.0
## Event index to its planned ball location.
var _locs := {}                 # event index -> planned ball location
## Event index to where MatchSim says its loose ball comes to rest.
var _rests := {}                # event index -> where MatchSim says its loose ball comes to rest
## The token ids a phase is steering this beat.
var _busy := {}                 # token ids a phase is steering this beat
## Named receivers already leading to a future possession: token id -> event
## index. A lead holds until that event starts, so it never flickers back to
## structure mid-run.
var _lead := {}
## Where the ball is for the structure: the spot the teams hold their shape around.
var _struct_ball := Vector2.ZERO
## The side in possession.
var _poss := 0
## Director seconds until the next structure refresh.
var _struct_timer := 0.0
## The events released during the current advance().
var _out: Array = []
## The match's own calls over time (MatchSim.timeline) and how far into them
## playback has got: per side, the entry in force.
var _timeline: Array = []
## The next timeline entry to apply.
var _tl_i := 0
## Per side, the timeline entry in force.
var _tac := [{}, {}]
## pid -> {def: a defender by trade, h: height in cm}, from the result's
## roster (its list_role) or the player's record (_who).
var _trade := {}
## Attack Corridor: each player's lane across the ground (token id -> y), fixed by
## his line's slot order (_attack_lanes), so the side narrows as a whole team.
var _lane := {}
## Win Contest: per side, the two half-line players shadowing the ball in open
## play, left one first (_pick_shadows).
var _shadow := [[], []]
## Win Contest: where the pack's ring is being set this beat (INF for none):
## the play's other runs keep clear of it (_clear_of_pack).
var _ring_at := Vector2.INF
## The phase the structure is drawn for this refresh ("stp" a stoppage, "con" a
## loose ball, "" open play: each side's own "att" or "def"), SHAPE_CEN.
var _shape_state := ""
## Win Contest: ball-ups pinned to where the ball was when the umpire called them
## (event k -> the shift from the logged spot), _pin_ballup.
var _ballup_pin := {}
## Bodies meant to touch in the beat now running (token id -> true): each
## phase's own players (a tackle's pair, a smother, a gather), a pack, the rucks
## at a bounce, a marking contest. MatchMotion lets these meet; everyone else
## steers round everyone (MatchMotion.avoid, hold_apart). _meant_now.
var _meant := {}
## Ids of the men whose bodies are physical on the 3D oval this tick (Oval3DBodies sets it): their
## bodies' contact keeps them apart, not separate or hold_apart. Empty with no 3D oval watching.
var bodied := {}
## The umpires on the 3D oval ([pos, vel] each, set by Oval3D as they move): the players steer
## round them as round each other (MatchMotion.avoid). Empty without the 3D view.
var umpires: Array = []
## The beat _meant was last set for.
var _meant_beat := -1


# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------
## Starts staging a match: resets every state, sets the ground's size and the gate, seeds the
## presentation stream from the fixture, builds the 18 starters a side as tokens on their centre
## bounce spots and fills the opening bench.
func setup(result: Dictionary, p_events: Array) -> void:
	events = p_events
	cursor = 0
	emitted = 0
	time = 0.0
	actor = -1
	flash = {}
	arrivals = []
	_locs = {}
	_rests = {}
	_ballup_pin = {}
	_busy = {}
	_lead = {}
	_beat = {}
	_phases = []
	_out = []
	hurt = {}
	injuries = result.get("injuries", [])
	_timeline = result.get("timeline", [])
	_tl_i = 0
	_tac = [{}, {}]
	# The ground at its own size (row 202 2b): every spot below is set on it.
	GroundModels.play_at(VignetteGround.ground_of(result))
	gate = Vector2(0.0, -(MatchMotion.HALF_WID + 3.0))
	# Presentation stream: seeded from the fixture, never from MatchSim.
	_fixture = "%s|%s|%s|view" % [result.get("home", ""), result.get("away", ""), result.get("label", "")]
	_rng.seed = hash(_fixture)
	_trade = {}
	for side_roster in result.get("roster", []):
		for p in (side_roster as Array):
			_trade[str(p.get("id", ""))] = _trade_of(str(p.get("id", "")), str(p.get("list_role", "")))
	_build_tokens(_starting_roster(result.get("roster", []), events))
	_lane = {}
	_attack_lanes(0)
	_attack_lanes(1)
	_shadow = [[], []]
	bench = [[], []]
	var opening: Array = result.get("bench", [])
	for side in range(mini(2, opening.size())):
		for p in (opening[side] as Array):
			(bench[side] as Array).append({"num": int(p.get("num", 0)), "pid": str(p.get("id", "")),
					"name": str(p.get("name", ""))})
	ball = {"pos": Vector2.ZERO, "h": 0.0, "mode": "dead", "holder": -1,
			"from": Vector2.ZERO, "to": Vector2.ZERO, "h0": 0.0, "h1": 0.0,
			"apex": 0.0, "dur": 1.0, "t": 0.0, "vel": Vector2.ZERO, "kind": "", "path": null}
	for id in range(tokens.size()):
		var t: Dictionary = tokens[id]
		var p := _centre_spot(t, -1)
		t["pos"] = p
		MatchMotion.set_goal(t, p, 0.0, true)
	mode = "centre"
	_struct_ball = Vector2.ZERO


## The 18 who started, per side. A finished match's roster lists who was on
## the ground at full time (then the bench who played); walking the log's
## interchanges backwards recovers the opening line-up, so the players at the
## first bounce - and every sub after it - are the real ones. A live match
## starts with no events, and its roster already is the opening 18.
static func _starting_roster(roster: Array, log: Array) -> Array:
	if roster.size() < 2:
		return roster
	var out := []
	for side in range(2):
		var all: Array = roster[side]
		# A sub takes the slot (and so the role) of the player he replaces:
		# walk back the players, keep the slots' roles.
		var on := []
		var roles := []
		for p in all.slice(0, 18):
			on.append(int(p.get("num", 0)))
			roles.append(str(p.get("role", "MID")))
		for i in range(log.size() - 1, -1, -1):
			var ev: Dictionary = log[i]
			if int(ev.get("side", -1)) != side:
				continue
			# A positional switch traded two men's slots: trade them back.
			if str(ev.get("kind", "")) == "switch":
				var a := on.find(int(ev.get("num", -1)))
				var b := on.find(int(ev.get("other_num", -1)))
				if a >= 0 and b >= 0:
					on[a] = int(ev.get("other_num", -1))
					on[b] = int(ev.get("num", -1))
				continue
			if str(ev.get("kind", "")) != "sub":
				continue
			var at := on.find(int(ev.get("num", -1)))
			if at >= 0:
				on[at] = int(ev.get("off_num", -1))
		var by_num := {}
		for p in all:
			by_num[int(p.get("num", 0))] = p
		var side_out := []
		for k in range(on.size()):
			if by_num.has(on[k]):
				var p: Dictionary = (by_num[on[k]] as Dictionary).duplicate()
				p["role"] = roles[k]
				side_out.append(p)
		out.append(side_out if side_out.size() == on.size() else all)
	return out


## Builds a token for each side's first 18 by line and slot (the wing midfielders on the wings),
## numbers them, pairs each with his direct opponent and assigns the match-ups.
func _build_tokens(roster: Array) -> void:
	tokens = []
	_ids = [{}, {}]
	if roster.size() < 2:
		return
	for side in range(2):
		var groups := {"RUCK": [], "MID": [], "DEF": [], "FWD": []}
		for p in (roster[side] as Array).slice(0, 18):
			var r := str(p.get("role", "MID"))
			groups[r if groups.has(r) else "MID"].append(p)
		# The midfielders the match plays on the wings (Roles.mark_wings, carried
		# in the roster as "line") take the WL/WR slots; the rest fill the
		# centre square. Old results without the field keep list order.
		var inside := []
		var wings := []
		for p in groups["MID"]:
			(wings if str(p.get("line", "")) == "WING" else inside).append(p)
		# Three for the centre square, then the wings, then any extra.
		groups["MID"] = inside.slice(0, 3) + wings + inside.slice(3)
		var extra := 0
		for role in ["RUCK", "MID", "DEF", "FWD"]:
			var slots: Array = SLOTS[role]
			var list: Array = groups[role]
			for i in range(list.size()):
				var p: Dictionary = list[i]
				var slot := ""
				var base: Vector2
				if i < slots.size():
					slot = str(slots[i][0])
					base = slots[i][1]
				else:
					slot = "X%d" % extra
					base = EXTRA_SLOTS[extra % EXTRA_SLOTS.size()]
					extra += 1
				# A spot set by the width of the ground moves in or out with it.
				tokens.append(_make_token(p, side, role, slot, Vector2(base.x, base.y * MatchMotion.wy())))
	for id in range(tokens.size()):
		var t: Dictionary = tokens[id]
		t["id"] = id
		(_ids[int(t["side"])] as Dictionary)[int(t["num"])] = id
	# Direct opponents by paired slot, until the match's own calls say
	# otherwise (_assign).
	for t in tokens:
		t["match"] = -1
		t["loose"] = false
		t["tagging"] = false
		t["chasing"] = -1
		var want := str(OPPOSITE.get(str(t["slot"]), ""))
		if want != "":
			for o in tokens:
				if int(o["side"]) != int(t["side"]) and str(o["slot"]) == want:
					t["match"] = int(o["id"])
					break
		t["slot_match"] = t["match"]
	# Only a defender by trade minds a forward (_fit_defence).
	_assign()


## A token for player p: his top speed from his Speed attribute (a ruckman's slower), his name,
## role, slot and base spot, and his own habits (jitter and phase).
func _make_token(p: Dictionary, side: int, role: String, slot: String, base: Vector2) -> Dictionary:
	var carry := 50.0
	var pl = GameDB.player_by_id(str(p.get("id", "")))
	if pl != null and pl.has("attr"):
		carry = float((pl["attr"] as Dictionary).get("speed", 50.0))
	# How fast he runs on screen comes from his Speed attribute;
	# presentation only, it never feeds back into the match.
	var top := 11.6 + 2.6 * clampf((carry - 50.0) / 50.0, -1.0, 1.0) + _rng.randf_range(-0.4, 0.4)
	if role == "RUCK":
		top *= 0.88
	var t := MatchMotion.make_token(Vector2.ZERO, top, _rng.randf_range(0.10, 0.30))
	t["side"] = side
	t["num"] = int(p.get("num", 0))
	t["name"] = GameDB.player_display_name_by_id(str(p.get("id", "")), str(p.get("name", "Player")))
	# Who he is, for the ring and the name over him (PitchView).
	t["pid"] = str(p.get("id", ""))
	t["surname"] = _surname(str(t["pid"]), str(t["name"]))
	t["role"] = role
	t["slot"] = slot
	t["base"] = base
	# A player's own habits: where he likes to stand relative to his slot, and
	# a slow wander so a held structure still breathes.
	t["jitter"] = Vector2(_rng.randf_range(-5, 5), _rng.randf_range(-4, 4))
	t["phase"] = _rng.randf_range(0.0, TAU)
	return t


# ---------------------------------------------------------------------------
# Frame update
# ---------------------------------------------------------------------------
## Advance presentation time by `dt` seconds (already scaled by playback
## speed). Returns the events released during the step, in log order.
func advance(dt: float) -> Array:
	_out = []
	dt *= TEMPO
	var n := maxi(1, ceili(dt / SUBSTEP))
	var h := dt / float(n)
	for i in range(n):
		_tick(h)
		# Stop at the final siren so the caller can close playback.
		if not _out.is_empty() and str((_out[-1] as Dictionary).get("kind", "")) == "final":
			break
	return _out


## True when no beat is running and every event has been staged.
func idle() -> bool:
	return _beat.is_empty() and cursor >= events.size()


## The bodies meant to touch this beat (_meant). A new beat starts a new set,
## keeping only the last beat's bodies still in touch with each other (a pack
## breaking up as the ball comes out), so they part on their own runs.
func _meant_now() -> Dictionary:
	var k := int(_beat.get("k", -1))
	if k != _meant_beat and not _beat.is_empty():
		_meant_beat = k
		var still := {}
		var ids := _meant.keys()
		for a in range(ids.size()):
			for b in range(a + 1, ids.size()):
				var pa: Vector2 = tokens[int(ids[a])]["pos"]
				if pa.distance_to(tokens[int(ids[b])]["pos"]) < MatchMotion.BODY:
					still[int(ids[a])] = true
					still[int(ids[b])] = true
		_meant = still
	return _meant


## Note phase `p`'s own players as meant to touch (_meant): whoever it names,
## its pack, and the rucks at a bounce or throw-up.
func _mark_meant(p: Dictionary) -> void:
	var m := _meant_now()
	for key in ["who", "victim", "other", "by", "toward", "recv", "scoop", "along"]:
		if typeof(p.get(key)) == TYPE_INT and int(p[key]) >= 0:
			m[int(p[key])] = true
	for id in p.get("members", []):
		m[int(id)] = true
	for id in (p.get("spots", {}) as Dictionary):
		m[int(id)] = true
	if str(p.get("t", "")) in ["bounce", "throwup"]:
		for t in tokens:
			if str(t["role"]) == "RUCK" and (t["pos"] as Vector2).distance_to(p["at"]) < 40.0:
				m[int(t["id"])] = true


## A tackle being run down right now (the chase before the contact), for the 3D figures to
## start the tackle clip a moment early: {who, victim, left} with `left` the director seconds
## before the chase gives up and the tackle lands anyway; {} otherwise. Read-only.
func tackle_ahead() -> Dictionary:
	if not str(_beat.get("kind", "")) in ["tackle", "free"] or _pi >= _phases.size():
		return {}
	var p: Dictionary = _phases[_pi]
	if str(p.get("t", "")) != "chase" or not p.get("_entered", false):
		return {}
	return {"who": int(p["who"]), "victim": int(p["victim"]), "left": maxf(0.0, float(p["max"]) - _pt)}


## Whether event `k` (a behind) is the deciding behind of rule 2.96: no score comes after it
## in the game, and with it its side wins by a point or levels the scores. Read-only.
func deciding_behind(k: int) -> bool:
	var ev: Dictionary = events[k]
	if str(ev.get("kind", "")) != "behind":
		return false
	var pts := [0, 0]
	for j in range(events.size()):
		var e: Dictionary = events[j]
		var kind := str(e.get("kind", ""))
		if kind != "goal" and kind != "behind":
			continue
		if j > k:
			return false
		pts[int(e.get("side", 0))] += 6 if kind == "goal" else 1
	var side := int(ev.get("side", 0))
	var margin: int = pts[side] - pts[1 - side]
	return margin == 0 or margin == 1


## Whether the centre bounce is the next thing to happen: the players are on their spots and
## the umpire is about to bounce it (the wait before the bounce). Rule 2.96: play holds here
## while a goal's replay is shown. Read-only.
func bounce_next() -> bool:
	if _beat.is_empty() or _pi >= _phases.size():
		return false
	var p := str((_phases[_pi] as Dictionary).get("t", ""))
	return p == "bounce" or (p == "wait" and _pi + 1 < _phases.size()
			and str((_phases[_pi + 1] as Dictionary).get("t", "")) == "bounce")


## The stoppage being set right now, for the 3D umpires: {kind, at, in} with `kind` "bounce" (a
## centre bounce), "throwup" (a ball-up around the ground) or "throwin" (at the boundary line),
## `at` where the umpire puts the ball in play (for a throw-in, the spot on the line), and `in`
## the director seconds until the ball goes up (at a centre bounce, an estimate while the players
## set, _setup_left; INF while the ball is still coming back; elsewhere INF until it goes), 0 once
## it is up; `sure` once that time is exact (the wait before it). After a goal and at a break, the centre bounce that follows. {} when no stoppage is
## coming. Read-only.
func stoppage_now() -> Dictionary:
	if _beat.is_empty() or _pi >= _phases.size():
		return {}
	var kind := str(_beat.get("kind", ""))
	for j in range(_pi, _phases.size()):
		var p: Dictionary = _phases[j]
		var t := str(p.get("t", ""))
		if t == "bounce" or t == "throwup":
			var left := INF
			if j == _pi:
				left = 0.0
			elif j == _pi + 1 and str((_phases[_pi] as Dictionary).get("t", "")) == "wait":
				left = maxf(0.0, float((_phases[_pi] as Dictionary).get("dur", 0.0)) - _pt)
			elif j == _pi + 2 and str((_phases[_pi] as Dictionary).get("t", "")) == "setup":
				left = _setup_left(_phases[_pi]) + float((_phases[_pi + 1] as Dictionary).get("dur", 0.0))
			# The centre restart is a throw-up too (director 2026-12-04: "he clearly doesnt
			# bounce it"); `centre` marks it.
			return {"kind": "throwup", "centre": t == "bounce", "at": p["at"], "in": left,
					"sure": j <= _pi + 1}
		if t == "pack" and kind == "throwin":
			# `in`: seconds until the pack is done and the ball goes in, as _done will judge it:
			# its least wait once the pack has formed ("sure"), its longest before then.
			# `soonest`: the least it can be (the pack's least wait).
			var tin := INF
			var soonest := INF
			var sure := false
			if j == _pi:
				tin = maxf(float(p["max"]) - _pt, 0.0)
				soonest = maxf(float(p["min"]) - _pt, 0.0)
				if _throwin_formed(p):
					tin = soonest
					sure = true
			return {"kind": "throwin", "at": p.get("in_from", p["at"]), "in": tin, "soonest": soonest, "sure": sure}
	# A goal kicked, or a quarter's break: a centre bounce comes next, and the umpires head
	# back for it as the players celebrate or rest.
	if kind == "quarter" or (kind == "goal" and _phases.slice(0, _pi + 1).any(
			func(q): return str(q.get("t", "")) == "emit")):
		return {"kind": "throwup", "centre": true, "at": Vector2.ZERO, "in": INF}
	return {}


## The free kick being taken right now, for the 3D umpires: {at, k, kind} with `at` its mark (where
## the ball is, in the taker's hands or on its way there) and `k` the free's event. From when
## the umpire pays it until the ball leaves the taker's boot or he plays on; {} otherwise.
## Read-only.
func free_now() -> Dictionary:
	if _beat.is_empty():
		return {}
	var k := int(_beat["k"])
	var kind := str(_beat["kind"])
	if kind in FREE_KINDS:
		if not _phases.slice(0, mini(_pi + 1, _phases.size())).any(
				func(q): return str(q.get("t", "")) == "emit"):
			return {}
		return {"at": _loc(k), "k": k, "kind": kind}
	var pk := _prev_real(k)
	if pk < 0 or not str((events[pk] as Dictionary).get("kind", "")) in FREE_KINDS:
		return {}
	if str(ball["mode"]) == "flight" or not _locs.has(pk):
		return {}
	var at: Vector2 = _locs[pk]
	if (ball["pos"] as Vector2).distance_to(at) > FREE_PLAY_ON:
		return {}
	return {"at": at, "k": pk, "kind": str((events[pk] as Dictionary).get("kind", ""))}


## The kinds of free kick (MatchSim's log), and how far the ball may be off a free's mark
## before the taker has played on.
const FREE_KINDS := ["free", "last_disposal", "out_on_full", "fifty"]
## How far (m) the ball may be off a free's mark before the taker has played on.
const FREE_PLAY_ON := 4.0
## A chase is home within CHASE_REACH metres; a tackler's run in takes at most CHASE_MAX director
## seconds (a man 50 m off: about 5 s at a footballer's top speed).
const CHASE_REACH := 1.6
## The longest a tackler's run in takes (director seconds).
const CHASE_MAX := 6.0
## A carrier run down from goal side carries it on toward the tackler at most this far
## (metres), then props for him: a long run in (46 m, seed 1 RIC v SYD k682) let him jog
## 16 m on, and the turnover was drawn 16.9 m from its logged spot.
const CHASE_CARRY_MAX := 8.0


## About how many director seconds set-up `p` (the current phase) has left, by _done's own test:
## its least time, and the time the slowest man it waits for needs to get within SETUP_NEAR of his
## spot at his pace now (the SETUP_STRAGGLERS slowest are not waited for), at most its cap. An
## estimate, for the 3D umpire's wind-up; play never reads it.
func _setup_left(p: Dictionary) -> float:
	if str(ball["mode"]) == "carry":
		return INF
	var etas := []
	var layout: Dictionary = p["layout"]
	for id in layout:
		var t: Dictionary = tokens[id]
		var d := (t["pos"] as Vector2).distance_to(layout[id]) - SETUP_NEAR
		if d > 0.0:
			etas.append(d / maxf((t["vel"] as Vector2).length(), 2.0))
	etas.sort()
	var slow := float(etas[etas.size() - 1 - SETUP_STRAGGLERS]) if etas.size() > SETUP_STRAGGLERS else 0.0
	var cap := maxf(0.0, float(p["max"]) - _pt)
	return minf(maxf(maxf(0.0, float(p["min"]) - _pt), slow), cap)


## A throw-in's pack (no ring of spots) formed, by _done's own count. Read-only.
func _throwin_formed(p: Dictionary) -> bool:
	var n := 0
	for id in p["members"]:
		if (tokens[id]["pos"] as Vector2).distance_to(p["at"]) < 5.0:
			n += 1
	return n >= mini(int(p.get("need", 4)), (p["members"] as Array).size())


## The ball-up being set right now, for the TV picture (rule 2.103: a close-up on each ruckman
## before the umpire throws it up): {rucks, t, min} with `rucks` the two sides' ruckmen nearest
## the ball (side 0's first; -1 for a side with none up), `t` the director seconds the pack has
## stood and `min` the least it stands; {} otherwise. Only a ball-up around the ground: a centre
## bounce and a boundary throw-in are not this. Read-only.
func ballup_now() -> Dictionary:
	if _beat.is_empty() or _pi >= _phases.size() or str(_beat.get("kind", "")) != "ballup":
		return {}
	var p: Dictionary = _phases[_pi]
	if str(p.get("t", "")) != "pack":
		return {}
	var at: Vector2 = p["at"]
	var rucks := [-1, -1]
	var near := [INF, INF]
	for id in p["members"]:
		var t: Dictionary = tokens[int(id)]
		if str(t["role"]) != "RUCK" or float(t["down"]) > 0.0:
			continue
		var s := int(t["side"])
		var d := (t["pos"] as Vector2).distance_to(at)
		if d < float(near[s]):
			near[s] = d
			rucks[s] = int(id)
	return {"rucks": rucks, "t": _pt, "min": float(p["min"])}


## The shot at goal being played right now, for the TV picture (rule 2.102: a set shot is shown
## from behind the goals): {set, to, phase} with `set` true for a set shot (from a mark), `to`
## the middle of the goal line it is kicked at (metres on the ground), `k` its event, `goal` true
## when it is a goal (a behind otherwise) and `phase` the step it is
## on ("collect", "possess", "hold", "flight", "emit", "celebrate"), or "line_up" while the man
## who marked lines up his set shot (his mark's wait is over, the kick is the next beat); {}
## otherwise. Read-only.
func shot_now() -> Dictionary:
	var kind := str(_beat.get("kind", ""))
	if _beat.is_empty() or _pi >= _phases.size():
		return {}
	var k := int(_beat["k"])
	var phase := str((_phases[_pi] as Dictionary).get("t", ""))
	if kind != "goal" and kind != "behind":
		var nk := _next_real(k)
		if kind != "mark" or pausing() or nk < 0 or not bool((events[nk] as Dictionary).get("set_shot", true)) \
				or not str((events[nk] as Dictionary).get("kind", "")) in ["goal", "behind"]:
			return {}
		k = nk
		phase = "line_up"
	var ev: Dictionary = events[k]
	return {"set": bool(ev.get("set_shot", true)), "k": k, "goal": str(ev.get("kind", "")) == "goal",
			"to": Vector2(MatchMotion.GOAL_X * _dir(int(ev.get("side", 0))), 0.0),
			"phase": phase}


## One movement step of h director seconds: runs the beats, refreshes the structure on its timer,
## moves every token (a hurt man held, a man down kept down), keeps them apart and under a sprint,
## then moves the ball and counts the flash down.
func _tick(h: float) -> void:
	time += h
	var guard := 0
	while guard < 64:
		guard += 1
		if _beat.is_empty():
			if cursor >= events.size():
				break
			_start_beat(cursor)
			cursor += 1
		if not _run_phases(h if guard == 1 else 0.0):
			break
	_pin_called_ballup()
	_struct_timer -= h
	if _struct_timer <= 0.0:
		_struct_timer = STRUCTURE_EVERY
		_refresh_structure()
	_clear_of_snap()
	# Motion limits (MatchMotion.SPRINT, WALK): whatever moved a token this
	# step, it moved no faster than a sprint.
	var from := []
	var held := {}
	var lying := {}
	MatchMotion.avoid(tokens, _meant_now(), umpires)
	# The man on the mark for a snap's run-up gives no ground to anyone going past him.
	var stands := -1
	if _pi < _phases.size() and str((_phases[_pi] as Dictionary).get("snap", "")) == "run_up":
		stands = int((_phases[_pi] as Dictionary).get("on_mark", -1))
	for t in tokens:
		from.append(t["pos"])
		if int(t["id"]) == stands:
			t["vel"] = Vector2.ZERO
			held[stands] = t["pos"]
			continue
		if hurt.has(int(t["id"])):
			_hurt_step(t, h)
			t.erase("move")
			held[int(t["id"])] = t["pos"]
			continue
		if not _on_feet(int(t["id"])):
			lying[from.size() - 1] = true
			# Still in his tackle's take (down, then back up): his body is where the take put
			# him, so whatever the play asks of him waits until he is up.
			t["down"] = maxf(0.0, float(t["down"]) - h)
			t["vel"] = Vector2.ZERO
			# He reads the play as he gets up, and is rested from the start he made before he was caught. Counted
			# only once up, he set off for where he was last wanted, then dropped that a moment later and turned again,
			# and had no start to set off with: he swung round on the spot instead.
			MatchMotion.count_down(t, h)
			# A move ends when he goes down (MatchMotion.step's "unless he is knocked down"), here
			# because step never runs while he lies: he gets up out of his take, not mid-stop.
			t.erase("move")
			continue
		MatchMotion.step(t, h)
	MatchMotion.separate(tokens, h, bodied)
	MatchMotion.hold_apart(tokens, from, _meant_now(), bodied)
	MatchMotion.keep_off(tokens, from, lying_spots, lying, h)
	# Nobody shoves a hurt man along the turf, or the man on the mark off it: the others keep clear of him.
	for id in held:
		tokens[id]["pos"] = held[id]
	for i in range(tokens.size()):
		MatchMotion.limit_step(tokens[i], from[i], h)
	_update_ball(h)
	_keep_off_ball(from, h)
	if not flash.is_empty():
		flash["left"] = float(flash["left"]) - h
		if float(flash["left"]) <= 0.0:
			flash = {}


## Run the current beat. Returns true when the beat finished (so the next one
## may start in the same tick), false while a phase is still running.
func _run_phases(h: float) -> bool:
	var guard := 0
	while _pi < _phases.size() and guard < 32:
		guard += 1
		var p: Dictionary = _phases[_pi]
		if not p.get("_entered", false):
			p["_entered"] = true
			_pt = 0.0
			_enter(p)
			_mark_meant(p)
		else:
			_pt += h
			h = 0.0
		if not _done(p):
			_brake_for_next()
			return false
		if str(p["t"]) == "collect" and int(p.get("who", -1)) >= 0:
			# He has reached the ball: a start, stop or turn he is in ends here and he takes it up
			# (director 2026-12-05: "he quits the clip and bends to pick it up").
			(tokens[int(p["who"])] as Dictionary).erase("move")
		_pi += 1
	_beat = {}
	return true


## Whoever takes it up at pace next brakes for it already, whatever the play before his gather
## is (the spill, the last knock, a kick that comes loose): flat out through it he reached the
## ball too fast to go down for it and ran over it upright (suite match, seed 42: 9.8 m/s at
## 1176 s, 9.3 m/s at 1471 s, 6.6 m/s at 1334 s). "The visual sim needs to marry up to the
## match sim" (director 2026-11-17): MatchSim has him gather it. The phase keeps its own goal for
## him; this only holds his top speed to the gather's own braking (as _pace_in does once it
## starts), never below the scoop's pace.
func _brake_for_next() -> void:
	var w := -1
	# The next phase that plays the ball, past the waits, the log and the ball coming loose
	# (seed 42, 1334 s: a kick spilled at the receiver's feet, and he came on to it at 6.6 m/s).
	var j := _pi + 1
	while j < _phases.size() and str((_phases[j] as Dictionary).get("t", "")) in ["wait", "emit", "fumble"]:
		j += 1
	if j < _phases.size():
		var q: Dictionary = _phases[j]
		if str(q.get("t", "")) == "collect" and q.get("pace", false):
			w = int(q.get("who", -1))
	else:
		# The beat's last phase: the next play opens with his gather at pace when MatchSim has
		# him take the ball this one knocks loose (_start_beat), a possession of his own.
		var nk := _next_real(int(_beat.get("k", -1)))
		if nk >= 0 and _loose_src(nk) >= 0 and DISPOSALS.has(str((events[nk] as Dictionary).get("kind", ""))):
			w = _actor_id(events[nk])
	_brake_to(w)
	var p: Dictionary = _phases[_pi]
	if str(p.get("t", "")) == "fumble" and int(p.get("_kn", 0)) < int(p.get("_knocks", 0)) \
			and not p.has("_kt") and int(p.get("_kfor", -1)) != int(p.get("_kn", 0)):
		# Between a scrap's knocks, the man nearest it, who goes down for the next one, already
		# brakes for it (seed 42, 449 s: chosen 1.9 m from it at 10.5 m/s, he ran over it).
		_brake_to(_next_knocker(p))


## Holds token w's top speed to the pace he can brake from in time to take the ball, never below the scoop's.
func _brake_to(w: int) -> void:
	if w < 0 or int(ball.get("holder", -1)) == w or not _on_feet(w):
		return
	var t: Dictionary = tokens[w]
	var aim: Vector2 = ball["to"] if str(ball["mode"]) == "flight" else ball["pos"]
	if str(ball["mode"]) == "loose":
		aim = _scoop_aim(w, SCOOP_AT_PACE)
	var dr := (t["pos"] as Vector2).distance_to(aim)
	var cap := sqrt(SCOOP_SPEED * SCOOP_SPEED + 2.0 * MatchMotion.BRAKE * 0.55 * maxf(dr - SCOOP_LEAD, 0.0))
	# A lower pace the phase holds him to stands; the brake's own from last frame follows the ball.
	if t.has("cap") and float(t["cap"]) != float(t.get("_brake", -1.0)):
		cap = minf(cap, float(t["cap"]))
	t["cap"] = cap
	t["_brake"] = cap


# ---------------------------------------------------------------------------
# Beats
# ---------------------------------------------------------------------------
## Starts event k's beat: applies the timeline and plans any injury, builds the phases for its
## kind, adds a fumble or a scoop where MatchSim has the ball come loose, sets the pack's ring,
## then the leads, the shadows, the structure and who works round the ball.
func _start_beat(k: int) -> void:
	_apply_timeline(k)
	_plan_hurt(k)
	var ev: Dictionary = events[k]
	var kind := str(ev.get("kind", ""))
	_beat = {"k": k, "kind": kind}
	_phases = []
	_pi = 0
	_busy = {}
	for t in tokens:
		t.erase("cap")
		t.erase("line")
	var side := int(ev.get("side", -1))
	if side >= 0 and not META.has(kind):
		_poss = side
	if kind == "ballup":
		_pin_ballup(k)
	match kind:
		"sub", "final", "injury", "switch":
			_phases = [{"t": "emit"}]
		"moment":
			_phases = [{"t": "emit"}, {"t": "wait", "dur": 0.5, "ease": true}]
		"quarter":
			mode = "break"
			_phases = [{"t": "emit"}, {"t": "wait", "dur": 1.6, "ease": true}]
		"free":
			_phases = _free_phases(k)
		"last_disposal", "out_on_full":
			_phases = _boundary_free_phases(k)
		"fifty":
			_phases = _fifty_phases(k)
		"throwin":
			_phases = _throwin_phases(k)
		"tackle":
			_phases = _tackle_phases(k)
		"smother":
			_phases = _smother_phases(k)
		"spoil":
			_phases = _spoil_phases(k)
		"pressure":
			_phases = _pressure_phases(k)
		"inside50":
			_phases = _inside50_phases(k)
		"goal", "behind":
			_phases = _shot_phases(k)
		"rebound":
			_phases = _rebound_phases(k)
		"pass":
			_phases = _pass_phases(k)
		"receive":
			_phases = _set_receive_phases(k)
		"pack":
			_phases = _pack_phases(k)
		"clanger":
			_phases = _clanger_phases(k)
		"ballup":
			_phases = _ballup_phases(k)
		_:
			if DISPOSALS.has(kind):
				_phases = _possession_phases(k)
			else:
				_phases = [{"t": "emit"}]
	if ev.has("loose_to") and not _phases.any(func(q): return str(q.get("t", "")) == "fumble"):
		# MatchSim has the ball come loose here: it rolls to where MatchSim says it comes to rest.
		_phases.append({"t": "fumble", "dur": 0.0})
	if _loose_src(k) >= 0 and str(ball["mode"]) in ["dead", "loose"] and not _phases.is_empty():
		# MatchSim knocked it loose and has this man gather it where it comes to rest: he runs
		# onto it at pace and takes it on the run there, as a loose ball is taken in real footy,
		# not standing over it while it rolls away from him (seed 42: a spoil off the pack rolled
		# 12 m, and the man under the pack had it before it moved).
		var p0: Dictionary = _phases[0]
		var w := int(p0.get("who", -1))
		if str(p0.get("t", "")) == "collect" and not p0.get("pace", false) and w >= 0:
			_phases[0] = {"t": "collect", "who": w, "pace": true}
			_phases.insert(1, {"t": "wait", "dur": SCOOP_S, "scoop": w})
	_ring_at = Vector2.INF
	if (kind == "ballup" or kind == "throwin") and (_plan_of(0) == "contest" or _plan_of(1) == "contest"):
		var rat := _loc(k)
		_ring_at = rat if kind == "ballup" else Vector2(rat.x, rat.y * 0.78)
	_anticipate(k)
	var bp := _struct_ball
	if _phases.size() > 0 and str((_phases[0] as Dictionary).get("t", "")) == "flight":
		bp = (_phases[0] as Dictionary)["to"]
	_pick_shadows(bp)
	_refresh_structure()
	# Who works around the ball is settled once a beat, so the role does not
	# flick between neighbours (and send them back and forth) mid-play.
	_ball_zone(bp)


## True for a disposal kind or a clanger.
static func _possession(kind: String) -> bool:
	return DISPOSALS.has(kind) or kind == "clanger"


## The event before k that is not off-the-ball (META); -1 when none.
func _prev_real(k: int) -> int:
	var i := k - 1
	while i >= 0 and META.has(str((events[i] as Dictionary).get("kind", ""))):
		i -= 1
	return i


## The event after k that is not off-the-ball (META); -1 when none.
func _next_real(k: int) -> int:
	var i := k + 1
	while i < events.size() and META.has(str((events[i] as Dictionary).get("kind", ""))):
		i += 1
	return i if i < events.size() else -1


## The event play restarts from before `k`: _prev_real, but a clanger logged after a goal
## is the scoring chain's own (MatchSim logs the error that ended it at the centre, where
## no free is paid) and the centre bounce still follows it (seed 2031 GEE v FRE k928: drawn
## as the bounce itself, its man took the centreman's spot and the clearance winner, sent to
## the fumbler's spot 69 m away, left the ball lying 6 s at the centre). MatchSim no longer
## logs one (row 217, 2026-12-02); kept for replays saved before that.
func _prev_play(k: int) -> int:
	var pk := _prev_real(k)
	if pk >= 0 and str((events[pk] as Dictionary).get("kind", "")) == "clanger":
		var ppk := _prev_real(pk)
		if ppk >= 0 and str((events[ppk] as Dictionary).get("kind", "")) == "goal":
			return ppk
	return pk


## How a possession event starts: from open play, a centre bounce, a kick-in,
## a ball-up, a free kick or a loose ball. Read straight from the event before
## it, matching MatchSim's restarts: a goal or a quarter break -> centre
## bounce, a behind -> kick-in from the goal square, a logged "ballup" ->
## ball-up where play stopped.
## Returns centre, kickin, ballup, throwin, free, loose or open.
func _restart(k: int) -> String:
	var ev: Dictionary = events[k]
	var pk := _prev_play(k)
	var pkind := "" if pk < 0 else str((events[pk] as Dictionary).get("kind", ""))
	match pkind:
		"", "goal", "quarter":
			return "centre"
		"behind":
			return "kickin"
		"ballup":
			return "ballup"
		"throwin":
			return "throwin"
		"free", "last_disposal", "out_on_full", "fifty":
			return "free"
		"clanger", "tackle", "smother", "spoil":
			# No stoppage logged: the ball is won where it fell.
			return "loose"
	return "open"


## True when event k's man gives the ball off by hand: a handball, or a mark whose log line says he
## hands it on ("then": "handball"; without it a marked ball is kicked).
func _by_hand(k: int) -> bool:
	if k < 0:
		return false
	var ev: Dictionary = events[k]
	var kind := str(ev.get("kind", ""))
	return kind == "handball" or (kind == "mark" and str(ev.get("then", "")) == "handball")


## The mark, turn and handball in one take (director 22 Dec 2026: "uncontested mark, 180, handball";
## Oval3DAnim.TURN_CLIP). In the clip the ball goes off TURN_WAY round to his left from where it came
## to him; it plays when his own handball is within TURN_SPARE of that, so behind him.
const TURN_WAY := deg_to_rad(131.0)
const TURN_SPARE := deg_to_rad(50.0)
## From the ball in his hands to its leaving his fist in that take (real seconds, as _hold's), how high
## he takes it (m), and how far he runs on meanwhile: metres on toward where the ball came from, and to
## his left.
const TURN_LEAD := 1.71
const TURN_CATCH := 1.45
const TURN_RUN := Vector2(1.63, 0.37)
## How far in front of his hips, and to his right, the ball is as it meets his hands in that take (m).
const TURN_HANDS := Vector2(0.52, -0.08)
## The take as a move (MatchMotion.TURN_JSON): his token runs the clip's own path from its first frame, 2 m
## short of the mark, to its last, so he is where his body is all the way (_run_onto).
const TURN_MOVE := "mark_turn_handball_01"
## Off square to the ball by at most this at the mark: the first of what his own turn has to add to the clip's.
const TURN_LEAN := deg_to_rad(15.0)
## On his way to where the take opens he heads this far (m) past it, so that he runs through it and doesn't pull up.
const TURN_PAST := 4.0
## Within this (m) of where the take opens, as it opens, his token goes on along its path. Farther off (he was
## there early and waits under the ball, or is late) he goes to the ball itself, or he would run past it.
const TURN_NEAR := 1.0
## How fast (m/s) the ball leaves his fist in that take, as the footage has it: its last 0.65 s, 11.3 to 12.1.
const TURN_BALL := 11.7


## Where the man who marks event k, the ball coming from `from` to `land`, is when he handballs it,
## having marked, turned and run on in one move: nobody contests it (his own side kicked it to him, and not
## into the pack _contest forms at an entry), he hands it on, and its taker is behind him. INF when he does not.
func _turns(k: int, from: Vector2, land: Vector2) -> Vector2:
	if str((events[k] as Dictionary).get("kind", "")) != "mark" or not _by_hand(k):
		return Vector2.INF
	var side := int((events[k] as Dictionary).get("side", -1))
	var pk := _prev_real(k)
	var nk := _next_real(k)
	if pk < 0 or nk < 0 or str((events[pk] as Dictionary).get("kind", "")) == "inside50" \
			or int((events[pk] as Dictionary).get("side", -2)) != side \
			or int((events[nk] as Dictionary).get("side", -2)) != side \
			or not _possession(str((events[nk] as Dictionary).get("kind", ""))) or _restart(nk) != "open":
		return Vector2.INF
	var back := (from - land).normalized()
	var off := land + back * TURN_RUN.x + Vector2(back.y, -back.x) * TURN_RUN.y
	var to := _loc(nk) - off
	if from.distance_to(land) < FLIGHT_MIN or to.length() < FLIGHT_MIN:
		return Vector2.INF
	return off if absf(angle_difference(turn_round(back, to), TURN_WAY)) <= TURN_SPARE else Vector2.INF


## The man who marks and turns in one take runs onto the ball, as the man filmed did: sent to where it comes
## down he was there first, and all but stopped (measured 2026-12-23: 0.9 m/s where the man filmed goes 4). Until
## the take opens he runs at the pace that has him on its first frame's spot as it opens, easing to the take's
## own; from then on his token runs its path. A man already past that spot, or well short of it when it opens,
## goes to where the ball comes down, as for any mark.
func _run_onto(p: Dictionary) -> void:
	var t: Dictionary = tokens[int(p["recv"])]
	var take: Dictionary = MatchMotion.moves().get(TURN_MOVE, {})
	var tap := float(take.get("tap", -1.0))
	if tap <= 0.0 or str((t.get("move", {}) as Dictionary).get("name", "")) == TURN_MOVE:
		return
	var h: Vector2 = p["turn_h"]
	var left := float(p["dur"]) - _pt - tap
	var land: Vector2 = p["to"]
	var opens := land - h * TURN_HANDS.x - Vector2(-h.y, h.x) * TURN_HANDS.y - MatchMotion.move_off(TURN_MOVE, h, tap)
	var way := opens - (t["pos"] as Vector2)
	t.erase("cap")
	if left <= 0.0 and way.length() <= TURN_NEAR:
		t["move"] = {"name": TURN_MOVE, "c": minf(-left, tap), "rate": 1.0, "h": h}
		return
	if left <= 0.0 or way.dot(land - opens) <= 0.0:
		MatchMotion.set_goal(t, land, 1.0, true)
		return
	if t.has("move"):
		return
	MatchMotion.set_goal(t, opens + way.normalized() * TURN_PAST, 1.0, true)
	if (t["vel"] as Vector2).length() > MatchMotion.RUN_FROM:
		var pace := way.length() / left
		t["cap"] = maxf(2.0 * pace - float(take["vin"]), 0.5 * pace)


## Marked: his token is in the take (or goes into it here, the ball having come too soon for _run_onto), and once
## the handball is away the rest of it is turned by whatever he had to turn past the clip's own turn.
func _turn_run(p: Dictionary) -> void:
	if p.has("turn_rest"):
		var take: Dictionary = MatchMotion.moves().get(TURN_MOVE, {})
		if take.is_empty():
			return
		var t: Dictionary = tokens[int(p["who"])]
		if str((t.get("move", {}) as Dictionary).get("name", "")) != TURN_MOVE:
			t["move"] = {"name": TURN_MOVE, "c": float(take.get("tap", 0.0)), "rate": 1.0, "h": p["turn_h"]}
		t["move"]["rest"] = p["turn_rest"]
	elif str(p["t"]) == "flight":
		for t in tokens:
			var mv: Dictionary = t.get("move", {})
			if mv.has("rest"):
				mv["h"] = (mv["h"] as Vector2).rotated(-float(mv["rest"]))
				mv.erase("rest")


## How far round to his left (rad, seen from above) `to` is from `back`, the way he faces the ball.
static func turn_round(back: Vector2, to: Vector2) -> float:
	return wrapf(atan2(to.x, to.y) - atan2(back.x, back.y), -PI, PI)


## The phases of possession event k: by how it starts, the ball brought to its logged spot (a
## tap, a throw-in, a free's kick or run, a kick or a handball) and the receiver's take (_receive).
func _possession_phases(k: int) -> Array:
	var ev: Dictionary = events[k]
	var a := _actor_id(ev)
	var kind := str(ev.get("kind", ""))
	var loc := _loc(k)
	var tail := _receive(k, a)
	match _restart(k):
		"centre":
			return _centre_phases(k, a, loc) + tail
		"kickin":
			return _kickin_phases(k, a, loc) + tail
		"ballup":
			# The ruck's tap to the player who wins it, out of the ball-up beat.
			return [{"t": "flight", "to": loc, "dur": 0.3, "h0": 3.0, "recv": a, "how": "ruck_tap"}] + tail
		"throwin":
			# The boundary umpire has the ball on the line; throw it back into
			# the pack and let the logged winner collect it.
			# Up as high as before (6 m), and as long in the air as gravity says (director
			# 2026-12-04: "Keep heights, real time").
			return [{"t": "flight", "to": loc, "dur": _gravity_dur(6.0), "apex": 6.0, "h0": 1.0, "recv": a}] + tail
		"free":
			# The free's taker kicks it to the man who wins it: he has the ball
			# in his hands first (seed 31 FRE v STK: the ball rolled loose
			# through the free and flew off with nobody within 4 m of it).
			# Played on to himself, he runs it to the spot instead.
			var taker := _free_taker_of(k)
			var take := _take_free(taker)
			if taker >= 0 and taker == a:
				var to_mark := [{"t": "hold", "who": a, "carry": loc, "run": true,
						"max": (ball["pos"] as Vector2).distance_to(loc) / float(tokens[a]["top"]) * 1.6 + 0.5}]
				var kick: Dictionary = tail[tail.size() - 1]
				var mm := _mark_man(a, loc)
				if mm >= 0 and str(kick.get("how", "")) == "kick" and _next_real(k) >= 0:
					kick["aim"] = _kick_to(_next_real(k), loc)
					# He kicks it over the man on the mark (director, the call scenes: "the man on the
					# mark in front of the kicker"). Paid it at the mark, he goes back behind it, away
					# from where his kick is going, runs in and kicks; the nearest of the other side
					# comes to stand on the mark, facing him, until the ball has gone. With nobody on
					# the mark, Weddle ran on past Clark, who gave the free away, 1.5 m off him (seed
					# 20 ev 258). The free is still paid where it was logged (the 3 m release check).
					var back := _behind_mark(a, loc, kick["aim"])
					# Near the boundary he goes back over the line to keep his line, as a player may
					# (director 2026-12-02, row 217: seed 31 k1226 was slid along it, 36 degrees off).
					tail[tail.size() - 1] = {"t": "hold", "who": a, "carry": back, "run": true,
							"stand": mm, "mark": loc, "over_line": not MatchMotion.inside_oval(back, 2.0),
							"max": loc.distance_to(back) / float(tokens[a]["top"]) * 1.6 + 0.5}
					kick["carry"] = back + (loc - back).normalized() * minf(MARK_RUN_IN, loc.distance_to(back) * 0.5)
					kick["over_line"] = not MatchMotion.inside_oval(kick["carry"], 2.0)
					kick["stand"] = mm
					kick["mark"] = loc
					tail.append(kick)
				return take + to_mark + tail
			# The ball comes to the mark as a kick would: 0.4 s when it is close,
			# and a kick's own time when it is not (a fixed 0.4 s sent it 52 m
			# from the boundary line in one frame at 8x).
			var back := _flight_shape("kick", (ball["pos"] as Vector2).distance_to(loc))
			return take + [{"t": "wait", "dur": 0.3, "ease": true},
					{"t": "flight", "to": loc, "dur": maxf(0.4, back.x),
						"apex": 1.5 if back.x <= 0.4 else back.y, "recv": a}] + tail
		"loose":
			return tail
	var pk := _prev_real(k)
	var prev: Dictionary = events[pk] if pk >= 0 else {}
	var hb := _by_hand(pk)
	var d := (ball["pos"] as Vector2).distance_to(loc)
	if d < FLIGHT_MIN:
		# The ball is already where this possession is won (two events past
		# the goal line both clamp to it): the receiver comes and takes it. A
		# flight of no length only lifted the ball and held it there, hanging
		# 2.45 m up while the marker ran in (picture_truth, traits' 2027 match).
		return tail
	if hb and d > 18.0:
		if int(prev.get("side", -1)) == int(ev.get("side", -2)) and a >= 0:
			# A handball whose receiver's next act is far off (MatchSim logs where he
			# disposes, not where he took it): he takes it short and runs it there.
			# It was drawn as a kick, about 28 more kicks a team a game than the
			# match counts (row 201 gap 7).
			var mid := (ball["pos"] as Vector2) + ((loc - (ball["pos"] as Vector2)).normalized() * HANDBALL_DISH)
			var hshape := _flight_shape("handball", HANDBALL_DISH)
			return [{"t": "flight", "to": mid, "dur": hshape.x, "apex": hshape.y, "recv": a, "how": "handball", "h1": 1.0},
					{"t": "collect", "who": a}, {"t": "possess", "who": a},
					{"t": "hold", "who": a, "carry": loc, "run": true,
						"max": (d - HANDBALL_DISH) / float(tokens[a]["top"]) * 1.6 + 0.5}] + tail
		hb = false
	var shape := _flight_shape("handball" if hb else "kick", d)
	var flight := {"t": "flight", "to": loc, "dur": shape.x, "apex": shape.y, "recv": a,
			"adapt": true, "h1": 2.4 if kind == "mark" else 1.0}
	var off := _turns(k, ball["pos"], loc)
	if off != Vector2.INF:
		flight["turn"] = true
		flight["h1"] = TURN_CATCH
		var back := ((ball["pos"] as Vector2) - loc).normalized()
		var miss := turn_round(back, _loc(_next_real(k)) - off) - TURN_WAY
		var lean := clampf(miss, -TURN_LEAN, TURN_LEAN)
		flight["turn_h"] = back.rotated(-lean)
		(tail[tail.size() - 1] as Dictionary).merge({"dur": TURN_LEAD, "carry": off, "pause": false,
				"turn_h": back.rotated(-lean), "turn_rest": miss - lean}, true)
	if hb:
		flight.erase("adapt")
		flight["how"] = "handball"
		var giver := _actor_id(prev)
		if giver >= 0 and str((tokens[giver].get("move", {}) as Dictionary).get("name", "")) == TURN_MOVE:
			# Off his fist in the take: at the footage's own pace, and up as high as gravity says for that long.
			flight.merge({"dur": d / TURN_BALL, "apex": _gravity_apex(d / TURN_BALL)}, true)
	if not prev.is_empty() and int(prev.get("side", -1)) != int(ev.get("side", -1)):
		# Possession changed hands without an event (the chain broke down):
		# show the ball won in a contest.
		flight["contest"] = true
	return [flight] + tail


## The receiver takes the ball at its logged spot. The event is released when
## he gets there, or once the ball has sat there a moment (a bobble he is still
## running onto), so a late arrival never holds up the log.
func _receive(k: int, a: int) -> Array:
	# About to be tackled or smothered: he runs onto it where it lies, and is
	# caught there. A rolled ball would be steered to a far receiver, and the
	# next event released metres from its logged spot (a smother 15.8 m off).
	var nk := _next_real(k)
	var roll := not (nk >= 0 and str((events[nk] as Dictionary).get("kind", "")) in ["tackle", "pressure", "smother"])
	return [{"t": "collect", "who": a, "max": 0.25}, {"t": "emit", "log": true},
			{"t": "collect", "who": a, "roll": roll}, {"t": "possess", "who": a}, _hold(k, a)]


## The hold phase after `who` takes event k's ball: how long he holds it, and where he runs it
## when his side's next act is further on.
func _hold(k: int, who: int) -> Dictionary:
	var kind := str((events[k] as Dictionary).get("kind", ""))
	var dur := 0.07 + _rng.randf_range(0.0, 0.06)
	if kind == "mark":
		dur = MARK_WAIT
	elif kind == "kick":
		dur = 0.12 + _rng.randf_range(0.0, 0.08)
	var nk := _next_real(k)
	var carry := Vector2.INF
	var how := ""
	if kind == "mark" and who >= 0 and _snaps(nk):
		# He lines up his snap while the ground waits for him.
		return {"t": "hold", "who": who, "dur": dur, "carry": Vector2.INF, "pause": true, "snap": "line_up",
				"mark": _loc(k)}
	if nk >= 0 and who >= 0:
		var nev: Dictionary = events[nk]
		var nkind := str(nev.get("kind", ""))
		if nkind == "tackle" or nkind == "pressure":
			return {"t": "hold", "who": who, "dur": 0.05}
		if _restart(nk) == "open" and _loc(k).distance_to(_loc(nk)) >= FLIGHT_MIN:
			# The next beat opens with the ball off his boot or fist (_possession_phases: a
			# handball when this event is one, else a kick). The 3D view starts his kick or
			# handball ahead of it (Oval3DAnim), so the hold lasts at least the move's own
			# wind-up: a real footballer takes the ball and gets it on his boot in about half a
			# second, never in the tenth of a second the hold had.
			how = "handball" if _by_hand(k) else "kick"
			dur = maxf(dur, (HANDBALL_LEAD if how == "handball" else KICK_LEAD) * TEMPO)
		if (DISPOSALS.has(nkind) or nkind == "inside50" or nkind == "clanger") \
				and _restart(nk) == "open" and int(nev.get("side", -1)) == int((events[k] as Dictionary).get("side", -2)):
			# The carrier runs on toward the next contest before disposing,
			# which is where most metres come from in real ball movement.
			var here := _loc(k)
			var there := _loc(nk)
			var gap := here.distance_to(there)
			if kind == "handball" and gap > HANDBALL_REACH and gap - HANDBALL_DISH <= HANDBALL_RUN_MAX:
				# Run it down and dish off short: a handball, never a
				# 30 m flick drawn as a kick.
				var dish := there + (here - there).normalized() * HANDBALL_DISH
				return {"t": "hold", "who": who, "dur": dur, "carry": dish, "run": true,
						"max": (gap - HANDBALL_DISH) / float(tokens[who]["top"]) * 1.6 + 0.5, "how": how,
						"aim": there}
			carry = here + (there - here).limit_length(minf(10.0, gap * 0.3))
	return {"t": "hold", "who": who, "dur": dur, "carry": carry, "pause": kind == "mark", "how": how,
			"aim": _loc(nk) if how != "" else Vector2.INF}


## Whether the figures drawn have the snap (Oval3D.build says): without the private clips he takes an ordinary set shot.
var can_snap := true


## Whether event k is a set shot he snaps: from a mark in a forward pocket (SNAP_ANGLE, SNAP_FAR), the left one
## for a right-footer and the right one for a left-footer (director 22 Dec 2026: "Both pockets, by foot").
func _snaps(k: int) -> bool:
	if k < 0 or not can_snap:
		return false
	var ev: Dictionary = events[k]
	var pk := _prev_real(k)
	if not str(ev.get("kind", "")) in ["goal", "behind"] or not bool(ev.get("set_shot", true)) or pk < 0:
		return false
	var mk: Dictionary = events[pk]
	var s := _actor_id(ev)
	if str(mk.get("kind", "")) != "mark" or s < 0 or _actor_id(mk) != s:
		return false
	# Out from the middle of the goals he kicks to, and across to the side away from his kicking foot.
	var way := _dir(int(ev.get("side", 0)))
	var out := MatchMotion.GOAL_X - _loc(pk).x * way
	var across := -_loc(pk).y * way * _snap_foot(s)
	return across > 0.0 and atan2(across, out) >= SNAP_ANGLE and Vector2(out, across).length() <= SNAP_FAR


## 1 for a man who snaps off his right foot, -1 off his left: the SNAP_ numbers are the right-footer's, and his
## are those in a mirror. A player with no foot on record is right-footed.
func _snap_foot(who: int) -> float:
	var pl = GameDB.player_by_id(str(tokens[who].get("pid", "")))
	return -1.0 if pl is Dictionary and str((pl as Dictionary).get("foot", "R")) == "L" else 1.0


## A SNAP_ place (metres to his left, metres ahead) for man `who`, turned the way he faces.
func _snap_place(at: Vector2, who: int, yaw: float) -> Vector2:
	return Vector2(at.x * _snap_foot(who), at.y).rotated(-yaw)


## The way man `who` faces (his figure's yaw) as the run-up of a snap kicked from `at` starts: turned so the ball
## leaves his boot for the middle of the goal he kicks to.
func _snap_yaw(at: Vector2, who: int) -> float:
	var to := Vector2(MatchMotion.GOAL_X * _dir(int(tokens[who]["side"])), 0.0) - at
	return atan2(to.x, to.y) - SNAP_YAW * _snap_foot(who)


## Where man `who` is as he kicks a snap whose run-up starts at `from`, and the way he faces as he lines it up
## (each depends on the other).
func _snap_from(from: Vector2, who: int) -> Dictionary:
	var at := from
	var yaw := 0.0
	for pass_n in range(3):
		yaw = _snap_yaw(at, who)
		at = from + _snap_place(SNAP_RUN, who, yaw)
	return {"at": at, "yaw": yaw}


## Where the man on the mark stands for the snap `who` kicks from `from` to `to`: SNAP_MARK, or the same on the other
## side of the ball's line where the ground leaves him no room.
func _snap_mark(from: Vector2, to: Vector2, who: int) -> Vector2:
	var way := atan2((to - from).x, (to - from).y)
	var spot := MatchMotion.clamp_to_oval(from + _snap_place(SNAP_MARK, who, way), 2.0)
	if Geometry2D.get_closest_point_to_segment(spot, from, to).distance_to(spot) < SNAP_MARK.x * 0.8:
		spot = MatchMotion.clamp_to_oval(from + _snap_place(Vector2(-SNAP_MARK.x, SNAP_MARK.y), who, way), 2.0)
	return spot


## The way man `who` faces while he stands the mark for a snap: the mark, where it is kicked from, so he need not
## turn as the run-up goes across him. INF for anyone else, and once the ball is gone (he watches it, as they do).
func mark_yaw(who: int) -> float:
	if _pi >= _phases.size() or int((_phases[_pi] as Dictionary).get("on_mark", -1)) != who:
		return INF
	var to: Vector2 = (_snap_man["mark"] as Vector2) - tokens[who]["pos"]
	return atan2(to.x, to.y)


## The man on the mark for the snap being lined up: {who, mark (where it is kicked from)}.
var _snap_man := {}


## While a snap is lined up, run and in the air ("snap_line" in the phase: where it leaves his boot, where the ball goes,
## who he is and who stands the mark, who has a spot of his own), nobody else stands within SNAP_CLEAR of the
## ball's line nor runs through there: it leaves low, and went through the man 2 m in front of him. Each stops at the edge on the side he is on, or on the other where the
## boundary leaves him no room.
func _clear_of_snap() -> void:
	if _pi >= _phases.size() or not (_phases[_pi] as Dictionary).has("snap_line"):
		return
	var line: Array = (_phases[_pi] as Dictionary)["snap_line"]
	var from: Vector2 = line[0]
	var to: Vector2 = line[1]
	var side := (to - from).normalized().orthogonal()
	for t in tokens:
		if int(t["id"]) in [int(line[2]), int(line[3])] or hurt.has(int(t["id"])):
			continue
		var pos: Vector2 = t["pos"]
		var near := Geometry2D.get_closest_points_between_segments(pos, t["goal"], from, to)
		if near[0].distance_to(near[1]) >= SNAP_CLEAR:
			continue
		# In there already, he steps straight out; else he pulls up where he would have come nearest.
		var on := Geometry2D.get_closest_point_to_segment(pos, from, to)
		if on.distance_to(pos) >= SNAP_CLEAR:
			on = near[1]
		var out := side * (1.0 if (pos - from).dot(side) >= 0.0 else -1.0)
		if (on.is_equal_approx(from) or on.is_equal_approx(to)) and pos.distance_to(on) > 0.1:
			out = (pos - on).normalized()   # behind him, or past the goal line: not beside the line but off its end
		var spot := MatchMotion.clamp_to_oval(on + out * SNAP_CLEAR, 2.0)
		var over := MatchMotion.clamp_to_oval(on - out * SNAP_CLEAR, 2.0)
		if spot.distance_to(on) < SNAP_CLEAR * 0.7 and over.distance_to(on) > spot.distance_to(on):
			spot = over
		MatchMotion.set_goal(t, spot, maxf(float(t["urgency"]), 0.6), true)


## The way the man lining up his snap faces, INF when `who` is not lining one up.
func snap_yaw(who: int) -> float:
	if _pi >= _phases.size():
		return INF
	var p: Dictionary = _phases[_pi]
	return float(p.get("yaw", INF)) if str(p.get("t", "")) == "hold" and int(p.get("who", -1)) == who else INF


## The kick or handball the ball's holder is about to make, and how long until the ball leaves
## him, in seconds of the picture (the director's clock runs TEMPO times faster). {} when the
## current phase is not his hold before a disposal (_hold's "how"). A running hold ends when
## he reaches his spot (or its time runs out); a standing one when its time does.
func dispose_due(who: int) -> Dictionary:
	if _pi >= _phases.size():
		return {}
	var p: Dictionary = _phases[_pi]
	if str(p.get("t", "")) != "hold" or int(p.get("who", -1)) != who or str(p.get("how", "")) == "":
		return _flight_ahead(who)
	var left := maxf(0.0, float(p.get("dur", 0.0)) - _pt)
	if p.get("run", false):
		var t: Dictionary = tokens[who]
		var d := maxf(0.0, (t["pos"] as Vector2).distance_to(p["carry"]) - 1.5)
		var pace := maxf((t["vel"] as Vector2).length(), 0.5 * float(t.get("top", 7.0)))
		left = d / maxf(pace, 1.0)
		if p.has("max"):
			left = minf(left, maxf(0.0, float(p["max"]) - _pt))
	return {"how": str(p["how"]), "left": left / TEMPO, "aim": p.get("aim", Vector2.INF),
			"snap": p.get("snap_at", Vector2.INF)}


## The same for a kick or handball later in this beat (a free kick's or kick-in's taker, who
## holds or waits with the ball before it): the phases up to the flight are only waits and holds
## with their own times.
func _flight_ahead(who: int) -> Dictionary:
	if str(ball.get("mode", "")) != "held" or int(ball.get("holder", -1)) != who:
		return {}
	var left := 0.0
	for k in range(_pi, _phases.size()):
		var q: Dictionary = _phases[k]
		var t := str(q.get("t", ""))
		var own := maxf(0.0, float(q.get("dur", 0.0)) - (_pt if k == _pi else 0.0))
		if t == "flight":
			var how := str(q.get("how", "kick"))
			if (how != "kick" and how != "handball") or int(q.get("recv", -1)) == who:
				return {}
			return {"how": how, "left": left / TEMPO, "aim": q["to"]}
		if t not in ["wait", "hold"] or q.get("run", false) or int(q.get("who", who)) != who:
			return {}
		left += own
	return {}


## A mark coming to `who`: the ball in flight to him in a beat he marks, how long until it
## reaches him (picture seconds), where it comes down, where it is now and how it comes (a high
## or contested ball is taken overhead, a flatter one on the chest). "then" is where he handballs it
## when he turns and gives it off in the same move (_turns). {} otherwise.
func catch_due(who: int) -> Dictionary:
	if _pi >= _phases.size() or str(_beat.get("kind", "")) != "mark":
		return {}
	var p: Dictionary = _phases[_pi]
	if str(p.get("t", "")) != "flight" or int(p.get("recv", -1)) != who:
		return {}
	var high := _overhead(p, float(p.get("apex", 0.0)))
	var due := {"how": "mark", "left": maxf(0.0, float(p["dur"]) - _pt) / TEMPO, "aim": p["to"],
			"from": ball["pos"], "h": MARK_OVERHEAD if high else MARK_CHEST}
	if p.get("turn", false):
		due["then"] = _loc(_next_real(int(_beat["k"])))
	return due


## True when the mark of a kick in phase `p` that rises `apex` m is taken overhead, false on the chest.
func _overhead(p: Dictionary, apex: float) -> bool:
	return apex >= MARK_HIGH_APEX or bool(p.get("contest", false))


## A centre bounce's phases: everyone to his centre bounce spot (the men the match had at the
## bounce in the square), a wait, the bounce and the ruck's tap to the logged winner at loc.
func _centre_phases(k: int, a: int, loc: Vector2) -> Array:
	var pk := _prev_play(k)
	var after_goal := pk >= 0 and str((events[pk] as Dictionary).get("kind", "")) == "goal"
	var layout := {}
	for t in tokens:
		layout[int(t["id"])] = _centre_spot(t, a)
	# The men the match had at this bounce ("bounce" on the chain's first event) stand in the
	# centre square (director 2026-11-26, "Make all three"): after an interchange the man who
	# came on for a winger can be one of the four, and his wing spot would leave him 36 m from
	# the ball. A man holding a square spot who did not attend swaps with him. The ruck (listed
	# first) gets the spot nearest the ball.
	var men: Array = (events[k] as Dictionary).get("bounce", [])
	if men.size() == 2:
		for side in range(2):
			var want := {}
			var ins := []
			for num in men[side]:
				var id := int((_ids[side] as Dictionary).get(int(num), -1))
				if id >= 0:
					want[id] = true
					var p: Vector2 = layout[id]
					if id != a and (absf(p.x) > 25.0 or absf(p.y) > 25.0):
						ins.append(id)
			var outs := []
			for t in tokens:
				var id2 := int(t["id"])
				var q: Vector2 = layout[id2]
				if int(t["side"]) == side and id2 != a and not want.has(id2) \
						and absf(q.x) <= 25.0 and absf(q.y) <= 25.0:
					outs.append(id2)
			outs.sort_custom(func(x, y): return (layout[x] as Vector2).length() < (layout[y] as Vector2).length())
			for j in range(mini(ins.size(), outs.size())):
				var tmp: Vector2 = layout[ins[j]]
				layout[ins[j]] = layout[outs[j]]
				layout[outs[j]] = tmp
	return [
		# At the start of a quarter the ball is with the umpire in the centre already (the break
		# is off the picture): it is put there, never sent sliding from where the last quarter
		# ended (bug bash 2026-11-23). After a goal it goes back while the replay is on.
		{"t": "setup", "layout": layout, "ball_to": Vector2.ZERO, "mode": "centre", "keep": a,
			"min": 1.1 if after_goal else 0.8, "max": 4.0, "place": not after_goal},
		{"t": "wait", "dur": 0.3},
		{"t": "bounce", "at": Vector2.ZERO, "recv": a, "loc": loc},
		{"t": "flight", "to": loc, "dur": 0.3, "h0": 3.5, "recv": a, "how": "ruck_tap"},
	]


## A kick-in after a behind, as MatchSim plays it: the defending side restarts
## from its goal square (the logged fp) with no contest, while the side that
## scored sets a zone. `kicker` takes the ball there; the kick itself is the
## logged disposal that follows.
func _kickin_phases(k: int, kicker: int, g: Vector2) -> Array:
	var pk := _prev_real(k)
	var kside := 1 - int((events[pk] as Dictionary).get("side", 0))
	var dir := _dir(kside)
	if kicker < 0 or int(tokens[kicker]["side"]) != kside:
		# No logged kicker yet (an error logged first): the full back has it.
		kicker = -1
		var best := INF
		for t in tokens:
			if int(t["side"]) == kside and str(t["role"]) == "DEF":
				var d := (t["pos"] as Vector2).distance_to(g)
				if d < best:
					best = d
					kicker = int(t["id"])
	var layout := {}
	var zone_side := 1 - kside
	var used := {"FWD": 0, "MID": 0, "DEF": 0}
	for t in tokens:
		var id := int(t["id"])
		if id == kicker:
			layout[id] = g + Vector2(dir * 1.0, 0)
		elif int(t["side"]) == zone_side:
			var grp := "MID" if str(t["role"]) == "RUCK" else str(t["role"])
			var pts: Array = ZONE.get(grp, ZONE["MID"])
			var i := int(used.get(grp, 0))
			used[grp] = i + 1
			var p := MatchMotion.on_ground(pts[i] if i < pts.size() else Vector2(12, -20 + 10 * (i - pts.size())))
			layout[id] = Vector2(p.x * _dir(zone_side), p.y) + (t["jitter"] as Vector2) * 0.4
		else:
			layout[id] = _structure_spot(t, g, kside)
	# When the match has the kicker tackled, pressed or smothered straight after the kick-in, the
	# man it names stands the mark: 15 m in front of the kick-off line, the AFL rule since 2021
	# (24 m out from goal; director 2026-11-26, "Make all three"). Otherwise he would start in
	# his zone up the ground and the replay would show the tackle far from where it happened.
	var nk := _next_real(k)
	if kicker >= 0 and nk >= 0 and str((events[nk] as Dictionary).get("kind", "")) in ["tackle", "pressure", "smother"]:
		var tk := _actor_id(events[nk])
		if tk >= 0 and int(tokens[tk]["side"]) == zone_side:
			layout[tk] = Vector2(-dir * (MatchMotion.GOAL_X - 24.0), g.y)
	# The ball is not sent to the goal square on its own (it slid there at chest height with
	# nobody holding it: bug bash 2026-11-23). As a full back does, the kicker fetches it from
	# where it went over, then runs it to the square with it in his hands.
	var spot: Vector2 = layout.get(kicker, g) if kicker >= 0 else g
	return [
		{"t": "setup", "layout": layout, "ball_to": g, "mode": "kickin", "min": 0.9, "max": 4.0, "keep": kicker,
			"fetch": kicker},
		{"t": "collect", "who": kicker},
		{"t": "possess", "who": kicker, "quiet": true},
		{"t": "hold", "who": kicker, "carry": spot, "run": true, "max": KICKIN_RUN_MAX},
		{"t": "wait", "dur": 0.3},
	]


## A logged ball-up: the ball gets to where play stopped (the kick or scramble
## that ended the chain), a pack forms, the umpire throws it up. The tap to
## whoever wins it opens the next beat.
func _ballup_phases(k: int) -> Array:
	var at := _loc(k)
	var out := []
	var d := (ball["pos"] as Vector2).distance_to(at)
	if d > 3.0:
		var shape := _flight_shape("kick", d)
		out.append({"t": "flight", "to": at, "dur": shape.x, "apex": shape.y, "recv": -1,
				"mode": "stoppage"})
	elif _ballup_pin.has(k) and (_ballup_pin[k] as Vector2).length() > 3.0:
		# Pinned to the ball (Win Contest): no flight to the logged spot, but the
		# ball-up keeps the time that flight took, so the pack forms and every
		# later beat runs when it did before the pin.
		out.append({"t": "wait", "dur": _flight_shape("kick", (_ballup_pin[k] as Vector2).length()).x,
				"drop": at})
	var nk := _next_real(k)
	var winner := _taker_id(events[nk]) if nk >= 0 else -1
	var members := _nearest(at, 0, _pack_n(0), [winner]) + _nearest(at, 1, _pack_n(1), [winner])
	for t in tokens:
		if str(t["role"]) == "RUCK" and not members.has(int(t["id"])):
			members.append(int(t["id"]))
	if winner >= 0 and not members.has(winner):
		members.append(winner)
	var extra := _pack_n(0) + _pack_n(1) - 6
	out += [{"t": "pack", "at": at, "members": members, "min": STOPPAGE_WAIT, "max": STOPPAGE_WAIT + 0.55 + PACK_EXTRA_WAIT * extra,
				"need": 4 + extra, "mode": "stoppage", "winner": winner, "drop": at, "pause": true},
			{"t": "throwup", "at": at},
			{"t": "emit", "log": true}]
	return out


## The disposal has crossed the line. The ball reaches the boundary and the
## nearby players form a pack; the next possession beat is the actual throw-in.
func _throwin_phases(k: int) -> Array:
	var at := _loc(k)
	var out := []
	var d := (ball["pos"] as Vector2).distance_to(at)
	if d > 2.0:
		var shape := _flight_shape("kick", d)
		out.append({"t": "flight", "to": at, "dur": shape.x, "apex": shape.y,
				"recv": -1, "mode": "stoppage"})
	var infield := Vector2(at.x, at.y * 0.78)
	var nk := _next_real(k)
	var winner := _taker_id(events[nk]) if nk >= 0 else -1
	var members := _nearest(infield, 0, _pack_n(0), [winner]) + _nearest(infield, 1, _pack_n(1), [winner])
	for t in tokens:
		if str(t["role"]) == "RUCK" and not members.has(int(t["id"])):
			members.append(int(t["id"]))
	if winner >= 0 and not members.has(winner):
		members.append(winner)
	var extra := _pack_n(0) + _pack_n(1) - 6
	out += [{"t": "pack", "at": infield, "in_from": at, "members": members, "min": STOPPAGE_WAIT, "max": STOPPAGE_WAIT + 0.5 + PACK_EXTRA_WAIT * extra,
				"need": 4 + extra,
				"mode": "stoppage", "winner": winner, "pause": true},
			{"t": "emit", "log": true}]
	return out


## A last-disposal or out-on-full free: show the ball crossing the line. The
## following possession beat uses the normal free-kick restart.
func _boundary_free_phases(k: int) -> Array:
	var at := _loc(k)
	var out := []
	var d := (ball["pos"] as Vector2).distance_to(at)
	if d > 2.0:
		var shape := _flight_shape("kick", d)
		out.append({"t": "flight", "to": at, "dur": shape.x, "apex": shape.y,
				"recv": -1, "mode": "stoppage"})
	out += [{"t": "emit", "log": true}] + _take_free(_actor_id(events[k])) + [{"t": "wait", "dur": 0.35, "ease": true}]
	return out


## Walk the mark 50m toward goal. The recipient does not take possession
## until the following free-kick restart beat.
func _fifty_phases(k: int) -> Array:
	var at := _loc(k)
	var d := (ball["pos"] as Vector2).distance_to(at)
	var who := _actor_id(events[k])
	var out := []
	if d > 1.0 and who >= 0:
		# He has the ball from the free (or takes it where it lies first): he
		# carries it up to the new mark, as a player does. A ball flown 50 m
		# ahead of him lay alone for six seconds while he ran to it
		# (picture_truth, a 49 m penalty), and a ball flown with nobody kicking
		# it breaks the oval's first rule.
		out += _take_free(who)
		out.append({"t": "hold", "who": who, "carry": at, "run": true, "mode": "stoppage",
				"max": d / float(tokens[who]["top"]) * 1.6 + 0.5})
	elif d > 1.0:
		# Never quicker than a kick covers the ground: 0.35 + d / 110 sent a
		# 50 m penalty's ball at 62.2 m a second (picture_truth, ball speed).
		var sdur := maxf(clampf(0.35 + d / 110.0, 0.35, 0.9), _flight_shape("kick", d).x)
		out.append({"t": "flight", "to": at, "dur": sdur,
				"apex": _gravity_apex(sdur), "recv": who, "mode": "stoppage"})
	out += [{"t": "emit", "log": true}, {"t": "wait", "dur": 0.25, "ease": true}]
	return out


## A run-down (director, 2026-11-23: chase-downs from behind, the engine giving some tackles a
## run): MatchSim tags a held tackle with "run_down" metres (MatchSim._run_down). Its spot is that far
## across the ground from where the carrier got the ball, away from the tackler (_loc), at the
## sim's own field position. The carrier runs there and the tackler runs him down from behind:
## the carrier's pace is set every frame so that the tackler reaches him as he reaches the spot
## (no slower than RUN_DOWN_SLOW, no faster than RUN_DOWN_FAST of his top), and the take comes
## when the carrier is within RUN_DOWN_AT of it with the tackler at his back (RUN_DOWN_REACH).
const RUN_DOWN_SLOW := 0.55
## The fastest share of his top speed the carrier is given on a run-down.
const RUN_DOWN_FAST := 0.95
## The take comes once the carrier is this close to the run-down spot (m).
const RUN_DOWN_AT := 0.8
## ...with the tackler this close at his back (m).
const RUN_DOWN_REACH := 1.8
## The longest a run-down chase may take (director seconds).
const RUN_DOWN_MAX := 6.0
## ...and how much longer when a take of the 3D view has begun (director seconds, lead_run_down).
const RUN_DOWN_TAKE := 2.5


## One step of a run-down (_done "chase"): the carrier's pace for the tackler to reach him at the
## spot, the tackler flat out at his back. True when the take comes.
func _run_down_step(p: Dictionary, tk: Dictionary, v: Dictionary) -> bool:
	if p.has("take"):
		# The 3D view's take is running the two of them in (lead_run_down): the tackle lands with it.
		return float(p["take"]) <= 0.0 or _pt >= float(p["max"]) + RUN_DOWN_TAKE
	var to: Vector2 = p["to"]
	var vp: Vector2 = v["pos"]
	var gap := vp.distance_to(tk["pos"])
	var left := vp.distance_to(to)
	if (left <= RUN_DOWN_AT and gap <= RUN_DOWN_REACH) or _pt >= float(p["max"]):
		return true
	if left <= RUN_DOWN_AT:
		# There before the tackler: he holds the spot, the tackler comes on.
		MatchMotion.set_goal(v, to, 0.2, true)
	else:
		var catch_t := maxf(0.0, (to.distance_to(tk["pos"]) - RUN_DOWN_REACH * 0.5)) / maxf(float(tk["top"]), 0.1)
		var want := clampf(left / maxf(catch_t, 0.05) / maxf(float(v["top"]), 0.1), RUN_DOWN_SLOW, RUN_DOWN_FAST)
		var u := clampf((want - MatchMotion.JOG_SHARE) / (1.0 - MatchMotion.JOG_SHARE), 0.0, 1.0)
		# Aimed past the spot, so he runs through it rather than braking into it.
		var dir := (to - vp) / maxf(left, 0.01)
		MatchMotion.set_goal(v, to + dir * 4.0, u, true)
	# The tackler aims through him (aimed at him, arrive braking held him to the carrier's pace).
	var on: Vector2 = vp - (tk["pos"] as Vector2)
	var aim := vp + on.normalized() * 6.0 if gap > RUN_DOWN_REACH else vp
	MatchMotion.set_goal(tk, aim, 1.0, true)
	# He sets off after him once. The man he is after runs across him, so where he heads moves on and he drops that move
	# (MatchMotion.MOVE_QUIT): beginning it again each time, he stood there 1.6 s.
	if p.get("_set_off", false):
		tk["move_rest"] = maxf(float(tk.get("move_rest", 0.0)), 0.1)
	p["_set_off"] = p.get("_set_off", false) or tk.has("move")
	return false


## Animation seconds until a run-down's take comes (_run_down_step): the carrier at his spot and
## the tackler at his back, whichever is later. INF when no run-down is running.
func run_down_due() -> float:
	if not chasing_down():
		return INF
	var p: Dictionary = _phases[_pi]
	var tk: Dictionary = tokens[int(p["who"])]
	var v: Dictionary = tokens[int(p["victim"])]
	var vp: Vector2 = v["pos"]
	var left := maxf(0.0, vp.distance_to(p["to"]) - RUN_DOWN_AT)
	var t_spot := left / maxf((v["vel"] as Vector2).length() * TEMPO, 0.5)
	var gap: Vector2 = vp - (tk["pos"] as Vector2)
	var closing := ((tk["vel"] as Vector2) - (v["vel"] as Vector2)).dot(gap.normalized()) * TEMPO
	var t_reach := maxf(0.0, gap.length() - RUN_DOWN_REACH) / maxf(closing, 0.5)
	return maxf(t_spot, t_reach)


## Whether the tackle being run down now is a chase-down from behind (the crowd calls "Ball!").
func chasing_down() -> bool:
	if not str(_beat.get("kind", "")) in ["tackle", "free"] or _pi >= _phases.size():
		return false
	var p: Dictionary = _phases[_pi]
	return str(p.get("t", "")) == "chase" and bool(p.get("chasing", false))


## Whether the ball comes loose in the run-down under way (its event says where it comes to rest). Known
## before the arms meet: the 3D view has a tackle of its own for it (Oval3DAnim._film_tackle).
func run_down_spills() -> bool:
	return chasing_down() and (events[int(_beat["k"])] as Dictionary).has("loose_to")


## How far (m) the man being run down still is from the spot he is caught at.
func run_down_left() -> float:
	var p: Dictionary = _phases[_pi]
	return (tokens[int(p["victim"])]["pos"] as Vector2).distance_to(p["to"])


## The 3D view's take has the run-down's two men from here, and its tackle lands in `left` seconds of the
## picture: the chase ends then, so the ball comes out as the picture shows it.
## `up` is how long after it the take has both men on their feet, for one with a time of its own.
func lead_run_down(left: float, up := TAKE_UP) -> void:
	if chasing_down():
		(_phases[_pi] as Dictionary).merge({"take": left, "take_up": up}, true)


## The phases of a tackle, event k: a chase (a run-down when MatchSim tags it "run_down"), then the
## event released and both men down.
func _tackle_phases(k: int) -> Array:
	var ev: Dictionary = events[k]
	var tk := _actor_id(ev)
	var victim := int(ball["holder"])
	if victim >= 0 and int(tokens[victim]["side"]) == int(ev.get("side", -1)):
		victim = -1
	if victim < 0:
		var pk := _prev_real(k)
		if pk >= 0:
			victim = _actor_id(events[pk])
	if tk < 0 or victim < 0:
		return [{"t": "emit", "log": true}]
	var chase := {"t": "chase", "who": tk, "victim": victim, "max": 1.6, "run_in": true}
	if float(ev.get("run_down", 0.0)) > 0.0:
		chase.merge({"run_down": true, "to": _loc(k), "max": RUN_DOWN_MAX}, true)
	return [chase,
			{"t": "emit", "log": true},
			{"t": "down", "who": tk, "victim": victim, "dur": 0.55, "spills": chase.has("run_down") and ev.has("loose_to")}]


## A blocked kick: the defender reaches the boot, the ball spills and both
## sides react to the loose ball. No automatic possession is invented here.
func _smother_phases(k: int) -> Array:
	var ev: Dictionary = events[k]
	var who := _actor_id(ev)
	var victim := int(ball["holder"])
	if who < 0 or victim < 0:
		return [{"t": "emit", "log": true}, {"t": "fumble", "dur": 0.25}]
	return [{"t": "chase", "who": who, "victim": victim, "max": 0.8},
			{"t": "emit", "log": true},
			{"t": "fumble", "dur": 0.25, "how": "smother", "who": who, "other": victim}]


## A spoil happens at the drop of the ball and leaves it alive on the deck.
func _spoil_phases(k: int) -> Array:
	var ev: Dictionary = events[k]
	var who := _actor_id(ev)
	var loc := _loc(k)
	var out := []
	var d := (ball["pos"] as Vector2).distance_to(loc)
	if d > 1.0:
		var shape := _flight_shape("kick", d)
		out.append({"t": "flight", "to": loc, "dur": shape.x, "apex": shape.y,
				"recv": -1, "mode": "open"})
	if who >= 0:
		out.append({"t": "collect", "who": who, "max": 0.18})
	out += [{"t": "emit", "log": true}, {"t": "fumble", "dur": 0.28, "how": "spoil", "who": who}]
	return out


## Pressure that forces a turnover: the presser closes on the carrier and
## the ball spills to him, no stoppage. The phases of event k: the tackle's first two,
## then the presser collects the ball and holds it.
func _pressure_phases(k: int) -> Array:
	var ph := _tackle_phases(k)
	if ph.size() < 3:
		return ph
	var who := int((ph[0] as Dictionary)["who"])
	# A presser the chase left short: the spilled ball comes his way off the
	# men nearest it, as a free's taker's does (seed 1 RIC v SYD k511, k545:
	# 20-29 m off, the ball waited 1.8-2.5 s).
	# He then holds it as any winner does (_hold): when the next beat opens with his kick, for its
	# wind-up, so the ball leaves his boot on the clip's contact frame (director 2026-12-04: "Yes,
	# wait for contact"; without it the ball was off his boot 3 frames after he won it, id32 f620).
	return [ph[0], ph[1], {"t": "collect", "who": who, "roll": true}, {"t": "possess", "who": who},
			_hold(k, who)]


## The phases of an inside 50, event k: the entry kick, or a handball, to the next taker, landing
## on the set shot's spot when the next event is a mark in front of goal.
func _inside50_phases(k: int) -> Array:
	var ev: Dictionary = events[k]
	var a := _actor_id(ev)
	var out := []
	if a >= 0 and int(ball["holder"]) != a:
		out += [{"t": "collect", "who": a}, {"t": "possess", "who": a, "quiet": true}]
	var loc := _loc(k)
	var nk := _next_real(k)
	var recv := _taker_id(events[nk]) if nk >= 0 else -1
	var src: Vector2 = ball["pos"]
	if nk >= 0 and str(events[nk].get("kind", "")) == "mark" and (events[nk] as Dictionary).has("band"):
		# He marks where he kicks from (T2.24): the entry lands on the set
		# shot's spot, on the side of the ground it was coming down. Not when
		# that spot is well behind the kicker (an entry logged on the goal line
		# with a 45 m band): an entry never flies back towards his own goal.
		var spot := _set_spot(int(events[nk].get("side", 0)), str(events[nk]["band"]), loc.y)
		if (spot.x - src.x) * _dir(int(ev.get("side", 0))) > -SET_SPOT_BACK:
			loc = spot
			_locs[nk] = loc
	var d := src.distance_to(loc)
	# MatchSim logs the entry after the carrier's own disposal: when that was a
	# handball (he was already inside 50), it goes in by hand, not by foot (row
	# 201 gap 7: about 22 handballs a team a game were drawn as kicks).
	var pk := _prev_real(k)
	var by_hand := pk >= 0 and str((events[pk] as Dictionary).get("kind", "")) == "handball" \
			and _actor_id(events[pk]) == a and recv >= 0
	if by_hand:
		out.append({"t": "emit"})
		if d <= HANDBALL_REACH:
			var hs := _flight_shape("handball", d)
			out += [{"t": "flight", "to": loc, "dur": hs.x, "apex": hs.y, "recv": recv, "how": "handball"}]
		else:
			# A short dish, and whoever takes it (a teammate, or a defender who reads it)
			# runs it on to where MatchSim has his next act.
			var mid := src + (loc - src).normalized() * HANDBALL_DISH
			var hs := _flight_shape("handball", HANDBALL_DISH)
			out += [{"t": "flight", "to": mid, "dur": hs.x, "apex": hs.y, "recv": recv, "how": "handball"},
					{"t": "collect", "who": recv}, {"t": "possess", "who": recv, "quiet": true},
					{"t": "hold", "who": recv, "carry": loc, "run": true,
						"max": (d - HANDBALL_DISH) / float(tokens[recv]["top"]) * 1.6 + 0.5}]
		return out
	if recv >= 0 and str((events[nk] as Dictionary).get("kind", "")) == "mark":
		# Marked: his mark's own beat flies it into his hands, as any kick to a man who marks it (_possession_phases). Flown
		# here it came down at his feet and jumped up into them.
		return out + [{"t": "emit"}]
	var shape := _flight_shape("kick", d)
	out += [{"t": "emit"},
			{"t": "flight", "to": loc, "dur": shape.x, "apex": shape.y, "recv": recv,
				"adapt": true, "contest": true, "log_k": k, "mode": "shot"}]
	if recv < 0:
		out.append({"t": "wait", "dur": 0.1})
	return out


## A rushed behind: the defender runs over his own goal line inside the behind posts (9.6 m out), at
## least this far in from them (metres), and pulls up this far past it.
const RUSH_POSTS_IN := 1.0
## How far past his goal line the rusher pulls up (m).
const RUSH_OVER := 3.0
## How long the play stays on a shot once it has come down (s): what a behind always had, when the ball came down on the
## line. The picture stays with it (Oval3DBroadcast.SHOT_TAIL).
const SHOT_SEEN := 0.45
## A rusher pulls up before he lets the ball go: below this (m/s) he puts it down, and the
## umpire's call waits at most DOWN_WAIT_MAX (s) past its own length for him to slow to it.
const DOWN_SPEED := 1.0
## The most the umpire's call waits past its own length for the rusher to slow (s).
const DOWN_WAIT_MAX := 0.8
## How far in front of the rusher the ball is put down (m).
const DOWN_AHEAD := 0.5


## The phases of a shot, event k: a rushed behind run over the line, or a set shot or open-play
## shot kicked at the posts, then the event released and the celebration.
func _shot_phases(k: int) -> Array:
	var ev: Dictionary = events[k]
	var s := _actor_id(ev)
	var side := int(ev.get("side", 0))
	var goal := str(ev.get("kind", "")) == "goal"
	var gy := _rng.randf_range(-2.4, 2.4) if goal \
			else signf(_rng.randf() - 0.5) * _rng.randf_range(4.0, 8.5)
	var target := Vector2(MatchMotion.GOAL_X * _dir(side), gy)
	var out := []
	# Rushed through by the defender who had it (P2-1): backed up on his own goal
	# line, he gathers it and runs straight over the line with it in his hands
	# (director 2026-11-27: "hed simply run over the line", "he would take the
	# straightest path to the line"), square to it and inside the behind posts,
	# with the man who closed him down at his back. The ball never leaves him.
	var rusher := _token_by_pid(str(ev.get("rusher_id", ""))) if bool(ev.get("rushed", false)) else -1
	if rusher >= 0:
		var from: Vector2 = ball["pos"]
		var gx := MatchMotion.GOAL_X * _dir(side)
		var posts := 9.6 - RUSH_POSTS_IN
		var line := Vector2(gx, clampf(from.y, -posts, posts))
		var over := line + Vector2(RUSH_OVER * _dir(side), 0.0)
		var chaser := _token_by_pid(str(ev.get("presser_id", "")))
		var run := {"t": "hold", "who": rusher, "carry": over, "run": true, "past_line": true, "square": posts,
				"reach": RUSH_OVER - 1.0, "max": from.distance_to(over) / float(tokens[rusher]["top"]) * 1.6 + 0.5}
		if chaser >= 0 and chaser != rusher:
			# He chases him all the way, over the line a stride behind him.
			run["chaser"] = chaser
			run["chase_to"] = line + Vector2(1.0 * _dir(side), 0.0)
		# Done once he is a stride over the line (RUSH_OVER less the reach): the umpire's call.
		# After the call he pulls up and puts the ball down in front of him, unless he takes the
		# kick-in himself, so it is on the turf before anyone moves off for the kick-in.
		var nk := _next_real(k)
		var keeps := nk >= 0 and str((events[nk] as Dictionary).get("player_id", "")) == str(ev.get("rusher_id", ""))
		return [{"t": "collect", "who": rusher, "roll": true}, {"t": "possess", "who": rusher, "quiet": true}, run,
				{"t": "emit", "log": true, "flash": "behind"},
				{"t": "celebrate", "who": -1, "dur": 0.45, "down": not keeps}]
	# A bomb that sailed over the pack is still in the air: no new kick.
	var pk := _prev_real(k)
	var over := pk >= 0 and str((events[pk] as Dictionary).get("kind", "")) == "pack" \
			and str((events[pk] as Dictionary).get("outcome", "")) == "through"
	# A set shot (from a mark) is staged: he steps back and the ground holds.
	# In open play he kicks on the move and everyone else keeps playing.
	var set_shot := bool(ev.get("set_shot", true))
	if over:
		pass
	elif s >= 0 and _snaps(k):
		out += [{"t": "collect", "who": s}, {"t": "possess", "who": s, "quiet": true},
				{"t": "hold", "who": s, "dur": SNAP_LEAD, "carry": Vector2.INF, "snap": "run_up", "how": "kick"}]
	elif s >= 0 and set_shot:
		out += [{"t": "collect", "who": s}, {"t": "possess", "who": s, "quiet": true},
				{"t": "hold", "who": s, "dur": 0.45, "carry": Vector2.INF, "back": true}]
	elif s >= 0:
		var on := (target - (ball["pos"] as Vector2)).normalized() * 4.0
		# He runs onto it before he shoots: capped at 0.35 s, the ball was put
		# in his hands from up to 4.6 m and kicked from where it lay (seed 31
		# FRE v STK, five open-play shots).
		out += [{"t": "collect", "who": s, "roll": true}, {"t": "possess", "who": s, "quiet": true},
				{"t": "hold", "who": s, "dur": 0.0, "carry": (ball["pos"] as Vector2) + on}]
	var d := (ball["pos"] as Vector2).distance_to(target)
	if not set_shot:
		out.append({"t": "crumb", "at": target, "side": side})
	var shot := _flight_shape("kick", d)
	out += [{"t": "flight", "to": target, "dur": shot.x, "apex": shot.y,
				"recv": -1, "mode": "shot", "shot": "set" if set_shot else "play",
				"snapped": not over and _snaps(k)},
			{"t": "emit", "log": true, "flash": "goal" if goal else "behind"},
			{"t": "celebrate", "who": s, "dur": 1.2 if goal else 0.45}]
	return out


## ARD-M4-013: the coach's set-shot call, staged from what the log names.
## Each call starts the same way, at the mark (he steps back, the ground
## holds), then looks different: he shoots, plays on to a teammate leading
## up, or bombs it high into a goal-square pack.
func _set_up(who: int) -> Array:
	if who < 0:
		return []
	return [{"t": "collect", "who": who}, {"t": "possess", "who": who, "quiet": true},
			{"t": "hold", "who": who, "dur": 0.45, "carry": Vector2.INF, "back": true}]


## Plays on: a short kick to the teammate leading up, or to the defender who
## cuts it off (a rebound follows when it is intercepted).
func _pass_phases(k: int) -> Array:
	var s := _actor_id(events[k])
	var out := _set_up(s) + [{"t": "emit", "log": true}]
	var nk := _next_real(k)
	if nk < 0:
		return out
	var nev: Dictionary = events[nk]
	var r := _taker_id(nev)
	var to_r := _token_by_pid(str(events[k].get("to_id", "")))
	if r < 0 and to_r >= 0 and str(nev.get("player_id", "")) == "":
		# The log names who it goes to, and the next event (a ball-up off his chance) doesn't
		# name him: it goes to him, where he is (it stayed in the kicker's hands, no kick at all).
		r = to_r
		nev = {}
	if r < 0:
		return out
	# A pass marked on the lead, or cut off by the other side (a rebound), comes down where the
	# log has it, and he runs to it: at the interceptor's own feet it carried 15-21 m past the
	# spot on a ground shorter than the standard oval (MCG, suite match).
	var to: Vector2 = _loc(nk) if str(nev.get("kind", "")) in ["receive", "rebound"] \
			else (tokens[r]["pos"] as Vector2)
	var d := (ball["pos"] as Vector2).distance_to(to)
	var hand := bool(events[k].get("hand", false))
	var shape := _flight_shape("handball" if hand else "kick", d)
	out.append({"t": "flight", "to": to, "dur": shape.x, "apex": shape.y, "recv": r,
			"adapt": true, "h1": 2.4, "mode": "open", "by_hand": hand})
	return out


## He marks the pass on the lead: his own set shot follows.
func _set_receive_phases(k: int) -> Array:
	var a := _actor_id(events[k])
	if a < 0:
		return [{"t": "emit", "log": true}]
	return [{"t": "collect", "who": a, "max": 0.3}, {"t": "possess", "who": a},
			{"t": "emit", "log": true}]


## Bombed into the goal square: the named players and the nearest of each
## side form the pack under a high ball; it ends as the log says. "through"
## leaves the ball with the kicker, whose own shot follows over the pack.
func _pack_phases(k: int) -> Array:
	var ev: Dictionary = events[k]
	var side := int(ev.get("side", 0))
	var outcome := str(ev.get("outcome", ""))
	var kicker := int(ball["holder"])
	if kicker < 0 and outcome == "through":
		kicker = _actor_id(ev)
	var at := Vector2(_fp_x(ev), 0.0)
	var named := {}
	for key in ["marker_id", "spoiler_id", "crumber_id", "defender_id"]:
		var t := _token_by_pid(str(ev.get(key, "")))
		if t >= 0:
			named[key] = t
	var members := []
	for key in named:
		if not members.has(named[key]) and key != "crumber_id":
			members.append(named[key])
	var skip := members + ([kicker] if kicker >= 0 else [])
	members += _nearest(at, side, 2, skip) + _nearest(at, 1 - side, 2, skip)
	var out := _set_up(kicker)
	out.append({"t": "pack", "at": at, "members": members, "min": 0.3, "max": 1.0, "mode": "shot"})
	# The crumber lurks at the front of the pack, not in it.
	if named.has("crumber_id"):
		var front := at - Vector2(6.0 * _dir(side), 0.0)
		out.append({"t": "hold", "who": named["crumber_id"], "dur": 0.0, "carry": front})
	var d := (ball["pos"] as Vector2).distance_to(at)
	# The bomb into the pack keeps its height; gravity sets its hang (director 2026-12-04:
	# "Keep heights, real time").
	var bomb := clampf(8.0 + d * 0.25, 10.0, 18.0)
	var flight := {"t": "flight", "to": at, "dur": _gravity_dur(bomb), "apex": bomb,
			"recv": -1, "h1": 2.6, "mode": "shot", "bomb": true}
	match outcome:
		"through":
			# Over every hand in the pack: the score beat carries it on.
			flight["h1"] = 5.5
			out.append(flight)
			return out + [{"t": "emit", "log": true}]
		"marked", "defence":
			var who := int(named.get("marker_id" if outcome == "marked" else "defender_id", -1))
			flight["recv"] = who
			out.append(flight)
			if who >= 0:
				out += [{"t": "possess", "who": who}]
			return out + [{"t": "emit", "log": true}]
		_:
			# Spoiled: a fist in the pack and the ball spills to the deck.
			out.append(flight)
			var sp := int(named.get("spoiler_id", -1))
			if sp >= 0:
				out.append({"t": "collect", "who": sp, "max": 0.18})
			return out + [{"t": "emit", "log": true}, {"t": "fumble", "dur": 0.28}]


## The token id of the player with id pid; -1 when none.
func _token_by_pid(pid: String) -> int:
	if pid == "":
		return -1
	for t in tokens:
		if str(t["pid"]) == pid:
			return int(t["id"])
	return -1


## A free paid off a kick or handball (a block in the marking contest) is given
## where that ball came down, and the log has no landing of its own. So the
## disposal is drawn to the free's spot here; without it the ball stayed on the
## boot and reached the free's taker on a 0.4 s rocket, back past him (seed 43:
## 36 m, a defender's clearing kick).
func _free_phases(k: int) -> Array:
	var out := []
	var pk := _prev_real(k)
	var pkind := "" if pk < 0 else str((events[pk] as Dictionary).get("kind", ""))
	var tk := _actor_id(events[k])
	var victim := _tackled_for(k)
	if pkind in ["kick", "handball"]:
		var loc := _loc(k)
		var d := (ball["pos"] as Vector2).distance_to(loc)
		if d > 1.0:
			var shape := _flight_shape("handball" if pkind == "handball" and d < 18.0 else "kick", d)
			out.append({"t": "flight", "to": loc, "dur": shape.x, "apex": shape.y,
					"recv": victim if victim >= 0 else tk})
	if victim >= 0:
		# Holding the ball and incorrect disposal are paid off a tackle, as in real footy: the
		# man caught has it, the man paid the free runs him down and tackles him (the tackle
		# clips), the umpire pays it, and the tackler gets up and takes the ball. A ball still
		# loose is his to run onto first: given him where he stood, it jumped 31 m to his hands
		# (suite match RIC v SYD, event 658: the ball loose at the free's spot, him upfield).
		var his := [{"t": "possess", "who": victim, "quiet": true}] if not out.is_empty() \
				else _take_free(victim)
		return out + his + [
				{"t": "chase", "who": tk, "victim": victim, "max": 1.6, "run_in": true},
				{"t": "down", "who": tk, "victim": victim, "dur": 0.55},
				{"t": "emit"}, {"t": "wait", "dur": TAKE_UP}] + _take_free(tk) \
				+ [{"t": "wait", "dur": 0.5, "ease": true}]
	# The umpire pays it, and the man it is paid to takes the ball: it never
	# rolls on through the free with nobody's hands on it.
	return out + [{"t": "emit"}] + _take_free(_actor_id(events[k])) + [{"t": "wait", "dur": 0.5, "ease": true}]


## The man caught holding the ball (or dropping it) in tackled free `k`: -1 when the free
## is not paid off a tackle, or either man is not on the ground.
func _tackled_for(k: int) -> int:
	var ev: Dictionary = events[k]
	if not str(ev.get("free_cause", "")) in ["holding_ball", "incorrect_disposal"]:
		return -1
	var tk := _actor_id(ev)
	var v := _token_by_pid(str(ev.get("against_id", "")))
	if tk < 0 or v < 0 or v == tk or int(tokens[v]["side"]) == int(tokens[tk]["side"]):
		return -1
	# Only a man near enough to run him down tackles him: a free paid to a man 50 m off
	# (the log names whoever took the free) gave up the chase, tackled thin air and then
	# walked the 50 m with the ball dead on the grass for 6 s (seed 2027, picture truth).
	# (Where the man caught has it: the kick or handball's landing spot, else where he is.)
	var pk := _prev_real(k)
	var spot: Vector2 = tokens[v]["pos"]
	if pk >= 0 and str((events[pk] as Dictionary).get("kind", "")) in ["kick", "handball"]:
		spot = _loc(k)
	if (tokens[tk]["pos"] as Vector2).distance_to(spot) > TACKLE_FREE_REACH:
		return -1
	return v


## The free's taker goes to the ball and has it in his hands (nothing when he
## already has it, or the log names nobody).
func _take_free(who: int) -> Array:
	if who < 0:
		return []
	if str(ball["mode"]) == "held" and int(ball["holder"]) == who:
		return []
	# (A ball still loose comes his way off the men round it, as any loose
	# ball does: walking 30 m to a ball nobody touches is play waiting.)
	return [{"t": "collect", "who": who, "roll": true}, {"t": "possess", "who": who, "quiet": true}]


## A free's kick: he goes back this far behind the mark before he runs in, the five metres the
## after-the-siren shot gives him (BroadcastVignette.KICK_BEHIND), and kicks MARK_RUN_IN on
## from there, a couple of strides short of the man on the mark.
const MARK_BACK := 5.0
## Where the kick that opens possession k lands, kicked from src: its own spot, or for an entry
## the set shot's spot when the next act is a mark kicked for goal (the same rule as
## _inside50_phases, which flies it there). Seed 20: Weddle lined up on the entry's logged spot
## and the ball went 30 degrees off his line over the man on the mark, to the set shot's spot.
func _kick_to(k: int, src: Vector2) -> Vector2:
	var loc := _loc(k)
	if str((events[k] as Dictionary).get("kind", "")) != "inside50":
		return loc
	var nk := _next_real(k)
	if nk >= 0 and str(events[nk].get("kind", "")) == "mark" and (events[nk] as Dictionary).has("band"):
		var spot := _set_spot(int(events[nk].get("side", 0)), str(events[nk]["band"]), loc.y)
		if (spot.x - src.x) * _dir(int((events[k] as Dictionary).get("side", 0))) > -SET_SPOT_BACK:
			return spot
	return loc


## The taker's run-in to the ball from behind his mark (m), at most half his way back.
const MARK_RUN_IN := 2.0


## Who stands the mark a free is kicked over: the nearest man of the other side to it (-1 when
## there is none).
func _mark_man(kicker: int, mark: Vector2) -> int:
	var best := -1
	var near := INF
	for t in tokens:
		if int(t["side"]) == int(tokens[kicker]["side"]):
			continue
		var d := (t["pos"] as Vector2).distance_to(mark)
		if d < near:
			near = d
			best = int(t["id"])
	return best


## The most (m) a free's taker stands past the boundary line (see _behind_mark).
const MARK_PAST_LINE := 4.0
## Where kicker takes a free's kick at mark from, kicking toward aim: MARK_BACK behind the mark,
## on the line from where his kick is going through the mark (away from his goal when that is the
## mark itself). Over the boundary line when that is where it is, at most MARK_PAST_LINE past it;
## with less room he stops short on the same line (director 2026-12-02: never slid along the line,
## off his kick).
func _behind_mark(kicker: int, mark: Vector2, aim: Vector2) -> Vector2:
	var away := mark - aim
	if away.length() < MARK_BACK:
		away = mark - Vector2(MatchMotion.GOAL_X * _dir(int(tokens[kicker]["side"])), 0.0)
	var dir := away.normalized()
	var back := MARK_BACK
	while back > 0.0 and not MatchMotion.inside_oval(mark + dir * back, -MARK_PAST_LINE):
		back -= 0.1
	return mark + dir * maxf(back, 0.0)


## Who takes the free a possession beat restarts from: the man the free
## before it was paid to (-1 when there is none).
func _free_taker_of(k: int) -> int:
	var pk := _prev_real(k)
	if pk < 0 or not str((events[pk] as Dictionary).get("kind", "")) in ["free", "last_disposal", "out_on_full", "fifty"]:
		return -1
	return _actor_id(events[pk])


## Won back straight after a free kick: the free kick's set shot fell short
## and a back gathers it. The set shot is drawn from where the ball is to his
## logged spot; without it he took it where the free was given away (seed 42:
## 16 m off its spot).
func _rebound_phases(k: int) -> Array:
	var a := _actor_id(events[k])
	if _short_set_shot(k) and _locs.has(_prev_real(k)):
		# Set again here: a look-ahead may have cached the logged fp before the
		# mark was moved to its band's spot (seed 42 ev 947 flew 40 m back).
		_locs[k] = _short_spot(k)
	if _restart(k) == "free" or _short_set_shot(k):
		var loc := _loc(k)
		var d := (ball["pos"] as Vector2).distance_to(loc)
		if d > 1.0:
			var shape := _flight_shape("kick", d)
			return [{"t": "flight", "to": loc, "dur": shape.x, "apex": shape.y, "recv": a}] + _receive(k, a)
	return _receive(k, a)


## Where a set shot that falls short comes down: MatchSim logs the rebound where
## the mark was taken, but he kicked from the band's spot (T2.24), so it drops on
## the line from there to goal, 40-90% of the way, at the point nearest the
## defender who wins it (3/4 of the way left him 40 m off on seed 42 ev 1149).
func _short_spot(k: int) -> Vector2:
	var pk := _prev_real(k)
	var spot: Vector2 = _locs[pk]
	var goal := Vector2(MatchMotion.GOAL_X * _dir(int((events[pk] as Dictionary).get("side", 0))), 0.0)
	var t := 0.75
	var a := _actor_id(events[k])
	var line := goal - spot
	if a >= 0 and line.length_squared() > 1.0:
		t = clampf(((tokens[a]["pos"] as Vector2) - spot).dot(line) / line.length_squared(), 0.4, 0.9)
	return spot.lerp(goal, t)


## A rebound straight after a set-shot mark (one MatchSim tagged with its band):
## the shot did not score and the defence has it. True when event k is played short as such
## a rebound, or after a free's short set shot (from_free).
func _short_set_shot(k: int) -> bool:
	if str((events[k] as Dictionary).get("kind", "")) != "rebound":
		return false
	var pk := _prev_real(k)
	if pk < 0:
		return false
	var prev: Dictionary = events[pk]
	if str(prev.get("kind", "")) == "mark" and prev.has("band"):
		return true
	# A free's set shot that falls short (MatchSim tags it from_free and logs it
	# where the free was paid): the taker kicks it and it comes down short.
	# Drawn at the free's spot, the back took it out of the taker's hands with
	# no kick (seed 31 FRE v STK k149).
	return bool((events[k] as Dictionary).get("from_free", false)) \
			and str(prev.get("kind", "")) in ["free", "fifty", "last_disposal", "out_on_full"]


## The phases of a clanger, event k: the error staged by how play restarts.
func _clanger_phases(k: int) -> Array:
	var ev: Dictionary = events[k]
	var e := _actor_id(ev)
	var loc := _loc(k)
	var out := []
	var gk := _prev_real(k)
	if gk >= 0 and str((events[gk] as Dictionary).get("kind", "")) == "goal":
		# The scoring chain's own error, logged after its goal: the centre bounce is the
		# next possession's (_prev_play).
		return [{"t": "emit", "log": true}]
	match _restart(k):
		"centre":
			out = _centre_phases(k, e, loc)
		"kickin":
			# An error logged before the kick-in: shown at the goal square.
			return _kickin_phases(k, -1, loc) + [{"t": "emit", "log": true}]
	var nk := _next_real(k)
	if out.is_empty() and nk >= 0 and str(ball["mode"]) == "held" \
			and bool((events[nk] as Dictionary).get("rushed", false)) \
			and _taker_id(events[nk]) == int(ball["holder"]):
		# The error that lost the ball is only logged when the man who won it is about to rush
		# it: he keeps it in his hands. Seed 25 ev 41: Worrell ran 5.7 m in to take the ball out
		# of Banfield's hands and fumble it, Banfield chased it past and turned back, 1.2 s, and
		# the rush was called on the line.
		return [{"t": "emit", "log": true}]
	var d := (ball["pos"] as Vector2).distance_to(loc)
	if out.is_empty() and str(ball["mode"]) in ["dead", "loose"] and e >= 0 and not _on_feet(e):
		# He is the man tackled, still on the deck: his clanger is the ball coming free of that
		# tackle, toward whoever plays it next, who runs onto it. He does not lie there while the
		# match waits for him to get up and fumble a ball he has already lost (seed 42: 3.1 s
		# with seven men running past it).
		return [{"t": "emit", "log": true}, {"t": "fumble", "dur": 0.4}]
	if out.is_empty() and d > 1.0 and str(ball["mode"]) in ["dead", "loose"] and e >= 0:
		# Nobody has it: nobody kicks it either. He runs onto it where it lies
		# (3d view 2, 2026-11-15: the ball flew 9 m up off a falling pair with
		# no kicker). He fumbles it once he is on it, not from 3 m away: he
		# runs at it at pace ("pace": aimed through the ball, no easing to a
		# stop), goes down for it on the run ("scoop") and knocks it on as his
		# hands reach it ("along"; director 2026-11-16: the standing stoop read
		# as "his hands are covered in butter"), to where MatchSim says it
		# comes to rest.
		return [{"t": "collect", "who": e, "pace": true},
				{"t": "wait", "dur": SCOOP_S, "scoop": e},
				{"t": "emit", "log": true}, {"t": "fumble", "dur": 0.35, "along": e}]
	if out.is_empty() and d > 1.0:
		var pk := _prev_real(k)
		var hb := _by_hand(pk)
		var shape := _flight_shape("handball" if hb and d < 18.0 else "kick", d)
		out.append({"t": "flight", "to": loc, "dur": shape.x, "apex": shape.y, "recv": e})
	out += [{"t": "collect", "who": e, "max": 0.3}, {"t": "emit", "log": true},
			{"t": "fumble", "dur": 0.35}]
	return out


## Flight time and apex for a disposal over `d` metres: a kick as low and fast as a measured boot sends it that far
## through the air (BallPath.low_secs; director 2026-12-04, "Real gravity, game speed", then "Measured boot speed"), a
## handball at the pace ruled for its length ("Harder the further", 13 Dec 2026). A kick that goes higher is made so
## as it leaves the boot (_kick_goes).
func _flight_shape(kind: String, d: float) -> Vector2:
	var dur := BallPath.hand_secs(d) if kind == "handball" else BallPath.low_secs(d)
	return Vector2(dur, _gravity_apex(dur))


## The rise above the straight line from boot to catch of a ball that is `dur` director seconds in
## the air under real gravity (the ball's height is that line plus 4 x apex x u(1 - u), so its fall
## is 8 x apex / dur^2 metres a second each second). Director seconds are real-life seconds: the
## picture plays them TEMPO times faster, gravity and all ("Real gravity, game speed").
## Seconds from the umpire's hand to the ruckmen's at a throw-up (2026 Grand Final, 04:11 and 17:51:
## about 1.4 s; director 2026-12-04 "Match the 1.4 s").
const THROWUP_HANG := 1.4

static func _gravity_apex(dur: float) -> float:
	return GRAVITY * dur * dur / 8.0


## How long a ball whose arc rises `apex` above its straight line stays up under gravity.
static func _gravity_dur(apex: float) -> float:
	return sqrt(8.0 * apex / GRAVITY)


# ---------------------------------------------------------------------------
# Where the ball goes (presentation only: x is always the logged fp)
# ---------------------------------------------------------------------------
## The event whose loose ball event k is played from: MatchSim writes where a ball knocked
## loose comes to rest on the event that knocked it loose ("loose_to", up the ground;
## "loose_across", metres across), and the next play starts there. -1 when k does not.
func _loose_src(k: int) -> int:
	var x := float((events[k] as Dictionary).get("fp", 0.0))
	var j := k
	for i in 3:
		j = _prev_real(j)
		if j < 0:
			return -1
		var ev: Dictionary = events[j]
		if ev.has("loose_to"):
			return j if absf(float(ev["loose_to"]) - x) < 0.011 else -1
		if absf(float(ev.get("fp", 0.0)) - x) < 0.011:
			return -1   # an earlier event is already at the spot: the ball is played from there
	return -1


## Where the ball knocked loose at event j comes to rest: MatchSim's spot up the ground, and
## its metres across from where it was knocked loose (director, 2026-11-17: "the visual sim
## needs to marry up to the match sim").
func _rest_spot(j: int) -> Vector2:
	if _rests.has(j):
		return _rests[j]
	var ev: Dictionary = events[j]
	var at := _loc(j)
	var x := MatchMotion.gx(clampf(float(ev["loose_to"]), -MatchMotion.STD_GOAL_X, MatchMotion.STD_GOAL_X)) \
			if ev.has("loose_to") else clampf(at.x, -MatchMotion.GOAL_X, MatchMotion.GOAL_X)
	var r := Vector2(x, MatchMotion.clamp_across(x, at.y + float(ev.get("loose_across", 0.0)), 4.0, 1.0))
	_rests[j] = r
	return r


## The ball came loose across the ground from where the log's spot planned it
## (the kick went to where its receiver had run, along the fence): MatchSim's
## roll across is from where it really came loose, never a 30 m slide back to the
## planned line in a third of a second (picture truth, 2026-11-21: 32 m in a tick).
const REST_ACROSS_SLACK := 8.0
## Re-plans event k's resting spot from where the ball is now, as the lines above REST_ACROSS_SLACK
## say, and works out the later planned spots again.
func _rest_from_ball(j: int) -> void:
	var r := _rest_spot(j)
	var b: Vector2 = ball["pos"]
	var at := _loc(j)
	if absf(b.y - at.y) <= REST_ACROSS_SLACK:
		return
	_rests[j] = Vector2(r.x, MatchMotion.clamp_across(r.x, b.y + float((events[j] as Dictionary).get("loose_across", 0.0)), 4.0, 1.0))
	# Every later spot already worked out from the old rest spot (the ball-up or gather it waits
	# on, and the handball out of that ball-up) is worked out again from the new one, or the ball
	# rolls to one spot and the play goes on at the other (suite match: a ball-up 2.5 m from where
	# the smothered ball stopped; picture truth: the handball out of it 35 m away in a tick).
	# They are worked out again now, in order, each from the one before it: left to be worked out
	# when next asked, a spot took the ball's position at that moment, and the 3D view (which
	# looks ahead for its camera) played a different match from the flat one.
	var last := -1
	for k in _locs.keys():
		if int(k) > j:
			last = maxi(last, int(k))
			_locs.erase(k)
	for k in range(j + 1, last + 1):
		if not META.has(str((events[k] as Dictionary).get("kind", ""))):
			_loc(k)


## Where event `ev` is up this ground: MatchSim's field position (metres from the middle, on
## its standard oval) put on the ground the match is at (MatchMotion.gx).
static func _fp_x(ev: Dictionary) -> float:
	return MatchMotion.gx(clampf(float(ev.get("fp", 0.0)), -MatchMotion.STD_GOAL_X, MatchMotion.STD_GOAL_X))


## Where a run-down's tackle lands (_loc): "run_down" metres across the ground from where the carrier
## got it (src), away from the tackler, kept a few metres inside the boundary.
func _run_spot(ev: Dictionary, x: float, src: Vector2) -> Vector2:
	var run := float(ev.get("run_down", 0.0))
	var a := _actor_id(ev)
	var sgn := -signf(src.y) if src.y != 0.0 else 1.0
	if a >= 0:
		var dy: float = src.y - (tokens[a]["pos"] as Vector2).y
		if absf(dy) > 0.5:
			sgn = signf(dy)
	for s in [sgn, -sgn]:
		var q := Vector2(x, src.y + s * run)
		if MatchMotion.inside_oval(q, 4.0):
			return q
	return Vector2(x, src.y)


## Event k's ball spot, planned once and kept in _locs.
func _loc(k: int) -> Vector2:
	if _locs.has(k):
		return _locs[k]
	var src_j := _loose_src(k)
	if src_j >= 0:
		_locs[k] = _rest_spot(src_j)
		return _locs[k]
	if _short_set_shot(k) and _locs.has(_prev_real(k)):
		_locs[k] = _short_spot(k)
		return _locs[k]
	var ev: Dictionary = events[k]
	var kind := str(ev.get("kind", ""))
	var x := _fp_x(ev)
	var pk := _prev_real(k)
	var src: Vector2 = _locs[pk] if pk >= 0 and _locs.has(pk) else (ball["pos"] as Vector2)
	var a := _actor_id(ev)
	if kind in ["inside50", "clanger"]:
		# Where the ball lands, not where the kicker stands: lean it toward
		# whoever the log says wins it next, so he is not left running 30 m
		# to a ball his team-mates are standing over.
		var nk := _next_real(k)
		if nk >= 0 and _taker_id(events[nk]) >= 0:
			a = _taker_id(events[nk])
	var ry: float = (tokens[a]["pos"] as Vector2).y if a >= 0 else src.y
	var p: Vector2
	if kind in ["throwin", "last_disposal", "out_on_full"]:
		p = _boundary_point(x, src.y)
	elif kind == "tackle" and float(ev.get("run_down", 0.0)) > 0.0:
		p = _run_spot(ev, x, src)
	elif kind in ["goal", "behind", "rebound", "tackle", "pressure", "free", "fifty", "ballup"]:
		p = Vector2(x, src.y)
	elif _possession(kind) and _restart(k) == "centre":
		p = Vector2(0.0, signf(ry if ry != 0.0 else 1.0) * 3.5)
	elif _possession(kind) and _restart(k) == "kickin":
		p = Vector2(x, 0.0)   # the goal square: MatchSim logs the kick-in there
	elif _possession(kind) and _restart(k) == "throwin":
		# A boundary throw-in lands well inside the line, at the same
		# longitudinal field position as the crossing.
		p = Vector2(x, src.y * 0.78)
	elif kind == "clanger" and pk >= 0 and str((events[pk] as Dictionary).get("kind", "")) in ["tackle", "pressure"]:
		# Knocked loose out of the tackle: it comes free at the tackle, and rolls from there to
		# where MatchSim says it comes to rest (_rest_spot). Leaned as a kick is, 34 of 74
		# spills on five seeds came free 10-82 m from their tackle, with nobody's hands to carry
		# it there (seed 31: 82 m, its man 67 m off).
		p = Vector2(x, _loc(pk).y)
	elif _possession(kind) and _restart(k) in ["ballup", "free", "loose"]:
		# (A pinned ball-up carries its shift on to the ball's next spot.)
		var px := x + (_ballup_pin[pk] as Vector2).x if pk >= 0 and _ballup_pin.has(pk) else x
		p = Vector2(px, src.y + _rng.randf_range(-6.0, 6.0))
	else:
		var hb := _by_hand(pk)
		var dy_raw := ry - src.y
		var dy: float
		if hb:
			dy = clampf(dy_raw * 0.6, -9.0, 9.0) + _rng.randf_range(-2.0, 2.0)
		else:
			dy = clampf(dy_raw * 0.7, -32.0, 32.0) + _rng.randf_range(-5.0, 5.0)
			if absf(x - src.x) < 12.0 and absf(dy) < 10.0:
				dy = (signf(dy_raw) if dy_raw != 0.0 else 1.0) * _rng.randf_range(10.0, 18.0)
			# (The roll is made as before whatever the plan, so the stream is unchanged.)
			# Controlled tempo and Slow it down go wide and switch it more often
			# (rule 2.45; row 201 gap 8). The roll is the same one either way.
			var ks := int(ev.get("side", 0))
			var switch_p := 0.25 if _plan_of(ks) == "controlled" or _burst_on(ks, "hold") else 0.1
			if absf(src.y) > 22.0 and _rng.randf() < switch_p and _plan_of(ks) != "attacking":
				dy = -src.y * 1.3 + _rng.randf_range(-5.0, 5.0)   # a switch of play (never down the corridor)
		var y := src.y + dy
		var side := int(ev.get("side", 0))
		if _plan_of(side) == "attacking" and a >= 0 and int(tokens[a]["side"]) == side and _lane.has(a):
			# Attack Corridor: the ball goes to the receiver's lane. He leads
			# from his slot, up his lane, never across to the ball, so the
			# receivers never converge on one column.
			y = float(_lane[a]) + _rng.randf_range(-1.0, 1.0)
			# ... and it never switches (rule 2.45): from a flank, it goes no
			# further than the corridor on the far side.
			if absf(src.y) >= 10.0 and signf(y) != signf(src.y):
				y = signf(y) * minf(absf(y), maxf(0.0, 24.0 - absf(src.y)))
		elif x * _dir(side) < MatchMotion.gx(-45.0):
			y *= 1.15   # clearing from defence: toward the boundary, away from the corridor
		p = Vector2(x, y)
		if hb and p.distance_to(src) < 3.0:
			p.y += 4.0 * (1.0 if _rng.randf() < 0.5 else -1.0)
	if kind in ["throwin", "last_disposal", "out_on_full"]:
		_locs[k] = p
		return p
	if absf(p.x) > MatchMotion.gx(62.0):
		p.y = clampf(p.y, -26.0, 26.0)
	p.y = MatchMotion.clamp_across(p.x, p.y, 4.0, 1.0)
	_locs[k] = p
	return p


## Where a set shot from `band` is marked, on the oval: the band's metres from
## the middle of `side`'s attacking goal line, its angle off the line through
## the goals on the `lean` side (the ball's side of the ground).
func _set_spot(side: int, band: String, lean: float) -> Vector2:
	var metres := 35.0
	for b in MatchSim.SET_BANDS_ON:
		if str(b["key"]) == band:
			metres = float(b["metres"])
	var ang := deg_to_rad(float(DecisionVignette.SET_SPOTS.get(band, 0.0)))
	var across := (1.0 if lean >= 0.0 else -1.0) * sin(ang) * metres
	return Vector2(_dir(side) * (MatchMotion.GOAL_X - cos(ang) * metres), across)


## Win Contest: the ball-up is where the ball is when the umpire calls it (motion
## critic, 2026-10-18: the ring came in on the logged spot 15 m off and the ball
## then flew to it with nobody kicking it). Under that call the ball-up event `k`
## is pinned to the ball (where its flight lands, if it is in the air), so the
## ring, the pack and the ball agree from the call, and the ball's next spot keeps
## the same shift. Once per ball-up; other calls keep the logged spot. Draws
## nothing from the random stream.
func _pin_ballup(k: int) -> void:
	if _ballup_pin.has(k) or not (_plan_of(0) == "contest" or _plan_of(1) == "contest"):
		return
	var old := _peek_loc(k)
	var at: Vector2 = ball["to"] if str(ball["mode"]) == "flight" else ball["pos"]
	_locs[k] = at
	var shift := at - old
	_ballup_pin[k] = shift
	var nk := _next_real(k)
	if nk >= 0 and _locs.has(nk) and _restart(nk) == "ballup":
		var q := (_locs[nk] as Vector2) + shift
		q.x = clampf(q.x, -MatchMotion.GOAL_X, MatchMotion.GOAL_X)
		q.y = MatchMotion.clamp_across(q.x, q.y, 4.0, 1.0)
		_locs[nk] = q


## The umpire's call: the ball dead in a tackle or a pack with a ball-up next.
## Under Win Contest the ball-up is pinned to the ball there and then.
func _pin_called_ballup() -> void:
	if mode != "stoppage" or _beat.is_empty() or not str(ball["mode"]) in ["dead", "loose"] or _ball_going():
		return
	var kind := str(_beat.get("kind", ""))
	if kind == "ballup" or kind == "throwin":
		return
	var nk := _next_real(int(_beat["k"]))
	if nk >= 0 and str((events[nk] as Dictionary).get("kind", "")) == "ballup":
		_pin_ballup(nk)


# ---------------------------------------------------------------------------
# Anticipation: players read the events coming up
# ---------------------------------------------------------------------------
## Sets the men moving ahead of the play: the next tackler closes, the contests inside 50 form,
## then the rusher is pressed and the receivers lead.
func _anticipate(k: int) -> void:
	var ev: Dictionary = events[k]
	var cur := _actor_id(ev)
	var j := _next_real(k)
	if j >= 0:
		var nev: Dictionary = events[j]
		var kind := str(nev.get("kind", ""))
		var a := _actor_id(nev)
		if a >= 0 and not _busy.has(a):
			if (kind == "tackle" or kind == "pressure") and cur >= 0:
				# The tackler is already closing from behind as the ball arrives.
				var at := _loc(k) if DISPOSALS.has(str(ev.get("kind", ""))) else (tokens[cur]["pos"] as Vector2)
				var from: Vector2 = tokens[a]["pos"]
				MatchMotion.set_goal(tokens[a], at + (from - at).limit_length(2.5), 1.0)
				_busy[a] = true
			elif kind == "inside50":
				var nk := _next_real(j)
				if nk >= 0:
					_contest(_loc(j), _taker_id(events[nk]), 0.95)
	if str(ev.get("kind", "")) == "inside50":
		var nk2 := _next_real(k)
		if nk2 >= 0:
			_contest(_loc(k), _taker_id(events[nk2]), 1.0)
	_press_rusher(k)
	_lead_receivers(k, cur)


## How many real events ahead the man who closes a rusher down sets off, and how far off the
## rusher's spot on the goal line he aims (on his own side of it: at the rusher's back as he
## gathers it there).
const RUSH_PRESS_AHEAD := 5
## How far off the rusher's spot on the goal line his chaser aims (m).
const RUSH_PRESS_BACK := 3.5


## A rushed behind coming up (P2-1): the man MatchSim says closed the defender down (its
## presser_id) runs from as far back as the build-up for the spot on the goal line where the
## rusher will gather it, so he is at his back as he does (director 2026-11-27: "players only
## revert to rushing the behind if they have no other choice"). Seed 20 HAW v FRE: left to the
## structure he stood 34 m off as Day rushed it; aimed at Day himself each beat, he trailed him
## by 7 m. Not across a quarter's end, and not while he has the ball himself on the way.
func _press_rusher(k: int) -> void:
	var j := k
	for _i in range(RUSH_PRESS_AHEAD):
		j = _next_real(j)
		if j < 0:
			return
		var nev: Dictionary = events[j]
		if not bool(nev.get("rushed", false)):
			continue
		var p := _token_by_pid(str(nev.get("presser_id", "")))
		var r := _token_by_pid(str(nev.get("rusher_id", "")))
		if p < 0 or r < 0 or p == r or _busy.has(p):
			return
		for i in range(k, j):
			if str((events[i] as Dictionary).get("kind", "")) == "quarter" or _actor_id(events[i]) == p:
				return
		var posts := 9.6 - RUSH_POSTS_IN
		var line := Vector2(MatchMotion.GOAL_X * _dir(int(nev.get("side", 0))),
				clampf((tokens[r]["pos"] as Vector2).y, -posts, posts))
		var from: Vector2 = tokens[p]["pos"]
		var spot := line + (from - line).limit_length(RUSH_PRESS_BACK)
		# Paced to get there as the rusher does: at full tilt from five out he stood 4 s in the
		# goal square before Day came (seed 20). Each beat re-reads both distances.
		var his := from.distance_to(spot) / float(tokens[p]["top"])
		var theirs := (tokens[r]["pos"] as Vector2).distance_to(line) / float(tokens[r]["top"])
		var share := clampf(his / maxf(theirs, 0.01), MatchMotion.JOG_SHARE, 1.0)
		MatchMotion.set_goal(tokens[p], spot, (share - MatchMotion.JOG_SHARE) / (1.0 - MatchMotion.JOG_SHARE))
		_busy[p] = true
		return


## A loose ball goes where MatchSim says it comes to rest (its loose_to) and nowhere else: the
## replay knocks it on no further (director, 2026-11-17: "the visual sim needs to marry up to
## the match sim"). The ball never moves without a man's hands on it (director 2026-11-16: a
## ball that "squirts away" on its own). The men nearest it (at most SCRAP_MEN, within
## SCRAP_REACH metres) go at it flat out, whether or not it is theirs to go down for (director
## 2026-11-16: nobody stands waiting beside it; "thats a predetermined clip").
const SCRAP_MEN := 3
## Only men within this of a loose ball go at it (m).
const SCRAP_REACH := 15.0
## The two men of a tackle are drawn in its take (Oval3DAnim: down, then back up) until they
## are up: 1.5 s after the arms meet, on this clock (director, 2026-11-17: "he got tackled, not
## shot, he needs to get up faster", then, having seen 1 s, "1.5 would probably be the sweet
## spot"; Oval3DAnim plays the take's get-up to fit, UP_IN). The take then lets him go as soon as he moves. Until then neither joins the scrap for a loose
## ball (the take would not show him going down for it: Oval3DAnim plays a ground_ball touch
## only out of a take). Held to the clip's end (3.74 s), a man the play wanted next left the
## ball lying for 4 s and more (8 collects on the suite match, 16 over seeds 42 and 1-3).
const TAKE_UP := 1.5 * TEMPO
## How far off the man paid a holding-the-ball free can be and still run the man caught
## down and tackle him; further off, the umpire pays it and he comes to the ball.
const TACKLE_FREE_REACH := 15.0


## Whether he is back on his feet from his last tackle (either man of it).
func _on_feet(id: int) -> bool:
	return up_left(id) <= 0.0 and not hurt.has(id)


## Director seconds until he is up from his last tackle: TAKE_UP after it, or as long as its take has him (lead_run_down).
func up_left(id: int) -> float:
	var t: Dictionary = tokens[id]
	return float(t["tackle_t"]) + float(t.get("tackle_up", TAKE_UP)) - time if t.has("tackle_t") else 0.0



## While the winner goes down for a loose ball, the men nearest it (as in a scrap) keep coming
## at it flat out: nobody pulls up to watch him take it (director 2026-11-16). Each comes on his
## own line beside it and on past it (_pass_line). who -1: nobody has it won yet (a fumble), so
## every man near it goes, none held back.
func _scrap_in(p: Dictionary, who: int, brake := false) -> void:
	var rest := _ball_rest()
	var lines: Dictionary = p.get("_in", {})
	var near := []
	for t in tokens:
		var id := int(t["id"])
		if id != who and float(t.get("down", 0.0)) <= 0.0 and _on_feet(id):
			near.append([(t["pos"] as Vector2).distance_to(rest), id])
	near.sort()
	for i in range(mini(SCRAP_MEN, near.size())):
		if float(near[i][0]) > SCRAP_REACH:
			break
		if not lines.has(int(near[i][1])):
			lines[int(near[i][1])] = []
	p["_in"] = lines
	var wd := (tokens[who]["pos"] as Vector2).distance_to(rest) if who >= 0 else INF
	for id in lines.keys():
		_busy[id] = true
		var t: Dictionary = tokens[id]
		var r := (t["pos"] as Vector2).distance_to(rest)
		var go := brake and r < wd
		if go:
			# Spilling out of the tackle it is anybody's: a man there before the winner comes at it
			# flat out but brakes to the scoop's pace at it (as in the scrap), so he can go down
			# for it once it is loose, rather than running straight past it at full tilt.
			t["cap"] = sqrt(SCOOP_SPEED * SCOOP_SPEED + 2.0 * MatchMotion.BRAKE * 0.55 * maxf(r - SCOOP_LEAD, 0.0))
		else:
			t.erase("cap")
		MatchMotion.set_goal(t, _pass_line(lines, id, rest, go, who), 1.0, true)


## Metres beside a loose ball's spot that a man coming through it runs (see _pass_line).
const PASS_SIDE := 1.2


## The spot man id runs to through a loose ball at rest. A man in on a loose ball that is not
## his to go down for comes through flat out on his own line, PASS_SIDE metres beside where it
## lies and RUN_THROUGH on past it: never across it upright, never slowing beside it (seed 31:
## three men ran straight over it at 8-10 m/s, one while another was down for it). through: a
## man who may go down for it comes straight at it. The line holds until he reaches its end or
## the ball is knocked off that spot (re-aimed at it every frame, a man who reached it ran
## circles round it); then he turns and comes again.
func _pass_line(lines: Dictionary, id: int, rest: Vector2, through := false, down := -1) -> Vector2:
	var t: Dictionary = tokens[id]
	var pos: Vector2 = t["pos"]
	var l: Array = lines.get(id, [])
	if l.size() == 4 and bool(l[2]) == through and (l[1] as Vector2).distance_to(rest) <= 1.5 \
			and pos.distance_to(l[0]) > 1.0 and int(l[3]) == down:
		return l[0]
	var run := rest - pos
	var dir := run.normalized() if run.length() > 0.01 else _line(t)
	var aim := rest
	if not through:
		# Beside it, on the side he is already heading for.
		var side := dir.orthogonal()
		var v: Vector2 = t["vel"]
		if (v.length() > 0.5 and v.dot(side) < 0.0) or (v.length() <= 0.5 and id % 2 == 1):
			side = -side
		# Never on the side the man going down for it comes in from: a line across his run met
		# him head on a metre short of it, and he went down for it from a dead stop (suite match:
		# 7.7 m/s to 1.2 in a step).
		if down >= 0 and down != id and side.dot((tokens[down]["pos"] as Vector2) - rest) > 0.0:
			side = -side
		aim = rest + side * PASS_SIDE
		if pos.distance_to(aim) > 0.01:
			dir = (aim - pos).normalized()
	var goal := aim + dir * RUN_THROUGH
	# Run-through past a ball near the fence ends inside it: a line out past the fence pinned
	# him against it, standing still beside the ball (suite match at the MCG's own size).
	goal = MatchMotion.clamp_to_oval(goal, 2.0)
	lines[id] = [goal, rest, through, down]
	return goal


## In a scrap nobody's own run carries him across the loose ball upright (director 2026-11-16):
## a man on his feet who is not going down for it, heading onto it, steps round it KEEP_OFF
## from it, keeping the part of his run that goes past it. A pass line aims beside where it
## stops, but a fumble is still rolling and a man at 10 m/s curves to his line (suite match:
## 58 crossings, most in a fumble). A ball rolling past a man's boots is not him crossing it.
const KEEP_OFF := 0.8


## Keeps a man who is not in the play off the ball's line, as the lines above KEEP_OFF say: from is
## where the ball is coming from and h the step's length.
func _keep_off_ball(from: Array = [], h := 0.0) -> void:
	if int(ball.get("holder", -1)) >= 0 or not str(ball["mode"]) in ["loose", "dead"] or _pi >= _phases.size():
		return
	var p: Dictionary = _phases[_pi]
	var st := str(p.get("t", ""))
	if not (st == "fumble" or (st == "collect" and p.get("pace", false)) or (st == "wait" and p.has("scoop"))):
		return
	var bp: Vector2 = ball["pos"]
	# The gatherer and the man down for it are on it by right. A fumble's own man (the one it
	# came off) is in the scrap like the rest once it is loose: he is not let run over it
	# (suite match, 408 s: a spoiler crossed it at 2.9 m/s).
	var his := [int(p.get("who", -1)) if st != "fumble" else -1, int(p.get("scoop", -1))]
	for i in range(tokens.size()):
		var t: Dictionary = tokens[i]
		var id := int(t["id"])
		if id in his or not _on_feet(id) or time - float(t.get("scoop_at", -99.0)) < 1.5 * TEMPO:
			continue
		var w: Vector2 = (t["pos"] as Vector2) - bp
		var r := w.length()
		var v: Vector2 = t["vel"]
		if r >= KEEP_OFF or r < 0.001 or v.dot(w) >= 0.0:
			continue
		# Round it at his own pace (dropping only the part of his run into it stopped a man
		# at 5 m/s nearly dead beside it, and then he went down for it from a stand).
		var out := w / r
		var side := out.orthogonal()
		if v.dot(side) < 0.0:
			side = -side
		var to := bp + out * KEEP_OFF
		if not from.is_empty():
			# Still a step: no faster than a sprint from where he began it (a jump out to
			# KEEP_OFF was 0.5 m in a 0.01 s step, 17 m/s in match_motion). What is left he steps
			# out over the next steps, his run turned round it and a touch away from it.
			var f: Vector2 = from[i]
			to = f + (to - f).limit_length(MatchMotion.SPRINT * h)
			var w2: Vector2 = to - bp
			if w2.length() > 0.001:
				out = w2.normalized()
				side = out.orthogonal() if out.orthogonal().dot(side) >= 0.0 else -out.orthogonal()
		# He builds pace round it as his own run would (MatchMotion.ACCEL, up to his top): held
		# at the pace he came in with, a man whose line ran straight through the ball, his back
		# to the fence, edged round it at 0.4 m/s for over a second, stood beside it (seed 42,
		# 1498 s).
		var pace := minf(v.length() + MatchMotion.ACCEL * h, maxf(v.length(), float(t["top"])))
		t["vel"] = (side + out * 0.1).normalized() * pace
		t["pos"] = to


## He goes down for the loose ball on the run (Oval3DAnim plays SCOOP_CLIP on his
## ground_ball touch, at _ball_rest): he runs on through where it stops at the scoop's own
## pace (held there until the beat ends, so his hips never fall behind him), and it rolls the
## last of the way into his hands. Nearer than a whole scoop, he runs only what is left to
## the touch. Returns the time to the touch on this clock.
func _scoop_start(who: int) -> float:
	var st: Dictionary = tokens[who]
	var to: Vector2 = _scoop_aim(who) - (st["pos"] as Vector2)
	var kind := _sk(who)
	var sc: Dictionary = SCOOPS[kind]
	var yaw := scoop_yaw(to, kind) if to.length() > 0.05 else _line(st).angle()
	var line := Vector2(sin(yaw), cos(yaw)) if to.length() > 0.05 else _line(st)
	var pace := scoop_pace(to.length(), kind)
	var t0 := scoop_from(to.length(), kind)
	st["vel"] = line * pace
	st["cap"] = pace
	st["line"] = line
	MatchMotion.set_goal(st, (st["pos"] as Vector2) + line * RUN_THROUGH, 0.0, true)
	_busy[who] = true
	return (float(sc["touch"]) - t0) * TEMPO


## Which scoop he goes down for a loose ball with now, or -1 if neither yet: on the run at the
## scoop's pace within its length (SCOOP_AT_PACE), or nearer and slower, gathered from a stand
## (SCOOP_NEAR; director 2026-11-16: "retarget the grimes one", "we can use both"). Either way
## it rolls no faster than SCOOP_ROLL into his hands.
func _scoop_pick(who: int) -> int:
	var t: Dictionary = tokens[who]
	for kind in [SCOOP_AT_PACE, SCOOP_NEAR]:
		var run: Vector2 = _scoop_aim(who, kind) - (t["pos"] as Vector2)
		if run.length() > scoop_lead(kind) or _scoop_roll(who, kind) > SCOOP_ROLL:
			continue
		var sc: Dictionary = SCOOPS[kind]
		if kind == SCOOP_AT_PACE and scoop_run(run.length(), kind) \
				< 0.85 * float(sc["run"]) * (float(sc["touch"]) - scoop_from(run.length(), kind)):
			continue
		var dir := run.normalized() if run.length() > 0.01 else _line(t)
		# Only a man already near the pace this scoop starts at goes down for it (_scoop_start
		# sets his pace there: one sprinting past it stopped dead in a frame; one at 3.6 m/s a
		# metre off took the near gather at the 0.6 m/s so short a run starts it at).
		if (t["vel"] as Vector2).length() > minf(scoop_speed(kind), scoop_pace(run.length(), kind)) + SCOOP_EASE:
			continue
		if kind == SCOOP_NEAR or (t["vel"] as Vector2).dot(dir) >= SCOOP_SPEED * 0.85:
			return kind
	return -1


## The scoop he last went down with (SCOOPS).
func _sk(who: int) -> int:
	return int(tokens[who].get("scoop_k", SCOOP_AT_PACE))


## He runs at where his hands will meet the loose ball, flat out, aimed through it, braking (as
## MatchMotion's arrive does) only to reach it at the scoop's own pace, never below. Returns how
## far that spot is.
func _pace_in(who: int) -> float:
	var t: Dictionary = tokens[who]
	var aim := _scoop_aim(who, SCOOP_AT_PACE)
	var dr := (t["pos"] as Vector2).distance_to(aim)
	var to := aim - (t["pos"] as Vector2)
	MatchMotion.set_goal(t, aim + to.normalized() * RUN_THROUGH if dr > 0.01 else aim, 1.0, true)
	t["cap"] = sqrt(SCOOP_SPEED * SCOOP_SPEED + 2.0 * MatchMotion.BRAKE * 0.55 * maxf(dr - SCOOP_LEAD, 0.0))
	return dr


## Too near now to take it on the run (a close knock lands it a near gather's length ahead): he
## brakes the last of the way to the near gather's pace, in a stride, and takes it from there,
## rather than walking straight over it (suite match: the winner crossed it at 2.9 m/s, 7 times)
## or stopping dead from a run when the near gather starts (a man chasing a spilled ball at his
## heels, 3 times).
func _ease_near(who: int, dr: float) -> void:
	if dr <= scoop_lead(SCOOP_AT_PACE):
		# To the pace the near gather starts at from where he is now (a short run starts it slow:
		# eased only to its full pace, a man a metre off at 3.6 m/s dropped to 0.6 as it began).
		var run := (_scoop_aim(who, SCOOP_NEAR) - (tokens[who]["pos"] as Vector2)).length()
		var pace := minf(scoop_speed(SCOOP_NEAR), scoop_pace(run, SCOOP_NEAR))
		tokens[who]["cap"] = minf(float(tokens[who]["cap"]), pace + SCOOP_EASE - 0.05)


## The seconds the ball knocked loose at event j is loose before it is picked up, as real footage shows (MatchSim's
## `loose_s`), on this clock (TEMPO director seconds to the real second); 0 where the match does not say.
func _loose_secs(j: int) -> float:
	return float((events[j] as Dictionary).get("loose_s", 0.0)) * TEMPO


## The ball comes loose and goes `path`'s way: it falls, bounces and rolls until it stops.
func _ball_loose(path: BallPath) -> void:
	ball["mode"] = "loose"
	ball["holder"] = -1
	ball["path"] = path
	ball["t"] = 0.0
	ball["vel"] = path.pace(0.0)


## How the ball lies as it is knocked loose at event k's `n`th touch: some way up on its point, some way across, never
## the same twice running and always the same for the same touch (no dice: how it lies is how it bounces).
static func _knock_axis(k: int, n := 0) -> Vector3:
	var at := absi(hash(Vector2i(k, n)))
	return Vector3(1.0, 0.0, 0.0).rotated(Vector3(0.0, 1.0, 0.0), -deg_to_rad(float(at % 60) + 10.0)) \
			.rotated(Vector3(0.0, 0.0, 1.0), deg_to_rad(float((at / 60) % 360)))


## True while a loose ball is still on the move.
func _ball_going() -> bool:
	return str(ball["mode"]) == "loose" and float(ball["t"]) < (ball["path"] as BallPath).stops()


## True while a loose ball has not come down yet.
func coming_down() -> bool:
	return str(ball["mode"]) == "loose" and float(ball["t"]) < (ball["path"] as BallPath).lands()


## Where a loose ball is `s` seconds from now; a ball not loose, where it is.
func _ball_at(s: float) -> Vector2:
	if str(ball["mode"]) != "loose":
		return ball["pos"]
	return (ball["path"] as BallPath).spot(float(ball["t"]) + s)


## Where he can first be with a loose ball, running at it now: a ball still going is run onto ahead of where it is.
func _meet(who: int) -> Vector2:
	if not _ball_going():
		return ball["pos"]
	var left := (ball["path"] as BallPath).stops() - float(ball["t"])
	var s := 0.0
	while s < left:
		if MatchMotion.eta(tokens[who], _ball_at(s)) <= s:
			break
		s += 0.1
	return _ball_at(s)


## Where his hands meet a loose ball if he goes down for it now: where it will have rolled to
## by the touch (a ball rolling at him meets him sooner, one rolling away later).
func _scoop_aim(who: int, kind := -1) -> Vector2:
	if kind < 0:
		kind = _sk(who)
	var at: Vector2 = tokens[who]["pos"]
	var sc: Dictionary = SCOOPS[kind]
	var touch := float(sc["touch"])
	if str(ball["mode"]) != "loose":
		return _ball_rest()
	# The first moment his hand and the ball are at the same spot: the time left to the touch
	# (from where the clip starts for that spot) equals the time the ball takes to roll there.
	# Three guesses at it never settled for a ball rolling at him (seed 42, 819 s: his hands
	# aimed where it was 0.24 s on and the touch came 0.75 s on, after it had rolled past).
	var lo := float(sc["min"]) * TEMPO
	var hi := (touch - float(sc["from"])) * TEMPO
	var gap := func(s: float) -> float:
		return (touch - scoop_from(at.distance_to(_ball_at(s)), kind)) * TEMPO - s
	if gap.call(lo) <= 0.0:
		return _ball_at(lo)
	var a := lo
	var b := hi
	var n := 24
	for i in n:
		var s := lo + (hi - lo) * float(i + 1) / float(n)
		if gap.call(s) <= 0.0:
			a = s - (hi - lo) / float(n)
			b = s
			break
	for i in 20:
		var m := 0.5 * (a + b)
		if gap.call(m) > 0.0:
			a = m
		else:
			b = m
	return _ball_at(b)


## How fast a loose ball is still going when his hands meet it if he goes down for it now: INF for one that has bounced
## too high to be scooped up then.
func _scoop_roll(who: int, kind := -1) -> float:
	if str(ball["mode"]) != "loose":
		return 0.0
	if kind < 0:
		kind = _sk(who)
	var d := (tokens[who]["pos"] as Vector2).distance_to(_scoop_aim(who, kind))
	var path: BallPath = ball["path"]
	var touch := float(ball["t"]) + (float(SCOOPS[kind]["touch"]) - scoop_from(d, kind)) * TEMPO
	return path.pace(touch).length() if path.at(touch).z <= SCOOP_HIGH else INF


## Where a loose ball comes to rest; a ball not loose, where it is.
func _ball_rest() -> Vector2:
	if str(ball["mode"]) != "loose":
		return ball["pos"]
	return (ball["path"] as BallPath).stop()


## The ball comes off his hands on the run to stop at `to`, loose for about `secs`; he runs on at the
## scoop's pace to the clip's end and pulls up short of where it stops.
func _knock_on(who: int, to: Vector2, secs: float, axis: Vector3) -> void:
	var t: Dictionary = tokens[who]
	var line: Vector2 = t.get("line", _line(t))
	_ball_loose(BallPath.rolled(ball["pos"], float(ball["h"]), to, secs, axis))
	var kind := _sk(who)
	t["vel"] = line * scoop_speed(kind)
	t["cap"] = scoop_speed(kind)
	MatchMotion.set_goal(t, (t["pos"] as Vector2) + line * scoop_runout(kind), 0.0, true)


## A scrap's knocks. MatchSim gives each loose ball the touches real footage shows before a
## man had it (loose_touches: knocked on, none of them clean), and the replay plays each one:
## the ball rolls in even legs along its way to MatchSim's rest spot, and at each leg's end the
## man nearest it (not the one who knocked it last, nor the one MatchSim has gather it) goes
## down for it and knocks it on to the next, the last knock to the rest spot. It is never left
## lying untouched for more than a leg (director 2026-11-18: "Count untouched time"). A knock
## that comes with under a leg and a half left goes straight to the rest spot, so the gather
## keeps MatchSim's spot and seconds. Returns whether the scrap is still being knocked about.
func _knock_step(p: Dictionary) -> bool:
	var n := int(p.get("_knocks", 0))
	var i := int(p.get("_kn", 0))
	if i >= n:
		return false
	var leg := float(p["_leg"])
	var end := leg * float(n + 1)
	var bk := int(_beat.get("k", -1))
	var kid := int(p.get("_kid", -1))
	if p.has("_kt"):
		# Down for it: the ball comes off his hands at the touch.
		if _pt < float(p["_kt"]):
			return true
		p.erase("_kt")
		i += 1
		var last := i >= n or end - _pt < 1.5 * leg
		p["_kn"] = n if last else i
		var to := _rest_spot(bk) if last 				else (p["_from"] as Vector2).lerp(_rest_spot(bk), float(i + 1) / float(n + 1))
		_knock_on(kid, to, end - _pt if last else leg, _knock_axis(bk, i))
		p["_kout"] = _pt + scoop_runout(_sk(kid)) / maxf(scoop_speed(_sk(kid)), 0.1)
		return not last
	if _pt < leg * float(i + 1) - SCOOP_S - 0.5 * TEMPO:
		return true
	if int(p.get("_kfor", -1)) != i:
		# The man nearest it goes down for it.
		var best := _next_knocker(p)
		if best < 0:
			return true
		kid = best
		p["_kid"] = kid
		p["_kfor"] = i
		(p.get("_in", {}) as Dictionary).erase(kid)
	_ease_near(kid, _pace_in(kid))
	_busy[kid] = true
	var kind := _scoop_pick(kid)
	if kind >= 0:
		tokens[kid]["scoop_k"] = kind
		_contact(kid, &"ground_ball", _scoop_aim(kid, kind))
		p["_kt"] = _pt + _scoop_start(kid)
	return true


## The man nearest the loose ball, who goes down for the scrap's next knock: not the one who
## knocked it last, nor the one MatchSim has gather it. -1 when nobody can.
func _next_knocker(p: Dictionary) -> int:
	var bk := int(_beat.get("k", -1))
	var kid := int(p.get("_kid", -1))
	var nk := _next_real(bk)
	var w := _taker_id(events[nk]) if nk >= 0 else -1
	var at := _ball_rest()
	var best := -1
	var bd := INF
	for t in tokens:
		var id := int(t["id"])
		if id == kid or id == w or float(t.get("down", 0.0)) > 0.0 or not _on_feet(id):
			continue
		var d := (t["pos"] as Vector2).distance_to(at)
		if d < bd:
			bd = d
			best = id
	return best


## The longest a player is left collecting before the ball is his.
const COLLECT_LIMIT := 6.0
## A loose ball is his once it is this near his middle (m): an arm's length.
const TAKE_NEAR := 0.7
## m/s: slower than this he has been stopped short of a ball he was running to.
const HELD_UP := 1.0
## ...for this long (s), with the ball no longer coming to him.
const HELD_UP_FOR := 0.5
## He goes down for a loose ball once his hands will meet it a scoop's length ahead
## (_scoop_aim) with it rolling no faster than SCOOP_ROLL metres a second: it rolls into his
## hands, and one coming at him is taken on the run rather than waited for at his feet.
const SCOOP_ROLL := 3.0
## The longest the play waits on a ball MatchSim knocked loose to slow (director seconds).
const FUMBLE_HOLD_MAX := 12.0
## A spilled ball's gatherer takes it on the run with the scoop Oval3DAnim plays (SCOOP_CLIP,
## 3d view 2's v2 take, the director's own two-hand gather carried to the chest; measured in
## the baked GLB): his right middle finger is lowest (0.03 m) SCOOP_TOUCH clip seconds in, SCOOP_REACH ahead of his hips
## and SCOOP_SIDE to their right, his hips SCOOP_TRAVEL on from where the clip began. They
## stand still until SCOOP_FROM (the bake's held first key) and then run a steady SCOOP_RUN
## metres a clip second to its end. It starts SCOOP_LEAD short of the ball; nearer, the clip
## starts later (scoop_from), never less than SCOOP_MIN before the touch.
const SCOOP_CLIP := "ground_ball_run_01"
## Clip seconds the scoop's gatherer stands still before he runs.
const SCOOP_FROM := 0.05
## Clip seconds into the scoop that his hand reaches the ball.
const SCOOP_TOUCH := 0.40
## The least clip time before the touch the scoop may start.
const SCOOP_MIN := 0.25   # clip s: longer than Oval3DAnim.BLEND, so the scoop is fully his by the touch
## Metres the gatherer runs a clip second once he is moving.
const SCOOP_RUN := 4.8
## How far his hips travel from the clip's start to the touch (m).
const SCOOP_TRAVEL := 1.60
## How far ahead of his hips the ball is taken (m).
const SCOOP_REACH := 0.45
## How far right of his hips the ball is taken (m).
const SCOOP_SIDE := 0.34
## How far short of the ball the scoop starts: its travel plus its reach.
const SCOOP_LEAD := SCOOP_TRAVEL + SCOOP_REACH
## The clip's end: the ball at his chest, his hips back at run height (Oval3DAnim eases the jog in).
const SCOOP_END := 0.70
## The scoop on this clock, which runs TEMPO times faster than the drawn one.
const SCOOP_S := SCOOP_TOUCH * TEMPO
## The scoop's running speed on this clock (SCOOP_RUN over TEMPO).
const SCOOP_SPEED := SCOOP_RUN / TEMPO
## The scoop index of the gather at pace (ground_ball_run_01).
const SCOOP_AT_PACE := 0
## The scoop index of the gather from a stand (ground_ball_run_grimes_01).
const SCOOP_NEAR := 1
## The most a man's speed may change (m/s, this clock) as he goes down for a loose ball: the
## scoop sets his pace to its own, and at MatchMotion.BRAKE this is about three frames' braking.
const SCOOP_EASE := 1.2
## Each scoop's numbers by index (the clip, from, touch, min, run, travel, reach, side and end),
## as the SCOOP_* constants above give them for ground_ball_run_01.
## Nearer it and slower, he gathers it from a stand instead: ground_ball_run_grimes_01, from
## real footage of a ground ball gather (director 2026-11-16: "retarget the grimes one"). In the
## baked GLB his hips are still until 0.05 clip s and then run 1.84 m a clip second; both hands
## are lowest (0.03 m) 0.80 s in, the ball between them 1.64 m on from where the clip began and
## 0.03 m right of that line, 0.26 m ahead of his hips (1.38 m on). He is up with it by 1.45 s.
const SCOOPS := [
	{"clip": SCOOP_CLIP, "from": SCOOP_FROM, "touch": SCOOP_TOUCH, "min": SCOOP_MIN, "run": SCOOP_RUN,
			"travel": SCOOP_TRAVEL, "reach": SCOOP_REACH, "side": SCOOP_SIDE, "end": SCOOP_END},
	{"clip": "ground_ball_run_grimes_01", "from": 0.05, "touch": 0.80, "min": 0.25, "run": 1.84,
			"travel": 1.38, "reach": 0.26, "side": 0.03, "end": 1.45},
]


## The clip time a scoop starts at, d metres from the ball: late enough that his hips have
## only what is left of that d to run before his hand reaches it.
static func scoop_from(d: float, kind := SCOOP_AT_PACE) -> float:
	var sc: Dictionary = SCOOPS[kind]
	return clampf(float(sc["touch"]) - scoop_run(d, kind) / float(sc["run"]), float(sc["from"]),
			float(sc["touch"]) - float(sc["min"]))


## The pace (this clock) a scoop d metres off starts him at: what is left of its run to the touch
## over the clip time left to it, never more than the scoop's own pace.
static func scoop_pace(d: float, kind := SCOOP_AT_PACE) -> float:
	var sc: Dictionary = SCOOPS[kind]
	return clampf(scoop_run(d, kind) / (float(sc["touch"]) - scoop_from(d, kind)), 0.0, float(sc["run"])) / TEMPO


## How far his hips run before his hand reaches a ball d metres off.
static func scoop_run(d: float, kind := SCOOP_AT_PACE) -> float:
	var side := float(SCOOPS[kind]["side"])
	return sqrt(maxf(d * d - side * side, 0.0)) - float(SCOOPS[kind]["reach"])


## The heading of a scoop at a ball `to` away: his right hand takes it SCOOP_SIDE out from
## his line, so he runs that much left of it.
static func scoop_yaw(to: Vector2, kind := SCOOP_AT_PACE) -> float:
	var side := float(SCOOPS[kind]["side"])
	return atan2(to.x, to.y) + atan2(side, sqrt(maxf(to.length_squared() - side * side, 0.01)))


## How far short of the ball a scoop begins (where his hands meet it, from where the clip began).
static func scoop_lead(kind: int) -> float:
	return float(SCOOPS[kind]["travel"]) + float(SCOOPS[kind]["reach"])


## A scoop's own pace on this clock.
static func scoop_speed(kind: int) -> float:
	return float(SCOOPS[kind]["run"]) / TEMPO


## After the touch his hips run on to the clip's end, then he pulls up (MatchMotion's arrive
## brakes him over the last 0.4 m); and that run-out on this clock.
static func scoop_runout(kind: int) -> float:
	return (float(SCOOPS[kind]["end"]) - float(SCOOPS[kind]["touch"])) * float(SCOOPS[kind]["run"]) + 0.4


## Director seconds from the touch to the end of scoop kind's clip.
static func scoop_after(kind: int) -> float:
	return (float(SCOOPS[kind]["end"]) - float(SCOOPS[kind]["touch"])) * TEMPO

## How far past a loose ball he aims his run at it, so he reaches it at pace instead of
## easing to a stop over it.
const RUN_THROUGH := 8.0
## How far behind the kicker an entry may land to stand a set-shot mark on its
## band's spot (T2.24); further back, it lands where the log has it.
const SET_SPOT_BACK := 20.0
## m/s^2: real gravity (_gravity_apex).
const GRAVITY := 9.81
## Degrees up off the boot of a kick floated to a pack, and the most any kick is held up for a man still getting to it:
## 45 m at 45 degrees is 3.3 s in the air and at 50 degrees 3.6 s, the middle and the longest of the long high kicks
## timed off footage (docs/research/BALL_FLIGHT.md).
const FLOAT_UP := 45.0
const FLOAT_MOST := 50.0
## Degrees up of a kick scrubbed off the boot with a tackler on him: it is on the grass within a few metres.
const SCRUB_UP := 10.0
## Degrees up of a shot at goal: 45 to 50 m of it takes about 3 s, as set shots timed off footage do.
const SHOT_UP := 38.0
## A defender this near (m) the line of a kick to a man is in its way, and gets his hands to a ball under this height:
## 1.333 of a 188 cm man's height and a 0.74 m standing jump (data/brain/body.json ruck_standing_reach_ratio, ruck_jump_standing_m).
const IN_THE_WAY := 1.5
const HANDS_UP := 3.25
## A kick comes down in a pack when this many others, one of them the other side's, are this near (m) where it does.
const PACK_MEN := 2
const PACK_NEAR := 6.0
## Seconds late a man may be to a ball still in the air and take it: any later and it is on the grass before him.
const CATCH_LATE := 0.4
## The highest (m) a bouncing ball's middle is for a man to scoop it up off the grass.
const SCOOP_HIGH := 0.35
## m/s: the most a ruck's tap carries on at, as the brain's does ("a tap landing at 6 m/s going on 2.8 m",
## DIR-2026-12-09-ROLL).
const TAP_PACE := 6.0
## A possession won closer than this to the ball (metres) has no flight.
const FLIGHT_MIN := 1.0
## Picture seconds a kick and a handball take from the ball in both hands to its leaving him
## (assets/oval3d/clip_moments.json: contact minus start of the clips the 3D view plays, the
## longest of them, so every one fits).
const KICK_LEAD := 0.67
## A kick to a mark that goes this high (m at its top) or is contested is taken overhead; a
## flatter one is a chest mark.
const MARK_HIGH_APEX := 9.0
## How high the ball is as it meets his hands in either (m).
const MARK_OVERHEAD := 2.4
const MARK_CHEST := 1.3
## The snap for a set shot (Bobby Hill's, read off footage; director 22 Dec 2026: "set shot snap from
## boundary, limited runup", "Put it in"; a left-footer's is the same in a mirror). SNAP_RUN: his run-up, metres to his left and ahead of the way he
## faces as it starts; SNAP_YAW: how far to his left of that the ball leaves; SNAP_LEAD: his hold before the
## ball leaves, the clip's 1.0 s from its start to the boot and a moment set in its first pose. From assets/oval3d/clip_moments.json and clip_balls.json (test_set_shot_snap).
const SNAP_RUN := Vector2(0.345, 1.394)
const SNAP_YAW := 1.1509
const SNAP_LEAD := 1.1
const SNAP_SET := 0.1   # s: that moment
## Where the ball meets his boot, metres left and ahead of his hips then, and how high: the flight starts there.
const SNAP_BOOT := Vector2(0.117, 0.863)
const SNAP_BOOT_H := 0.391
## The forward pocket he snaps from: this far round from straight in front (Champion Data's tight angle,
## DecisionVignette.SET_SPOTS), and no further from the middle of the goals than this.
const SNAP_ANGLE := deg_to_rad(60.0)
const SNAP_FAR := 30.0
## Where the man on the mark stands for a snap, metres to the kicker's left (his right for a left-footer) of the ball's
## line and metres on from his boot: about 4 m off, as at the other set shots, for the ball to be snapped round him. Any
## nearer, he hid either the run-up or the ball off the boot from everywhere the goal replay may stand.
const SNAP_MARK := Vector2(1.9, 3.7)
const SNAP_WAIT := 3.5   # s: the most the run-up waits, past the usual wait, for the two of them to be set
const SNAP_STILL := 1.7   # s: how long they are both still before he goes: time to turn right round and set his feet
## How far (m) off the line of a snap everyone else stands (_clear_of_snap): a man stops up to 0.4 m short of where he is sent, and his arms and the ball are still clear.
const SNAP_CLEAR := 2.0
## m/s: he goes back to where the run-up starts at a walk (drawn, under Oval3DAnim.RUN_FROM: short steps with
## the ball in both hands).
const SNAP_WALK := 1.0
## How long a man who stood waiting under a high ball is coming down with it (s) before he walks anywhere: the end of the
## marking clips. Sent off as he caught it, he was drawn sliding back to where he should be, turning a right angle in a picture.
const MARK_DOWN := 0.5
## Picture seconds a handball takes from the ball in both hands to its leaving him, as KICK_LEAD.
const HANDBALL_LEAD := 0.3
## A man short of a ball no further off than this runs onto it alone; past it the men near it come at it too.
const ROLL_REACH := 8.0
## A handball is a short pass. When the next possession is further off than
## HANDBALL_REACH, the carrier runs it down first and dishes off from
## HANDBALL_DISH out; more than HANDBALL_RUN_MAX of running and it is drawn
## as a kick, as before.
const HANDBALL_REACH := 15.0
## How far out from the receiver a carrier who runs it down dishes off (m).
const HANDBALL_DISH := 9.0
## The most running before a handball is drawn as a kick instead (m).
const HANDBALL_RUN_MAX := 35.0
## A carrier's running pace, for the lead timing (presentation m/s).
const CARRY_PACE := 10.0
## How many events down the log a lead can be planned.
const LEAD_EVENTS := 10         # how far down the log a lead can be planned
## How far ahead a lead can be planned (presentation seconds).
const LEAD_HORIZON := 7.0       # ...and how far ahead in presentation seconds
## How much earlier than strictly needed a lead starts (s).
const LEAD_SLACK := 0.8         # start a run this much before it is strictly needed

## Send each named receiver toward his coming possession early enough to be
## there when the ball arrives. Walks the log ahead, estimating when each
## possession happens; a receiver starts his lead once the time left is about
## what he needs to get there, and holds it until his possession starts. Only
## receivers who need to go now move; everyone else keeps the team's shape.
func _lead_receivers(k: int, cur: int) -> void:
	for id in _lead.keys():
		if int(_lead[id]) <= k:
			_lead.erase(id)
	var ev: Dictionary = events[k]
	var prev_kind := str(ev.get("kind", ""))
	var prev_loc: Vector2 = ball["pos"]
	var t := 0.0
	if _possession(prev_kind) or ["inside50", "ballup", "rebound"].has(prev_kind):
		prev_loc = _loc(k)
		t = _flight_shape("kick", (ball["pos"] as Vector2).distance_to(prev_loc)).x + 0.2
	var j := k
	var first := -1
	var first_loc := Vector2.ZERO
	for n in range(LEAD_EVENTS):
		if t > LEAD_HORIZON:
			break
		j = _next_real(j)
		if j < 0:
			break
		var nev: Dictionary = events[j]
		var kind := str(nev.get("kind", ""))
		if ["goal", "behind", "quarter", "final"].has(kind):
			# A shot in open play off an entry: the man who kicks it runs onto
			# where the entry lands, as a receiver leads. Left to start at the
			# entry, he was 22-44 m off a ball lying dead (seed 42 RIC v SYD,
			# six shots).
			var sa := _taker_id(nev)
			if prev_kind == "inside50" and not bool(nev.get("set_shot", true)) 					and sa >= 0 and sa != cur and not _busy.has(sa) and int(_lead.get(sa, j)) >= j:
				var stok: Dictionary = tokens[sa]
				if _lead.has(sa) or n < 2 or MatchMotion.eta(stok, prev_loc) + LEAD_SLACK >= t:
					_lead[sa] = j
					MatchMotion.set_goal(stok, prev_loc, 1.0)
					_busy[sa] = true
			break  # restarts stage their own players
		if kind == "inside50":
			# The entry itself stages its contest, but whoever wins the ball
			# after it (a rebounding defender, a forward on the lead) can
			# start toward where it lands now.
			var at := _loc(j)
			t += _flight_shape("kick", prev_loc.distance_to(at)).x + 0.3
			prev_loc = at
			prev_kind = kind
			continue
		if kind == "tackle" or kind == "pressure":
			# The presser closes on the carrier from the possession before
			# his act, not when his own beat starts 30 m off (the 2026-10-08
			# record). He goes for where the carrier gets the ball.
			var pa := _actor_id(nev)
			if pa >= 0 and pa != cur and not _busy.has(pa) and int(_lead.get(pa, j)) == j:
				var ptok: Dictionary = tokens[pa]
				if _lead.has(pa) or n < 2 or MatchMotion.eta(ptok, prev_loc) + LEAD_SLACK >= t:
					_lead[pa] = j
					# A step off him on his own side, as _anticipate closes a tackler.
					var pfrom: Vector2 = ptok["pos"]
					MatchMotion.set_goal(ptok, prev_loc + (pfrom - prev_loc).limit_length(2.5), 1.0)
					_busy[pa] = true
			t += 1.2
			continue
		if kind in ["free", "last_disposal", "out_on_full", "fifty"]:
			# The man it is paid to is on his way to the spot already, as a
			# receiver leads: he takes the ball there and kicks it. Left to
			# start at the whistle, seed 31's taker ran 65 m to a ball lying
			# loose with a man stood over it.
			var floc := _loc(j)
			t += 0.8
			var fa := _actor_id(nev)
			# A lead to something later gives way: he takes his free first
			# (seed 1 RIC v SYD k21, led to his k27 kick, ran 25 m to his free).
			if fa >= 0 and fa != cur and not _busy.has(fa) and int(_lead.get(fa, j)) >= j:
				var ftok: Dictionary = tokens[fa]
				if _lead.has(fa) or n < 2 or MatchMotion.eta(ftok, floc) + LEAD_SLACK >= t:
					_lead[fa] = j
					MatchMotion.set_goal(ftok, floc, 1.0)
					_busy[fa] = true
			prev_loc = floc
			prev_kind = kind
			continue
		if kind == "throwin":
			var atb := _loc(j)
			t += _flight_shape("kick", prev_loc.distance_to(atb)).x + 1.0
			prev_loc = atb
			prev_kind = kind
			continue
		if kind == "ballup":
			var at := _loc(j)
			t += _flight_shape("kick", prev_loc.distance_to(at)).x + 1.4
			prev_loc = at
			prev_kind = kind
			continue
		# A clanger or a spoil is a touch of the ball where the log has it: the man who fumbles
		# or punches it leads there as a receiver does, so he is on it when it comes loose. So does
		# the man a marked player passes to (a give inside 50, or a set shot played on): left out,
		# he ran off to the goal square while the mark was held and the pass came down 32 m from
		# him, put in his hands from there (picture truth suite match, event 1103).
		if not _possession(kind) and not kind in ["rebound", "clanger", "spoil", "receive"]:
			t += 0.5
			continue
		var restart := _restart(j)
		if restart == "centre" or restart == "kickin":
			break
		var loc := _loc(j)
		var d := prev_loc.distance_to(loc)
		if prev_kind == "handball" and d > HANDBALL_REACH and d - HANDBALL_DISH <= HANDBALL_RUN_MAX:
			t += (d - HANDBALL_DISH) / CARRY_PACE + _flight_shape("handball", HANDBALL_DISH).x
		else:
			t += _flight_shape("handball" if prev_kind == "handball" and d < 18.0 else "kick", d).x
		var a := _actor_id(nev)
		# His earliest touch comes first: a lead to a later one gives way
		# (pauses over seeds 42 and 1-3: 121 with that lead kept, 102 without).
		if a >= 0 and a != cur and not _busy.has(a) and int(_lead.get(a, j)) >= j:
			var tok: Dictionary = tokens[a]
			# The next two receivers always lead (as before); further ones start
			# once the time left is about what they need to get there.
			# Slow it down: shorter, slower leads, each starting only when it must.
			var held := _burst_on(int(tok["side"]), "hold")
			if _lead.has(a) or (n < 2 and not held) or MatchMotion.eta(tok, loc) + LEAD_SLACK >= t:
				_lead[a] = j
				# A lead is a run, never a stroll: from a stride-out up to a
				# sprint when time is short.
				var top := float(tok["top"])
				var need := (tok["pos"] as Vector2).distance_to(loc) / maxf(0.3, t - float(tok["reaction"]))
				var u := clampf((need / top - MatchMotion.JOG_SHARE) / (1.0 - MatchMotion.JOG_SHARE) + 0.35, 0.6, 1.0)
				if held:
					u *= HOLD_LEAD
				MatchMotion.set_goal(tok, _clear_of_pack(loc), u)
				_busy[a] = true
				if n == 0:
					first = a
					first_loc = loc
		t += 0.25  # hold, collect
		prev_loc = loc
		prev_kind = kind
	# The next receiver's opponent follows him, unless that opponent is on a
	# lead of his own (often the case just before a turnover).
	if first >= 0:
		_trail(first, first_loc, 0.85)


## The receiver's direct opponent follows him a step behind, goal-side.
func _trail(a: int, goal: Vector2, urgency: float) -> void:
	var o := int(tokens[a]["match"])
	if o < 0 or _busy.has(o) or _lead.has(o):
		return
	var t: Dictionary = tokens[o]
	var own := Vector2(-MatchMotion.GOAL_X * _dir(int(t["side"])), 0.0)
	if (t["pos"] as Vector2).distance_to(goal) > 40.0:
		return
	MatchMotion.set_goal(t, _clear_of_pack(goal + (own - goal).normalized() * 2.2), urgency)
	_busy[o] = true


## A marking contest where a long kick lands: the winner, his opponent and
## the nearest player from each side fly for it.
func _contest(at: Vector2, winner: int, urgency: float) -> void:
	var members := []
	if winner >= 0:
		members.append(winner)
		var o := int(tokens[winner]["match"])
		if o >= 0:
			members.append(o)
	members += _nearest(at, 0, 1, members) + _nearest(at, 1, 1, members)
	for i in range(members.size()):
		var id: int = members[i]
		if _busy.has(id) and id != winner:
			continue
		var ang := TAU * float(i) / float(maxi(1, members.size())) + 0.4
		var off := Vector2.ZERO if id == winner else Vector2(cos(ang), sin(ang)) * 2.0
		MatchMotion.set_goal(tokens[id], at + off, urgency)
		_busy[id] = true
		_meant_now()[id] = true


# ---------------------------------------------------------------------------
# Phases
# ---------------------------------------------------------------------------
## Starts phase p: stamps the scoop, records its contacts and, by its kind, sets the ball and the men.
func _enter(p: Dictionary) -> void:
	if str(p["t"]) == "wait" and p.has("scoop"):
		# (Stamped whether or not a 3D oval is watching: _keep_off_ball reads it, and the play
		# must be the same either way.)
		tokens[int(p["scoop"])]["scoop_at"] = time
	if want_contacts:
		_touch(p)
	if str(p["t"]) == "flight" and str(p.get("how", "")) == "ruck_tap":
		# The tapping ruck is the one _touch logs (the nearer); the other goes into the swat. Here,
		# not in _touch, so the play is the same whether or not contacts are kept.
		_ruck_lost(_nearest_ruck(ball["pos"]))
	_turn_run(p)
	match str(p["t"]):
		"setup":
			mode = str(p.get("mode", "centre"))
			# A set-up never claims a player the log needs in the next few
			# events: he keeps his lead (roadmap §1.11 collection pauses, the
			# 2026-10-08 record: a receiver held on the goal line by a kick-in
			# layout, then a 60 m sprint to collect).
			var layout: Dictionary = {}
			for id in p["layout"]:
				if not _lead.has(id) or id == int(p.get("keep", -1)):
					layout[id] = p["layout"][id]
			p["layout"] = layout
			var fetch := int(p.get("fetch", -1))
			# A rushed behind leaves the ball in the hands of the man who ran it over the line.
			var held_over := str(ball["mode"]) == "held" 					and bool((tokens[int(ball["holder"])] as Dictionary).get("over_line", false))
			if layout.has(fetch) and held_over and int(ball["holder"]) == fetch:
				# He takes the kick-in himself: he has it, and walks it back to the square (hold).
				layout[fetch] = tokens[fetch]["pos"]
			elif layout.has(fetch) and (held_over or str(ball["mode"]) in ["dead", "loose"]):
				# A kick-in: the kicker goes to the ball where it lies (collect, hold), and the ball
				# stays there until he has it. The man who ran it over puts it down where he stands.
				if held_over:
					_drop_held(ball["pos"])
				layout[fetch] = _ball_rest()
			else:
				fetch = -1
			for id in layout:
				# The kick-in's man runs to the ball (the umpire calls play on if he dawdles); at the
				# others' walk it lay 6 s with nobody on it (picture truth, bug bash 2026-11-23).
				# Put down over the line, he goes over the line for it.
				MatchMotion.set_goal(tokens[id], layout[id], 1.0 if id == fetch else 0.45, true,
						id == fetch and (held_over or bool(ball.get("down", false))))
				tokens[id]["reset"] = SETUP_PACE
				_busy[id] = true
			if p.get("place", false):
				ball["pos"] = p["ball_to"]
				ball["mode"] = "dead"
				ball["holder"] = -1
				ball["h"] = 0.0
			elif fetch < 0:
				_ball_carry(p["ball_to"])
			_struct_ball = p["ball_to"]
		"wait":
			if p.has("drop"):
				_drop_held(p["drop"])
			if p.has("scoop"):
				p["dur"] = _scoop_start(int(p["scoop"]))
			if p.get("ease", false):
				for t in tokens:
					if not _busy.has(int(t["id"])):
						MatchMotion.set_goal(t, (t["pos"] as Vector2) + (t["vel"] as Vector2) * 0.25, 0.1)
						_busy[int(t["id"])] = true
		"bounce", "throwup":
			var at: Vector2 = p["at"]
			# Thrown up from the umpire's hands, the centre restart too (director 2026-12-04,
			# from the 2026 Grand Final: "he clearly doesnt bounce it"), reaching the ruckmen's
			# hands THROWUP_HANG after it leaves his (the same footage: "Match the 1.4 s"), on
			# a gravity arc. _done waits the same time.
			p["dur"] = THROWUP_HANG
			_ball_flight(at, at, 1.8, 3.5, THROWUP_HANG)
			for t in tokens:
				# (A Win Contest ring has put its rucks, or the men standing in
				# for them, on the ball already: _pack_ring.)
				if str(t["role"]) == "RUCK" and not (_ring_at.is_finite() and p["t"] == "throwup") 						and not (p["t"] == "bounce" and MatchMotion.moves().has(RUCK_WIN)):
					var id := int(t["id"])
					MatchMotion.set_goal(t, at + Vector2(-0.8 * _dir(int(t["side"])), 0.0), 1.0, true)
					_busy[id] = true
			if p["t"] == "bounce":
				# A stacked ball-up: the wings crash in as the ball goes up.
				for t in tokens:
					var s := str(t["slot"])
					if (s == "WL" or s == "WR") and _centre_setup(int(t["side"])) == "stack":
						MatchMotion.set_goal(t, at + Vector2(-4.0 * _dir(int(t["side"])), 6.0 * signf((t["pos"] as Vector2).y)), 1.0, true)
						_busy[int(t["id"])] = true
					elif CONTEST_CRASH.has(s) and _centre_setup(int(t["side"])) == "stack":
						# Win Contest or Stack the stoppage: both half-lines crash in
						# too, once the ball is up, a beat after the wings.
						var out: Vector2 = (t["pos"] as Vector2) - at
						_crash_late(t, at + out.normalized() * CONTEST_RING)
						t["crashing"] = true
						_busy[int(t["id"])] = true
			if p.has("recv") and int(p["recv"]) >= 0 and p.has("loc"):
				MatchMotion.set_goal(tokens[int(p["recv"])], p["loc"], 1.0, true)
		"flight":
			if str(ball["mode"]) == "held":
				# Kicked from his hands: a ball he took this frame has not been
				# drawn there yet, and flew from where it lay 2.4 m off (seed 31).
				_update_ball(0.0)
			var to: Vector2 = p["to"]
			var from: Vector2 = p.get("boot", ball["pos"])
			var dur := float(p.get("dur", 0.5))
			var recv := int(p.get("recv", -1))
			if recv >= 0:
				var r: Dictionary = tokens[recv]
				MatchMotion.set_goal(r, to, 1.0)
				_busy[recv] = true
				if p.get("contest", false):
					_contest(to, recv, 1.0)
			var h0 := float(p.get("h0", 1.0 if int(ball["holder"]) >= 0 else float(ball["h"])))
			if str(p.get("how", "")) == "ruck_tap":
				# Off a palm it falls: no quicker to the man it is for than that, nor faster along.
				dur = maxf(sqrt(2.0 * maxf(h0 - float(p.get("h1", 1.0)), 0.1) / GRAVITY), from.distance_to(to) / TAP_PACE)
				_ball_flight(from, to, h0, float(p.get("h1", 1.0)), dur)
			elif str(p.get("how", "kick")) == "handball" or p.get("by_hand", false):
				_ball_flight(from, to, h0, float(p.get("h1", 1.0)), dur, BallPath.backspin(to - from))
			else:
				_kick_goes(p, from, to, h0, dur, recv)
			ball["hand_to"] = recv if str(p.get("how", "")) == "handball" else -1
			_struct_ball = to
			mode = str(p.get("mode", "open"))
			p["dur"] = ball["dur"]
			p["apex"] = ball["apex"]
		"collect":
			var who := int(p.get("who", -1))
			if who >= 0:
				MatchMotion.set_goal(tokens[who], _meet(who), 1.0, true, bool(tokens[who].get("over_line", false)))
				_busy[who] = true
		"possess":
			var who2 := int(p.get("who", -1))
			if who2 >= 0:
				ball["mode"] = "held"
				ball["holder"] = who2
				_busy[who2] = true
				_poss = int(tokens[who2]["side"])
				if not p.get("quiet", false):
					actor = who2
		"emit":
			_emit(p)
		"hold":
			var who3 := int(p.get("who", -1))
			if who3 >= 0:
				var t3: Dictionary = tokens[who3]
				if int(p.get("stand", -1)) >= 0 and str(p.get("how", "")) == "kick":
					# He lines up on the line from where his kick is going back through the mark: the
					# spot it goes to can be worked out again after the beat was planned (seed 20: the
					# ball left 30 degrees off the line over the man on the mark). Worked out before
					# he is sent there, over the boundary line when that is where it is (row 217).
					var nk := _next_real(int(_beat.get("k", -1)))
					if nk >= 0:
						var aim := _kick_to(nk, p["mark"])
						if aim.distance_to(p["mark"]) >= MARK_BACK:
							var mk: Vector2 = p["mark"]
							var b := _behind_mark(who3, mk, aim)
							p["aim"] = aim
							p["carry"] = b + (mk - b).normalized() * minf(MARK_RUN_IN, mk.distance_to(b) * 0.5)
							p["over_line"] = not MatchMotion.inside_oval(p["carry"], 2.0)
				var carry: Vector2 = p.get("carry", Vector2.INF)
				var goal: Vector2 = t3["pos"]
				if p.has("snap"):
					# He lines up where the run-up starts, so that the kick is from his mark (he may have run
					# on with the ball a step or two short of it); then runs it.
					var man := int(p["who"])
					if str(p["snap"]) == "line_up":
						goal = p["mark"]
						p["yaw"] = _snap_yaw(goal, man)
						# Hard on the boundary he has no room for all of it: he starts from the line, and so kicks from further in.
						goal = MatchMotion.clamp_to_oval(goal - _snap_place(SNAP_RUN, man, p["yaw"]), 2.0)
						var kick := _snap_from(goal, man)
						var off: Vector2 = kick["at"] + _snap_place(SNAP_BOOT, man, kick["yaw"])
						var middle := Vector2(MatchMotion.GOAL_X * _dir(int(t3["side"])), 0.0)
						# The nearest of the other side comes to stand the mark, as at a free: beside the ball's line,
						# there before the run-up starts.
						var stander := _mark_man(man, kick["at"])
						_snap_man = {"who": stander, "mark": kick["at"], "spot": _snap_mark(off, middle, man)}
						p["snap_line"] = [off, middle, man, stander]
						if stander >= 0:
							p["on_mark"] = stander
							MatchMotion.set_goal(tokens[stander], _snap_man["spot"], 0.8, true)
							_busy[stander] = true
					else:
						var from: Vector2 = goal
						var kick := _snap_from(from, man)
						p["yaw"] = kick["yaw"]
						goal = kick["at"]
						p["snap_at"] = goal
						if int(_snap_man["who"]) >= 0 and (tokens[int(_snap_man["who"])]["pos"] as Vector2).distance_to(_snap_man["spot"]) > 1.0:
							_snap_man["who"] = -1   # he never got there: he keeps clear, as the rest do
						if _pi + 1 < _phases.size() and str((_phases[_pi + 1] as Dictionary)["t"]) == "flight":
							# Off his boot, out in front of him, not from between his hips.
							_phases[_pi + 1]["boot"] = goal + _snap_place(SNAP_BOOT, man, p["yaw"])
							_phases[_pi + 1]["h0"] = SNAP_BOOT_H
							p["snap_line"] = [_phases[_pi + 1]["boot"], _phases[_pi + 1]["to"], man, int(_snap_man["who"])]
							_phases[_pi + 1]["snap_line"] = p["snap_line"]
						if int(_snap_man["who"]) >= 0:
							# The man on the mark stands still, where he is, until the ball has gone (Laws of the game).
							p["on_mark"] = int(_snap_man["who"])
							MatchMotion.set_goal(tokens[p["on_mark"]], tokens[p["on_mark"]]["pos"], 0.0, true)
							_busy[p["on_mark"]] = true
						goal = from   # he stands until the run-up starts (SNAP_SET, _done)
						p["aim"] = Vector2(MatchMotion.GOAL_X * _dir(int(t3["side"])), 0.0)
				elif p.get("back", false):
					var att := Vector2(MatchMotion.GOAL_X * _dir(int(t3["side"])), 0.0)
					goal = goal + (goal - att).normalized() * 3.0
				elif carry.is_finite():
					goal = carry
					if p.has("square"):
						# Square to the line from where he gathered it, not from where the ball
						# lay at the start of the beat (seed 20: 1.3 m apart, a run 25 degrees off).
						var sq := float(p["square"])
						goal.y = clampf((t3["pos"] as Vector2).y, -sq, sq)
						# Done, and timed, from there too: a cap timed from the loose ball's spot at
						# the start of the beat ended his run on the line, not a stride over it
						# (seed 25: he gathered it behind where it lay).
						p["carry"] = goal
						p["max"] = (t3["pos"] as Vector2).distance_to(goal) / float(t3["top"]) * 1.6 + 0.5
						if p.has("chase_to"):
							p["chase_to"] = Vector2((p["chase_to"] as Vector2).x, goal.y)
				MatchMotion.set_goal(t3, goal, 0.8, true, bool(p.get("past_line", false)) or bool(p.get("over_line", false)))
				_busy[who3] = true
				if p.has("chaser"):
					MatchMotion.set_goal(tokens[int(p["chaser"])], p["chase_to"], 1.0, true, true)
					_busy[int(p["chaser"])] = true
				if int(p.get("stand", -1)) >= 0:
					# The man on the mark comes to it and stands on it (standing men face the ball).
					MatchMotion.set_goal(tokens[int(p["stand"])], p["mark"], 0.8, true)
					_busy[int(p["stand"])] = true
			if p.has("mode"):
				mode = str(p["mode"])
		"chase":
			var vt: Dictionary = tokens[int(p["victim"])]
			var tk0: Dictionary = tokens[int(p["who"])]
			p["chasing"] = p.get("run_down", false) and p.has("to")
			if p["chasing"]:
				# A run-down: the carrier runs to the tackle's spot (_done sets his pace).
				MatchMotion.set_goal(vt, p["to"], 0.5, true)
			else:
				if p.get("run_in", false):
					# A tackler a long way off runs the whole way in (a tackle that lands with
					# him metres short draws the tackle clip dragging him there: seed 31, 49 m),
					# for at most CHASE_MAX.
					var far := (tk0["pos"] as Vector2).distance_to(vt["pos"]) - CHASE_REACH
					p["max"] = clampf(far / maxf(float(tk0["top"]), 1.0) * 1.25 + 0.3, float(p["max"]), CHASE_MAX)
				var ahead := Vector2(MatchMotion.GOAL_X * _dir(int(vt["side"])), 0.0) - (vt["pos"] as Vector2)
				var tpos: Vector2 = tk0["pos"]
				if p.get("run_in", false) and float(p["max"]) > 1.6 and ahead.dot(tpos - (vt["pos"] as Vector2)) > 0.0:
					# ...and with the tackler goal side of him, the man he runs down does not stand
					# waiting: he carries it on toward goal, into the tackle, at a jog (at a run he
					# changed the scraps after it enough to cross a loose ball upright: suite match).
					var into := (ahead.normalized() + (tpos - (vt["pos"] as Vector2)).normalized()).normalized()
					MatchMotion.set_goal(vt, (vt["pos"] as Vector2) + into * CHASE_CARRY_MAX, 0.35, true)
				else:
					MatchMotion.set_goal(vt, vt["pos"], 0.2, true)
			MatchMotion.set_goal(tk0, vt["pos"], 1.0, true)
			_busy[int(p["who"])] = true
			_busy[int(p["victim"])] = true
		"down":
			var up := TAKE_UP
			for q in _phases:
				up = float((q as Dictionary).get("take_up", up))
			for id in [int(p["who"]), int(p["victim"])]:
				tokens[id]["down"] = float(p["dur"])
				tokens[id]["tackle_t"] = time
				tokens[id]["tackle_up"] = up
				tokens[id]["vel"] = (tokens[id]["vel"] as Vector2) * 0.3
			ball["mode"] = "dead"
			ball["holder"] = -1
			mode = "stoppage"
			if p.get("spills", false):
				# Knocked out of his hands at a full run it runs on from there, not once the two of them are
				# down: to the same spot, there by the same time ("fumble" carries it on).
				var dk := int(_beat["k"])
				_rest_from_ball(dk)
				_ball_loose(BallPath.rolled(ball["pos"], float(ball["h"]), _rest_spot(dk), _loose_secs(dk), _knock_axis(dk)))
		"pack":
			mode = str(p.get("mode", "stoppage"))
			var at2: Vector2 = p["at"]
			if p.has("drop"):
				_drop_held(p["drop"])
			var members: Array = p["members"]
			if str(p.get("mode", "")) == "stoppage" and (_plan_of(0) == "contest" or _plan_of(1) == "contest"):
				# Win Contest: a ring, not a stack (_pack_ring).
				var spots := _pack_ring(at2, members, int(p.get("winner", -1)))
				p["spots"] = spots
				# The ring takes a moment longer to set than a stack: everyone in
				# place before the umpire throws it up (PACK_RING_WAIT at most).
				p["need"] = maxi(int(p.get("need", 4)), (members as Array).size())
				p["max"] = maxf(float(p.get("max", 1.0)), PACK_RING_WAIT)
				for id in spots:
					MatchMotion.set_goal(tokens[id], spots[id], 0.95)
					_busy[int(id)] = true
				# Everyone else near the ball clears out of the ring now, each on
				# his own bearing, a disc clear of the last to go that way.
				var gone := []
				for t in tokens:
					var off: Vector2 = (t["pos"] as Vector2) - at2
					if spots.has(int(t["id"])) or off.length() >= CONTEST_KEEP:
						continue
					var ang := off.angle() if off.length() > 0.01 else -PI * 0.5
					for tries in range(12):
						var clash := false
						for g in gone:
							if absf(wrapf(ang - float(g), -PI, PI)) < PACK_CLEAR_ARC:
								clash = true
						if not clash:
							break
						ang += PACK_CLEAR_ARC
					gone.append(ang)
					MatchMotion.set_goal(t, at2 + Vector2.from_angle(ang) * CONTEST_KEEP, 1.0, true)
					_busy[int(t["id"])] = true
			else:
				for i in range(members.size()):
					var ang := TAU * float(i) / float(maxi(1, members.size()))
					var r := 2.0 + 1.5 * float(i % 2)
					MatchMotion.set_goal(tokens[members[i]], at2 + Vector2(cos(ang), sin(ang)) * r, 0.95)
					_busy[int(members[i])] = true
			_struct_ball = at2
		"crumb":
			# The ball is in the air in open play: the nearest forwards lead to
			# the goal square for the crumb and the nearest defenders chase.
			var at4: Vector2 = p["at"]
			var drop := at4 - Vector2(10.0 * signf(at4.x), 0.0)
			var fwd_side := int(p["side"])
			for sd in [fwd_side, 1 - fwd_side]:
				for id in _nearest(drop, sd, 2, []):
					if not _busy.has(int(id)):
						MatchMotion.set_goal(tokens[id], drop, 0.9)
						_busy[int(id)] = true
		"celebrate":
			var who4 := int(p.get("who", -1))
			mode = "shot"
			if bool(p.get("down", false)) and not _down_if_still():
				# Still running out of his run over the line: he lets it go once he pulls up
				# (seed 25: put down at the call, it hung in the air behind him for 0.7 s as he
				# ran on 1.5 m).
				p["_down_wait"] = true
			if who4 >= 0 and float(p["dur"]) > 1.0:
				var at3: Vector2 = tokens[who4]["pos"]
				for id in _nearest(at3, int(tokens[who4]["side"]), 3, [who4]):
					if (tokens[id]["pos"] as Vector2).distance_to(at3) < 30.0:
						MatchMotion.set_goal(tokens[id], at3, 0.7)
						_busy[id] = true
			for t in tokens:
				if not _busy.has(int(t["id"])):
					MatchMotion.set_goal(t, (t["pos"] as Vector2) + (t["vel"] as Vector2) * 0.3, 0.1)
					_busy[int(t["id"])] = true
		"fumble":
			# How it was going as it came loose: with the man who had it, or on its own way.
			var had := int(ball["holder"]) if str(ball["mode"]) == "held" else -1
			var going := _ball_going()
			# To where MatchSim says it comes to rest, in the seconds MatchSim says it is loose,
			# and no further; with no spot from MatchSim it falls and bounces where it came loose, and a ball
			# already on its way to MatchSim's spot goes on to it (seed 42: a clanger after a tackle
			# spill stopped the ball dead short of the spot).
			var bk := int(_beat.get("k", -1))
			var to := Vector2.INF
			var secs := 0.0
			if bk >= 0 and (events[bk] as Dictionary).has("loose_to"):
				_rest_from_ball(bk)
				to = _rest_spot(bk)
				secs = _loose_secs(bk)
				p["_held"] = secs
				var n := int((events[bk] as Dictionary).get("loose_touches", 0))
				if n > 0:
					# Knocked about on its way (_knock_step): the first leg only to the first knock.
					p["_knocks"] = n
					p["_kn"] = 0
					p["_from"] = ball["pos"]
					p["_leg"] = minf(secs, FUMBLE_HOLD_MAX) / float(n + 1)
					to = (ball["pos"] as Vector2).lerp(to, 1.0 / float(n + 1))
					secs = float(p["_leg"])
			if p.has("along"):
				# Off his hands on the run: knocked on, and he runs on after it.
				_knock_on(int(p["along"]), to if to != Vector2.INF else ball["pos"], secs, _knock_axis(bk))
			elif to != Vector2.INF:
				if not (going and _ball_rest().distance_to(to) < 0.05):
					_ball_loose(BallPath.rolled(ball["pos"], float(ball["h"]), to, secs, _knock_axis(bk)))
			elif str(p.get("how", "")) == "spoil" or not going:
				# A fist takes the pace off a kick; out of a man's hands it goes on with his run.
				var run: Vector2 = tokens[had]["vel"] if had >= 0 else Vector2.ZERO
				_ball_loose(BallPath.let_go(ball["pos"], float(ball["h"]), Vector3(run.x, run.y, 0.0), _knock_axis(bk)))


## A phase that starts with a touch of the ball records it in `contacts` (see there).
func _touch(p: Dictionary) -> void:
	match str(p["t"]):
		"flight":
			var how := StringName(str(p.get("how", "kick")))
			var who := int(ball["holder"]) if str(ball["mode"]) == "held" else -1
			if how == &"ruck_tap":
				who = _nearest_ruck(ball["pos"])
			if who >= 0 and int(p.get("recv", -1)) == who:
				# The ball moved to its own holder (a free kick paid to the man with it, the ball
				# set where the free is): nobody kicks it.
				who = -1
			_last_how = how if who >= 0 else &""
			if who >= 0:
				_contact(who, how, p["to"])
		"possess":
			var who := int(p.get("who", -1))
			if who >= 0:
				var how := &"gather"
				if str(_beat.get("kind", "")) == "mark":
					how = &"mark"
				elif _last_how == &"handball":
					how = &"handball_receive"
				_contact(who, how, ball["pos"])
			_last_how = &""
		"wait":
			if p.has("scoop"):
				_contact(int(p["scoop"]), &"ground_ball", _scoop_aim(int(p["scoop"])))
		"down":
			var v := int(p["victim"])
			_contact(int(p["who"]), &"tackle", tokens[v]["pos"], v)
		"fumble":
			if p.has("how") and int(p.get("who", -1)) >= 0:
				_contact(int(p["who"]), StringName(str(p["how"])), ball["pos"], int(p.get("other", -1)))
		"bounce":
			_contact(-1, &"bounce", p["at"])
		"celebrate":
			if int(p.get("who", -1)) >= 0 and bool(flash.get("goal", false)):
				_contact(int(p["who"]), &"goal_celebrate", tokens[int(p["who"])]["pos"])


## The line a man is running on: his heading, or toward the ball when he is near still.
func _line(t: Dictionary) -> Vector2:
	var v: Vector2 = t["vel"]
	if v.length() > 0.5:
		return v.normalized()
	var to: Vector2 = (ball["pos"] as Vector2) - (t["pos"] as Vector2)
	return to.normalized() if to.length() > 0.01 else Vector2.RIGHT


## Records a contact when want_contacts is on (the last 64 kept); a ground ball also stamps scoop_at.
func _contact(who: int, kind: StringName, at: Vector2, other := -1) -> void:
	if kind == &"ground_ball" and who >= 0:
		tokens[who]["scoop_at"] = time
		# He goes down for it: out of any start, stop or turn (director 2026-12-05).
		tokens[who].erase("move")
	if not want_contacts:
		return
	contacts.append({"who": who, "kind": kind, "at": at, "other": other})
	if contacts.size() > 64:
		contacts.pop_front()


## The centre-bounce ruck contest (director 2026-12-05): both rucks run at each other on the same clip,
## ruck_win, and the one who loses the tap carries on into ruck_loss (the swat). Each is a move
## (MatchMotion): his token runs the clip's own ground path, so the player physics (hold_apart: meant
## contact, chest to chest) holds the two apart, and the picture is drawn on the token.
const RUCK_WIN := "ruck_win"
const RUCK_LOSS := "ruck_loss"
## m from the ball each ruck starts his run (director 2026-12-05, "Yes, build that": 3.1 m out on
## opposite sides, the clip set off THROWUP_HANG less its tap time after the ball leaves the umpire).
const RUCK_OUT := 3.1


## At a centre bounce, both rucks set off on ruck_win at the ball so that its tap (the tapping palm at
## its highest) comes as the ball reaches their hands, THROWUP_HANG after it went up.
func _ruck_run_in(p: Dictionary) -> void:
	if str(p["t"]) != "bounce" or p.get("_run", false) or not MatchMotion.moves().has(RUCK_WIN):
		return
	if _pt < THROWUP_HANG - float((MatchMotion.moves()[RUCK_WIN] as Dictionary)["tap"]):
		return
	p["_run"] = true
	var at: Vector2 = p["at"]
	for t in tokens:
		var to: Vector2 = at - (t["pos"] as Vector2)
		if str(t["role"]) != "RUCK" or to.length() > 40.0 or float(t["down"]) > 0.0 or hurt.has(int(t["id"])):
			continue
		var h := to.normalized() if to.length() > 0.01 else Vector2(_dir(int(t["side"])), 0.0)
		# He ends it where the physics has let him go ("stay"), not where the clip alone would take him
		# (through the other ruck).
		t["move"] = {"name": RUCK_WIN, "c": 0.0, "h": h, "rate": 1.0, "stay": true}
		_busy[int(t["id"])] = true


## The tap is `winner`'s: any other ruck still on ruck_win carries on into ruck_loss.
func _ruck_lost(winner: int) -> void:
	if not MatchMotion.moves().has(RUCK_LOSS):
		return
	for t in tokens:
		var mv: Dictionary = t.get("move", {})
		if int(t["id"]) != winner and str(mv.get("name", "")) == RUCK_WIN:
			mv["name"] = RUCK_LOSS


## The nearest ruckman to a spot who is on his feet and not hurt; -1 when none.
func _nearest_ruck(at: Vector2) -> int:
	var best := -1
	var bd := INF
	for t in tokens:
		if str(t["role"]) == "RUCK" and float(t["down"]) <= 0.0 and not hurt.has(int(t["id"])):
			var d := (t["pos"] as Vector2).distance_to(at)
			if d < bd:
				bd = d
				best = int(t["id"])
	return best

## Dead-ball repositioning during set-ups: players move this much faster than
## in play (a real reset takes 20-40 s), and play resumes once all but
## SETUP_STRAGGLERS are within SETUP_NEAR metres of their spots.
const SETUP_PACE := 1.5
## s at most for a kick-in's kicker to run the ball from where he fetched it to the goal square.
const KICKIN_RUN_MAX := 4.0
## Play resumes once enough men are this close to their spots (m).
const SETUP_NEAR := 5.0
## How many men may still be on their way when play resumes.
const SETUP_STRAGGLERS := 3


## Sets every token's reset pace back to 1.
func _end_reset_pace() -> void:
	for t in tokens:
		t["reset"] = 1.0


## True when phase p is finished; steers its men for this step meanwhile.
func _done(p: Dictionary) -> bool:
	match str(p["t"]):
		"setup":
			if _pt < float(p["min"]) or str(ball["mode"]) == "carry":
				return false
			var layout: Dictionary = p["layout"]
			var off := 0
			for id in layout:
				if (tokens[id]["pos"] as Vector2).distance_to(layout[id]) > SETUP_NEAR:
					off += 1
			# Set when all but a couple are in place; the cap stops one
			# straggler holding up the game.
			if off > SETUP_STRAGGLERS and _pt < float(p["max"]):
				return false
			_end_reset_pace()
			return true
		"pack":
			if _pt < float(p["min"]):
				return false
			var ring: Dictionary = p.get("spots", {})
			# A ring waits for the four on the ball (an umpire waits for his
			# rucks), up to PACK_RUCK_WAIT, and for the ground round it to clear.
			var rucks_set := true
			for id in ring:
				if (ring[id] as Vector2).distance_to(p["at"]) < 3.0 						and (tokens[id]["pos"] as Vector2).distance_to(ring[id]) >= PACK_INNER_SET:
					rucks_set = false
			if not ring.is_empty() and _pt < PACK_RUCK_WAIT:
				if not rucks_set:
					return false
				for t in tokens:
					if not ring.has(int(t["id"])) and (t["pos"] as Vector2).distance_to(p["at"]) < PACK_RING - 1.5:
						return false
			if _pt >= float(p["max"]):
				return true
			var n := 0
			for id in p["members"]:
				if ring.has(id):
					var on_ball: bool = (ring[id] as Vector2).distance_to(p["at"]) < 3.0
					if (tokens[id]["pos"] as Vector2).distance_to(ring[id]) < (PACK_INNER_SET if on_ball else PACK_SET):
						n += 1
				elif (tokens[id]["pos"] as Vector2).distance_to(p["at"]) < 5.0:
					n += 1
			# A bigger pack (Win Contest's extra numbers) takes a moment longer to form.
			var formed := n >= mini(int(p.get("need", 4)), (p["members"] as Array).size())
			if formed and not ring.is_empty():
				# A ring holds a moment once set, so it reads before the ball goes up.
				if not p.has("_set_t"):
					p["_set_t"] = _pt
				return _pt - float(p["_set_t"]) >= PACK_SETTLE
			return formed
		"collect":
			var who := int(p.get("who", -1))
			if who < 0:
				return true
			var t: Dictionary = tokens[who]
			if str(ball["mode"]) == "held" and int(ball["holder"]) != who:
				# Someone else still has it (a kick-in taker when the log
				# moves on without his kick): he puts it down where he is,
				# rather than carrying it up the ground for the receiver.
				ball["mode"] = "dead"
				ball["holder"] = -1
			var d := (t["pos"] as Vector2).distance_to(ball["pos"])
			if p.get("pace", false):
				# At where his hands will meet it, flat out, aimed through it, braking (as
				# MatchMotion's arrive does) only to reach it at the scoop's own pace, never below.
				# He goes down for it once that spot is a scoop's length ahead.
				var dr := _pace_in(who)
				# (where his hands will meet it, rolling no faster than SCOOP_ROLL by then).
				var kind := _scoop_pick(who)
				if kind >= 0:
					t["scoop_k"] = kind
					return true
				_ease_near(who, dr)
				if _pt > 0.1 and str(ball["mode"]) in ["dead", "loose"]:
					# While he is coming, the men already near it come at it too (a spilled
					# ball is a loose ball like any other).
					_scrap_in(p, who)
			else:
				var off := bool(t.get("over_line", false))
				MatchMotion.set_goal(t, _meet(who), 1.0, true, off)
				if str(ball["mode"]) == "loose":
					t["reach"] = TAKE_NEAR
				# A loose ball goes its own way until it is at his hands: his from further off, it flew to him.
				if d <= (TAKE_NEAR if str(ball["mode"]) == "loose" else 1.4):
					return true
				# Over the line (a kick-in's ball where it went through) his goal is held inside the
				# ground, short of it: there, it is his as soon as he reaches it, not after the 1.5 s
				# below (a kick-in's fetch stood 1.5 m off it for a second: bug bash 2026-11-23).
				var reach := MatchMotion.clamp_to_oval(ball["pos"], 2.0)
				if not off and reach.distance_to(ball["pos"]) > 0.05 and (t["pos"] as Vector2).distance_to(reach) <= 0.5 and d <= 3.0:
					return true
			if p.has("max") and _pt >= float(p["max"]):
				return true
			# Never a freeze: a ball against the fence or a crowd round it can
			# keep him just short of it. Close enough after a moment is his once he
			# is held up there (one still running in had it from 2.6 m off: film of a
			# low kick, 24 Dec 2026), and no collect lasts longer than COLLECT_LIMIT.
			# (One there early, waiting on a ball still coming to him, is not held up: it jumped
			# to him from 1.3 to 2.4 m off, 5 kicks in 36, 25 Dec 2026. Nor is one finishing a move.)
			if (t["vel"] as Vector2).length() >= HELD_UP or _ball_going() or t.has("move"):
				p["_going"] = _pt
			if (_pt >= 1.5 and d <= 3.0 and not p.get("pace", false) and _pt - float(p.get("_going", 0.0)) >= HELD_UP_FOR) or _pt >= COLLECT_LIMIT:
				return true
			if p.get("roll", false) and _pt > 0.1 and str(ball["mode"]) in ["dead", "loose"] and d > ROLL_REACH:
				_scrap_in(p, who)
			return false
		"chase":
			var tk: Dictionary = tokens[int(p["who"])]
			var v: Dictionary = tokens[int(p["victim"])]
			if p.get("chasing", false):
				return _run_down_step(p, tk, v)
			MatchMotion.set_goal(tk, v["pos"], 1.0, true)
			return (tk["pos"] as Vector2).distance_to(v["pos"]) <= CHASE_REACH or _pt >= float(p["max"])
		"emit", "possess":
			return true
		"hold":
			if p.get("run", false):
				var c: Dictionary = tokens[int(p["who"])]
				if p.has("chaser"):
					# At his back the whole way, a stride behind him and no further than chase_to:
					# aimed once at the line, the man chasing him ran past him and over it first
					# (seed 25: 1.5 m ahead of him as he crossed).
					var at: Vector2 = (c["pos"] as Vector2) - Vector2(signf((p["carry"] as Vector2).x), 0.0)
					if absf(at.x) > absf((p["chase_to"] as Vector2).x):
						at.x = (p["chase_to"] as Vector2).x
					MatchMotion.set_goal(tokens[int(p["chaser"])], at, 1.0, true, true)
				if p.get("past_line", false):
					# Over the line by a stride, measured square to it (a ring round the spot past
					# it is not: off that spot's line, he runs on further before the call).
					return absf((p["carry"] as Vector2).x - (c["pos"] as Vector2).x) <= float(p["reach"]) \
							or _pt >= float(p["max"])
				return (c["pos"] as Vector2).distance_to(p["carry"]) <= float(p.get("reach", 1.5)) or _pt >= float(p["max"])
			if str(p.get("snap", "")) == "line_up":
				# Pulled up, and down out of his mark, he walks back to his spot.
				var sn: Dictionary = tokens[int(p["who"])]
				if not sn.has("move") and (sn["vel"] as Vector2).length() <= SNAP_WALK:
					sn["cap"] = SNAP_WALK if _pt > MARK_DOWN else 0.01
				if _pt < float(p["dur"]) + SNAP_WAIT:
					# ...and runs in once he and the man on the mark are each on their spot, turned and still.
					for id in [int(p["who"]), int(p.get("on_mark", -1))]:
						if id < 0:
							continue
						var man: Dictionary = tokens[id]
						if man.has("move") or (man["vel"] as Vector2).length() > 0.05 or (man["pos"] as Vector2).distance_to(man["goal"]) > MatchMotion.ARRIVE_STOP:
							p.erase("still")
							return false
					if not p.has("still"):
						p["still"] = _pt
					if _pt - float(p["still"]) < SNAP_STILL:
						return false
			elif p.has("snap_at") and _pt >= SNAP_SET:
				MatchMotion.set_goal(tokens[int(p["who"])], p["snap_at"], 0.8, true)
			return _pt >= float(p.get("dur", 0.0))
		"flight":
			if p.has("turn_h"):
				_run_onto(p)
			return _pt >= float(p["dur"])
		"bounce", "throwup":
			_ruck_run_in(p)
			return _pt >= float(p.get("dur", 0.0))
		"celebrate":
			if p.get("_down_wait", false):
				if _down_if_still() or _pt >= float(p.get("dur", 0.0)) + DOWN_WAIT_MAX:
					_put_down()
					p.erase("_down_wait")
				else:
					return false
			# Never away to the kick-in with the shot still in the air, nor as it comes down (24 Dec 2026).
			if coming_down():
				p["_down_at"] = _pt
			return _pt >= maxf(float(p.get("dur", 0.0)), float(p.get("_down_at", -SHOT_SEEN)) + SHOT_SEEN)
		"wait":
			if p.has("scoop"):
				_scrap_in(p, int(p["scoop"]))
			return _pt >= float(p.get("dur", 0.0))
		"fumble":
			# Off a man's hands it is a loose ball like any other: the men nearest it go at it flat
			# out, the man who fumbled it too (seed 31: he walked on beside it, and a man who dropped
			# a mark stood still as it rolled off him).
			if str(ball["mode"]) in ["dead", "loose"] and int(ball["holder"]) < 0:
				# The man who knocked it is out of it only while he is down for it or running out of
				# his knock; then he is after it again with the rest (seed 42, 1395 s: the scrap's last
				# knocker pulled up 1.2 m from it and stood watching it).
				var out := int(p.get("_kid", -1))
				if not p.has("_kt") and _pt >= float(p.get("_kout", INF)):
					out = -1
				_scrap_in(p, out)
				if not p.has("_held"):
					# With no spot from MatchSim the man it has gather it next comes in at the pace
					# he takes it on the run at, as below, not flat out on a line past it with the
					# rest: the ball rolled into one such line and he ran over it at 6.7 m/s (suite
					# match, 1353 s), too fast for his gather to start.
					var gk := _next_real(int(_beat.get("k", -1)))
					var g := _actor_id(events[gk]) if gk >= 0 else -1
					if g >= 0 and g != out and GATHERS.has(str((events[gk] as Dictionary).get("kind", ""))) \
							and _on_feet(g):
						_ease_near(g, _pace_in(g))
						_busy[g] = true
			if p.has("_held") and str(ball["mode"]) == "loose" and _pt < FUMBLE_HOLD_MAX:
				if _knock_step(p):
					return false
				var nk0 := _next_real(int(_beat.get("k", -1)))
				var w := _actor_id(events[nk0]) if nk0 >= 0 else -1
				if w >= 0 and GATHERS.has(str((events[nk0] as Dictionary).get("kind", ""))) and _on_feet(w):
					# The man MatchSim has gather it is on his way already, at the pace he takes it
					# on the run at, not flat out past it with the rest (seed 42: he came through at
					# 3.9 m/s as it stopped, too fast to go down for it, and ran over it); the
					# gather starts the moment he can go down for it.
					_scrap_in(p, w)
					_ease_near(w, _pace_in(w))
					_busy[w] = true
					if _scoop_pick(w) >= 0:
						return _pt >= float(p.get("dur", 0.0))
				# The play waits on the ball MatchSim knocked loose: a ball-up or throw-in once it has
				# stopped where MatchSim says; a gather once MatchSim's seconds loose are up but for
				# the scoop itself, and it has slowed to be taken on the run.
				var nk := _next_real(int(_beat.get("k", -1)))
				var stop := nk >= 0 and str((events[nk] as Dictionary).get("kind", "")) in ["ballup", "throwin"]
				var v := (ball.get("vel", Vector2.ZERO) as Vector2).length()
				if stop and _ball_going():
					return false
				if not stop and (v > SCOOP_ROLL or _pt < float(p["_held"]) - SCOOP_S):
					return false
			return _pt >= float(p.get("dur", 0.0))
		_:
			return _pt >= float(p.get("dur", 0.0))


## Releases the beat's event: applies a sub or a switch, sets the actor, logs the ball's arrival,
## starts a score's flash, counts it emitted and adds it to _out.
func _emit(p: Dictionary) -> void:
	var k := int(_beat["k"])
	var ev: Dictionary = events[k]
	var kind := str(ev.get("kind", ""))
	if kind == "sub":
		_sub(ev)
	elif kind == "switch":
		_switch(ev)
	var a := _actor_id(ev)
	if a >= 0 and not META.has(kind):
		actor = a
	if p.get("log", false):
		_log_arrival(k)
	var fl := str(p.get("flash", ""))
	if fl != "":
		flash = {"pos": ball["pos"], "left": 0.9, "goal": fl == "goal"}
	# Anything drawn before this in the same beat was the lead-up.
	emitted = k + 1
	_out.append(ev)


## Point on the oval boundary for longitudinal field position x. Keep a
## stable side of the ground when play is already near one boundary; otherwise
## choose one from the presentation RNG (replay deterministic, simulation-free).
func _boundary_point(x: float, source_y: float) -> Vector2:
	var side := signf(source_y)
	if absf(source_y) < 2.0:
		side = -1.0 if _rng.randf() < 0.5 else 1.0
	if not MatchMotion.shaped():
		var nx := clampf(x / MatchMotion.HALF_LEN, -1.0, 1.0)
		var y := MatchMotion.HALF_WID * sqrt(maxf(0.0, 1.0 - nx * nx))
		return Vector2(x, side * y * 0.985)
	# A traced line: on it at x, the same 1.5 % in from it as on the ellipse.
	return Vector2(x, side * MatchMotion.edge_y(x, side) * 0.985)


## Records where the ball is against the event's wanted x in arrivals (at most 4000 kept).
func _log_arrival(k: int) -> void:
	var ev: Dictionary = events[k]
	var kind := str(ev.get("kind", ""))
	var want := MatchMotion.gx(float(ev.get("fp", 0.0)))
	if kind == "goal" or kind == "behind":
		want = MatchMotion.GOAL_X * _dir(int(ev.get("side", 0)))
	elif (ev.has("band") or _short_set_shot(k)) and _locs.has(k):
		# A set-shot mark stands on its band's spot (T2.24), and a set shot
		# that falls short drops in front of goal from there, not at the logged fp.
		want = (_locs[k] as Vector2).x
	else:
		# The disposal off a set-shot mark (a pass from the pocket) goes from where the mark
		# stands, its band's spot, which the log gives the same fp as the mark.
		var pk := _prev_real(k)
		if pk >= 0 and (events[pk] as Dictionary).has("band") and _locs.has(pk) \
				and is_equal_approx(float((events[pk] as Dictionary).get("fp", 0.0)), float(ev.get("fp", 0.0))) \
				and int((events[pk] as Dictionary).get("side", -1)) == int(ev.get("side", -2)):
			want = (_locs[pk] as Vector2).x
	if arrivals.size() >= 4000:
		arrivals.pop_front()
	arrivals.append({"idx": k, "kind": kind, "pos": ball["pos"], "want_x": want})


## Starting beat k: a man hurt within HURT_LOOK events whose part in the play is over goes
## down now. Not before a break (he goes off at it with everyone), not one who plays on hurt (no
## replacement: the log's "on" is empty) or is off the ground already (hurt on the bench).
func _plan_hurt(k: int) -> void:
	for i in range(k, mini(events.size(), k + HURT_LOOK)):
		var ev: Dictionary = events[i]
		var kind := str(ev.get("kind", ""))
		if kind == "quarter" or kind == "final":
			return
		if kind != "injury" or str(ev.get("on", "")) == "":
			continue
		var pid := str(ev.get("player_id", ""))
		var id := _token_by_pid(pid)
		if id < 0 or hurt.has(id) or not _on_feet(id):
			continue
		var busy := false
		for j in range(k, i):
			if _names(events[j], pid):
				busy = true
				break
		# ...nor while the beat now running has him (the ball in his hands, his lead).
		if busy or _busy.has(id) or int(ball.get("holder", -1)) == id or _lead.has(id):
			continue
		var t: Dictionary = tokens[id]
		var ikind := _injury_kind(i)
		hurt[id] = {"pid": pid, "kind": ikind, "weeks": _injury_weeks(i), "t0": time,
				"at": t["pos"], "k": i, "side": int(t["side"]),
				"down": maxf(down_s(ikind), trainers_eta(t["pos"]) + float(ATTEND.get(ikind, ATTEND_DEFAULT)))
						if waits_for_trainers(ikind) else down_s(ikind)}
		hurt[id]["v0"] = t["vel"]
		t["vel"] = Vector2.ZERO


## Whether event ev has the man with id pid in the play (any player field of it).
static func _names(ev: Dictionary, pid: String) -> bool:
	if str(ev.get("kind", "")) in META:
		return false
	for key in ev:
		var v = ev[key]
		if v is String and v == pid and (str(key) == "player_id" or str(key).ends_with("_id")):
			return true
		if v is Dictionary and str(key) == "duel" and pid in (v as Dictionary).values():
			return true
	return false


## The result's injury records (its "injuries"), set in setup.
var injuries: Array = []


## Event i's injury kind: the log's own record of it (result "injuries", by man and minute) when
## the director has it, else "".
func _injury_kind(i: int) -> String:
	var r := _injury_rec(i)
	return str(r.get("kind", ""))


## Event i's injury weeks: the log's own record of it (result "injuries", by man and minute) when
## the director has it, else 0.
func _injury_weeks(i: int) -> int:
	return int(_injury_rec(i).get("weeks", 0))


## The result's injury record for event i's player and minute; empty when none.
func _injury_rec(i: int) -> Dictionary:
	var ev: Dictionary = events[i]
	for r in injuries:
		if str(r.get("id", "")) == str(ev.get("player_id", "")) and int(r.get("min", -1)) == int(ev.get("min", -2)):
			return r
	return {}


## Whether a man hurt this way stays down until his trainers have reached him and seen to him.
## A strain does not (real AFL broadcasts: he is back up within a few seconds and a trainer meets
## him on his walk to the bench).
static func waits_for_trainers(kind: String) -> bool:
	return not kind in STRAINS


## Injuries the match engine logs that are muscle strains (MatchSim's injury kinds).
const STRAINS := ["hamstring", "calf", "quad", "groin", "hand"]


## Director seconds a man with this injury is down before he walks; DOWN_DEFAULT for a kind
## not in DOWN_S.
static func down_s(kind: String) -> float:
	return float(DOWN_S.get(kind, DOWN_DEFAULT))


## Seconds the trainers take to see a man go down before they run (see trainers_eta).
const TRAINER_REACT := 1.2
## The trainers' running pace (m/s).
const TRAINER_RUN := 6.0
static var _arcs: Array = []
static var _arcs_for := Vector2.ZERO


## Director seconds until the second of a hurt man's two trainers reaches him at `at`: they wait
## where the 50-metre arcs meet the boundary (Oval3DCrewMotion.arc_spot, AFL Regulation
## 12.2(g)(iv)), see him go down (TRAINER_REACT), and run (TRAINER_RUN).
static func trainers_eta(at: Vector2) -> float:
	var field := Vector2(MatchMotion.HALF_LEN, MatchMotion.HALF_WID)
	if _arcs.is_empty() or _arcs_for != field:
		_arcs = []
		for end in [-1.0, 1.0]:
			for wing in [-1.0, 1.0]:
				_arcs.append(Oval3DCrewMotion.arc_spot(end, wing))
		_arcs_for = field
	var ds := []
	for a in _arcs:
		ds.append((a as Vector2).distance_to(at))
	ds.sort()
	return TRAINER_REACT + float(ds[1]) / TRAINER_RUN


## The pace a hurt man walks off at (m/s), by injury kind; HURT_WALK_DEFAULT for any other.
static func walk_pace(kind: String) -> float:
	return float(HURT_WALK.get(kind, HURT_WALK_DEFAULT))


## A hurt man: down where he went down for down_s, then walking at his pace to the interchange
## gate, where he waits for his replacement (_sub). Nothing else moves him.
func _hurt_step(t: Dictionary, h: float) -> void:
	var r: Dictionary = hurt[int(t["id"])]
	t["vel"] = Vector2.ZERO
	var e := time - float(r["t0"])
	if e < PULL_UP:
		# He was running: he pulls up (or goes down) over his next strides, never stops dead.
		var v: Vector2 = (r.get("v0", Vector2.ZERO) as Vector2) * (1.0 - e / PULL_UP)
		t["pos"] = MatchMotion.clamp_to_oval((t["pos"] as Vector2) + v * h, 1.0)
		return
	if e < float(r["down"]):
		return
	r["to"] = gate
	var way: Vector2 = gate - (t["pos"] as Vector2)
	var step := walk_pace(str(r["kind"])) * h
	if way.length() <= step:
		t["pos"] = gate
		return
	t["vel"] = way.normalized() * walk_pace(str(r["kind"]))
	t["pos"] = (t["pos"] as Vector2) + way.normalized() * step


## An interchange: the man coming on takes the slot, with his number, name and pid; the bench
## places swap and the match-ups are assigned again.
func _sub(ev: Dictionary) -> void:
	var side := int(ev.get("side", -1))
	if side < 0 or side > 1:
		return
	var ids: Dictionary = _ids[side]
	var off := int(ev.get("off_num", -1))
	if not ids.has(off):
		return
	var id: int = ids[off]
	ids.erase(off)
	var t: Dictionary = tokens[id]
	# A hurt man's replacement: the slot is his from here (the 3D oval walks the hurt man the
	# rest of the way off).
	if hurt.has(id):
		hurt.erase(id)
		t["vel"] = Vector2.ZERO
		MatchMotion.set_goal(t, t["pos"], 0.5)
	# The man coming off takes the bench place of the man coming on.
	var sitting: Array = bench[side]
	for b in range(sitting.size()):
		if int(sitting[b]["num"]) == int(ev.get("num", -1)):
			sitting[b] = {"num": int(t["num"]), "pid": str(t.get("pid", "")), "name": str(t.get("name", ""))}
			break
	t["num"] = int(ev.get("num", t["num"]))
	t["name"] = str(ev.get("name", t["name"]))
	# The player on takes the ring and the name with the slot.
	var on_id := str(ev.get("player_id", ""))
	if on_id != "":
		t["pid"] = on_id
		t["surname"] = _surname(on_id, str(t["name"]))
	ids[int(t["num"])] = id
	_assign()


## A positional switch (MatchSim._pillar_switch): the two men trade spots. Each keeps his
## own figure, number and habits and runs to his new line; the spots (role, slot, home
## base and the slot's direct opponent) change hands.
func _switch(ev: Dictionary) -> void:
	var side := int(ev.get("side", -1))
	if side < 0 or side > 1:
		return
	var ids: Dictionary = _ids[side]
	var a_num := int(ev.get("num", -1))
	var b_num := int(ev.get("other_num", -1))
	if not ids.has(a_num) or not ids.has(b_num):
		return
	var ta: Dictionary = tokens[int(ids[a_num])]
	var tb: Dictionary = tokens[int(ids[b_num])]
	for key in ["role", "slot", "base", "slot_match"]:
		var keep = ta.get(key)
		ta[key] = tb.get(key)
		tb[key] = keep
	# The men opposite the two slots now face the man in them.
	for t in [ta, tb]:
		var o := int(t.get("slot_match", -1))
		if o >= 0:
			tokens[o]["slot_match"] = int(t["id"])
	_assign()


# ---------------------------------------------------------------------------
# Ball
# ---------------------------------------------------------------------------
## m/s a dead ball goes back to the centre after a goal (under the replay, never on the picture).
const CARRY_SPEED := 32.0
## m/s a ball tossed back to a ball-up's spot by the man who had it: a lob, not a throw (it went
## at the centre's 32 m/s, 3 m in a frame, bug bash 2026-11-23).
const TOSS_SPEED := 8.0


## Sets the ball in flight from `from` to `to`, `h0` and `h1` up, in `dur` director seconds (at least 0.05), turning at
## `turning` rad/s; a `kicked` one with the air holding it back. Nobody taking it there, it goes on: it falls, bounces and rolls.
func _ball_flight(from: Vector2, to: Vector2, h0: float, h1: float, dur: float, turning := Vector3.ZERO, kicked := false,
		axis := BrainBall.STRAIGHT_UP) -> void:
	dur = maxf(0.05, dur)
	_ball_flies(BallPath.flown(from, h0, to, h1, dur, turning, axis, kicked), from, to, dur)


## The ball goes `path`'s way from `from`: in flight until `dur`, when it is at `to`, loose from there.
func _ball_flies(path: BallPath, from: Vector2, to: Vector2, dur: float) -> void:
	ball["mode"] = "flight"
	ball["holder"] = -1
	ball["hand_to"] = -1   # who a handball is to
	ball["path"] = path
	ball["from"] = from
	ball["to"] = to
	ball["h0"] = path.at(0.0).z
	ball["h1"] = path.at(dur).z
	# How far over the straight line between them it rises, half way.
	ball["apex"] = path.at(dur * 0.5).z - 0.5 * (float(ball["h0"]) + float(ball["h1"]))
	ball["dur"] = dur
	ball["t"] = 0.0


## A kick leaves the boot in phase `p`, from `from` (`h0` up) for `to`, taking `dur` if it goes low: how high it goes
## is how the man, the men round him and the men where it comes down make it (director, 24 Dec 2026):
## - to a man leading it is low and fast, and held up only for as long as he needs to get there;
## - over a man in its way, when the play has it reach his mate behind him;
## - to a pack, "how good a kick": one with the leg for it floats it when it suits the tall it is for and drives it when
##   it does not; one who can only just get it there can only float it;
## - with a tackler already on him and nobody free it is scrubbed along the ground; with room, a full swing, high.
## No kick leaves harder than his Kicking carries it (MatchSim.kick_range). Taken by nobody it lands short of `to`, and
## bounces and rolls there.
func _kick_goes(p: Dictionary, from: Vector2, to: Vector2, h0: float, dur: float, recv: int) -> void:
	var who := int(ball["holder"]) if str(ball["mode"]) == "held" else -1
	var d := from.distance_to(to)
	if d < 0.5:
		_ball_flight(from, to, h0, float(p.get("h1", 1.0)), dur)
		return
	var which := _kick_no()
	var leaves := BallPath.drop_punt(to - from, which)
	var axis := leaves[0]
	var spin := leaves[1]
	var leg := _leg(who)
	if p.has("shot"):
		if p.get("snapped", false):
			axis = BrainBall.STRAIGHT_UP
			spin = BallPath.snapped_spin(to - from, _snap_foot(who) < 0.0)
		var shot := BallPath.shot(from, h0, to, d + BallPath.shot_past(from, to), _reach_m(who), SHOT_UP, spin, axis)
		_ball_flies(shot, from, to, shot.when(d))
		return
	if who < 0 or p.has("bomb"):
		# (A bomb to the goal square keeps its height: director 2026-12-04, "Keep heights, real time".)
		if recv < 0 and str(p.get("mode", "")) == "stoppage":
			_kick_short(which, from, to, h0, func(x: float) -> float: return BallPath.low_secs(x))
		else:
			_ball_flight(from, to, h0, float(p.get("h1", 1.0)), dur, spin, true, axis)
		return
	dur = maxf(dur, BallPath.drive_secs(d, leg))
	var longest := maxf(dur, BallPath.up_secs(d, FLOAT_MOST, leg))
	var side := int(tokens[who]["side"])
	var pack := _pack_at(to, side, recv)
	if p.get("contest", false) or pack:
		var ours := recv >= 0 and int(tokens[recv]["side"]) == side
		if not ours and _nearest_foe(who) <= CHASE_REACH:
			_kick_short(which, from, to, h0, func(x: float) -> float: return BallPath.up_secs(x, SCRUB_UP))
			return
		if ours or recv < 0 or not pack:
			dur = maxf(dur, BallPath.up_secs(d, FLOAT_UP, leg))
	elif recv >= 0:
		dur = _over_secs(from, to, h0, float(p.get("h1", 1.0)), dur, longest, side)
	if recv >= 0:
		var there := MatchMotion.eta(tokens[recv], to) * 0.9
		if p.get("adapt", false):
			dur = clampf(there, dur, longest)
		if there > dur + CATCH_LATE:
			_kick_short(which, from, to, h0, func(x: float) -> float: return BallPath.up_secs(x, FLOAT_MOST, leg))
			return
	elif str(p.get("mode", "")) == "stoppage":
		_kick_short(which, from, to, h0, func(x: float) -> float: return maxf(BallPath.low_secs(x), BallPath.drive_secs(x, leg)))
		return
	_ball_flight(from, to, h0, float(p.get("h1", 1.0)), dur, spin, true, axis)
	if recv >= 0 and str(_beat.get("kind", "")) == "mark" and float(p.get("h1", 1.0)) > MARK_CHEST \
			and not p.get("turn", false) and not _overhead(p, float(ball["apex"])):
		# Low, he takes it on his chest: it comes in there, not over his head (aimed up there it was pulled down a
		# metre into his hands in the last three pictures, 24 Dec 2026).
		_ball_flight(from, to, h0, MARK_CHEST, dur, spin, true, axis)


## Which drop punt the kick on now is (BallPath.drop_punt): the same one every time this match is watched, another in any other match.
func _kick_no() -> int:
	return hash("%s|kick|%d" % [_fixture, int(_beat.get("k", -1))])


## Kick `which` (BallPath.drop_punt), for nobody to take: it lands short of `rest` and goes on along the grass to stop there. In flight until it lands.
func _kick_short(which: int, from: Vector2, rest: Vector2, h0: float, secs_for: Callable) -> void:
	var path := BallPath.short(from, h0, rest, secs_for, which)
	_ball_flies(path, from, path.spot(path.lands()), path.lands())


## The furthest man `who` kicks it (m): as far as his Kicking does (INF for nobody's kick).
func _reach_m(who: int) -> float:
	var pl = GameDB.player_by_id(str(tokens[who].get("pid", ""))) if who >= 0 else null
	return MatchSim.kick_range(pl) if pl is Dictionary else INF


## The hardest he kicks it, m/s: what carries it that far.
func _leg(who: int) -> float:
	return BallPath.leg(_reach_m(who))


## How far off the nearest of the other side is to man `who` (m).
func _nearest_foe(who: int) -> float:
	var near := INF
	for t in tokens:
		if int(t["side"]) != int(tokens[who]["side"]) and _on_feet(int(t["id"])):
			near = minf(near, (t["pos"] as Vector2).distance_to(tokens[who]["pos"]))
	return near


## True when a kick of `side`'s to `recv` comes down in a pack at `at` (PACK_MEN).
func _pack_at(at: Vector2, side: int, recv: int) -> bool:
	var men := 0
	var foes := 0
	for t in tokens:
		if int(t["id"]) != recv and (t["pos"] as Vector2).distance_to(at) <= PACK_NEAR:
			men += 1
			foes += int(int(t["side"]) != side)
	return men >= PACK_MEN and foes > 0


## Seconds a kick takes that goes over the hands of any of the other side standing in its way: the lowest that does,
## `dur` where nobody is and `longest` where nothing lower clears them.
func _over_secs(from: Vector2, to: Vector2, h0: float, h1: float, dur: float, longest: float, side: int) -> float:
	var way := (to - from).normalized()
	var far := from.distance_to(to)
	var men := []
	for t in tokens:
		var off := (t["pos"] as Vector2) - from
		if int(t["side"]) != side and _on_feet(int(t["id"])) and absf(way.cross(off)) <= IN_THE_WAY \
				and off.dot(way) > IN_THE_WAY and off.dot(way) < far - IN_THE_WAY:
			men.append(off.dot(way))
	if men.is_empty():
		return dur
	for n in 6:
		var secs := lerpf(dur, longest, float(n) / 5.0)
		var path := BallPath.flown(from, h0, to, h1, secs)
		if men.all(func(m): return path.at(path.when(m)).z > HANDS_UP):
			return secs
	return longest


## Carries the ball toward `to` at a speed; within 0.5 m it is put there, dead.
func _ball_carry(to: Vector2, speed := CARRY_SPEED) -> void:
	ball["speed"] = speed
	if (ball["pos"] as Vector2).distance_to(to) < 0.5:
		ball["pos"] = to
		ball["mode"] = "dead"
		ball["holder"] = -1
		return
	ball["mode"] = "carry"
	ball["holder"] = -1
	ball["to"] = to


## A ball-up is a dead ball: a player still holding it (the free kick just
## paid) gives it back to the umpire's spot instead of walking off with it.
## The ball travels from his hand to the spot (_ball_carry, a short toss of up
## to about 3 m) rather than jumping there in one frame.
func _drop_held(at: Vector2) -> void:
	if str(ball["mode"]) != "held":
		return
	_ball_carry(at, TOSS_SPEED)


## The man holding it puts it down (a rushed behind, once he pulls up after the call). It
## lies on the turf ("down") until someone picks it up: the 3D draws it there, not in the hands
## of whoever is within a metre of it, and lets it fall from his hands as he lets go.
func _put_down() -> void:
	if str(ball["mode"]) != "held":
		return
	var t: Dictionary = tokens[int(ball["holder"])]
	var v: Vector2 = t["vel"]
	if v.length() > 0.05:
		# Half a metre in front of him, where his hands let it go.
		ball["pos"] = (t["pos"] as Vector2) + v.normalized() * DOWN_AHEAD
	ball["mode"] = "dead"
	ball["holder"] = -1
	ball["down"] = true


## Puts the ball down now if the man holding it has all but stopped (true), else leaves it in
## his hands (false). True when nobody holds it.
func _down_if_still() -> bool:
	if str(ball["mode"]) != "held":
		return true
	if ((tokens[int(ball["holder"])]["vel"]) as Vector2).length() > DOWN_SPEED:
		return false
	_put_down()
	return true


## Moves the ball one step by its mode.
func _update_ball(h: float) -> void:
	if str(ball["mode"]) != "dead":
		ball.erase("down")
	match str(ball["mode"]):
		"held":
			var t: Dictionary = tokens[int(ball["holder"])]
			var v: Vector2 = t["vel"]
			var off := v.normalized() * 0.6 if v.length() > 0.5 else Vector2.ZERO
			ball["pos"] = (t["pos"] as Vector2) + off
			ball["h"] = 1.0
		"flight":
			_ball_on(h)
			# (A step past it: the play hears of it a step after the ball is there, and it may be in his hands by then.)
			if float(ball["t"]) >= float(ball["dur"]) + h and h > 0.0:
				ball["mode"] = "loose"
		"carry":
			var to: Vector2 = ball["to"]
			var pos: Vector2 = ball["pos"]
			var step := float(ball.get("speed", CARRY_SPEED)) * h
			if pos.distance_to(to) <= step:
				ball["pos"] = to
				ball["mode"] = "dead"
			else:
				ball["pos"] = pos + (to - pos).normalized() * step
			ball["h"] = 1.2
		"loose":
			_ball_on(h)
		_:
			ball["h"] = maxf(0.0, float(ball["h"]) - 7.0 * h)


## The ball `h` seconds further along its path.
func _ball_on(h: float) -> void:
	var path: BallPath = ball["path"]
	ball["t"] = float(ball["t"]) + h
	var at := path.at(float(ball["t"]))
	ball["pos"] = Vector2(at.x, at.y)
	ball["h"] = at.z
	ball["vel"] = path.pace(float(ball["t"]))


# ---------------------------------------------------------------------------
# Who is on whom (ARD-M8-003 tactical timeline)
# ---------------------------------------------------------------------------
## A live match's timeline grows each quarter; MatchScene hands it over with
## the new events.
func set_timeline(timeline: Array) -> void:
	_timeline = timeline


## Bring in every recorded call that applies by event `k`.
func _apply_timeline(k: int) -> void:
	var changed := false
	while _tl_i < _timeline.size() and int((_timeline[_tl_i] as Dictionary).get("at", 0)) <= k:
		var e: Dictionary = _timeline[_tl_i]
		_tac[int(e.get("side", 0))] = e
		_tl_i += 1
		changed = true
	if changed:
		_assign()


## Who plays on whom, from the match's own calls where it recorded them: the
## named match-ups, the tagger on his man, the loose defender off his, and the
## forward sent to make him accountable. Slot pairs fill in the rest, and
## the back line is then fitted to the forwards it faces (_fit_defence).
func _assign() -> void:
	var by_pid := {}
	for t in tokens:
		by_pid[str(t["pid"])] = int(t["id"])
		t["match"] = int(t.get("slot_match", -1))
		t["loose"] = false
		t["tagging"] = false
		t["duel"] = false
		t["chasing"] = -1
	# Pairs the match recorded (its duels, the tag) and the loose men: the
	# back line's fitting leaves these alone. A match-up shows while its
	# defender stands in the back line and its forward up forward; one
	# rotated into another line plays there until he is back.
	var held := {}
	for side in range(2):
		var e: Dictionary = _tac[side]
		var duels: Dictionary = e.get("duels", {})
		for fid in duels:
			var f := int(by_pid.get(str(fid), -1))
			var d := int(by_pid.get(str(duels[fid]), -1))
			if f >= 0 and d >= 0 and str(tokens[d]["role"]) == "DEF" and str(tokens[f]["role"]) == "FWD":
				_pair(d, f)
				tokens[d]["duel"] = true
				held[f] = true
				held[d] = true
	for side in range(2):
		var e: Dictionary = _tac[side]
		var tagger := int(by_pid.get(str(e.get("tagger", "")), -1))
		var target := int(by_pid.get(str(e.get("tag", "")), -1))
		if tagger >= 0 and target >= 0:
			_pair(tagger, target)
			tokens[tagger]["tagging"] = true
			held[tagger] = true
			held[target] = true
		var loose := int(by_pid.get(str(e.get("loose", "")), -1))
		if loose >= 0:
			_unpair(loose)
			tokens[loose]["loose"] = true
			held[loose] = true
	_fit_defence(held)
	# A forward sent to the other side's loose man: the forward left without
	# a direct opponent goes with him.
	for side in range(2):
		if not bool((_tac[side] as Dictionary).get("accountable", false)):
			continue
		var their_loose := int(by_pid.get(str((_tac[1 - side] as Dictionary).get("loose", "")), -1))
		if their_loose < 0:
			continue
		for t in tokens:
			if int(t["side"]) == side and str(t["role"]) == "FWD" and int(t["match"]) < 0:
				t["chasing"] = their_loose
				break


## The back line against the forwards it faces, after the recorded pairs:
## a player in a back slot minds a forward only when he is a defender by
## trade (a forward or a midfielder rotated into a back pocket plays the space
## and the ball). A defender keeps the forward his slot faces; a forward left
## without one is picked up by a free defender, the tallest free defender on
## the tallest such forward. A forward still left over has no direct
## opponent. `held`: token ids to leave.
func _fit_defence(held: Dictionary) -> void:
	for side in range(2):
		var fwds := []
		var defs := []
		var kept := {}
		for t in tokens:
			var id := int(t["id"])
			if held.has(id) or int(t["side"]) != side or str(t["role"]) != "DEF":
				continue
			var o := int(t["match"])
			var minds := o >= 0 and str(tokens[o]["role"]) == "FWD" and not held.has(o)
			if bool(_who(str(t["pid"]))["def"]):
				if minds:
					kept[o] = true
				else:
					defs.append(t)
			elif minds:
				_unpair(id)
		for t in tokens:
			var id := int(t["id"])
			if int(t["side"]) == side or str(t["role"]) != "FWD" or held.has(id) or kept.has(id):
				continue
			var o := int(t["match"])
			if o >= 0 and str(tokens[o]["role"]) == "DEF":
				_unpair(id)
			if int(t["match"]) < 0:
				fwds.append(t)
		var taller := func(a, b):
			var ha := float(_who(str(a["pid"]))["h"])
			var hb := float(_who(str(b["pid"]))["h"])
			if ha != hb:
				return ha > hb
			return int(a["id"]) < int(b["id"])
		fwds.sort_custom(taller)
		defs.sort_custom(taller)
		for i in range(mini(fwds.size(), defs.size())):
			_pair(int(defs[i]["id"]), int(fwds[i]["id"]))


## A player's trade and size for the back line's fitting: a defender when his
## own position (the result's list_role, else his record) or a second or
## learned one is in the back line.
func _who(pid: String) -> Dictionary:
	if not _trade.has(pid):
		_trade[pid] = _trade_of(pid, "")
	return _trade[pid]


## Player pid's trade for the match-ups: {def, h}. def when his role (list_role, else his own) or a
## second position is DEF; h is his height in cm.
static func _trade_of(pid: String, list_role: String) -> Dictionary:
	var pl = GameDB.player_by_id(pid)
	var rec: Dictionary = pl if pl is Dictionary else {}
	var own := list_role if list_role != "" else str(rec.get("role", ""))
	var def := own == "DEF"
	if not def and not rec.is_empty():
		def = Ratings.second_positions(rec).has("DEF")
	return {"def": def, "h": float(rec.get("height_cm", 0.0))}


## ARD-M8-003, persistent identity for important live roles (the director,
## 2026-10-06: "Build it"): the players whose job the match recorded keep
## their names on the oval while the job is on - the tagger and his man, each
## side's loose defender, and the forward sent to him. Only those few, never
## the 36. Token ids, in a stable order.
func role_labels() -> Array:
	var out := []
	for t in tokens:
		var id := int(t["id"])
		var tagged := false
		var o := int(t.get("match", -1))
		if o >= 0 and bool(tokens[o].get("tagging", false)):
			tagged = true
		if bool(t.get("tagging", false)) or tagged or bool(t.get("loose", false)) 				or int(t.get("chasing", -1)) >= 0:
			out.append(id)
	return out


## Clears token a's direct opponent, and a from that opponent when they were paired.
func _unpair(a: int) -> void:
	var o := int(tokens[a]["match"])
	if o >= 0 and int(tokens[o]["match"]) == a:
		tokens[o]["match"] = -1
	tokens[a]["match"] = -1


## Makes tokens a and b each other's direct opponent, after unpairing both.
func _pair(a: int, b: int) -> void:
	_unpair(a)
	_unpair(b)
	tokens[a]["match"] = b
	tokens[b]["match"] = a


# ---------------------------------------------------------------------------
# Structure
# ---------------------------------------------------------------------------
## Sets each side's structure spots (the side in possession first) and goals, with the crash,
## the lanes, the contest, the tag and the surge, at the pace of the side's calls.
func _refresh_structure() -> void:
	if tokens.is_empty():
		return
	var ball_p := _struct_ball
	var crash := _stoppage_on()
	var bk := str(_beat.get("kind", ""))
	_shape_state = "stp" if bk == "ballup" or bk == "throwin" else ("con" if str(ball.get("mode", "")) == "loose" else "")
	# The side in possession first, so the other side can mark up on them.
	for side in [_poss, 1 - _poss]:
		var spots := {}
		for t in tokens:
			if int(t["side"]) == side and not _busy.has(int(t["id"])) and not hurt.has(int(t["id"])):
				spots[int(t["id"])] = _structure_spot(t, ball_p, _poss)
		_structure_limits(side, spots, ball_p, crash)
		for id in spots:
			var t: Dictionary = tokens[id]
			var g: Vector2 = spots[id]
			var d := (t["pos"] as Vector2).distance_to(g)
			var u := minf(clampf(d / 45.0, 0.1, 0.6) * _call_pace(side),
					1.0 if _burst_on(side, "surge") else CALL_PACE_TOP)
			var crashing: bool = crash and CONTEST_CRASH.has(str(t["slot"])) and _crashes(side)
			if crashing:
				# Crashing a stoppage is a sprint: the wings from the moment it
				# is called, both half-lines a beat after them, so they do not
				# arrive as one block.
				var first := not bool(t.get("crashing", false))
				t["crashing"] = true
				var wing := str(t["slot"]).begins_with("W")
				if first and not wing:
					_crash_late(t, g)
				elif not wing and float(t["react_left"]) > 0.0:
					t["pending"] = MatchMotion.clamp_to_oval(g, 2.0)
				else:
					MatchMotion.set_goal(t, g, 1.0, true)
				continue
			t["crashing"] = false
			if side == _poss and _plan_of(side) == "attacking" and d > LANE_SPACE * 0.5:
				u = maxf(u, CORRIDOR_INTO)   # into the lanes smartly when the ball is won
			if _plan_of(side) == "contest" and not crash and (str(t["role"]) in ["MID", "RUCK"] or (_shadow[side] as Array).has(id)):
				u = maxf(u, CONTEST_HUNT)   # Win Contest: the ring hunts the ball
			if (bool(t.get("tagging", false)) or (side != _poss and bool(t.get("duel", false)))) and int(t["match"]) >= 0:
				u = 1.0   # a tag or a set match-up keeps up with his man at a run (row 201 gaps 9-10: 9 and 18 m off him)
			if _ring_at.is_finite() and (t["pos"] as Vector2).distance_to(_ring_at) < CONTEST_KEEP:
				u = 1.0   # out of the way of the pack's ring, smartly
			# Throw numbers at it: the engine's legs go 1.3 times as fast
			# (MatchSim movement pace), so the run past the ball does too, up
			# to a sprint (MatchMotion.SPRINT).
			var surging: bool = side == _poss and _burst_on(side, "surge")
			if surging:
				t["reset"] = SURGE_LEGS
				if str(t["role"]) in ["MID", "RUCK"] or SURGE_RUNNERS.has(str(t["slot"])):
					u = 1.0   # ...and the men running past it go flat out
			elif float(t.get("reset", 1.0)) == SURGE_LEGS:
				t["reset"] = 1.0
			MatchMotion.set_goal(t, g, u)


## A goal kept clear of a Win Contest pack's ring while it is set: anyone the
## play sends near the ball stops CONTEST_KEEP off it.
func _clear_of_pack(g: Vector2) -> Vector2:
	if not _ring_at.is_finite():
		return g
	var out := g - _ring_at
	if out.length() >= CONTEST_KEEP:
		return g
	return _ring_at + (out.normalized() if out.length() > 0.01 else Vector2.UP) * CONTEST_KEEP


## A half-line crashing a Win Contest stoppage: he goes CONTEST_STAGGER after
## the wings, flat out.
func _crash_late(t: Dictionary, g: Vector2) -> void:
	g = MatchMotion.clamp_to_oval(g, 2.0)
	t["pending"] = g
	t["pending_urgency"] = 1.0
	t["react_left"] = maxf(float(t["react_left"]), CONTEST_STAGGER)


## Limits every shape keeps, whatever the call (the motion critic, 2026-10-18):
## in possession each line keeps LINE_WIDTH_MIN of spread across the ground; no
## two of a side's spots pile up (they part front to back, SPOT_GAP apart); at a
## Win Contest stoppage nobody but the pack stands inside CONTEST_KEEP of the
## ball; and every spot stays STRUCT_MARGIN inside the boundary and out of the
## pockets, clear of the bench's tab on a phone. `spots` is id -> spot, changed in place.
func _structure_limits(side: int, spots: Dictionary, ball_p: Vector2, crash: bool) -> void:
	for id in spots:
		spots[id] = _keep_in(spots[id])
	# No pile: two spots closer than SPOT_GAP part along the ground, the one
	# further up it going forward; a player the play is steering (a lead, the
	# ball's press and support) stands where he is and the spot gives way.
	var dir := _dir(side)
	# Attack Corridor: in its lanes, two in one lane stand a whole disc apart.
	var gap := LANE_SPACE if side == _poss and not crash and _plan_of(side) == "attacking" else SPOT_GAP
	var fixed := []
	for t in tokens:
		if int(t["side"]) == side and not spots.has(int(t["id"])):
			fixed.append(t["goal"])
	var ids2: Array = spots.keys()
	for pass_no in range(4):
		var moved := false
		for i in range(ids2.size()):
			var a: Vector2 = spots[ids2[i]]
			for j in range(i + 1, ids2.size()):
				var b: Vector2 = spots[ids2[j]]
				var dy := absf(b.y - a.y)
				if dy >= gap or absf(b.x - a.x) >= gap:
					continue
				var need := sqrt(gap * gap - dy * dy)
				var dx := (b.x - a.x) * dir
				if absf(dx) >= need:
					continue
				var fwd := 1.0 if dx > 0.0 or (dx == 0.0 and int(ids2[j]) > int(ids2[i])) else -1.0
				var half := (need - absf(dx)) * 0.5 * fwd * dir
				a.x -= half
				b.x += half
				spots[ids2[j]] = b
				moved = true
			for f in fixed:
				var dy2 := absf((f as Vector2).y - a.y)
				# Attack Corridor: a man on the run (a lead, the ball) in this very
				# lane gets two discs of room, so the lane never queues into a file.
				var room := gap * 2.0 if gap == LANE_SPACE and dy2 < 2.0 else gap
				if dy2 >= gap or absf((f as Vector2).x - a.x) >= room:
					continue
				var need2 := room if room > gap else sqrt(gap * gap - dy2 * dy2)
				var dx2 := (a.x - (f as Vector2).x) * dir
				if absf(dx2) < need2:
					a.x += (need2 - absf(dx2)) * (1.0 if dx2 >= 0.0 else -1.0) * dir
					moved = true
			spots[ids2[i]] = a
		if not moved:
			break
	for id in spots:
		var p: Vector2 = spots[id]
		if crash and (_crashes(side) or _crashes(1 - side)):
			var out := p - ball_p
			var here: Vector2 = (tokens[id]["pos"] as Vector2) - ball_p
			if here.length() < CONTEST_KEEP and here.length() > 0.01:
				# Inside the ring's ground: out the near way, never across the pack.
				out = here.normalized() * maxf(out.length(), CONTEST_KEEP) if out.dot(here) < 0.0 or out.length() < CONTEST_KEEP else out
			if out.length() < CONTEST_KEEP:
				p = ball_p + (out.normalized() if out.length() > 0.01 else Vector2(-dir, 0.0)) * CONTEST_KEEP
			else:
				p = ball_p + out
		spots[id] = _keep_in(p)
	if side != _poss or crash or _plan_of(side) == "attacking":
		return   # Attack Corridor keeps its lanes instead (_attack_lanes)
	# In possession each line keeps its width. Spread about the line's middle;
	# where the ground narrows toward an end and the boundary holds a spot in,
	# the line comes in toward the centre of the ground, where there is room.
	var lines := {"DEF": [], "MID": [], "FWD": []}
	for id in spots:
		var role := str(tokens[id]["role"])
		(lines["MID" if role == "RUCK" else (role if lines.has(role) else "MID")] as Array).append(id)
	for key in lines:
		var ids: Array = lines[key]
		if ids.size() < 3:
			continue
		for attempt in range(4):
			var mean := 0.0
			for id in ids:
				mean += (spots[id] as Vector2).y / float(ids.size())
			var sd := 0.0
			for id in ids:
				sd += pow((spots[id] as Vector2).y - mean, 2.0) / float(ids.size())
			sd = sqrt(sd)
			if sd >= LINE_WIDTH_MIN:
				break
			var centre := mean * (1.0 if attempt == 0 else 0.4)
			var base_sd := 0.0
			for id in ids:
				base_sd += pow((tokens[id]["base"] as Vector2).y, 2.0) / float(ids.size())
			base_sd = sqrt(base_sd)
			# A touch past the floor, so the boundary's last word still leaves it.
			var want := LINE_WIDTH_MIN * 1.02
			for id in ids:
				var p: Vector2 = spots[id]
				if sd > 1.0:
					p.y = centre + (p.y - mean) * want / sd
				elif base_sd > 0.5:
					p.y = centre + (tokens[id]["base"] as Vector2).y * want / base_sd
				spots[id] = _keep_in(p)


## A structure spot kept STRUCT_MARGIN inside the boundary line and out of the
## pockets (beyond POCKET_Y across, deeper than POCKET_X): a disc there would
## sit on the line or under the bench's tab on a phone.
static func _keep_in(p: Vector2) -> Vector2:
	p = MatchMotion.clamp_to_oval(p, STRUCT_MARGIN)
	var pocket := MatchMotion.gx(POCKET_X)
	if absf(p.y) > POCKET_Y and absf(p.x) > pocket:
		p.x = pocket * signf(p.x)
	return p


## Where a player stands when the ball is at `ball_p` and `poss` has it.
func _structure_spot(t: Dictionary, ball_p: Vector2, poss: int) -> Vector2:
	var side := int(t["side"])
	var dir := _dir(side)
	var bx := ball_p.x * dir
	var base: Vector2 = t["base"]
	var role := str(t["role"])
	var slot := str(t["slot"])
	var has := poss == side
	# Real team shape (row 201, rule 2.86): the side's centre follows the ball
	# up and down the ground, and its lines close up to the team's real length,
	# by phase (with the ball, without it, loose, at a stoppage).
	var ph := _shape_state if _shape_state != "" else ("att" if has else "def")
	# The centre is set by the ground (where the ball is on it, on the standard oval, and back);
	# the length is the team's own, in metres, on every ground.
	var bxs := MatchMotion.sx(bx)
	var x := MatchMotion.gx(_shape_at(SHAPE_CEN[ph], bxs)) + base.x * _shape_at(SHAPE_LEN[ph], bxs) / SHAPE_BASE_LEN
	var width := ATTACK_BASE_WIDTH if has else 0.86
	var pull := 0.12 if slot.begins_with("W") else (0.3 if role == "MID" or role == "RUCK" else 0.2)
	if ph == "con" or ph == "stp":
		# A loose ball or a stoppage: both sides squeeze in across the ground.
		width = SQUEEZE_WIDTH
		pull = maxf(pull, SQUEEZE_PULL)
	if not has and _pressing(side, bx):
		width *= PRESS_NARROW
	# The coach's other structural calls (P-12; the notes above ATTACK_WIDTH):
	# what the engine does with each call, drawn.
	var plan := _plan_of(side)
	var mid := role == "MID" or role == "RUCK"
	if has:
		match plan:
			"controlled":
				width = CONTROL_WIDTH
				pull *= CONTROL_PULL
				x = lerpf(x, bx + CONTROL_AHEAD, CONTROL_SHORT)
		if _burst_on(side, "hold"):
			width = maxf(width, HOLD_WIDTH)
			pull *= CONTROL_PULL
	var hb_line := slot == "CHB" or slot == "HBL" or slot == "HBR"
	if has and _burst_on(side, "push"):
		# Push numbers forward (row 151): the midfield and the half-back line run past
		# the ball, the forwards stay ahead of it and the back pockets come up,
		# so the numbers are ahead of it. They run to where the chain is going
		# (the furthest lead already on), not where the ball is now, so a
		# quick chain does not leave them behind.
		var ahead := _surge_ref(side, bx)
		if mid:
			x = maxf(x, ahead + SURGE_AHEAD)
		elif hb_line:
			x = maxf(x + SURGE_PUSH, ahead + SURGE_HB_AHEAD)
		elif role == "FWD":
			x = maxf(x, ahead + SURGE_FWD_AHEAD)
		else:
			x += SURGE_PUSH * 0.5
		x = minf(x, MatchMotion.GOAL_X - SURGE_SHORT)
	if _burst_on(side, "hold"):
		# Slow it down: the whole side sits deeper, the midfield and forwards
		# most (numbers behind the ball, nobody bolting ahead).
		x -= HOLD_DEEP if role == "DEF" else HOLD_DEEP_UP
	var y := lerpf(base.y * width, ball_p.y, pull)
	if not has:
		x -= 3.0
	var press_up := not has and _pressing(side, bx)
	if press_up:
		# High Press: while the ball is in their opponents' back half or the
		# middle, the whole side compresses into one band around the ball
		# (V1, press pilot): the forwards on the opponents' last line just
		# ahead of it, the midfield within 25 m of it, the backs pushed up to
		# the wing line, front to back inside 70 m, and all of them narrower.
		# Honest: it is where the sim's zone-weighted pressure happens.
		match role:
			"FWD":
				# On the opponents' last line, but never more than the band's
				# length from the backs: a press with the ball at its own end
				# draws its forwards back toward the ball.
				var deep := slot == "FF" or slot == "FPL" or slot == "FPR"
				var line := MatchMotion.gx(PRESS_LAST_LINE) + (PRESS_DEEP_EXTRA if deep else 0.0)
				x = minf(minf(line, bx - PRESS_BACK_BEHIND - 8.0 + PRESS_SPAN), MatchMotion.GOAL_X - 12.0)
			"DEF":
				var half_back := slot == "CHB" or slot == "HBL" or slot == "HBR"
				x = bx - (PRESS_BACK_BEHIND if half_back else PRESS_BACK_BEHIND + 8.0)
			_:
				x = bx + clampf(x - bx, -PRESS_MID_BAND, PRESS_MID_BAND * 0.4)
	var drift := Vector2(sin(time * 0.31 + float(t["phase"])), cos(time * 0.23 + float(t["phase"]) * 1.7)) * 2.0
	var world := Vector2(x * dir, y) + (t["jitter"] as Vector2) + drift
	if has and plan == "attacking" and _lane.has(int(t["id"])):
		# Attack Corridor: the whole side narrows into its lanes (_attack_lanes),
		# each line in its slot order (no habits across: the gaps hold).
		world.y = float(_lane[int(t["id"])])
		if slot.begins_with("W"):
			# ...the wings a little up the ground from the midfield, so they share
			# the outside lanes with the followers without standing on them.
			world.x = minf(world.x * dir + WING_AHEAD, MatchMotion.gx(WING_FURTHEST)) * dir
	var shadowing := plan == "contest" and not _stoppage_on() and (_shadow[side] as Array).has(int(t["id"]))
	if plan == "contest" and (mid or shadowing):
		# Win Contest: the midfield stays on the ball, each on his own side of
		# it round a ring (never a pile on top of it), and in open play two of
		# the half lines shadow it with them: numbers round the ball.
		var ang := deg_to_rad(_contest_angle(slot) if not shadowing
				else CONTEST_SHADOW_ANGLE * (-1.0 if (_shadow[side] as Array).find(int(t["id"])) == 0 else 1.0))
		world = ball_p + Vector2(cos(ang) * dir, sin(ang)) * CONTEST_MID_RING + (t["jitter"] as Vector2) * 0.2 + drift * 0.4
	var own_goal := Vector2(-MatchMotion.GOAL_X * dir, 0.0)
	var chase := int(t.get("chasing", -1))
	if has and chase >= 0:
		# Sent to their loose man: he stands where the spare would sit.
		world = world.lerp((tokens[chase]["goal"] as Vector2), 0.6)
	if _stoppage_on() and CONTEST_CRASH.has(slot) and _crashes(side):
		# Win Contest at a stoppage (Stack the stoppage at a centre bounce): the
		# wings and both half-lines crash in round the contest, each from his
		# own side of it.
		var out := world - ball_p
		if out.length() > CONTEST_RING:
			world = world.lerp(ball_p + out.normalized() * CONTEST_RING, CONTEST_CRASH_SHARE)
	elif _stoppage_on() and STACK_HOLD.has(slot) and _burst_on(side, "stack") and _centre_stoppage():
		# ...and its keys and pockets hold up on the arcs, where the bounce set them.
		var ax := world.x * dir
		world.x = signf(ax) * minf(absf(ax), MatchMotion.gx(STACK_HOLD_X)) * dir
	var flooding := not has and _flooding(side)
	if has and bool(t.get("tagging", false)) and int(t["match"]) >= 0:
		# With the ball too: the tag is permanent, so he stays on his man (rule 2.58).
		var tg: Vector2 = tokens[int(t["match"])]["goal"]
		world = tg + (own_goal - tg).normalized() * 2.5
	if not has:
		var o := int(t["match"])
		if _is_loose(t, ball_p):
			# The spare defender sits in the hole between the ball and goal.
			world = ball_p.lerp(own_goal, 0.25 if press_up else 0.5)   # a press keeps even him inside the band
			world.y *= 0.6
		elif flooding and (role == "MID" or role == "RUCK") and not bool(t.get("tagging", false)):
			# Flood behind the ball (the match's call, from the timeline): the
			# midfielders leave their men and fold back into the space between
			# the ball and goal, across the corridor.
			var hole := ball_p.lerp(own_goal, FLOOD_DEPTH)
			hole.y = lerpf(ball_p.y, base.y * 0.55, 0.6)
			world = world.lerp(hole, FLOOD_MID_SHARE)
		elif o >= 0:
			var og: Vector2 = tokens[o]["goal"]
			# A match-up the coach set (a tag, a named defender on a forward) is
			# played on the man wherever he goes (rules 2.44, 2.58; row 201: held
			# only inside 35 m, a tagger stood 21.7 m from his man on average).
			var set_on := bool(t.get("tagging", false)) or bool(t.get("duel", false))
			if set_on or og.distance_to(world) < 35.0:
				var mark := og + (own_goal - og).normalized() * 2.5
				var w := 0.65 if role == "DEF" else (0.45 if role == "MID" else 0.3)
				if plan == "contest" and (mid or shadowing):
					w *= CONTEST_MAN   # Win Contest: the midfield hunts the ball, not the man
				if press_up:
					w *= 0.1   # the press holds its band; it does not follow men back
				if set_on:
					w = 1.0   # a tagger goes where his man goes (rule 2.58); a set match-up plays on him
				world = world.lerp(mark, w)
		if flooding and role == "FWD":
			# ...and the half-forward line drops back to just goal-side of the
			# ball, so the numbers are behind it wherever the ball is (row T2.4:
			# pulled toward the ball, they stayed in front of it when it was in
			# their own half); the full-forward line comes a third of the way
			# up after them (row T2.4: at a quarter of that the flood moved the
			# side 8.0 m, on the call floor).
			var half := slot == "CHF" or slot == "HFL" or slot == "HFR"
			var behind := ball_p.x - dir * FLOOD_HALF_BEHIND
			world.x = lerpf(world.x, behind, FLOOD_HALF_SHARE if half else FLOOD_PUSH)
	if _burst_on(side, "surge") and (mid or hb_line) and not bool(t.get("tagging", false)) \
			and not (has and _plan_of(side) == "attacking"):
		# Throw numbers at it (row 201 gap 14): the midfield and the half-back
		# line go to the ball wherever it is, with it or without it, each on his
		# own side of it round a ring (an edge at every contest, as MatchSim
		# plays the call), a little ahead of it with the ball and goal-side of it
		# without. The forwards and the backs keep their shape, and Attack
		# Corridor's lanes hold with the ball.
		var sang := deg_to_rad(float(SURGE_ANGLE.get(slot, 0.0)))
		var lean := SURGE_LEAN if has else -SURGE_LEAN
		var ring := ball_p + Vector2((cos(sang) * SURGE_RING + lean) * dir, sin(sang) * SURGE_RING)
		world = world.lerp(ring + (t["jitter"] as Vector2) * 0.3 + drift * 0.5, SURGE_PULL)
	return _keep_in(world)


## Throw numbers at it: the ring its midfield and half-back line make round the
## ball (metres from it), how far ahead of it (goal-side without the ball), and
## how far each comes from his own spot to it.
const SURGE_RING := 11.0
## How far ahead of the ball the ring sits (goal-side of it without the ball) (m).
const SURGE_LEAN := 4.0
## How far each man comes from his own spot to the ring (share of the way).
const SURGE_PULL := 0.85
## Each surging slot's angle round the ball (degrees; 0 is the way his side kicks).
const SURGE_ANGLE := {"C": 0.0, "RR": 50.0, "RV": -50.0, "R": 180.0, "WR": 95.0, "WL": -95.0,
		"CHB": 160.0, "HBR": 130.0, "HBL": -130.0}


## Real AFL team shape by phase (row 201, rule 2.86; tools/balance/afl_shape_rates.json,
## Alexander et al. 2019 and 2021): the team's centre (metres up the ground from
## halfway, in its attacking frame) and its length, deepest man to furthest, with
## the ball in each quarter of the ground (the middles of the defensive 50, the
## two halves of the midfield and the forward 50: SHAPE_B, where the ball is on
## average in each, measured over the shape harness's matches). "att" has the
## ball, "def" is without it, "con" a loose ball, "stp" a ball-up or throw-in.
const SHAPE_B := [-45.0, -16.0, 16.0, 45.0]
## The team's centre by phase, one value for each quarter of the ground (m from halfway).
const SHAPE_CEN := {"att": [-39.0, -14.0, 15.0, 41.0], "def": [-62.0, -19.0, 2.0, 34.5],
		"con": [-42.0, -20.0, -1.0, 37.5], "stp": [-40.0, -18.0, 18.0, 40.0]}
## The team's length by phase, one value for each quarter of the ground (m).
const SHAPE_LEN := {"att": [87.0, 92.0, 85.0, 76.0], "def": [81.0, 85.0, 83.0, 77.0],
		"con": [67.0, 95.0, 95.0, 87.0], "stp": [60.0, 70.0, 70.0, 60.0]}
## The slots' own length, full back to full forward (m).
const SHAPE_BASE_LEN := 134.0   # the slots' own length, full back to full forward (SLOTS)
## A side's width factor with the ball.
const ATTACK_BASE_WIDTH := 1.2   # with the ball (row 201: 1.08 was 5-15% narrower than real AFL in three zones)
## The width factor on a loose ball or at a stoppage, both sides squeezed across the ground.
const SQUEEZE_WIDTH := 0.6      # across the ground: 36-47 m wide on a loose ball against 62-76 m
## The least pull to the ball on a loose ball or at a stoppage.
const SQUEEZE_PULL := 0.35


## A shape table's value with the ball `bx` up the ground: straight lines
## between the quarters' middles, held flat past the end ones.
static func _shape_at(v: Array, bx: float) -> float:
	if bx <= float(SHAPE_B[0]):
		return float(v[0])
	for i in range(1, SHAPE_B.size()):
		if bx <= float(SHAPE_B[i]):
			var f := (bx - float(SHAPE_B[i - 1])) / (float(SHAPE_B[i]) - float(SHAPE_B[i - 1]))
			return lerpf(float(v[i - 1]), float(v[i]), f)
	return float(v[-1])


## The High Press, drawn (V1, press pilot). `bx` is the ball's distance
## up the ground from `side`'s own goal end (positive: in its opponents'
## back half). The shape is high while the ball is in the opponents' back half
## or the middle, and only for a side whose recorded plan is the press.
const PRESS_LAST_LINE := 46.0     # the opponents' last line, from the centre
## How much deeper the pressing full-forward line stands than the half-forwards (m).
const PRESS_DEEP_EXTRA := 12.0    # the full-forward line stands this much deeper
## The press's most length, front to back (m).
const PRESS_SPAN := 52.0          # front to back, at most
## How far behind the ball the pressing half-back line stands (m); the other backs 8 m further.
const PRESS_BACK_BEHIND := 20.0   # metres behind it
## The pressing midfield stays within this behind the ball, and 0.4 of it ahead (m).
const PRESS_MID_BAND := 24.0      # midfield stays within this of the ball
## The width factor a pressing side's shape is multiplied by without the ball.
const PRESS_NARROW := 0.62
## The camera's zoom while a press is on (zoom_hint takes the smaller of this and the mode's).
const PRESS_FRAME_ZOOM := 1.1     # the camera widens a little while a press is on
## How far the camera looks toward the press's high line (m).
const PRESS_FRAME_SHIFT := 9.0    # ...and looks toward its high line
## A pressing side presses with the ball past this x on the standard oval (_pressing).
const PRESS_FROM := -10.0


## The press zone, drawn: whether `side` plays the High Press right now.
## The tint follows the plan, with the ball only turning it up (director,
## 2026-10-14: it was seen in the first quarter and then "disappeared"). The old
## rule showed it only while the side was without the ball and the ball was up
## its opponents' end, so it flickered with every change of possession and sat
## at about a seventh of its strength on average, in any quarter.
func press_zone_on(side: int) -> bool:
	if _tac.size() < 2 or tokens.is_empty() or debug_no_press_shape:
		return false
	return str((_tac[side] as Dictionary).get("plan", "")) == "defensive"


## Whether `side` is hunting right now: its plan the press, without the ball,
## the ball in its opponents' back half or the middle.
func press_zone_hunting(side: int) -> bool:
	if not press_zone_on(side):
		return false
	return side != _poss and _pressing(side, (ball["pos"] as Vector2).x * _dir(side))


## The wash's strength while the plan is the press but the side is not hunting.
const PRESS_ZONE_STANDING := 0.5
## How strong the wash should be: half while the plan is the press, full while
## the side is hunting, none under any other plan. The view eases to it.
func press_zone_level(side: int) -> float:
	if not press_zone_on(side):
		return 0.0
	return 1.0 if press_zone_hunting(side) else PRESS_ZONE_STANDING


## How strongly the press side is hunting at `x_side` metres up the ground
## from its own goal end (positive: toward the opponents' goal), 0..1: the
## sim's PRESS_PLAN_ZONE for the carrier's zone, read as the part above
## "normal", relative to its heaviest zone. The opponents' back third is the
## full tint, the middle a quarter of it, their forward third none.
static func press_zone_strength(x_side: float) -> float:
	var table: Array = MatchSim.PRESS_PLAN_ZONE
	var zone := 0 if x_side > MatchSim.PRESS_ZONE_EDGE else (2 if x_side < -MatchSim.PRESS_ZONE_EDGE else 1)
	var heavy := float(table[0]) - 1.0
	return clampf((float(table[zone]) - 1.0) / heavy, 0.0, 1.0)


## Metres either side of a zone edge that press_zone_field eases across.
const PRESS_ZONE_FEATHER := 14.0
## The same field with soft edges: between two zones the strength eases across
## PRESS_ZONE_FEATHER metres either side of the edge, never a step.
static func press_zone_field(x_side: float) -> float:
	x_side = MatchMotion.sx(x_side)   # the sim's zones are on its standard oval
	var e := MatchSim.PRESS_ZONE_EDGE
	var back := smoothstep(e - PRESS_ZONE_FEATHER, e + PRESS_ZONE_FEATHER, x_side)
	var fwd := smoothstep(-e - PRESS_ZONE_FEATHER, -e + PRESS_ZONE_FEATHER, x_side)
	var mid := press_zone_strength(0.0)
	return lerpf(lerpf(press_zone_strength(-e - 1.0), mid, fwd), press_zone_strength(e + 1.0), back)


# ---------------------------------------------------------------------------
# The oval marks two calls on the grass (P-12 pass 5, director 2026-10-18:
# "Merge, then mark the oval"). Attack Corridor and Win Contest meet their
# measures, but the busy players round the ball (leads, carrier, pack) crowd it
# on every call, so the shape alone can read as a swarm or a clump. A faint
# marking of the side's colour says the call where the discs cannot, like the
# press wash. Read here, drawn by PitchView; neither moves a player.
# - Attack Corridor: the corridor its lanes use (LANE_TABLE's outermost lane,
#   plus a disc in the view), from the side's defensive 50 to the goal square,
#   only while the side has the ball in play.
# - Win Contest: at a ball-up or throw-in, its pack's ring (PACK_RING) on the
#   contest spot from the moment it is called until the clearance; in open play,
#   the ring its midfield keeps round the ball (CONTEST_MID_RING) while the ball
#   is live.
## The side's defensive 50, from the centre (x up the ground)...
static func corridor_from() -> float:
	return -(MatchMotion.GOAL_X - 50.0)


## ...to the front of the goal square (GOAL_X less its 9 m).
static func corridor_to() -> float:
	return MatchMotion.GOAL_X - 9.0


## Half the corridor's width: its outermost lane (m; PitchView draws it).
const CORRIDOR_HALF := 14.25     # the outermost lane (LANE_TABLE)


## Whether `side`'s Attack Corridor is marked now: its plan, the ball its, in play.
func corridor_mark_on(side: int) -> bool:
	if _tac.size() < 2 or tokens.is_empty():
		return false
	return _plan_of(side) == "attacking" and side == _poss and not (mode in ["break", "centre", "stoppage"])


## `side`'s Win Contest ring now: {"at", "r", "stop"} (a stoppage's pack ring, or
## the midfield's ring round the ball in open play, the ball in play: not at a
## centre bounce, a stoppage, a set shot or a break), or {} when none shows.
func contest_mark(side: int) -> Dictionary:
	if _tac.size() < 2 or tokens.is_empty() or _plan_of(side) != "contest":
		return {}
	if _ring_at.is_finite():
		return {"at": _ring_at, "r": PACK_RING, "stop": true}
	var called := _contest_called()
	if called.is_finite():
		return {"at": called, "r": PACK_RING, "stop": true}
	if mode == "open" and not _stoppage_on():
		return {"at": ball["pos"], "r": CONTEST_MID_RING, "stop": false}
	return {}


## The contest spot from the moment the umpire calls a ball-up (the ball dead in
## a tackle or a pack), before the ball-up's own beat begins: where that beat will
## plant its ring (_start_beat), so the ring is on the spot from the call and never
## follows the ball in (motion critic, 2026-10-18). INF when no ball-up is called.
## Reads only: _peek_loc leaves every cache and the random stream as it found them.
func _contest_called() -> Vector2:
	if mode != "stoppage" or _beat.is_empty():
		return Vector2.INF
	var nk := _next_real(int(_beat["k"]))
	if nk < 0:
		return Vector2.INF
	var kind := str((events[nk] as Dictionary).get("kind", ""))
	if kind != "ballup" and kind != "throwin":
		return Vector2.INF
	if kind == "ballup" and _plan_of(0) != "contest" and _plan_of(1) != "contest":
		return Vector2.INF
	if kind == "ballup" and not _ballup_pin.has(nk):
		return Vector2.INF   # not called yet: the ball is not dead (_pin_called_ballup)
	var rat := _peek_loc(nk)
	return rat if kind == "ballup" else Vector2(rat.x, rat.y * 0.78)


## _loc(k) without keeping anything: the spot, the cache and the random stream as before.
func _peek_loc(k: int) -> Vector2:
	if _locs.has(k):
		return _locs[k]
	var st := _rng.state
	var p := _loc(k)
	_locs.erase(k)
	_rng.state = st
	return p

## Debug only (capture_match --noshape): draw the calls without their shapes
## (the press, the flood, the stack and every P-12 shape), the sim untouched,
## so a clip pair differs in the formation alone.
static var debug_no_press_shape := false


## True when side's plan is the press and the ball is past PRESS_FROM; false with the shapes off.
func _pressing(side: int, bx: float) -> bool:
	if debug_no_press_shape:
		return false
	return str((_tac[side] as Dictionary).get("plan", "")) == "defensive" and MatchMotion.sx(bx) > PRESS_FROM


## How far back from the ball a flooding midfield sits (share of the way to
## its own goal), and how far its forwards come up toward the ball.
const FLOOD_DEPTH := 0.45
## How far a flooding side's forwards come up toward the ball (share of the way).
const FLOOD_PUSH := 0.35
## How far the midfield folds into that hole, how far goal-side of the ball the
## half-forward line drops (metres) and how much of the way it goes (row T2.4:
## at 0.75 and pushed toward the ball the flood moved the side 5.5 m, too little to see).
const FLOOD_MID_SHARE := 0.9
## How far goal-side of the ball the flooding half-forward line drops (m).
const FLOOD_HALF_BEHIND := 6.0
## How much of the way that half-forward line goes.
const FLOOD_HALF_SHARE := 0.8


## The side's recorded calls include a flood (MatchSim.BURSTS, on the timeline
## from the chain it was made until it runs out).
func _flooding(side: int) -> bool:
	return _burst_on(side, "flood")


# ---------------------------------------------------------------------------
# The coach's other structural calls, drawn (P-12, director 2026-10-18: "the
# oval answers a structural call"). Each shape is what the engine does with
# the call (MatchSim PLANS and BURSTS), never more:
# - Attack Corridor (more metres and shots, quicker legs, more turnovers):
#   with the ball the whole side narrows into the corridor, each player in his
#   own lane (ATTACK_SHARE of his Balanced width, each line in its slot order,
#   LANE_GAP apart); receivers lead up their lanes and the ball goes to the
#   lane ahead (no switch of play); it moves quicker.
# - Controlled Tempo (less pressure felt, fewer clangers, fewer metres,
#   slower legs): with the ball it spreads wide and its lines come in short
#   around the ball; it moves slower.
# - Win Contest (an edge at every stoppage, fewer metres): its midfield stays
#   on the ball, on a ring round it, with two of the half lines shadowing it in
#   open play; every centre bounce, ball-up and throw-in gets one more in the
#   pack, the wings crashing in at a sprint and both half-lines a beat later,
#   through the clearance out of it (the centre bounce set up as a stack, 6-6-6
#   kept until the ball is up). The pack is a ring, not a stack: two a side on
#   the ball, the rest PACK_RING round it, the crash outside that. The engine
#   gives the plan no edge in a marking contest, so neither does the oval.
# - Throw numbers at it (an edge at the contest, more shots, faster legs, more
#   goals against when the other side gets out): the midfield and the
#   half-back line go to the ball wherever it is, with it or without it, on a
#   ring round it (SURGE_RING); it moves quicker. (Row 201 gap 14: it used to
#   lift the side forward like Push and put no more men at the ball.)
# - Slow it down (less pressure felt, fewer clangers, fewer metres and fewer
#   shots at both ends): the side sits deeper, spreads wide with the ball and
#   moves slower, its leads shorter and slower. Its carriers hold the ball no
#   longer: the engine's hold
#   chains have more disposals (4.4 a possession against 3.7, 40 seeds) in the
#   same minutes, so each disposal takes less time, not more, and the log's
#   extra disposals already show it.
## Attack Corridor: a lane's share of his Balanced width with the ball.
const ATTACK_SHARE := 0.4          # with the ball a lane is about this share of his Balanced width...
## The least gap across the ground between two of a line of three (m).
const LANE_GAP := 7.0              # ...no two of a line of three closer than this across the ground...
## The lane grid's spacing (m).
const LANE_SPACE := 9.5            # ...and in fact a disc apart (8.6 m on a phone), on a grid this wide
## How the corridor groups its lanes: the backs' and forwards' lines of three,
## the four inside midfielders (on the half-offset lanes) and the two wings.
## Each group's lanes, left to right: neighbouring lines along the ground
## (full-back, half-back, midfield, half-forward, full-forward) alternate between
## the LANE_SPACE grid and the grid offset by half, so where two lines meet no two of
## their players share a lane (a brick wall, never a column).
const LANE_TABLE := {"FB": [-14.25, -4.75, 4.75], "HB": [-9.5, 0.0, 9.5], "MID": [-14.25, -4.75, 4.75, 14.25],
		"W": [-13.25, 13.25], "HF": [-9.5, 0.0, 9.5], "FF": [-4.75, 4.75, 14.25]}
## How hard a side runs into its lanes when it wins the ball.
const CORRIDOR_INTO := 1.0        # how hard a side runs into its lanes when it wins the ball
## How far up from the midfield the wings stand (m).
const WING_AHEAD := 12.0          # the wings stand this far up from the midfield, sharing its outside lanes
## The furthest up a wing stands (m).
const WING_FURTHEST := 60.0        # ...never so far up that the pocket squeezes his lane
## Each slot's lane group in LANE_TABLE.
const LANE_GROUP := {"FB": "FB", "BPL": "FB", "BPR": "FB", "CHB": "HB", "HBL": "HB", "HBR": "HB",
		"WL": "W", "WR": "W", "C": "MID", "R": "MID", "RR": "MID", "RV": "MID",
		"CHF": "HF", "HFL": "HF", "HFR": "HF", "FF": "FF", "FPL": "FF", "FPR": "FF"}
## The lines of three, as the tests hold them (no two closer than LANE_GAP).
const LANE_LINE := {"FB": "FB", "BPL": "FB", "BPR": "FB", "CHB": "HB", "HBL": "HB", "HBR": "HB",
		"WL": "C", "C": "C", "WR": "C", "R": "FOL", "RR": "FOL", "RV": "FOL",
		"CHF": "HF", "HFL": "HF", "HFR": "HF", "FF": "FF", "FPL": "FF", "FPR": "FF"}
## Controlled Tempo: the side's width factor with the ball.
const CONTROL_WIDTH := 1.5
## The share of its usual pull to the ball a side keeps under Controlled Tempo or Slow it down.
const CONTROL_PULL := 0.5          # less drawn across to the ball: the width holds
## The share of the way each line comes in under Controlled Tempo.
const CONTROL_SHORT := 0.5         # each line comes this share of the way in...
## How far ahead of the ball the point it comes in toward is (m).
const CONTROL_AHEAD := 10.0        # ...toward a point this far ahead of the ball
## Win Contest: how far round the ball the midfield stays (m).
const CONTEST_MID_RING := 10.5     # the midfield stays this far round the ball: eight on it, about a disc apart
## ...each at his own angle (degrees; 0 is the way his side kicks), 45 apart, and
## in open play two of the half lines shadow it with them behind the ball.
const CONTEST_ANGLE := {"C": 0.0, "RR": 45.0, "RV": -45.0, "WR": 90.0, "WL": -90.0, "R": 180.0}
## The angle the shadows stand at round the ball (degrees).
const CONTEST_SHADOW_ANGLE := 135.0
## The half-line slots two of whom shadow the ball in open play.
const CONTEST_SHADOWS := ["CHB", "HBL", "HBR", "CHF", "HFL", "HFR"]
## How hard the ring keeps up with the ball in open play.
const CONTEST_HUNT := 1.0         # how hard the ring keeps up with the ball in open play
## How much nearer another man must be to take over a shadow (m).
const SHADOW_KEEP := 15.0          # metres nearer another must be to take over a shadow
## Win Contest's stoppage pack (_pack_ring): two a side on the ball, the rest
## round it this far off; a member is set once within PACK_SET of his spot.
const PACK_RING := 8.0
## ...the two rucks this far either side of the ball, and each side's second man
## this far off it across the ground: inside 3 m, his ruck 3.2 m from him.
const PACK_RUCK := 1.2
## How far off the ball across the ground each side's second man stands (m).
const PACK_SECOND := 2.9
## The longest the ring takes to set (s).
const PACK_RING_WAIT := 2.0        # the longest a ring takes to set...
## A ruck further off than this when the ball-up is called stands on the ring (m).
const PACK_RUCK_NEAR := 25.0      # a ruck further off than this when the ball-up is called stands on the ring
## How long the pack holds once set (s).
const PACK_SETTLE := 0.5          # ...and holds this long once set
## The longest the pack waits for a ruck still on his way (s).
const PACK_RUCK_WAIT := 4.0        # ...or to wait for a ruck still on his way (25 m off and running the other way takes 3.2 s: trace 2026-10-18)
## The angle between two men clearing out the same way (radians).
const PACK_CLEAR_ARC := 0.45       # radians between two men clearing out the same way
## A ring man counts as set within this of his spot (m).
const PACK_SET := 2.5
## The four on the ball count as set within this of their spots (m).
const PACK_INNER_SET := 0.4        # ...and the four on the ball within this of theirs
## Extra players a side in a stoppage pack under Win Contest.
const CONTEST_PACK := 1            # extra players a side in a stoppage pack (with the ruck and the winner, six at most)
## The share of his usual hold on his man a midfielder keeps under Win Contest.
const CONTEST_MAN := 0.25          # share of a midfielder's usual hold on his man
## Win Contest at a stoppage: who crashes in, to how far off the ball, how far.
const CONTEST_CRASH := ["WL", "WR", "CHB", "HBL", "HBR", "CHF", "HFL", "HFR"]
## How far off the ball the men crashing a stoppage go, outside the pack's ring (m).
const CONTEST_RING := 13.0         # ...round the pack, outside its ring
## How far of the way the crashing men go.
const CONTEST_CRASH_SHARE := 1.0
## How long after the wings the half-lines crash (s).
const CONTEST_STAGGER := 0.35      # the half-lines go this long after the wings
## Nobody but the pack comes inside this of the ball (m).
const CONTEST_KEEP := 13.0         # nobody but the pack inside this of the ball: the numbers stay readable
## Throw numbers at it: the least the midfield runs ahead of the ball (m).
const SURGE_AHEAD := 32.0          # the midfield runs at least this far ahead of the ball
## The least the half-back line pushes up (m); the full-back line pushes half of it.
const SURGE_PUSH := 18.0           # the half-back line pushes up at least this far...
## How far past the ball the half-back line pushes (m).
const SURGE_HB_AHEAD := 20.0       # ...and past the ball
## The surge never comes closer to the goal line than this (m).
const SURGE_SHORT := 14.0          # never closer to the goal line than this
## The reset pace of the side in possession while it surges (MatchSim's surge movement pace).
const SURGE_LEGS := 1.3            # MatchSim: "surge" movement pace
## The half-back slots who run past the ball with the midfield.
const SURGE_RUNNERS := ["CHB", "HBL", "HBR"]   # with the midfield, they run past the ball
## The least the forwards stay ahead of the ball (m).
const SURGE_FWD_AHEAD := 14.0      # the forwards stay at least this far ahead of it
## Slow it down: how much deeper the backs sit (m).
const HOLD_DEEP := 18.0            # Slow it down: the backs sit this much deeper...
## How much deeper the midfield and forwards sit (m).
const HOLD_DEEP_UP := 24.0         # ...the midfield and forwards this much
## The factor a lead's pace is multiplied by under Slow it down.
const HOLD_LEAD := 0.75            # a lead is this much slower, and starts only when it must
## The least width factor with the ball under Slow it down.
const HOLD_WIDTH := 1.5
## Limits every shape keeps (the motion critic, 2026-10-18; _structure_limits).
## LINE_WIDTH_MIN: in possession each line (backs, midfield, forwards) keeps at
## least this spread across the ground (standard deviation of where its players
## stand): Balanced's narrowest line in real playback measured 11.6 to 12.8 m.
const LINE_WIDTH_MIN := 12.0
## Two of a side's structure spots never closer than this: a disc on a phone is
## about 8.6 m across, and two numbers a little closer still both read.
const SPOT_GAP := 7.0
## Structure spots stay this far inside the boundary line (a phone disc is 4.3 m
## in radius, so the whole disc is on the ground)...
const STRUCT_MARGIN := 5.0
## ...and out of the pocket the bench's tab covers on a phone (the upright oval,
## 300 x 387: the tab's top edge is 74 m from the centre, from 25 m across out to
## the corner; less a disc's radius, 6.5 m since the bigger discs of 2026-11-12,
## when this was 68 under the old bench strip). Kept in all four pockets, so the
## ends match: beyond POCKET_Y across, never deeper than POCKET_X.
const POCKET_X := 67.0
## A structure spot beyond this across the ground is kept out of the pocket (m; _keep_in).
const POCKET_Y := 11.0


## How briskly a side moves into its shape, from the pace the engine gives
## the call (PLANS "pace", the legs Throw numbers at it burns; Slow it down's
## quieter game).
const CALL_PACE := {"attacking": 1.15, "controlled": 0.85, "surge": 1.3, "hold": 0.7}
## The cap on the pace into structure, except in a surge.
const CALL_PACE_TOP := 0.85


## The plan in `side`'s recorded calls ("" with none recorded, or with the
## shapes off for a capture).
func _plan_of(side: int) -> String:
	if debug_no_press_shape:
		return ""
	return str((_tac[side] as Dictionary).get("plan", ""))


## Whether `side`'s recorded calls include the burst `kind` (MatchSim.BURSTS).
func _burst_on(side: int, kind: String) -> bool:
	if debug_no_press_shape:
		return false
	return ((_tac[side] as Dictionary).get("bursts", []) as Array).has(kind)


## The pace factor of side's plan, times each burst's (surge, hold) on.
func _call_pace(side: int) -> float:
	var m := float(CALL_PACE.get(_plan_of(side), 1.0))
	for kind in ["surge", "hold"]:
		if _burst_on(side, kind):
			m *= float(CALL_PACE[kind])
	return m


## How much longer a stoppage pack may take to form for each extra player in it.
const PACK_EXTRA_WAIT := 0.15

## Real footy's pauses (director, 2026-11-17, rule 2.93): a ball-up or throw-in
## waits about 5 s of match time for the players to get there, and a player who
## marks takes about 3 s before he plays on. Row 201: thrown up 0.9 s after the
## ball landed, a ball-up had 17 players near it against 23 in real games, and a
## kick every 3 s of match time (real: about 17 s) left the midfield behind.
const STOPPAGE_WAIT := 5.0
## How long a man who marks holds it before he plays on (s of match time).
const MARK_WAIT := 3.0
## ...and those pauses play at double the speed the match is watched at.
const PAUSE_PLAY := 2.0


## Whether play is in one of real footy's pauses (STOPPAGE_WAIT, MARK_WAIT)
## right now: the view plays it PAUSE_PLAY times as fast.
func pausing() -> bool:
	if _pi >= _phases.size():
		return false
	var p: Dictionary = _phases[_pi]
	return bool(p.get("pause", false)) and bool(p.get("_entered", false))


## Players a side sends into a stoppage pack (a ball-up, a throw-in).
func _pack_n(side: int) -> int:
	return 3 + (CONTEST_PACK if _plan_of(side) == "contest" else 0)


## Push numbers forward: how far up the ground (from `side`'s own end) its
## chain is going, the furthest lead already on, or the ball when none is.
func _surge_ref(side: int, bx: float) -> float:
	var out := bx
	for id in _lead:
		if int(tokens[id]["side"]) == side and _locs.has(int(_lead[id])):
			out = maxf(out, (_locs[int(_lead[id])] as Vector2).x * _dir(side))
	return out


## Win Contest: where round the ball a midfielder stands (CONTEST_ANGLE; an
## extra midfielder fills the gaps between them).
static func _contest_angle(slot: String) -> float:
	if CONTEST_ANGLE.has(slot):
		return float(CONTEST_ANGLE[slot])
	var gaps := [22.5, -22.5, 157.5, -157.5, 67.5, -67.5]
	return float(gaps[int(slot.substr(1)) % gaps.size()]) if slot.begins_with("X") else 90.0


## Attack Corridor, a shape of the whole team (pass 4, the motion critic's third
## look: a receiver path piled eight discs on one column). Each group (the
## backs' and forwards' lines of three, the four inside midfielders, the wings)
## keeps its slot order across the ground, left to right, on the lanes of
## LANE_TABLE: about 40% of Balanced's width, a disc apart (LANE_SPACE; the
## tests hold LANE_GAP, 7 m, for every line of three), and neighbouring lines
## along the ground on grids half a lane apart, so where two lines meet no two
## of them share a lane (a brick wall, never a column). No pull to the ball and
## no habits: the corridor holds wherever the ball is. A group of another size
## (an extra man) keeps its order and the gap (pool adjacent violators about
## ATTACK_SHARE of his Balanced width). Sets _lane for `side`'s players
## (token id -> y).
func _attack_lanes(side: int) -> void:
	var lines := {}
	for t in tokens:
		if int(t["side"]) != side:
			continue
		var key := str(LANE_GROUP.get(str(t["slot"]), ""))
		if key == "":
			key = {"DEF": "HB", "FWD": "HF"}.get(str(t["role"]), "MID")
		if not lines.has(key):
			lines[key] = []
		(lines[key] as Array).append(t)
	for key in lines:
		var line: Array = lines[key]
		line.sort_custom(_lane_order)
		var want := []
		for i in range(line.size()):
			want.append(ATTACK_SHARE * (line[i]["base"] as Vector2).y * 1.08 - LANE_SPACE * float(i))
		var fit := _isotonic(want)
		var table: Array = LANE_TABLE.get(key, [])
		for i in range(line.size()):
			# A full line takes its lanes from the table; any other keeps its
			# order and gaps (an extra man, a short line).
			_lane[int(line[i]["id"])] = float(table[i]) if table.size() == line.size() 					else float(fit[i]) + LANE_SPACE * float(i)


## Left to right by slot, then by id: the order a line keeps across the ground.
static func _lane_order(a: Dictionary, b: Dictionary) -> bool:
	var ya: float = (a["base"] as Vector2).y
	var yb: float = (b["base"] as Vector2).y
	return ya < yb or (ya == yb and int(a["id"]) < int(b["id"]))


## The closest non-decreasing sequence to `v` (least squares).
static func _isotonic(v: Array) -> Array:
	var blocks := []   # [sum, count]
	for x in v:
		blocks.append([float(x), 1])
		while blocks.size() > 1 and float(blocks[-2][0]) / float(blocks[-2][1]) > float(blocks[-1][0]) / float(blocks[-1][1]):
			var last: Array = blocks.pop_back()
			var prev: Array = blocks[-1]
			prev[0] = float(prev[0]) + float(last[0])
			prev[1] = int(prev[1]) + int(last[1])
	var out := []
	for b in blocks:
		for i in range(int(b[1])):
			out.append(float(b[0]) / float(b[1]))
	return out


## Win Contest in open play: the two of the half lines nearest the ball shadow
## it with the midfield (kept until another is SHADOW_KEEP nearer, so they do not
## swap every beat), the left one first.
func _pick_shadows(bp: Vector2) -> void:
	for side in range(2):
		if _plan_of(side) != "contest":
			_shadow[side] = []
			continue
		var cands := []
		for t in tokens:
			if int(t["side"]) == side and CONTEST_SHADOWS.has(str(t["slot"])) and not hurt.has(int(t["id"])):
				var dd := (t["pos"] as Vector2).distance_to(bp)
				if (_shadow[side] as Array).has(int(t["id"])):
					dd -= SHADOW_KEEP
				cands.append([dd, int(t["id"])])
		cands.sort()
		var pick := []
		for i in range(mini(2, cands.size())):
			pick.append(int(cands[i][1]))
		pick.sort_custom(func(a, b): return (tokens[a]["base"] as Vector2).y < (tokens[b]["base"] as Vector2).y \
				or ((tokens[a]["base"] as Vector2).y == (tokens[b]["base"] as Vector2).y and a < b))
		_shadow[side] = pick


## Win Contest's stoppage pack, readable (the motion critic, 2026-10-18: eight to
## ten discs stacked in 15 m, numbers hidden): each side's ruck and its nearest
## other man on the ball, inside 3 m and 2.5 m from each other; the rest of the
## pack round it PACK_RING off, between them. Id -> spot.
func _pack_ring(at: Vector2, members: Array, winner: int) -> Dictionary:
	var spots := {}
	var rest := [[], []]
	var ruck := [false, false]
	for id in members:
		var sd := int(tokens[id]["side"])
		# A ruck still well off (more than PACK_RUCK_NEAR) goes to the ring; the
		# side's nearest man stands in for him on the ball.
		if str(tokens[id]["role"]) == "RUCK" and not ruck[sd] 				and (tokens[id]["pos"] as Vector2).distance_to(at) <= PACK_RUCK_NEAR:
			ruck[sd] = true
			spots[id] = at + Vector2(-PACK_RUCK * _dir(sd), 0.0)
		else:
			(rest[sd] as Array).append(id)
	for sd in range(2):
		var list0: Array = rest[sd]
		if not ruck[sd] and list0.size() > 1:
			var stand_in: int = int(list0[0])
			var bestd := INF
			for id in list0:
				var dd := (tokens[id]["pos"] as Vector2).distance_to(at)
				if dd < bestd:
					bestd = dd
					stand_in = int(id)
			list0.erase(stand_in)
			spots[stand_in] = at + Vector2(-PACK_RUCK * _dir(sd), 0.0)
	var ring := []   # [bearing, id]
	for sd in range(2):
		var list: Array = rest[sd]
		if list.is_empty():
			continue
		# The second on the ball: the nearest (members come nearest first), so
		# nobody crosses the pack to get there; the winner runs onto the tap.
		var second: int = int(list[0])
		var bd := INF
		for id in list:
			var dd2 := (tokens[id]["pos"] as Vector2).distance_to(at)
			if dd2 < bd:
				bd = dd2
				second = int(id)
		spots[second] = at + Vector2(0.0, PACK_SECOND * (1.0 if sd == 0 else -1.0))
		for i in range(1, list.size()):
			var off: Vector2 = (tokens[list[i]]["pos"] as Vector2) - at
			ring.append([off.angle() if off.length() > 0.5 else float(list[i]), int(list[i])])
	# The rest on the ring, on the bearings between the four on the ball (where
	# the discs drawn apart do not push into them), each near his own bearing
	# and in the order they stand round it, so nobody runs through the pack;
	# evenly round it with a crowd.
	for r in ring:
		r[0] = wrapf(float(r[0]), -PI, PI)
	ring.sort()
	var m := ring.size()
	var slots := []
	var n_slots := 4 if m <= 4 else 8
	if m > 8:
		n_slots = m
	for q in range(n_slots):
		slots.append(TAU * (float(q) + 0.5) / float(n_slots))
	var bearings := []
	for r in ring:
		bearings.append(float(r[0]))
	var pick := _ring_slots(bearings, slots)
	for i in range(m):
		spots[int(ring[i][1])] = at + Vector2.from_angle(float(slots[int(pick[i])])) * PACK_RING
	return spots


## Which of `slots` (bearings round the ring, ascending) each of `bearings`
## (ascending) takes: the men keep their order round the ring, so no two paths
## cross and nobody is sent to the far side through the pack (taking the nearest
## free slot one by one could leave the last man a slot across the ball: seed 43,
## 2026-11-10), and the squared turns from their own bearings are least.
static func _ring_slots(bearings: Array, slots: Array) -> Array:
	var m := bearings.size()
	var n := slots.size()
	var best_cost := INF
	var best: Array = []
	for o in range(n):
		# dp[i][j]: the least cost with the first i men on the first j slots from o.
		var dp := []
		var from := []
		for i in range(m + 1):
			var row := []
			var frow := []
			for j in range(n + 1):
				row.append(0.0 if i == 0 else INF)
				frow.append(false)
			dp.append(row)
			from.append(frow)
		for i in range(1, m + 1):
			for j in range(i, n + 1):
				var skip: float = dp[i][j - 1]
				var dev := wrapf(float(slots[(o + j - 1) % n]) - float(bearings[i - 1]), -PI, PI)
				var take: float = float(dp[i - 1][j - 1]) + dev * dev
				if take <= skip:
					dp[i][j] = take
					from[i][j] = true
				else:
					dp[i][j] = skip
		if float(dp[m][n]) < best_cost - 1e-9:
			best_cost = dp[m][n]
			var out := []
			out.resize(m)
			var i2 := m
			var j2 := n
			while i2 > 0:
				if from[i2][j2]:
					out[i2 - 1] = (o + j2 - 1) % n
					i2 -= 1
				j2 -= 1
			best = out
	return best


## Win Contest's crash at every stoppage, or a stack's at a centre bounce.
func _crashes(side: int) -> bool:
	return _plan_of(side) == "contest" or (_burst_on(side, "stack") and _centre_stoppage())


## The stoppage on is a centre bounce (its set-up or its clearance), where a
## stacked side crashes in (row T2.4: with only its wings in, the stack moved
## the side 2.8 m from Balanced, too little to see).
func _centre_stoppage() -> bool:
	if _beat.is_empty():
		return false
	var k := int(_beat["k"])
	if _restart(k) == "centre":
		return true
	var pk := _prev_real(k)
	return pk >= 0 and _possession(str((events[pk] as Dictionary).get("kind", ""))) and _restart(pk) == "centre"


## A stoppage is on: a ball-up or throw-in being set, and the clearance out
## of it (or out of a centre bounce) until the next disposal is under way.
func _stoppage_on() -> bool:
	if _beat.is_empty():
		return false
	var k := int(_beat["k"])
	var kind := str(_beat.get("kind", ""))
	if kind == "ballup" or kind == "throwin":
		return true
	if not _possession(kind):
		return false
	if _restart(k) in ["centre", "ballup", "throwin"]:
		return true
	var pk := _prev_real(k)
	return pk >= 0 and _possession(str((events[pk] as Dictionary).get("kind", ""))) and _restart(pk) in ["centre", "ballup", "throwin"]


## The loose defender while his side defends: the one the match named
## (timeline), or for a result without one, the half-back whose forward is
## further from the ball.
func _is_loose(t: Dictionary, ball_p: Vector2) -> bool:
	if not (_tac[int(t["side"])] as Dictionary).is_empty():
		# The match recorded its calls: the loose man is the one it named.
		return bool(t.get("loose", false))
	var slot := str(t["slot"])
	if slot != "HBL" and slot != "HBR":
		return false
	var other := "HBR" if slot == "HBL" else "HBL"
	for o in tokens:
		if int(o["side"]) == int(t["side"]) and str(o["slot"]) == other:
			var mine := int(t["match"])
			var theirs := int(o["match"])
			if mine < 0 or theirs < 0:
				return false
			return (tokens[mine]["pos"] as Vector2).distance_to(ball_p) \
					> (tokens[theirs]["pos"] as Vector2).distance_to(ball_p)
	return false


## Around the ball: the nearest two defenders press (one on the ball, one
## goal-side), the nearest two attackers give options. The two men of a tackle are
## left to its take until they are back on their feet (sent to press, the tackler
## walked up and stood 1.2 m off a loose ball while it was gathered).
func _ball_zone(ball_p: Vector2) -> void:
	var def_side := 1 - _poss
	var own := Vector2(-MatchMotion.GOAL_X * _dir(def_side), 0.0)
	var to_goal := (own - ball_p).normalized()
	var skip := _busy.keys()
	for t in tokens:
		if not _on_feet(int(t["id"])):
			skip.append(int(t["id"]))
	var press := _nearest(ball_p, def_side, 2, skip)
	for i in range(press.size()):
		var g := ball_p + to_goal * (3.0 if i == 0 else 9.0) \
				+ to_goal.orthogonal() * (1.0 if i == 0 else 6.0 * signf(ball_p.y + 0.1))
		MatchMotion.set_goal(tokens[press[i]], _clear_of_pack(g), 0.8 if i == 0 else 0.6)
		_busy[press[i]] = true
	var dir := _dir(_poss)
	skip += press
	var sup := _nearest(ball_p, _poss, 2, skip)
	if _plan_of(_poss) == "attacking":
		return   # Attack Corridor: the lanes are the options; nobody comes onto the ball
	for i in range(sup.size()):
		var g2 := ball_p + (Vector2(dir * 9.0, -9.0) if i == 0 else Vector2(-dir * 5.0, 10.0))
		MatchMotion.set_goal(tokens[sup[i]], _clear_of_pack(g2), 0.6)
		_busy[sup[i]] = true


## Centre-bounce position for a token; `carrier` is moved into the square.
func _centre_spot(t: Dictionary, carrier: int) -> Vector2:
	var side := int(t["side"])
	var slot := str(t["slot"])
	var spot := MatchMotion.on_ground(CENTRE.get(slot, Vector2(-25, 15 if int(t["id"]) % 2 == 0 else -15)))
	if str(t["role"]) == "RUCK" and slot == "R" and MatchMotion.moves().has(RUCK_WIN):
		# The ruck runs in from RUCK_OUT on ruck_win (_ruck_run_in).
		spot = Vector2(-RUCK_OUT, 0.0)
	if carrier >= 0 and int(tokens[carrier]["side"]) == side:
		var cslot := str(tokens[carrier]["slot"])
		var swap := "C" if not SQUARE.has(cslot) else ""
		if int(t["id"]) == carrier:
			spot = Vector2(-3, 5 if spot.y >= 0.0 else -5) if SQUARE.has(cslot) else Vector2(-3, -5)
		elif swap != "" and slot == swap:
			spot = MatchMotion.on_ground(CENTRE[cslot]) if CENTRE.has(cslot) else spot
	# The side's centre ball-up call, as the match recorded it (2026 rules:
	# a ball-up, 6-6-6 still holds, so the wings stay outside the square and
	# the forwards inside their arc until the ball is up).
	if int(t["id"]) != carrier:
		match _centre_setup(side):
			"stack":
				# Attacking: the wings on the square's edge, ready to crash
				# the contest, and both half-lines up to their arcs.
				if slot == "WL" or slot == "WR":
					spot = Vector2(-2.0, 27.0 * signf(spot.y))
				elif _burst_on(side, "stack") and STACK_ARC.has(slot):
					# Stack the stoppage throws the whole side at it: all six of
					# each line on the arc's edge, just inside it (6-6-6), the
					# keys and pockets up beside the half-lines (row T2.4: with
					# the pockets at 48 m and the keys home, the stack moved the
					# side 4.0 m front to back, too little to see).
					spot = _on_arc(float(STACK_ARC[slot]), spot.x >= 0.0)
				elif slot == "CHF" or slot == "HFL" or slot == "HFR":
					spot.x = _arc_edge()
				elif slot == "CHB" or slot == "HBL" or slot == "HBR":
					spot.x = -_arc_edge()
			"flood":
				# Defensive: the wings goal-side of the square, and the
				# centreman at its back edge, behind the ball.
				if slot == "WL" or slot == "WR":
					spot = Vector2(-18.0, 30.0 * signf(spot.y))
				elif slot == "C":
					spot = Vector2(-14.0, -4.0)
			"push":
				# Push numbers forward (row 151), the flood turned round: the
				# wings ahead of the square, the centreman at its front edge
				# and both half-lines up to their arcs.
				if slot == "WL" or slot == "WR":
					spot = Vector2(18.0, 30.0 * signf(spot.y))
				elif slot == "C":
					spot = Vector2(14.0, -4.0)
				elif slot == "CHF" or slot == "HFL" or slot == "HFR":
					spot.x = _arc_edge()
				elif slot == "CHB" or slot == "HBL" or slot == "HBR":
					spot.x = -_arc_edge()
	return Vector2(spot.x * _dir(side), spot.y)


## Just inside the forward 50 arc, in a side's attacking frame.
static func _arc_edge() -> float:
	return MatchMotion.GOAL_X - 48.0
## Stack the stoppage at a centre bounce: each line's six on its arc, at this
## distance across the ground (forward frame; a back line mirrors it), from the
## key in the middle to the pockets on the flanks.
const STACK_ARC := {"CHF": -5.0, "FF": 5.0, "HFL": -16.0, "HFR": 16.0, "FPL": -27.0, "FPR": 27.0,
		"CHB": -5.0, "FB": 5.0, "HBL": -16.0, "HBR": 16.0, "BPL": -27.0, "BPR": 27.0}
## ...and after the bounce the keys and pockets hold up there, no deeper than this
## from the centre (the half-lines crash the contest: _crashes).
const STACK_HOLD := ["FF", "FPL", "FPR", "FB", "BPL", "BPR"]
## The furthest from the centre the held keys and pockets stand after the bounce (m).
const STACK_HOLD_X := 44.0


## A spot just inside the 50 m arc at `y` across the ground, in a side's
## attacking frame: its forward arc when `forward`, else its back one.
static func _on_arc(y: float, forward: bool) -> Vector2:
	var x := MatchMotion.GOAL_X - sqrt(maxf(0.0, 2500.0 - y * y)) + 1.0
	return Vector2(x if forward else -x, y)


## A side's centre ball-up setup from its recorded calls: "stack" (extra
## numbers at the contest), "flood" (numbers behind the ball), "push"
## (numbers ahead of it) or "".
func _centre_setup(side: int) -> String:
	if _burst_on(side, "stack"):
		return "stack"
	if _burst_on(side, "push"):
		return "push"
	if _burst_on(side, "flood"):
		return "flood"
	# Win Contest: an edge at every stoppage, so numbers at the centre bounce too.
	return "stack" if _plan_of(side) == "contest" else ""


# ---------------------------------------------------------------------------
# Skip and helpers
# ---------------------------------------------------------------------------
## Release every event not yet released, without animating, and leave the
## view in a settled end state. Returns the released events in order.
func flush() -> Array:
	var out := events.slice(emitted)
	for ev in out:
		if str((ev as Dictionary).get("kind", "")) == "sub":
			_sub(ev)
		elif str((ev as Dictionary).get("kind", "")) == "switch":
			_switch(ev)
	emitted = events.size()
	cursor = events.size()
	_beat = {}
	_phases = []
	_busy = {}
	_lead = {}
	_end_reset_pace()
	var last := Vector2.ZERO
	for i in range(events.size() - 1, -1, -1):
		var ev2: Dictionary = events[i]
		if not ["quarter", "final", "sub", "moment", "injury", "switch"].has(str(ev2.get("kind", ""))):
			last = Vector2(_fp_x(ev2), 0.0)
			break
	ball["mode"] = "dead"
	ball["holder"] = -1
	ball["pos"] = last
	ball["h"] = 0.0
	_struct_ball = last
	for t in tokens:
		var g := _structure_spot(t, last, _poss)
		t["pos"] = g
		t["vel"] = Vector2.ZERO
		t["down"] = 0.0
		MatchMotion.set_goal(t, g, 0.0, true)
	flash = {}
	mode = "break"
	return out


## The token id of the event's player, by side and shirt number; -1 when none.
func _actor_id(ev: Dictionary) -> int:
	var side := int(ev.get("side", -1))
	if side < 0 or side > 1:
		return -1
	return int((_ids[side] as Dictionary).get(int(ev.get("num", -1)), -1))


## Who has the ball in this event, for reading ahead: a rushed behind's log line
## names nobody, but the defender who runs it over the line has it (P2-1).
func _taker_id(ev: Dictionary) -> int:
	if bool(ev.get("rushed", false)):
		return _token_by_pid(str(ev.get("rusher_id", "")))
	return _actor_id(ev)


## The token an event is about (-1 for none): the scorer of a goal, say.
func token_of(ev: Dictionary) -> int:
	return _actor_id(ev)


## A surname for a name over a player: the database row when there is one (real
## names carry their own last name), else the last word of what the log says.
func _surname(pid: String, display: String) -> String:
	var pl = GameDB.player_by_id(pid)
	if pl != null:
		return GameDB.player_surname(pl)
	return GameDB.player_surname({"name": display})


## The ids of side's n tokens nearest `at`, nearest first, leaving out exclude and the hurt.
func _nearest(at: Vector2, side: int, n: int, exclude: Array) -> Array:
	var cands := []
	for t in tokens:
		var id := int(t["id"])
		if int(t["side"]) == side and not exclude.has(id) and not hurt.has(id):
			cands.append([(t["pos"] as Vector2).distance_squared_to(at), id])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	for i in range(mini(n, cands.size())):
		out.append(cands[i][1])
	return out


## The way side kicks along x: 1 for side 0, -1 for side 1.
static func _dir(side: int) -> float:
	return 1.0 if side == 0 else -1.0


## Focus point and zoom hint for the camera.
func focus() -> Vector2:
	var p: Vector2 = ball["pos"]
	if str(ball["mode"]) == "flight":
		p = p.lerp(ball["to"], 0.45)
	# A press on: frame a little toward its high line, so the men up the ground
	# are not cut off (press pilot).
	var pd := press_view()
	if pd != 0.0:
		p.x += pd * PRESS_FRAME_SHIFT
	return p


## While a side presses without the ball and the ball is in its attacking
## half: the direction (+1 / -1 along x) that side is pressing toward, else 0.
func press_view() -> float:
	if debug_no_press_shape or tokens.is_empty() or _tac.size() < 2:
		return 0.0
	for side in [0, 1]:
		if side != _poss and _pressing(side, (ball["pos"] as Vector2).x * _dir(side)):
			return float(_dir(side))
	return 0.0


## The camera's zoom for the mode, no more than PRESS_FRAME_ZOOM while a press is on (not at a break).
func zoom_hint() -> float:
	if press_view() != 0.0 and mode != "break":
		return minf(_zoom_for_mode(), PRESS_FRAME_ZOOM)
	return _zoom_for_mode()


## The zoom for each camera mode: centre and stoppage 1.5, shot 1.35, kickin 1.2, break 1.0,
## any other 1.3.
func _zoom_for_mode() -> float:
	match mode:
		"centre":
			return 1.5
		"stoppage":
			return 1.5
		"shot":
			return 1.35
		"kickin":
			return 1.2
		"break":
			return 1.0
	return 1.3


## Positions for tools and tests.
func snapshot() -> Dictionary:
	var ps := []
	for t in tokens:
		ps.append({"side": t["side"], "num": t["num"], "pos": t["pos"], "down": t["down"]})
	return {"tokens": ps, "ball": ball["pos"], "h": ball["h"], "mode": mode}
