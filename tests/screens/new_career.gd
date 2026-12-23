## New career (the year step and the setup form on the menu, Main.gd): its
## buttons, by name, in one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")


## The year step (Legacy mode): a tap on the year, "2026" being today's league.
## No step on screen (no Legacy sets), no tap: returns "".
static func pick_year(t: SceneTree, id := "2026") -> String:
	var b := S.find(t, "StartYear_" + id)
	if b == null:
		return ""
	var sc := S.find(t, "StartsScroll") as ScrollContainer
	if sc != null:
		sc.ensure_control_visible(b)
		await S.settle(t)
	return await S.tap(t, "StartYear_" + id)


## The Start row: "redraft" (League redraft) or "real" (Real lists).
static func pick_start(t: SceneTree, key: String) -> String:
	var b := option(t, "StartMode", key)
	if b == null:
		return "no StartMode_%s" % key
	_into_view(b)
	await S.settle(t)
	return await S.tap(t, "StartMode_" + key)


## Start: begins the career and waits for Choose your club (route "draft").
static func start(t: SceneTree) -> String:
	var b := S.find(t, "StartCareer")
	if b == null:
		return "no StartCareer"
	_into_view(b)
	await S.settle(t)
	var why := await S.tap(t, "StartCareer")
	if why != "":
		return why
	return "" if await S.at(t, "draft") else "Start did not reach the draft (at %s)" % S.router(t).current()


## Scroll the form so a finger can reach `c`.
static func _into_view(c: Control) -> void:
	var p := c.get_parent()
	while p != null and not (p is ScrollContainer):
		p = p.get_parent()
	if p != null:
		(p as ScrollContainer).ensure_control_visible(c)


## On a phone the form's steps take turns: this opens the one that holds `c`, as its tab does. What
## a step holds is in the tree whether the step shows or not. On a wide window's two pages several steps share a tab.
static func turn_to(t: SceneTree, c: Node) -> void:
	var step := c
	while step != null and not str(step.name).begins_with("Step_"):
		step = step.get_parent()
	if step == null or (step as Control).visible:
		return
	var id := str(step.name).trim_prefix("Step_")
	var tab := S.find(t, "StepTab_" + id) as Button
	if tab == null:
		tab = S.find(t, "StepTab_" + ("challenge" if id == "difficulty" else "league")) as Button
	if tab != null:
		tab.pressed.emit()


## A part of the form by name. Unless `hidden` is true its step is opened first.
static func _part(t: SceneTree, name: String, under: Node, hidden: bool) -> Control:
	if not hidden:
		turn_to(t, S.find(t, name, under, true))
	return S.find(t, name, under, hidden)


# --- The setup form: getters ----------------------------------------------------

static func setup_form(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NewCareerSetup", under, hidden)


static func setup_title(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SetupTitle", under)


## The season the career starts in, on number plates beside the title ("" when there is none), and
## what plays out before it.
static func setup_year(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SetupYear", under, hidden)


static func setup_year_words(t: SceneTree, under: Node = null) -> String:
	var plates := setup_year(t, under)
	return str(plates.get("words")) if plates != null else ""


static func setup_year_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SetupYearNote", under, hidden)


## The year step: its box, its scroll, every year button, and one year's.
static func starts(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Starts", under)


static func starts_scroll(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StartsScroll", under, hidden)


static func years(t: SceneTree, under: Node = null) -> Array:
	var from: Node = under if under != null else t.current_scene
	var out := []
	if from == null:
		return out
	for c in from.find_children("StartYear_*", "Control", true, false):
		if not c.is_queued_for_deletion() and (c as Control).is_visible_in_tree():
			out.append(c)
	return out


static func year(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StartYear_" + id, under, hidden)


## A choice row's option and its note, by the row's prefix: "StartMode",
## "Challenge", "Goal", "BoardPatience", "RivalRecruiting", "Tutorials",
## "Controversies", "Supplements", "Canberra", "Prospect", "ForgedClub".
## e.g. option(t, "Challenge", "rebuild") is Challenge_rebuild. Its step is opened first on a phone,
## unless `hidden` is true.
static func option(t: SceneTree, prefix: String, key: String, under: Node = null, hidden := false) -> Control:
	return _part(t, "%s_%s" % [prefix, key], under, hidden)


## What the picked answer means: the line on its card, or the list of facts under a yes or no. Fetch
## it again after a pick.
static func option_note(t: SceneTree, prefix: String, under: Node = null, hidden := false) -> Control:
	return _part(t, prefix + "Note", under, hidden)


## The words of option_note, a list's facts a line each ("2030: Canberra join …"); "" when there is none.
static func note_text(t: SceneTree, prefix: String, under: Node = null, hidden := false) -> String:
	var note := option_note(t, prefix, under, hidden)
	return str(note.get("text")) if note != null else ""


## The Forge-made club's row ("Bring <club>" / "Not this time").
static func forged_row(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return _part(t, "ForgedClub", under, hidden)


static func start_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StartCareer", under, hidden)


## "Start a new career?" (a saved career will be replaced): its Start button.
static func confirm_overwrite_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ConfirmNewCareer", under, hidden)


## "Your first season is <year>": the warning before seasons play out without
## you (a club joining later), and its Back and Start buttons.
static func sim_ahead_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimAheadWarning", under, hidden)


static func sim_ahead_back_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimAheadBack", under)


static func sim_ahead_confirm_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimAheadConfirm", under)


# --- The setup form: verbs ------------------------------------------------------

## A tap on a choice row's option (scrolled into reach first), e.g.
## pick_option(t, "Challenge", "rebuild"), pick_option(t, "ForgedClub", "in").
static func pick_option(t: SceneTree, prefix: String, key: String) -> String:
	var what := "%s_%s" % [prefix, key]
	var b := option(t, prefix, key)
	if b == null:
		return "no " + what
	_into_view(b)
	await S.settle(t)
	return await S.tap(t, what)


## Start on the "Start a new career?" sheet, then wait for the draft.
static func confirm_overwrite(t: SceneTree) -> String:
	var why := await S.tap(t, "ConfirmNewCareer")
	if why != "":
		return why
	return "" if await S.at(t, "draft") else "Start new career did not reach the draft (at %s)" % S.router(t).current()


## Back on the sim-ahead warning (it closes; the form stays).
static func sim_ahead_back(t: SceneTree) -> String:
	return await S.tap(t, "SimAheadBack")


## Start on the sim-ahead warning: the seasons play out, then the draft
## (Choose your club). Waits up to `limit` frames.
static func sim_ahead_confirm(t: SceneTree, limit := 6000) -> String:
	var why := await S.tap(t, "SimAheadConfirm")
	if why != "":
		return why
	return "" if await S.at(t, "draft", limit) else "the sim-ahead start did not reach the draft (at %s)" % S.router(t).current()


## The draft-timing row (shown only where a start has a choice of draft).
static func draft_timing(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftTiming", under, hidden)
