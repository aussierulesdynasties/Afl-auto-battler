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

static func back_to_menu_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BackToMenu", under)


static func subtitle(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftSubtitle", under)


static func stage(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftStage", under)


static func guernsey(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftGuernsey", under)


static func status(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftStatus", under)


static func salary_cap(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SalaryCap", under)


static func clock_round(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClockRound", under)


static func on_the_clock(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "OnTheClock", under)


## The challenge's rule line (a challenge career).
static func challenge_rule(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ChallengeRule", under)


static func workspace(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftWorkspace", under)


static func side(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftSide", under)


static func side_shape(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SideShape", under)


static func live_board(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LiveBoard", under)


static func activity(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftActivity", under)


static func familiarity(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftFamiliarity", under)


static func list_spots(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftListSpots", under)


## A tab by key ("pool", "picks", "squad", "order"), and a side-pane tab (PC).
static func tab(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Tab_" + key, under)


static func side_tab(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "SideTab_" + key, under)


static func show_tab(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Tab_" + key, under)


static func show_side_tab(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "SideTab_" + key, under)


## Back to the menu from the board's header.
static func back_to_menu(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "BackToMenu", under)


# --- The pool: search, sort, filters, rows -------------------------------------

static func pool(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftPool", under)


static func search(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerSearch", under)


static func sort_picker(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SortPlayers", under)


static func position_filters(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PositionFilters", under)


## A position filter by role ("MID", "FWD", ...), every one, and All.
static func position_filter(t: SceneTree, role: String, under: Node = null) -> Control:
	return S.find(t, "Position_" + role, under)


static func position_filter_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Position_*", under)


static func all_filter(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Filter_ALL", under)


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
static func player_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Player_*", under)


static func player_row(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Player_" + id, under)


## A prospect's inspect (open his card) and pick buttons; every one on show.
static func inspect_button(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Inspect_" + id, under)


static func inspect_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Inspect_*", under)


static func pick_button(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Pick_" + id, under)


static func pick_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Pick_*", under)


## His kind line ("Key forward, tall") and own-prospect line on the row.
static func kind_line(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Kind_" + id, under)


static func kind_lines(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Kind_*", under)


static func own_line(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Own_" + id, under)


## Draft-fit marks on the rows: every one, one prospect's for an archetype.
static func fit_marks(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Fit_*", under)


static func fit_mark(t: SceneTree, id: String, arch: String, under: Node = null) -> Control:
	return S.find(t, "Fit_%s_%s" % [id, arch], under)


static func more_players(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MorePlayers", under)


## The pool's pager (PC): the strip, Next, Previous, and the scroll.
static func pool_pager(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PoolPager", under)


static func pool_next(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PoolNext", under)


static func pool_prev(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PoolPrev", under)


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


static func card_kind(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CardKind", under)


static func card_facts(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CardFacts", under)


static func card_actions(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CardActions", under)


static func card_fit(t: SceneTree, arch: String, under: Node = null) -> Control:
	return S.find(t, "CardFit_" + arch, under)


## The card's "his sheet" link (PC).
static func his_sheet_link(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HisSheet", under)


# --- The player card (PlayerDetail) --------------------------------------------

static func detail(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerDetail", under)


static func detail_name(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailName", under)


static func detail_type(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailType", under)


static func detail_status(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailStatus", under)


static func detail_ovr(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailOVR", under)


static func detail_pot(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailPOT", under)


static func detail_all_ratings(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailAllRatings", under)


static func detail_attributes(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailAttributes", under)


static func detail_attributes_read(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailAttributesRead", under)


static func detail_production(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailProduction", under)


static func detail_plays_like(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailPlaysLike", under)


static func detail_international(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailInternational", under)


static func detail_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailNote", under)


## Why the card's Draft button is held (not your turn, list full...).
static func detail_blocked(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailBlocked", under)


static func detail_fit(t: SceneTree, arch: String, under: Node = null) -> Control:
	return S.find(t, "DetailFit_" + arch, under)


static func detail_fits(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "DetailFit_*", under)


## A trait line on the card by key.
static func detail_trait(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Trait_" + key, under)


## The card's Combine read: its heading, note, the tested lines (Tested_<key>,
## or Tested_none) and the four scouting reads (Combine_<label>).
static func combine_heading(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CombineHeading", under)


static func combine_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CombineNote", under)


static func tested_lines(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Tested_*", under)


static func tested_line(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Tested_" + key, under)


static func combine_reads(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Combine_*", under)


## "Seen in the pre-season" on the card (an own prospect).
static func seen_preseason(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeenPreSeason", under)


static func detail_draft_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailDraft", under)


static func detail_close_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DetailClose", under)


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


static func start_season_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StartSeason", under)


static func pick_for_me_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PickForMe", under)


static func pass_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PassPick", under)


static func trade_picks_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradePicks", under)


static func upcoming_picks(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "UpcomingPicks", under)


static func upcoming_why(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "UpcomingWhy", under)


static func your_next_pick(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "YourNextPick", under)


static func your_picks_passed(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "YourPicksPassed", under)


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
static func history_pick(t: SceneTree, no: int, under: Node = null) -> Control:
	return S.find(t, "HistoryPick_%d" % no, under)


static func history_picks(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "HistoryPick_*", under)


static func history_inspect(t: SceneTree, no: int, under: Node = null) -> Control:
	return S.find(t, "HistoryInspect_%d" % no, under)


static func history_pass(t: SceneTree, no: int, under: Node = null) -> Control:
	return S.find(t, "HistoryPass_%d" % no, under)


static func history_pass_why(t: SceneTree, no: int, under: Node = null) -> Control:
	return S.find(t, "HistoryPassWhy_%d" % no, under)


static func history_trades(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "HistoryTrade_*", under)


static func earlier_picks(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "EarlierPicks", under)


static func latest_picks(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LatestPicks", under)


static func all_picks_link(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AllPicks", under)


## Recent picks on the board: the block, every pick and trade row, the none line.
static func recent_picks(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RecentPicks", under)


static func recent_pick_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "RecentPick_*", under)


static func recent_pick(t: SceneTree, no: int, under: Node = null) -> Control:
	return S.find(t, "RecentPick_%d" % no, under)


static func recent_trade_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "RecentTrade_*", under)


static func recent_none(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RecentNone", under)


## Why a rival took who he took.
static func rival_why(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalWhy", under)


static func rival_why_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalWhyLine", under)


## My picks: the block, pick `index` (1 first) and its story.
static func my_picks(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MyPicks", under)


static func my_pick(t: SceneTree, index: int, under: Node = null) -> Control:
	return S.find(t, "MyPick_%d" % index, under)


static func my_pick_story(t: SceneTree, index: int, under: Node = null) -> Control:
	return S.find(t, "MyPickStory_%d" % index, under)


static func my_pick_stories(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "MyPickStory_*", under)


## The order: the block, a pick's outlook, and how a pick was got.
static func order(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftOrder", under)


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


static func picked_name(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "PickedName_" + id, under)


static func release_button(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Release_" + id, under)


static func release_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Release_*", under)


static func release(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Release_" + id, under)


## The list is stuck (can't finish): the fix button and its why.
static func fix_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftFix", under)


static func stuck_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftStuck", under)


# --- Draft night (the beat over the board) -------------------------------------

static func night_stage(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftNightStage", under)


static func night_stage_leaving(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftNightStageLeaving", under)


static func night_vignette(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftNightVignette", under)


## The beat's lines: "Name", "Pick", "From", "Recruiter" (BeatName ...).
static func beat(t: SceneTree, part: String, under: Node = null) -> Control:
	return S.find(t, "Beat" + part, under)


# --- The pre-draft meeting -----------------------------------------------------

static func meeting(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DraftMeeting", under)


static func meeting_done_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MeetingDone", under)


static func meeting_combine_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MeetingCombine", under)


## The players the meeting names (each a link to his card).
static func meeting_names(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "MeetingName_*", under)


static func meeting_name(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "MeetingName_" + id, under)


## Done on the meeting, when it is up (no tap when it is not: returns "").
static func close_meeting(t: SceneTree, under: Node = null) -> String:
	if S.find(t, "MeetingDone", under) == null:
		return ""
	return await S.tap(t, "MeetingDone", under)


# --- The first off-season card (a new career before its first draft) ----------

static func first_offseason(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FirstOffseason", under)


static func first_offseason_start_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FirstOffseasonStart", under)


static func first_offseason_trades_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FirstOffseasonTrades", under)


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

static func trade_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradeSheet", under)


static func trade_sheet_close_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradeSheetClose", under)


static func trade_sheet_rule(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradeSheetRule", under)


static func trading_with(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradingWith", under)


static func trade_notice(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradeNotice", under)


static func close_trade(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "TradeSheetClose", under)


# --- The Combine (its button on the board, and CombineScreen) ------------------

static func combine_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CombineEntry", under)


static func combine_testing(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CombineTesting", under)


static func combine_screen(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CombineScreen", under)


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
static func combine_part(t: SceneTree, part: String, under: Node = null) -> Control:
	return S.find(t, part, under)


static func tap_combine_part(t: SceneTree, part: String, under: Node = null) -> String:
	return await S.tap(t, part, under)


## A Combine test tab by key ("day", "sprint", "kick", "leap", "trial").
static func combine_tab(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "CombineTab_" + key, under)


static func show_combine_tab(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "CombineTab_" + key, under)


## A role filter on a test ("RUCK", ..., "ALL").
static func combine_role(t: SceneTree, role: String, under: Node = null) -> Control:
	return S.find(t, "CombineRole_" + role, under)


static func combine_column(t: SceneTree, index: int, under: Node = null) -> Control:
	return S.find(t, "CombineColumn_%d" % index, under)


## A test's headline, its all-results link, and its line on the day tab.
static func combine_headline(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Headline_" + key, under)


static func combine_all_results(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "AllResults_" + key, under)


static func combine_day_line(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "DayLine_" + key, under)


## The players who turned heads: every link, one player's.
static func turned_heads(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "TurnedHeads_*", under)


static func turned_head(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "TurnedHeads_" + id, under)


## A test's rows: every prospect on show, one prospect's, one who missed it.
static func combine_prospects(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Prospect_*", under)


static func combine_prospect(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Prospect_" + id, under)


static func combine_missed(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Missed_" + id, under)


static func combine_missed_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Missed_*", under)


## A part of a Combine row (pass the row as `under`): "Rank", "PlayerName",
## "Result", "Standing", "TestName".
static func combine_row_part(t: SceneTree, part: String, under: Node = null) -> Control:
	return S.find(t, part, under)


static func _all(t: SceneTree, pattern: String, under: Node) -> Array:
	return S.find_all(t, pattern, under)
