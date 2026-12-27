class_name AwardBeat
extends Control
## One beat of an awards night (awards season spec 4.2; director 2026-12-05,
## "A short beat each": the award's art large, the winner's name big in his
## club's colour, his headline number counting up, and one line of football
## context; no walk-on and no sparkles). The trophy fills a stage of the winner's
## club stripes (the premiership ceremony's lean): across the top of a phone, down
## the left of a wide screen. Medals hang from its head, cups and statues stand on
## its foot. The award's name comes first; his name stamps in at 1.0 s; his club
## and his guernsey, at the stage's edge, at 1.2 s; his number counts up from
## 1.4 s; the line comes at 2.8 s. The All-Australian team is the night's finale
## (spec 4.3): its four lines land one at a time, the captain and vice-captain marked
## on their names, then how many of ours were picked.
##
## A tap anywhere but a button puts the beat at its final frame; Continue goes
## on; Skip the night, there from the first frame, goes to the results sheet.
## A beat on its own (data "solo": your club's best and fairest, the Norm Smith
## on the dais) has Continue alone, across the column. Data "eyebrow" names the
## occasion ("2026 Grand Final"); else "<year> AFL Awards" and how far the night is.
## Reduced motion and headless runs open on the final frame. Presentation only.

## Continue.
signal next
## Skip the night.
signal skip

## The ceremony's stripes (the premiers' lean), reused for the winner's club.
const STRIPES := PremiershipCeremony.STRIPES
## A stage this wide stands beside the words, not over them.
const SPLIT_W := 720.0
## The margin round the words and the buttons: a phone's, and a wide screen's.
const PAD := [16.0, 40.0]
## The buttons' height, and one's greatest width on a wide screen.
const BTN_H := 48.0
const BTN_W := 260.0
## The winner's words' greatest width.
const WORDS_W := 620.0
## The sizes the team's names are set in, the largest that fits first.
const TEAM_FS := [24, 22, 20, 18, 16]
## The largest a phone sets them, and the stage it would like to keep over them: a size is
## taken only with this much of the map still showing.
const TEAM_PHONE := 20
const TEAM_STAGE := 160.0
## A phone's stage: the least worth drawing, and the most.
const STAGE_H := [84.0, 420.0]
## A wide screen's stage: its share of the width along the top (an award's, the team's),
## and how far its edge leans in by the foot, as a share of the height.
const STAGE_W := [0.52, 0.32]
const LEAN := 0.26
## Where a trophy stands on a wide screen's stage, as a share of the height.
const FLOOR := 0.86
## The trophy's greatest height on a wide screen.
const ART_MAX := 480.0
## The winner's guernsey: a phone's, under the stage, and a wide screen's, on its edge.
const CREST := [88.0, 124.0]
## The winner's name in the display cut, shrunk to fit a long name: a phone's size, a wide
## screen's, and the least.
const NAME_FS := [40, 52]
const NAME_MIN := 26
## The stage's edge in the club's ink.
const RIM := 5.0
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
## Which award of the night this is, and how many it has (0: a beat on its own).
var at := 0
var of := 0
## True once everything is in its final place.
var at_rest := false

## The plain page.
var _page: ColorRect
## Whether the stage stands beside the words (a wide screen), and the words' width.
var _split := false
var _cw := 0.0
## The art's size as last drawn.
var _art_side := -1.0
## The stage: the stripes of the winner's club (two dark tones for the team).
var _stripes: ColorRect
## The stripes' shader material.
var _mat: ShaderMaterial
## How far across the lean the stripes are uncovered (px), and how far they go.
var _wipe_s := 0.0
var _wipe_to := 0.0
## The stage's floor and its edge, drawn over the stripes.
var _rim: Control
## The occasion, how far the night is ("2 of 6"), and the award's name.
var _head: VBoxContainer
var _when: Label
var _far: Label
## The column of the winner's words.
var _col: VBoxContainer
## The art.
var _art: Control
## The award's name.
var _title: Label
## The winner's guernsey.
var _crest: Control
## The winner's name.
var _name: Label
## His club.
var _club: Label
## His headline number and what it is ("coaches' votes"), side by side where they fit.
var _count: BoxContainer
var _figure: Label
var _unit: Label
## The line of football context.
var _line: Label
## The finale's lines and the ours line, in order, and the size of their names.
var _team: Array[Control] = []
var _team_fs := 0
## A wide screen too low for the finale's lines under each other: they stand two and two across
## the whole page, with no stage beside them.
var _paired := false
## Continue.
var _continue: Button
## Skip the night.
var _skip: Button
## Every tween the beat started, so a tap or leaving can stop them all.
var _tweens: Array[Tween] = []


## A beat for `d` (one of AwardsNight.beats()) in season `y`, award `i` of the night's `n`
## (left out: a beat on its own).
static func make(d: Dictionary, y: int, i := 0, n := 0) -> AwardBeat:
	var b := AwardBeat.new()
	b.name = "AwardBeat"
	b.data = d
	b.year = y
	b.at = i
	b.of = n
	b._build()
	return b


## Whether this beat stands alone: Continue only, no Skip the night.
func is_solo() -> bool:
	return bool(data.get("solo", false))


## Whether this is the All-Australian finale.
func is_team() -> bool:
	return str(data.get("kind", "")) == "team"


## The finale's line `heading` (or a results sheet's), `room` px wide: the heading, then each
## man's guernsey and name (at size `fs`) in his club's ink, the captain and vice-captain said
## after theirs, ours on a wash of our colour, flowing onto as many rows as it needs. `lead_w`
## puts the heading beside them in a column that wide (0: over them); `clubs` writes each man's
## club after his name.
static func team_line(heading: String, rows: Array, room: float, lead_w := 0.0, clubs := false, fs := UiKit.BODY) -> Control:
	var out: BoxContainer = UiKit.hbox(UiKit.Space.PAD) if lead_w > 0.0 else UiKit.vbox(UiKit.Space.SLIM)
	out.name = "TeamLine_" + heading.replace(" ", "")
	var h := UiKit.lbl(heading, fs, UiKit.HEAD, true)
	if lead_w > 0.0:
		h.custom_minimum_size.x = lead_w
		h.size_flags_horizontal = Control.SIZE_FILL
		h.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	out.add_child(h)
	var flow := HFlowContainer.new()
	flow.name = "Names"
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	flow.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	for r in rows:
		flow.add_child(_team_man(r, clubs, fs, room - (lead_w + UiKit.Space.PAD if lead_w > 0.0 else 0.0)))
	out.add_child(flow)
	return out


## What a man is in the team beyond his place: "captain", "vice-captain" or "", in letters
## where his row has not `room` px for the word.
static func _role(r: Dictionary, clubs: bool, fs: int, room: float) -> String:
	for role in [["captain", "captain", "(c)"], ["vice", "vice-captain", "(vc)"]]:
		if bool(r.get(role[0], false)):
			return role[1] if _man_wide(r, clubs, fs, str(role[1])) <= room else role[2]
	return ""


## How wide a man stands in the team: his guernsey, his name, his club with `clubs`, `role`
## after them, and the wash's margins round one of ours.
static func _man_wide(r: Dictionary, clubs: bool, fs: int, role: String) -> float:
	var club := str(r.get("club", ""))
	var w := float(UiKit.px(fs + 4)) + UiKit.Space.CLOSE + StatsSide.wide(GameState.award_name(r), fs)
	for beside in [GameDB.club_short(club) if clubs else "", role]:
		if beside != "":
			w += UiKit.Space.CLOSE + StatsSide.wide(beside, _club_fs(fs))
	if club != "" and club == GameState.my_club:
		w += UiKit.Space.EASY + UiKit.Space.CLOSE
	return w


## One man of the team in `room` px: his club's guernsey and his name (and with `clubs` his
## club), and whether he captains it; ours stands on our wash.
static func _team_man(r: Dictionary, clubs: bool, fs: int, room: float) -> Control:
	var club := str(r.get("club", ""))
	var ours := club != "" and club == GameState.my_club
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.add_child(StatsSide.guernsey(club, 0, float(UiKit.px(fs + 4))))
	var l := UiKit.line(GameState.award_name(r), fs, UiKit.club_name_colour(UiKit.club_ink(club)), true)
	l.name = "Ours" if ours else "Name"
	h.add_child(l)
	if clubs:
		var where := StatsSide.club_line(club)
		UiKit.set_font_size(where, _club_fs(fs))
		h.add_child(where)
	var role := _role(r, clubs, fs, room)
	if role != "":
		var said := UiKit.line(role, _club_fs(fs), UiKit.TEXT)
		said.name = "Role"
		h.add_child(said)
	if not ours:
		return h
	var plate := PanelContainer.new()
	var face := StatsSide.row_style(club, false, true)
	face.content_margin_left = UiKit.Space.EASY
	face.content_margin_right = UiKit.Space.CLOSE
	plate.add_theme_stylebox_override("panel", face)
	plate.add_child(h)
	return plate


## A man's club beside his name: a size under it.
static func _club_fs(fs: int) -> int:
	return UiKit.BODY if fs >= 20 else UiKit.SECONDARY


## The width of the headings' column where they stand beside the names.
static func _lead_w(lines: Array, fs: int) -> float:
	var w := 0.0
	for ln in lines:
		w = maxf(w, ceilf(StatsSide.wide(str(ln[0]), fs)) + 2.0)
	return w


## The largest of TEAM_FS at which `lines` (each [heading, men]) stand in `area`, `gap` px
## apart, with their headings over the names or (`beside`) in a column of their own.
static func team_size(lines: Array, area: Vector2, gap: float, clubs := false, beside := false) -> int:
	for fs in TEAM_FS:
		if _team_fits(lines, area, gap, clubs, beside, fs):
			return fs
	return TEAM_FS[-1]


## Whether `lines` stand in `area` at size `fs` (see team_size).
static func _team_fits(lines: Array, area: Vector2, gap: float, clubs: bool, beside: bool, fs: int) -> bool:
	var row := maxf(ceilf(UiKit.BOLD.get_height(UiKit.px(fs))), float(UiKit.px(fs + 4)))
	var room := area.x - (_lead_w(lines, fs) + UiKit.Space.PAD if beside else 0.0)
	var used := gap * (lines.size() - 1)
	for ln in lines:
		var deep := 1
		var across := 0.0
		for r in ln[1]:
			var w := _man_wide(r, clubs, fs, _role(r, clubs, fs, room))
			if w > room:
				return false
			if across > 0.0 and across + UiKit.Space.PAD + w > room:
				deep += 1
				across = w
			else:
				across += w + (UiKit.Space.PAD if across > 0.0 else 0)
		used += deep * row + (deep - 1) * UiKit.Space.SLIM
		if not beside:
			used += ceilf(UiKit.BOLD.get_height(UiKit.px(fs))) + UiKit.Space.SLIM
	return used <= area.y


# --- The build ------------------------------------------------------------------
## Makes every piece: the page, the stage and its art, the head (the occasion and the
## award), the words (the winner, his club, his number, the line; or the finale's lines),
## then Skip the night and Continue.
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
	# A team has no one club: its stage is striped in the page's own dark tones.
	var cols := [UiKit.PANEL, UiKit.PANEL_ALT] if is_team() or club == "" else GameDB.club_colours(club)
	var sh := Shader.new()
	sh.code = STRIPES
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("sw", SW)
	_mat.set_shader_parameter("col_a", cols[0])
	_mat.set_shader_parameter("col_b", cols[1])
	_stripes.material = _mat
	add_child(_stripes)
	_rim = Control.new()
	_rim.name = "Rim"
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rim.draw.connect(_draw_rim)
	add_child(_rim)
	_rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art = Control.new()
	_art.name = "BeatArt"
	add_child(_art)
	_build_head()
	_col = VBoxContainer.new()
	_col.name = "Column"
	_col.alignment = BoxContainer.ALIGNMENT_BEGIN
	_col.add_theme_constant_override("separation", UiKit.Space.SLIM)
	add_child(_col)
	if not is_team():
		_build_winner(club)
	for c in [_art, _head, _col, _crest]:
		if c != null:
			_quiet(c)
	_skip = UiKit.btn("Skip the night", UiKit.NAME)
	_skip.name = "SkipNight"
	_skip.custom_minimum_size.y = BTN_H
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
	# A wrapping line measures itself one character wide until the column has given it a
	# width: each time the words settle, everything is placed again round their height.
	for c in [_head, _col]:
		c.minimum_size_changed.connect(_place, CONNECT_DEFERRED)


## The occasion ("2027 AFL Awards") with how far the night is, and the award's name.
func _build_head() -> void:
	_head = UiKit.vbox(UiKit.Space.TIGHT)
	_head.name = "BeatHead"
	add_child(_head)
	var row := UiKit.hbox(UiKit.Space.PAD)
	_head.add_child(row)
	_when = UiKit.line(str(data.get("eyebrow", "%d AFL Awards" % year)), UiKit.BODY, UiKit.TEXT, true)
	_when.name = "BeatOccasion"
	row.add_child(_when)
	if of > 1:
		var steps := Steps.new(at, of)
		steps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		steps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(steps)
		_far = UiKit.line("%d of %d" % [at, of], UiKit.BODY, UiKit.TEXT, true)
		_far.name = "BeatStep"
		row.add_child(_far)
	_title = UiKit.heading(str(data.get("award", "")), UiKit.HEADING_MAX)
	_title.name = "BeatAward"
	_head.add_child(_title)


## The winner: his guernsey, his name, his club, his number and what it is, and the line.
func _build_winner(club: String) -> void:
	var ink := UiKit.club_name_colour(UiKit.club_ink(club))
	_crest = Control.new()
	_crest.name = "BeatGuernsey"
	add_child(_crest)
	_name = UiKit.figure(str(data.get("name", "")), NAME_FS[0], ink)
	_name.name = "BeatWinner"
	_col.add_child(_name)
	_club = UiKit.line(GameDB.club_name(club), UiKit.NAME, StatsSide.code_ink(club), true)
	_club.name = "BeatClub"
	_col.add_child(_club)
	if int(data.get("num", -1)) >= 0:
		_col.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		_count = BoxContainer.new()
		_count.name = "BeatCount"
		_count.add_theme_constant_override("separation", UiKit.Space.ROOM)
		_col.add_child(_count)
		_figure = UiKit.figure(_say(int(data["num"])), UiKit.HERO, UiKit.TEXT)
		_figure.name = "BeatFigure"
		# Counting up, it keeps the room its last figure takes.
		_figure.custom_minimum_size.x = ceilf(StatsSide.figure_wide(_figure.text, UiKit.HERO))
		_count.add_child(_figure)
		if str(data.get("unit", "")) != "":
			_unit = UiKit.line(str(data["unit"]), UiKit.HEADING, UiKit.TEXT, true)
			_unit.name = "BeatUnit"
			_unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_count.add_child(_unit)
	if str(data.get("line", "")) != "":
		_line = UiKit.lbl(str(data["line"]), UiKit.NAME, UiKit.TEXT)
		_line.name = "BeatLine"
		_col.add_child(_line)


## The finale: the team in its lines, their names at size `fs`, and how many of ours were
## picked. A wide screen (`split`) puts each line's heading beside its names, a phone over them.
func _build_team(split: bool, fs: int) -> void:
	UiKit.clear(_col)
	_team.clear()
	_team_fs = fs
	var lines: Array = data.get("lines", [])
	var lead_w := _lead_w(lines, fs) if split else 0.0
	for ln in lines:
		_team.append(team_line(str(ln[0]), ln[1], _pair_w() if _paired else _cw, 0.0 if _paired else lead_w, false, fs))
	if str(data.get("ours_line", "")) != "":
		var l := UiKit.lbl(str(data["ours_line"]), UiKit.NAME, StatsSide.mine_ink(), true)
		l.name = "Team_ours_line"
		_team.append(l)
	_col.add_theme_constant_override("separation", UiKit.Space.ROOM if split else UiKit.Space.CLOSE)
	var sides: BoxContainer = null
	if _paired:
		sides = UiKit.hbox(UiKit.Space.GUTTER)
		_col.add_child(sides)
		for i in range(2):
			var side := UiKit.vbox(UiKit.Space.ROOM)
			side.custom_minimum_size.x = _pair_w()
			sides.add_child(side)
	for i in range(_team.size()):
		var on: Container = _col if sides == null or i >= lines.size() else sides.get_child(0 if i < _half(lines) else 1)
		on.add_child(_team[i])
	_quiet(_col)


## How many of the finale's lines stand in the first of the two columns.
func _half(lines: Array) -> int:
	return ceili(lines.size() / 2.0)


## The width of each of the two columns.
func _pair_w() -> float:
	return floorf((_cw - UiKit.Space.GUTTER) / 2.0)


## The largest size up to `most` at which the name fits `cw` px on one line,
## at the player's text size.
static func _name_size(text: String, cw: float, most: int) -> int:
	var fs := most
	while fs > NAME_MIN and UiKit.DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x > cw:
		fs -= 2
	return fs


## Nothing on the stage takes a touch: a tap on it is a tap on the stage.
func _quiet(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in n.get_children():
		_quiet(k)


## The headline number as it reads ("16-7", "112").
func _say(n: int) -> String:
	return "%d%s" % [n, str(data.get("post", ""))]


# --- The layout (one screen, no scroll) ---------------------------------------------
## The words fitted to this size, then everything in its place: the stage over the words on
## a phone, beside them on a wide screen; the buttons at the foot (Skip the night left,
## Continue right; a beat on its own, Continue across).
func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var split := size.x >= SPLIT_W
	var turned := split != _split
	_split = split
	_size_words()
	var safe := ScreenLayout.safe_insets()
	_cw = size.x - float(PAD[0]) * 2.0 - safe.x - safe.z
	if split:
		_cw = size.x - floorf(size.x * float(STAGE_W[1 if is_team() else 0])) - UiKit.Space.GUTTER - float(PAD[1]) - safe.z
		if not is_team():
			_cw = minf(_cw, WORDS_W)
	StatsSide.balance(_title, _head_wide(), UiKit.HEADING_MAX)
	if is_team():
		var were := _paired
		_paired = false
		var fs := _finale_size(safe)
		if were != _paired:
			turned = true
		if _team.is_empty() or turned or fs != _team_fs:
			_build_team(split, fs)
	if split:
		_fit_words(_cw, HORIZONTAL_ALIGNMENT_LEFT, NAME_FS[1])
	else:
		_fit_words(_cw, HORIZONTAL_ALIGNMENT_LEFT if is_team() else HORIZONTAL_ALIGNMENT_CENTER, NAME_FS[0])
	_place()


## The size of the finale's names: what the height has room for, with the award's name over
## them and ours under them. A phone keeps a good stage over them if it can, then a slip of
## one, before the names go under NAME.
func _finale_size(safe: Vector4) -> int:
	var lines: Array = data.get("lines", [])
	var gap := float(UiKit.Space.ROOM if _split else UiKit.Space.CLOSE)
	var tall := size.y - safe.y - safe.w - BTN_H - _head_tall()
	if str(data.get("ours_line", "")) != "":
		tall -= ceilf(UiKit.BOLD.get_height(UiKit.px(UiKit.NAME))) + gap
	if _split:
		tall -= UiKit.Space.GUTTER + UiKit.Space.COLUMN + UiKit.Space.PAD * 2.0
		var one := team_size(lines, Vector2(_cw, tall), gap, false, true)
		if _team_fits(lines, Vector2(_cw, tall), gap, false, true, one):
			return one
		_paired = true
		_cw = size.x - float(PAD[0]) * 2.0 - safe.x - safe.z
		var half := _half(lines)
		return mini(team_size(lines.slice(0, half), Vector2(_pair_w(), tall), gap),
				team_size(lines.slice(half), Vector2(_pair_w(), tall), gap))
	tall -= float(PAD[0]) + UiKit.Space.PAD * 2.0 + UiKit.Space.CLOSE + UiKit.Space.EASY
	for stage in [TEAM_STAGE, float(STAGE_H[0]), 0.0]:
		var fs := mini(team_size(lines, Vector2(_cw, tall - stage), gap), TEAM_PHONE)
		if fs >= UiKit.NAME:
			return fs
	return TEAM_FS[-1]


## How wide the head is: the words' column, on a wide screen no wider than the buttons under it.
func _head_wide() -> float:
	return minf(_cw, BTN_W * 2.0 + UiKit.GAP) if _split else _cw


## How tall the head stands, from its words: a wrapping line doesn't know its own height until
## it is laid out.
func _head_tall() -> float:
	return ceilf(_when.get_minimum_size().y) + UiKit.Space.TIGHT + ceilf(UiKit.DISPLAY.get_multiline_string_size(
			_title.text, HORIZONTAL_ALIGNMENT_LEFT, _head_wide(), UiKit.px(UiKit.HEADING_MAX)).y)


## Everything in its place round the words' height.
func _place() -> void:
	if _cw <= 0.0 or not is_instance_valid(_col):
		return
	if _split:
		_place_wide()
	else:
		_place_phone()
	_apply_stripes()
	_rim.queue_redraw()


## A phone: the head, the stage across the page, the winner's guernsey under its foot, clear
## of the trophy, and the words centred under that.
func _place_phone() -> void:
	var safe := ScreenLayout.safe_insets()
	var pad: float = PAD[0]
	var cw := _cw
	var x := pad + safe.x
	var foot := size.y - safe.w - pad - BTN_H
	_place_buttons(x, foot, cw)
	_head.position = Vector2(x, safe.y + UiKit.Space.PAD)
	_head.size = Vector2(cw, _head.get_combined_minimum_size().y)
	var top := _head.position.y + _head.size.y + UiKit.Space.CLOSE
	var words := _col.get_combined_minimum_size().y
	var crest: float = CREST[0] if _crest != null and _pictured() else 0.0
	# What the words, the guernsey over them and their gaps leave is the stage's.
	var under := UiKit.Space.EASY + (crest + UiKit.Space.CLOSE if crest > 0.0 else 0.0)
	var room := foot - UiKit.Space.PAD - words - under - top
	var stage := clampf(room, 0.0, STAGE_H[1])
	if stage < STAGE_H[0]:
		stage = 0.0
	_stripes.position = Vector2(0.0, top)
	_stripes.size = Vector2(size.x, stage)
	_stripes.visible = stage > 0.0
	_wipe_to = 1e6
	_put_art(Rect2(0.0, top, size.x, stage), stage - UiKit.Space.CLOSE)
	var y := top + stage + under + maxf(0.0, room - stage) * 0.5
	if crest > 0.0:
		_put_crest(Vector2(size.x / 2.0, y - UiKit.Space.CLOSE - crest * 0.5), crest)
	_col.position = Vector2(x, y)
	_col.size = Vector2(cw, words)


## A wide screen: the stage down the left with a leaning edge, the winner's guernsey on that
## edge, and the head, the words and the buttons down the right.
func _place_wide() -> void:
	var safe := ScreenLayout.safe_insets()
	var h := size.y
	var edge := 0.0 if _paired else floorf(size.x * float(STAGE_W[1 if is_team() else 0]))
	var x := float(PAD[0]) + safe.x if _paired else edge + UiKit.Space.GUTTER
	var cw := _cw
	var foot := h - safe.w - UiKit.Space.GUTTER - BTN_H
	# The night's line over the words ends where the buttons under them do.
	var line := _head_wide()
	_place_buttons(x, foot, line)
	_head.size = Vector2(line, _head.get_combined_minimum_size().y)
	var words := _col.get_combined_minimum_size().y
	var gap := float(UiKit.Space.PAD if is_team() else UiKit.Space.BROAD)
	var y := maxf(UiKit.Space.COLUMN + safe.y, (foot - _head.size.y - gap - words) * 0.5)
	_head.position = Vector2(x, y)
	_col.position = Vector2(x, y + _head.size.y + gap)
	_col.size = Vector2(cw, words)
	_stripes.position = Vector2.ZERO
	_stripes.size = size
	_stripes.visible = not _paired
	_wipe_to = edge
	var lean := h * LEAN
	_put_art(Rect2(0.0, 0.0, maxf(0.0, edge - lean * 0.5), h * FLOOR), maxf(0.0, minf(ART_MAX, minf(h * 0.68, edge - lean * 0.72))))
	if _crest != null and _pictured():
		var at_y := _col.position.y + _name.get_minimum_size().y
		_put_crest(Vector2(edge - lean * at_y / h, at_y), CREST[1])


## The buttons across `cw` px at `y`: Skip the night and Continue, or Continue alone.
func _place_buttons(x: float, y: float, cw: float) -> void:
	var half := (cw - UiKit.GAP) / 2.0
	_skip.position = Vector2(x, y)
	_skip.size = Vector2(half, BTN_H)
	_continue.position = Vector2(x if is_solo() else x + half + UiKit.GAP, y)
	_continue.size = Vector2(cw if is_solo() else half, BTN_H)


## The lines round the winner's name: a step larger on a wide screen.
func _size_words() -> void:
	for pair in [[_when, UiKit.NAME, UiKit.BODY], [_far, UiKit.NAME, UiKit.BODY], [_club, UiKit.HEADING, UiKit.NAME],
			[_unit, UiKit.SECTION_HEAD, UiKit.HEADING], [_line, UiKit.HEADING, UiKit.NAME]]:
		if pair[0] != null:
			UiKit.set_font_size(pair[0], int(pair[1 if _split else 2]))


## The words fitted to a column `cw` px wide and lined up `align`: the winner's name at the
## largest size up to `most` that holds it on one line, his number beside what it is where
## both fit.
func _fit_words(cw: float, align: HorizontalAlignment, most: int) -> void:
	if _name != null:
		var fs := _name_size(_name.text, cw, most)
		UiKit.set_font_size(_name, fs)
		UiKit.shade(_name, fs)
		# Too long even at the smallest size: two lines, never cut off.
		var wide := UiKit.DISPLAY.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x > cw
		_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	for l in [_name, _club, _line, _figure, _unit]:
		if l != null:
			l.horizontal_alignment = align
	if _line != null:
		StatsSide.balance(_line, cw, UiKit.HEADING if _split else UiKit.NAME,
				Control.SIZE_SHRINK_CENTER if align == HORIZONTAL_ALIGNMENT_CENTER else Control.SIZE_SHRINK_BEGIN)
	if _count != null:
		_count.alignment = BoxContainer.ALIGNMENT_CENTER if align == HORIZONTAL_ALIGNMENT_CENTER else BoxContainer.ALIGNMENT_BEGIN
		if _unit != null:
			_count.vertical = _figure.custom_minimum_size.x + UiKit.Space.ROOM \
					+ StatsSide.wide(_unit.text, UiKit.SECTION_HEAD if _split else UiKit.HEADING) > cw
			_count.add_theme_constant_override("separation", UiKit.Space.TUCK if _count.vertical else UiKit.Space.ROOM)
	_col.size.x = cw


## Whether the award has a picture. One without hangs the winner's guernsey in a frame.
func _pictured() -> bool:
	return HonoursArt.has_art(str(data.get("art", "")))


## The award's art in `on`, at most `most` px high: a medal hangs from its head, a trophy
## stands on its foot, and what does neither is centred. An award with no picture is a
## frame, and the winner's guernsey goes into it with his club.
func _put_art(on: Rect2, most: float) -> void:
	var id := str(data.get("art", ""))
	var known := _pictured()
	var side := floorf(minf(most, on.size.x * 0.92) * (1.0 if known else 0.9))
	if not is_equal_approx(_art_side, side):
		_art_side = side
		UiKit.clear(_art)
		if side > 0.0:
			_art.add_child(HonoursArt.view(id, side, str(data.get("club", "")), year, "") if known else HonoursArt.frame(side))
			_quiet(_art)
	if side <= 0.0:
		if _crest != null and not known:
			_crest.visible = false
		return
	var view := _art.get_child(_art.get_child_count() - 1) as Control
	_art.size = view.custom_minimum_size
	view.size = _art.size
	var y := on.position.y + (on.size.y - _art.size.y) * 0.5
	if known and id.ends_with("_medal"):
		y = on.position.y
	elif known and HonoursArt.entry(id).has("base_y"):
		y = on.end.y - _art.size.y
	_art.position = Vector2(on.position.x + (on.size.x - _art.size.x) * 0.5, y).round()
	_art.pivot_offset = _art.size * 0.5
	if _crest != null and not known:
		_put_crest(_art.position + _art.size * 0.5, side * HonoursArt.FRAMED)


## The winner's guernsey, `side` px across, centred on `c`.
func _put_crest(c: Vector2, side: float) -> void:
	_crest.visible = true
	if _crest.get_child_count() == 0 or not is_equal_approx(_crest.size.x, side):
		UiKit.clear(_crest)
		var g := StatsSide.guernsey(str(data.get("club", "")), _number(), side)
		_crest.add_child(g)
		_quiet(_crest)
		_crest.size = Vector2(side, side)
		g.size = _crest.size
	_crest.position = (c - _crest.size * 0.5).round()
	_crest.pivot_offset = _crest.size * 0.5


## The winner's guernsey number, 0 when he has none (a coach, a man since gone).
func _number() -> int:
	return int(StatsAwards._find(str(data.get("id", ""))).get("num", 0))


## The stage's floor (a wide screen's, in shadow) and its edge in the club's ink.
func _draw_rim() -> void:
	if not _stripes.visible:
		return
	var club := str(data.get("club", ""))
	var ink := UiKit.HEAD if is_team() or club == "" else UiKit.club_ink(club)
	if not _split:
		_rim.draw_rect(Rect2(0.0, _stripes.position.y + _stripes.size.y - RIM * 0.5, size.x, RIM), ink)
		return
	var edge := _wipe_to
	var lean := size.y * LEAN
	var y := size.y * FLOOR
	_rim.draw_colored_polygon(PackedVector2Array([Vector2(0.0, y), Vector2(edge - lean * FLOOR, y),
			Vector2(edge - lean, size.y), Vector2(0.0, size.y)]), Color(UiKit.INK, 0.72))
	_rim.draw_line(Vector2(edge, 0.0), Vector2(edge - lean, size.y), ink, RIM, true)


## Passes the stripes their size, lean and wipe.
func _apply_stripes() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("area", _stripes.size)
	_mat.set_shader_parameter("run", _stripes.size.y * (LEAN if _split else RUN))
	_mat.set_shader_parameter("top", 0.0)
	_mat.set_shader_parameter("bottom", _stripes.size.y)
	_mat.set_shader_parameter("wipe", minf(_wipe_s, _wipe_to))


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
	for c in [_rim, _art, _title, _name, _crest, _club, _figure, _unit, _line]:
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


## The stamp: from LAND_FROM down to its size with the one overshoot, about the middle of
## its words.
func _stamp(c: Label, secs: float) -> void:
	c.pivot_offset = c.size / 2.0
	if c.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
		c.pivot_offset.x = minf(c.size.x, c.get_minimum_size().x) / 2.0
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
## then the winner, his club with his guernsey, his number and the line (or the
## finale's lines, one at a time); settled after the last.
func _beats() -> void:
	_at(0.0, func() -> void:
		_tw().tween_property(_page, "modulate:a", 1.0, DUR_PAGE).set_trans(UiKit.Motion.TRANS_IN).set_ease(Tween.EASE_IN_OUT)
		var across := minf(_wipe_to, size.x + _stripes.size.y * RUN + SW)
		_tw().tween_method(_set_wipe, -SW, across, UiKit.Motion.DUR_MILESTONE) \
				.set_trans(UiKit.Motion.TRANS_IN).set_ease(Tween.EASE_IN_OUT)
		_fade(_rim, UiKit.Motion.DUR_MILESTONE)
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
		_at(T_CLUB, func() -> void:
			_fade(_club)
			_grow(_crest, 0.8, UiKit.Motion.DUR_BASE))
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


## How far the night is: a block for each of its awards, those that have come filled in.
class Steps extends Control:
	## A block's height, the gap between two, and one's greatest width.
	const HIGH := 6.0
	const GAP := 4.0
	const MOST := 34.0
	## The award on now, and how many there are.
	var _on := 0
	var _of := 0

	## Award `on` of `of`.
	func _init(on: int, of: int) -> void:
		name = "BeatSteps"
		_on = on
		_of = of
		custom_minimum_size = Vector2(of * (HIGH + GAP), HIGH)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## The blocks from the right, where the words beside them say how many.
	func _draw() -> void:
		var w := minf(MOST, (size.x - GAP * (_of - 1)) / _of)
		var x := size.x - _of * w - (_of - 1) * GAP
		for i in range(_of):
			draw_rect(Rect2(x + i * (w + GAP), 0.0, w, HIGH), UiKit.HEAD if i < _on else UiKit.SURFACE)
