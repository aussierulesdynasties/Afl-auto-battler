## The hub (HubScene, route "hub"): its buttons and the week's sheets over it,
## by name, in one place. See tests/screens/screen.gd.
##
## Getters return the visible control or null (S.find); `under` narrows the
## search to a node (a sheet, the footer). List getters return every visible
## match. Verbs tap, wait as the screen needs and return "" or why not.
## Overlays that also open on other screens (event cards, the player profile,
## Settings, the season plan, the training report...) are in sheets.gd.

const S := preload("res://tests/screens/screen.gd")

## What can sit over the hub on arrival, and the button that closes each.
const SHEETS := ["SkipOnboarding", "*IntroOk", "BackingTalkDone", "TrainingReportClose", "EventLater"]


## Close whatever the week put over the hub, by taps, until none is left.
## Returns the names closed (for a failure message) or "" for none.
static func clear_sheets(t: SceneTree) -> String:
	var closed := []
	for i in range(12):
		var hit := ""
		for n in SHEETS:
			if S.find(t, n) != null:
				hit = n
				break
		if hit == "":
			break
		var why := await S.tap(t, hit)
		closed.append(hit if why == "" else "%s (%s)" % [hit, why])
	return ", ".join(PackedStringArray(closed))


static func can_play(t: SceneTree) -> bool:
	return S.find(t, "PlayMatch") != null


## Play match: opens the match preview (route "preview").
static func play_match(t: SceneTree) -> String:
	var why := await S.tap(t, "PlayMatch")
	if why != "":
		return why
	return "" if await S.at(t, "preview") else "Play match did not open the preview (at %s)" % S.router(t).current()


## Every visible control under `under` (or the screen) whose name matches
## `pattern` (a find_children pattern, e.g. "WeekJob_*").
static func _all(t: SceneTree, pattern: String, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, pattern, under, "Control", hidden)


# ---------------------------------------------------------------------------
# The week's buttons: play, sim, bye, finals week, skip ahead
# ---------------------------------------------------------------------------

static func play_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayMatch", under, hidden)


## The box that holds the week's buttons (Play match, Sim the week...).
static func week_actions(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekActions", under, hidden)


## Sim the week (it may ask first: SimConfirm).
static func sim_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimRound", under, hidden)


## Play the bye round (a week your club does not play).
static func bye_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimByeRound", under, hidden)


## Sim a finals week you are out of.
static func finals_week_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimFinalsWeek", under, hidden)


## The finals-week line when you are not playing it.
static func finals_week_off(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimFinalsWeekOff", under)


## The note that the sim stopped short (a standing order held it).
static func sim_stopped(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimStopped", under, hidden)


## Watch or Skip (the match's way, one switch over Play match).
static func match_way(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchWay", under, hidden)


## A tap on Sim the week, then a few frames. The question (SimConfirm) may be up after.
static func tap_sim(t: SceneTree) -> String:
	return await S.tap(t, "SimRound")


## Sim the week by taps: Sim the week, and Sim on the question if it asks.
static func sim_week(t: SceneTree) -> String:
	var why := await S.tap(t, "SimRound")
	if why != "":
		return why
	if S.find(t, "SimConfirm") != null:
		return await S.tap(t, "SimConfirmGo")
	return ""


static func sim_bye(t: SceneTree) -> String:
	return await S.tap(t, "SimByeRound")


static func sim_finals_week(t: SceneTree) -> String:
	return await S.tap(t, "SimFinalsWeek")


# --- the Sim the week question ----------------------------------------------

static func sim_confirm(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimConfirm", under, hidden)


static func sim_confirm_go(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimConfirmGo", under, hidden)


static func sim_confirm_cancel(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimConfirmCancel", under, hidden)


## Don't ask again (sims the week and remembers).
static func sim_confirm_never(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimConfirmNever", under, hidden)


## The standing orders line on the question (opens the sim orders sheet).
static func sim_confirm_orders(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimConfirmOrders", under)


static func confirm_sim(t: SceneTree) -> String:
	return await S.tap(t, "SimConfirmGo")


static func cancel_sim(t: SceneTree) -> String:
	return await S.tap(t, "SimConfirmCancel")


static func sim_never_ask(t: SceneTree) -> String:
	return await S.tap(t, "SimConfirmNever")


# --- skip ahead (the bulk skip on Sim the week) ------------------------------

## Skip ahead: the choice between the home and away and the season.
static func skip_choice(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipChoice", under, hidden)


static func skip_home_away_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipChoiceHomeAway", under, hidden)


static func skip_season_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipChoiceSeason", under)


static func skip_choice_cancel(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipChoiceCancel", under)


## The skip's questions, one step at a time.
static func skip_survey(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipSeasonSurvey", under, hidden)


static func skip_step_count(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipStepCount", under, hidden)


static func skip_lead(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipLead", under, hidden)


## The options of the step asking about `key` (e.g. "contracts"); "" = any step's.
static func skip_options(t: SceneTree, key := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipOptions_" + (key if key != "" else "*"), under, hidden)


## Every skip-step options box on screen.
static func skip_options_all(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "SkipOptions_*", under)


static func skip_next(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipNext", under, hidden)


## The last step: what is about to be played out.
static func skip_confirm(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipSeasonConfirm", under, hidden)


## The summary line of what is skipped ("SkipLeft").
static func skip_left(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipLeft", under, hidden)


## The summary line of where the skip stops.
static func skip_stop(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipStop", under, hidden)


## The summary's answer line for `key` (e.g. "draft"); "" = any.
static func skip_answer(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, "SkipAnswer_" + (key if key != "" else "*"), under)


static func skip_answers(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "SkipAnswer_*", under)


static func skip_go(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipSeasonGo", under, hidden)


static func skip_cancel(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipSeasonCancel", under, hidden)


static func choose_skip_home_away(t: SceneTree) -> String:
	return await S.tap(t, "SkipChoiceHomeAway")


static func choose_skip_season(t: SceneTree) -> String:
	return await S.tap(t, "SkipChoiceSeason")


static func skip_step_next(t: SceneTree) -> String:
	return await S.tap(t, "SkipNext")


static func skip_play_out(t: SceneTree) -> String:
	return await S.tap(t, "SkipSeasonGo")


# ---------------------------------------------------------------------------
# The top bar and footer: Settings, search, Coaching, the almanac
# ---------------------------------------------------------------------------

static func settings_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HubSettings", under, hidden)


static func search_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HubSearchOpen", under, hidden)


static func coaching_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HubCoaching", under, hidden)


static func almanac_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HubAlmanac", under, hidden)


static func footer(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HubFooter", under, hidden)


## The footer on a wide (landscape) screen.
static func footer_wide(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HubFooterWide", under, hidden)


## The two columns of a wide hub.
static func columns(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HubColumns", under, hidden)


static func open_settings(t: SceneTree) -> String:
	return await S.tap(t, "HubSettings")


static func open_search(t: SceneTree) -> String:
	return await S.tap(t, "HubSearchOpen")


## Coaching: waits to leave the hub (route "coaching").
static func open_coaching(t: SceneTree) -> String:
	var why := await S.tap(t, "HubCoaching")
	if why != "":
		return why
	return "" if await S.off(t, "hub") else "Coaching did not leave the hub"


static func open_almanac(t: SceneTree) -> String:
	return await S.tap(t, "HubAlmanac")


# ---------------------------------------------------------------------------
# The hub's body: this week, the ladder, the news, the last match
# ---------------------------------------------------------------------------

## This week's heading block.
static func this_week(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ThisWeek", under, hidden)


## The week's jobs list (the checklist).
static func week_jobs(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekJobs", under, hidden)


static func week_jobs_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekJobsHead", under, hidden)


## One job's row, `key` e.g. "team", "fitness"; "" = the first.
static func week_job(t: SceneTree, key := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekJob_" + (key if key != "" else "*"), under, hidden)


static func week_job_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "WeekJob_*", under)


## A row's Done / To do mark (pass the job row, or any card with a mark).
static func mark(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Mark", under, hidden)


## A row's words (the label beside its mark).
static func text(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Text", under, hidden)


## What a stake says: its words, then how likely it is or when it holds (UiParts.stake).
static func stake_words(t: SceneTree, stake: Node) -> String:
	var said := PackedStringArray()
	for part in ["Words", "When"]:
		var l := S.find(t, part, stake, true) as Label
		if l != null:
			said.append(l.text)
	return ", ".join(said)


## The week card's heading, which counts the jobs left ("This week  ·  2 to do").
static func jobs_left(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekJobsHead", under, hidden)


## The week's big call (a decision that holds the week).
static func big_call(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BigCall", under, hidden)


static func ladder_section(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LadderSection", under, hidden)


## The way to all 18 clubs from the few round ours, on a phone.
static func whole_ladder(t: SceneTree, under: Node = null, hidden := false) -> Button:
	return S.find(t, "WholeLadder", under, hidden) as Button


static func ladder_position(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LadderPosition", under)


static func ladder_move(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LadderMove", under, hidden)


static func next_fixture(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NextFixture", under, hidden)


## Season stats › on the ladder.
static func season_stats(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonStats", under, hidden)


static func news_feed(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NewsFeed", under, hidden)


static func season_block(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonBlock", under)


static func draft_pick_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftPickLine", under, hidden)


static func board_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoardLine", under, hidden)


static func board_warning(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoardWarning", under, hidden)


static func reprieve_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ReprieveLine", under)


static func coach_record(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachRecord", under, hidden)


static func milestone_card(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MilestoneCard", under)


static func milestones(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Milestone_*", under)


## The last match's review (the verdict card on the hub).
static func review_match(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ReviewMatch", under, hidden)


static func review_last_match_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ReviewLastMatch", under, hidden)


## Your result in words ("Won by 30"), on the review or the round's results.
static func my_verdict(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MyVerdict", under, hidden)


static func review_last_match(t: SceneTree) -> String:
	return await S.tap(t, "ReviewLastMatch")


# --- the next opponent ------------------------------------------------------

static func my_team_outlook(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MyTeamOutlook", under, hidden)


static func opp_team_outlook(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OppTeamOutlook", under, hidden)


## How the two clubs stand, on the match poster: a line for each question, ours on the left.
static func poster_board(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PosterBoard", under, hidden)


## Where the opposition sit (or finished last year) on that board.
static func opp_place(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OppPlace", under, hidden)


## The opposition's card.
static func opp_block(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OppBlock", under, hidden)


## The last results of the two clubs on the poster, ours (0) and theirs (1).
static func poster_form(t: SceneTree, side: int, under: Node = null) -> Control:
	var board := poster_board(t, under, true)
	# The second of two siblings named FormStreak is given another name: found by what they hold.
	var both := board.find_children("*", "HBoxContainer", true, false).filter(func(row) -> bool:
		return row.get_child_count() > 0 and row.get_child(0) is PanelContainer) if board != null else []
	return both[side] if side < both.size() else null


static func form_streak(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FormStreak", under, hidden)


## A matchup fact, `i` from 0; -1 = the first.
static func fact(t: SceneTree, i := -1, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Fact_*" if i < 0 else "Fact_%d" % i, under, hidden)


static func facts(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "Fact_*", under, "Control", hidden)


## A former player's line (he played for the opponent), `i` from 0; -1 = the first.
static func former_player(t: SceneTree, i := -1, under: Node = null) -> Control:
	return S.find(t, "FormerPlayer_*" if i < 0 else "FormerPlayer_%d" % i, under)


static func former_players(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "FormerPlayer_*", under, "Control", hidden)


## An old club's line (one of ours came from them), `i` from 0; -1 = the first.
static func old_club(t: SceneTree, i := -1, under: Node = null) -> Control:
	return S.find(t, "OldClub_*" if i < 0 else "OldClub_%d" % i, under)


static func old_clubs(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "OldClub_*", under, "Control", hidden)


static func own_note(t: SceneTree, i := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OwnNote_%d" % i, under, hidden)


static func sir_doug_context(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SirDougContext", under, hidden)


# ---------------------------------------------------------------------------
# The week's event sheet (the cards on it are sheets.gd's: event_card...)
# ---------------------------------------------------------------------------

static func event_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventSheet", under, hidden)


## The sheet's body that holds the cards.
static func sheet_event(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SheetEvent", under, hidden)


static func event_later(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventLater", under, hidden)


static func event_done(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EventDone", under, hidden)


## The hub's box of calls waiting (cards put off with Later).
static func waiting_events(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WaitingEvents", under, hidden)


## A card put off with Later as a PC's home page lists it: a line that opens its sheet, `i` from 0.
static func waiting_event(t: SceneTree, i := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WaitingEvent_%d" % i, under, hidden)


## Later: the sheet closes, the cards wait on the hub.
static func put_off_events(t: SceneTree) -> String:
	return await S.tap(t, "EventLater")


static func close_events(t: SceneTree) -> String:
	return await S.tap(t, "EventDone")


# --- the tribunal -----------------------------------------------------------

static func tribunal_card(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TribunalCard", under, hidden)


## The case where the coach can read it: a phone's home page shows it whole, a PC's keeps it behind
## the week's job, which a finger opens. "" once it is in view.
static func open_tribunal_case(t: SceneTree) -> String:
	if tribunal_card(t) != null:
		return ""
	return await S.tap(t, "WeekJob_tribunal")


static func tribunal_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TribunalSheet", under, hidden)


static func tribunal_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TribunalLine", under, hidden)


static func tribunal_gain(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TribunalGain", under, hidden)


static func tribunal_cost(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TribunalCost", under, hidden)


static func tribunal_verdict(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TribunalVerdict", under, hidden)


static func verdict_hearing(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "VerdictHearing", under, hidden)


static func verdict_player(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "VerdictPlayer", under, hidden)


static func tribunal_verdict_done(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TribunalVerdictDone", under, hidden)


static func close_tribunal_verdict(t: SceneTree) -> String:
	return await S.tap(t, "TribunalVerdictDone")


# ---------------------------------------------------------------------------
# The round's results sheet (after a match or a simmed week)
# ---------------------------------------------------------------------------

static func round_results(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RoundResults", under, hidden)


## Your own game's scoreboard, over the rest of the round.
static func my_board(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MyBoard", under, hidden)


static func results_list(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ResultsList", under, hidden)


static func results_continue(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ResultsContinue", under, hidden)


## The page or sheet that `what` stands on: the scroll nearest above it.
static func page_of(what: Node) -> ScrollContainer:
	var n := what
	while n != null and not n is ScrollContainer:
		n = n.get_parent()
	return n as ScrollContainer


## How strongly the soft edge shows at the foot of the page `what` stands on, 0 to 1 (0 = all of
## it is in view, or its end is). Without a page, -1.
static func soft_foot(what: Node) -> float:
	var page := page_of(what)
	return -1.0 if page == null else float(load("res://scripts/ui/UiKit.gd").soft_foot(page))


## One game on the list, `i` from 0; -1 = the first.
static func result_game(t: SceneTree, i := -1, under: Node = null) -> Control:
	return S.find(t, "ResultGame_*" if i < 0 else "ResultGame_%d" % i, under)


static func result_games(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "ResultGame_*", under)


## One club's row in a game, by club code; "" = the first.
static func result_row(t: SceneTree, code := "", under: Node = null) -> Control:
	return S.find(t, "ResultRow_" + (code if code != "" else "*"), under)


static func result_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "ResultRow_*", under, hidden)


## A result row's club (its code, or its name where there is room), its score, and the
## verdict on your own game.
static func row_code(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Code", under)


static func row_score(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Score", under)


static func row_verdict(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Verdict", under)


## Your score line, side 0 or 1.
static func my_score(t: SceneTree, side := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MyScore_%d" % side, under, hidden)


static func my_injured(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MyInjured", under, hidden)


static func my_mro(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MyMRO", under, hidden)


## Your best player's row: it opens his profile.
static func my_best(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MyBest", under, hidden)


## Continue on the results sheet.
static func continue_results(t: SceneTree) -> String:
	return await S.tap(t, "ResultsContinue")


# ---------------------------------------------------------------------------
# Finals, the season's wrap and its start
# ---------------------------------------------------------------------------

static func finals_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FinalsOpen", under, hidden)


static func finals_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FinalsSheet", under, hidden)


static func finals_done(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FinalsDone", under, hidden)


static func open_finals(t: SceneTree) -> String:
	return await S.tap(t, "FinalsOpen")


static func close_finals(t: SceneTree) -> String:
	return await S.tap(t, "FinalsDone")


static func season_wrap(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonWrap", under, hidden)


static func wrap_goal(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WrapGoal", under, hidden)


## A trade line on the wrap, `i` from 0; -1 = the first.
static func wrap_trade(t: SceneTree, i := -1, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WrapTrade_*" if i < 0 else "WrapTrade_%d" % i, under, hidden)


static func wrap_trades(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "WrapTrade_*", under)


## Begin the season (on the wrap).
static func begin_season_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BeginSeason", under, hidden)


static func begin_season(t: SceneTree) -> String:
	return await S.tap(t, "BeginSeason")


# --- the staff notice (a staff step before the season) ----------------------

static func staff_notice(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StaffNotice", under, hidden)


static func staff_notice_go(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StaffNoticeGo", under, hidden)


static func go_to_staff(t: SceneTree) -> String:
	return await S.tap(t, "StaffNoticeGo")


# ---------------------------------------------------------------------------
# The week's other sheets over the hub
# ---------------------------------------------------------------------------

# --- the weekly loop's first-visit walk -------------------------------------

static func weekly_loop_intro(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeeklyLoopIntro", under, hidden)


static func skip_onboarding_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipOnboarding", under, hidden)


static func finish_onboarding_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FinishOnboarding", under)


static func skip_onboarding(t: SceneTree) -> String:
	return await S.tap(t, "SkipOnboarding")


static func finish_onboarding(t: SceneTree) -> String:
	return await S.tap(t, "FinishOnboarding")


# --- the board's backing talk -----------------------------------------------

static func backing_talk(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BackingTalk", under, hidden)


static func backing_talk_done(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BackingTalkDone", under, hidden)


static func close_backing_talk(t: SceneTree) -> String:
	return await S.tap(t, "BackingTalkDone")


# --- the carnival week and the mid-season draft -----------------------------

static func carnival_week(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CarnivalWeek", under, hidden)


static func carnival_done(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CarnivalDone", under, hidden)


static func close_carnival(t: SceneTree) -> String:
	return await S.tap(t, "CarnivalDone")


static func midseason_draft(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MidseasonDraft", under, hidden)


## A player's Pick on the mid-season draft, by id; "" = the first.
static func midseason_pick_button(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, "MidseasonPick_" + (id if id != "" else "*"), under, hidden)


static func midseason_pick_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "MidseasonPick_*", under, hidden)


static func midseason_pass_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MidseasonPass", under)


static func midseason_pick(t: SceneTree, id: String) -> String:
	return await S.tap(t, "MidseasonPick_" + id)


static func midseason_pass(t: SceneTree) -> String:
	return await S.tap(t, "MidseasonPass")


# --- a coach's approach for one of your staff -------------------------------

## The approach card, `i` from 0.
static func approach(t: SceneTree, i := 0, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Approach_%d" % i, under, hidden)


## An approach's answer button, `choice` e.g. "go", "promise".
static func approach_answer(t: SceneTree, i: int, choice: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Approach_%d_%s" % [i, choice], under, hidden)


## How he weighs that answer (the odds line under it).
static func approach_weight(t: SceneTree, i: int, choice: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Approach_%d_%s_weight" % [i, choice], under, hidden)


static func answer_approach(t: SceneTree, i: int, choice: String, under: Node = null) -> String:
	return await S.tap(t, "Approach_%d_%s" % [i, choice], under)


## A PC's home page asks about every offer in one line: the week's big call, or a job of its own.
## The one that is up opens the first offer's sheet.
static func offers_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	for called in ["WeekJob_approach", "BigCall"]:
		var line := S.find(t, called, under, hidden)
		if line != null:
			return line
	return null


static func offer_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OfferSheet", under, hidden)


static func offer_later(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "OfferLater", under)


static func offer_next(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "OfferNext", under)


static func offer_done(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "OfferDone", under)


# --- the rival's letter -----------------------------------------------------

## On a PC the letter is a line on the home page that opens its sheet.
static func letter_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LetterLine", under, hidden)


static func letter_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LetterSheet", under, hidden)


static func letter_later(t: SceneTree) -> String:
	return await S.tap(t, "LetterLater")


static func rival_letter(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RivalLetter", under, hidden)


static func rival_letter_risk(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RivalLetterRisk", under, hidden)


static func rival_letter_stay(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RivalLetterStay", under, hidden)


static func rival_letter_take(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RivalLetterTake", under, hidden)


static func rival_letter_start(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RivalLetterStart", under, hidden)


static func rival_letter_answered(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RivalLetterAnswered", under, hidden)


static func take_rival_job(t: SceneTree) -> String:
	return await S.tap(t, "RivalLetterTake")


static func stay_put(t: SceneTree) -> String:
	return await S.tap(t, "RivalLetterStay")


# ---------------------------------------------------------------------------
# The end of a coach: sacked, job offers, retiring
# ---------------------------------------------------------------------------

static func sacked_card(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SackedCard", under, hidden)


static func sacked_main_menu(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SackedMainMenu", under, hidden)


static func sacked_season_review(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SackedSeasonReview", under, hidden)


## A job offer's row, by club code; "" = the first.
static func job_offer(t: SceneTree, code := "", under: Node = null) -> Control:
	return S.find(t, "JobOffer_" + (code if code != "" else "*"), under)


static func job_offers(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "JobOffer_*", under)


static func job_offer_name(t: SceneTree, code: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "JobOfferName_" + code, under, hidden)


static func job_offer_from(t: SceneTree, code: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "JobOfferFrom_" + code, under, hidden)


static func take_job_button(t: SceneTree, code: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TakeJob_" + code, under, hidden)


static func take_job(t: SceneTree, code: String) -> String:
	return await S.tap(t, "TakeJob_" + code)


static func retire_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RetireCoach", under, hidden)


static func retire_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RetireSheet", under, hidden)


static func retire_confirm(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RetireConfirm", under, hidden)


static func retire_not_yet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RetireNotYet", under)


## Retire: opens the question (RetireSheet).
static func ask_to_retire(t: SceneTree) -> String:
	return await S.tap(t, "RetireCoach")


static func confirm_retire(t: SceneTree) -> String:
	return await S.tap(t, "RetireConfirm")


# ---------------------------------------------------------------------------
# Hub search (HubSearch, opened by the top bar's search)
# ---------------------------------------------------------------------------

static func search_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HubSearch", under, hidden)


static func search_field(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SearchField", under, hidden)


static func search_close(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SearchClose", under)


static func shortlist_empty(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ShortlistEmpty", under, hidden)


## A search result, by id (":" in it becomes "_", e.g. "club:FRE"); "" = the first.
static func search_result(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	return S.find(t, "Result_" + (id.replace(":", "_") if id != "" else "*"), under, hidden)


static func search_results(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Result_*", under)


## A result's name label (pass the result).
static func result_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Name", under, hidden)


## A result's shortlist mark (Kept; pass the result).
static func result_kept(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Kept", under, hidden)


## Type into the search field (as a keyboard would: text_changed fires).
static func search(t: SceneTree, words: String) -> String:
	var f := S.find(t, "SearchField") as LineEdit
	if f == null:
		return "no SearchField"
	f.text = words
	f.text_changed.emit(f.text)
	await S.settle(t)
	return ""


## The old Full ladder button, gone (the ladder lives in Season stats): a test
## proves it stays gone.
static func full_ladder(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FullLadder", under, hidden)


## Looked up by run_matchday_tests and run_matchup_tests: the match way's choices,
## the wrap's ins and outs, the week's match poster and its parts, the finals.
static func match_way_choice(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchWay_" + key, under, hidden)


static func wrap_in(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WrapIn_%d" % i, under, hidden)


static func wrap_out(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WrapOut_%d" % i, under, hidden)


static func match_poster(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchPoster", under, hidden)


static func poster_opponent(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Opponent", under, hidden)


static func poster_venue(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchVenue", under, hidden)


static func versus(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Versus", under, hidden)


static func match_ball(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchBall", under, hidden)


static func match_ball_shadow(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchBallShadow", under, hidden)


static func club_markers(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "ClubMarker", under, "", hidden)


static func fact_options(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "FactOption*", under, "", hidden)


static func premiership_streamers(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "PremiershipStreamers", under, "", hidden)


static func finals_bracket(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FinalsBracket", under, hidden)


static func sim_to_grand_final(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SimToGrandFinal", under, hidden)


static func finals_stage(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FinalsStage", under, hidden)


## The board the final picked on the bracket stands on.
static func finals_poster(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FinalsPoster", under, hidden)


## Option `key` on the skip step asking about `q` (e.g. "questions", "usual").
static func skip_option(t: SceneTree, q, key, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipOption_%s_%s" % [q, key], under, hidden)


## More news (the feed's next page).
static func news_more(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NewsMore", under, hidden)


## The old season-skip lines of their own (the skip is one choice now): a check
## proves they are gone.
static func skip_home_away_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipHomeAway", under, hidden)


static func skip_season_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SkipSeason", under, hidden)


## The hub's old training report card (TrainingReportCard): the report now
## opens as a sheet, so the hub carries no card.
static func training_report_card(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TrainingReportCard", under, hidden)


## The news card on the hub and the parts of a front page (the card or the
## feed): the lead story, the stories under it, the lead headline, the date.
static func news_card(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NewsCard", under, hidden)


static func lead_story(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LeadStory", under, hidden)


static func secondary_stories(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SecondaryStories", under, hidden)


static func headline(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Headline", under, hidden)


static func dateline(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Dateline", under, hidden)


## A Sir Doug blurb on the hub's card (the card names the round only; a suite
## checks there is none).
static func sir_doug_blurb(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SirDougBlurb", under, hidden)


## A line of the medical panel in your result on the hub (MyMedical_<i>).
static func my_medical_line(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MyMedical_%d" % i, under, hidden)
