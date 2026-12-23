class_name TeamBuilder
extends BoxContainer
## The one team viewer (director's PC playtest, 2026-10-07): your side on the
## oval with the interchange under it, and everyone else in a compact grid
## beside it (under it on a phone). Tap one player, then another, to swap
## them - field, bench or grid; on a PC drag one onto another. Every move is
## your selection at once: the match uses it, and the screen's lines
## follow (`changed`). A player who can't play (injured, suspended)
## can't be put in the side; the screen says why.

## Sent with the move's note whenever the side changes.
signal changed(note: String)
## Sent with a player's id to open his profile.
signal inspect(id: String)
## A player was tapped or clicked (a screen that shows the list as its own stage goes back to the oval).
signal tapped

## Selection lines -> the oval's spots, in order (FormationView.SLOTS). The
## centre square is MID (centre, two inside mids); the wings are WING.
const SPOTS := {
	"RUCK": ["RUCK"], "MID": ["C", "IL", "IR"], "WING": ["WL", "WR"],
	"DEF": ["FB", "HBFL", "HBFR", "BPL", "BPR", "CB"],
	"FWD": ["FF", "HFFL", "HFFR", "FPL", "FPR", "HFF"],
}
## The side's lines, the bench last.
const LINES := ["RUCK", "MID", "WING", "DEF", "FWD", "BENCH"]
## Up the screen (not across) the inside mids and wings spread to the oval's edges.
const PHONE_MIDS := {"IL": Vector2(0.0, -0.48), "IR": Vector2(0.0, 0.48), "WL": Vector2(0.18, -0.90),
		"WR": Vector2(0.18, 0.90)}
## The least room between two cards on the oval.
const TOKEN_GAP := 8.0
## Cards keep their corners this far inside the pitch rect's oval: the
## boundary line is drawn 2 px in and 2 px wide, so 3 px of turf shows.
const GROUND_INSET := 7.0
## Up the screen on a selection page, eight rows of three at most so the
## oval fits beside the interchange and the list without scrolling.
const COMPACT := {
	"FB": Vector2(-0.96, 0.0),
	"BPL": Vector2(-0.69, -0.45), "BPR": Vector2(-0.69, 0.45),
	"HBFL": Vector2(-0.41, -0.78), "CB": Vector2(-0.41, 0.0), "HBFR": Vector2(-0.41, 0.78),
	"IL": Vector2(-0.14, -0.62), "C": Vector2(-0.14, 0.0), "IR": Vector2(-0.14, 0.62),
	"WL": Vector2(0.14, -0.84), "RUCK": Vector2(0.14, 0.0), "WR": Vector2(0.14, 0.84),
	"HFFL": Vector2(0.41, -0.78), "HFF": Vector2(0.41, 0.0), "HFFR": Vector2(0.41, 0.78),
	"FPL": Vector2(0.69, -0.45), "FPR": Vector2(0.69, 0.45),
	"FF": Vector2(0.96, 0.0),
}
## The spine's spots, spread wider than the formation view's. The spine keeps
## this spacing, as the Pick screen's oval does: pulling the centre half-back
## and half-forward in to 0.42 left Howes and Pickett overlapping, Gawn and
## Sharp 2 px apart, on a PC's side sheet.
const SPINE := {"CB": Vector2(-0.50, 0.0), "C": Vector2(-0.18, 0.0), "RUCK": Vector2(0.16, 0.0),
		"HFF": Vector2(0.48, 0.0)}
## The position filters for the players not picked.
const ROLE_TABS := [["", "All"], ["DEF", "DEF"], ["MID", "MID"], ["RUCK", "RUCK"], ["FWD", "FWD"]]

## The side being edited, line by line.
var _side := {}
## The player picked for a swap, or "".
var _picked := ""
## The position filter, "" for all.
var _role := ""
## The name search.
var _search := ""
## True on a wide screen.
var _wide := false
## The oval the side's cards sit on.
var _pitch: Control
## Each spot's place on the oval.
var _spot_at := {}        # spot key -> Vector2 (FormationView.SLOTS "at")
## The pitch size the cards were last laid out for, and a layout waiting for
## the end of the frame (_queue_place).
var _placed_for := Vector2(-1, -1)
## True while a card layout waits for the end of the frame.
var _place_queued := false
## The cards' positions and sizes while _place_spots moves them.
var _pos := PackedVector2Array()
## The cards' sizes while they are laid out.
var _sz := PackedVector2Array()
## The oval, inset, that the cards are kept inside.
var _ground := Rect2()
## Card layouts run, all builders together (the tests count one per open).
static var layouts := 0
## The ground runs across (left to right) only when six cards fit side by side
## down its middle; otherwise it runs up the screen, as on a phone, with the
## narrower cards and the midfield spread across (_place_spots).
const ACROSS_MIN_W := 560.0
## True when the ground runs across, left to right.
var _across := false
## The players not picked.
var _grid: GridContainer
## The interchange's cards, the line under it (the tap hint, the move just
## made or the player picked) and the role filter's buttons: a tap changes
## these in place (_refresh) rather than building the whole builder again.
var _bench: GridContainer
## The line under the interchange.
var _note_box: VBoxContainer
## A picked player's line, or a swap's note, moved up into the filter row's
## place on a pull-up phone list: dropped when the note changes (_fill_note).
var _note_lifted: Control = null
## The position filter's buttons.
var _role_tabs: Array = []
## The name search field.
var _search_field: LineEdit
## The list the side is picked from: the one setup was given, else yours.
var _list: Array = []
## True when the side is only looked at, not edited: taps open a profile, nothing moves.
var _read_only := false
## True when the side is another club's: his load and mood stay hidden, and the ground is
## mirrored, as they kick the other way. Your own side, looked at or picked, always kicks
## to the same end.
var _rival := false
## Just the oval and the interchange, the right way round: a team that isn't
## anyone's opponent (the projected All-Australian team). Set before setup().
var field_only := false
## One page of the selection screen (the director, 2026-10-13: no scrolling):
## the oval and the interchange stacked over the not-picked list, which
## scrolls inside its own area; the oval takes whatever height is left.
var stacked := false
## The line of the last move (or Auto-pick), said under the interchange in
## place of the tap hint; `hint_extra` is added to the tap hint.
var start_note := ""
## What the club remembers about the player the last move left out (P-37,
## Remembered.drop_line), said on its own line under the note; "" for none.
var memory_note := ""
## Added to the tap hint.
var hint_extra := ""
## Where the players not picked go when the screen has a column for them (a
## PC's Team selection puts them under the week); null keeps them under the
## interchange. Set before setup().
var rest_host: Control = null
## Where the interchange (its word, what acts on the side and the bench) goes
## when the screen puts it beside the oval rather than under it: a 960-wide PC's
## Team selection gives the oval the full height and the interchange the top of
## the right-hand column (director, 2026-11-25: "A · ground across"). null keeps
## it under the oval. Set before setup().
var bench_host: Control = null
## A PC's players not picked as one-line rows, down then across in as many
## columns as their box needs, at most three (director's board, Batch 5).
var list_rows := false
## A one-line row's height.
const LIST_ROW_H := 26.0
## How many columns the one-line rows take.
var _row_cols := 1
## How many one-line rows there are.
var _rows_n := 0
## Where the line under the filter goes up to while the list is out of
## sight (a PC's Our side stage): the picked player's line and the note
## after a swap, as a phone lifts them over its list.
var note_lift_host: Control = null
## A phone's list pulls up (director, 2026-11-11: "List pulls up"): tap or drag
## its top edge and it rises over the bottom half of the oval; a tap on the
## oval, or picking a player, drops it back. Set before setup().
var pull_up := false
## True while the phone list is pulled up.
var _raised := false
# A swap's note is on show in the filter row's place on a phone, until
# the next tap on a player (director, 2026-11-25).
## True while a swap's note shows in the filter row's place.
var _note_up := false
## How far the list is pulled up (px).
var _lift := 0.0
## The space the pull-up list sits in.
var _slot: Control = null
## A phone narrower than 390 (at the text size Settings asks for): the key
## line and the interchange go up with the list and the ground is drawn
## wider than the screen, so all 18 cards sit inside the line (director,
## 2026-11-25, option C).
var _narrow := false
## The phone width under which the narrow layout is used.
const NARROW_W := 390.0
## How much wider than the screen the narrow layout draws the ground.
const NARROW_GROUND := 1.2
## The gap between parts in the narrow layout.
const NARROW_SEP := 4
## The pull-up list's panel.
var _sheet: PanelContainer = null
## The pull-up list's top edge.
var _pull: Control = null
## Where a pull began (y).
var _pull_from := 0.0
## The lift when the pull began.
var _pull_lift := 0.0
## True while the top edge is held.
var _pulling := false
## True once a pull has moved beyond a tap.
var _pull_moved := false
## The top edge's touch strip height.
const PULL_H := 44.0      # the top edge's touch strip, a thumb high: the gap above the list and PULL_REACH more above it
## How far above the grip the touch strip reaches.
const PULL_REACH := 20.0
## The room above the list for its grip.
const PULL_ABOVE := 18.0
## How far a press may move and still be a tap.
const PULL_SLOP := 8.0    # a press that moves less than this is a tap
## How far the list's panel reaches past its sides and foot.
const SHEET_PAD := 12.0
## Controls that act on the side, set beside the "Interchange" word.
var interchange_actions: Control = null
## A line under the interchange (a phone's way into the week).
var after_bench: Control = null
## With field_only: a line under each name in place of position and OVR
## (id -> text; the All-Australian team shows each player's club).
var notes := {}
## Each of your players' fatigue, morale and form as numbers (PlayerCondition, row 183).
var condition := false
## The form marks (ReservesForm.marks): the coldest three in the side and the
## hottest three in the twos. Your own side only; read again each build.
var _marks := {"cold": {}, "hot": {}}


## Takes the side (and another club's list to look at), fills every line, spreads the spine and
## builds.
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
	vertical = stacked or not wide
	add_theme_constant_override("separation", UiKit.Space.LOOSE)
	for s in FormationView.SLOTS:
		_spot_at[str(s["key"])] = s["at"]
	# The spine (centre half-back, centre, ruck, centre half-forward) is
	# spread wider than the formation view so its cards never touch.
	_spot_at.merge(SPINE, true)
	_build()


## A copy of the side.
func side() -> Dictionary:
	return _side.duplicate(true)


## The player picked for a swap, or "".
func picked() -> String:
	return _picked


## Builds the oval with its cards, the interchange and its actions, and the players not picked.
func _build() -> void:
	# The screen's own actions outlive a rebuild: take them out before the clear.
	if interchange_actions != null and interchange_actions.get_parent() != null:
		interchange_actions.get_parent().remove_child(interchange_actions)
	if after_bench != null and after_bench.get_parent() != null:
		after_bench.get_parent().remove_child(after_bench)
	if bench_host != null:
		UiKit.clear(bench_host)
	UiKit.clear(self)
	_marks =GameState.form_marks(_side) if not (_read_only or _rival or field_only) \
			else {"cold": {}, "hot": {}}
	_narrow = _wants_narrow()
	# A narrow phone gives the oval the room above the filter row: on a
	# 360 x 740 phone the middle column (full-forward to full-back, eight
	# deep) needs 488 px to keep its cards 8 px apart (director, 2026-11-25).
	add_theme_constant_override("separation", NARROW_SEP if _narrow else UiKit.Space.LOOSE)
	var up_with_list: Array[Control] = []
	var field := UiKit.vbox(UiKit.Space.TIGHT if stacked else UiKit.GAP)
	field.name = "BuilderField"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_stretch_ratio = 1.15
	if stacked:
		field.size_flags_vertical = Control.SIZE_EXPAND_FILL
		field.size_flags_stretch_ratio = 1.0
	add_child(field)
	_pitch = Control.new()
	_pitch.name = "Pitch"
	_pitch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# On a 1280x720 PC canvas the oval leaves room for the interchange below
	# it, so the whole side shows without scrolling (director, 2026-10-10).
	_pitch.custom_minimum_size = Vector2(0, 370 if _wide else 600)
	if stacked:
		# Grown with the text size (Settings): its cards are taller, and an oval
		# kept short piles them onto one another; the page scrolls instead.
		_pitch.custom_minimum_size = Vector2(0, UiKit.px(300 if _wide else 392))
		_pitch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pitch.mouse_filter = Control.MOUSE_FILTER_PASS
	# The ground drawn wider than the screen runs off its sides.
	_pitch.clip_contents = _narrow
	_pitch.draw.connect(_draw_pitch)
	_pitch.gui_input.connect(func(ev: InputEvent):
		if _raised and ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			set_raised(false))
	_pitch.resized.connect(_queue_place)
	_placed_for = Vector2(-1, -1)
	field.add_child(_pitch)
	for line in ["RUCK", "MID", "WING", "DEF", "FWD"]:
		var keys: Array = SPOTS[line]
		for i in range(keys.size()):
			_pitch.add_child(_spot_card(str(keys[i]), "%s:%d" % [line, i]))
	if _shows_condition():
		var key := _condition_key()
		field.add_child(key)
		up_with_list.append(key)
	# The interchange sits under the oval, or in the screen's own place for it.
	var ihost: Control = bench_host if bench_host != null else field
	var inter := UiKit.lbl("Interchange", UiKit.SMALL, UiKit.MUTED, true)
	inter.name = "InterchangeWord"
	inter.autowrap_mode = TextServer.AUTOWRAP_OFF
	up_with_list.append(inter)
	if interchange_actions != null:
		# The word and what acts on the side, side by side (no stretch between).
		var irow := UiKit.hbox(UiKit.Space.PAD)
		irow.name = "InterchangeRow"
		inter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		irow.add_child(inter)
		# A phone at a large text size has no room for both on one line: the
		# actions go under the word rather than push the page past the screen.
		var need := inter.get_combined_minimum_size().x + 12.0 + interchange_actions.get_combined_minimum_size().x
		# (Measured before the labels are themed, the need reads short: any
		# text size above standard wraps on a phone.)
		if not _wide and (UiKit.text_scale > 1.0 or need > UiKit.view_width(self) - 40.0):
			ihost.add_child(irow)
			var arow := UiKit.hbox(UiKit.GAP)
			arow.name = "InterchangeActionsRow"
			arow.add_child(interchange_actions)
			ihost.add_child(arow)
		else:
			irow.add_child(interchange_actions)
			ihost.add_child(irow)
			if not _wide:
				_wrap_actions_if_wide.call_deferred(irow, field)
	else:
		ihost.add_child(inter)
	# A row of five on a PC; on a phone it wraps rather than widen the screen.
	var bench := GridContainer.new()
	bench.name = "Bench"
	# Five across a stacked phone holds a surname at the standard text size; a
	# larger one (Settings) wraps the bench in threes, every name whole.
	bench.columns = 5 if (_wide or (stacked and UiKit.text_scale <= 1.0)) else 3
	bench.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	bench.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	ihost.add_child(bench)
	up_with_list.append(bench)
	_bench = bench
	for i in range(_bench_spots()):
		bench.add_child(_bench_card(i))
	if after_bench != null:
		field.add_child(after_bench)
	_queue_place()
	if field_only:
		return

	var rest := UiKit.vbox(UiKit.Space.CLOSE)
	rest.name = "BuilderRest"
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stacked:
		rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rest.size_flags_stretch_ratio = 0.35
		rest.custom_minimum_size.y = 120
	_slot = null
	if rest_host != null:
		UiKit.clear(rest_host)
		rest_host.add_child(rest)
	elif pull_up and stacked:
		add_child(_list_slot(rest))
	else:
		add_child(rest)
	# Role filter and search on one line when the page is stacked; where the
	# line is too narrow for both (a small phone at a larger text size,
	# Settings) the search drops to its own line below, full width.
	var controls: Container = rest
	if stacked:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
		flow.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
		controls = flow
		controls.name = "BuilderControls"
		rest.add_child(controls)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", UiKit.Space.TIGHT)
	if stacked:
		tabs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	controls.add_child(tabs)
	_role_tabs = []
	for t in ROLE_TABS:
		var tb := UiKit.btn(str(t[1]), UiKit.FINE)
		tb.name = "BuilderRole_" + (str(t[0]) if str(t[0]) != "" else "ALL")
		tb.custom_minimum_size = Vector2(0, 44)
		if stacked:
			tb.custom_minimum_size.x = 44
		else:
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.set_meta("role", str(t[0]))
		UiKit.paint_choice(tb, _role == str(t[0]))
		tb.pressed.connect(_set_role.bind(str(t[0])))
		tabs.add_child(tb)
		_role_tabs.append(tb)
	_search_field = UiKit.search_field(_search)
	_search_field.name = "BuilderSearch"
	_search_field.text_changed.connect(func(t: String):
		_search = t
		_fill_grid())
	if stacked:
		_search_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Never narrower than its hint: where the line is too short for the
		# hint whole, the field drops to its own line instead of cutting it.
		var hint_w := UiKit.FONT.get_string_size(_search_field.placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				_search_field.get_theme_font_size("font_size")).x
		var pad := _search_field.get_theme_stylebox("normal").get_minimum_size().x
		_search_field.custom_minimum_size = Vector2(maxf(90.0, ceilf(hint_w + pad) + 2.0), 44)
	controls.add_child(_search_field)
	if _narrow:
		# Under the filter row, seen when the list is pulled up (director,
		# 2026-11-25): Save as my Best 23 and Confirm side stay by the oval.
		var at := controls.get_index() + 1
		for n in up_with_list:
			var was := n.get_parent()
			was.remove_child(n)
			if was is HBoxContainer and was.get_child_count() == 0:
				(was as Control).visible = false
			rest.add_child(n)
			rest.move_child(n, at)
			at += 1
	# The line under the controls, in a box of its own so a tap can change it
	# alone; the box spaces its lines as the list's column did.
	_note_box = UiKit.vbox(UiKit.Space.CLOSE)
	_note_box.name = "BuilderNote"
	rest.add_child(_note_box)
	_fill_note()
	_grid = GridContainer.new()
	_grid.name = "NotSelected"
	# Two abreast on a phone at the standard text size; a larger one (Settings)
	# gives each card the width, so a full name and its lines stay whole.
	_grid.columns = 2 if (_wide or UiKit.text_scale <= 1.0) else 1
	if not _wide and _grid.columns == 2:
		# A small phone's half-width card can't hold the longest skill name and
		# its rating ("Uncontested marking 99"): the cards go one across there.
		_grid.resized.connect(func():
			var want := 2 if PlayerSheet.top_three_fits((_grid.size.x - 6.0) * 0.5 - 12.0, UiKit.FINE) else 1
			if _grid.columns != want:
				_grid.columns = want)
	if stacked and _wide:
		_grid.columns = 2 if rest_host != null else clampi(int(UiKit.view_width(self) / 400.0), 3, 8)
	_grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	_grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	if list_rows:
		_grid.columns = _row_cols
		_grid.add_theme_constant_override("v_separation", 2)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stacked:
		var gs := UiKit.scroll(_grid)
		gs.name = "NotSelectedScroll"
		rest.add_child(gs)
		if list_rows:
			gs.size_flags_vertical = Control.SIZE_EXPAND_FILL
			gs.resized.connect(_fit_rows.bind(gs))
	else:
		rest.add_child(_grid)
	_fill_grid()


## The line under the role filter and search: what the last move did (and what
## the club remembers about who it left out), the player picked, or the tap hint.
func _fill_note() -> void:
	if not is_instance_valid(_note_box):
		return
	UiKit.clear(_note_box)
	if is_instance_valid(_note_lifted):
		UiKit.drop(_note_lifted)
	_note_lifted = null
	var rest := _note_box
	# At rest a pull-up phone list shows one line (director, 2026-11-25).
	var host := is_instance_valid(note_lift_host)
	var lift := host or (pull_up and stacked and rest_host == null)
	if _read_only:
		var ro := UiKit.lbl("Their side as it would take the field: tap a player to see him.", UiKit.SMALL, UiKit.MUTED)
		ro.name = "ReadOnlyHint"
		ro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rest.add_child(ro)
	elif _picked != "":
		# The player you picked: swap him by tapping another, or look at him.
		var bar := UiKit.hbox(UiKit.Space.CLOSE)
		bar.name = "PickedBar"
		# His name whole: the line wraps rather than cut it.
		var who := UiKit.lbl("%s picked: %s who he swaps with." % [GameDB.player_display_name(_player(_picked)),
				"tap" if (ScreenLayout.is_touch() or not _wide) else "click"],
				UiKit.SMALL, UiKit.TEXT, true)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		who.name = "PickedName"
		bar.add_child(NameLink.tappable(who, _picked))
		var prof := UiKit.btn("Profile", UiKit.FINE)
		prof.name = "PickedProfile"
		prof.custom_minimum_size = Vector2(80, 44)
		var pid := _picked
		prof.pressed.connect(func():
			_picked = ""
			_refresh()
			inspect.emit(pid))
		bar.add_child(prof)
		var cancel := UiKit.btn("Cancel", UiKit.FINE)
		cancel.name = "PickedCancel"
		cancel.flat = true
		cancel.custom_minimum_size = Vector2(72, 44)
		cancel.pressed.connect(func():
			_picked = ""
			_refresh())
		bar.add_child(cancel)
		rest.add_child(bar)
		if lift:
			# While a player is picked, his line takes the filter row's place.
			_lift_note(bar)
	else:
		var tap_hint := ("Tap" if (ScreenLayout.is_touch() or not _wide) else "Click") + " two of our players to swap them. Or drag one onto the other."
		if hint_extra != "":
			tap_hint = hint_extra + " " + tap_hint
		var hint := UiKit.lbl(start_note if start_note != "" else tap_hint, UiKit.SMALL,
				UiKit.GOOD if start_note != "" else UiKit.MUTED)
		hint.name = "BuilderHint"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rest.add_child(hint)
		if _note_up and start_note != "" and lift and not _role_tabs.is_empty():
			# Just after a swap the list rests as his note, in the filter row's
			# place and height, so the oval does not move; pulled up, the note
			# sits above the filter row (director, 2026-11-25).
			if not host:
				hint.custom_minimum_size.y = ((_role_tabs[0] as Control).get_parent() as Control).get_combined_minimum_size().y
				hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_lift_note(hint)
		if memory_note != "" and start_note != "":
			# A fact, not a state: plain text, not the note's green.
			var mem := UiKit.lbl(memory_note, UiKit.SMALL, UiKit.TEXT)
			mem.name = "BuilderRemembered"
			mem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rest.add_child(mem)
	# The box keeps no gap open under the filter row once its line has gone up.
	_note_box.visible = _note_box.get_child_count() > 0
	if host:
		note_lift_host.visible = is_instance_valid(_note_lifted)


## The line under the filter built again, where the screen now wants it
## (note_lift_host set or cleared).
func refill_note() -> void:
	_fill_note()


## A line of the note moved to the top of the list, over the filter row, or
## to note_lift_host.
func _lift_note(n: Control) -> void:
	var top := note_lift_host if is_instance_valid(note_lift_host) else _note_box.get_parent()
	_note_box.remove_child(n)
	top.add_child(n)
	top.move_child(n, 0)
	_note_lifted = n


## The list in a sheet that can rise: the slot keeps the list's place in the
## page, and the sheet inside it grows upward over the oval.
func _list_slot(rest: Control) -> Control:
	_slot = Control.new()
	_slot.name = "ListSlot"
	_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# At rest the list shows as its filter row and the oval takes the rest of
	# the page (director, 2026-11-25); the list still pulls up over the oval.
	_slot.size_flags_vertical = Control.SIZE_FILL
	rest.custom_minimum_size.y = 0
	_sheet = PanelContainer.new()
	_sheet.name = "ListSheet"
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.BG
	sb.border_color = UiKit.LINE
	sb.corner_radius_top_left = UiKit.RADIUS
	sb.corner_radius_top_right = UiKit.RADIUS
	# The surface runs past the list to the screen's edges and up under the
	# top edge's strip, without moving what is in it.
	sb.expand_margin_left = SHEET_PAD
	sb.expand_margin_right = SHEET_PAD
	sb.expand_margin_bottom = SHEET_PAD
	sb.expand_margin_top = PULL_ABOVE - 4.0
	sb.draw_center = false
	_sheet.add_theme_stylebox_override("panel", sb)
	_slot.add_child(_sheet)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.add_child(rest)
	var slot := _slot
	var sheet := _sheet
	var fit := func():
		var need := sheet.get_combined_minimum_size()
		# One line at rest, the filter buttons' height: where the search can't
		# sit beside them it waits in the list, and a picked player's line
		# takes their place, so the oval never moves when you pick.
		var row := rest.get_node_or_null("BuilderControls") as Control
		var line: Control = row.get_child(0) as Control if row != null and row.get_child_count() > 0 else null
		var gap := float(rest.get_theme_constant("separation"))
		slot.custom_minimum_size = Vector2(need.x, line.get_combined_minimum_size().y + gap if line != null else need.y)
	_sheet.minimum_size_changed.connect(fit)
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


## How far the list rises: its top edge to the middle of the oval.
func lift_full() -> float:
	if not is_instance_valid(_slot) or not is_instance_valid(_pitch):
		return 0.0
	return maxf(0.0, _slot.global_position.y - (_pitch.global_position.y + _pitch.size.y * 0.5))


## The check above runs before the row is on screen, where it reads the
## window as 1280 wide. Once it is themed and laid out, a row wider than the
## page (Undo beside Save as my Best 23 and Confirm, on a 390 px phone) puts
## its actions under the word, as at a larger text size, rather than push the
## page, and the Auto-pick button with it, past the screen's edge.
func _wrap_actions_if_wide(irow: HBoxContainer, field: Control) -> void:
	if not is_instance_valid(irow) or not irow.is_inside_tree() or interchange_actions == null:
		return
	if interchange_actions.get_parent() != irow:
		return
	if irow.get_combined_minimum_size().x <= UiKit.view_width(self) - 24.0:
		return
	irow.remove_child(interchange_actions)
	var arow := UiKit.hbox(UiKit.GAP)
	arow.name = "InterchangeActionsRow"
	arow.add_child(interchange_actions)
	field.add_child(arow)
	field.move_child(arow, irow.get_index() + 1)


## True while the list is pulled up.
func is_raised() -> bool:
	return _raised


## Raise the list over the oval, or drop it back.
func set_raised(on: bool, glide := true) -> void:
	_raised = on and is_instance_valid(_slot)
	if not is_instance_valid(_slot):
		return
	var to := lift_full() if _raised else 0.0
	if glide and UiKit.motion_on() and is_inside_tree() and not is_equal_approx(_lift, to):
		var tw := _slot.create_tween()
		tw.tween_method(_set_lift, _lift, to, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_set_lift(to)


## A rebuild or a resize: the list stays where it was, raised or down.
func _keep_lift() -> void:
	if is_instance_valid(_slot) and not _pulling:
		_set_lift(lift_full() if _raised else 0.0)


## Pulls the list up by v px, showing its panel once it is up.
func _set_lift(v: float) -> void:
	if not is_instance_valid(_sheet) or not is_instance_valid(_pull):
		return
	_lift = v
	_sheet.offset_top = -v
	_pull.offset_top = -v - PULL_ABOVE - PULL_REACH
	_pull.offset_bottom = -v - PULL_ABOVE - PULL_REACH + PULL_H
	var sb: StyleBoxFlat = _sheet.get_theme_stylebox("panel")
	var up := v > 0.5
	if sb.draw_center != up:
		sb.draw_center = up
		sb.border_width_top = 1 if up else 0
		_sheet.queue_redraw()
	_pull.queue_redraw()


## The top edge's grip: a short bar, as on any sheet that pulls up.
func _draw_pull() -> void:
	var w := 44.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.TEXT, 0.6)
	sb.set_corner_radius_all(2)
	_pull.draw_style_box(sb, Rect2((_pull.size.x - w) * 0.5, PULL_REACH + PULL_ABOVE - 9.0, w, 4.0))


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


## Fills the players not picked: the three in best form in the twos first, then by OVR, keeping
## cards that would be built the same.
func _fill_grid() -> void:
	if not is_instance_valid(_grid):
		return
	var in_side := {}
	for line in LINES:
		for id in _side[line]:
			in_side[str(id)] = true
	var out: Array = []
	var q := _search.strip_edges().to_lower()
	for p in _list:
		if in_side.has(str(p["id"])):
			continue
		if _role != "" and not Ratings.plays_role(p, _role):
			continue
		if q != "" and not GameDB.player_display_name(p).to_lower().contains(q):
			continue
		out.append(p)
	# A card already in the list that would be built the same stays: only the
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
		if c.has_meta("sig") and want.has(cid) and not keep.has(cid) and str(c.get_meta("sig")) == _card_sig(cid):
			keep[cid] = c
		else:
			UiKit.drop(c)
	var at := 0
	# The three in the best form in the twos lead the list, where their mark is
	# seen without a scroll; the rest by OVR.
	var hot: Dictionary = _marks["hot"]
	out.sort_custom(func(a, b):
		var ha := hot.has(str(a["id"]))
		if ha != hot.has(str(b["id"])):
			return ha
		return int(Rating.ovr(a)) > int(Rating.ovr(b)))
	if list_rows:
		_lay_rows(out, keep)
		return
	for p in out:
		var id := str(p["id"])
		var c: Control = keep.get(id)
		if c == null:
			c = _list_card(id)
			_grid.add_child(c)
		_grid.move_child(c, at)
		at += 1
	if out.is_empty():
		_grid.add_child(UiKit.lbl("Nobody else here.", UiKit.SMALL, UiKit.MUTED))


## A PC's rows down then across: as many to a column as share the list out
## evenly over the columns its box needs, the cells after the last row of a
## shorter column left empty.
func _lay_rows(out: Array, keep: Dictionary) -> void:
	_rows_n = out.size()
	if out.is_empty():
		_grid.columns = 1
		_grid.add_child(UiKit.lbl("Nobody else here.", UiKit.SMALL, UiKit.MUTED))
		return
	var r := int(ceil(out.size() / float(clampi(_row_cols, 1, 3))))
	var k := int(ceil(out.size() / float(r)))
	_grid.columns = k
	var at := 0
	for i in range(r):
		for j in range(k):
			var idx := j * r + i
			var c: Control = null
			if idx < out.size():
				var id := str(out[idx]["id"])
				c = keep.get(id)
				if c == null:
					c = _list_row(id)
					_grid.add_child(c)
			else:
				c = Control.new()
				c.custom_minimum_size.y = UiKit.px(LIST_ROW_H)
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_grid.add_child(c)
			_grid.move_child(c, at)
			at += 1


## Two columns, as the director's board shows them (one for a lone man); a
## third only when the box is too short for two.
func _fit_rows(gs: Control) -> void:
	if gs.size.y <= 0.0:
		return
	var sep := float(_grid.get_theme_constant("v_separation"))
	var fit := maxi(1, int((gs.size.y + sep) / (UiKit.px(LIST_ROW_H) + sep)))
	var k := clampi(int(ceil(float(_rows_n) / float(fit))), mini(2, maxi(_rows_n, 1)), 3)
	if k != _row_cols:
		_row_cols = k
		_fill_grid.call_deferred()


## A player not picked, on one line: his name, position, OVR/POT and his
## fatigue, morale and form (or why he can't play). The rest of his card is
## his tooltip and his profile.
func _list_row(id: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var p := _player(id)
	b.name = "Card_" + id
	b.set_meta("id", id)
	b.set_meta("place", "")
	b.set_meta("sig", _card_sig(id))
	UiKit.paint_choice(b, id == _picked)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, UiKit.px(LIST_ROW_H))
	var face := UiKit.hbox(UiKit.Space.CLOSE)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.offset_left = 8
	face.offset_right = -8
	b.add_child(face)
	var full_name := GameDB.player_display_name(p)
	var n := UiKit.ellipsis(full_name, UiKit.FINE, UiKit.TEXT, true)
	n.name = "Name_" + id
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS_FORCE
	n.resized.connect(func():
		n.text = BenchDrawer._fit_name(full_name, n.size.x, n.get_theme_font_size("font_size")))
	face.add_child(n)
	var tag := Ratings.role_tag(p)
	if tag.length() > 8:
		tag = str(p.get("role", tag))
	var t := UiKit.lbl(tag, UiKit.FINE, UiKit.MUTED)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.custom_minimum_size.x = 30
	face.add_child(t)
	var figs := "%d/%d" % [int(Rating.ovr(p)), pot(p)] if _shows_condition() else "%d" % int(Rating.ovr(p))
	var nums := UiKit.lbl(figs, UiKit.FINE, UiKit.TEXT, true)
	nums.autowrap_mode = TextServer.AUTOWRAP_OFF
	nums.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nums.custom_minimum_size.x = 40
	nums.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	face.add_child(nums)
	b.tooltip_text = full_name
	if not Ratings.available(p):
		var out := UiKit.lbl(_why_out(p), UiKit.FINE, UiKit.BAD)
		out.name = "Out_" + id
		out.autowrap_mode = TextServer.AUTOWRAP_OFF
		out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		out.custom_minimum_size.x = 60
		out.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		face.add_child(out)
	elif _shows_condition():
		var strip := PlayerCondition.strip(p, GameState.form_log, GameState.reserves_log, UiKit.TINY)
		strip.custom_minimum_size.x = 60
		strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.add_child(strip)
		b.tooltip_text = PlayerCondition.tooltip(PlayerCondition.read(p, GameState.form_log, GameState.reserves_log))
	if (_marks["hot"] as Dictionary).has(id):
		b.tooltip_text = ReservesForm.hot_full(_marks["hot"][id]) + "\n" + b.tooltip_text
	_ignore_mouse(face)
	if _read_only:
		b.pressed.connect(func(): inspect.emit(id))
		return b
	b.pressed.connect(_tap.bind(id, ""))
	b.set_drag_forwarding(
			func(_at: Vector2):
				b.set_drag_preview(drag_preview(full_name))
				return {"team_builder": id},
			func(_at: Vector2, data) -> bool:
				return data is Dictionary and (data as Dictionary).has("team_builder"),
			func(_at: Vector2, data) -> void:
				_swap(str(data["team_builder"]), id, ""))
	return b


## A card in the list of players not picked.
func _list_card(id: String) -> Button:
	if list_rows:
		return _list_row(id)
	var c := _card(id, false, "")
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Two columns share the width: the cards shrink (their lines cut short)
	# rather than push a phone's screen wider than itself.
	c.custom_minimum_size.x = 0.0
	return c


## A spot on the oval (`key`, FormationView.SLOTS) and its place in the side
## ("MID:1"), with whoever the side has there.
func _spot_card(key: String, place: String) -> Button:
	var card := _card(_id_at(place), true, place)
	card.name = "Spot_" + key
	card.set_meta("spot", key)
	return card


## How many interchange spots show: the bench's size, or more for a side
## that has more.
func _bench_spots() -> int:
	return maxi(Ratings.bench(), (_side["BENCH"] as Array).size())


## The card for interchange spot i.
func _bench_card(i: int) -> Button:
	var bc := _card(_id_at("BENCH:%d" % i), true, "BENCH:%d" % i)
	bc.name = "BenchSpot_%d" % i
	if stacked:
		# Five across a phone: the cards share the width, names cut short.
		bc.custom_minimum_size.x = 0.0
	bc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return bc


## Who the side has at a place ("FWD:2"), or "" for nobody.
func _id_at(place: String) -> String:
	var parts := place.split(":")
	var ids: Array = _side.get(parts[0], [])
	var i := int(parts[1])
	return str(ids[i]) if i < ids.size() else ""


## What a card shows that a tap can change: who, whether he is the one picked,
## and his form mark. Two cards with the same are drawn the same.
func _card_sig(id: String) -> String:
	if id == "":
		return ""
	return "%s|%s|%s|%s" % [id, str(id == _picked), str((_marks["cold"] as Dictionary).get(id, "")),
			str((_marks["hot"] as Dictionary).get(id, ""))]


## After a tap: only the cards whose player, pick or form mark changed are
## built again, and the line under the controls; the oval, the bench, the
## filter and the list keep everything else (bug bash 2026-11-25, M-2: building
## the whole builder again froze every tap 250-565 ms).
func _refresh() -> void:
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
	_marks = GameState.form_marks(_side) if not (_read_only or _rival or field_only) \
			else {"cold": {}, "hot": {}}
	var moved := false
	for c in _pitch.get_children():
		if not c.has_meta("spot"):
			continue
		var place := str(c.get_meta("place"))
		if str(c.get_meta("sig", "")) == _card_sig(_id_at(place)):
			continue
		var at := c.get_index()
		var key := str(c.get_meta("spot"))
		var was := Rect2((c as Control).position, (c as Control).size)
		# The card going out is no longer a spot to lay out.
		c.remove_meta("spot")
		UiKit.drop(c)
		var card := _spot_card(key, place)
		_pitch.add_child(card)
		_pitch.move_child(card, at)
		# A card the same size as the one it replaces (the same man picked or
		# put down, a name no wider) takes its place: laid out again, the oval
		# would come out the same, and laying it out costs 260-460 ms a tap.
		var fits := false
		if stacked:
			# Team selection's oval: every card the one size (director, 2026-11-25),
			# so a card that fits inside that size takes it.
			card.custom_minimum_size.x = UiKit.px(84 if _across else 85)
			var need := card.get_combined_minimum_size()
			fits = need.x <= was.size.x and need.y <= was.size.y
		else:
			card.custom_minimum_size.x = maxf(UiKit.px(84 if _across else 70), float(card.get_meta("name_w", 0.0)))
			fits = card.get_combined_minimum_size() == was.size
		if _placed_for == _pitch.size and fits:
			card.size = was.size
			card.position = was.position
		else:
			moved = true
	for c in _bench.get_children():
		if str(c.name).begins_with("Leaving_"):
			continue
		var place := str(c.get_meta("place"))
		if str(c.get_meta("sig", "")) == _card_sig(_id_at(place)):
			continue
		var at := c.get_index()
		UiKit.drop(c)
		var bc := _bench_card(int(place.split(":")[1]))
		_bench.add_child(bc)
		_bench.move_child(bc, at)
	if moved:
		# A new name may be wider or narrower: the oval's cards are laid out again.
		_placed_for = Vector2(-1, -1)
		_queue_place()
	_fill_note()
	_fill_grid()


## The role filter: its buttons repainted and the list refilled; nothing else moves.
func _set_role(key: String) -> void:
	_role = key
	for tb in _role_tabs:
		if is_instance_valid(tb):
			UiKit.paint_choice(tb, str(tb.get_meta("role")) == _role)
	_fill_grid()


## A line from the screen in place of the tap hint ("Saved as your Best 23"),
## as building the page again would say it: the player picked is let go and the
## list drops back.
func show_note(note: String) -> void:
	start_note = note
	memory_note = ""
	_picked = ""
	_note_up = false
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


## What the numbers under each name are, in their order.
func _condition_key() -> Control:
	var key := UiKit.hbox(UiKit.Space.CLOSE)
	key.name = "ConditionKey"
	key.add_child(UiKit.lbl("Under each name:", UiKit.FINE, UiKit.MUTED))
	key.add_child(UiKit.lbl("OVR/POT · Fatigue · Morale · Form", UiKit.FINE, UiKit.TEXT, true))
	for l in key.get_children():
		(l as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	return key


## A player as a compact card: name and OVR, then position, playing style and
## age, then traits (or why he can't play), then his top three attributes, a
## row each. On the oval, the short version.
func _card(id: String, on_field: bool, place: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var p := _player(id) if id != "" else {}
	b.name = "Card_" + id if id != "" else "Empty"
	b.set_meta("id", id)
	b.set_meta("place", place)
	b.set_meta("sig", _card_sig(id))
	var on := id != "" and id == _picked
	UiKit.paint_choice(b, on)
	var face := UiKit.vbox(0)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.offset_left = 6
	face.offset_right = -6
	face.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(face)
	if p.is_empty():
		face.add_child(UiKit.lbl("Empty", UiKit.FINE, UiKit.MUTED))
		b.custom_minimum_size = Vector2(88, 44)
	elif on_field:
		var top := UiKit.ellipsis(GameDB.card_surname(p), UiKit.FINE, UiKit.TEXT, true)
		top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# A surname wider than the card is drawn narrower to fit (director,
		# 2026-11-25): never cut, never wrapped, and the card keeps its size.
		face.add_child(_name_fit(top))
		# A man who plays several positions shows his main one on the oval (the
		# full list is on his profile): four tags don't fit a card.
		var tag := Ratings.role_tag(p)
		if stacked and tag.length() > 8:
			tag = str(p.get("role", tag))
		var nums := "%d" % int(Rating.ovr(p))
		if _shows_condition():
			# His potential beside his rating (director, 2026-11-15: "a lot of
			# players just want to play the highest upside team for development
			# purposes"), as OVR/POT, named in the key under the oval. A second
			# position gives way to his main one when both won't fit the tile.
			nums = "%d/%d" % [int(Rating.ovr(p)), pot(p)]
			var room := UiKit.px(70) - 12.0
			if UiKit.FONT.get_string_size("%s %s" % [tag, nums], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(11)).x > room:
				tag = str(p.get("role", tag))
		var sub := UiKit.lbl(str(notes[id]) if field_only and notes.has(id)
				else "%s %s" % [tag, nums], UiKit.FINE, UiKit.MUTED)
		sub.name = "Sub_" + id
		if not field_only and _trial_note(id) != "":
			# A role trial from a story card: the position and the games left, in the
			# tile's own second line (it does not grow the tile); the full words are the tooltip.
			sub.text = _trial_short(id)
			sub.name = "Trial_" + id
			sub.add_theme_color_override("font_color", UiKit.TEXT)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if stacked:
			sub.autowrap_mode = TextServer.AUTOWRAP_OFF
			sub.clip_text = true
		face.add_child(sub)
		# Team selection's oval: every card one size (director, 2026-11-25:
		# "different sized cards looks terrible"), 85 wide on a phone, 84 on a PC,
		# at the text size Settings asks for. The other ovals (a club's page, the
		# Best 22 board, the All-Australian side) are as they were.
		b.custom_minimum_size = Vector2(UiKit.px((84 if _wide else 85) if stacked else (84 if _wide else 70)), 44)
		if not stacked:
			# A surname longer than the tile ("Moniz-Wakefield") widens it to fit.
			b.set_meta("name_w", ceilf(UiKit.BOLD.get_string_size(top.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(13)).x + 12.0))
		if not on and not _rival:
			# Your club's ink across the top of each of your players, on every oval
			# (STYLE-04: My list's Best 23 matches Team selection). The readable ink,
			# not the guernsey's own colour: Fremantle's deep purple vanished on the chip.
			for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
				var sb := (b.get_theme_stylebox(st) as StyleBoxFlat).duplicate() as StyleBoxFlat
				sb.set_border_width_all(0)
				sb.border_width_top = 3
				sb.border_color = UiKit.club_ink(GameState.my_club)
				b.add_theme_stylebox_override(st, sb)
		b.tooltip_text = GameDB.player_display_name(p) + ("\n" + _trial_note(id) if _trial_note(id) != "" else "")
		if _shows_condition():
			# His fatigue, morale and form as numbers, under his name (row 183;
			# director, 2026-11-14): no profile needed to see them. The key
			# under the oval names the three; the words are the tooltip.
			var strip := PlayerCondition.strip(p, GameState.form_log, GameState.reserves_log, UiKit.TINY)
			# As wide as a phone tile's face, centred: a PC bench card is far wider,
			# and the three spread across it read as unrelated numbers.
			strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			strip.custom_minimum_size.x = UiKit.px(58)
			face.add_child(strip)
			b.custom_minimum_size.y = UiKit.px(54)
			b.tooltip_text += "\n" + PlayerCondition.tooltip(PlayerCondition.read(p, GameState.form_log, GameState.reserves_log))
		elif not field_only and not _rival and Workload.value(p) >= Workload.CARRYING:
			# How fresh he is, on the card: no profile needed to see it.
			var ready := UiKit.lbl(Workload.label(p), UiKit.TINY, UiKit.BAD if Workload.value(p) >= Workload.NEEDS_BREAK else UiKit.MUTED)
			ready.name = "Readiness_" + id
			ready.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ready.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			face.add_child(ready)
			b.custom_minimum_size.y = 58
		if (_marks["cold"] as Dictionary).has(id):
			# Among the three furthest below their own season: his Form figure and
			# its bar turn red (director, 2026-11-25), as a figure well below his
			# season already does; no extra line, so his card stays the side's size.
			# Both numbers are in the tooltip and on his profile.
			var r: Dictionary = _marks["cold"][id]
			var fig := face.find_child("Form_" + id, true, false) as Label
			if fig != null:
				fig.add_theme_color_override("font_color", UiKit.BAD)
				fig.set_meta("form_cold", true)
				var fill := fig.get_parent().get_parent().find_child("Fill", true, false) as ColorRect
				if fill != null:
					fill.color = UiKit.BAD
			b.tooltip_text += "\n" + ReservesForm.cold_full(r)
	else:
		var row := UiKit.hbox(UiKit.Space.CLOSE)
		face.add_child(row)
		var full_name := GameDB.player_display_name(p)
		var n := UiKit.ellipsis(full_name, UiKit.SECONDARY, UiKit.TEXT, true)
		n.name = "Name_" + id
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		# A long name beside OVR/POT on a phone card: initial and surname, then
		# the surname, never a name cut short (the full name stays the tooltip).
		n.resized.connect(func():
			n.text = BenchDrawer._fit_name(full_name, n.size.x, n.get_theme_font_size("font_size")))
		var ovr := UiKit.lbl("%d" % int(Rating.ovr(p)), UiKit.SECONDARY, UiKit.TEXT, true)
		ovr.autowrap_mode = TextServer.AUTOWRAP_OFF
		ovr.custom_minimum_size.x = 26
		ovr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if _wide:
			# His rating right after his name, not at the card's far edge; a
			# card narrower than that name's 170 px gives the name only what
			# is left, so the rating never runs past the card into the next
			# one (critic, 2026-11-04: the side sheet's right column hid them).
			UiKit.near_figure(n, ovr, 170.0, 26.0)
			b.resized.connect(func():
				n.custom_minimum_size.x = clampf(b.size.x - 12.0 - 6.0 - 26.0, 0.0, 170.0))
		if _shows_condition():
			# His potential right after his rating, in the oval's OVR/POT form;
			# muted, so the rating he plays at this week still reads first.
			var figs := UiKit.hbox(0)
			figs.add_child(ovr)
			var pot_l := UiKit.lbl("/%d" % pot(p), UiKit.SECONDARY, UiKit.MUTED)
			pot_l.name = "Pot_" + id
			pot_l.autowrap_mode = TextServer.AUTOWRAP_OFF
			figs.add_child(pot_l)
			row.add_child(figs)
			if _wide:
				b.resized.connect(func():
					n.custom_minimum_size.x = clampf(b.size.x - 12.0 - 6.0 - 26.0 - pot_l.size.x, 0.0, 170.0))
		else:
			row.add_child(ovr)
		var age := int(p.get("age", 0))
		face.add_child(UiKit.ellipsis("%s · %s · %d yo" % [Ratings.role_tag(p), PlayerProfile.player_type(p), age],
				UiKit.FINE, UiKit.MUTED))
		var third: PackedStringArray = []
		if _trial_note(id) != "":
			third.append(_trial_note(id))
		if not Ratings.available(p):
			third.append(_why_out(p))
		elif not _rival and Workload.value(p) >= Workload.CARRYING:
			third.append(Workload.label(p))
		# His active DNA, then his other traits (director 18 Dec 2026: the DNA
		# replace the old Football DNA; a dormant one waits for his profile).
		for d in PlayerDNA.of(p):
			if not PlayerDNA.dormant(d):
				third.append(PlayerDNA.name_of(d))
		for t in PlayerDNA.other_traits(p):
			third.append(Traits.label(str(t)))
		var third_l := UiKit.ellipsis(" · ".join(third) if not third.is_empty() else " ", UiKit.FINE,
				UiKit.BAD if not Ratings.available(p) else UiKit.MUTED)
		third_l.name = "Third"
		face.add_child(third_l)
		var three_h := PlayerSheet.top_three_height(UiKit.FINE)
		if _shows_condition():
			# Fatigue, morale and form (row 183): a PC card names each; a phone's
			# half-width card shows the numbers in the oval's order, the key above.
			face.add_child(PlayerCondition.strip(p, GameState.form_log, GameState.reserves_log, UiKit.FINE, _wide))
			three_h += 22.0
			b.tooltip_text = PlayerCondition.tooltip(PlayerCondition.read(p, GameState.form_log, GameState.reserves_log))
		if (_marks["hot"] as Dictionary).has(id):
			# Among the three in the best form in the twos: his rating there and
			# his latest game, above his attributes.
			var r: Dictionary = _marks["hot"][id]
			var hot := UiKit.ellipsis(ReservesForm.hot_short(r), UiKit.FINE, UiKit.GOOD, true)
			hot.name = "FormHot_" + id
			face.add_child(hot)
			three_h += 16.0
			b.tooltip_text = ReservesForm.hot_full(r) + ("\n" + b.tooltip_text if b.tooltip_text != "" else "")
		face.add_child(PlayerSheet.top_three(p, UiKit.FINE))
		b.custom_minimum_size = Vector2(160, 62 + three_h)
		if _wide:
			# A PC card says all of it (a cut "Playmak…" hid a trait): the line
			# wraps and the card grows to hold it.
			# Top-aligned, 8 px in: every name in a row of cards on one line,
			# whatever the card beside it wraps to (critic, 2026-11-04: 8 px out).
			face.alignment = BoxContainer.ALIGNMENT_BEGIN
			face.offset_top = 8
			face.offset_bottom = -8
			third_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			# A wrapped line as close as the card's own lines (critic: 16 px against 13; -1 gives 12).
			third_l.add_theme_constant_override("line_spacing", -1)
			third_l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			face.minimum_size_changed.connect(func():
				b.custom_minimum_size.y = maxf(62.0 + three_h, face.get_combined_minimum_size().y + 16.0))
	_ignore_mouse(face)
	if _read_only:
		if id != "":
			b.pressed.connect(func(): inspect.emit(id))
		return b
	b.pressed.connect(_tap.bind(id, place))
	if id != "":
		b.set_drag_forwarding(
				func(_at: Vector2):
					b.set_drag_preview(drag_preview(GameDB.player_display_name(p)))
					return {"team_builder": id},
				func(_at: Vector2, data) -> bool:
					return data is Dictionary and (data as Dictionary).has("team_builder"),
				func(_at: Vector2, data) -> void:
					_swap(str(data["team_builder"]), id, place))
	elif place != "":
		b.set_drag_forwarding(Callable(),
				func(_at: Vector2, data) -> bool:
					return data is Dictionary and (data as Dictionary).has("team_builder"),
				func(_at: Vector2, data) -> void:
					_swap(str(data["team_builder"]), "", place))
	return b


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
		changed.emit("%s can't play this week: %s." % [GameDB.player_display_name(pa), _why_out(pa).to_lower()])
		_refresh()
		return
	if wb.is_empty() and not wa.is_empty() and b != "" and not Ratings.available(pb):
		changed.emit("%s can't play this week: %s." % [GameDB.player_display_name(pb), _why_out(pb).to_lower()])
		_refresh()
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
	_refresh()
	changed.emit(note)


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


## Lays the cards out on the oval once per size: each at its spot, one size, then spread apart
## and kept inside the boundary line.
func _place_spots() -> void:
	_place_queued = false
	# A pitch with no width yet (built, not yet sorted into its screen) has
	# nowhere to put a card: laying 18 out on it never settled and took 7-18
	# seconds before the screen could draw (director, 2026-11-06).
	if not is_instance_valid(_pitch) or _pitch.size == _placed_for or _pitch.size.x <= 0.0 or _pitch.size.y <= 0.0:
		return
	# Built before it was on screen (the width read as a PC's), or the
	# window changed: the narrow phone's layout is decided again.
	if _wants_narrow() != _narrow:
		_build.call_deferred()
		return
	_placed_for = _pitch.size
	layouts += 1
	var r := Rect2(Vector2.ZERO, _pitch.size).grow(-8.0)
	_across = _wide and r.size.x >= ACROSS_MIN_W
	# Every card on the oval one size: the width for this ground, and the
	# height of the tallest (director, 2026-11-25).
	var one := Vector2.ZERO
	for c in _pitch.get_children():
		if c.has_meta("spot") and stacked:
			(c as Control).custom_minimum_size.x = UiKit.px(84 if _across else 85)
			one = one.max((c as Control).get_combined_minimum_size())
	for c in _pitch.get_children():
		if not c.has_meta("spot"):
			continue
		var key := str(c.get_meta("spot"))
		var at: Vector2 = _spot_at.get(key, Vector2.ZERO)
		if not _across and PHONE_MIDS.has(key):
			# Up the screen the midfield runs across it: the inside mids and
			# wings spread to its edges.
			at = PHONE_MIDS[key]
		if not _across and stacked and COMPACT.has(key):
			at = COMPACT[key]
		# Across: the ground runs left to right, our goal on the left. Otherwise
		# it runs up the screen, attacking upward.
		if _rival and not field_only:
			at = Vector2(-at.x, at.y)
		var u := Vector2(at.x, at.y) if _across else Vector2(at.y, -at.x)
		var centre := r.get_center() + Vector2(u.x * r.size.x * 0.5, u.y * r.size.y * 0.5)
		var sz := one
		if not stacked:
			(c as Control).custom_minimum_size.x = maxf(UiKit.px(84 if _across else 70), float(c.get_meta("name_w", 0.0)))
			sz = (c as Control).get_combined_minimum_size()
		(c as Control).size = sz
		(c as Control).position = (centre - sz * 0.5).clamp(r.position, r.end - sz)
	if not _across and not stacked:
		_clear_pockets()
	# Inside the boundary line where the ground has room for it; a ground
	# too narrow for three cards abreast (a 320-unit phone) keeps the gap
	# and lets corners over the line. The cards are moved as numbers and
	# placed once at the end: moving the Controls themselves a pixel at a
	# time took seconds to open a screen (director, 2026-11-06).
	var cards: Array = _pitch.get_children().filter(func(c): return c.has_meta("spot"))
	_pos = PackedVector2Array()
	_sz = PackedVector2Array()
	for c in cards:
		_pos.append((c as Control).position)
		_sz.append((c as Control).size)
	var start := _pos.duplicate()
	_ground = Rect2(Vector2.ZERO, _pitch.size).grow(-GROUND_INSET)
	if _narrow:
		var out := _pitch.size.x * (NARROW_GROUND - 1.0) * 0.5
		_ground = _ground.grow_individual(out, 0.0, out, 0.0)
	for _round in range(12):
		_keep_on_ground(r)
		_spread_tokens(r, true)
	if not _spread_tokens(r, true):
		_pos = start
		_spread_tokens(r, false)
		_ease_on_ground(r)
	for i in range(cards.size()):
		(cards[i] as Control).position = _pos[i]
	_pitch.queue_redraw()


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
	var rk := Rect2(_pos[k], _sz[k]).grow(TOKEN_GAP * 0.5)
	for o in range(_pos.size()):
		if o != k and rk.intersects(Rect2(_pos[o], _sz[o]).grow(TOKEN_GAP * 0.5)):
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


## Up a narrow screen the pockets' cards reach in over the centre half-back's
## and half-forward's: those two step towards the centre until they clear the
## pockets by TOKEN_GAP, so they stay level with the flanks (a phone's
## All-Australian team) rather than being shoved about one by one.
func _clear_pockets() -> void:
	var by := {}
	for c in _pitch.get_children():
		if c.has_meta("spot"):
			by[str(c.get_meta("spot"))] = c
	for pair in [["CB", "BPL", "BPR"], ["HFF", "FPL", "FPR"]]:
		var spine: Control = by.get(pair[0])
		if spine == null:
			continue
		for k in [pair[1], pair[2]]:
			var pocket: Control = by.get(k)
			if pocket == null:
				continue
			var sr := Rect2(spine.position, spine.size).grow(TOKEN_GAP * 0.5)
			var pr := Rect2(pocket.position, pocket.size).grow(TOKEN_GAP * 0.5)
			if not sr.intersects(pr):
				continue
			if spine.position.y + spine.size.y * 0.5 < _pitch.size.y * 0.5:
				spine.position.y = pocket.position.y + pocket.size.y + TOKEN_GAP
			else:
				spine.position.y = pocket.position.y - spine.size.y - TOKEN_GAP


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
			var ra := Rect2(_pos[i], _sz[i]).grow(TOKEN_GAP * 0.5)
			for j in range(i + 1, n):
				var rb := Rect2(_pos[j], _sz[j]).grow(TOKEN_GAP * 0.5)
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


## Draws the ground: turf with mown bands, the boundary, the centre square and circle, and the
## fifty-metre arcs.
func _draw_pitch() -> void:
	# Not boring (director, 2026-10-08): the ground itself, mown turf and white
	# lines, as on your list's formation, not a faint outline.
	var r := Rect2(Vector2.ZERO, _pitch.size).grow(-2.0)
	if _narrow:
		var out := _pitch.size.x * (NARROW_GROUND - 1.0) * 0.5
		r = r.grow_individual(out, 0.0, out, 0.0)
	var c := r.get_center()
	var oval := PackedVector2Array()
	for i in range(96):
		var t := TAU * i / 96.0
		oval.append(c + Vector2(cos(t) * r.size.x * 0.5, sin(t) * r.size.y * 0.5))
	_pitch.draw_colored_polygon(oval, TURF)
	# Mown bands across the ground's length.
	var tall := not _across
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
	_pitch.draw_polyline(closed, Color(1, 1, 1, 0.85), 2.0, true)
	var line := Color(1, 1, 1, 0.45)
	var long := maxf(r.size.x, r.size.y)
	var sq := minf(r.size.x, r.size.y) * 0.22
	_pitch.draw_rect(Rect2(c - Vector2(sq, sq) * 0.5, Vector2(sq, sq)), line, false, 1.5)
	_pitch.draw_arc(c, sq * 0.14, 0, TAU, 20, line, 1.2, true)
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


## A surname that fits its card's width: drawn narrower where it is wider than
## the room (a TV graphic's squeeze), the same height, never cut or wrapped.
static func _name_fit(l: Label) -> Control:
	var holder := Control.new()
	holder.name = "NameFit"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	l.size_flags_horizontal = Control.SIZE_FILL
	holder.add_child(l)
	var fit := func():
		var fs := l.get_theme_font_size("font_size")
		var w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 2.0
		var room := holder.size.x
		var k := minf(1.0, room / maxf(1.0, w))
		holder.custom_minimum_size.y = l.get_combined_minimum_size().y
		l.size = Vector2(w, holder.size.y)
		l.scale = Vector2(k, 1.0)
		l.position = Vector2((room - w * k) * 0.5, 0.0)
	holder.resized.connect(fit)
	l.theme_changed.connect(fit)
	holder.custom_minimum_size.y = 18
	return holder
