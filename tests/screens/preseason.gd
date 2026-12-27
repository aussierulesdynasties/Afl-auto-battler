## The pre-season (PreSeasonScene, route "preseason"): its buttons, by name,
## in one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")
## The space inside a name that never breaks (NameInk.NBSP, by value: naming the class here
## would hang a suite that preloads this file).
const NBSP := "\u00A0"


## Sim to Round 1, and Go on the sheet that asks first (when Confirm before
## simming is on). Waits for the hub with the pre-season over.
static func sim_to_round_one(t: SceneTree) -> String:
	var why := await S.tap(t, "PreSeasonSim")
	if why != "":
		return why
	if S.find(t, "PreSeasonSimGo") != null:
		why = await S.tap(t, "PreSeasonSimGo")
		if why != "":
			return why
	for i in range(1800):
		if S.router(t).current() == "hub" and not S.busy(t) and not S.state(t).preseason_active():
			break
		await t.process_frame
	await S.settle(t)
	return "" if S.router(t).current() == "hub" else "the pre-season did not reach the hub (at %s)" % S.router(t).current()


# --- The page: its heading, footer and Sim to Round 1 ------------------------
# Every getter takes `under` last: the node to look in (the screen by default).

static func page(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonPage", under, hidden)


## The stop's heading ("Player meetings", "Week 1 of 8", "The papers" ...).
static func hero(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonHero", under, hidden)


## The footer's way on (Meetings done, Start training, Train the week ...).
static func go_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonGo", under, hidden)


static func go_on(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "PreSeasonGo", under)


static func actions_footer(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonActions", under, hidden)


## The Training link, gone from the pre-season: a test proves it stays gone.
static func training_link(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonTraining", under, hidden)


static func sim_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonSim", under, hidden)


## The sheet that asks before simming: the sheet, why, Go, Cancel.
static func sim_confirm(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PreSeasonSimConfirm", under)


static func sim_why(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonSimWhy", under, hidden)


static func sim_go(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonSimGo", under, hidden)


static func sim_cancel(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonSimCancel", under, hidden)


## The summer stopwatch's week, the summer recap, the bonding cards.
static func trial_stopwatch(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TrialStopwatch", under, hidden)


static func summer(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonSummer", under, hidden)


static func cards(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonCards", under, hidden)


# --- Player meetings ---------------------------------------------------------

static func meetings(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreSeasonMeetings", under, hidden)


## A line's column ("RUCK", "MID" ...), its All tick, and Tick all lines.
static func meet_line(t: SceneTree, line: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetLine_" + line, under, hidden)


static func meet_all(t: SceneTree, line: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetAll_" + line, under, hidden)


static func meet_all_lines(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetAllLines", under, hidden)


## A phone shows the lines one at a time under tabs: taps the tab of `line` ("MID" ...) where
## the page has them. "" when the line is on the page.
static func show_line(t: SceneTree, line: String, under: Node = null) -> String:
	if S.find(t, "MeetTab_" + line, under) == null:
		return ""
	return await S.tap(t, "MeetTab_" + line, under)


## A player's row: the tap that opens his meeting, his tick, what he said.
static func meet_tap(t: SceneTree, pid: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetTap_" + pid, under, hidden)


static func meet_tick(t: SceneTree, pid: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetTick_" + pid, under, hidden)


static func meet_said(t: SceneTree, pid: String, under: Node = null) -> Control:
	return S.find(t, "MeetSaid_" + pid, under)


## Open a player's meeting.
static func meet(t: SceneTree, pid: String, under: Node = null) -> String:
	return await S.tap(t, "MeetTap_" + pid, under)


## The meeting sheet: the sheet, Close, his choices and profile, Profile (phone).
static func meet_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetSheet", under, hidden)


static func meet_close(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetClose", under, hidden)


static func close_meeting(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "MeetClose", under)


static func meet_choices(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetChoices", under, hidden)


static func meet_profile(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetProfile", under, hidden)


static func meet_profile_open(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetProfileOpen", under, hidden)


## His stat focus: every choice, one of them ("contested_ball" ...) with its words and the group
## it stands in ("RatedOn" the stats his position is rated on, "OtherStats" the rest), and the
## line over the rated ones.
static func meet_focus_grid(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetFocus", under, hidden)


static func meet_focus(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetFocus_" + key, under, hidden)


static func meet_focus_words(t: SceneTree, key: String, under: Node = null, hidden := false) -> Label:
	var b := meet_focus(t, key, under, hidden)
	return b.find_child("Words", true, false) as Label if b != null else null


static func meet_focus_group(t: SceneTree, key: String, under: Node = null, hidden := false) -> String:
	var b := meet_focus(t, key, under, hidden)
	return str(b.get_parent().name) if b != null else ""


static func meet_focus_rated(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MeetFocusRated", under)


## Ticked players together: Clear, the group sheet, a focus on it, Skip, Set.
static func meet_clear_ticks(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetClearTicks", under, hidden)


static func meet_group_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetGroupSheet", under, hidden)


static func meet_group_focus(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetGroupFocus_" + key, under, hidden)


static func meet_group_skip(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MeetGroupSkip", under)


static func meet_group_set(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetGroupSet", under, hidden)


# --- The season fitness plan -------------------------------------------------

## A plan ("peak", "develop", "steady" ...), and the running it books.
static func plan(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Plan_" + key, under, hidden)


static func plan_runs(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "PlanRuns_" + key, under)


static func pick_plan(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Plan_" + key, under)


# --- The training weeks ------------------------------------------------------

## A week's action ("run", "drill", "bond"): its tap, gain, consequence, and the
## line when it is closed.
static func action(t: SceneTree, a: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ActionTap_" + a, under, hidden)


static func action_gain(t: SceneTree, a: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ActionGain_" + a, under, hidden)


static func action_cost(t: SceneTree, a: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ActionCost_" + a, under, hidden)


static func action_closed(t: SceneTree, a: String, under: Node = null) -> Control:
	return S.find(t, "ActionClosed_" + a, under)


static func pick_action(t: SceneTree, a: String, under: Node = null) -> String:
	return await S.tap(t, "ActionTap_" + a, under)


## Drilling: the picker, a game plan to drill ("contest" ...), the group tabs
## (row, and a tab: "ALL" for every group, "FWD" ...), the line under them.
static func drill_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DrillPicker", under, hidden)


## A phone has the picker in a sheet the week's drilling row opens; a PC has it on the page.
## "" once the picker is showing.
static func open_drills(t: SceneTree, under: Node = null) -> String:
	if S.find(t, "DrillPicker", under) != null:
		return ""
	return await S.tap(t, "DrillOpen", under)


## Closes the picker's sheet where it stands in one.
static func close_drills(t: SceneTree, under: Node = null) -> String:
	if S.find(t, "DrillDone", under) == null:
		return ""
	return await S.tap(t, "DrillDone", under)


static func drill(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Drill_" + key, under, hidden)


## What a plan's button says, a line for each thing: the plan, how well the side knows it, and
## where the drilling set has it by Round 1 when that moves it ("Rd 1: 50% to high").
static func drill_words(t: SceneTree, key: String, under: Node = null, hidden := false) -> String:
	var b := drill(t, key, under, hidden)
	if b == null:
		return ""
	var out := [_says(b, "Plan"), _says(b, "Now")]
	var to := _says(b, "To")
	if to != "":
		var share := _says(b, "Share")
		out.append("Rd 1: " + (share + " " if share != "" else "") + to)
	return "\n".join(PackedStringArray(out))


## The words of the label called `name` under `b` that a coach can see, "" without one.
static func _says(b: Control, name: String) -> String:
	var l := b.find_child(name, true, false) as Label
	return l.text if l != null and l.is_visible_in_tree() else ""


## The first line of a plan's button that is cut: wider than its place, or over the button's
## edge. "" when every line is whole.
static func drill_cut(t: SceneTree, key: String, under: Node = null, hidden := false) -> String:
	var b := drill(t, key, under, hidden)
	if b == null:
		return "no Drill_" + key
	for l: Label in b.find_children("*", "Label", true, false):
		if not l.is_visible_in_tree() or l.text == "":
			continue
		var wide := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		if wide > l.size.x + 0.5 or not b.get_global_rect().grow(0.5).encloses(l.get_global_rect()):
			return "%s: %.0f wide in %s, the button %s" % [l.text, wide, str(l.get_global_rect()), str(b.get_global_rect())]
	return ""


static func drill_tabs(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DrillFor", under, hidden)


static func drill_for(t: SceneTree, group: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DrillFor_" + group, under, hidden)


static func drill_split(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DrillSplit", under, hidden)


## What the picker says of who drills what: the line under the tabs, then "Forwards: Win Contest."
## for every group in the table a split puts under it.
static func drill_split_says(t: SceneTree, under: Node = null, hidden := false) -> String:
	var l := drill_split(t, under, hidden) as Label
	var out := l.text if l != null else ""
	var table := S.find(t, "DrillGroups", under, hidden)
	if table == null:
		return out
	for i in range(0, table.get_child_count() - 1, 2):
		for group in (table.get_child(i + 1) as Label).text.split(", "):
			out += " %s: %s." % [group, (table.get_child(i) as Label).text]
	return out


# --- The practice match ------------------------------------------------------

static func practice_home(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeHome", under, hidden)


static func practice_away(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeAway", under, hidden)


static func practice_risk(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeRisk", under, hidden)


static func practice_plan(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticePlan", under, hidden)


## Its links: Selection, Game plan.
static func practice_selection(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeSelection", under, hidden)


static func practice_plan_go(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticePlanGo", under, hidden)


## The prospects to trial: the count, gain, consequence, fill, one prospect.
static func practice_count(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeCount", under, hidden)


static func practice_gain(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeGain", under, hidden)


static func practice_cost(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeCost", under, hidden)


static func practice_fill(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeFill", under, hidden)


static func trial(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Trial_" + id, under, hidden)


static func trial_prospect(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Trial_" + id, under)


## The intra-club setup, gone from the practice match: a test proves it.
static func intra_setup(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "IntraSetup", under, hidden)


static func practice_sim_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeSim", under, hidden)


static func sim_practice(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "PracticeSim", under)


## The played practice match's report: side `i`'s name (0 = home), who stood
## out, and a seen prospect's name and line.
static func practice_side(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeSide_%d" % i, under, hidden)


static func practice_stood(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	# His row is a button that opens his profile: his name is the label on it.
	var row := S.find(t, "PracticeStood_%d" % i, under, hidden)
	return S.find(t, "PlayerName", row, hidden) if row is Button else row


static func practice_seen(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeSeen_%d" % i, under, hidden)


static func practice_seen_line(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeSeenLine_%d" % i, under, hidden)


# --- The papers --------------------------------------------------------------

static func papers_title(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PapersTitle", under, hidden)


## An answer to the press (0 first), its gain and consequence; Say nothing;
## what you said.
static func papers_answer(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Papers_%d" % i, under, hidden)


static func papers_gain(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PapersGain_%d" % i, under, hidden)


static func papers_cost(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PapersCost_%d" % i, under, hidden)


static func answer_papers(t: SceneTree, i: int, under: Node = null) -> String:
	return await S.tap(t, "Papers_%d" % i, under)


static func papers_silence(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PapersSilence", under, hidden)


static func papers_result(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PapersResult", under, hidden)


## The papers' tipped ladder: the ladder, its columns, a row (0 = top), every
## row, a club's blurb and the words it shows.
static func papers_ladder(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PapersLadder", under, hidden)


static func papers_ladder_columns(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PapersLadderColumns", under, hidden)


static func papers_row(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PapersRow_%d" % i, under, hidden)


static func papers_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	var from: Node = under if under != null else t.current_scene
	var out := []
	if from == null:
		return out
	for c in from.find_children("PapersRow_*", "BoxContainer", true, false):
		if hidden or (not c.is_queued_for_deletion() and (c as Control).is_visible_in_tree()):
			out.append(c)
	return out


static func papers_blurb(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PapersBlurb_%d" % i, under, hidden)


## The words a club's blurb shows, "" where any of them are held back (cut to a number of lines
## or letters, or in a box that clips them). The players in it are set in their club's ink.
static func papers_blurb_says(t: SceneTree, i: int, under: Node = null, hidden := false) -> String:
	var c := papers_blurb(t, i, under, hidden)
	if c is Label:
		var l := c as Label
		return "" if l.clip_text or l.max_lines_visible >= 0 or l.visible_ratio < 1.0 else l.text
	if c is RichTextLabel:
		var r := c as RichTextLabel
		return "" if not r.fit_content or r.visible_ratio < 1.0 else r.get_parsed_text().replace(NBSP, " ")
	return ""


## A line of the medical panel in a practice match's report (PracticeMedical_<i>).
static func practice_medical_line(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PracticeMedical_%d" % i, under, hidden)
