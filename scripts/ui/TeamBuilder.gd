class_name TeamBuilder
extends BoxContainer
## The one team viewer (director's PC playtest, 2026-10-07): your side on the oval with the
## interchange under it, and everyone else in rows beside it (under it on a phone). A man in the
## side is a plate, as on a coach's magnet board: his name on his club's ink, then where he plays
## and his figure. Tap one player, then another, to swap them - field, bench or list; on a PC drag
## one onto another. Every move is your selection at once: the match uses it, and the screen's
## lines follow (`changed`). A player who can't play (injured, suspended) can't be put in the
## side; the screen says why.

## Sent with the move's note whenever the side changes.
signal changed(note: String)
## Sent with a player's id to open his profile.
signal inspect(id: String)
## A player was tapped or clicked (a screen that shows the list as its own stage goes back to the oval).
signal tapped
## The plates and rows were turned to another figure: a key of FIGURES.
signal figure_picked(key: String)

## Selection lines -> the oval's spots, in order (FormationView.SLOTS). The
## centre square is MID (centre, two inside mids); the wings are WING.
const SPOTS := {
	"RUCK": ["RUCK"], "MID": ["C", "IL", "IR"], "WING": ["WL", "WR"],
	"DEF": ["FB", "HBFL", "HBFR", "BPL", "BPR", "CB"],
	"FWD": ["FF", "HFFL", "HFFR", "FPL", "FPR", "HFF"],
}
## The side's lines, the bench last.
const LINES := ["RUCK", "MID", "WING", "DEF", "FWD", "BENCH"]
## Up the screen the ground is eight rows deep, full forward's end first: the spots in each row,
## left to right.
const ROWS_UP := [["FF"], ["FPL", "FPR"], ["HFFL", "HFF", "HFFR"], ["WL", "RUCK", "WR"], ["IL", "C", "IR"],
		["HBFL", "CB", "HBFR"], ["BPL", "BPR"], ["FB"]]
## Team selection's rows: the same seats, but the centre man stands between his wings and the ruck
## between the inside mids, so each row is a line of the side as a team sheet names it.
const ROWS_BOARD := [["FF"], ["FPL", "FPR"], ["HFFL", "HFF", "HFFR"], ["WL", "C", "WR"], ["IL", "RUCK", "IR"],
		["HBFL", "CB", "HBFR"], ["BPL", "BPR"], ["FB"]]
## The man in the middle of each line, what the line is called, and that name where there is little room.
const LINE_NAMES := {"FF": ["FF", "FF"], "HFF": ["HF", "HF"], "C": ["C", "C"], "RUCK": ["Followers", "Foll"],
		"CB": ["HB", "HB"], "FB": ["FB", "FB"]}
## The margin the lines are named in: beside a ground that runs up the screen, over one that runs across.
const MARGIN_SIDE := 30
const MARGIN_TOP := 20
## The widest a card stands on Team selection, and on a ground at least BOARD_ROOMY wide: the turf
## between them is the ground.
const BOARD_MOST := 88
const BOARD_MOST_ROOMY := 116
const BOARD_ROOMY := 800.0
## How far out the outer two of each of those rows stand, as a share of the ground's half width.
const OUT_UP := [0.0, 0.45, 0.78, 0.84, 0.62, 0.78, 0.45, 0.0]
## How long two men's number blocks take to cross in a swap (s).
const CROSS := 0.22
## The room between two plates on the oval, and the least of it where the ground is short.
const TOKEN_GAP := 8.0
const TOKEN_LEAST := 5.0
## Plates keep their corners this far inside the pitch rect's oval: the
## boundary line is drawn 2 px in and 2 px wide, so 3 px of turf shows.
const GROUND_INSET := 7.0
## The spine's spots on the formation view's oval, spread wider than its own slots so its cards
## never touch (FormationView reads it; this board works its seats out itself).
const SPINE := {"CB": Vector2(-0.50, 0.0), "C": Vector2(-0.18, 0.0), "RUCK": Vector2(0.16, 0.0),
		"HFF": Vector2(0.48, 0.0)}
## The widest a plate grows on a big ground.
const PLATE_MOST := 132.0
## The plates' names, largest first, each with the clear room round the plate's figures and capitals:
## the oval takes the first its height has room for.
const BOARD_SIZES := [[UiKit.NAME, 11.0, UiKit.NUMBER], [UiKit.BODY, 9.0, UiKit.NUMBER], [UiKit.BODY, 7.0, UiKit.HEADING],
		[UiKit.BODY, 5.0, UiKit.NAME], [UiKit.SECONDARY, 5.0, UiKit.NAME], [UiKit.SECONDARY, 3.0, UiKit.BODY]]
## The same on every other oval.
const PLATE_SIZES := [[UiKit.NAME, 9.0], [UiKit.BODY, 9.0], [UiKit.SECONDARY, 8.0], [UiKit.SECONDARY, 6.0], [UiKit.SECONDARY, 5.0]]
## The position filters for the players not picked.
const ROLE_TABS := [["", "All"], ["DEF", "Def"], ["MID", "Mid"], ["RUCK", "Ruck"], ["FWD", "Fwd"]]
## The figures the plates and rows can show, one at a time, as the switch over the oval names them.
const FIGURES := [["rating", "OVR/POT"], ["fatigue", "Fatigue"], ["morale", "Morale"], ["form", "Form"]]
## A condition figure's node, by its key; the player's id follows.
const FIGURE_NODES := {"fatigue": "Fatigue_", "morale": "Morale_", "form": "Form_"}
## What an empty place needs, by its line.
const EMPTY_SAYS := {"RUCK": "RUCK", "MID": "MID", "WING": "WING", "DEF": "DEF", "FWD": "FWD", "BENCH": "Bench"}

## The side being edited, line by line.
var _side := {}
## The player picked for a swap, or "".
var _picked := ""
## The position the list is filtered to, or "".
var _role := ""
## The words the list is searched for.
var _search := ""
## True on a PC's wide page.
var _wide := false
## The ground.
var _pitch: Control
## The names of the lines, drawn over the margin round the ground (Team selection only).
var _names: Control
## The list's top line, slimmer while the list is up.
var _lane: MarginContainer
## The interchange again, one slim row in a phone's raised list, while a man is held.
var _strip: HBoxContainer
## The held man at the head of the players not picked, so two men compare by eye.
var _pin: VBoxContainer
## Where the number blocks of the two men of a swap stood before it, by id.
var _stood := {}
## The pitch size the plates were last laid out for: a layout is as good at the
## same size, so a resize that changes nothing lays nothing out.
var _placed_for := Vector2(-1, -1)
## True while a layout is queued, so several resizes in one frame lay out once.
var _place_queued := false
## Where each plate stands while the layout is worked out, and its size.
var _pos := PackedVector2Array()
var _sz := PackedVector2Array()
## The oval inside the boundary line, as a rect.
var _ground := Rect2()
## How many times any builder has laid its plates out (the tests count them).
static var layouts := 0
## The frame this one last laid out in, how many times in it, and the most it may.
var _laid_in := -1
var _laid_times := 0
const LAID_MOST := 12
## A wide builder with this much ground or more runs it left to right; a narrower one runs it up
## the screen, so the plates have room.
const ACROSS_MIN_W := 560.0
## Whether the ground runs across.
var _across := false
## This layout's gap between plates, the one size they all are, and the size of the names on them.
var _gap := TOKEN_GAP
var _one := Vector2(98, 50)
var _name_fs := UiKit.BODY
## The interchange's plates, and the word that names them.
var _bench: GridContainer
var _word: HBoxContainer
## How tall an interchange plate is, and the size of its name.
var _bench_h := 50.0
var _bench_fs := UiKit.SECONDARY
## The players not picked, a row each, and the box they stand in (their scroll, or the grid itself).
var _grid: GridContainer
var _rows_box: Control
## How many are not picked, in words, where the screen says it (null where it doesn't).
var _rest_says: Label
## The line under the filter: what the last move did, or how to swap.
var _note_box: VBoxContainer
## The position filter's tabs.
var _role_tabs: Array = []
## The search box.
var _search_field: LineEdit
## The players the side is picked from.
var _list: Array = []
## True for a side you can only look at.
var _read_only := false
## True for another club's side.
var _rival := false
## Only the oval and its interchange, no list: a card of the side (My list's Best 23 on a PC, the
## All-Australian team).
var field_only := false
## The page's one column fills its height: the oval takes what the rest leaves.
var stacked := false
## The note the screen opens on (Auto-pick's words, or the last move's), in place of the tap hint.
var start_note := ""
## A remembered fact about the player the last swap left out (P-37), under the note.
var memory_note := ""
## Said before the tap hint ("Auto-pick names our side until you move someone.").
var hint_extra := ""
## A PC's own places for parts of the builder: the players not picked, the interchange, and the
## line that says what the last move did.
var rest_host: Control = null
var bench_host: Control = null
var note_host: Control = null
## The screen's foot. While a player is held his bar takes its place, at the same height, so
## nothing on the page moves.
var foot_host: Control = null
## The players not picked must all show at once (a PC's column): where full rows don't fit, each
## is set slimmer.
var list_rows := false
## The least a row is wide before the list takes another column, and how tall a full one is.
const ROW_LEAST := 290
const ROW_H := 66
## A slim row's least height, and the room between two.
const SLIM_LEAST := 32
const SLIM_GAP := 3.0
## A row on Team selection, one man a line: as tall as this where the list has the room.
const BOARD_ROW := 44
## The tallest a PC's row grows to fill its column, and from what height its figure is set larger.
const BOARD_ROW_MOST := 74
## The least a PC's row is with his three best attributes under his facts.
const BOARD_ROW_LEAST := 60
const BOARD_ROW_ROOMY := 54
## How the rows are set now: how many columns, whether slim, and how tall a slim one is.
var _row_cols := 1
var _slim := false
var _row_h := 0.0
## The list is a sheet on a phone: it rests as one lane under the oval and pulls up over it
## (director, 2026-11-25).
var pull_up := false
## True while that sheet is up.
var _raised := false
## True from a move until the next tap: the lane says what the move did.
var _note_up := false
## True when that note says why a move could not be made.
var _refused := false
## The two men the last move was about: a note too long for its line takes their shorter names.
var _named: Array = []
## How far the sheet is up, in px.
var _lift := 0.0
## The sheet's place in the page, the sheet, what its lane holds, and the list under the lane
## (shown while the sheet is up).
var _slot: Control = null
var _sheet: Control = null
var _lane_box: VBoxContainer = null
## The lane's words on how to swap, at rest.
var _lane_hint: Label
var _under_lane: Control = null
## The list on its way up or down.
var _glide: Tween = null
## A phone narrower than NARROW_W: the interchange waits in the sheet, and the ground is drawn
## NARROW_GROUND times as wide as the screen, so eight rows of plates keep their gap.
var _narrow := false
const NARROW_W := 390.0
const NARROW_GROUND := 1.0
const NARROW_SEP := 4
## The lane's height at rest: a line to read, at any text size, with the grip over it.
const LANE_H := 34.0
## The lane's touch strip, and a drag of it: where it began, how far the sheet was up then, and
## whether it has moved more than PULL_SLOP (less is a tap).
var _pull: Control = null
var _pull_from := 0.0
var _pull_lift := 0.0
var _pulling := false
var _pull_moved := false
const PULL_REACH := 5.0
const PULL_SLOP := 8.0
## The held player's bar.
var _bar: Control = null
## A field-only team's line under each name, by id (the All-Australian side: his club).
var notes := {}
## A player's edge on an oval of many clubs' players (the All-Australian side): id -> colour.
## Where it has his id, that is his plate's strip.
var edges := {}
## Team selection's board: the switch of FIGURES stands over the oval.
var condition := false
## The figure the plates and rows show now.
var figure := "rating"
## The switch, while it shows: one over the oval, and one in figure_host.
var _switch_rows: Array[Control] = []
## A stage of its own for the players not picked (a small PC window) has a switch of its own here.
var figure_host: Control = null
## The form marks (ReservesForm.marks): the coldest three in the side and the
## hottest three in the twos. Your own side only; read again each build.
var _marks := {"cold": {}, "hot": {}}


## Takes the side (and another club's list to look at), fills every line and builds.
func setup(side: Dictionary, wide: bool, list: Array = [], read_only := false) -> void:
	_list = list if not list.is_empty() else GameState.my_list
	_read_only = read_only
	# A rival's list: his private state (load, mood) is not the coach's to see.
	_rival = read_only and not _list.is_empty() and str(_list[0].get("club", "")) not in ["", GameState.my_club]
	_side = side.duplicate(true)
	for line in LINES:
		if not _side.has(line):
			_side[line] = []
	_wide = wide
	_note_up = start_note != ""
	vertical = true
	_build()


## A copy of the side.
func side() -> Dictionary:
	return _side.duplicate(true)


## The player picked for a swap, or "".
func picked() -> String:
	return _picked


## Builds the switch, the oval with its plates, the interchange, and the players not picked.
func _build() -> void:
	_drop_bar()
	for host in [bench_host, note_host, figure_host]:
		if is_instance_valid(host):
			UiKit.clear(host)
	UiKit.clear(self)
	_switch_rows = []
	_slot = null
	_sheet = null
	_pull = null
	_lane_box = null
	_rest_says = null
	_pin = null
	_strip = null
	_lane = null
	_names = null
	_marks = _read_marks()
	_narrow = _wants_narrow()
	# A narrow phone gives the oval the room above the list: on a
	# 360 x 740 phone the middle column (full-forward to full-back, eight
	# deep) needs it to keep its plates 8 px apart (director, 2026-11-25).
	add_theme_constant_override("separation", NARROW_SEP if _narrow else UiKit.GAP)
	var field := UiKit.vbox(UiKit.Space.CLOSE)
	field.name = "BuilderField"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stacked:
		field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(field)
	if _shows_condition():
		(bench_host if bench_host != null else field).add_child(_switch("ConditionKey"))
		if is_instance_valid(figure_host):
			figure_host.add_child(_switch("ConditionKeyRest"))
	field.add_child(_in_margin(_make_pitch()) if _board() else _make_pitch())
	_make_bench()
	if bench_host != null:
		bench_host.add_child(_word)
		bench_host.add_child(_bench)
	elif not _narrow:
		# The word stands in the ground's empty corner, over the row it names.
		_pitch.add_child(_word)
		field.add_child(_bench)
	_queue_place()
	if not field_only:
		_make_rest()


## The form marks of your own side; nobody's on a board you only look at.
func _read_marks() -> Dictionary:
	return {"cold": {}, "hot": {}} if _read_only or _rival or field_only else GameState.form_marks(_side)


## True on Team selection's own board: our side to pick, or theirs to look at.
func _board() -> bool:
	return condition and not field_only


## The ground inside the margin its lines are named in.
func _in_margin(ground: Control) -> Control:
	var box := MarginContainer.new()
	box.name = "Ground"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = ground.size_flags_vertical
	box.add_theme_constant_override("margin_top" if _wide else "margin_left", UiKit.px(MARGIN_TOP if _wide else MARGIN_SIDE))
	box.add_child(ground)
	_names = Control.new()
	_names.name = "LineNames"
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_names.draw.connect(_draw_names)
	box.add_child(_names)
	return box


## What each figure is, and what its colours say of a man, in the words his profile uses.
const LENS_KEY := {
	"fatigue": [["Load in his legs,", "0 is fresh"], ["Carrying a load", "Needs a break"]],
	"morale": [["His mood,", "out of 100"], ["Flying", "Unhappy"]],
	"form": [["Rating a game,", "last 3 games"], ["Above season", "Below season"]],
}


## The key to the figure shown, in the ground's two empty corners, so turning to it moves nothing:
## what the figure is at the left, what the two colours mean at the right.
func _draw_key() -> void:
	if not _shows_condition() or not LENS_KEY.has(figure):
		return
	var fs := UiKit.px(UiKit.FINE)
	var step := ceilf(UiKit.FONT.get_height(fs))
	var left := -(_pitch.position.x)
	var right := _pitch.size.x
	var top := 0.0 if not _across else -_pitch.position.y
	var key: Array = LENS_KEY[figure]
	for i in range(2):
		var base := top + step * i + UiKit.FONT.get_ascent(fs)
		# Where the ground's edge crosses this line's foot.
		var out := _edge_at(base + 2.0)
		var says := str(key[0][i])
		_key_words(says, left, base, out.x - left, UiKit.TEXT)
		var colour: Color = UiKit.BAD if i == 1 else PlayerCondition.MID if figure == "fatigue" else UiKit.GOOD
		var word := str(key[1][i])
		var dot := ceilf(fs * 0.6)
		var room := right - out.y - dot - UiKit.Space.TIGHT
		var w := minf(room, UiKit.FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		_key_words(word, right - w, base, room, UiKit.TEXT)
		_names.draw_rect(Rect2(right - w - UiKit.Space.TIGHT - dot, base - dot, dot, dot), colour)


## The ground's two edges on the line `y` down from its top, a little clear of it: left, then right.
func _edge_at(y: float) -> Vector2:
	var c := _pitch.size * 0.5
	var v := clampf((y - c.y) / maxf(1.0, c.y), -1.0, 1.0)
	var out := c.x * sqrt(1.0 - v * v) + UiKit.Space.CLOSE
	return Vector2(c.x - out, c.x + out)


## Writes `what` from `x` on the line `base`, drawn narrower where it is wider than `room`.
func _key_words(what: String, x: float, base: float, room: float, ink: Color) -> void:
	var fs := UiKit.px(UiKit.FINE)
	var w := UiKit.FONT.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_names.draw_set_transform(Vector2(x, base), 0.0, Vector2(clampf(room / maxf(1.0, w), 0.6, 1.0), 1.0))
	_names.draw_string(UiKit.FONT, Vector2.ZERO, what, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	_names.draw_set_transform(Vector2.ZERO)


## Names each line of the side against the boundary, level with the man in the middle of it.
func _draw_names() -> void:
	_draw_key()
	var fs := UiKit.px(UiKit.SECONDARY if _narrow else UiKit.BODY)
	var ink := Color(UiKit.TEXT, 0.85)
	var c := _pitch.size * 0.5
	var half := _half(_pitch.size)
	for card in _pitch.get_children():
		if not card.has_meta("spot") or not LINE_NAMES.has(str(card.get_meta("spot"))):
			continue
		var said: Array = LINE_NAMES[str(card.get_meta("spot"))]
		var at: Vector2 = (card as Control).position + (card as Control).size * 0.5 - c
		if _across:
			var word := str(said[0])
			var w := UiKit.BOLD.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			# Clear of the line where it runs highest under the word.
			var near := maxf(0.0, absf(at.x) - w * 0.5)
			var top := c.y - half.y * sqrt(maxf(0.0, 1.0 - pow(near / half.x, 2.0))) - GROUND_INSET
			_names.draw_string(UiKit.BOLD, Vector2(c.x + at.x - w * 0.5, top - UiKit.Space.TIGHT), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		else:
			var word := str(said[1])
			var w := UiKit.BOLD.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var near := maxf(0.0, absf(at.y) - fs * 0.5)
			var left := c.x - half.x * sqrt(maxf(0.0, 1.0 - pow(near / half.y, 2.0))) - GROUND_INSET
			_names.draw_string(UiKit.BOLD, Vector2(left - UiKit.Space.TIGHT - w, c.y + at.y + UiKit.BOLD.get_ascent(fs) * 0.5 - 1.0), word,
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## The ground with a plate at each of its eighteen spots.
func _make_pitch() -> Control:
	_pitch = Control.new()
	_pitch.name = "Pitch"
	_pitch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stacked:
		# What the page leaves it; _plan_plates asks for more where the plates need it.
		_pitch.custom_minimum_size = Vector2(0, UiKit.px(240))
		_pitch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		_pitch.custom_minimum_size = Vector2(0, UiKit.px(370) if _wide else 600)
	_pitch.mouse_filter = Control.MOUSE_FILTER_PASS
	_pitch.draw.connect(_draw_pitch)
	_pitch.gui_input.connect(func(ev: InputEvent):
		if _raised and ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			set_raised(false))
	_pitch.resized.connect(_queue_place)
	_placed_for = Vector2(-1, -1)
	for line in ["RUCK", "MID", "WING", "DEF", "FWD"]:
		var keys: Array = SPOTS[line]
		for i in range(keys.size()):
			_pitch.add_child(_spot_card(str(keys[i]), "%s:%d" % [line, i]))
	return _pitch


## The clear space between two interchange cards.
var _bench_gap: int = UiKit.Space.CLOSE


## The interchange: its word, and its plates in one row (or in threes where the page is narrow).
func _make_bench() -> void:
	_word = UiKit.hbox(0)
	_word.name = "InterchangeRow"
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := UiKit.heading("Interchange", UiKit.NAME)
	w.name = "InterchangeWord"
	w.autowrap_mode = TextServer.AUTOWRAP_OFF
	_word.add_child(w)
	_bench = GridContainer.new()
	_bench.name = "Bench"
	_bench.columns = 5
	if bench_host != null or _narrow or not (_wide or (stacked and UiKit.text_scale <= 1.0)):
		# In a narrow phone's list one row of five leaves the players not picked their room.
		_bench.columns = 5 if _narrow and _board() and UiKit.text_scale <= 1.0 else 3
	# Five across a narrow phone's list need every pixel for their figures.
	_bench_gap = UiKit.Space.THIN if _narrow and _bench.columns == 5 else UiKit.Space.CLOSE
	_bench.add_theme_constant_override("h_separation", _bench_gap)
	_bench.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	var guess := (UiKit.view_width(self) - 24.0) / _bench.columns - _bench_gap
	_bench_h = _bench_tall(maxf(1.0, guess))
	_bench.resized.connect(_fit_bench)
	for i in range(_bench_spots()):
		_bench.add_child(_bench_card(i))


## The players not picked: how many there are, the filter and the search, the note, then a row each.
func _make_rest() -> void:
	var rest := UiKit.vbox(UiKit.Space.CLOSE)
	rest.name = "BuilderRest"
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stacked:
		rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var in_sheet := pull_up and stacked and rest_host == null
	if rest_host != null:
		UiKit.clear(rest_host)
		rest_host.add_child(rest)
	elif in_sheet:
		add_child(_list_slot(rest))
	else:
		add_child(rest)
	var controls := _controls()
	if not in_sheet and bench_host == null:
		var head := UiKit.section_row("Not picked", _rest_words())
		head.name = "NotPickedHead"
		_rest_says = head.find_child("Side", true, false) as Label
		rest.add_child(head)
	elif bench_host != null:
		# A stage named "Not picked" already: how many of them, at the end of the filter's line.
		_rest_says = UiKit.line(_rest_words(), UiKit.SECONDARY, UiKit.TEXT)
		_rest_says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		controls.add_child(_rest_says)
	rest.add_child(controls)
	if _narrow:
		# Under the filter, seen when the list is pulled up (director, 2026-11-25).
		rest.add_child(_word)
		rest.add_child(_bench)
	_note_box = UiKit.vbox(UiKit.Space.CLOSE)
	_note_box.name = "BuilderNote"
	rest.add_child(_note_box)
	if _board():
		if in_sheet:
			rest.add_theme_constant_override("separation", UiKit.Space.TIGHT)
			if not _narrow:
				_strip = UiKit.hbox(UiKit.Space.TIGHT)
				_strip.name = "PickedStrip"
				_strip.hide()
				rest.add_child(_strip)
		_pin = UiKit.vbox(0)
		_pin.name = "PickedPin"
		_pin.hide()
		rest.add_child(_pin)
	_grid = GridContainer.new()
	_grid.name = "NotSelected"
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	_rows_box = _grid
	if stacked:
		var gs := UiKit.scroll(_grid, UiKit.PANEL if in_sheet else UiKit.AUTO_COLOUR)
		gs.name = "NotSelectedScroll"
		gs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
		_rows_box = gs
		if in_sheet:
			# What stands over the players is measured once the list is up.
			gs.resized.connect(func(): _keep_lift.call_deferred())
	rest.add_child(_rows_box)
	_rows_box.resized.connect(_fit_rows)
	_grid.resized.connect(_fit_pin)
	_fill_grid()
	_fill_note()


## The position filter and the search: on one line where it holds both, else one under the other.
func _controls() -> Container:
	var box: Container
	if stacked:
		box = HFlowContainer.new()
		box.add_theme_constant_override("h_separation", UiKit.Space.PAD)
		box.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	else:
		box = UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "BuilderControls"
	var tabs := UiKit.hbox(0)
	tabs.set_meta("tabs", true)
	if stacked:
		tabs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(tabs)
	_role_tabs = []
	for t: Array in ROLE_TABS:
		var tb := UiKit.tab(str(t[1]), false)
		tb.name = "BuilderRole_" + (str(t[0]) if str(t[0]) != "" else "ALL")
		tb.custom_minimum_size = Vector2(44, 44)
		tb.set_meta("role", str(t[0]))
		tb.pressed.connect(_set_role.bind(str(t[0])))
		tabs.add_child(tb)
		_role_tabs.append(tb)
	_paint_roles()
	_search_field = UiKit.search_field(_search, "Search")
	_search_field.name = "BuilderSearch"
	# Room for a surname as it is typed; where the line is too short for that it has its own.
	_search_field.custom_minimum_size.x = 72.0 if _board() and pull_up else float(UiKit.px(100))
	_search_field.text_changed.connect(func(t: String):
		_search = t
		_fill_grid())
	box.add_child(_search_field)
	return box


## Paints the position filter: the one picked underlined in your club's ink.
func _paint_roles() -> void:
	for tb: Button in _role_tabs:
		var on := str(tb.get_meta("role")) == _role
		UiKit.paint_tab(tb, on)
		if not on:
			tb.add_theme_color_override("font_color", UiKit.MUTED.lerp(UiKit.TEXT, 0.7))


## The role filter: its tabs repainted and the list refilled; nothing else moves.
func _set_role(key: String) -> void:
	_role = key
	_paint_roles()
	_fill_grid()


## The switch over the oval: which figure every plate and row shows. A figure that is bad for some
## of the side carries how many, so the coach need not turn to it to find out.
func _switch(node_name: String) -> Control:
	var row := UiKit.segmented(node_name, FIGURES, figure, _set_figure)
	for b: Button in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key := str(b.name).trim_prefix(node_name + "_")
		if key == "rating":
			continue
		var tag := UiKit.line("", UiKit.FINE, UiKit.ink_on(UiKit.BAD), true)
		tag.name = "Reds_" + key
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var face := UiKit.style(UiKit.BAD, 0, 3, Color.TRANSPARENT)
		face.content_margin_left = UiKit.Space.TIGHT
		face.content_margin_right = UiKit.Space.TIGHT
		tag.add_theme_stylebox_override("normal", face)
		b.add_child(tag)
		b.resized.connect(_place_tag.bind(b, tag))
	_switch_rows.append(row)
	_count_reds()
	return row


## Stands the count beside its tab's word.
func _place_tag(b: Button, tag: Label) -> void:
	var words := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
	tag.size = tag.get_combined_minimum_size()
	tag.position = Vector2(minf((b.size.x + words) * 0.5 + UiKit.Space.TIGHT, b.size.x - tag.size.x),
			(b.size.y - UiKit.Space.TIGHT - tag.size.y) * 0.5)


## Counts the men in the side whose fatigue, morale or form shows red.
func _count_reds() -> void:
	if _switch_rows.is_empty():
		return
	var red := {"fatigue": 0, "morale": 0, "form": 0}
	for line in LINES:
		for id in _side[line]:
			var p := _player(str(id))
			if p.is_empty():
				continue
			var c := PlayerCondition.read(p, GameState.form_log, GameState.reserves_log)
			for key: String in red:
				if c[key]["colour"] == UiKit.BAD or (key == "form" and (_marks["cold"] as Dictionary).has(str(id))):
					red[key] += 1
	for row in _switch_rows:
		for key: String in red:
			var b := row.get_node("%s_%s" % [row.name, key]) as Button
			var tag := b.get_node("Reds_" + key) as Label
			var n: int = red[key]
			tag.text = str(n)
			tag.visible = n > 0
			b.tooltip_text = "%s: %d of our side in the red" % [str(PlayerCondition.WORDS[key]), n] if n > 0 else ""
			_place_tag(b, tag)


## Turns every plate and row to another figure.
func _set_figure(key: String) -> void:
	if key == figure:
		return
	figure = key
	for row in _switch_rows:
		for f: Array in FIGURES:
			UiKit.paint_tab(row.get_node("%s_%s" % [row.name, f[0]]) as Button, str(f[0]) == key)
	figure_picked.emit(key)
	_refresh(true)
	if is_instance_valid(_names):
		_names.queue_redraw()


## How many players are not in the side.
func _left_out() -> int:
	return _list.filter(func(p: Dictionary) -> bool: return _where(str(p["id"])).is_empty()).size()


## "19 players", and which figure their rows show where a switch turns it.
func _rest_words() -> String:
	var n := _left_out()
	var out := "%d player%s" % [n, "" if n == 1 else "s"]
	if _shows_condition():
		for f: Array in FIGURES:
			if str(f[0]) == figure:
				out += " · " + str(f[1])
	return out


## Writes how many are not picked where the screen says it.
func _say_rest() -> void:
	if not is_instance_valid(_rest_says):
		return
	if is_instance_valid(_lane_box):
		_rest_says.text = "%s %d not picked" % ["▼" if _raised else "▲", _left_out()]
		return
	_rest_says.text = _rest_words()
	if _rest_says is UiKit.FitLine:
		(_rest_says as UiKit.FitLine).choices = PackedStringArray([_rest_says.text, ""])


## The line that says what the last move did (and what the club remembers about who it left out),
## who is held, or how to swap: in the lane, the screen's foot or the box under the filter.
func _fill_note() -> void:
	_drop_bar()
	_fill_lane()
	_fill_strip()
	_fill_pin()
	if not is_instance_valid(_note_box):
		return
	UiKit.clear(_note_box)
	var box: Control = _note_box
	if is_instance_valid(note_host):
		UiKit.clear(note_host)
		box = note_host
	if _read_only:
		var ro := UiKit.lbl(("Their side as it would take the field: %s a player to see him." % _press().to_lower()) if _rival
				else _press() + " a player to see his profile.", UiKit.SECONDARY, UiKit.TEXT)
		ro.name = "ReadOnlyHint"
		box.add_child(ro)
	elif _picked != "":
		_bar = _picked_bar()
		if is_instance_valid(foot_host):
			_bar.custom_minimum_size.y = foot_host.size.y
			for c in foot_host.get_children():
				if c is CanvasItem and (c as CanvasItem).visible:
					c.set_meta("under_bar", true)
					(c as CanvasItem).hide()
			foot_host.add_child(_bar)
		else:
			box.add_child(_bar)
	elif not (is_instance_valid(_lane_box) and _note_up and start_note != ""):
		_say_note(box)
	_note_box.visible = _note_box.get_child_count() > 0


## The interchange in one slim row, to swap the held man with while the list covers the oval's foot.
func _fill_strip() -> void:
	if not is_instance_valid(_strip):
		return
	UiKit.clear(_strip)
	_strip.visible = _picked != "" and not _read_only
	if not _strip.visible:
		return
	for i in range(_bench_spots()):
		var card := _plate(_id_at("BENCH:%d" % i), "BENCH:%d" % i)
		card.name = "StripSpot_%d" % i
		# The interchange's own cards keep the names a screen looks them up by.
		for n in card.find_children("*_*", "", true, false):
			n.name = "Strip_" + str(n.name)
		if card is Board:
			(card as Board).go_brief()
		card.name_fs = UiKit.SECONDARY
		card.custom_minimum_size = Vector2(0.0, UiKit.px(STRIP_H))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_strip.add_child(card)


## How tall that row is.
const STRIP_H := 36


## Stands the held man of the side at the head of the players not picked, his figure over theirs.
## One held from the list is lit where he stands.
func _fill_pin() -> void:
	if not is_instance_valid(_pin):
		return
	UiKit.clear(_pin)
	_pin.visible = _picked != "" and not _read_only and not _where(_picked).is_empty()
	if not _pin.visible:
		return
	var row := _row(_picked)
	# His own card on the oval keeps the names a screen looks him up by.
	for n: Node in [row] + row.find_children("*%s" % _picked, "", true, false):
		n.name = "Pin_" + str(n.name)
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_pin.add_child(row)
	_fit_pin()


## As wide as the first column under it, so his figure stands over theirs, and as tall as a row of it.
func _fit_pin() -> void:
	if not is_instance_valid(_pin) or not is_instance_valid(_grid) or _pin.get_child_count() == 0 or _grid.size.x <= 1.0:
		return
	var apart := float(UiKit.Space.CLOSE)
	var row := _pin.get_child(0) as UiParts.RowButton
	if _row_h > 0.0:
		row.least = _row_h / UiKit.text_scale
	row.custom_minimum_size.x = floorf((_grid.size.x + apart) / maxi(1, _grid.columns) - apart)


## What a hand does to a player here: a finger taps him, a mouse clicks.
func _press() -> String:
	return "Tap" if ScreenLayout.is_touch() or not _wide else "Click"


## The last move's words in green (plain when it could not be made) and the remembered fact under
## them, or how to swap. The two men of a swap give up their first names before the line wraps.
func _say_note(box: Control) -> void:
	var tap_hint := _press() + " two of our players to swap them. Or drag one onto the other."
	if hint_extra != "":
		tap_hint = hint_extra + " " + tap_hint
	var ways := _shorter(start_note if start_note != "" else tap_hint)
	var ink := UiKit.GOOD if start_note != "" and not _refused else UiKit.TEXT
	var hint: Label = UiKit.fit_line(ways, UiKit.SECONDARY, ink) if ways.size() > 1 else UiKit.lbl(ways[0], UiKit.SECONDARY, ink)
	hint.name = "BuilderHint"
	box.add_child(hint)
	if memory_note == "" or start_note == "":
		return
	# A fact, not a state: plain text, not the note's green.
	var facts := _shorter(memory_note)
	var mem: Label = UiKit.fit_line(facts, UiKit.SECONDARY, UiKit.TEXT) if facts.size() > 1 else UiKit.lbl(memory_note, UiKit.SECONDARY, UiKit.TEXT)
	mem.name = "BuilderRemembered"
	box.add_child(mem)


## `note` with the last move's two men by their full names, then by an initial, then by surname;
## a refusal can also leave out the week, which its own reason dates.
func _shorter(note: String) -> PackedStringArray:
	var out := PackedStringArray([note])
	for i in [1, 2]:
		var s := note
		for p: Dictionary in _named:
			var forms := UiKit.name_forms(GameDB.player_display_name(p))
			s = s.replace(forms[0], forms[mini(i, forms.size() - 1)])
		if s != out[-1]:
			out.append(s)
	if _refused and note.contains(" this week"):
		out.append(out[-1].replace(" this week", ""))
	return out


## The held player: his name (a tap opens his profile), what to do next, and how he is.
func _picked_bar() -> Control:
	var pid := _picked
	var p := _player(pid)
	var bar := UiKit.hbox(UiKit.GAP)
	bar.name = "PickedBar"
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	var nm := UiKit.person_line(GameDB.player_display_name(p))
	nm.name = "PickedName"
	who.add_child(NameLink.tappable(nm, pid))
	var says := PackedStringArray()
	if not is_instance_valid(_lane_box):
		says.append(_press() + " who he swaps with")
	if _shows_condition():
		var c := PlayerCondition.read(p, GameState.form_log, GameState.reserves_log)
		for key: String in PlayerCondition.KEYS:
			if int(c[key]["value"]) >= 0:
				says.append("%s %d" % [str(PlayerCondition.WORDS[key]), int(c[key]["value"])])
	if not says.is_empty():
		who.add_child(UiKit.facts_line(says, UiKit.SECONDARY, UiKit.TEXT))
	bar.add_child(who)
	var prof := UiKit.btn("Profile", UiKit.BODY)
	prof.name = "PickedProfile"
	prof.custom_minimum_size = Vector2(76, 48)
	prof.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prof.pressed.connect(func():
		_picked = ""
		_refresh()
		inspect.emit(pid))
	bar.add_child(prof)
	var cancel := UiKit.text_action("Cancel", UiKit.BODY)
	cancel.name = "PickedCancel"
	cancel.custom_minimum_size = Vector2(72, 48)
	cancel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(func():
		_picked = ""
		_refresh())
	bar.add_child(cancel)
	return bar


## Takes the held player's bar away and shows the screen's foot again.
func _drop_bar() -> void:
	if is_instance_valid(_bar):
		UiKit.drop(_bar)
	_bar = null
	if is_instance_valid(foot_host):
		for c in foot_host.get_children():
			if c.has_meta("under_bar"):
				c.remove_meta("under_bar")
				(c as CanvasItem).show()


## The list as a sheet that can rise: the slot keeps its place in the page, one lane high, and the
## sheet inside it grows upward over the oval.
func _list_slot(rest: Control) -> Control:
	_slot = Control.new()
	_slot.name = "ListSlot"
	_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet = Control.new()
	_sheet.name = "ListSheet"
	_sheet.clip_contents = true
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slot.add_child(_sheet)
	var face := StyleBoxFlat.new()
	face.bg_color = UiKit.PANEL
	face.border_color = UiKit.OUTLINE
	face.set_border_width_all(1)
	face.set_corner_radius_all(UiKit.RADIUS)
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", face)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.add_child(panel)
	var column := UiKit.vbox(0)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.add_child(column)
	var lane := MarginContainer.new()
	lane.name = "ListLane"
	lane.custom_minimum_size.y = maxf(LANE_H, ceilf(UiKit.BOLD.get_height(UiKit.px(UiKit.BODY))) + UiKit.Space.LOOSE)
	lane.add_theme_constant_override("margin_left", UiKit.Space.PAD)
	lane.add_theme_constant_override("margin_right", UiKit.Space.PAD)
	column.add_child(lane)
	_lane_box = UiKit.vbox(0)
	_lane_box.alignment = BoxContainer.ALIGNMENT_CENTER
	lane.add_child(_lane_box)
	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", UiKit.GAP)
	pad.add_theme_constant_override("margin_right", UiKit.GAP)
	pad.add_child(rest)
	column.add_child(pad)
	_under_lane = pad
	var slot := _slot
	_lane = lane
	var fit := func() -> void:
		# Raised, the lane is slimmer; its place in the page stays as it was, so the oval never moves.
		if not lane.has_meta("slim"):
			slot.custom_minimum_size.y = lane.get_combined_minimum_size().y
	lane.minimum_size_changed.connect(fit)
	fit.call()
	_pull = Control.new()
	_pull.name = "ListPull"
	_pull.mouse_filter = Control.MOUSE_FILTER_STOP
	_pull.mouse_default_cursor_shape = Control.CURSOR_VSIZE
	_pull.anchor_right = 1.0
	_pull.draw.connect(_draw_pull)
	_pull.gui_input.connect(_on_pull)
	_slot.add_child(_pull)
	_set_lift(0.0)
	_slot.resized.connect(_keep_lift)
	_keep_lift.call_deferred()
	return _slot


## How far the list rises: its top edge to the middle of the oval, or further where what stands over
## the players (the filters, the search, a narrow page's interchange) would leave no room for them;
## never past the oval's top.
func lift_full() -> float:
	if not is_instance_valid(_slot) or not is_instance_valid(_pitch):
		return 0.0
	var top := _pitch.global_position.y
	var to_half := _slot.global_position.y - (top + _pitch.size.y * 0.5)
	return maxf(0.0, minf(maxf(to_half, _over_rows() + (ROWS_SEEN if _narrow else ROWS_LEAST) * UiKit.text_scale), _slot.global_position.y - top))


## The least of the players not picked that a narrow phone's raised list shows: five rows. A wider one
## stops at the oval's middle, so the man picked up stays in sight.
const ROWS_SEEN := 250.0
const ROWS_LEAST := 176.0


## How much of the raised list stands between its lane and its first player.
func _over_rows() -> float:
	if not is_instance_valid(_rows_box) or not _rows_box.get_parent() is BoxContainer:
		return 0.0
	var column := _rows_box.get_parent() as BoxContainer
	var over := 0.0
	for c in column.get_children():
		if c != _rows_box and c is Control and (c as Control).visible:
			over += (c as Control).get_combined_minimum_size().y + column.get_theme_constant("separation")
	return over


## True while the list is pulled up.
func is_raised() -> bool:
	return _raised


## Raise the list over the oval, or drop it back.
func set_raised(on: bool, glide := true) -> void:
	var was := _raised
	_raised = on and is_instance_valid(_slot)
	if not is_instance_valid(_slot):
		return
	if was != _raised:
		_say_rest()
		if is_instance_valid(_lane_hint):
			_lane_hint.visible = not _raised
	var to := lift_full() if _raised else 0.0
	if glide and UiKit.motion_on() and is_inside_tree() and not is_equal_approx(_lift, to):
		var tw := _slot.create_tween()
		_glide = tw
		tw.finished.connect(_keep_lift)
		tw.tween_method(_set_lift, _lift, to, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_set_lift(to)


## A rebuild or a resize: the list stays where it was, raised or down.
func _keep_lift() -> void:
	if is_instance_valid(_slot) and not _pulling and (_glide == null or not _glide.is_running()):
		_set_lift(lift_full() if _raised else 0.0)


## Pulls the list up by v px. Down, only its lane shows.
func _set_lift(v: float) -> void:
	if not is_instance_valid(_sheet) or not is_instance_valid(_pull):
		return
	_lift = v
	_sheet.offset_top = -v
	_under_lane.visible = v > 0.5
	_slim_lane(v > 0.5)
	_pull.offset_top = -v - PULL_REACH
	_pull.offset_bottom = -v + _slot.custom_minimum_size.y + PULL_REACH
	_pull.queue_redraw()


## The list's top line gives its spare height to the rows while the list is up (Team selection).
func _slim_lane(up: bool) -> void:
	if not _board() or not is_instance_valid(_lane) or _lane.has_meta("slim") == up:
		return
	if up:
		_lane.set_meta("slim", true)
		_lane.set_meta("tall", _lane.custom_minimum_size.y)
		_lane.custom_minimum_size.y = 0.0
		_lane.add_theme_constant_override("margin_top", UiKit.Space.CLOSE)
	else:
		_lane.add_theme_constant_override("margin_top", 0)
		_lane.custom_minimum_size.y = float(_lane.get_meta("tall"))
		_lane.remove_meta("slim")


## The lane's grip: a short bar on its top edge, as on any sheet that pulls up. A note or a held
## player's line has the lane to itself.
func _draw_pull() -> void:
	if not is_instance_valid(_rest_says):
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.TEXT, 0.6)
	sb.set_corner_radius_all(2)
	_pull.draw_style_box(sb, Rect2((_pull.size.x - 36.0) * 0.5, PULL_REACH + 3.0, 36.0, 3.0))


## The top edge: a tap raises or drops the list; a drag moves it, and letting go carries it on
## the way it was going.
func _on_pull(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_pulling = true
			_pull_moved = false
			_pull_from = (ev as InputEventMouseButton).global_position.y
			_pull_lift = _lift
		elif _pulling:
			_pulling = false
			if _pull_moved:
				# Let go part way: it carries on the way it was going.
				set_raised(_lift > lift_full() * (0.75 if _raised else 0.25))
			else:
				set_raised(not _raised)
		_pull.accept_event()
	elif ev is InputEventMouseMotion and _pulling:
		var d := _pull_from - (ev as InputEventMouseMotion).global_position.y
		if absf(d) > PULL_SLOP:
			_pull_moved = true
		if _pull_moved:
			_set_lift(clampf(_pull_lift + d, 0.0, lift_full()))
		_pull.accept_event()


## What the lane says: how many are not picked and how to swap, the last move, or what to tap next.
func _fill_lane() -> void:
	if not is_instance_valid(_lane_box):
		return
	UiKit.clear(_lane_box)
	_rest_says = null
	_lane_hint = null
	if is_instance_valid(_pull):
		_pull.queue_redraw()
	if _picked != "":
		var next := UiKit.fit_line(PackedStringArray(["Tap who he swaps with, or one of the %d not picked" % _left_out(),
				"Tap who he swaps with"]), UiKit.SECONDARY, UiKit.TEXT, true)
		next.name = "LaneSays"
		_lane_box.add_child(next)
		return
	if _note_up and start_note != "" and not _read_only:
		_say_note(_lane_box)
		return
	var row := UiKit.hbox(UiKit.GAP)
	_rest_says = UiKit.line("", UiKit.BODY, UiKit.TEXT, true)
	_rest_says.name = "LaneCount"
	_say_rest()
	row.add_child(_rest_says)
	var how := PackedStringArray(["Tap a player to see him", ""]) if _read_only \
			else PackedStringArray(["Tap two of our players to swap them", "Tap two to swap them", ""])
	var hint := UiKit.fit_line(how, UiKit.SECONDARY, UiKit.TEXT)
	hint.name = "LaneHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Raised, the line over the rows says it.
	hint.visible = not _raised
	_lane_hint = hint
	row.add_child(hint)
	_lane_box.add_child(row)


## Fills the players not picked: the three in best form in the twos first, then by OVR, keeping
## rows that would be built the same.
func _fill_grid() -> void:
	if not is_instance_valid(_grid):
		return
	_size_rows()
	var out: Array = []
	var q := _search.strip_edges().to_lower()
	for p in _list:
		if not _where(str(p["id"])).is_empty():
			continue
		if _role != "" and not Ratings.plays_role(p, _role):
			continue
		if q != "" and not GameDB.player_display_name(p).to_lower().contains(q):
			continue
		out.append(p)
	# A row already in the list that would be built the same stays: only the
	# players who came into the list, or whose pick or form mark changed, are
	# built (bug bash 2026-11-25, M-2: building all 52 again took 90 ms a tap).
	var want := {}
	for w in out:
		want[str(w["id"])] = true
	var keep := {}
	for c in _grid.get_children():
		if str(c.name).begins_with("Leaving_"):
			continue
		var cid := str(c.get_meta("id", ""))
		if c.has_meta("sig") and want.has(cid) and not keep.has(cid) and str(c.get_meta("sig")) == _row_sig(cid):
			keep[cid] = c
		else:
			UiKit.drop(c)
	# The three in the best form in the twos lead the list, where their mark is
	# seen without a scroll; the rest by OVR.
	var hot: Dictionary = _marks["hot"]
	out.sort_custom(func(a, b):
		var ha := hot.has(str(a["id"]))
		if ha != hot.has(str(b["id"])):
			return ha
		return int(Rating.ovr(a)) > int(Rating.ovr(b)))
	_lay_rows(out, keep)
	_say_rest()


## Lays the rows down then across: as many to a column as share the list out evenly, the cells
## after the last row of a shorter column left empty.
func _lay_rows(out: Array, keep: Dictionary) -> void:
	_grid.add_theme_constant_override("v_separation", int(SLIM_GAP) if _slim else UiKit.Space.CLOSE)
	if out.is_empty():
		_grid.columns = 1
		_grid.add_child(UiKit.lbl("Nobody else here.", UiKit.SECONDARY, UiKit.TEXT))
		return
	var down := ceili(out.size() / float(_row_cols))
	_grid.columns = ceili(out.size() / float(down))
	var at := 0
	for i in range(down):
		for j in range(_grid.columns):
			var idx := j * down + i
			var c: Control = null
			if idx < out.size():
				var id := str(out[idx]["id"])
				c = keep.get(id)
				if c == null:
					c = _row(id)
					_grid.add_child(c)
				if _slim:
					(c as UiParts.RowButton).least = _row_h / UiKit.text_scale
			else:
				c = Control.new()
				c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_grid.add_child(c)
			_grid.move_child(c, at)
			at += 1


## How the rows are set in the room there is: as many columns as are wide enough, and slim ones
## where a column that must show everybody is too short for full ones. True when that changed.
func _size_rows() -> bool:
	if not is_instance_valid(_rows_box):
		return false
	var was := [_row_cols, _slim, _row_h]
	if _board() and not list_rows:
		_slim = true
		_row_h = float(UiKit.px(BOARD_ROW))
		return was != [_row_cols, _slim, _row_h]
	var box := _rows_box.size
	if box.x <= 1.0:
		# Not on the screen yet: a PC's column is set slim, as nearly every window asks for.
		_slim = list_rows
	else:
		var sep := float(UiKit.Space.CLOSE)
		_row_cols = clampi(int((box.x + sep) / (UiKit.px(ROW_LEAST) + sep)), 1, 3)
		var down := maxi(1, ceili(_left_out() / float(_row_cols)))
		_slim = list_rows and (_board() or down * (UiKit.px(ROW_H) + sep) - sep > box.y + 0.5)
		if _board():
			# The held man's row takes from the list's scroll, so picking one up never resizes the rest.
			var whole := box.y + (_pin.size.y + UiKit.Space.CLOSE if is_instance_valid(_pin) and _pin.visible else 0.0)
			_row_h = clampf(floorf((whole + SLIM_GAP) / down) - SLIM_GAP, UiKit.px(BOARD_ROW_LEAST),
					UiKit.px(BOARD_ROW_MOST))
		else:
			_row_h = clampf(floorf((box.y + SLIM_GAP) / down) - SLIM_GAP, UiKit.px(SLIM_LEAST), UiKit.px(44)) if _slim else 0.0
	return was != [_row_cols, _slim, _row_h]


## The list's box changed size: the rows are set again where that calls for another way.
func _fit_rows() -> void:
	if _size_rows():
		_fill_grid.call_deferred()
		_fit_pin.call_deferred()


## A player not picked: his guernsey number, his name and where he plays, why he can't play, his age,
## type and traits, his top three attributes, and his figure on a plate at the right.
## A slim row leaves the attributes to its tooltip and his profile.
func _row(id: String) -> UiParts.RowButton:
	var p := _player(id)
	var full := GameDB.player_display_name(p)
	var tag := Ratings.role_tag(p)
	var b := UiParts.player_row(p, str(p.get("club", GameState.my_club)), "")
	b.name = "Card_" + id
	b.set_meta("id", id)
	b.set_meta("place", "")
	b.set_meta("sig", _row_sig(id))
	b.focus_mode = Control.FOCUS_NONE
	# Where he plays stands right after his name; a larger text size gives his name the whole line
	# and it leads the next one.
	var beside := UiKit.text_scale <= 1.0
	var who := b.find_child("Who", true, false) as VBoxContainer
	UiKit.clear(who)
	var lead := NameLine.new(full, tag if beside else "", UiKit.NAME if _tall_row() else UiKit.BODY)
	lead.who.name = "Name_" + id
	var state := _row_state(p, id)
	if _board() and not list_rows:
		# How he stands (out, or flying in the twos) is on the line of his name where both fit whole,
		# else on one of its own.
		var first := HFlowContainer.new()
		first.mouse_filter = Control.MOUSE_FILTER_IGNORE
		first.add_theme_constant_override("h_separation", UiKit.GAP)
		first.add_theme_constant_override("v_separation", 0)
		lead.custom_minimum_size.x = lead.least()
		first.add_child(lead)
		if state != null:
			state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			first.add_child(state)
			state = null
		who.add_child(first)
	else:
		who.add_child(lead)
	var facts := _row_facts(p, id)
	if not beside:
		facts.insert(0, tag)
	if _slim and not list_rows:
		# A phone's row: what he is best at stands quietly under his name.
		var best := PlayerSheet.top_three(p, UiKit.SECONDARY, true)
		if _board():
			best.add_theme_constant_override("h_separation", UiKit.GAP)
			who.add_child(OneLine.new(best))
		else:
			who.add_child(best)
	elif _slim:
		var under := UiKit.hbox(UiKit.GAP)
		if state != null:
			under.add_child(state)
		under.add_child(UiKit.facts_line(facts, UiKit.SECONDARY, UiKit.MUTED.lerp(UiKit.TEXT, 0.45) if _board() else UiKit.TEXT))
		who.add_child(under)
		if _board():
			var three := PlayerSheet.top_three(p, UiKit.SECONDARY, true)
			three.add_theme_constant_override("h_separation", UiKit.GAP)
			who.add_child(OneLine.new(three))
			who.add_theme_constant_override("separation", 0)
	else:
		if state != null:
			who.add_child(state)
		# What this line has no room for goes on under the plates, across the whole row.
		var line := ScoreBug.FactLines.new()
		line.rest = ScoreBug.FactLines.new().setup(PackedStringArray(), UiKit.SECONDARY, UiKit.TEXT)
		who.add_child(line.setup(facts, UiKit.SECONDARY, UiKit.TEXT))
		b.under(line.rest)
	b.row.add_child(_row_figure(p, id))
	var says := PackedStringArray([full])
	if (_marks["hot"] as Dictionary).has(id):
		says.append(ReservesForm.hot_full(_marks["hot"][id]))
	if _shows_condition():
		says.append(PlayerCondition.tooltip(PlayerCondition.read(p, GameState.form_log, GameState.reserves_log)))
	if _slim:
		says.append(" · ".join(facts))
		var best := PackedStringArray()
		for t: Dictionary in PlayerProfile.top_attributes(p):
			best.append("%s %s" % [str(t["label"]), str(t["value"])])
		says.append(" · ".join(best))
		b.inset(UiKit.Space.ROOM, UiKit.GAP, 1 if list_rows or not _board() else 4)
	else:
		b.under(PlayerSheet.top_three(p, UiKit.SECONDARY, true))
		# Every name at the same height across the two columns, whatever stands under it.
		b.from_top()
		who.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.tooltip_text = "\n".join(says)
	if id == _picked:
		_outline(b)
	_ignore_mouse(b.get_child(0))
	_wire(b, id, "")
	return b


## True where a row is tall enough for its name at full size.
func _tall_row() -> bool:
	return not _slim or (_board() and _row_h >= UiKit.px(44))


## A held player's row: lifted, outlined in the text colour.
static func _outline(b: Button) -> void:
	for state in ["normal", "hover"]:
		var sb := b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		sb.bg_color = UiKit.SURFACE
		sb.border_color = UiKit.TEXT
		sb.set_border_width_all(2)
		b.add_theme_stylebox_override(state, sb)


## What a row says about him: a trial, the load he carries, his age, his type, then his traits.
func _row_facts(p: Dictionary, id: String) -> PackedStringArray:
	var out := PackedStringArray()
	if _trial_note(id) != "":
		out.append(_trial_note(id))
	if not _rival and Ratings.available(p) and Workload.value(p) >= Workload.CARRYING:
		out.append(Workload.label(p))
	var who := PackedStringArray(["%d yo" % int(p.get("age", 0)), PlayerProfile.player_type(p)])
	# His active DNA, then his other traits (director 18 Dec 2026: the DNA
	# replace the old Football DNA; a dormant one waits for his profile).
	var dna := PackedStringArray()
	for d in PlayerDNA.of(p):
		if not PlayerDNA.dormant(d):
			dna.append(PlayerDNA.name_of(d))
	# On Team selection the DNA leads: the end of the line is what a short one drops.
	out.append_array(dna + who if _board() and list_rows else who + dna)
	for t in PlayerDNA.other_traits(p):
		out.append(Traits.label(str(t)))
	return out


## Why he can't play, or that he is among the three in the best form in the twos; null for neither.
func _row_state(p: Dictionary, id: String) -> Label:
	var out: Label = null
	if not Ratings.available(p):
		out = UiKit.line(_why_out(p), UiKit.SECONDARY, UiKit.BAD, true)
		out.name = "Out_" + id
	elif (_marks["hot"] as Dictionary).has(id):
		out = UiKit.line(ReservesForm.hot_short(_marks["hot"][id]), UiKit.SECONDARY, UiKit.GOOD, true)
		out.name = "FormHot_" + id
	return out


## The figure at a row's right end: his rating and potential on their plates, or his rating and
## the figure the switch is on. A slim row has the one figure, as the plates on the oval do.
func _row_figure(p: Dictionary, id: String) -> Control:
	var ovr := int(Rating.ovr(p))
	var turned := _shows_condition() and figure != "rating"
	var c: Dictionary = PlayerCondition.read(p, GameState.form_log, GameState.reserves_log)[figure] if turned else {}
	var said := ""
	if turned:
		said = str(int(c["value"])) if int(c["value"]) >= 0 else "-"
	if _slim:
		var f := Figure.new()
		if _board() and _row_h >= UiKit.px(BOARD_ROW_ROOMY):
			f.fs = UiKit.NUMBER
		if turned:
			f.show_number(said, UiKit.GOOD if _board() and figure == "fatigue" and said == "0" else c["colour"], str(FIGURE_NODES[figure]) + id)
		else:
			var bright := UiKit.lit_rating(ovr)
			f.show_number(str(ovr), UiKit.HEAD if bright else UiKit.TEXT, "Ovr_" + id,
					"/%d" % pot(p) if _shows_condition() else "", "Pot_" + id)
			if bright and _board():
				f.light()
		return f
	var plates := UiParts.rating_plates(ovr, pot(p) if _shows_condition() and not turned else 0)
	if turned:
		var plate := UiKit.plate(said, str(PlayerCondition.WORDS[figure]), false, UiKit.NUMBER, c["colour"])
		(plate.find_child("Value", true, false) as Label).name = str(FIGURE_NODES[figure]) + id
		plates.add_child(plate)
	elif _shows_condition():
		(plates.get_node("RowPot").find_child("Value", true, false) as Label).name = "Pot_" + id
	return plates


## A spot on the oval (`key`, FormationView.SLOTS) and its place in the side
## ("MID:1"), with whoever the side has there.
func _spot_card(key: String, place: String) -> Plate:
	var card := _plate(_id_at(place), place)
	card.name = "Spot_" + key
	card.set_meta("spot", key)
	card.lift()
	card.name_fs = _name_fs
	card.size = _one
	return card


## How many interchange spots show: the bench's size, or more for a side
## that has more.
func _bench_spots() -> int:
	return maxi(Ratings.bench(), (_side["BENCH"] as Array).size())


## The plate for interchange spot i.
func _bench_card(i: int) -> Plate:
	var bc := _plate(_id_at("BENCH:%d" % i), "BENCH:%d" % i)
	bc.name = "BenchSpot_%d" % i
	bc.name_fs = _bench_fs
	bc.custom_minimum_size = Vector2(0, _bench_h)
	bc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return bc


## Who the side has at a place ("FWD:2"), or "" for nobody.
func _id_at(place: String) -> String:
	var parts := place.split(":")
	var ids: Array = _side.get(parts[0], [])
	var i := int(parts[1])
	return str(ids[i]) if i < ids.size() else ""


## What a plate shows that a tap can change: who, whether he is the one picked, his form mark and
## which figure. Two plates with the same are drawn the same.
func _card_sig(id: String, place := "") -> String:
	if id == "":
		return ""
	if _board() and place != "":
		# A man's card also says when he stands outside his own line.
		return "%s|%s" % [_card_sig(id), place.get_slice(":", 0)]
	return "%s|%s|%s|%s|%s" % [id, str(id == _picked), str((_marks["cold"] as Dictionary).get(id, "")),
			str((_marks["hot"] as Dictionary).get(id, "")), figure]


## The same for a row, which is also set slim or full.
func _row_sig(id: String) -> String:
	return "%s|%s|%s|%s" % [_card_sig(id), str(_slim), str(_tall_row()), str(_row_h >= UiKit.px(BOARD_ROW_ROOMY))]


## A man in the side: his name on his club's ink, then where he plays and his figure. An empty
## place says which line is a man short.
func _plate(id: String, place: String) -> Plate:
	var p := _player(id) if id != "" else {}
	var b: Plate = Board.new() if _board() and not p.is_empty() else Plate.new()
	b.name = "Card_" + id if id != "" else "Empty"
	b.set_meta("id", id)
	b.set_meta("place", place)
	b.set_meta("sig", _card_sig(id, place))
	UiKit.feel(b, "tick")
	_wire(b, id, place)
	if p.is_empty():
		b.centred = true
		b.show_name("Empty", UiKit.KEY)
		b.show_words(PackedStringArray([str(EMPTY_SAYS.get(place.get_slice(":", 0), ""))]), "Needs", UiKit.TEXT)
		return b
	if _board():
		_dress_board(b as Board, p, id, place)
		return b
	b.show_name(GameDB.card_surname(p), ScoreBug.deep(edges[id] if edges.has(id)
			else UiKit.club_ink(str(p.get("club", GameState.my_club)))))
	var says := PackedStringArray([GameDB.player_display_name(p)])
	if field_only and notes.has(id):
		b.centred = true
		b.show_words(PackedStringArray([str(notes[id])]), "Sub_" + id, UiKit.TEXT)
		b.tooltip_text = says[0]
		return b
	if not field_only and _trial_note(id) != "":
		# A role trial from a story card: the position and the games left; the full words are the tooltip.
		b.show_words(PackedStringArray([_trial_short(id)]), "Trial_" + id, UiKit.TEXT)
		says.append(_trial_note(id))
	else:
		var tag := Ratings.role_tag(p)
		b.show_words(PackedStringArray([tag, tag.replace("RUCK", str(Ratings.ROLE_SHORT_TO_POS["RUCK"]))]), "Sub_" + id, UiKit.TEXT)
	_show_figure(b, p, id)
	if _shows_condition():
		says.append(PlayerCondition.tooltip(PlayerCondition.read(p, GameState.form_log, GameState.reserves_log)))
	elif not field_only and not _rival and Workload.value(p) >= Workload.CARRYING:
		says.append(Workload.label(p))
	if (_marks["cold"] as Dictionary).has(id):
		says.append(ReservesForm.cold_full(_marks["cold"][id]))
	b.tooltip_text = "\n".join(says)
	if id == _picked:
		b.pick()
	return b


## A man on Team selection's ground: his number on a block of his club's colour, his surname, and the
## one figure the switch is on. His card's own face says what stands out about him: lit for a star,
## red for one in the red, green for one flying. Where he plays shows only on a man outside his line.
func _dress_board(b: Board, p: Dictionary, id: String, place: String) -> void:
	var tired := _shows_condition() and Workload.value(p) >= Workload.NEEDS_BREAK
	var out := _shows_condition() and not Ratings.available(p)
	var shown := _board_figure(p, id)
	var face := UiKit.PANEL_ALT
	if out or shown[1] == UiKit.BAD or (figure == "rating" and tired):
		face = UiKit.PANEL_ALT.lerp(UiKit.BAD, 0.3)
	elif shown[1] == UiKit.GOOD and figure != "fatigue":
		face = UiKit.PANEL_ALT.lerp(UiKit.GOOD, 0.24)
	b.wear(face)
	var club := UiKit.plate_fill(UiKit.club_ink(str(p.get("club", GameState.my_club)), UiKit.PANEL_ALT))
	b.show_name(GameDB.card_surname(p), Board.deep(club))
	var line := str(place.get_slice(":", 0))
	# Outside his own line his number's block and where he plays turn gold.
	var away := line != "BENCH" and not Ratings.plays_role(p, "MID" if line == "WING" else line)
	var says := PackedStringArray([GameDB.player_display_name(p)])
	if _trial_note(id) != "":
		b.show_block("%d left" % int(GameState.role_trial.get("left", 0)), UiKit.HEAD, "Trial_" + id)
		says.append(_trial_note(id))
	elif out:
		b.show_block("OUT", UiKit.BAD, "Out_" + id)
		says.append(_why_out(p))
	else:
		var num := int(p.get("num", 0))
		b.show_block(str(num) if num > 0 else "", UiKit.HEAD if away else club, "Num_" + id)
	if away:
		says.append("Plays " + Ratings.role_tag(p))
	var tag := Ratings.role_tag(p)
	b.show_where(tag, "Sub_" + id, away)
	b.show_number(str(shown[0]), shown[1], str(shown[2]), str(shown[3]), "Pot_" + id)
	if figure == "rating" and UiKit.lit_rating(int(Rating.ovr(p))):
		b.light()
	if bool(shown[4]):
		b.number.set_meta("form_cold", true)
		says.append(ReservesForm.cold_full(_marks["cold"][id]))
	if figure == "rating" and tired:
		b.show_battery(1.0 - Workload.value(p) / Workload.MAX_LOAD, "Readiness_" + id)
	if _shows_condition():
		says.insert(1, PlayerCondition.tooltip(PlayerCondition.read(p, GameState.form_log, GameState.reserves_log)))
	b.tooltip_text = "\n".join(says)
	if id == _picked:
		b.pick()


## The one figure his card shows: its words, its colour, its node's name, what follows it in small
## type, and whether he is among the three furthest below their own season (red, as any figure well
## below his season is: director, 2026-11-25).
func _board_figure(p: Dictionary, id: String) -> Array:
	if not _shows_condition() or figure == "rating":
		return [str(int(Rating.ovr(p))), UiKit.TEXT, "Ovr_" + id, "/%d" % pot(p) if _shows_condition() else "", false]
	var c: Dictionary = PlayerCondition.read(p, GameState.form_log, GameState.reserves_log)[figure]
	var v := int(c["value"])
	var cold: bool = figure == "form" and (_marks["cold"] as Dictionary).has(id)
	var ink: Color = UiKit.BAD if cold else UiKit.GOOD if figure == "fatigue" and v == 0 else c["colour"]
	return [str(v) if v >= 0 else "-", ink, str(FIGURE_NODES[figure]) + id, "", cold]


## His figure on the plate: his rating (and his potential on Team selection: director, 2026-11-15,
## "a lot of players just want to play the highest upside team"), or the one the switch is on over
## its gauge. A tired man's rating view carries a run-down battery on his name.
func _show_figure(b: Plate, p: Dictionary, id: String) -> void:
	if _shows_condition() and figure != "rating":
		var c: Dictionary = PlayerCondition.read(p, GameState.form_log, GameState.reserves_log)[figure]
		var v := int(c["value"])
		var fresh := figure == "fatigue" and v == 0
		b.show_number(str(v) if v >= 0 else "-", UiKit.GOOD if fresh else c["colour"], str(FIGURE_NODES[figure]) + id,
				"" if not fresh else " Fresh", "Fresh_" + id)
		if fresh:
			# Two positions and the word do not fit a narrow plate: his first one alone then.
			if b.forms.size() > 0 and b.forms[0].contains("/"):
				b.forms = PackedStringArray([b.forms[0], b.forms[0].get_slice("/", 0)])
			return   # nothing in his legs: an empty gauge under a 0 read as an empty tank
		var fill := b.show_gauge(float(c["fill"]) if v >= 0 else 0.0, c["colour"])
		if figure == "form" and (_marks["cold"] as Dictionary).has(id):
			# Among the three furthest below their own season: red, as a figure well below his
			# season already is (director, 2026-11-25). Both numbers are in the tooltip.
			b.number.add_theme_color_override("font_color", UiKit.BAD)
			b.number.set_meta("form_cold", true)
			fill.color = UiKit.BAD
		return
	var ovr := int(Rating.ovr(p))
	b.show_number(str(ovr), UiKit.HEAD if UiKit.lit_rating(ovr) else UiKit.TEXT, "Ovr_" + id,
			"/%d" % pot(p) if _shows_condition() else "", "Pot_" + id)
	var carried := Workload.value(p)
	if not field_only and not _rival and carried >= (Workload.NEEDS_BREAK if _shows_condition() else Workload.CARRYING):
		b.show_battery(1.0 - carried / Workload.MAX_LOAD, "Readiness_" + id)


## What a press or a drag on him does: a side you can only look at opens his profile; your own
## picks him, or takes whoever is dropped on him.
func _wire(b: Button, id: String, place: String) -> void:
	if _read_only:
		if id != "":
			b.pressed.connect(func(): inspect.emit(id))
		return
	b.pressed.connect(_tap.bind(id, place))
	if id == "" and place == "":
		return
	var pick_up := Callable()
	if id != "":
		pick_up = func(_at: Vector2):
			b.set_drag_preview(drag_preview(GameDB.player_display_name(_player(id))))
			return {"team_builder": id}
	b.set_drag_forwarding(pick_up,
			func(_at: Vector2, data) -> bool:
				return data is Dictionary and (data as Dictionary).has("team_builder"),
			func(_at: Vector2, data) -> void:
				_swap(str(data["team_builder"]), id, place))


## After a tap: only the plates and rows whose player, pick, form mark or figure changed are
## built again, and the note; the oval, the bench, the filter and the list keep everything else
## (bug bash 2026-11-25, M-2: building the whole builder again froze every tap 250-565 ms).
func _refresh(turned := false) -> void:
	if not is_instance_valid(_pitch) or not is_instance_valid(_bench):
		_build()
		return
	var spots := 0
	for c in _bench.get_children():
		if not str(c.name).begins_with("Leaving_"):
			spots += 1
	if spots != _bench_spots():
		# A side with more on the bench than it has spots for: built whole.
		_build()
		return
	_marks = _read_marks()
	for c in _pitch.get_children():
		if not c.has_meta("spot"):
			continue
		var place := str(c.get_meta("place"))
		if str(c.get_meta("sig", "")) == _card_sig(_id_at(place), place):
			continue
		var at := c.get_index()
		var key := str(c.get_meta("spot"))
		var was := (c as Control).position
		# The plate going out is no longer a spot to lay out.
		c.remove_meta("spot")
		var old := _set_aside(c, turned)
		# Every plate is one size, so the new one stands where the old one did.
		var card := _spot_card(key, place)
		_pitch.add_child(card)
		_pitch.move_child(card, at)
		card.position = was
		_turn_over(old, card, 1.0 - _along(was) if _across else _along(was))
	for c in _bench.get_children():
		if str(c.name).begins_with("Leaving_"):
			continue
		var place := str(c.get_meta("place"))
		if str(c.get_meta("sig", "")) == _card_sig(_id_at(place), place):
			continue
		var at := c.get_index()
		var old := _set_aside(c, turned)
		var bc := _bench_card(int(place.get_slice(":", 1)))
		_bench.add_child(bc)
		_bench.move_child(bc, at)
		_turn_over(old, bc, 1.0)
	_count_reds()
	_fill_note()
	_fill_grid()


## How long the board takes to turn from its first line to its last, and one card's own share.
const TURN_LINES := 0.12
const TURN_CARD := 0.12


## How far along the ground a card at `at` stands: 0 at one end, 1 at the other.
func _along(at: Vector2) -> float:
	var whole := _pitch.size - _one
	return clampf(at.x / maxf(1.0, whole.x) if _across else at.y / maxf(1.0, whole.y), 0.0, 1.0)


## The board turns to another figure line by line: the old card stays over the new one until its
## line's turn, its figure folds shut, and the new card's figure opens in its place. This lifts the
## old card out of the page to lie on top; null, and the card dropped, where nothing is to move:
## under reduced motion, or with the list over the cards.
func _set_aside(c: Control, turned: bool) -> Board:
	if not turned or not c is Board or not UiKit.motion_on() or not is_inside_tree() or _raised or not c.is_visible_in_tree():
		UiKit.drop(c)
		return null
	var at := c.get_global_rect()
	c.get_parent().remove_child(c)
	c.name = "Leaving_%d" % c.get_instance_id()
	for n in c.find_children("*_*", "", true, false):
		n.name = "Leaving_" + str(n.name)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.top_level = true
	add_child(c)
	c.global_position = at.position
	c.size = at.size
	return c as Board


## Folds the figure of `old` shut and opens the one of `card` under it. `share` (0 to 1) is how late
## its line turns.
func _turn_over(old: Board, card: Control, share: float) -> void:
	if old == null:
		return
	if not UiKit.motion_on():
		old.queue_free()
		return
	var late := maxf(0.001, share * TURN_LINES)
	var shut := old.create_tween()
	shut.tween_interval(late)
	shut.tween_method(old.open_figure, 1.0, 0.0, TURN_CARD * 0.5).set_trans(UiKit.Motion.TRANS_IN).set_ease(UiKit.Motion.EASE_IN)
	shut.tween_callback(old.queue_free)
	if card is Board:
		var open := card.create_tween()
		open.tween_interval(late + TURN_CARD * 0.5)
		open.tween_method((card as Board).open_figure, 0.0, 1.0, TURN_CARD * 0.5).set_trans(UiKit.Motion.TRANS_OUT).set_ease(UiKit.Motion.EASE_OUT)


## A line from the screen in place of the tap hint ("Saved as your Best 23"),
## as building the page again would say it: the player picked is let go and the
## list drops back.
func show_note(note: String) -> void:
	start_note = note
	memory_note = ""
	_named = []
	_picked = ""
	_note_up = true
	_refused = false
	if _raised:
		set_raised(false, false)
	_refresh()


## The side changed from outside the builder (Undo): the cards follow it.
func set_side(side: Dictionary) -> void:
	_side = side.duplicate(true)
	for line in LINES:
		if not _side.has(line):
			_side[line] = []
	_note_up = false
	_refresh()


## Fatigue, morale and form show on your own players' cards, never a rival's
## (his load and mood are his club's business) or a field-only team sheet.
## Team selection asks for them (`condition`); the read-only boards elsewhere don't.
func _shows_condition() -> bool:
	return condition and not field_only and not _rival


## His potential as the coach sees it on his own list (GameState.pot_view):
## never below his rating.
static func pot(p: Dictionary) -> int:
	return int(GameState.pot_view(p)["mid"])


## The name that follows a finger while a player is dragged. A drag preview has
## no parent width, so a wrapping label broke the name into one letter a line
## (director's screenshot, 2026-11-07): it stays on one line, outlined so it
## reads over the turf and over the cards.
static func drag_preview(name: String) -> Label:
	var l := UiKit.lbl(name, UiKit.SECONDARY, UiKit.TEXT, true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.04, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	return l


## The player with this id from the list, or an empty one.
func _player(id: String) -> Dictionary:
	for p in _list:
		if str(p["id"]) == id:
			return p
	return {}


## "Trial at midfield, 2 left" beside the player a story card is trying in a new role.
func _trial_note(id: String) -> String:
	var t: Dictionary = GameState.role_trial
	if t.is_empty() or str(t.get("id", "")) != id:
		return ""
	var where: String = {"MID": "at midfield", "DEF": "in defence", "FWD": "up forward", "RUCK": "in the ruck"}.get(str(t.get("role", "")), "in a new role")
	return "Trial %s, %d left" % [where, int(t.get("left", 0))]


## The same, short enough for a tile: "MID · 2 left".
func _trial_short(id: String) -> String:
	return "%s · %d left" % [str(GameState.role_trial.get("role", "")), int(GameState.role_trial.get("left", 0))]


## Why a player cannot play: injured, suspended or banned.
func _why_out(p: Dictionary) -> String:
	if int(p.get("injury_weeks", 0)) > 0:
		return "Injured, %d wk" % int(p["injury_weeks"])
	if int(p.get("suspension_weeks", 0)) > 0:
		return "Suspended"
	if p.has("season_ban"):
		return "Banned for %d" % int(p["season_ban"])
	return "Unavailable"


## First tap picks a player; the second swaps him with that player or spot.
## Tapping him again lets him go.
func _tap(id: String, place: String) -> void:
	_stood = _stand_of([_picked, id]) if _picked != "" else {}
	tapped.emit()
	_note_up = false
	# A raised list has done its job once a player is tapped: the whole side shows again.
	if _raised:
		set_raised(false, false)
	if _picked == "":
		if id == "":
			return
		_picked = id
		_refresh()
		return
	if id == _picked:
		_picked = ""
		_refresh()
		return
	var a := _picked
	_picked = ""
	_swap(a, id, place)


## A player's line and place in the side, or empty when he is out of it.
func _where(id: String) -> Array:
	for line in LINES:
		var i := (_side[line] as Array).find(id)
		if i >= 0:
			return [line, i]
	return []


## Swap a with b (b may be "" for an empty spot at `place`, "LINE:i").
func _swap(a: String, b: String, place: String) -> void:
	memory_note = ""
	var stood := _stood if not _stood.is_empty() else _stand_of([a, b])
	_stood = {}
	if a == b:
		_refresh()
		return
	var wa := _where(a)
	var wb := _where(b) if b != "" else []
	if b == "" and place != "":
		var parts := place.split(":")
		wb = [parts[0], int(parts[1])]
	var pa := _player(a)
	var pb := _player(b) if b != "" else {}
	# Coming into the side, a player must be able to play.
	if wa.is_empty() and not wb.is_empty() and not Ratings.available(pa):
		_refuse(pa)
		return
	if wb.is_empty() and not wa.is_empty() and b != "" and not Ratings.available(pb):
		_refuse(pb)
		return
	if wa.is_empty() and wb.is_empty():
		_picked = b
		_refresh()
		return
	var note := ""
	var dropped := {}
	if not wa.is_empty() and not wb.is_empty():
		var la: Array = _side[wa[0]]
		var lb: Array = _side[wb[0]]
		while lb.size() <= int(wb[1]):
			lb.append("")
		la[int(wa[1])] = b
		lb[int(wb[1])] = a
		note = "%s and %s swap." % [GameDB.player_display_name(pa), GameDB.player_display_name(pb)] if b != "" \
				else "%s moves." % GameDB.player_display_name(pa)
	elif not wa.is_empty():
		(_side[wa[0]] as Array)[int(wa[1])] = b
		dropped = pa
		note = "%s comes in for %s." % [GameDB.player_display_name(pb), GameDB.player_display_name(pa)]
	else:
		var lb2: Array = _side[wb[0]]
		while lb2.size() <= int(wb[1]):
			lb2.append("")
		lb2[int(wb[1])] = a
		dropped = pb
		note = "%s comes in for %s." % [GameDB.player_display_name(pa), GameDB.player_display_name(pb)] if b != "" \
				else "%s comes in." % GameDB.player_display_name(pa)
	for line in LINES:
		_side[line] = (_side[line] as Array).filter(func(x): return str(x) != "")
	GameState.set_selection(_side)
	memory_note = drop_memory(dropped)
	# The note is on screen from this build, so the line under it is too.
	start_note = note
	_note_up = true
	_refused = false
	_named = [pa, pb] if b != "" else [pa]
	_refresh()
	_trade_places(a, b, stood)
	changed.emit(note)


## The card on the oval or the interchange that is this man's, or null.
func _board_of(id: String) -> Board:
	for c in _pitch.get_children() + _bench.get_children():
		if c is Board and str(c.get_meta("id", "")) == id and not str(c.name).begins_with("Leaving_"):
			return c
	return null


## Where each of these men's number blocks stands on the screen now: on his card, at the head of his
## row, or at the edge of a list that is down.
func _stand_of(ids: Array) -> Dictionary:
	var out := {}
	if not _board() or not UiKit.motion_on() or not is_instance_valid(_pitch) or not is_instance_valid(_bench):
		return out
	for id: String in ids:
		var card := _board_of(id)
		if card != null and card.is_visible_in_tree():
			out[id] = card.block.get_global_rect()
			continue
		if is_instance_valid(_slot):
			out[id] = Rect2(_slot.global_position, Vector2(_slot.size.y, _slot.size.y))
		for c in _grid.get_children() if is_instance_valid(_grid) and _grid.is_visible_in_tree() else []:
			if str(c.get_meta("id", "")) == id:
				out[id] = Rect2((c as Control).global_position, Vector2.ONE * (c as Control).size.y)
	return out


## The moment of a swap: the two men's number blocks cross to each other's places. With reduced
## motion they are simply there.
func _trade_places(a: String, b: String, stood: Dictionary) -> void:
	if not stood.has(a) or not stood.has(b) or not UiKit.motion_on() or not is_inside_tree():
		return
	for pair: Array in [[a, b], [b, a]]:
		var from: Rect2 = stood[pair[0]]
		var to: Rect2 = stood[pair[1]]
		var card := _board_of(str(pair[0]))
		var p := _player(str(pair[0]))
		var ghost := Block.new()
		ghost.name = "Crossing"
		ghost.top_level = true
		ghost.z_index = 10
		if card != null:
			ghost.fs = card.block.fs
			ghost.say(card.block.words.text, card.block.fill, "Crossed")
			card.block.modulate.a = 0.0
		else:
			ghost.say(str(int(p.get("num", 0))), UiKit.plate_fill(UiKit.club_ink(str(p.get("club", GameState.my_club)), UiKit.PANEL_ALT)), "Crossed")
		add_child(ghost)
		ghost.global_position = from.position
		ghost.size = from.size
		var tw := ghost.create_tween().set_parallel(true).set_trans(UiKit.Motion.TRANS_IN).set_ease(UiKit.Motion.EASE_IN)
		tw.tween_property(ghost, "global_position", to.position, CROSS)
		tw.tween_property(ghost, "size", to.size, CROSS)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(card):
				card.block.modulate.a = 1.0
			ghost.queue_free())


## He can't come into the side this week: the note says why, and nobody moves.
func _refuse(p: Dictionary) -> void:
	start_note = "%s can't play this week: %s." % [GameDB.player_display_name(p), _why_out(p).to_lower()]
	_note_up = true
	_refused = true
	_named = [p]
	changed.emit(start_note)
	_refresh()


## What the club remembers about a player you have just left out (P-37), or
## "": the one fact the release confirm would say, with his name.
static func drop_memory(p: Dictionary) -> String:
	if p.is_empty() or str(p.get("id", "")) == "":
		return ""
	return Remembered.drop_line(p, GameDB.player_display_name(p), GameState.career_facts,
			GameState.my_club, GameState.with_us(p), GameState.LEARN_JOBS)

## The ground's turf colour.
const TURF := Color(0.118, 0.333, 0.133)
## The mown bands' colour.
const TURF_LIGHT := Color(0.133, 0.365, 0.149)
## Team selection's turf at its brightest, and the band mown the other way.
const LIT_TURF := Color(0.125, 0.40, 0.155)
const LIT_TURF_BAND := Color(0.17, 0.485, 0.20)
## The dark strip between the boundary line and the page, and how far in the line stands.
const APRON := Color(0.03, 0.085, 0.045)
const LINE_INSET := 6.0
## How many bands are mown, and how finely each is cut for the light.
const LIT_BANDS := 14
const LIT_ROWS := 4
const LIT_COLS := 16


## Half the ground's length and width inside the boundary line, for a pitch of `box`.
func _half(box: Vector2) -> Vector2:
	var half := (box - Vector2.ONE * 2.0 * GROUND_INSET) * 0.5
	return half.max(Vector2.ONE)


## How far up or down from the ground's middle a plate of `one` can stand with its corners inside
## the boundary line, `x` out from the middle.
static func _reach(half: Vector2, x: float, one: Vector2) -> float:
	var u := minf((absf(x) + one.x * 0.5) / half.x, 1.0)
	return half.y * sqrt(1.0 - u * u) - one.y * 0.5


## The widest the plates can be, `h` tall and `gap` apart: six in a line down the ground when it
## runs across the screen, three abreast in its tightest row when it runs up it.
func _wide_for(box: Vector2, h: float, gap: float) -> float:
	var half := _half(box)
	if _across:
		var v := minf(h * 0.5 / half.y, 1.0)
		return maxf(1.0, floorf((2.0 * half.x * sqrt(1.0 - v * v) - 5.0 * gap) / 6.0))
	var w := 90.0
	for _i in range(3):
		var y := maxf(0.0, _reach(half, 0.0, Vector2(w, h))) * 3.0 / 7.0 + h * 0.5
		var v := minf(y / half.y, 1.0)
		w = maxf(1.0, floorf((minf(box.x - 16.0, 2.0 * half.x * sqrt(1.0 - v * v)) - 2.0 * gap) / 3.0))
	return w


## A plate with its name at `fs` on a pitch of `box`, or no size where that name asks for more
## width than there is.
func _plate_for(box: Vector2, fs: int, clear: float, gap: float) -> Vector2:
	var one := Vector2(90.0, 50.0)
	if _board():
		one.y = Board.high(fs, clear)
		one.x = minf(_wide_for(box, one.y, gap), UiKit.px(BOARD_MOST_ROOMY if box.x >= BOARD_ROOMY else BOARD_MOST))
		return one if one.x >= Board.least_for(fs) * UiKit.text_scale else Vector2.ZERO
	for _i in range(4):
		one.y = Plate.tall_note(fs) if field_only and not notes.is_empty() else Plate.tall(one.x, fs, clear, _shows_condition())
		one.x = minf(_wide_for(box, one.y, gap), UiKit.px(PLATE_MOST))
	var least := 0.0
	if fs == UiKit.NAME:
		least = Plate.ROOMY
	elif fs == UiKit.BODY:
		least = Plate.beside_from(_shows_condition())
	return one if one.x >= least * UiKit.text_scale else Vector2.ZERO


## The least a pitch is tall for plates of `one`, `gap` apart: eight rows up the screen, or five
## where the ground runs across.
func _least_for(half_x: float, one: Vector2, gap: float) -> float:
	var out := (one.x * 1.5 + gap if _across else one.x * 0.5) / half_x
	var up := one.y * 2.5 + gap * 2.0 if _across else one.y * 4.0 + gap * 3.5
	return ceilf(2.0 * up / sqrt(1.0 - minf(out * out, 0.9))) + 2.0 * GROUND_INSET


## The room a size asks for under the name: on Team selection, where he plays over the figure it names.
func _clear_for(s: Array) -> float:
	return Board.under_name(int(s[2]), float(s[1])) if s.size() > 2 else float(s[1])


## Picks the plates for this pitch: the largest names it has the height for, all of one size, and
## closer together only where the smallest would not fit otherwise. False when not even those do
## and the page has been asked for more height: it lays them out when it has it.
func _plan_plates() -> bool:
	var box := _pitch.size
	var sizes: Array = BOARD_SIZES if _board() else PLATE_SIZES
	for gap: float in [TOKEN_GAP, TOKEN_LEAST]:
		for s: Array in sizes:
			var one := _plate_for(box, int(s[0]), _clear_for(s), gap)
			if one != Vector2.ZERO and _least_for(_half(box).x, one, gap) <= box.y + 0.5:
				_gap = gap
				_name_fs = int(s[0])
				_one = one
				return true
	var last: Array = sizes[-1]
	_gap = TOKEN_LEAST
	_name_fs = int(last[0])
	var need := box.y
	for _i in range(4):
		_one = _plate_for(Vector2(box.x, need), int(last[0]), _clear_for(last), TOKEN_LEAST)
		need = maxf(box.y, _least_for(_half(box).x, _one, TOKEN_LEAST))
	if stacked and _pitch.custom_minimum_size.y < need:
		_pitch.custom_minimum_size.y = need
		return false
	return true


## Where each spot stands from the ground's middle when it runs up the screen: eight rows evenly
## down it, the outer two of each as wide as OUT_UP and the boundary line allow.
func _seats_up(half: Vector2, one: Vector2) -> Dictionary:
	var out := {}
	var end := maxf(0.0, _reach(half, 0.0, one))
	var rows: Array = ROWS_BOARD if _board() else ROWS_UP
	for i in range(rows.size()):
		var row: Array = rows[i]
		var y := -end + end * 2.0 * i / 7.0
		var v := minf((absf(y) + one.y * 0.5) / half.y, 1.0)
		var room := minf(half.x * sqrt(1.0 - v * v), (_pitch.size.x - 16.0) * 0.5) - one.x * 0.5
		var x := maxf((one.x + _gap) * (0.5 if row.size() == 2 else 1.0), minf(float(OUT_UP[i]) * half.x, room))
		for j in range(row.size()):
			var side := 0.0
			if row.size() > 1 and j == 0:
				side = -x
			elif row.size() > 1 and j == row.size() - 1:
				side = x
			out[str(row[j])] = Vector2(side, y)
	return out


## The same when the ground runs across the screen, our goal on the left: the spine in six lanes
## down the middle line, the flanks and wings along the two boundary lines, the pockets and the
## inside mids half way between.
func _seats_across(half: Vector2, one: Vector2) -> Dictionary:
	var out := {}
	var v := minf(one.y * 0.5 / half.y, 1.0)
	var lane := (half.x * sqrt(1.0 - v * v) - one.x * 0.5) / 2.5
	var at := -2.5
	for k: String in ["FB", "CB", "C", "RUCK", "HFF", "FF"]:
		out[k] = Vector2(lane * at, 0.0)
		at += 1.0
	# The flanks stand as wide as leaves the pockets their row between them and the spine.
	var flank := half.x * 0.46
	while flank > one.x + _gap and _reach(half, flank, one) * 0.5 < one.y + _gap:
		flank = maxf(flank - 2.0, one.x + _gap)
	var edge := _reach(half, flank, one)
	var inner := edge * 0.5
	var wing := clampf(half.y * 0.78, edge, maxf(edge, _reach(half, 0.0, one)))
	var pocket := half.x * 0.62
	var mid := half.x * 0.04
	var wide_mid := 0.0
	if _board():
		# The wings lean to the centre man's side and the inside mids to the ruck's: each line reads as one.
		wide_mid = -lane * 0.3
		mid = lane * 0.3
	for s: Array in [["HBFL", -flank, -edge], ["HBFR", -flank, edge], ["HFFL", flank, -edge], ["HFFR", flank, edge],
			["WL", wide_mid, -wing], ["WR", wide_mid, wing], ["IL", mid, -inner], ["IR", mid, inner],
			["BPL", -pocket, -inner], ["BPR", -pocket, inner], ["FPL", pocket, -inner], ["FPR", pocket, inner]]:
		out[str(s[0])] = Vector2(float(s[1]), float(s[2]))
	return out


## Lays the plates out on the oval once per size: each at its spot, all one size, then spread
## apart where a short ground still crowds them, and kept inside the boundary line.
func _place_spots() -> void:
	_place_queued = false
	# A pitch with no width yet (built, not yet sorted into its screen) has
	# nowhere to put a plate: laying 18 out on it never settled and took 7-18
	# seconds before the screen could draw (director, 2026-11-06).
	if not is_instance_valid(_pitch) or _pitch.size == _placed_for or _pitch.size.x <= 0.0 or _pitch.size.y <= 0.0:
		return
	# Whatever page it stands in, the oval is never laid out without end inside one frame.
	if _laid_times >= LAID_MOST and Engine.get_process_frames() == _laid_in:
		push_warning("TeamBuilder: the oval's size did not settle (%s, then %s)" % [_placed_for, _pitch.size])
		return
	# Built before it was on screen (the width read as a PC's), or the
	# window changed: the narrow phone's layout is decided again.
	if _wants_narrow() != _narrow:
		_build.call_deferred()
		return
	var r := Rect2(Vector2.ZERO, _pitch.size).grow(-8.0)
	_across = _wide and r.size.x >= ACROSS_MIN_W
	if not _plan_plates():
		return
	_placed_for = _pitch.size
	layouts += 1
	if Engine.get_process_frames() != _laid_in:
		_laid_in = Engine.get_process_frames()
		_laid_times = 0
	_laid_times += 1
	var half := _half(_pitch.size)
	var seats := _seats_across(half, _one) if _across else _seats_up(half, _one)
	var cards: Array = _pitch.get_children().filter(func(c): return c.has_meta("spot"))
	_pos = PackedVector2Array()
	_sz = PackedVector2Array()
	for card: Plate in cards:
		var at: Vector2 = seats[str(card.get_meta("spot"))]
		# Theirs kicks the other way: the same ground, seen from our end.
		if _rival and not field_only:
			at = Vector2(-at.x, at.y) if _across else Vector2(at.x, -at.y)
		card.name_fs = _name_fs
		card.size = _one
		card.lay()
		_pos.append((_pitch.size * 0.5 + at - _one * 0.5).clamp(r.position, r.end - _one))
		_sz.append(_one)
	# Inside the boundary line where the ground has room for it; a ground
	# too narrow for three plates abreast (a 320-unit phone) keeps the gap
	# and lets corners over the line. The plates are moved as numbers and
	# placed once at the end: moving the Controls themselves a pixel at a
	# time took seconds to open a screen (director, 2026-11-06).
	var start := _pos.duplicate()
	_ground = Rect2(Vector2.ZERO, _pitch.size).grow(-GROUND_INSET)
	for _round in range(12):
		_keep_on_ground(r)
		_spread_tokens(r, true)
	if not _spread_tokens(r, true):
		_pos = start
		_spread_tokens(r, false)
		_ease_on_ground(r)
	for i in range(cards.size()):
		(cards[i] as Control).position = _pos[i]
	if _word.get_parent() == _pitch:
		_word.size = _word.get_combined_minimum_size()
		_word.position = Vector2(float(-UiKit.px(MARGIN_SIDE)) if _board() and not _wide else 0.0, _pitch.size.y - _word.size.y)
	_fit_bench()
	_pitch.queue_redraw()
	if is_instance_valid(_names):
		_names.queue_redraw()


## The largest name an interchange plate `w` wide holds.
func _bench_most(w: float) -> int:
	if _board():
		for fs: int in [UiKit.NAME, UiKit.BODY]:
			if w >= Board.least_for(fs) * UiKit.text_scale:
				return fs
		return UiKit.SECONDARY
	if w >= Plate.ROOMY * UiKit.text_scale:
		return UiKit.NAME
	if w >= Plate.beside_from(_shows_condition()) * UiKit.text_scale:
		return UiKit.BODY
	return UiKit.SECONDARY


## How tall an interchange plate `w` wide is. It goes by the width alone, never by the size the
## oval's names came to: the oval gets the height the interchange leaves, so each answering the
## other went round for ever and hung the game (1280x720, larger text).
func _bench_tall(w: float) -> float:
	var most := _bench_most(w)
	if field_only and not notes.is_empty():
		return Plate.tall_note(most)
	if _board():
		return Board.high(most, Board.under_name(UiKit.NAME, 5.0))
	return Plate.tall(w, most, 9.0, _shows_condition())


## The interchange's plates take the oval's name size where their width holds it.
func _fit_bench() -> void:
	if not is_instance_valid(_bench) or _bench.size.x <= 1.0:
		return
	var w := (_bench.size.x + _bench_gap) / _bench.columns - _bench_gap
	_bench_fs = mini(_bench_most(w), _name_fs)
	_bench_h = _bench_tall(w)
	for c in _bench.get_children():
		if c is Plate:
			(c as Plate).name_fs = _bench_fs
			(c as Plate).custom_minimum_size.y = _bench_h
			(c as Plate).lay()


## True on a stacked phone list narrower than NARROW_W.
func _wants_narrow() -> bool:
	return stacked and not _wide and pull_up and rest_host == null and bench_host == null \
			and not field_only and is_inside_tree() and UiKit.view_width(self) < UiKit.px(NARROW_W)


## A resize lays the cards out once, when the frame's resizes have settled,
## and only for a size not laid out already: a pitch resized several times as
## its screen opened used to lay out every size on the way.
func _queue_place() -> void:
	if _place_queued:
		return
	_place_queued = true
	_place_spots.call_deferred()


## Each card's corners inside the white boundary line (the ground _draw_pitch
## draws), stepped in a pixel at a time square off the line where it crosses. A corner over
## the line read as a card falling off the ground (critic, 2026-11-04).
func _keep_on_ground(r: Rect2) -> void:
	for i in range(_pos.size()):
		_onto_ground(i, r)


## After the gap won over the line: each card still over it steps back on
## where it can without coming within TOKEN_GAP of another card, squared off
## the line, straight in across the ground, or straight in along it. Only the
## cards with no room left keep a corner over (critic, 2026-11-05).
func _ease_on_ground(r: Rect2) -> void:
	for _round in range(3):
		for k in range(_pos.size()):
			if _corners_off(k) == 0:
				continue
			var was: Vector2 = _pos[k]
			for way in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)]:
				_pos[k] = was
				_onto_ground(k, r, way)
				if _corners_off(k) == 0 and _clear_of(k):
					break
				_pos[k] = was
			if _corners_off(k) == 0:
				continue
			# No room to come all the way on: come in a pixel at a time as far
			# as the gap allows, so the corner sits as near the line as it can.
			for _step in range(int(GROUND_INSET) * 4):
				var at: Vector2 = _pos[k]
				_onto_ground(k, r, Vector2.ZERO, 1)
				if _pos[k] == at or not _clear_of(k):
					_pos[k] = at
					break


## How many of card k's corners are over the boundary line.
func _corners_off(k: int) -> int:
	var c := _ground.get_center()
	var half := _ground.size * 0.5
	var p: Vector2 = _pos[k]
	var s: Vector2 = _sz[k]
	var n := 0
	for corner in [p, p + Vector2(s.x, 0), p + Vector2(0, s.y), p + s]:
		var q: Vector2 = (corner - c) / half
		if q.length_squared() > 1.0001:
			n += 1
	return n


## True when card k keeps its gap from every other card.
func _clear_of(k: int) -> bool:
	var rk := Rect2(_pos[k], _sz[k]).grow(_gap * 0.5)
	for o in range(_pos.size()):
		if o != k and rk.intersects(Rect2(_pos[o], _sz[o]).grow(_gap * 0.5)):
			return false
	return true


## `way` zero squares a card off the line; (1, 0) or (0, 1) moves it only
## across or only along the ground.
func _onto_ground(k: int, r: Rect2, way := Vector2.ZERO, steps := 80) -> void:
	var s: Vector2 = _sz[k]
	var p: Vector2 = _pos[k].clamp(r.position, r.end - s)
	var c := _ground.get_center()
	var half := _ground.size * 0.5
	for _step in range(steps):
		var worst := 1.0
		var normal := Vector2.ZERO
		for corner in [p, p + Vector2(s.x, 0), p + Vector2(0, s.y), p + s]:
			var q: Vector2 = (corner - c) / half
			if q.length_squared() > worst:
				worst = q.length_squared()
				normal = Vector2(q.x / half.x, q.y / half.y)
		if normal == Vector2.ZERO:
			break
		# Square off the line where that corner crosses it.
		if way != Vector2.ZERO:
			normal *= way
			if normal == Vector2.ZERO:
				break
		p -= normal.normalized()
	_pos[k] = p


## Cards that still come within TOKEN_GAP of each other (a short oval, a long
## name) are pushed apart along whichever axis needs the smaller move, half
## each, kept inside the boundary line (_onto_ground) when `ground`, so a card
## against the line holds and its neighbour gives way. True once they all clear. Every pair's push is worked out from the same
## positions before any card moves, so a layout that is mirror-even stays even.
func _spread_tokens(r: Rect2, ground: bool) -> bool:
	var n := _pos.size()
	for _pass in range(200):
		var push := PackedVector2Array()
		push.resize(n)
		push.fill(Vector2.ZERO)
		var moved := false
		for i in range(n):
			var ra := Rect2(_pos[i], _sz[i]).grow(_gap * 0.5)
			for j in range(i + 1, n):
				var rb := Rect2(_pos[j], _sz[j]).grow(_gap * 0.5)
				if not ra.intersects(rb):
					continue
				var dx := minf(ra.end.x - rb.position.x, rb.end.x - ra.position.x)
				var dy := minf(ra.end.y - rb.position.y, rb.end.y - ra.position.y)
				var d: Vector2 = (_pos[j] + _sz[j] * 0.5) - (_pos[i] + _sz[i] * 0.5)
				var p := Vector2.ZERO
				if dx < dy and d.x != 0.0 or d.y == 0.0:
					p.x = (dx * 0.5 + 0.05) * (1.0 if d.x > 0.0 else -1.0)
				else:
					p.y = (dy * 0.5 + 0.05) * (1.0 if d.y > 0.0 else -1.0)
				push[i] -= p
				push[j] += p
				moved = true
		if not moved:
			return true
		for i in range(n):
			_pos[i] += push[i]
			if ground:
				_onto_ground(i, r)
			else:
				_pos[i] = _pos[i].clamp(r.position, r.end - _sz[i])
	return false


## The ground under lights: a dark apron outside the line, then mown bands, bright through the middle
## and falling away to the fence. One mesh, so it costs one draw.
func _draw_lit_turf(r: Rect2) -> void:
	var c := r.get_center()
	var half := r.size * 0.5
	var apron := PackedVector2Array()
	for i in range(96):
		apron.append(c + Vector2.from_angle(TAU * i / 96.0) * (half + Vector2.ONE * (LINE_INSET - 1.0)))
	_pitch.draw_colored_polygon(apron, APRON)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var order := PackedInt32Array()
	for band in range(LIT_BANDS):
		# Even bands down the ground, each cut finer where the line turns.
		var from := asin(clampf(-1.0 + 2.0 * band / LIT_BANDS, -1.0, 1.0))
		var to := asin(clampf(-1.0 + 2.0 * (band + 1) / LIT_BANDS, -1.0, 1.0))
		var turf := LIT_TURF if band % 2 == 0 else LIT_TURF_BAND
		for row in range(LIT_ROWS + 1):
			var along := sin(lerpf(from, to, float(row) / LIT_ROWS))
			var wide := sqrt(maxf(0.0, 1.0 - along * along))
			for col in range(LIT_COLS + 1):
				var u := (-1.0 + 2.0 * col / LIT_COLS) * wide
				var glow := lerpf(1.0, 0.42, smoothstep(0.05, 1.0, u * u + along * along))
				points.append(c + (Vector2(along * half.x, u * half.y) if _across else Vector2(u * half.x, along * half.y)))
				colours.append(Color(turf.r * glow, turf.g * glow, turf.b * glow))
				if row > 0 and col > 0:
					var at := points.size() - 1
					var up := at - LIT_COLS - 1
					order.append_array([up - 1, up, at, up - 1, at, at - 1])
	RenderingServer.canvas_item_add_triangle_array(_pitch.get_canvas_item(), order, points, colours)


## Draws the ground: turf with mown bands, the boundary, the centre square and circle, and the
## fifty-metre arcs.
func _draw_pitch() -> void:
	# Not boring (director, 2026-10-08): the ground itself, mown turf and white
	# lines, as on your list's formation, not a faint outline.
	var r := Rect2(Vector2.ZERO, _pitch.size).grow(-LINE_INSET if _board() else -2.0)
	var c := r.get_center()
	var oval := PackedVector2Array()
	for i in range(96):
		var t := TAU * i / 96.0
		oval.append(c + Vector2(cos(t) * r.size.x * 0.5, sin(t) * r.size.y * 0.5))
	var tall := not _across
	if _board():
		_draw_lit_turf(r)
	else:
		_pitch.draw_colored_polygon(oval, TURF)
		# Mown bands across the ground's length.
		var n := 9
		for i in range(0, n, 2):
			var band: PackedVector2Array
			if tall:
				var y0 := r.position.y + r.size.y * float(i) / n
				band = PackedVector2Array([Vector2(r.position.x, y0), Vector2(r.end.x, y0),
						Vector2(r.end.x, y0 + r.size.y / n), Vector2(r.position.x, y0 + r.size.y / n)])
			else:
				var x0 := r.position.x + r.size.x * float(i) / n
				band = PackedVector2Array([Vector2(x0, r.position.y), Vector2(x0 + r.size.x / n, r.position.y),
						Vector2(x0 + r.size.x / n, r.end.y), Vector2(x0, r.end.y)])
			for part in Geometry2D.intersect_polygons(oval, band):
				_pitch.draw_colored_polygon(part, TURF_LIGHT)
	var closed := oval.duplicate()
	closed.append(oval[0])
	_pitch.draw_polyline(closed, Color(1, 1, 1, 0.95 if _board() else 0.85), 2.5 if _board() else 2.0, true)
	# On Team selection the ground is the picture: its lines are painted as clear as a real one's.
	var line := Color(1, 1, 1, 0.8 if _board() else 0.45)
	var long := maxf(r.size.x, r.size.y)
	var sq := minf(r.size.x, r.size.y) * 0.22
	_pitch.draw_rect(Rect2(c - Vector2(sq, sq) * 0.5, Vector2(sq, sq)), line, false, 1.5)
	_pitch.draw_arc(c, sq * 0.14, 0, TAU, 20, line, 1.2, true)
	if _board():
		_pitch.draw_arc(c, sq * 0.36, 0, TAU, 32, line, 1.2, true)
	# The fifty-metre arcs, from each goal.
	var rad := long * 0.31
	for sgn in [-1.0, 1.0]:
		var goal := c + (Vector2(0, sgn * r.size.y * 0.5) if tall else Vector2(sgn * r.size.x * 0.5, 0))
		var face := (-PI / 2.0 if sgn > 0.0 else PI / 2.0) if tall else (PI if sgn > 0.0 else 0.0)
		var spread := 0.95
		var arc := PackedVector2Array()
		for k in range(33):
			var t: float = face - spread + 2.0 * spread * k / 32.0
			var pt: Vector2 = goal + Vector2(cos(t), sin(t)) * rad
			var q := (pt - c) / (r.size * 0.5)
			if q.length_squared() <= 1.0:
				arc.append(pt)
		if arc.size() > 1:
			_pitch.draw_polyline(arc, line, 1.4, true)


## Lets touches pass through n and everything under it.
func _ignore_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in n.get_children():
		_ignore_mouse(ch)


## A figure and what follows it ("84" and "/92") on one baseline, the first painted large.
class Figure extends Control:
	## The figure's size on a row, and the size of what follows it everywhere.
	var fs := UiKit.HEADING
	const AFTER_FS := UiKit.FINE
	## The figure, and what follows it (null for nothing).
	var number: Label
	var after: Label

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		resized.connect(lay)

	## Shows `what` in `ink`, and `then` in small type after it.
	func show_number(what: String, ink: Color, node_name: String, then := "", then_name := "") -> void:
		number = UiKit.figure(what, fs, ink)
		number.name = node_name
		add_child(number)
		if then != "":
			after = UiKit.line(then, AFTER_FS, UiKit.TEXT)
			after.name = then_name
			add_child(after)
		custom_minimum_size = Vector2(ceilf(across(number, after, fs)), ceilf(UiKit.DISPLAY.get_height(UiKit.px(fs))))

	## Stands both against the right edge.
	func lay() -> void:
		if number == null:
			return
		var base := UiKit.DISPLAY.get_ascent(UiKit.px(fs))
		stand(number, after, fs, size.x, base)
		if _lit != null:
			number.position.x -= LIT_PAD
			fit_plate(_lit, number, fs, base)

	## The plate's clear space round the figure's digits, and the plate (null for a figure without one).
	const LIT_PAD := 4.0
	var _lit: Panel

	## Stands the figure on the cream plate, as the OVR on his profile.
	func light() -> void:
		_lit = lit_plate()
		add_child(_lit)
		move_child(_lit, 0)
		darken(number)
		custom_minimum_size.x += LIT_PAD * 2.0

	## The cream plate of a rating of 90 or more, as UiKit.plate paints it.
	static func lit_plate() -> Panel:
		var out := Panel.new()
		out.name = "LitPlate"
		out.mouse_filter = Control.MOUSE_FILTER_IGNORE
		out.add_theme_stylebox_override("panel", UiKit.style(UiKit.TEXT, 0, 4, Color.TRANSPARENT))
		return out

	## The ink of a figure on that plate.
	static func darken(num: Label) -> void:
		num.add_theme_color_override("font_color", UiKit.ink_on(UiKit.TEXT))
		num.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)

	## Fits the plate round the digits of `num`, set at `at_fs` on the line `base`.
	static func fit_plate(plate: Panel, num: Label, at_fs: int, base: float) -> void:
		var tall := UiKit.px(at_fs) * Plate.CAP
		var w := UiKit.DISPLAY.get_string_size(num.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(at_fs)).x
		plate.position = Vector2(num.position.x - LIT_PAD, base - tall - LIT_PAD * 0.75)
		plate.size = Vector2(w + LIT_PAD * 2.0, tall + LIT_PAD * 1.5)

	## How wide the two are together, the figure at `fs`.
	static func across(num: Label, then: Label, at_fs: int) -> float:
		var w := UiKit.DISPLAY.get_string_size(num.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(at_fs)).x
		if then != null:
			w += UiKit.FONT.get_string_size(then.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(AFTER_FS)).x + 1.0
		return w

	## Stands the two on the line `base`, ending at `right`.
	static func stand(num: Label, then: Label, at_fs: int, right: float, base: float) -> void:
		num.size = num.get_combined_minimum_size()
		num.position = Vector2(right - across(num, then, at_fs), base - UiKit.DISPLAY.get_ascent(UiKit.px(at_fs)))
		if then != null:
			then.size = then.get_combined_minimum_size()
			then.position = Vector2(right - then.size.x, base - UiKit.FONT.get_ascent(UiKit.px(AFTER_FS)))


## A row of facts kept to one line: drawn narrower where it is too long, never wrapped or cut.
class OneLine extends Control:
	## What it holds.
	var _what: Container

	func _init(what: Container) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_what = what
		add_child(what)
		resized.connect(lay)
		ready.connect(lay)
		what.child_order_changed.connect(lay)

	## Sets it across the line it has.
	func lay() -> void:
		var need := 0.0
		var tall := 0.0
		for c: Control in _what.get_children():
			var box := c.get_combined_minimum_size()
			need += box.x + _what.get_theme_constant("h_separation")
			tall = maxf(tall, box.y)
		custom_minimum_size.y = tall
		_what.size = Vector2(ceilf(need) + 1.0, tall)
		_what.scale.x = clampf(size.x / maxf(1.0, need - _what.get_theme_constant("h_separation")), 0.1, 1.0)


## A row's first line: his name, as much of it as there is room for, and where he plays right
## after it.
class NameLine extends Control:
	## His name; where he plays (null where another line says it).
	var who: Label
	var where: Label
	## Where he plays in full, then his first position and how many more ("RUCK +3").
	var _tags: PackedStringArray
	## His name in full, by an initial, and by surname; and the size it is set at.
	var _forms: PackedStringArray
	var _fs: int

	func _init(full: String, tag: String, fs: int) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_forms = UiKit.name_forms(full)
		_fs = fs
		who = UiKit.line(full, fs, UiKit.TEXT, true)
		add_child(who)
		if tag != "":
			_tags = PackedStringArray([tag])
			if tag.count("/") > 1:
				_tags.append("%s +%d" % [tag.get_slice("/", 0), tag.count("/")])
			where = UiKit.line(tag, UiKit.SECONDARY, UiKit.TEXT)
			where.name = "Position"
			add_child(where)
		custom_minimum_size.y = ceilf(UiKit.BOLD.get_height(UiKit.px(fs)))
		resized.connect(lay)

	## The width his surname and where he plays ask for, both whole at the smallest type.
	func least() -> float:
		var w := Plate.wide(UiKit.BOLD, _forms[-1], UiKit.SECONDARY)
		if not _tags.is_empty():
			w += UiKit.GAP + Plate.wide(UiKit.FONT, _tags[-1], UiKit.SECONDARY)
		return ceilf(w) + 1.0

	## Sets his name as large and as whole as the line holds beside where he plays.
	func lay() -> void:
		if size.x <= 1.0:
			return
		var room := size.x
		if where != null:
			# A list of positions gives way before his surname is set small.
			for tag in _tags:
				where.text = tag
				where.size = where.get_combined_minimum_size()
				room = size.x - where.size.x - UiKit.GAP
				if Plate.wide(UiKit.BOLD, _forms[-1], mini(_fs, UiKit.BODY)) <= room:
					break
		var fs := UiKit.SECONDARY
		var form := _forms[-1]
		for way: Array in [[_fs, 0], [_fs, 1], [_fs, 2], [UiKit.BODY, 2], [UiKit.SECONDARY, 2]]:
			var words := _forms[mini(int(way[1]), _forms.size() - 1)]
			if int(way[0]) <= _fs and Plate.wide(UiKit.BOLD, words, int(way[0])) <= room:
				fs = int(way[0])
				form = words
				break
		Plate.set_type(who, fs)
		who.text = form
		who.size = who.get_combined_minimum_size()
		# Measured from the words: a label's own size lags a change of type.
		var long := Plate.wide(UiKit.BOLD, form, fs)
		who.scale.x = minf(1.0, room / maxf(1.0, long))
		if where != null:
			where.position = Vector2(long * who.scale.x + UiKit.GAP,
					UiKit.BOLD.get_ascent(UiKit.px(fs)) - UiKit.FONT.get_ascent(UiKit.px(UiKit.SECONDARY)))


## A man in the side: his name across a strip of his club's ink, and under it where he plays and
## his figure. Every plate on an oval is the same size; the words are set to it, never cut.
class Plate extends Button:
	## The clear space inside its sides.
	const PAD := 4.0
	## Times the text size: narrower than BESIDE (ALONE with nothing after the figure) the figure
	## stands under the positions, not beside
	## them; from ROOMY on the name may be set at NAME and the positions at SECONDARY.
	const BESIDE := 84.0
	const ALONE := 68.0
	const ROOMY := 108.0
	## How tall a capital or a digit is, and the clear space over it in its line, in type sizes.
	const CAP := 0.69
	const OVER := 0.07
	## The room over and under the name in its strip, together.
	const STRIP_AIR := 3.0
	## The gauge's height along the foot.
	const GAUGE_H := 4.0
	## How far a name is narrowed before it is set a size smaller.
	const SQUEEZE := 0.82
	## The sizes a name may take, largest first.
	const NAME_STEPS := [UiKit.NAME, UiKit.BODY, UiKit.SECONDARY, UiKit.FINE]
	## The largest its name is set at.
	var name_fs := UiKit.BODY
	## Its words stand in the middle (an empty place, a man with only his club to show).
	var centred := false
	## His name, where he plays (the longest way of saying it first), his figure, what follows it,
	## its gauge and how full that is, and the battery on a tired man's name.
	var who: Label
	var words: Label
	var forms := PackedStringArray()
	var number: Label
	var after: Label
	var gauge: ColorRect
	var share := 0.0
	var battery: Battery
	## The strip of his club's ink, the box his name stands in, the rest of the plate, and the
	## outline of a held man's.
	var _strip := Panel.new()
	var _fit := Control.new()
	var _facts := Panel.new()
	var _ring: Panel
	## True while it is being laid out: setting a type size calls for a layout itself.
	var _laying := false
	## The colour of its face.
	var ground := UiKit.PANEL_ALT

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_strip.name = "NameStrip"
		_fit.name = "NameFit"
		_facts.name = "Facts"
		_facts.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		for c: Control in [_facts, _strip, _fit]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_facts)
		add_child(_strip)
		_strip.add_child(_fit)
		_face(false)
		resized.connect(lay)

	## Its face, with a shade under it where it lies on the turf.
	func _face(on_turf: bool) -> void:
		for s: Array in [["normal", 0.0], ["hover", 0.05], ["pressed", -0.15], ["hover_pressed", -0.15], ["focus", 0.0]]:
			var sb := StyleBoxFlat.new()
			var by := float(s[1])
			sb.bg_color = ground.lightened(by) if by >= 0.0 else ground.darkened(-by)
			sb.set_corner_radius_all(4)
			if on_turf:
				sb.shadow_color = Color(0, 0, 0, 0.35)
				sb.shadow_size = 2
				sb.shadow_offset = Vector2(0, 2)
			add_theme_stylebox_override(str(s[0]), sb)

	## Lays it on the turf.
	func lift() -> void:
		_face(true)

	## Paints his name on a strip of `colour`.
	func show_name(what: String, colour: Color) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = colour
		sb.corner_radius_top_left = 4
		sb.corner_radius_top_right = 4
		_strip.add_theme_stylebox_override("panel", sb)
		who = UiKit.line(what, name_fs, ScoreBug.type_on(colour), true)
		who.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ScoreBug.paint_on(who, colour)
		_fit.add_child(who)
		who.minimum_size_changed.connect(lay)
		who.theme_changed.connect(lay)

	## Says where he plays, in the longest of `what` that fits. Its whole words stay in meta "plain":
	## a note of two facts is broken between them where it needs two lines. A man of three positions or
	## more says his first alone where they don't all fit, so his rating keeps its place and size.
	func show_words(what: PackedStringArray, node_name: String, ink: Color) -> void:
		forms = what.duplicate()
		if what[0].count("/") > 1:
			for full in what:
				forms.append(full.get_slice("/", 0))
		words = UiKit.line(what[0], UiKit.FINE, ink)
		words.name = node_name
		words.set_meta("plain", what[0])
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_facts.add_child(words)

	## Shows his figure in `ink`, and `then` in small type after it.
	func show_number(what: String, ink: Color, node_name: String, then := "", then_name := "") -> void:
		number = UiKit.figure(what, UiKit.HEADING, ink)
		number.name = node_name
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_facts.add_child(number)
		if then != "":
			after = UiKit.line(then, Figure.AFTER_FS, UiKit.TEXT)
			after.name = then_name
			after.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_facts.add_child(after)

	## Draws how full his figure is along the foot; hands back the filled part.
	func show_gauge(full: float, colour: Color) -> ColorRect:
		share = clampf(full, 0.0, 1.0)
		gauge = ColorRect.new()
		gauge.name = "Gauge"
		gauge.color = UiKit.INK
		gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := ColorRect.new()
		fill.name = "Fill"
		fill.color = colour
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gauge.add_child(fill)
		_facts.add_child(gauge)
		return fill

	## Draws a battery `left` full at the end of his name.
	func show_battery(left: float, node_name: String) -> void:
		battery = Battery.new()
		battery.name = node_name
		battery.left = clampf(left, 0.0, 1.0)
		battery.ink = who.get_theme_color("font_color")
		battery.size = Vector2(UiKit.px(19), UiKit.px(10))
		_strip.add_child(battery)

	## Marks him as held: lifted a step and outlined.
	func pick() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiKit.SURFACE
		sb.corner_radius_bottom_left = 4
		sb.corner_radius_bottom_right = 4
		_facts.add_theme_stylebox_override("panel", sb)
		_ring = Panel.new()
		_ring.name = "Ring"
		_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line := StyleBoxFlat.new()
		line.draw_center = false
		line.border_color = UiKit.TEXT
		line.set_border_width_all(2)
		line.set_corner_radius_all(4)
		_ring.add_theme_stylebox_override("panel", line)
		add_child(_ring)

	## How tall the strip is with its name at `fs`.
	static func strip_h(fs: int) -> float:
		return ceilf(UiKit.BOLD.get_height(UiKit.px(fs))) + STRIP_AIR

	## From what width the figure stands beside the positions: less with no potential after it.
	static func beside_from(with_pot: bool) -> float:
		return BESIDE if with_pot else ALONE

	## How tall a plate `w` wide is with its name at `fs` and `clear` round its capitals and digits:
	## his positions on a line over the figure, with a little more air on a wide one.
	static func tall(w: float, fs: int, clear: float, with_pot: bool) -> float:
		var fine := UiKit.px(UiKit.FINE)
		if w >= beside_from(with_pot) * UiKit.text_scale:
			return strip_h(fs) + ceilf(fine * CAP + UiKit.FONT.get_height(fine)) + clear
		return strip_h(fs) + ceilf((fine + UiKit.px(UiKit.NAME)) * CAP) + clear

	## How tall a plate is that has one line under its name.
	static func tall_note(fs: int) -> float:
		return maxf(44.0, strip_h(fs) + ceilf(UiKit.FONT.get_height(UiKit.px(UiKit.SECONDARY))) + 8.0)

	## How wide `what` is in `font` at `fs`.
	static func wide(font: Font, what: String, fs: int) -> float:
		return font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x

	## Sets a label's type size where it differs.
	static func set_type(l: Label, fs: int) -> void:
		if l.get_theme_font_size("font_size") != UiKit.px(fs):
			UiKit.set_font_size(l, fs)

	## Lays everything out for the size it is now.
	func lay() -> void:
		if _laying or who == null or size.x <= 1.0 or size.y <= 1.0:
			return
		_laying = true
		var sh := minf(strip_h(name_fs), size.y)
		_strip.position = Vector2.ZERO
		_strip.size = Vector2(size.x, sh)
		var room := size.x - PAD * 2.0
		if battery != null:
			battery.position = Vector2(size.x - PAD - battery.size.x, (sh - battery.size.y) * 0.5)
			room -= battery.size.x + PAD
		_fit.position = Vector2(PAD, 0.0)
		_fit.size = Vector2(room, sh)
		_lay_name(room, sh)
		_facts.position = Vector2(0.0, sh)
		_facts.size = Vector2(size.x, size.y - sh)
		_lay_facts(_facts.size)
		if _ring != null:
			_ring.size = size
		_laying = false

	## His name at the largest size that holds it, drawn narrower where it is still too long (a TV
	## graphic's squeeze; director, 2026-11-25): never cut, never wrapped.
	func _lay_name(room: float, sh: float) -> void:
		var fs := UiKit.FINE
		for s: int in NAME_STEPS:
			if s <= name_fs and wide(UiKit.BOLD, who.text, s) * SQUEEZE <= room:
				fs = s
				break
		set_type(who, fs)
		who.size = who.get_combined_minimum_size()
		who.scale.x = minf(1.0, room / maxf(1.0, who.size.x))
		who.position = Vector2((room - who.size.x * who.scale.x) * 0.5 if centred else 0.0, (sh - who.size.y) * 0.5)

	## Where he plays on one line at the left, his figure at the right, its gauge along the foot. The
	## figure stands under the line on a narrow plate, and where he plays too many positions for the
	## room beside it.
	func _lay_facts(box: Vector2) -> void:
		var low := box.y
		if gauge != null:
			low -= GAUGE_H
			gauge.position = Vector2(PAD, low)
			gauge.size = Vector2(box.x - PAD * 2.0, GAUGE_H)
			(gauge.get_child(0) as Control).size = Vector2(gauge.size.x * share, GAUGE_H)
		var beside := box.x >= beside_from(after != null) * UiKit.text_scale and _fits_beside(box.x - PAD * 2.0)
		var fs := UiKit.HEADING if beside else UiKit.NAME
		var taken := 0.0
		if number != null:
			set_type(number, fs)
			taken = Figure.across(number, after, fs) + PAD
		var type := UiKit.FINE
		if words != null:
			type = _pick_words(box.x - PAD * 2.0, taken, low, beside)
		if number != null:
			var deep := UiKit.px(fs) * CAP
			# Beside: across the middle. Under: as much air over it as over the words and at the foot.
			var under := maxf(0.0, (low - UiKit.px(type) * CAP - deep) / 3.0)
			var base := (low + deep) * 0.5 if beside else low - under
			Figure.stand(number, after, fs, box.x - PAD, base)
			if words != null:
				_stand_words(box.x - PAD * 2.0, type, low, base if beside else under, beside)
		elif words != null:
			_stand_words(box.x - PAD * 2.0, type, low, 0.0, true)

	## True when one of the ways to say where he plays fits beside his figure on a line `whole` wide.
	func _fits_beside(whole: float) -> bool:
		if words == null or number == null:
			return true
		var room := whole - Figure.across(number, after, UiKit.HEADING) - PAD
		return Array(forms).any(func(what: String): return wide(UiKit.FONT, what, UiKit.FINE) <= room)

	## Chooses how he plays is said: the first way that fits, else the one that is least too long,
	## drawn narrower. Positions keep to one line; a note of two facts may take two where there is the
	## height (`low`). `whole` is the line's width, `taken` what a figure `beside` it has of it. Hands
	## back the type size.
	func _pick_words(whole: float, taken: float, low: float, beside: bool) -> int:
		var room := maxf(1.0, whole - taken) if beside else whole
		var sizes := [UiKit.FINE]
		if centred or whole + PAD * 2.0 >= ROOMY * UiKit.text_scale:
			sizes = [UiKit.SECONDARY, UiKit.FINE]
		var ways: Array = []
		for what: String in forms:
			for fs: int in sizes:
				ways.append([what, fs])
			for fs: int in sizes:
				if what.contains(" · ") and UiKit.px(fs) * CAP + ceilf(UiKit.FONT.get_height(UiKit.px(fs))) <= low:
					ways.append([what.replace(" · ", "\n"), fs])
		var best: Array = ways[0]
		var least := INF
		for way: Array in ways:
			var over := 0.0
			for part in str(way[0]).split("\n"):
				over = maxf(over, wide(UiKit.FONT, part, int(way[1])) / room)
			if over < least:
				least = over
				best = way
			if over <= 1.0:
				break
		set_type(words, int(best[1]))
		words.text = str(best[0])
		words.scale.x = minf(1.0, 1.0 / least)
		return int(best[1])

	## Stands the words where they belong: across the middle, or on the figure's own line (`at` its
	## foot), or over the figure, `at` under the name.
	func _stand_words(whole: float, fs: int, low: float, at: float, beside: bool) -> void:
		var px := UiKit.px(fs)
		var line_h := ceilf(UiKit.FONT.get_height(px))
		var two := words.text.contains("\n")
		var top := (low - px * CAP) * 0.5 - px * OVER
		if two and beside:
			top = (low - px * CAP - line_h) * 0.5 - px * OVER
		elif not beside:
			top = at - px * OVER
		elif at > 0.0:
			top = at - UiKit.FONT.get_ascent(px)
		words.add_theme_constant_override("line_spacing", 0)
		# Two lines are broken where they should be; a label that may wrap is never one cut short.
		words.autowrap_mode = TextServer.AUTOWRAP_WORD if two else TextServer.AUTOWRAP_OFF
		if two:
			words.size = Vector2(ceilf(UiKit.FONT.get_multiline_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 1.0,
					line_h * 2.0)
		else:
			words.size = words.get_combined_minimum_size()
		words.position = Vector2(PAD + ((whole - words.size.x * words.scale.x) * 0.5 if centred else 0.0), roundf(top))


## How run down a man is: a battery, as full as his legs are fresh.
class Battery extends Control:
	## How much is left, 0 to 1, and the colour it is drawn in.
	var left := 1.0
	var ink := Color.WHITE
	## What was drawn, in order.
	var _ops: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var body := Rect2(0.5, 0.5, size.x - 3.5, size.y - 1.0)
		var inner := body.grow(-2.0)
		inner.size.x *= left
		_ops = [["line", _box(body, true), ink, 1.0], ["poly", _box(Rect2(size.x - 2.5, size.y * 0.3, 2.5, size.y * 0.4), false), ink]]
		if inner.size.x >= 0.5:
			_ops.append(["poly", _box(inner, false), ink])
		for o: Array in _ops:
			if str(o[0]) == "poly":
				draw_colored_polygon(o[1], o[2])
			else:
				draw_polyline(o[1], o[2], o[3])

	## A rectangle's corners, back to the first when it is an outline.
	static func _box(r: Rect2, closed: bool) -> PackedVector2Array:
		var out := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		if closed:
			out.append(r.position)
		return out


## A block of colour with a man's number (or a word) on it, its right side cut on the slant the
## scoreboard's club tabs have.
class Block extends Control:
	## How far its top leans past its foot.
	const LEAN := 8.0
	## The clear space either side of what it says, and on a card too narrow for that.
	const AIR := 5.0
	const AIR_TIGHT := 2.5
	var air := AIR
	## The narrowest card that keeps the full space.
	const ROOM := 66.0
	## The sizes what it says may take, largest first.
	const STEPS := [UiKit.NAME, UiKit.BODY, UiKit.SECONDARY]
	## What it says, how large, and its colour.
	var words: Label
	var fs := UiKit.SECONDARY
	var fill := Color.BLACK

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(settle)

	## Says `what` on `colour`.
	func say(what: String, colour: Color, node_name: String) -> void:
		fill = colour
		words = UiKit.line(what, UiKit.SECONDARY, UiKit.primary_label(colour), true)
		words.name = node_name
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		add_child(words)
		settle()

	## How wide it is with its words at `at_fs`: never less than two figures.
	func across(at_fs: int) -> float:
		var least := Plate.wide(UiKit.BOLD, "00", at_fs)
		return ceilf(maxf(least, Plate.wide(UiKit.BOLD, words.text, at_fs))) + air * 2.0 + LEAN * 0.5

	## Stands its words in its middle, clear of the slant.
	func settle() -> void:
		if words == null:
			return
		# A block sized before it is on the screen is never told so: its card says when.
		Plate.set_type(words, fs)
		words.size = words.get_combined_minimum_size()
		words.position = Vector2((size.x - LEAN * 0.5 - words.size.x) * 0.5, (size.y - words.size.y) * 0.5)
		queue_redraw()

	func _draw() -> void:
		if size.x <= LEAN + 3.0 or size.y <= 6.0:
			return
		# Lit from above, as the ground is.
		var top := fill.lightened(0.08)
		var foot := fill.darkened(0.16)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), Vector2(size.x - LEAN, size.y),
				Vector2(3.0, size.y), Vector2(0.0, size.y - 3.0)]), PackedColorArray([top, top, foot, foot, foot]))


## A man on Team selection's ground: his surname across the top, his number on a block of his club's
## colour in the corner under it, and one large figure at the right.
class Board extends Plate:
	## The sizes his figure may take, largest first.
	const FIGURE_STEPS := [UiKit.NUMBER, UiKit.HEADING, UiKit.NAME, UiKit.BODY]
	## One line under his name, where he plays then his figure, with no block: the list's strip.
	var brief := false
	## The plate under the figure of a man rated 90 or more, as on his profile (UiKit.plate).
	var lit: Panel
	## His number's block.
	var block := Block.new()

	func _init() -> void:
		super()
		_facts.add_child(block)

	## The clear space between where he plays and the figure under it.
	const APART := 3.0

	## How tall it is with its name at `fs` and `clear` under it.
	static func high(fs: int, clear: float) -> float:
		return strip_h(fs) + clear

	## The room where he plays and a figure at `fig` take, one over the other, with `spare` round them.
	static func under_name(fig: int, spare: float) -> float:
		return ceilf((UiKit.px(UiKit.FINE) + UiKit.px(fig)) * CAP) + APART + spare

	## The least width a name at `fs` asks for, before the text size.
	static func least_for(fs: int) -> float:
		return 104.0 if fs == UiKit.NAME else 78.0 if fs == UiKit.BODY else 0.0

	## Paints its face.
	func wear(colour: Color) -> void:
		ground = colour
		_face(false)

	## His club's colour as his name stands on it: darkened until the name reads and the block still leads.
	static func deep(colour: Color) -> Color:
		var c := colour.darkened(0.38)
		while UiKit.contrast(UiKit.TEXT, c) < 6.0 and c.get_luminance() > 0.01:
			c = c.darkened(0.08)
		return c

	## His name across the top, on `colour`, or straight on the card's face where that is the same.
	func show_name(what: String, colour: Color) -> void:
		if colour == ground:
			_strip.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		else:
			var sb := StyleBoxFlat.new()
			sb.bg_color = colour
			sb.corner_radius_top_left = 4
			sb.corner_radius_top_right = 4
			_strip.add_theme_stylebox_override("panel", sb)
		who = UiKit.line(what, name_fs, UiKit.TEXT, true)
		who.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fit.add_child(who)
		who.minimum_size_changed.connect(lay)
		who.theme_changed.connect(lay)

	## His number, or the word that matters more than it, on a block of `colour`.
	func show_block(what: String, colour: Color, node_name: String) -> void:
		block.say(what, colour, node_name)

	## Where he plays, quiet over his figure; gold and heavy on a man outside his own line.
	func show_where(what: String, node_name: String, away: bool) -> void:
		words = UiKit.line(what, UiKit.FINE, UiKit.HEAD if away else UiKit.MUTED.lerp(UiKit.TEXT, 0.45), away)
		words.name = node_name
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_facts.add_child(words)

	## Stands his figure on the cream plate, as the OVR on his profile.
	func light() -> void:
		lit = Figure.lit_plate()
		_facts.add_child(lit)
		_facts.move_child(lit, number.get_index())
		Figure.darken(number)

	## Opens his figure to `share` of its height, as a flap turning: 1 is as it stands.
	func open_figure(share: float) -> void:
		for part: Control in [number, after, lit]:
			if part != null:
				part.pivot_offset.y = (number.position.y - part.position.y) + number.size.y * 0.5
				part.scale.y = share

	## Sets it as one line under his name: his figure alone, no potential.
	func go_brief() -> void:
		brief = true
		if words.text.count("/") > 1:
			words.text = words.text.get_slice("/", 0) + "/..."   # all of them stand on his own card
		if after != null:
			_facts.remove_child(after)
			after.queue_free()
			after = null

	## Marks him as held: a heavy outline round his own card.
	func pick() -> void:
		super()
		_facts.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var edge := _ring.get_theme_stylebox("panel") as StyleBoxFlat
		edge.set_border_width_all(3)
		edge.set_expand_margin_all(3.0)
		edge.set_corner_radius_all(6)

	## The block down the left; at the right where he plays, and under it his figure as large as the
	## rest holds.
	func _lay_facts(box: Vector2) -> void:
		if number == null or words == null or block.words == null:
			return
		block.visible = not brief
		if brief:
			_lay_brief(box)
			return
		block.position = Vector2.ZERO
		block.air = Block.AIR if box.x >= Block.ROOM else Block.AIR_TIGHT
		var edge := PAD if block.air == Block.AIR else PAD * 0.75
		var tag := ceilf(UiKit.px(UiKit.FINE) * CAP)
		# The figure takes the largest size the height and the smallest block leave it; the block has the rest.
		var fs: int = FIGURE_STEPS[-1]
		block.fs = Block.STEPS[-1]
		for step: int in FIGURE_STEPS:
			if tag + APART + UiKit.px(step) * CAP + 3.0 > box.y:
				continue
			var fits := Block.STEPS.filter(func(b: int) -> bool:
				return block.across(b) + _across(step) + edge * 1.5 <= box.x)
			if not fits.is_empty():
				fs = step
				block.fs = fits[0]
				break
		block.size = Vector2(block.across(block.fs), box.y)
		var top := floorf((box.y - tag - APART - UiKit.px(fs) * CAP) * 0.5)
		var room := box.x - block.size.x - edge
		if room < words.get_combined_minimum_size().x * (WHERE_LEAST if words.text.count("/") < 2 else WHERE_MANY):
			# A man of three or four lines: they take the card's whole width, his block the row under them.
			block.position.y = top + tag + APART - 1.0
			block.size.y = box.y - block.position.y
			block.fs = mini(block.fs, UiKit.SECONDARY)
			room = box.x - edge * 2.0
		block.settle()
		_stand_where(box.x - edge, top + tag, room)
		_stand_number(fs, box.x - edge, box.y - top)

	## The narrowest where he plays is drawn beside his block, as a share of its own width.
	const WHERE_LEAST := 0.66
	## The same for a man of three or four lines, whose longer words are harder to read narrow.
	const WHERE_MANY := 0.85

	## The strip's one line: where he plays at the left, his figure at the right.
	func _lay_brief(box: Vector2) -> void:
		var base := (box.y + UiKit.px(UiKit.BODY) * CAP) * 0.5 - 1.0
		_stand_number(UiKit.BODY, box.x - PAD, base)
		var room := box.x - PAD * 2.5 - _across(UiKit.BODY)
		_stand_where(PAD + minf(room, words.get_combined_minimum_size().x), base, room)

	## How wide his figure is at `fs`, with the plate round it.
	func _across(fs: int) -> float:
		return Figure.across(number, after, fs) + (Figure.LIT_PAD * 2.0 if lit != null else 0.0)

	## Stands where he plays on the line `base`, ending at `right`, drawn narrower than its own width
	## where `room` is less.
	func _stand_where(right: float, base: float, room: float) -> void:
		words.size = words.get_combined_minimum_size()
		words.scale.x = minf(1.0, room / maxf(1.0, words.size.x))
		words.position = Vector2(right - words.size.x * words.scale.x, base - words.get_theme_font("font").get_ascent(UiKit.px(UiKit.FINE)))

	## The figures' font at `size_px` with no room kept under its line, where digits have nothing, so
	## a figure's box ends inside his card as its ink does.
	static func _footless(size_px: int) -> Font:
		if not _fonts.has(size_px):
			var out := FontVariation.new()
			out.base_font = UiKit.DISPLAY
			out.spacing_bottom = -int(floorf(UiKit.DISPLAY.get_descent(size_px)))
			_fonts[size_px] = out
		return _fonts[size_px]

	## Those fonts by size, made once.
	static var _fonts := {}

	## Stands his figure at `fs` on the line `base`, ending at `right`, and its plate round it.
	func _stand_number(fs: int, right: float, base: float) -> void:
		set_type(number, fs)
		number.add_theme_font_override("font", _footless(UiKit.px(fs)))
		Figure.stand(number, after, fs, right, base)
		if lit != null:
			number.position.x -= Figure.LIT_PAD
			Figure.fit_plate(lit, number, fs, base)
