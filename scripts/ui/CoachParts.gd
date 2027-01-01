extends RefCounted
## What the coaching screens draw with (Staff, the coach board, a coach's profile, an offer
## to one): his grades as steps, his loyalty on its plate, what he pushes for, where he works
## in his club's ink, what hiring him does, and what he costs. Loaded by its path; it makes
## no rule and changes nothing.

const Deal := preload("res://scripts/ui/DealParts.gd")


## How many of the four grades a skill has reached: Fair one, Good two, Strong three, Elite four.
static func reached(v: float) -> int:
	return Coaches.GRADES.filter(func(g): return v >= float(g[0])).size()


## A grade drawn: four blocks, as many lit in `ink` as it has reached.
static func steps(v: float, ink: Color, block := Vector2(9, 9)) -> Control:
	return Deal.Steps.new(reached(v), Coaches.GRADES.size(), ink, block)


## The most room a grade takes, drawn in blocks of this size with its word after them.
static func grade_w(block: Vector2, fs := UiKit.SECONDARY) -> float:
	var word := 0.0
	for g in Coaches.GRADES:
		word = maxf(word, UiKit.mark_w(str(g[1]), fs))
	return Coaches.GRADES.size() * (block.x + Deal.Steps.BETWEEN) - Deal.Steps.BETWEEN + UiKit.Space.SNUG + word


## A coach's grades, a line each: what it is, its steps, its word, in columns, so a coach
## can be read down and against the next. `job` adds how he fits it (an office job's one grade
## already says it). Without `drawn` the word
## says it by itself, where the steps have no room.
static func grades(c: Dictionary, job: String, ink: Color, fs := UiKit.SECONDARY, between := UiKit.Space.THIN,
		drawn := true) -> VBoxContainer:
	var rows := []
	for key in Coaches.skill_keys(c):
		rows.append([str(Coaches.SKILL_LABEL[key]), float(Coaches.skill(c, key))])
	if job != "" and Coaches.office(c) == "":
		rows.append(["Fit for this job", Coaches.role_fit(c, job)])
	var wide := 0.0
	for r in rows:
		wide = maxf(wide, words_w(str(r[0]), fs))
	var v := UiKit.vbox(between)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for r in rows:
		var row := grade_row(str(r[0]), float(r[1]), ink, fs, wide)
		row.get_node("Steps").visible = drawn
		v.add_child(row)
	return v


## What a coach is on, "$340k a season", "" for one no club employs.
static func wage(c: Dictionary) -> String:
	if str(c.get("status", "")) != "club" or not c.has("wage") or str(c.get("club", "")) == "" or str(c.get("job", "")) == "":
		return ""
	return "%s a season" % ClubMoney.text(int(c["wage"]), GameState.money_year())


## What he knows best: "Forwards", "Whole game"; "" for a list manager or a head of high performance.
static func specialty(c: Dictionary) -> String:
	if Coaches.office(c) != "":
		return ""
	return str(Coaches.SPEC_LABEL.get(str(c.get("spec", "")), "Whole game"))


## One line of grades(): "Teaching", its steps, "Strong". The words take `wide` of the line, so
## a column of them lines up and each grade stands just after what it is a grade of.
static func grade_row(what: String, v: float, ink: Color, fs := UiKit.SECONDARY, wide := 0.0) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "Grade"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.line(what, fs, UiKit.TEXT)
	l.name = "What"
	l.custom_minimum_size.x = maxf(wide, words_w(what, fs))
	h.add_child(l)
	h.add_child(steps(v, ink, Vector2(11, 10) if fs > UiKit.SECONDARY else Vector2(9, 9)))
	var w := UiKit.line(Coaches.grade(v), fs, UiKit.TEXT, true)
	w.name = "Word"
	h.add_child(w)
	return h


## How wide these words are at a type size, with a pixel to spare.
static func words_w(words: String, fs: int) -> float:
	return ceilf(UiKit.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x) + 1.0


## A figure out of 100 on its plate: the figure, how far along it is with a line across at
## `mark` (none under 0), and the word for it. No narrower than `least` before its text grows.
static func level_plate(v: int, caption: String, mark := -1, ink := UiKit.AUTO_COLOUR, least := 58) -> PanelContainer:
	var p := UiKit.plate(str(v), caption, false, UiKit.NUMBER, ink)
	p.custom_minimum_size.x = UiKit.px(least)
	var col := p.get_child(0) as VBoxContainer
	col.add_theme_constant_override("separation", UiKit.Space.HAIR)
	var bar := UiKit.meter(float(v) / 100.0, UiKit.TEXT if ink == UiKit.AUTO_COLOUR else ink, 5.0, float(mark) / 100.0 if mark >= 0 else -1.0)
	bar.name = "Level"
	col.add_child(bar)
	col.move_child(bar, 1)
	return p


## His loyalty to us, out of 100, in blocks as wide as the loyalty he leaves at: down to the
## first of them, he walks.
static func loyalty_plate(v: int, least := 58) -> PanelContainer:
	var p := level_plate(v, "Loyalty", -1, loyalty_ink(v), least)
	var col := p.get_child(0)
	var bar := col.get_node("Level")
	col.remove_child(bar)
	bar.free()
	var blocks := loyalty_steps(v)
	blocks.name = "Level"
	col.add_child(blocks)
	col.move_child(blocks, 1)
	return p


## His loyalty as those blocks, sharing the width they are given.
static func loyalty_steps(v: int) -> Deal.Steps:
	var one := float(Council.WALK_LINE)
	var s := Deal.Steps.new(float(v) / one, ceili(100.0 / one), loyalty_ink(v), Vector2(6, 6))
	s.across = true
	return s


## The colour of what his loyalty comes to, always beside its word: BAD where he is ready to walk.
static func loyalty_ink(v: int) -> Color:
	if v <= Council.WALK_LINE:
		return UiKit.BAD
	if v <= Council.RESTLESS_LINE:
		return UiKit.EMPH
	return UiKit.GOOD if v >= Council.LOYAL_LINE else UiKit.TEXT


## How loyal he is in a word ("Ready to walk"), named "LoyaltyWord".
static func loyalty_word(v: int, fs := UiKit.SECONDARY) -> Label:
	var w := UiKit.line(Council.loyalty_word(v), fs, loyalty_ink(v), true)
	w.name = "LoyaltyWord"
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return w


## What a man at the table pushes for ("Pushes to win now"), named "Agenda_<job>".
static func pushes(job: String, agenda: String, fs := UiKit.SECONDARY) -> Label:
	var l := UiKit.lbl("Pushes to " + Council.agenda_label(agenda).to_lower(), fs, UiKit.TEXT)
	l.name = "Agenda_" + job
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Where he works now: his job, then his club in its ink on `ground` ("Forwards coach,"
## "Carlton"), or that he is out of work. A club whose name is longer than `room` goes by its short
## one ("Giants"). The words are named "Where".
static func where(c: Dictionary, ground: Color, fs := UiKit.SECONDARY, room := INF) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "Where"
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.add_theme_constant_override("h_separation", UiKit.Space.TIGHT)
	flow.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	var said := Coaches.whereabouts(c)
	var club := str(c.get("club", "")) if str(c.get("status", "")) == "club" else ""
	var named := GameDB.club_name(club) if club != "" else ""
	if named != "" and said.ends_with(named):
		flow.add_child(UiKit.line(said.trim_suffix(named).strip_edges(), fs, UiKit.TEXT))
		if UiKit.mark_w(named, fs) > room:
			named = GameDB.club_short(club)
		flow.add_child(UiKit.line(named, fs, UiKit.club_name_colour(UiKit.club_ink(club, ground)), true))
	else:
		var l := UiKit.lbl(said, fs, UiKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_child(l)
	return flow


## What he does in a job of ours and what comes with him, against an average coach, from the
## rules' own sentences (CoachEffects.hire_lines), at size `fs`. A line is named
## "Stake_<job>_<i>_<k>".
static func hire(c: Dictionary, job: String, i: int, beside: bool, fs := UiKit.SECONDARY) -> BoxContainer:
	var said := CoachEffects.hire_lines(c, job, GameState.season_year)
	var box := UiParts.stakes([], [], beside)
	var k := 0
	for side in ["gain", "cost"]:
		var col := box.get_node("Gain" if side == "gain" else "Cost") as VBoxContainer
		var ink := UiKit.stake_ink("Gain" if side == "gain" else "Consequence")
		for line in said[side]:
			var words := str(line).trim_suffix(".")
			var what := _about(words)
			var row: Control = UiKit.lbl(words, UiKit.SECONDARY, UiKit.TEXT) if what == "" else UiParts.stake(what, words, "", ink)
			row.name = "Stake_%s_%d_%d" % [job, i, k]
			col.add_child(row)
			k += 1
	if fs != UiKit.SECONDARY:
		for l in box.find_children("*", "Label", true, false):
			UiKit.set_font_size(l, fs)
	return box


## The icon for a line of what a coach does (StakeIcons.OF), "" for one with nothing in it.
static func _about(words: String) -> String:
	var t := words.to_lower()
	if t.begins_with("nothing"):
		return ""
	if t.contains("develop"):
		return "development-" if t.contains(" less ") else "development"
	if t.contains("morale"):
		return "morale-" if t.contains(" more ") else "morale"
	return "drill" if t.contains("game plan") else "leaves"


## A coach's name as the way to his profile (`open` is called on a tap): bold, underlined in
## the club's ink as every tappable line of words is.
static func name_button(c: Dictionary, open: Callable, fs := UiKit.NAME) -> Button:
	var b := UiKit.text_action(GameDB.player_display_name(c), fs)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", UiKit.BOLD)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := b.get_theme_stylebox(state).duplicate() as StyleBox
		sb.content_margin_left = 0.0
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect(open)
	return b


## A row that opens something and has keys of its own on it. A key put inside the row's button
## presses the row as well (a press goes on to whatever the key lies in), so here the button `b`
## is the face, and `words`, keys and all, stand over it: a tap goes through them to the row
## everywhere but on a key. The clear space round the words is `left`, `right` and `up_down`.
static func keyed(b: UiParts.RowButton, words: Control, left: int, right: int, up_down: int) -> MarginContainer:
	var both := MarginContainer.new()
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.add_child(b)
	var over := MarginContainer.new()
	over.add_theme_constant_override("margin_left", left)
	over.add_theme_constant_override("margin_right", right)
	over.add_theme_constant_override("margin_top", up_down)
	over.add_theme_constant_override("margin_bottom", up_down)
	over.add_child(words)
	_let_taps_through(over)
	both.add_child(over)
	return both


## Lets a tap pass through everything in `c` but its keys.
static func _let_taps_through(c: Control) -> void:
	if c is BaseButton:
		return
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n in c.get_children():
		if n is Control:
			_let_taps_through(n)
