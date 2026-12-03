class_name FarewellVignette
extends StoppageVignette
## After the siren of a milestone game (FL-007, director approved 2026-10-09): both
## sides form a guard of honour and clap him off, he walks through it with a hand up
## to the crowd, then two teammates chair him off on their shoulders. About six
## seconds, then it holds on him chaired off until Continue (director, 2026-11-26,
## the skip rule): a tap on the scene jumps to that last frame, and Continue or
## Android Back leaves from the first frame. Decoration only: it reads who played
## and changes nothing.
## The occasion is GameState's banner milestone (the same man the run-through banner
## honours): a career or club milestone of 200 games or more (200, 250, 300...), or his
## last game (director, 2026-10-09).

## Emitted when the scene is left.
signal done

## The beats, in seconds: the guard of honour, then chaired off.
const GUARD := 3.2
## How long he is chaired off, seconds.
const CHAIRED := 3.0
## The scene's length; it holds on its last frame after this.
const END := GUARD + CHAIRED
## A dip to black between the two shots.
const CUT := 0.18
## The milestones that get the guard and the chair: from 200 games (director,
## 2026-10-09). A debut, 50th, 100th or 150th has its banner, not this.
const FROM_GAMES := 200
## Each line of the guard: men a side, metres off the middle and apart along it
## (the figures are drawn larger than life, so the spacing is too).
const LINE := 6
## How far (m) each line of the guard stands off the middle.
const LINE_X := 2.2
## The gap (m) between men along a line.
const LINE_GAP := 2.3          # room for each man's hands against his own guernsey (1.9 read as one band of arms)
## How far up the scene (m) each line starts.
const LINE_FROM := 4.2          # the nearest men in frame (at 3.0 only a boot and a shadow showed)
## Chaired off: each carrier's centre off the middle (the board's 0.235 m, at the
## figures' scale) and the walk: from the far end of the guard towards the camera.
const CARRIER_X := 0.235
## His walk through the guard: [from, to] in the scene's metres.
const WALK := [Vector2(0.0, 12.0), Vector2(0.0, 6.6)]
## The chaired walk: [from, to] in the scene's metres.
const CHAIR := [Vector2(0.0, 11.6), Vector2(0.0, 8.6)]   # his raised hands stay clear of the top bar
## Strides: a walk's cycle (eight frames) takes this long; carriers, under the load, longer.
const WALK_CYCLE := 1.05
## How long (s) the carriers' eight-frame stride takes.
const CARRY_CYCLE := 1.3
## The clap: four frames a beat, each man at his own pace.
const CLAP_RATE := 9.0
## Where it stands: the same wing as the pre-match scene, the stand behind them.
const BOUNDARY_AT := 72.0
## The framing by the shape of the screen (director, 2026-10-10: "A on PC, B on phone"), as
## [lens, horizon]: the lens is how far the camera is pushed in on the pre-match scene's; the
## horizon, where the far end of the guard sits down the screen. A portrait phone pulls back
## (at 1.68 each pixel of figure art covered ~4 of a phone's and went soft) and lifts the
## horizon to keep the crowd at the top; a wide window, fitted to its height, stays sharp at 1.68.
const PORTRAIT := Vector2(1.25, 0.43)
## The framing on a screen wider than it is high, [lens, horizon].
const LANDSCAPE := Vector2(1.68, 0.508)
## Continue, in a black strip under the scene: as the premiership ceremony's.
const PAD := 16.0
## Continue's height.
const BTN_H := 48.0
## The widest the footer's content may be.
const MAX_W := 430.0
## The footer strip's height.
const FOOTER_H := BTN_H + 2.0 * PAD
## Review captures can force a framing (tools/visual/capture_farewell.gd --lens, --horizon);
## 0 leaves it to the screen's shape.
static var lens := 0.0
static var horizon_at := 0.0


## The framing for a view of this size, [lens, horizon]: LANDSCAPE or PORTRAIT by its shape, unless a capture has
## forced either.
static func framing(view: Vector2) -> Vector2:
	var f := LANDSCAPE if view.x > view.y else PORTRAIT
	return Vector2(lens if lens > 0.0 else f.x, horizon_at if horizon_at > 0.0 else f.y)

## The caption under the guard (the milestone's words).
var copy := ""
## True once the scene has been left.
var _left := false
## The milestone man.
var _man := {}              # the milestone man's token
## The two who chair him off.
var _carriers := []         # two teammates' tokens
## The footer strip.
var _footer: Control        # the strip under the scene that holds Continue


## The words for the occasion, or "" when it isn't one: ms is GameState's banner
## milestone ({player, name, games: int or "farewell", club}).
static func caption(ms: Dictionary) -> String:
	if ms.is_empty():
		return ""
	var who := str(ms.get("player", ""))
	if str(ms.get("games", "")) == "farewell":
		return "A farewell for %s" % who
	var games := int(ms.get("games", 0))
	if games < FROM_GAMES:
		return ""
	if bool(ms.get("club", false)):
		return "%s's %s game for the club" % [who, _ordinal(games)]
	return "%s's %s game" % [who, _ordinal(games)]


## n with its English ending: "200th", "251st", "112th".
static func _ordinal(n: int) -> String:
	var tail := "th"
	if n % 100 < 11 or n % 100 > 13:
		tail = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return "%d%s" % [n, tail]


## The scene on its own layer over the match screen.
static func open(host: Node, ms: Dictionary, man: Dictionary, my_code: String, opp_code: String,
		mine: Array, theirs: Array, heading := "", wet := false) -> FarewellVignette:
	var layer := CanvasLayer.new()
	layer.name = "Farewell"
	layer.layer = 90
	host.add_child(layer)
	var v := FarewellVignette.new()
	v.name = "FarewellVignette"
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -FOOTER_H
	v._add_footer(layer)
	v.setup_farewell(ms, man, my_code, opp_code, mine, theirs, heading, wet)
	return v


## Continue under the scene. A sibling of the scene, not its child: the scene
## clips what it holds, and a clip stops a touch as well as a stroke.
func _add_footer(layer: Node) -> void:
	var f := ColorRect.new()
	f.name = "FarewellFooter"
	f.color = Color(0, 0, 0)
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	f.offset_top = -FOOTER_H
	f.offset_bottom = 0.0
	var b := UiKit.btn("Continue", UiKit.NAME, true)
	b.name = "FarewellContinue"
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.feel(b, "main")
	b.pressed.connect(finish_now)
	f.add_child(b)
	var place := func() -> void:
		var cw := minf(f.size.x, MAX_W) - 2.0 * PAD
		b.position = Vector2((f.size.x - cw) / 2.0, PAD)
		b.size = Vector2(cw, BTN_H)
	f.resized.connect(place)
	place.call()
	# The strip round the button is the scene's: a tap there jumps too.
	f.gui_input.connect(func(e: InputEvent) -> void:
		f.accept_event()
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
			jump_to_rest())
	_footer = f


## Sets the scene up for milestone ms of man: the caption, weather and colours; the guard (up to LINE of your
## others on the left, LINE of theirs on the right); and the next two of yours as his carriers (him again when
## there are too few). Restarts it.
func setup_farewell(ms: Dictionary, man: Dictionary, my_code: String, opp_code: String,
		mine: Array, theirs: Array, heading := "", wet := false) -> void:
	title = heading
	copy = caption(ms)
	weather = "wet" if wet else ""
	_colours = [GameDB.club_colours(my_code), GameDB.club_colours(opp_code)]
	_codes = [my_code, opp_code]
	tokens.clear()
	_man = _token(man, 0, wet)
	var others := mine.filter(func(p): return str(p.get("id", "")) != str(man.get("id", "")))
	# The guard: your side on the left, theirs on the right, facing in across his path.
	for i in range(LINE):
		if i < others.size():
			tokens.append(_token(others[i], 0, wet, {"line": -1, "k": i}))
		if i < theirs.size():
			tokens.append(_token(theirs[i], 1, wet, {"line": 1, "k": i}))
	# Two more of yours chair him off.
	_carriers = []
	for i in range(LINE, mini(LINE + 2, others.size())):
		_carriers.append(_token(others[i], 0, wet))
	while _carriers.size() < 2:
		_carriers.append(_man.duplicate())
	_t = 0.0
	_left = false
	_dress()
	queue_redraw()


## A figure token for player p on side, with extra's keys added.
func _token(p: Dictionary, side: int, wet: bool, extra := {}) -> Dictionary:
	var t := {"side": side, "mine": side == 0, "slot": "", "tired": false, "num": int(p.get("num", 0)),
			"look": GameDB.figure_look(p, wet), "i": tokens.size(), "id": str(p.get("id", "")),
			"height_cm": float(p.get("height_cm", 0.0))}
	t.merge(extra)
	return t


## A tap on the scene: straight to its last frame, him up on two teammates'
## shoulders nearest the camera, held there until Continue. Nothing else moves.
func jump_to_rest() -> void:
	if _left or _t >= END:
		return
	_t = END
	set_process(false)
	Feel.moved.append("fw_rest")
	queue_redraw()


## Continue and Android Back, from the first frame: the farewell goes and full
## time comes up.
func finish_now() -> void:
	if _left:
		return
	_left = true
	set_process(false)
	Feel.moved.append("fw_leave")
	done.emit()
	var layer := get_parent()
	# Fades out; with Reduced motion it is simply gone.
	if not UiKit.motion_on():
		if layer is CanvasLayer:
			layer.queue_free()
		else:
			visible = false
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	if is_instance_valid(_footer):
		tw.parallel().tween_property(_footer, "modulate:a", 0.0, 0.2)
	if layer is CanvasLayer:
		tw.tween_callback(layer.queue_free)


## True until the scene is left.
func is_open() -> bool:
	return not _left


## "guard" before GUARD seconds, then "chaired".
func phase() -> String:
	return "guard" if _t < GUARD else "chaired"


## Runs the clock to END, then stops and holds the last frame.
func _process(delta: float) -> void:
	_t = minf(_t + delta, END)
	queue_redraw()
	if _t >= END:
		set_process(false)   # it holds on the last frame until Continue


## Takes every input; a tap or click jumps to the last frame.
func _gui_input(event: InputEvent) -> void:
	accept_event()     # nothing under the scene takes a tap while it plays
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		jump_to_rest()


# ---------------------------------------------------------------------------
# The camera: low at the near end of the guard, looking down it.
# ---------------------------------------------------------------------------
## Sets the camera low at the near end of the guard looking down it, fitted to the view's height (to its width
## too on a portrait screen) and framed by framing().
func _set_camera() -> void:
	_cam_d = 4.0
	# Fitted to the captures (#540): the stand top ~12 m up and ~40 m out. From 3 m up, at this
	# zoom, the crowd reaches the top bar, the chaired man clears it and the guard sits mid-screen.
	_cam_h = 3.0
	_cam_x = 0.0
	_pan = 0.0
	# Tight on the guard: at 1.25 the top ~40% of a phone was empty night sky.
	# Fitted to the height: on a wide window the width term zoomed in 3.7x further (legs only,
	# no crowd, at 1920 x 1080), where the same height-fit frames it as the phone and shows more
	# of the guard and the crowd either side (director: the PC display mustn't be limited).
	var fit := size.y * 0.6 if size.x > size.y else maxf(size.x * 1.25, size.y * 0.6)
	var frame := framing(size)
	var base := fit * frame.x
	var push := _ease(clampf(fmod(_t, GUARD) / GUARD, 0.0, 1.0)) if _t < GUARD else _ease(clampf((_t - GUARD) / CHAIRED, 0.0, 1.0))
	_zoom = 1.0 + 0.08 * push
	_focal = base * _zoom
	# The far end of the guard sits a little above the middle of the screen.
	var depth := 12.0 + _cam_d
	_horizon = size.y * frame.y - _focal * _cam_h / depth


## The turn from oval metres to this scene's ground: the guard along the wing at BOUNDARY_AT.
func _ground_to_scene() -> Transform2D:
	return Transform2D(Vector2(0, 1), Vector2(-1, 0), Vector2(0, BOUNDARY_AT - VignetteGround.A))


# ---------------------------------------------------------------------------
# Who stands where, and what each is doing.
# ---------------------------------------------------------------------------
## Where guard man t stands.
func _line_at(t: Dictionary) -> Vector2:
	return Vector2(float(t["line"]) * LINE_X, LINE_FROM + float(t["k"]) * LINE_GAP)


## Where he is on his walk through the guard now.
func _walker_at() -> Vector2:
	return (WALK[0] as Vector2).lerp(WALK[1], clampf(_t / GUARD, 0.0, 1.0))


## Where the chaired group is now.
func _chair_at() -> Vector2:
	return (CHAIR[0] as Vector2).lerp(CHAIR[1], clampf((_t - GUARD) / CHAIRED, 0.0, 1.0))


## The move, frame, mirror and facing token t is drawn with now, by role: the walk with a wave, the carriers in
## step, him chaired, the carriers' gripping hands, and the guard clapping.
func _frame(t: Dictionary, _lift_: float, _at := Vector2.ZERO, _back := false) -> Array:
	var role := str(t.get("role", ""))
	var i := int(t.get("i", 0))
	match role:
		"walker":
			return ["walk_wave", int(_t * 8.0 / WALK_CYCLE) % 8, false, "front"]
		"carrier":
			var f := int((_t - GUARD) * 8.0 / CARRY_CYCLE) % 8
			# The one on his right is the mirror of the one on his left, half a stride on,
			# so the pair walk in step.
			return ["carrier", (f + 4) % 8 if bool(t["mirror"]) else f, bool(t["mirror"]), "front"]
		"rider":
			return ["chaired", int((_t - GUARD) * 8.0 / CARRY_CYCLE) % 8, false, "front"]
		"carrier_hand":
			# The carrier's gripping hand, drawn again over the man's shin (an overlay strip).
			var fh := int((_t - GUARD) * 8.0 / CARRY_CYCLE) % 8
			return ["carrier_near", (fh + 4) % 8 if bool(t["mirror"]) else fh, bool(t["mirror"]), "front"]
	# In the guard: clapping, each at his own rate; the left line faces right (mirrored).
	var rate := CLAP_RATE * _rate(t, 0.85, 1.15)
	return ["clap", int(_t * rate + i * 1.7) % 4, float(t.get("line", 1)) < 0.0, "side_l"]


## Draws the scene: the ground, the guard and him (walking, or chaired between the carriers as one group) far to
## near, the weather, the bars, the caption, and the fade in and the dip to black at the cut.
func _draw() -> void:
	_set_camera()
	var fade := clampf(_t / CUT_IN, 0.0, 1.0)
	_draw_ground()
	var figs := []
	for t in tokens:
		figs.append({"at": _line_at(t), "t": t})
	if _t < GUARD:
		figs.append({"at": _walker_at(), "t": _role(_man, "walker")})
	else:
		var c := _chair_at()
		var dx := CARRIER_X * FIGURE
		# Drawn as one: the carriers, him at the pair's middle on the turf, then each
		# carrier's gripping hand over his shin.
		figs.append({"at": c, "group": [
			{"at": c + Vector2(dx, 0.0), "t": _role(_carriers[0], "carrier", {"mirror": false})},
			{"at": c - Vector2(dx, 0.0), "t": _role(_carriers[1], "carrier", {"mirror": true})},
			{"at": c, "t": _role(_man, "rider")},
			{"at": c + Vector2(dx, 0.0), "t": _role(_carriers[0], "carrier_hand", {"mirror": false})},
			{"at": c - Vector2(dx, 0.0), "t": _role(_carriers[1], "carrier_hand", {"mirror": true})}]})
	figs.sort_custom(func(a, b): return (a["at"] as Vector2).y > (b["at"] as Vector2).y)
	for f in figs:
		if f.has("group"):
			for g in f["group"]:
				_draw_figure(g["at"], g["t"])
		else:
			_draw_figure(f["at"], f["t"])
	VignetteWeather.draw_air(self, Rect2(Vector2.ZERO, size), _t, weather)
	_draw_bars(fade)
	_draw_copy(fade)
	var black := 1.0 - fade
	# The cut to chaired off: a moment of black either side of it.
	black = maxf(black, 1.0 - clampf(absf(_t - GUARD) / CUT, 0.0, 1.0))
	if black > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, black), true)


## A copy of token t playing role, with extra's keys added.
func _role(t: Dictionary, role: String, extra := {}) -> Dictionary:
	var out := t.duplicate()
	out["role"] = role
	out.merge(extra, true)
	return out


## A figure as the base draws one, except the man in the chair and the carriers'
## hands: no shadow of their own (the carriers' are theirs); his sprite's pivot is the
## turf under the pair.
func _draw_figure(at: Vector2, t: Dictionary) -> void:
	if not str(t.get("role", "")) in ["rider", "carrier_hand"]:
		super(at, t)
		return
	var base := _project(at)
	var m := base.z * FIGURE
	var pick := _frame(t, 0.0, at, false)
	var info := VignetteFigures.strip("average", pick[0], pick[3])
	if info.is_empty():
		return
	var frame := figure_frame(info, int(pick[1]), pick[0], pick[3])
	var look: Dictionary = t["look"]
	var mirror := bool(pick[2])
	draw_frame(self, Vector2(base.x, base.y), info, frame, m / VignetteFigures.PX_PER_M,
			look_colour(int(t["side"]), look, mirror), mirror, Color(0, 0, 0, 0), Transform2D.IDENTITY,
			str(look.get("hair_style", VignetteFigures.HAIR_BASE)), face_of(look), ink_of(look))


## The caption at the foot of the scene once it has faded in: the milestone's words, then "Chaired off".
func _draw_copy(fade: float) -> void:
	if fade < 1.0 or copy == "":
		return
	var words := copy if _t < GUARD else "Chaired off"
	var bar := size.y * 0.075
	var font: Font = UiKit.BOLD
	var fs := int(clampf(size.x / 24.0, 13.0, 18.0))
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2((size.x - w) * 0.5, size.y - bar * 0.5 + fs * 0.36), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.85))
