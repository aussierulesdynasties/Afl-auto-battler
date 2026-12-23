class_name DepartmentMoney
extends RefCounted
## The off-season Budget tab (row 193): what our football department may spend and where it
## goes, then the three departments, each with a step down and a step up at the two sides of
## what it costs and does now. What each coach is paid and every club's money stand beside
## them on a full PC, or a tap away; the board's money and the rules are always a tap away.
## Figures come from ClubMoney and ClubBudget; nothing here works out money or an effect of
## its own.

const Deal := preload("res://scripts/ui/DealParts.gd")
## What our money goes on, in the bar's order: [book key, label]. What is left is the headline.
const PARTS := [["wages", "Coaches"], ["dials", "Departments"], ["tax", "Tax"]]
## The department columns of the clubs' table, short enough for a phone.
const SHORT := {"recruiting": ["Recruiting", "Recruit"], "development": ["Develop"], "high_performance": ["High perf"]}
## The icon of each department's facts, in _facts' order: StakeIcons.OF, or "range" (RANGE).
const FACT_ICON := {
	"recruiting": ["range", "other", "other", "range"],
	"development": ["development"],
	"high_performance": ["legs", "running", "other", "drill"],
}
## How far out a read can be: an arrow both ways between two posts, on StakeIcons' grid.
const RANGE := '<path d="M3 5v14" /> <path d="M21 5v14" /> <path d="M7 12h10" /> <path d="m10 9-3 3 3 3" /> <path d="m14 9 3 3-3 3" />'
## The department with the least to say: on a PC its column has room for more under it.
const SHORTEST := "development"


## Fills `body`; `wide` on a PC, `short` on a low one. `hooks` are what its buttons call:
## "change" with (area, level), and "open" with the page a tap opens over this one: "rules",
## "pitch" (the board), "coaches" or "clubs".
static func fill(body: VBoxContainer, wide: bool, short: bool, hooks: Dictionary) -> void:
	var open: Callable = hooks["open"]
	if not wide:
		body.add_theme_constant_override("separation", UiKit.GAP)
		body.add_child(_money(false, open))
		_note(body)
		var asked := _board(open)
		if asked != null:
			body.add_child(asked)
		body.add_child(_bars_say())
		for area in ClubBudget.AREA_ORDER:
			body.add_child(_department(area, hooks["change"], false))
		body.add_child(_coaches_row(open))
		body.add_child(_clubs_row(open))
		return
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", UiKit.Space.CLOSE if short else UiKit.GAP)
	if short:
		body.add_child(_money(true, open, true))
		_notes(body, true)
		# In a window as small as a television's these rows need a line for each of their facts.
		var one_line := UiKit.view_width(body) >= 900.0
		var three := _departments(hooks["change"], true, [_board(open, one_line), _coaches_row(open, one_line), _clubs_row(open, one_line)])
		three.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_child(three)
		return
	# A full PC: our money, the departments with the board under the shortest of them, and the
	# wages at the left, every club down the right.
	var across := UiKit.hbox(UiKit.Space.PAD)
	across.name = "BudgetColumns"
	across.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(across)
	var left := UiKit.vbox(UiKit.GAP)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 2.6
	across.add_child(left)
	left.add_child(_money(true, open))
	_notes(left)
	var board := _board(open, false, true)
	if board != null:
		board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var three := _departments(hooks["change"], false, [board])
	three.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(three)
	var wages := _panel("BudgetCoaches", "Coach wages", _your_wage(), "WageYours")
	coaches(wages, true, 3)
	left.add_child(wages.get_parent())
	var league := _panel("BudgetClubs", "Every club", "Richest first, same rules for all", "Side", "Richest first, same rules")
	clubs(league, true)
	(league.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	across.add_child(league.get_parent())


## A titled panel of the full PC page, with a few words right beside the title (`side`, on a
## label called `side_name`; one line of them, said as `shorter` where larger type needs it, when
## that is given). Gives back the box its content goes in.
static func _panel(called: String, title: String, side := "", side_name := "Side", shorter := "") -> VBoxContainer:
	var p := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM)
	p.name = called
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	p.add_child(v)
	var head := UiKit.hbox(UiKit.Space.COLUMN)
	v.add_child(head)
	var name := UiKit.heading(title, UiKit.H2)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(name)
	if side != "":
		var l: Label = UiKit.lbl(side, UiKit.SECONDARY, UiKit.TEXT) if shorter == "" \
				else UiKit.fit_line(PackedStringArray([side, shorter]), UiKit.SECONDARY, UiKit.TEXT)
		l.name = side_name
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(l)
	return v


# -- Our money ----------------------------------------------------------------------------

## Our football money: what is left to spend, the whole of it as a bar with the soft cap
## marked, and what each part of the bar is. A tap says where it comes from and the soft
## cap's rule. `beside` puts it on one line for a PC, `low` sets that line lower.
static func _money(beside: bool, open: Callable, low := false) -> Button:
	var gs := GameState
	var year := gs.money_year()
	var book := ClubMoney.book(gs, gs.my_club, year)
	var b := UiParts.RowButton.new()
	b.name = "BudgetMoney"
	b.tooltip_text = "Where our money comes from and the soft cap's rule"
	b.dress(Color.TRANSPARENT, UiKit.PANEL, UiKit.Space.PAD)
	if low:
		b.inset(UiKit.Space.PAD, UiKit.Space.PAD, UiKit.Space.CLOSE)
	b.row.add_theme_constant_override("separation", UiKit.Space.COLUMN)
	var left := UiKit.hbox(UiKit.GAP)
	left.name = "Budget_part_left"
	var over := int(book["left"]) <= 0
	left.add_child(_figure("None" if over else ClubMoney.text(int(book["left"]), year), UiKit.SCORE if low else UiKit.RATING))
	var words := UiKit.vbox(UiKit.Space.TUCK)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(UiKit.line("left to spend", UiKit.BODY, UiKit.TEXT, true))
	var whole := "of %s for football in %d" % [ClubMoney.text(int(book["limit"]), year), year]
	words.add_child(UiKit.line(whole, UiKit.SECONDARY, UiKit.TEXT) if beside
			else UiKit.fit_line(PackedStringArray([whole, whole.replace(" for football", "")]), UiKit.SECONDARY, UiKit.TEXT))
	if not beside:
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(words)
	b.row.add_child(left)
	var key := UiKit.hbox(UiKit.Space.COLUMN if beside else UiKit.GAP)
	key.name = "BudgetParts"
	for part in PARTS:
		if str(part[0]) == "tax" and not ClubMoney.capped(year):
			continue
		var c := _part(str(part[0]), str(part[1]), int(book[part[0]]), year)
		if not beside:
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key.add_child(c)
	if beside:
		var bar := _bar(book, year, 14.0 if low else 22.0)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.row.add_child(bar)
		key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.row.add_child(key)
	else:
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.under(_bar(book, year))
		b.under(key)
	b.row.add_child(UiKit.chevron())
	# What changed this year's money is said, not only behind the tap (_notes says it on a low PC).
	for l in [] if low else [_extra_line(year), _fine_line(year)]:
		if l != null:
			b.under(l)
	NewsFront._ignore_mouse(b.row)
	b.pressed.connect(open.bind("rules"))
	return b


## A figure from the book, named for the tests that hold it to the book.
static func _figure(words: String, fs: int) -> Label:
	var f := UiKit.figure(words, fs)
	f.name = "Figure"
	return f


## One part of the bar: its colour, what it is and what it comes to.
static func _part(key: String, label: String, amount: int, year: int) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.TUCK)
	v.name = "Budget_part_" + key
	var top := UiKit.hbox(UiKit.Space.SNUG)
	v.add_child(top)
	var dot := ColorRect.new()
	dot.color = _part_ink(key)
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(dot)
	top.add_child(UiKit.line(label, UiKit.SECONDARY, UiKit.TEXT))
	var f := UiKit.line("None" if amount <= 0 else ClubMoney.text(amount, year), UiKit.BODY, UiKit.TEXT, true)
	f.name = "Figure"
	v.add_child(f)
	return v


## The ink of each part of the bar.
static func _part_ink(key: String) -> Color:
	if key == "tax":
		return UiKit.BAD
	if key == "dials":
		return UiKit.HEAD
	# A red club's second ink, so its coaches are never read as the tax.
	var ink := UiKit.club_ink(GameState.my_club)
	return UiKit.club_ink_second(GameState.my_club) if UiKit.colour_distance(ink, UiKit.BAD) < 2.0 * UiKit.INK_CLASH else ink


## The bar, `tall` px high: coaches, departments and tax out of what we may spend. Past the
## soft cap's mark the empty part wears the tax's colour, dark.
static func _bar(book: Dictionary, year: int, tall := 22.0) -> Control:
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.name = "BudgetBar"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var most := maxf(1.0, float(book["limit"]))
	var capped := ClubMoney.capped(year) and most > ClubMoney.SOFT_CAP
	var cap_at := ClubMoney.SOFT_CAP / most
	var track := Control.new()
	track.name = "Track"
	track.custom_minimum_size = Vector2(120, tall)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(track)
	_piece(track, 0.0, 1.0, UiKit.INK)
	if capped:
		_piece(track, cap_at, 1.0, UiKit.BAD.darkened(0.6))
	var at := 0.0
	for part in PARTS:
		var share := clampf(float(book[part[0]]) / most, 0.0, 1.0 - at)
		if share > 0.0:
			_piece(track, at, at + share, _part_ink(str(part[0])), at > 0.0)
		at += share
	if capped:
		var mark := ColorRect.new()
		mark.name = "SoftCapMark"
		mark.color = UiKit.TEXT
		mark.anchor_left = cap_at
		mark.anchor_right = cap_at
		mark.anchor_bottom = 1.0
		mark.offset_left = -1.0
		mark.offset_right = 1.0
		mark.offset_top = -3.0
		mark.offset_bottom = 4.0
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(mark)
		var tag := UiKit.line("Soft cap %s, tax past it" % ClubMoney.text(ClubMoney.SOFT_CAP, year), UiKit.FINE, UiKit.TEXT)
		tag.name = "SoftCapTag"
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := Control.new()
		row.custom_minimum_size = Vector2(0, UiKit.px(UiKit.FINE) * 1.4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tag)
		tag.anchor_left = cap_at
		tag.anchor_right = cap_at
		tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		tag.offset_right = 2.0
		tag.offset_top = 2.0
		v.add_child(row)
	return v


## One block of the bar, from share `from` to share `to`; `gap` leaves a hair before it.
static func _piece(track: Control, from: float, to: float, ink: Color, gap := false) -> void:
	var r := ColorRect.new()
	r.color = ink
	r.anchor_left = from
	r.anchor_right = to
	r.anchor_bottom = 1.0
	r.offset_left = 1.0 if gap else 0.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(r)


## AFL help and the board's money inside this year's limit, null when there is none.
static func _extra_line(year: int) -> Label:
	var gs := GameState
	var extras := []
	for part in [[AflHelp.money(gs, gs.my_club, year), "%s of AFL help"], [BoardPitch.money(gs, gs.my_club, year), "%s from the board"]]:
		if int(part[0]) > 0:
			extras.append(str(part[1]) % ClubMoney.text(int(part[0]), year))
	if extras.is_empty():
		return null
	var l := UiKit.lbl("That includes %s, for %d only." % [" and ".join(extras), year], UiKit.SECONDARY, UiKit.TEXT)
	l.name = "BudgetExtra"
	return l


## A league fine (YearEvents) is already out of the limit: what it took, null when none.
static func _fine_line(year: int) -> Label:
	var cut := ClubMoney.fine_cut(GameState, GameState.my_club, year)
	if cut <= 0:
		return null
	var l := UiKit.lbl("That is after a %s league fine." % ClubMoney.text(cut, year), UiKit.SECONDARY, UiKit.BAD)
	l.name = "BudgetFine"
	return l


## Standard in all three can be past our money: the best funded started lower (ClubBudget.fit_to).
static func _note(body: Container) -> void:
	var gs := GameState
	var year := gs.money_year()
	var standard := ClubBudget.total_m(ClubBudget.defaults())
	if not gs.offseason_open() or standard <= gs.department_room_m() + 0.001:
		return
	var short := UiKit.lbl("Standard in all three costs %s. Coach wages leave us %s." % [ClubBudget.money_m(standard, year),
			ClubBudget.money_m(maxf(0.0, gs.department_room_m()), year)], UiKit.SECONDARY, UiKit.TEXT)
	short.name = "BudgetShort"
	body.add_child(UiParts.point(short))


## The words over a PC's three departments, side by side: on a low one (`short`) what changed
## this year's money, then what Standard in all of them costs, that none can be raised, said
## once for the three of them, and what their bars say.
static func _notes(body: Container, short := false) -> void:
	var said := UiKit.hbox(UiKit.Space.GUTTER)
	for l in [_extra_line(GameState.money_year()), _fine_line(GameState.money_year())] if short else []:
		if l != null:
			said.add_child(UiParts.point(l, UiKit.BAD if l.name == "BudgetFine" else UiKit.AUTO_COLOUR))
	_note(said)
	if _none_can_rise():
		said.add_child(UiParts.point(_why_not("BudgetWhy", "any of them"), UiKit.BAD))
	var bars := _bars_say()
	if said.get_child_count() > 0:
		# With something at its left it keeps the line's other end.
		bars.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	said.add_child(bars)
	for one in said.get_children():
		# Each has its share of the line by how much it says.
		(one as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var words := one as Label if one is Label else one.get_child(-1) as Label
		(one as Control).size_flags_stretch_ratio = float(words.text.length())
	body.add_child(said)


## How to read the departments' bars, said once on the page.
static func _bars_say() -> Label:
	var l := UiKit.lbl("A longer bar is better for us.", UiKit.SECONDARY, UiKit.TEXT)
	l.name = "BudgetBars"
	return l


## True when every department that could still go up costs more than we have left.
static func _none_can_rise() -> bool:
	var could := 0
	for area in ClubBudget.AREA_ORDER:
		var next := GameState.department_budget_level(area) + 1
		if next < ClubBudget.LEVELS.size():
			if GameState.can_set_department_budget(area, next):
				return false
			could += 1
	return could > 1


## Why a department can't go up: what we have left. `which` is "it", or "any of them".
static func _why_not(called: String, which: String) -> Label:
	var year := GameState.money_year()
	var left := int(ClubMoney.book(GameState, GameState.my_club, year)["left"])
	var why := UiKit.lbl("We have %s left, so we can't raise %s." % [ClubMoney.text(left, year), which], UiKit.SECONDARY, UiKit.TEXT)
	why.name = called
	return why


## Where our money comes from and what limits it, on a sheet: what we earn, what it lets us
## spend, this year's extras, the soft cap's rule and what moves revenue.
static func rules(v: VBoxContainer) -> void:
	var gs := GameState
	var year := gs.money_year()
	var book := ClubMoney.book(gs, gs.my_club, year)
	var figures := UiKit.hbox(UiKit.Space.GUTTER)
	v.add_child(figures)
	figures.add_child(Deal.pay(ClubMoney.text(ClubMoney.revenue(gs, gs.my_club), year), "revenue", UiKit.TEXT, UiKit.SCORE))
	figures.add_child(Deal.pay(ClubMoney.text(int(book["limit"]), year), "for football", UiKit.TEXT, UiKit.SCORE))
	if ClubMoney.capped(year):
		figures.add_child(Deal.pay(ClubMoney.text(ClubMoney.SOFT_CAP, year), "soft cap", UiKit.TEXT, UiKit.SCORE))
	var said := UiKit.vbox(UiKit.Space.CLOSE)
	v.add_child(said)
	for row in [[ClubMoney.revenue_line(gs, gs.my_club, year), "BudgetRevenue"],
			["It lets us spend %s on football. Nothing carries over." % ClubMoney.text(int(book["limit"]), year), "BudgetLimit"],
			[cap_line(gs, gs.my_club, year), "BudgetCapRule"],
			["A flag lifts revenue 3%, a losing Grand Final 2%, a preliminary final 1%. A bottom-four finish cuts it 1%.", "BudgetRevenueRule"]]:
		var l := UiKit.lbl(str(row[0]), UiKit.BODY, UiKit.TEXT)
		l.name = str(row[1])
		said.add_child(UiParts.point(l))
	for l in [_extra_line(year), _fine_line(year)]:
		if l != null:
			said.add_child(UiParts.point(l, UiKit.BAD if l.name == "BudgetFine" else UiKit.AUTO_COLOUR))
			said.move_child(l.get_parent(), 2)


## The soft cap's rule as it bites on `club` in `year`.
static func cap_line(gs, club: String, year: int) -> String:
	if not ClubMoney.capped(year):
		return "The soft cap starts in %d. Until then only revenue limits us." % ClubMoney.SOFT_CAP_FROM
	var cap := ClubMoney.text(ClubMoney.SOFT_CAP, year)
	if ClubMoney.limit_for(gs, club, year) <= ClubMoney.SOFT_CAP:
		return "The soft cap is %s for every club. Our revenue stops us short of it." % cap
	if ClubMoney.repeated(gs, club, year):
		return "The soft cap is %s for every club. We went over it last year too, so each dollar over costs 75c in tax." % cap
	return "The soft cap is %s for every club. Each dollar over costs 37.5c in tax, or 75c two years running." % cap


# -- The three departments ----------------------------------------------------------------

## The three departments side by side on a PC. `under` (each may be null) stands under the
## one with the least to say, in the room the other two leave beside it.
static func _departments(change: Callable, short: bool, under: Array) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "BudgetDepartments"
	# When none of them can go up it is said once over them (_notes).
	var each := not _none_can_rise()
	var more := under.filter(func(c): return c != null)
	for area in ClubBudget.AREA_ORDER:
		var d := _department(area, change, short, each)
		var column: Control = d
		if area == SHORTEST and not more.is_empty():
			var v := UiKit.vbox(UiKit.Space.CLOSE if short else UiKit.GAP)
			v.add_child(d)
			for c: Control in more:
				if short and c is UiParts.RowButton:
					# The ways in share what is left down to the foot of the departments beside them.
					c.size_flags_vertical = Control.SIZE_EXPAND_FILL
				v.add_child(c)
			column = v
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(column)
	return h


## One department as a stepper: three columns the eye runs down, with a rule between them. In
## the middle what it costs now and at which level, at its left a step down and at its right a
## step up, each over its own Gain and Consequence; then a fact a line for what the department
## does at each of the three. A level with no step on a side leaves that side out. `why`: it
## says itself that our money can't raise it.
static func _department(area: String, change: Callable, short: bool, why := true) -> PanelContainer:
	var gs := GameState
	var year := gs.money_year()
	var level := gs.department_budget_level(area)
	var top := ClubBudget.LEVELS.size() - 1
	var card := UiKit.panel(UiKit.PANEL, UiKit.GAP if short else UiKit.Space.PAD)
	card.name = "Budget_" + area
	var between := UiKit.Space.SLIM if short else UiKit.Space.CLOSE
	var v := UiKit.vbox(between)
	card.add_child(v)
	var head := UiKit.hbox(UiKit.GAP)
	v.add_child(head)
	var label := UiKit.heading(str(ClubBudget.AREA_LABEL[area]), UiKit.H2)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	head.add_child(_pips(level, UiKit.label_ink(), Vector2(16, 10)))
	var can := gs.can_set_department_budget(area, level + 1)
	if why and level < top and not can:
		v.add_child(UiParts.point(_why_not("BudgetWhy_" + area, "it"), UiKit.BAD))
	var steps := []
	if level > 0:
		steps.append(["Down", level - 1])
	steps.append(["Now", level])
	if level < top:
		steps.append(["Up", level + 1])
	# The buttons at the two sides of what we pay now.
	var row := _columns(v, between)
	for s in steps:
		if s[0] == "Now":
			var plate := UiKit.plate(ClubBudget.money_m(ClubBudget.cost_m(level), year), ClubBudget.level_label(level), false, UiKit.H2)
			plate.name = "BudgetNow_" + area
			plate.size_flags_vertical = Control.SIZE_FILL
			row.add_child(plate)
			continue
		var up: bool = s[0] == "Up"
		var b := UiKit.btn("%s to\n%s" % ["Raise" if up else "Lower", ClubBudget.level_label(s[1])], UiKit.SECONDARY)
		b.name = ("BudgetRaise_" if up else "BudgetLower_") + area
		b.custom_minimum_size.y = 40 if short else 44
		b.disabled = not gs.offseason_open() or (up and not can)
		b.pressed.connect(change.bind(area, s[1]))
		row.add_child(b)
	# The money each step moves.
	row = _columns(v, between)
	for s in steps:
		var cell := UiKit.vbox(UiKit.Space.THIN)
		cell.name = "Money" + str(s[0])
		if s[0] == "Down":
			cell.add_child(_mark("Gain", UiKit.GOOD))
			cell.add_child(_value("%s back" % ClubMoney.text(gs.department_step_cost(area, -1), year)))
		elif s[0] == "Up":
			var cost := gs.department_step_cost(area)
			var plain := int(round((ClubBudget.cost_m(level + 1) - ClubBudget.cost_m(level)) * 1000000.0))
			cell.add_child(_mark("Consequence", UiKit.BAD))
			cell.add_child(_value("%s more" % ClubMoney.text(cost, year)))
			if cost > plain:
				cell.add_child(UiKit.lbl("%s is tax" % ClubMoney.text(cost - plain, year), UiKit.SECONDARY, UiKit.BAD, true))
		row.add_child(cell)
	# What it does, a fact at a time, at each of the levels.
	row = _columns(v)
	row.name = "BudgetHeads"
	for s in steps:
		row.add_child(_mark("Now", UiKit.TEXT) if s[0] == "Now" else (_mark("Gain", UiKit.GOOD) if s[0] == "Up" else _mark("Consequence", UiKit.BAD)))
	var facts := UiKit.vbox(between)
	facts.name = "BudgetFacts_" + area
	facts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(facts)
	var all := _facts(area)
	for i in all.size():
		facts.add_child(_fact(all[i], str(FACT_ICON[area][i]), steps, level, short))
	if area == "recruiting":
		var young := UiKit.lbl("Under 50 games: about 1 POT read in %d misses." % ClubBudget.RIVAL_POT_YOUNG_MISS_IN[level], UiKit.SECONDARY, UiKit.TEXT)
		young.name = "BudgetYoung"
		facts.add_child(young)
	return card


## A row of equal columns in `v`, a rule between each two. `on` is how far the rule runs past
## the row's foot, to meet the next row's.
static func _columns(v: Container, on := 0.0) -> Columns:
	var h := Columns.new()
	h.on = on
	v.add_child(h)
	return h


## _columns' row.
class Columns extends HBoxContainer:
	## Narrower than this, three columns stand closer, so "Consequence" fits in each.
	const NARROW := 244.0
	## How far the rules run past the foot.
	var on := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stand()
		resized.connect(_stand)
		child_entered_tree.connect(func(c: Node): (c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL)
		sort_children.connect(queue_redraw)

	## The room between two columns.
	func _stand() -> void:
		var close := UiKit.text_scale > 1.2 or (size.x > 0.0 and size.x < NARROW)
		add_theme_constant_override("separation", (UiKit.Space.TIGHT if close else UiKit.Space.PAD) + 1)

	func _draw() -> void:
		for i in range(1, get_child_count()):
			var left := get_child(i - 1) as Control
			var x := roundf((left.position.x + left.size.x + (get_child(i) as Control).position.x - 1.0) / 2.0)
			draw_rect(Rect2(x, 0.0, 1.0, size.y + on), UiKit.LINE)


## "Gain" or "Consequence" over what a step brings; it shrinks a little rather than be cut.
static func _mark(word: String, ink: Color) -> Label:
	var l := UiKit.fit_line(PackedStringArray([word]), UiKit.SECONDARY, ink, true)
	l.name = "Mark"
	return l


## A value in one of the columns.
static func _value(words: String) -> Label:
	var l := UiKit.lbl(words, UiKit.SECONDARY, UiKit.TEXT, true)
	l.name = "Value"
	return l


## One thing a department does: what it is, then its value at each step over a bar of how
## good that is for us, `level` being where we are now. Facts share a tall card's spare room.
static func _fact(fact: Array, icon: String, steps: Array, level: int, short: bool) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.SLIM if short else UiKit.Space.THIN)
	v.name = "Fact"
	v.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	var head := UiKit.hbox(UiKit.Space.SNUG)
	v.add_child(head)
	var pic := Deal.icon(icon, 15, UiKit.MUTED)
	if icon == "range":
		pic.texture = StakeIcons.draw("range", RANGE, UiKit.px(15), UiKit.MUTED, UiParts.STAKE_STROKE)
	head.add_child(pic)
	var what := UiKit.lbl(str(fact[0]), UiKit.SECONDARY, UiKit.TEXT)
	what.name = "What"
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(what)
	var row := _columns(v)
	for s in steps:
		var cell := UiKit.vbox(UiKit.Space.SLIM if short else UiKit.Space.THIN)
		cell.name = str(s[0])
		var value := _value(str(fact[1][s[1]]))
		value.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell.add_child(value)
		cell.add_child(Size.new(float(fact[2][level]), float(fact[2][s[1]])))
		row.add_child(cell)
	return v


## How good a value is for us, as a bar: what we have now in our ink, with what a step up
## adds in green at its end, or what a step down takes away as an empty red box. The word for
## either stands at the head of its column.
class Size extends Control:
	## What we have now, 0 to 1.
	var have := 0.0
	## What the step makes it.
	var then := 0.0

	func _init(now: float, step: float) -> void:
		name = "Size"
		have = now
		then = step
		custom_minimum_size = Vector2(0, 5)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
		var low := roundf(size.x * minf(have, then))
		var high := roundf(size.x * maxf(have, then))
		draw_rect(Rect2(0, 0, low, size.y), UiKit.label_ink())
		if then > have:
			draw_rect(Rect2(low + 1.0, 0, high - low - 1.0, size.y), UiKit.GOOD)
		elif then < have:
			draw_rect(Rect2(low + 1.5, 0.5, high - low - 2.0, size.y - 1.0), UiKit.BAD, false, 1.0)


## What a department does, from the constants ClubBudget.benefit_text() is written from:
## [what it is, its value at each level, how good that is for us against the best level].
static func _facts(area: String) -> Array:
	var levels := range(ClubBudget.LEVELS.size())
	if area == "recruiting":
		return [["Scouts' ranges on prospects",
				levels.map(func(i): return _against(ClubBudget.SCOUT_UNCERTAINTY[i], "wider", "tighter")),
				_least_best(ClubBudget.SCOUT_UNCERTAINTY)],
			["About 1 read in 7 misses, by up to",
				levels.map(func(i): return str(ClubBudget.SCOUT_WORST_MISS[i])),
				_least_best(ClubBudget.SCOUT_WORST_MISS)],
			["Other clubs' POT reads that miss",
				levels.map(func(i): return "1\u00a0in\u00a0%d" % ClubBudget.RIVAL_POT_MISS_IN[i]),
				_most_best(ClubBudget.RIVAL_POT_MISS_IN)],
			["They miss by up to",
				levels.map(func(i): return str(ClubBudget.RIVAL_POT_WORST_MISS[i])),
				_least_best(ClubBudget.RIVAL_POT_WORST_MISS)]]
	if area == "development":
		return [["Players %d and under develop" % int(ClubBudget.YOUNG_AGE),
				levels.map(func(i): return _against(ClubBudget.DEVELOPMENT_XP[i], "faster", "slower")),
				_most_best(ClubBudget.DEVELOPMENT_XP)]]
	return [["Legs recover each week",
			levels.map(func(i): return _against(ClubBudget.RECOVERY[i], "faster", "slower")),
			_most_best(ClubBudget.RECOVERY)],
		["How much of its full lift a planned peak reaches",
			levels.map(func(i): return Conditioning.pct(Conditioning.PEAK_HEIGHT[i])),
			_most_best(Conditioning.PEAK_HEIGHT)],
		["Chance it lands within %d weeks of plan" % Conditioning.PLATEAU,
			levels.map(func(i): return "every season" if Conditioning.on_time_pct(i) == "" else Conditioning.on_time_pct(i)),
			levels.map(func(i): return Conditioning.on_time_share(i))],
		["A game plan's edge (not Balanced)",
			levels.map(func(i): return _against(ClubBudget.TACTICS_EXEC[i], "more", "less")),
			_most_best(ClubBudget.TACTICS_EXEC)]]


## Each level's figure as a share of Elite's, where the most is the best for us.
static func _most_best(figures: Array) -> Array:
	return figures.map(func(x): return float(x) / float(figures[-1]))


## The same where the least is the best for us: how far a read can be out.
static func _least_best(figures: Array) -> Array:
	return figures.map(func(x): return float(figures[-1]) / float(x))


## A multiplier in words against Standard: "10% faster", "25% wider", "standard".
static func _against(mult: float, more: String, less: String) -> String:
	var d := mult - 1.0
	if absf(d) < 0.0001:
		return "standard"
	return "%s %s" % [Conditioning.pct(absf(d)), more if d > 0.0 else less]


## A funding level as four blocks, one lit for Minimal up to four for Elite.
static func _pips(level: int, ink: Color, block: Vector2) -> Control:
	var p := Deal.Steps.new(level + 1, ClubBudget.LEVELS.size(), ink, block)
	p.tooltip_text = ClubBudget.level_label(level)
	return p


# -- The board's money --------------------------------------------------------------------

## The board as a row that opens its page (`tall` a panel with its odds drawn), or what it
## said once we have asked. Null when there is no asking this year.
static func _board(open: Callable, low := false, tall := false) -> Control:
	var gs := GameState
	var year := gs.money_year()
	var answer := BoardPitch.asked(gs, gs.my_club, year)
	if not answer.is_empty():
		return _pitch_answer(answer, year) if not tall else _pitch_said(answer, year)
	if not gs.can_pitch_board():
		return null
	var title := "Ask the board for %s" % ClubMoney.text(BoardPitch.ASK, year)
	var row: UiParts.RowButton
	if tall:
		row = UiParts.RowButton.new()
		row.dress(Color.TRANSPARENT, UiKit.AUTO_COLOUR, UiKit.Space.PAD)
		var v := UiKit.vbox(UiKit.GAP)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		row.row.add_child(v)
		v.add_child(UiKit.heading(title, UiKit.H2))
		_pitch_odds(v)
		row.row.add_child(UiKit.chevron())
		NewsFront._ignore_mouse(row.row)
		UiKit.feel(row, "soft")
	else:
		var odds := "%d%% chance" % gs.board_confidence()
		row = _link(title, odds if low else odds + " of a yes", "", low)
	row.name = "BudgetPitch"
	row.pressed.connect(open.bind("pitch"))
	return row


## A row that opens one of the other pages: what it is, a fact about it and a figure. `low`
## sets it on one line, the fact at the right, unless large type needs both lines.
static func _link(title: String, fact: String, figure: String, low: bool) -> UiParts.RowButton:
	if not low or UiKit.text_scale > 1.2:
		return UiParts.link_row(title, fact, figure)
	var b := UiParts.link_row(title, "", fact)
	b.least = 40.0
	return b


## What the board said, on a strip with its yes or no in the edge.
static func _pitch_answer(answer: Dictionary, year: int) -> Control:
	var yes := bool(answer["yes"])
	var goal := _least(str(answer.get("least", "")))
	var said := "The board said yes: %s more for %d, with a goal %s." % [ClubMoney.text(BoardPitch.ASK, year), year, "of " + goal if goal.begins_with("\"") else goal] if yes \
			else "The board said no. Its confidence in you fell to %d%%. We can't ask again this off-season." % maxi(0, int(answer["chance"]) - BoardPitch.REFUSED)
	var card := UiKit.panel(UiKit.PANEL, UiKit.GAP)
	card.name = "BudgetPitch"
	var l := UiKit.lbl(said, UiKit.SECONDARY, UiKit.TEXT)
	l.name = "PitchAnswer"
	var p := UiParts.point(l, Deal.mark(yes))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.add_child(p)
	return card


## The board's answer as the panel it was asked on: a yes with the money and the goal that came
## with it, a no with what is left of its confidence in us.
static func _pitch_said(answer: Dictionary, year: int) -> Control:
	var yes := bool(answer["yes"])
	var card := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
	card.name = "BudgetPitch"
	var v := UiKit.vbox(UiKit.GAP)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(v)
	var title := UiKit.heading("The board said %s" % ("yes" if yes else "no"), UiKit.H2)
	title.name = "PitchAnswer"
	v.add_child(UiParts.point(title, Deal.mark(yes)))
	var row := UiKit.hbox(UiKit.GAP)
	v.add_child(row)
	var left := maxi(0, int(answer["chance"]) - BoardPitch.REFUSED)
	row.add_child(UiKit.figure(ClubMoney.text(BoardPitch.ASK, year) if yes else "%d%%" % left, UiKit.RATING))
	var words := UiKit.vbox(UiKit.Space.TUCK)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	if yes:
		words.add_child(UiKit.lbl("more for football", UiKit.BODY, UiKit.TEXT, true))
		words.add_child(UiKit.lbl("in %d only" % year, UiKit.SECONDARY, UiKit.TEXT))
		v.add_child(UiKit.lbl("That season's goal: %s." % _least(str(answer.get("least", ""))), UiKit.BODY, UiKit.TEXT))
	else:
		words.add_child(UiKit.lbl("its confidence in you", UiKit.BODY, UiKit.TEXT, true))
		words.add_child(UiKit.lbl("It fell from %d%% when we asked." % int(answer["chance"]), UiKit.SECONDARY, UiKit.TEXT))
		v.add_child(UiKit.meter(left / 100.0, UiKit.label_ink(), 12.0))
		v.add_child(UiKit.lbl("We can't ask again this off-season.", UiKit.BODY, UiKit.TEXT))
	return card


## The page behind the board's row: the odds, both sides of asking, and when we can.
static func pitch(v: VBoxContainer, beside := false) -> void:
	_pitch_odds(v)
	_pitch_stakes(v, beside)
	v.add_child(UiKit.lbl("We can ask once, before the National Draft.", UiKit.BODY, UiKit.TEXT))


## The chance of a yes as its figure and as a band split between the two answers.
static func _pitch_odds(v: VBoxContainer) -> void:
	var chance := GameState.board_confidence()
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "PitchChance"
	v.add_child(h)
	h.add_child(UiKit.figure("%d%%" % chance, UiKit.RATING))
	var words := UiKit.vbox(UiKit.Space.TUCK)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(words)
	words.add_child(UiKit.lbl("chance of a yes", UiKit.BODY, UiKit.TEXT, true))
	words.add_child(UiKit.lbl("the board's confidence in you", UiKit.SECONDARY, UiKit.TEXT))
	v.add_child(UiKit.meter(chance / 100.0, UiKit.label_ink(), 12.0))


## What a yes brings and asks for, and what a no takes.
static func _pitch_stakes(v: VBoxContainer, beside: bool) -> void:
	var gs := GameState
	var year := gs.money_year()
	var chance := gs.board_confidence()
	var lost := BoardPitch.taxed(gs, gs.my_club, year)
	var gain := [["money", "%s more for football" % ClubMoney.text(BoardPitch.ASK, year), "Next season", "PitchGain"]]
	if lost > 0:
		gain.append(["money", "Tax takes up to %s of it" % ClubMoney.text(lost, year), "If we spend past the soft cap", "PitchTax"])
	v.add_child(Deal.named_stakes(gain, [
			["board", "A harder goal next season", "At least one step up: %s" % _least(BoardPitch.least(gs, gs.my_club)), "PitchGoal"],
			["board", "Confidence falls from %d%% to %d%%" % [chance, maxi(0, chance - BoardPitch.REFUSED)], "If the board says no", "PitchNo"]], beside))


## The button that puts it to the board.
static func ask_button(ask: Callable) -> Button:
	var b := UiKit.btn("Ask the board", UiKit.NAME, true)
	b.name = "PitchAsk"
	b.custom_minimum_size.y = 48
	if ask.is_valid():
		b.pressed.connect(ask)
	return b


## The least goal a yes asks for, in words: "Make the finals", or harder.
static func _least(key: String) -> String:
	if key == "":
		return "a step harder"
	var season: Season = GameState.season
	var said := "\"%s\"" % ClubLife.goal_of(key, season.clubs.size(), season.finalists())["text"]
	return said if key == ClubLife.GOAL_LADDER[-1] else said + " or harder"


# -- Wages and the league -----------------------------------------------------------------

## The wages as a row that opens them: what our coaches cost and whose contract is up.
static func _coaches_row(open: Callable, low := false) -> Button:
	var gs := GameState
	var year := gs.money_year()
	var up := gs.expiring_staff().size()
	var row := _link("Coach wages", "All contracts signed" if up == 0 else ("1 contract is up" if up == 1 else "%d contracts are up" % up),
			ClubMoney.text(int(ClubMoney.book(gs, gs.my_club, year)["wages"]), year), low)
	row.name = "OpenCoachWages"
	row.pressed.connect(open.bind("coaches"))
	return row


## What we pay you, and the part of it the soft cap doesn't count.
static func _your_wage() -> String:
	return "You're paid %s. A fifth of a senior coach's wage sits outside the soft cap." % ClubMoney.text(ClubMoney.YOUR_WAGE, GameState.money_year())


## What each of our coaches is paid, you included, each over a bar of his share of the
## highest wage, and what one out of contract asks. `tight` puts name and job on one line;
## with several to a row (`across`) your own pay is left to the title, and one to a row has the
## wages in a column beside the names.
static func coaches(body: VBoxContainer, tight := false, across := 1) -> void:
	var gs := GameState
	var v := GridContainer.new()
	v.columns = across
	v.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
	v.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
	body.add_child(v)
	var year := gs.money_year()
	var staff := gs.club_staff(gs.my_club)
	var ending := gs.expiring_staff()
	# Each: the row's name, who, his job, his wage, a note under it and the note's name.
	var rows := [["Wage_SC", "You", "senior coach", ClubMoney.counted(ClubMoney.YOUR_WAGE, "SC"), "" if across > 1 else _your_wage(), "WageYours"]]
	for job in Coaches.JOBS:
		if job == "SC":
			continue
		if not staff.has(job):
			rows.append(["Wage_" + str(job), str(Coaches.JOB_LABEL[job]), "vacant", 0, "", ""])
			continue
		var c: Dictionary = staff[job]
		var ask := "" if not ending.has(c) else "His contract is up. He asks %s a season to re-sign." % ClubMoney.text(ClubMoney.coach_ask(c, str(job)), year)
		rows.append(["Wage_" + str(job), GameDB.player_display_name(c), CoachBoard.job_words(str(job)), int(c.get("wage", 0)), ask, "WageAsk_" + str(job)])
	var most := 1.0
	var who_w := 0.0
	for r in rows:
		most = maxf(most, float(r[3]))
		if tight:
			who_w = maxf(who_w, UiKit.FONT.get_string_size("%s, %s" % [r[1], r[2]], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x)
		else:
			who_w = maxf(who_w, maxf(UiKit.mark_w(str(r[1]), UiKit.BODY),
					UiKit.FONT.get_string_size(str(r[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x))
	for r in rows:
		_wage(v, r, most, tight, ceilf(who_w) + 1.0)


## One wage (a row of coaches()): who, what he does and the figure over its bar, with a note
## under it. The figures stand in a column past the names, `who_w` wide where there is room.
static func _wage(grid: GridContainer, one: Array, most: float, tight: bool, who_w: float) -> void:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(v)
	var wage := int(one[3])
	var r := Deal.ShareRow.new(wage / most, UiKit.label_ink())
	r.name = str(one[0])
	r.add_theme_constant_override("margin_bottom", UiKit.Space.SNUG if tight else UiKit.Space.CLOSE)
	r.add_theme_constant_override("margin_top", 0 if tight else UiKit.Space.THIN)
	v.add_child(r)
	var between := UiKit.GAP if grid.columns > 1 else UiKit.Space.GUTTER
	var fs := UiKit.SECONDARY if tight else UiKit.BODY
	var h := UiKit.hbox(between)
	r.add_child(Deal.Capped.new(h, who_w + between + UiKit.mark_w("$1.00m", fs)))
	var words: Control
	if tight:
		words = UiKit.fit_line(PackedStringArray(["%s, %s" % [one[1], one[2]], str(one[1])]), UiKit.SECONDARY, UiKit.TEXT)
	else:
		words = UiKit.vbox(0)
		words.add_child(UiKit.person_line(str(one[1]), UiKit.BODY))
		words.add_child(UiKit.line(str(one[2]), UiKit.SECONDARY, UiKit.MUTED))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(words)
	var f := UiKit.line("None" if wage <= 0 else ClubMoney.text(wage, GameState.money_year()), fs, UiKit.TEXT, true)
	f.name = "Figure"
	h.add_child(f)
	if str(one[4]) != "":
		var l := UiKit.lbl(str(one[4]), UiKit.SECONDARY, UiKit.TEXT)
		l.name = str(one[5])
		v.add_child(l)


## Every club, the richest first.
static func _richest() -> Array:
	var gs := GameState
	var all: Array = gs.season.clubs.map(func(c): return str(c))
	all.sort_custom(func(a, b):
		var ra := ClubMoney.revenue(gs, a)
		var rb := ClubMoney.revenue(gs, b)
		return ra > rb if ra != rb else a < b)
	return all


## The league as a row that opens it: where our revenue stands.
static func _clubs_row(open: Callable, low := false) -> Button:
	var all := _richest()
	var row := _link("Every club", "Our revenue is %s of %d" % [GameState.ordinal(all.find(GameState.my_club) + 1), all.size()],
			ClubMoney.text(ClubMoney.revenue(GameState, GameState.my_club), GameState.money_year()), low)
	row.name = "OpenEveryClub"
	row.pressed.connect(open.bind("clubs"))
	return row


## Every club's revenue as a bar and its three departments' levels, richest first, ours
## marked, in `across` columns. `titled`: the words over them are the title's.
static func clubs(v: VBoxContainer, titled := false, across := 1) -> void:
	var all := _richest()
	if not titled:
		v.add_child(UiKit.lbl("Richest first. The same rules for all of us.", UiKit.SECONDARY, UiKit.TEXT))
	var h := UiKit.hbox(UiKit.Space.SPREAD)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var per := int(ceil(all.size() / float(across)))
	for c in across:
		var part := UiKit.vbox(UiKit.Space.HAIR)
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(part)
		_club_rows(part, all.slice(c * per, (c + 1) * per), float(maxi(1, ClubMoney.revenue(GameState, str(all[0])))))
	var words := PackedStringArray()
	for i in ClubBudget.LEVELS.size():
		words.append("%s %s" % [["one", "two", "three", "four"][i], ClubBudget.level_label(i)])
	v.add_child(UiKit.lbl("Blocks lit: %s." % ", ".join(words), UiKit.FINE, UiKit.MUTED))


## Some of the clubs under one head: name, revenue against `most`, and three levels, which share
## what the names and their figures leave.
static func _club_rows(v: VBoxContainer, some: Array, most: float) -> void:
	var gs := GameState
	var year := gs.money_year()
	# Larger names and figures leave the levels less: smaller blocks then.
	var block := Vector2(12, 8) if UiKit.text_scale <= 1.0 else Vector2(10, 8)
	var levels := ClubBudget.LEVELS.size()
	var col := levels * block.x + (levels - 1) * Deal.Steps.BETWEEN
	var called := 0.0
	var paid := 0.0
	for code in gs.season.clubs:
		called = maxf(called, UiKit.mark_w(GameDB.club_short(str(code))) + 1.0)
		paid = maxf(paid, UiKit.mark_w(ClubMoney.text(ClubMoney.revenue(gs, str(code)), year)))
	var head := UiKit.hbox(UiKit.Space.TIGHT)
	head.name = "ClubHeads"
	v.add_child(head)
	var first := UiKit.line("Revenue", UiKit.FINE, UiKit.MUTED)
	first.custom_minimum_size.x = UiKit.Space.CLOSE + called + UiKit.Space.TIGHT + paid
	first.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(first)
	head.add_child(UiKit.spacer(0))
	for area in ClubBudget.AREA_ORDER:
		# Each heading keeps clear of the next: a shorter word where the column is no wider than it.
		var over := MarginContainer.new()
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		over.add_theme_constant_override("margin_right", UiKit.Space.CLOSE)
		over.custom_minimum_size.x = col
		over.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		over.add_child(UiKit.fit_line(PackedStringArray(SHORT[area]), UiKit.FINE, UiKit.MUTED))
		head.add_child(over)
	var rows := UiKit.vbox(0)
	rows.name = "ClubRows"
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(rows)
	for code in some:
		var mine: bool = code == gs.my_club
		var split: Dictionary = gs.department_budget if mine else gs.rival_budgets.get(code, {})
		var ink := UiKit.club_ink(code)
		var back := PanelContainer.new()
		back.name = "Club_" + code
		back.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sb := UiKit.style(Color.TRANSPARENT, 0, 0)
		sb.set_border_width_all(0)
		if mine:
			UiKit.mark_your_row(sb, code)
		sb.content_margin_left = UiKit.Space.CLOSE
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		back.add_theme_stylebox_override("panel", sb)
		rows.add_child(back)
		var under := Deal.ShareRow.new(ClubMoney.revenue(gs, code) / most, ink)
		under.add_theme_constant_override("margin_top", UiKit.Space.THIN)
		under.add_theme_constant_override("margin_bottom", UiKit.Space.CLOSE)
		back.add_child(under)
		var row := UiKit.hbox(UiKit.Space.TIGHT)
		under.add_child(row)
		var who := UiKit.fit_line(PackedStringArray([GameDB.club_short(code)]), UiKit.SECONDARY, ink, true)
		who.size_flags_horizontal = Control.SIZE_FILL
		who.custom_minimum_size.x = called
		row.add_child(who)
		var earns := UiKit.line(ClubMoney.text(ClubMoney.revenue(gs, code), year), UiKit.SECONDARY, UiKit.TEXT, mine)
		earns.custom_minimum_size.x = paid
		earns.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(earns)
		for l in row.get_children():
			(l as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(UiKit.spacer(0))
		for area in ClubBudget.AREA_ORDER:
			var pips := _pips(int(split.get(area, ClubBudget.STANDARD)), ink, block)
			pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(pips)
