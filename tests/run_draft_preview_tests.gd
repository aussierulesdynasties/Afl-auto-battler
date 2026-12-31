extends SceneTree
## godot --headless --path . --script tests/run_draft_preview_tests.gd
## The draft preview in the finals news (TODO row 165, DraftPreview.gd): filed
## once, after the finals' first week; ten different men of this year's class;
## every bio true to the man's own DNA and ratings, in the game's words and
## with no number; nothing else in the game moved by it; kept by a save; and
## drawn whole on the news page on a phone and a PC, that week and after.
## No match is played: the finals' first week is staged. Seeded by design.

const SUITE_SEED := 1652
## Made-up classes the bios are read over.
const CLASSES := 12
const READ := 40

var _state: Node
var _db: Node
var _dp: GDScript
var _nf: GDScript
var _profile: GDScript
var _dna: GDScript
var _copy: GDScript
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _run() -> void:
	await process_frame
	_dp = load("res://scripts/state/DraftPreview.gd")
	_nf = load("res://scripts/ui/NewsFront.gd")
	_profile = load("res://scripts/sim/PlayerProfile.gd")
	_dna = load("res://scripts/sim/PlayerDNA.gd")
	_copy = load("res://scripts/core/CopyRules.gd")
	_state = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_state.autosave_enabled = false
	_state.save_path = "user://test_draft_preview.save"
	_state.settings_path = "user://test_draft_preview.cfg"
	_state.delete_saved_career()
	await _t("_test_filed_once")
	await _t("_test_moves_nothing")
	await _t("_test_bios_are_true")
	await _t("_test_words")
	await _t("_test_every_dna_and_rating")
	await _t("_test_draft_night")
	await _t("_test_save")
	await _t("_test_page", [Vector2i(320, 640), false])
	await _t("_test_page", [Vector2i(390, 844), false])
	await _t("_test_page", [Vector2i(1280, 720), true])
	_state.delete_saved_career()
	print(Ran.line("Draft preview", self))
	for f in _failures:
		print("  FAIL: " + f)
	quit(1 if not _failures.is_empty() else 0)


## A career whose home-and-away season is over, with a made-up ladder.
func _season_end() -> void:
	_state.reset()
	_state.career_seed = SUITE_SEED
	_state.replay_seed = SUITE_SEED
	_state.start_season("FRE", _db.club_list("FRE"))
	var sea = _state.season
	var codes: Array = sea.ladder.keys()
	for i in codes.size():
		sea.ladder[codes[(i * 7) % codes.size()]]["w"] = codes.size() - i
	sea.recalc_ladder()
	sea.round_index = sea.fixture.size()
	_state.last_phase = "regular"
	_state.ensure_finals()


func _after(phase: String, label: String) -> void:
	_state.last_phase = phase
	_state.last_label = label
	_dp.after_round(_state)


func _filed() -> Array:
	return _state.news.filter(func(n): return str(n.get("kind", "")) == _dp.KIND)


func _test_filed_once() -> void:
	_season_end()
	_after("regular", "Round 24")
	_check(_filed().is_empty(), "Nothing while the home-and-away season runs")
	_after("finals", "Wildcard Round")
	_check(_filed().size() == 1, "The article is in the news after the finals' first week")
	if _filed().is_empty():
		return
	var it: Dictionary = _filed()[0]
	_check(str(it["by"]) == "Pal Threemey", "Pal Threemey wrote it (%s)" % str(it["by"]))
	_check(int(it["year"]) == _state.season_year and str(it["when"]) == "Wildcard Round", "Dated by its week")
	var picks: Array = it["picks"]
	_check(picks.size() == 10, "Ten picks (%d)" % picks.size())
	var men: Array = _dp.order(_state, _dp.prospects(_state))
	var ids := {}
	for i in men.size():
		ids[str(men[i]["id"])] = true
		_check(_state.draftee_pool.has(men[i]), "Pick %d is in this year's class" % (i + 1))
		_check(str(picks[i]["name"]) == _db.player_display_name(men[i]), "The same season calls the same name at %d" % (i + 1))
		_check(str(it["text"]).contains("%d. %s" % [i + 1, str(picks[i]["name"])]), "The plain line has pick %d" % (i + 1))
	_check(ids.size() == 10, "Nobody is called twice")
	_after("finals", "Semi Finals")
	_check(_filed().size() == 1, "Once a season")


## The article is words: no prospect, club or pick is any different for it.
func _test_moves_nothing() -> void:
	_season_end()
	var before := var_to_str([_state.draftee_pool, _state.pick_owner, _state.expansion, _state.season.ladder])
	var lists := hash(var_to_str(_state.season.lists))
	_after("finals", "Wildcard Round")
	_check(_filed().size() == 1, "The article was filed")
	_check(var_to_str([_state.draftee_pool, _state.pick_owner, _state.expansion, _state.season.ladder]) == before,
			"The class, the picks, the new clubs and the ladder are as they were")
	_check(hash(var_to_str(_state.season.lists)) == lists, "Every list is as it was")
	_check(_state.draft == null, "No draft was opened")


## Each made-up class's first READ.
func _classes() -> Array:
	var out := []
	for i in CLASSES:
		out.append(load("res://scripts/sim/Prospects.gd").generate_class(2027 + i, SUITE_SEED + i).slice(0, READ))
	return out


## Every claim in a bio is read back against the man himself.
func _test_bios_are_true() -> void:
	var read := 0
	var knocked := 0
	for cls in _classes():
		for i in cls.size():
			var p: Dictionary = cls[i]
			var said: String = _dp.bio(p, i)
			var his: Array = _dna.of(p).map(func(d): return _dna.name_of(d))
			for n in _dp.PLAYS:
				if said.contains(n):
					_check(his.has(n), "%s: he has the DNA the bio gives him (%s)" % [p["id"], n])
			_check(his.is_empty() or said.contains(str(his[0])), "%s: his DNA is in his bio" % p["id"])
			var s: Dictionary = _dp.skills(p)
			var judged: Array = _profile.rated_on(p)
			var at := func(k): return _profile.percentile(p, str(k))
			for r in s["best"]:
				_check(_dp.DOES[r["key"]].any(func(w): return said.contains(w)), "%s: %s is told" % [p["id"], r["key"]])
			_check(judged.all(func(k): return at.call(k) <= at.call(s["best"][0]["key"])), "%s: nothing he is judged on beats his best" % p["id"])
			if str(s["worst"]) != "":
				knocked += 1
				_check(at.call(s["worst"]) < _profile.WEAK_SHARE, "%s: his knock is in the bottom quarter" % p["id"])
				_check(_dp.LACKS[s["worst"]].any(func(w): return said.contains(w)), "%s: his knock is told" % p["id"])
			var strong: bool = said.contains("would hold up in the AFL now")
			_check(not strong or at.call(s["best"][0]["key"]) >= 0.7, "%s: only a top-third rating holds up in the AFL" % p["id"])
			read += 1
	_check(read == CLASSES * READ, "Every bio was read (%d)" % read)
	_check(knocked > 0, "Some have a knock (%d)" % knocked)


## The game's words, nobody's numbers, and no two alike in one article.
func _test_words() -> void:
	var digits := RegEx.create_from_string("[0-9]")
	for cls in _classes():
		var a: Dictionary = _dp.article(cls.slice(0, 10), 2027)
		var bios := {}
		for pick in a["picks"]:
			var said := str(pick["bio"])
			bios[said] = true
			_check(_copy.check(said).is_empty(), "No banned word: %s %s" % [_copy.check(said), said])
			_check(digits.search(said.replace("inside 50", "")) == null, "No number in a bio: %s" % said)
			_check(not said.contains("  ") and said.ends_with("."), "Whole sentences: %s" % said)
			_check(_copy.check(str(pick["facts"])).is_empty() and str(pick["facts"]).contains(" cm"), "Who he is: %s" % pick["facts"])
		_check(bios.size() == 10, "Ten different bios (%d)" % bios.size())
		for k in ["headline", "standfirst", "text"]:
			_check(_copy.check(str(a[k])).is_empty(), "No banned word in the %s: %s" % [k, a[k]])


func _test_every_dna_and_rating() -> void:
	for n in _db.DNA_NAMES:
		_check((_dp.PLAYS.get(str(n), []) as Array).size() >= 2, "%s has its words" % n)
	var weights: Dictionary = load("res://scripts/sim/Rating.gd").WEIGHTS
	for apos in weights:
		for key in weights[apos]:
			if float(weights[apos][key]) / 100.0 >= _profile.MIN_WEIGHT:
				_check(_dp.DOES.has(key) and _dp.LACKS.has(key), "%s, which a %s is judged on, has its words" % [key, apos])


## A small National Draft with the preview's first name set to `first`: each club
## has `spots` places (8 when not named) and we pass on him at `ours`.
func _night(first: String, ours: Array, spots := {}, slices := false) -> Object:
	var clubs := ["ADE", "BRL", "CAR", "COL", "ESS", "FRE", "GEE", "GCS"]
	var order := clubs.duplicate()
	order.erase("FRE")
	order.insert(ours[0], "FRE")
	var sizes := {}
	var counts := {}
	for c in clubs:
		sizes[c] = 44 - int(spots.get(c, 8))
		counts[c] = {"RUCK": 2, "MID": 10, "DEF": 12, "FWD": 12}
	var men: Array = load("res://scripts/sim/Prospects.gd").generate_class(2027, SUITE_SEED).slice(0, 60)
	var d = load("res://scripts/sim/Draft.gd").build_intake(men, clubs, order, SUITE_SEED, sizes, counts)
	d.preview_first = first
	d.user_club = "FRE"
	for at in ours.slice(1):
		d.pick_sequence[at] = "FRE"
	d.hold_rivals = slices
	while d.pick_index < 8:
		if d.is_user_turn():
			for p in d.pool:
				if str(p["id"]) != first and d._draft_pick("FRE", p):
					break
		elif slices:
			while not d.rivals_step(200):
				pass
		else:
			d.auto_until_user_turn()
	d.hold_rivals = false
	return d


func _at(d: Object, id: String) -> int:
	for e in d.pick_history:
		if str(e["player_id"]) == id:
			return int(e["pick"])
	return 0


func _test_draft_night() -> void:
	var plain = _night("", [7])
	var calls := func(d): return d.pick_history.slice(0, 5).map(func(e): return str(e["player_id"]))
	var far := ""
	for p in plain.pool:
		if not plain.picked.has(str(p["id"])) and str(p["role"]) != "RUCK":
			far = str(p["id"])
	_check(far != "" and _at(plain, far) == 0, "A man nobody called")
	var top: String = calls.call(plain)[0]
	_check(calls.call(_night(top, [7])) == calls.call(plain), "The same night when he goes anyway")
	var night = _night(far, [7])
	_check(_at(night, far) == 5, "Called at %d" % _at(night, far))
	_check(calls.call(night).slice(0, 4) == calls.call(plain).slice(0, 4), "The four before him are as they were")
	_check(_at(_night(far, [7], {}, true), far) == 5, "The same when the rivals pick a slice at a time")
	_check(_at(_night(far, [4]), far) == 4, "Our pick at five")
	_check(_at(_night(far, [2, 3, 4]), far) == 2, "Our picks at three, four and five")
	_check(_at(_night(far, [7], {"ESS": 0}), far) == 4, "A full list at five")
	_check(load("res://scripts/state/CareerSave.gd").object_vars(night).get("preview_first") == far, "A save keeps it")
	_season_end()
	_check(_dp.first_id(_state) == "", "Nothing before the article runs")
	_after("finals", "Wildcard Round")
	_check(_dp.first_id(_state) == str(_dp.order(_state, _dp.prospects(_state))[0]["id"]), "The article's first name is remembered")


func _test_save() -> void:
	_season_end()
	_after("finals", "Wildcard Round")
	var was := var_to_str(_filed())
	_check(_filed().size() == 1, "The article was filed")
	_check(_state.save_career(), "Saves")
	_state.news = []
	_check(_state.load_career(), "Loads")
	_check(_filed().size() == 1 and str(_filed()[0]["picks"][9]["bio"]) == str(str_to_var(was)[0]["picks"][9]["bio"]), "The article is as it was")
	_after("finals", "Semi Finals")
	_check(_filed().size() == 1, "Not filed again after a load")


## The page the coach opens: his ten in order, on the page that week and the next, gone next season.
func _test_page(size: Vector2i, wide: bool) -> void:
	root.size = size
	_season_end()
	_after("finals", "Wildcard Round")
	_check(_filed().size() == 1, "The article was filed")
	var picks: Array = _filed()[0]["picks"]
	for later in [false, true]:
		if later:
			_state.last_label = "Semi Finals"
			_state.add_news("game", "Someone kicked 9 goals for Geelong against Sydney.")
		var body := VBoxContainer.new()
		body.size = Vector2(size.x - 40, size.y)
		root.add_child(body)
		_nf.fill(body, _state.news, "FRE", wide)
		for i in 4:
			await process_frame
		var art: Node = body.find_child("DraftPreview", true, false)
		_check(art != null, "The article is on the page (%s)" % ("a week on" if later else "its own week"))
		if art != null:
			for i in 10:
				var card: Control = art.find_child("PreviewPick_%d" % (i + 1), true, false)
				_check(card != null and (card.find_child("PickNumber", true, false) as Label).text == str(i + 1)
						and (card.find_child("PickName", true, false) as Label).text == str(picks[i]["name"])
						and (card.find_child("PickBio", true, false) as Label).text == str(picks[i]["bio"]), "Pick %d is drawn whole" % (i + 1))
				_check(card != null and card.get_global_rect().end.x <= size.x, "Pick %d fits %d wide" % [i + 1, size.x])
		body.queue_free()
		await process_frame
	var next: Array = [{"year": _state.season_year + 1, "when": "Round 1", "kind": "club", "text": "A new season."}] + _state.news
	_check(_nf.preview_of(next).is_empty(), "Next season's page has moved on")
