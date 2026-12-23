## The draft board (DraftScene, route "draft", after the club is chosen): the
## header, tabs, the pool and its filters, prospect rows and the player card,
## the pick log, my picks and the order, draft night, the pre-draft meeting,
## the Combine, the first off-season card, the draft-room gate (DraftSpotsSheet)
## and the trade sheet (DraftTradeSheet), by name, in one place.
## See tests/screens/screen.gd. Choose your club is tests/screens/club_pick.gd.
## The trade builder inside the trade sheet is tests/screens/offseason.gd's
## trade getters, with `under` = trade_sheet(t).
## `under` is the screen (or a sheet on it) when a suite built it itself or
## wants a narrower search than the current scene.

const S := preload("res://tests/screens/screen.gd")
const Tap := preload("res://tests/tap.gd")


# --- Header, status and tabs ---------------------------------------------------

static func back_to_menu_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BackToMenu", under, hidden)


static func subtitle(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftSubtitle", under)


static func stage(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftStage", under, hidden)


static func guernsey(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftGuernsey", under, hidden)


static func status(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftStatus", under, hidden)


static func salary_cap(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SalaryCap", under, hidden)


static func clock_round(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClockRound", under)


static func on_the_clock(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "OnTheClock", under)


## The challenge's rule line (a challenge career).
static func challenge_rule(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ChallengeRule", under)


static func workspace(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftWorkspace", under, hidden)


static func side(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftSide", under)


static func side_shape(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SideShape", under, hidden)


## Its lines, a part of the ground each, and one read as words ("Midfield: strong").
static func side_shape_lines(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Shape_*", under, hidden)


static func side_shape_words(t: SceneTree, line: Node, hidden := false) -> String:
	var what := S.find(t, "Name", line, hidden) as Label
	var word := S.find(t, "Word", line, hidden) as Label
	return "" if what == null or word == null else "%s: %s" % [what.text, word.text]


static func live_board(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LiveBoard", under, hidden)


static func activity(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftActivity", under, hidden)


static func familiarity(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftFamiliarity", under)


static func list_spots(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftListSpots", under)


## A tab by key ("pool", "picks", "squad", "order"), and a side-pane tab (PC).
static func tab(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Tab_" + key, under, hidden)


static func side_tab(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SideTab_" + key, under, hidden)


static func show_tab(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Tab_" + key, under)


static func show_side_tab(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "SideTab_" + key, under)


## Back to the menu from the board's header.
static func back_to_menu(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "BackToMenu", under)


# --- The pool: search, sort, filters, rows -------------------------------------

static func pool(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftPool", under, hidden)


static func search(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerSearch", under, hidden)


static func sort_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SortPlayers", under, hidden)


static func position_filters(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PositionFilters", under)


## A position filter by role ("MID", "FWD", ...), every one, and All.
static func position_filter(t: SceneTree, role: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Position_" + role, under, hidden)


static func position_filter_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Position_*", under, hidden)


static func all_filter(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Filter_ALL", under, hidden)


## The list's need for a role next to its filter.
static func need(t: SceneTree, role: String, under: Node = null) -> Control:
	return S.find(t, "Need_" + role, under)


static func filter_position(t: SceneTree, role: String, under: Node = null) -> String:
	return await S.tap(t, "Position_" + role, under)


static func clear_filter(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "Filter_ALL", under)


static func player_rows_box(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerRows", under)


## Every prospect row on show, and one prospect's.
static func player_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Player_*", under, hidden)


static func player_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Player_" + id, under, hidden)


## A prospect's inspect (open his card) and pick buttons; every one on show.
static func inspect_button(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Inspect_" + id, under, hidden)


static func inspect_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Inspect_*", under, hidden)


static func pick_button(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Pick_" + id, under, hidden)


static func pick_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Pick_*", under, hidden)


## His kind line ("Key forward, tall") and own-prospect line on the row.
static func kind_line(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Kind_" + id, under, hidden)


static func kind_lines(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Kind_*", under)


static func own_line(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Own_" + id, under, hidden)


## Draft-fit marks on the rows: every one, one prospect's for an archetype.
static func fit_marks(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Fit_*", under, hidden)


static func fit_mark(t: SceneTree, id: String, arch: String, under: Node = null) -> Control:
	return S.find(t, "Fit_%s_%s" % [id, arch], under)


static func more_players(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MorePlayers", under)


## The pool's pager (PC): the strip, Next, Previous, and the scroll.
static func pool_pager(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PoolPager", under)


static func pool_next(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PoolNext", under, hidden)


static func pool_prev(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PoolPrev", under, hidden)


static func pool_scroll(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PoolScroll", under)


## Open a prospect's card from his row.
static func inspect(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Inspect_" + id, under)


## Pick a prospect from his row, then wait for the rivals and the replay.
static func pick(t: SceneTree, id: String, under: Node = null) -> String:
	var why := await S.tap(t, "Pick_" + id, under)
	if why != "":
		return why
	return await wait_for_rivals(t, under)


# --- The PC card beside the pool (the selected prospect) -----------------------

static func card(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftCard", under)


static func card_name(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CardName", under)


static func card_facts(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CardFacts", under)


static func card_actions(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CardActions", under)


static func card_fit(t: SceneTree, arch: String, under: Node = null) -> Control:
	return S.find(t, "CardFit_" + arch, under)


## The card's "his sheet" link (PC).
static func his_sheet_link(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HisSheet", under, hidden)


# --- The player card (PlayerDetail) --------------------------------------------

static func detail(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerDetail", under, hidden)


static func detail_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailName", under, hidden)


static func detail_type(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailType", under, hidden)


static func detail_status(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailStatus", under, hidden)


static func detail_ovr(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailOVR", under, hidden)


static func detail_pot(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailPOT", under, hidden)


static func detail_all_ratings(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailAllRatings", under, hidden)


static func detail_attributes(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailAttributes", under, hidden)


static func detail_attributes_read(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailAttributesRead", under)


static func detail_production(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailProduction", under, hidden)


## His season's figures on the sheet, read as one line ("25.3 disposals · 5.1 tackles"): a
## figure over its word each, or the one line that says there are none.
static func production_words(t: SceneTree, under: Node = null, hidden := false) -> String:
	var strip := detail_production(t, under, hidden)
	if strip == null or strip is Label:
		return "" if strip == null else (strip as Label).text
	var said: PackedStringArray = []
	for v in S.find_all(t, "Value", strip, "Label", hidden):
		said.append("%s %s" % [(v as Label).text, (v.get_parent().get_node("Caption") as Label).text])
	return " · ".join(said)


## All that his season says on the sheet, a line each: its heading and how it is counted ("a game
## over 22 games"), the figures and their words, and his votes.
static func season_words(t: SceneTree, under: Node = null, hidden := false) -> PackedStringArray:
	var said: PackedStringArray = []
	var part := S.find(t, "Season", under, hidden)
	if part != null:
		for l in S.find_all(t, "*", part, "Label", hidden):
			said.append((l as Label).text)
	return said


## The votes he polled, under his season's figures.
static func detail_votes(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailVotes", under, hidden)


static func detail_plays_like(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailPlaysLike", under, hidden)


static func detail_international(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailInternational", under)


static func detail_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailNote", under)


## Why the card's Draft button is held (not your turn, list full...).
static func detail_blocked(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailBlocked", under, hidden)


static func detail_fit(t: SceneTree, arch: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailFit_" + arch, under, hidden)


static func detail_fits(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "DetailFit_*", under)


## A trait line on the card by key.
static func detail_trait(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Trait_" + key, under, hidden)


## The card's Combine read: its heading, note, the tested lines (Tested_<key>,
## or Tested_none) and the four scouting reads (Combine_<label>).
static func combine_heading(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineHeading", under, hidden)


static func combine_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineNote", under, hidden)


static func tested_lines(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Tested_*", under, hidden)


static func tested_line(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Tested_" + key, under)


static func combine_reads(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Combine_*", under, hidden)


## "Seen in the pre-season" on the card (an own prospect).
static func seen_preseason(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeenPreSeason", under, hidden)


static func detail_draft_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailDraft", under, hidden)


static func detail_close_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DetailClose", under, hidden)


## Draft (or Sign) on the card, then wait for the rivals and the replay.
static func draft_from_card(t: SceneTree, under: Node = null) -> String:
	var why := await S.tap(t, "DetailDraft", under)
	if why != "":
		return why
	return await wait_for_rivals(t, under)


static func close_detail(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "DetailClose", under)


# --- The footer: finish, pick for me, pass, trade ------------------------------

static func footer(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftFooter", under)


static func start_season_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StartSeason", under, hidden)


static func pick_for_me_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PickForMe", under, hidden)


static func pass_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PassPick", under, hidden)


static func trade_picks_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradePicks", under, hidden)


static func upcoming_picks(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "UpcomingPicks", under, hidden)


static func your_next_pick(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "YourNextPick", under, hidden)


static func your_picks_passed(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "YourPicksPassed", under, hidden)


static func passing_picks(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftPassingPicks", under)


## Pick for me / Pass, then wait for the rivals and the replay.
static func pick_for_me(t: SceneTree, under: Node = null) -> String:
	var why := await S.tap(t, "PickForMe", under)
	if why != "":
		return why
	return await wait_for_rivals(t, under)


static func pass_pick(t: SceneTree, under: Node = null) -> String:
	var why := await S.tap(t, "PassPick", under)
	if why != "":
		return why
	return await wait_for_rivals(t, under)


## Trade picks: opens the trade sheet over the board.
static func open_trade(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "TradePicks", under)


## Start season (the draft is done): waits to leave the draft (the hub, or
## the first staff hire for a created club).
static func start_season(t: SceneTree) -> String:
	var why := await S.tap(t, "StartSeason")
	if why != "":
		return why
	return "" if await S.off(t, "draft") else "Start season did not leave the draft"


## Pick for me until the draft is done (or `limit` turns), then Start season
## is on show. Returns "" or what stopped it.
static func finish_draft(t: SceneTree, limit := 40, under: Node = null) -> String:
	for i in range(limit):
		if S.find(t, "StartSeason", under) != null and not (S.find(t, "StartSeason", under) as BaseButton).disabled:
			return ""
		if S.find(t, "PickForMe", under) == null:
			await S.settle(t)
			continue
		var why := await pick_for_me(t, under)
		if why != "":
			return why
	return "" if S.find(t, "StartSeason", under) != null else "the draft did not finish in %d turns" % limit


## Wait (up to `limit` frames) while the rivals pick and the night replays.
static func wait_for_rivals(t: SceneTree, under: Node = null, limit := 900) -> String:
	var scene: Node = under if under != null else t.current_scene
	for i in range(limit):
		if scene == null or not is_instance_valid(scene):
			return ""
		var busy := (scene.has_method("rivals_running") and bool(scene.call("rivals_running"))) \
				or (scene.has_method("replaying") and bool(scene.call("replaying")))
		if not busy:
			break
		await t.process_frame
	await S.settle(t)
	return ""


# --- Picks tab: the log, recent picks, my picks, the order ---------------------

static func pick_log(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PickLog", under)


static func pick_log_rows(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PickLogRows", under)


static func pick_log_club_filter(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PickLogClubFilter", under)


## A pick in the log by its number: the row, its inspect, a pass and its why.
static func history_pick(t: SceneTree, no: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HistoryPick_%d" % no, under, hidden)


static func history_picks(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "HistoryPick_*", under, hidden)


static func history_inspect(t: SceneTree, no: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HistoryInspect_%d" % no, under, hidden)


static func history_pass(t: SceneTree, no: int, under: Node = null) -> Control:
	return S.find(t, "HistoryPass_%d" % no, under)


static func history_pass_why(t: SceneTree, no: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HistoryPassWhy_%d" % no, under, hidden)


static func history_trades(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "HistoryTrade_*", under)


static func earlier_picks(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "EarlierPicks", under, hidden)


## Recent picks on the board: the block, every pick and trade row, the none line.
static func recent_picks(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RecentPicks", under, hidden)


static func recent_pick_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "RecentPick_*", under, hidden)


static func recent_pick(t: SceneTree, no: int, under: Node = null) -> Control:
	return S.find(t, "RecentPick_%d" % no, under)


static func recent_trade_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "RecentTrade_*", under, hidden)


static func recent_none(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RecentNone", under)


## Why a rival took who he took.
static func rival_why(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalWhy", under)


static func rival_why_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RivalWhyLine", under, hidden)


## My picks: the block, pick `index` (1 first) and its story.
static func my_picks(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MyPicks", under, hidden)


static func my_pick(t: SceneTree, index: int, under: Node = null) -> Control:
	return S.find(t, "MyPick_%d" % index, under)


static func my_pick_story(t: SceneTree, index: int, under: Node = null) -> Control:
	return S.find(t, "MyPickStory_%d" % index, under)


static func my_pick_stories(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "MyPickStory_*", under, hidden)


## The order: the block, a pick's outlook, and how a pick was got.
static func order(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftOrder", under)


## How the rounds run, over the order's rows ("Snake draft: the order flips every round.").
static func order_rule(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OrderRule", under, hidden)


## The order's rows, a pick each, and what a tap on one shows: how the club got it.
static func order_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "OrderRow_*", under, hidden)


static func order_row(t: SceneTree, no: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OrderRow_%d" % no, under, hidden)


static func order_story(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Fold", row, hidden)


static func order_outlook(t: SceneTree, index: int, under: Node = null) -> Control:
	return S.find(t, "OrderOutlook_%d" % index, under)


static func comp_pick(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CompPick", under)


static func via_pick(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ViaPick", under)


static func own_pick(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "OwnPick", under)


## My squad (the list so far): the block, a pick's name and his Release.
static func my_squad(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MySquad", under)


static func my_list_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Mine_" + id, under, hidden)


static func picked_name(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PickedName_" + id, under, hidden)


static func release_button(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Release_" + id, under)


static func release_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Release_*", under, hidden)


static func release(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Release_" + id, under)


## The list is stuck (can't finish): the fix button and its why.
static func fix_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftFix", under)


static func stuck_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftStuck", under)


# --- Draft night (the beat over the board) -------------------------------------

static func night_stage(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftNightStage", under, hidden)


static func night_stage_leaving(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftNightStageLeaving", under)


static func night_vignette(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftNightVignette", under, hidden)


## The beat's lines: "Name", "Pick", "From", "Recruiter" (BeatName ...).
static func beat(t: SceneTree, part: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Beat" + part, under, hidden)


# --- The pre-draft meeting -----------------------------------------------------

static func meeting(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DraftMeeting", under, hidden)


static func meeting_done_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetingDone", under, hidden)


static func meeting_combine_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MeetingCombine", under, hidden)


## The players the meeting names (each a link to his card).
static func meeting_names(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "MeetingName_*", under, hidden)


static func meeting_name(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "MeetingName_" + id, under)


## Done on the meeting, when it is up (no tap when it is not: returns "").
static func close_meeting(t: SceneTree, under: Node = null) -> String:
	if S.find(t, "MeetingDone", under) == null:
		return ""
	return await S.tap(t, "MeetingDone", under)


# --- The first off-season card (a new career before its first draft) ----------

static func first_offseason(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FirstOffseason", under, hidden)


static func first_offseason_start_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FirstOffseasonStart", under, hidden)


static func first_offseason_trades_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FirstOffseasonTrades", under, hidden)


## Start the draft from the first off-season card (closing the trade period
## takes a moment under a cover): waits until the card is gone.
static func start_from_first_offseason(t: SceneTree, under: Node = null) -> String:
	var why := await S.tap(t, "FirstOffseasonStart", under)
	if why != "":
		return why
	for i in range(900):
		if S.find(t, "FirstOffseason", under) == null and not S.busy(t):
			break
		await t.process_frame
	await S.settle(t)
	return "" if S.find(t, "FirstOffseason", under) == null else "the first off-season card is still up"


## Trades & Contracts from the first off-season card (route "offseason").
static func first_offseason_trades(t: SceneTree) -> String:
	var why := await S.tap(t, "FirstOffseasonTrades")
	if why != "":
		return why
	return "" if await S.at(t, "offseason") else "Trades did not open the off-season (at %s)" % S.router(t).current()


# --- The draft-room gate (DraftSpotsSheet) -------------------------------------

## The sheet (DraftSpots) and the gate inside it.
static func spots_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftSpots", under)


static func room_gate(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftRoomGate", under)


## A line on the sheet by its suffix: "Count", "Passing", "Resign", "Ties",
## "Maybe", "Retiring", "Rule" (DraftSpots<suffix>).
static func spots_line(t: SceneTree, suffix: String, under: Node = null) -> Control:
	return S.find(t, "DraftSpots" + suffix, under)


## The gate's ways out: "Delist" or "Trade" (DraftRoom<way>).
static func room_way(t: SceneTree, way: String, under: Node = null) -> Control:
	return S.find(t, "DraftRoom" + way, under)


static func spots_delist_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftSpotsDelist", under)


static func spots_start_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftSpotsStart", under)


static func spots_start(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "DraftSpotsStart", under)


# --- The trade sheet (DraftTradeSheet) -----------------------------------------

static func trade_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeSheet", under, hidden)


static func trade_sheet_close_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeSheetClose", under, hidden)


static func trade_sheet_rule(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeSheetRule", under, hidden)


static func trading_with(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradingWith", under, hidden)


static func trade_notice(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradeNotice", under)


static func close_trade(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "TradeSheetClose", under)


# --- The Combine (its button on the board, and CombineScreen) ------------------

static func combine_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineEntry", under, hidden)


static func combine_testing(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CombineTesting", under)


static func combine_screen(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineScreen", under, hidden)


## Open the Combine from the board (or the meeting's Combine button).
static func open_combine(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "CombineEntry", under)


static func open_combine_from_meeting(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "MeetingCombine", under)


## A Combine part by its name on the screen: "CombineBody", "CombineScroll",
## "CombineCount", "CombineCaveat", "CombineTest", "CombineMiddle",
## "CombineRoles", "CombineSearch", "CombineRows", "CombineNone",
## "CombineClear", "CombineMore", "CombineDay", "CombineTabs", "CombineHead",
## "CombineRoom", "CombinePager", "CombinePageInfo", "CombinePrev",
## "CombineNext", "TurnedHeads", "TurnedHeadsTitle".
static func combine_part(t: SceneTree, part: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, part, under, hidden)


static func tap_combine_part(t: SceneTree, part: String, under: Node = null) -> String:
	return await S.tap(t, part, under)


## A Combine test tab by key ("day", "sprint", "kick", "leap", "trial").
static func combine_tab(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineTab_" + key, under, hidden)


static func show_combine_tab(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "CombineTab_" + key, under)


## A role filter on a test ("RUCK", ..., "ALL").
static func combine_role(t: SceneTree, role: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineRole_" + role, under, hidden)


static func combine_column(t: SceneTree, index: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineColumn_%d" % index, under, hidden)


## A test's headline, its all-results link, and its line on the day tab.
static func combine_headline(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Headline_" + key, under, hidden)


static func combine_all_results(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AllResults_" + key, under, hidden)


static func combine_day_line(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DayLine_" + key, under, hidden)


## The players who turned heads: every link, one player's.
static func turned_heads(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "TurnedHeads_*", under)


static func turned_head(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "TurnedHeads_" + id, under)


## A test's rows: every prospect on show, one prospect's, one who missed it.
static func combine_prospects(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Prospect_*", under, hidden)


static func combine_prospect(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Prospect_" + id, under, hidden)


static func combine_missed(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Missed_" + id, under, hidden)


static func combine_missed_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Missed_*", under)


## A part of a Combine row (pass the row as `under`): "Rank", "PlayerName",
## "Result", "Standing", "TestName".
static func combine_row_part(t: SceneTree, part: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, part, under, hidden)


static func _all(t: SceneTree, pattern: String, under: Node, hidden := false) -> Array:
	return S.find_all(t, pattern, under, "Control", hidden)


## The club's guernsey marker on the clock (ClubMarker; pass the stage or
## the hung guernsey as `under`).
static func club_marker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubMarker", under, hidden)


## Every position card for one line (Position_<role>): there is one.
static func position_filter_list(t: SceneTree, role: String, under: Node = null, hidden := false) -> Array:
	return _all(t, "Position_" + role, under, hidden)


## A separate filter tab for one line (Filter_<role>): the pool has none, the
## position cards are the filters.
static func role_filter_tabs(t: SceneTree, role: String, under: Node = null, hidden := false) -> Array:
	return _all(t, "Filter_" + role, under, hidden)


## A Combine sort on the pool (CombineOpen, CombineRow): the pool has none,
## a prospect's results live on his sheet.
static func combine_open_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineOpen", under, hidden)


static func combine_sort_row(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineRow", under, hidden)


## The log's Older picks, on a PC (LogMore).
static func log_more_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LogMore", under, hidden)


## How each pick row on the order tab came to the club: a compensation line
## (CompPick), a pick from another club (ViaPick) or the club's own (OwnPick).
static func comp_pick_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "CompPick", under, hidden)


static func via_pick_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "ViaPick", under, hidden)


static func own_pick_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "OwnPick", under, hidden)


## The draft trade sheet's pick buttons: theirs (Their_pick_*) and ours
## (Mine_pick_*).
static func their_pick_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Their_pick_*", under, hidden)


static func mine_pick_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Mine_pick_*", under, hidden)


## What a pick's plate says on its button: its number tonight, or its round in a later draft.
static func pick_figure(t: SceneTree, button: Node, hidden := false) -> Label:
	return S.find(t, "Value", button, hidden) as Label


## The draft trade sheet's two pages while an offer is up: "offers" and "deal", our own.
static func trade_page(t: SceneTree, key: String, under: Node = null, hidden := false) -> Button:
	return S.find(t, "TradePage_" + key, under, hidden) as Button


## The Combine's first-visit tips and their Got it.
static func combine_intro(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineIntro", under, hidden)


static func combine_intro_ok(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CombineIntroOk", under, hidden)


## The family line on the draft card (FamilyTies), under the Ranked line.
static func detail_family_ties(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FamilyTies", under, hidden)


## The "Plays like" line on a draftee's row, by player id (PlaysLike_<id>): the
## draft boards, the Rookie and mid-season draft sheets, the scouting list.
static func plays_like_line(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlaysLike_" + id, under, hidden)


## Every "Plays like" line (Labels named PlaysLike_*).
static func plays_like_lines(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "PlaysLike_*", under, "Label", hidden)
