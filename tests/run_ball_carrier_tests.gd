extends SceneTree
## godot --headless --path . --script tests/run_ball_carrier_tests.gd
## The man running with the ball in 3D (docs/TODO.md row 198): the ball sits in both his hands on every size
## of man, through the whole stride and a turn, his arms ease on and off it, and his eyes are up. No match
## is played.
## Seeded by design: the men are named sizes and every step is a fixed 60th of a second.

const DT := 1.0 / 60.0
## Fingertip joints sit under a centimetre or two of finger: nearer than IN is through the ball, further than
## OUT is off it.
const IN := -0.012
const OUT := 0.035
const TIPS := ["thumb_03_", "index_03_", "middle_03_", "ring_03_", "pinky_03_"]
## Height (cm) and weight (kg): the shortest and tallest men of the lists, the lightest, the heaviest.
const MEN := [[168, 66], [184, 80], [188, 104], [200, 108], [211, 106]]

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
	_t("_test_both_hands_on_it")
	_t("_test_through_a_turn")
	_t("_test_eyes_up")
	_t("_test_front_end_up")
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


## The run and the ball's place in it are both there and are the same length.
func _test_files() -> void:
	_check(ResourceLoader.exists(Oval.CARRY_GLB), "The run with the ball is on file (tools/epic_assets.sh fetch)")
	var seats: Dictionary = Oval.carry_ball()
	_check(seats.has("l") and seats.has("r"), "The ball has a place in each hand")
	_check((seats["l"] as Array).size() == (seats["r"] as Array).size() and (seats["l"] as Array).size() > 60,
			"Both hands' places run the whole loop")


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


## Every size of man has all ten fingers on the ball, none through it, at every point of the run.
func _test_both_hands_on_it() -> void:
	var p: Dictionary = oval.players[0]
	var ap: AnimationPlayer = p["anim"]
	for man in MEN:
		Build.apply(p, Oval.player_glb, {"height_cm": float(man[0]), "weight_kg": float(man[1])}, "carrier")
		var worst_in := INF
		var worst_out := -INF
		ap.play("carry")
		for k in range(40):
			ap.seek(ap.current_animation_length * k / 40.0, true)
			(p["skel"] as Skeleton3D).force_update_all_bone_transforms()
			oval._hold_ball(p)
			for v in _fingers(p).values():
				worst_in = minf(worst_in, v)
				worst_out = maxf(worst_out, v)
		_check(worst_in > IN, "A %d cm, %d kg man's fingers stay out of the ball (%.1f cm)" % [man[0], man[1], worst_in * 100.0])
		_check(worst_out < OUT, "A %d cm, %d kg man's fingers stay on the ball (%.1f cm)" % [man[0], man[1], worst_out * 100.0])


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
		ap.seek(0.5, true)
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


## He runs with his eyes up, as real ball carriers do: his face within 10 degrees of level on average.
func _test_eyes_up() -> void:
	var p: Dictionary = oval.players[0]
	var ap: AnimationPlayer = p["anim"]
	var skel: Skeleton3D = p["skel"]
	ap.play("carry")
	var sum := 0.0
	for k in range(40):
		ap.seek(ap.current_animation_length * k / 40.0, true)
		sum += asin(clampf((skel.global_basis * skel.get_bone_global_pose(skel.find_bone("head")).basis.z).normalized().y, -1.0, 1.0))
	_check(absf(rad_to_deg(sum / 40.0)) < 10.0, "He runs with his eyes up (%.0f degrees)" % rad_to_deg(sum / 40.0))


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
