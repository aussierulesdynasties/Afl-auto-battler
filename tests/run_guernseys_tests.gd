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
## The most the strap's outer edge may stand off the shoulder, arms up (m, the middle one). Three clubs' jumpers are cut
## out over the shoulder's side, which turns further under them.
const STRAP_GAP := 0.010
const STRAP_GAP_WIDE := 0.0135
const WIDE_SHOULDERS := ["GCS", "GWS", "PAD"]
## How far a far-off guernsey's edge may be from the whole one's (m): the cloth's own thickness, 4 mm, may fold flat.
const EDGE_HOLD := 0.006
## The arms of a man at the top of a mark (the speccy's capture, S1, frame 42).
const ARMS_UP := {"clavicle_l": Quaternion(0.0425, -0.1889, -0.6311, 0.7512), "upperarm_l": Quaternion(0.5566, -0.4941, -0.1525, 0.6502),
		"clavicle_r": Quaternion(0.1415, 0.1284, 0.6486, 0.7367), "upperarm_r": Quaternion(0.404, 0.609, 0.0656, 0.6794)}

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
	_t("_test_nobody_looks_fat")
	_t("_test_far_off_stripes")
	_t("_test_far_off_skin")
	_t("_test_far_off_edges")
	_t("_test_hidden_skin")
	_t("_test_bare_neck")
	_t("_test_strap_on_the_shoulder")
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
	var body := _body()
	if body == null:
		return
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


## Director 2026-12-22, "why my players are all fat lol": a guernsey cut as a straight tube hangs like a barrel, and one
## that follows the belly shows a pot. On every club and every build it is in at the waist, and the belly is behind the chest.
func _test_nobody_looks_fat() -> void:
	var clubs := CLUBS + ["CANB"]
	_check(clubs.size() == 20, "Twenty clubs' bodies are looked at")
	var body := _body()
	if body == null:
		return
	for code in clubs:
		var cut: Mesh = Oval.club_body(body, code)
		_lean(cut, code, _guernsey(cut))
		if code in ["GCS", "PAD"]:
			var worn: Mesh = Oval._kit_edges(cut)
			_lean(worn, code + " on the ground", _guernsey(worn))
			_shorts_inside(worn, code)


func _lean(m: Mesh, who: String, s: int) -> void:
	var rest: PackedVector3Array = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
	var builds := {"average": rest}
	var sets := m.surface_get_blend_shape_arrays(s)
	for b in range(sets.size()):
		var nm := str((m as ArrayMesh).get_blend_shape_name(b))
		if nm in ["short", "tall", "light", "heavy"]:
			builds[nm] = sets[b][Mesh.ARRAY_VERTEX]
	_check(builds.size() == 5, "%s has the five builds" % who)
	for nm in builds:
		var v: PackedVector3Array = builds[nm]
		var waist := 0.0
		var chest := 0.0
		var belly := 0.0
		var breast := 0.0
		for i in range(rest.size()):
			# Heights are the 188 cm man's: the same points on every build.
			var y := rest[i].y
			if y > 1.09 and y < 1.15:
				waist = maxf(waist, absf(v[i].x))
			elif y > 1.29 and y < 1.35:
				chest = maxf(chest, absf(v[i].x))
			if y > 1.0 and y < 1.2:
				belly = maxf(belly, v[i].z)
			elif y > 1.29 and y < 1.42:
				breast = maxf(breast, v[i].z)
		_check(waist < chest * 0.9, "%s, %s: the waist is in (%.0f%% of the chest)" % [who, nm, 100.0 * waist / chest])
		_check(belly < breast - 0.005, "%s, %s: the belly is behind the chest (%.1f cm, %.1f)" % [who, nm, belly * 100.0, breast * 100.0])


## Far off, a guernsey on a flat pattern keeps its stripes: no level joins corners from two parts of the pattern (Oval3D._levels).
func _test_far_off_stripes() -> void:
	var body := _body()
	_check(body != null, "the player's body is here")
	for code in ["NTH", "STK"]:
		var levels: ImporterMesh = Oval._levels(Oval.club_body(body, code))
		var seen := 0
		for s in range(levels.get_surface_count()):
			var a := levels.get_surface_arrays(s)
			if a[Mesh.ARRAY_CUSTOM3] == null:
				continue
			var whole := _torn(a, a[Mesh.ARRAY_INDEX])
			for l in range(levels.get_surface_lod_count(s)):
				seen += 1
				var torn := _torn(a, levels.get_surface_lod_indices(s, l))
				_check(torn <= whole + 10, "%s, level %d: the stripes hold (%d torn triangles, %d in full detail)" % [code, l, torn, whole])
		_check(seen >= 3, "%s has far-off levels on its pattern (%d)" % [code, seen])


## Far off, the skin keeps to its own pictures: no level joins corners from two parts of them, which drew pale and red lines
## round the neck and in the armpits (Oval3D._levels). The mouth's inside is folded that tight in full detail: not counted.
func _test_far_off_skin() -> void:
	var body := _body()
	_check(body != null, "the player's body is here")
	for code in ["MEL", "SYD", "NTH"]:
		var levels: ImporterMesh = Oval._levels(Oval.club_body(body, code))
		var seen := 0
		for s in range(levels.get_surface_count()):
			var a := levels.get_surface_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if not levels.get_surface_name(s) in [Oval.SKIN_SURFACE, Oval.HAIR_SURFACE]:
				continue
			var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
			for l in range(-1, levels.get_surface_lod_count(s)):
				seen += 1
				var index: PackedInt32Array = a[Mesh.ARRAY_INDEX] if l < 0 else levels.get_surface_lod_indices(s, l)
				var torn := 0
				for f in range(0, index.size(), 3):
					for e in range(3):
						var i := index[f + e]
						var j := index[f + (e + 1) % 3]
						var on := Vector2(c[i * 2] - c[j * 2], c[i * 2 + 1] - c[j * 2 + 1]).length()
						var mouth := v[i].y > 1.65 and v[i].z > 0.02
						if not mouth and on > 0.02 and on > 10.0 * v[i].distance_to(v[j]):
							torn += 1
							break
				_check(torn == 0, "%s %s, level %d: the skin keeps to its pictures (%d torn triangles of %d)"
						% [code, levels.get_surface_name(s), l, torn, index.size() / 3])
		_check(seen >= 8, "%s has far-off levels of its skin and scalp (%d)" % [code, seen])


## Far off, the guernsey's neck and armholes stay where they are. They drew back up to 6 cm, and the grass showed through
## behind the neck (the Giants', 2026-12-23): the simplifier took the cloth's inside for the other half of a closed shape.
func _test_far_off_edges() -> void:
	var body := _body()
	_check(body != null, "the player's body is here")
	for code in ["GWS", "CANB", "HAW", "PAD", "MEL"]:
		var levels: ImporterMesh = Oval._levels(Oval._kit_edges(Oval.club_body(body, code)))
		var seen := 0
		for s in range(levels.get_surface_count()):
			if levels.get_surface_name(s) != Oval.GUERNSEY_SURFACE:
				continue
			var a := levels.get_surface_arrays(s)
			var whole := _open_edges(a, a[Mesh.ARRAY_INDEX], 1.2)
			_check(whole.size() > 200, "%s's guernsey has a neck and armholes (%d edges)" % [code, whole.size() / 2])
			for l in range(levels.get_surface_lod_count(s)):
				var size := levels.get_surface_lod_size(s, l)
				if size > 0.05:
					continue
				seen += 1
				var far := _open_edges(a, levels.get_surface_lod_indices(s, l), 1.1)
				var worst := 0.0
				for i in range(0, whole.size(), 2):
					var near := INF
					for j in range(0, far.size(), 2):
						near = minf(near, whole[i].distance_squared_to(
								Geometry3D.get_closest_point_to_segment(whole[i], far[j], far[j + 1])))
					worst = maxf(worst, sqrt(near))
				_check(worst < EDGE_HOLD, "%s, level %d: the neck and armholes hold (%.1f mm off)" % [code, l, worst * 1000.0])
		_check(seen >= 3, "%s has far-off levels of its guernsey (%d)" % [code, seen])


## All of his skin under the guernsey gives way to the cloth on it, over the ribs as well as at the armholes: far off, skin
## and cloth are simplified each on its own, and a patch of his side came through the front of the Suns' guernsey.
func _test_hidden_skin() -> void:
	var body := _body()
	for code in CLUBS:
		var m := Oval._kit_edges(Oval.club_body(body, code)) as ArrayMesh
		var hidden := 0
		var stays := 0
		for s in range(m.get_surface_count()):
			if Oval._surface_name(m, s) != Oval.SKIN_SURFACE:
				continue
			var a := m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var edge: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
			for i in range(v.size()):
				if uv[i].x >= Oval.TUCKED or v[i].y > 1.3:
					continue
				hidden += 1
				if edge[i * 4 + 3] < Oval.SKIN + Oval.TUCK * 0.99:
					stays += 1
		_check(hidden > 200 and stays == 0, "%s: the skin under the guernsey gives way (%d of %d points don't)" % [code, stays, hidden])


## The open edges of the guernsey's outside drawn by index, from low (m) up: the two ends of each, one after the other.
func _open_edges(a: Array, index: PackedInt32Array, low: float) -> PackedVector3Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var edge: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	var far_off := index != (a[Mesh.ARRAY_INDEX] as PackedInt32Array)
	var count := {}
	for f in range(0, index.size(), 3):
		var i := index[f]
		var j := index[f + 1]
		var k := index[f + 2]
		# Not its inside: by its mark or, far off, facing in. The rim (the cloth's thickness round the armholes) is its edge.
		var mark := maxf(edge[i * 4 + 3], maxf(edge[j * 4 + 3], edge[k * 4 + 3]))
		var out_way := (v[k] - v[i]).cross(v[j] - v[i]).dot(n[i] + n[j] + n[k])
		if is_equal_approx(mark, Oval.LINED) or (far_off and mark < 1.1 and out_way < 0.0):
			continue
		for e in range(3):
			var p := v[index[f + e]]
			var q := v[index[f + (e + 1) % 3]]
			var key := [p, q] if p < q else [q, p]
			count[key] = int(count.get(key, 0)) + 1
	var out := PackedVector3Array()
	for key: Array in count:
		if count[key] == 1 and minf(key[0].y, key[1].y) > low:
			out.append(key[0])
			out.append(key[1])
	return out


## Thin lines of the guernsey's colour ran across the back of the neck at the match camera (2026-12-23): on bare skin the
## distance to the guernsey's edge dropped a metre within one triangle, which a pixel's softening read as a wide edge.
func _test_bare_neck() -> void:
	var body := _body()
	_check(body != null, "the player's body is here")
	for code in CLUBS + ["CANB"]:
		var worn: Mesh = Oval._kit_edges(Oval.club_body(body, code))
		var seen := 0
		var jumps := 0
		for s in range(worn.get_surface_count()):
			if Oval._surface_name(worn, s) != Oval.SKIN_SURFACE:
				continue
			var a := worn.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var edge: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
			var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for f in range(0, index.size(), 3):
				var bare := true
				var outrun := 0.0
				for e in range(3):
					var i := index[f + e]
					var j := index[f + (e + 1) % 3]
					bare = bare and minf(edge[i * 4], edge[i * 4 + 1]) < 0.0
					var far := maxf(absf(edge[i * 4] - edge[j * 4]), absf(edge[i * 4 + 1] - edge[j * 4 + 1]))
					outrun = maxf(outrun, far - v[i].distance_to(v[j]))
				seen += int(bare)
				jumps += int(bare and outrun > 0.01)
		_check(seen > 1000 and jumps == 0, "%s: no thin lines on the bare skin (%d of %d triangles)" % [code, jumps, seen])


## Arms up, the shoulder dropped away from under the strap, which stood 2 to 5 cm off it (2026-12-23): the strap followed
## the upper arm by a tenth and the skin under it by four tenths. Over the shoulder it holds to that skin (arms_up.py).
func _test_strap_on_the_shoulder() -> void:
	var body := _body()
	_check(body != null, "the player's body is here")
	var man := (load(BODY) as PackedScene).instantiate()
	var sk := man.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var worn_by: MeshInstance3D = null
	for n in man.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).mesh == body:
			worn_by = n
	root.add_child(man)
	for bone in ARMS_UP:
		sk.set_bone_pose_rotation(sk.find_bone(bone), (ARMS_UP[bone] as Quaternion).normalized())
	sk.force_update_all_bone_transforms()
	var to: Array[Transform3D] = []
	for i in range(worn_by.skin.get_bind_count()):
		var bone := worn_by.skin.get_bind_bone(i)
		if bone < 0:
			bone = sk.find_bone(worn_by.skin.get_bind_name(i))
		to.append(sk.get_bone_global_pose(bone) * worn_by.skin.get_bind_pose(i))
	var joints: Array[Vector3] = []
	for side in ["l", "r"]:
		joints.append(sk.get_bone_global_pose(sk.find_bone("upperarm_" + side)).origin)
	for code in CLUBS + ["CANB"]:
		var worn: Mesh = Oval._kit_edges(Oval.club_body(body, code))
		var rim := PackedVector3Array()
		var skin := PackedVector3Array()
		for s in range(worn.get_surface_count()):
			var what: String = Oval._surface_name(worn, s)
			if what in [Oval.SKIN_SURFACE, Oval.GUERNSEY_SURFACE]:
				var a := worn.surface_get_arrays(s)
				var at := _posed(a, to)
				if what == Oval.SKIN_SURFACE:
					skin = _on_the_shoulders(at, a[Mesh.ARRAY_INDEX], joints)
					continue
				var edge: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
				for i in range(at.size()):
					if edge[i * 4 + 1] < 0.02 and edge[i * 4 + 3] < 1.1 and _over(at[i], joints, 0.09, 0.03):
						rim.append(at[i])
		var gaps := PackedFloat32Array()
		for p in rim:
			var least := 1.0
			for q in skin:
				least = minf(least, p.distance_squared_to(q))
			gaps.append(sqrt(least))
		gaps.sort()
		var middle := gaps[gaps.size() / 2] if gaps.size() > 0 else 1.0
		var most := STRAP_GAP_WIDE if code in WIDE_SHOULDERS else STRAP_GAP
		_check(gaps.size() > 50 and middle < most, "%s: the strap lies on the shoulder (%d points, %.1f mm off it)"
				% [code, gaps.size(), middle * 1000.0])
	man.queue_free()


## Within reach of a shoulder's joint, seen from above, and no lower than this below it.
func _over(p: Vector3, joints: Array[Vector3], reach: float, below: float) -> bool:
	for j in joints:
		if p.y > j.y - below and Vector2(p.x - j.x, p.z - j.z).length() < reach:
			return true
	return false


## A surface's points where the bones take them.
func _posed(a: Array, to: Array[Transform3D]) -> PackedVector3Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var shares: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var out := PackedVector3Array()
	out.resize(v.size())
	for i in range(v.size()):
		var p := Vector3.ZERO
		for k in range(i * per, i * per + per):
			if shares[k] > 0.0:
				p += to[bones[k]] * v[i] * shares[k]
		out[i] = p
	return out


## The skin of the shoulders as points close together: the corners, sides and middles of its triangles.
func _on_the_shoulders(at: PackedVector3Array, index: PackedInt32Array, joints: Array[Vector3]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for f in range(0, index.size(), 3):
		var a := at[index[f]]
		var b := at[index[f + 1]]
		var c := at[index[f + 2]]
		if _over(a, joints, 0.13, 0.08):
			out.append_array([a, (a + b) / 2.0, (b + c) / 2.0, (c + a) / 2.0, (a + b + c) / 3.0])
	return out


## Triangles that cover over three times as much of the pattern as is usual for their size.
func _torn(a: Array, index: PackedInt32Array) -> int:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM3]
	var pull := PackedFloat32Array()
	for f in range(0, index.size(), 3):
		var most := 0.0
		for e in range(3):
			var i := index[f + e]
			var j := index[f + (e + 1) % 3]
			var on := Vector2(c[i * 2] - c[j * 2], c[i * 2 + 1] - c[j * 2 + 1]).length()
			most = maxf(most, on / maxf(v[i].distance_to(v[j]), 1e-5))
		pull.append(most)
	var sorted := pull.duplicate()
	sorted.sort()
	var torn := 0
	for p in pull:
		torn += int(p > sorted[sorted.size() / 2] * 3.0)
	return torn


## The shorts stay inside the guernsey where it hangs over them (Oval3D.SHORTS_LINE, fit.py), on every build.
func _shorts_inside(m: Mesh, who: String) -> void:
	var cloth := _edge(m, Oval.GUERNSEY_SURFACE)
	var shorts := _edge(m, Oval.SHORTS_SURFACE)
	_check(cloth.size() == 5 * 4 and shorts.size() == cloth.size(), "%s: the hem is measured on five builds" % who)
	for i in range(mini(cloth.size(), shorts.size())):
		_check(shorts[i].x < cloth[i].x and shorts[i].y < cloth[i].y, "%s, build %d, height %d: the shorts are inside the guernsey (%s, %s)"
				% [who, i / 4, i % 4, shorts[i], cloth[i]])


## How far a surface stands out to the sides and to the front, in four bands of height from 1.02 to 1.10 m, on each build.
func _edge(m: Mesh, surface: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in range(m.get_surface_count()):
		if Oval._surface_name(m, s) != surface:
			continue
		var rest: PackedVector3Array = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		var builds := [rest]
		var sets := m.surface_get_blend_shape_arrays(s)
		for b in range(sets.size()):
			if str((m as ArrayMesh).get_blend_shape_name(b)) in ["short", "tall", "light", "heavy"]:
				builds.append(sets[b][Mesh.ARRAY_VERTEX])
		for v: PackedVector3Array in builds:
			var band := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
			for i in range(rest.size()):
				var h := int(floor((rest[i].y - 1.02) / 0.02))
				if h >= 0 and h < 4:
					band[h] = band[h].max(Vector2(absf(v[i].x), v[i].z))
			out.append_array(band)
	return out


## The players' shared body, before a club's cut.
func _body() -> Mesh:
	var scene := load(BODY) as PackedScene
	_check(scene != null, "The players' body loads (tools/epic_assets.sh fetch)")
	if scene == null:
		return null
	var man := scene.instantiate()
	var body: Mesh = null
	for n in man.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).mesh
		if _guernsey(m) >= 0:
			body = m
	_check(body != null, "The body wears a guernsey")
	man.free()
	return body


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
