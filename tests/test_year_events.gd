extends RefCounted
const Ovr := preload("res://tests/ovr.gd")
## The league's real year events, 1990 to 2026 (Legacy L10, TODO row 142):
## the data is whole, its cards are valid story cards, a 1990 campaign fires a
## sample across the decades in their real seasons with their real penalties,
## and with Controversies off none of the controversies fires.
## Run through tests/run_year_events_tests.gd.

var failures: Array[String] = []
var checks := 0

const SUITE_SEED := 1990
## The sample: one season per decade, with what each must fire.
const SAMPLE := {
	1990: ["vfl_becomes_afl", "port_secret_deal"],
	1996: ["essendon_90s_breach"],
	2002: ["brown_paper_bags"],
	2013: ["supplements_saga", "tanking_inquiry"],
	2014: ["swans_trade_ban"],
	2020: ["hub_season"],
}


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures.append(label)
		print("  FAIL: ", label)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run() -> void:
	_t("_test_data_whole")
	_t("_test_cards_valid")
	_t("_test_fine_cut")
	_t("_test_fitzroy_stays_telling")
	_t("_test_era_copy")
	_t("_test_campaign_fires_across_decades")
	_t("_test_week_fires_in_its_season")
	_t("_test_switch_off_fires_no_controversy")
	_t("_test_forfeited_pick_skipped")
	_t("_test_save_keeps_state")
	_t("_test_supplements_switch_apart")
	_t("_test_supplements_bans_land_and_lift")
	_t("_test_supplements_switch_saved")
	_t("_test_supplements_rival_tops_up")
	GameDB.reload()
	print(Ran.line("Year events", self))


# ---------------------------------------------------------------------------
func _test_data_whole() -> void:
	var all := YearEvents.all()
	_check(all.size() >= 60, "The year events load (%d)" % all.size())
	var codes := {"FIT": true}
	for c in GameDB.club_order:
		codes[c] = true
	var ids := {}
	var bad := []
	for e in all:
		var id := str(e.get("id", ""))
		if id == "" or ids.has(id):
			bad.append("id " + id)
		ids[id] = true
		var y := int(e.get("season", 0))
		if y < 1990 or y > 2026 or str(e.get("headline", "")) == "" or (e.get("beats", []) as Array).is_empty():
			bad.append(id)
		if (e.get("rows", []) as Array).is_empty():
			bad.append(id + " rows")
		var clubs = e.get("clubs", [])
		if str(clubs) != "all":
			for c in clubs:
				if not codes.has(str(c)):
					bad.append("%s club %s" % [id, str(c)])
		for p in e.get("penalties", []):
			if not bool(e.get("controversy", false)):
				bad.append(id + " penalty without controversy")
			if not ["fine", "lose_pick", "finals_ban", "trade_ban", "record_list", "season_ban", "top_up"].has(str(p.get("op", ""))):
				bad.append(id + " op")
	_check(bad.is_empty(), "Every event has an id, a season 1990-2026, a headline, beats, its research rows and real clubs (%s)" % str(bad))


func _test_cards_valid() -> void:
	var cards := YearEvents.cards()
	_check(cards.size() >= 40, "The events carry their cards (%d)" % cards.size())
	var errs := StoryDeck.validate(cards)
	_check(errs.is_empty(), "Every year card is a valid story card (%s)" % str(errs.slice(0, 5)))
	var bare := []
	for t in cards:
		for o in t.get("options", []):
			if (o.get("effects", []) as Array).is_empty():
				bare.append(str(t["id"]))
	_check(bare.is_empty(), "Every option of every year card does something (%s)" % str(bare))
	# Bug bash 4 (R6-R8): each event's choices follow its own story, so no
	# two events share a choice, a result or a reason line.
	var owner := {}
	var shared := []
	for e in YearEvents.all():
		var card = e.get("card", {})
		if not (card is Dictionary):
			continue
		for c in card.get("choices", []):
			var lines := [str(c.get("label", "")), str(c.get("result", ""))]
			for x in c.get("effects", []):
				lines.append(str(x.get("why", "")))
			for t in lines:
				if t == "":
					continue
				if owner.has(t) and owner[t] != e["id"]:
					shared.append("%s / %s: %s" % [owner[t], e["id"], t])
				owner[t] = e["id"]
	_check(shared.is_empty(), "No two year events share a choice line (%s)" % str(shared.slice(0, 5)))
	var tank := _card_choice("tanking_inquiry", "close")
	_check(str(tank.get("result", "")).contains("no tanking") and not str(_card_choice("tanking_inquiry", "own").get("label", "")).to_lower().contains("tank"),
			"The tanking card follows the finding: the club was cleared, its officials were fined")
	_check(str(_card_choice("swans_trade_ban", "own").get("label", "")).contains("ban"), "The Swans' card is about the league's ban")


## Bug bash 4: era copy follows the season (L6, L9-L12).
func _test_era_copy() -> void:
	_check(Awards.golden_fist_name(2015) == "Golden Fist" and Awards.golden_fist_name(2020) == Awards.GOLDEN_FIST
			and Awards.golden_fist_name(2030) == Awards.GOLDEN_FIST, "The Golden Fist takes Danny Frawley's name from 2020")
	_check(not EraRules.on("rising_star", 1992) and EraRules.on("rising_star", 1993) and EraRules.on("rising_star", 2030),
			"The Rising Star is first presented in 1993")
	_check(TribunalFines.body(2004) == "the Tribunal" and TribunalFines.body(2005) == "the MRO" and TribunalFines.body(2030) == "the MRO",
			"Fines come from the Tribunal before 2005 and the MRO from 2005")
	var f1995 := TribunalFines.next_amount({}, 1995)
	_check(f1995 > 0 and f1995 < 1000 and TribunalFines.next_amount({}, 2026) == 1000,
			"A 1995 fine is in 1995 money ($%d), today's is $1,000" % f1995)
	_check(ClubBudget.money_m(10.0, 1995) != "$10.0m" and ClubBudget.money_m(10.0, 2030) == "$10.0m",
			"Budget lines read in the season's money (%s)" % ClubBudget.money_m(10.0, 1995))
	var y := EraRules.year
	var ahead := EraRules.list_ahead
	EraRules.list_ahead = false
	EraRules.year = 1995
	var before := RookieList.together_words(" (", ")")
	EraRules.year = 2000
	var after := RookieList.together_words(" (", ")")
	EraRules.year = y
	EraRules.list_ahead = ahead
	_check(before == "" and after.contains("Category A"), "No rookies in the list limit's words before 1997")


## Bug bash 4 (L7): with Fitzroy playing on there are no merged Lions in 1997.
func _test_fitzroy_stays_telling() -> void:
	var e := {}
	for x in YearEvents.all():
		if str(x.get("id", "")) == "port_and_lions_enter":
			e = x
	var was = GameState.legacy
	GameState.legacy = {"fitzroy": "merged"}
	var merged := YearEvents.as_played(GameState, e)
	GameState.legacy = {"fitzroy": "stays"}
	var stays := YearEvents.as_played(GameState, e)
	GameState.legacy = was
	_check(str(merged["beats"]).contains("Lions") and (merged["clubs"] as Array).has("BRL"), "Merged: the Lions begin in 1997")
	_check(not str(stays["beats"]).contains("Lions") and not str(stays["headline"]).contains("Lions")
			and stays["clubs"] == ["PAD"], "Fitzroy play on: 1997's news is Port Adelaide's alone (%s)" % str(stays["headline"]))


func _card_choice(id: String, key: String) -> Dictionary:
	for e in YearEvents.all():
		if str(e.get("id", "")) == id:
			for c in (e.get("card", {}) as Dictionary).get("choices", []):
				if str(c.get("key", "")) == key:
					return c
	return {}


func _test_fine_cut() -> void:
	# Carlton's $930k in 2002 against a $3.0m-odd cap is about a third of the
	# board's budget; Essendon's $85k in 2003 is the smallest cut.
	var big := YearEvents.fine_cut_m(930000, 2002)
	var small := YearEvents.fine_cut_m(85000, 2003)
	_check(big > 1.0 and big <= YearEvents.CUT_MAX_M, "A large fine bites hard (%.1f)" % big)
	_check(small >= YearEvents.CUT_MIN_M and small < big, "A small fine bites a little (%.1f)" % small)
	_check(YearEvents.fine_cut_m(9000000, 2013) == YearEvents.CUT_MAX_M, "A fine near the whole cap is held at the most a cut can be")


## A 1990 career at Essendon, moved season by season through the sample.
func _start_1990(club: String, controversies: bool, supplements = null) -> void:
	GameState.set_setting("controversies", controversies)
	GameState.set_setting("supplements", controversies if supplements == null else bool(supplements))
	GameState.reset("1990")
	GameState.career_seed = SUITE_SEED
	GameState.replay_seed = SUITE_SEED
	GameState.start_season(club, GameDB.club_list(club))


## Jump the career to `year`, the regular season done, and run the week's events.
func _jump(year: int) -> Array:
	GameState.season_year = year
	GameState.season.round_index = GameState.season.fixture.size()
	return YearEvents.week(GameState)


func _fired() -> Array:
	return (YearEvents.state(GameState)["done"] as Array)


func _news_has(id: String) -> bool:
	for n in GameState.news:
		if str((n as Dictionary).get("year_event", "")) == id:
			return true
	return false


func _test_campaign_fires_across_decades() -> void:
	_start_1990("ESS", true)
	_check(GameDB.dataset_id == "1990" and GameState.season_year == 1990 and GameState.controversies,
			"A 1990 career with Controversies on")
	var cards_by_year := {}
	for year in SAMPLE:
		cards_by_year[year] = _jump(year)
		for id in SAMPLE[year]:
			_check(_fired().has(id) and _news_has(id), "%d: %s fires and makes the news" % [year, id])
	# Nothing fires out of its season.
	var wrong := []
	for e in YearEvents.all():
		if _fired().has(str(e["id"])) and not SAMPLE.has(int(e["season"])):
			wrong.append(str(e["id"]))
	_check(wrong.is_empty(), "No event fires outside its season (%s)" % str(wrong))
	# Essendon's own controversies come with a card; Carlton's do not.
	var ids_1996 := (cards_by_year[1996] as Array).map(func(c): return str(c.get("year_event", "")))
	var ids_2002 := (cards_by_year[2002] as Array).map(func(c): return str(c.get("year_event", "")))
	_check(ids_1996.has("essendon_90s_breach") and not ids_2002.has("brown_paper_bags"),
			"Your club's event is your call; another club's is news (%s %s)" % [str(ids_1996), str(ids_2002)])
	# The penalties.
	_check(GameState.pick_owner_of(1996, 1, "ESS") == YearEvents.FORFEIT and GameState.pick_owner_of(1996, 2, "ESS") == YearEvents.FORFEIT,
			"Essendon lose their 1996 first and second-round picks")
	_check(GameState.pick_owner_of(2002, 1, "CAR") == YearEvents.FORFEIT and GameState.pick_owner_of(2003, 2, "CAR") == YearEvents.FORFEIT,
			"Carlton lose their first and second-round picks in 2002 and 2003")
	_check(YearEvents.budget_cut_m(GameState, 1997) > 0.0 and YearEvents.budget_cut_m(GameState, 2003) == 0.0,
			"Essendon's 1996 fine cuts its 1997 football budget; Carlton's fine is not yours to pay")
	var cut_2014 := YearEvents.fine_cut_m(2000000, 2013)
	_check(cut_2014 > 1.5 and is_equal_approx(YearEvents.budget_cut_m(GameState, 2014), cut_2014),
			"Essendon's $2m fine in 2013 takes %.1f from 2014's budget" % cut_2014)
	GameState.season_year = 2014
	_check(YearEvents.trade_banned(GameState, "SYD") and not YearEvents.trade_banned(GameState, "ESS"),
			"Sydney are barred from trading players in")
	GameState.season_year = 2016
	_check(not YearEvents.trade_banned(GameState, "SYD"), "Sydney's trade ban ends after 2015")
	# The finals ban: Essendon miss 2013's finals whatever their ladder spot.
	GameState.season_year = 2013
	_check(YearEvents.finals_banned(GameState) == ["ESS"], "Essendon are out of 2013's finals")
	GameState.season.start_finals(YearEvents.finals_banned(GameState))
	var top: Array = GameState.season.finals["top"]
	_check(not top.has("ESS") and top.size() == GameState.season.finalists(),
			"The finals go on without Essendon, the next side in (%s)" % str(top))
	# The budget the coach sees: next season's is cut, and an allocation that
	# no longer fits steps down.
	GameState.season_year = 2014
	GameState.season.round_index = 0   # departments only move until Round 1
	GameState._ensure_department_budget()
	_check(ClubMoney.limit_for(GameState, "ESS", 2014) == ClubMoney.limit_for(GameState, "ESS", 2015) - int(round(cut_2014 * 1000000.0))
			and ClubBudget.total_m(GameState.department_budget) <= GameState.department_room_m() + 0.001,
			"2014's football budget is cut and the departments fit it (%.1f of %.1f)" % [
			ClubBudget.total_m(GameState.department_budget), GameState.department_room_m()])
	# Each event fires once.
	var before := _fired().size()
	_jump(2013)
	_check(_fired().size() == before, "An event fires once")


## The real path: a 1990 week's events come out of the weekly event, at the
## front of the week.
func _test_week_fires_in_its_season() -> void:
	# The season's opening week runs the week's events (_open_board_season).
	_start_1990("BRL", true)
	_check(_fired().has("bears_owner_collapse") and _fired().has("vfl_becomes_afl") and not _fired().has("save_our_skins"),
			"Round 1, 1990: the Bears' owner and the AFL's new name fire; Richmond's round-14 appeal waits (%s)" % str(_fired()))
	var first: Dictionary = GameState.week_events[0] if not GameState.week_events.is_empty() else {}
	_check(str(first.get("year_event", "")) == "bears_owner_collapse", "The Bears' card leads the week (%s)" % str(first.get("id", "")))
	GameState.season.round_index = 14
	GameState._next_week_event()
	_check(_fired().has("save_our_skins") and _news_has("save_our_skins"), "Round 15, 1990: Richmond's appeal is in the news")


func _test_switch_off_fires_no_controversy() -> void:
	_start_1990("ESS", false)
	_check(not GameState.controversies, "A 1990 career with Controversies off")
	var years := {}
	for e in YearEvents.all():
		years[int(e["season"])] = true
	var ys := years.keys()
	ys.sort()
	for y in ys:
		_jump(y)
	var bad := []
	var fired := 0
	for e in YearEvents.all():
		if _fired().has(str(e["id"])):
			fired += 1
			if bool(e.get("controversy", false)):
				bad.append(str(e["id"]))
	_check(bad.is_empty() and fired > 20, "With Controversies off no controversy fires, the rest do (%d fired; %s)" % [fired, str(bad)])
	_check(GameState.pick_owner_of(1996, 1, "ESS") == "ESS" and YearEvents.finals_banned(GameState).is_empty()
			and YearEvents.budget_cut_m(GameState, 2014) == 0.0, "No penalty lands")
	GameState.set_setting("controversies", true)


func _test_forfeited_pick_skipped() -> void:
	var pool := []
	for i in range(6):
		pool.append(Ovr.to({"id": "p%d" % i}, 60 - i))
	var d := Draft.build_intake(pool, ["CAR", "ESS", "GEE"], ["CAR", "ESS", "GEE"], SUITE_SEED, {}, {})
	d.set_pick_owners({"1:CAR": YearEvents.FORFEIT, "2:CAR": YearEvents.FORFEIT})
	_check(d.pick_sequence.size() == 4 and not d.pick_sequence.has("CAR") and not d.pick_sequence.has(YearEvents.FORFEIT),
			"The draft skips a forfeited pick (%s)" % str(d.pick_sequence))


func _test_save_keeps_state() -> void:
	_start_1990("ESS", true)
	_jump(1996)
	var was: Dictionary = GameState.year_events.duplicate(true)
	var state: Dictionary = GameState._save_state()
	_check(GameState._restore_career(state.duplicate(true)) and GameState.year_events == was and GameState.controversies,
			"A save keeps the fired events, the penalties and the switch")
	state.erase("controversies")
	state.erase("year_events")
	_check(GameState._restore_career(state.duplicate(true)) and GameState.controversies and GameState.year_events.is_empty(),
			"An older save loads with Controversies on and nothing fired")


# ---------------------------------------------------------------------------
# The supplements saga's own switch (director, 2026-11-13).

## Is this year event the supplements saga's?
func _supplements(id: String) -> bool:
	return id in ["supplements_saga", "supplements_bans"]


func _test_supplements_switch_apart() -> void:
	# Controversies on, the saga off: the other 2013 scandal fires, the saga never does.
	_start_1990("ESS", true, false)
	_check(GameState.controversies and not GameState.supplements, "A career with Controversies on and the saga off")
	_jump(2013)
	_jump(2016)
	_check(_fired().has("tanking_inquiry") and not _fired().has("supplements_saga") and not _fired().has("supplements_bans"),
			"Saga off: no saga, no bans; the tanking inquiry still fires (%s)" % str(_fired()))
	_check(GameState.pick_owner_of(2013, 1, "ESS") == "ESS" and YearEvents.finals_banned(GameState).is_empty(),
			"Saga off: Essendon keep their picks and their finals")
	var banned := 0
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			if YearEvents.is_banned(p):
				banned += 1
	_check(banned == 0, "Saga off: nobody is banned (%d)" % banned)
	# Controversies off, the saga on: only the saga fires.
	_start_1990("ESS", false, true)
	_jump(2013)
	_jump(2016)
	_check(_fired().has("supplements_saga") and _fired().has("supplements_bans") and not _fired().has("tanking_inquiry"),
			"Controversies off does not switch the saga off (%s)" % str(_fired()))
	GameState.set_setting("controversies", true)
	GameState.set_setting("supplements", true)


## Give a listed player a banned player's surname and birthday.
func _as(p: Dictionary, first: String, last: String, dob: String) -> Dictionary:
	p["first"] = first
	p["last"] = last
	p["dob"] = dob
	return p


func _move(p: Dictionary, from: String, to: String) -> void:
	(GameState.season.lists[from] as Array).erase(p)
	p["club"] = to
	(GameState.season.lists[to] as Array).append(p)


func _test_supplements_bans_land_and_lift() -> void:
	_start_1990("ESS", true, true)
	var ess: Array = GameState.season.lists["ESS"]
	var watson := _as(ess[0], "Jobe", "Watson", "1985-02-08")
	var hurley := _as(ess[1], "Michael", "Hurley", "1990-06-01")
	var carlisle := _as(ess[2], "Jake", "Carlisle", "1991-10-01")
	# Melksham is at Melbourne when the saga breaks: this save never had him at Essendon.
	var melksham := _as(GameState.season.lists["MEL"][0], "Jake", "Melksham", "1991-08-29")
	_jump(2013)
	_check(_fired().has("supplements_saga"), "2013: the saga breaks")
	# The save trades Carlisle to St Kilda before the bans.
	_move(carlisle, "ESS", "STK")
	var list_before: int = (GameState.season.lists["ESS"] as Array).size()
	GameState.season_year = 2016
	var want := mini(2, MidseasonDraft.pool(GameState).size())
	_jump(2016)
	_check(_fired().has("supplements_bans") and _news_has("supplements_bans"), "2016: the bans fire and make the news")
	_check(YearEvents.is_banned(watson) and YearEvents.is_banned(hurley), "Essendon's banned players are banned for 2016")
	_check(YearEvents.is_banned(carlisle) and str(carlisle["club"]) == "STK",
			"A banned player the save traded away is still banned at his new club")
	_check(not YearEvents.is_banned(melksham), "A player who was never at Essendon in this save is not banned")
	_check(not Ratings.available(watson) and not Backing.fit(watson), "A banned player cannot play")
	var side := Ratings.select_side(GameState.season.lists["ESS"])
	var ids := []
	for slot in side.values():
		if slot is Array:
			for q in slot:
				ids.append(str(q["id"]) if q is Dictionary else str(q))
	_check(not ids.has(str(watson["id"])) and not ids.has(str(hurley["id"])),
			"Essendon's side is picked without its banned players")
	# You coach Essendon: you pick the top-ups yourself (director, 2026-11-13: "You pick them").
	var t := YearEvents.top_up_pending(GameState)
	_check(int(t.get("most", 0)) == 2 and int(t.get("left", 0)) == 2 and YearEvents.top_up_waiting(GameState)
			and (GameState.season.lists["ESS"] as Array).size() == list_before,
			"Coaching Essendon, the two top-up spots wait for you to pick (%s)" % str(t))
	var first: Dictionary = MidseasonDraft.pool(GameState)[0]
	_check(YearEvents.sign_top_up(GameState, str(first["id"])) and str(first["club"]) == "ESS"
			and int(first.get("top_up", 0)) == 2016 and int(first.get("contract_years", 0)) == 1
			and (GameState.season.lists["ESS"] as Array).size() == list_before + 1,
			"You sign a top-up player, for this season only")
	_check(int(YearEvents.top_up_pending(GameState).get("left", 0)) == 1, "One spot left")
	# Round 1 is played without the second pick: the spot passes.
	YearEvents.settle_top_up(GameState)
	_check(YearEvents.top_up_pending(GameState).is_empty() and not YearEvents.top_up_waiting(GameState)
			and (GameState.season.lists["ESS"] as Array).size() == list_before + 1,
			"The spot you left passes when the next round is played")
	_check(GameState.news.any(func(n): return "sign 1 top-up player for 2016" in str(n.get("text", ""))),
			"The news names your top-up player")
	_check(want > 0, "Someone is left to sign (%d)" % want)
	# 2017: back.
	GameState.season_year = 2017
	GameState.season.round_index = 0
	YearEvents.week(GameState)
	_check(not YearEvents.is_banned(watson) and not YearEvents.is_banned(carlisle) and Ratings.available(watson),
			"2017: the banned players are back")
	_check((YearEvents.state(GameState)["season_bans"] as Dictionary).is_empty(), "The bans are cleared once lifted")


func _test_supplements_switch_saved() -> void:
	_start_1990("ESS", true, false)
	var state: Dictionary = GameState._save_state()
	_check(GameState._restore_career(state.duplicate(true)) and GameState.controversies and not GameState.supplements,
			"A save keeps the saga switch apart from Controversies")
	state.erase("supplements")
	state["controversies"] = false
	_check(GameState._restore_career(state.duplicate(true)) and not GameState.supplements,
			"An older save has the saga under Controversies")
	GameState.set_setting("supplements", true)


## A rival Essendon signs its own top-ups, the best left, one for each banned.
func _test_supplements_rival_tops_up() -> void:
	_start_1990("MEL", true, true)
	var ess: Array = GameState.season.lists["ESS"]
	_as(ess[0], "Jobe", "Watson", "1985-02-08")
	_as(ess[1], "Michael", "Hurley", "1990-06-01")
	_jump(2013)
	var list_before: int = ess.size()
	GameState.season_year = 2016
	var want := mini(2, MidseasonDraft.pool(GameState).size())
	_jump(2016)
	var tops := (GameState.season.lists["ESS"] as Array).filter(func(p): return int(p.get("top_up", 0)) == 2016)
	_check(want > 0 and tops.size() == want and (GameState.season.lists["ESS"] as Array).size() == list_before + want
			and YearEvents.top_up_pending(GameState).is_empty(),
			"A rival Essendon signs one top-up player for each of its two banned (%d of %d)" % [tops.size(), want])
	_check(tops.all(func(p): return int(p.get("contract_years", 0)) == 1), "A top-up player is signed for this season only")
