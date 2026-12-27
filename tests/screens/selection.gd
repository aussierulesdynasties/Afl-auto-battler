## Team selection (SelectionScene, route "selection"): the oval's spots and the
## bench, the not-picked list, the picked player's bar, the side and week
## columns, the chemistry meter, and the Captaincy sheet, by name, in one place.
## See tests/screens/screen.gd.
##
## Suites often build the screen themselves (load(...).instantiate(), not the
## route), so every getter takes `under`: the screen's root, or a sheet on it.
## Without it, the current scene is searched.
##
## The Captaincy sheet (CaptaincySheet, its rules, its picker and the culture
## section) opens from My list (ListScene, route "list"), not from selection;
## it lives here because selection owns the captaincy controls. Its way in,
## CaptaincyOpen, is My list's (tests/screens/list.gd).

const S := preload("res://tests/screens/screen.gd")
const Tap := preload("res://tests/tap.gd")


## Every visible, not-leaving control under `under` (or the scene) whose name
## matches `pattern`, of class `cls`.
static func _all(t: SceneTree, pattern: String, under: Node = null, cls := "Control", hidden := false) -> Array:
	return S.find_all(t, pattern, under, cls, hidden)


# --- the screen and its columns ----------------------------------------------

## The team builder (TeamBuilder), the oval and list together.
static func builder(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TeamBuilder", under, hidden)


static func scroll(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SelectionScroll", under, hidden)


## The side page (the oval column).
static func side_page(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SidePage", under, hidden)


static func week_page(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekPage", under, hidden)


static func week_column(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekColumn", under, hidden)


static func week_scroll(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekScroll", under, hidden)


static func not_picked_column(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NotPickedColumn", under, hidden)


## The players-not-picked stage (a short PC: Our side | Not picked).
static func not_picked_stage(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NotPickedStage", under, hidden)


## A stage tab: "side" (Our side) or "rest" (Not picked), from the bar on the
## side's column (SelectionStages_*).
static func stage_tab(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SelectionStages_" + key, under, hidden)


static func stage_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StageNote", under, hidden)


static func bench_host(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BenchHost", under, hidden)


## Our team | their team (OvalView); its buttons are OvalView_mine and
## OvalView_<their key>.
static func oval_view(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OvalView", under, hidden)


static func oval_view_mine(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OvalView_mine", under, hidden)


## The view button that is not ours (their side), or null.
static func oval_view_theirs(t: SceneTree, under: Node = null) -> Control:
	var v := oval_view(t, under)
	if v == null:
		return null
	for b in v.get_children():
		if b is Button and str(b.name) != "OvalView_mine":
			return b
	return null


static func opp_projected(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OppProjected", under, hidden)


static func read_only_hint(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ReadOnlyHint", under, hidden)


static func back_to_match_day_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BackToMatchDay", under, hidden)


# --- the oval, the bench, the interchange --------------------------------------

## A position's card on the oval: "C", "WL", "RUCK", "FF", "FB"...
static func spot(t: SceneTree, pos: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Spot_" + pos, under, hidden)


## Every card on the oval (Spot_*).
static func spots(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Spot_*", under, "Button", hidden)


## The bench's card `i` (BenchSpot_<i>, 0-based).
static func bench_spot(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BenchSpot_%d" % i, under, hidden)


static func bench_spots(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "BenchSpot_*", under, "Button", hidden)


static func bench(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Bench", under, hidden)


static func field(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BuilderField", under, hidden)


static func pitch(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Pitch", under, hidden)


static func interchange_row(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "InterchangeRow", under, hidden)


static func interchange_word(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "InterchangeWord", under, hidden)


static func controls_row(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BuilderControls", under, hidden)


static func hint(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BuilderHint", under, hidden)


## The top edge of a phone's list, all of it that shows at rest: how many are not picked
## (LaneCount), or what to tap while a player is held (LaneSays).
static func lane_count(t: SceneTree, under: Node = null, hidden := false) -> Label:
	return S.find(t, "LaneCount", under, hidden) as Label


static func lane_says(t: SceneTree, under: Node = null, hidden := false) -> Label:
	return S.find(t, "LaneSays", under, hidden) as Label


static func remembered(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BuilderRemembered", under, hidden)


## The switch over the oval (ConditionKey): which figure every card and row shows, a player's
## rating and potential ("rating"), his "fatigue", his "morale" or his "form".
static func condition_key(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ConditionKey", under, hidden)


## The switch's words, in order.
static func figure_words(t: SceneTree, under: Node = null) -> PackedStringArray:
	var out := PackedStringArray()
	for b in _all(t, "ConditionKey_*", under, "Button", true):
		out.append((b as Button).text)
	return out


## Turn the cards and rows to one figure, as a finger does.
static func show_figure(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "ConditionKey_" + key, under)


## How many of the side the switch says are in the red for "fatigue", "morale" or "form" (Reds_<key>).
static func reds(t: SceneTree, key: String, under: Node = null) -> int:
	var l := S.find(t, "Reds_" + key, under) as Label
	return int(l.text) if l != null else 0


static func auto_pick_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AutoPick", under, hidden)


static func save_best_23_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SaveBest23", under, hidden)


static func undo_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "UndoPick", under, hidden)


static func confirm_side_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ConfirmSide", under, hidden)


# --- the list of players not picked --------------------------------------------

## The grid of players not picked (NotSelected).
static func not_selected(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NotSelected", under, hidden)


static func not_selected_scroll(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NotSelectedScroll", under, hidden)


static func search(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BuilderSearch", under)


static func list_slot(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListSlot", under, hidden)


## The phone's list sheet and the handle that pulls it up.
static func list_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListSheet", under, hidden)


static func list_pull(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListPull", under, hidden)


## A player's card on the builder (Card_<id>), field or list.
static func card(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Card_" + id, under)


static func cards(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Card_*", under, "Button")


## The card or row a player stands on, by his id: what a finger taps to pick him. In the side he
## is on his spot's card (Spot_* and BenchSpot_*, meta "id"), else on his row in the list.
static func tile_of(t: SceneTree, id: String, under: Node = null, hidden := false) -> Button:
	for b in spots(t, under, hidden) + bench_spots(t, under, hidden):
		if str((b as Node).get_meta("id", "")) == id:
			return b as Button
	return S.find(t, "Card_" + id, under, hidden) as Button


## The lines on a player's card: his name (Name_), his rating and potential (Ovr_, Pot_), where he
## plays (Sub_), a prospect's trial line (Trial_), his readiness (Readiness_), and the form marks
## (Form_ cold, FormHot_ hot).
static func card_name(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Name_" + id, under)


static func card_names(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Name_*", under, "Label", hidden)


static func card_ovr(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Ovr_" + id, under, hidden)


static func card_pot(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Pot_" + id, under, hidden)


static func card_pots(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Pot_*", under, "", hidden)


static func card_sub(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Sub_" + id, under, hidden)


static func card_subs(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Sub_*", under, "", hidden)


static func card_trial(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Trial_" + id, under, hidden)


static func card_readiness(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Readiness_" + id, under, hidden)


## The fitted name on a card (NameFit), under `card_node`.
static func card_name_fit(t: SceneTree, card_node: Node, hidden := false) -> Control:
	return S.find(t, "NameFit", card_node, hidden)


static func form_colds(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Form_*", under, "Label", hidden)


static func form_hots(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "FormHot_*", under, "Label", hidden)


# --- the picked player's bar -----------------------------------------------------

## The foot under the side (SideFoot): Save as my Best 23 and Confirm side, or a held player's line
## in their place.
static func side_foot(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SideFoot", under, hidden)


static func picked_bar(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PickedBar", under, hidden)


static func picked_profile_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PickedProfile", under, hidden)


static func picked_cancel_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PickedCancel", under, hidden)


## On the picked player's profile (PlayerProfile over selection): "Back him
## for a run of games" (BackRun) and its detail line (Detail_BackRun).
static func back_run(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BackRun", under, hidden)


static func back_run_detail(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Detail_BackRun", under, hidden)


## Dropping a picked player: the preview of what it costs, his opinion, and
## each man who would take it badly (DropFallout_<id>).
static func drop_preview(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DropPreview", under, hidden)


static func drop_opinion(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DropOpinion", under, hidden)


static func drop_fallouts(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "DropFallout_*", under, "Control", hidden)


# --- chemistry -------------------------------------------------------------------

## The chemistry meter (a button) and its parts: ChemistryFill, ChemistryFigure.
static func chemistry_meter(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ChemistryMeter", under, hidden)


static func chemistry_fill(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ChemistryFill", under, hidden)


static func chemistry_figure(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ChemistryFigure", under, hidden)


## The sheet the meter opens, and its parts by their names (ChemistryPoints,
## ChemistryPips, ChemistryMen, ChemistryDraftees, ChemistryFade,
## ChemistryNobody, ChemistryClose).
static func chemistry_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ChemistrySheet", under, hidden)


static func chemistry_part(t: SceneTree, part: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Chemistry" + part, under, hidden)


# --- the Captaincy sheet (opened from My list) ------------------------------------

static func captaincy_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CaptaincySheet", under, hidden)


## The sheet's parts: How (CaptaincyHow), Spots (CaptaincySpots), Confirm
## (CaptaincyConfirm), ConfirmWhy, WhyNot, Close, Costs.
static func captaincy_part(t: SceneTree, part: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Captaincy" + part, under, hidden)


## A leadership spot on the sheet (CaptaincySlot_<i>).
static func captaincy_slot(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CaptaincySlot_%d" % i, under, hidden)


static func captaincy_rules(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CaptaincyRules", under, hidden)


static func captaincy_rules_close(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RulesClose", under, hidden)


## The player picker a slot opens, its rows (Pick_<id>) and its Back.
static func captaincy_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CaptaincyPicker", under, hidden)


static func captaincy_pick_row(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Pick_" + id, under)


static func captaincy_pick_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Pick_*", under, "Button", hidden)


static func captaincy_picker_back(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PickerBack", under, hidden)


## The culture section on the Captaincy sheet (CaptaincyCulture) and its parts:
## CultureTitle, CultureTradeOff, CultureReasons.
static func culture(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CaptaincyCulture", under, hidden)


static func culture_part(t: SceneTree, part: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Culture" + part, under, hidden)


## A culture strand's row (Strand_<id>) and its parts under it: StrandIcon,
## StrandEffect, StrandWords, StrandMoves.
static func strand(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Strand_" + id, under, hidden)


static func strand_part(t: SceneTree, part: String, row: Node, hidden := false) -> Control:
	return S.find(t, "Strand" + part, row, hidden)


static func strand_icons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "StrandIcon", under, "TextureRect", hidden)


# --- what the coach does ----------------------------------------------------------

## Tap a position's card on the oval (pick him up, or drop the held man there).
static func tap_spot(t: SceneTree, pos: String, under: Node = null) -> String:
	return await S.tap(t, "Spot_" + pos, under)


static func tap_bench(t: SceneTree, i: int, under: Node = null) -> String:
	return await S.tap(t, "BenchSpot_%d" % i, under)


## Swap two positions: tap one card, then the other.
static func swap(t: SceneTree, pos_a: String, pos_b: String, under: Node = null) -> String:
	var why := await tap_spot(t, pos_a, under)
	if why != "":
		return why
	return await tap_spot(t, pos_b, under)


## The picked player's Profile.
static func open_profile(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "PickedProfile", under)


## Cancel on the picked player's bar (put him down).
static func cancel_pick(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "PickedCancel", under)


static func undo(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "UndoPick", under)


static func save_best_23(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SaveBest23", under)


static func confirm_side(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "ConfirmSide", under)


## Pull the phone's list sheet up, and wait for it to stop moving.
static func pull_list_up(t: SceneTree, under: Node = null) -> String:
	var why := await S.tap(t, "ListPull", under)
	var sheet := list_sheet(t, under)
	if sheet != null:
		await Tap.steady(sheet)
	return why


## Our side | Not picked: "side" or "rest".
static func show_stage(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "SelectionStages_" + key, under)


## Flip the oval to the opponent's side, or back to ours.
static func view_theirs(t: SceneTree, under: Node = null) -> String:
	var b := oval_view_theirs(t, under)
	if b == null:
		return "no view of their side"
	var why: String = await Tap.tap(b)
	await S.settle(t)
	return why


static func view_mine(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "OvalView_mine", under)


## Back to the match day (selection opened from the match preview).
static func back_to_match_day(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "BackToMatchDay", under)


static func open_chemistry(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "ChemistryMeter", under)


static func close_chemistry(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "ChemistryClose", under)


## Captaincy (open it with tests/screens/list.gd): a slot, a player in the
## picker, Confirm.
static func open_captaincy_slot(t: SceneTree, i: int, under: Node = null) -> String:
	return await S.tap(t, "CaptaincySlot_%d" % i, under)


static func pick_captaincy(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Pick_" + id, under)


static func confirm_captaincy(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "CaptaincyConfirm", under)


## Old Selection-screen parts a test proves stay gone (the matchup and plan
## buttons, the plan line, the footnote, the hint, the old pages and week row).
static func my_selection(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MySelection", under, hidden)


static func change_matchup(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ChangeMatchup", under, hidden)


static func change_plan(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ChangePlan", under, hidden)


static func plan_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanLine", under, hidden)


static func set_later(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SetLater", under, hidden)


static func selection_hint(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SelectionHint", under, hidden)


static func selection_page(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SelectionPage_" + key, under, hidden)


static func week_row(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekRow", under, hidden)


## The team-changes line (ins and outs since last week).
static func team_changes(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TeamChanges", under, hidden)


## The line saying the club is backing a kid's run (by his id).
static func backing_line(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Backing_" + id, under, hidden)


## On the drop preview: the Respect line and the Authority line.
static func drop_respect(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DropRespect", under, hidden)


static func drop_authority(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DropAuthority", under, hidden)


## A card's condition figure: `word` is Fatigue, Morale or Form (<word>_<id>); on the card while the
## switch is on that figure (show_figure).
static func condition_value(t: SceneTree, word: String, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "%s_%s" % [word, id], under, hidden)


## Every condition figure on the cards and rows: fatigue, morale and form.
static func condition_values(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Fatigue_*", under, "Label", hidden) + _all(t, "Morale_*", under, "Label", hidden) \
			+ _all(t, "Form_*", under, "Label", hidden)
