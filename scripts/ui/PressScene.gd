class_name PressScene
extends Control
## The post-match press conference as its own full screen (ruling 3.52, director
## 2026-10-19 "why is press conference still not a full screen scene?", ruled
## again 2026-11-06 Q4): the 2.5D room, the journalist and his outlet, the
## question, each answer with its odds line, and the result shown here once
## the answer lands. Continue, Skip or Back returns to the hub.
##
## The hub routes here (Router "press"). A hub that is not the running scene
## (a test or capture that builds one by hand) gets this screen laid over it
## instead, full size, through embed(); it closes the same way.

## Emitted when an embedded screen closes.
signal closed

## His opinion of you on the gate ("Opinion of you: Neutral") and after the
## answer ("Kev Pollard's opinion of you: Neutral → Warm"); the words are
## MediaConference.STANDING_WORDS.
const OPINION := "Opinion of you: %s"
## The line when a journalist's opinion of you moved: his name, before and after.
const OPINION_MOVED := "%s's opinion of you: %s → %s"
## How long it lasts, after the answer. Morale and the board fade at different
## paces, so when both moved and differ, both are said.
const FADE_ONE := "It wears off over %d round%s."
## The fade line when morale and the board fade at different paces.
const FADE_BOTH := "Morale wears off over %d round%s, the board over %d."
## The screen's title.
const TITLE := "Press conference"
const Lay := preload("res://scripts/ui/LayOut.gd")
## The rules paragraph's tap, shut and open (row 167).
const RULES_SEE := "See the rules"
## The rules tap's words while the rules show.
const RULES_HIDE := "Hide the rules"
## A PC window shorter than this (960 x 540) takes the phone's two stages, and so does a taller one whose
## words are larger by as much: the room is a picture, never a strip over the answers.
const SHORT_PC := 600.0
## The odds bar: its height under an answer and on the result, and the gap
## between its two sides.
const ODDS_H := 6.0
## The bar's height on the result, where it is the one thing drawn.
const LANDED_H := 12.0
## The gap between the bar's two sides (px).
const ODDS_GAP := 3.0
## The least a page has to spare for clear space over and under its words.
const AIR := 40.0
## How strong the bar's green and red are under an answer: four of them share a page.
const ODDS_INK := 0.85
## The width kept for an answer's odds beside what they are the odds of.
const ODDS_W := 46
## How much taller than its words the icon before a fact is.
const MARK := 1
## The sizes a page of answers can be set in, the largest first: the question ("ask"), what you would say
## ("say"), what follows from it and its chance ("does", "odds"), the rest of its facts ("rest"), how tall an
## answer's button is and the clear space round its facts. The page takes the first it has room for
## (_fit_facts): from ALONE where nothing stands over it, from SHARED under the room, from SMALL where more
## than three answers have a phone or the page the room has left.
const CASTS := [
	{"ask": UiKit.H1, "say": UiKit.H2, "does": UiKit.NAME, "odds": UiKit.H2, "rest": UiKit.BODY, "key": 56.0, "air": UiKit.Space.ROOM},
	{"ask": UiKit.H1, "say": UiKit.NAME, "does": UiKit.BODY, "odds": UiKit.NAME, "rest": UiKit.BODY, "key": 48.0, "air": UiKit.Space.SNUG},
	{"ask": UiKit.H2, "say": UiKit.NAME, "does": UiKit.BODY, "odds": UiKit.NAME, "rest": UiKit.BODY, "key": 48.0, "air": UiKit.Space.SNUG},
	{"ask": UiKit.H2, "say": UiKit.NAME, "does": UiKit.BODY, "odds": UiKit.NAME, "rest": UiKit.SECONDARY, "key": 48.0, "air": UiKit.Space.SNUG},
	{"ask": UiKit.NAME, "say": UiKit.NAME, "does": UiKit.BODY, "odds": UiKit.NAME, "rest": UiKit.SECONDARY, "key": 44.0, "air": UiKit.Space.TIGHT},
	{"ask": UiKit.NAME, "say": UiKit.BODY, "does": UiKit.SECONDARY, "odds": UiKit.NAME, "rest": UiKit.SECONDARY, "key": 44.0, "air": UiKit.Space.THIN}]
const ALONE := 0
const SHARED := 1
const SMALL := 2
## The broadcasters' flags on the desk (MediaConferenceVignette draws the same five in this
## order), one for each journalist in MediaConference.JOURNALISTS' order.
const FLAGS := [Color(0.75, 0.12, 0.12), Color(0.12, 0.3, 0.7), Color(0.9, 0.9, 0.9), Color(0.1, 0.55, 0.3), Color(0.95, 0.65, 0.1)]

## True when laid over a hub through embed().
var _embedded := false
## The screen's column.
var _root: VBoxContainer
## The column of the question, answers and outcome.
var _column: VBoxContainer
## The Skip button at the top.
var _top_skip: Button
## "Skip, say nothing", for once the answers are on the page.
var _skip: Button
## The scroll the column sits in, and what holds that on the screen (_hang_sheet).
var _sheet: ScrollContainer
var _sheet_box: Control
## True once an answer is given.
var _answered := false
## The asking journalist's key.
var _journalist := ""
## A phone with the room (director's pick 2026-12-02, "A: room, then Answer"):
## the room, "Answer" under the question, what "Answer" brings on (the answers
## and Skip), and whether they are up.
var _room_stage: Control
## The Answer button under the question.
var _answer_go: Button
## The answers and Skip, hidden until Answer is tapped.
var _answer_parts: Array = []
## True while the answers are up.
var _on_answers := false
## The round and the opponent on a phone, put away with the room.
var _where: Label
## The question, larger over the room than over the answers.
var _asked: Control
## What _set_cast sets: the facts on the answers, each [its row, its words, the width it may take, in bold
## or not, which of the cast's sizes]; the answers' buttons, each [button, the width of its words]; their
## chances; and the clear space round each answer's facts.
var _facts_shown: Array = []
var _says: Array = []
var _chances: Array = []
var _pads: Array = []
## Which of CASTS the page is set in.
var _cast := SMALL
## Counts the times the page was fitted: a newer one ends the one before it.
var _fits := 0
## The clear space over and under a wide window's page where no room is drawn.
var _airs: Array = []
## How tall the page may be under the bar and the one who asks.
var _page_room := 0.0


## This screen laid over `host` (full size, not routed); `closed` fires when it
## leaves.
static func embed(host: Control) -> PressScene:
	var s: PressScene = load("res://scripts/ui/PressScene.gd").new()
	s._embedded = true
	host.add_child(s)
	return s


## With no conference pending, leaves (or frees itself when embedded); otherwise builds the screen
## over your club's backdrop.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not GameState.media_conference_pending():
		if not _embedded:
			Router.replace("hub" if GameState.season != null else "main")
		else:
			queue_free.call_deferred()
		return
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 16)
	add_child(margin)
	_root = UiKit.vbox(UiKit.Space.CLOSE)
	_root.name = "MediaConference"
	margin.add_child(_root)
	_build()


## Builds the screen: the bar, the room (wide, phone, or none with scenes off), the question, and
## with a room the Answer button the answers wait behind, shown once the coach is seated.
func _build() -> void:
	var vw := UiKit.view_width(self)
	var vh := UiKit.view_height(self)
	var wide := ScreenLayout.roomy(vw, vh)
	_root.add_child(_bar())
	var scene: MediaConferenceVignette = null
	if wide:
		scene = _wide_room()
	else:
		_where = _where_line()
		if GameState.vignettes_on():
			if _where != null:
				_root.add_child(_where)
			scene = _phone_room()
		else:
			# The round, who asks, the question and its answers on one page: a touch closer together.
			_column = UiKit.vbox(UiKit.Space.CLOSE)
			_column.name = "MediaAnswers"
			_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_hang_sheet(wide, Control.SIZE_EXPAND_FILL)
	_root.resized.connect(_fit_wide)
	_column.minimum_size_changed.connect(_fit_wide)
	_cast = _first_cast()
	var shown := _question(wide)
	if _room_stage != null:
		# The room's stage shows the question and "Answer"; the answers and Skip
		# wait for it.
		var waits := func(it): return str(it.name).begins_with("MediaAnswerGroup_") or it.name in ["MediaAnswerGrid", "MediaSkip"]
		_answer_parts = shown.filter(waits)
		shown = shown.filter(func(it): return not _answer_parts.has(it))
		for it in _answer_parts:
			(it as Control).visible = false
		_answer_go = UiKit.btn("Answer", UiKit.NAME, true)
		_answer_go.name = "MediaAnswerGo"
		_answer_go.custom_minimum_size = Vector2(220 if wide else 0, 48)
		if wide:
			_answer_go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_answer_go.pressed.connect(_show_answers.bind(true))
		_column.add_child(_answer_go)
		shown.append(_answer_go)
	for it in shown:
		(it as Control).visible = scene == null
	if scene == null:
		_fit_facts()
		return
	scene.ready_for_question.connect(func():
		for it in shown:
			if is_instance_valid(it):
				(it as Control).visible = true
		if _room_stage == null:
			_fit_facts())


## A PC window (director's pick 2026-11-27, "B: room across the top"): the room a
## band across the whole width, framed on the coach as the job interview frames
## him; under it the question and the answers two by two. The band takes what the
## page leaves, so nothing scrolls; returns the room (null with scenes off).
func _wide_room() -> MediaConferenceVignette:
	var scene: MediaConferenceVignette = null
	if GameState.vignettes_on():
		var stage := Control.new()
		stage.name = "MediaConferenceStage"
		stage.clip_contents = true
		stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_root.add_child(stage)
		# The room is drawn down to the foot of the screen, with the interview's
		# close-up camera, and shown through the band: the camera holds his head
		# and the desk in the band (scene_bottom), the rest is clipped.
		# A short window (director's pick 2026-12-02, "A: room, then Answer"): the
		# phone's two stages, so the band keeps the coach and the desk.
		if UiKit.view_height(self) < SHORT_PC * UiKit.text_scale:
			_room_stage = stage
		var room := Control.new()
		room.name = "MediaConferenceRoom"
		room.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(room)
		scene = MediaConferenceVignette.open(room, GameState.my_club)
		scene.figure_cap = InterviewScene.FIGURE_CAP
		stage.resized.connect(func():
			room.size = Vector2(stage.size.x, maxf(stage.size.y, _root.size.y - stage.position.y))
			if stage.size.y > 8.0:
				scene.scene_bottom = stage.size.y)
	_column = UiKit.vbox(UiKit.Space.ROOM)
	_column.name = "MediaAnswers"
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The page at its own height under the band (it scrolls only if a question is
	# ever taller than the window).
	if scene == null:
		_airs = [_air(1.0), _air(1.6)]
		_root.add_child(_airs[0])
	_hang_sheet(true, Control.SIZE_FILL)
	if scene == null:
		_root.add_child(_airs[1])
	return scene


## Clear space that takes `share` of what a page without the room has left, so what is on it stands
## towards the middle.
func _air(share: float) -> Control:
	var c := Control.new()
	c.name = "Air"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = share
	return c


## A phone (director's pick 2026-12-02, "A: room, then Answer"; ruling 41: a
## screen that would scroll is split into stages): first the room, as big as
## the page leaves it and framed close as the PC band is, with the question and
## "Answer" under it; "Answer" puts the room away for the question and the
## answers. The answer's result comes back to the room. Returns the room.
func _phone_room() -> MediaConferenceVignette:
	var stage := Control.new()
	stage.name = "MediaConferenceStage"
	stage.clip_contents = true
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(stage)
	_room_stage = stage
	var scene := MediaConferenceVignette.open(stage, GameState.my_club)
	scene.figure_cap = InterviewScene.FIGURE_CAP
	stage.resized.connect(func():
		if stage.size.y > 8.0:
			scene.scene_bottom = stage.size.y)
	# Answers closer together than the PC's (director's pick 2026-12-06, "A: closer
	# together"): the record check's lines on every question still fit, no scroll.
	_column = UiKit.vbox(UiKit.GAP)
	_column.name = "MediaAnswers"
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hang_sheet(false, Control.SIZE_FILL)
	return scene


## Puts the column on the screen in a page that scrolls, `tall` its vertical size flags. On a phone the
## page's bar has a lane in the screen's own margin, there or not: the answers are as wide as the page,
## and none of their facts goes on to a second line because the bar came.
func _hang_sheet(wide: bool, tall: int) -> void:
	_sheet = UiKit.scroll(_column)
	_sheet_box = _sheet
	if not wide:
		_sheet.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
		UiKit.style_scrollbar(_sheet.get_v_scroll_bar(), UiKit.Space.ROOM)
		_sheet_box = MarginContainer.new()
		_sheet_box.name = "MediaPage"
		_sheet_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet_box.add_theme_constant_override("margin_right", -UiKit.Space.ROOM)
		_sheet_box.add_child(_sheet)
	_sheet_box.size_flags_vertical = tall
	_root.add_child(_sheet_box)


## The second stage on a phone or a short PC window (the question and the
## answers, the room put away), or back to the room.
func _show_answers(on: bool) -> void:
	if _room_stage == null or _answered:
		return
	_on_answers = on
	_room_stage.visible = not on
	_answer_go.visible = not on
	if _where != null:
		_where.visible = not on
	# Said in the room, and counted in every answer's odds: the answers need the page.
	for said in ["MediaStanding", "MediaRecord"]:
		var l := _root.find_child(said, true, false) as Label
		if l != null:
			l.visible = not on and l.text != ""
	_size_question()
	for it in _answer_parts:
		if is_instance_valid(it):
			(it as Control).visible = on
	_sheet.scroll_vertical = 0
	_fit_wide.call_deferred()
	if on:
		_fit_facts()


## The largest of CASTS this page may take.
func _first_cast() -> int:
	if _on_answers or not ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self)):
		return SMALL if (GameState.media_conference.get("options", []) as Array).size() > 3 else ALONE
	return SHARED if GameState.vignettes_on() else ALONE


## Sets the answers in the largest of CASTS their page has the room for, so that nothing scrolls and no words
## are small beside clear space. The page stays unseen while it is laid out, a frame to a size.
func _fit_facts() -> void:
	_fits += 1
	var turn := _fits
	var at := _first_cast()
	_column.modulate.a = 0.0
	_show_air(false)
	while true:
		_set_cast(at)
		if at == CASTS.size() - 1:
			break
		await get_tree().process_frame
		if not is_inside_tree() or turn != _fits:
			return
		if _answered:
			break
		_fit_wide()
		if _root.size.y <= 0.0:
			# Not on the screen yet.
			continue
		var spare := _page_room - _column.get_combined_minimum_size().y
		if spare >= 0.0:
			_show_air(spare >= AIR)
			break
		at += 1
	_column.modulate.a = 1.0


## Puts the clear space over and under the words, or gives it to them.
func _show_air(on: bool) -> void:
	for a in _airs:
		(a as Control).visible = on


## Sets the question, the answers and what follows from each in the sizes of CASTS' `at`.
func _set_cast(at: int) -> void:
	_cast = at
	var cast: Dictionary = CASTS[at]
	_size_question()
	for s in _says:
		_size_say(s)
	for c in _chances:
		UiKit.set_font_size(c, int(cast["odds"]))
	for p in _pads:
		(p as Control).add_theme_constant_override("margin_top", int(cast["air"]))
		(p as Control).add_theme_constant_override("margin_bottom", int(cast["air"]) + UiKit.Space.SLIM)
		(p as Control).get_child(0).add_theme_constant_override("separation", int(cast["air"]) - UiKit.Space.SLIM)
	for f in _facts_shown:
		_size_fact(f)


## The page under the room as tall as it needs (up to the window less the bar
## and the journalist's pinned line); the room takes the rest.
func _fit_wide() -> void:
	if not is_instance_valid(_sheet) or _root.get_child_count() < 2:
		return
	var fixed := 0.0
	var shown := 0
	for c in _root.get_children():
		if not (c as Control).visible:
			continue
		shown += 1
		if c != _sheet_box and not (c as Control).size_flags_vertical & Control.SIZE_EXPAND:
			fixed += (c as Control).get_combined_minimum_size().y
	var gaps := _root.get_theme_constant("separation") * float(maxi(shown - 1, 0))
	# The screen's own height: a page too tall for it has stretched everything it stands in.
	var edges := _root.get_parent() as Control
	_page_room = size.y - edges.get_theme_constant("margin_top") - edges.get_theme_constant("margin_bottom") - fixed - gaps
	_sheet.custom_minimum_size.y = minf(_column.get_combined_minimum_size().y, _page_room)


## One way out at a time in the bar: "Skip" over the room, "Skip, say nothing" once the answers are
## on the page.
func _fit_bar() -> void:
	_top_skip.visible = not _skip.visible


## The screen's title, and Skip at its right (a word, not an arrow: it says what
## leaving does).
func _bar() -> HBoxContainer:
	_top_skip = UiKit.text_action("Skip", UiKit.SECONDARY)
	_top_skip.name = "MediaTopSkip"
	_top_skip.custom_minimum_size = Vector2(56, 44)
	_top_skip.pressed.connect(func(): handle_back())
	var h := UiKit.top_bar(TITLE, false, _top_skip)
	h.name = "MediaBar"
	return h


## The round and the opponent as a line, null when the question does not say.
func _where_line() -> Label:
	var where := where_text(GameState.media_conference)
	if where == "":
		return null
	var w := UiKit.line(where, UiKit.SMALL, UiKit.MUTED)
	w.name = "MediaWhere"
	return w


## "Round 12 · v Carlton" ("" when the question does not say).
static func where_text(conf: Dictionary) -> String:
	var r := int(conf.get("round", 0))
	var opp := str(conf.get("opp", ""))
	var bits: PackedStringArray = []
	if r > (GameState.season.regular_rounds() if GameState.season != null else Season.REGULAR_ROUNDS):
		bits.append("Finals")
	elif r > 0:
		bits.append(GameState.season.round_name(r - 1) if GameState.season != null else "Round %d" % r)
	if opp != "":
		bits.append("v " + opp)
	return " · ".join(bits)


## The question and its answers; returns what the room reveals when it is
## ready.
func _question(wide: bool) -> Array:
	# Who asks stays pinned on screen while the answers scroll (row 167,
	# director 2026-11-12: "the asking journalist pinned on screen"): his line
	# sits outside the scrolling page, above it.
	var pin := UiKit.vbox(UiKit.Space.THIN)
	pin.name = "MediaJournalistPin"
	if _where != null and _where.get_parent() == null:
		pin.add_child(_where)
	_root.add_child(pin)
	# On a phone over the room, on a PC under the band.
	_root.move_child(pin, (_room_stage if _room_stage != null and not wide else _sheet_box).get_index())
	if wide or _room_stage != null:
		pin.visibility_changed.connect(_fit_wide)
	var prompt := UiKit.vbox(UiKit.Space.CLOSE)
	prompt.name = "MediaPrompt"
	_column.add_child(prompt)
	var see := _asker(pin, wide)
	_asked = NameInk.label(GameState.press_question_text(), _league_names(), UiKit.H2, UiKit.TEXT, true)
	_asked.name = "MediaQuestion"
	_size_question()
	prompt.add_child(_asked)
	# The Stats Geek reads your record (ruling 5.48): the record itself, shown.
	var record := GameState.press_record_line()
	if record != "":
		var rl := UiKit.lbl(record, UiKit.BODY if wide else UiKit.SMALL, UiKit.TEXT)
		rl.name = "MediaRecord"
		prompt.add_child(rl)
	# How long the moves last and what his personality does to their size,
	# said once here rather than under every answer (director 2026-11-07),
	# behind a tap (row 167, director 2026-11-12: "the rules paragraph behind a
	# tap"). A second tap puts it away.
	var rules := UiKit.lbl(MediaConference.rules_line(_journalist), UiKit.BODY if wide else UiKit.SMALL, UiKit.TEXT)
	rules.name = "MediaRules"
	rules.visible = false
	see.pressed.connect(func():
		rules.visible = not rules.visible
		see.text = RULES_HIDE if rules.visible else RULES_SEE)
	if see.get_parent() != null:
		# At the end of his own line; the rules open in the pinned strip.
		pin.add_child(rules)
		pin.minimum_size_changed.connect(_fit_wide, CONNECT_DEFERRED)
	else:
		see.alignment = HORIZONTAL_ALIGNMENT_LEFT
		see.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		prompt.add_child(see)
		prompt.add_child(rules)
	var shown: Array = [pin, prompt]
	var opts: Array = GameState.media_conference.get("options", [])
	# On a PC the answers go two by two, what each does under it.
	var grid: GridContainer = null
	# The least width of the words leaves the scroll bar its room, for a PC's page that has to scroll.
	var room := UiKit.view_width(self) - 2.0 * UiKit.Space.COLUMN - (UiKit.SCROLL_RAIL if wide else 0)
	if wide:
		grid = GridContainer.new()
		grid.name = "MediaAnswerGrid"
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
		grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
		_column.add_child(grid)
		shown.append(grid)
		room = (room - UiKit.Space.ROOM) / 2.0
	# Under the answer's own words on a PC; a phone's facts need the width.
	var edge: int = UiKit.Space.PAD if wide else UiKit.GAP
	for i in range(opts.size()):
		var box := _answer_box(i, str((opts[i] as Dictionary).get("label", "")), room - 2.0 * edge, edge)
		if grid != null:
			grid.add_child(box)
		else:
			_column.add_child(box)
			shown.append(box)
	_set_cast(_cast)
	_skip = UiKit.text_action("Skip, say nothing", UiKit.SECONDARY)
	_skip.name = "MediaSkip"
	var title := UiKit.DISPLAY.get_string_size(TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.H1)).x
	if title + UiKit.Space.ROOM + _key_w([_skip.text], UiKit.SECONDARY) > UiKit.view_width(self) - 2.0 * UiKit.Space.COLUMN:
		# The largest text on a narrow phone: the one word, as over the room.
		_skip.text = _top_skip.text
	_skip.pressed.connect(func():
		GameState.skip_media_conference()
		_leave())
	# With the answers on the page: in the bar, where the room's Skip was.
	_top_skip.get_parent().add_child(_skip)
	_skip.visibility_changed.connect(_fit_bar)
	_fit_bar()
	shown.append(_skip)
	return shown


## Who is asking, added to `pin`: his microphone's flag, his name and his outlet, then what he
## thinks of you and "See the rules" at the end of the same line; on a PC where and when at the
## far right. What his opinion does to every answer goes under it. Returns the rules' tap, without
## a parent when nobody known asks.
func _asker(pin: VBoxContainer, wide: bool) -> Button:
	_journalist = str(GameState.media_conference.get("journalist", ""))
	var jd: Dictionary = MediaConference.JOURNALISTS.get(_journalist, {})
	var see := UiKit.text_action(RULES_SEE, UiKit.SMALL)
	see.name = "MediaRulesTap"
	var line := UiKit.hbox(UiKit.Space.ROOM)
	line.name = "MediaAsker"
	pin.add_child(line)
	# Who asks, in bold, his outlet beside it.
	var who := HFlowContainer.new()
	who.name = "MediaByline"
	who.add_theme_constant_override("h_separation", UiKit.GAP)
	who.add_theme_constant_override("v_separation", 0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if jd.is_empty():
		who.add_child(UiKit.lbl(str(GameState.media_conference.get("by", "Journalist")), UiKit.H2, UiKit.TEXT, true))
		line.add_child(who)
	else:
		line.add_child(MicFlag.new(_journalist))
		var n := UiKit.line(str(jd.get("name", "")), UiKit.H2, UiKit.TEXT, true)
		n.name = "MediaJournalist"
		who.add_child(n)
		var o := UiKit.line(str(jd.get("outlet", "")), UiKit.SMALL, UiKit.MUTED)
		o.name = "MediaOutlet"
		o.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		who.add_child(o)
		if wide and UiKit.text_scale > 1.0:
			# Larger words, one over the other, would stand taller than his microphone: side by side.
			who.custom_minimum_size.x = ceilf(UiKit.BOLD.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.H2)).x
					+ UiKit.GAP + UiKit.FONT.get_string_size(o.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SMALL)).x) + 2.0
		# How he stands with you, and what it does to every answer (director
		# 2026-11-06): the word in bold, its effect under it. No good/bad colour.
		var v := GameState.press_standing(_journalist)
		var at := UiKit.hbox(UiKit.Space.CLOSE)
		var steps := Standing.new(v)
		steps.name = "MediaStandingSteps"
		at.add_child(steps)
		var sw := UiKit.line(OPINION % MediaConference.standing_word(v), UiKit.SECONDARY, UiKit.TEXT, true)
		sw.name = "MediaStandingWord"
		at.add_child(sw)
		var row := UiKit.hbox(UiKit.Space.ROOM)
		row.name = "MediaStandingRow"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		at.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not wide and not _asker_fits(steps):
			# Large text: how he stands with you takes the line under his name, and the rules his own.
			line.add_child(who)
			line.add_child(see)
			pin.add_child(row)
			row.add_child(at)
		elif wide:
			line.add_child(row)
			line.add_child(who)
			line.move_child(who, row.get_index())
			who.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			row.add_theme_constant_override("separation", UiKit.Space.COLUMN)
			row.add_child(at)
		else:
			line.add_child(row)
			var both := UiKit.vbox(0)
			both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			both.add_child(who)
			both.add_child(at)
			row.add_child(both)
		if see.get_parent() == null:
			row.add_child(see)
		var sl := UiKit.lbl(standing_effect_line(_journalist, v), UiKit.BODY if wide else UiKit.SMALL, UiKit.TEXT)
		sl.name = "MediaStanding"
		sl.visible = sl.text != ""
		pin.add_child(sl)
	if wide:
		var where := _where_line()
		if where != null:
			where.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(where)
	return see


## Whether his microphone, how he stands with you (in its longest word: an answer changes it) and the
## way to the rules share one line of a phone's page.
func _asker_fits(steps: Control) -> bool:
	var word := 0.0
	for v in range(-2, 3):
		word = maxf(word, UiKit.BOLD.get_string_size(OPINION % MediaConference.standing_word(v), HORIZONTAL_ALIGNMENT_LEFT,
				-1, UiKit.px(UiKit.SECONDARY)).x)
	return MicFlag.FLAG.x + UiKit.Space.ROOM + steps.custom_minimum_size.x + UiKit.Space.CLOSE + word + UiKit.Space.ROOM \
			+ _key_w([RULES_SEE, RULES_HIDE], UiKit.SMALL) <= UiKit.view_width(self) - 2.0 * UiKit.Space.COLUMN


## How wide a text button is that can say any of `words`: one not yet on the page still measures itself in
## the engine's own face.
static func _key_w(words: Array, fs: int) -> float:
	var out := 0.0
	for w in words:
		out = maxf(out, UiKit.BOLD.get_string_size(str(w), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x)
	return ceilf(out) + 2.0 * UiKit.GAP


## The question's size: the largest over "Answer", the cast's where its answers are on the page, and there no
## larger than it needs to be once it has been read over the room.
func _size_question() -> void:
	if _asked == null:
		return
	var fs := int(CASTS[_cast]["ask"])
	if _room_stage != null:
		fs = mini(fs, UiKit.H2) if _on_answers else UiKit.H1
	_type_size(_asked, fs)


## Sets one of `_says` in the cast's size: the button as tall as its words need (it only learns that itself
## once it is drawn), and any name drawn over them in its club's colour.
func _size_say(say: Array) -> void:
	var b := say[0] as Button
	var fs := int(CASTS[_cast]["say"])
	UiKit.set_font_size(b, fs)
	for over in b.find_children("*", "RichTextLabel", true, false):
		UiKit.set_font_size(over, fs, "normal_font_size")
	var words := b.get_theme_font("font").get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, float(say[1]),
			b.get_theme_font_size("font_size")).y
	b.custom_minimum_size.y = maxf(float(CASTS[_cast]["key"]), ceilf(words + b.get_theme_stylebox("normal").get_minimum_size().y))


## The size of a line of words, with names in it or without.
static func _type_size(words: Control, fs: int) -> void:
	if words is RichTextLabel:
		UiKit.set_font_size(words, fs, "normal_font_size")
		UiKit.set_font_size(words, fs, "bold_font_size")
	else:
		UiKit.set_font_size(words, fs)


## One answer on a plate of its own: what you would say, the odds as its button's lower edge, split
## between the two ways it can land, then each way with its odds and everything it moves (bible §4),
## then what moves either way, what moved the odds and what he will think of you. `room` is the
## width of its facts, `edge` the clear space at each side of them.
func _answer_box(i: int, words: String, room: float, edge: int) -> PanelContainer:
	var box := PanelContainer.new()
	box.name = "MediaAnswerGroup_%d" % i
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var face := UiParts.answer_face()
	face.set_content_margin_all(0)
	box.add_theme_stylebox_override("panel", face)
	var plate := UiKit.vbox(0)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(plate)
	var b := UiParts.answer_button(words)
	b.name = "MediaAnswer_%d" % i
	UiParts.answer_top(b)
	NameInk.dress_button(b, _league_names())
	_says.append([b, room + 2.0 * edge - 2.0 * UiKit.Space.PAD])
	_size_say(_says[-1])
	b.pressed.connect(_answer.bind(i))
	plate.add_child(b)
	var parts := GameState.press_odds_parts(i)
	var chance := int(parts.get("chance", 50))
	plate.add_child(odds_bar(chance, "MediaAnswerOdds_%dBar" % i))
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, edge)
	_pads.append(pad)
	plate.add_child(pad)
	var facts := UiKit.vbox(UiKit.Space.THIN)
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(facts)
	var ways := UiKit.vbox(UiKit.Space.HAIR)
	ways.name = "MediaAnswerWays_%d" % i
	ways.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.add_child(ways)
	for side in ["a", "b"]:
		var way := UiKit.hbox(UiKit.Space.CLOSE)
		way.name = "MediaAnswerWay_%d_%s" % [i, side]
		way.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Its chance, a tick before the way that lands well and a cross before the one that does not.
		var odds := UiKit.hbox(UiKit.Space.SNUG)
		odds.mouse_filter = Control.MOUSE_FILTER_IGNORE
		odds.custom_minimum_size = Vector2(UiKit.px(ODDS_W), 0)
		odds.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		way.add_child(odds)
		var well: bool = side == "a"
		odds.add_child(Lands.new(well))
		var fig := UiKit.figure("%d%%" % (chance if well else 100 - chance), UiKit.NAME, UiKit.GOOD if well else UiKit.BAD)
		fig.name = "MediaAnswerOdds_%dFig_%s" % [i, side]
		_chances.append(fig)
		odds.add_child(fig)
		var said := way_words(str(parts.get(side, "")))
		var does: Array = []
		for k in said.size():
			does.append(_fact(said[k], room - UiKit.px(ODDS_W) - UiKit.Space.CLOSE, "does", k == 0))
		way.add_child(_facts("Does", does))
		ways.add_child(way)
	# Each on a line of its own; what does not move shares the first one's.
	var rest := UiKit.vbox(UiKit.Space.HAIR)
	rest.name = "MediaAnswerLine_%d" % i
	rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var still: Control = null
	for r in parts.get("rest", PackedStringArray()):
		var fact := _fact(str(r), room, "rest")
		if still != null:
			still.add_child(fact)
			still = null
		elif rest.get_child_count() == 0 and mark_of(str(r)).is_empty():
			still = _facts("Still", [fact])
			rest.add_child(still)
		else:
			rest.add_child(fact)
	if rest.get_child_count() > 0:
		facts.add_child(rest)
	else:
		rest.free()
	return box


## Facts one after the other, as many to a line as fit, none broken over two.
func _facts(node_name: String, facts: Array) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.name = node_name
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	f.add_theme_constant_override("v_separation", UiKit.Space.HAIR)
	for it in facts:
		f.add_child(it)
	return f


## One fact: the icon of what it moves in green when it goes up and red when it goes down, and its
## words ("Words"), on one line where `room` allows and wrapping where it does not, in the cast's size for
## `part`. A fact that moves nothing has no icon.
func _fact(words: String, room: float, part: String, bold := false) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.THIN)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not bold and not mark_of(words).is_empty():
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(icon)
	var l := NameInk.label(words, _league_names(), int(CASTS[_cast][part]), UiKit.TEXT, bold)
	l.name = "Words"
	h.add_child(l)
	_facts_shown.append([h, words, room, bold, part])
	_size_fact(_facts_shown[-1])
	return h


## Sets one of `_facts_shown` in the cast's size: its icon a touch taller than its words, and the words
## as wide as they are, up to the width it may take.
func _size_fact(fact: Array) -> void:
	var size_now := int(CASTS[_cast][fact[4]])
	var fs := UiKit.px(size_now)
	var room := float(fact[2])
	var icon := (fact[0] as Control).get_node_or_null("Icon") as TextureRect
	if icon != null:
		var mark := mark_of(str(fact[1]))
		icon.texture = StakeIcons.texture(str(mark[0]), fs + MARK, mark[1], UiParts.STAKE_STROKE)
		icon.custom_minimum_size = Vector2.ONE * float(fs + MARK)
		room -= icon.custom_minimum_size.x + UiKit.Space.THIN
	var l := (fact[0] as Control).get_node("Words") as Control
	_type_size(l, size_now)
	var type := UiKit.BOLD if fact[3] else UiKit.FONT
	var long := type.get_string_size(str(fact[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 2.0
	l.custom_minimum_size.x = ceilf(minf(long, room))


## The icon and the ink of a fact by its words ([] for one that moves nothing; what moves the odds
## has a line going up or down): the words are MediaConference's own, and only the icon hangs on reading them.
static func mark_of(words: String) -> Array:
	var up := words.contains("+")
	if words.contains(" likely"):
		var more := words.contains("more likely")
		return ["development" if more else "development-", UiKit.GOOD if more else UiKit.BAD]
	if not up and not words.contains("-"):
		return []
	var what := "opinion"
	if words.to_lower().contains("morale"):
		what = "morale"
	elif words.to_lower().contains("board"):
		what = "board"
	if not up and StakeIcons.OF.has(what + "-"):
		what += "-"
	return [what, UiKit.GOOD if up else UiKit.BAD]


## "resolve tightens, morale +1%" as its pieces, each with a capital first: what happens, then
## every size it moves.
static func way_words(way: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for bit in keep_figures(way).split(", "):
		out.append(bit.substr(0, 1).to_upper() + bit.substr(1))
	return out


## "Every answer to him is 5% more likely to land well." ("" when even.)
static func standing_effect_line(journalist: String, v: int) -> String:
	if v == 0:
		return ""
	return "Every answer to %s is %d%% %s likely to land well." % [
			"her" if MediaConference.is_woman(journalist) else "him",
			absi(v) * MediaConference.STANDING_ODDS, "more" if v > 0 else "less"]


## An answer's odds as one bar split between the two ways it can land (row 167, director
## 2026-11-12: "odds as split bars"), "Side_a" green and "Side_b" red as the ways' gains and costs
## are. With `landed` ("a" or "b") it is the result's: the side that happened is filled (moving it
## is the caller's, once it is on screen: move_meter), the other side is left empty.
static func odds_bar(chance_a: int, node_name: String, landed := "") -> Control:
	var share: Array = [clampi(chance_a, 0, 100), 100 - clampi(chance_a, 0, 100)]
	var bar := Control.new()
	bar.name = node_name
	bar.custom_minimum_size = Vector2(0, ODDS_H if landed == "" else LANDED_H)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cut := float(share[0]) / 100.0
	for k in 2:
		var key: String = ["a", "b"][k]
		var side := Control.new()
		side.name = "Side_" + key
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.clip_contents = true
		side.visible = int(share[k]) > 0
		bar.add_child(side)
		side.anchor_top = 0.0
		side.anchor_bottom = 1.0
		side.anchor_left = 0.0 if k == 0 else cut
		side.anchor_right = cut if k == 0 else 1.0
		# A gap between the two sides, only where both are there.
		var gap := ODDS_GAP * 0.5 if share[0] > 0 and share[1] > 0 else 0.0
		side.offset_left = 0.0 if k == 0 else gap
		side.offset_right = -gap if k == 0 else 0.0
		side.offset_top = 0.0
		side.offset_bottom = 0.0
		var track := ColorRect.new()
		track.color = UiKit.INK
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_child(track)
		track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var fill := ColorRect.new()
		fill.name = "Fill"
		fill.color = Color(UiKit.GOOD if k == 0 else UiKit.BAD, ODDS_INK if landed == "" else 1.0)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_child(fill)
		fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fill.anchor_right = 1.0 if landed in ["", key] else 0.0
	return bar


## The result's odds: the bar, and each side's figure at its end ("<node_name>Fig_a", "Fig_b"),
## the one that did not happen dim.
static func split_bar(chance_a: int, node_name: String, landed: String) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.name = node_name
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key in ["a", "b"]:
		var fig := UiKit.figure("%d%%" % (chance_a if key == "a" else 100 - chance_a), UiKit.H2,
				UiKit.TEXT if landed == key else UiKit.MUTED)
		fig.name = "%sFig_%s" % [node_name, key]
		fig.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(fig)
		if key == "a":
			h.add_child(odds_bar(chance_a, node_name + "Bar", landed))
	return h


## "morale +1%" never breaks before its figure when the words wrap.
static func keep_figures(s: String) -> String:
	return RegEx.create_from_string(" (?=[+−-]?\\d)").sub(s, "\u00a0", true)


## The result's meter moves: the side that happened fills from its start to
## its end (row 167, director 2026-11-12: "a moving meter"); at once without
## motion.
static func move_meter(meter: Control, landed: String) -> void:
	var side := meter.find_child("Side_" + landed, true, false)
	if side != null:
		UiKit.fill_bar(side.get_node_or_null("Fill"), 0.0, 1.0)


## The answer lands here, in the room (ruling 3.52: result in-scene). The
## other answers go; what you said stays, as a quote, with how it landed
## under it.
func _answer(i: int) -> void:
	if _answered:
		return
	var opts: Array = GameState.media_conference.get("options", [])
	var said := str((opts[i] as Dictionary).get("label", "")) if i >= 0 and i < opts.size() else ""
	var landed := GameState.resolve_media_conference(i)
	_answered = true
	UiKit.clear(_column)
	if landed.is_empty():
		_leave()
		return
	if _room_stage != null:
		# On a phone or a short PC window the result lands back in the room
		# (ruling 3.52).
		_room_stage.visible = true
		_on_answers = false
		_sheet.scroll_vertical = 0
		for it in _answer_parts:
			(it as Control).visible = false
	elif ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self)):
		_show_air(true)
	else:
		# With no room over it, who asked and the result stand towards the middle of a phone's page.
		var over := _air(1.0)
		_root.add_child(over)
		_root.move_child(over, _sheet_box.get_index() - 1)
		_sheet_box.size_flags_vertical = Control.SIZE_FILL
		_root.add_child(_air(1.6))
	if is_instance_valid(_skip):
		_skip.visible = false
	if _top_skip != null and is_instance_valid(_top_skip):
		# Gone once answered, its space kept so the title stays centred.
		_top_skip.disabled = true
		_top_skip.modulate.a = 0.0
		_top_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_show_outcome(said, landed)


## The result under the room: what you said, how it landed and the odds it landed against, then
## what it moved. On a PC what it moved stands beside how it landed.
func _show_outcome(said: String, landed: Dictionary) -> void:
	var wide := ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self))
	var room := UiKit.view_width(self) - 2.0 * UiKit.Space.COLUMN
	var out := UiKit.vbox(UiKit.Space.PAD)
	out.name = "MediaOutcome"
	_column.add_child(out)
	var how := UiKit.vbox(UiKit.Space.CLOSE)
	how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var moved := UiKit.vbox(UiKit.Space.CLOSE)
	moved.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if wide:
		var cols := UiKit.hbox(UiKit.Space.APART)
		out.add_child(cols)
		cols.add_child(how)
		cols.add_child(moved)
		room = (room - UiKit.Space.APART) / 2.0
	else:
		out.add_child(how)
		out.add_child(moved)
	var quote := NameInk.label("You said: “%s”" % said, _league_names(), UiKit.BODY, UiKit.TEXT)
	quote.name = "MediaSaid"
	how.add_child(quote)
	var parts := outcome_parts(str(landed.get("line", "")))
	var head := UiKit.lbl(str(parts[0]), UiKit.SHEET_TITLE, UiKit.TEXT, true)
	head.name = "MediaOutcomeLine"
	how.add_child(head)
	# The odds it was answered on, the side that happened filling (row 167).
	# It replaces the "It was a 35% chance." line: one thing says it.
	var meter := split_bar(int(landed.get("chance", 50)), "MediaOutcomeMeter", str(landed.get("landed", "a")))
	how.add_child(meter)
	move_meter(meter, str(landed.get("landed", "a")))
	# The pinned line says how he stands with you now.
	var st: Array = landed.get("standing", []) if landed.get("standing") is Array else []
	if st.size() == 2:
		var sw := _root.find_child("MediaStandingWord", true, false) as Label
		if sw != null:
			sw.text = OPINION % MediaConference.standing_word(int(st[1]))
		var steps := _root.find_child("MediaStandingSteps", true, false) as Standing
		if steps != null:
			steps.at = int(st[1])
			steps.queue_redraw()
		var sl := _root.find_child("MediaStanding", true, false) as Label
		if sl != null:
			sl.text = standing_effect_line(_journalist, int(st[1]))
			sl.visible = sl.text != ""
	for row in press_outcome_rows(landed, str(parts[1])):
		moved.add_child(_outcome_row(str(row[0]), str(row[1]), st, room))
	var ok := UiKit.btn("Continue", UiKit.NAME, true)
	ok.name = "MediaOutcomeDone"
	ok.custom_minimum_size = Vector2(220 if wide else 0, 48)
	if wide:
		# On a PC, at the right as Continue sits.
		ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.pressed.connect(_leave)
	out.add_child(ok)
	if not GameState.vignettes_on():
		_fit_result(out, quote, head, moved)


## With no room drawn over it the result has the page to itself: its words, and the air between them, are a size
## larger where they then fit.
func _fit_result(out: Control, said: Control, head: Label, moved: Control) -> void:
	for large in [true, false]:
		_type_size(said, UiKit.NAME if large else UiKit.BODY)
		_type_size(head, UiKit.H1 if large else UiKit.SHEET_TITLE)
		for l in moved.find_children("*", "Label", true, false):
			_type_size(l, UiKit.NAME if large else UiKit.BODY)
		out.add_theme_constant_override("separation", UiKit.Space.WIDE if large else UiKit.Space.PAD)
		moved.add_theme_constant_override("separation", UiKit.Space.ROOM if large else UiKit.Space.CLOSE)
		_fit_wide()
		if Lay.needs(_column, _column.size.x) <= _page_room:
			return


## One line of what the answer moved, an icon before it: each size on its own, his opinion of you
## with a thumb up or down, the record's verdict, and how long it lasts. The words' label (the
## first, for the sizes) carries the row's name.
func _outcome_row(node_name: String, words: String, st: Array, room: float) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	for bit in words.split(" · "):
		var ink := UiKit.MUTED
		var what := "record"
		match node_name:
			"MediaOutcomeSizes":
				var mark := mark_of(bit)
				what = "other" if mark.is_empty() else str(mark[0])
				ink = UiKit.MUTED if mark.is_empty() else mark[1]
			"MediaOutcomeStanding":
				var up := st.size() == 2 and int(st[1]) > int(st[0])
				what = "opinion" if up else "opinion-"
				ink = UiKit.GOOD if up else UiKit.BAD
			"MediaOutcomeOpinion":
				var said := words.get_slice(":", 1)
				var up := said.get_slice("→", 1).to_int() > said.get_slice("→", 0).to_int()
				what = "opinion" if up else "opinion-"
				ink = UiKit.GOOD if up else UiKit.BAD
			"MediaOutcomeFade":
				what = "slow~"
		var line := UiParts.stake(what, bit.substr(0, 1).to_upper() + bit.substr(1), "", ink)
		var l := line.find_child("Words", true, false) as Label
		UiKit.set_font_size(l, UiKit.BODY)
		line.custom_minimum_size.x = minf(room, 240.0)
		if v.get_child_count() == 0:
			l.name = node_name
		v.add_child(line)
	return v


## "The players lifted: morale +2% across the list." -> ["The players
## lifted", "morale +2% across the list"].
static func outcome_parts(line: String) -> Array:
	var at := line.find(": ")
	if at < 0:
		return [line.trim_suffix("."), ""]
	return [line.substr(0, at), line.substr(at + 2).trim_suffix(".")]


## The lines under how it landed: the sizes, the standing change, a named
## player's opinion of you, the record's verdict and how long it lasts, each
## [node name, text].
static func press_outcome_rows(landed: Dictionary, sizes: String) -> Array:
	var rows: Array = []
	if sizes != "":
		rows.append(["MediaOutcomeSizes", sizes.replace(", ", " · ")])
	var j := str(landed.get("journalist", ""))
	var st: Array = landed.get("standing", [])
	if st.size() == 2 and int(st[0]) != int(st[1]) and MediaConference.JOURNALISTS.has(j):
		rows.append(["MediaOutcomeStanding", OPINION_MOVED % [str(MediaConference.JOURNALISTS[j]["name"]),
				MediaConference.standing_word(int(st[0])), MediaConference.standing_word(int(st[1]))]])
	var verdict := str(landed.get("verdict", ""))
	if MediaConference.RECORD_CLAUSE.has(verdict):
		rows.append(["MediaOutcomeRecord", str(MediaConference.RECORD_CLAUSE[verdict])])
	var rounds := int(landed.get("fade_rounds", 0))
	var m := int(landed.get("fade_morale", 0))
	var b := int(landed.get("fade_board", 0))
	if m > 0 and b > 0 and m != b:
		rows.append(["MediaOutcomeFade", FADE_BOTH % [m, "" if m == 1 else "s", b]])
	elif rounds > 0:
		rows.append(["MediaOutcomeFade", FADE_ONE % [rounds, "" if rounds == 1 else "s"]])
	# A named player's opinion of you, when the answer moved it (director
	# 2026-11-08). Last, after the fade: his opinion of you never wears off.
	var op := MediaConference.opinion_after(landed.get("opinion", {}))
	if op != "":
		rows.append(["MediaOutcomeOpinion", op.trim_suffix(".")])
	return rows


## Back steps from the answers back to the room on a phone or a short PC
## window, as the game's other screens step out of an inner view first;
## otherwise it skips the question (as Skip does) or, once answered, leaves.
func handle_back() -> bool:
	if _on_answers and not _answered:
		_show_answers(false)
		return true
	if not _answered:
		GameState.skip_media_conference()
	_leave()
	return true


## Closes when embedded; otherwise goes back, or to the hub.
func _leave() -> void:
	if _embedded:
		closed.emit()
		queue_free()
		return
	if Router.can_go_back():
		Router.back()
	else:
		Router.replace("hub")


## The league's names to colour, built on first use.
var _name_index := {}


## The league's names to colour, from this season's lists.
func _league_names() -> Dictionary:
	if _name_index.is_empty() and GameState.season != null:
		_name_index = NameInk.from_lists(GameState.season.lists)
	return _name_index


## The microphone of whoever asks: its flag in the colour it has on the desk in the room, his
## outlet's initials painted on it.
class MicFlag extends Control:
	## The flag's width and height.
	const FLAG := Vector2(34, 24)
	## The flag's colour.
	var ink := Color.WHITE
	## The outlet's initials.
	var letters := ""

	func _init(journalist: String) -> void:
		name = "MicFlag"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(FLAG.x, 44)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ink = FLAGS[maxi(0, MediaConference.JOURNALISTS.keys().find(journalist)) % FLAGS.size()]
		var outlet := str((MediaConference.JOURNALISTS.get(journalist, {}) as Dictionary).get("outlet", ""))
		for word in outlet.split(" ", false):
			letters += word.substr(0, 1)

	func _draw() -> void:
		var mid := size.x / 2.0
		var top := roundf(size.y / 2.0 - 22.0)
		var grip := Color(0.13, 0.13, 0.15)
		# The head, the grip under the flag, then the flag over both.
		draw_circle(Vector2(mid, top + 8.0), 8.0, grip.lightened(0.22))
		draw_arc(Vector2(mid, top + 8.0), 8.0, PI, TAU, 16, grip.lightened(0.5), 1.0, true)
		draw_rect(Rect2(mid - 4.0, top + 34.0, 8.0, 10.0), grip.lightened(0.12))
		var flag := Rect2(Vector2(mid - FLAG.x / 2.0, top + 11.0), FLAG)
		draw_rect(flag, ink)
		draw_rect(Rect2(flag.position + Vector2(0, FLAG.y - 3.0), Vector2(FLAG.x, 3.0)), ink.darkened(0.3))
		var face := UiKit.DISPLAY
		var fs := UiKit.SECONDARY
		var w := face.get_string_size(letters, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(face, Vector2(roundf(mid - w / 2.0), flag.position.y + 16.0), letters, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.readable_on(ink))


## How an answer lands, before its chance: a tick when it lands well, a cross when it does not.
class Lands extends Control:
	## The mark's side.
	const SIDE := 11
	## True for the tick.
	var well := true

	func _init(lands_well: bool) -> void:
		well = lands_well
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiKit.px(SIDE), UiKit.px(SIDE))
		size_flags_vertical = Control.SIZE_FILL

	func _draw() -> void:
		var s := size.x
		var y := roundf((size.y - s) / 2.0)
		var thick := maxf(2.0, s * 0.2)
		draw_set_transform(Vector2(0.0, y))
		if well:
			draw_polyline(PackedVector2Array([Vector2(0.04, 0.55) * s, Vector2(0.36, 0.88) * s, Vector2(0.96, 0.12) * s]),
					UiKit.GOOD, thick, true)
			return
		for x in [0.1, 0.9]:
			draw_line(Vector2(x, 0.1) * s, Vector2(1.0 - x, 0.9) * s, UiKit.BAD, thick, true)


## What a journalist thinks of you as five steps, Hostile at the left to Firm fan at the right, the
## one he is at filled in: the word beside it names it.
class Standing extends Control:
	## A step's side and the gap to the next.
	const STEP := 10.0
	const BETWEEN := 3.0
	## Where he is, -2 to 2.
	var at := 0

	func _init(v: int) -> void:
		at = v
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(5.0 * STEP + 4.0 * BETWEEN, STEP)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		for k in 5:
			var box := Rect2(k * (STEP + BETWEEN), roundf((size.y - STEP) / 2.0), STEP, STEP)
			if k == at - MediaConference.STANDING_MIN:
				draw_rect(box, UiKit.label_ink())
			else:
				draw_rect(box.grow(-0.5), Color(UiKit.MUTED, 0.6), false, 1.0)
