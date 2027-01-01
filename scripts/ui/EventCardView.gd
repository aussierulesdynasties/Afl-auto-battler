class_name EventCardView
extends RefCounted
## One story card as the coach answers it: title, text, a button per choice with
## its Gain and Consequence lines under it, "See the rule" where a rule exists, and the
## outcome once answered. Shared by the hub (the week's cards) and the
## pre-season stops. `rebuild` redraws the host after an answer; `show_rule`
## opens the rule sheet. `bare`: the card without its own panel, its title
## larger, for the sheet a new card opens in over the hub (HubScene), so it is
## not a box inside a box.


## The card for the week's event at index: its heading, its words and its choices (bare: no panel
## round it). `event`: a card that isn't one of the week's, which `answer` takes the choice of
## (OffseasonCards).
static func build(index: int, narrow: bool, rebuild: Callable, show_rule: Callable, names := {}, bare := false,
		event := {}, answer := Callable()) -> Control:
	var e: Dictionary = event if not event.is_empty() else GameState.week_events[index]
	names = Sons.hold_dad(GameState, str(e.get("player_id", "")), names)
	var open := not bool(e.get("resolved", false))
	var card: Control = UiKit.vbox(0) if bare else _panel(open)
	card.name = "WeekEvent" if index == 0 else "WeekEvent_%d" % index
	var v := UiKit.vbox(UiKit.GAP if bare or open else UiKit.Space.TIGHT)
	card.add_child(v)
	# A card dealt in a finals week stands bigger, Grand Final week's biggest (row 167,
	# director 2026-11-12: "finals and Grand Final cards look big"): the week's name
	# over the title in your club's ink, the title in the display face. A title
	# that already names the week ("Grand Final week") goes without it: one
	# thing says it.
	var big := size_of(e)
	# On the sheet the week stands beside the club's name (HubScene._open_event_sheet).
	if names_week(e) and not bare:
		var stage := UiKit.line(stage_name(e), UiKit.NAME if big == 2 else UiKit.SECONDARY, UiKit.label_ink(), true)
		stage.name = "EventStage_%d" % index
		v.add_child(stage)
	# The title is painted like every heading, so the card reads as its own thing on
	# the page (T3.R9). An answered card is a note of what happened: its title drops
	# to a bold line over the outcome.
	var painted := open or bare or big > 0
	var title_fs: int = [(UiKit.TITLE if bare else UiKit.SHEET_TITLE) if open or bare else UiKit.NAME,
			UiKit.RATING, UiKit.HERO][big]
	var title := NameInk.label(str(e.get("title", "")), names, title_fs, UiKit.TEXT, true)
	title.name = "EventTitle_%d" % index
	if title is Label:
		(title as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if painted:
			(title as Label).add_theme_font_override("font", UiKit.DISPLAY)
	elif painted:
		(title as RichTextLabel).add_theme_font_override("normal_font", UiKit.DISPLAY)
		(title as RichTextLabel).add_theme_font_override("bold_font", UiKit.DISPLAY)
	# A story of its own year (YearEvents), once in a career: the year painted large over it.
	if (bare or open) and str(e.get("year_event", "")) != "":
		v.add_child(UiParts.moment(GameState.my_club, str(GameState.season_year), [GameDB.club_name(GameState.my_club)]))
	v.add_child(beside_man(title, man_of(e), 64.0 if bare else (48.0 if open else 36.0)))
	if open and not _talk_case(v, e, names):
		# The story itself is body copy: the coach decides on it (T3.R9; it was 12 px,
		# under the 13 px floor).
		var t := NameInk.label(str(e.get("text", "")), names, UiKit.BODY, UiKit.TEXT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
	if open:
		# What an authored stakes line adds, then what happens if he says
		# nothing, apart from the choices. Full-strength text: it is what a
		# coach decides on.
		if str(e.get("stakes", "")) != "":
			var sk := NameInk.label(str(e["stakes"]), names, UiKit.SECONDARY, UiKit.TEXT)
			sk.name = "EventStakes_%d" % index
			sk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(sk)
		v.add_child(UiKit.spacer(UiKit.Space.HAIR))
		var opts: Array = e.get("options", [])
		var cells := []
		for i in range(opts.size()):
			var o: Dictionary = opts[i]
			# The words start where the gains under them start, so an answer reads
			# down one edge, and wrap: side by side each gets an equal share, and
			# stacked on a phone a long answer at the largest text size ("Take it,
			# with a preseason camp up there") stays on screen.
			var b := UiParts.answer_button(str(o.get("label", "")))
			b.name = "Event_%d" % i
			b.pressed.connect(func():
				if answer.is_valid():
					answer.call(i)
				else:
					GameState.resolve_card(index, i)
				rebuild.call())
			cells.append([b, _stakes_block(index, i, o, e, names, show_rule, card, narrow or opts.size() != 3)])
		# Each answer is one box: its button, then what it gains and costs, so no
		# chip can be read as the next answer's. On a phone the boxes stack. Side by
		# side they sit in a grid of two halves each: the buttons of a row stand as
		# tall as the tallest, so every Gain row starts level with its neighbours;
		# four choices or more go two to a row, so a choice's chips have room to sit
		# side by side.
		if narrow:
			var row := UiKit.vbox(UiKit.GAP)
			v.add_child(row)
			for cell in cells:
				if cell[1] == null:
					row.add_child(cell[0])
					continue
				row.add_child(UiParts.answer_box(cell[0], [cell[1]]))
		else:
			var per_row := cells.size() if cells.size() <= 3 else 2
			var grid := GridContainer.new()
			grid.name = "EventChoices_%d" % index
			grid.columns = maxi(1, per_row)
			grid.add_theme_constant_override("h_separation", UiKit.GAP)
			grid.add_theme_constant_override("v_separation", 0)
			v.add_child(grid)
			for r0 in range(0, cells.size(), per_row):
				# Between rows of choices, the same air as between stacked choices.
				if r0 > 0:
					for k in per_row:
						grid.add_child(UiKit.spacer(UiKit.GAP))
				for k in per_row:
					grid.add_child(_half(cells[r0 + k][0], true) if r0 + k < cells.size() else Control.new())
				for k in per_row:
					grid.add_child(_half(cells[r0 + k][1], false) if r0 + k < cells.size() else Control.new())
		# What leaving it does comes after the answers, as the last way it can go:
		# from the card's own data, its silent default and that choice's cost, or the
		# price of saying nothing (StoryEngine.silence_line).
		var silence := StoryEngine.silence_line(e) if bool(e.get("story", false)) else str((e.get("unanswered", {}) as Dictionary).get("hint", ""))
		if silence != "":
			var sl := NameInk.label(silence, names, UiKit.SECONDARY, UiKit.TEXT)
			sl.name = "EventSilence_%d" % index
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(sl)
		# A council member backing one choice, signed in his own words (the
		# Council, decision 5), then what taking or going against him does.
		var pitch := Council.pitch_lines(e)
		if not pitch.is_empty():
			var pv := UiKit.vbox(UiKit.GAP)
			pv.name = "EventPitch_%d" % index
			# One member's word, or two who clash over the card.
			var n_said := maxi(1, Council.said_count(e))
			for k in n_said:
				var said := NameInk.label(str(pitch[k]), names, UiKit.BODY, UiKit.TEXT)
				said.name = "EventPitchSaid_%d" % index if k == 0 else "EventPitchSaid_%d_%d" % [index, k]
				said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				pv.add_child(said)
			pv.add_child(_advice(index, pitch, n_said, narrow))
			# A bar in your club's ink down its side: his word is not one more Gain or
			# Cost line.
			var quote := UiKit.card(UiKit.AUTO_COLOUR, UiKit.GAP)
			quote.add_child(pv)
			v.add_child(quote)
	else:
		# What the answer led to, in plain TEXT: an outcome can go either way, so
		# it never wears GOOD (T3.R9).
		var out := UiKit.lbl(str(e.get("outcome", "")), UiKit.BODY, UiKit.TEXT)
		out.name = "EventOutcome_%d" % index
		out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(out)
	return card


## The one man of ours a card is about, {} when its words name none or two.
static func man_of(e: Dictionary) -> Dictionary:
	if str(e.get("player_b_id", "")) != "":
		return {}
	var p := GameState.list_player(str(e.get("player_id", "")))
	if p.is_empty():
		return {}
	# The board's cards carry a player their words never mention.
	var words := str(e.get("title", "")) + " " + str(e.get("text", ""))
	var called := GameDB.player_display_name(p)
	return p if words.contains(called.get_slice(" ", 0)) or words.contains(called.get_slice(" ", 1)) else {}


## `head` with the guernsey `p` wears at its left, `side` across; `head` alone for nobody.
static func beside_man(head: Control, p: Dictionary, side := 64.0) -> Control:
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if p.is_empty():
		return head
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := UiKit.hbox(UiKit.Space.PAD)
	row.add_child(UiParts.worn(GameState.my_club, int(p.get("num", 0)), side))
	row.add_child(head)
	return row


## What a talk about a man's new position says, as the card's own words put it (training_dev_talk):
## the week, the weeks, the position, his rating there, his own, then the sentences after.
const TALK_SAYS := "^Week (\\d+) of (\\d+) learning to play as an? (.+?)\\. .+? rates (\\d+) there and (\\d+) in his own spot\\. (.+)$"


## That talk as a picture of the case, into `v`: how far through the weeks he is, his two ratings side
## by side, then what is left to say a point each. False (and nothing added) for any other card.
static func _talk_case(v: VBoxContainer, e: Dictionary, names: Dictionary) -> bool:
	if str(e.get("tid", "")) != "training_dev_talk":
		return false
	var said := RegEx.create_from_string(TALK_SAYS).search(str(e.get("text", "")))
	if said == null:
		return false
	var weeks := UiKit.vbox(UiKit.Space.TIGHT)
	weeks.name = "TalkWeeks"
	weeks.add_child(UiKit.lbl("Week %s of %s learning to play as a %s" % [said.get_string(1), said.get_string(2),
			said.get_string(3)], UiKit.BODY, UiKit.TEXT, true))
	weeks.add_child(UiKit.meter(float(said.get_string(1)) / maxf(1.0, float(said.get_string(2))), UiKit.label_ink(), 8.0))
	v.add_child(weeks)
	v.add_child(UiParts.stat_strip([[said.get_string(4), "As a %s" % said.get_string(3)],
			[said.get_string(5), "In his own spot"]], UiKit.RATING))
	for one in said.get_string(6).trim_suffix(".").split(". "):
		v.add_child(UiParts.point(NameInk.label(one + ".", names, UiKit.BODY, UiKit.TEXT)))
	return true


## Whether a card says which finals week it is dealt in: a card of a finals week whose own title does
## not name it already ("We're in", dealt before the finals, has no week to name).
static func names_week(e: Dictionary) -> bool:
	return size_of(e) > 0 and int((e.get("facts", {}) as Dictionary).get("finals_week", 0)) >= 1 \
			and not str(e.get("title", "")).to_lower().contains(stage_name(e).to_lower())


## What going with or against a member's advice does (Council.pitch_lines from `from` on,
## "Take Kevin's advice: loyalty +4."), a row for each way to go: the way, then each thing
## it moves beside it with its icon, all on the way's own line where the card is wide.
static func _advice(index: int, pitch: Array, from: int, narrow: bool) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "EventAdvice_%d" % index
	var way := ""
	var moves: Container = null
	var ways := pitch.slice(from).map(func(s): return UiKit.FONT.get_string_size(str(s).left(str(s).find(": ")),
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x)
	for k in range(from, pitch.size()):
		var said := str(pitch[k]).trim_suffix(".")
		var at := said.find(": ")
		if moves == null or said.left(at) != way:
			way = said.left(at)
			# At the largest text on a phone what a way moves stands under it, not beside.
			var stacked := UiParts.one_column()
			var row: BoxContainer = UiKit.vbox(UiKit.Space.SLIM) if stacked else UiKit.hbox(UiKit.Space.ROOM)
			v.add_child(row)
			var lead := UiKit.lbl(way, UiKit.SECONDARY, UiKit.TEXT)
			lead.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(lead)
			if narrow:
				lead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				moves = UiKit.vbox(UiKit.Space.SLIM)
			else:
				# Every way takes the widest one's room, so what each moves starts in one column.
				lead.custom_minimum_size.x = ceilf(float(ways.max())) + UiKit.Space.PAD
				moves = HFlowContainer.new()
				moves.add_theme_constant_override("h_separation", UiKit.Space.WIDE)
				moves.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
				moves.mouse_filter = Control.MOUSE_FILTER_IGNORE
			moves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(moves)
		var what := said.substr(at + 2)
		# A figure stays with the word it is a figure of.
		for sign in ["+", "-", "−"]:
			what = what.replace(" " + sign, NameInk.NBSP + sign)
		var up := what.contains("+")
		var line := UiParts.stake("authority" if what.contains("Authority") else ("loyalty" if up else "loyalty-"),
				what.left(1).to_upper() + what.substr(1), "", UiKit.stake_ink("Gain" if up else "Consequence"))
		line.name = "EventPitchStake_%d_%d" % [index, k]
		if not narrow:
			# As wide as its words, so the next one stands beside it.
			(line.find_child("Words", true, false) as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
		moves.add_child(line)
	return v


## The card's own panel: while it waits for you, a line of your club's colour round it; once
## answered, a quiet panel that says how it went.
static func _panel(open: bool) -> PanelContainer:
	var p := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
	if open:
		var sb := p.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		UiKit.rim(sb, UiKit.team_wash())
		p.add_theme_stylebox_override("panel", sb)
	return p


## The upper or the lower half of an answer's card (UiParts.answer_box): side by side the
## two halves are cells of a grid, so the edge between them is left open. The button fills the
## upper one.
static func _half_face(top: bool) -> StyleBoxFlat:
	var sb := UiParts.answer_face()
	if top:
		sb.corner_radius_bottom_left = 0
		sb.corner_radius_bottom_right = 0
		sb.set_content_margin_all(0)
	else:
		sb.corner_radius_top_left = 0
		sb.corner_radius_top_right = 0
		sb.content_margin_left = UiKit.Space.PAD
		sb.content_margin_right = UiKit.Space.PAD
	return sb


## One half of an answer's box in the side-by-side grid: the button, or what it gains
## and costs (null for an answer with nothing to show).
static func _half(content: Control, top: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _half_face(top))
	if content != null:
		if top:
			UiParts.answer_top(content as Button)
		p.add_child(content)
	return p


## What one choice does, under its button: a plain note first, then Gain on the left and
## Consequence on the right, a hairline between (director 2026-12-02: "Side by side, C";
## in a box too narrow for two columns the one stands over the other), each a line that
## says what moves and by how much. A tap anywhere on them opens every line's whole
## sentence in a bubble. Then "See the rule" where a rule exists. Same look, same weight
## on every choice. Null when the choice has nothing to show.
static func _stakes_block(index: int, i: int, o: Dictionary, e: Dictionary, names: Dictionary, show_rule: Callable, card: Control, beside := true) -> Control:
	var stakes := StoryEngine.stakes_chips(o.get("effects", []), e.get("facts", {}))
	var rule_text := str(o.get("rule", ""))
	if stakes.is_empty() and rule_text == "":
		return null
	var block := UiKit.vbox(UiKit.Space.TIGHT)
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var said := []
	var cols: BoxContainer = null
	for kind in ["note", "gain", "cost"]:
		var mine := stakes.filter(func(c): return str(c["kind"]) == kind)
		if mine.is_empty():
			continue
		var Kind := str(kind).capitalize()
		if kind == "note":
			for c in mine:
				var nl := NameInk.label(str(c["text"]), names, UiKit.SECONDARY, UiKit.TEXT)
				nl.name = "EventNote_%d_%d" % [index, i]
				nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				block.add_child(nl)
			continue
		var ink := UiKit.BAD if kind == "cost" else UiKit.GOOD
		# The column's heading, bold in its own ink (UiKit.stake_ink), over its lines.
		var item := UiKit.vbox(UiKit.Space.HAIR)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.size_flags_stretch_ratio = 1.0
		var mk := UiKit.line("Consequence" if kind == "cost" else Kind, UiKit.SECONDARY, ink, true)
		mk.name = "Event%sMark_%d_%d" % [Kind, index, i]
		item.add_child(mk)
		var lines := UiKit.vbox(UiKit.Space.HAIR)
		lines.name = "Event%s_%d_%d" % [Kind, index, i]
		item.add_child(lines)
		for c in mine:
			# One that would crowd the card is told by the tap alone (StoryEngine._chip_specs).
			if not bool(c.get("more", false)):
				var one := stake_line(c)
				one.name = "EventStake_%d_%d_%d" % [index, i, said.size()]
				lines.add_child(one)
			var sl := NameInk.label(str(c["text"]), names, UiKit.SECONDARY, UiKit.TEXT)
			sl.name = "EventStakeText_%d_%d_%d" % [index, i, said.size()]
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			said.append(UiParts.point(sl, ink))
		if cols == null:
			cols = BoxContainer.new()
			cols.vertical = not beside
			cols.add_theme_constant_override("separation", UiKit.Space.ROOM if beside else UiKit.Space.TIGHT)
			cols.name = "EventCols_%d_%d" % [index, i]
		if beside and cols.get_child_count() == 0 and kind == "cost":
			# Nothing gained: its column stays, empty, so a Consequence is always on the right.
			var none := Control.new()
			none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cols.add_child(none)
		if beside and cols.get_child_count() > 0:
			var rule := ColorRect.new()
			rule.color = UiKit.LINE
			rule.custom_minimum_size = Vector2(1, 0)
			cols.add_child(rule)
		cols.add_child(item)
	if cols != null:
		if beside and cols.get_child_count() == 1:
			var empty := Control.new()
			empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cols.add_child(empty)
		block.add_child(tap_to_read(index, i, cols, said, card))
	# The exact rule behind a line is one deliberate tap away.
	if rule_text != "":
		var more := UiKit.text_action("See the rule", UiKit.SMALL)
		more.name = "EventRule_%d" % i
		more.alignment = HORIZONTAL_ALIGNMENT_LEFT
		more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		more.pressed.connect(func(): show_rule.call(rule_text))
		block.add_child(more)
	return block


## A choice's lines as one target: a tap opens all their sentences in a bubble over the
## card, so opening it never makes the card taller (no scroll, ruling 41); a second tap,
## or a tap on the bubble, closes it.
static func tap_to_read(index: int, i: int, cols: Control, said: Array, card: Control) -> Control:
	var holder := MarginContainer.new()
	holder.name = "EventStakes_%d_%d" % [index, i]
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tap := Button.new()
	tap.name = "EventWhy_%d_%d" % [index, i]
	tap.custom_minimum_size = Vector2(0, TAP_H)
	tap.tooltip_text = "What each one means"
	UiKit.feel(tap, "tick")
	holder.add_child(tap)
	var paint := func(on: bool) -> void:
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var sb := UiKit.style(Color(UiKit.TEXT, 0.08 if on or state != "normal" else 0.0), 0, 4)
			sb.set_border_width_all(0)
			sb.set_expand_margin_all(UiKit.Space.THIN)
			tap.add_theme_stylebox_override(state, sb)
	paint.call(false)
	holder.add_child(cols)
	NewsFront._ignore_mouse(cols)
	var mark := InfoMark.new()
	mark.size_flags_horizontal = Control.SIZE_SHRINK_END
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	holder.add_child(mark)
	var bubble := PanelContainer.new()
	bubble.name = "EventBubble_%d_%d" % [index, i]
	bubble.top_level = true
	bubble.z_index = 10
	bubble.visible = false
	# A shadow under it: it lies over the card, not in it. A 2 px TEXT outline.
	var face := UiKit.style(UiKit.SURFACE, UiKit.Space.PAD, UiKit.RADIUS, UiKit.TEXT)
	face.set_border_width_all(2)
	face.shadow_color = Color(0, 0, 0, 0.75)
	face.shadow_size = 12
	face.shadow_offset = Vector2(0, 4)
	bubble.add_theme_stylebox_override("panel", face)
	var lines := UiKit.vbox(UiKit.Space.CLOSE)
	bubble.add_child(lines)
	for s in said:
		lines.add_child(s)
	NewsFront._ignore_mouse(lines)
	holder.add_child(bubble)
	var show := func(on: bool) -> void:
		bubble.visible = on
		paint.call(on)
		if on:
			_float_under(bubble, holder, card)
	tap.pressed.connect(func(): show.call(not bubble.visible))
	# The bubble lies over the choice under it, so a finger on it closes it and never
	# answers the card through it.
	bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	bubble.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			bubble.accept_event()
			show.call(false))
	return holder


## Puts the open bubble under the lines it explains, as wide as they are (at least 260
## units) and inside the card; where that would run past the foot of the screen, it opens
## above them instead.
static func _float_under(bubble: Control, under: Control, card: Control) -> void:
	var area := card.get_global_rect()
	var w := minf(maxf(under.size.x, 260.0), area.size.x)
	bubble.custom_minimum_size = Vector2(w, 0)
	bubble.reset_size()
	bubble.global_position = Vector2(clampf(under.global_position.x, area.position.x, area.end.x - w),
			under.get_global_rect().end.y + UiKit.Space.THIN)
	# The sentences' height is known once they have wrapped at that width.
	for f in 2:
		await bubble.get_tree().process_frame
	if not is_instance_valid(bubble) or not bubble.visible:
		return
	bubble.reset_size()
	# It draws over everything (no box clips it), so only the screen's foot stops it.
	var floor_y := bubble.get_viewport_rect().size.y - UiKit.Space.PAD
	if bubble.get_global_rect().end.y > floor_y:
		bubble.global_position.y = maxf(UiKit.Space.PAD, under.get_global_rect().position.y - bubble.size.y - UiKit.Space.THIN)


## The least a choice's lines stand together: a thumb's target (44 units).
const TAP_H := 44.0


## The mark at the corner of something a tap explains: an "i" in a ring.
class InfoMark extends Control:
	func _init() -> void:
		name = "InfoMark"
		# Never taller than the heading it stands on, so it is clear of the line under that.
		custom_minimum_size = Vector2.ONE * float(mini(UiKit.px(16), 18))
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		# Raised into the edge the tap's own face has, so it ends above the first line under the heading.
		var c := size / 2.0 - Vector2(0, UiKit.Space.THIN)
		var r := size.x / 2.0 - 1.0
		draw_arc(c, r, 0.0, TAU, 32, UiKit.MUTED, 1.5, true)
		draw_rect(Rect2(c.x - 1.0, c.y - r * 0.55, 2.0, 2.0), UiKit.MUTED)
		draw_rect(Rect2(c.x - 1.0, c.y - r * 0.12, 2.0, r * 0.7), UiKit.MUTED)


## What a stake's figure is a figure of, by what it moves (StoryEngine.stakes_chips "what").
const STAKE_OF := {
	"morale": "morale", "opinion": "opinion", "loyalty": "loyalty", "board": "board", "culture": "culture",
	"development": "development", "injury": "injury risk", "legs": "freshness", "slow": "slow start",
	"respect": "Respect", "authority": "Authority", "running": "running", "drill": "game plan",
	"money": "price", "together": "togetherness",
}


## A stake in a few words: its figure and what that is a figure of ("+5% morale"). One
## with no figure says what happens instead, so no line is a bare number.
static func stake_words(c: Dictionary) -> String:
	if c.has("words"):
		return str(c["words"])
	var what := str(c.get("what", "other"))
	if str(c.get("say", "")) != "":
		return str(c["say"])   # a stake that says itself in full (StoryEngine._chip_specs)
	var fig := str(c.get("fig", ""))
	var cost := str(c.get("kind", "gain")) == "cost"
	var text := str(c.get("text", ""))
	var signed := fig.begins_with("+") or fig.begins_with("−") or fig.begins_with("-")
	var words := ("%s %s" % [fig, str(STAKE_OF.get(what, ""))]).strip_edges()
	match what:
		"games":
			words = ("Misses " + fig if fig != "" else "Misses out") if cost else "Cleared to play"
		"injury":
			if fig == "":
				words = "Injury risk" if cost else "No injury risk"
		"promise":
			if fig.ends_with("game") or fig.ends_with("games"):
				words = fig + " promised" if cost else "No promise"
			else:
				words = "A promise" + ("" if fig == "" else ", %s if broken" % fig)
		"role":
			words = fig + (" out of his spot" if cost else " in the role")
		"record":
			words = "On the record"
		"captain":
			words = "Loses the armband" if cost else "New captain"
		"contract":
			words = "He signs on" + ("" if fig == "" else ", %s morale" % fig)
		"leaves":
			words = "Asks for a trade" if text.contains("traded") or text.contains("asks for a trade") else "He leaves"
		"pick":
			words = "Pick " + fig if fig != "" else "A draft pick"
		"bond":
			words = ("A new rival" if cost else "A new bond") if fig == "" else fig + " bonds"
		"money":
			if fig.begins_with("$"):
				words = fig + " a season"
			elif fig == "":
				words = "Against our cap"
			elif cost and not signed:
				words = fig + " dearer"
		"board":
			if fig != "" and not signed and not fig[0].is_valid_int():
				words = fig   # what they tell you, not a figure (a culture crisis's target)
		"together":
			if fig != "" and not signed:
				# A group's step, or the group itself forming.
				words = fig + (" closer to its final word" if fig[0].is_valid_int() else "")
	if words == "" or (fig == "" and what in ["together", "other"]):
		words = text.trim_suffix(".")
	return words


## One stake as a line (StoryEngine.stakes_chips): its icon in GOOD for a Gain and BAD
## for a Consequence (a minus figure's points down), its words in bold ("Words") and,
## under them, what it depends on ("When": "30% chance", "if we win").
static func stake_line(c: Dictionary) -> HBoxContainer:
	var ink := UiKit.GOOD if str(c.get("kind", "gain")) == "gain" else UiKit.BAD
	var what := str(c.get("what", "other"))
	var fig := str(c.get("fig", ""))
	if (fig.begins_with("-") or fig.begins_with("−")) and StakeIcons.OF.has(what + "-"):
		what += "-"
	elif what == "slow":
		what = "slow~"
	return UiParts.stake(what, stake_words(c), str(c.get("when", "")), ink)


## How big a card stands: 0 a card of the home and away season, 1 one dealt in a
## finals week or the one that puts you in them, 2 one dealt in Grand Final week
## (its facts' finals_week, the wildcard series' count: ClubStories.finals_stage).
static func size_of(e: Dictionary) -> int:
	var wk := int((e.get("facts", {}) as Dictionary).get("finals_week", 0))
	# The week you clinch a finals spot stands as a finals card (director 2026-12-02:
	# the "Made the finals" card, "Big").
	if wk == 0 and str(e.get("tid", "")) == "finals_in":
		return 1
	return 2 if wk == 5 else (1 if wk >= 1 and wk <= 4 else 0)


## The finals week a card is dealt in, as the season names it ("Semi Finals").
static func stage_name(e: Dictionary) -> String:
	var wk := int((e.get("facts", {}) as Dictionary).get("finals_week", 0))
	var fmt: String = GameState.season.finals_format() if GameState.season != null else str(SeasonRules.DEFAULT["finals"])
	var names: Array = SeasonRules.WEEK_NAMES.get(fmt, SeasonRules.WEEK_NAMES[SeasonRules.DEFAULT["finals"]])
	var k := wk - (5 - names.size())
	if k >= 1 and k <= names.size():
		return str(names[k - 1])
	return "Grand Final" if wk == 5 else "Finals"


## A host's rule sheet: the exact rule behind a line, closed with one tap.
static func rule_sheet(host: Control, text: String) -> void:
	if host.get_node_or_null("RuleSheet") != null:
		return
	var box := UiKit.modal_box(host, 460.0)
	(box["overlay"] as Control).name = "RuleSheet"
	var v: VBoxContainer = box["body"]
	var l := UiKit.lbl(text, UiKit.BODY, UiKit.TEXT)
	l.name = "RuleText"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var ok := UiKit.btn("Close", UiKit.NAME)
	ok.name = "RuleClose"
	ok.custom_minimum_size = Vector2(0, 48)
	ok.pressed.connect(func(): (box["overlay"] as Control).queue_free())
	(box["footer"] as VBoxContainer).add_child(ok)
