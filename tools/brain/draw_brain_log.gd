extends SceneTree
## The brain's position log drawn from above (footballing-brain N3 step B, TODO
## row 232): the ground at its real size, the 36 men in their guernseys, the
## ball and the clock, as one 1920 x 1080 picture. Pure 2D: it reads a position
## log (tools/balance/poslog.gd) and the brain's own ground (BrainGround), and
## never loads the 3D ground or the match engine.
##
##   godot --path . --script tools/brain/draw_brain_log.gd -- --log LOG OUT.png [SECONDS]
##   godot --path . --script tools/brain/draw_brain_log.gd -- --setup OUTDIR GROUND HOME AWAY SEED
##
## --log draws the frame of LOG (a *.poslog.jsonl) at SECONDS (default 0).
## --setup builds the brain's world for HOME v AWAY (club codes) on GROUND (a
## data/grounds.json name) with its dice seeded SEED, the men standing still,
## writes its log at 0.0 s to OUTDIR as <ground>_<HOME>_<AWAY>_<SEED>.poslog.jsonl
## and draws that file beside it, so the picture holds only what the log holds.
## Windowed: a headless run draws nothing. Looks only: nothing here changes a
## match.
##
## The whole ground is on the left, home kicking to the right. Each group of
## men too close to tell apart there gets a letter, a back standing on his man
## is drawn over him with a ring, and the group gets a close-up on the right
## showing only its own men, drawn large enough that no two of their discs
## touch, each named by the team screen's short position name; a group no
## close-up can show that way stops the picture, named. No man is ever drawn
## away from where the log has him. An arrow from the edge of a man's disc shows
## where he is running, one second of it at his speed (written past its head
## where it has room), measured from the frame before as the behaviour probe
## measures it (none across a set-up); the first frame has none.

const SIZE := Vector2i(1920, 1080)
## The whole ground's panel, and the column for the title, close-ups and key.
const MAIN := Rect2(16, 16, 1160, 1048)
const SIDE := Rect2(1192, 16, 712, 1048)
const TITLE_H := 112.0
const KEY_H := 92.0
const GAP := 10.0
## A close-up's caption: its letter, spread and scale, then who is in it. Its
## smallest size, and the most spare height a row of close-ups takes on.
const CAPTION_H := 40.0
const MIN_LOUPE_W := 160.0
const MIN_VIEW_H := 60.0
const MAX_EXTRA_H := 40.0
## Grass round the whole ground, in metres.
const MARGIN_M := 4.0
## A man: the game's own disc (PitchView.paint_disc), this radius in pixels, big
## enough for his number at the game's 13 px reading floor.
const DISC_PX := 12.0
## Close-ups: this many pixels a metre, more until the group's closest two
## discs stand CLEAR diameters apart, as far as the side column and the
## smallest scale bar allow.
const LOUPE_PX_M := 30.0
const CLEAR := 1.3
## Room kept round a close-up's discs (their shadows fall below them).
const LOUPE_PAD := 6.0
## A scale bar's longest length, and its lengths in metres, longest first, down
## to the millimetre the log keeps each place to.
const BAR_MAX_PX := 45.0
const BAR_STEPS := [1.0, 0.5, 0.25, 0.1, 0.05, 0.025, 0.01, 0.005, 0.0025, 0.001]
## An arrow is this many seconds of running; below STILL_MPS a man is standing.
const ARROW_S := 1.0
const STILL_MPS := 0.3
const FRAME_S := 0.1
const FONT_TITLE := 28
const FONT_SUB := 17
const FONT_NUM := 13
const FONT_LABEL := 13
const FONT_KEY := 15
const BG := Color("#101418")
const GRASS := Color("#2c5b35")
const LINE := Color(1, 1, 1, 0.85)
const TEXT := Color("#f2f2f2")
const TEXT_DIM := Color("#b9c1c9")
const FRAME := Color(1, 1, 1, 0.35)
const BALL := Color("#d8282e")
const SHADOW := Color(0, 0, 0, 0.45)
const OUTLINE := Color(0, 0, 0, 0.7)
const POSLOG := "res://tools/balance/poslog.gd"

var _data
var _ground
var _gdb
var _pv
var _font: Font
var _head: Dictionary = {}
var _frame: Dictionary = {}
## The frame 0.1 s before, {} for the first and for the first after a set-up.
var _prev: Dictionary = {}
var _after_setup := false
## [home club, away club] (codes), from the log's players by side.
var _clubs: Array = []
## [home kit, away kit], as the game's discs wear them (PitchView.kits_for).
var _kits: Array = []
var _post_gap := NAN
var _square_depth := NAN
## The ground's outline, its 50 m arcs, and the whole ground's scale.
var _outline := PackedVector2Array()
var _arcs: Array = []
var _scale := 1.0
## Groups of two or more men whose discs touch on the whole ground, in reading
## order, each [indices...].
var _groups: Array = []
## Each group's close-up scale, pixels a metre (set by _layout).
var _loupe_px: Array = []
## The team screen's slots by key: {abbr, role} (FormationView.SLOTS).
var _slots: Dictionary = {}


class Still:
	func think(i: int, view, _ground, _dice) -> Dictionary:
		return {"target": view.pos_of(i)}


func _initialize() -> void:
	_run.call_deferred()
	create_timer(300.0).timeout.connect(func(): printerr("DRAW TIMEOUT"); quit(1))


func _run() -> void:
	await process_frame
	_gdb = root.get_node("GameDB")
	_pv = load("res://scripts/ui/PitchView.gd")
	for s in load("res://scripts/ui/FormationView.gd").SLOTS:
		_slots[str(s["key"])] = s
	_data = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
	_font = ThemeDB.fallback_font
	var args := OS.get_cmdline_user_args()
	var fault := ""
	var png := ""
	if args.size() >= 3 and str(args[0]) == "--log":
		png = str(args[2])
		fault = _load(str(args[1]), float(args[3]) if args.size() > 3 else 0.0)
	elif args.size() >= 6 and str(args[0]) == "--setup":
		var made := _setup(str(args[1]), str(args[2]), str(args[3]), str(args[4]), int(args[5]))
		fault = str(made["fault"])
		png = str(made["png"])
		if fault == "":
			fault = _load(str(made["log"]), 0.0)
	else:
		fault = "usage: -- --log LOG OUT.png [SECONDS] | -- --setup OUTDIR GROUND HOME AWAY SEED"
	if fault == "":
		fault = await _capture(png)
	if fault != "":
		printerr("DRAW FAILED: " + fault)
		quit(1)
		return
	print("DRAWN %s (%s at %.1f s, %d close-ups)" % [png, str(_head.get("label", "")), float(_frame["t"]),
			_groups.size()])
	quit(0)


## Build the world, write its log at 0.0 s: {fault, log, png}.
func _setup(out_dir: String, ground_name: String, home: String, away: String, dice_seed: int) -> Dictionary:
	var out := {"fault": "", "log": "", "png": ""}
	var squad = load("res://scripts/sim/Squad.gd")
	var fv = load("res://scripts/ui/FormationView.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(ground_name, _data)
	var h = squad.new(_gdb.club_name(home), _gdb.club_list(home), true, home)
	var a = squad.new(_gdb.club_name(away), _gdb.club_list(away), false, away)
	var brain_log = load("res://scripts/sim/brain/BrainLog.gd").new()
	var minds: Array = []
	for i in 36:
		minds.append(Still.new())
	var w = load("res://scripts/sim/brain/BrainWorld.gd").make(_data, g, fv.assign(h.ground, h.bench),
			fv.assign(a.ground, a.bench), dice_seed, minds, brain_log)
	if not w.ok():
		out["fault"] = "the world was not built: %s" % str(w.problems)
		return out
	var stem := "%s_%s_%s_%d" % [ground_name.to_lower().replace(" ", "_"), home, away, dice_seed]
	DirAccess.make_dir_recursive_absolute(out_dir)
	out["log"] = out_dir.path_join(stem + ".poslog.jsonl")
	out["png"] = out_dir.path_join(stem + "_0.0s.png")
	out["fault"] = brain_log.write(str(out["log"]))
	return out


## Read the log at `path` and pick its frame at `seconds`; "" when ready to draw.
func _load(path: String, seconds: float) -> String:
	var read: Dictionary = load(POSLOG).read(path)
	if str(read.get("error", "")) != "":
		return "%s: %s" % [path, str(read["error"])]
	_head = read["header"]
	var frames: Array = []
	# Each frame: was there a set-up since the frame before? (The step across
	# one is no run, as the behaviour probe reads it.)
	var fresh: Array = []
	var placed := false
	for row in read["rows"]:
		var r: Dictionary = row
		if r.has("p"):
			frames.append(r)
			fresh.append(placed)
			placed = false
		elif str(r.get("e", "")) == "setup":
			placed = true
	var k := -1
	for n in frames.size():
		if absf(float(frames[n]["t"]) - seconds) < FRAME_S * 0.5:
			k = n
	if k < 0:
		return "%s has no frame at %.1f s" % [path, seconds]
	_frame = frames[k]
	_after_setup = k > 0 and bool(fresh[k])
	_prev = frames[k - 1] if k > 0 and not _after_setup else {}
	_ground = load("res://scripts/sim/brain/BrainGround.gd").named(str(_head["ground"]), _data)
	if not _ground.ok():
		return "the ground cannot be drawn: %s" % str(_ground.problems)
	var field: Array = _head["field"]
	if not is_equal_approx(float(field[0]), _ground.length) or not is_equal_approx(float(field[1]), _ground.width) \
			or absf(float(_head["goal_x"]) - _ground.goal_x) > 0.01:
		return "the log's ground (%s, goal line %s) is not the brain's %s (%s x %s, goal line %s)" % [str(field),
				str(_head["goal_x"]), _ground.name, str(_ground.length), str(_ground.width), str(_ground.goal_x)]
	_post_gap = _data.need("goal_post_gap_m")
	_square_depth = _data.need("goal_square_m")
	if is_nan(_post_gap) or is_nan(_square_depth):
		return "no sourced goal post gap or goal square in the brain's data"
	var home := ""
	var away := ""
	for p in _head["players"]:
		if int(p["side"]) == 0 and home == "":
			home = str(p["club"])
		elif int(p["side"]) == 1 and away == "":
			away = str(p["club"])
	_clubs = [home, away]
	_kits = _pv.kits_for(home, away)
	_shape()
	_scale = minf(MAIN.size.x / (_ground.length + 2.0 * MARGIN_M), MAIN.size.y / (_ground.width + 2.0 * MARGIN_M))
	_group()
	return ""


## The ground's outline (its boundary, closed by the goal and behind lines at
## each end) and its two 50 m arcs, in metres.
func _shape() -> void:
	_outline.clear()
	for i in 1440:
		var t := TAU * float(i) / 1440.0
		var p: Vector2 = Vector2(cos(t), sin(t)) * float(_ground.boundary_at(t))
		_outline.append(Vector2(clampf(p.x, -_ground.goal_x, _ground.goal_x), p.y))
	_outline.append(_outline[0])
	_arcs.clear()
	for side in [1, -1]:
		var run := PackedVector2Array()
		for i in 721:
			var phi := PI * 0.5 + PI * float(i) / 720.0
			var q: Vector2 = _ground.goal_centre(side) + Vector2(cos(phi) * float(side), sin(phi)) * _ground.arc_m
			if _ground.on_ground(q):
				run.append(q)
			elif run.size() > 1:
				_arcs.append(run)
				run = PackedVector2Array()
			else:
				run.clear()
		if run.size() > 1:
			_arcs.append(run)


## Men whose discs touch on the whole ground, joined into groups.
func _group() -> void:
	var pos := _places(_frame)
	var near := 2.0 * DISC_PX / _scale
	var root_of := PackedInt32Array()
	for i in pos.size():
		root_of.append(i)
	for i in pos.size():
		for j in range(i + 1, pos.size()):
			if pos[i].distance_to(pos[j]) < near:
				var a := _find(root_of, i)
				var b := _find(root_of, j)
				root_of[maxi(a, b)] = mini(a, b)
	var by := {}
	for i in pos.size():
		var r := _find(root_of, i)
		if not by.has(r):
			by[r] = []
		(by[r] as Array).append(i)
	_groups.clear()
	for r in by:
		if (by[r] as Array).size() > 1:
			_groups.append(by[r])
	_groups.sort_custom(func(a, b): return _centre(a, pos).x < _centre(b, pos).x)


static func _find(root_of: PackedInt32Array, i: int) -> int:
	while root_of[i] != i:
		i = root_of[i]
	return i


static func _centre(group: Array, pos: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for i in group:
		c += pos[i]
	return c / float(group.size())


static func _places(row: Dictionary) -> PackedVector2Array:
	var p: Array = row["p"]
	var out := PackedVector2Array()
	for i in p.size() / 2:
		out.append(Vector2(float(p[2 * i]), float(p[2 * i + 1])))
	return out


## Where each close-up goes: {boxes, fault}. Each group gets its own scale: its
## closest two discs CLEAR apart and never under LOUPE_PX_M, but no more than
## the side column's width and height and the smallest scale bar allow; a group
## whose discs would still touch, or whose names run past the column, is a
## fault, named. The boxes go in letter order, left to right, a new row when
## one is full, each row's spare width shared out; a fault when they cannot all
## fit.
func _layout() -> Dictionary:
	var pos := _places(_frame)
	var edge := 2.0 * DISC_PX + 2.0 * LOUPE_PAD
	var room := SIDE.size.y - TITLE_H - KEY_H - 2.0 * GAP
	var sizes: Array = []
	_loupe_px.clear()
	for n in _groups.size():
		var group: Array = _groups[n]
		var lo: Vector2 = pos[int(group[0])]
		var hi: Vector2 = lo
		var nearest := INF
		var pair := [-1, -1]
		for a in group:
			lo = lo.min(pos[a])
			hi = hi.max(pos[a])
			for b in group:
				if a != b and pos[a].distance_to(pos[b]) < nearest:
					nearest = pos[a].distance_to(pos[b])
					pair = [int(a), int(b)]
		if nearest < 0.0005:
			return _laid_fault("close-up %s: %s and %s stand on the same spot, to the millimetre" % [_letter(n),
					_name_of(pair[0]), _name_of(pair[1])])
		var px_m := minf(maxf(LOUPE_PX_M, 2.0 * DISC_PX * CLEAR / nearest), BAR_MAX_PX / float(BAR_STEPS.back()))
		if hi.x > lo.x:
			px_m = minf(px_m, (SIDE.size.x - edge) / (hi.x - lo.x))
		if hi.y > lo.y:
			px_m = minf(px_m, (room - CAPTION_H - edge) / (hi.y - lo.y))
		if px_m * nearest < 2.0 * DISC_PX:
			return _laid_fault("close-up %s: %s and %s are %.3f m apart in a group %.1f m across, too close to show apart"
					% [_letter(n), _name_of(pair[0]), _name_of(pair[1]), nearest, (hi - lo).length()])
		if _caption_w(n, pos, px_m) > SIDE.size.x:
			return _laid_fault("close-up %s: the names of its %d men run past the side column" % [_letter(n), group.size()])
		_loupe_px.append(px_m)
		var w := maxf(MIN_LOUPE_W, maxf(_caption_w(n, pos, px_m), (hi.x - lo.x) * px_m + edge))
		sizes.append(Vector2(minf(w, SIDE.size.x), CAPTION_H + maxf(MIN_VIEW_H, (hi.y - lo.y) * px_m + edge)))
	var rows: Array = []
	var used := 0.0
	for n in sizes.size():
		var w: float = sizes[n].x
		if rows.is_empty() or used + GAP + w > SIDE.size.x:
			rows.append([n])
			used = w
		else:
			(rows.back() as Array).append(n)
			used += GAP + w
	var heights: Array = []
	var total := 0.0
	for row in rows:
		var h := 0.0
		for n in row:
			h = maxf(h, sizes[n].y)
		heights.append(h)
		total += h
	room -= float(maxi(rows.size() - 1, 0)) * GAP
	if total > room:
		return _laid_fault("%d close groups are too many for the close-ups" % _groups.size())
	var extra := 0.0 if rows.is_empty() else minf(MAX_EXTRA_H, (room - total) / float(rows.size()))
	var out: Array = []
	out.resize(sizes.size())
	var y := SIDE.position.y + TITLE_H + GAP
	var above := INF
	for k in rows.size():
		var row: Array = rows[k]
		var spare := SIDE.size.x - float(row.size() - 1) * GAP
		for n in row:
			spare -= sizes[n].x
		var x := SIDE.position.x
		var widest := 0.0
		for n in row:
			var w: float = sizes[n].x + spare / float(row.size())
			# A short last row keeps to the width of the boxes above it.
			if k == rows.size() - 1:
				w = minf(w, maxf(sizes[n].x, above))
			out[n] = Rect2(x, y, w, float(heights[k]) + extra)
			x += w + GAP
			widest = maxf(widest, w)
		above = widest
		y += float(heights[k]) + extra + GAP
	return {"boxes": out, "fault": ""}


func _laid_fault(why: String) -> Dictionary:
	_loupe_px.clear()
	return {"boxes": [], "fault": why}


## How wide a close-up's caption runs: its first line with the scale bar, or
## its line of names.
func _caption_w(n: int, pos: PackedVector2Array, px_m: float) -> float:
	var first := _font.get_string_size("%s   %s" % [_letter(n), _spread(_groups[n], pos)],
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_LABEL).x
	var metres := _bar_metres(px_m)
	first += 6.0 + 16.0 + _font.get_string_size(_bar_words(metres), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_LABEL).x
	first += 6.0 + metres * px_m + 8.0
	var names := _font.get_string_size(_names(_groups[n], pos), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_LABEL).x
	return maxf(first, names + 12.0)


## Lay the panels out, let them draw, and save the picture to `png`.
func _capture(png: String) -> String:
	var laid := _layout()
	if str(laid["fault"]) != "":
		return str(laid["fault"])
	var boxes: Array = laid["boxes"]
	# The game saves power by drawing only when something changes
	# (project.godot run/low_processor_mode): a picture taker must draw every frame.
	OS.low_processor_usage_mode = false
	root.size = SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.set_default_clear_color(BG)
	_panel(MAIN, _paint_main)
	_panel(Rect2(SIDE.position, Vector2(SIDE.size.x, TITLE_H)), _paint_title)
	_panel(Rect2(SIDE.position.x, SIDE.end.y - KEY_H, SIDE.size.x, KEY_H), _paint_key)
	for n in _groups.size():
		_panel(boxes[n], _paint_loupe.bind(n))
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null or img.get_size() != SIZE:
		return "the window drew no %s picture (a headless run draws nothing)" % str(SIZE)
	DirAccess.make_dir_recursive_absolute(png.get_base_dir())
	if img.save_png(png) != OK:
		return "cannot write %s" % png
	return ""


func _panel(rect: Rect2, paint: Callable) -> void:
	var c := Control.new()
	c.position = rect.position
	c.size = rect.size
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): paint.call(c))
	root.add_child(c)


# ---------------------------------------------------------------------------
# Painting

## Metres to a panel's pixels: `centre` (metres) at the panel's middle, `px_m`
## pixels a metre, +y down the picture.
static func _xf(panel: Control, centre: Vector2, px_m: float) -> Transform2D:
	return Transform2D(0.0, Vector2(px_m, px_m), 0.0, panel.size * 0.5 - centre * px_m)


func _paint_main(ci: Control) -> void:
	var xf := _xf(ci, Vector2.ZERO, _scale)
	_paint_ground(ci, xf, 2.0)
	var pos := _places(_frame)
	var grouped := {}
	for g in _groups:
		for i in g:
			grouped[i] = true
	# Words go where nothing is drawn: the ball's height first, then the
	# speeds where they have room. Arrows under the discs, words over everything.
	var taken: Array = []
	for i in pos.size():
		taken.append(_disc_box(xf * pos[i]))
	for n in _groups.size():
		taken.append(Rect2(_tag_at(xf, _groups[n], pos) - Vector2(8, 9), Vector2(16, 18)))
	var speeds: Array = [_ball_words(xf, 5.0, taken)]
	if not _prev.is_empty():
		var was := _places(_prev)
		for i in pos.size():
			var said := _paint_arrow(ci, xf, pos[i], (pos[i] - was[i]) / FRAME_S, taken)
			if not said.is_empty():
				speeds.append(said)
	# Backs last, so a back standing on his man is drawn over him, ringed.
	var order: Array = []
	for back in [false, true]:
		for i in pos.size():
			if _is_back(i) == back:
				order.append(i)
	for i in order:
		var p := xf * pos[i]
		_pv.paint_disc(ci, p, DISC_PX, _kits[_side(i)], "" if grouped.has(i) else _num_of(i),
				_pv.number_size(DISC_PX), true)
		if grouped.has(i) and _is_back(i):
			ci.draw_arc(p, DISC_PX + 2.0, 0.0, TAU, 32, TEXT, 2.0, true)
	_paint_ball(ci, xf, 5.0)
	for n in _groups.size():
		_tag(ci, _tag_at(xf, _groups[n], pos), _letter(n))
	for said in speeds:
		if not said.is_empty():
			_text_centred(ci, said[0], said[1], FONT_NUM, TEXT, OUTLINE)


func _disc_box(at: Vector2) -> Rect2:
	return Rect2(at - Vector2.ONE * DISC_PX, Vector2.ONE * 2.0 * DISC_PX)


## Where a group's letter goes: over its middle, above its highest disc.
func _tag_at(xf: Transform2D, group: Array, pos: PackedVector2Array) -> Vector2:
	var top := INF
	for i in group:
		top = minf(top, (xf * pos[i]).y)
	return Vector2((xf * _centre(group, pos)).x, top - DISC_PX - 11.0)


func _paint_loupe(ci: Control, n: int) -> void:
	var pos := _places(_frame)
	var group: Array = _groups[n]
	var view := Rect2(0.0, CAPTION_H, ci.size.x, ci.size.y - CAPTION_H)
	var px_m: float = _loupe_px[n]
	var lo: Vector2 = pos[int(group[0])]
	var hi: Vector2 = lo
	for i in group:
		lo = lo.min(pos[i])
		hi = hi.max(pos[i])
	var xf := Transform2D(0.0, Vector2(px_m, px_m), 0.0, view.get_center() - (lo + hi) * 0.5 * px_m)
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), BG)
	_paint_ground(ci, xf, 2.0)
	# Only the group's own men, the ones its caption names.
	var taken: Array = [Rect2(0.0, 0.0, ci.size.x, CAPTION_H)]
	for i in group:
		_pv.paint_disc(ci, xf * pos[int(i)], DISC_PX, _kits[_side(int(i))], _num_of(int(i)),
				_pv.number_size(DISC_PX), true)
		taken.append(_disc_box(xf * pos[int(i)]))
	_paint_ball(ci, xf, 4.0)
	var said := _ball_words(xf, 4.0, taken)
	if not said.is_empty():
		_text_centred(ci, said[0], said[1], FONT_NUM, TEXT, OUTLINE)
	# The caption: letter, how close, the scale; then who is in it, home men
	# then away men, each left to right. His number on his disc ties the two.
	ci.draw_rect(Rect2(0.0, 0.0, ci.size.x, CAPTION_H), BG)
	_paint_scale_bar(ci, px_m)
	ci.draw_string(_font, Vector2(6.0, 16.0), "%s   %s" % [_letter(n), _spread(group, pos)],
			HORIZONTAL_ALIGNMENT_LEFT, ci.size.x - 12.0, FONT_LABEL, TEXT)
	ci.draw_string(_font, Vector2(6.0, 34.0), _names(group, pos), HORIZONTAL_ALIGNMENT_LEFT, ci.size.x - 12.0,
			FONT_LABEL, TEXT)
	ci.draw_rect(Rect2(Vector2(0.5, 0.5), ci.size - Vector2.ONE), FRAME, false, 1.0)


## Who is in a group: home men then away men, each left to right.
func _names(group: Array, pos: PackedVector2Array) -> String:
	var names: Array = []
	for side in [0, 1]:
		var row: Array = []
		for i in group:
			if _side(i) == side:
				row.append(i)
		row.sort_custom(func(a, b): return pos[a].x < pos[b].x)
		for i in row:
			names.append(_name_of(i))
	return "   ".join(names)


func _paint_title(ci: Control) -> void:
	var home := str(_gdb.club_name(str(_clubs[0])))
	var away := str(_gdb.club_name(str(_clubs[1])))
	var clock := "%.1f s" % float(_frame["t"])
	ci.draw_string(_font, Vector2(0, 30), "%s v %s" % [home, away], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_TITLE, TEXT)
	ci.draw_string(_font, Vector2(0, 30), clock, HORIZONTAL_ALIGNMENT_RIGHT, ci.size.x, FONT_TITLE, TEXT)
	ci.draw_string(_font, Vector2(0, 60), "%s, %s x %s m. %s kick to the right. Seed %s." % [_ground.name,
			_num(_ground.length), _num(_ground.width), home, str(int(_head["seed"]))], HORIZONTAL_ALIGNMENT_LEFT,
			ci.size.x, FONT_SUB, TEXT_DIM)
	var third := "The first frame: no arrows yet."
	if _after_setup:
		third = "The first frame since the players were set up: no arrows yet."
	elif not _prev.is_empty():
		var best := -1
		var top := -1.0
		var pos := _places(_frame)
		var was := _places(_prev)
		for i in pos.size():
			var v := pos[i].distance_to(was[i]) / FRAME_S
			if v > top:
				top = v
				best = i
		third = "Fastest: %s, %.1f m/s." % [_name_of(best), top]
	ci.draw_string(_font, Vector2(0, 86), third, HORIZONTAL_ALIGNMENT_LEFT, ci.size.x, FONT_SUB, TEXT_DIM)


func _paint_key(ci: Control) -> void:
	var words := ("Each disc is a man in his club's guernsey, with his number; a disc marks where he stands, not his "
			+ "size. A letter marks men too close to tell apart here (a ringed back is drawn over his man): each has a "
			+ "close-up above, drawn larger to the scale in its corner, showing only the men it names. An arrow from a "
			+ "disc's edge is one second of running at his speed now. "
			+ "The red dot is the ball.")
	ci.draw_multiline_string(_font, Vector2(0, 18), words, HORIZONTAL_ALIGNMENT_LEFT, ci.size.x, FONT_KEY, -1,
			TEXT_DIM)


## The ground's lines at `xf`: grass inside the boundary, the boundary, centre
## square, ten metre and centre circles split by their line, 50 m arcs, goal
## squares, goal and behind lines and the posts.
func _paint_ground(ci: Control, xf: Transform2D, width: float) -> void:
	var outline := xf * _outline
	ci.draw_colored_polygon(outline, GRASS)
	ci.draw_polyline(outline, LINE, width, true)
	var half: float = _ground.square_m * 0.5
	ci.draw_polyline(xf * PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half),
			Vector2(-half, half), Vector2(-half, -half)]), LINE, width, true)
	var s := xf.get_scale().x
	for d in [_ground.ten_circle_m, _ground.centre_circle_m]:
		ci.draw_arc(xf * Vector2.ZERO, float(d) * 0.5 * s, 0.0, TAU, 96, LINE, width, true)
	var ten: float = _ground.ten_circle_m * 0.5
	ci.draw_line(xf * Vector2(0, -ten), xf * Vector2(0, ten), LINE, width, true)
	for arc in _arcs:
		ci.draw_polyline(xf * (arc as PackedVector2Array), LINE, width, true)
	var gp := _post_gap * 0.5
	var bp := gp + _post_gap
	for side in [1.0, -1.0]:
		var gx: float = _ground.goal_x * side
		var sx: float = gx - _square_depth * side
		ci.draw_polyline(xf * PackedVector2Array([Vector2(gx, -gp), Vector2(sx, -gp), Vector2(sx, gp),
				Vector2(gx, gp)]), LINE, width, true)
		for y in [-gp, gp]:
			ci.draw_circle(xf * Vector2(gx, y), maxf(3.0, 0.4 * s), TEXT)
		for y in [-bp, bp]:
			ci.draw_circle(xf * Vector2(gx, y), maxf(2.0, 0.25 * s), TEXT)


## A man's running: one second of it at his speed, drawn from the edge of his
## disc, so a slow man's arrow never shrinks back under it. Gives back his
## speed and where it goes, just past the head, when it has room there clear of
## every box in `taken` (discs, letters, speeds already placed; it adds its
## own); else [], as for one of two men running side by side, whose arrow's
## length still shows it.
func _paint_arrow(ci: Control, xf: Transform2D, at: Vector2, v: Vector2, taken: Array) -> Array:
	var speed := v.length()
	if speed < STILL_MPS:
		return []
	var dir := (xf * (at + v) - xf * at).normalized()
	var from := xf * at + dir * DISC_PX
	var to := from + dir * speed * ARROW_S * xf.get_scale().x
	ci.draw_line(from, to, TEXT, 2.0, true)
	var side := Vector2(-dir.y, dir.x) * 4.0
	ci.draw_colored_polygon(PackedVector2Array([to + dir * 6.0, to + side, to - side]), TEXT)
	var words := "%.1f" % speed
	var size := Vector2(_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_NUM).x + 6.0,
			float(FONT_NUM) + 4.0)
	var where := to + dir * 14.0
	var box := Rect2(where - size * 0.5, size)
	if not _is_clear(box, taken):
		return []
	taken.append(box)
	return [where, words]


## The ball: a red dot, and when it is off the ground its shadow on the grass
## under it (its height goes beside it: _ball_words).
func _paint_ball(ci: Control, xf: Transform2D, r: float) -> void:
	var on := xf * _ball_on()
	if _ball_z() > 0.05:
		ci.draw_circle(on, r, SHADOW)
	var up := _ball_up(xf)
	ci.draw_circle(up, r, BALL)
	ci.draw_arc(up, r, 0.0, TAU, 24, TEXT, 1.0, true)


func _ball_on() -> Vector2:
	return Vector2(float(_frame["b"][0]), float(_frame["b"][1]))


func _ball_z() -> float:
	return float(_frame["b"][2])


## Where the ball is drawn: off the ground, lifted above its shadow by half
## its height; on it, where it lies.
func _ball_up(xf: Transform2D) -> Vector2:
	if _ball_z() <= 0.05:
		return xf * _ball_on()
	return xf * _ball_on() - Vector2(0.0, _ball_z() * xf.get_scale().x * 0.5)


## The ball's height in metres while it is off the ground, and where it goes:
## the first spot round the ball, nearest first, clear of every box in `taken`
## (it adds its own). [] on the ground. It always shows: with no clear spot it
## goes on the right.
func _ball_words(xf: Transform2D, r: float, taken: Array) -> Array:
	if _ball_z() <= 0.05:
		return []
	var up := _ball_up(xf)
	var words := "%.1f m" % _ball_z()
	var size := Vector2(_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_NUM).x + 6.0,
			float(FONT_NUM) + 4.0)
	var where := up + Vector2(r + size.x * 0.5 + 2.0, 0.0)
	var found := false
	for ring in [1.0, 1.7, 2.4]:
		for k in 8:
			var dir := Vector2.RIGHT.rotated(k * TAU / 8.0)
			var reach := Vector2(r + size.x * 0.5 + 2.0, r + size.y * 0.5 + 2.0) * float(ring)
			var at := up + dir * reach
			if _is_clear(Rect2(at - size * 0.5, size), taken):
				where = at
				found = true
				break
		if found:
			break
	taken.append(Rect2(where - size * 0.5, size))
	return [where, words]


func _is_clear(box: Rect2, taken: Array) -> bool:
	for other in taken:
		if (other as Rect2).intersects(box):
			return false
	return true


func _tag(ci: Control, at: Vector2, letter: String) -> void:
	var box := Rect2(at - Vector2(8, 9), Vector2(16, 18))
	ci.draw_rect(box, TEXT)
	_text_centred(ci, at, letter, FONT_LABEL, BG, Color(0, 0, 0, 0))


func _text_centred(ci: Control, at: Vector2, words: String, size: int, ink: Color, edge: Color) -> void:
	var w := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var base := Vector2(at.x - w * 0.5, at.y + (_font.get_ascent(size) - _font.get_descent(size)) * 0.5)
	if edge.a > 0.0:
		ci.draw_string_outline(_font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, edge)
	ci.draw_string(_font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


func _side(i: int) -> int:
	return int(_head["players"][i]["side"])


## "GEE 14 FB": his club, number and the team screen's short name for his
## position.
func _name_of(i: int) -> String:
	var p: Dictionary = _head["players"][i]
	var slot := str(p["slot"])
	return "%s %s %s" % [str(p["club"]), _num_of(i), str(_slots.get(slot, {}).get("abbr", slot))]


func _num_of(i: int) -> String:
	return str(int(_head["players"][i]["num"]))


## A back on the team screen (full back, pockets, half-back flanks, centre back).
func _is_back(i: int) -> bool:
	return str(_slots.get(str(_head["players"][i]["slot"]), {}).get("role", "")) == "DEF"


## A scale bar at the close-up's top right: the longest of BAR_STEPS that fits,
## with its length.
func _paint_scale_bar(ci: Control, px_m: float) -> void:
	var metres := _bar_metres(px_m)
	var right := ci.size.x - 8.0
	var left := right - metres * px_m
	ci.draw_line(Vector2(left, 12.0), Vector2(right, 12.0), TEXT, 2.0)
	ci.draw_line(Vector2(left, 8.0), Vector2(left, 16.0), TEXT, 1.0)
	ci.draw_line(Vector2(right, 8.0), Vector2(right, 16.0), TEXT, 1.0)
	var words := _bar_words(metres)
	var w := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_LABEL).x
	ci.draw_string(_font, Vector2(left - w - 6.0, 16.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_LABEL, TEXT_DIM)


static func _bar_metres(px_m: float) -> float:
	for m in BAR_STEPS:
		if float(m) * px_m <= BAR_MAX_PX + 1e-6:
			return float(m)
	return float(BAR_STEPS.back())


static func _bar_words(metres: float) -> String:
	if metres >= 0.1 - 1e-9:
		return "%s m" % (_num(metres) if metres >= 1.0 else str(metres))
	if metres >= 0.01 - 1e-9:
		return "%s cm" % _num(metres * 100.0)
	return "%s mm" % _num(metres * 1000.0)


## How close a group stands, in words.
static func _spread(group: Array, pos: PackedVector2Array) -> String:
	var most := 0.0
	for a in group:
		for b in group:
			most = maxf(most, pos[a].distance_to(pos[b]))
	if group.size() == 2:
		return "%.2f m apart" % most
	return "%d men in %.1f m" % [group.size(), most]


static func _letter(n: int) -> String:
	return String.chr(65 + n)


static func _num(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x
