class_name Oval3DScreens
extends Node3D
## The ground's big screens and its fence signs, live in the 3D match (row 202 2b).
##
## Screens: a ground model's screen faces (a surface whose material or node is named as a screen
## or scoreboard face, SCREEN_NAMES) are found when the match is built, and a flat face is laid
## over each, just in front, so the model's own UVs never matter. Every face shows
## the same picture: both clubs in their colours with goals, behinds and points, and the quarter
## and minute under them; after a goal, a GOAL card in the scorer's colours with his number and
## name, and while the TV replays the goal the replay itself plays on it (the camera the TV is
## using, drawn small). The picture is redrawn only when it changes, except during a replay.
##
## Fence signs: a ring of boards standing a metre in front of the boundary fence, round every
## ground, each board in one club's colours with its name, home and away in turn.
##
## How the club looks never changes a result (design bible): nothing here reads back into play.

## A surface whose material, or the node holding it, has one of these names is a screen face.
const SCREEN_NAMES := ["screen", "screen_off", "screens", "scorefront", "scoreboard",
		"scoreboard_n", "north_scoreboard_mat", "south_scoreboard_mat", "board_front", "sbface"]
## Faces smaller than this (m^2) are not screens (a sign, a sliver of the frame).
const MIN_AREA := 4.0
## Triangles more than this far (m) from a screen's first triangle belong to another screen.
const SCREEN_SPAN := 30.0
## The face is laid this far (m) in front of the model's screen, clear of its frame and posts.
const LIFT := 0.3
## The screen picture's height in pixels; its width follows the screen's shape.
const FACE_H := 320
## s (real time) the GOAL card stays up after a goal when no replay is shown.
const GOAL_HOLD := 10.0
## The replay drawn on the screens, in pixels.
const REPLAY_PX := Vector2i(320, 180)

## The boards: how far in front of the fence they stand, how tall, how long each is (m).
const SIGN_INSET := GroundModels.SIGNS_IN
## How tall each board is (m).
const SIGN_H := 0.9
## About how long each board is (m); the count is rounded to an even number.
const SIGN_LEN := 9.0
## Metres the top sits back from the foot.
const SIGN_LEAN := 0.12   # m the top sits back from the foot
## One board's picture, in pixels.
const SIGN_PX := Vector2i(1152, 112)  # one board's picture

## The home club's code.
var home := ""
## The away club's code.
var away := ""
## The face laid over each screen (MeshInstance3D).
var faces: Array = []          # MeshInstance3D per screen
## The ring of fence signs.
var signs: MeshInstance3D
## What the screens show: each club's goals and behinds, the clock line, and a goal's
## {side, who, num} while its card is up ({} otherwise).
var goals := [0, 0]
## Each club's behinds.
var behinds := [0, 0]
## The clock line ("Q2 14'", or a break's name).
var clock := ""
## The goal whose card is up: {side, who, num}, {} for none.
var goal := {}
## The replay's picture while one plays, else null.
var replay: Texture2D = null   # the replay's picture while one plays
## Each screen's picture (SubViewport), drawn by its _Face.
var _vps: Array = []           # each screen's picture (SubViewport), drawn by its _Face
## Both clubs' boards, side by side.
var _sign_vp: SubViewport      # both clubs' boards, side by side
## The replay, drawn small for the screens.
var _replay_vp: SubViewport    # the replay, drawn small for the screens
## The replay's camera, following the TV camera.
var _replay_cam: Camera3D
## Seconds the GOAL card has left when no replay holds it.
var _goal_left := 0.0          # s the GOAL card has left when no replay holds it
## Whether a replay is playing on the screens.
var _replaying := false


## Lays the faces over `ground`'s screens (a node already in the tree, under `oval`) and the
## ring of boards inside `fence` (half length and width of the boundary fence, m). With no
## clubs (the ground inspector) nothing is built: the model shows its own screens. On a traced ground
## `fence_shape` is its fence's Fourier radius (GroundModels.match_fence_shape) and the boards follow that.
func build(oval: Node3D, ground: Node3D, fence: Vector2, p_home: String, p_away: String,
		fence_shape := PackedFloat32Array()) -> void:
	home = p_home
	away = p_away
	name = "Screens"
	if home == "" or away == "":
		return
	if ground != null:
		for f in find_faces(oval, ground):
			_add_face(f)
	_make_signs(fence, fence_shape)


## Every screen face under `ground`, in `oval`'s own space: [{centre, normal, right, up, w, h}],
## facing the middle of the ground.
static func find_faces(oval: Node3D, ground: Node3D) -> Array:
	var tris := []  # [a, b, c, normal toward the middle, area]
	var to_oval := oval.global_transform.affine_inverse()
	for mi in _meshes(ground):
		var m: Mesh = mi.mesh
		if m == null:
			continue
		var node_hit := _is_screen_name(str(mi.name)) or _is_screen_name(str(mi.get_parent().name))
		var xf: Transform3D = to_oval * mi.global_transform
		# A screens node that names its face by material (the MCG's "screens" holds the face, its
		# frame, glass and housing) gives only that face: the rest is not screen.
		var by_mat := false
		for s in m.get_surface_count():
			var sm: Material = mi.get_surface_override_material(s)
			if sm == null:
				sm = m.surface_get_material(s)
			if sm != null and _is_screen_name(sm.resource_name):
				by_mat = true
		for s in m.get_surface_count():
			var mat: Material = mi.get_surface_override_material(s)
			if mat == null:
				mat = m.surface_get_material(s)
			var hit := (node_hit and not by_mat) or (mat != null and _is_screen_name(mat.resource_name))
			if not hit:
				continue
			var bezel := _bezel_of(mi)
			var arr: Array = m.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := idx.size() if not idx.is_empty() else v.size()
			for i in range(0, n - 2, 3):
				var a: Vector3 = xf * v[idx[i] if not idx.is_empty() else i]
				var b: Vector3 = xf * v[idx[i + 1] if not idx.is_empty() else i + 1]
				var c: Vector3 = xf * v[idx[i + 2] if not idx.is_empty() else i + 2]
				var cr := (b - a).cross(c - a)
				var area := cr.length() * 0.5
				if area < 0.01:
					continue
				var nrm := cr.normalized()
				var mid := (a + b + c) / 3.0
				var inward := Vector3(-mid.x, 0.0, -mid.z).normalized()
				if nrm.dot(inward) < 0.0:
					nrm = -nrm
				# Upright, and turned to the ground (a screen's sides and top are not its face).
				if absf(nrm.y) > 0.35 or nrm.dot(inward) < 0.4:
					continue
				tris.append([a, b, c, nrm, area, mid, bezel])
	# Group into screens: a triangle joins the first screen it lies near.
	var groups := []
	for t in tris:
		var put := false
		for g in groups:
			if (g["first"] as Vector3).distance_to(t[5]) < SCREEN_SPAN:
				g["tris"].append(t)
				put = true
				break
		if not put:
			groups.append({"first": t[5], "tris": [t], "bezel": t[6]})
	var out := []
	for g in groups:
		var area := 0.0
		var nsum := Vector3.ZERO
		for t in g["tris"]:
			area += float(t[4])
			nsum += (t[3] as Vector3) * float(t[4])
		if area < MIN_AREA:
			continue
		var nrm := Vector3(nsum.x, 0.0, nsum.z).normalized()
		var right := (-nrm).cross(Vector3.UP).normalized()
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var front := -INF
		for t in g["tris"]:
			for k in 3:
				var p: Vector3 = t[k]
				var q := Vector2(p.dot(right), p.y)
				lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
				hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
				front = maxf(front, p.dot(nrm))
		var w := hi.x - lo.x
		var h := hi.y - lo.y
		if w < 2.0 or h < 1.0:
			continue
		var mid2 := (lo + hi) * 0.5
		# The centre: across and up from the rectangle, out to the screen's front plane.
		var centre := right * mid2.x + Vector3.UP * mid2.y
		var c0 := centre - nrm * centre.dot(nrm) + nrm * (front + LIFT)
		out.append({"centre": c0, "normal": nrm, "right": right, "up": Vector3.UP, "w": w, "h": h, "bezel": g["bezel"]})
	# A piece of a screen found apart from it (its side panel, a second strip of its face) is
	# not a screen of its own: a face whose middle lies on a bigger face is dropped.
	out.sort_custom(func(p, q): return float(p["w"]) * float(p["h"]) > float(q["w"]) * float(q["h"]))
	var kept := []
	for f in out:
		var inside := false
		for k in kept:
			var d: Vector3 = f["centre"] - k["centre"]
			if absf(d.dot(k["right"])) < float(k["w"]) * 0.5 + 1.0 and absf(d.y) < float(k["h"]) * 0.5 + 1.0 \
					and absf(d.dot(k["normal"])) < 4.0:
				inside = true
				break
		if not inside:
			kept.append(f)
	return kept


## Whether s, less any trailing count Godot adds to a duplicate name, is in SCREEN_NAMES.
static func _is_screen_name(s: String) -> bool:
	var k := s.to_lower()
	# Godot suffixes duplicate node names ("screen2", "screen_001"): ignore a trailing count.
	while k.length() > 0 and (k[-1].is_valid_int() or k[-1] == "_" or k[-1] == "."):
		k = k.substr(0, k.length() - 1)
	return SCREEN_NAMES.has(k)


## The drawn bezel's share of a screen's width as its ground sets it (meta "screen_bezel" on the mesh or above it, from
## GroundModels.SCREEN_BEZEL), else -1: _Face.BEZEL.
static func _bezel_of(n: Node) -> float:
	while n != null:
		if n.has_meta("screen_bezel"):
			return float(n.get_meta("screen_bezel"))
		n = n.get_parent()
	return -1.0


## Every MeshInstance3D at or under n.
static func _meshes(n: Node) -> Array:
	var out := []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


## Lays a face over screen f: its own picture, FACE_H high and as wide as the screen's shape,
## shown unshaded on a quad of the screen's size.
func _add_face(f: Dictionary) -> void:
	var w := float(f["w"])
	var h := float(f["h"])
	var vp := SubViewport.new()
	vp.name = "Picture%d" % faces.size()
	vp.size = Vector2i(int(FACE_H * clampf(w / h, 0.8, 4.0)), FACE_H)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var board := _Face.new()
	board.screens = self
	if float(f.get("bezel", -1.0)) >= 0.0:
		board.bezel = float(f["bezel"])
	board.size = Vector2(vp.size)
	vp.add_child(board)
	_vps.append(vp)
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.name = "Face%d" % faces.size()
	mi.mesh = q
	mi.transform = Transform3D(Basis(f["right"], f["up"], f["normal"]), f["centre"])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vp.get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	faces.append(mi)


## The clock line's words on the big screen: {box: the quarter's box; left: the minute at the left, "" for none}.
## "Q3 18'" -> {box "3rd QTR", left "18th min"}; "ET 5'" -> {box "EXTRA TIME", left "5th min"}; a break's name
## ("3/4 time") -> {box "3/4 TIME", left ""}.
static func clock_words(p_clock: String) -> Dictionary:
	var c := p_clock.strip_edges()
	var m := RegEx.create_from_string("^Q(\\d)\\s+(\\d+)'?$").search(c)
	if m != null:
		return {"box": "%s QTR" % ordinal(int(m.get_string(1))), "left": "%s min" % ordinal(int(m.get_string(2)))}
	m = RegEx.create_from_string("^ET\\s+(\\d+)'?$").search(c)
	if m != null:
		return {"box": "EXTRA TIME", "left": "%s min" % ordinal(int(m.get_string(1)))}
	return {"box": c.to_upper(), "left": ""}


## 1 -> "1st", 12 -> "12th", 22 -> "22nd".
static func ordinal(n: int) -> String:
	var suf := "th"
	if n % 100 < 11 or n % 100 > 13:
		suf = {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
	return "%d%s" % [n, suf]


## The score as the scoreboard shows it: goals and behinds each side, and the clock line
## ("Q2 14'", or a break's name).
func show_score(p_goals: Array, p_behinds: Array, p_clock: String) -> void:
	goals = [int(p_goals[0]), int(p_goals[1])]
	behinds = [int(p_behinds[0]), int(p_behinds[1])]
	clock = p_clock
	_redraw()


## A goal: the GOAL card in the scorer's colours, his number and name.
func show_goal(side: int, who: String, num: int) -> void:
	goal = {"side": side, "who": who, "num": num}
	_goal_left = GOAL_HOLD
	_redraw()


## Each frame: the GOAL card's time, and the replay while the TV shows one (`tv_cam`, the
## camera filming it).
func frame(wall: float, replaying: bool, tv_cam: Camera3D) -> void:
	if faces.is_empty():
		return
	if replaying:
		if _replay_vp == null:
			_make_replay()
		_replay_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_replay_cam.global_transform = tv_cam.global_transform
		_replay_cam.fov = tv_cam.fov
		if not _replaying:
			replay = _replay_vp.get_texture()
			for vp: SubViewport in _vps:
				vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				vp.get_child(0).queue_redraw()
		_replaying = true
		return
	if _replaying:
		# The replay is over: the GOAL card a little longer, then the score.
		_replaying = false
		replay = null
		_replay_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_goal_left = minf(_goal_left, 3.0)
		_redraw()
	if not goal.is_empty():
		_goal_left -= wall
		if _goal_left <= 0.0:
			goal = {}
			_redraw()


## Redraws every screen's picture (once each, unless a replay keeps them drawing).
func _redraw() -> void:
	for vp: SubViewport in _vps:
		vp.get_child(0).queue_redraw()
		if not _replaying:
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## Makes the replay's small picture and its camera, and moves the screen faces to a layer that
## camera does not draw.
func _make_replay() -> void:
	_replay_vp = SubViewport.new()
	_replay_vp.name = "ScreenReplay"
	_replay_vp.size = REPLAY_PX
	_replay_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_replay_vp)
	_replay_cam = Camera3D.new()
	_replay_cam.top_level = true
	_replay_cam.far = 900.0
	# The screens are not drawn in the replay they show (no picture inside the picture). The
	# land round the ground sits on the towers' surroundings layer, so the replay draws it too.
	_replay_cam.cull_mask = 1 | Oval3DTowers.SURROUND_LAYER | GroundModels.ROOF_LAYER | Oval3DMirror.FILM_LAYER
	_replay_vp.add_child(_replay_cam)
	_replay_cam.current = true
	for f in faces:
		(f as MeshInstance3D).layers = 2


# --- Fence signs ---------------------------------------------------------------------------

## The ring of fence signs SIGN_INSET in from the fence (the ellipse, or the traced shape when
## given): an even count of boards, home and away in turn, each in pieces that follow the curve,
## with a plain dark back.
func _make_signs(fence: Vector2, shape := PackedFloat32Array()) -> void:
	_sign_vp = SubViewport.new()
	_sign_vp.name = "SignPicture"
	_sign_vp.size = Vector2i(SIGN_PX.x * 2, SIGN_PX.y)
	_sign_vp.disable_3d = true
	_sign_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_sign_vp)
	var art := _Signs.new()
	art.home = home
	art.away = away
	art.size = Vector2(_sign_vp.size)
	_sign_vp.add_child(art)
	var a := fence.x - SIGN_INSET
	var b := fence.y - SIGN_INSET
	# Board ends spaced evenly along the ellipse, or the traced fence SIGN_INSET in (by arc length).
	var ring := PackedVector2Array()
	var steps := 2048
	var lens := PackedFloat32Array([0.0])
	for i in steps + 1:
		var t := TAU * float(i) / steps
		if shape.is_empty():
			ring.append(Vector2(a * cos(t), b * sin(t)))
		else:
			ring.append(Vector2(cos(t), sin(t)) * (MatchMotion.series_r(shape, t) - SIGN_INSET))
		if i > 0:
			lens.append(lens[i - 1] + ring[i].distance_to(ring[i - 1]))
	var total := lens[steps]
	var count := maxi(2, int(round(total / SIGN_LEN / 2.0)) * 2)  # even: home and away in turn
	var front := SurfaceTool.new()
	front.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := SurfaceTool.new()
	back.begin(Mesh.PRIMITIVE_TRIANGLES)
	var j := 0
	var seg := 6  # pieces per board, so it follows the curve
	for k in count:
		var u0 := 0.0 if k % 2 == 0 else 0.5
		var pts := []
		for s in seg + 1:
			var want := total * (float(k) + float(s) / seg) / count
			while j < steps - 1 and lens[j + 1] < want:
				j += 1
			var f := (want - lens[j]) / maxf(0.0001, lens[j + 1] - lens[j])
			pts.append(ring[j].lerp(ring[j + 1], f))
		for s in seg:
			var p0: Vector2 = pts[s]
			var p1: Vector2 = pts[s + 1]
			var o0 := p0.normalized() * SIGN_LEAN
			var o1 := p1.normalized() * SIGN_LEAN
			var a0 := Vector3(p0.x, 0.0, p0.y)
			var a1 := Vector3(p1.x, 0.0, p1.y)
			var t0 := Vector3(p0.x + o0.x, SIGN_H, p0.y + o0.y)
			var t1 := Vector3(p1.x + o1.x, SIGN_H, p1.y + o1.y)
			var ua := u0 + 0.5 * float(s) / seg
			var ub := u0 + 0.5 * float(s + 1) / seg
			var inward := -Vector3(p0.x + p1.x, 0.0, p0.y + p1.y).normalized()
			_quad(front, a0, a1, t1, t0, inward, Vector2(ua, 1.0), Vector2(ub, 1.0), Vector2(ub, 0.0), Vector2(ua, 0.0))
			var d0 := -inward * 0.04
			_quad(back, a0 + d0, a1 + d0, t1 + d0, t0 + d0, -inward, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	var mesh := front.commit()
	back.commit(mesh)
	signs = MeshInstance3D.new()
	signs.name = "FenceSigns"
	signs.mesh = mesh
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = _sign_vp.get_texture()
	fm.emission_enabled = true
	fm.emission_texture = _sign_vp.get_texture()
	fm.emission_energy_multiplier = 0.35
	fm.roughness = 0.7
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	signs.set_surface_override_material(0, fm)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.13, 0.14, 0.15)
	bm.roughness = 0.9
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	signs.set_surface_override_material(1, bm)
	add_child(signs)


## Adds quad a, b, c, d to st as two triangles, with normal n and each corner's UV.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	for pair in [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]:
		st.set_normal(n)
		st.set_uv(pair[1])
		st.add_vertex(pair[0])


## The text colour that reads on `bg`: the club's other colour when it stands out, else white
## or near-black.
static func ink_on(bg: Color, other: Color) -> Color:
	if _contrast(bg, other) >= 3.0:
		return other
	return Color.WHITE if _contrast(bg, Color.WHITE) >= _contrast(bg, Color(0.07, 0.07, 0.08)) else Color(0.07, 0.07, 0.08)


## The contrast ratio of colours a and b by their luminance.
static func _contrast(a: Color, b: Color) -> float:
	var la := a.get_luminance() + 0.05
	var lb := b.get_luminance() + 0.05
	return maxf(la, lb) / minf(la, lb)


## The screen picture: the scoreboard, or the GOAL card (with the replay under it while one plays).
class _Face:
	extends Control
	## The screens whose state this draws.
	var screens: Oval3DScreens
	## The scoreboard's background.
	const BG := Color(0.035, 0.04, 0.05)
	## The dark bezel round the lit picture, a share of the face's width, at the sides and the top
	## (the MCG's screen in the R2 photo, row by row: 27 px left, 24 px right of a 1086 px face).
	const BEZEL := 0.0235
	## This face's bezel: BEZEL unless its ground sets its own (GroundModels.SCREEN_BEZEL; the MCG's 0).
	var bezel := BEZEL

	## The scoreboard: each club's band with its name, goals.behinds and points, and the clock line
	## under them; the GOAL card instead while one is up.
	func _draw() -> void:
		var home := screens.home
		var away := screens.away
		var goals: Array = screens.goals
		var behinds: Array = screens.behinds
		var clock := screens.clock
		var font: Font = UiKit.BOLD
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO, size), BG)
		if not screens.goal.is_empty():
			_draw_goal(font, w, h)
			return
		# Two club rows, then the clock's bar (CLOCK_BAR of the face); the rows take the rest, 4% apart.
		var row_h := h * (0.86 - CLOCK_BAR) * 0.5
		for side in 2:
			var code := home if side == 0 else away
			var cols: Array = GameDB.club_colours(code)
			var y := h * 0.06 + side * (row_h + h * 0.04)
			# The colour runs out to the screen's thin dark bezel, as the real screen is lit to its edges
			# (the top band from the bezel down); the text below keeps its own margins from y.
			var bz := w * bezel
			var top := bz if side == 0 else y
			draw_rect(Rect2(bz, top, w - 2.0 * bz, y + row_h - top), cols[0])
			var ink: Color = Oval3DScreens.ink_on(cols[0], cols[1])
			# The score on the right, then the name in the room left of it: the club's short
			# name on a narrow screen, shrinking only if even that will not fit.
			var line := "%d.%d" % [goals[side], behinds[side]]
			var pts := str(int(goals[side]) * 6 + int(behinds[side]))
			var sfs := int(row_h * 0.62)
			var gap := w * 0.035
			while sfs > 12 and font.get_string_size(pts, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x \
					+ font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sfs * 0.8)).x + gap > w * 0.52:
				sfs -= 2
			var pts_w := font.get_string_size(pts, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
			var line_w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sfs * 0.8)).x
			var pts_x := w * 0.95 - pts_w
			var line_x := pts_x - gap - line_w
			var sb := y + row_h * 0.5 + font.get_ascent(sfs) * 0.36
			draw_string(font, Vector2(line_x, sb), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sfs * 0.8), ink)
			draw_string(font, Vector2(pts_x, sb), pts, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, ink)
			var room := line_x - gap - w * 0.06
			var fs := int(row_h * 0.52)
			var nm := GameDB.club_name(code).to_upper()
			if font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
				nm = GameDB.club_short(code).to_upper()
			while fs > 12 and font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
				fs -= 2
			var base := y + row_h * 0.5 + font.get_ascent(fs) * 0.36
			draw_string(font, Vector2(w * 0.06, base), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		_draw_clock(font, w, h, clock)

	## The GOAL card in the scorer's colours with his number and name; during a replay, the replay with
	## that line on a band at its foot.
	func _draw_goal(font: Font, w: float, h: float) -> void:
		var goal: Dictionary = screens.goal
		var replay: Texture2D = screens.replay
		var home := screens.home
		var away := screens.away
		var side := int(goal.get("side", 0))
		var code := home if side == 0 else away
		var cols: Array = GameDB.club_colours(code)
		draw_rect(Rect2(Vector2.ZERO, size), cols[0])
		var ink: Color = Oval3DScreens.ink_on(cols[0], cols[1])
		if replay != null:
			# The replay fills the screen; GOAL and the scorer on a band of his colours at its foot.
			draw_texture_rect(replay, Rect2(Vector2.ZERO, size), false)
			var band := Rect2(0, h * 0.74, w, h * 0.26)
			draw_rect(band, cols[0])
			var fs := int(h * 0.15)
			var who := str(goal.get("who", ""))
			var line := "GOAL  #%d %s" % [int(goal.get("num", 0)), who.to_upper()] if who != "" else "GOAL"
			while fs > 12 and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w * 0.92:
				fs -= 2
			draw_string(font, Vector2(0, band.position.y + band.size.y * 0.5 + font.get_ascent(fs) * 0.36),
					line, HORIZONTAL_ALIGNMENT_CENTER, w, fs, ink)
			_draw_bezel(w, h)
			return
		var gfs := int(h * 0.46)
		while gfs > 12 and font.get_string_size("GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, gfs).x > w * 0.9:
			gfs -= 2
		draw_string(font, Vector2(0, h * 0.55), "GOAL", HORIZONTAL_ALIGNMENT_CENTER, w, gfs, ink)
		var who := str(goal.get("who", ""))
		if who != "":
			var line := "#%d  %s" % [int(goal.get("num", 0)), who.to_upper()]
			var fs := int(h * 0.15)
			while fs > 12 and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w * 0.92:
				fs -= 2
			draw_string(font, Vector2(0, h * 0.84), line, HORIZONTAL_ALIGNMENT_CENTER, w, fs, ink)
		_draw_bezel(w, h)

	## The bezel is the screen's hardware, so nothing shown covers it: a dark frame BEZEL x the
	## face's width all round (on the scoreboard the bands stop at it and its foot is the dark clock line).
	func _draw_bezel(w: float, h: float) -> void:
		var bz := w * bezel
		draw_rect(Rect2(0, 0, w, bz), BG)
		draw_rect(Rect2(0, h - bz, w, bz), BG)
		draw_rect(Rect2(0, 0, bz, h), BG)
		draw_rect(Rect2(w - bz, 0, bz, h), BG)

	## The clock's bar, a share of the face's height (the MCG's screen, 30 Jul 2017: 10.3%), and its colours: the
	## bar's dark navy (the MCG 2024 day photo, 45,47,58; a night photo reads it near-black, the camera's exposure, the
	## LEDs the same) and the quarter's box in pale yellow (255,255,175), as the photos measure.
	const CLOCK_BAR := 0.10
	const BAR_NAVY := Color8(45, 47, 58)
	const BOX_YELLOW := Color8(255, 255, 175)
	## The box's width, a share of the bar's (the 2017 photo).
	const BOX_W := 0.177

	## The clock line as the MCG's big screen draws it: a dark bar the face's width inside the bezel, the minute in
	## white at the left ("18th min", the Docklands 2011 screen's words: the match knows minutes, not seconds) and
	## the quarter in black on the pale yellow box at the right, the box the bar's full height. A break's short name
	## ("3/4 TIME") goes in the box in capitals, as the photo's "FINAL SCORE", with nothing at the left; on one line
	## (the photo's two lines read ~4 px at the goals camera, and the stand in front hides the box's top there).
	func _draw_clock(font: Font, w: float, h: float, clock: String) -> void:
		var bz := w * bezel
		var bar_h := h * CLOCK_BAR
		var y0 := h - bz - bar_h
		draw_rect(Rect2(bz, y0, w - 2.0 * bz, bar_h), BAR_NAVY)
		var words := Oval3DScreens.clock_words(clock)
		var word: String = words["box"]
		var bw := (w - 2.0 * bz) * BOX_W
		var box := Rect2(w - bz - bw, y0, bw, bar_h)
		draw_rect(box, BOX_YELLOW)
		# one line, the words filling ~78% of the box's width, as the photo's
		var fs := int(bar_h * 0.6)
		while fs > 8 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > bw * 0.78:
			fs -= 1
		draw_string(font, Vector2(box.position.x, y0 + bar_h * 0.5 + font.get_ascent(fs) * 0.36), word,
				HORIZONTAL_ALIGNMENT_CENTER, bw, fs, Color(0, 0, 0))
		var left: String = words["left"]
		if left != "":
			# the clock's figures 72% of the bar, as the photo's (58 of 80 px)
			var cfs := int(bar_h * 1.02)
			draw_string(font, Vector2(bz + w * 0.01, y0 + bar_h * 0.5 + font.get_ascent(cfs) * 0.36), left,
					HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, Color(1, 1, 1))
		_draw_bezel(w, h)


## The two boards' picture: the home club's on the left half, the away club's on the right.
class _Signs:
	extends Control
	## The home club's code.
	var home := ""
	## The away club's code.
	var away := ""

	## Each club's board on its half: its colour, a stripe of ink top and foot, and its name.
	func _draw() -> void:
		var font: Font = UiKit.BOLD
		var half := size.x * 0.5
		for side in 2:
			var code := home if side == 0 else away
			var cols: Array = GameDB.club_colours(code)
			var r := Rect2(side * half, 0, half, size.y)
			draw_rect(r, cols[0])
			# A thin stripe of the second colour along the top and the foot.
			var ink: Color = Oval3DScreens.ink_on(cols[0], cols[1])
			draw_rect(Rect2(r.position.x, 0, half, size.y * 0.08), ink)
			draw_rect(Rect2(r.position.x, size.y * 0.92, half, size.y * 0.08), ink)
			var nm := GameDB.club_name(code).to_upper()
			var fs := int(size.y * 0.62)
			while fs > 12 and font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > half * 0.86:
				fs -= 2
			draw_string(font, Vector2(r.position.x, size.y * 0.5 + font.get_ascent(fs) * 0.36), nm,
					HORIZONTAL_ALIGNMENT_CENTER, half, fs, ink)
