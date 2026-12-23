extends Control
## Club Forge (ARD-M7-009): the main menu's creative destination.
## Create a player (ARD-M7-008): a prospect the coach shapes - position,
## height, play style, strengths, foot, number and look - and can bring into a
## new career, where he enters the first National Draft like anyone else. His
## OVR, POT, club and pick are never chosen here.
## Create a club: a club from a real football place - its name, ground,
## colours and guernsey - that joins a new career as an extra club and drafts
## its list in the League Draft like everyone else (ClubForge).
## Both are kept in settings, outside any career (GameState.forge_player and
## forge_club), and brought in from New career.
##
## What is being made stands against the clubrooms' wall all the while (ForgeParts.Bay): over the
## form on a phone, beside it on a PC. The form is short pages, one subject each, turned by their
## tabs or by Next, and every pick shows on the wall at once.

const Dusk := preload("res://scripts/ui/DuskGround.gd")
const Parts := preload("res://scripts/ui/ForgeParts.gd")

## The positions a forged player can take, with their names.
const ROLES := [["FWD", "Forward"], ["MID", "Midfield"], ["DEF", "Defence"], ["RUCK", "Ruck"]]
## Each play style's name.
const STYLE_LABELS := {
	"key_forward": "Key forward", "small_forward": "Small forward", "defensive_forward": "Defensive forward",
	"leading_forward": "Leading forward", "inside": "Inside midfielder", "outside": "Outside runner",
	"tagger": "Tagger", "playmaker": "Playmaker", "key_defender": "Key defender", "rebounder": "Small defender",
	"lockdown": "Lockdown defender", "interceptor": "Interceptor", "tap_ruck": "Tap ruck", "mobile_ruck": "Mobile ruck",
}
## Each strength or weakness's name.
const TRAIT_LABELS := {
	"marking": "Marking", "kicking": "Kicking", "goalkicking": "Goalkicking", "contested": "Contested ball",
	"pressure": "Pressure", "reading": "Reading the play", "running": "Running", "vision": "Vision",
	"ruckwork": "Ruckwork",
}
## Each hair style's name.
const HAIR_LABELS := {
	"bald": "Bald", "buzz": "Buzz cut", "short_crop": "Short crop", "crew": "Crew cut", "swept_back": "Swept back",
	"mullet": "Mullet", "curly_short": "Short curls", "afro": "Afro", "long": "Long", "tied_back": "Tied back",
	"dreadlocks": "Dreadlocks", "short_spikes": "Short spikes", "quiff": "Quiff", "slicked_side": "Slicked side part",
	"tight_curls": "Tight curls", "shaggy": "Shaggy", "surfer": "Surfer", "faux_hawk": "Faux hawk",
	"undercut": "Undercut", "shoulder_length": "Shoulder length",
}
## Each beard's name.
const BEARD_LABELS := {
	"clean": "Clean shaven", "stubble_light": "Light stubble", "stubble_heavy": "Heavy stubble",
	"moustache": "Moustache", "short_beard": "Short beard", "full_beard": "Full beard", "goatee": "Goatee",
	"beard_moustache": "Beard and moustache",
}
## The bandaging and tattoo levels.
const LEVEL_LABELS := [["0", "None"], ["1", "Light"], ["2", "Heavy"]]
## The states a forged club can come from.
const STATES := [["VIC", "Victoria"], ["SA", "South Australia"], ["WA", "Western Australia"],
		["NSW", "New South Wales"], ["QLD", "Queensland"], ["TAS", "Tasmania"], ["ACT", "ACT"],
		["NT", "Northern Territory"]]
## Each guernsey design's name.
const DESIGN_LABELS := {
	"plain": "Plain", "stripes": "Stripes", "hoops": "Hoops", "sash": "Sash", "yoke": "Yoke",
	"band": "Chest band", "chevrons": "Chevrons", "panels": "Panels", "chevron": "V", "sides": "Side panels",
	"tiers": "Tiers", "shoulders": "Shoulders",
}
## The club colour each guernsey part takes.
const PART_KEY := {"body": "primary", "pattern": "secondary", "trim": "accent"}
## Each guernsey part's name.
const PART_LABEL := {"body": "Main colour", "pattern": "Pattern colour", "trim": "Trim colour"}
## The looks the figures don't draw yet stay off the form until they do.
const SHOW_UNDRAWN_LOOKS := false

## Each form's pages, in the order Next turns them: the page's id, its tab, and the subjects on it.
const PAGES := {
	"player": [["name", "Name", ["who"]], ["position", "Position", ["where", "style"]],
			["play", "Strengths", ["traits"]], ["dna", "DNA", ["dna"]], ["look", "Look", ["look"]]],
	"club": [["home", "Home", ["home"]], ["name", "Name", ["names"]], ["guernsey", "Guernsey", ["kit"]],
			["colours", "Colours", ["paint"]]],
}
## The same on a PC window tall enough for two subjects a page.
const PAGES_TALL := {
	"player": [["name", "Name and position", ["who", "where"]], ["play", "How he plays", ["style", "traits"]],
			["dna", "Football DNA", ["dna"]], ["look", "Look", ["look"]]],
	"club": [["home", "Home and name", ["home", "names"]], ["guernsey", "Guernsey and colours", ["kit", "paint"]]],
}
## The height a PC window needs for that.
const TALL := 640.0
## Each subject's box, by name.
const BOX := {"who": "ForgeWho", "where": "ForgeWhere", "style": "ForgePlay", "traits": "ForgeTraits", "dna": "ForgeDNA",
		"look": "ForgeLook", "home": "ForgeHome", "names": "ForgeNames", "kit": "ForgeKit", "paint": "ForgeColours"}
## The least and the most a phone's wall stands. A page that leaves it less gets the name on its board
## and no more, except on these pages: they change what hangs there.
const WALL_H := [146.0, 480.0]
const SHOWN := ["look", "guernsey", "colours"]
## How a page is dressed: how big its words, its cards' names and its keys are, how far apart its lines
## stand, and how many cards a PC sets in a row. A page wears the first of these that fits its window
## (_dress_page): big where there is room, close where there is not.
const DRESS := [
	{"words": UiKit.BODY, "name": UiKit.NAME, "key": 52.0, "gap": UiKit.Space.LOOSE, "cards": 1},
	{"words": UiKit.BODY, "name": UiKit.NAME, "key": 44.0, "gap": UiKit.GAP, "cards": 2},
	{"words": UiKit.CHOICE, "name": UiKit.BODY, "key": 44.0, "gap": UiKit.GAP, "cards": 2},
]
## What a phone's wall keeps of the window beside a page in each of them.
const WALL_FOR := [380.0, 228.0, 0.0]
## A phone lower than this at the standard text, and any whose words are larger by as much, has the ground at
## the top of the front page at its lowest: the picture gives way before the page has to scroll.
const LOW_PHONE := 820.0
## What stands beside the DNA page's heading until he has one.
const NEED_DNA := "Pick one Football DNA to save him."
## The most a key, and a swatch of paint or a place, stands on a PC's page with room left.
const KEY_MOST := 60.0
const SWATCH_MOST := 64.0
## The widest a PC's page is set, and its two lockers on the front page.
const PAGE_W := 860.0
const LOCKERS_W := 1232.0
## Names no real club has: what is still wrong with a club that wears them is not its name.
const SOUND_NAMES := {"name": "Qz Forge", "short": "Forge", "code": "QZXJ"}

## What the screen shows now, its one child: the front page or a form.
var _root := MarginContainer.new()
## The player being made.
var _spec := {}
## The club being made.
var _club := {}
## The state the club form lists places from.
var _club_state := "VIC"
## The open form: "", "player" or "club".
var _form := ""
## True where the wall stands beside the form, and where that window holds two subjects a page.
var _wide := false
var _tall := false
## The open page; every page and its tab, by id; every subject's box.
var _page := ""
var _steps := {}
var _tabs := {}
var _boxes := {}
## The dress each page wears (its place in DRESS), by id; the subject being filled in now and its page's
## dress; and the pages filled since they were last fitted to the window.
var _dress := {}
var _filling := ""
var _wear: Dictionary = DRESS[0]
var _loose := {}
## What stands taller on a PC's page with room left, by its node's name (_grow).
var _growers := {}
## The wall, the tabs' bar (over the wall on a phone), the page's scroll and the foot under it.
var _bay: Parts.Bay
var _rail: Control
var _scroll: ScrollContainer
var _low: Control
## Why a save was refused, and the foot's place for it.
var _problem: Label
var _say: Control
## The foot's buttons.
var _save: Button
var _next: Button
## The view width at the last build.
var _built_width := 0.0
## What was made when the wall was last painted, and what it wore.
var _seen := 0
var _worn := ""

## The second position, the height and the foot: what a change of position changes.
var _rest: VBoxContainer
## The heading rows that say what is still to do, by subject; the traits' keys ("strengths|marking"),
## the DNA cards, and the position whose DNA are listed.
var _heads := {}
var _keys := {}
var _dna_cards := {}
var _dna_for := ""
## How many DNA he has, beside their heading.
var _count: Label
## The swatches of the look ("skin", "hair") and of the palette (by hex), the design cards.
var _look_swatches := {}
var _palette := {}
var _designs := {}
## The places on show, by id, and the place's ground.
var _places := {}
var _ground: VBoxContainer
## The name and abbreviation fields a place fills in.
var _name_field: LineEdit
var _code_field: LineEdit
## The line that names the colour in hand, and the guernsey's parts: their grid and the cards in it.
var _brush_line: Label
var _part_grid: GridContainer
var _parts := {}

## The abbreviation last suggested from a place.
var _auto_code := ""
## True once the coach picks a colour or design, so a place no longer sets them.
var _kit_touched := false
## The director's flow (2026-10-07): name the club, pick the design, then
## pick a colour (the brush) and tap the part of the guernsey to paint.
var _brush := ""


## Loads the saved player and builds the front page; rebuilds on a resize.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_spec = GameState.forge_player()
	get_viewport().size_changed.connect(_on_resize)
	_build()


## Rebuilds, unless only a phone keyboard changed the height: then the wall makes room, and the
## field being typed in stays in view.
func _on_resize() -> void:
	if not UiKit.keyboard_resize(self, _built_width):
		_build()
		return
	_fit_bay()
	var typing := get_viewport().gui_get_focus_owner()
	if is_instance_valid(_scroll) and _scroll.is_ancestor_of(typing):
		await get_tree().process_frame
		if is_instance_valid(typing) and is_instance_valid(_scroll):
			_scroll.ensure_control_visible(typing)


## Back closes the form first, then leaves the Forge.
func handle_back() -> bool:
	if _form != "":
		_form = ""
		_spec = GameState.forge_player()
		_club = GameState.forge_club()
		_build()
		return true
	return false


## Builds the screen for the window: the front page, or the open form at the page it was on.
func _build() -> void:
	if not is_inside_tree():
		return
	var view := Vector2(UiKit.view_width(self), UiKit.view_height(self))
	_built_width = view.x
	_wide = ScreenLayout.wide_view(view.x, view.y, 760.0)
	_tall = _wide and view.y >= TALL
	var at := _subject()
	UiKit.clear(_root)
	if _form == "":
		_front()
	else:
		_build_form(at)


## A box with these margins round `child`.
func _pad(child: Control, left: float, top: float, right: float, bottom: float) -> MarginContainer:
	var m := MarginContainer.new()
	for side in [["left", left], ["top", top], ["right", right], ["bottom", bottom]]:
		m.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
	m.add_child(child)
	return m


## A page's scroll. Its bar has a lane of its own in the page's right margin (_lane), there or not: the
## page is one width, and no line wraps because the bar came or went.
func _page_scroll(body: Control) -> ScrollContainer:
	var sc := UiKit.scroll(body)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	UiKit.style_scrollbar(sc.get_v_scroll_bar(), _lane(), UiKit.Space.TIGHT if _wide else 0)
	return sc


## How much of a page's right margin its scroll bar's lane takes.
func _lane() -> int:
	return UiKit.Space.COLUMN if _wide else UiKit.Space.ROOM


# ---------------------------------------------------------------------------
# The front page: your player's locker and your club's
# ---------------------------------------------------------------------------
## The ground at dusk under the Forge's own sign, and the two lockers: side by side on a PC, one over
## the other on a phone.
func _front() -> void:
	_steps = {}
	var inset := ScreenLayout.safe_insets()
	var tall := 176.0 if _tall else 130.0
	if not _wide and UiKit.view_height(self) >= LOW_PHONE * UiKit.text_scale:
		tall = 150.0
	var page := UiKit.vbox(0)
	page.add_child(Dusk.hang(tall, UiKit.team_button(), "Club Forge", "Make a player. Make a club.", handle_back))
	var both: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if _wide else UiKit.vbox(UiKit.Space.PAD)
	both.name = "ForgeHomeColumns"
	var side := _edge()
	var across := UiKit.view_width(self) - 2.0 * side - inset.x - inset.z
	# At a larger type the words need the wall's room: 126 of it, 84 at the largest.
	var wall := 126.0 - 140.0 * (UiKit.text_scale - 1.0) if not _wide else (280.0 if _tall else 164.0)
	var room := ((minf(across, LOCKERS_W) - UiKit.Space.GUTTER) / 2.0 if _wide else across) - wall - 2.0 * UiKit.Space.PAD
	for locker: Parts.Locker in [_player_locker(wall, room), _club_locker(wall, room)]:
		locker.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if _tall:
			locker.words.add_theme_constant_override("separation", UiKit.Space.PAD)
		both.add_child(locker)
	var body: Control = UiKit.reading_column(both, LOCKERS_W) if _wide else both
	_scroll = _page_scroll(body)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var over := UiKit.Space.COLUMN if _tall or not _wide else UiKit.Space.PAD
	var frame := _pad(_scroll, side + inset.x, over, side - _lane() + inset.z, over + inset.w)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(frame)
	_root.add_child(page)


## The front page's margin at each side.
func _edge() -> int:
	return UiKit.Space.GUTTER if _wide else UiKit.Space.COLUMN


## Your player's locker, its words `room` wide: what making one means, or the one you made, with Edit
## and Remove.
func _player_locker(wall: float, room: float) -> Control:
	var saved := GameState.forge_player()
	var box := Parts.Locker.new(_player_crest(saved), wall, _edge())
	box.words.add_child(UiKit.section("Your player"))
	if saved.is_empty():
		_points(box.words, ["Create a prospect and bring him into a new career.",
				"He enters the first National Draft like any other kid.",
				"Where he goes, and what he becomes, is up to the clubs and to him."], UiKit.NAME if _tall else UiKit.BODY)
		var make := _key("ForgeCreatePlayer", "Create a player", func(): _start("player", _default_spec()))
		box.buttons.add_child(make)
		return box
	box.words.add_child(_painted("ForgePlayerName", "%s %s" % [saved["first"], saved["last"]],
			"%s. %s" % [str(saved["first"]).left(1), saved["last"]]))
	var plays := str(STYLE_LABELS.get(str(saved.get("style", "")), _role_label(str(saved["role"]))))
	if str(saved.get("role2", "")) != "":
		plays += ", " + _role_label(str(saved["role2"])).to_lower()
	var facts := [["ForgeKeptPosition", "Position", plays], ["ForgeKeptHeight", "Height", "%d\u00a0cm" % int(saved["height_cm"])],
			["ForgeKeptFoot", "Foot", "Left" if str(saved.get("foot", "R")) == "L" else "Right"]]
	for side in [["strengths", "Strength", "Strengths"], ["weaknesses", "Weakness", "Weaknesses"]]:
		var has: Array = (saved.get(side[0], []) as Array).map(func(k): return str(TRAIT_LABELS.get(str(k), k)))
		if not has.is_empty():
			facts.append(["ForgeKept" + str(side[1]), side[1] if has.size() == 1 else side[2], ", ".join(PackedStringArray(has))])
	var dna := _dna_lines(saved.get("dna", []))
	if not dna.is_empty():
		facts.append(["ForgePlayerDNA", "DNA", dna])
	box.words.add_child(Parts.facts(facts, room, _tall))
	_bring(box, "Bring him into a career from New career.", "Bring him in from New career.")
	_keep_or_drop(box, "Player", "Edit", func(): _start("player", saved.duplicate(true)),
			func(): GameState.set_forge_player({}))
	return box


## Your club's locker, the same way.
func _club_locker(wall: float, room: float) -> Control:
	var saved := GameState.forge_club()
	var worn := _default_club() if saved.is_empty() else saved
	var cols := _club_colours(worn)
	var box := Parts.Locker.new(GuernseyCrest.make(cols[0], cols[1], cols[2], str(worn.get("design", "plain")),
			str(worn.get("code", "")), 200.0), wall, _edge())
	box.words.add_child(UiKit.section("Your club"))
	if saved.is_empty():
		_points(box.words, ["Make a club from a real football place: its name, its ground, its colours and its guernsey.",
				"It joins a new career as an extra club.",
				"It drafts its list in the League Draft like everyone else."], UiKit.NAME if _tall else UiKit.BODY)
		box.buttons.add_child(_key("ForgeCreateClub", "Create a club", func():
			_club_state = "VIC"
			_kit_touched = false
			_start("club", _default_club())))
		return box
	var name := str(saved.get("name", ""))
	box.words.add_child(_painted("ForgeClubTitle", name, name))
	var loc := ClubForge.location(str(saved.get("location", "")))
	var ground := str(saved.get("ground", "")) if str(saved.get("ground", "")) != "" else str(loc.get("ground", ""))
	var from := str(loc.get("place", ""))
	for state in STATES:
		if from != "" and str(state[0]) == str(loc.get("state", "")):
			from += ", " + str(state[1])
	var facts := [["ForgeKeptPlace", "From", from], ["ForgeKeptNickname", "Nickname", str(saved.get("short", ""))],
			["ForgeKeptCode", "Abbreviation", str(saved.get("code", ""))], ["ForgeKeptGround", "Home ground", ground]]
	box.words.add_child(Parts.facts(facts.filter(func(r): return r[2] != ""), room, _tall))
	_bring(box, "Bring it into a career from New career.", "Bring it in from New career.")
	_keep_or_drop(box, "Club", "Edit club", func():
		_club_state = str(loc.get("state", "VIC"))
		_kit_touched = true
		_start("club", saved.duplicate(true)), func(): GameState.set_forge_club({}))
	return box


## Where a saved one is brought into a career, at the foot of its locker's words; `shorter` where the
## whole of it doesn't fit on a line.
func _bring(box: Parts.Locker, words: String, shorter: String) -> void:
	var air := Control.new()
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	air.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.words.add_child(air)
	box.words.add_child(UiKit.fit_line(PackedStringArray([words, shorter]), UiKit.BODY if _tall else UiKit.SECONDARY))


## A saved one's two buttons: `edit` opens its form, Remove forgets it (`drop`).
func _keep_or_drop(box: Parts.Locker, what: String, words: String, edit: Callable, drop: Callable) -> void:
	box.buttons.add_child(_key("ForgeEdit" + what, words, edit))
	var gone := UiKit.text_action("Remove")
	gone.name = "ForgeRemove" + what
	gone.pressed.connect(func():
		drop.call()
		_build())
	box.buttons.add_child(gone)


## A locker's main button.
func _key(node_name: String, words: String, on_press: Callable) -> Button:
	var b := UiKit.btn(words, UiKit.NAME)
	b.name = node_name
	b.custom_minimum_size.y = 48
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(on_press)
	return b


## A name in the painted face on one line; `shorter` where the whole of it doesn't fit.
func _painted(node_name: String, words: String, shorter: String) -> Label:
	var l := UiKit.fit_line(PackedStringArray([words, shorter]), UiKit.SHEET_TITLE)
	l.name = node_name
	l.add_theme_font_override("font", UiKit.DISPLAY)
	return l


## Each of `lines` as a point.
func _points(box: Container, lines: Array, fs := UiKit.BODY) -> void:
	for words in lines:
		box.add_child(UiParts.point(UiKit.lbl(str(words), fs)))


## The guernsey a player of this `spec` stands in: the club's he followed with his number on it, or a
## prospect's training guernsey.
func _player_crest(spec: Dictionary) -> GuernseyCrest:
	var club := str(spec.get("fav_club", ""))
	var number := int(spec.get("number_pref", 0))
	var crest: GuernseyCrest
	if club != "":
		crest = UiKit.club_marker(club, 200.0) as GuernseyCrest
	else:
		var kit := PlayerPreview.PROSPECT_KIT
		crest = GuernseyCrest.make(kit["base"], kit["pattern"], kit["pattern2"], str(kit["design"]), "", 200.0)
	crest.code = str(number) if number > 0 else ""
	return crest


# ---------------------------------------------------------------------------
# A form: the wall, its pages and its foot
# ---------------------------------------------------------------------------
## Opens a form on what it makes.
func _start(form: String, made: Dictionary) -> void:
	if form == "player":
		_spec = made
		# A player saved before the Forge had DNA has none yet.
		if not _spec.get("dna") is Array:
			_spec["dna"] = []
		_dna_for = str(_spec["role"])
	else:
		_club = made
		_auto_code = ""
		_one_colour_each()
	_form = form
	_page = ""
	_brush = ""
	_build()


## The open form's pages in this window.
func _pages() -> Array:
	return (PAGES_TALL if _tall else PAGES)[_form]


## The first subject on the open page: "" when no form is open.
func _subject() -> String:
	if _steps.has(_page):
		for subject in _boxes:
			if (_steps[_page] as Node).is_ancestor_of(_boxes[subject]):
				return subject
	return ""


## Builds the open form, at the page that has `subject` (the first when it is "").
func _build_form(subject: String) -> void:
	_steps = {}
	_tabs = {}
	_boxes = {}
	_dress = {}
	_loose = {}
	_growers = {}
	_seen = 0
	_worn = ""
	var inset := ScreenLayout.safe_insets()
	var words := ["ForgePlayerPreviewName", "ForgePlayerPreviewLine"] if _form == "player" else ["ForgePreviewName", "ForgePreviewLine"]
	_bay = Parts.Bay.new().setup(_hero(), words[0], words[1], _wide)
	# A plain box, not a column: each page's first heading then has no rule over it.
	var body := BoxContainer.new()
	body.name = "ForgeBody"
	body.vertical = true
	for page in _pages():
		var step := UiKit.vbox(UiKit.Space.LOOSE)
		step.name = "ForgeStep_" + str(page[0])
		body.add_child(step)
		_steps[page[0]] = step
		for name in page[2]:
			var box := UiKit.vbox(UiKit.GAP)
			box.name = BOX[name]
			step.add_child(box)
			_boxes[name] = box
	_scroll = _page_scroll(body)
	var strip := _tab_strip()
	var foot := _build_foot()
	if _wide:
		_bay.custom_minimum_size.x = _wall_w() + inset.x
		var back := UiKit.top_bar("", true, Control.new(), handle_back)
		(back.get_child(1) as Control).hide()
		back.position = Vector2(UiKit.GAP + inset.x, UiKit.GAP + inset.y)
		_bay.add_child(back)
		var held := _pad(_scroll, 0, 0, -_lane(), 0)
		held.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var column := UiKit.vbox(UiKit.Space.LOOSE)
		if _room() == PAGE_W:
			column.custom_minimum_size.x = PAGE_W
			column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		for part in [strip, held, foot]:
			column.add_child(part)
		_rail = strip
		_low = foot
		var frame := _pad(column, UiKit.Space.SPREAD, UiKit.Space.LOOSE + inset.y, 0, UiKit.Space.COLUMN + inset.w)
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := UiKit.hbox(0)
		row.add_child(_bay)
		row.add_child(frame)
		_root.add_child(_pad(row, 0, 0, UiKit.Space.SPREAD + inset.z, 0))
	else:
		var bar := UiKit.top_bar("", true, strip, handle_back)
		(bar.get_child(1) as Control).hide()
		_rail = Parts.Rail.new()
		for side in [["left", UiKit.Space.TIGHT + inset.x], ["right", UiKit.GAP + inset.z], ["top", inset.y]]:
			_rail.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
		_rail.add_child(bar)
		var middle := _pad(_scroll, UiKit.Space.COLUMN + inset.x, UiKit.Space.PAD, UiKit.Space.COLUMN - _lane() + inset.z, 0)
		middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_low = _pad(foot, UiKit.Space.COLUMN + inset.x, UiKit.GAP, UiKit.Space.COLUMN + inset.z, UiKit.Space.PAD + inset.w)
		var page := UiKit.vbox(0)
		for part in [_rail, _bay, middle, _low]:
			page.add_child(part)
		_root.add_child(page)
	for name in _boxes:
		_fill(name)
	_refresh()
	_open(subject)


## How wide the wall is on a PC.
func _wall_w() -> float:
	return clampf(UiKit.view_width(self) * 0.55 - 178.0, 330.0, maxf(560.0, UiKit.view_height(self) * 0.75))


## How wide a page is, clear of its margins.
func _room() -> float:
	var inset := ScreenLayout.safe_insets()
	var all := UiKit.view_width(self) - inset.x - inset.z
	return minf(PAGE_W, all - _wall_w() - 2.0 * UiKit.Space.SPREAD) if _wide else all - 2.0 * UiKit.Space.COLUMN


## The tabs that turn the pages: across the whole bar on a phone, each its own width on a PC.
func _tab_strip() -> Control:
	var row := UiKit.hbox(0)
	for page in _pages():
		var t := UiKit.tab(str(page[1]), false)
		t.name = "ForgeTab_" + str(page[0])
		t.pressed.connect(_turn.bind(str(page[0])))
		row.add_child(t)
		_tabs[page[0]] = t
	var strip := UiKit.strip(row)
	if not _wide:
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return strip


## The foot: why it can't be saved yet, Save, and Next.
func _build_foot() -> Control:
	_problem = UiKit.lbl("", UiKit.BODY, UiKit.BAD)
	_problem.name = "ForgeProblem"
	_problem.hide()
	_say = UiKit.vbox(0)
	_say.add_child(_problem)
	_say.visible = _wide
	_save = UiKit.btn("", UiKit.NAME, true)
	_save.name = "ForgeSavePlayer" if _form == "player" else "ForgeSaveClub"
	_save.pressed.connect(_on_save)
	_next = UiKit.btn("", UiKit.NAME, true)
	_next.name = "ForgeNext"
	_next.pressed.connect(func(): _turn(str(_pages()[_place() + 1][0])))
	var foot := UiKit.vbox(UiKit.Space.CLOSE)
	UiParts.foot(foot, _say, [_save, _next], _wide)
	return foot


## The open page's place in the order.
func _place() -> int:
	return maxi(0, _steps.keys().find(_page))


## The page a subject is on, "" when it is on none.
func _page_of(subject: String) -> String:
	for page in _pages():
		if (page[2] as Array).has(subject):
			return str(page[0])
	return ""


## Turns to the page that has `subject`, the first when there is none.
func _open(subject: String) -> void:
	var id := _page_of(subject)
	_turn(id if id != "" else str(_pages()[0][0]))


## Turns to a page: it and its tab, the wall as that page needs it, and what the foot offers there.
func _turn(id: String) -> void:
	_page = id
	for page in _steps:
		(_steps[page] as Control).visible = page == id
	for page in _tabs:
		var t: Button = _tabs[page]
		UiKit.paint_tab(t, page == id)
		var face := t.get_theme_stylebox("normal") as StyleBoxFlat
		if not _wide:
			face.content_margin_left = UiKit.Space.SNUG
			face.content_margin_right = UiKit.Space.SNUG
		elif t.get_index() == 0:
			# The first tab's words stand at the page's own edge.
			face.content_margin_left = 0.0
	_scroll.scroll_vertical = 0
	_tell("")
	var on: Array = _pages()[_place()][2]
	_bay.brush = Color.html(_brush) if on.has("paint") and _brush != "" else Color.TRANSPARENT
	if _bay.hero is PlayerPreview:
		(_bay.hero as PlayerPreview).close = on.has("look")
	_refresh_foot()
	_refit()


## Fits the open page to the window again: in the dress that suits it when it is newly filled, else in
## the one it has.
func _refit() -> void:
	if _loose.has(_page):
		_dress_page(_page)
	else:
		_spend(_page)
	_fit_bay()
	_settle()


## Dresses a page for its window: the first dress it doesn't scroll in, the closest where it scrolls in
## all of them. It is measured at its fullest, so whatever is picked on it, its keys keep their size.
func _dress_page(id: String) -> void:
	for i in DRESS.size():
		if int(_dress.get(id, 0)) != i:
			_dress[id] = i
			for subject in _subjects(id):
				_fill(subject)
			_seen = 0
			_refresh()
		if _fullest(id) <= _page_h(WALL_FOR[i]):
			break
	_loose.erase(id)
	_spend(id)


## The subjects on a page.
func _subjects(id: String) -> Array:
	return _pages()[_steps.keys().find(id)][2]


## The dress of the page `subject` is on.
func _dress_of(subject: String) -> Dictionary:
	return DRESS[int(_dress.get(_page_of(subject), 0))]


## How tall a page may stand before it scrolls, a phone's wall standing `wall`.
func _page_h(wall: float) -> float:
	var inset := ScreenLayout.safe_insets()
	var beside := UiKit.Space.PAD + wall
	if _wide:
		beside = 3.0 * UiKit.Space.LOOSE + UiKit.Space.COLUMN + inset.y + inset.w
	return UiKit.view_height(self) - beside - _rail.get_combined_minimum_size().y - _low.get_combined_minimum_size().y


## How tall the page needs to stand with what is on it now, nothing on it grown.
func _height(id: String) -> float:
	var step: VBoxContainer = _steps[id]
	step.add_theme_constant_override("separation", UiKit.Space.LOOSE)
	for g in _growing(id):
		(g["give"] as Callable).call(0.0)
	step.size = Vector2(_room(), 0.0)
	Parts.lay_out(step)
	# Its place on the page is the page's to give back.
	(step.get_parent() as Container).queue_sort()
	return step.get_combined_minimum_size().y


## The most the page needs whatever is picked on it: the places of the state with the most of them, and
## the DNA of either of his positions.
func _fullest(id: String) -> float:
	var tall := 0.0
	if _subjects(id).has("home"):
		var here := _club_state
		_club_state = str(STATES[0][0])
		for state in STATES:
			if _places_in(str(state[0])).size() > _places_in(_club_state).size():
				_club_state = str(state[0])
		if _club_state != here:
			_fill_places()
			tall = _height(id)
			_club_state = here
			_fill_places()
	elif _subjects(id).has("dna") and str(_spec["role2"]) != "":
		var shown := _dna_for
		for role in [_spec["role"], _spec["role2"]]:
			_dna_for = str(role)
			_paint_dna()
			tall = maxf(tall, _height(id))
		_dna_for = shown
		_paint_dna()
	return maxf(tall, _height(id))


## Has the control called `node_name`, of the subject being filled in, stand taller where a PC's page has
## room left: it has `rows` rows, each gains `most` at the most, and `give` is told how much each gets.
## What takes the same `turn` grows by the same: pictures and paint first (0), then keys (1), then air (2).
func _grow(node_name: String, turn: int, rows: int, most: float, give: Callable) -> void:
	_growers[node_name] = {"on": _filling, "turn": turn, "rows": maxi(1, rows), "most": most, "give": give}
	give.call(0.0)


## What may grow on a page.
func _growing(id: String) -> Array:
	return _growers.values().filter(func(g): return _subjects(id).has(g["on"]))


## Gives what a PC's page has left to what is the better for it (_grow); the rest goes between its
## subjects. What a phone's page leaves is the wall's.
func _spend(id: String) -> void:
	if not _wide:
		return
	var left := _page_h(0.0) - _height(id)
	for turn in 3:
		var all := _growing(id).filter(func(g): return g["turn"] == turn)
		var rows := 0
		var most := INF
		for g in all:
			rows += int(g["rows"])
			most = minf(most, g["most"])
		if left <= 0.0 or rows == 0:
			continue
		var more := floorf(minf(most, left / rows))
		for g in all:
			(g["give"] as Callable).call(more)
		left -= more * rows
	var gaps := _subjects(id).size() - 1
	if gaps > 0 and left > 0.0:
		(_steps[id] as Control).add_theme_constant_override("separation",
				UiKit.Space.LOOSE + int(minf(UiKit.Space.LOOSE, left / gaps)))


## Fits the wall once more when the page has been laid out by the engine too, its height only sure then.
func _settle() -> void:
	for i in 2:
		await get_tree().process_frame
		_fit_bay()


## A phone's wall takes what its page leaves it, and is his name alone where that is too little for the
## words over and under him to leave him any size.
func _fit_bay() -> void:
	if not _steps.has(_page):
		return
	if not _wide:
		var room := _page_h(0.0) - (_steps[_page] as Control).get_combined_minimum_size().y
		_bay.slim = room < WALL_H[0] * minf(UiKit.text_scale, 1.2) and not SHOWN.has(_page)
		_bay.custom_minimum_size.y = _bay.slim_height() if _bay.slim else clampf(room, WALL_H[0], WALL_H[1])
	_bay.lay()


## Says why it can't be saved, or nothing.
func _tell(why: String) -> void:
	_problem.text = why
	if _problem.visible == (why != ""):
		return
	_problem.visible = why != ""
	_say.visible = _wide or why != ""
	_settle()


## Keeps the wall and the foot in step with what is being made, however it changed.
func _process(_delta: float) -> void:
	if _form != "":
		_refresh()


## Paints the wall again once what is being made has changed.
func _refresh() -> void:
	var made := (_spec if _form == "player" else _club).hash()
	if made == _seen:
		return
	_seen = made
	_tell("")
	if _form == "player":
		_show_player()
	else:
		_show_club()
	_refresh_foot()


## Next leads on through the pages. Save stands beside it once the thing can be saved; on the last page
## it stands alone, and says what is missing while something is.
func _refresh_foot() -> void:
	var missing := _missing()
	var last := _place() == _steps.size() - 1
	_next.visible = not last
	if not last:
		_next.text = "Next: %s" % str(_pages()[_place() + 1][1])
	_save.text = str(missing.get("words", "Save player" if _form == "player" else "Save club"))
	_save.visible = last or missing.is_empty()
	UiKit.style_button(_save, UiKit.NAME, last)


## What keeps it from being saved: the button's `words`, the `subject` that mends it and `why` in the
## game's own words. Empty when it can be saved.
func _missing() -> Dictionary:
	if _form == "player":
		var why := Prospects.forge_problem(_spec)
		if why == "":
			return {}
		if (_spec["weaknesses"] as Array).is_empty():
			return {"words": "Pick a weakness first", "subject": "traits", "why": why}
		if (_spec["dna"] as Array).is_empty():
			return {"words": "Pick a DNA first", "subject": "dna", "why": why}
		return {"words": "Name him first", "subject": "who", "why": why}
	var named := _club.duplicate()
	named.merge(SOUND_NAMES, true)
	var beyond := ClubForge.club_problem(named)
	if str(_club["location"]) == "":
		return {"words": "Choose a place first", "subject": "home", "why": beyond}
	var wrong := ClubForge.club_problem(_club)
	if wrong == "":
		return {}
	if wrong == beyond:
		return {"words": "Change a colour first", "subject": "paint", "why": wrong}
	var words := "Check the name first"
	if str(_club["name"]).strip_edges().length() < 2:
		words = "Name the club first"
	elif str(_club["short"]).strip_edges().length() < 2:
		words = "Give it a nickname first"
	return {"words": words, "subject": "names", "why": wrong}


## Saves it and goes back to the lockers; or turns to the page that mends what is missing, and says why.
func _on_save() -> void:
	var missing := _missing()
	if not missing.is_empty():
		_open(str(missing["subject"]))
		_tell(str(missing["why"]))
		return
	if _form == "player":
		GameState.set_forge_player(_spec)
	else:
		GameState.set_forge_club(_club)
	_form = ""
	_build()


## Starts filling in what is on a subject's box, in the dress its page wears.
func _wear_for(subject: String) -> void:
	_filling = subject
	_wear = _dress_of(subject)


## Fills a subject's box.
func _fill(subject: String) -> void:
	var box: VBoxContainer = _boxes[subject]
	_wear_for(subject)
	_loose[_page_of(subject)] = true
	for node_name in _growers.keys():
		if _growers[node_name]["on"] == subject:
			_growers.erase(node_name)
	UiKit.clear(box)
	match subject:
		"who": _fill_who(box)
		"where": _fill_where(box)
		"style": _fill_style(box)
		"traits": _fill_traits(box)
		"dna": _fill_dna(box)
		"look": _fill_look(box)
		"home": _fill_home(box)
		"names": _fill_names(box)
		"kit": _fill_kit(box)
		"paint": _fill_paint(box)


## How wide the widest of `words` is at `fs`.
static func _widest(words: Array, fs: int, face: Font) -> float:
	var out := 0.0
	for w in words:
		out = maxf(out, face.get_string_size(str(w), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x)
	return out


## The most columns, up to `most`, that `words` go in at `fs` (the dress's own when 0) with none of them
## broken, `beside` taken in each.
func _columns(words: Array, most: int, beside := 2.0 * UiKit.GAP, face: Font = UiKit.BOLD, fs := 0) -> int:
	var parts := []
	for w in words:
		parts.append_array(str(w).replace("-", "- ").split(" "))
	var widest := _widest(parts, fs if fs > 0 else int(_wear["words"]), face)
	while most > 1 and (_room() - (most - 1) * UiKit.Space.CLOSE) / most < widest + beside + 1.0:
		most -= 1
	return most


## Options to pick one of, in as many columns as their words allow.
func _choices(node_name: String, options: Array, current: String, most: int, on_pick: Callable) -> GridContainer:
	var grid := UiKit.choice_grid(node_name, options, current, _columns(options.map(func(o): return o[1]), most), on_pick)
	for b in grid.get_children():
		UiKit.set_font_size(b, _wear["words"])
		(b as Control).custom_minimum_size.y = _wear["key"]
	_grow_keys(node_name, ceili(options.size() / float(grid.columns)), grid.get_children())
	return grid


## Has `keys`, in `rows` rows, stand up to KEY_MOST where the page has room.
func _grow_keys(node_name: String, rows: int, keys: Array) -> void:
	_grow(node_name, 1, rows, KEY_MOST - _wear["key"], _stand.bind(keys, _wear["key"]))


## Makes each of `these` stand `least` tall and `more`.
func _stand(more: float, these: Array, least: float) -> void:
	for c in these:
		(c as Control).custom_minimum_size.y = least + more


## A field with its name over it.
func _labelled(words: String, field: Control) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.custom_minimum_size.x = 1.0
	v.add_child(UiKit.lbl(words, _wear["words"]))
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if field is LineEdit or field is OptionButton:
		field.custom_minimum_size.y = _wear["key"]
	v.add_child(field)
	return v


## A line of the form: what it sets at the left (`note` under it), its control at the right.
func _line(words: String, control: Control, note := "") -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UiKit.lbl(words, UiKit.BODY, UiKit.TEXT, true))
	if note != "":
		v.add_child(UiKit.lbl(note, _wear["words"]))
	h.add_child(v)
	control.size_flags_horizontal = Control.SIZE_SHRINK_END
	h.add_child(control)
	return h


## A subject's heading, with room at its right for what is still to do (_need): the row is as tall with
## it as without, so nothing moves under the thumb when it goes.
func _head_row(subject: String, words: String) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.custom_minimum_size.y = 36.0 * UiKit.text_scale
	var head := UiKit.section(words)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(head)
	_heads[subject] = h
	return h


## Puts what is still to do beside a subject's heading (a node called `node_name`), or takes it away.
func _need(subject: String, node_name: String, words: String, missing: bool) -> void:
	var row: HBoxContainer = _heads[subject]
	var old := row.get_node_or_null(node_name)
	if missing == (old != null):
		return
	if old != null:
		UiKit.drop(old)
		return
	var fs: int = _dress_of(subject)["words"] if _wide else UiKit.SECONDARY
	var l := UiKit.lbl(words, fs, UiKit.TEXT, true)
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# A PC says it on one line, a phone on two.
	l.custom_minimum_size.x = ceilf(_widest([words], fs, UiKit.BOLD)) + 1.0 if _wide else 122.0 * UiKit.text_scale
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)


## A position's name.
func _role_label(role: String) -> String:
	for r in ROLES:
		if str(r[0]) == role:
			return str(r[1])
	return role


## Each key with its label, the key itself when it has none.
func _pairs(keys: Array, labels: Dictionary) -> Array:
	var out := []
	for k in keys:
		out.append([k, labels.get(k, k)])
	return out


# ---------------------------------------------------------------------------
# Create a player
# ---------------------------------------------------------------------------
## A blank player: a midfielder, 184 cm, right foot, with a default look.
func _default_spec() -> Dictionary:
	return {"first": "", "last": "", "nickname": "", "role": "MID", "role2": "", "height_cm": 184,
			"style": "", "strengths": [], "weaknesses": [], "dna": [], "foot": "R", "number_pref": 0, "fav_club": "",
			"look": {"skin": 1, "hair": 1, "hair_style": "short_crop", "beard": "clean", "socks": "tall",
					"headband": false, "bandage": 0, "tattoos": []}}


## What stands against the wall: the guernsey you paint, or the player himself on the 3D footballer the
## oval draws, front on and from behind (PlayerPreview). A build without the 3D view (the itch builds
## leave it out until 3D 1.0) hangs his guernsey there.
func _hero() -> Control:
	if _form == "club":
		var crest := GuernseyCrest.make(Color.WHITE, Color.WHITE, Color.WHITE, "plain", "", 200.0)
		crest.name = "ForgePreview"
		_paintable(crest)
		return crest
	if not GameState.three_d_in_build():
		var worn := _player_crest(_spec)
		worn.name = "ForgePlayerGuernsey"
		return worn
	var man := PlayerPreview.new()
	man.name = "ForgePlayerPreview"
	man.spec = _spec
	return man


## His name on the board, and under him what he plays, how tall he is and the number he wants.
func _show_player() -> void:
	var full := ("%s %s" % [str(_spec.get("first", "")).strip_edges(), str(_spec.get("last", "")).strip_edges()]).strip_edges()
	var bits := PackedStringArray([STYLE_LABELS.get(str(_spec.get("style", "")), _role_label(str(_spec.get("role", "MID")))),
			"%d\u00a0cm" % int(_spec.get("height_cm", 184))])   # never "cm" alone on a line
	if int(_spec.get("number_pref", 0)) > 0:
		bits.append("No.\u00a0%d" % int(_spec["number_pref"]))   # never "No." alone at a line's end
	_bay.say(full if full != "" else "Your player", " · ".join(bits))
	var wears := "%s|%d" % [_spec.get("fav_club", ""), int(_spec.get("number_pref", 0))]
	if _bay.hero is GuernseyCrest and wears != _worn:
		_bay.hang(_hero())
	_worn = wears


## His name, his nickname, the club he followed and the number he would like.
func _fill_who(box: VBoxContainer) -> void:
	box.add_theme_constant_override("separation", _wear["gap"])
	if _tall:
		box.add_child(UiKit.section("Name"))
	var fields := [_spec_field("ForgeFirst", "first"), _spec_field("ForgeLast", "last"), _spec_field("ForgeNickname", "nickname"), _fav_club()]
	var names := UiKit.hbox(UiKit.Space.PAD)
	names.add_child(_labelled("First name", fields[0]))
	names.add_child(_labelled("Last name", fields[1]))
	box.add_child(names)
	var more: BoxContainer = UiKit.hbox(UiKit.Space.PAD) if _wide else UiKit.vbox(UiKit.GAP)
	more.add_child(_labelled("Nickname (optional)", fields[2]))
	more.add_child(_labelled("Favourite club growing up", fields[3]))
	box.add_child(more)
	_grow_keys("ForgeWho", 2, fields)
	box.add_child(_line("Preferred number", _stepper("ForgeNumber", "number_pref", "%d", [0, 99], "Any"), "If it's free"))
	_grow_air("ForgeWhoAir", box)


## Has what is in `box` stand up to ROOM further apart where the page has room.
func _grow_air(node_name: String, box: VBoxContainer) -> void:
	var gap: int = _wear["gap"]
	_grow(node_name, 2, box.get_child_count() - 1, UiKit.Space.ROOM, func(more: float):
		box.add_theme_constant_override("separation", gap + int(more)))


## A text field for one of his names.
func _spec_field(node_name: String, key: String) -> LineEdit:
	var f := UiKit.search_field(str(_spec.get(key, "")), "")
	f.name = node_name
	f.clear_button_enabled = false
	f.text_changed.connect(func(t): _spec[key] = t)
	return f


## FL-005: the club he followed as a kid. Flavour only; nothing reads it.
func _fav_club() -> OptionButton:
	var fav := UiKit.option()
	fav.name = "ForgeFavClub"
	UiKit.set_font_size(fav, _wear["words"])
	var codes := [""]
	fav.add_item("Not recorded")
	var named := []
	for code in TradeRequests.CLUB_STATES:
		if str(code) != "TAS":
			named.append([GameDB.club_name(str(code)), str(code)])
	named.sort()
	for n in named:
		fav.add_item(str(n[0]))
		codes.append(str(n[1]))
	fav.select(maxi(0, codes.find(str(_spec.get("fav_club", "")))))
	fav.item_selected.connect(func(i: int): _spec["fav_club"] = codes[i])
	return fav


## His position, and what it leaves open (_fill_rest).
func _fill_where(box: VBoxContainer) -> void:
	if _tall:
		box.add_child(UiKit.section("Position"))
	box.add_child(_choices("ForgeRole", ROLES, str(_spec["role"]), 4, func(k):
		_spec["role"] = k
		if str(_spec["role2"]) == k:
			_spec["role2"] = ""
		_spec["style"] = ""
		var band: Array = Prospects.CUSTOM_HEIGHT[k]
		_spec["height_cm"] = clampi(int(_spec["height_cm"]), int(band[0]), int(band[1]))
		_dna_for = k
		_drop_ruckwork()
		_drop_dna()
		_fill_rest()
		for subject in ["style", "traits", "dna"]:
			_fill(subject)
		_refit()))
	_rest = UiKit.vbox(UiKit.GAP)
	box.add_child(_rest)
	_fill_rest()


## A second position, his height in his position's band, and his foot.
func _fill_rest() -> void:
	_wear_for("where")
	UiKit.clear(_rest)
	var second := [["", "None"]]
	for r in ROLES:
		if str(r[0]) != str(_spec["role"]):
			second.append(r)
	_rest.add_child(UiKit.subhead("Second position"))
	_rest.add_child(_choices("ForgeRole2", second, str(_spec["role2"]), 4, func(k):
		_spec["role2"] = k
		_dna_for = str(_spec["role"])
		_drop_ruckwork()
		_drop_dna()
		_fill("traits")
		_fill("dna")))
	# 191 cm makes a key forward or key defender, whose DNA differ: crossing it redraws the DNA picks.
	_rest.add_child(_line("Height", _stepper("ForgeHeight", "height_cm", "%d cm", Prospects.CUSTOM_HEIGHT[str(_spec["role"])], "",
			func(before: int):
				var was := PlayerDNA.forge_choices(str(_spec["role"]), str(_spec["role2"]), float(before))
				if was != PlayerDNA.forge_choices(str(_spec["role"]), str(_spec["role2"]), float(_spec["height_cm"])):
					_drop_dna()
					_fill("dna"))))
	var foot := _choices("ForgeFoot", [["R", "Right"], ["L", "Left"]], str(_spec["foot"]), 2, func(k): _spec["foot"] = k)
	foot.custom_minimum_size.x = 176.0
	_rest.add_child(_line("Dominant foot", foot))


## − value + for a number in [lo, hi]; `zero_label` names 0 when 0 means "none".
## `changed` (optional) is called with the value before each step.
func _stepper(node_name: String, key: String, fmt: String, band: Array, zero_label := "", changed := Callable()) -> Control:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = node_name
	var value := UiKit.line("", UiKit.NAME, UiKit.TEXT, true)
	value.name = node_name + "Value"
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.custom_minimum_size.x = 68.0 * UiKit.text_scale
	var ends := {}
	var show := func():
		var v := int(_spec[key])
		value.text = zero_label if v == 0 and zero_label != "" else fmt % v
		for d in ends:
			(ends[d] as Button).disabled = v == int(band[0 if d < 0 else 1])
	for d in [-1, 1]:
		var b := UiKit.btn("−" if d < 0 else "+", UiKit.HEADING)
		b.name = node_name + ("Down" if d < 0 else "Up")
		b.custom_minimum_size = Vector2(maxf(48.0, _wear["key"]), _wear["key"])
		b.pressed.connect(func():
			var before := int(_spec[key])
			_spec[key] = clampi(before + d, int(band[0]), int(band[1]))
			show.call()
			if changed.is_valid():
				changed.call(before))
		ends[d] = b
		h.add_child(b)
		if d < 0:
			h.add_child(value)
	_grow_keys(node_name, 1, ends.values())
	show.call()
	return h


## His play style, one of his position's or none.
func _fill_style(box: VBoxContainer) -> void:
	box.add_child(UiKit.section("Play style"))
	var styles := [["", "None"]]
	for k in Prospects.CUSTOM_STYLES[str(_spec["role"])]:
		styles.append([k, STYLE_LABELS[k]])
	box.add_child(_choices("ForgeStyle", styles, str(_spec["style"]), styles.size() if _wide else 3,
			func(k): _spec["style"] = k))


## Each trait on a line of its own, with a key to make it a strength and one to make it a weakness.
## Ruckwork is only there for a man who plays in the ruck.
func _fill_traits(box: VBoxContainer) -> void:
	_keys = {}
	box.add_child(_head_row("traits", "Strengths and weaknesses"))
	box.add_child(UiKit.lbl("Up to two strengths. One weakness, and a second if you like.", _wear["words"]))
	var list := GridContainer.new()
	list.columns = 2 if _wide else 1
	var gap := UiKit.Space.GUTTER if _tall else UiKit.Space.COLUMN
	list.add_theme_constant_override("h_separation", gap)
	box.add_child(list)
	# The biggest type that keeps the longest name beside its two keys.
	var across := (_room() - (list.columns - 1) * gap) / list.columns - 2.0 * UiKit.Space.CLOSE
	var called := UiKit.NAME
	var said := UiKit.BODY
	var wide := 0.0
	for t in [[UiKit.NAME, UiKit.BODY], [UiKit.BODY, UiKit.BODY], [UiKit.BODY, UiKit.CHOICE]]:
		called = t[0]
		said = t[1]
		var least := _widest(["Strength", "Weakness"], said, UiKit.BOLD) + 2.0 * UiKit.GAP
		wide = clampf(floorf((across - _widest(TRAIT_LABELS.values(), called, UiKit.FONT) - 1.0) / 2.0), least, 96.0 * UiKit.text_scale)
		if wide > least:
			break
	for k in Prospects.CUSTOM_TRAITS:
		if k == "ruckwork" and str(_spec["role"]) != "RUCK" and str(_spec["role2"]) != "RUCK":
			continue
		var h := UiKit.hbox(UiKit.Space.CLOSE)
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var what := UiKit.lbl(TRAIT_LABELS[k], called)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(what)
		for side in [["strengths", "Strength"], ["weaknesses", "Weakness"]]:
			var b := UiKit.btn(str(side[1]), said)
			b.name = "Forge%s_%s" % [side[1], k]
			b.custom_minimum_size = Vector2(wide, _wear["key"])
			b.pressed.connect(_pick_trait.bind(str(side[0]), str(k)))
			h.add_child(b)
			_keys["%s|%s" % [side[0], k]] = b
		list.add_child(h)
	var rows := ceili(list.get_child_count() / float(list.columns))
	_grow_keys("ForgeTraitKeys", rows, _keys.values())
	_grow("ForgeTraitAir", 2, rows, UiKit.GAP, func(more: float):
		list.add_theme_constant_override("v_separation", UiKit.Space.CLOSE + int(more)))
	_paint_traits()


## Makes a trait a strength or a weakness, or takes it back: never more than two a side, never one that
## is already picked on the other side.
func _pick_trait(side: String, k: String) -> void:
	var mine: Array = _spec[side]
	if mine.has(k):
		mine.erase(k)
	elif mine.size() < 2 and not (_spec["weaknesses" if side == "strengths" else "strengths"] as Array).has(k):
		mine.append(k)
	_paint_traits()
	_refresh()


## Paints every trait's keys as he is now, and asks for a weakness while he has none.
func _paint_traits() -> void:
	_need("traits", "ForgeNeedWeakness", "Pick one weakness to save him.", (_spec["weaknesses"] as Array).is_empty())
	for at in _keys:
		var side := str(at).get_slice("|", 0)
		var k := str(at).get_slice("|", 1)
		var mine: Array = _spec[side]
		var other: Array = _spec["weaknesses" if side == "strengths" else "strengths"]
		Parts.paint_side(_keys[at], mine.has(k), UiKit.GOOD if side == "strengths" else UiKit.BAD,
				mine.has(k) or (mine.size() < 2 and not other.has(k)))


## Ruckwork belongs to a ruck: once neither position is RUCK its toggle is
## hidden, so a pick of it is dropped rather than left counting unseen.
func _drop_ruckwork() -> void:
	if str(_spec["role"]) == "RUCK" or str(_spec["role2"]) == "RUCK":
		return
	for key in ["strengths", "weaknesses"]:
		(_spec[key] as Array).erase("ruckwork")


## Drops any Football DNA his positions and height no longer allow (PlayerDNA.forge_choices).
func _drop_dna() -> void:
	var can := PlayerDNA.forge_choices(str(_spec["role"]), str(_spec["role2"]), float(_spec["height_cm"]))
	var keep: Array = []
	for d in _spec.get("dna", []):
		if can.has(str(d)):
			keep.append(str(d))
	_spec["dna"] = keep


## Football DNA (director, 21 Dec 2026: "He picks up to 4, dormant", "He must pick one", Tagger pickable): a
## card per DNA his positions can hold. Each says what the DNA makes him do (the director's own words,
## PlayerDNA.WORDS) and the rating its tier would boost (PlayerDNA.BOOSTS); the points above them say what every
## pick costs, how it starts and what it grows to (his ladder +2 Bronze to +10 Legend). Never which is better.
## With two positions the cards show for one of them at a time. Where a row takes two cards, the last of an
## odd number has it to itself.
func _fill_dna(box: VBoxContainer) -> void:
	_dna_cards = {}
	var head := _head_row("dna", "Football DNA")
	_count = UiKit.line("", _wear["words"], UiKit.TEXT, true)
	_count.name = "ForgeDNACount"
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count)
	box.add_child(head)
	_points(box, ["Pick one to four. Each fills one of his four DNA places, and he tries it more often."] if _wide
			else ["Pick one to four. He tries each one more often.", "Each pick fills one of his four DNA places."])
	_points(box, ["Every pick starts dormant: no boost yet. Once active: +2\u00a0Bronze to +10\u00a0Legend."])
	var tall := float(_spec["height_cm"])
	var first := PlayerDNA.forge_choices(str(_spec["role"]), "", tall)
	var second := str(_spec["role2"])
	if second != "":
		_dna_tabs(box, head, second)
	var list := UiKit.vbox(UiKit.Space.CLOSE)
	list.name = "ForgeDNAList"
	box.add_child(list)
	var pair: HBoxContainer = null
	for d in PlayerDNA.forge_choices(str(_spec["role"]), second, tall):
		var role := str(_spec["role"]) if first.has(d) else second
		if pair == null or pair.get_child_count() == (_wear["cards"] if _wide else 1) or pair.get_meta("role") != role:
			pair = UiKit.hbox(UiKit.GAP)
			pair.set_meta("role", role)
			list.add_child(pair)
		var row := UiKit.vbox(0)
		row.name = "ForgeDNARow_" + str(d).replace(" ", "")
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.custom_minimum_size.x = 1.0
		row.set_meta("role", role)
		var card := Parts.Card.new()
		card.name = "ForgeDNA_" + str(d).replace(" ", "")
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.pressed.connect(_pick_dna.bind(str(d)))
		var called := UiKit.lbl(str(d), _wear["name"], UiKit.TEXT, true)
		called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.hold(called)
		var does := UiKit.lbl(str((PlayerDNA.WORDS[d] as Array)[0]), UiKit.BODY if _tall else int(_wear["words"]))
		does.name = row.name + "_Does"
		card.hold(does, true)
		var boost := UiKit.lbl("Boosts %s" % _and_list(PlayerDNA.BOOSTS[d]), _wear["words"], UiKit.GOOD, true)
		if d == "Tagger":
			# The one DNA that works on an opponent (docs/DNA.md, "The Tagger": "Your ladder, flipped").
			boost.text += ". Takes as much off his man's skills"
		boost.name = row.name + "_Boost"
		card.hold(boost, true)
		row.add_child(card)
		pair.add_child(row)
		_dna_cards[d] = card
	_paint_dna()
	_grow_dna()


## The two positions whose DNA can show: beside the page's heading where a PC's row has the room for them
## and for what is still to do, else on a row of their own.
func _dna_tabs(box: VBoxContainer, head: HBoxContainer, second: String) -> void:
	var ways := [_role_label(str(_spec["role"])), _role_label(second)]
	var tabs := UiKit.segmented("ForgeDNAFor", [[_spec["role"], ways[0]], [second, ways[1]]], _dna_for, func(k):
		_dna_for = k
		_paint_dna()
		_grow_dna()
		_refit())
	var called := head.get_child(0) as Label
	# Not yet on the page the tabs can't say how wide they are: their words and the air beside each.
	var both := _widest([ways[0]], UiKit.BODY, UiKit.BOLD) + _widest([ways[1]], UiKit.BODY, UiKit.BOLD) + 4.0 * UiKit.Space.ROOM
	var across := _widest([called.text], UiKit.SECTION_HEAD, UiKit.DISPLAY) + both \
			+ _widest([NEED_DNA], _wear["words"], UiKit.BOLD) + 2.0 * UiKit.Space.COLUMN + UiKit.GAP
	if not _wide or across > _room():
		box.add_child(tabs)
		return
	called.autowrap_mode = TextServer.AUTOWRAP_OFF
	called.size_flags_horizontal = Control.SIZE_FILL
	tabs.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	head.add_theme_constant_override("separation", UiKit.Space.COLUMN)
	head.add_child(tabs)
	head.move_child(tabs, 1)


## Picks a DNA, or lets it go: four at most.
func _pick_dna(d: String) -> void:
	var mine: Array = _spec["dna"]
	if mine.has(d):
		mine.erase(d)
	elif mine.size() < PlayerDNA.MOST:
		mine.append(d)
	_paint_dna()
	_refresh()


## Paints every DNA's card as he is now, with how many he has, or the ask for one: with four picked the
## rest wait until one comes off.
func _paint_dna() -> void:
	var mine: Array = _spec["dna"]
	_need("dna", "ForgeNeedDNA", NEED_DNA, mine.is_empty())
	_count.text = "%d of %d picked" % [mine.size(), PlayerDNA.MOST]
	_count.visible = not mine.is_empty()
	for d in _dna_cards:
		var card: Parts.Card = _dna_cards[d]
		card.paint(mine.has(d), mine.has(d) or mine.size() < PlayerDNA.MOST)
		var row := card.get_parent() as Control
		row.visible = str(_spec["role2"]) == "" or str(row.get_meta("role")) == _dna_for
		(row.get_parent() as Control).visible = row.visible


## Has the DNA cards on show stand taller where the page has room.
func _grow_dna() -> void:
	_filling = "dna"
	var pairs := (_boxes["dna"] as Node).get_node("ForgeDNAList").get_children()
	_grow("ForgeDNAList", 0, pairs.filter(func(pair): return pair.visible).size(), 28.0,
			func(more: float):
				for card in _dna_cards.values():
					(card as Parts.Card).inset(UiKit.Space.PAD, UiKit.Space.PAD, UiKit.Space.CLOSE + int(more / 2.0)))


## "Kicking, Handballing and Vision".
static func _and_list(words: Array) -> String:
	if words.size() <= 1:
		return "".join(words)
	return "%s and %s" % [", ".join(words.slice(0, words.size() - 1)), words[-1]]


## His picked Football DNA as his locker lists it: "Contested Bull, dormant", "Engine, dormant"; empty for none.
static func _dna_lines(names: Variant) -> Array:
	return PlayerDNA.forge_dna(names).map(func(d): return PlayerDNA.label(d)) if names is Array else []


## His skin, his hair's colour and its cut.
func _fill_look(box: VBoxContainer) -> void:
	_look_swatches = {}
	var look: Dictionary = _spec["look"]
	# A cut folded into its twin (Appearance.HAIR_RETIRED) shows as that twin.
	look["hair_style"] = Appearance.HAIR_RETIRED.get(str(look["hair_style"]), look["hair_style"])
	box.add_child(_swatches("Skin tone", "ForgeSkin", Appearance.SKIN, "skin"))
	box.add_child(_swatches("Hair colour", "ForgeHairColour", Appearance.HAIR, "hair"))
	box.add_child(UiKit.subhead("Hair"))
	box.add_child(_choices("ForgeHair", _pairs(Appearance.HAIR_STYLES, HAIR_LABELS), str(look["hair_style"]), 5 if _wide else 4,
			func(k): look["hair_style"] = k))
	_grow("ForgeSwatches", 0, _look_swatches.size(), SWATCH_MOST - _wear["key"], _stand.bind(
			_look_swatches.values().reduce(func(all, some): return all + some, []), _wear["key"]))
	if SHOW_UNDRAWN_LOOKS:
		_undrawn_looks(box, look)


## Facial hair, socks, headband, bandaging and tattoos come back to the form once
## the figures draw them: a control that changes nothing reads as broken
## (director's bug report, 2026-10-09). Saved looks keep their values.
func _undrawn_looks(box: VBoxContainer, look: Dictionary) -> void:
	box.add_child(UiKit.subhead("Facial hair"))
	box.add_child(_choices("ForgeBeard", _pairs(Appearance.BEARDS, BEARD_LABELS), str(look["beard"]), 4,
			func(k): look["beard"] = k))
	box.add_child(UiKit.subhead("Socks"))
	box.add_child(_choices("ForgeSocks", [["tall", "Tall"], ["short", "Short"]], str(look["socks"]), 2,
			func(k): look["socks"] = k))
	box.add_child(UiKit.subhead("Headband"))
	box.add_child(_choices("ForgeHeadband", [["off", "Off"], ["on", "On"]], "on" if bool(look["headband"]) else "off", 2,
			func(k): look["headband"] = k == "on"))
	# No freckles or scars: the director's call, unnecessary detail.
	box.add_child(UiKit.subhead("Bandaging"))
	box.add_child(_choices("Forge_bandage", LEVEL_LABELS, str(int(look.get("bandage", 0))), 3,
			func(k): look["bandage"] = int(k)))
	box.add_child(UiKit.subhead("Tattoos"))
	var ink := "0" if (look["tattoos"] as Array).is_empty() else ("1" if (look["tattoos"] as Array).size() == 1 else "2")
	box.add_child(_choices("ForgeTattoos", LEVEL_LABELS, ink, 3, func(k):
		var n := {"0": 0, "1": 1, "2": 3}[k] as int
		var tats := []
		for i in n:
			tats.append({"place": Appearance.TATTOO_PLACES[i * 2 % Appearance.TATTOO_PLACES.size()], "design": "design_%d" % (i + 1)})
		look["tattoos"] = tats))


## A colour of his look: its name, and a swatch of each to pick from.
func _swatches(words: String, node_name: String, colours: Array, key: String) -> Control:
	var look: Dictionary = _spec["look"]
	var chips := UiKit.hbox(UiKit.Space.CLOSE)
	chips.name = node_name
	_look_swatches[key] = []
	for i in colours.size():
		var b := Parts.Swatch.new(colours[i])
		b.name = "%s_%d" % [node_name, i]
		b.custom_minimum_size.y = _wear["key"]
		b.on = int(look.get(key, 0)) == i
		b.pressed.connect(func():
			look[key] = i
			for j in colours.size():
				(_look_swatches[key][j] as Parts.Swatch).on = j == i)
		chips.add_child(b)
		(_look_swatches[key] as Array).append(b)
	return _labelled(words, chips)


# ---------------------------------------------------------------------------
# Create a club
# ---------------------------------------------------------------------------
## A blank club in navy, white and gold, plain design.
func _default_club() -> Dictionary:
	return {"name": "", "short": "", "code": "", "location": "", "ground": "",
			"primary": ClubForge.palette_hex("navy"), "secondary": ClubForge.palette_hex("white"),
			"accent": ClubForge.palette_hex("gold"), "design": "plain", "kit": "p/s/a"}


## The club on the wall: its name on a board in its own colours, its guernsey, and its nickname,
## abbreviation and ground under it.
func _show_club() -> void:
	var cols := _kit_colours()
	var design := str(_club["design"])
	var crest := _bay.hero as GuernseyCrest
	crest.code = str(_club["code"]).strip_edges()
	crest.queue_redraw()
	var name := str(_club["name"]).strip_edges()
	var bits := PackedStringArray()
	for key in ["short", "code", "ground"]:
		var v := str(_club.get(key, "")).strip_edges()
		if v != "":
			bits.append(v)
	_bay.say(name if name != "" else "Your club", " · ".join(bits) if not bits.is_empty() else "Choose a place to start")
	var wears := "%s|%s" % [cols, design]
	if wears == _worn:
		return
	_worn = wears
	for c in [crest] + _designs.values().map(func(d): return d[1].crest):
		c.primary = cols[0]
		c.secondary = cols[1]
		c.accent = cols[2]
		c.queue_redraw()
	crest.design = design
	_bay.paint(cols[0], cols[2])
	for d in _designs:
		(_designs[d][0] as Parts.Card).paint(d == design)
	_dress_parts()


## The guernsey's colours in the order the crest draws them: the guernsey,
## its pattern, the trim.
func _kit_colours() -> Array:
	var kit := str(_club["kit"]).split("/")
	var by := {"p": _club["primary"], "s": _club["secondary"], "a": _club["accent"]}
	var out := []
	for i in range(3):
		var t := str(kit[i]) if i < kit.size() else "psa"[i]
		out.append(Color.from_string(str(by.get(t, "#FFFFFF")), Color.WHITE))
	return out


## The paint flow keeps the club's colours in guernsey order - main,
## pattern, trim - so painting a part is painting one colour.
func _one_colour_each() -> void:
	var cols := _kit_colours()
	_club["primary"] = "#" + (cols[0] as Color).to_html(false).to_upper()
	_club["secondary"] = "#" + (cols[1] as Color).to_html(false).to_upper()
	_club["accent"] = "#" + (cols[2] as Color).to_html(false).to_upper()
	_club["kit"] = "p/s/a"


## Where it is from: the state, then a place in it, each in the colours its football wears.
func _fill_home(box: VBoxContainer) -> void:
	_places = {}
	if _tall:
		box.add_child(UiKit.section("Home"))
	# In one row where all of them fit it, else in rows of four.
	var most := STATES.size() if _wide and _columns(STATES.map(func(s): return s[1]), STATES.size()) == STATES.size() else 4
	box.add_child(_choices("ForgeState", STATES, _club_state, most, func(k):
		_club_state = k
		_fill_places()
		_refit()))
	box.add_child(UiKit.subhead("Choose a place"))
	var places := GridContainer.new()
	places.name = "ForgePlaces"
	places.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	places.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	box.add_child(places)
	_fill_places()


## The places a club can come from in a state.
func _places_in(state: String) -> Array:
	return ClubForge.locations().filter(func(loc): return str(loc.get("state", "")) == state)


## The places of the state picked.
func _fill_places() -> void:
	_wear_for("home")
	var grid := (_boxes["home"] as Node).get_node("ForgePlaces") as GridContainer
	UiKit.clear(grid)
	_places = {}
	var tall := 32.0 if _wear["words"] == UiKit.BODY else 24.0
	var key: float = _wear["key"]
	var here := _places_in(_club_state)
	grid.columns = _columns(here.map(func(loc): return loc["place"]), 4 if _wide else 3,
			2.0 * UiKit.Space.CLOSE + UiKit.Space.TIGHT + 0.73 * tall, UiKit.FONT)
	for loc in here:
		var id := str(loc["id"])
		var worn := ClubForge.preset(loc)
		# A place the library knows no colours for hangs a plain grey one.
		var cols := _club_colours(worn) if not worn.is_empty() else [Color("8c9099"), Color("6b7079"), Color("6b7079")]
		var card := Parts.place(str(loc["place"]), Parts.Hung.new(GuernseyCrest.make(cols[0], cols[1], cols[2],
				str(worn.get("design", "plain")), "", 24.0), tall), _wear["words"])
		card.name = "ForgePlace_" + id
		card.pressed.connect(_pick_place.bind(id))
		grid.add_child(card)
		_places[id] = card
	_grow("ForgePlaces", 0, ceili(here.size() / float(grid.columns)), SWATCH_MOST - key, func(more: float):
		for card in _places.values():
			# `least` grows with the text: these stand as tall as the keys over them.
			(card as Parts.Card).least = (key + more) / UiKit.text_scale)
	_paint_places()


## Marks the place picked.
func _paint_places() -> void:
	for id in _places:
		(_places[id] as Parts.Card).paint(id == str(_club["location"]))


## A place fills in what the coach hasn't made his own: the name (while it is
## still the last place's), the abbreviation (while it is still the one we
## suggested), the ground, and - until a colour or design is picked - the
## place's traditional colours and pattern from the library.
func _pick_place(id: String) -> void:
	var before := ClubForge.location(str(_club["location"]))
	var loc := ClubForge.location(id)
	var name := str(_club["name"]).strip_edges()
	if name == "" or name == str(before.get("place", "")):
		_club["name"] = str(loc.get("place", ""))
	var code := str(_club["code"]).strip_edges()
	if code == "" or code == _auto_code:
		_auto_code = _suggest_code(str(loc.get("place", "")))
		_club["code"] = _auto_code
	_club["location"] = id
	_club["ground"] = str(loc.get("ground", ""))
	if not _kit_touched:
		_club.merge(ClubForge.preset(loc), true)
		_one_colour_each()
	_paint_places()
	_name_field.text = str(_club["name"])
	_code_field.text = str(_club["code"])
	_fill_ground()
	_refresh()


## Initials for a place of two or more words (Port Melbourne: PM), else its
## first three letters (Norwood: NOR).
func _suggest_code(place: String) -> String:
	var words := place.replace("-", " ").split(" ", false)
	var out := ""
	if words.size() >= 2:
		for w in words:
			out += w.left(1)
	else:
		out = place.left(3)
	return out.to_upper().left(4)


## What it is called, and where it plays.
func _fill_names(box: VBoxContainer) -> void:
	box.add_theme_constant_override("separation", _wear["gap"])
	if _tall:
		box.add_child(UiKit.section("Name"))
	_name_field = _club_field("ForgeClubName", "name", "", ClubForge.NAME_MAX)
	_code_field = _club_field("ForgeClubCode", "code", "Like SYD", 4)
	var short_field := _club_field("ForgeClubNickname", "short", "Like the Swans", ClubForge.SHORT_MAX)
	var called := _labelled("Club name", _name_field)
	var others := UiKit.hbox(UiKit.Space.PAD)
	others.add_child(_labelled("Nickname", short_field))
	others.add_child(_labelled("Abbreviation", _code_field))
	if _tall:
		others.add_child(called)
		others.move_child(called, 0)
	else:
		box.add_child(called)
	box.add_child(others)
	_grow_keys("ForgeNames", 1 if _tall else 2, [_name_field, short_field, _code_field])
	_ground = UiKit.vbox(UiKit.Space.THIN)
	# As tall with no place picked, or one ground, as where a place has two to choose from.
	_grow("ForgeNamesGround", 1, 1, KEY_MOST - _wear["key"], _stand.bind([_ground],
			ceilf(UiKit.FONT.get_height(UiKit.px(_wear["words"]))) + UiKit.Space.THIN + _wear["key"]))
	box.add_child(_ground)
	_fill_ground()
	_grow_air("ForgeNamesAir", box)


## The place's ground, or a choice where it has more than one; nothing before a place is picked.
func _fill_ground() -> void:
	_wear_for("names")
	UiKit.clear(_ground)
	var here := ClubForge.location(str(_club["location"]))
	if here.is_empty():
		return
	_ground.add_child(UiKit.lbl("Home ground", _wear["words"]))
	var grounds := ClubForge.grounds(here)
	if grounds.size() < 2:
		var only := UiKit.lbl(str(grounds[0]), UiKit.NAME, UiKit.TEXT, true)
		only.name = "ForgeGround"
		_ground.add_child(only)
		return
	_ground.add_child(_choices("ForgeGround", range(grounds.size()).map(func(i): return [str(i), str(grounds[i])]),
			str(maxi(0, grounds.find(str(_club["ground"])))), 2, func(k): _club["ground"] = grounds[int(k)]))


## A text field for one club key, capitals for the abbreviation.
func _club_field(node_name: String, key: String, placeholder: String, longest: int) -> LineEdit:
	var f := UiKit.search_field(str(_club[key]), placeholder)
	f.name = node_name
	f.clear_button_enabled = false
	f.max_length = longest
	f.text_changed.connect(func(t: String):
		if key == "code":
			var up := t.to_upper()
			if up != t:
				f.text = up
				f.caret_column = up.length()
			t = up
		_club[key] = t)
	return f


## The designs, each shown as the guernsey itself in the club's colours.
func _fill_kit(box: VBoxContainer) -> void:
	_designs = {}
	if _tall:
		box.add_child(UiKit.section("Guernsey"))
	var grid := GridContainer.new()
	grid.name = "ForgeDesign"
	grid.columns = _columns(DESIGN_LABELS.values(), 6 if _wide else 4, 2.0 * UiKit.Space.TIGHT, UiKit.FONT)
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	box.add_child(grid)
	const TALL_CREST := 66.0
	for d in ClubForge.DESIGNS:
		var hung := Parts.Hung.new(GuernseyCrest.make(Color.WHITE, Color.WHITE, Color.WHITE, str(d), "", 72.0), TALL_CREST)
		var card := Parts.design(str(DESIGN_LABELS.get(d, d)), hung, _wear["words"])
		card.name = "ForgeDesign_" + str(d)
		card.pressed.connect(func():
			_club["design"] = str(d)
			_kit_touched = true
			_refresh())
		grid.add_child(card)
		_designs[str(d)] = [card, hung]
	# No wider than its card.
	var across := (_room() - (grid.columns - 1) * UiKit.Space.CLOSE) / grid.columns - 2.0 * UiKit.Space.TIGHT
	_grow("ForgeDesign", 0, ceili(_designs.size() / float(grid.columns)), maxf(0.0, across * 0.91 / 0.66 - TALL_CREST),
			func(more: float):
				for d in _designs.values():
					(d[1] as Parts.Hung).stand(TALL_CREST + more))
	_worn = ""


## The palette (the colour you paint with has the ring), what to do with it, and what each part of the
## guernsey wears, each also a place to paint.
func _fill_paint(box: VBoxContainer) -> void:
	_palette = {}
	if _tall:
		box.add_child(UiKit.section("Colours"))
	var grid := GridContainer.new()
	grid.name = "ForgePalette"
	grid.columns = clampi(int((_room() + UiKit.Space.CLOSE) / (44.0 + UiKit.Space.CLOSE)), 4, 9)
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	for c in ClubForge.PALETTE:
		var hex := str(c[2])
		var b := Parts.Swatch.new(Color.html(hex))
		b.name = "ForgeColour_" + str(c[0])
		b.custom_minimum_size.y = _wear["key"]
		b.tooltip_text = str(c[1])
		b.pressed.connect(_pick_colour.bind(hex))
		grid.add_child(b)
		_palette[hex.to_lower()] = b
	_grow("ForgePalette", 1, ceili(_palette.size() / float(grid.columns)), SWATCH_MOST - _wear["key"],
			_stand.bind(_palette.values(), _wear["key"]))
	box.add_child(grid)
	_brush_line = UiKit.lbl("")
	_brush_line.name = "ForgeBrush"
	box.add_child(_brush_line)
	_part_grid = GridContainer.new()
	_part_grid.name = "ForgeParts"
	_part_grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	_part_grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	box.add_child(_part_grid)
	_parts = {}
	for part in PART_KEY:
		var card := Parts.Part.new(PART_LABEL[part])
		card.name = "ForgePart_" + str(part)
		card.pressed.connect(_paint_part.bind(str(part)))
		_part_grid.add_child(card)
		_parts[part] = card
	_worn = ""
	_pick_colour(_brush)


## Takes a colour in hand ("" for none).
func _pick_colour(hex: String) -> void:
	_brush = hex
	for h in _palette:
		(_palette[h] as Parts.Swatch).on = h == hex.to_lower()
	_brush_line.text = "Pick a colour, then tap the part of the guernsey to colour it." if hex == "" \
			else "Painting with %s: tap the part of the guernsey to colour it." % _colour_name(hex, "")
	if hex != "":
		_bay.brush = Color.html(hex)
		_tell("")


## Shows what each part of the guernsey wears now; a plain one has no pattern. Their words are set as big
## as leaves all of them in one row.
func _dress_parts() -> void:
	(_parts["pattern"] as Control).visible = str(_club["design"]) != "plain"
	var shown := _parts.keys().filter(func(part): return _parts[part].visible)
	var beside := 14.0 + UiKit.GAP + UiKit.Space.ROOM
	var fs := UiKit.BODY
	var whole := shown.map(func(part): return str(PART_LABEL[part]).replace(" ", "\u00a0"))
	if _columns(whole, shown.size(), beside, UiKit.FONT, fs) < shown.size():
		fs = UiKit.SECONDARY
	_part_grid.columns = _columns(shown.map(func(part): return PART_LABEL[part]), shown.size(), beside, UiKit.FONT, fs)
	for part in _parts:
		(_parts[part] as Parts.Part).letter(fs)
		var worn := str(_club[PART_KEY[part]])
		(_parts[part] as Parts.Part).wear(_colour_name(worn, "Colour"), Color.from_string(worn, Color.WHITE))


## A guernsey you paint: the part under the pointer is outlined; a tap paints it with the colour in
## hand. On a page without the paints a tap brings them out.
func _paintable(c: GuernseyCrest) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var paints := func() -> bool: return (_pages()[_place()][2] as Array).has("paint")
	var light := func(part: String) -> void:
		if part != c.highlight:
			c.highlight = part
			c.queue_redraw()
	c.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseMotion:
			var part := c.part_at((ev as InputEventMouseMotion).position)
			light.call("" if not paints.call() or (part == "pattern" and str(_club["design"]) == "plain") else part)
		elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed \
				and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var part := c.part_at((ev as InputEventMouseButton).position)
			if part == "":
				return
			c.accept_event()
			if paints.call():
				_paint_part(part)
			else:
				_open("paint"))
	c.mouse_exited.connect(func(): light.call(""))


## Paints a guernsey part with the brush (none on a plain design's pattern), or asks for a colour first.
func _paint_part(part: String) -> void:
	if part == "pattern" and str(_club["design"]) == "plain":
		return
	if _brush == "":
		_tell("Pick a colour first, then tap the guernsey.")
		return
	_club[PART_KEY[part]] = _brush
	_kit_touched = true
	_refresh()


## A palette colour's name, or fallback.
func _colour_name(hex: String, fallback: String) -> String:
	for c in ClubForge.PALETTE:
		if str(c[2]).to_lower() == hex.to_lower():
			return str(c[1])
	return fallback


## A club's three colours, white where unset.
func _club_colours(spec: Dictionary) -> Array:
	var out := []
	for key in ["primary", "secondary", "accent"]:
		out.append(Color.from_string(str(spec.get(key, "")), Color.WHITE))
	return out
