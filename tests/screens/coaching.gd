## Coaching (CoachingScene, route "coaching"): How we play (the game plans,
## the list's profile), recent games and form, the sim's orders, the board,
## the list and cap and the staff line, by name, in one place. See
## tests/screens/screen.gd.
##
## Suites often build the screen (or the plans' column) themselves, so every
## getter takes `under`; without it, the current scene is searched.

const S := preload("res://tests/screens/screen.gd")


## Every visible, not-leaving control under `under` (or the scene) whose name
## matches `pattern`, of class `cls`.
static func _all(t: SceneTree, pattern: String, under: Node = null, cls := "Control") -> Array:
	return S.find_all(t, pattern, under, cls)


# --- the layout ------------------------------------------------------------------

## A wide PC's three columns (CoachingColumns).
static func columns(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachingColumns", under, hidden)


## A short PC's two stages (CoachingStages) and a stage's tab: "play" (How we
## play) or "club" (The club), Stage_<key>.
static func stages(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachingStages", under, hidden)


static func stage_tab(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Stage_" + key, under, hidden)


# --- How we play ---------------------------------------------------------------------

static func how_we_play(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HowWePlay", under, hidden)


## A game plan's row (ClubPlan_<key>: "contest", "attacking", "defensive",
## "controlled"...).
static func plan_tile(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubPlan_" + key, under, hidden)


## A part of a plan's row, under `tile`: "Plan" (its name), "Strength", "Known".
static func plan_tile_part(t: SceneTree, part: String, tile: Node, hidden := false) -> Control:
	return S.find(t, part, tile, hidden)


static func plan_trade_off(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanTradeOff", under, hidden)


static func plan_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlanNote", under)


static func plan_fit(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlanFit", under)


## The list's profile (ListProfile) and its rows (Profile_<dim>: "finishing",
## "aerial"...). What a tap on one says is Detail_<dim>, under it in the list's profile.
static func list_profile(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListProfile", under, hidden)


static func profile_row(t: SceneTree, dim: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Profile_" + dim, under, hidden)


static func profile_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "Profile_*", under, "Button", hidden)


static func profile_detail(t: SceneTree, row: Node) -> Control:
	if row == null:
		return null
	return S.find(t, "Detail_" + str(row.name).trim_prefix("Profile_"), list_profile(t, null, true))


# --- the club: form, the sim, the board, the list, the staff -------------------------

## Recent games (Form) and a player named in it: Form_hot_<id> or Form_cold_<id>.
static func form(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Form", under, hidden)


static func form_player(t: SceneTree, kind: String, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Form_%s_%s" % [kind, id], under, hidden)


static func board_confidence(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoardConfidence", under, hidden)


static func board_goal_why(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoardGoalWhy", under, hidden)


static func list_and_cap(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListAndCap", under, hidden)


static func staff(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Staff", under, hidden)


## A job's line in the staff section (StaffLine_<job>).
static func staff_line(t: SceneTree, job: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StaffLine_" + job, under, hidden)


static func open_staff_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OpenStaff", under, hidden)


static func open_list_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "OpenList", under)


# --- the sim's orders ------------------------------------------------------------------

static func sim_orders_section(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimOrdersSection", under, hidden)


## An order's line in the section (SimOrderLine_<i>).
static func sim_order_line(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimOrderLine_%d" % i, under, hidden)


static func sim_orders_open_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimOrdersOpen", under, hidden)


## The orders sheet (SimOrders), a question's options (SimOrderOptions_<q>)
## and an option (SimOrder_<q>_<key>).
static func sim_orders(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimOrders", under, hidden)


static func sim_order_options(t: SceneTree, q: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimOrderOptions_" + q, under, hidden)


static func sim_order(t: SceneTree, q: String, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimOrder_%s_%s" % [q, key], under, hidden)


# --- what the coach does ------------------------------------------------------------------

## Choose a game plan by its row.
static func choose_plan(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "ClubPlan_" + key, under)


## A short PC: How we play ("play") or The club ("club").
static func show_stage(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Stage_" + key, under)


## The sim's orders: open the sheet, answer a question, Done.
static func open_sim_orders(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SimOrdersOpen", under)


static func set_sim_order(t: SceneTree, q: String, key: String, under: Node = null) -> String:
	var why := await show_sim_question(t, q, under)
	return why if why != "" else await S.tap(t, "SimOrder_%s_%s" % [q, key], under)


## Turn the sheet to question `q` (SimOrdersTab_<q>); a full PC has all three on show and no tabs.
static func show_sim_question(t: SceneTree, q: String, under: Node = null) -> String:
	if S.find(t, "SimOrdersTab_" + q, under) == null and S.find(t, "SimOrderOptions_" + q, under) != null:
		return ""
	return await S.tap(t, "SimOrdersTab_" + q, under)


static func close_sim_orders(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SimOrdersDone", under)


## Staff: opens route "staff".
static func open_staff(t: SceneTree, under: Node = null) -> String:
	var why := await S.tap(t, "OpenStaff", under)
	if why != "" or under != null:
		return why
	return "" if await S.at(t, "staff") else "Staff did not open (at %s)" % S.router(t).current()


static func open_list(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "OpenList", under)


## The section for a plan of your own.
static func own_plan_section(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OwnPlanSection", under, hidden)
