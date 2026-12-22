extends SceneTree
## godot --headless --path . --script tests/run_guernseys_tests.gd
## The 3D guernseys (docs/TODO.md row 218): which one a side wears, each club's picture, its bindings, and
## its body cut along its own neck and armholes. No match is played.
## Seeded by design: it reads files and builds materials, nothing random runs.

const CLUBS := ["ADE", "BRL", "CAR", "COL", "ESS", "FRE", "GEE", "GCS", "GWS", "HAW", "MEL", "NTH", "PAD", "RIC",
		"STK", "SYD", "TAS", "WCE", "WBD"]
## Sydney's and Tasmania's away guernseys have no picture on file: they wear their own.
const NO_AWAY := ["SYD", "TAS"]
const BODY := "res://assets/oval3d/player_mh.glb"

## Loaded at run time: they need the autoloads.
var GameDB: Node
var Oval: GDScript

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	GameDB = root.get_node("GameDB")
	Oval = load("res://scripts/ui/match/Oval3D.gd")
	_t("_test_home_or_away")
	_t("_test_pictures")
	_t("_test_bindings")
	_t("_test_bodies")
	print(Ran.line("Guernseys", self))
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


## The away side wears its club's real away guernsey (data/kits_clash.csv) when the 2D discs call a clash, and
## its home guernsey otherwise.
func _test_home_or_away() -> void:
	var g: Dictionary = Oval.away_guernsey("FRE", "MEL")
	_check(bool(g["today"].get("clash", false))
			and str(g["today"].get("picture", "")) == str(GameDB.club_clash_kit("MEL")["picture"]),
			"Melbourne at Fremantle wear their away guernsey in 3D")
	_check(not bool(Oval.away_guernsey("HAW", "WCE")["today"].get("clash", false)),
			"West Coast at Hawthorn wear their home guernsey in 3D")
	var home: Texture2D = GameDB.kit_picture(GameDB.club_guernsey("MEL")["today"])
	var away: Texture2D = GameDB.kit_picture(GameDB.club_clash_kit("MEL"))
	_check(home != null and away != null and home != away, "Melbourne's home and away pictures are two pictures")
	_check(_material(g).get_shader_parameter("kit_edges") == away, "An away guernsey wears its away picture")
	_check(_material(GameDB.club_guernsey("MEL")).get_shader_parameter("kit_edges") == home,
			"A home guernsey wears its home picture")


## Every club has its own picture, with a real drawing on it. Graphics-card compression runs one colour's
## distances into another's (ragged edges up close), so none is stored that way.
func _test_pictures() -> void:
	for code in CLUBS:
		var kits: Array = [GameDB.club_guernsey(code)["today"]]
		if code in NO_AWAY:
			_check(GameDB.club_clash_kit(code).is_empty(), "%s has no away guernsey on file" % code)
		else:
			kits.append(GameDB.club_clash_kit(code))
		for kit: Dictionary in kits:
			var what := "%s's %s guernsey" % [code, "away" if kit.get("clash", false) else "home"]
			var pic: Texture2D = GameDB.kit_picture(kit)
			_check(pic != null, "%s has its picture" % what)
			if pic == null:
				continue
			var img := pic.get_image()
			_check(not img.is_compressed(), "%s is stored without compression" % what)
			var p := img.get_pixel(img.get_width() / 4, img.get_height() * 3 / 4)
			_check(maxf(maxf(p.r, p.g), maxf(p.b, p.a)) > 0.5 and not (kit["colours"] as Array).is_empty(),
					"%s is drawn on, in its own colours" % what)


## The collar and the armhole bindings: each colour with its width, and the collars that stop short of the front.
func _test_bindings() -> void:
	var bound := 0
	for code in CLUBS:
		for kit: Dictionary in [GameDB.club_guernsey(code)["today"], GameDB.club_clash_kit(code)]:
			for part in ["collar", "armholes"]:
				if (kit.get(part, Color(0, 0, 0, 0)) as Color).a > 0.0:
					bound += 1
					_check(float(kit.get(part + "_cm", 0.0)) > 0.0, "%s's %s binding has its width" % [code, part])
	_check(bound >= 20, "The bindings are read (%d)" % bound)
	for code in ["FRE", "WBD"]:
		var end: Vector3 = _away(code).get_shader_parameter("kit_collar_end")
		_check(end.x > 0.0, "%s's away collar stops short of the front" % code)
	_check((_away("STK").get_shader_parameter("kit_collar_end") as Vector3).x == 0.0,
			"St Kilda's away collar runs all the way round")
	_check((_away("WBD").get_shader_parameter("kit_lip") as Color).a > 0.0,
			"The Bulldogs' away collar has its red inside edge")


## Every club's body has its own cut, and the guernsey has an inside: arms up for a mark, the back of the armhole
## gapes, and without it (and the skin carrying on under the cloth) the crowd shows through the player.
func _test_bodies() -> void:
	var scene := load(BODY) as PackedScene
	_check(scene != null, "The players' body loads (tools/epic_assets.sh fetch)")
	if scene == null:
		return
	var man := scene.instantiate()
	var body: Mesh = null
	for n in man.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).mesh
		if _guernsey(m) >= 0:
			body = m
	_check(body != null, "The body wears a guernsey")
	if body != null:
		for code in CLUBS + ["CANB"]:
			var cut: Mesh = Oval.club_body(body, code)
			_check(cut != body, "%s's body is cut along its own guernsey" % code)
			if cut == body or not code in ["GCS", "PAD"]:
				continue
			var worn: Mesh = Oval._kit_edges(cut)
			var edge: PackedFloat32Array = worn.surface_get_arrays(_guernsey(worn))[Mesh.ARRAY_CUSTOM1]
			var inside := 0
			for i in range(3, edge.size(), 4):
				inside += int(is_equal_approx(edge[i], Oval.LINED))
			_check(inside > 500, "%s's guernsey has an inside (%d points)" % [code, inside])
	man.free()


func _guernsey(m: Mesh) -> int:
	for s in range(m.get_surface_count() if m != null else 0):
		if Oval._surface_name(m, s) == Oval.GUERNSEY_SURFACE:
			return s
	return -1


## A club's away guernsey as the 3D player wears it.
func _away(code: String) -> ShaderMaterial:
	var kit: Dictionary = GameDB.club_guernsey(code).duplicate()
	kit["today"] = GameDB.club_clash_kit(code)
	return _material(kit)


func _material(kit: Dictionary) -> ShaderMaterial:
	var oval: Node = Oval.new()
	var m: ShaderMaterial = oval._kit(kit)
	oval.free()
	return m
