extends RefCounted
## The season posters: what a season's page keeps for one as it closes, what the poster says and where its
## men stand for each way a season ends, a page from before there were posters, and the places they hang.
## No match is played: the seasons are finished by tests/made_season.gd. Nothing is drawn: a headless run has
## no screen.

const Made := preload("res://tests/made_season.gd")
const Ran := preload("res://tests/functions_ran.gd")
const S := preload("res://tests/screens/screen.gd")
const SEED := 3107
const MY := "GEE"

var failures: Array[String] = []
var checks := 0
var _tree: SceneTree


func run(tree: SceneTree) -> void:
	_tree = tree
	SeasonPoster.stand_in = true
	# A phone.
	tree.root.size = Vector2i(390, 844)
	for t in ["_test_endings", "_test_last_line", "_test_long_year", "_test_places", "_test_kept_at_the_close",
			"_test_old_page", "_test_file_names", "_test_gold", "_test_almanac", "_test_said_once", "_test_review"]:
		await Ran.one(self, t, [])
	SeasonPoster.stand_in = false
	GameState.reset()
	GameState.replay_seed = 0
	print(Ran.line("Season posters", self))


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func _is(got, want, what: String) -> void:
	_check(got == want, "%s: %s, not %s" % [what, str(got), str(want)])


## A page as the almanac writes it, with what `more` says of it.
func _page(more := {}) -> Dictionary:
	var e := {"year": 2031, "club": MY, "ladder": 12, "of": 18, "w": 9, "l": 14, "d": 0, "finals_tag": "", "flag": false,
			"premier": "SYD", "runner_up": "BRL"}
	e.merge(more, true)
	return e


## A season of yours finished in `place`, closed by the game; its page.
func _close(place: int) -> Dictionary:
	GameState.reset()
	GameState.career_seed = SEED
	GameState.replay_seed = SEED
	GameState.start_season(MY, GameDB.club_list(MY))
	GameState.coach_name = "Jo Mercer"
	# No first-visit tip comes up over the screens the suite presses.
	GameState.tutorials = false
	var order: Array = GameState.season.ladder.keys()
	order.sort()
	order.erase(MY)
	order.insert(mini(place, order.size() + 1) - 1, MY)
	Made.finish(GameState, order)
	for week in GameState.season.finals["weeks"]:
		for res in week:
			res["goals"] = (res["score"] as Array).map(func(n): return int(n) / 7)
			res["behinds"] = (res["score"] as Array).map(func(n): return int(n) - 6 * (int(n) / 7))
	GameState.call("_close_season_awards")
	return GameState.almanac.back()


func _test_endings() -> void:
	for c in [[{"flag": true, "finals_tag": "GF", "ladder": 2}, "flag", "PREMIERS"],
			[{"runner_up": MY, "finals_tag": "GF"}, "runner_up", "RUNNERS-UP"],
			[{"finals_tag": "PF2"}, "late", "FINALS"], [{"finals_tag": "SF1"}, "late", "FINALS"],
			[{"finals_tag": "QF1"}, "early", "FINALS"], [{"finals_tag": "WC1"}, "early", "FINALS"],
			[{}, "missed", "12TH"], [{"ladder": 18}, "last", "LAST"], [{"ladder": 18, "of": 20}, "missed", "18TH"]]:
		var e := _page(c[0])
		_is(SeasonPoster.ending(e), c[1], "The ending of %s" % str(c[0]))
		_is(SeasonPoster.painted(e), c[2], "The painted words of %s" % str(c[0]))


func _test_last_line() -> void:
	var lost := {"home": "SYD", "away": MY, "score": [81, 77], "tag": "GF"}
	_is(SeasonPosters.how(_page({"runner_up": MY, "finals_tag": "GF"}), lost), "We lost to Sydney by 4 points in the Grand Final.",
			"A lost Grand Final")
	_is(SeasonPosters.how(_page({"flag": true, "finals_tag": "GF"}), {"home": MY, "away": "SYD", "score": [71, 70], "tag": "GF"}),
			"We beat Sydney by 1 point in the Grand Final.", "A flag by a point")
	_is(SeasonPosters.how(_page({"finals_tag": "PF1"}), {"home": MY, "away": "CAR", "score": [60, 91], "tag": "PF1"}),
			"We lost to Carlton by 31 points in a preliminary final.", "A lost preliminary final")
	_is(SeasonPosters.how(_page({"finals_tag": "SF1"}), {"home": MY, "away": "CAR", "score": [70, 70], "tag": "SF1"}),
			"We finished level with Carlton in a semi-final, and they went through because they finished higher on the ladder.",
			"A level final")


func _test_long_year() -> void:
	for c in [["lost_last", {"run": 11}, "We lost our last 11 games."], ["won_first", {"run": 6}, "We won our first 6 games."],
			["lose_run", {"run": 7, "from_round": 9}, "We lost 7 games in a row from Round 9."],
			["surge", {"first_w": 3, "first_l": 7, "first_d": 1, "late_w": 9, "late_n": 12},
					"We won 3 of our first 11 games, then 9 of the next 12."]]:
		_is(SeasonPosters.how(_page({Almanac.ARC_KEY: {"angle": c[0], "facts": c[1]}}), {}), c[2], "The year's line for " + str(c[0]))
	_is(SeasonPosters.how(_page({"w": 0, "l": 23, Almanac.ARC_KEY: {"angle": "lost_first", "facts": {"run": 23}}}), {}), "",
			"A year without a win says it once")
	_is(Array(SeasonPoster.lines(_page({"d": 1, "w": 1}))), ["We won 1 game, lost 14 and drew 1."], "A year with a draw")


## The same page stands its men the same, as many as its ending has, none on another's toes, all on the poster.
func _test_places() -> void:
	for more in [{"flag": true}, {"runner_up": MY}, {"finals_tag": "PF1"}, {"finals_tag": "EF1"}, {}, {"ladder": 18}]:
		for club in ["GEE", "TAS", "CANB"]:
			var m: Dictionary = more.duplicate()
			if m.has("runner_up"):
				m["runner_up"] = club
			var e := _page(m)
			e["club"] = club
			var how: Dictionary = SeasonPoster.ENDS[SeasonPoster.ending(e)]
			var at := SeasonPoster.stood(e)
			_is(at.size(), int(how["men"]), "How many men stand for %s" % str(m))
			_check(str(at) == str(SeasonPoster.stood(e)), "The same page stands them the same")
			var near := INF
			for i in at.size():
				for j in i:
					near = minf(near, (at[i][0] as Vector2).distance_to(at[j][0]))
			_check(near > 0.5, "Two men stand %.2f m apart for %s at %s" % [near, str(m), club])


func _test_kept_at_the_close() -> void:
	var e := _close(1)
	var kept: Dictionary = e[SeasonPosters.KEY]
	_check(bool(e["flag"]) and str(kept["how"]).begins_with("We beat ") and str(kept["how"]).ends_with(" in the Grand Final."),
			"The premiers' page keeps the Grand Final's result (%s)" % str(kept["how"]))
	_is(str(kept["coach"]), "Jo Mercer", "The coach on the poster")
	_is((kept["men"] as Array).size(), SeasonPosters.MEN, "The men kept for the poster")
	var nums := {}
	for p in GameState.my_list:
		nums[int(p["num"])] = true
	_check((kept["men"] as Array).all(func(m): return nums.has(int(m["num"]))), "The men are from your list, by number")
	_is(SeasonPoster.men(e, 11), (kept["men"] as Array).slice(0, 11), "The poster stands the men kept")
	# Through the save's own words and back.
	var back: Dictionary = bytes_to_var(var_to_bytes(e))
	_is(SeasonPosterFrame.file(back), SeasonPosterFrame.file(e), "The picture kept for a page is found again after a load")


## A page from before posters, and one rebuilt from the honour roll, still make a poster.
func _test_old_page() -> void:
	_is(Array(SeasonPoster.lines(_page({"flag": true, "finals_tag": "GF", "w": 18, "l": 5}))),
			["We won 18 games and lost 5 before the finals.", "We won the Grand Final."], "An older premiership")
	_is(Array(SeasonPoster.lines(_page({"finals_tag": "PF1"}))),
			["We won 9 games and lost 14 before the finals.", "We lost in a preliminary final."], "An older final")
	var bare := {"year": 2026, "club": MY, "ladder": 7, "partial": true}
	_is(SeasonPoster.painted(bare), "7TH", "A page with only a ladder place")
	_is(SeasonPoster.lines(bare).size(), 0, "It says nothing it does not know")
	_is(SeasonPoster.men(bare, 13).size(), 13, "It still has men to stand")
	_is(SeasonPoster.men(bare, 13), SeasonPoster.men(bare, 13), "And the same ones each time")


func _test_file_names() -> void:
	var a := _page()
	_check(SeasonPosterFrame.file(a) != SeasonPosterFrame.file(_page({"year": 2032})), "Two seasons keep two pictures")
	_check(SeasonPosterFrame.file(a) != SeasonPosterFrame.file(_page({SeasonPosters.KEY: {"coach": "Jo"}})),
			"The same season in another career keeps its own")


## The premiers stand on every colour of their guernsey, told apart, over a plate dark enough for its white
## words; and the light runs over their poster alone.
func _test_gold() -> void:
	for club in GameDB.CLUB_ORDER + ["TAS", "CANB"]:
		var worn := SeasonPoster.full_colours(club)
		var front := SeasonPosterJumper.front(club)
		_is(worn.size(), (front["inks"] as Array).size(), "%s: a colour for every ink of its jumper" % club)
		_check(SeasonPosterJumper.CLUBS.has(club), "%s: its own jumper is drawn" % club)
		for piece: Array in front["on"]:
			_check(int(piece[0]) < worn.size(), "%s: every shape has its colour" % club)
			_check(not Geometry2D.triangulate_polygon(piece[1]).is_empty(), "%s: every shape can be laid" % club)
			if int(piece[0]) > 0:
				_check(absf((worn[0] as Color).get_luminance() - (worn[int(piece[0])] as Color).get_luminance()) > 0.02
						or absf((worn[0] as Color).h - (worn[int(piece[0])] as Color).h) > 0.1, "%s: its colours are told apart" % club)
		_check(1.05 / (SeasonPoster.plate(club).srgb_to_linear().get_luminance() + 0.05) > 7.0, "%s: white words show on its plate" % club)
	for design in SeasonPosterJumper.DESIGNS:
		_check(GameDB.GUERNSEY_DESIGNS.has(design) and SeasonPosterJumper.CLUBS.has(SeasonPosterJumper.DESIGNS[design]),
				"A made-up club's %s is cut like a real club's" % design)
	var nums := SeasonPoster.men({"year": 2026, "club": MY}, 23).map(func(m): return m["num"])
	_check(nums.all(func(n): return nums.count(n) == 1), "No two men wear one number")
	Feel.test_motion = true
	for flag in [true, false]:
		var frame := SeasonPosterFrame.new(_page({"flag": flag, "finals_tag": "GF"}), 100.0)
		_tree.root.add_child(frame)
		frame._show(Image.create(108, 162, false, Image.FORMAT_RGB8))
		_is(frame.material != null, flag, "Light runs over the poster, a flag %s" % str(flag))
		await _tree.create_timer(1.0).timeout
		if flag:
			_check(float((frame.material as ShaderMaterial).get_shader_parameter("at")) > -0.3, "It moves")
		frame.queue_free()
	Feel.test_motion = false


func _scene(path: String) -> Control:
	var scene: Control = load(path).instantiate()
	_tree.root.add_child(scene)
	await _tree.process_frame
	return scene


func _test_almanac() -> void:
	var now := _close(3)
	GameState.almanac = [_page({"year": int(now["year"]) - 2}), _page({"year": int(now["year"]) - 1, "flag": true}), now]
	var scene := await _scene("res://scenes/AlmanacScene.tscn")
	_is(S.find_all(_tree, "SeasonPoster_*", scene, "Button").size(), 3, "A poster hangs for every season")
	_check(not scene.handle_back(), "Back leaves the almanac while no poster is open")
	_is(await S.tap(_tree, "SeasonPoster_%d" % int(now["year"]), scene), "", "The newest poster takes a press")
	_is(SeasonPosterWall.at(scene), 0, "A press opens the newest")
	_check(S.find(_tree, "PosterAbout", scene) != null, "What else the season's page holds stands with its poster")
	_check(S.find(_tree, "PosterAfter", scene) == null, "There is no season after the newest")
	await S.tap(_tree, "PosterBefore", scene)
	await S.tap(_tree, "PosterBefore", scene)
	_is(SeasonPosterWall.at(scene), 2, "The season before, twice, is the oldest")
	_check(scene.handle_back(), "Back closes the poster")
	_is(SeasonPosterWall.at(scene), -1, "No poster is open then")
	scene.queue_free()
	# One list of your seasons, never both.
	_check(scene.find_child("AlmanacYears", true, false) == null, "The posters are the seasons' only list")
	SeasonPoster.stand_in = false
	if not SeasonPoster.can():
		var plain := await _scene("res://scenes/AlmanacScene.tscn")
		_check(plain.find_child("AlmanacYears", true, false) != null and plain.find_child("SeasonPosters", true, false) == null,
				"A build without the footballers lists the seasons instead")
		plain.queue_free()
	SeasonPoster.stand_in = true


## Beside a poster the season's page leaves out what the poster says, and what has a row of its own.
func _test_said_once() -> void:
	_close(3)
	var scene := await _scene("res://scenes/AlmanacScene.tscn")
	var parts := {"result": "R.", "hero": "H.", "match": "M.", "turn": "T.", "arc": "A.", "legends": "L."}
	_is(Array(scene._untold(_page({"finals_tag": "PF1"}), parts)), ["M.", "T.", "A.", "L."], "A finals season")
	_is(Array(scene._untold(_page({"legends": [{}]}), parts)), ["M.", "T."], "A season without finals, with a farewell")
	parts["turn"] = ""
	parts["match"] = "Jo Kick kicked 44 goals to lead the club."
	_is(Array(scene._untold(_page(), parts)), ["L."], "The leading goalkicker has his row")
	var about: Control = scene._about(_page({"finals_tag": "PF1", "ladder": 3}), 360.0)
	_is((about.find_child("PosterPlace", true, false) as Label).text, "Geelong finished 3rd on the ladder.",
			"A finals side's place on the ladder")
	# The Norm Smith medallist: the page's own, or the honour roll's for a page kept before it was written there.
	var medal := [{"name": "Jo Kick", "club": "BRL"}]
	_is(scene._norm_smith(_page({"norm_smith": medal})), medal[0], "The page's own Norm Smith medallist")
	GameState.honour_roll.append({"year": 1897, "norm_smith": medal})
	_is(scene._norm_smith(_page({"year": 1897})), medal[0], "An older page's, off the honour roll")
	GameState.honour_roll.pop_back()
	_is(scene._norm_smith(_page({"year": 1897})), {}, "And nobody when nobody is known")
	var hero: Control = scene._about(_page({"norm_smith": medal, "season_hero": [{"name": "Al Best", "count": 4}]}), 360.0)
	_check(hero.find_child("NormSmith", true, false) != null and hero.find_child("SeasonHero", true, false) == null,
			"His row stands where our own best player's did")
	hero.free()
	_is(SeasonTale.sentence({"angle": "run_to_flag", "facts": {"run": 16}}, 2031, MY),
			"We won our last 16 games, including the Grand Final.", "A flag at the end of a run")
	_check(about.find_child("Premiers", true, false) != null, "The premiers, when they were another club")
	about.free()
	scene.queue_free()


func _test_review() -> void:
	_close(14)
	GameState.season_awards["presentation_seen"] = true
	var scene := await _scene("res://scenes/SeasonReviewScene.tscn")
	_is(await S.tap(_tree, "ReviewView_poster", scene), "", "The season review has the poster's page")
	await _tree.process_frame
	await _tree.process_frame
	var frame := S.find(_tree, "SeasonPoster", scene) as SeasonPosterFrame
	_check(frame != null and int(frame.entry["year"]) == GameState.season_year, "It shows this season's")
	GameState.almanac.clear()
	scene.call("_build")
	await _tree.process_frame
	_check(S.find(_tree, "ReviewView_poster", scene) == null, "With no page written there is no poster to show")
	scene.queue_free()
