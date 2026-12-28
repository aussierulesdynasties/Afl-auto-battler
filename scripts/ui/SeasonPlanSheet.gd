class_name SeasonPlanSheet
extends RefCounted
## Your season plan (Conditioning.gd), reached from the hub and Training by
## one line of words: "Building, peak due in August". The sheet draws the
## season line (your plan against the legs your department delivers), then the
## four plans, each with its own shape over the year and what it gains and costs
## as lines of a figure each. At a revision point a tap picks one, the line above
## redraws, and Confirm sets it. Between revision points the plans stay on view,
## locked, with when the next chance comes. Nothing is recommended: every plan
## says what it costs.

## From this screen width the sheet is wide: the four plans stand side by side.
const WIDE := 760.0
## The sheet's width: a phone's, a PC's.
const SHEET_W := [560.0, 1140.0]


## The line that opens the sheet: the headline in words, the plan under it,
## and whether it can be changed this week. One tap.
static func line(host: Control, on_close: Callable = Callable()) -> Control:
	var words: String = GameState.fitness_status_line()
	if words == "":
		return null
	var sub: String = Conditioning.PLAN_LABEL[GameState.fitness_plan(GameState.my_club)]
	var change := "Set it before round 1" if GameState.fitness_week() == 0 else "You can change it this week"
	if GameState.can_revise_fitness():
		if words.begins_with("Steady"):
			# The headline already says steady; do not say it twice.
			sub = change
		else:
			sub += " · " + change.to_lower()
	var b := UiParts.link_row(words, sub)
	b.name = "SeasonPlanLine"
	b.find_child("Title", true, false).name = "SeasonPlanWords"
	b.find_child("Detail", true, false).name = "SeasonPlanSub"
	b.pressed.connect(func(): open(host, on_close))
	return b


## Opens the season plan sheet over host and returns its overlay; on_close runs when it shuts.
static func open(host: Control, on_close: Callable = Callable()) -> Control:
	var wide := UiKit.view_width(host) >= WIDE
	var box := UiKit.modal_box(host, SHEET_W[1] if wide else SHEET_W[0], 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "SeasonPlanSheet"
	var state := {"draft": GameState.fitness_plan(GameState.my_club), "wide": wide,
			"short": UiKit.view_height(host) < 640.0}
	if GameState.can_revise_fitness():
		# The coach has looked at the plan while it can change: the Hub's
		# "Review the fitness plan" job is dealt with, kept or changed.
		WeekChecklist.mark(GameState, "fitness")
	var done := func():
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call()
	UiKit.close_on_outside_tap(box, done)
	_build(host, box, state, done)
	return overlay


## Fills the sheet from state (the draft plan and whether it is wide): the plans, when they can
## next change, and the buttons.
static func _build(host: Control, box: Dictionary, state: Dictionary, done: Callable) -> void:
	var body: VBoxContainer = box["body"]
	var footer: VBoxContainer = box["footer"]
	UiKit.clear(body)
	UiKit.clear(footer)
	var wide: bool = state["wide"]
	var me: String = GameState.my_club
	var week: int = GameState.fitness_week()
	var bye: int = GameState.fitness_bye_week(me)
	var open_now: bool = GameState.can_revise_fitness()
	var current: String = GameState.fitness_plan(me)
	var draft: String = str(state["draft"])
	var changed := draft != current
	var rec: Dictionary = GameState.fitness_record(me)
	# The line you would be on if you confirmed: what the chart and words show.
	var shown: Dictionary = Conditioning.revise(rec, week, draft) if changed else rec
	var level: int = GameState.fitness_hp_level(me)

	# What the season line says, in words, then the line itself with its legend.
	var head := UiKit.vbox(0)
	head.add_child(UiKit.sheet_title("Fitness plan"))
	var words := UiKit.lbl(Conditioning.status_line(shown, week), UiKit.NAME, UiKit.TEXT, true)
	words.name = "SeasonPlanSheetWords"
	head.add_child(words)
	body.add_child(head)
	var chart := SeasonLine.new().setup(shown, level, week)
	chart.name = "SeasonLineChart"
	chart.custom_minimum_size = Vector2(0, 132 if not wide else (96 if bool(state["short"]) else 146))
	body.add_child(chart)
	body.add_child(SeasonLine.legend())

	var plans: BoxContainer = UiKit.hbox(UiKit.GAP) if wide else UiKit.vbox(UiKit.GAP)
	plans.name = "SeasonPlans"
	for key in Conditioning.PLANS:
		plans.add_child(_plan_card(str(key), draft, open_now, level, not wide, func():
			state["draft"] = str(key)
			_build(host, box, state, done)))
	body.add_child(plans)
	var dept := UiKit.lbl(Conditioning.department_line(level), UiKit.SECONDARY, UiKit.TEXT)
	dept.name = "SeasonPlanDepartment"
	body.add_child(dept)

	# The only way on once the plan is locked; beside Confirm it is the quiet one.
	var close := UiKit.text_action("Close", UiKit.NAME) if open_now else UiKit.btn("Close", UiKit.NAME)
	close.name = "SeasonPlanClose"
	close.pressed.connect(done)
	if not open_now:
		var next := Conditioning.next_revision_name(week, bye)
		UiParts.foot(footer, _note("The plan is locked in. You can change it again at %s." % next if next != ""
				else "The plan is locked in for the rest of the year.", "SeasonPlanNote"), [close], wide)
		return
	# What stands beside Confirm: what changing now costs, or why Confirm is off.
	var says: Control = null
	if not changed:
		says = _note("Pick another plan to change it", "SeasonPlanConfirmWhy")
	elif Conditioning.late_cost(draft, week, bye) != "":
		says = _note(Conditioning.late_cost(draft, week, bye), "SeasonPlanNote")
	var confirm := UiKit.btn("Confirm", UiKit.NAME, true)
	confirm.name = "SeasonPlanConfirm"
	confirm.disabled = not changed
	confirm.pressed.connect(func():
		if GameState.set_fitness_plan(draft):
			state["draft"] = GameState.fitness_plan(me)
			_build(host, box, state, done))
	UiParts.foot(footer, says, [close, confirm], wide)


## A line beside the buttons.
static func _note(text: String, node_name: String) -> Label:
	var l := UiKit.lbl(text, UiKit.BODY, UiKit.TEXT)
	l.name = node_name
	return l


## One plan as a card: its name, its shape over the year, what it gains and what it costs.
## A tap picks it (`on_pick`) while the plan can change, and the one picked is outlined and
## ticked; locked, the plan in force says so. `beside` stands the two sides side by side.
static func _plan_card(key: String, draft: String, open_now: bool, level: int, beside: bool,
		on_pick: Callable) -> Control:
	var on := key == draft
	var holder := MarginContainer.new()
	holder.name = "PlanRow_" + key
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_stretch_ratio = 1.0
	var face := UiParts.RowButton.new()
	# Locked, it is a card and not a button: nothing on it can be picked.
	face.name = "Plan_" + key if open_now else "PlanCard"
	face.disabled = not open_now
	face.inset(UiKit.Space.PAD, UiKit.Space.PAD, UiKit.Space.ROOM)
	UiKit.paint_choice(face, on)
	if not open_now:
		face.add_theme_stylebox_override("disabled", face.get_theme_stylebox("normal"))
		face.mouse_default_cursor_shape = Control.CURSOR_ARROW
	else:
		face.pressed.connect(on_pick)
	holder.add_child(face)
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	face.row.add_child(v)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(UiKit.lbl(str(Conditioning.PLAN_LABEL[key]), UiKit.NAME, UiKit.TEXT, true))
	if on and not open_now:
		var now := UiKit.line("In force", UiKit.SECONDARY, UiKit.label_ink(UiKit.SURFACE), true)
		now.name = "PlanInForce"
		words.add_child(now)
	if beside:
		var top := UiKit.hbox(UiKit.Space.COLUMN)
		top.add_child(words)
		top.add_child(SeasonLine.Shape.new(key))
		# Clear of the ticked corner.
		top.add_child(UiKit.spacer(0))
		v.add_child(top)
	else:
		v.add_child(words)
		v.add_child(SeasonLine.Shape.new(key, Vector2(0, 34)))
	v.add_child(effects(key, level, beside))
	NewsFront._ignore_mouse(v)
	return holder


## What a plan does at a department level (Conditioning.plan_facts), named
## "PlanEffect_<key>": Gain and Consequence, a line for each size, and the days it does
## not decide under them. Pre-season's plan cards show the same.
static func effects(key: String, level: int, beside: bool) -> Control:
	var f := Conditioning.plan_facts(key, level)
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "PlanEffect_" + key
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UiParts.stakes(f["gain"], f["cost"], beside, str(f["gain_when"]), str(f["cost_when"])))
	if str(f["note"]) != "":
		var note := UiKit.lbl(str(f["note"]), UiKit.SECONDARY, UiKit.TEXT)
		note.name = "PlanNote"
		v.add_child(note)
	return v
