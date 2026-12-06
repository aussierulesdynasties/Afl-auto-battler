class_name AwardBeat
extends Control
## One beat of an awards night (awards season spec 4.2; director 2026-12-05,
## "A short beat each": the award's art large, the winner's name big in his
## club's colour, his headline number counting up, and one line of football
## context; no walk-on and no sparkles). The art lands on a band of the
## winner's club stripes (the premiership ceremony's lean) with the award's
## name under it; his name stamps in at 1.0 s with his club under it; his
## number counts up from 1.4 s; the line comes at 2.8 s. The All-Australian
## team is the night's finale (spec 4.3): its four lines land one at a time,
## then the captains and how many of ours were picked.
##
## A tap anywhere but a button puts the beat at its final frame; Continue goes
## on; Skip the night, there from the first frame, goes to the results sheet.
## A beat on its own (data "solo": your club's best and fairest, the Norm Smith
## on the dais) has Continue alone, across the column. Data "eyebrow" names the
## occasion over the art ("2026 Grand Final"); else "<year> AFL Awards".
## Reduced motion and headless runs open on the final frame. Presentation only.

## Continue.
signal next
## Skip the night.
signal skip

## The ceremony's stripes (the premiers' lean), reused for the winner's club.
const STRIPES := PremiershipCeremony.STRIPES
## The column on a wide screen.
const MAX_W := 430.0
## The margin round the column and above the buttons.
const PAD := 16.0
## The buttons' height.
const BTN_H := 48.0
## The stripes band behind the art.
const BAND_H := 210.0
## The art's height in the band.
const ART_H := 180.0
## The finale's band and art, smaller: the team needs the room.
const TEAM_BAND_H := 132.0
const TEAM_ART_H := 112.0
## The winner's name in the display cut, shrunk to fit a long name.
const NAME_FS := 40
const NAME_MIN := 26
## A stripe across, and the stripes' lean (as the ceremony's).
const SW := 150.0
const RUN := 0.55
## Seconds the page takes to fade in.
const DUR_PAGE := 0.4
## When each piece of a short beat comes, in seconds from the start.
const T_TITLE := 0.3
const T_NAME := 1.0
const T_CLUB := 1.2
const T_COUNT := 1.4
const T_LINE := 2.8
## The finale: the first line at T_NAME, each next one this much later.
const T_TEAM_GAP := 1.2

## What AwardsNight.beats() gave for this beat.
var data := {}
## The season.
var year := 0
## True once everything is in its final place.
var at_rest := false

## The plain page.
var _page: ColorRect
## The stripes band, laid over the art's band once the column is placed.
var _stripes: ColorRect
## The stripes' shader material (null for the finale: a team has no one club).
var _mat: ShaderMaterial
## How far across the lean the stripes are uncovered (px).
var _wipe_s := 0.0
## The column of pieces.
var _col: VBoxContainer
## The band holding the art.
var _band: Control
## The art.
var _art: Control
## The award's name.
var _title: Label
## The winner's name.
var _name: Label
## His club.
var _club: Label
## His headline number.
var _figure: Label
## What the number is ("coaches' votes").
var _unit: Label
## The line of football context.
var _line: Label
## The finale's lines, the captains and the ours line, in order.
var _team: Array[Control] = []
## Continue.
var _continue: Button
## Skip the night.
var _skip: Button
## Every tween the beat started, so a tap or leaving can stop them all.
var _tweens: Array[Tween] = []


## A beat for `d` (one of AwardsNight.beats()) in season `y`.
static func make(d: Dictionary, y: int) -> AwardBeat:
	var b := AwardBeat.new()
	b.name = "AwardBeat"
	b.data = d
	b.year = y
	b._build()
	return b


## Whether this beat stands alone: Continue only, no Skip the night.
func is_solo() -> bool:
	return bool(data.get("solo", false))


## Whether this is the All-Australian finale.
func is_team() -> bool:
	return str(data.get("kind", "")) == "team"


## The finale's line `heading` (or a results sheet's): the heading, then each
## name in his club's ink, ours bold, flowing onto as many lines as it needs.
static func team_line(heading: String, rows: Array, centred: bool) -> Control:
	var v := UiKit.vbox(2)
	v.name = "TeamLine_" + heading.replace(" ", "")
	var h := UiKit.lbl(heading, UiKit.SECONDARY, UiKit.MUTED)
	v.add_child(h)
	var flow := HFlowContainer.new()
	flow.name = "Names"
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 0)
	if centred:
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
	for r in rows:
		var club := str((r as Dictionary).get("club", ""))
		var ours := club != "" and club == GameState.my_club
		var l := UiKit.line(GameState.award_name(r), UiKit.BODY, UiKit.club_name_colour(UiKit.club_ink(club)), ours)
		l.name = "Ours" if ours else "Name"
		flow.add_child(l)
	v.add_child(flow)
	return v


# --- The build ------------------------------------------------------------------
## Makes every piece: the page, the stripes, the column (the art in its band,
## the award, the winner, his club, his number, the line; or the finale's
## lines), then Skip the night and Continue.
func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var club := str(data.get("club", ""))
	_page = ColorRect.new()
	_page.name = "Page"
	_page.color = UiKit.BG
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stripes = ColorRect.new()
	_stripes.name = "Stripes"
	_stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not is_team() and club != "":
		var cols := GameDB.club_colours(club)
		var sh := Shader.new()
		sh.code = STRIPES
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("sw", SW)
		_mat.set_shader_parameter("col_a", cols[0])
		_mat.set_shader_parameter("col_b", cols[1])
		_stripes.material = _mat
	else:
		_stripes.visible = false
	add_child(_stripes)
	_col = VBoxContainer.new()
	_col.name = "Column"
	_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_col.add_theme_constant_override("separation", 0)
	add_child(_col)
	var eyebrow := UiKit.line(str(data.get("eyebrow", "%d AFL Awards" % year)), UiKit.SECONDARY, UiKit.MUTED)
	eyebrow.name = "BeatEyebrow"
	_add(eyebrow, 8)
	var band_h := TEAM_BAND_H if is_team() else BAND_H
	var art_h := TEAM_ART_H if is_team() else ART_H
	_band = Control.new()
	_band.name = "Band"
	_band.custom_minimum_size = Vector2(0, band_h)
	_col.add_child(_band)
	# An award with no picture yet shows its band bare: its name is the
	# heading just below, and a stand-in name on the stripes is lost on a
	# light club colour (Hawthorn's gold).
	var art_id := str(data.get("art", ""))
	_art = HonoursArt.view(art_id, art_h, club, year, str(data.get("award", "")) if HonoursArt.has_art(art_id) else "")
	_art.name = "BeatArt"
	_band.add_child(_art)
	_band.resized.connect(_place_art)
	_spacer(12)
	_title = UiKit.line(str(data.get("award", "")), UiKit.H1, UiKit.TEXT, true)
	_title.name = "BeatAward"
	_add(_title, 10)
	if is_team():
		var i := 0
		for ln in data.get("lines", []):
			var t := team_line(str(ln[0]), ln[1], true)
			_add(t, 10)
			_team.append(t)
			i += 1
		for key in ["captains", "ours_line"]:
			var s := str(data.get(key, ""))
			if s == "":
				continue
			var l := UiKit.lbl(s, UiKit.BODY, UiKit.TEXT, key == "ours_line")
			l.name = "Team_" + key
			_add(l, 6)
			_team.append(l)
	else:
		var ink := UiKit.club_name_colour(UiKit.club_ink(club))
		_name = UiKit.figure(str(data.get("name", "")), NAME_FS, ink)
		_name.name = "BeatWinner"
		_add(_name, 2)
		_club = UiKit.line(GameDB.club_name(club), UiKit.NAME, UiKit.MUTED)
		_club.name = "BeatClub"
		_add(_club, 14)
		if int(data.get("num", -1)) >= 0:
			_figure = UiKit.figure(_say(int(data["num"])), UiKit.HERO, UiKit.TEXT)
			_figure.name = "BeatFigure"
			_add(_figure, 0)
			if str(data.get("unit", "")) != "":
				_unit = UiKit.line(str(data["unit"]), UiKit.SECONDARY, UiKit.MUTED)
				_unit.name = "BeatUnit"
				_add(_unit, 12)
		if str(data.get("line", "")) != "":
			_line = UiKit.lbl(str(data["line"]), UiKit.BODY, UiKit.TEXT)
			_line.name = "BeatLine"
			_add(_line, 0)
	for c in _col.get_children():
		if c is Label:
			(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quiet(_col)
	_skip = UiKit.text_action("Skip the night", UiKit.NAME)
	_skip.name = "SkipNight"
	_skip.custom_minimum_size.y = BTN_H
	_skip.add_theme_color_override("font_color", UiKit.MUTED)
	_skip.pressed.connect(_on_skip)
	_skip.visible = not is_solo()
	add_child(_skip)
	_continue = UiKit.btn("Continue", UiKit.NAME, true)
	_continue.name = "BeatContinue"
	_continue.custom_minimum_size.y = BTN_H
	UiKit.feel(_continue, "main")
	_continue.pressed.connect(_on_next)
	add_child(_continue)
	resized.connect(_layout)
	_col.sort_children.connect(_place_stripes)
	# A wrapping line measures itself one char wide until the column has
	# given it a width, and the column grows to fit that and never shrinks by
	# itself: each time its lines settle, it goes back to its screen size.
	_col.minimum_size_changed.connect(_refit, CONNECT_DEFERRED)


## Adds `c` to the column with `gap` px under it.
func _add(c: Control, gap: int) -> void:
	_col.add_child(c)
	if gap > 0:
		_spacer(gap)


## A gap in the column.
func _spacer(h: int) -> void:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, h)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(s)


## The largest size up to NAME_FS at which the name fits `cw` px on one line,
## at the player's text size.
static func _name_size(text: String, cw: float) -> int:
	var fs := NAME_FS
	while fs > NAME_MIN and UiKit.DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x > cw:
		fs -= 2
	return fs


## Nothing in the column takes a touch: a tap on it is a tap on the stage.
func _quiet(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in n.get_children():
		_quiet(k)


## The headline number as it reads ("16-7", "112").
func _say(n: int) -> String:
	return "%d%s" % [n, str(data.get("post", ""))]


# --- The layout (one phone screen, no scroll) --------------------------------------
## The buttons at the foot (Skip the night left, Continue right; a beat on
## its own, Continue across), the column centred above them.
func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var w := size.x
	var h := size.y
	var cw := minf(w, MAX_W) - 2.0 * PAD
	var cx := (w - cw) / 2.0
	var half := (cw - 8.0) / 2.0
	_skip.position = Vector2(cx, h - PAD - BTN_H)
	_skip.size = Vector2(half, BTN_H)
	if is_solo():
		_continue.position = Vector2(cx, h - PAD - BTN_H)
		_continue.size = Vector2(cw, BTN_H)
	else:
		_continue.position = Vector2(cx + half + 8.0, h - PAD - BTN_H)
		_continue.size = Vector2(half, BTN_H)
	if _name != null:
		# The winner's name on one line across the column, however wide the screen.
		var fs := _name_size(_name.text, cw)
		UiKit.set_font_size(_name, fs)
		UiKit.shade(_name, fs)
		# Too long even at the smallest size: two lines, never cut off.
		var wide := UiKit.DISPLAY.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x > cw
		_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	# After the name's size: the column takes its width from its widest line.
	_col.position = Vector2(cx, PAD)
	_col.size = Vector2(cw, maxf(0.0, h - 3.0 * PAD - BTN_H))
	_place_art()
	_refit.call_deferred()


## The column back to its screen size (the column's width, the room above the
## buttons), once its lines have their sizes.
func _refit() -> void:
	if not is_instance_valid(_col) or size.x <= 0.0 or size.y <= 0.0:
		return
	_col.size = Vector2(minf(size.x, MAX_W) - 2.0 * PAD, maxf(0.0, size.y - 3.0 * PAD - BTN_H))


## The art centred in its band.
func _place_art() -> void:
	if _art == null or _band == null:
		return
	_art.size = _art.custom_minimum_size
	_art.position = Vector2((_band.size.x - _art.size.x) / 2.0, (_band.size.y - _art.size.y) / 2.0)
	_art.pivot_offset = _art.size / 2.0


## The stripes across the whole width, behind the band, once the column has
## placed it.
func _place_stripes() -> void:
	if _band == null or not _stripes.visible:
		return
	var top := _col.position.y + _band.position.y
	_stripes.position = Vector2(0.0, top)
	_stripes.size = Vector2(size.x, _band.size.y)
	_apply_stripes()


## Passes the stripes their size and wipe.
func _apply_stripes() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("area", _stripes.size)
	_mat.set_shader_parameter("run", _stripes.size.y * RUN)
	_mat.set_shader_parameter("top", 0.0)
	_mat.set_shader_parameter("bottom", _stripes.size.y)
	_mat.set_shader_parameter("wipe", _wipe_s)


## The stripes uncovered `s` px across the lean.
func _set_wipe(s: float) -> void:
	_wipe_s = s
	_apply_stripes()


# --- The run --------------------------------------------------------------------
## Starts the beat: with Reduced motion (and headless) the final frame;
## otherwise everything primed, then the beats.
func start() -> void:
	_layout()
	at_rest = false
	if not UiKit.motion_on():
		_rest()
		return
	_prime()
	_beats()


## Every piece that comes in, in reading order.
func _items() -> Array:
	var out: Array = []
	for c in [_art, _title, _name, _club, _figure, _unit, _line]:
		if c != null:
			out.append(c)
	out.append_array(_team)
	return out


## Nothing on the stage yet.
func _prime() -> void:
	_page.modulate.a = 0.0
	_wipe_s = -SW
	_apply_stripes()
	for c in _items():
		(c as Control).modulate.a = 0.0
		(c as Control).scale = Vector2.ONE


## The final frame, at once.
func _rest() -> void:
	_kill()
	_page.modulate.a = 1.0
	_wipe_s = 1e6
	_apply_stripes()
	for c in _items():
		(c as Control).modulate.a = 1.0
		(c as Control).scale = Vector2.ONE
	if _figure != null:
		_figure.text = _say(int(data.get("num", 0)))
	at_rest = true


## A tap anywhere but a button: every tween stops and every piece takes its
## final place. The beat then waits for Continue.
func jump_to_rest() -> void:
	if at_rest:
		return
	Feel.moved.append("beat_rest")
	_rest()


## A left click or tap on the stage jumps to the final frame.
func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		jump_to_rest()


## Continue, and Android Back on a beat on its own (it leaves as Continue does).
func go_on() -> void:
	_on_next()


## Continue.
func _on_next() -> void:
	_kill()
	next.emit()


## Skip the night.
func _on_skip() -> void:
	_kill()
	skip.emit()


## Leaving the tree stops every tween.
func _exit_tree() -> void:
	_kill()


## Stops every tween the beat started.
func _kill() -> void:
	for tw in _tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_tweens.clear()


## Run `f` at `t` seconds from the start.
func _at(t: float, f: Callable) -> void:
	var tw := create_tween()
	_tweens.append(tw)
	if t > 0.0:
		tw.tween_interval(t)
	tw.tween_callback(f)


## A new tracked tween, parallel.
func _tw() -> Tween:
	var tw := create_tween()
	tw.set_parallel(true)
	_tweens.append(tw)
	return tw


## Fade in over `secs`.
func _fade(c: Control, secs := UiKit.Motion.DUR_BASE) -> void:
	if c == null:
		return
	_tw().tween_property(c, "modulate:a", 1.0, secs).set_trans(UiKit.Motion.TRANS_SETTLE).set_ease(UiKit.Motion.EASE_SETTLE)


## Fade in, growing from `from` to its size.
func _grow(c: Control, from: float, secs: float) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2.ONE * from
	var tw := _tw()
	tw.tween_property(c, "scale", Vector2.ONE, secs).set_trans(UiKit.Motion.TRANS_SETTLE).set_ease(UiKit.Motion.EASE_SETTLE)
	tw.tween_property(c, "modulate:a", 1.0, secs).set_trans(UiKit.Motion.TRANS_SETTLE).set_ease(UiKit.Motion.EASE_SETTLE)


## The stamp: from LAND_FROM down to its size with the one overshoot.
func _stamp(c: Control, secs: float) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2.ONE * UiKit.Motion.LAND_FROM
	var tw := _tw()
	tw.tween_property(c, "scale", Vector2.ONE, secs).set_trans(UiKit.Motion.TRANS_STAMP).set_ease(UiKit.Motion.EASE_STAMP)
	tw.tween_property(c, "modulate:a", 1.0, UiKit.Motion.DUR_LAND_FADE).set_trans(UiKit.Motion.TRANS_IN).set_ease(UiKit.Motion.EASE_IN)


## Everything is in its final place (the stripes uncovered for good, so a
## wider window later still shows them whole).
func _settled() -> void:
	_wipe_s = 1e6
	_apply_stripes()
	at_rest = true
	Feel.moved.append("beat_settled")


## Schedules the beat: the page, the stripes and the art, the award's name,
## then the winner, his club, his number and the line (or the finale's lines,
## one at a time); settled after the last.
func _beats() -> void:
	_at(0.0, func() -> void:
		_tw().tween_property(_page, "modulate:a", 1.0, DUR_PAGE).set_trans(UiKit.Motion.TRANS_IN).set_ease(Tween.EASE_IN_OUT)
		if _mat != null:
			# The column may not have placed the band yet: its height is known.
			var band := maxf(_stripes.size.y, _band.custom_minimum_size.y)
			_tw().tween_method(_set_wipe, -SW, size.x + band * RUN + SW, UiKit.Motion.DUR_MILESTONE) \
					.set_trans(UiKit.Motion.TRANS_IN).set_ease(Tween.EASE_IN_OUT)
		_grow(_art, 0.92, UiKit.Motion.DUR_MILESTONE))
	_at(T_TITLE, func() -> void: _fade(_title))
	var end := T_TITLE + UiKit.Motion.DUR_BASE
	if is_team():
		for i in range(_team.size()):
			var c: Control = _team[i]
			var t := T_NAME + T_TEAM_GAP * i
			_at(t, func() -> void:
				Feel.press("tick")
				_fade(c))
			end = t + UiKit.Motion.DUR_BASE
	else:
		_at(T_NAME, func() -> void:
			Feel.press("land")
			_stamp(_name, UiKit.Motion.DUR_BASE))
		_at(T_CLUB, func() -> void: _fade(_club))
		end = T_CLUB + UiKit.Motion.DUR_BASE
		if _figure != null:
			var to := int(data.get("num", 0))
			_figure.text = _say(0)
			_at(T_COUNT, func() -> void:
				_fade(_figure, UiKit.Motion.DUR_FAST)
				_fade(_unit)
				Feel.moved.append("count_up")
				_tw().tween_method(func(v: float) -> void: _figure.text = _say(roundi(v)), 0.0, float(to),
						UiKit.Motion.DUR_MILESTONE).set_trans(UiKit.Motion.TRANS_SETTLE).set_ease(UiKit.Motion.EASE_SETTLE))
			end = T_COUNT + UiKit.Motion.DUR_MILESTONE
		if _line != null:
			_at(T_LINE, func() -> void:
				Feel.press("tick")
				_fade(_line))
			end = T_LINE + UiKit.Motion.DUR_BASE
	_at(end, _settled)
