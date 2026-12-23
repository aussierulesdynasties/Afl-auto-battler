## The match (MatchScene, route "match"): the coach's box at a break, a call
## in play, the play and skip buttons and full time, by name, in one place.
## See tests/screens/screen.gd. Getters take `under` last: the node to look in
## (the box, a call's sheet, a card, or a scene a suite built itself).
## Overlays the match opens on the window's root (the walk-out, the farewell)
## are looked for from the root.

const S := preload("res://tests/screens/screen.gd")
const Tap := preload("res://tests/tap.gd")

const SKIP := "Skip to full time"


## Start on the coach's box at a break (the quarter starts).
static func start_quarter(t: SceneTree) -> String:
	return await S.tap(t, "StartQuarter")


## A coach's call up in play (the moment card): tap its first answer.
## Returns "" when no card is up.
static func answer_call(t: SceneTree) -> String:
	var card := S.find(t, "MomentCard")
	if card == null:
		return ""
	return await S.tap(t, "Moment_0", card)


static func at_full_time(t: SceneTree) -> bool:
	var m := t.current_scene
	return m != null and bool(m.get("_fulltime_shown")) and S.find(t, "FullTime") != null


## Skip to full time on the play bar (the box's own "Skip to full time" when a
## break is up), answering a call that covers it first. Waits for full time.
static func skip_to_full_time(t: SceneTree) -> String:
	var why := "no '%s' reached" % SKIP
	for i in range(6):
		if at_full_time(t):
			return ""
		var answered := await answer_call(t)
		if answered != "":
			return "a call's answer: " + answered
		var box := S.find(t, "CoachBox")
		var bar := S.find(t, "MatchControls")
		why = await S.tap_text(t, SKIP, box if box != null else bar)
		if why == "":
			# At a break the button asks first, with what a skip does: say yes.
			await S.settle(t)
			if S.find(t, "SkipNow") != null:
				why = await S.tap(t, "SkipNow")
			break
		await S.settle(t)
	for i in range(900):
		if at_full_time(t):
			return ""
		await t.process_frame
	return why if why != "" else "no full time after the skip"


## Close the farewell over full time, if one is up.
static func close_farewell(t: SceneTree) -> String:
	var b := farewell_continue(t)
	if b == null:
		return ""
	var why: String = await Tap.tap(b)
	await S.settle(t)
	return why


## Continue on full time: back to where the match was started from.
static func leave(t: SceneTree) -> String:
	var why := await close_farewell(t)
	why += await S.tap(t, "FullTimeContinue")
	if why != "":
		return why
	return "" if await S.off(t, "match") else "Continue did not leave the match"


# --- Shared lookups --------------------------------------------------------

## Every node under `under` (the scene by default) whose name matches
## `pattern` and whose class is `type`, hidden ones included, in
## find_children order: the list a suite counted before.
static func _all(t: SceneTree, pattern: String, type: String, under: Node) -> Array:
	return S.find_all(t, pattern, under, type, true)


## A control on an overlay the match puts on the window's root.
static func _top(t: SceneTree, name: String, hidden := false) -> Control:
	return S.find(t, name, t.root, hidden)


# --- The coach's box at a break -------------------------------------------

static func coach_box(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachBox", under, hidden)


static func start_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StartQuarter", under, hidden)


static func break_page(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BreakPage", under, hidden)


static func break_columns(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BreakColumns", under, hidden)


static func break_score(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BreakScore", under, hidden)


static func quarter_facts(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "QuarterFacts", under, hidden)


static func quarter_heading(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "QuarterHeading", under, hidden)


static func break_open_call(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BreakOpenCall", under, hidden)


## Both clubs' names over a PC's break, and a side's points beside them.
static func break_clubs(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BreakClubs", under, hidden)


static func break_points(t: SceneTree, side: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BreakPoints_%d" % side, under, hidden)


## The head over a column of a call's cards: "GainHead" or "CostHead".
static func stake_head(t: SceneTree, which: String, under: Node = null, hidden := false) -> Label:
	return S.find(t, which, under, hidden) as Label


## Half time's two talks: "sit" and "speech".
static func talk_tab(t: SceneTree, which: String, under: Node = null, hidden := false) -> Button:
	return S.find(t, "TalkTab_" + which, under, hidden) as Button


## The break's Stats button, the sheet it opens and the box score on it.
static func break_stats(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BreakStats", under, hidden)


static func break_stats_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BreakStatsSheet", under, hidden)


static func break_box_score(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BreakBoxScore", under, hidden)


## Tap the break's Stats button (opens the stats sheet).
static func open_break_stats(t: SceneTree) -> String:
	return await S.tap(t, "BreakStats")


## Best so far: the panel, its open button and its "all" button.
static func best_so_far(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BestSoFar", under, hidden)


static func best_so_far_open(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BestSoFarOpen", under, hidden)


static func best_so_far_all(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BestSoFarAll", under, hidden)


static func open_best_so_far(t: SceneTree) -> String:
	return await S.tap(t, "BestSoFarOpen")


static func skip_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipNote", under)


## The side row on the break (the side as named) and its Change button.
static func side_row(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SideRow", under, hidden)


static func change_side(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ChangeSide", under, hidden)


## Skip to the break (the play bar, in play).
static func skip_to_break_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipToBreak", under, hidden)


static func skip_to_break(t: SceneTree) -> String:
	return await S.tap(t, "SkipToBreak")


## The hint line in the feed.
static func hint(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Hint", under, hidden)


## The layer under the scoreboard that the break, full time and sheets sit on.
static func under_scoreboard(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "UnderScoreboard", under)


# --- The calls (rows, their bodies and sheets) -----------------------------

static func calls_heading(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallsHeading", under, hidden)


static func call_rows_box(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CallRows", under)


## A call's row by its kind (plan, tag, pt, def, mu, sit...).
static func call_row(t: SceneTree, kind: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallRow_" + kind, under, hidden)


## Every call row (Buttons, hidden ones too).
static func call_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "CallRow_*", "Button", under)


## A call's body (its controls) by its kind.
static func call_body(t: SceneTree, kind: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallBody_" + kind, under, hidden)


## A call's sheet by its name (tag, who, best, did, plan...).
static func call_sheet(t: SceneTree, kind: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallSheet_" + kind, under, hidden)


## Every call sheet open (any node, hidden or going ones too).
static func call_sheets(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "CallSheet_*", "", under)


static func call_sheet_title(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallSheetTitle", under, hidden)


static func call_done_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallDone", under, hidden)


static func call_done(t: SceneTree) -> String:
	return await S.tap(t, "CallDone")


static func call_pane(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallPane", under, hidden)


## The kind of the call whose body holds `c` ("" when none does).
static func call_kind_of(_t: SceneTree, c: Node) -> String:
	var up: Node = c
	while up != null:
		if str(up.name).begins_with("CallBody_"):
			return str(up.name).trim_prefix("CallBody_")
		up = up.get_parent()
	return ""


## The call sheet that holds `c`, or null.
static func call_sheet_of(_t: SceneTree, c: Node) -> Node:
	var up: Node = c
	while up != null:
		if str(up.name).begins_with("CallSheet_"):
			return up
		up = up.get_parent()
	return null


## Tap a call's row by its kind (opens the call), then a few frames.
static func open_call(t: SceneTree, kind: String) -> String:
	return await S.tap(t, "CallRow_" + kind)


## A call's controls sit behind its row from quarter time: when `c`'s call is
## shut, tap its row open (a real tap). "" when nothing needed opening.
static func open_call_of(t: SceneTree, c: Node) -> String:
	var kind := call_kind_of(t, c)
	if kind == "":
		return ""
	var m := t.current_scene
	var body: Control = m.find_child("CallBody_" + kind, true, false) if m != null else null
	if body == null or body.is_visible_in_tree():
		return ""
	var row: Control = m.find_child("CallRow_" + kind, true, false)
	if row == null:
		return "no row for the %s call" % kind
	var why: String = await Tap.tap(row)
	await S.settle(t)
	return why + await open_job_of(t, c)


## Play through shows one job at a time and half time's Talks one talk (a tab each): when `c` belongs to one
## that is not up, tap its tab (a real tap). "" when nothing needed tapping.
static func open_job_of(t: SceneTree, c: Node, under: Node = null) -> String:
	if c is Control and (c as Control).is_visible_in_tree():
		return ""
	var tab_name := ""
	var up := c
	while up != null and tab_name == "":
		match str(up.name):
			"SitBlock":
				tab_name = "TalkTab_sit"
			"SpeechBlock":
				tab_name = "TalkTab_speech"
			_:
				if str(up.name).begins_with("FocusJob_"):
					tab_name = "FocusTab_" + str(up.name).trim_prefix("FocusJob_")
		up = up.get_parent()
	if tab_name == "":
		return ""
	var tab := S.find(t, tab_name, under, true)
	if tab == null:
		# Only half time has two talks; with one there is no tab.
		return "" if tab_name.begins_with("TalkTab_") else "no tab %s" % tab_name
	var why: String = await Tap.tap(tab)
	await S.settle(t)
	return why


## The calls readout: what we did, its note and open button, the readout.
static func calls_did(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallsDid", under, hidden)


static func calls_did_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallsDidNote", under, hidden)


static func calls_did_open(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallsDidOpen", under, hidden)


static func calls_readout(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallsReadout", under, hidden)


## A call's record by its kind (gameplan, pep...), a quarter's row on it, and
## every line of words on it (Labels, hidden ones too).
static func calls_record(t: SceneTree, kind: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallsRecord_" + kind, under, hidden)


static func calls_record_row(t: SceneTree, quarter: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallsRecordRow_Q%d" % quarter, under, hidden)


static func call_words(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "CallWords*", "Label", under)


static func call_scene_warm(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallSceneWarm", under, hidden)


# --- The game plan call ----------------------------------------------------

static func plan_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanPicker", under, hidden)


## A game plan's button by its key (defensive, attacking...).
static func plan_choice(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanPicker_" + key, under, hidden)


static func choose_plan(t: SceneTree, key: String) -> String:
	return await S.tap(t, "PlanPicker_" + key)


static func plan_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanNote", under, hidden)


static func plan_gain(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanGain", under, hidden)


static func plan_cost(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanCost", under, hidden)


static func plan_does(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanDoes", under, hidden)


static func plan_beats(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanBeats", under, hidden)


static func plan_best(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanBest", under, hidden)


static func plan_known(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlanKnown", under, hidden)


# --- The pep talk call -----------------------------------------------------

static func pep_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PepPicker", under, hidden)


static func pep_choice(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PepPicker_" + key, under, hidden)


static func choose_pep(t: SceneTree, key: String) -> String:
	return await S.tap(t, "PepPicker_" + key)


static func pep_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PepNote", under, hidden)


static func pep_gain(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PepGain", under, hidden)


static func pep_cost(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PepCost", under, hidden)


# --- The tag call: who we tag, who tags him --------------------------------

static func tag_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TagPicker", under, hidden)


## The man to tag by id ("" is "No tag"); every choice; "Other player...".
static func tag_choice(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TagPickerGrid_" + id, under, hidden)


static func tag_choices(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "TagPickerGrid_*", "Button", under)


static func tag_other(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TagPickerOther", under, hidden)


static func choose_tag(t: SceneTree, id: String) -> String:
	return await S.tap(t, "TagPickerGrid_" + id)


static func tag_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TagNote", under, hidden)


static func tag_gain(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TagGain", under, hidden)


static func tag_cost(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TagCost", under, hidden)


static func tag_question(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TagQuestion", under, hidden)


static func tagger_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TaggerPicker", under, hidden)


static func tagger_choice(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TaggerPickerGrid_" + id, under, hidden)


static func tagger_choices(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "TaggerPickerGrid_*", "Button", under)


static func tagger_other(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TaggerPickerOther", under, hidden)


## The tagger cards (one man to a row), hidden ones too.
static func tagger_cards(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Card_TaggerPickerGrid_*", "Control", under)


static func who_tags_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WhoTagsLine", under, hidden)


static func who_tags_change(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WhoTagsChange", under, hidden)


static func who_tags_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WhoTagsName", under, hidden)


static func legs_view(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LegsView", under, hidden)


## On a player's card (pass the card as `under`): his name, facts, what he
## holds, the pick button, the club's rule.
static func card_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CardName", under, hidden)


static func card_facts(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CardFacts", under, hidden)


static func card_holds(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CardHolds", under, hidden)


static func card_pick(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CardPick", under, hidden)


static func club_rule(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubRule", under, hidden)


# --- Play through (focus) and the swap -------------------------------------

## The Play through picker for a slot (focus_mid, focus_fwd, focus_def).
static func focus_picker(t: SceneTree, slot: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FocusPicker_" + slot, under, hidden)


static func focus_choice(t: SceneTree, slot: String, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FocusPicker_%sGrid_%s" % [slot, id], under, hidden)


static func focus_choices(t: SceneTree, slot: String, under: Node = null) -> Array:
	return _all(t, "FocusPicker_%sGrid_*" % slot, "Button", under)


static func focus_note(t: SceneTree, slot: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FocusNote_" + slot, under, hidden)


static func focus_swap(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FocusSwap", under, hidden)


static func focus_swap_picker(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FocusSwapPicker", under)


# --- The defensive set-up call ---------------------------------------------

static func defence_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DefenceSetupPicker", under, hidden)


## A set-up's button by its key (man, loose, cover, both).
static func defence_choice(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DefenceSetupPicker_" + key, under, hidden)


static func choose_defence(t: SceneTree, key: String) -> String:
	return await S.tap(t, "DefenceSetupPicker_" + key)


static func defence_block(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DefenceBlock", under, hidden)


static func defence_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DefenceNote", under, hidden)


static func defence_question(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DefenceQuestion", under, hidden)


static func how_its_going(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DfHowItsGoing", under, hidden)


static func loose_tally(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LooseTally", under, hidden)


# --- The sit-down and the speech (break talks) -----------------------------

static func sit_block(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SitBlock", under)


static func sit_picker(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SitPicker", under)


static func sit_picker_grid(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SitPickerGrid", under, hidden)


static func sit_choice(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "SitPickerGrid_" + id, under)


static func sit_down(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SitDown", under, hidden)


static func sit_gain_cost(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SitGainCost", under, hidden)


static func sit_dice(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SitDice", under, hidden)


static func sit_result(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SitResult", under, hidden)


static func give_speech(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "GiveSpeech", under, hidden)


static func speech_dice(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SpeechDice", under, hidden)


# --- A call in play (the moment card) and the decision scenes -------------

static func moment_card(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MomentCard", under, hidden)


static func moment_options(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MomentOptions", under, hidden)


## The moment card's answer `i` (0 first) and every answer (hidden ones too).
static func moment_answer(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Moment_%d" % i, under, hidden)


static func moment_answers(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Moment_*", "Button", under)


## The name on answer `i`'s card ("Push numbers forward"), "" when there is no such answer.
static func moment_title(t: SceneTree, i: int, under: Node = null) -> String:
	var b := moment_answer(t, i, under, true)
	var l := S.find(t, "Title", b, true) as Label if b != null else null
	return l.text if l != null else ""


## A goal's row in the feed: its club's edge and its headline.
static func goal_edge(t: SceneTree, row: Node) -> Control:
	return S.find(t, "GoalEdge", row, true)


static func goal_head(t: SceneTree, row: Node) -> Control:
	return S.find(t, "GoalHead", row, true)


## Tap answer `i` on the moment card up now.
static func answer(t: SceneTree, i: int) -> String:
	var card := S.find(t, "MomentCard")
	if card == null:
		return "no call is up"
	return await S.tap(t, "Moment_%d" % i, card)


static func bounce_call(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BounceCall", under, hidden)


static func bounce_fact(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BounceFact", under, hidden)


static func decision_vignette(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DecisionVignette", under, hidden)


static func stoppage_vignette(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StoppageVignette", under, hidden)


static func broadcast_overlay(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BroadcastVignetteOverlay", under, hidden)


## The walk-out before the bounce (on the root, opened on the way in) and
## its layer (a CanvasLayer, so any node).
static func pre_match(t: SceneTree, hidden := false) -> Control:
	return _top(t, "PreMatchVignette", hidden)


static func pre_match_layer(t: SceneTree) -> Node:
	return t.root.find_child("PreMatch", true, false)


# --- In play: the play bar, the scoreboard, momentum, the feed ------------

static func match_controls(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchControls", under, hidden)


static func match_column(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchColumn", under, hidden)


static func score_bug(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ScoreBug", under, hidden)


## On the score bug (pass it as `under`): each side's score and the clock.
static func home_score(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Home", under, hidden)


static func away_score(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Away", under, hidden)


static func clock(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Clock", under, hidden)


static func lead_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LeadLine", under, hidden)


## Who leads and by how much, as the scoreboard says it over its two lines ("Dockers" / "by 7").
static func lead_words(t: SceneTree, under: Node = null) -> String:
	var who := S.find(t, "LeadLine", under, true) as Label
	var by := S.find(t, "LeadBy", under, true) as Label
	if who == null:
		return ""
	return who.text + (" " + by.text if by != null and by.visible and by.text != "" else "")


static func setup_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SetupLine", under, hidden)


static func momentum_bar(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MomentumBar", under, hidden)


static func momentum_word(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MomentumWord", under, hidden)


static func momentum_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MomentumNote", under, hidden)


static func momentum_info(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MomentumInfo", under, hidden)


static func momentum_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MomentumLine", under, hidden)


static func momentum_meter(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MomentumMeter", under, hidden)


## The shade under the momentum line (pass the line as `under`).
static func momentum_shade(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Shade", under)


static func feed(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Feed", under, hidden)


## The live stats panel (PC): the panel, its "when" line, each club's head
## (0 home, 1 away) and a stat's row by key (inside50, shots...).
static func live_stats(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LiveStats", under, hidden)


static func live_stats_when(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LiveStatsWhen", under, hidden)


static func live_club(t: SceneTree, side: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LiveClub_%d" % side, under, hidden)


static func live_row(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LiveRow_" + key, under, hidden)


## A stat card over play, and its numbers.
static func stat_card(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatCard", under, hidden)


static func stat_card_numbers(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Numbers", under, hidden)


## The oval's banner and bench drawer (the pitch view).
static func banner(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Banner", under)


static func bench_drawer(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BenchDrawer", under, hidden)


## The player sheet (a tap on a name) and a player's row on it, by id; every
## row (hidden ones too).
static func player_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerSheet", under, hidden)


static func sheet_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Sheet_" + id, under, hidden)


static func sheet_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Sheet_*", "Control", under)


# --- Full time ---------------------------------------------------------------

static func full_time(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FullTime", under, hidden)


static func full_time_continue(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FullTimeContinue", under, hidden)


static func verdict(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Verdict", under, hidden)


## Each side's points on the match's scoreboard (0 home, 1 away): at full time they are the final score.
static func final_score(t: SceneTree, side: int, under: Node = null, hidden := false) -> Control:
	var board := S.find(t, "ScoreBand", under, hidden)
	return S.find(t, "TeamScore_%d" % side, board, hidden) if board != null else null


## What drops into place under the verdict on the impact: the winner's guernsey (the home side's on a draw) and the
## line that says what was played.
static func verdict_drops(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return [S.find(t, "VerdictKit", under, hidden), S.find(t, "VerdictWhere", under, hidden)]


static func match_factors(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchFactors", under, hidden)


static func payoff_lines(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PayoffLines", under, hidden)


static func your_week(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "YourWeek", under)


static func why_reasons(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WhyReasons", under, hidden)


static func full_time_calls(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FullTimeCalls", under, hidden)


static func report_notes(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ReportNotes", under, hidden)


static func ladder_move(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LadderMove", under, hidden)


## The word the ladder line stands beside ("Ladder"), first in its row.
static func ladder_word(t: SceneTree, under: Node = null, hidden := false) -> Label:
	var line := ladder_move(t, under, hidden)
	return line.get_parent().get_child(0) as Label if line != null else null


static func next_fixture(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NextFixture", under, hidden)


## The match story at full time: its hero, his line, my best, the head,
## the calls' story and the milestone line.
static func match_story(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchStory", under, hidden)


static func match_hero(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchHero", under, hidden)


static func match_hero_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchHeroLine", under, hidden)


static func match_my_best(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchMyBest", under, hidden)


static func how_it_went_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HowItWentHead", under, hidden)


static func calls_story(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CallsStory", under, hidden)


static func milestone_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MilestoneLine", under, hidden)


## The lines naming former players against us (hidden ones too).
static func former_against(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "FormerAgainst_*", "Control", under)


## Every club name label (hidden ones too).
static func club_names(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "ClubName*", "Label", under)


## Best players: the panel, a side's column (0 home, 1 away), that side's
## club name, a player's row by id, every row (hidden ones too).
static func best_players(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BestPlayers", under, hidden)


static func best_side(t: SceneTree, side: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BestSide_%d" % side, under, hidden)


static func best_club(t: SceneTree, side: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BestClub_%d" % side, under, hidden)


static func best_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BestRow_" + id, under, hidden)


static func best_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "BestRow_*", "Control", under)


static func standout_votes(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StandoutVotes", under, hidden)


static func standout_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StandoutName", under, hidden)


static func standout_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StandoutLine", under, hidden)


static func votes_heading(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "VotesHeading", under)


## Full time's tabs by key (summary, calls, stats; there is no report).
static func review_tab(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ReviewTab_" + key, under, hidden)


static func show_review(t: SceneTree, key: String) -> String:
	return await S.tap(t, "ReviewTab_" + key)


# --- The match's stats (full time, and the break's sheet) -----------------

static func match_stats(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchStats", under, hidden)


## The stats view's tab by key (team, players).
static func stats_view(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatsView_" + key, under, hidden)


static func team_stats(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TeamStats", under, hidden)


static func team_row(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TeamRow_" + key, under, hidden)


## The players' table: the table, each side's tab, a sort header by key,
## the key, every player's row (hidden ones too), the detail a row opens.
static func player_stats(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerStats", under, hidden)


static func stats_tab(t: SceneTree, side: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatsTab_%d" % side, under, hidden)


static func sort_by(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Sort_" + key, under, hidden)


static func stats_key(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatsKey", under, hidden)


static func player_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "PlayerRow_*", "Control", under)


static func player_detail(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerDetail", under, hidden)


## The box score: the box, a quarter's button (1-4), the worm and what it
## says, the quarter strip, head to head and a line of it by key, every
## player's row on it (Buttons, hidden ones too).
static func box_score(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoxScore", under, hidden)


static func box_quarter(t: SceneTree, q: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoxQuarter_%d" % q, under, hidden)


## A quarter still to be played on the box score's strip: its name, no score and nothing to press.
static func quarter_to_come(t: SceneTree, q: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "QuarterToCome_%d" % q, under, hidden)


static func worm(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Worm", under, hidden)


static func worm_says(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WormSays", under, hidden)


static func quarter_strip(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "QuarterStrip", under)


static func head_to_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HeadToHead", under, hidden)


static func h2h(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "H2H_" + key, under)


static func box_players(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "BoxPlayer_*", "Button", under)


static func stats_columns(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatsColumns", under, hidden)


# --- After the siren: the premiership ceremony and the farewell -----------

static func ceremony(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PremiershipCeremony", under, hidden)


static func ceremony_club(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CeremonyClub", under, hidden)


static func ceremony_continue(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CeremonyContinue", under, hidden)


static func close_ceremony(t: SceneTree) -> String:
	return await S.tap(t, "CeremonyContinue")


## The farewell (on the root): the vignette, its footer, its Continue, and
## its layer (a CanvasLayer, so any node).
static func farewell(t: SceneTree, hidden := false) -> Control:
	return _top(t, "FarewellVignette", hidden)


static func farewell_footer(t: SceneTree, hidden := false) -> Control:
	return _top(t, "FarewellFooter", hidden)


static func farewell_continue(t: SceneTree, hidden := false) -> Control:
	return _top(t, "FarewellContinue", hidden)


static func farewell_layer(t: SceneTree) -> Node:
	return t.root.find_child("Farewell", true, false)


## Looked up by run_matchday_tests and run_matchup_tests. Controls the box no longer has
## (a check that they stay gone), the break sheet's quarter scopes, best so far's parts,
## and lists by class (hidden ones too).
static func more_calls_toggle(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MoreCallsToggle", under, hidden)


static func rotation_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RotationPicker", under, hidden)


static func half_time_report(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HalfTimeReport", under, hidden)


static func minder_block(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MinderBlock", under, hidden)


static func loose_block(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LooseBlock", under, hidden)


static func stats_scope(t: SceneTree, q: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatsScope_%d" % q, under, hidden)


static func standout_rating(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StandoutRating", under, hidden)


static func club_bar(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubBar", under, hidden)


static func sheet_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Sheet_*", "Button", under)


static func player_row_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "PlayerRow_*", "Button", under)


static func standout_votes_labels(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "StandoutVotes", "Label", under)


static func rating_headings(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "RatingHeading", "Label", under)


static func votes_headings(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "VotesHeading", "Label", under)


static func standout_name_labels(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "StandoutName", "Label", under)


static func focus_swap_choices(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "FocusSwapPickerGrid_*", "Button", under)


static func start_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "StartQuarter", "Button", under)


static func standout_line_labels(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "StandoutLine", "Label", under)


## The box score's header for side `side` (0 home, 1 away), its score figure,
## the side's player column and every player name label under `under`.
static func box_header(t: SceneTree, side: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoxHeader_%d" % side, under, hidden)


static func box_side_score(t: SceneTree, side: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoxScore_%d" % side, under, hidden)


static func box_column(t: SceneTree, side: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoxPlayers_%d" % side, under, hidden)


static func box_player_names(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "BoxPlayerName_*", "Label", under)


## The club's name at the head of a side's players (`under` its box_column).
static func box_club_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubName", under, hidden)


## A scorer's row from left to right: his name, the bar and the figure at its end ([] when a part is missing).
static func box_player_parts(row: Node) -> Array:
	var out: Array = []
	for pattern in ["BoxPlayerName_*", "BoxPlayerBar", "BoxPlayerFigure_*"]:
		var found := row.find_children(pattern, "Control", true, false)
		if found.is_empty():
			return []
		out.append(found[0])
	return out


## A line of the medical panel in the full-time summary (YourMedical_<i>).
static func ft_medical_line(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "YourMedical_%d" % i, under, hidden)
