extends RefCounted
## The coach's phone (PhoneTexts.gd, PhoneScene.gd; director, 2027-01-01): every line in the bank
## reads whole, what sets each text off and what doesn't, each reply's effect on the books the rest of
## the game reads, one text about one thing a season, an older save, a save and load, a new coach's
## phone, and the screens by taps. No match is played: last season is written by hand.
## Run through tests/run_phone_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const Tap := preload("res://tests/tap.gd")
const SEED := 2027
const CLUB := "FRE"

var failures: Array[String] = []
var checks := 0
var _tree: SceneTree


func run(tree: SceneTree) -> void:
	_tree = tree
	GameState.replay_seed = SEED
	GameState.reset()
	GameState.career_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	PlayerManagers.ensure(GameState)
	_t("_test_bank")
	_t("_test_first_season")
	_t("_test_contract")
	_t("_test_rival")
	_t("_test_journalist")
	_t("_test_reply_moves")
	_t("_test_unanswered")
	_t("_test_broken_promise")
	_t("_test_trade")
	_t("_test_caught")
	_t("_test_old_assistant")
	_t("_test_offseason")
	_t("_test_sacked")
	_t("_test_save")
	_t("_test_new_phone")
	await _t("_test_screens")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Phone", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _fresh() -> void:
	GameState.phone = {}
	GameState.honour_roll = []
	GameState.club_ties = {}
	GameState.trade_requests = {}
	GameState.media_memory = {}
	for k in GameState.relations.keys():
		if str(k).begins_with("m:"):
			GameState.relations.erase(k)


## Last season by hand: where you finished and how many games you won, `ago` seasons back.
func _season(ago: int, wins: int, pos: int, premier := "GEE", runner_up := "GWS") -> void:
	var order: Array = GameState.season.lists.keys()
	order.erase(CLUB)
	order.insert(pos - 1, CLUB)
	GameState.honour_roll.append({"year": GameState.season_year - ago, "my_club": CLUB, "my_record": "%d-%d-0" % [wins, 23 - wins],
			"ladder_order": order, "premier": premier, "runner_up": runner_up})


## A player of yours with a manager, his contract running out this year.
func _due() -> Dictionary:
	var out := {}
	for p in GameState.season.lists[CLUB]:
		p["contract_years"] = 3
		if PlayerManagers.of(p) != "" and out.is_empty():
			out = p
	out["contract_years"] = 1
	return out


func _said(who: String) -> String:
	return " ".join(PackedStringArray((PhoneTexts.thread(GameState, who).get("msgs", []) as Array).map(func(m): return str(m["t"]))))


func _test_bank() -> void:
	var facts := {"player": "Sam Hill", "first": "Sam", "club": "Fremantle", "them": "Carlton", "to": "Carlton", "games": "one game",
			"games0": "22 games", "year": 2041, "year0": 2039, "year1": 2040, "pos": "18th", "theirs": "2nd", "got": "Sam Hill",
			"who": "Dragan Rakic", "id": "x"}
	var bank := PhoneTexts.bank()
	_check(bank.size() > 15, "the bank is read")
	for kind in bank:
		var e: Dictionary = bank[kind]
		_check(["manager", "coach", "journalist"].has(str(e["from"])), "%s says who it is from" % kind)
		_check(str(e["from"]) != "journalist" or MediaConference.JOURNALISTS.has(str(e.get("who", ""))), "%s names a journalist the game has" % kind)
		_check((e["replies"] as Array).size() in [2, 3], "%s has two or three replies" % kind)
		var lines := []
		for k in ["lines", "bad", "good", "even", "promised"]:
			lines.append_array(e.get(k, []))
		lines.append_array((e.get("voice", {}) as Dictionary).values())
		for r in e["replies"]:
			lines.append_array([r["say"], r["back"]])
			_check(int(r.get("them", 0)) == 0 or str(e["from"]) == "journalist" or str(r.get("why", "")) != "", "%s: a reply that moves him says why" % kind)
			for w in [str(r.get("why", "")), str(r.get("hwhy", ""))]:
				if w != "":
					_check(not w.ends_with(".") and not w.format(facts).contains("{"), "%s: the reason reads: %s" % [kind, w])
		for l in lines:
			var said := str(l).format(facts)
			_check(not said.contains("{"), "%s: every name is filled in: %s" % [kind, said])
			_check(CopyRules.check(said).is_empty(), "%s: no banned words: %s" % [kind, said])
			_check([".", "?"].has(said.right(1)), "%s: a whole sentence: %s" % [kind, said])
	for mid in PlayerManagers.ALL:
		_check((bank["contract"]["voice"] as Dictionary).has(mid), "%s has a line of his own" % mid)


func _test_first_season() -> void:
	_fresh()
	for p in GameState.season.lists[CLUB]:
		p["contract_years"] = 3
	PhoneTexts.season_start(GameState)
	_check(PhoneTexts.threads(GameState).is_empty(), "nobody brings up a season you weren't there for")


func _test_contract() -> void:
	_fresh()
	var p := _due()
	_season(1, 1, 18)
	PhoneTexts.season_start(GameState)
	var who := "m:" + PlayerManagers.of(p)
	var said := _said(who)
	_check(said.contains(GameDB.player_display_name(p)) and said.contains("runs out at the end of this year"), "his manager names him: %s" % said)
	_check(said.contains("won one game last year"), "and last season's wins: %s" % said)
	_check(PhoneTexts.thread(GameState, who)["msgs"].size() == 3, "three texts, the last in the manager's own way")
	_check(PhoneTexts.replies(GameState, who).size() == 3, "three replies to pick")
	var n := int(PhoneTexts.thread(GameState, who)["msgs"].size())
	PhoneTexts.season_start(GameState)
	_check(int(PhoneTexts.thread(GameState, who)["msgs"].size()) == n, "once a season")


func _opponent() -> String:
	for m in GameState.season.fixture[0]:
		if CLUB in [str(m["home"]), str(m["away"])]:
			return str(m["away"]) if str(m["home"]) == CLUB else str(m["home"])
	return ""


func _test_rival() -> void:
	var opp := _opponent()
	var who := "c:" + str(ClubMoves._senior_coach(GameState, opp)["cid"])
	var coach := GameDB.player_display_name(ClubMoves._senior_coach(GameState, opp))
	_fresh()
	_season(1, 12, 1)
	PhoneTexts.season_start(GameState)
	_check(_said(who).contains("You finished 1st last year"), "the coach you play in Round 1 brings up last season: %s" % _said(who))
	_check(str(PhoneTexts.thread(GameState, who)["name"]) == coach, "under the name the game knows him by")
	_check(str(PhoneTexts.thread(GameState, who)["role"]) == GameDB.club_name(opp) + " coach", "and his club")
	for swing in [[22, 1, "What happened over there?"], [1, 22, "What did you change over there?"]]:
		_fresh()
		_season(2, swing[0], 1)
		_season(1, swing[1], 18)
		PhoneTexts.season_start(GameState)
		_check(_said(who).contains(str(swing[2])), "a big change in a year is what he asks about: %s" % _said(who))


func _test_journalist() -> void:
	for row in [[18, "j:muckraker"], [1, "j:sycophant"], [9, "j:bogan"]]:
		_fresh()
		_season(1, 10, int(row[0]))
		PhoneTexts.season_start(GameState)
		_check(not PhoneTexts.thread(GameState, str(row[1])).is_empty(), "finishing %d brings %s" % row)
		_check(PhoneTexts.threads(GameState).filter(func(r): return str(r[0]).begins_with("j:")).size() == 1, "one journalist at a time")
		_check(PhoneTexts.threads(GameState).size() <= PhoneTexts.MOST_AT_ONCE, "never more than a few on one day")


func _test_reply_moves() -> void:
	var p := _due()
	var mid := PlayerManagers.of(p)
	var key := Opinion.player_key(str(p["id"]))
	for row in [[0, 1, 0], [1, 0, 1], [2, -1, -1]]:
		_fresh()
		_season(1, 1, 18)
		PhoneTexts.season_start(GameState)
		var m := PlayerManagers.opinion(GameState.relations, mid, Departures.YOU, GameState.season_year)
		var h := Opinion.value(GameState.relations, key)
		_check(PhoneTexts.reply(GameState, "m:" + mid, int(row[0])), "a reply goes")
		_check(signi(PlayerManagers.opinion(GameState.relations, mid, Departures.YOU, GameState.season_year) - m) == int(row[1]), "reply %d moves the manager that way" % row[0])
		_check(signi(Opinion.value(GameState.relations, key) - h) == int(row[2]), "reply %d moves the player that way" % row[0])
		var msgs: Array = PhoneTexts.thread(GameState, "m:" + mid)["msgs"]
		_check(bool(msgs[-2]["me"]) and not bool(msgs[-1]["me"]), "you said it and he answered")
		_check(PhoneTexts.replies(GameState, "m:" + mid).is_empty() and not PhoneTexts.reply(GameState, "m:" + mid, 0), "a text is answered once")
	_fresh()
	_season(1, 12, 1)
	PhoneTexts.season_start(GameState)
	var opp := _opponent()
	var who := "c:" + str(ClubMoves._senior_coach(GameState, opp)["cid"])
	PhoneTexts.reply(GameState, who, 2)
	_check(ClubTies.score(GameState, opp, ClubTies.YOU) < 0.0 and ClubTies.band(GameState, opp, ClubTies.YOU) == "", "a rude text costs a little with his club, never a grudge by itself")
	_check(ClubTies.reasons(GameState, opp).size() == 1 and str(ClubTies.reasons(GameState, opp)[0]).ends_with("."), "and his club's page says why")
	_check(PhoneTexts.reply(GameState, "j:sycophant", 0) and GameState.press_standing("sycophant") == 1, "a journalist you help likes you more")


func _test_unanswered() -> void:
	_fresh()
	_season(1, 1, 18)
	var before := GameState.relations.hash()
	PhoneTexts.season_start(GameState)
	_check(GameState.relations.hash() == before and GameState.press_standing("muckraker") == 0, "a text you leave costs nothing")


func _test_broken_promise() -> void:
	var p := _due()
	var mid := PlayerManagers.of(p)
	var who := "m:" + mid
	_fresh()
	PlayerManagers.note(GameState, CLUB, p, "low")
	var plain := PlayerManagers.opinion(GameState.relations, mid, Departures.YOU, GameState.season_year)
	_check(not _said(who).contains("You told me"), "a low offer alone breaks no promise")
	_fresh()
	_season(1, 1, 18)
	PhoneTexts.season_start(GameState)
	PhoneTexts.reply(GameState, who, 0)
	PlayerManagers.note(GameState, CLUB, p, "low")
	_check(_said(who).contains("You told me"), "a low offer after you promised a fair one is thrown back at you")
	_check(PlayerManagers.opinion(GameState.relations, mid, Departures.YOU, GameState.season_year) < plain, "and costs more than the offer alone")


func _test_trade() -> void:
	_fresh()
	var club := "GEE"
	var who := "c:" + str(ClubMoves._senior_coach(GameState, club)["cid"])
	var mine: Array = [GameState.season.lists[CLUB][0]]
	PhoneTexts.traded(GameState, club, mine, [])
	_check(PhoneTexts.thread(GameState, who).is_empty(), "no text about a trade his club thought nothing of")
	ClubTies._add(GameState, club, ClubTies.YOU, {"k": "gift", "y": GameState.season_year, "v": ClubTies.GIFT, "club": CLUB, "got": ["A"], "gave": ["B"]})
	PhoneTexts.traded(GameState, club, mine, [])
	_check(_said(who).contains(GameDB.player_display_name(mine[0])), "he names the player he got: %s" % _said(who))
	var p := _due()
	PhoneTexts.traded(GameState, club, [p], [str(p["id"])])
	_check(_said("m:" + PlayerManagers.of(p)).contains("asked you for a trade to " + GameDB.club_name(club)), "a manager whose player got his wish thanks you")


func _test_caught() -> void:
	_fresh()
	var p: Dictionary = GameState.season.lists["CAR"][0]
	PhoneTexts.caught(GameState, "CAR", p)
	var who := "c:" + str(ClubMoves._senior_coach(GameState, "CAR")["cid"])
	_check(_said(who).contains(GameDB.player_display_name(p)), "the coach knows who you rang")
	PhoneTexts.reply(GameState, who, 0)
	_check(ClubTies.score(GameState, "CAR", ClubTies.YOU) > 0.0, "saying sorry helps a little")


func _test_old_assistant() -> void:
	_fresh()
	var c := ClubMoves._senior_coach(GameState, "CAR")
	var cid := str(c["cid"])
	for row in [[30, "learnt a lot"], [-30, "haven't forgotten"], [0, ""]]:
		GameState.phone = {}
		GameState.relations[OldAssistants.key(cid)] = {"t": int(row[0]) * 2}
		PhoneTexts.top_job(GameState, cid, "CAR")
		var said := _said("c:" + cid)
		_check(said == "" if str(row[1]) == "" else said.contains(str(row[1])), "what he thinks of you decides what he says: %s" % said)
	GameState.relations[OldAssistants.key(cid)] = {"t": -60}
	PhoneTexts.top_job(GameState, cid, "CAR")
	var was := OldAssistants.opinion(GameState, c)
	PhoneTexts.reply(GameState, "c:" + cid, 0)
	_check(OldAssistants.opinion(GameState, c) > was, "an apology reaches the man himself")
	GameState.relations.erase(OldAssistants.key(cid))


func _test_offseason() -> void:
	_fresh()
	_season(0, 20, 1, CLUB, "GEE")
	var p: Dictionary = GameState.season.lists[CLUB][1]
	GameState.trade_requests = {str(p["id"]): {"club": CLUB, "to": ["CAR"], "why": "x"}}
	PhoneTexts.offseason(GameState)
	_check(_said("c:" + str(ClubMoves._senior_coach(GameState, "GEE")["cid"])).contains("flag"), "the coach you beat congratulates you")
	_check(_said("j:bogan").contains("flag"), "and the radio wants a word")
	_check(_said("j:muckraker").contains(GameDB.player_display_name(p)), "and a player who wants out is news")
	_fresh()
	_season(0, 20, 1, "GEE", CLUB)
	PhoneTexts.offseason(GameState)
	_check(PhoneTexts.threads(GameState).is_empty(), "no one congratulates a side that lost")


func _test_sacked() -> void:
	_fresh()
	_season(1, 1, 18)
	GameState.board["sacked"] = true
	PhoneTexts.season_start(GameState)
	_check(PhoneTexts.threads(GameState).is_empty(), "nobody texts a coach without a club")
	GameState.board["sacked"] = false


func _test_save() -> void:
	_fresh()
	_season(1, 1, 18)
	PhoneTexts.season_start(GameState)
	PhoneTexts.reply(GameState, "j:muckraker", 0)
	var was := JSON.stringify(GameState.phone)
	_check(GameState.save_career() and GameState.load_career(), "it saves and loads")
	_check(JSON.stringify(GameState.phone) == was, "with every text as it was")
	GameState.phone = {}
	_check(PhoneTexts.threads(GameState).is_empty() and PhoneTexts.unread(GameState) == 0 and PhoneTexts.replies(GameState, "j:bogan").is_empty(), "a save without a phone has an empty one")


func _test_new_phone() -> void:
	_fresh()
	_season(1, 1, 18)
	PhoneTexts.season_start(GameState)
	PhoneTexts.new_phone(GameState)
	_check(GameState.phone.is_empty(), "whoever takes your job has a phone of his own")


func _frames(n := 4) -> void:
	for i in n:
		await _tree.process_frame


func _tap(name: String) -> void:
	var b := _tree.current_scene.find_child(name, true, false) as Button
	_check(b != null, "%s is there" % name)
	if b != null:
		_check(await Tap.tap(b) == "", "%s takes a tap" % name)
	await _frames()


func _test_screens() -> void:
	_fresh()
	_season(1, 1, 18)
	PhoneTexts.season_start(GameState)
	Router.stack = ["hub"]
	_tree.root.size = Vector2i(390, 844)
	Router.go("phone")
	await _frames(8)
	_check(_tree.current_scene.find_child("PhoneNotice_j_muckraker", true, false) != null, "new texts are on the lock screen")
	await _tap("PhoneUnlock")
	await _tap("PhoneMessages")
	await _tap("PhoneThread_j_muckraker")
	_check(not bool(PhoneTexts.thread(GameState, "j:muckraker")["new"]), "opening it reads it")
	for i in 3:
		var b := _tree.current_scene.find_child("PhoneReply%d" % i, true, false) as Button
		_check(b != null and b.size.y >= 44.0, "reply %d is big enough for a thumb" % i)
	await _tap("PhoneReply0")
	_check(PhoneTexts.replies(GameState, "j:muckraker").is_empty() and _tree.current_scene.find_child("PhoneReply0", true, false) == null, "the reply went, and the choices with it")
	await _tap("PhoneBack")
	_check(_tree.current_scene.find_child("PhoneThread_j_muckraker", true, false) != null, "back to everyone's texts")
	_check(_tree.current_scene.handle_back() and not _tree.current_scene.handle_back(), "back again is the home screen, and then the game")
	GameState.phone = {}
	_tree.current_scene._go("messages")
	await _frames()
	_check(_tree.current_scene.find_child("PhoneHomeBar", true, false) != null, "an empty phone opens")
