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
static func _all(t: SceneTree, pattern: String, under: Node = null) -> Array:
	return S.find_all(t, pattern, under)


# ---------------------------------------------------------------------------
# The week's buttons: play, sim, bye, finals week, skip ahead
# ---------------------------------------------------------------------------

static func play_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayMatch", under)


## The box that holds the week's buttons (Play match, Sim the week...).
static func week_actions(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WeekActions", under)


## Sim the week (it may ask first: SimConfirm).
static func sim_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimRound", under)


## Play the bye round (a week your club does not play).
static func bye_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimByeRound", under)


## Sim a finals week you are out of.
static func finals_week_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimFinalsWeek", under)


## The finals-week line when you are not playing it.
static func finals_week_off(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimFinalsWeekOff", under)


## The note that the sim stopped short (a standing order held it).
static func sim_stopped(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimStopped", under)


## Watch or Skip (the match's way, a choice grid).
static func match_way(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MatchWay", under)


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

static func sim_confirm(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimConfirm", under)


static func sim_confirm_go(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimConfirmGo", under)


static func sim_confirm_cancel(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimConfirmCancel", under)


## Don't ask again (sims the week and remembers).
static func sim_confirm_never(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SimConfirmNever", under)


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
static func skip_choice(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipChoice", under)


static func skip_home_away_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipChoiceHomeAway", under)


static func skip_season_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipChoiceSeason", under)


static func skip_choice_cancel(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipChoiceCancel", under)


## The skip's questions, one step at a time.
static func skip_survey(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipSeasonSurvey", under)


static func skip_step_count(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipStepCount", under)


static func skip_lead(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipLead", under)


## The options of the step asking about `key` (e.g. "contracts"); "" = any step's.
static func skip_options(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, "SkipOptions_" + (key if key != "" else "*"), under)


## Every skip-step options box on screen.
static func skip_options_all(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "SkipOptions_*", under)


static func skip_next(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipNext", under)


## The last step: what is about to be played out.
static func skip_confirm(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipSeasonConfirm", under)


## The summary line of what is skipped ("SkipLeft").
static func skip_left(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipLeft", under)


## The summary line of where the skip stops.
static func skip_stop(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipStop", under)


## The summary's answer line for `key` (e.g. "draft"); "" = any.
static func skip_answer(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, "SkipAnswer_" + (key if key != "" else "*"), under)


static func skip_answers(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "SkipAnswer_*", under)


static func skip_go(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipSeasonGo", under)


static func skip_cancel(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipSeasonCancel", under)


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

static func settings_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HubSettings", under)


static func search_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HubSearchOpen", under)


static func coaching_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HubCoaching", under)


static func almanac_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HubAlmanac", under)


static func footer(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HubFooter", under)


## The footer on a wide (landscape) screen.
static func footer_wide(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HubFooterWide", under)


## The two columns of a wide hub.
static func columns(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HubColumns", under)


## The gap that keeps the week's buttons above the fold.
static func fold_gap(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HubFoldGap", under)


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
static func this_week(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ThisWeek", under)


## The week's jobs list (the checklist).
static func week_jobs(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WeekJobs", under)


static func week_jobs_head(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WeekJobsHead", under)


## One job's row, `key` e.g. "team", "fitness"; "" = the first.
static func week_job(t: SceneTree, key := "", under: Node = null) -> Control:
	return S.find(t, "WeekJob_" + (key if key != "" else "*"), under)


static func week_job_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "WeekJob_*", under)


## A row's Done / To do mark (pass the job row, or any card with a mark).
static func mark(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Mark", under)


## A row's words (the label beside its mark).
static func text(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Text", under)


static func jobs_left_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "JobsLeftNote", under)


## The week's big call (a decision that holds the week).
static func big_call(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BigCall", under)


static func ladder_section(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LadderSection", under)


static func ladder_position(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LadderPosition", under)


static func ladder_move(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LadderMove", under)


static func next_fixture(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NextFixture", under)


## Season stats › on the ladder.
static func season_stats(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonStats", under)


static func news_feed(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NewsFeed", under)


static func season_block(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonBlock", under)


static func draft_pick_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftPickLine", under)


static func board_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BoardLine", under)


static func board_warning(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BoardWarning", under)


static func reprieve_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ReprieveLine", under)


static func coach_record(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CoachRecord", under)


static func milestone_card(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MilestoneCard", under)


static func milestones(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Milestone_*", under)


## The last match's review (the verdict card on the hub).
static func review_match(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ReviewMatch", under)


static func review_last_match_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ReviewLastMatch", under)


## Your result in words ("Won by 30"), on the review or the round's results.
static func my_verdict(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MyVerdict", under)


static func review_last_match(t: SceneTree) -> String:
	return await S.tap(t, "ReviewLastMatch")


# --- the next opponent ------------------------------------------------------

static func my_team_outlook(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MyTeamOutlook", under)


static func opp_team_outlook(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "OppTeamOutlook", under)


static func opp_form_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "OppFormLine", under)


static func form_streak(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FormStreak", under)


## A matchup fact, `i` from 0; -1 = the first.
static func fact(t: SceneTree, i := -1, under: Node = null) -> Control:
	return S.find(t, "Fact_*" if i < 0 else "Fact_%d" % i, under)


static func facts(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Fact_*", under)


## A former player's line (he played for the opponent), `i` from 0; -1 = the first.
static func former_player(t: SceneTree, i := -1, under: Node = null) -> Control:
	return S.find(t, "FormerPlayer_*" if i < 0 else "FormerPlayer_%d" % i, under)


static func former_players(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "FormerPlayer_*", under)


## An old club's line (one of ours came from them), `i` from 0; -1 = the first.
static func old_club(t: SceneTree, i := -1, under: Node = null) -> Control:
	return S.find(t, "OldClub_*" if i < 0 else "OldClub_%d" % i, under)


static func old_clubs(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "OldClub_*", under)


static func own_note(t: SceneTree, i := 0, under: Node = null) -> Control:
	return S.find(t, "OwnNote_%d" % i, under)


static func sir_doug_context(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SirDougContext", under)


# ---------------------------------------------------------------------------
# The week's event sheet (the cards on it are sheets.gd's: event_card...)
# ---------------------------------------------------------------------------

static func event_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "EventSheet", under)


## The sheet's body that holds the cards.
static func sheet_event(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SheetEvent", under)


static func event_later(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "EventLater", under)


static func event_done(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "EventDone", under)


## The hub's box of calls waiting (cards put off with Later).
static func waiting_events(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WaitingEvents", under)


## Later: the sheet closes, the cards wait on the hub.
static func put_off_events(t: SceneTree) -> String:
	return await S.tap(t, "EventLater")


static func close_events(t: SceneTree) -> String:
	return await S.tap(t, "EventDone")


# --- the tribunal -----------------------------------------------------------

static func tribunal_card(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TribunalCard", under)


static func tribunal_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TribunalLine", under)


static func tribunal_gain(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TribunalGain", under)


static func tribunal_cost(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TribunalCost", under)


static func tribunal_verdict(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TribunalVerdict", under)


static func verdict_hearing(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "VerdictHearing", under)


static func verdict_player(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "VerdictPlayer", under)


static func tribunal_verdict_done(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TribunalVerdictDone", under)


static func close_tribunal_verdict(t: SceneTree) -> String:
	return await S.tap(t, "TribunalVerdictDone")


# ---------------------------------------------------------------------------
# The round's results sheet (after a match or a simmed week)
# ---------------------------------------------------------------------------

static func round_results(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RoundResults", under)


static func results_list(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ResultsList", under)


static func results_continue(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ResultsContinue", under)


## The fade above Continue, so no row is sliced by the button.
static func bar_fade(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BarFade", under)


## One game on the list, `i` from 0; -1 = the first.
static func result_game(t: SceneTree, i := -1, under: Node = null) -> Control:
	return S.find(t, "ResultGame_*" if i < 0 else "ResultGame_%d" % i, under)


static func result_games(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "ResultGame_*", under)


## One club's row in a game, by club code; "" = the first.
static func result_row(t: SceneTree, code := "", under: Node = null) -> Control:
	return S.find(t, "ResultRow_" + (code if code != "" else "*"), under)


static func result_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "ResultRow_*", under)


## A result row's club code, score and verdict labels, and its club-colour bar.
static func row_code(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Code", under)


static func row_score(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Score", under)


static func row_verdict(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Verdict", under)


static func club_bar(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubBar", under)


## Your score line, side 0 or 1.
static func my_score(t: SceneTree, side := 0, under: Node = null) -> Control:
	return S.find(t, "MyScore_%d" % side, under)


static func my_injured(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MyInjured", under)


static func my_mro(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MyMRO", under)


static func my_best(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MyBest", under)


## Continue on the results sheet.
static func continue_results(t: SceneTree) -> String:
	return await S.tap(t, "ResultsContinue")


# ---------------------------------------------------------------------------
# Finals, the season's wrap and its start
# ---------------------------------------------------------------------------

static func finals_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FinalsOpen", under)


static func finals_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FinalsSheet", under)


static func finals_done(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FinalsDone", under)


static func open_finals(t: SceneTree) -> String:
	return await S.tap(t, "FinalsOpen")


static func close_finals(t: SceneTree) -> String:
	return await S.tap(t, "FinalsDone")


static func season_wrap(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonWrap", under)


static func wrap_goal(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WrapGoal", under)


## A trade line on the wrap, `i` from 0; -1 = the first.
static func wrap_trade(t: SceneTree, i := -1, under: Node = null) -> Control:
	return S.find(t, "WrapTrade_*" if i < 0 else "WrapTrade_%d" % i, under)


static func wrap_trades(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "WrapTrade_*", under)


## Begin the season (on the wrap).
static func begin_season_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BeginSeason", under)


static func begin_season(t: SceneTree) -> String:
	return await S.tap(t, "BeginSeason")


# --- the staff notice (a staff step before the season) ----------------------

static func staff_notice(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StaffNotice", under)


static func staff_notice_go(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StaffNoticeGo", under)


static func go_to_staff(t: SceneTree) -> String:
	return await S.tap(t, "StaffNoticeGo")


# ---------------------------------------------------------------------------
# The week's other sheets over the hub
# ---------------------------------------------------------------------------

# --- the weekly loop's first-visit walk -------------------------------------

static func weekly_loop_intro(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WeeklyLoopIntro", under)


static func skip_onboarding_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SkipOnboarding", under)


static func finish_onboarding_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FinishOnboarding", under)


static func skip_onboarding(t: SceneTree) -> String:
	return await S.tap(t, "SkipOnboarding")


static func finish_onboarding(t: SceneTree) -> String:
	return await S.tap(t, "FinishOnboarding")


# --- the board's backing talk -----------------------------------------------

static func backing_talk(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BackingTalk", under)


static func backing_talk_done(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BackingTalkDone", under)


static func close_backing_talk(t: SceneTree) -> String:
	return await S.tap(t, "BackingTalkDone")


# --- the carnival week and the mid-season draft -----------------------------

static func carnival_week(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CarnivalWeek", under)


static func carnival_done(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CarnivalDone", under)


static func close_carnival(t: SceneTree) -> String:
	return await S.tap(t, "CarnivalDone")


static func midseason_draft(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MidseasonDraft", under)


## A player's Pick on the mid-season draft, by id; "" = the first.
static func midseason_pick_button(t: SceneTree, id := "", under: Node = null) -> Control:
	return S.find(t, "MidseasonPick_" + (id if id != "" else "*"), under)


static func midseason_pick_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "MidseasonPick_*", under)


static func midseason_pass_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MidseasonPass", under)


static func midseason_pick(t: SceneTree, id: String) -> String:
	return await S.tap(t, "MidseasonPick_" + id)


static func midseason_pass(t: SceneTree) -> String:
	return await S.tap(t, "MidseasonPass")


# --- a coach's approach for one of your staff -------------------------------

## The approach card, `i` from 0.
static func approach(t: SceneTree, i := 0, under: Node = null) -> Control:
	return S.find(t, "Approach_%d" % i, under)


## An approach's answer button, `choice` e.g. "go", "promise".
static func approach_answer(t: SceneTree, i: int, choice: String, under: Node = null) -> Control:
	return S.find(t, "Approach_%d_%s" % [i, choice], under)


## How he weighs that answer (the odds line under it).
static func approach_weight(t: SceneTree, i: int, choice: String, under: Node = null) -> Control:
	return S.find(t, "Approach_%d_%s_weight" % [i, choice], under)


static func answer_approach(t: SceneTree, i: int, choice: String) -> String:
	return await S.tap(t, "Approach_%d_%s" % [i, choice])


# --- the rival's letter -----------------------------------------------------

static func rival_letter(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalLetter", under)


static func rival_letter_risk(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalLetterRisk", under)


static func rival_letter_stay(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalLetterStay", under)


static func rival_letter_take(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalLetterTake", under)


static func rival_letter_start(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalLetterStart", under)


static func rival_letter_answered(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalLetterAnswered", under)


static func take_rival_job(t: SceneTree) -> String:
	return await S.tap(t, "RivalLetterTake")


static func stay_put(t: SceneTree) -> String:
	return await S.tap(t, "RivalLetterStay")


# ---------------------------------------------------------------------------
# The end of a coach: sacked, job offers, retiring
# ---------------------------------------------------------------------------

static func sacked_card(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SackedCard", under)


static func sacked_main_menu(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SackedMainMenu", under)


static func sacked_season_review(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SackedSeasonReview", under)


## A job offer's row, by club code; "" = the first.
static func job_offer(t: SceneTree, code := "", under: Node = null) -> Control:
	return S.find(t, "JobOffer_" + (code if code != "" else "*"), under)


static func job_offers(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "JobOffer_*", under)


static func job_offer_name(t: SceneTree, code: String, under: Node = null) -> Control:
	return S.find(t, "JobOfferName_" + code, under)


static func job_offer_from(t: SceneTree, code: String, under: Node = null) -> Control:
	return S.find(t, "JobOfferFrom_" + code, under)


static func take_job_button(t: SceneTree, code: String, under: Node = null) -> Control:
	return S.find(t, "TakeJob_" + code, under)


static func take_job(t: SceneTree, code: String) -> String:
	return await S.tap(t, "TakeJob_" + code)


static func retire_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RetireCoach", under)


static func retire_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RetireSheet", under)


static func retire_confirm(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RetireConfirm", under)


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

static func search_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HubSearch", under)


static func search_field(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SearchField", under)


static func search_close(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SearchClose", under)


static func shortlist_empty(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ShortlistEmpty", under)


## A search result, by id (":" in it becomes "_", e.g. "club:FRE"); "" = the first.
static func search_result(t: SceneTree, id := "", under: Node = null) -> Control:
	return S.find(t, "Result_" + (id.replace(":", "_") if id != "" else "*"), under)


static func search_results(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Result_*", under)


## A result's name label (pass the result).
static func result_name(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Name", under)


## A result's shortlist mark (Kept; pass the result).
static func result_kept(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Kept", under)


## Type into the search field (as a keyboard would: text_changed fires).
static func search(t: SceneTree, words: String) -> String:
	var f := S.find(t, "SearchField") as LineEdit
	if f == null:
		return "no SearchField"
	f.text = words
	f.text_changed.emit(f.text)
	await S.settle(t)
	return ""
