class_name DepartmentMoney
extends RefCounted
## The off-season Budget tab (row 193): what our football department may spend and
## where it goes, the three departments with Lower and Raise, what each coach is
## paid, and every club's revenue and departments. Figures come from ClubMoney;
## nothing here works out money of its own.

## The bar's parts, in order: [book key, label].
const PARTS := [["wages", "Coaches"], ["dials", "Departments"], ["tax", "Tax"], ["left", "Left"]]
## The department columns of the clubs' table, short enough for a phone.
const SHORT := {"recruiting": "Recruiting", "development": "Develop", "high_performance": "High perf"}


## Fills `body`. `change` is called with (area, level) by Lower and Raise, `ask` by Ask the board.
static func fill(body: VBoxContainer, wide: bool, change: Callable, ask := Callable()) -> void:
	if not wide:
		body.add_child(_money())
		_pitch(body, ask)
		_departments(body, change)
		body.add_child(_coaches())
		body.add_child(_clubs(false))
		return
	# A PC: the money and the coaches, our departments, then the league, side by side.
	var across := UiKit.hbox(UiKit.Space.PAD)
	across.name = "BudgetColumns"
	body.add_child(across)
	var cols := []
	for i in 3:
		var v := UiKit.vbox(UiKit.Space.CLOSE)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		across.add_child(v)
		cols.append(v)
	cols[0].add_child(_money())
	_pitch(cols[0], ask)
	cols[0].add_child(_coaches())
	_departments(cols[1], change)
	cols[2].add_child(_clubs(true))


## A line that wraps.
static func _para(text: String, size := UiKit.FINE, colour := UiKit.AUTO_COLOUR) -> Label:
	return UiKit.lbl(text, size, colour)


## A panel with a heading; its column is the first child.
static func _box(title: String, name: String) -> PanelContainer:
	var p := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM, 8)
	p.name = name
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	p.add_child(v)
	v.add_child(UiKit.lbl(title, UiKit.NAME, UiKit.HEAD, true))
	return p


## A label at the left and a figure at the right.
static func _row(label: String, figure: String, name: String, bold := false, key := UiKit.AUTO_COLOUR) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = name
	if key != UiKit.AUTO_COLOUR:
		var dot := ColorRect.new()
		dot.color = key
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(dot)
	var l := UiKit.lbl(label, UiKit.SECONDARY, UiKit.TEXT, bold)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var f := UiKit.line(figure, UiKit.SECONDARY, UiKit.TEXT, true)
	f.name = "Figure"
	h.add_child(f)
	return h


## The ink of each part of the bar; what is left is an empty well.
static func _part_ink(key: String) -> Color:
	match key:
		"wages":
			# A red club's second ink, so its coaches are never read as the tax.
			var ink := UiKit.club_ink(GameState.my_club)
			return UiKit.club_ink_second(GameState.my_club) if UiKit.colour_distance(ink, UiKit.BAD) < 2.0 * UiKit.INK_CLASH else ink
		"dials":
			return UiKit.HEAD
		"tax":
			return UiKit.BAD
	return UiKit.OUTLINE


## Our money: revenue and where it came from, the bar, its parts, and the soft cap's rule.
static func _money() -> Control:
	var gs := GameState
	var year := gs.money_year()
	var club := gs.my_club
	var book := ClubMoney.book(gs, club, year)
	var box := _box("Football department · %d" % year, "BudgetMoney")
	var v := box.get_child(0) as VBoxContainer
	var rev := _para(ClubMoney.revenue_line(gs, club, year), UiKit.SECONDARY, UiKit.TEXT)
	rev.name = "BudgetRevenue"
	v.add_child(rev)
	var limit := _para("It lets us spend %s on football. Nothing carries over." % ClubMoney.text(int(book["limit"]), year),
			UiKit.SECONDARY, UiKit.TEXT)
	limit.name = "BudgetLimit"
	v.add_child(limit)
	var extras := []
	for part in [[AflHelp.money(gs, club, year), "%s of AFL help"], [BoardPitch.money(gs, club, year), "%s from the board"]]:
		if int(part[0]) > 0:
			extras.append(str(part[1]) % ClubMoney.text(int(part[0]), year))
	if not extras.is_empty():
		var more := _para("That includes %s, for %d only." % [" and ".join(extras), year], UiKit.SECONDARY, UiKit.TEXT)
		more.name = "BudgetExtra"
		v.add_child(more)
	# A league fine (YearEvents) is already out of the limit: say so beside it.
	var fine_cut := ClubMoney.fine_cut(gs, club, year)
	if fine_cut > 0:
		var fine := _para("That is after a %s league fine." % ClubMoney.text(fine_cut, year), UiKit.FINE, UiKit.BAD)
		fine.name = "BudgetFine"
		v.add_child(fine)
	v.add_child(UiKit.spacer(UiKit.Space.HAIR))
	v.add_child(_bar(book, year))
	for part in PARTS:
		var key := str(part[0])
		if key == "tax" and not ClubMoney.capped(year):
			continue
		v.add_child(_row(str(part[1]), "None" if int(book[key]) <= 0 else ClubMoney.text(int(book[key]), year), "Budget_part_" + key, key == "left", _part_ink(key)))
	v.add_child(UiKit.spacer(UiKit.Space.HAIR))
	var rule := _para(cap_line(gs, club, year), UiKit.FINE, UiKit.MUTED)
	rule.name = "BudgetCapRule"
	v.add_child(rule)
	var moves := _para("A flag lifts revenue 3%, a losing Grand Final 2%, a preliminary final 1%. A bottom-four finish cuts it 1%.",
			UiKit.FINE, UiKit.MUTED)
	moves.name = "BudgetRevenueRule"
	v.add_child(moves)
	return box


## The pitch to the board (BoardPitch): its odds and both outcomes before you ask, its answer after.
static func _pitch(body: VBoxContainer, ask: Callable) -> void:
	var gs := GameState
	var year := gs.money_year()
	var sum := ClubMoney.text(BoardPitch.ASK, year)
	var answer := BoardPitch.asked(gs, gs.my_club, year)
	if answer.is_empty() and not gs.can_pitch_board():
		return
	var box := _box(("Ask the board for %s" if answer.is_empty() else "We asked the board for %s") % sum, "BudgetPitch")
	body.add_child(box)
	var v := box.get_child(0) as VBoxContainer
	if not answer.is_empty():
		var said := "The board said yes. We have %s more for %d. That season's goal is %s." % [sum, year, _least(str(answer.get("least", "")))] if bool(answer["yes"]) \
				else "The board said no. Its confidence in you fell to %d%%. We can't ask again this off-season." % maxi(0, int(answer["chance"]) - BoardPitch.REFUSED)
		var l := _para(said, UiKit.SECONDARY, UiKit.TEXT)
		l.name = "PitchAnswer"
		v.add_child(l)
		return
	var chance := gs.board_confidence()
	var lost := BoardPitch.taxed(gs, gs.my_club, year)
	var gain := "%s more for football next season.%s" % [sum, "" if lost <= 0 \
			else " Tax takes up to %s of it if we spend past the soft cap." % ClubMoney.text(lost, year)]
	for row in [["Chance of a yes: %d%%, the board's confidence in you." % chance, "PitchChance"],
			["Gain: %s" % gain, "PitchGain"],
			["Consequence: next season's goal goes up at least one step. It will be %s." % _least(BoardPitch.least(gs, gs.my_club)), "PitchGoal"],
			["If no: the board's confidence falls from %d%% to %d%%." % [chance, maxi(0, chance - BoardPitch.REFUSED)], "PitchNo"]]:
		v.add_child(UiKit.stake_row(str(row[0]), str(row[1])))
	v.add_child(_para("We can ask once, before the National Draft.", UiKit.SECONDARY, UiKit.TEXT))
	var b := UiKit.btn("Ask the board", UiKit.SECONDARY)
	b.name = "PitchAsk"
	b.custom_minimum_size.y = 44
	if ask.is_valid():
		b.pressed.connect(ask)
	v.add_child(b)


## The least goal a yes asks for, in words: "Make the finals", or harder.
static func _least(key: String) -> String:
	if key == "":
		return "a step harder"
	var season: Season = GameState.season
	var said := "\"%s\"" % ClubLife.goal_of(key, season.clubs.size(), season.finalists())["text"]
	return said if key == ClubLife.GOAL_LADDER[-1] else said + " or harder"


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


## The department bar: coaches, departments, tax and what is left, with the soft cap marked.
static func _bar(book: Dictionary, year: int) -> Control:
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.name = "BudgetBar"
	var most := maxf(1.0, float(book["limit"]))
	var track := Control.new()
	track.name = "Track"
	track.custom_minimum_size = Vector2(0, 22)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(track)
	_piece(track, 0.0, 1.0, UiKit.INK)
	var at := 0.0
	for part in PARTS:
		var key := str(part[0])
		if key == "left":
			continue
		var share := clampf(float(book[key]) / most, 0.0, 1.0 - at)
		if share > 0.0:
			_piece(track, at, at + share, _part_ink(key))
		at += share
	if ClubMoney.capped(year) and most > ClubMoney.SOFT_CAP:
		var mark := ColorRect.new()
		mark.name = "SoftCapMark"
		mark.color = UiKit.TEXT
		mark.anchor_left = ClubMoney.SOFT_CAP / most
		mark.anchor_right = mark.anchor_left
		mark.anchor_bottom = 1.0
		mark.offset_left = -1.0
		mark.offset_right = 1.0
		mark.offset_top = -4.0
		mark.offset_bottom = 4.0
		track.add_child(mark)
		var tag := UiKit.line("Soft cap %s" % ClubMoney.text(ClubMoney.SOFT_CAP, year), UiKit.FINE, UiKit.TEXT)
		tag.name = "SoftCapTag"
		var row := Control.new()
		row.custom_minimum_size = Vector2(0, 20)
		row.add_child(tag)
		tag.anchor_left = mark.anchor_left
		tag.anchor_right = mark.anchor_left
		tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		tag.offset_right = 2.0
		tag.offset_top = 3.0
		v.add_child(row)
	return v


## One block of the bar, from share `from` to share `to`.
static func _piece(track: Control, from: float, to: float, ink: Color) -> void:
	var r := ColorRect.new()
	r.color = ink
	r.anchor_left = from
	r.anchor_right = to
	r.anchor_bottom = 1.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(r)


## The three departments: what each does at its level, and what a step up or down does and moves.
static func _departments(body: VBoxContainer, change: Callable) -> void:
	var gs := GameState
	var year := gs.money_year()
	var left := int(ClubMoney.book(gs, gs.my_club, year)["left"])
	# Standard in all three can be past our money: the best funded started lower (ClubBudget.fit_to).
	if gs.offseason_open() and ClubBudget.total_m(ClubBudget.defaults()) > gs.department_room_m() + 0.001:
		var short := _para("Standard in all three costs %s. Coach wages leave us %s." % [
				ClubBudget.money_m(ClubBudget.total_m(ClubBudget.defaults()), year),
				ClubBudget.money_m(maxf(0.0, gs.department_room_m()), year)], UiKit.SECONDARY, UiKit.EMPH)
		short.name = "BudgetShort"
		body.add_child(short)
	for area in ClubBudget.AREA_ORDER:
		var level := gs.department_budget_level(area)
		var card := UiKit.panel(UiKit.PANEL, UiKit.GAP, 8)
		card.name = "Budget_" + area
		body.add_child(card)
		var v := UiKit.vbox(UiKit.Space.TIGHT)
		card.add_child(v)
		var head := UiKit.hbox(UiKit.GAP)
		v.add_child(head)
		var label := UiKit.lbl(str(ClubBudget.AREA_LABEL[area]), UiKit.NAME, UiKit.HEAD, true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(label)
		head.add_child(UiKit.line("%s · %s" % [ClubBudget.level_label(level),
				ClubBudget.money_m(ClubBudget.cost_m(level), year)], UiKit.SECONDARY, UiKit.TEXT, true))
		var current := _para(_effect(area, level), UiKit.SECONDARY, UiKit.TEXT)
		current.name = "BudgetBenefit_" + area
		v.add_child(current)
		var can := gs.can_set_department_budget(area, level + 1)
		if level > 0:
			v.add_child(_step(area, level - 1, "Lower to %s" % ClubBudget.level_label(level - 1),
					"%s to spend elsewhere." % ClubMoney.text(gs.department_step_cost(area, -1), year),
					_effect(area, level - 1), "BudgetDown_" + area))
		if level < ClubBudget.LEVELS.size() - 1:
			var cost := gs.department_step_cost(area)
			var plain := int(round((ClubBudget.cost_m(level + 1) - ClubBudget.cost_m(level)) * 1000000.0))
			v.add_child(_step(area, level + 1, "Raise to %s" % ClubBudget.level_label(level + 1), _effect(area, level + 1),
					"%s more%s." % [ClubMoney.text(cost, year),
						", %s of it tax" % ClubMoney.text(cost - plain, year) if cost > plain else ""],
					"BudgetNext_" + area))
		if level < ClubBudget.LEVELS.size() - 1 and not can:
			var why := _para("We have %s left, so we can't raise it." % ClubMoney.text(left, year), UiKit.FINE, UiKit.EMPH)
			why.name = "BudgetWhy_" + area
			v.add_child(why)
		var controls := UiKit.hbox(UiKit.Space.CLOSE)
		v.add_child(controls)
		for step in [["Lower", -1, level > 0], ["Raise", 1, can]]:
			var b := UiKit.btn(str(step[0]), UiKit.SECONDARY)
			b.name = "Budget%s_%s" % [str(step[0]), area]
			b.custom_minimum_size.y = 44
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not bool(step[2]) or not gs.offseason_open()
			b.pressed.connect(change.bind(area, level + int(step[1])))
			controls.add_child(b)


## What a department does at a level, without the gate words High performance's line carries.
static func _effect(area: String, level: int) -> String:
	var text := ClubBudget.benefit_text(area, level)
	var lines := text.split("\n")
	if lines.size() < 2:
		return text
	var line := lines[0] if level >= ClubBudget.STANDARD else lines[1]
	return line.substr(line.find(": ") + 2)


## One step, up or down: its name, then what it gains and what it costs us.
static func _step(area: String, level: int, title: String, gain: String, cost: String, name: String) -> Control:
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.name = name
	v.add_child(UiKit.spacer(UiKit.Space.HAIR))
	v.add_child(UiKit.lbl(title, UiKit.SECONDARY, UiKit.TEXT, true))
	v.add_child(UiKit.stake_row("Gain: " + gain, "Gain_%s_%d" % [area, level]))
	v.add_child(UiKit.stake_row("Consequence: " + cost, "Cost_%s_%d" % [area, level]))
	return v


## What each of our coaches is paid, you included, and what one out of contract asks.
static func _coaches() -> Control:
	var gs := GameState
	var year := gs.money_year()
	var box := _box("Coach wages", "BudgetCoaches")
	var v := box.get_child(0) as VBoxContainer
	v.add_child(_row("You, senior coach", ClubMoney.text(ClubMoney.counted(ClubMoney.YOUR_WAGE, "SC"), year), "Wage_SC"))
	var yours := _para("You're paid %s. A fifth of a senior coach's wage sits outside the soft cap." \
			% ClubMoney.text(ClubMoney.YOUR_WAGE, year), UiKit.FINE, UiKit.MUTED)
	yours.name = "WageYours"
	v.add_child(yours)
	var staff := gs.club_staff(gs.my_club)
	var ending := gs.expiring_staff()
	for job in Coaches.JOBS:
		if job == "SC":
			continue
		if not staff.has(job):
			v.add_child(_row("%s: vacant" % str(Coaches.JOB_LABEL[job]), "None", "Wage_" + str(job)))
			continue
		var c: Dictionary = staff[job]
		v.add_child(_row("%s, %s" % [GameDB.player_display_name(c), CoachBoard.job_words(str(job))],
				ClubMoney.text(int(c.get("wage", 0)), year), "Wage_" + str(job)))
		if ending.has(c):
			var ask := _para("His contract is up. He asks %s a season to re-sign." \
					% ClubMoney.text(ClubMoney.coach_ask(c, str(job)), year), UiKit.FINE, UiKit.EMPH)
			ask.name = "WageAsk_" + str(job)
			v.add_child(ask)
	return box


## Every club's revenue and its three departments, richest first, ours marked.
static func _clubs(wide: bool) -> Control:
	var gs := GameState
	var year := gs.money_year()
	var box := _box("Every club", "BudgetClubs")
	var v := box.get_child(0) as VBoxContainer
	v.add_child(_para("Richest first. The same rules for all of us.", UiKit.FINE, UiKit.MUTED))
	var clubs: Array = gs.season.clubs.map(func(c): return str(c))
	clubs.sort_custom(func(a, b):
		var ra := ClubMoney.revenue(gs, a)
		var rb := ClubMoney.revenue(gs, b)
		return ra > rb if ra != rb else a < b)
	var col := 72.0 if wide else 60.0
	var head := UiKit.hbox(UiKit.Space.TIGHT)
	v.add_child(head)
	var first := UiKit.line("Revenue", UiKit.FINE, UiKit.MUTED)
	first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(first)
	for area in ClubBudget.AREA_ORDER:
		head.add_child(_cell(str(SHORT[area]), col, UiKit.MUTED))
	for code in clubs:
		var mine: bool = code == gs.my_club
		var split: Dictionary = gs.department_budget if mine else gs.rival_budgets.get(code, {})
		var back := PanelContainer.new()
		back.name = "Club_" + code
		var sb := UiKit.line_row(false)
		if mine:
			UiKit.mark_your_row(sb, code)
		sb.content_margin_left = 6
		sb.content_margin_top = 2 if wide else 5
		sb.content_margin_bottom = 2 if wide else 5
		back.add_theme_stylebox_override("panel", sb)
		v.add_child(back)
		var row := UiKit.hbox(UiKit.Space.TIGHT)
		back.add_child(row)
		var who: BoxContainer = UiKit.hbox(UiKit.Space.CLOSE) if wide else UiKit.vbox(0)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.add_child(UiKit.line(GameDB.club_short(code), UiKit.SECONDARY, UiKit.club_name_colour(UiKit.club_ink(code)), true))
		who.add_child(UiKit.line(ClubMoney.text(ClubMoney.revenue(gs, code), year), UiKit.FINE, UiKit.TEXT))
		row.add_child(who)
		for area in ClubBudget.AREA_ORDER:
			var level := int(split.get(area, ClubBudget.STANDARD))
			row.add_child(_cell(ClubBudget.level_label(level), col,
					UiKit.MUTED if level == ClubBudget.STANDARD else UiKit.TEXT, level != ClubBudget.STANDARD))
	return box


## One fixed-width cell of the clubs' table.
static func _cell(text: String, width: float, ink: Color, bold := false) -> Label:
	var l := UiKit.line(text, UiKit.FINE, ink, bold)
	l.custom_minimum_size.x = width
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l
