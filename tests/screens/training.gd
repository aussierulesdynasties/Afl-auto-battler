## Training (TrainingScene, route "training"): the list of trainees and the
## group plans, a player's page (development focus, stat focus, plan and
## position to learn), the rises, the season plan sheet, and the training
## report, by name, in one place. See tests/screens/screen.gd.
##
## Suites often build the screen themselves, and the training report and the
## season plan sheet also open over the hub, so every getter takes `under`:
## the screen's root, the hub, or a sheet. Without it, the current scene is
## searched.

const S := preload("res://tests/screens/screen.gd")


## Every visible, not-leaving control under `under` (or the scene) whose name
## matches `pattern`, of class `cls`.
static func _all(t: SceneTree, pattern: String, under: Node = null, cls := "Control") -> Array:
	return S.find_all(t, pattern, under, cls)


# --- the page ------------------------------------------------------------------

## The first-visit intro over Training (closed by Back).
static func intro(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingIntro", under)


static func stat_guide_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StatGuideButton", under)


## The top bar's Back.
static func top_back(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TopBarBack", under)


static func header(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingHeader", under)


static func band(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingBand", under)


static func body(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingBody", under)


static func hero(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingHero", under)


static func news(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingNews", under)


static func trade_off(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingTradeOff", under)


# --- the list --------------------------------------------------------------------

static func list_panel(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingListPanel", under)


static func list_scroll(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ListScroll", under)


static func rows(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingRows", under)


## The PC grid (TrainingGrid); there can be one per group.
static func grids(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "TrainingGrid", under)


static func role_tabs(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RoleTabs", under)


static func group_hint(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "GroupHint", under)


## Each line's band of cards (Band_<role>) and its heading (GroupHead_<role>).
static func bands(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Band_*", under, "GridContainer")


static func group_heads(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "GroupHead_*", under, "Label")


## A player's row or card, the button a finger taps (Trainee_<id>).
static func trainee(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Trainee_" + id, under)


## Every trainee button, in tree order.
static func trainees(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Trainee_*", under, "Button")


## The id on a trainee button.
static func trainee_id(b: Node) -> String:
	return str(b.name).trim_prefix("Trainee_") if b != null else ""


## A player's card on the PC grid (Card_<id>, a PanelContainer).
static func card(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Card_" + id, under)


static func cards(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Card_*", under, "PanelContainer")


## A part of a card or row, under `card_node`: "Position", "Rating", "Status",
## "CardMiddle", "ClubBar", "TraineeName", "Ticked", "GridHole".
static func card_part(t: SceneTree, part: String, card_node: Node) -> Control:
	return S.find(t, part, card_node)


## The ticks on the picked players (Ticked).
static func ticks(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Ticked", under)


# --- group plans (the bulk row) --------------------------------------------------------

static func bulk_row(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BulkRow", under)


static func group_plan(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "GroupPlan_" + key, under)


static func group_plans(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "GroupPlan_*", under, "Button")


static func clear_bulk_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClearBulk", under)


# --- a player's page ---------------------------------------------------------------------

static func player_head(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerHead", under)


## His name on his page, a link to his profile.
static func player_name_link(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerNameLink", under)


static func all_players_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AllPlayers", under)


## Stats | Training on his page (AdvancedToggle).
static func stats_toggle(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AdvancedToggle", under)


static func player_columns(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerColumns", under)


static func player_stats(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerStats", under)


## Development focus | Stat focus tabs on a PC (FocusTabs, FocusTabs_dev,
## FocusTabs_stat).
static func focus_tabs(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FocusTabs", under)


static func focus_tab(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "FocusTabs_" + key, under)


static func development_focus(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DevelopmentFocus", under)


static func trait_hint(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TraitHint", under)


static func stat_focus(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StatFocus", under)


## A stat on the stat focus grid (StatFocusPick_<key>).
static func stat_pick(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "StatFocusPick_" + key, under)


static func stat_picks(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "StatFocusPick_*", under, "Button")


static func stat_lock_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StatFocusLock", under)


static func stat_locked(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StatFocusLocked", under)


## His training plan picker (PlayerPlan, its buttons PlayerPlan_<key>).
static func plan_picker(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerPlan", under)


static func plan_choice(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "PlayerPlan_" + key, under)


static func plan_choices(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "PlayerPlan_*", under, "Button")


## A position to learn (PlayerLearn, its buttons PlayerLearn_<key>), what it
## costs (LearnCost), and the line when two are already learning (LearnFull).
static func learn_picker(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerLearn", under)


static func learn_choice(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "PlayerLearn_" + key, under)


static func learn_choices(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "PlayerLearn_*", under, "Button")


static func learn_cost(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LearnCost", under)


static func learn_full(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LearnFull", under)


## A sheet button's words and number (SheetWords, SheetNumber), under `b`.
static func sheet_words(t: SceneTree, b: Node) -> Control:
	return S.find(t, "SheetWords", b)


static func sheet_number(t: SceneTree, b: Node) -> Control:
	return S.find(t, "SheetNumber", b)


# --- the rises ---------------------------------------------------------------------------

static func rises(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingRises", under)


static func rise_count(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingRiseCount", under)


static func rise_words(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingRiseWords", under)


static func club_rule(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingClubRule", under)


## The "now" figure on a rise's row (RiseTo), under `row`.
static func rise_to(t: SceneTree, row: Node) -> Control:
	return S.find(t, "RiseTo", row)


# --- the season plan (Training and the hub) ----------------------------------------------

## The season plan's line on the page, and its words.
static func season_plan_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonPlanLine", under)


static func season_plan_words(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonPlanWords", under)


static func season_plan_sub(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonPlanSub", under)


static func season_plan_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonPlanSheet", under)


## A part of the sheet by its name: "SeasonPlans", "SeasonPlanConfirm",
## "SeasonPlanClose", "SeasonPlanSheetWords", "SeasonLineChart",
## "SeasonPlanDepartment", "SeasonPlanNote", "SeasonPlanConfirmWhy".
static func season_plan_part(t: SceneTree, part: String, under: Node = null) -> Control:
	return S.find(t, part, under)


## A plan on the sheet: its button (Plan_<key>), row (PlanRow_) and effect line
## (PlanEffect_).
static func season_plan(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Plan_" + key, under)


static func season_plan_row(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "PlanRow_" + key, under)


static func season_plan_effect(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "PlanEffect_" + key, under)


# --- the training report (over the hub, and kept in Training) ------------------------------

## The report's line on Training (TrainingReportLink).
static func report_link(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingReportLink", under)


static func report(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingReportSheet", under)


static func report_close_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrainingReportClose", under)


## The line when two are already learning a position (ReportRetrainFull).
static func report_retrain_full(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ReportRetrainFull", under)


## A riser's name on the report, a link to him (Name_<id>).
static func report_name(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Name_" + id, under)


## A riser's row (Row_<id>) and its stats line (Stats).
static func report_row(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Row_" + id, under)


## A player to retrain (Retrain_<id>) and a position to learn on it (LearnGo_<key>).
static func report_retrain(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Retrain_" + id, under)


static func report_learn(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "LearnGo_" + key, under)


# --- what the coach does -------------------------------------------------------------------

## Open a player's page from the list.
static func open_player(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Trainee_" + id, under)


## Back to the whole list from a player's page.
static func all_players(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "AllPlayers", under)


## Stats | Training on a player's page.
static func toggle_stats(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "AdvancedToggle", under)


## Development focus ("dev") or Stat focus ("stat") on a PC.
static func show_focus(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "FocusTabs_" + key, under)


## Pick a stat to focus on (not locked yet), then Lock in.
static func pick_stat(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "StatFocusPick_" + key, under)


static func lock_stat(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "StatFocusLock", under)


## His training plan, or a position for him to learn.
static func choose_plan(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "PlayerPlan_" + key, under)


static func choose_learn(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "PlayerLearn_" + key, under)


## A plan for every ticked player, and Clear.
static func set_group_plan(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "GroupPlan_" + key, under)


static func clear_bulk(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "ClearBulk", under)


static func open_stat_guide(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "StatGuideButton", under)


## The season plan: open its sheet, pick a plan, Confirm, or Close.
static func open_season_plan(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SeasonPlanLine", under)


static func pick_season_plan(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Plan_" + key, under)


static func confirm_season_plan(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SeasonPlanConfirm", under)


static func close_season_plan(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SeasonPlanClose", under)


## The training report: open it from its line, learn a position from it, Close.
static func open_report(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "TrainingReportLink", under)


static func learn_from_report(t: SceneTree, id: String, key: String, under: Node = null) -> String:
	var row := report_retrain(t, id, under)
	if row == null:
		return "no Retrain_%s on the report" % id
	return await S.tap(t, "LearnGo_" + key, row)


static func close_report(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "TrainingReportClose", under)
