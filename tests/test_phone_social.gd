extends RefCounted
## Social on the coach's phone (PhoneSocial.gd, PhoneScene.gd; director, 2027-01-01): every line in the
## bank reads whole, what sets each post off and who posts it, what you told a journalist coming out and
## coming back, nothing moving because of a post, an older save, a save and load, a real season's close
## and off-season, and the screens by taps. No match is played: results are made up (made_season.gd).
## Run through tests/run_phone_social_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const Tap := preload("res://tests/tap.gd")
const Made := preload("res://tests/made_season.gd")
const SEED := 2028
const CLUB := "FRE"
const COACH := "Col Brannigan"

var failures: Array[String] = []
var checks := 0
var _tree: SceneTree


func run(tree: SceneTree) -> void:
	_tree = tree
	GameState.replay_seed = SEED
	GameState.reset()
	GameState.career_seed = SEED
	GameState.coach_name = COACH
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	_t("_test_bank")
	_t("_test_names")
	_t("_test_first_season")
	_t("_test_last_season")
	_t("_test_fans_stay")
	_t("_test_turns")
	_t("_test_quoted")
	_t("_test_remembered")
	_t("_test_trade")
	_t("_test_signed")
	_t("_test_retired")
	_t("_test_draft")
	_t("_test_number_and_rivals")
	_t("_test_sacked")
	_t("_test_moved")
	_t("_test_coaches")
	_t("_test_moves_nothing")
	_t("_test_keep_and_talks")
	_t("_test_save")
	_t("_test_new_phone")
	await _t("_test_screens")
	_t("_test_real_close")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Phone social", self))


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
	GameState.trade_requests = {}


## Last season by hand: where you finished and how many games you won, `ago` seasons back.
func _season(ago: int, wins: int, pos: int, premier := "GEE", runner_up := "GWS") -> void:
	var order: Array = GameState.season.lists.keys()
	order.erase(CLUB)
	order.insert(pos - 1, CLUB)
	GameState.honour_roll.append({"year": GameState.season_year - ago, "my_club": CLUB, "my_record": "%d-%d-0" % [wins, 23 - wins],
			"ladder_order": order, "premier": premier, "runner_up": runner_up})


## Everything posted, oldest first, as "<who>: <what>".
func _said() -> PackedStringArray:
	var all := PhoneSocial.feed(GameState)
	all.reverse()
	return PackedStringArray(all.map(func(p): return "%s: %s" % [p["by"], p["t"]]))


func _has(part: String) -> bool:
	return "\n".join(_said()).contains(part)


func _lines() -> Array:
	var out := []
	for key in PhoneSocial.bank():
		if not ["fans", "quoted"].has(key):
			for l in PhoneSocial.bank()[key]:
				out.append([key, str(l)])
	for kind in PhoneSocial.bank()["quoted"]:
		for row in PhoneSocial.bank()["quoted"][kind]:
			for k in row:
				out.append([kind, str(row[k])])
	return out


func _test_bank() -> void:
	var facts := {"year": 2041, "player": "Sam Hill", "first": "Sam", "games": "one game", "games0": "22 games", "goals": "two goals", "year0": 2039,
			"year1": 2040, "pos": "18th", "flags": "two flags", "margin": "one point", "history": "", "n": 9, "medal": "Brownlow Medal",
			"old": "Ross Lyon", "new": "Ben Hart", "gave": "Sam Hill", "got": "Joe Day", "great": "Matthew Pavlich"}
	_check(_lines().size() > 150, "the bank is read")
	for club in ["Carlton", "Western Bulldogs", "Greater Western Sydney", "Adelaide"]:
		for k in ["club", "premier", "runner", "from", "other"]:
			facts[k] = club
		for row in _lines():
			for by in ["f:CAR:0", "ard"]:
				var said := PhoneSocial._said(GameState, by, row[1], facts)
				_check(not said.contains("{"), "%s: every name is filled in: %s" % [row[0], said])
				_check(CopyRules.check(said).is_empty(), "%s: no banned words: %s" % [row[0], said])
				_check([".", "?", "\""].has(said.right(1)), "%s: a whole sentence: %s" % [row[0], said])
				_check(said.left(1) != said.left(1).to_lower() or said.begins_with("\""), "%s: starts with a capital: %s" % [row[0], said])
				for bad in ["the the", " a the", ". the ", "a Adelaide", "you, the", "  "]:
					_check(not said.contains(bad), "%s reads right: %s" % [row[0], said])
	for kind in PhoneSocial.bank()["quoted"]:
		var ask: Dictionary = PhoneTexts.bank()[kind]
		_check(str(ask["from"]) == "journalist" and (PhoneSocial.bank()["quoted"][kind] as Array).size() == (ask["replies"] as Array).size(),
				"%s: a post for every reply you can pick" % kind)
	for code in GameDB.clubs:
		_check((PhoneSocial.bank()["fans"] as Dictionary).has(code), "%s has its two fans" % code)
	var handles := {}
	for code in PhoneSocial.bank()["fans"]:
		for f in PhoneSocial.bank()["fans"][code]:
			_check(not handles.has(f[1]), "no two fans share @%s" % f[1])
			handles[f[1]] = true
	_check(PhoneSocial._fan("ZZZ", 0).size() == 2, "a club of the player's own has fans too")


func _test_names() -> void:
	_check(PhoneSocial.handle({"by": "p:x", "name": "Nasiah Wanganeen-Milera"}) == "@nasiahwanganeenmilera", "a handle is letters alone")
	_check(PhoneSocial.handle({"by": "p:x", "name": "José O'Meara"}) == "@joseomeara", "with its accents off")
	for row in [[7, "7"], [999, "999"], [1000, "1k"], [1240, "1.2k"], [9999, "9.9k"], [14600, "14k"]]:
		_check(PhoneSocial.short(row[0]) == row[1], "%d shows as %s, not %s" % [row[0], row[1], PhoneSocial.short(row[0])])


func _test_first_season() -> void:
	_fresh()
	PhoneSocial.season_start(GameState)
	_check(_has("ard: The %d season" % GameState.season_year) or _has("ard: "), "the league opens the season")
	_check(_has("Brisbane"), "and says who won the last flag, from the record")
	_check(_has("%s is the new senior coach of Fremantle." % COACH), "and that the job is yours")
	_check(PhoneSocial.feed(GameState, CLUB).size() == 3, "your club's page has the appointment and its two fans")


func _test_last_season() -> void:
	for row in [[18, 2, "j:muckraker"], [1, 20, "j:sycophant"], [9, 11, "j:philosopher"]]:
		_fresh()
		_season(1, row[1], row[0])
		PhoneSocial.season_start(GameState)
		_check(_has(str(row[2])), "finishing %d brings %s" % [row[0], row[2]])
		_check(_has("Fremantle finished %s last year" % GameState.ordinal(row[0])), "who says where you finished")
	_fresh()
	_season(2, 22, 1)
	_season(1, 1, 18)
	PhoneSocial.season_start(GameState)
	_check(_has("j:bogan: Fremantle won 22 games in"), "a collapse is Kev Pollard's")
	_check(not _has("won Fremantle"), "no flag is claimed that you didn't win")
	_fresh()
	_season(2, 22, 1, CLUB)
	_season(1, 1, 18)
	PhoneSocial.season_start(GameState)
	_check(_has("%s won Fremantle a flag." % COACH), "a fan brings up the one you did")


func _test_fans_stay() -> void:
	_fresh()
	var names := {}
	for year in 5:
		_season(0, 1, 18)
		GameState.honour_roll[-1]["premier"] = ""
		PhoneSocial.season_end(GameState)
	for p in PhoneSocial.feed(GameState):
		if str(p["by"]).begins_with("f:FRE"):
			names[p["name"]] = true
	_check(names.keys().size() == 2, "the same two fans all along: %s" % [names.keys()])


func _test_turns() -> void:
	_fresh()
	var said := {}
	var n: int = (PhoneSocial.bank()["trade_hello"] as Array).size()
	for i in n:
		said[PhoneSocial._post(GameState, "p:x", "trade_hello", {"club": "Carlton", "who": "Sam Hill"}, ["CAR"])["t"]] = true
	_check(said.size() == n, "no line comes back before every other has had its turn")


func _ask(kind: String, facts := {}) -> String:
	PhoneTexts._from_journalist(GameState, kind, "test", facts)
	return "j:" + str(PhoneTexts.bank()[kind]["who"])


func _test_quoted() -> void:
	for kind in PhoneSocial.bank()["quoted"]:
		for i in (PhoneSocial.bank()["quoted"][kind] as Array).size():
			_fresh()
			var p: Dictionary = GameState.season.lists[CLUB][3]
			var who := _ask(kind, PhoneTexts._him(p))
			_check(PhoneTexts.reply(GameState, who, i), "%s: you answer" % kind)
			var posts := PhoneSocial.feed(GameState)
			_check(not posts.is_empty() and str(posts[-1]["by"]) == who, "%s %d: he posts what you told him" % [kind, i])
			for q in posts.slice(0, -1):
				_check(int(q["to"]) == int(posts[-1]["n"]) and str(q["re"]) == str(posts[-1]["name"]), "%s %d: and the others answer him" % [kind, i])
	_fresh()
	var p2: Dictionary = GameState.season.lists[CLUB][3]
	var gary := _ask("wants_out", PhoneTexts._him(p2))
	PhoneTexts.reply(GameState, gary, 2)
	_check(_has("p:%s: I read what %s said about me." % [p2["id"], COACH]), "the player has read it")
	_fresh()
	gary = _ask("wants_out", PhoneTexts._him(p2))
	PhoneTexts.thread(GameState, gary)["ask"]["facts"]["year"] = GameState.season_year - 1
	PhoneTexts.reply(GameState, gary, 2)
	_check(PhoneSocial.feed(GameState).is_empty(), "an answer to last season's text is old news")


func _test_remembered() -> void:
	for won in [false, true]:
		_fresh()
		PhoneTexts.reply(GameState, _ask("won_flag"), 1)
		PhoneTexts.reply(GameState, _ask("tip_flag"), 0)
		_season(0, 10, 1 if won else 9, CLUB if won else "GEE")
		PhoneSocial._your_year(GameState, GameState.honour_roll[-1])
		_check(_has("Let's never talk about it again") != won and _has("I'd like everyone to remember that") == won, "Trish Lomax's tip comes back the same season")
		_check(not _has("lotto") and not _has("I wrote it down."), "what you said of next year waits for next year")
		GameState.season_year += 1
		GameState.honour_roll[-1]["year"] = GameState.season_year
		PhoneSocial._your_year(GameState, GameState.honour_roll[-1])
		_check(_has("lotto") == won and _has("I wrote it down.") != won, "and then Kev Pollard remembers it")
		GameState.season_year -= 1


func _test_trade() -> void:
	var mine: Array = GameState.season.lists[CLUB].duplicate()
	mine.sort_custom(func(a, b): return Rating.ovr(a) > Rating.ovr(b))
	var theirs: Array = GameState.season.lists["GEE"].duplicate()
	theirs.sort_custom(func(a, b): return Rating.ovr(a) > Rating.ovr(b))
	var pick := {"pick": true, "id": "pick:2028:1:GEE", "year": 2028, "round": 1, "origin": "GEE", "name": "x"}
	_fresh()
	PhoneSocial.traded(GameState, "GEE", CLUB, [pick, theirs[0]], [mine[0]])
	_check(_has("Trade: Fremantle have sent %s to Geelong for %s and Geelong's first-round pick in the 2028 draft." % [
			GameDB.player_display_name(mine[0]), GameDB.player_display_name(theirs[0])]), "a trade of yours is told from your side, whoever made it: %s" % "\n".join(_said()))
	_check(_has("p:%s: " % mine[0]["id"]) and _has("p:%s: " % theirs[0]["id"]), "he says goodbye and the new man says hello")
	_check(_has("f:FRE:1: Fremantle have traded") and _has("f:FRE:0: %s is coming to Fremantle" % GameDB.player_display_name(theirs[0])), "the fans have a view on a star each way")
	_fresh()
	GameState.relations[Opinion.player_key(str(mine[0]["id"]))] = {"t": -60}
	PhoneSocial.traded(GameState, CLUB, "GEE", [mine[0]], [pick])
	var bye: Dictionary = PhoneSocial.feed(GameState, "", "p:" + str(mine[0]["id"]))[0]
	_check((PhoneSocial.bank()["trade_bye_sour"] as Array).any(func(l): return PhoneSocial._said(GameState, "p:x", str(l), {"club": "Fremantle"}) == str(bye["t"])), "one who couldn't stand you says so: %s" % bye["t"])
	_check(str(bye["role"]) == "Geelong player", "under his new club")
	GameState.relations.erase(Opinion.player_key(str(mine[0]["id"])))
	_fresh()
	PhoneSocial.traded(GameState, "GEE", "CAR", [theirs[-1]], [pick])
	_check(PhoneSocial.feed(GameState).is_empty(), "nobody posts about a small trade somewhere else")
	for i in 10:
		PhoneSocial.traded(GameState, "GEE", "CAR", [theirs[0]], [pick])
	_check(PhoneSocial.feed(GameState, "", "ard").size() == int(PhoneSocial.MOST["trade"]), "and only so many big ones")
	_fresh()
	PhoneSocial.traded(GameState, CLUB, "GEE", [pick], [pick])
	_check(PhoneSocial.feed(GameState).is_empty(), "nor about picks for picks")


func _test_signed() -> void:
	_fresh()
	var p: Dictionary = GameState.season.lists["GEE"][0]
	for q in GameState.season.lists["GEE"]:
		if Rating.ovr(q) > Rating.ovr(p):
			p = q
	PhoneSocial.signed(GameState, p, CLUB, "GEE")
	_check(_has("%s has left Fremantle and signed with Geelong." % GameDB.player_display_name(p)), "a star who leaves you is news")
	_check(_has("f:FRE:1: "), "and your fan's problem")
	_fresh()
	PhoneSocial.signed(GameState, p, "GEE", "GEE")
	_check(PhoneSocial.feed(GameState).is_empty(), "one who stays put isn't")


func _test_retired() -> void:
	_fresh()
	var p: Dictionary = (GameState.season.lists[CLUB][0] as Dictionary).duplicate(true)
	p["career"] = {"games": 211, "goals": 1, "stints": [[CLUB, 2015, 2027, 211, 1]], "through": 2027, "unknown": []}
	PhoneSocial.retired(GameState, [{"id": str(p["id"]), "club": CLUB}], {str(p["id"]): p})
	_check(_has("played 211 games and kicked one goal."), "a career in numbers: %s" % "\n".join(_said()))
	_check(PhoneSocial.feed(GameState).size() == 3, "the league, the man and a fan")
	_fresh()
	PhoneSocial.retired(GameState, [{"id": str(p["id"]), "club": "GEE"}], {str(p["id"]): p})
	_check(PhoneSocial.feed(GameState).is_empty(), "the same career elsewhere isn't big enough")
	p["career"]["unknown"] = [[0, 2026]]
	PhoneSocial.retired(GameState, [{"id": str(p["id"]), "club": CLUB}], {str(p["id"]): p})
	_check(PhoneSocial.feed(GameState).is_empty(), "no number is given that isn't known")


func _test_draft() -> void:
	_fresh()
	var kid: Dictionary = GameState.season.lists[CLUB][5]
	var top: Dictionary = GameState.season.lists["CAR"][5]
	kid["family"] = [{"relation": "son of", "id": "x", "club": CLUB}]
	PhoneSocial.draft_night(GameState, [{"pick": 1, "club": "CAR", "player_id": str(top["id"])}, {"pick": 8, "club": CLUB, "player_id": str(kid["id"])},
			{"pick": 30, "club": CLUB, "player_id": str(top["id"])}])
	_check(_has("Carlton have picked %s first in the" % GameDB.player_display_name(top)), "the first pick of all")
	_check(_has("Fremantle have taken %s with pick 8 in the" % GameDB.player_display_name(kid)), "and your first")
	_check(_has("Dad played for Fremantle"), "a son of the club says so")
	_check(PhoneSocial.feed(GameState, "", "ard").size() == 2, "and no more")
	kid.erase("family")


func _test_number_and_rivals() -> void:
	_fresh()
	var kid: Dictionary = GameState.season.lists[CLUB][5]
	PhoneSocial.great_number(GameState, kid, "Matthew Pavlich")
	_check(_has("I'll wear number %d for Fremantle this year. That was Matthew Pavlich's number" % int(kid["num"])), "the kid who gets a great's number")
	_fresh()
	PhoneSocial.rivals(GameState, "GWS", CLUB)
	_check(PhoneSocial.talks(PhoneSocial.feed(GameState)).size() == 1 and PhoneSocial.feed(GameState).size() == 3, "two new rivals: one talk, both sets of fans in it")
	_check(_has("Giants fans think about Fremantle all day long."), "and GWS are the Giants to a fan: %s" % "\n".join(_said()))


func _test_sacked() -> void:
	_fresh()
	_season(0, 1, 18)
	GameState.board["sacked"] = true
	var p: Dictionary = GameState.season.lists[CLUB][2]
	GameState.relations[Opinion.player_key(str(p["id"]))] = {"t": 120}
	PhoneSocial.season_end(GameState)
	GameState.board["sacked"] = false
	_check(_has("ard: Fremantle have sacked senior coach %s." % COACH), "the league says you are gone")
	_check(_has("p:%s: Thank you, %s." % [p["id"], COACH]), "the player who thinks the most of you thanks you")
	_check(not _has("who won us"), "no flag is made up")
	GameState.relations.erase(Opinion.player_key(str(p["id"])))


func _test_moved() -> void:
	for sacked in [true, false]:
		_fresh()
		PhoneSocial.you_left(GameState, "CAR", CLUB, sacked)
		_check(_has("%s is the new senior coach of Fremantle." % COACH), "your new club")
		_check(_has("Carlton sacked the wrong person") == sacked and _has("walked out on Carlton") != sacked, "and your old one")


func _test_coaches() -> void:
	_fresh()
	var was := OldAssistants.senior_coaches(GameState)
	var old := str(was["CAR"])
	var c: Dictionary = GameState.coaches[old]
	var new := ""
	for cid in GameState.coaches:
		if str(GameState.coaches[cid].get("status", "")) != "club":
			new = str(cid)
			break
	var keep := [c.duplicate(true), (GameState.coaches[new] as Dictionary).duplicate(true)]
	PhoneSocial.coaches_moved(GameState, was)
	_check(PhoneSocial.feed(GameState).is_empty(), "no club has a new coach, so nobody posts")
	c["status"] = "free"
	c["club"] = ""
	c["sacked_by"] = {"CAR": GameState.season_year}
	GameState.coaches[new].merge({"status": "club", "club": "CAR", "job": "SC"}, true)
	PhoneSocial.coaches_moved(GameState, was)
	_check(_has("Carlton have sacked senior coach %s. %s will take over." % [GameDB.player_display_name(c), GameDB.player_display_name(GameState.coaches[new])]), "one post says who went and who came")
	_check(str(PhoneSocial.feed(GameState, "", "c:" + old)[0]["role"]) == "Former Carlton coach", "he says goodbye")
	_check(not PhoneSocial.feed(GameState, "", "c:" + new).is_empty(), "and the new one hello")
	GameState.coaches[old] = keep[0]
	GameState.coaches[new] = keep[1]


func _test_moves_nothing() -> void:
	_fresh()
	_season(1, 1, 18)
	var before := [GameState.relations.hash(), GameState.club_ties.hash(), GameState.board.hash()]
	PhoneSocial.season_start(GameState)
	PhoneSocial.rivals(GameState, "GWS", CLUB)
	PhoneSocial.traded(GameState, CLUB, "GEE", [GameState.season.lists[CLUB][0]], [GameState.season.lists["GEE"][0]])
	_check([GameState.relations.hash(), GameState.club_ties.hash(), GameState.board.hash()] == before, "a post moves nothing in the game")


func _test_keep_and_talks() -> void:
	_fresh()
	for i in PhoneSocial.KEEP + 30:
		PhoneSocial._post(GameState, "ard", "start_plain", {"year": i}, [CLUB])
	_check(PhoneSocial.feed(GameState).size() == PhoneSocial.KEEP, "old posts drop off")
	var fan := PhoneSocial._post(GameState, "f:FRE:0", "year_bad", {"club": "Fremantle", "pos": "9th"}, [CLUB], PhoneSocial.feed(GameState)[0])
	var talks := PhoneSocial.talks(PhoneSocial.feed(GameState))
	_check((talks[0] as Array).size() == 2 and talks[0][1] == fan, "an answer sits under its post")
	_check(PhoneSocial.talks([fan]).size() == 1, "and stands alone without it")
	_check(PhoneSocial.unread(GameState).size() == PhoneSocial.KEEP, "what's about your club is new")
	PhoneSocial.opened(GameState)
	_check(PhoneSocial.unread(GameState).is_empty(), "until you look")


func _test_save() -> void:
	_fresh()
	_season(1, 1, 18)
	PhoneSocial.season_start(GameState)
	var was := JSON.stringify(GameState.phone)
	var hits := PhoneSocial.hits(GameState, PhoneSocial.feed(GameState)[0])
	_check(GameState.save_career() and GameState.load_career(), "it saves and loads")
	_check(JSON.stringify(GameState.phone) == was, "with every post as it was")
	_check(PhoneSocial.hits(GameState, PhoneSocial.feed(GameState)[0]) == hits, "and the same numbers under it")
	GameState.phone = {}
	_check(PhoneSocial.feed(GameState).is_empty() and PhoneSocial.unread(GameState).is_empty(), "a save without a feed has an empty one")
	PhoneSocial.catch_up(GameState)
	_check(not PhoneSocial.feed(GameState).is_empty(), "and opens on where the career is now")
	var n := PhoneSocial.feed(GameState).size()
	PhoneSocial.catch_up(GameState)
	_check(PhoneSocial.feed(GameState).size() == n, "once")


func _test_new_phone() -> void:
	_fresh()
	_season(1, 1, 18)
	PhoneTexts.season_start(GameState)
	PhoneSocial.season_start(GameState)
	PhoneTexts.new_phone(GameState)
	_check(PhoneTexts.threads(GameState).is_empty() and not PhoneSocial.feed(GameState).is_empty(), "the next coach has nobody's texts, and the same feed as everyone")


func _frames(n := 4) -> void:
	for i in n:
		await _tree.process_frame


func _tap(name: String) -> void:
	var b := _tree.current_scene.find_child(name, true, false) as Button
	_check(b != null, "%s is there" % name)
	if b != null:
		_check(await Tap.tap(b) == "", "%s takes a tap" % name)
	await _frames()


func _find(name: String) -> Node:
	return _tree.current_scene.find_child(name, true, false)


func _test_screens() -> void:
	_fresh()
	_season(2, 22, 1)
	_season(1, 1, 18)
	PhoneSocial.season_start(GameState)
	Router.stack = ["hub"]
	_tree.root.size = Vector2i(390, 844)
	Router.go("phone")
	await _frames(8)
	_check(_find("PhonePostNotice") != null, "a post about you is on the lock screen")
	await _tap("PhoneUnlock")
	await _tap("PhoneSocial")
	_check(PhoneSocial.unread(GameState).is_empty(), "opening it reads it")
	var all := _tree.current_scene.find_children("PhonePost_*", "Button", true, false).size()
	await _tap("PhoneFeedOurs")
	var ours := _tree.current_scene.find_children("PhonePost_*", "Button", true, false).size()
	_check(ours > 0 and ours < all, "your club's page holds your club's posts alone")
	var first: Dictionary = PhoneSocial.feed(GameState, CLUB)[0]
	await _tap("PhonePost_%d" % int(first["n"]))
	_check(_tree.current_scene._page == "account" and _tree.current_scene._account == str(first["by"]), "a tap on a post opens who posted it")
	await _tap("PhoneBack")
	_check(_find("PhoneFeedOurs") != null, "and back is the feed")
	_check(_tree.current_scene.handle_back() and not _tree.current_scene.handle_back(), "back again is the home screen, and then the game")
	for i in 60:
		PhoneSocial._post(GameState, "ard", "start_plain", {"year": i}, [""])
	_tree.current_scene._ours = false
	_tree.current_scene._go("social")
	await _frames()
	_check(_tree.current_scene.find_children("PhonePost_*", "Button", true, false).size() <= 30 and _find("PhoneOlder") != null, "a long feed opens a page at a time")
	GameState.phone = {}
	_tree.current_scene._go("social")
	await _frames()
	_check(_find("PhoneHomeBar") != null, "an empty feed opens")


## The hooks: a season closed by the game itself, its trades and its draft.
func _test_real_close() -> void:
	_fresh()
	if GameState.preseason_active():
		GameState.preseason_sim_to_round1()
	var order: Array = GameState.season.clubs.duplicate()
	order.erase(CLUB)
	order.insert(0, CLUB)
	Made.finish(GameState, order)
	GameState._close_season_awards()
	_check(_has("ard: Fremantle are the %d premiers. They beat" % GameState.season_year), "the flag")
	_check(_has("j:philosopher: ") and _has(COACH), "and whose it was")
	_check(_has("f:%s:1: " % order[1]), "the side that lost")
	_check(_has("f:%s:1: " % order[-1]), "and the side that came last")
	var n := PhoneSocial.feed(GameState).size()
	_check(GameState.begin_intake_draft(), "the draft opens")
	GameState.draft.auto_until_user_turn()
	var guard := 0
	while not GameState.draft.is_finished() and guard < 3000:
		guard += 1
		GameState.draft.pick_for_me()
		GameState.draft.auto_until_user_turn()
	GameState.finish_intake_draft()
	_check(_has("National Draft."), "draft night")
	_check(_has("season"), "and the next season opens")
	_check(PhoneSocial.feed(GameState).size() > n, "the off-season was posted about")
	for p in PhoneSocial.feed(GameState):
		_check(not str(p["t"]).contains("{") and str(p["name"]) != "" and str(p["role"]).strip_edges() != "player", "every post has its words and its name: %s" % p)
