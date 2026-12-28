class_name PlanTiles
extends RefCounted
## The game plans to choose from on Coaching: the List profile strength each runs on (director,
## 2026-10-09: "each strength profile marries to a gameplan") and how well the side knows it, both
## drawn in steps beside their words, so the five compare down the page. A row each, or where the
## page has the room a card each, with what it gives us and what it costs us in columns. And what
## a plan gives and costs us in figures. Facts only: nothing says which plan to pick.

const Deal := preload("res://scripts/ui/DealParts.gd")
const CallParts := preload("res://scripts/ui/match/CallParts.gd")

## plan -> the List profile strength it runs on (PlanFit.NEEDS = ListProfile's
## Contest, Running power, Pressure and Control). Balanced runs on nothing
## in particular.
const PLAN_STRENGTH := {"contest": "contest", "attacking": "running", "defensive": "pressure",
		"controlled": "control"}
## A strength's words (ListProfile), weakest first: how many steps of the drawing each lights.
const STRENGTHS := ["Weak", "Average", "Strong", "Elite"]
## The room a plan's name takes, and the drawn steps before their words, so that both line up.
const NAME_W := 118.0
const STEPS_W := 42.0
## On a card, the room for a plan's name and facts, and how wide its consequence is against its
## gain: it takes more words.
const WHO_W := 204.0
const COST_SHARE := 1.3
## The other way about in a plan's figures at reading size: a gain can run to six lines, each with
## what a list that suits the plan would get.
const GAIN_SHARE := 1.2
## The widest a card's words spread on a full PC, before the text grows.
const CARD_MOST := 940.0


## The words of your side as picked, by strength (ListProfile, against the league).
static func words(profile: Array) -> Dictionary:
	var out := {}
	for row in profile:
		out[str(row["dim"])] = str(row["word"])
	return out


## A plan's strength line: the list dimension it leans on and its word for your list, or "Plays it
## straight" for a plan with none.
static func strength_line(key: String, words_by_dim: Dictionary) -> String:
	if PLAN_STRENGTH.has(key):
		var dim := str(PLAN_STRENGTH[key])
		return "%s · %s" % [ListProfile.LABEL[dim], str(words_by_dim.get(dim, ""))]
	return "Plays it straight"


## The plans one under the other in a column named "ClubPlan", each a button "ClubPlan_<key>" at
## least `least` tall: the plan ("Plan"), its strength ("Strength") and how well the side knows it
## ("Known"). In a column `across` wide where one plan's facts don't fit beside its name, every
## plan's stand under it. A tap makes that plan the club's and calls on_pick(key).
static func column(profile: Array, on_pick := Callable(), least := 48.0, across := INF) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE if least > 44.0 else UiKit.Space.TIGHT)
	v.name = "ClubPlan"
	var by_dim := words(profile)
	var paint := func() -> void:
		for b in v.get_children():
			var on: bool = str(b.name) == "ClubPlan_" + GameState.club_plan
			UiKit.paint_choice(b, on)
			# The plan we play is bold, the others regular.
			(b.find_child("Plan", true, false) as Label).add_theme_font_override("font", UiKit.BOLD if on else UiKit.FONT)
	var under := _face_w(by_dim) > across - 2 * UiKit.Space.ROOM
	for key in GameState.CLUB_PLANS:
		var k := str(key)
		var b := _button(k, least)
		b.row.add_child(_face(k, by_dim, under))
		NewsFront._ignore_mouse(b.row)
		b.pressed.connect(func():
			GameState.set_club_plan(k)
			paint.call()
			if on_pick.is_valid():
				on_pick.call(k))
		v.add_child(b)
	paint.call()
	return v


## The plans as cards that share their column's height, named as column() names them. Each says
## what the plan gives us ("Gives") and what it costs us ("Costs") in words, in two columns under
## heads(), which stand right over the first of them. The one we play lies open: its name and
## facts over opened(key), the figures. A tap makes that plan the club's.
static func cards(profile: Array, opened: Callable) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "ClubPlan"
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var by_dim := words(profile)
	var over := heads()
	v.add_child(over)
	var fill := func() -> void:
		v.move_child(over, 1 if str(GameState.CLUB_PLANS[0]) == GameState.club_plan else 0)
		for b: UiParts.RowButton in v.get_children().filter(func(c): return c is UiParts.RowButton):
			var k := str(b.name).trim_prefix("ClubPlan_")
			var on := k == GameState.club_plan
			# A tap changes two cards. The others stay as they are: filled again, a row keeps the
			# height its words measure before they have their width.
			if b.has_meta("open") and bool(b.get_meta("open")) == on:
				continue
			b.set_meta("open", on)
			UiKit.clear(b.row)
			b.row.add_child(Deal.Capped.new(_open_card(k, by_dim, opened.call(k)) if on else _card(k, by_dim), UiKit.px(CARD_MOST)))
			b.inset(UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.GAP if on else UiKit.Space.TIGHT)
			NewsFront._ignore_mouse(b.row)
			# A tap does nothing more to the plan we play: the names on its card open profiles.
			var fit := b.row.find_child("PlanFit", true, false) as RichTextLabel
			if fit != null:
				NameLink.wire(fit)
			UiKit.paint_choice(b, on)
	for key in GameState.CLUB_PLANS:
		var k := str(key)
		var b := _button(k, 44.0)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			if k != GameState.club_plan:
				GameState.set_club_plan(k)
				fill.call())
		v.add_child(b)
	fill.call()
	return v


## The button of the plan `k`, at least `least` tall, still to be filled.
static func _button(k: String, least: float) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.name = "ClubPlan_" + k
	b.least = least
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = CoachReport.plan_label(k)
	b.inset(UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.Space.TIGHT)
	return b


## The heads of the cards' two columns, standing over them.
static func heads() -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(side, UiKit.Space.ROOM)
	var said := ["Gain", "Consequence"].map(func(w): return UiKit.line(w, UiKit.SECONDARY, UiKit.stake_ink(w), true))
	var row := _across(Control.new(), said[0], said[1], Color.TRANSPARENT)
	row.name = "PlanHeads"
	m.add_child(Deal.Capped.new(row, UiKit.px(CARD_MOST)))
	return m


## A plan's card while we play another: its name over its facts, what it gives us, what it costs us.
static func _card(key: String, by_dim: Dictionary) -> HBoxContainer:
	var who := UiKit.vbox(UiKit.Space.THIN)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var called := UiKit.line(CoachReport.plan_label(key), UiKit.NAME, UiKit.TEXT)
	called.name = "Plan"
	who.add_child(called)
	for f in _facts(key, by_dim):
		who.add_child(f)
	var parts := CoachReport.plan_parts(key)
	var sides := [str(parts.get("gain", "")), str(parts.get("cost", ""))]
	if not parts.has("gain"):
		# Balanced has no words of its own for them: the first line of the match's, which hold no figures.
		sides = GateOdds.plan_texts(key).map(func(t): return "%s." % CallParts.effects(str(t))[0][1])
	var said := []
	for i in 2:
		var l := UiKit.lbl(sides[i], UiKit.BODY, UiKit.TEXT)
		l.name = ["Gives", "Costs"][i]
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		said.append(l)
	return _across(who, said[0], said[1], UiKit.LINE)


## The card of the plan we play: its name with its facts beside it (under it where larger text
## leaves them no room), over `note`.
static func _open_card(key: String, by_dim: Dictionary, note: Control) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var head := HFlowContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("h_separation", UiKit.Space.WIDE)
	head.add_theme_constant_override("v_separation", UiKit.Space.THIN)
	v.add_child(head)
	var called := UiKit.line(CoachReport.plan_label(key), UiKit.H2, UiKit.HEAD, true)
	called.name = "Plan"
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(called)
	for f in _facts(key, by_dim):
		head.add_child(f)
	# Nothing, one gap further on: the facts keep clear of the ticked corner.
	head.add_child(Control.new())
	v.add_child(note)
	return v


## A card's three columns, with a thin rule in `rule` before each side.
static func _across(who: Control, gain: Control, cost: Control, rule: Color) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.custom_minimum_size.x = UiKit.px(WHO_W)
	h.add_child(who)
	for side: Control in [gain, cost]:
		var line := ColorRect.new()
		line.color = rule
		line.custom_minimum_size.x = 1
		h.add_child(line)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(side)
	cost.size_flags_stretch_ratio = COST_SHARE
	return h


## What stands beside a plan's name: the strength it runs on ("Strength") and, once the club has
## drilled, how well the side knows it ("Known").
static func _facts(key: String, by_dim: Dictionary) -> Array:
	var out := [steps_fact("Strength", strength_line(key, by_dim),
			STRENGTHS.find(str(by_dim.get(PLAN_STRENGTH.get(key, ""), ""))) + 1, STRENGTHS.size())]
	if GameState.plan_known_shown():
		# Low, medium and high, and part of the way to the next (PreSeason's fluency, 0 to 2).
		out.append(steps_fact("Known", GameState.plan_known_line(key),
				1.0 + GameState.plan_fluency(GameState.my_club, key), 3))
	return out


## How wide the widest plan's row is with its facts beside its name.
static func _face_w(by_dim: Dictionary) -> float:
	return UiKit.px(NAME_W) + UiKit.Space.ROOM + STEPS_W + UiKit.Space.CLOSE + _words_w(by_dim)


## How wide the widest thing said of any plan is.
static func _words_w(by_dim: Dictionary) -> float:
	var widest := 0.0
	for key in GameState.CLUB_PLANS:
		var said := [strength_line(str(key), by_dim)]
		if GameState.plan_known_shown():
			said.append(GameState.plan_known_line(str(key)))
		for t: String in said:
			widest = maxf(widest, UiKit.FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x)
	return ceilf(widest)


## A plan's row: its name, then its facts, which go `under` the name where the rows are too narrow
## for both.
static func _face(key: String, by_dim: Dictionary, under: bool) -> Container:
	var flow: Container = UiKit.vbox(UiKit.Space.THIN) if under else HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flow.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	flow.add_theme_constant_override("v_separation", UiKit.Space.THIN)
	var called := UiKit.line(CoachReport.plan_label(key), UiKit.BODY, UiKit.TEXT)
	called.name = "Plan"
	called.custom_minimum_size.x = UiKit.px(NAME_W)
	called.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flow.add_child(called)
	var facts := UiKit.vbox(UiKit.Space.THIN)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_child(facts)
	# Every plan's words take the widest one's room, so the steps after them line up.
	var words_w := _words_w(by_dim)
	for f in _facts(key, by_dim):
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(f.get_child(0) as Control).custom_minimum_size.x = words_w
		facts.add_child(f)
	return flow


## Something said in words (the Label named `node`), then how far up its steps it is, so the steps
## read as those words': `lit` of `of`. None lit draws no steps and leaves their room.
static func steps_fact(node: String, said: String, lit: float, of: int) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var drawn := Control.new() if lit <= 0.0 else Deal.Steps.new(lit, of, UiKit.label_ink())
	drawn.custom_minimum_size.x = STEPS_W
	drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.line(said, UiKit.SECONDARY, UiKit.TEXT)
	l.name = node
	h.add_child(l)
	h.add_child(drawn)
	return h


# -- What a plan gives and costs ----------------------------------------------------------

## A plan's gains for our side today, a line each: [[icon, words, what a list that suits the plan
## would get], ...]. GateOdds writes those sizes after the last gain, in the order the gains name
## theirs; here each stands with its own.
static func gains(text: String) -> Array:
	var lines := Array(text.split("\n", false))
	var suits := []
	if not lines.is_empty() and str(lines[-1]).begins_with("("):
		suits = _sizes(str(lines.pop_back()))
	var out := []
	for l in lines:
		var e: Array = CallParts.effects(str(l))[0]
		var mine := []
		for i in _sizes(str(l)).size():
			if not suits.is_empty():
				mine.append(suits.pop_front())
		out.append([e[0], e[1], ", ".join(mine)])
	return out


## The percentages in a sentence, in order.
static func _sizes(text: String) -> Array:
	return RegEx.create_from_string("\\d+(\\.\\d+)?%").search_all(text).map(func(m: RegExMatch): return m.get_string())


## What the plan `key` gives us ("PlanGain") and costs us ("PlanCost"), sized for the side `sq`:
## a line of size `fs` for each effect, the gains with what they would be for a list that suits the
## plan. One over the other unless `beside`. Balanced has the two sides too.
static func stakes(key: String, sq: Squad, beside: bool, fs := UiKit.SECONDARY) -> BoxContainer:
	var t := GateOdds.plan_texts_for(sq, key)
	var box := BoxContainer.new()
	box.name = "PlanStakes"
	box.vertical = not beside
	box.add_theme_constant_override("separation", UiKit.Space.ROOM if beside else UiKit.GAP)
	var gain := gains(str(t[0]))
	var cost: Array = CallParts.effects(str(t[1]))
	var against := gain.any(func(g): return str(g[2]) != "")
	for side in [["PlanGain", "Gain", gain, against], ["PlanCost", "Consequence", cost, false]]:
		if beside and box.get_child_count() > 0:
			var rule := ColorRect.new()
			rule.color = UiKit.LINE
			rule.custom_minimum_size.x = 1
			box.add_child(rule)
		var ink := UiKit.stake_ink(str(side[1]))
		var col := UiKit.vbox(UiKit.Space.THIN)
		col.name = str(side[0])
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var held: Control = Deal.Capped.new(col, _gains_wide(gain, fs)) if beside and side[3] else col
		if fs > UiKit.SECONDARY and str(side[1]) == "Gain":
			held.size_flags_stretch_ratio = GAIN_SHARE
		box.add_child(held)
		var head := UiKit.hbox(UiKit.Space.CLOSE)
		head.name = "StakeHeads"
		var mark := UiKit.line(str(side[1]), fs, ink, true)
		mark.name = "Mark"
		mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(mark)
		if side[3]:
			head.add_child(UiKit.line("If our list suited it", UiKit.FINE, UiKit.TEXT))
		col.add_child(head)
		for e in side[2]:
			col.add_child(_effect(e, ink, fs))
	return box


## How wide the gains stand with each on one line: a wider column still has what a list that suits
## the plan would get right after the words it belongs to.
static func _gains_wide(gain: Array, fs: int) -> float:
	var widest := 0.0
	for g in gain:
		widest = maxf(widest, UiKit.mark_w(str(g[1]), fs) + UiKit.mark_w(str(g[2]), fs))
	return UiKit.px(UiParts.STAKE_ICON) + widest + 3.0 * UiKit.Space.CLOSE


## One effect of a plan: its icon in the side's ink, the sentence with its size in bold, and at
## the end of a gain's line what a list that suits the plan would get ("Suits"); words of size `fs`.
static func _effect(e: Array, ink: Color, fs: int) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = "Effect"
	var pic := CallParts.icon(str(e[0]), UiParts.STAKE_ICON, ink)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(pic)
	var said := CallParts.sentence(str(e[1]), {}, fs)
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(said)
	if str(e[2]) != "":
		var suits := UiKit.line(str(e[2]), fs, UiKit.TEXT, true)
		suits.name = "Suits"
		suits.custom_minimum_size.y = UiKit.px(UiParts.STAKE_ICON)
		suits.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		suits.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(suits)
	return h
