class_name InterviewScene
extends Control
## The new coach's appointment interview (row 119): his name, then seven
## questions from the press pack, one at a time. Answers show nothing while
## he gives them; at the end the two archetypes they add up to are named with
## everything they do. It cannot be skipped. It comes once the club is taken,
## before the first pick (director, 2026-11-11: "its meant to go before the
## draft"); the draft and the hub both route here while GameState.interview_due.

## Set by the draft board when it sends the coach here: Continue goes back to
## it, a finished draft included (its Finish step is still to come).
static var back_to_draft := false

const Lay := preload("res://scripts/ui/LayOut.gd")

## The room fills the screen and the page sits on a sheet at its foot: the sheet
## never covers more than this share of the screen (a longer page scrolls inside
## it), so the coach above always shows.
const SHEET_MAX := 0.6
## The same at the largest text, where the longest question and its four answers need more of it.
const SHEET_MAX_LARGE := 0.82
## The figure sheet is never drawn larger than its own pixels (screen units per
## sheet pixel): a bigger screen gets more room around the coach, not a blurred one.
const FIGURE_CAP := 1.0
## On a wide screen the page keeps to this width, in the middle of the sheet.
const SHEET_W := 900.0
## A page this much shorter than the last does not move the room's camera.
const SHEET_SLACK := 48.0

## The current page's column, inside the scroll.
var _root: VBoxContainer
## Outside the scroll: the page's one action never sits half under the fold.
var _foot: VBoxContainer
## The screen's column: the room showing, then the sheet.
var _frame: VBoxContainer
## The sheet, and the column of the page and its foot on it.
var _sheet: PanelContainer
var _page: VBoxContainer
## The scroll the page sits in.
var _scroll: ScrollContainer
## The press room (MediaConferenceVignette, the same room as every press
## conference), behind the pages. Its size is the screen's, never the page's, and
## it stays through every page, so the coach walks in and sits down once.
var _stage: Control
## The press conference room drawn behind the pages.
var _room: MediaConferenceVignette
## True on a wide or tall screen.
var _wide := false
## The sheet height the room is framed to, and the screen size it was for.
var _sheet_shown := -1.0
## The sheet's size when the room was last framed.
var _sheet_for := Vector2.ZERO
## The answer picked for each question so far, by index.
var _picks := []
## The coach's name.
var _name := ""


## Leaves when no interview is due; otherwise builds the room and the sheet, then asks his
## name, or the first question when he has one.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not GameState.interview_due or GameState.coach_club() == "":
		_leave()
		return
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	add_child(ClubBackdrop.new().setup(GameState.coach_club()))
	_wide = ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self))
	if GameState.vignettes_on():
		_stage = Control.new()
		_stage.name = "InterviewStage"
		_stage.clip_contents = true
		add_child(_stage)
		_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The room behind, edge to edge; the page on a sheet at its foot.
	_frame = UiKit.vbox(0)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := Control.new()
	view.name = "InterviewRoomView"
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.add_child(view)
	_sheet = PanelContainer.new()
	_sheet.name = "InterviewSheet"
	_frame.add_child(_sheet)
	if _stage == null:
		# No room drawn (scenes off): the page stands in the middle, not at the
		# foot of an empty screen.
		var under := Control.new()
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		under.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_frame.add_child(under)
	var margin := MarginContainer.new()
	UiKit.apply_insets(margin, UiKit.Space.COLUMN)
	margin.add_theme_constant_override("margin_top", UiKit.Space.PAD)
	_sheet.add_child(margin)
	_page = UiKit.vbox(UiKit.Space.PAD)
	margin.add_child(_page)
	if _wide:
		_page.custom_minimum_size.x = minf(SHEET_W, UiKit.view_width(self) - 2.0 * UiKit.Space.COLUMN)
		_page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_root = UiKit.vbox(UiKit.Space.PAD)
	_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll = UiKit.scroll(_root)
	_page.add_child(_scroll)
	_foot = UiKit.vbox(UiKit.GAP)
	_page.add_child(_foot)
	if _stage != null:
		_room = MediaConferenceVignette.open(_stage, GameState.coach_club())
		_room.figure_cap = FIGURE_CAP
	resized.connect(_fit)
	_name = GameState.coach_name
	if _name == "":
		_name_page()
	else:
		_question()


## Empties the sheet for the next page. `step` is the question it asks (0 first), whose place in
## the seven is drawn along the sheet's top edge; without one that edge is the plain one every
## sheet has.
func _turn_page(step := -1) -> void:
	# Out of the tree now, so the next page's nodes keep their names.
	for box in [_root, _foot]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_foot.visible = false
	_sheet.add_theme_stylebox_override("panel", SheetFace.new(step, Archetypes.QUESTIONS.size(),
			UiKit.club_ink(GameState.coach_club())))


## The sheet is as tall as its page (up to SHEET_MAX of the screen, then the
## page scrolls), so the room shows above it with no empty block. The room itself
## is the screen's size whatever the page; only its camera tilts.
func _fit() -> void:
	# A frame first, so the wrapped labels report their real height; then once more, for the page
	# the scroll bar had narrowed.
	for again in 2:
		await get_tree().process_frame
		if not is_inside_tree() or _root == null:
			return
		_size_sheet()


## How much taller the sheet is than its page.
func _around() -> float:
	return _sheet.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y


## How tall a page may be before it scrolls.
func _page_room() -> float:
	var share := SHEET_MAX if UiKit.text_scale <= 1.15 else SHEET_MAX_LARGE
	return _frame.size.y * (share if _stage != null else 1.0) - _around()


## Gives the sheet its page's height, and frames the room above it.
func _size_sheet() -> void:
	var around := _around()
	_scroll.custom_minimum_size.y = minf(_root.get_combined_minimum_size().y, _page_room())
	if _stage == null:
		return
	# The camera frames the room down to the sheet's edge. It holds still while a
	# page is within SHEET_SLACK of the last framing (the press pack's backs fill a
	# shorter page's edge), so most questions do not move it; a taller page, or one
	# much shorter (the name page, the verdict), tilts it there.
	var tall := around + _scroll.custom_minimum_size.y
	if _sheet_for != Vector2(_frame.size):
		_sheet_for = Vector2(_frame.size)
		_sheet_shown = -1.0
	if _sheet_shown < 0.0 or tall > _sheet_shown or tall < _sheet_shown - SHEET_SLACK:
		_sheet_shown = tall
	_room.scene_bottom = _frame.size.y - _sheet_shown


## How much of a guernsey's square stands empty on each side of it.
const CREST_AIR := 0.2


## A painted title with your club's guernsey before it, the guernsey's own edge in line with the page's.
func _title(text: String, crest := 40.0) -> void:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	var held := Control.new()
	held.custom_minimum_size = Vector2(crest * (1.0 - CREST_AIR * 2.0), crest)
	held.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge := UiKit.club_marker(GameState.coach_club(), crest)
	badge.position.x = -crest * CREST_AIR
	badge.size = Vector2(crest, crest)
	held.add_child(badge)
	h.add_child(held)
	var t := UiKit.sheet_title(text)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	_root.add_child(h)


## The first page: the club wants to announce its new coach; asks his name.
func _name_page() -> void:
	_turn_page()
	_title("%s want to announce their new senior coach" % GameDB.club_name(GameState.coach_club()))
	var ask := UiKit.vbox(UiKit.Space.CLOSE)
	ask.add_child(UiKit.lbl("What's your name?", UiKit.BODY, UiKit.TEXT, true))
	var field := UiKit.search_field("", "Your name")
	field.name = "CoachName"
	field.max_length = 28
	field.custom_minimum_size.y = 48
	ask.add_child(field)
	_root.add_child(ask)
	var go := UiKit.btn("Face the press", UiKit.NAME, true)
	go.name = "InterviewStart"
	go.disabled = true
	field.text_changed.connect(func(t: String): go.disabled = t.strip_edges() == "")
	go.pressed.connect(func():
		_name = field.text.strip_edges()
		GameState.coach_name = _name
		_question())
	_act(null, go)


## The page's one action at the foot of the sheet, `words` beside it (over it on a phone).
func _act(words: Control, go: Button) -> void:
	_foot.visible = true
	UiParts.foot(_foot, words, [go], _wide)
	_fit()


## The next question with the journalist asking it and the answers to pick, or the reveal after
## the last.
func _question() -> void:
	var i := _picks.size()
	if i >= Archetypes.QUESTIONS.size():
		_reveal()
		return
	_turn_page(i)
	var q: Dictionary = Archetypes.QUESTIONS[i]
	_root.add_child(_asker(str(q["j"]), "Question %d of %d" % [i + 1, Archetypes.QUESTIONS.size()]))
	var text := str(q["q"]).replace("<Name>", _name).replace("<Club>", GameDB.club_name(GameState.coach_club())) \
			.replace("<Rival>", _beaten())
	var asked := UiKit.lbl(text, UiKit.SHEET_TITLE, UiKit.TEXT, true)
	asked.name = "InterviewQuestion"
	_root.add_child(asked)
	var answers: Array = q["answers"]
	# A wide screen sets the answers two by two, so all four sit above the fold.
	var grid := GridContainer.new()
	grid.columns = 2 if UiKit.view_width(self) > UiKit.view_height(self) else 1
	grid.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	grid.add_theme_constant_override("v_separation", UiKit.GAP)
	_root.add_child(grid)
	for a in range(answers.size()):
		var b := UiParts.answer_button(str(answers[a][1]))
		b.name = "InterviewAnswer%d" % a
		b.pressed.connect(func():
			_picks.append(a)
			_question())
		grid.add_child(b)
	_fit()


## Who asks, as at every press conference: his microphone's flag, his name and his outlet, and at
## the right how far in the interview is.
func _asker(journalist: String, count: String) -> HBoxContainer:
	var known: Dictionary = MediaConference.JOURNALISTS.get(journalist, {})
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.add_child(PressScene.MicFlag.new(journalist))
	var who := HFlowContainer.new()
	who.name = "InterviewByline"
	who.add_theme_constant_override("h_separation", UiKit.GAP)
	who.add_theme_constant_override("v_separation", 0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(UiKit.line(str(known.get("name", "")), UiKit.H2, UiKit.TEXT, true))
	var outlet := UiKit.line(str(known.get("outlet", "")), UiKit.SMALL, UiKit.MUTED)
	outlet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(outlet)
	h.add_child(who)
	var at := UiKit.line(count, UiKit.SMALL, UiKit.TEXT)
	at.name = "InterviewCount"
	at.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(at)
	return h


## The candidate you beat for the job: a free former senior coach, under the
## name every other screen gives him (real names only, director 2026-11-12),
## the same one for the same club.
func _beaten() -> String:
	var ids := GameState.coaches.keys()
	ids.sort()
	for cid in ids:
		var c: Dictionary = GameState.coaches[cid]
		if str(c.get("status", "")) == "free" and bool(c.get("former_sc", false)) and GameDB.player_display_name(c) != "Player":
			var held_here := false
			for st in c.get("stints", []):
				held_here = held_here or str(st[0]) == GameState.coach_club()
			if not held_here:
				return GameDB.player_display_name(c)
	return "a long list of names"


## How tall the club's guernsey stands by the reveal's heading.
const REVEAL_CREST := 96.0


## Finishes the interview and names his two archetypes, each with what it gains and what it costs
## (side by side on a wide screen), then Continue.
func _reveal() -> void:
	var arch := GameState.finish_interview(_picks)
	_turn_page()
	_title("The kind of coach you are", REVEAL_CREST)
	var both := BoxContainer.new()
	both.vertical = not _wide
	both.add_theme_constant_override("separation", UiKit.Space.PAD if _wide else UiKit.GAP)
	_root.add_child(both)
	for set_key in ["s", "p"]:
		both.add_child(_archetype(str(arch["held"][set_key]), set_key))
	var go := UiKit.btn("Continue", UiKit.NAME, true)
	go.name = "InterviewDone"
	go.pressed.connect(_leave)
	_act(UiKit.lbl("How you coach from here can change both, a season at a time.", UiKit.BODY, UiKit.TEXT), go)
	# What each does reads as large as the page has the room for.
	var says := both.find_children("*", "Label", true, false).filter(func(l): return l.has_meta("says"))
	for l in says:
		UiKit.set_font_size(l, UiKit.BODY)
	# The words at the foot take their room out of the page's, so they have to be placed first.
	Lay.out(_sheet)
	if Lay.needs(_root, _root.size.x) > _page_room():
		for l in says:
			UiKit.set_font_size(l, UiKit.SECONDARY)


## One archetype on a card: its name, the plan it holds on, what it gains beside what it costs, and
## what he is on any other plan.
func _archetype(id: String, set_key: String) -> PanelContainer:
	var card := UiKit.card(UiKit.club_ink(GameState.coach_club()))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(UiKit.GAP)
	card.add_child(v)
	var gain := plain_points(str(Archetypes.UPSIDE.get(id, "")))
	var cost := plain_points(str(Archetypes.COST.get(id, "")))
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	top.add_theme_constant_override("v_separation", 0)
	var head := UiKit.heading(str(Archetypes.NAME.get(id, id)), UiKit.TITLE)
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.name = "Archetype_" + set_key
	top.add_child(head)
	if str(gain[0]) != "":
		var on := UiKit.line(str(gain[0]), UiKit.BODY, UiKit.TEXT, true)
		on.name = "On"
		on.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(on)
	v.add_child(top)
	var sides := UiKit.hbox(UiKit.Space.ROOM)
	v.add_child(sides)
	for side in [["Gain", gain], ["Consequence", cost]]:
		if sides.get_child_count() > 0:
			var rule := ColorRect.new()
			rule.color = UiKit.LINE
			rule.custom_minimum_size = Vector2(1, 0)
			sides.add_child(rule)
		var ink := UiKit.stake_ink(str(side[0]))
		var col := UiKit.vbox(UiKit.Space.THIN)
		col.name = str(side[0])
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = 1.0
		sides.add_child(col)
		var mark := UiKit.line(str(side[0]), UiKit.SECONDARY, ink, true)
		mark.set_meta("says", true)
		col.add_child(mark)
		for said in side[1][1]:
			var words := UiKit.lbl(str(said), UiKit.SECONDARY, UiKit.TEXT)
			words.set_meta("says", true)
			col.add_child(UiParts.point(words, ink))
	if set_key == "s":
		var off := UiKit.lbl(Archetypes.OFF_PLAN, UiKit.SECONDARY, UiKit.TEXT)
		off.set_meta("says", true)
		v.add_child(off)
	return card


## An archetype's line as [the plan it holds on ("On High Press", or ""), what it does point by
## point], so it reads down instead of across: "On High Press you kick fewer of your own, gain
## less ground and burn more legs." gives three points.
static func plain_points(line: String) -> Array:
	var rest := line.trim_suffix(".")
	var on := ""
	if rest.begins_with("On "):
		for word in [" you ", " your "]:
			var at := rest.find(word)
			if at > 0 and (on == "" or at < on.length()):
				on = rest.substr(0, at)
		rest = rest.substr(on.length()).strip_edges()
	var out: PackedStringArray = []
	for bit in rest.split(", "):
		if bit.begins_with("whichever ") and not out.is_empty():
			out[-1] += ", " + bit
			continue
		# "gain less ground and burn more legs" is two things; "penalties and reports" is one.
		var pair := RegEx.create_from_string(" and (?=(they|your|leave|burn|gain) )").sub(bit, "\n", true)
		for one in pair.split("\n"):
			var said := one.trim_prefix("and ")
			out.append(said.substr(0, 1).to_upper() + said.substr(1))
	return [on, out]


## Back to the draft board when the draft is still to come, else the hub.
func _leave() -> void:
	var from_draft := back_to_draft and GameState.draft != null
	back_to_draft = false
	if from_draft or (GameState.draft != null and not GameState.draft.is_finished() and GameState.coach_club() != ""):
		Router.replace("draft")
	else:
		Router.replace("hub" if GameState.season != null else "main")


## It cannot be skipped: Back does nothing here.
func handle_back() -> bool:
	return true


## The sheet's surface under its top edge in the club's colour, as every sheet has it; while he is
## asked, the edge is cut into one length for each question, those reached in the club's colour.
class SheetFace extends StyleBox:
	## The gap between two lengths.
	const CUT := 4.0
	## How deep its marks are.
	const DEEP := 4
	## The question being asked (0 first; -1 for none), how many there are, and the edge's colour.
	var step := -1
	var steps := 1
	var ink := Color.WHITE

	func _init(at: int, of: int, edge: Color) -> void:
		step = at
		steps = of if at >= 0 else 1
		ink = edge
		content_margin_top = DEEP
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
			set_content_margin(side, 0)

	func _draw(item: RID, rect: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(item, rect, UiKit.PANEL)
		var long := (rect.size.x - CUT * float(steps - 1)) / float(steps)
		for k in steps:
			var at := Rect2(rect.position + Vector2(float(k) * (long + CUT), 0), Vector2(long, DEEP))
			RenderingServer.canvas_item_add_rect(item, at, ink if k <= maxi(step, 0) else UiKit.LINE)
