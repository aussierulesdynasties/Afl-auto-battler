class_name EventCardView
extends RefCounted
## One story card as the coach answers it: title, text, a button per choice with
## its Gain and Consequence lines under it, "See the rule" where a rule exists, and the
## outcome once answered. Shared by the hub (the week's cards) and the
## pre-season stops. `rebuild` redraws the host after an answer; `show_rule`
## opens the rule sheet. `bare`: the card without its own panel, its title
## larger, for the sheet a new card opens in over the hub (HubScene), so it is
## not a box inside a box.


static func build(index: int, narrow: bool, rebuild: Callable, show_rule: Callable, names := {}, bare := false) -> Control:
	var e: Dictionary = GameState.week_events[index]
	var card: Control = UiKit.vbox(0) if bare else UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
	card.name = "WeekEvent" if index == 0 else "WeekEvent_%d" % index
	var v := UiKit.vbox(UiKit.GAP if bare else UiKit.Space.CLOSE)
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
	# On the hub the card's title is a heading, so the card reads as its own
	# section above the week, not as one more line of it (T3.R9).
	var title_fs: int = [UiKit.TITLE if bare else UiKit.H2, UiKit.RATING, UiKit.HERO][big]
	var title := NameInk.label(str(e.get("title", "")), names, title_fs, UiKit.TEXT, true)
	title.name = "EventTitle_%d" % index
	if title is Label:
		(title as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if big > 0:
			(title as Label).add_theme_font_override("font", UiKit.DISPLAY)
	elif big > 0:
		(title as RichTextLabel).add_theme_font_override("normal_font", UiKit.DISPLAY)
		(title as RichTextLabel).add_theme_font_override("bold_font", UiKit.DISPLAY)
	v.add_child(title)
	if not bool(e.get("resolved", false)):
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
		# What leaving it does, from the card's own data: its silent default and that
		# choice's cost, or the price of saying nothing (StoryEngine.silence_line).
		var silence := StoryEngine.silence_line(e) if bool(e.get("story", false)) else str((e.get("unanswered", {}) as Dictionary).get("hint", ""))
		if silence != "":
			var sl := NameInk.label(silence, names, UiKit.SECONDARY, UiKit.TEXT)
			sl.name = "EventSilence_%d" % index
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(sl)
		var opts: Array = e.get("options", [])
		var cells := []
		for i in range(opts.size()):
			var o: Dictionary = opts[i]
			var b := UiKit.btn(str(o.get("label", "")), UiKit.NAME, false)
			b.name = "Event_%d" % i
			b.custom_minimum_size = Vector2(0, 48)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# Every choice wraps its own words: side by side each gets an equal
			# share, and stacked on a phone a long answer at the largest text
			# size ("Take it, with a preseason camp up there") stays on screen.
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.pressed.connect(func():
				GameState.resolve_card(index, i)
				rebuild.call())
			cells.append([b, _stakes_block(index, i, o, e, names, show_rule, card)])
		# On a phone the choices stack, each with its chips under it. Side by side
		# they sit in a grid: the buttons of a row stand as tall as the tallest, so
		# every Gain row starts level with its neighbours; four choices or more go
		# two to a row, so a choice's chips have room to sit side by side.
		if narrow:
			var row := UiKit.vbox(UiKit.Space.WIDER)
			v.add_child(row)
			for cell in cells:
				if cell[1] == null:
					row.add_child(cell[0])
					continue
				var col := UiKit.vbox(UiKit.Space.THIN)
				col.add_child(cell[0])
				col.add_child(cell[1])
				row.add_child(col)
		else:
			var per_row := cells.size() if cells.size() <= 3 else 2
			var grid := GridContainer.new()
			grid.name = "EventChoices_%d" % index
			grid.columns = maxi(1, per_row)
			grid.add_theme_constant_override("h_separation", UiKit.GAP)
			grid.add_theme_constant_override("v_separation", UiKit.Space.THIN)
			v.add_child(grid)
			for r0 in range(0, cells.size(), per_row):
				# Between rows of choices, the same air as between stacked choices.
				if r0 > 0:
					for k in per_row:
						grid.add_child(UiKit.spacer(UiKit.Space.WIDER - 2 * UiKit.Space.THIN))
				for k in per_row:
					grid.add_child(cells[r0 + k][0] if r0 + k < cells.size() else Control.new())
				for k in per_row:
					var blk: Control = cells[r0 + k][1] if r0 + k < cells.size() else null
					grid.add_child(blk if blk != null else Control.new())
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
			# A little air: his word is not one more Gain or Cost line.
			v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
			v.add_child(pv)
	else:
		# What the answer led to, in plain TEXT: an outcome can go either way, so
		# it never wears GOOD (T3.R9).
		var out := UiKit.lbl(str(e.get("outcome", "")), UiKit.BODY, UiKit.TEXT)
		out.name = "EventOutcome_%d" % index
		out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(out)
	return card


## What one choice does, under its button (row 167, director 2026-11-12: "Gain and
## Cost as chips (icon and number, sentence on tap)"): a plain note first, then a
## row of Gain chips and a row of Cost chips, each chip what it moves and by how
## much, then "See the rule" where a rule exists. Same look, same weight on every
## choice. Null when the choice has nothing to show.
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
		# The marker is bold in your club's ink (STYLE-03), level with the chips' first row.
		var item := UiKit.hbox(UiKit.Space.CLOSE)
		var mk := UiKit.lbl("%s:" % ("Consequence" if kind == "cost" else Kind), UiKit.SECONDARY, UiKit.label_ink(), true)
		mk.name = "Event%sMark_%d_%d" % [Kind, index, i]
		mk.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mk.autowrap_mode = TextServer.AUTOWRAP_OFF
		mk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mk.custom_minimum_size = Vector2(UiKit.mark_w("Consequence:"), CHIP_H)
		item.add_child(mk)
		var flow := HFlowContainer.new()
		flow.name = "Event%s_%d_%d" % [Kind, index, i]
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
		flow.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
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
		block.add_child(item)
		last_row = item
	# A chip's sentence opens in a bubble over the card, under its choice's chips,
	# so opening it never makes the card taller (no scroll, ruling 41). One open
	# at a time: a tap opens its chip's, a second tap on the same chip closes it.
	if not said.is_empty():
		var bubble := PanelContainer.new()
		bubble.name = "EventChipBubble_%d_%d" % [index, i]
		bubble.top_level = true
		bubble.z_index = 10
		bubble.visible = false
		# A shadow under it: it lies over the card, not in it. It wears the open
		# chip's outline (2 px TEXT), so the two read as one thing.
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
				UiKit.paint_choice(taps[j], j == k, true)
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


## A chip's height: a thumb's target (guide §1, 44 units).
const CHIP_H := 44.0
## A chip icon's size against SECONDARY text.
const CHIP_ICON := 18


## One stake as a chip (StoryEngine.stakes_chips): its icon, then its figure and
## any condition ("+8% · if we win"); a stake with no figure is its icon alone.
## Outlined like any option you can tap; the open one wears the chosen outline.
static func stake_chip(c: Dictionary) -> Button:
	var words := str(c.get("fig", ""))
	var when := str(c.get("when", ""))
	if when != "":
		words = when if words == "" else "%s · %s" % [words, when]
	var b := UiKit.btn(words, UiKit.SECONDARY)
	b.custom_minimum_size = Vector2(CHIP_H, CHIP_H)
	b.icon = StakeIcons.texture(str(c.get("what", "other")), UiKit.px(CHIP_ICON), UiKit.TEXT)
	b.add_theme_constant_override("icon_max_width", UiKit.px(CHIP_ICON))
	b.add_theme_constant_override("h_separation", UiKit.Space.TIGHT)
	if words == "":
		# An icon alone sits in the middle of its square.
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.set_meta("what", str(c.get("what", "")))
	UiKit.paint_choice(b, false, true)
	return b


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
	var l := UiKit.lbl(text, 15, UiKit.TEXT)
	l.name = "RuleText"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var ok := UiKit.btn("Close", UiKit.NAME, true)
	ok.name = "RuleClose"
	ok.custom_minimum_size = Vector2(0, 48)
	ok.pressed.connect(func(): (box["overlay"] as Control).queue_free())
	(box["footer"] as VBoxContainer).add_child(ok)
