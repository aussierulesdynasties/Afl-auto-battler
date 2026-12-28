extends SceneTree
## godot --headless --path . --script tests/run_family_tests.gd
## Family ties in the bio (data/player_relations.csv): the line on the profile
## and the draft card, both directions, a relative outside the game, a real
## tap through to the relative, and no effect on the simulation.
## Seeded by design: the draft is built with an explicit seed (12345).

const Tap := preload("res://tests/tap.gd")
const BENJI_ID := "D2026_50"

## The screens' controls, by name, in one place (tests/screens).
const DraftBoard := preload("res://tests/screens/draft_board.gd")
const Sheets := preload("res://tests/screens/sheets.gd")

var _state: Node
var _rel
var _sheet_script
var _db: Node
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_state.autosave_enabled = false
	_state.save_path = "user://test_career.save"
	_state.settings_path = "user://test_settings.cfg"
	# First-visit intros have their own suite; here every screen is a return visit.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_db = root.get_node("GameDB")
	_rel = load("res://scripts/core/PlayerRelations.gd")
	_sheet_script = load("res://scripts/ui/PlayerSheet.gd")
	# A fixed career, and no generated families in the pools for the sourced
	# checks below: reset() otherwise draws an unseeded career seed, and a
	# generated 2027 prospect may be given Jacob a third brother (CI 38555073319).
	# The generated families have their own checks further down.
	_state.replay_seed = 2027
	_state.reset()
	for pool_arr in [_state.draftee_pool, _db.late_draftees]:
		for q in pool_arr:
			q.erase("family")
			q.erase("family_real_last")
	root.size = Vector2i(390, 844)
	_rel.set_rows_for_test(null)

	await _t("_test_relations")
	await _t("_test_father_son_sons")
	await _t("_test_retired_fathers_only")
	await _t("_test_sons_inherit_dna")
	await _t("_test_real_sons_inherit_dna")
	_state.replay_seed = 0
	print(Ran.line("Family", self))
	for f in _failures:
		print("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)


## Father-son sons in generated classes (row 214 part C; director 2026-12-06:
## "About 4 a year, as real"): a man with 100 games for a club has his sons
## tied to it, every club alike, and a class holds about four.
func _test_father_son_sons() -> void:
	var fties = load("res://scripts/sim/FamilyTies.gd")
	var pros = load("res://scripts/sim/Prospects.gd")
	_check(fties.fs_clubs({"stints": [["FIT", 1990, 1995, 60], ["BRL", 1996, 2000, 50], ["CAR", 2001, 2004, 99]]}) == ["BRL"],
			"Fitzroy's games count for Brisbane: 110 there makes a father-son club, 99 at Carlton does not")
	var active: Array = _db.active_clubs(2030)
	var fathers: Array = []
	for i in 200:
		fathers.append({"id": "fs_dad_%d" % i, "age": 42.0 + float(i % 14), "club": str(active[i % active.size()]),
				"retired": true, "generic": "Sam Dad%d" % i, "real": "", "basketball": 0,
				"fs": [str(active[i % active.size()])]})
	var sons := 0
	var bad := ""
	var clubs := {}
	for y in range(2030, 2050):
		var cls: Array = pros.generate_class(y, 777)
		sons += int(fties.assign_fs(cls, y, 777, fathers, active))
		for p in cls:
			if str(p.get("tied_type", "")) != "FS":
				continue
			var dad := ""
			for t in p.get("family", []):
				if str(t.get("relation", "")) == "son of":
					dad = str(t.get("id", ""))
			var want := str(active[int(dad.trim_prefix("fs_dad_")) % active.size()]) if dad != "" else "-"
			clubs[str(p["tied_club"])] = true
			if str(p["tied_club"]) != want or int(p.get("draft_year", 0)) != y:
				bad = "%s tied to %s, father %s (%d)" % [str(p.get("id", "")), str(p["tied_club"]), dad, y]
	var a_year := float(sons) / 20.0
	_check(a_year >= 3.0 and a_year <= 5.0, "About four father-son sons a class (%.1f a year over 20)" % a_year)
	_check(bad == "", "Each is tied to his father's club, in his own draft year (%s)" % bad)
	_check(clubs.size() >= 10, "Sons come up across the league, not at one club (%d clubs)" % clubs.size())


## Who may be a made-up son's father (director, 2026-12-07: "Retired, real
## ages, plus past greats"): never a man on a list, at least 25 years older
## than the son and no older than 56; the past greats of data/past_fathers.csv
## are fathers from the first class, each son tied to a club his father
## played 100 games for.
func _test_retired_fathers_only() -> void:
	var fties = load("res://scripts/sim/FamilyTies.gd")
	var past = load("res://scripts/sim/PastFathers.gd")
	var pros = load("res://scripts/sim/Prospects.gd")
	# The file: real men, read from the legacy data (tools/past_fathers/build.py).
	_check(past.count() >= 800, "The past fathers file loads (%d men)" % past.count())
	_check(str(past.card("past_Nathan_Buckley").get("real_name", "")) == "Nathan Buckley"
			and past.card("past_nobody").is_empty(), "A past father is known by his real name")
	var year0: int = _db.START_YEAR
	var by_id := {}
	for e in past.entries(year0, _db.DATA_SEASON):
		by_id[str(e["id"])] = e
	var bucks: Dictionary = by_id.get("past_Nathan_Buckley", {})
	_check(not bucks.is_empty() and bucks["fs"] == ["COL"] and bool(bucks["retired"])
			and float(bucks["age"]) > 55.0 and float(bucks["age"]) < 56.0,
			"Nathan Buckley (born July 1972, 260 games for Collingwood, 20 for Brisbane) is a Collingwood father of 55 on draft night 2027: %s" % str(bucks))
	_check(by_id.get("past_Michael_Voss", {}).get("fs", []) == ["BRL"],
			"Michael Voss's Bears games count for Brisbane")
	# Director 2026-12-20: "if they already have real sons in the afl, you cant just add extra fictional ones".
	_check(not past.card("past_Peter_Daicos").is_empty() and not by_id.has("past_Peter_Daicos")
			and not by_id.has("past_Todd_Viney") and by_id.has("past_Nathan_Buckley"),
			"Peter Daicos (Josh and Nick) and Todd Viney (Jack) have real AFL sons, so they father no made-up son")
	# Director 2026-12-20 "Yes, dad's DNA": every man who can father a made-up son has the DNA he played; his
	# approval-page picks win (Buckley's four are his), and a man with a real son has none on file.
	var no_dna := 0
	for id in by_id:
		for name in past.dna(id):
			_check(_db.DNA_NAMES.has(name), "%s's DNA %s is one of the 19" % [id, name])
		if past.dna(id).is_empty() and int(past.dob(id).left(4)) >= 1971:
			no_dna += 1
	_check(no_dna == 0, "Every past father born 1971 or later has his DNA (%d without)" % no_dna)
	_check(past.dna("past_Nathan_Buckley") == ["Contested Bull", "Two Way Runner", "Mosquito", "Goalsneak"],
			"Nathan Buckley played the DNA the director picked: %s" % str(past.dna("past_Nathan_Buckley")))
	_check(past.dna("past_Peter_Daicos").is_empty() and past.dna("past_nobody").is_empty(),
			"A man with real sons, or no such man, has no DNA on file")
	_check(past.entries(year0, 2006).filter(func(e): return str(e["id"]) == "past_Michael_Voss").is_empty(),
			"A career that starts before he retired (2006) does not hold him as a past father")
	var listed := {}
	for q in _db.players + _db.list_additions:
		listed[_rel.key(str(q.get("first", "")), str(q.get("last", "")), str(q.get("dob", "")))] = true
	var twice := 0
	for id in by_id:
		var c: Dictionary = past.card(id)
		if listed.has(_rel.key(str(c["first"]), str(c["last"]), str(past.dob(id)))):
			twice += 1
	_check(past.entries(year0, _db.DATA_SEASON, listed).size() == by_id.size() and twice == 0,
			"No past father is also on a list")
	# A still-listed man of the right age is never a father; the same man retired is.
	var old_hand := {"id": "old_1", "age": 44.0, "club": "GEE", "retired": false, "generic": "Pat Hand",
			"real": "", "basketball": 0, "fs": ["GEE"]}
	_check(not fties.can_father(old_hand, 18.0), "A man of 44 still on a list cannot be a father")
	old_hand["retired"] = true
	_check(fties.can_father(old_hand, 18.0), "The same man retired can")
	old_hand["age"] = 42.9
	_check(not fties.can_father(old_hand, 18.0), "A retired man 24.9 years older than the son cannot")
	old_hand["age"] = 56.1
	_check(not fties.can_father(old_hand, 18.0), "Nor a man over 56")

	# The real pool, 20 classes from the first: everyone on a 2026 list (ageing,
	# never retiring: the worst case for a listed father) and the past greats.
	var active: Array = _db.active_clubs(year0)
	var bad := ""
	var sons := 0
	var bio_sons := 0
	var first_sons := 0
	var brothers := 0
	var same := true
	var cand := {}
	for y in range(year0, year0 + 20):
		var entries: Array = fties.listed_entries(_db.players, float(y - year0))
		entries.append_array(past.entries(y, _db.DATA_SEASON, listed))
		var info := {}
		for e in entries:
			info[str(e["id"])] = e
		cand[y] = entries.filter(func(e): return fties.can_father(e, 18.0) and not (e["fs"] as Array).is_empty()).size()
		var cls: Array = pros.generate_class(y, 4242)
		# The same class again (a second generate_class draws new names, so a copy).
		var twin: Array = cls.duplicate(true)
		fties.assign(cls, y, 4242, entries)
		var made: int = fties.assign_fs(cls, y, 4242, entries, active)
		fties.assign(twin, y, 4242, entries)
		fties.assign_fs(twin, y, 4242, entries, active)
		sons += made
		if y == year0:
			first_sons = made
		for i in cls.size():
			var p: Dictionary = cls[i]
			if JSON.stringify(p.get("family", [])) != JSON.stringify(twin[i].get("family", [])) \
					or str(p.get("tied_club", "")) != str(twin[i].get("tied_club", "")):
				same = false
			for t in p.get("family", []):
				if str(t["relation"]) == "brother":
					brothers += 1
					continue
				bio_sons += 1
				var dad: Dictionary = info[str(t["id"])]
				if not bool(dad["retired"]) or not str(dad["id"]).begins_with("past_"):
					bad = "%d: %s is the son of %s, who is on a list" % [y, p["id"], dad["id"]]
				elif float(dad["age"]) - float(p["age"]) < 25.0 or float(dad["age"]) > 56.0:
					bad = "%d: father %s is %.1f, son %.1f" % [y, dad["id"], dad["age"], p["age"]]
				elif str(p.get("tied_type", "")) == "FS" and not (dad["fs"] as Array).has(str(p["tied_club"])):
					bad = "%d: %s tied to %s, father %s played 100 for %s" % [y, p["id"], p["tied_club"], dad["id"], dad["fs"]]
				elif not _db.player_display_name(p).ends_with(" " + str(dad["real"])):
					bad = "%d: %s does not carry his father's surname %s" % [y, _db.player_display_name(p), dad["real"]]
	print("FATHERS candidates %d: %d, %d: %d; father-son sons %d in 20 classes (%.2f a class), first class %d; bio sons %d, brothers %d"
			% [year0, cand[year0], year0 + 5, cand[year0 + 5], sons, float(sons) / 20.0, first_sons, bio_sons, brothers])
	_check(bad == "", "20 classes: every father is retired, 25 or more years older and 56 at most, and his son is tied to his club (%s)" % bad)
	_check(first_sons >= 1, "Past greats father sons in the first class (%d)" % first_sons)
	_check(float(sons) / 20.0 >= 3.0 and float(sons) / 20.0 <= 5.0,
			"About four father-son sons a class with the real pool (%.2f a class over 20)" % (float(sons) / 20.0))
	_check(brothers > 0, "Listed men are still brothers (%d)" % brothers)
	_check(same, "The same year and seed give the same fathers and clubs")

	# With no retired father of the right age, no son is made: no falling back on the listed.
	var only_listed: Array = fties.listed_entries(_db.players, 12.0)
	var none_cls: Array = pros.generate_class(year0 + 12, 4242)
	fties.assign(none_cls, year0 + 12, 4242, only_listed)
	var none_made: int = fties.assign_fs(none_cls, year0 + 12, 4242, only_listed, active)
	var none_sons := 0
	for p in none_cls:
		for t in p.get("family", []):
			if str(t["relation"]) == "son of":
				none_sons += 1
	_check(none_made == 0 and none_sons == 0, "With only listed men (some past 43) there are no sons at all (%d, %d)" % [none_made, none_sons])

	# In a career: the first class is built from the game's own pool, and a son's bio names the past great.
	_state.replay_seed = 2027
	_state.reset()
	var in_game: Array = _state._family_entries(_db.players, 0.0, year0)
	var first: Array = pros.generate_class(year0, 99)
	fties.assign(first, year0, 99, in_game)
	fties.assign_fs(first, year0, 99, in_game, active)
	var shown := ""
	for p in first:
		if str(p.get("tied_type", "")) == "FS":
			shown = _rel.line(p)
			var dad_id := str(p["family"][0]["id"])
			_check(dad_id.begins_with("past_") and shown.begins_with("Son of " + str(past.card(dad_id)["real_name"]) + " (former "),
					"A first-class son's bio names his father, a past great: " + shown)
			break
	_check(shown != "", "The career's own pool gives the first class a father-son son")
	var pool_bad := ""
	for p in _state.draftee_pool + _db.late_draftees:
		for t in p.get("family", []):
			if str(t.get("relation", "")) == "son of" and bool(p.get("generated", false)) and not str(t["id"]).begins_with("past_"):
				pool_bad = "%s is the son of %s" % [p["id"], t["id"]]
	_check(pool_bad == "", "The career's first class holds no son of a listed man (%s)" % pool_bad)


## Brothers and families: the shipped rows, both ways round, generated ties and the save (the checks written in _run).
func _test_relations() -> void:
	var jacob: Dictionary = _rel.find("Jacob", "van Rooyen", "2003-04-16").get("p", {})
	var benji: Dictionary = _rel.find("Benji", "van Rooyen", "2008-09-17").get("p", {})
	var jack: Dictionary = _rel.find("Jack", "Henry", "1998-08-29").get("p", {})
	var oliver: Dictionary = _rel.find("Oliver", "Henry", "2002-07-29").get("p", {})
	_check(not jacob.is_empty() and not benji.is_empty() and not jack.is_empty() and not oliver.is_empty(),
			"The four shipped players are in the game")

	# Every shipped row finds its players, and its line names the other person:
	# a wrong date of birth would otherwise be ignored without a word.
	var csv := FileAccess.open("res://data/player_relations.csv", FileAccess.READ)
	var head := csv.get_csv_line()
	var shipped := 0
	while not csv.eof_reached():
		var c := csv.get_csv_line()
		if c.size() < head.size() or c[0] == "":
			continue
		shipped += 1
		var who: Dictionary = _rel.find(c[0], c[1], c[2])
		_check(not who.is_empty(), "Row %s %s finds his player (%s)" % [c[0], c[1], c[2]])
		if who.is_empty():
			continue
		var l: String = _rel.line(who["p"])
		_check(l.contains("%s %s" % [c[5], c[6]]), "Row %s %s: his line names %s %s: %s" % [c[0], c[1], c[5], c[6], l])
		if c[7] != "":
			_check(not _rel.find(c[5], c[6], c[7]).is_empty(), "Row %s %s: %s %s is in the game" % [c[0], c[1], c[5], c[6]])
		print("LINE ", c[0], " ", c[1], " | ", l, " | ", c[10])
	_check(shipped >= 28, "The verified rows are in the file (%d)" % shipped)

	# Both ways round: the shipped file.
	_check(_rel.line(benji) == "Brother of Jacob van Rooyen (Melbourne)",
			"Benji's bio: " + _rel.line(benji))
	_check(_rel.line(jacob) == "Brother of Benji van Rooyen (2026 draft prospect)",
			"Jacob's bio: " + _rel.line(jacob))
	_check(_rel.line(jack) == "Brother of Oliver Henry (teammate)",
			"Jack's bio: " + _rel.line(jack))
	_check(_rel.line(oliver) == "Brother of Jack Henry (teammate)",
			"Oliver's bio: " + _rel.line(oliver))

	# Absent otherwise: a player with no row, and a generated one.
	var nobody: Dictionary = _db.players[5]
	_check(_rel.line(nobody) == "", "A player with no row has no family line")
	var gen := jack.duplicate(true)
	gen["generated"] = true
	_check(_rel.line(gen) == "", "A generated player has no family line")

	# Nothing is stored on the player.
	var keys_before := jack.keys().size()
	_rel.ties(jack)
	_check(jack.keys().size() == keys_before, "Reading ties adds nothing to the player (old saves load)")

	# A relative who is not in the game still shows by name; club words.
	_rel.set_rows_for_test([
		{"first": "Jack", "last": "Henry", "dob": "1998-08-29", "club": "GEE", "relation": "son of",
				"other_first": "Fred", "other_last": "Nobody", "other_dob": "", "other_club": "COL",
				"other_games": "212"},
		{"first": "Jack", "last": "Henry", "dob": "1998-08-29", "club": "GEE", "relation": "grandson of",
				"other_first": "Old", "other_last": "Timer", "other_dob": "", "other_club": "HAW",
				"other_games": ""},
		{"first": "Jack", "last": "Henry", "dob": "1998-08-29", "club": "GEE", "relation": "twin brother",
				"other_first": "Tim", "other_last": "Henry", "other_dob": "", "other_club": "",
				"other_games": ""},
	])
	var line: String = _rel.line(jack)
	_check(line == "Son of Fred Nobody (212 games, Collingwood) · Grandson of Old Timer (former Hawthorn)"
			+ " · Twin brother of Tim Henry", "Outside the game, several ties: " + line)
	_check(_rel.line(oliver) == "", "A one-way row about someone outside the game does not touch others")
	_rel.set_rows_for_test(null)

	# No effect on the simulation: nothing in sim or state reads it, and a seeded draft
	# board is the same with the file and with none.
	var board_with := _board_hash()
	_rel.set_rows_for_test([])
	var board_without := _board_hash()
	_rel.set_rows_for_test(null)
	_check(board_with == board_without, "A seeded draft board is identical with and without the file")
	# That no sim or state script names PlayerRelations is a static lint: tools/lint/boundaries.py.

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	# The profile: line shown, and a real tap on the relative opens his own profile.
	var sheet: Control = _sheet_script.open(host, benji)
	await _settle()
	var tie: Control = Sheets.profile_family_tie(self, 0, sheet, true)
	_check(tie != null, "Benji's profile has the relative as a button")
	if tie != null:
		await Sheets.turn_profile(self, "club", sheet)
		var why: String = await Tap.tap(tie)
		await _settle()
		_check(why == "", "Real tap on the relative's name: " + why)
		var opened: bool = host.get_child_count() == 2 and _has_text(host.get_child(1), "Benji van Rooyen") 				and _has_text(host.get_child(1), "Brother of")
		_check(opened, "Tapping opens Jacob's profile, which says brother of Benji")
	for s in host.get_children():
		s.queue_free()
	await _settle()
	var plain: Control = _sheet_script.open(host, nobody)
	await _settle()
	_check(Sheets.profile_family_ties(self, plain, true) == null, "No family line on a profile without a tie")
	plain.queue_free()

	# The draft card, under the Ranked line.
	_state.replay_seed = 2027
	_state.begin_real_lists()
	var ui: Control = load("res://scenes/DraftScene.tscn").instantiate()
	root.add_child(ui)
	await _settle()
	ui.call("_on_club_chosen", "COL")
	await _settle()
	ui.call("_open_player", BENJI_ID)
	await _settle()
	var card: Control = DraftBoard.detail(self, ui, true)
	var ft: Control = DraftBoard.detail_family_ties(self, card, true) if card != null else null
	_check(ft != null, "Benji's draft card has the family line")
	if ft != null:
		var body := ft.get_parent()
		var ranked := -1
		for i in range(body.get_child_count()):
			var c := body.get_child(i)
			if c is Label and (c as Label).text.begins_with("Ranked 50th"):
				ranked = i
		_check(ranked >= 0 and body.get_child(ranked + 1) == ft, "The family line sits under the Ranked line")
		_check(_has_text(ft, "Brother of") and _has_text(ft, "Jacob van Rooyen"), "The card says brother of Jacob van Rooyen")
	ui.call("_close_player")
	await _settle()
	ui.call("_open_player", str(_state.draft.pool[0]["id"]))
	await _settle()
	var card1: Control = DraftBoard.detail(self, ui, true)
	_check(card1 != null and DraftBoard.detail_family_ties(self, card1, true) == null,
			"A draft card with no tie has no family line")

	# Inside a career: a prospect still in the draft pool keeps his note, and a
	# relative who has left every list (retired) is "former <club>", never found
	# at his 2026 club from the database.
	var jacob_c: Dictionary = _rel.find("Jacob", "van Rooyen", "2003-04-16").get("p", {})
	_check(_rel.line(jacob_c) == "Brother of Benji van Rooyen (2026 draft prospect)",
			"In a career's draft, Jacob's bio: " + _rel.line(jacob_c))
	var oli: Dictionary = _rel.find("Oliver", "Henry", "2002-07-29")
	var oli_list: Array = _state.league_lists.get(str(oli.get("club", "")), [])
	var oli_at: int = oli_list.find(oli.get("p", {}))
	_check(oli_at >= 0, "Oliver Henry is on his career list")
	if oli_at >= 0:
		oli_list.remove_at(oli_at)
		var jack_c: Dictionary = _rel.find("Jack", "Henry", "1998-08-29").get("p", {})
		_check(_rel.find("Oliver", "Henry", "2002-07-29").is_empty()
				and _rel.line(jack_c) == "Brother of Oliver Henry (former Geelong)",
				"A retired relative reads 'former' in a career: " + _rel.line(jack_c))
		oli_list.insert(oli_at, oli["p"])

	# --- Generated families (bio only) ---
	var fties = load("res://scripts/sim/FamilyTies.gd")
	var pros = load("res://scripts/sim/Prospects.gd")
	var seed_ := 777
	var pseudo: Array = []   # {id, age0, year0, club, generic, real_name, last}
	for q in _db.players:
		pseudo.append({"id": str(q["id"]), "age0": float(q["age"]), "year0": 2026, "club": str(q["club"]),
				"generic_name": str(q.get("generic_name", "")), "real_name": str(q.get("real_name", "")),
				"last": str(q.get("last", ""))})
	var cards := {}
	var sons := 0
	var brothers := 0
	var bad := ""
	var same_again := true
	var total_kids := 0
	var twin_ties := 0
	for y in range(2027, 2047):
		var live: Array = []
		for e in pseudo:
			var d: Dictionary = e.duplicate()
			d["age"] = float(e["age0"]) + float(y - int(e["year0"]))
			live.append(d)
		var entries: Array = fties.listed_entries(live, 0.0)
		for e in live:
			if float(e["age"]) >= 38.0:
				cards[e["id"]] = {"age": e["age"], "year": y, "club": e["club"], "generic_name": e["generic_name"],
						"real_name": e["real_name"], "last": e["last"]}
		for e in live:
			if cards.has(e["id"]):
				pseudo = pseudo.filter(func(z): return z["id"] != e["id"])
		var cls: Array = pros.generate_class(y, seed_)
		# The same year and seed again, in the later years where retired fathers give ties.
		var twin: Array = pros.generate_class(y, seed_) if y >= 2042 else []
		var ret: Array = fties.retired_entries(cards, y)
		var all_entries := entries.duplicate()
		all_entries.append_array(ret)
		fties.assign(cls, y, seed_, all_entries)
		if not twin.is_empty():
			fties.assign(twin, y, seed_, all_entries)
		var ages := {}
		for e in all_entries:
			ages[e["id"]] = float(e["age"])
		for i in range(cls.size()):
			total_kids += 1
			if not twin.is_empty():
				twin_ties += (twin[i].get("family", []) as Array).size()
				if JSON.stringify(cls[i].get("family", [])) != JSON.stringify(twin[i].get("family", [])):
					same_again = false
			for f in cls[i].get("family", []):
				var oa: float = ages[f["id"]]
				var ka: float = float(cls[i]["age"])
				if f["relation"] == "son of":
					sons += 1
					if oa - ka < 25.0 or ka < 17.0 or oa > 56.0:
						bad = "son %s father %.1f son %.1f year %d" % [f["id"], oa, ka, y]
					if not cards.has(f["id"]):
						bad = "son of %s, who is still on a list, year %d" % [f["id"], y]
				else:
					brothers += 1
					if oa < 18.0 or absf(oa - ka) > 10.0:
						bad = "brother %s other %.1f kid %.1f year %d" % [f["id"], oa, ka, y]
				var surname: String = str(cls[i]["generic_name"]).get_slice(" ", 1)
				if surname == "":
					bad = "no surname"
		for c in cls:
			if int(c["draft_rank"]) <= 12:
				pseudo.append({"id": str(c["id"]), "age0": float(c["age"]), "year0": y, "club": "COL",
						"generic_name": str(c["generic_name"]), "real_name": "", "last": ""})
	print("FAMILY 20 seasons: kids=%d sons=%d brothers=%d" % [total_kids, sons, brothers])
	_check(bad == "", "No impossible ages in 20 generated classes: " + bad)
	_check(sons > 0 and brothers > 0, "Both kinds of tie turn up over 20 classes")
	_check(float(sons + brothers) / float(total_kids) < 0.12, "Ties stay rare")
	_check(same_again and twin_ties > 0, "The same year and seed give the same families (%d ties compared)" % twin_ties)

	# A tie on a generated draftee: bio line both ways, real surname, save round trip.
	_state.reset()
	_state.replay_seed = 2027
	_state.start_season("COL", _db.club_list("COL"))
	var dad: Dictionary = _db.club_list("COL")[0]
	var kid: Dictionary = {}
	for q in _state.draftee_pool:
		if bool(q.get("generated", false)):
			kid = q
			break
	_check(not kid.is_empty(), "A generated draftee is in the pool")
	if not kid.is_empty():
		kid["family"] = [{"relation": "son of", "id": str(dad["id"]), "club": "COL", "former": false}]
		kid["family_real_last"] = str(dad["last"])
		_check(_rel.line(kid).begins_with("Son of "), "The draftee's bio says son of: " + _rel.line(kid))
		_check(_db.player_display_name(kid).ends_with(" " + str(dad["last"])), "He carries his father's real surname")
		_check(_rel.line(dad).contains("Father of "), "The father's bio says father of: " + _rel.line(dad))
		var kid_id := str(kid["id"])
		var line_before: String = _rel.line(kid)
		_check(_state.save_career(), "The career saves")
		# load_career resets the state itself; emptying the pool proves the tie comes off the disk.
		_state.draftee_pool = []
		_check(_state.load_career(), "The career loads")
		var back := {}
		for q in _state.draftee_pool:
			if str(q["id"]) == kid_id:
				back = q
		_check(not back.is_empty() and back.get("family", []).size() == 1 and _rel.line(back) == line_before,
				"The tie survives a save and load: " + (_rel.line(back) if not back.is_empty() else "missing"))


## Sons inherit their father's DNA (director, 18 Dec 2026, "Locked Bronze";
## 20 Dec, "Yes, dad's DNA"; docs/specs/dna-tiers.spec.md FR-14, AC-10): a
## made-up son holds each DNA his father holds, each a locked Bronze, whether
## the father is a past great or a man who retired in this career. A DNA the
## son already holds keeps his own tier. It survives a save and load.
func _test_sons_inherit_dna() -> void:
	var fties = load("res://scripts/sim/FamilyTies.gd")
	var past = load("res://scripts/sim/PastFathers.gd")
	var year0: int = _db.START_YEAR
	var bucks: Dictionary = {}
	for e in past.entries(year0, _db.DATA_SEASON):
		if str(e["id"]) == "past_Nathan_Buckley":
			bucks = e
	var want := ["Contested Bull", "Two Way Runner", "Mosquito", "Goalsneak"]
	_check(bucks.get("dna", []) == want, "Nathan Buckley's father entry carries his DNA: %s" % str(bucks.get("dna", [])))
	# A made-up son of his, made the game's way (the father-son roll, one open prospect, Collingwood active).
	var kid := {"id": "t_buckley_son", "generated": true, "age": 18.0, "generic_name": "Tom Test"}
	var made: int = fties.assign_fs([kid], year0, 1, [bucks], _db.active_clubs(year0))
	_check(made == 1 and str(kid.get("tied_club", "")) == "COL", "The prospect becomes Buckley's Collingwood father-son son")
	var got: Array = []
	var all_locked_bronze := true
	for d in kid.get("dna", []):
		got.append(str(d["dna"]))
		all_locked_bronze = all_locked_bronze and str(d["tier"]) == "Bronze" and bool(d["locked"])
	_check(got == want and all_locked_bronze,
			"A made-up son of Nathan Buckley holds Contested Bull, Two Way Runner, Mosquito and Goalsneak, each a locked Bronze: %s" % str(kid.get("dna", [])))
	_check(fties.dna_names(bucks).is_empty() and bucks["dna"] == want, "The father's own entry is unchanged")

	# A son who holds one of them already keeps his own tier and adds only the rest.
	var own := {"id": "t_own", "generated": true, "age": 18.0, "generic_name": "Ned Test",
			"dna": [{"dna": "Goalsneak", "tier": "Silver", "locked": false}]}
	fties.inherit_dna(own, want)
	var tiers := {}
	for d in own["dna"]:
		tiers[str(d["dna"])] = "%s%s" % [str(d["tier"]), " locked" if bool(d["locked"]) else ""]
	_check(own["dna"].size() == 4 and tiers["Goalsneak"] == "Silver" and tiers["Contested Bull"] == "Bronze locked"
			and tiers["Mosquito"] == "Bronze locked" and tiers["Two Way Runner"] == "Bronze locked",
			"His own Silver Goalsneak stays Silver; the other three come as locked Bronze: %s" % str(tiers))

	# A man of the game: Scott Pendlebury (Legend Playmaker) retires in this career; his card carries his DNA,
	# and a son of his arrives a locked Bronze Playmaker (the spec's AC-10 example).
	var pendles: Dictionary = {}
	for q in _db.club_list("COL"):
		if str(q.get("last", "")) == "Pendlebury":
			pendles = q
	_check(not pendles.is_empty() and fties.dna_names(pendles) == ["Playmaker"], "Scott Pendlebury holds Playmaker")
	var card: Dictionary = _state._departed_card(pendles)
	_check(card.get("dna", []) == ["Playmaker"], "His retirement card carries his DNA: %s" % str(card.get("dna", [])))
	var dad_entry: Dictionary = fties.retired_entries({str(pendles.get("id", "")): card}, year0 + 8)[0]
	var son := {"id": "t_pendles_son", "generated": true, "age": 18.0, "generic_name": "Max Test"}
	fties._relate(son, "son of", dad_entry)
	_check(son.get("dna", []) == [{"dna": "Playmaker", "tier": "Bronze", "locked": true}],
			"Pendlebury's son arrives a locked Bronze Playmaker, not a Legend: %s" % str(son.get("dna", [])))
	var bro := {"id": "t_bro", "generated": true, "age": 18.0, "generic_name": "Lou Test"}
	fties._relate(bro, "brother", dad_entry)
	_check(not bro.has("dna"), "A brother inherits no DNA")

	# The son's DNA and a retired man's card survive a save and load (the load re-stamps only real players).
	_state.reset()
	_state.replay_seed = 2027
	_state.start_season("COL", _db.club_list("COL"))
	var pool_kid: Dictionary = {}
	for q in _state.draftee_pool:
		if bool(q.get("generated", false)) and not q.has("family"):
			pool_kid = q
			break
	_check(not pool_kid.is_empty(), "A generated draftee with no family is in the pool (his own made-up DNA, if any, stays beside his father's)")
	if pool_kid.is_empty():
		return
	fties._relate(pool_kid, "son of", bucks)
	var kid_id := str(pool_kid["id"])
	var dna_before: Array = pool_kid["dna"].duplicate(true)
	_state.departed_names["t_pendlebury"] = card
	_check(_state.save_career(), "The career saves")
	_state.draftee_pool = []
	_check(_state.load_career(), "The career loads")
	var back := {}
	for q in _state.draftee_pool:
		if str(q["id"]) == kid_id:
			back = q
	_check(not back.is_empty() and back.get("dna", []) == dna_before,
			"The son's DNA survives a save and load: %s" % str(back.get("dna", [])))
	var card_back: Dictionary = _state.departed_names.get("t_pendlebury", {})
	_check(card_back.get("dna", []) == ["Playmaker"], "The retired man's card keeps his DNA through a save")

## Real sons inherit their father's DNA (director, 19 Dec 2026, "Locked Bronze,
## like game sons"): a real AFL son of a past father gets each DNA his father
## held that he does not, as a locked Bronze, keeping his own tier for one he
## holds. A father rated in several starts gives "the dna of the best form of
## their father" (21 Dec), judged by "Strongest DNA" (question box).
func _test_real_sons_inherit_dna() -> void:
	var past = load("res://scripts/sim/PastFathers.gd")
	# A son is found by name and birth date: two Callum Browns are on the lists, one is Gavin Brown's.
	_check(past.father_of({"first": "Nick", "last": "Daicos", "dob": "2003-01-03"}) == "past_Peter_Daicos"
			and past.father_of({"first": "Callum", "last": "Brown", "dob": "1998-04-27"}) == "past_Gavin_Brown"
			and past.father_of({"first": "Callum", "last": "Brown", "dob": "2000-08-15"}) == ""
			and past.father_of({"first": "Josh", "last": "Kennedy", "dob": "1988-06-20"}) == "past_John_Kennedy1"
			and past.father_of({"first": "Josh", "last": "Kennedy", "dob": "1987-08-25"}) == "",
			"Sons are known by name and birth date: Nick Daicos is Peter's; Gavin Brown's Callum and John Kennedy's Josh, not their namesakes")
	# Strongest DNA: earned beats locked, then the tier; then the next DNA; then more DNA.
	var lb := {"dna": "Dasher", "tier": "Bronze", "locked": true}
	var b := {"dna": "Engine", "tier": "Bronze", "locked": false}
	var s := {"dna": "Engine", "tier": "Silver", "locked": false}
	_check(past._stronger([b], [lb]) and not past._stronger([lb], [b]), "An earned Bronze beats a locked Bronze")
	_check(past._stronger([s], [b, b, b]), "A Silver beats three Bronzes (his best DNA first)")
	_check(past._stronger([s, b], [s]) and not past._stronger([s], [s, b]), "Level best DNA: more DNA is stronger")
	_check(not past._stronger([b], [b]), "Equal forms: neither is stronger (the later start wins)")
	# Best form across the starts that rate him (each start's player_dna file).
	_check(past.best_form_dna("past_Marcus_Ashcroft") == ["Contested Bull", "Engine", "Two Way Runner"],
			"Marcus Ashcroft's best form is 2000 (two Silvers), not 1990 (a locked Bronze Dasher): %s"
			% str(past.best_form_dna("past_Marcus_Ashcroft")))
	_check(past.best_form_dna("past_Tony_Liberatore") == ["Contested Bull", "Tagger"],
			"Tony Liberatore's best form (2000, Contested Bull Silver) carries his Tagger: %s"
			% str(past.best_form_dna("past_Tony_Liberatore")))
	_check(past.best_form_dna("past_nobody").is_empty(), "No such man, no DNA")

	# The 2027 start: each real son holds his father's DNA he lacked, a locked Bronze, and keeps his own tiers.
	var want := {
		"Nick Daicos": {"Contested Bull": "Bronze", "Playmaker": "Hall of Fame", "Engine": "Hall of Fame",
				"Two Way Runner": "Bronze locked", "Mosquito": "Bronze locked"},
		"Will Ashcroft": {"Playmaker": "Silver", "Engine": "Gold", "Contested Bull": "Bronze locked",
				"Two Way Runner": "Bronze locked"},
		"Jack Silvagni": {"Backline General": "Bronze", "Interceptor": "Bronze locked", "Brick Wall": "Bronze locked"},
		"Tom Liberatore": {"Contested Bull": "Hall of Fame", "Playmaker": "Bronze", "Tagger": "Bronze locked"},
	}
	var seen := 0
	for q in _db.players + _db.list_additions:
		var name := "%s %s" % [str(q.get("first", "")), str(q.get("last", ""))]
		if not want.has(name):
			continue
		seen += 1
		var got := {}
		for d in q.get("dna", []):
			got[str(d["dna"])] = "%s%s" % [str(d["tier"]), " locked" if bool(d["locked"]) else ""]
		_check(got == want[name], "%s holds his own DNA and his father's best form: %s" % [name, str(got)])
		var again: Dictionary = q.duplicate(true)
		_db.mark_player_dna([again])
		_check(again["dna"] == q["dna"], "%s: stamping again (a save load) changes nothing" % name)
	_check(seen == 4, "The four sons are on the 2027 lists (%d)" % seen)
	# A real draftee of an older start's class gets it too (LegacyRollover.real_class marks DNA).
	var tom := {"first": "Tom", "last": "Liberatore", "dob": "1992-05-16", "draft_class": true}
	_db.mark_player_dna([tom])
	_check(tom.get("dna", []) == [{"dna": "Contested Bull", "tier": "Bronze", "locked": true},
			{"dna": "Tagger", "tier": "Bronze", "locked": true}],
			"Tom Liberatore as a draftee (no DNA of his own) arrives with Tony's Contested Bull and Tagger, locked Bronze: %s"
			% str(tom.get("dna", [])))

	# Every real son's father has a form (director, 21 Dec 2026, "Fix them"). A father who was only ever a list
	# addition is in his start's file with his best-suited DNA, "best suited": Chris Naish (1990, Mosquito).
	var bare := []
	for r in _db._read_dicts(past.SONS_PATH):
		if past.best_form_dna(str(r["father_id"])).is_empty():
			bare.append("%s %s (%s)" % [r["first"], r["last"], r["father_id"]])
	_check(bare.is_empty(), "Every real son's father has a DNA form: %s" % str(bare))
	var patrick := {"first": "Patrick", "last": "Naish", "dob": "1999-01-15", "draft_class": true}
	_db.mark_player_dna([patrick])
	_check(patrick.get("dna", []) == [{"dna": "Mosquito", "tier": "Bronze", "locked": true}],
			"Patrick Naish arrives with Chris Naish's Mosquito, locked Bronze: %s" % str(patrick.get("dna", [])))
	# A father is at least 15 years older than his son: Collingwood's Alan Richardson (born 1965) is not
	# Matthew Richardson's (born 1975) father.
	_check(past.father_of({"first": "Matthew", "last": "Richardson", "dob": "1975-03-19"}) == "",
			"Matthew Richardson is no son of Collingwood's Alan Richardson")
	# Only a start he played in is a father's form: Gary Ablett senior (last played 1996) is 1990's Gorilla
	# Silver, never his son's 2010 form at Geelong.
	_check(past.father_of({"first": "Gary", "last": "Ablett", "dob": "1984-05-14"}) == "past_Gary_Ablett0"
			and past.father_of({"first": "Nathan", "last": "Ablett", "dob": "1985-12-13"}) == "past_Gary_Ablett0",
			"Gary junior and Nathan Ablett are Gary Ablett senior's sons")
	_check(past.best_form_dna("past_Gary_Ablett0") == ["Gorilla", "Aerial Threat"],
			"Gary Ablett senior's form is his own 1990 one: %s" % str(past.best_form_dna("past_Gary_Ablett0")))
	var nathan := {"first": "Nathan", "last": "Ablett", "dob": "1985-12-13", "draft_class": true}
	_db.mark_player_dna([nathan])
	_check(nathan.get("dna", []) == [{"dna": "Gorilla", "tier": "Bronze", "locked": true},
			{"dna": "Aerial Threat", "tier": "Bronze", "locked": true}],
			"Nathan Ablett arrives with his father's Gorilla and Aerial Threat, locked Bronze: %s" % str(nathan.get("dna", [])))

func _board_hash() -> int:
	var d = load("res://scripts/sim/Draft.gd").new(_db.all_players_sorted(),
			_db.active_clubs(2026).duplicate(), 12345)
	var ids: Array = []
	for p in d.board("", "", "", "overall", true):
		ids.append(str(p["id"]))
	return hash(ids)


func _has_text(n: Node, needle: String) -> bool:
	if n is Label and (n as Label).text.contains(needle):
		return true
	if n is Button and (n as Button).text.contains(needle):
		return true
	for c in n.get_children():
		if _has_text(c, needle):
			return true
	return false


func _settle() -> void:
	for i in range(5):
		await process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
