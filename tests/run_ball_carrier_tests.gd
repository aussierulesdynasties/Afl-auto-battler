extends SceneTree
## godot --headless --path . --script tests/run_ball_carrier_tests.gd
## The man running with the ball in 3D (docs/TODO.md row 198): the ball sits in both his hands on every size
## of man, jogging, sprinting, standing and turning, his arms ease on and off it, he runs on the same legs as
## a man without it, and his eyes are up. No match is played.
## Seeded by design: the men are named sizes and every step is a fixed 60th of a second.

const DT := 1.0 / 60.0
## Fingertip joints sit under a centimetre or two of finger: nearer than IN is through the ball, further than
## OUT is off it.
const IN := -0.012
const OUT := 0.035
## Metres a body may go in one picture beyond the step of the man's own run: the sway of his hips and trunk in the clip.
const BODY_OWN := 0.12
const TIPS := ["thumb_03_", "index_03_", "middle_03_", "ring_03_", "pinky_03_"]
## Height (cm) and weight (kg): the shortest and tallest men of the lists, the lightest, the heaviest.
const MEN := [[168, 66], [184, 80], [188, 104], [200, 108], [211, 106]]

## Legs, hips and trunk: these bones are the run's own.
const BODY := ["pelvis", "spine_01", "spine_03", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]

## Loaded at run time: they need the autoloads.
var Oval: GDScript
var Build: GDScript
var oval: Node3D
var director: RefCounted

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	Oval = load("res://scripts/ui/match/Oval3D.gd")
	Build = load("res://scripts/ui/match/Oval3DBuild.gd")
	_t("_test_files")
	_stage()
	_t("_test_no_key_is_lost_on_the_way_in")
	_t("_test_same_legs")
	_t("_test_both_hands_on_it")
	_t("_test_standing_and_off_again")
	_t("_test_through_a_turn")
	_t("_test_eyes_up")
	_t("_test_front_end_up")
	_t("_test_into_a_kick_or_handball")
	_t("_test_no_body_jumps_out_of_a_turn")
	print(Ran.line("Ball carrier", self))
	for f in _failures:
		print("ERROR: " + f)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## The run with the ball, its sprint and the ball's place in his hands are all there.
func _test_files() -> void:
	_check(ResourceLoader.exists(Oval.CARRY_GLB), "The run with the ball is on file (tools/epic_assets.sh fetch)")
	var seats: Dictionary = Oval.carry_ball()
	_check(seats.has("l") and seats.has("r"), "The ball has a place in each hand")
	_check((seats["l"] as Array).size() == 6 and (seats["r"] as Array).size() == 6, "Each is a middle and an axis")


## Left to itself Godot's import thins a clip and reads it at 30 pictures a second (his hands then come off the ball).
## `optimizer/enabled` false and `animation/fps` 60 in carry_clips.glb.import keep every key, as the loops' own do.
func _test_no_key_is_lost_on_the_way_in() -> void:
	var file := _file_keys(Oval.CARRY_GLB)
	var ap: AnimationPlayer = oval.players[0]["anim"]
	for clip: String in ["carry", oval.anim.CARRY_FAST]:
		var a := ap.get_animation(clip) if ap.has_animation(clip) else null
		var keys := range(a.get_track_count()).map(func(t: int) -> int: return a.track_get_key_count(t)) if a != null else []
		_check(file.has(clip) and keys.size() > 40 and int(keys.min()) >= int(file[clip]),
				"%s: a bone has %d keys in the game, the clip's file has %d" % [clip, keys.min() if not keys.is_empty() else 0, file.get(clip, 0)])


## Each clip in a .glb, and the keys its fullest track has.
func _file_keys(path: String) -> Dictionary:
	var out := {}
	var b := FileAccess.get_file_as_bytes(path)
	if b.size() < 20:
		return out
	var gltf: Dictionary = JSON.parse_string(b.slice(20, 20 + b.decode_u32(12)).get_string_from_utf8())
	for a: Dictionary in gltf["animations"]:
		var most := 0
		for s: Dictionary in a["samplers"]:
			most = maxi(most, int(gltf["accessors"][int(s["input"])]["count"]))
		out[str(a["name"])] = most
	return out


## A ground with its men on it and no match played.
func _stage() -> void:
	var gdb := root.get_node("GameDB")
	var Squad_ = load("res://scripts/sim/Squad.gd")
	var res: Dictionary = load("res://scripts/sim/MatchSim.gd").new(Squad_.new("GEE", gdb.club_list("GEE"), true, "GEE"),
			Squad_.new("FRE", gdb.club_list("FRE"), false, "FRE"), 31).result()
	director = load("res://scripts/ui/match/MatchDirector.gd").new()
	director.setup(res, res["events"])
	oval = Oval.new()
	root.add_child(oval)
	oval.build(director, "GEE", "FRE")
	oval.set_process(false)


## Each fingertip joint's distance outside the ball, in metres.
func _fingers(p: Dictionary) -> Dictionary:
	var skel: Skeleton3D = p["skel"]
	var ball := (oval.ball as Node3D).global_transform.orthonormalized().affine_inverse()
	var out := {}
	for side in ["l", "r"]:
		for tip in TIPS:
			var at := ball * (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(tip + side)).origin)
			out[tip + side] = _outside(Vector2(Vector2(at.x, at.y).length(), absf(at.z)))
	return out


## How far a point (across, along) is outside the ball's oval, by its nearest point on it.
func _outside(q: Vector2) -> float:
	var wide: float = Oval.BALL_R
	var long: float = wide * float(Oval.BALL_LONG)
	var best := INF
	for k in range(91):
		var a := deg_to_rad(float(k))
		best = minf(best, q.distance_to(Vector2(wide * sin(a), long * cos(a))))
	return -best if Vector2(q.x / wide, q.y / long).length() < 1.0 else best


## He runs on the legs, hips and trunk everyone runs on, so gathering or giving the ball changes only his arms.
func _test_same_legs() -> void:
	var p: Dictionary = oval.players[0]
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	for pair in [["jog", "carry"], [oval.anim.FAST, oval.anim.CARRY_FAST]]:
		_check(ap.has_animation(pair[0]) and ap.has_animation(pair[1]), "%s and %s are loaded" % pair)
		var off := 0.0
		for k in range(20):
			var poses := []
			for clip in pair:
				ap.play(clip)
				ap.seek(ap.current_animation_length * k / 20.0, true)
				poses.append(BODY.map(func(b): return skel.get_bone_pose_rotation(skel.find_bone(b))))
			for b in range(BODY.size()):
				off = maxf(off, rad_to_deg((poses[0][b] as Quaternion).angle_to(poses[1][b])))
		_check(off < 1.0, "%s has %s's legs and trunk (%.2f degrees off)" % [pair[1], pair[0], off])


## Every size of man has all ten fingers on the ball, none through it, at every point of the run, from a jog
## to flat out.
func _test_both_hands_on_it() -> void:
	var p: Dictionary = oval.players[0]
	var ap: AnimationPlayer = p["anim"]
	for man in MEN:
		Build.apply(p, Oval.player_glb, {"height_cm": float(man[0]), "weight_kg": float(man[1])}, "carrier")
		var worst_in := INF
		var worst_out := -INF
		ap.play("carry")
		for k in range(60):
			ap.seek(ap.current_animation_length * (k % 20) / 20.0, true)
			if k >= 20:
				oval.anim._blend_fast(p, 0.5 if k < 40 else 1.0)
			(p["skel"] as Skeleton3D).force_update_all_bone_transforms()
			oval._hold_ball(p)
			for v in _fingers(p).values():
				worst_in = minf(worst_in, v)
				worst_out = maxf(worst_out, v)
		_check(worst_in > IN, "A %d cm, %d kg man's fingers stay out of the ball (%.1f cm)" % [man[0], man[1], worst_in * 100.0])
		_check(worst_out < OUT, "A %d cm, %d kg man's fingers stay on the ball (%.1f cm)" % [man[0], man[1], worst_out * 100.0])


## Standing with the ball he is in the same stand as everyone with both hands on it, and it never jumps in
## them as he stands, runs off and pulls up.
func _test_standing_and_off_again() -> void:
	var p: Dictionary = oval.players[0]
	var anim = oval.anim
	var skel: Skeleton3D = p["skel"]
	var pos := Vector2.ZERO
	var last := Vector3.INF
	var hop := 0.0
	var off := 0.0
	var stood := 0
	for k in range(240):
		# A second standing, two running at 7 m/s, a second standing.
		var vel := Vector2(0.0, 7.0) if k >= 60 and k < 180 else Vector2.ZERO
		pos += vel * DT
		(p["node"] as Node3D).position = Vector3(pos.x, 0.0, pos.y)
		anim.step(0, p, 0, pos, vel, DT)
		skel.force_update_all_bone_transforms()
		oval._hold_ball(p)
		var chest := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("spine_03"))
		var at: Vector3 = chest.affine_inverse() * oval.ball.global_position
		if k > 20:
			hop = maxf(hop, at.distance_to(last))
			for v in _fingers(p).values():
				off = maxf(off, absf(v))
		last = at
		stood += int((k == 59 or k == 239) and (p["anim"] as AnimationPlayer).current_animation == "idle")
	_check(stood == 2, "He stands with the ball in the stand everyone stands in")
	_check(hop < 0.05, "The ball does not hop in his hands as he runs off and pulls up (%.1f cm in a step)" % (hop * 100.0))
	_check(off < OUT, "Both hands stay on the ball (%.1f cm)" % (off * 100.0))


## A man with the ball in a turn, whose own clip swings his arms free, has both hands on it once they have
## eased there, and it neither jumps nor flips on the way into his run.
func _test_through_a_turn() -> void:
	var p: Dictionary = oval.players[0]
	var anim = oval.anim
	var ap: AnimationPlayer = p["anim"]
	var turns := Array(ap.get_animation_list()).filter(func(n): return str(n).begins_with("turn_run_"))
	_check(not turns.is_empty(), "The turns at a run are loaded")
	for name in turns:
		var length := ap.get_animation(name).length
		ap.play("carry")
		ap.seek(ap.current_animation_length * 0.5, true)
		anim._blend[0] = {}
		anim._moving[0] = {}
		var mv := {"name": str(name), "c": 0.0, "h": Vector2(0.0, 1.0)}
		var last := Vector3.INF
		var hop := 0.0
		var off := 0.0
		var steps := int(minf(length, 0.7) / DT)
		for k in range(steps):
			mv["c"] = k * DT
			anim._step_move(0, p, mv, DT)
			anim._arms_on_ball(0, p, true, DT)
			(p["skel"] as Skeleton3D).force_update_all_bone_transforms()
			oval._hold_ball(p)
			var chest := (p["skel"] as Skeleton3D).global_transform * (p["skel"] as Skeleton3D).get_bone_global_pose(
					(p["skel"] as Skeleton3D).find_bone("spine_03"))
			var at: Vector3 = chest.affine_inverse() * oval.ball.global_position
			if last != Vector3.INF:
				hop = maxf(hop, at.distance_to(last))
			last = at
			if k * DT > anim.BLEND * 1.5:
				for v in _fingers(p).values():
					off = maxf(off, absf(v))
		_check(hop < 0.10, "The ball does not hop in his hands in %s (%.1f cm in a step)" % [name, hop * 100.0])
		_check(off < OUT, "Both hands are on the ball in %s (%.1f cm)" % [name, off * 100.0])


## His head as two filmed carriers have it: out in front of his shoulders, his face just under level.
func _test_eyes_up() -> void:
	var p: Dictionary = oval.players[0]
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	for clip in ["carry", oval.anim.CARRY_FAST]:
		ap.play(clip)
		var face := 0.0
		var lean := 0.0
		for k in range(40):
			ap.seek(ap.current_animation_length * k / 40.0, true)
			skel.force_update_all_bone_transforms()
			var head := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("head"))
			var front := head.basis.z.normalized()
			var up := head.origin - skel.global_transform * skel.get_bone_global_pose(skel.find_bone("neck_01")).origin
			face += rad_to_deg(asin(clampf(front.y, -1.0, 1.0))) / 40.0
			lean += rad_to_deg(atan2(up.dot(Vector3(front.x, 0.0, front.z).normalized()), up.y)) / 40.0
		_check(face > -15.0 and face < 0.0, "%s: his eyes are up, his face just under level (%.0f degrees)" % [clip, face])
		_check(lean > 28.0 and lean < 42.0, "%s: his head is out in front of his shoulders (%.0f degrees)" % [clip, lean])


## The ball sits where filmed men running with it have it: above the hips, ahead of the body, its front end up.
func _test_front_end_up() -> void:
	var p: Dictionary = oval.players[0]
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	ap.play("carry")
	var tip := 0.0
	var over := 0.0
	var ahead := 0.0
	for k in range(40):
		ap.seek(ap.current_animation_length * k / 40.0, true)
		skel.force_update_all_bone_transforms()
		oval._hold_ball(p)
		var face: Vector3 = skel.global_basis * skel.get_bone_global_pose(skel.find_bone("head")).basis.z
		face = Vector3(face.x, 0.0, face.z).normalized()
		var axis: Vector3 = oval.ball.global_basis.z.normalized()
		tip += rad_to_deg(asin(clampf(axis.y * signf(axis.dot(face)), -1.0, 1.0))) / 40.0
		var off: Vector3 = oval.ball.global_position - skel.global_transform * skel.get_bone_global_pose(skel.find_bone("pelvis")).origin
		over += off.y * 100.0 / 40.0
		ahead += off.dot(face) * 100.0 / 40.0
	_check(tip > 20.0 and tip < 60.0, "The ball's front end is up (%.0f degrees)" % tip)
	_check(over > 12.0 and over < 24.0, "The ball is above his hips (%.0f cm)" % over)
	_check(ahead > 25.0 and ahead < 40.0, "The ball is close in front of him (%.0f cm)" % ahead)
	print("Ball carrier: front end up %.0f degrees, %.0f cm above the hips, %.0f cm ahead" % [tip, over, ahead])


## Running with the ball into a kick or a handball, it neither hops nor flips in his hands as the clip begins.
func _test_into_a_kick_or_handball() -> void:
	var who := 1
	var p: Dictionary = oval.players[who]
	var skel: Skeleton3D = p["skel"]
	var tok: Dictionary = director.tokens[who]
	var run := Vector2(8.0, 0.0)
	for k in range(director.tokens.size()):
		if k != who:
			director.tokens[k]["pos"] = Vector2(-40.0 + 2.5 * k, -30.0)
	for how in ["kick", "handball"]:
		var pos := Vector2(-20.0, 0.0)
		var aim := pos + Vector2(45.0 if how == "kick" else 22.0, 0.0)
		director._beat = {"k": 0, "kind": how}
		director._phases = [{"t": "hold", "who": who, "dur": 1.5 * director.TEMPO, "how": how, "aim": aim}]
		director._pi = 0
		oval.anim._once[who] = {}
		var was := []
		var began := -1.0
		var hop := 0.0
		var turned := 0.0
		for f in range(1, int(1.5 / DT)):
			pos += run * DT
			tok["pos"] = pos
			tok["vel"] = run / director.TEMPO
			director._pt = f * DT * director.TEMPO
			director.ball.merge({"mode": "held", "holder": who, "pos": pos, "h": 1.0}, true)
			oval.sync(DT)
			skel.force_update_all_bone_transforms()
			var chest := (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("spine_03"))).orthonormalized().affine_inverse()
			var now := [chest * oval.ball.global_position, (chest.basis * oval.ball.global_basis.z).normalized()]
			if began < 0.0 and not (oval.anim._once[who] as Dictionary).is_empty():
				began = f * DT
			if began >= 0.0 and f * DT < began + oval.anim.BLEND:
				hop = maxf(hop, (now[0] as Vector3).distance_to(was[0]))
				# The same at both ends.
				turned = maxf(turned, rad_to_deg(acos(clampf(absf((now[1] as Vector3).dot(was[1])), 0.0, 1.0))))
			was = now
		_check(began > 0.4, "He runs with the ball before his %s begins (%.2f s)" % [how, began])
		_check(hop < 0.10, "The ball does not hop as his %s begins (%.1f cm in a step)" % [how, hop * 100.0])
		_check(turned < 25.0, "The ball does not flip as his %s begins (%.0f degrees in a step)" % [how, turned])
		print("Ball carrier: into a %s the ball moves %.1f cm and turns %.0f degrees in a step at most" % [how, hop * 100.0, turned])


## A man running with the ball who turns goes no further in one picture than his running pace allows, whether he runs on
## out of the turn or his kick or handball starts inside it; nor does one who runs straight on and swings round to a man
## off to his side. Up to the contact he goes where his own run takes him (his token's step), within BODY_OWN; past it his
## follow-through stops him, and he runs back to his spot GAP_MAX faster than his own run at most. Drawn where the pace of
## one picture would have had him by the contact, he was thrown up to 71 cm in play, and over 2 m here, as a turn swung
## that pace round (2026-12-25).
func _test_no_body_jumps_out_of_a_turn() -> void:
	var motion: GDScript = load("res://scripts/ui/match/MatchMotion.gd")
	var who := 1
	var p: Dictionary = oval.players[who]
	var skel: Skeleton3D = p["skel"]
	var tok: Dictionary = director.tokens[who]
	for k in range(director.tokens.size()):
		if k != who:
			director.tokens[k]["pos"] = Vector2(-60.0 + 3.0 * k, -50.0)
	# The turn, the way he runs out of it, and how far off that his kick or handball goes (degrees).
	for turn: Array in [["turn_run_r180", 172.0, 0.0], ["turn_run_l180", -172.0, 0.0], ["turn_run_r90", 90.0, 0.0],
			["turn_run_l90", -90.0, 0.0], ["", 0.0, 100.0], ["", 0.0, -100.0]]:
		var name: String = turn[0] if turn[0] != "" else "Straight on, %.0f degrees to his %s" % [absf(turn[2]), "right" if turn[2] > 0.0 else "left"]
		for how in ["", "kick", "handball"]:
			var worst := {"pelvis": 0.0, "spine_03": 0.0}
			var after := 0.0
			var turned := ""
			var began := ""
			for due: float in ([0.5, 0.65, 0.8] if how != "" else [99.0]):
				for key in ["move", "move_rest"]:
					tok.erase(key)
				tok.merge({"pos": Vector2(-15.0, 0.0), "vel": Vector2(8.0, 0.0)}, true)
				oval.anim._once[who] = {}
				oval.anim._gap[who] = Vector2.ZERO
				var hold := {"t": "hold", "who": who, "dur": 999.0, "how": "", "aim": Vector2.INF}
				director._beat = {"k": 0, "kind": "kick"}
				director._phases = [hold]
				director._pi = 0
				director._pt = 0.0
				var way := Vector2.RIGHT.rotated(deg_to_rad(turn[1]))
				var was := {}
				var met := false
				for f in range(150):
					if f == 0:
						motion.set_goal(tok, Vector2(60.0, 0.0), 1.0, true, true)
					elif f == 45:
						motion.set_goal(tok, (tok["pos"] as Vector2) + way * 40.0, 1.0, true, true)
						hold.merge({"dur": due * director.TEMPO, "how": how, "aim": (tok["pos"] as Vector2) + way.rotated(deg_to_rad(turn[2])) * 45.0}, true)
						director._pt = 0.0
					var from: Vector2 = tok["pos"]
					motion.step(tok, DT * director.TEMPO)
					director._pt += DT * director.TEMPO
					if director._phases[0] == hold and director._pt >= float(hold["dur"]):
						director._phases = [{"t": "wait", "dur": 999.0}]
						director.contacts.append({"who": who, "kind": StringName(how), "at": hold["aim"], "other": -1})
						director._ball_flight(tok["pos"], hold["aim"], 1.0, 1.0, 6.0, 999.0)
					elif director._phases[0] == hold:
						director.ball.merge({"mode": "held", "holder": who, "pos": tok["pos"], "h": 1.0}, true)
					oval.sync(DT)
					skel.force_update_all_bone_transforms()
					turned = str((tok.get("move", {}) as Dictionary).get("name", turned))
					began = str((oval.anim._once[who] as Dictionary).get("how", began))
					var own: Vector2 = (tok["pos"] as Vector2) - from
					for bone in worst:
						var at := (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone))).origin
						var now := Vector2(at.x, at.z)
						if f > 45 and not met:
							worst[bone] = maxf(worst[bone], (now - was[bone] - own).length())
						elif met:
							after = maxf(after, (now - was[bone]).length() - own.length())
						was[bone] = now
					var o: Dictionary = oval.anim._once[who]
					met = met or (o.get("arrived", false) and float(o["t"]) >= float(o["touch"]))
				_check(met == (how != ""), "%s: his %s meets the ball" % [name, how if how != "" else "run never"])
			_check(turned == turn[0], "%s: the turn he makes (%s)" % [name, turned])
			_check(began == how, "%s: his %s starts (%s)" % [name, how if how != "" else "run", began])
			for bone in worst:
				_check(worst[bone] < BODY_OWN, "%s into his %s: his %s goes with him (%.0f cm off his own step in a picture)" % [
						name, how if how != "" else "run", "hips" if bone == "pelvis" else "chest", worst[bone] * 100.0])
			_check(after < BODY_OWN + oval.anim.GAP_MAX * DT, "%s: after his %s he runs back to his spot, never thrown there (%.0f cm more than his own step)" % [
					name, how, after * 100.0])
			print("Ball carrier: %s into his %s, %.1f cm (hips) and %.1f cm (chest) off his own step in a picture at most, %.1f cm longer than it after" % [
					name, how if how != "" else "run", worst["pelvis"] * 100.0, worst["spine_03"] * 100.0, after * 100.0])
