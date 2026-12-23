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
## The rules paragraph's tap, shut and open (row 167).
const RULES_SEE := "See the rules"
## The rules tap's words while the rules show.
const RULES_HIDE := "Hide the rules"
## A PC window shorter than this (960 x 540) sets the answers a size smaller and
## takes the phone's two stages.
const SHORT_PC := 600.0
## The split bar: its height, the gap between its two sides, a side's ink on the
## gate, and the empty track a side shows after the answer when it did not land.
const ODDS_H := 12.0
## The gap between the split bar's two sides (px).
const ODDS_GAP := 3.0
## A side's ink on the split bar before the answer.
const ODDS_SIDE := Color(1, 1, 1, 0.55)
## The empty track's colour on the split bar.
const ODDS_TRACK := Color(1, 1, 1, 0.14)

## True when laid over a hub through embed().
var _embedded := false
## The screen's column.
var _root: VBoxContainer
## The column of the question, answers and outcome.
var _column: VBoxContainer
## The Skip button at the top.
var _top_skip: Button
## The scroll the column sits in.
var _sheet: ScrollContainer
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
	_root = UiKit.vbox(UiKit.GAP)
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
		var where := where_text(GameState.media_conference)
		if where != "":
			var w := UiKit.lbl(where, UiKit.SMALL, UiKit.MUTED)
			w.name = "MediaWhere"
			w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_root.add_child(w)
		if GameState.vignettes_on():
			scene = _phone_room()
		else:
			_column = UiKit.vbox(UiKit.Space.OPEN)
			_column.name = "MediaAnswers"
			_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_sheet = UiKit.scroll(_column)
			_root.add_child(_sheet)
	var shown := _question(wide)
	if _room_stage != null:
		# The room's stage shows the question and "Answer"; the answers and Skip
		# wait for it.
		var waits := func(it): return str(it.name).begins_with("MediaAnswerGroup_") or it.name in ["MediaAnswerGrid", "MediaSkip"]
		_answer_parts = shown.filter(waits)
		shown = shown.filter(func(it): return not _answer_parts.has(it))
		for it in _answer_parts:
			(it as Control).visible = false
		_answer_go = UiKit.btn("Answer", UiKit.BODY, true)
		_answer_go.name = "MediaAnswerGo"
		_answer_go.custom_minimum_size = Vector2(160 if wide else 0, 48)
		if wide:
			_answer_go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_answer_go.pressed.connect(_show_answers.bind(true))
		_column.add_child(_answer_go)
		shown.append(_answer_go)
	for it in shown:
		(it as Control).visible = scene == null
	if scene != null:
		scene.ready_for_question.connect(func():
			for it in shown:
				if is_instance_valid(it):
					(it as Control).visible = true)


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
		if UiKit.view_height(self) < SHORT_PC:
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
	_sheet = UiKit.scroll(_column)
	_sheet.size_flags_vertical = Control.SIZE_FILL if scene != null else Control.SIZE_EXPAND_FILL
	_root.add_child(_sheet)
	if scene != null:
		_root.resized.connect(_fit_wide)
		_column.minimum_size_changed.connect(_fit_wide)
	return scene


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
	_column = UiKit.vbox(UiKit.Space.ROOM)
	_column.name = "MediaAnswers"
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet = UiKit.scroll(_column)
	_sheet.size_flags_vertical = Control.SIZE_FILL
	_root.add_child(_sheet)
	_root.resized.connect(_fit_wide)
	_column.minimum_size_changed.connect(_fit_wide)
	return scene


## The second stage on a phone or a short PC window (the question and the
## answers, the room put away), or back to the room.
func _show_answers(on: bool) -> void:
	if _room_stage == null or _answered:
		return
	_on_answers = on
	_room_stage.visible = not on
	_answer_go.visible = not on
	for it in _answer_parts:
		if is_instance_valid(it):
			(it as Control).visible = on
	_sheet.scroll_vertical = 0
	_fit_wide.call_deferred()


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
		if c != _sheet and c.name != "MediaConferenceStage":
			fixed += (c as Control).get_combined_minimum_size().y
	var gaps := _root.get_theme_constant("separation") * float(maxi(shown - 1, 0))
	_sheet.custom_minimum_size.y = minf(_column.get_combined_minimum_size().y, _root.size.y - fixed - gaps)


## Skip on the left (a word, not an arrow: it says what leaving does), the
## title in the middle.
func _bar() -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "MediaBar"
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_skip = UiKit.btn("Skip", UiKit.BODY)
	_top_skip.name = "MediaTopSkip"
	_top_skip.flat = true
	_top_skip.custom_minimum_size = Vector2(56, 44)
	_top_skip.pressed.connect(func(): handle_back())
	h.add_child(_top_skip)
	var t := UiKit.heading("Press conference", UiKit.TITLE)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(t)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(56, 0)
	h.add_child(pad)
	return h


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
	# A short PC window (960 x 540) sets the answers a size smaller.
	var short := wide and UiKit.view_height(self) < SHORT_PC
	# Who asks stays pinned on screen while the answers scroll (row 167,
	# director 2026-11-12: "the asking journalist pinned on screen"): his line
	# sits outside the scrolling page, above it.
	var pin := UiKit.vbox(UiKit.Space.THIN)
	pin.name = "MediaJournalistPin"
	_root.add_child(pin)
	# On a phone over the room, on a PC under the band.
	_root.move_child(pin, (_room_stage if _room_stage != null and not wide else _sheet).get_index())
	if wide or _room_stage != null:
		pin.visibility_changed.connect(_fit_wide)
	var prompt := UiKit.vbox(UiKit.Space.CLOSE)
	prompt.name = "MediaPrompt"
	_column.add_child(prompt)
	var j := str(GameState.media_conference.get("journalist", ""))
	_journalist = j
	var jd: Dictionary = MediaConference.JOURNALISTS.get(j, {})
	var standing_row: HBoxContainer = null
	# Who asks, in bold, his outlet beside it.
	var who := HFlowContainer.new()
	who.name = "MediaByline"
	who.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	if wide:
		# On a PC the round and the opponent sit at the right of his line.
		var line := UiKit.hbox(UiKit.Space.GUTTER)
		pin.add_child(line)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(who)
		var where := where_text(GameState.media_conference)
		if where != "":
			var w := UiKit.lbl(where, UiKit.SMALL, UiKit.MUTED)
			w.name = "MediaWhere"
			w.autowrap_mode = TextServer.AUTOWRAP_OFF
			w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(w)
	else:
		pin.add_child(who)
	if jd.is_empty():
		who.add_child(UiKit.lbl(str(GameState.media_conference.get("by", "Journalist")), UiKit.H2, UiKit.TEXT, true))
	else:
		var n := UiKit.lbl(str(jd.get("name", "")), UiKit.H2, UiKit.TEXT, true)
		n.name = "MediaJournalist"
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		who.add_child(n)
		var o := UiKit.lbl("· " + str(jd.get("outlet", "")), UiKit.SMALL, UiKit.MUTED)
		o.name = "MediaOutlet"
		o.autowrap_mode = TextServer.AUTOWRAP_OFF
		o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		who.add_child(o)
		# How he stands with you, and what it does to every answer (director
		# 2026-11-06): the word in bold, its effect under it. No good/bad colour.
		# The rules tap sits at the end of this line, the rules opening under it.
		var v := GameState.press_standing(j)
		standing_row = UiKit.hbox(UiKit.Space.GUTTER)
		standing_row.name = "MediaStandingRow"
		pin.add_child(standing_row)
		var sw := UiKit.lbl(OPINION % MediaConference.standing_word(v), UiKit.BODY, UiKit.TEXT, true)
		sw.name = "MediaStandingWord"
		sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		standing_row.add_child(sw)
		var sl := UiKit.lbl(standing_effect_line(j, v), UiKit.SMALL, UiKit.TEXT)
		sl.name = "MediaStanding"
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.visible = sl.text != ""
		pin.add_child(sl)
	var q := NameInk.label(GameState.press_question_text(), _league_names(), UiKit.H1 if wide else UiKit.H2, UiKit.TEXT, wide)
	q.name = "MediaQuestion"
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_child(q)
	# The Stats Geek reads your record (ruling 5.48): the record itself, shown.
	var record := GameState.press_record_line()
	if record != "":
		var rl := UiKit.lbl(record, UiKit.BODY if wide else UiKit.SMALL, UiKit.TEXT)
		rl.name = "MediaRecord"
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prompt.add_child(rl)
	# How long the moves last and what his personality does to their size,
	# said once here rather than under every answer (director 2026-11-07),
	# behind a tap (row 167, director 2026-11-12: "the rules paragraph behind a
	# tap"). A second tap puts it away.
	var rules := UiKit.lbl(MediaConference.rules_line(j), UiKit.SMALL, UiKit.TEXT)
	rules.name = "MediaRules"
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.visible = false
	var see := UiKit.text_action(RULES_SEE, UiKit.SMALL)
	see.name = "MediaRulesTap"
	see.pressed.connect(func():
		rules.visible = not rules.visible
		see.text = RULES_HIDE if rules.visible else RULES_SEE)
	if standing_row != null:
		# At the end of his opinion line; the rules open in the pinned strip.
		see.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		see.size_flags_horizontal = Control.SIZE_SHRINK_END
		standing_row.add_child(see)
		pin.add_child(rules)
		if wide or _room_stage != null:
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
	if wide:
		grid = GridContainer.new()
		grid.name = "MediaAnswerGrid"
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
		grid.add_theme_constant_override("v_separation", UiKit.Space.ROOM)
		_column.add_child(grid)
		shown.append(grid)
	for i in range(opts.size()):
		var group := UiKit.vbox(UiKit.Space.CLOSE if wide else UiKit.Space.THIN)
		group.name = "MediaAnswerGroup_%d" % i
		if grid != null:
			group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(group)
		else:
			_column.add_child(group)
			shown.append(group)
		var b := UiKit.btn(str((opts[i] as Dictionary).get("label", "")), UiKit.H2 if wide else UiKit.BODY)
		b.name = "MediaAnswer_%d" % i
		# 44 on a phone (the same pick): still a thumb's height.
		b.custom_minimum_size = Vector2(0, (48 if short else 56) if wide else 44)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		NameInk.dress_button(b, _league_names())
		b.pressed.connect(_answer.bind(i))
		group.add_child(b)
		# Both ways it can land, their odds and sizes (bible §4), in the page's
		# own ink: the coach is deciding on it. The odds as a split bar (row 167,
		# director 2026-11-12), each side's odds at its end and what it does under
		# it; what moves either way and the twists under that.
		var fs := UiKit.BODY if wide and not short else UiKit.SMALL
		var parts := GameState.press_odds_parts(i)
		var odds := split_bar(int(parts.get("chance", 50)), "MediaAnswerOdds_%d" % i)
		group.add_child(odds)
		var words := UiKit.hbox(UiKit.Space.GUTTER)
		words.name = "MediaAnswerWays_%d" % i
		for side in ["a", "b"]:
			var w := NameInk.label(keep_figures(str(parts.get(side, ""))), _league_names(), fs, UiKit.TEXT)
			w.name = "MediaAnswerWay_%d_%s" % [i, side]
			w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# Both ways start on one line, however many lines the other takes.
			w.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			if side == "b":
				w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			words.add_child(w)
		group.add_child(words)
		var rest: PackedStringArray = parts.get("rest", PackedStringArray())
		if not rest.is_empty():
			var more := NameInk.label(MediaConference.SEP.join(rest), _league_names(), fs, UiKit.TEXT)
			more.name = "MediaAnswerLine_%d" % i
			more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			group.add_child(more)
	var skip := UiKit.btn("Skip, say nothing", UiKit.BODY)
	skip.name = "MediaSkip"
	skip.flat = not wide
	skip.custom_minimum_size = Vector2(0, 44)
	if wide:
		# Sized to its words.
		skip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	skip.pressed.connect(func():
		GameState.skip_media_conference()
		_leave())
	_column.add_child(skip)
	shown.append(skip)
	return shown


## "Every answer to him is 5% more likely to land well." ("" when even.)
static func standing_effect_line(journalist: String, v: int) -> String:
	if v == 0:
		return ""
	return "Every answer to %s is %d%% %s likely to land well." % [
			"her" if MediaConference.is_woman(journalist) else "him",
			absi(v) * MediaConference.STANDING_ODDS, "more" if v > 0 else "less"]


## An answer's odds as a split bar (row 167, director 2026-11-12: "odds as split
## bars"; drawn as the team stats' split bars, 2.106: each side's figure at its
## end, the bar split by each side's share). Both sides take one plain ink:
## neither is called the better. With `landed` ("a" or "b") it is the result's
## meter: the side that happened is filled (moving it is the caller's, once it
## is on screen: move_meter), the other side is left empty and its figure dim.
static func split_bar(chance_a: int, node_name: String, landed := "") -> HBoxContainer:
	var share: Array = [clampi(chance_a, 0, 100), 100 - clampi(chance_a, 0, 100)]
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = node_name
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := Control.new()
	bar.name = node_name + "Bar"
	bar.custom_minimum_size = Vector2(0, ODDS_H)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cut := float(share[0]) / 100.0
	for k in 2:
		var key: String = ["a", "b"][k]
		var fig := UiKit.line("%d%%" % share[k], UiKit.SMALL, UiKit.TEXT if landed in ["", key] else UiKit.MUTED, true)
		fig.name = "%sFig_%s" % [node_name, key]
		fig.custom_minimum_size.x = 40.0
		fig.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if k == 0 else HORIZONTAL_ALIGNMENT_RIGHT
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
		track.color = ODDS_TRACK
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_child(track)
		track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var fill := ColorRect.new()
		fill.name = "Fill"
		fill.color = ODDS_SIDE if landed == "" else UiKit.TEXT
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_child(fill)
		fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fill.anchor_right = 1.0 if landed in ["", key] else 0.0
		if k == 0:
			h.add_child(fig)
			h.add_child(bar)
		else:
			h.add_child(fig)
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
	if _top_skip != null and is_instance_valid(_top_skip):
		# Gone once answered, its space kept so the title stays centred.
		_top_skip.disabled = true
		_top_skip.modulate.a = 0.0
		_top_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var out := UiKit.vbox(UiKit.GAP)
	out.name = "MediaOutcome"
	_column.add_child(out)
	# Air between his pinned opinion line and what you said: two things, not one.
	out.add_child(UiKit.spacer(UiKit.Space.PAD))
	var quote := NameInk.label("You said: “%s”" % said, _league_names(), UiKit.BODY, UiKit.TEXT)
	quote.name = "MediaSaid"
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.add_child(quote)
	var parts := outcome_parts(str(landed.get("line", "")))
	var head := UiKit.lbl(str(parts[0]), UiKit.H2, UiKit.TEXT, true)
	head.name = "MediaOutcomeLine"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.add_child(head)
	# The odds it was answered on, the side that happened filling (row 167).
	# It replaces the "It was a 35% chance." line: one thing says it.
	var meter := split_bar(int(landed.get("chance", 50)), "MediaOutcomeMeter", str(landed.get("landed", "a")))
	if ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self)):
		# On a PC as wide as the answer's own bar was (one of the two columns).
		var half := UiKit.hbox(UiKit.Space.GUTTER)
		half.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		half.add_child(meter)
		var empty := Control.new()
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		half.add_child(empty)
		out.add_child(half)
	else:
		out.add_child(meter)
	move_meter(meter, str(landed.get("landed", "a")))
	# The pinned line says how he stands with you now.
	var st: Array = landed.get("standing", []) if landed.get("standing") is Array else []
	if st.size() == 2:
		var sw := _root.find_child("MediaStandingWord", true, false) as Label
		if sw != null:
			sw.text = OPINION % MediaConference.standing_word(int(st[1]))
		var sl := _root.find_child("MediaStanding", true, false) as Label
		if sl != null:
			sl.text = standing_effect_line(_journalist, int(st[1]))
			sl.visible = sl.text != ""
	for row in press_outcome_rows(landed, str(parts[1])):
		var l := UiKit.lbl(str(row[1]), UiKit.SMALL, UiKit.TEXT)
		l.name = str(row[0])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		out.add_child(l)
	var ok := UiKit.btn("Continue", UiKit.NAME, true)
	ok.name = "MediaOutcomeDone"
	ok.custom_minimum_size = Vector2(0, 48)
	if ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self)):
		# On a PC, sized to its word, at the right as Continue sits.
		ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.pressed.connect(_leave)
	out.add_child(ok)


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
