## The off-season (OffseasonScene, route "offseason", Trades & Contracts): its
## tabs (contracts, list, agents, trade, budget), contract talks, releases,
## free agents, the trade builder, ask around, trade requests, the list-problem
## lines and Undo, by name, in one place. See tests/screens/screen.gd. `under`
## is the screen (or a sheet on it) when a suite built it itself or wants a
## narrower search than the current scene.
##
## The trade builder here is the same builder as the draft's trade sheet
## (DraftTradeSheet): the draft wrapper's trade sheet is passed as `under`.

const S := preload("res://tests/screens/screen.gd")
const Tap := preload("res://tests/tap.gd")


# --- Tabs and the top of the screen -----------------------------------------

## A tab by key: "contracts", "list" (PC only), "agents", "trade", "budget".
static func tab(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Tab_" + key, under, hidden)


static func show_tab(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Tab_" + key, under)


static func notice(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OffseasonNotice", under, hidden)


static func head_news(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HeadNews", under)


static func challenge_rule(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ChallengeRule", under)


## The list's problems on arrival, line `index` (0 first), and the block.
static func list_problems(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ListProblem", under)


static func list_problem(t: SceneTree, index: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListProblem_%d" % index, under, hidden)


## Undo: the row ("UndoLast"), its words ("UndoLastText") and the button.
static func undo_row(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "UndoLast", under, hidden)


static func undo_text(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "UndoLastText", under, hidden)


static func undo_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "UndoAction", under, hidden)


static func undo(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "UndoAction", under)


# --- Contracts ---------------------------------------------------------------

static func out_of_contract_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OutOfContractHead", under, hidden)


static func unsigned_rule(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "UnsignedRule", under)


## Every contract row, and one player's.
static func contract_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "Contract_*", under, "Control", hidden)


static func contract_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Contract_" + id, under, hidden)


## The first Negotiate on show, or the one on the player's row (id given).
static func negotiate_button(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	return _on_row(t, "Negotiate", id, under, hidden)


## A player's Release on his contract row (or the first on show, no id).
static func release_button(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	return _on_row(t, "Release", id, under, hidden)


## Retiring players: every card, one player's, and his answer line.
static func retiring_cards(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "Retiring_*", under, "Control", hidden)


static func retiring(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Retiring_" + id, under)


static func retire_answer(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RetireAnswer", under)


## A player's name link on a contract or decide row.
static func player_name(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerName_" + id, under, hidden)


static func player_names(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "PlayerName_*", under, hidden)


## The release confirm: the sheet, the remembered line, Confirm and Cancel.
static func release_confirmation(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ReleaseConfirmation", under, hidden)


static func release_remembered(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ReleaseRemembered", under, hidden)


static func release_held(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ReleaseHeld", under)


static func confirm_release_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ConfirmRelease", under, hidden)


static func cancel_release_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CancelRelease", under, hidden)


## Release a player: his Release, then Confirm on the sheet.
static func release(t: SceneTree, id: String, under: Node = null) -> String:
	var b := release_button(t, id, under)
	if b == null:
		return "no Release on %s's row" % id
	var why: String = await Tap.tap(b)
	await S.settle(t)
	if why != "":
		return why
	return await S.tap(t, "ConfirmRelease", under)


# --- Contract talks (and free-agent talks) -----------------------------------

static func talks(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ContractTalks", under, hidden)


static func talk_player_name(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TalkPlayerName", under)


static func talk_round(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TalkRound", under)


static func talks_reply(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TalksReply", under)


static func talks_bend(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TalksBend", under)


## The chance he won't re-sign (only under 50/100 trust).
static func talks_refuse(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TalksRefuse", under, hidden)


static func refuse_odds(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RefuseOdds", under)


static func pay_cut_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PayCutNote", under)


static func salary_offer(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SalaryOffer", under)


static func salary_down_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SalaryDown", under)


static func salary_up_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SalaryUp", under)


static func make_offer_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MakeOffer", under, hidden)


static func meet_terms_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MeetTerms", under)


static func cancel_talks_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CancelTalks", under, hidden)


## Open talks with a player (first Negotiate on show when no id).
static func open_talks(t: SceneTree, id := "", under: Node = null) -> String:
	var b := negotiate_button(t, id, under)
	if b == null:
		return "no Negotiate%s" % ("" if id == "" else " on %s's row" % id)
	var why: String = await Tap.tap(b)
	await S.settle(t)
	return why


static func make_offer(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "MakeOffer", under)


static func meet_terms(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "MeetTerms", under)


static func cancel_talks(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "CancelTalks", under)


static func salary_up(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SalaryUp", under)


static func salary_down(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SalaryDown", under)


# --- Free agents (Agents tab) ------------------------------------------------

static func agent_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Agent_*", under, hidden)


static func agent_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Agent_" + id, under, hidden)


## A sort button on the agents list by key.
static func agent_sort(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "AgentSort_" + key, under)


static func free_agent_sort(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FreeAgentSort", under)


static func agents_familiarity(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AgentsFamiliarity", under, hidden)


## Talk to a free agent: the first button on show, or the one on his row.
static func free_agent_talks_button(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	var from := under
	if id != "":
		from = agent_row(t, id, under)
		if from == null:
			return null
	return S.find(t, "FreeAgentTalks", from, hidden)


static func free_agent_barred(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FreeAgentBarred", under)


static func free_agent_reason(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FreeAgentReason", under)


static func fa_pick_cost(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FaPickCost", under, hidden)


static func fa_weights(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FaWeights", under)


## Rival clubs' offers for a free agent: the table, and one club's row.
static func offers_table(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "OffersTable", under, hidden)


static func rival_offer(t: SceneTree, club: String, under: Node = null) -> Control:
	return S.find(t, "Offer_" + club, under)


static func rival_responses(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RivalResponses", under)


static func comp_projection(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CompProjection", under)


static func comp_received(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CompReceived", under)


static func open_free_agent_talks(t: SceneTree, id := "", under: Node = null) -> String:
	var b := free_agent_talks_button(t, id, under)
	if b == null:
		return "no FreeAgentTalks%s" % ("" if id == "" else " on %s's row" % id)
	var why: String = await Tap.tap(b)
	await S.settle(t)
	return why


# --- The trade builder (Trade tab; also the draft's trade sheet) -------------

## Which list is up: "mine" or "theirs".
static func trade_side(t: SceneTree, side: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeSide_" + side, under, hidden)


static func show_trade_side(t: SceneTree, side: String, under: Node = null) -> String:
	return await S.tap(t, "TradeSide_" + side, under)


## Our players and picks to add ("Mine_<id>", "Mine_pick_..."), and theirs.
static func mine_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "Mine_*", under, "Control", hidden)


static func mine_button(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Mine_" + id.replace(":", "_"), under)


static func their_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "Their_*", under, "Control", hidden)


static func their_button(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Their_" + id.replace(":", "_"), under)


## Add one of ours / theirs to the deal: a tap, then a few frames.
static func add_mine(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Mine_" + id.replace(":", "_"), under)


static func add_theirs(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Their_" + id.replace(":", "_"), under)


## What we give and get: every row, and one by id.
static func give_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "GiveRow_*", under, "Control", hidden)


static func give_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "GiveRow_" + id.replace(":", "_"), under, hidden)


static func get_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "GetRow_*", under, "Control", hidden)


static func get_row(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "GetRow_" + id.replace(":", "_"), under)


## A row's Remove (pass the give or get row as `under`).
static func remove_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Remove", under, hidden)


## A pick's story line under it in the builder.
static func pick_story(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "PickStory_" + id.replace(":", "_"), under)


## The other club: the Change club button, its phase line, the outlook and
## the club list (TradeClubChoice, its tiles TradeClubChoice_<code>).
static func trade_club_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeClub", under, hidden)


static func trade_club_phase(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeClubPhase", under, hidden)


static func trade_club_outlook(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradeClubOutlook", under)


static func trade_club_choice(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeClubChoice", under, hidden)


static func trade_club_tile(t: SceneTree, code: String, under: Node = null) -> Control:
	return S.find(t, "TradeClubChoice_" + code, under)


## Change club: opens the list and taps the club's tile.
static func change_trade_club(t: SceneTree, code: String, under: Node = null) -> String:
	var why := await S.tap(t, "TradeClub", under)
	if why != "":
		return why
	return await S.tap(t, "TradeClubChoice_" + code, under)


static func trade_verdict(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeVerdict", under, hidden)


static func trade_counter(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradeCounter", under)


static func trade_counter_apply_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TradeCounterApply", under)


static func trade_price(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradePrice", under, hidden)


static func trade_familiarity(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeFamiliarity", under, hidden)


static func trade_table(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TradeTable", under, hidden)


static func make_trade_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MakeTrade", under, hidden)


static func make_trade(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "MakeTrade", under)


static func apply_counter(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "TradeCounterApply", under)


# --- Ask around ----------------------------------------------------------------

static func ask_around_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AskAround", under)


static func ask_answers(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AskAnswers", under, hidden)


static func ask_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AskHead", under, hidden)


static func ask_price(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AskPrice", under, hidden)


## Every club's answer line, and one club's.
static func answers(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "Answer_*", under, "Control", hidden)


static func answer(t: SceneTree, club: String, under: Node = null) -> Control:
	return S.find(t, "Answer_" + club, under)


## "Trade with them" on the answers: every one, and one club's.
static func ask_trade_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "AskTrade_*", under, "Control", hidden)


static func ask_trade_button(t: SceneTree, club: String, under: Node = null) -> Control:
	return S.find(t, "AskTrade_" + club, under)


static func ask_around(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "AskAround", under)


static func trade_with(t: SceneTree, club: String, under: Node = null) -> String:
	return await S.tap(t, "AskTrade_" + club, under)


# --- Trade requests ------------------------------------------------------------

## The way to the requests: their tile (a phone and a low PC window), or their tab beside the
## offers under the deal (a full PC).
static func requests_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	for way in ["TradeRequests", "Waiting_requests"]:
		var b: Control = S.find(t, way, under, hidden)
		if b != null:
			return b
	return null


## Brings the requests up.
static func open_requests(t: SceneTree, under: Node = null) -> String:
	var b := requests_button(t, under)
	return "" if b == null else await S.tap(t, str(b.name), under)


static func request_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Request_*", under)


static func request_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Request_" + id, under, hidden)


## "Request a trade" (the first on show, or the one on his request row).
static func request_trade_button(t: SceneTree, id := "", under: Node = null, hidden := false) -> Control:
	var from := under
	if id != "":
		from = request_row(t, id, under)
		if from == null:
			return null
	return S.find(t, "RequestTrade", from, hidden)


# --- Our list (decide what to do with each player) ---------------------------

static func whole_list(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WholeList", under)


static func list_names(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "ListName_*", under, "Control", hidden)


static func list_name(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "ListName_" + id, under)


## Decide buttons on the list: every one, and one player's.
static func decide_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Decide_*", under)


static func decide_button(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Decide_" + id, under, hidden)


static func decide(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Decide_" + id, under)


## The decide card and its parts.
static func decide_card(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DecideCard", under, hidden)


static func decide_ratings(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DecideRatings", under, hidden)


static func decide_form(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DecideForm", under)


static func decide_development(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DecideDevelopment", under)


static func decide_list(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DecideList", under)


## A rating cell on the decide card by key.
static func rating(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Rating_" + key, under)


# --- Budget ----------------------------------------------------------------------

## A row of our money: "wages", "dials", "tax" or "left" (DepartmentMoney.PARTS).
static func budget_part(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	var row := S.find(t, "Budget_part_" + key, under, hidden)
	return null if row == null else row.find_child("Figure", true, false) as Control


static func budget_fine(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BudgetFine", under)


## An area's card, what it does at each step, and Lower / Raise.
static func budget_card(t: SceneTree, area: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Budget_" + area, under, hidden)


## The labels that hold what an area does at `step`: "Down" (a step lower), "Now" or "Up", a fact
## each, in the card's order.
static func budget_values(t: SceneTree, area: String, step: String, under: Node = null, hidden := false) -> Array:
	var facts := S.find(t, "BudgetFacts_" + area, under, hidden)
	var out := []
	for fact: Node in ([] if facts == null else facts.get_children()):
		var cell := fact.find_child(step, true, false)
		if cell != null:
			out.append(cell.find_child("Value", true, false))
	return out


## Those facts in words, "what it is: its value", a line each.
static func budget_says(t: SceneTree, area: String, step: String, under: Node = null, hidden := false) -> String:
	var facts := S.find(t, "BudgetFacts_" + area, under, hidden)
	var out := PackedStringArray()
	for fact: Node in ([] if facts == null else facts.get_children()):
		var cell := fact.find_child(step, true, false)
		if cell != null:
			out.append("%s: %s" % [(fact.find_child("What", true, false) as Label).text, (cell.find_child("Value", true, false) as Label).text])
	return "\n".join(out)


## Opens every club's money from its row (a phone and a low PC window; a full PC shows it beside).
static func open_every_club(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "OpenEveryClub", under)


static func budget_lower_button(t: SceneTree, area: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BudgetLower_" + area, under, hidden)


static func budget_raise_button(t: SceneTree, area: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BudgetRaise_" + area, under, hidden)


static func raise_budget(t: SceneTree, area: String, under: Node = null) -> String:
	return await S.tap(t, "BudgetRaise_" + area, under)


static func lower_budget(t: SceneTree, area: String, under: Node = null) -> String:
	return await S.tap(t, "BudgetLower_" + area, under)


# --- Helpers ---------------------------------------------------------------------

## The control called `name` on the player's contract row (id given), else
## the first on show. No row, no control.
static func _on_row(t: SceneTree, name: String, id: String, under: Node, hidden := false) -> Control:
	if id == "":
		return S.find(t, name, under, hidden)
	var row := contract_row(t, id, under)
	return S.find(t, name, row, hidden) if row != null else null


static func _all(t: SceneTree, pattern: String, under: Node, hidden := false) -> Array:
	return S.find_all(t, pattern, under, "Control", hidden)


## Every word on a row of the trade desk's lists, in reading order, a space between parts.
static func asset_words(row: Control) -> String:
	var out := PackedStringArray()
	for l in [] if row == null else row.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return " ".join(out)
