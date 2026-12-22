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
## round it).
static func build(index: int, narrow: bool, rebuild: Callable, show_rule: Callable, names := {}, bare := false) -> Control:
	var e: Dictionary = GameState.week_events[index]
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
	# A big card dealt before the finals ("We're in") has no week to name.
	var in_finals := int((e.get("facts", {}) as Dictionary).get("finals_week", 0)) >= 1
	if big > 0 and in_finals and not str(e.get("title", "")).to_lower().contains(stage_name(e).to_lower()):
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
	v.add_child(title)
	if open:
		# The story itself is body copy: the coach decides on it (T3.R9; it was 12 px,
		# under the 13 px floor).
		var t := NameInk.label(str(e.get("text", "")), names, UiKit.BODY, UiKit.TEXT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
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
			var b := UiKit.btn(str(o.get("label", "")), UiKit.NAME, false)
			b.name = "Event_%d" % i
			b.custom_minimum_size = Vector2(0, 48)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# The words start where the gains under them start, so an answer reads
			# down one edge.
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			for state in ["normal", "hover", "pressed", "hover_pressed"]:
				var face := b.get_theme_stylebox(state).duplicate() as StyleBox
				face.content_margin_left = UiKit.Space.PAD
				face.content_margin_right = UiKit.Space.PAD
				b.add_theme_stylebox_override(state, face)
			# Every choice wraps its own words: side by side each gets an equal
			# share, and stacked on a phone a long answer at the largest text
			# size ("Take it, with a preseason camp up there") stays on screen.
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.pressed.connect(func():
				GameState.resolve_card(index, i)
				rebuild.call())
			cells.append([b, _stakes_block(index, i, o, e, names, show_rule, card)])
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
				var box := PanelContainer.new()
				box.mouse_filter = Control.MOUSE_FILTER_PASS
				box.add_theme_stylebox_override("panel", _answer_box(true, true))
				var col := UiKit.vbox(UiKit.Space.THIN)
				col.add_child(cell[0])
				col.add_child(cell[1])
				box.add_child(col)
				row.add_child(box)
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
			var pv := UiKit.vbox(UiKit.Space.THIN)
			pv.name = "EventPitch_%d" % index
			# One member's word, or two who clash over the card.
			var n_said := maxi(1, Council.said_count(e))
			for k in n_said:
				var said := NameInk.label(str(pitch[k]), names, UiKit.SECONDARY, UiKit.TEXT)
				said.name = "EventPitchSaid_%d" % index if k == 0 else "EventPitchSaid_%d_%d" % [index, k]
				said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				pv.add_child(said)
			for k in range(n_said, pitch.size()):
				var sl := UiKit.lbl(str(pitch[k]), UiKit.SMALL, UiKit.TEXT)
				sl.name = "EventPitchStake_%d_%d" % [index, k]
				sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				pv.add_child(sl)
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


## The card's own panel: while it waits for you, your club's colour along its top; once
## answered, a quiet panel that says how it went.
static func _panel(open: bool) -> PanelContainer:
	var p := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
	if open:
		var sb := p.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		sb.border_width_top = UiKit.SHEET_EDGE
		sb.border_color = UiKit.team_wash()
		p.add_theme_stylebox_override("panel", sb)
	return p


## The box an answer stands in, or its upper or lower half (side by side the two halves
## are cells of a grid, so the edge between them is left open).
static func _answer_box(top: bool, foot: bool) -> StyleBoxFlat:
	var sb := UiKit.style(UiKit.PANEL_ALT, UiKit.GAP, UiKit.RADIUS)
	sb.set_border_width_all(0)
	if not top:
		sb.corner_radius_top_left = 0
		sb.corner_radius_top_right = 0
		sb.content_margin_top = UiKit.Space.TIGHT
	if not foot:
		sb.corner_radius_bottom_left = 0
		sb.corner_radius_bottom_right = 0
		sb.content_margin_bottom = 0
	return sb


## One half of an answer's box in the side-by-side grid: the button, or what it gains
## and costs (null for an answer with nothing to show).
static func _half(content: Control, top: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _answer_box(top, not top))
	if content != null:
		p.add_child(content)
	return p


## What one choice does, under its button (row 167, director 2026-11-12: "Gain and
## Cost as chips (icon and number, sentence on tap)"): a plain note first, then
## Gain on the left and Consequence on the right, a hairline between (director
## 2026-12-02: "Side by side, C"), each chip what it moves and by how much, then
## "See the rule" where a rule exists. Same look, same weight on every choice.
## Null when the choice has nothing to show.
static func _stakes_block(index: int, i: int, o: Dictionary, e: Dictionary, names: Dictionary, show_rule: Callable, card: Control) -> Control:
	var chips := StoryEngine.stakes_chips(o.get("effects", []), e.get("facts", {}))
	var rule_text := str(o.get("rule", ""))
	if chips.is_empty() and rule_text == "":
		return null
	var block := UiKit.vbox(UiKit.Space.THIN)
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var said := []
	var taps := []
	var last_row: Control = null
	var cols: HBoxContainer = null
	for kind in ["note", "gain", "cost"]:
		var mine := chips.filter(func(c): return str(c["kind"]) == kind)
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
		# The column's heading, bold in its own ink (UiKit.stake_ink), over its chips. No
		# gap under it: a 44-unit chip already leaves air above its tag, and a gap
		# here makes the tallest card (Homesick) scroll on a phone.
		var item := UiKit.vbox(0)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mk := UiKit.lbl("Consequence" if kind == "cost" else Kind, UiKit.SECONDARY, UiKit.BAD if kind == "cost" else UiKit.GOOD, true)
		mk.name = "Event%sMark_%d_%d" % [Kind, index, i]
		mk.autowrap_mode = TextServer.AUTOWRAP_OFF
		item.add_child(mk)
		var flow := HFlowContainer.new()
		flow.name = "Event%s_%d_%d" % [Kind, index, i]
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
		# Rows of chips touch: each 44-unit target draws a 32-unit tag, so the
		# tags still stand 12 apart.
		flow.add_theme_constant_override("v_separation", 0)
		item.add_child(flow)
		for c in mine:
			var chip := stake_chip(c)
			chip.name = "EventChip_%d_%d_%d" % [index, i, taps.size()]
			flow.add_child(chip)
			taps.append(chip)
			var sl := NameInk.label(str(c["text"]), names, UiKit.SECONDARY, UiKit.TEXT)
			sl.name = "EventChipText_%d_%d_%d" % [index, i, said.size()]
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl.visible = false
			said.append(sl)
		# Gain on the left, Consequence on the right, a hairline between.
		if cols == null:
			cols = UiKit.hbox(UiKit.Space.PAD)
			cols.name = "EventCols_%d_%d" % [index, i]
			block.add_child(cols)
			var gain_col := VBoxContainer.new()
			gain_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cols.add_child(gain_col)
			var line := ColorRect.new()
			line.color = UiKit.LINE
			line.custom_minimum_size = Vector2(1, 0)
			cols.add_child(line)
			var cost_col := VBoxContainer.new()
			cost_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cols.add_child(cost_col)
		cols.get_child(0 if kind == "gain" else 2).add_child(item)
		last_row = cols
	# A chip too long for its column wraps its words, as the choices above do.
	if cols != null:
		var fit := func(): _fit_chips(taps)
		cols.resized.connect(func(): fit.call_deferred())
	# A chip's sentence opens in a bubble over the card, under its choice's chips,
	# so opening it never makes the card taller (no scroll, ruling 41). One open
	# at a time: a tap opens its chip's, a second tap on the same chip closes it.
	if not said.is_empty():
		var bubble := PanelContainer.new()
		bubble.name = "EventChipBubble_%d_%d" % [index, i]
		bubble.top_level = true
		bubble.z_index = 10
		bubble.visible = false
		# A shadow under it: it lies over the card, not in it. A 2 px TEXT outline.
		var sb := UiKit.style(UiKit.SURFACE, UiKit.Space.PAD, UiKit.RADIUS, UiKit.TEXT)
		sb.set_border_width_all(2)
		sb.shadow_color = Color(0, 0, 0, 0.75)
		sb.shadow_size = 12
		sb.shadow_offset = Vector2(0, 4)
		bubble.add_theme_stylebox_override("panel", sb)
		var lines := UiKit.vbox(UiKit.Space.THIN)
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble.add_child(lines)
		for sl in said:
			lines.add_child(sl)
			(sl as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		block.add_child(bubble)
		# Opens chip k's sentence, or closes the bubble (k = -1).
		var show_said := func(k: int) -> void:
			for j in range(said.size()):
				(said[j] as Control).visible = j == k
				_paint_chip(taps[j], j == k)
			bubble.visible = k >= 0
			if k >= 0:
				_float_under(bubble, taps[k], last_row, card)
		for k in range(taps.size()):
			(taps[k] as Button).pressed.connect(func():
				show_said.call(-1 if (said[k] as Control).visible else k))
		# The bubble lies over the choice under it, so a finger on it closes it and
		# never answers the card through it.
		bubble.mouse_filter = Control.MOUSE_FILTER_STOP
		bubble.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
				bubble.accept_event()
				show_said.call(-1))
	# The exact rule behind a line is one deliberate tap away.
	if rule_text != "":
		var more := UiKit.text_action("See the rule", UiKit.SMALL)
		more.name = "EventRule_%d" % i
		more.alignment = HORIZONTAL_ALIGNMENT_LEFT
		more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		more.pressed.connect(func(): show_rule.call(rule_text))
		block.add_child(more)
	return block


## Puts an open chip sentence under its choice's chips, as wide as they are (at
## least 260 units) and inside the card; where that would run past the foot of
## the screen, it opens above the tapped chip instead.
static func _float_under(bubble: Control, chip: Control, under: Control, card: Control) -> void:
	var area := card.get_global_rect()
	var w := minf(maxf(under.size.x, 260.0), area.size.x)
	bubble.custom_minimum_size = Vector2(w, 0)
	bubble.reset_size()
	bubble.global_position = Vector2(clampf(under.global_position.x, area.position.x, area.end.x - w),
			under.get_global_rect().end.y + UiKit.Space.THIN)
	# The sentence's height is known once it has wrapped at that width.
	for f in 2:
		await bubble.get_tree().process_frame
	if not is_instance_valid(bubble) or not bubble.visible:
		return
	bubble.reset_size()
	# It draws over everything (no box clips it), so only the screen's foot stops it.
	var floor_y := bubble.get_viewport_rect().size.y - UiKit.Space.PAD
	if bubble.get_global_rect().end.y > floor_y:
		bubble.global_position.y = maxf(UiKit.Space.PAD, chip.get_global_rect().position.y - bubble.size.y - UiKit.Space.THIN)


## A chip stands on one line where its column has room for it. Where the column
## has less (the largest text on a phone: "−3% · 15% chance if we lose" needs
## 235 of a 193 px column), it takes the column's width and wraps its words onto
## a second line, as a choice's button does, so the card never runs past the
## screen's edge. Runs each time the chips' row is laid out again.
static func _fit_chips(chips: Array) -> void:
	for c in chips:
		var b := c as Button
		if not is_instance_valid(b) or not b.is_inside_tree() or b.text == "":
			continue
		if not b.has_meta("one_line"):
			b.set_meta("one_line", b.get_combined_minimum_size().x)
		# The page may already run past the screen because of this chip: that much
		# of the column's width is not really there. The scene itself keeps the
		# window's width; it is a container inside it that grows past the edge.
		var edge := 0.0
		var up: Node = b.get_parent()
		while up is Control:
			edge = maxf(edge, (up as Control).get_global_rect().end.x)
			up = up.get_parent()
		var over := maxf(0.0, edge - UiKit.view_width(b))
		var room := (b.get_parent() as Control).size.x - over
		var fits := room >= float(b.get_meta("one_line"))
		b.autowrap_mode = TextServer.AUTOWRAP_OFF if fits else TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = CHIP_H if fits else maxf(CHIP_H, floorf(room))


## A chip's height: a thumb's target (guide §1, 44 units).
const CHIP_H := 44.0
## A chip icon's size against SECONDARY text, and its line.
const CHIP_ICON := 21
## The width of a chip icon's line.
const CHIP_STROKE := 2.3


## One stake as a chip (StoryEngine.stakes_chips): its icon, then its figure and
## any condition ("+8% · if we win"); a stake with no figure is its icon alone.
## A tinted tag (director 2026-12-02: "Tinted tag, B"): the icon in GOOD for a
## Gain and BAD for a Consequence, a minus figure's icon pointing down, the
## figure bold in TEXT.
static func stake_chip(c: Dictionary) -> Button:
	var words := str(c.get("fig", ""))
	var when := str(c.get("when", ""))
	if when != "":
		words = when if words == "" else "%s · %s" % [words, when]
	var b := UiKit.btn(words, UiKit.SECONDARY)
	b.custom_minimum_size = Vector2(CHIP_H, CHIP_H)
	var ink := UiKit.GOOD if str(c.get("kind", "gain")) == "gain" else UiKit.BAD
	var what := str(c.get("what", "other"))
	var fig := str(c.get("fig", ""))
	if (fig.begins_with("-") or fig.begins_with("−")) and StakeIcons.OF.has(what + "-"):
		what += "-"
	elif what == "slow":
		what = "slow~"
	b.icon = StakeIcons.texture(what, UiKit.px(CHIP_ICON), ink, CHIP_STROKE)
	b.add_theme_constant_override("icon_max_width", UiKit.px(CHIP_ICON))
	b.add_theme_constant_override("h_separation", UiKit.Space.TIGHT)
	b.add_theme_font_override("font", UiKit.BOLD)
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(s, UiKit.TEXT)
	if words == "":
		# An icon alone sits in the middle of its square.
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.set_meta("what", str(c.get("what", "")))
	b.set_meta("ink", ink)
	UiKit.feel(b, "tick")
	_paint_chip(b, false)
	return b


## A chip's tag: its ink at 20% (32% open) on a 32-unit tag inside its 44-unit
## target, the open one outlined 2 px in its ink. The outline is drawn on the
## tag, so opening a chip never moves its row.
static func _paint_chip(b: Button, on: bool) -> void:
	var ink: Color = b.get_meta("ink", UiKit.TEXT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ink, 0.32 if on else 0.20)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 10
	# The tag stands 6 units inside the target, top and bottom; its words keep 4
	# more clear of the tag's edge. One line stays in its 44-unit target (its
	# words and these margins come to less); a chip that wraps its words grows
	# tall enough for its tag to hold every line.
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.expand_margin_top = -6
	sb.expand_margin_bottom = -6
	if on:
		sb.set_border_width_all(2)
		sb.border_color = ink
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(s, sb)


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
	var ok := UiKit.btn("Close", UiKit.NAME, true)
	ok.name = "RuleClose"
	ok.custom_minimum_size = Vector2(0, 48)
	ok.pressed.connect(func(): (box["overlay"] as Control).queue_free())
	(box["footer"] as VBoxContainer).add_child(ok)
