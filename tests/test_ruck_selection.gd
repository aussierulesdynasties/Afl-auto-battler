extends RefCounted
## Who rucks when a side is picked for you (docs/RATING_REBUILD.md §4: "ruck and
## key posts by position OVR"): the best Ruck rating among the listed rucks, at
## every club, for the ruck spot, a gap in it and the second ruck on the bench.
## A man who rucks as a second position comes after them, and a stand-in who is
## no ruck still goes by height, hit-outs and the Ruck skill.
## Run through tests/run_ruck_selection_tests.gd.
## Seeded by design: no season or draft is started; the lists are GameDB's own.

const Ran := preload("res://tests/functions_ran.gd")

var failures: Array[String] = []
var checks := 0


func run() -> void:
	failures.clear()
	checks = 0
	GameDB.reload()
	_t("_test_best_rating_rucks")
	_t("_test_part_timer_stays_out")
	_t("_test_level_ratings")
	_t("_test_second_ruck")
	_t("_test_gap_in_your_side")
	_t("_test_promise_first")
	_t("_test_stand_in")
	_t("_test_every_club")
	_t("_test_forecast_likes_the_better_ruck")
	print(Ran.line("Ruck selection", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## A club's list with no rucks but `rucks`, each {"id", "tap", "rest"}: a listed
## ruck with Ruck `tap` and every other skill `rest`.
func _list(rucks: Array) -> Array:
	var out := []
	for src in GameDB.club_list("GEE"):
		if not Ratings.plays_role(src, "RUCK"):
			out.append((src as Dictionary).duplicate(true))
	for r in rucks:
		out.append(_ruck(str(r["id"]), int(r["tap"]), int(r["rest"])))
	return out


func _ruck(id: String, tap: int, rest: int) -> Dictionary:
	var p: Dictionary = (GameDB.club_list("GEE")[0] as Dictionary).duplicate(true)
	for k in ["learned", "utility", "unicorn", "expects_game"]:
		p.erase(k)
	p["id"] = id
	p["role"] = "RUCK"
	p["role2"] = ""
	p["apos"] = "Ruck"
	for k in p["attr"]:
		p["attr"][k] = rest
	p["attr"]["ruck"] = tap
	return p


func _in_ruck(side: Dictionary) -> String:
	for p in side["ground"]:
		if str(p["role"]) == "RUCK":
			return str(p["id"])
	return ""


func _test_best_rating_rucks() -> void:
	var list := _list([{"id": "tapper", "tap": 90, "rest": 40}, {"id": "complete", "tap": 80, "rest": 60}])
	_check(_in_ruck(Ratings.select_22(list)) == "complete",
			"The ruck who does more around the ground starts ahead of one who only wins more taps")


## A key forward who can ruck stays forward while the club has a ruck, even when
## he rates higher there, and goes up when it has none.
func _test_part_timer_stays_out() -> void:
	var list := _list([{"id": "ruck", "tap": 75, "rest": 50}])
	var star := {}
	for p in list:
		if Rating.apos_of(p) == "Key Forward":
			star = p
			break
	star["role2"] = "RUCK"
	for k in star["attr"]:
		star["attr"][k] = 90
	star["attr"]["ruck"] = 30
	var ruck: Dictionary = list[list.size() - 1]
	_check(Ratings.line_rating(star, "RUCK") > Ratings.line_rating(ruck, "RUCK"), "The star forward rates higher as a ruck")
	_check(_in_ruck(Ratings.select_22(list)) == "ruck", "...but the club's ruck rucks and the star stays forward")
	list.erase(ruck)
	_check(_in_ruck(Ratings.select_22(list)) == str(star["id"]), "With no ruck on the list, the star forward who can ruck goes up")


func _test_level_ratings() -> void:
	# Ruck weighs 29 and contested ball 15 of the Ruck rating: 15 points of one
	# are 29 of the other, so both men rate the same.
	var list := _list([{"id": "ground", "tap": 60, "rest": 50}, {"id": "tap", "tap": 75, "rest": 50}])
	list[list.size() - 1]["attr"]["contested_ball"] = 21
	_check(Ratings.line_rating(list[list.size() - 1], "RUCK") == Ratings.line_rating(list[list.size() - 2], "RUCK"),
			"Two rucks rate the same")
	_check(_in_ruck(Ratings.select_22(list)) == "tap", "With level ratings the better tap ruck starts")


func _test_second_ruck() -> void:
	var list := _list([{"id": "first", "tap": 85, "rest": 70}, {"id": "tapper", "tap": 84, "rest": 30},
			{"id": "second", "tap": 70, "rest": 60}])
	var side := Ratings.select_22(list, 1)
	_check(_in_ruck(side) == "first" and str((side["bench"] as Array)[0]["id"]) == "second",
			"With dual ruck, the next best Ruck rating takes the bench spot")


func _test_gap_in_your_side() -> void:
	var list := _list([{"id": "hurt", "tap": 90, "rest": 80}, {"id": "tapper", "tap": 84, "rest": 30},
			{"id": "complete", "tap": 70, "rest": 60}])
	list[list.size() - 3]["injury_weeks"] = 3
	_check(_in_ruck(Ratings.select_side(list, {"RUCK": ["hurt"]})) == "complete",
			"Your named ruck is hurt: the best Ruck rating left takes his spot")
	_check(_in_ruck(Ratings.select_side(list, {"RUCK": ["tapper"]})) == "tapper", "The ruck you name still rucks")


func _test_promise_first() -> void:
	var list := _list([{"id": "best", "tap": 85, "rest": 70}, {"id": "kid", "tap": 60, "rest": 40}])
	list[list.size() - 1]["expects_game"] = 1
	_check(_in_ruck(Ratings.select_22(list)) == "kid", "A ruck you promised a game is still first in line")


## No ruck on the list: a key forward who can ruck goes up, the best of them at
## the taps, never a midfielder with a better rating as a ruck.
func _test_stand_in() -> void:
	var list := _list([])
	for p in list:
		if Rating.apos_of(p) == "Key Forward":
			p["height_cm"] = Ratings.BACKUP_RUCK_CM
	var backups := list.filter(func(p): return Ratings.backup_ruck(p))
	for p in list:
		p["attr"]["ruck"] = 10
		if str(p["role"]) == "MID":
			p["attr"]["contested_ball"] = 99
			p["attr"]["work_rate"] = 99
	_check(backups.size() >= 2, "Two key forwards can stand in (%d)" % backups.size())
	backups[1]["attr"]["ruck"] = 30
	backups[0]["attr"]["contested_marking"] = 99
	_check(_in_ruck(Ratings.select_22(list)) == str(backups[1]["id"]), "The key forward who is better at the taps stands in")


## Every club's side, as the game picks it: no listed ruck left out is a better one.
func _test_every_club() -> void:
	for club in GameDB.club_order:
		var list: Array = GameDB.club_list(str(club))
		if list.is_empty():
			continue
		var best := 0.0
		for p in list:
			if str(p["role"]) == "RUCK":
				best = maxf(best, Ratings.line_rating(p, "RUCK"))
		for p in Ratings.select_22(list)["ground"]:
			if str(p["role"]) == "RUCK":
				_check(Ratings.line_rating(GameDB.player_by_id(str(p["id"])), "RUCK") == best, "%s start their best ruck" % club)


## The strength the board's forecast ranks clubs by reads the full Ruck rating:
## the same side is stronger with the better-rated ruck, even if he taps less.
func _test_forecast_likes_the_better_ruck() -> void:
	var tapper := _list([{"id": "tapper", "tap": 90, "rest": 40}])
	var complete := _list([{"id": "complete", "tap": 80, "rest": 60}])
	for list in [tapper, complete]:
		for k in ["strength", "pressure", "reading_play", "discipline"]:
			list[list.size() - 1]["attr"][k] = 50
	_check(Ratings.line_rating(complete[-1], "RUCK") > Ratings.line_rating(tapper[-1], "RUCK"), "One ruck rates higher, the other taps better")
	_check(Squad.new("A", complete).strength() > Squad.new("A", tapper).strength(), "The club with the better-rated ruck is the stronger side")
