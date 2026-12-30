extends RefCounted
## The coaching world (Coaches.gd): six jobs at every club, one record per
## coach, the Round 1 2026 seed, fictional names, save safety, grades and
## role fit, and the Staff screen. Skills have no gameplay effect yet.
## Run through tests/run_coaches_tests.gd.

const Tap := preload("res://tests/tap.gd")
const Staff := preload("res://tests/screens/staff.gd")
const Sheets := preload("res://tests/screens/sheets.gd")
const Coaching := preload("res://tests/screens/coaching.gd")
var failures: Array[String] = []
var checks := 0


## The screen wrappers take the SceneTree; this body is a RefCounted.
func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

## Every season and draft here is seeded (C15): a clock seed makes a different
## league each run.
const SUITE_SEED := 2027

const GAPS := {"BRL": "SA", "GEE": "DEF", "GCS": "SA", "MEL": "SA", "WCE": "SA"}


func run() -> void:
	failures.clear()
	checks = 0
	# The first-visit intros (FirstVisitIntro.gd) are their own suite; here
	# every screen is a return visit, so the taps reach the screen.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		GameState.set_setting("seen_%s_intro" % key, true)
	GameState.replay_seed = SUITE_SEED
	_t("_test_seed_structure")
	_t("_test_seed_integrity")
	_t("_test_names")
	_t("_test_grades_and_fit")
	_t("_test_save_round_trip")
	_t("_test_old_save")
	_t("_test_expansion_structure")
	_t("_test_movement_is_visible")
	_t("_test_board")
	_t("_test_board_watch_lines")
	_t("_test_board_sign")
	_t("_test_board_approach")
	_t("_test_board_room_rules")
	_t("_test_board_room")
	_t("_test_board_room_approach")
	_t("_test_rivals_sideways")
	_t("_test_rivals_make_room")
	_t("_test_rivals_and_yours")
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		GameState.set_setting("seen_%s_intro" % key, true)
	await _t("_test_ui")
	await _t("_test_ui_expiring")
	await _t("_test_ui_promise_fits")
	await _t("_test_ui_first_staff")
	await _t("_test_ui_pc")
	await _t("_test_ui_board")
	await _t("_test_ui_board_sign")
	await _t("_test_ui_board_approach")
	await _t("_test_ui_board_room")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Coaches", self))


## A finger's tap on b where it sits on screen (tests/tap.gd), checked; if
## something else takes the tap, the press goes through the handler so the
## rest of the flow is still tested.
func _press(b: Button, what: String) -> void:
	var why: String = await Tap.tap(b)
	_check(why == "", "A finger's tap reaches %s (%s)" % [what, why if why != "" else "it did"])
	if why != "" and is_instance_valid(b):
		b.emit_signal("pressed")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _new_career(club: String) -> void:
	GameState.reset()
	GameState.start_season(club, GameDB.club_list(club))


## A career in its off-season, no match played: the season is marked over by
## hand, which is all the Staff screen's Re-sign and Release read
## (GameState.can_release_staff). The real season close is tested in
## coach_market (_test_game_flow).
func _offseason_career(club: String) -> void:
	_new_career(club)
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.ensure_finals()
	GameState.season.finals["done"] = true


func _test_seed_structure() -> void:
	_new_career("CAR")
	var cs: Dictionary = GameState.coaches
	var six := true
	var bad := ""
	for code in GameDB.active_clubs(2026):
		var staff := Coaches.staff(cs, code)
		var want := 7 if code == "CAR" else 8
		if staff.size() != want:
			six = false
			bad = "%s has %d" % [code, staff.size()]
		for job in Coaches.ALL_JOBS:
			if job == "SC" and code == "CAR":
				continue
			if not staff.has(job):
				six = false
				bad = "%s has no %s" % [code, job]
	_check(six, "Every AI club has its eight, yours seven plus you (%s)" % bad)
	_check(not Coaches.staff(cs, "CAR").has("SC"), "No NPC holds your senior coach job")
	var voss: Dictionary = cs.get("C_michael_voss", {})
	_check(str(voss.get("status", "")) == "free" and str(voss.get("club", "x")) == ""
			and bool(voss.get("former_sc", false)),
			"Your club's real senior coach becomes a free coach (%s)" % str(voss))
	_check(str((voss.get("stints", []) as Array)) == str([["CAR", "SC", 2026, 2026]]),
			"His record keeps the job he held at Round 1")
	var seen := {}
	var dup := ""
	for cid in cs:
		var c: Dictionary = cs[cid]
		_check(str(c["cid"]) == str(cid), "A record's cid is its key")
		if str(c["status"]) == "club":
			var key := "%s|%s" % [c["club"], c["job"]]
			if seen.has(key):
				dup = key
			seen[key] = true
	_check(dup == "", "No two coaches hold one job, no coach holds two (%s)" % dup)
	_new_career("CAR")
	_check(str(GameState.coaches) == str(cs), "Seeding is deterministic")
	var other := Coaches.seed("GEE")
	_check(str((other["C_michael_voss"] as Dictionary)["status"]) == "club"
			and str((other["C_chris_scott"] as Dictionary)["status"]) == "free",
			"Only the chosen club's senior coach steps aside")


func _test_seed_integrity() -> void:
	var cs := Coaches.seed("CAR")
	var gens := {}
	var skills_ok := true
	var status_ok := true
	var spec_ok := true
	var counts := {"club": 0, "free": 0, "away": 0, "out": 0}
	for cid in cs:
		var c: Dictionary = cs[cid]
		counts[str(c["status"])] = int(counts.get(str(c["status"]), 0)) + 1
		for k in Coaches.SKILLS:
			var v := Coaches.skill(c, k)
			if v < 55 or v > 92:
				skills_ok = false
		if not ["club", "free", "away", "out"].has(str(c["status"])):
			status_ok = false
		if not Coaches.SPEC_LABEL.has(str(c["spec"])):
			spec_ok = false
		if str(c["origin"]) == "generated":
			gens[str(c["club"])] = str(c["job"])
			_check(str(c["real_name"]) == "" and str(cid).begins_with("C_G2026_"),
					"A generated coach has no real name and a generated id")
		else:
			_check(str(cid).begins_with("C_") and str(c["real_name"]) != "",
					"A seeded coach has a C_ id and his real name")
		if str(c["status"]) == "out":
			_check(int(c["free_from"]) > 2026, "An unavailable coach says when he is back")
	_check(str(gens) == str(GAPS), "Exactly the verified gaps are generated (%s)" % str(gens))
	_check(skills_ok, "Every skill sits in 55-92")
	_check(status_ok and spec_ok, "Statuses and specialties use the fixed sets")
	_check(int(counts["club"]) == 107 and int(counts["free"]) + int(counts["away"]) + int(counts["out"]) == 36,
			"107 NPC jobs filled plus 36 outside a job (%s)" % str(counts))
	# The skills are spread like the brief: most Good, some Strong, few Elite.
	var elite := 0
	var mid := 0
	var n := 0
	for cid in cs:
		for k in Coaches.SKILLS:
			var v := Coaches.skill(cs[cid], k)
			n += 1
			if v >= 86:
				elite += 1
			if v >= 65 and v <= 82:
				mid += 1
	_check(float(elite) / n < 0.06 and float(mid) / n > 0.6,
			"Elite is rare and most skills sit 65-82 (%d elite, %d of %d mid)" % [elite, mid, n])


func _test_names() -> void:
	var cs := Coaches.seed("CAR")
	var player_firsts := {}
	for f in GameDB.FICTIONAL_FIRST_NAMES:
		player_firsts[str(f)] = true
	var disjoint := true
	for f in Coaches.COACH_FIRST_NAMES:
		if player_firsts.has(str(f)):
			disjoint = false
	_check(disjoint, "No coach first name is one a player can have")
	var names := {}
	var unique := true
	for cid in cs:
		var g := str((cs[cid] as Dictionary)["generic_name"])
		if names.has(g) or g == "":
			unique = false
		names[g] = true
	_check(unique, "Every coach has his own fictional name")
	var clash := ""
	for p in GameDB.players + GameDB.draftees:
		if names.has(str(p.get("generic_name", ""))):
			clash = str(p["generic_name"])
	_check(clash == "", "No coach shares a player's name (%s)" % clash)
	_check(str((Coaches.seed("GEE")["C_josh_fraser"] as Dictionary)["generic_name"])
			== str((cs["C_josh_fraser"] as Dictionary)["generic_name"]),
			"A seeded coach's alias is the same in every career")
	var fraser: Dictionary = cs["C_josh_fraser"]
	_check(GameDB.player_display_name(fraser) == "Josh Fraser", "Real names show the real coach")
	var gen: Dictionary = cs["C_G2026_1"]
	_check(GameDB.player_display_name(gen) == str(gen["generic_name"]),
			"A generated coach keeps the name he was given")


func _test_grades_and_fit() -> void:
	_check(Coaches.grade(86) == "Elite" and Coaches.grade(85) == "Strong" and Coaches.grade(78) == "Strong"
			and Coaches.grade(77) == "Good" and Coaches.grade(68) == "Good" and Coaches.grade(67) == "Fair",
			"Grades: Elite 86+, Strong 78+, Good 68+, Fair below")
	var c := {"skills": {"teach": 80, "tactics": 70, "manage": 60}, "spec": "FWD"}
	_check(is_equal_approx(Coaches.role_fit(c, "SC"), 0.45 * 70 + 0.35 * 60 + 0.20 * 80),
			"Senior coach fit: 45% tactics, 35% man-management, 20% teaching")
	_check(is_equal_approx(Coaches.role_fit(c, "FWD"), 0.6 * 80 + 0.25 * 70 + 0.15 * 60),
			"A forwards specialist fits the forwards job with no penalty")
	_check(is_equal_approx(Coaches.role_fit(c, "DEF"), Coaches.role_fit(c, "FWD") - 8.0),
			"Coaching outside his line costs 8")
	var ruck := {"skills": c["skills"], "spec": "RUCK"}
	_check(is_equal_approx(Coaches.role_fit(ruck, "MID"), Coaches.role_fit(c, "FWD")),
			"A ruck specialist fits Midfield & ruck")
	_check(is_equal_approx(Coaches.role_fit(c, "DEV"), 0.7 * 80 + 0.3 * 60 - 3.0)
			and is_equal_approx(Coaches.role_fit({"skills": c["skills"], "spec": ""}, "DEV"), 0.7 * 80 + 0.3 * 60 - 6.0),
			"Development: a smaller penalty for a line specialist, more for a whole-game coach")
	_check(Coaches.headline({"job": "SA", "skills": {"manage": 80}}) == "Strong man-manager"
			and Coaches.headline({"job": "FWD", "skills": {"teach": 70}}) == "Good teacher",
			"A staff row names the skill the job leans on, as a grade")


func _test_save_round_trip() -> void:
	_new_career("SYD")
	var before := str(GameState.coaches)
	_check(GameState.save_career(), "A career with coaches saves")
	# No coach may land in the shared player table.
	var f := FileAccess.open(GameState.save_path, FileAccess.READ)
	var blob: Dictionary = CareerSave.unpacked(f.get_var())
	f.close()
	var leaked := false
	for sid in blob["players"]:
		if (blob["players"][sid] as Dictionary).has("cid"):
			leaked = true
	_check(not leaked, "No coach is written as a player")
	_check(GameState.load_career(), "It loads")
	_check(str(GameState.coaches) == before, "Every coach comes back exactly")
	var still_coaches := true
	for cid in GameState.coaches:
		var c: Dictionary = GameState.coaches[cid]
		if c.has("attr") or c.has("id") or c.has("role") or not c.has("skills"):
			still_coaches = false
	_check(still_coaches, "They are still coach records (cid, skills, job), never player-shaped")
	var staff := GameState.club_staff("SYD")
	var sa: Dictionary = staff.get("SA", {})
	_check(is_same(sa, GameState.coaches[str(sa.get("cid", ""))]),
			"A club's staff is the canonical records, not copies")
	sa["note"] = "probe"
	_check(str((GameState.coach(str(sa["cid"])) as Dictionary)["note"]) == "probe",
			"Changing a coach through his club changes the one record")
	sa["note"] = ""


func _test_old_save() -> void:
	_new_career("ADE")
	GameState.save_career()
	var state := CareerSave.read(GameState.save_path)
	state.erase("coaches")
	CareerSave.write(state, CareerSave.read_meta(GameState.save_path), GameState.save_path)
	_check(GameState.load_career(), "A save from before coaches loads")
	_check(Coaches.staff(GameState.coaches, "ADE").size() == 7
			and str((GameState.coach("C_matthew_nicks") as Dictionary).get("status", "")) == "free",
			"It gets the Round 1 coaching world for its club")


func _test_expansion_structure() -> void:
	var cs := Coaches.seed("CAR")
	_check(Coaches.staff(cs, "TAS").is_empty(), "An expansion club starts with no staff")
	var c: Dictionary = cs["C_ken_hinkley"]
	c["status"] = "club"
	c["club"] = "TAS"
	c["job"] = "SC"
	_check(str(Coaches.staff(cs, "TAS").get("SC", "")) == "C_ken_hinkley",
			"Any club, including a future one, can hold staff the same way")


func _test_ui() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_new_career("CAR")
	# A phone in portrait, so the taps land the way a player's would.
	tree.root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/StaffScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in range(3):
		await tree.process_frame
	_check(Staff.row(_tree(), "SC", scene, true) != null
			and _text(scene).contains("You") and _text(scene).contains("your calls"),
			"Your row says you are the senior coach")
	var row: Button = Staff.row(_tree(), "FWD", scene, true)
	if row != null:
		await _press(row, "a coach's row")
		for i in range(2):
			await tree.process_frame
	var sheet := Staff.profile(_tree(), scene, true)
	_check(sheet != null and Sheets.coach_skills(_tree(), sheet, true) != null
			and Sheets.coach_career(_tree(), sheet, true) != null,
			"Tapping a coach opens his profile: grades and coaching career")
	scene.call("handle_back")
	await tree.process_frame
	await tree.process_frame
	_check(Staff.profile(_tree(), scene, true) == null, "Back closes the profile")
	await _press(Staff.other_clubs_button(_tree(), scene, true) as Button, "Other clubs")
	await tree.process_frame
	var pick: Button = Staff.club_pick(_tree(), "GEE", scene, true)
	_check(pick != null, "Another club's staff is one tap away")
	if pick != null:
		await _press(pick, "another club's staff")
		await tree.process_frame
	_check(_text(scene).contains("Geelong") and Staff.row(_tree(), "SC", scene, true) is Button,
			"An AI club shows its own senior coach")
	_check(bool(scene.call("handle_back")) and _text(scene).contains("Carlton"),
			"Back returns to your own staff first")
	scene.queue_free()
	# The player profile shows a career line.
	var host := Control.new()
	tree.root.add_child(host)
	var dawson: Dictionary = {}
	for p in GameState.season.lists["ADE"]:
		if str(p.get("real_name", "")) == "Jordan Dawson":
			dawson = p
	if not dawson.is_empty():
		var o := PlayerSheet.open(host, dawson)
		await tree.process_frame
		var cl: Label = o.find_child("ProfileCareer", true, false)
		# His AFL career to 2025 (156 games, 78 goals) plus the real 2026
		# season, which is history before a 2027 career starts.
		var want := "%d games · %d goals" % [156 + int(float(dawson["gm"])), 78 + int(float(dawson["gl"]))]
		_check(cl != null and cl.text == want,
				"The player profile shows his career through 2026 (%s, want %s)" % [cl.text if cl != null else "none", want])
		_check(_text(o).contains("Sydney 2017–2021") and _text(o).contains("Adelaide 2022–2026"),
				"and the clubs, when there is more than one")
	# The Norm Smith Medal stays on a player's profile for good, a real-named player too.
	var medallist: Dictionary = dawson if not dawson.is_empty() else (GameState.season.lists["ADE"] as Array)[0]
	var plain := PlayerSheet.open(host, medallist)
	await tree.process_frame
	_check(not _text(plain).contains("Norm Smith Medal"), "A player with no honours shows no honours line")
	plain.queue_free()
	GameState.honour_roll.append({"year": 2031, "premier": "ADE", "norm_smith": [{"id": str(medallist["id"]), "club": "ADE", "line": "30 disp 2.1"}]})
	GameState.honour_roll.append({"year": 2033, "premier": "GEE", "norm_smith": [{"id": str(medallist["id"]), "club": "ADE", "line": "28 disp"}]})
	var decorated := PlayerSheet.open(host, medallist)
	await tree.process_frame
	var hon_text := ""
	for l in decorated.find_children("CareerFact_*", "Label", true, false):
		if (l as Label).text.begins_with("Norm Smith"):
			hon_text = (l as Label).text
	# His career story may tell it instead; then the facts under it leave it out.
	var story: Label = decorated.find_child("CareerStory", true, false)
	var told := story != null and story.text.contains("Norm Smith Medal in 2031 and 2033")
	_check((hon_text == "Norm Smith Medal 2031, 2033.") != told,
			"His profile lists the Norm Smith Medal in his Career section, once (%s | %s)" % [hon_text, story.text if story != null else "no story"])
	decorated.queue_free()
	GameState.honour_roll.resize(GameState.honour_roll.size() - 2)
	host.queue_free()


## A PC (the director's picks, 2026-11-26, row 171). Staff: two rows of cards
## at every PC size (four across since the Council's two seats joined the six jobs), each coach's grades on his card (Teaching, Tactics,
## Man-management, Fit for this job). Coaching: one page in three columns, or at
## 960x540 two stages, How we play | The club. Neither scrolls; a phone keeps
## its one column.
func _test_ui_pc() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_new_career("CAR")
	# Every council member with a live reason under his loyalty: the tallest card.
	for m in Council.members(GameState, "CAR"):
		Opinion.add(GameState.relations, str(m["key"]), "advice_overruled", GameState.season_year, "Round 1", "CAR")
	var staff: Dictionary = GameState.club_staff("CAR")
	var coach_jobs: Array = Coaches.JOBS.filter(func(j): return j != "SC" and staff.has(j))
	_check(coach_jobs.size() >= 4, "Carlton has its coaches to show (%d)" % coach_jobs.size())
	for sz in [Vector2i(1280, 720), Vector2i(960, 540)]:
		var tag := "%dx%d" % [sz.x, sz.y]
		tree.root.size = sz
		var scene: Control = load("res://scenes/StaffScene.tscn").instantiate()
		tree.root.add_child(scene)
		await _frames(3)
		var grid: GridContainer = Staff.grid(_tree(), scene, true)
		_check(grid != null and grid.columns == 4 and grid.get_child_count() == Council.SEATS.size(),
				"PC %s: Staff is four cards across, one per council seat" % tag)
		var graded: Array = []
		for job in coach_jobs:
			var g: Control = Staff.grades(_tree(), job, scene, true)
			var t := _text(g) if g != null else ""
			if g != null and g.is_visible_in_tree() and t.contains("Teaching") and t.contains("Tactics") \
					and t.contains("Man-management") and t.contains("Fit for this job"):
				graded.append(job)
		_check(graded.size() == coach_jobs.size(),
				"PC %s: every coach's card shows his grades and his fit (%d of %d)" % [tag, graded.size(), coach_jobs.size()])
		var fits := _pc_fits(scene)
		_check(fits == "", "PC %s: Staff fits the window, nothing scrolls (%s)" % [tag, fits])
		var row: Button = Staff.row(_tree(), str(coach_jobs[0]), scene, true)
		var why: String = await Tap.tap(row) if row != null else "no row"
		await _frames(2)
		_check(why == "" and Staff.profile(_tree(), scene, true) != null,
				"PC %s: a finger on a coach's card opens his profile (%s)" % [tag, why])
		scene.queue_free()
		await _frames(1)

	# Coaching on a 1280x720 PC: the whole page in three columns.
	tree.root.size = Vector2i(1280, 720)
	var ch: Control = load("res://scenes/CoachingScene.tscn").instantiate()
	tree.root.add_child(ch)
	await _frames(3)
	var cols: Control = Coaching.columns(_tree(), ch, true)
	var laid := cols != null and cols.get_child_count() == 3 and str(cols.get_child(0).name) == "HowWePlay" \
			and Coaching.form(_tree(), cols.get_child(1), true) != null \
			and Coaching.sim_orders_section(_tree(), cols.get_child(1), true) != null \
			and Coaching.list_and_cap(_tree(), cols.get_child(2), true) != null \
			and Coaching.staff(_tree(), cols.get_child(2), true) != null
	_check(laid and Coaching.stages(_tree(), ch, true) == null,
			"PC 1280x720: Coaching is one page: how we play | recent games and the sim | list, cap and staff")
	var cf := _pc_fits(ch)
	_check(cf == "", "PC 1280x720: Coaching fits the window, nothing scrolls (%s)" % cf)
	ch.queue_free()
	await _frames(1)

	# Coaching on a 960x540 PC: two stages, a finger apart.
	tree.root.size = Vector2i(960, 540)
	ch = load("res://scenes/CoachingScene.tscn").instantiate()
	tree.root.add_child(ch)
	await _frames(3)
	_check(Coaching.stage_tab(_tree(), "play", ch, true) != null and Coaching.stage_tab(_tree(), "club", ch, true) != null
			and Coaching.how_we_play(_tree(), ch, true) != null and Coaching.form(_tree(), ch, true) == null,
			"PC 960x540: Coaching opens on How we play, The club beside it")
	cf = _pc_fits(ch)
	_check(cf == "", "PC 960x540: the How we play stage fits the window (%s)" % cf)
	var to_club: Button = Coaching.stage_tab(_tree(), "club", ch, true)
	var why_c: String = await Tap.tap(to_club) if to_club != null else "no The club"
	await _frames(3)
	_check(why_c == "" and Coaching.how_we_play(_tree(), ch, true) == null
			and Coaching.form(_tree(), ch, true) != null and Coaching.list_and_cap(_tree(), ch, true) != null
			and Coaching.sim_orders_section(_tree(), ch, true) != null and Coaching.open_staff_button(_tree(), ch, true) != null,
			"PC 960x540: a finger on The club shows recent games, the list and cap, the sim and Staff (%s)" % why_c)
	cf = _pc_fits(ch)
	_check(cf == "", "PC 960x540: The club stage fits the window (%s)" % cf)
	var to_play: Button = Coaching.stage_tab(_tree(), "play", ch, true)
	var why_p: String = await Tap.tap(to_play) if to_play != null else "no How we play"
	await _frames(3)
	_check(why_p == "" and Coaching.how_we_play(_tree(), ch, true) != null,
			"PC 960x540: a finger on How we play brings it back (%s)" % why_p)
	ch.queue_free()
	await _frames(1)

	# A phone keeps its one column, on both screens.
	tree.root.size = Vector2i(390, 844)
	var ps: Control = load("res://scenes/StaffScene.tscn").instantiate()
	tree.root.add_child(ps)
	await _frames(3)
	_check(Staff.grid(_tree(), ps, true) == null and Staff.all_grades(_tree(), ps, true).is_empty(),
			"A phone's Staff stays one column of rows, grades in each profile")
	ps.queue_free()
	var pc: Control = load("res://scenes/CoachingScene.tscn").instantiate()
	tree.root.add_child(pc)
	await _frames(3)
	_check(Coaching.columns(_tree(), pc, true) == null and Coaching.stages(_tree(), pc, true) == null
			and Coaching.how_we_play(_tree(), pc, true) != null and Coaching.form(_tree(), pc, true) != null,
			"A phone's Coaching stays one scrolling column")
	pc.queue_free()
	await _frames(1)


func _frames(n: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for i in range(n):
		await tree.process_frame


## "" when nothing on the screen scrolls or runs off the window, else what does.
func _pc_fits(scene: Control) -> String:
	var view := scene.get_viewport().get_visible_rect().size
	for sc in scene.find_children("*", "ScrollContainer", true, false):
		var box := sc as ScrollContainer
		if not box.is_visible_in_tree() or box.get_child_count() == 0:
			continue
		var over := (box.get_child(0) as Control).size.y - box.size.y
		if over > 0.5:
			return "%s scrolls by %.0f" % [box.name, over]
	for c in scene.find_children("*", "Control", true, false):
		var r := (c as Control).get_global_rect()
		if (c as Control).is_visible_in_tree() and (r.end.x > view.x + 0.5 or r.end.y > view.y + 0.5):
			return "%s past the edge" % c.name
	return ""


func _text(n: Node) -> String:
	var bits := []
	for l in n.find_children("*", "Label", true, false):
		bits.append(str((l as Label).text))
	if n is Label:
		bits.append(str(n.text))
	return " | ".join(bits)


## ARD-M6-002: coaching movement is visible. The off-season wrap names who
## left your staff and where he went, and every club with a new senior coach
## (who replaced whom), read from the coach records alone.
func _test_movement_is_visible() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var y := GameState.season_year
	for cid in GameState.coaches:
		CoachMarket.ensure_fields(GameState.coaches[cid], y)
	GameState.offseason_staff = Coaches.staff(GameState.coaches, "GEE")
	var mine: Dictionary = GameState.coaches[str(GameState.offseason_staff["FWD"])]
	var car_sc: Dictionary = GameState.coaches[str(Coaches.staff(GameState.coaches, "CAR")["SC"])]
	CoachMarket._leave_job(car_sc, y)
	CoachMarket._appoint(mine, "CAR", "SC", y, 1)
	GameState._build_season_wrap(y + 1)
	var staff: Array = GameState.season_wrap["staff"]
	var left_line := ""
	for line in staff:
		if str(line).contains(GameDB.player_display_name(mine)) and str(line).contains("left"):
			left_line = str(line)
	_check(left_line.contains("senior coach") and left_line.contains("Carlton"),
			"The wrap says who left your staff and where he went (%s)" % left_line)
	var league: Array = GameState.season_wrap["league_coaches"]
	var coach_line := ""
	for line in league:
		if str(line).begins_with("Carlton"):
			coach_line = str(line)
	_check(coach_line.contains(GameDB.player_display_name(mine)) and coach_line.contains(GameDB.player_display_name(car_sc)),
			"New senior coaches read who replaced whom (%s)" % coach_line)
	_check(league.size() == 1, "Only clubs that changed senior coach are listed (%d)" % league.size())
	GameState.reset()


## The off-season: an assistant at the end of his term shows it, in words,
## with a Re-sign beside Release; re-signing clears it.
func _test_ui_expiring() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_offseason_career("CAR")
	var staff := GameState.club_staff("CAR")
	var job := ""
	for j in ["FWD", "MID", "DEF", "DEV", "SA"]:
		if staff.has(j):
			job = j
			break
	staff[job]["contract_to"] = GameState.season_year
	# A phone in portrait, so the taps land the way a player's would.
	tree.root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/StaffScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in range(3):
		await tree.process_frame
	var ends: Label = Staff.contract_ends(_tree(), job, scene, true)
	var keep: Button = Staff.resign_button(_tree(), job, scene, true)
	_check(ends != null and ends.text.begins_with("Contract ends") and keep != null
			and Staff.release_button(_tree(), job, scene, true) != null,
			"An expiring assistant shows his term ending, with Re-sign and Release")
	if keep != null:
		await _press(keep, "Re-sign")
		for i in range(2):
			await tree.process_frame
	_check(Staff.contract_ends(_tree(), job, scene, true) == null
			and int(staff[job]["contract_to"]) > GameState.season_year, "Re-signing him clears it")
	scene.queue_free()
	await tree.process_frame
	GameState.reset()


## Bug-bash 7 (2026-11-10): an expiring assistant who also holds a promise
## shows both lines, and the row grows to hold them: every line sits inside
## its row, above the next row, at phone size; Re-sign still takes a tap.
func _test_ui_promise_fits() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_offseason_career("CAR")
	var staff := GameState.club_staff("CAR")
	var job := ""
	for j in ["FWD", "MID", "DEF", "DEV"]:
		if staff.has(j):
			job = j
			break
	staff[job]["contract_to"] = GameState.season_year
	CoachMarket.make_promise(staff[job], GameState.season_year)
	tree.root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/StaffScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in range(4):
		await tree.process_frame
	var row: Control = Staff.row(_tree(), job, scene, true)
	var promise: Control = Staff.promise(_tree(), job, scene, true)
	var ends: Control = Staff.contract_ends(_tree(), job, scene, true)
	_check(row != null and promise != null and ends != null, "The expiring row shows its promise and its term")
	if row != null and promise != null and ends != null:
		var box := row.get_global_rect().grow(0.5)
		for l in row.find_children("*", "Label", true, false):
			var r := (l as Control).get_global_rect()
			_check(box.encloses(r), "%s sits inside its row (%s in %s)" % [l.name, r, box])
		var next_top := INF
		for other in Staff.all_rows(_tree(), scene, true):
			var t := (other as Control).get_global_rect().position.y
			if other != row and t > box.position.y:
				next_top = minf(next_top, t)
		_check(ends.get_global_rect().end.y <= next_top + 0.5, "The term line stays above the next row")
	var keep: Button = Staff.resign_button(_tree(), job, scene, true)
	if keep != null:
		await _press(keep, "Re-sign beside a promise")
	scene.queue_free()
	await tree.process_frame
	GameState.reset()


## A created club's first staff (director 2026-11-15): "you orchestrate the
## hiring of your coaching staff, rather than being given automatic standins".
## At phone size the Staff screen opens on the senior assistant's shortlist,
## each coach with his gain and cost; a finger's tap appoints any of the four,
## and the next open job's shortlist follows.
func _test_ui_first_staff() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	GameState.reset()
	var spec := {"name": "Port Melbourne", "short": "Borough", "code": "PMB",
			"location": "port-melbourne", "primary": "#1B3A8C", "secondary": "#C8102E",
			"accent": "#FFFFFF", "design": "hoops", "kit": "p/s/a"}
	_check(GameState.create_club(spec) == "", "(the club is made)")
	GameState.start_season("PMB", GameDB.club_list("CAR").duplicate(true))
	_check(GameState.first_staff_open() and GameState.staff_vacancies.size() == 7,
			"A created club's career opens with seven jobs to fill")
	tree.root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/StaffScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in range(3):
		await tree.process_frame
	_check(Staff.first_staff(_tree(), scene, true) != null and _text(scene).contains("Hire our first staff"),
			"The step says what it is: our first staff, before Round 1")
	var sa := Staff.vacancy(_tree(), "SA", scene, true)
	_check(sa != null and Staff.appoint_button(_tree(), "SA", 0, sa, true) != null
			and Staff.appoint_button(_tree(), "MID", 0, scene, true) == null
			and Staff.shortlist_button(_tree(), "MID", scene, true) != null,
			"One shortlist at a time, the senior assistant's first")
	var sided := true
	for i in range(4):
		var row := Staff.candidate(_tree(), "SA", i, scene, true)
		_check(row != null, "Shortlist row %d is there" % i)
		if row == null:
			continue
		var t := _text(row)
		sided = sided and Staff.candidate_side(row, "Gain") != "" \
				and Staff.candidate_side(row, "Consequence") != "" and t.contains("%")
	_check(sided, "Every candidate states a gain and a cost, with its size")
	var listed := []
	for c in GameState.staff_shortlist("SA"):
		listed.append(GameDB.player_display_name(c))
	var sorted := listed.duplicate()
	sorted.sort()
	var shown := []
	for i in range(4):
		var who := Staff.candidate(_tree(), "SA", i, scene, true)
		if who != null:
			shown.append((who.find_children("*", "Button", true, false)[0] as Button).text)
	_check(shown == sorted, "The four are in name order, not the club's ranking (%s)" % str(shown))
	var wide := 0.0
	for n in Staff.candidates(_tree(), scene, true):
		wide = maxf(wide, (n as Control).get_global_rect().end.x)
	_check(wide <= 390.0, "Every candidate fits a 390 px phone (%.0f)" % wide)
	var b: Button = Staff.appoint_button(_tree(), "SA", 2, scene, true)
	var want: String = str(shown[2]) if shown.size() > 2 else ""
	if b != null:
		await _press(b, "Appoint")
		for i in range(2):
			await tree.process_frame
	var hired: Dictionary = GameState.club_staff("PMB").get("SA", {})
	_check(GameDB.player_display_name(hired) == want and GameState.staff_vacancies.size() == 6,
			"A tap on Appoint hires the third of the four (%s)" % want)
	_check(Staff.appoint_button(_tree(), "MID", 0, scene, true) != null,
			"The next open job's shortlist follows")
	var dev: Button = Staff.shortlist_button(_tree(), "DEV", scene, true)
	if dev != null:
		await _press(dev, "See the shortlist")
		await tree.process_frame
	var auto: Button = Staff.auto_fill_button(_tree(), "DEV", scene, true)
	_check(auto != null, "Any open job's shortlist is a tap away")
	if auto != null:
		await _press(auto, "Auto-fill")
		await tree.process_frame
	_check(GameState.club_staff("PMB").has("DEV") and GameState.staff_vacancies.size() == 5,
			"Auto-fill gives a job the club's pick")
	scene.queue_free()
	await tree.process_frame


# ---------------------------------------------------------------------------
# The coach board and watchlist (CoachBoard, row 191 step 1)
# ---------------------------------------------------------------------------
## The board lists every coach out of work or at a rival club, never your own
## staff or a retired coach; the filters split it; the watchlist is a mark on
## the record that survives a save and changes nothing else.
func _test_board() -> void:
	_new_career("CAR")
	var cs: Dictionary = GameState.coaches
	var all := GameState.coach_board("all")
	var free := GameState.coach_board("free")
	var rivals := GameState.coach_board("rivals")
	_check(all.size() > 100, "The board holds the league's coaches (%d)" % all.size())
	_check(free.size() + rivals.size() == all.size(), "Out of work and at clubs make up the whole board")
	var own := false
	var retired := false
	for c in all:
		if str(c.get("club", "")) == "CAR" and str(c.get("status", "")) == "club":
			own = true
		if str(c.get("status", "")) == "retired":
			retired = true
	_check(not own, "Your own staff are not on the board")
	_check(not retired, "No retired coach is on the board")
	var every_rival_sc := true
	for code in GameDB.active_clubs(GameState.season_year):
		if code == "CAR":
			continue
		var sc := str(Coaches.staff(cs, code).get("SC", ""))
		var found := false
		for c in rivals:
			if str(c.get("cid", "")) == sc:
				found = true
		if not found:
			every_rival_sc = false
	_check(every_rival_sc, "Every rival club's senior coach is on the board")
	_check(rivals.size() > 1 and CoachMarket.level(str(rivals[0]["job"])) == 4,
			"Senior coaches come first among those at clubs")
	var voss: Dictionary = cs.get("C_michael_voss", {})
	_check(free.has(voss), "Your club's old senior coach is on the board, out of work")
	var lines_ok := true
	var bad := ""
	for c in all:
		var l := CoachBoard.come_line(c, "CAR", GameState.season_year)
		if l == "" or l.length() > 60:
			lines_ok = false
			bad = l
	_check(lines_ok, "Every coach has a short line on whether he would come (%s)" % bad)
	var term_ok := true
	for c in rivals:
		if CoachBoard.contract_line(c) == "":
			term_ok = false
	_check(term_ok, "Every coach at a club shows when his contract ends")
	_check(GameState.coach_board("watch").is_empty(), "The watchlist starts empty")
	# A rival club's senior assistant on the watchlist.
	var sa := str(Coaches.staff(cs, "GEE").get("SA", ""))
	var before := (cs[sa] as Dictionary).duplicate(true)
	GameState.set_coach_watched(sa, true)
	var w := GameState.coach_board("watch")
	_check(w.size() == 1 and str(w[0]["cid"]) == sa, "Watch puts him on the watchlist")
	var after := (cs[sa] as Dictionary).duplicate(true)
	after.erase("on_watchlist")
	_check(str(after) == str(before), "Watching him changes nothing else on his record")
	_check(GameState.save_career() and GameState.load_career(), "A career with a watchlist saves and loads")
	var back := GameState.coach_board("watch")
	_check(back.size() == 1 and str(back[0]["cid"]) == sa, "The watchlist comes back after a load")
	GameState.set_coach_watched(sa, false)
	_check(GameState.coach_board("watch").is_empty(), "Watching again takes him off")


## At the season's close each watched coach the market moved gets one line:
## a new club or job, out of work, retired, gone, or a contract ending.
func _test_board_watch_lines() -> void:
	_new_career("CAR")
	var cs: Dictionary = GameState.coaches.duplicate(true)
	var y := GameState.season_year
	var mover := str(Coaches.staff(cs, "GEE").get("FWD", ""))
	var sacked := str(Coaches.staff(cs, "RIC").get("SC", ""))
	var old := str(Coaches.staff(cs, "SYD").get("DEV", ""))
	var gone := str(Coaches.staff(cs, "HAW").get("DEF", ""))
	var ending := str(Coaches.staff(cs, "COL").get("MID", ""))
	var quiet := str(Coaches.staff(cs, "ADE").get("MID", ""))
	for cid in [mover, sacked, old, gone, ending, quiet]:
		CoachBoard.set_watched(cs[cid], true)
	(cs[ending] as Dictionary)["contract_to"] = y + 1
	(cs[quiet] as Dictionary)["contract_to"] = y + 3
	var snap := CoachBoard.watch_snapshot(cs)
	_check(snap.size() == 6, "The snapshot holds each watched coach")
	(cs[mover] as Dictionary)["club"] = "STK"
	(cs[mover] as Dictionary)["job"] = "SA"
	(cs[mover] as Dictionary)["contract_to"] = y + 3
	(cs[sacked] as Dictionary)["status"] = "free"
	(cs[sacked] as Dictionary)["club"] = ""
	(cs[sacked] as Dictionary)["job"] = ""
	(cs[old] as Dictionary)["status"] = "retired"
	cs.erase(gone)
	var lines := CoachBoard.watch_lines(snap, cs, "CAR", y)
	var text := " | ".join(lines)
	_check(lines.size() == 5, "One line for each watched coach who moved, and none for the quiet one (%s)" % text)
	_check(text.contains("new senior assistant at"), "A move to another club says the job and club")
	_check(text.contains("out of work after leaving"), "Losing his job says so")
	_check(text.contains("has retired") and text.contains("has left coaching"), "Retiring and leaving the game say so")
	_check(text.contains("ends after %d" % (y + 1)), "A contract ending next season is a heads-up")


## Staff opens the coach board; a coach's name opens his profile; Watch marks
## him and the Watching filter shows him alone.
func _test_ui_board() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_new_career("CAR")
	tree.root.size = Vector2i(390, 844)
	var staff: Control = load("res://scenes/StaffScene.tscn").instantiate()
	tree.root.add_child(staff)
	for i in range(3):
		await tree.process_frame
	var open := staff.find_child("CoachBoard", true, false) as Button
	_check(open != null and open.is_visible_in_tree(), "Your staff screen has a Coach board button")
	staff.queue_free()
	await tree.process_frame
	var scene: Control = load("res://scenes/CoachBoardScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in range(3):
		await tree.process_frame
	var rows := scene.find_children("BoardRow_*", "Control", true, false)
	_check(rows.size() == GameState.coach_board("all").size(), "The board shows a row for every coach on it (%d)" % rows.size())
	var sa := str(Coaches.staff(GameState.coaches, "GEE").get("SA", ""))
	var name_b := scene.find_child("BoardName_" + sa, true, false) as Button
	_check(name_b != null, "Geelong's senior assistant has a row")
	if name_b != null:
		await _press(name_b, "a coach's name on the board")
		await tree.process_frame
		_check(Staff.profile(_tree(), scene, true) != null, "His name opens his profile")
		_check(bool(scene.call("handle_back")), "Back closes the profile first")
		await tree.process_frame
	var watch_b := scene.find_child("BoardWatch_" + sa, true, false) as Button
	if watch_b != null:
		await _press(watch_b, "Watch")
		await tree.process_frame
	_check(CoachBoard.watched(GameState.coach(sa)), "Watch marks him")
	var again := scene.find_child("BoardWatch_" + sa, true, false) as Button
	_check(again != null and again.text == "Watching", "His button now reads Watching")
	var pick := scene.find_child("BoardFilter_watch", true, false) as Button
	if pick != null:
		await _press(pick, "the Watching filter")
		await tree.process_frame
	var shown := scene.find_children("BoardRow_*", "Control", true, false)
	_check(shown.size() == 1 and str(shown[0].name) == "BoardRow_" + sa, "Watching shows him alone")
	scene.queue_free()
	await tree.process_frame
	GameState.set_coach_watched(sa, false)


## A coach out of work in a free coach's open job, the job opened by releasing
## our forwards coach (row 191, step 2). Returns his cid, or "" when none fits.
func _free_coach_for(job: String) -> String:
	for c in GameState.coach_board("free"):
		if GameState.coach_sign_jobs(str(c["cid"])).has(job):
			return str(c["cid"])
	return ""


## Step 2: in the window you sign a coach out of work into an open job, by the
## same rule as the market (CoachMarket.would_take); outside it you can't.
func _test_board_sign() -> void:
	_new_career("CAR")
	GameState.season.round_index = 1
	_check(not GameState.coach_window_open(), "Mid-season the window is shut")
	var any_free := str(GameState.coach_board("free")[0]["cid"])
	_check(GameState.coach_sign_jobs(any_free).is_empty(), "Mid-season nobody can be signed")
	_check(CoachBoard.window_line(false, 0) == "Signings and approaches open at season close, until Round 1.",
			"The board says when signing opens")
	_offseason_career("CAR")
	_check(GameState.coach_window_open(), "After the season the window is open")
	var fwd := str(Coaches.staff(GameState.coaches, "CAR").get("FWD", ""))
	_check(_free_coach_for("FWD") == "", "With no job open, nobody can be signed")
	GameState.release_staff(fwd)
	_check(GameState._vacancy_open("FWD"), "Releasing our forwards coach opens his job")
	var cid := _free_coach_for("FWD")
	_check(cid != "", "A coach out of work would take the open forwards job")
	if cid == "":
		return
	var c := GameState.coach(cid)
	_check(CoachMarket.would_take(c, "CAR", "FWD", GameState.season_year),
			"He is offered only what he would take on the market")
	var rival := str(Coaches.staff(GameState.coaches, "GEE").get("FWD", ""))
	_check(GameState.coach_sign_jobs(rival).is_empty(), "A rival's coach can't be signed (that's approaching, step 3)")
	_check(not GameState.coach_sign_jobs(cid).has("SC"), "The senior coach's job is never offered")
	_check(not GameState.sign_free_coach(cid, "MID"), "A job that isn't open can't be filled")
	var line := CoachBoard.signed_line(c, "FWD")
	_check(GameState.sign_free_coach(cid, "FWD"), "Sign puts him in the job")
	_check(str(Coaches.staff(GameState.coaches, "CAR").get("FWD", "")) == cid,
			"He is our forwards coach")
	_check(str(c.get("status", "")) == "club" and str(c.get("club", "")) == "CAR", "His record says so too")
	_check(not GameState._vacancy_open("FWD"), "The job is no longer open")
	var said := false
	for n in GameState.news:
		if str(n.get("text", "")) == line:
			said = true
	_check(said, "The news says we signed him (%s)" % line)
	var on := false
	for b in GameState.coach_board("all"):
		if str(b["cid"]) == cid:
			on = true
	_check(not on, "He leaves the board")
	_check(not GameState.sign_free_coach(cid, "FWD"), "He can't be signed twice")
	_check(line.length() <= 70, "The news line is short (%s)" % line)


## The board's Sign button, in the window with a job open.
func _test_ui_board_sign() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_offseason_career("CAR")
	GameState.release_staff(str(Coaches.staff(GameState.coaches, "CAR").get("FWD", "")))
	var cid := _free_coach_for("FWD")
	_check(cid != "", "Someone out of work would take the forwards job")
	tree.root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/CoachBoardScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in range(3):
		await tree.process_frame
	var window := scene.find_child("BoardWindow", true, false) as Label
	_check(window != null and window.text == CoachBoard.window_line(true, 1), "The board says jobs are open")
	var signs := scene.find_children("BoardSign_*", "Button", true, false)
	_check(signs.size() == GameState.coach_board("free").filter(func(c):
			return GameState.coach_sign_jobs(str(c["cid"])).has("FWD")).size(),
			"Every coach who would take the job has a Sign button (%d)" % signs.size())
	var b := scene.find_child("BoardSign_%s_FWD" % cid, true, false) as Button
	_check(b != null and b.text == "Sign as forwards coach", "His row offers the forwards job")
	if b != null:
		await _press(b, "Sign as forwards coach")
		await tree.process_frame
	_check(str(Coaches.staff(GameState.coaches, "CAR").get("FWD", "")) == cid, "Pressing Sign signs him")
	_check(scene.find_children("BoardSign_*", "Button", true, false).is_empty(), "With the job filled, no Sign buttons are left")
	window = scene.find_child("BoardWindow", true, false) as Label
	_check(window != null and window.text == CoachBoard.window_line(true, 0), "The board says no job is open")
	scene.queue_free()
	await tree.process_frame


## Rival coaches we could approach for an open job, each with whether his
## club would keep him (the same rule approach_coach runs).
func _approach_cases(job: String) -> Array:
	var out := []
	var results: Dictionary = GameState._coach_market_ctx({}, {})["results"]
	for c in GameState.coach_board("rivals"):
		var cid := str(c["cid"])
		if not GameState.coach_approach_jobs(cid).has(job):
			continue
		var home := str(c["club"])
		var r: Dictionary = (results.get(home, {}) as Dictionary).duplicate()
		r["flag"] = GameState.premier() == home
		var keeps := CoachMarket.stays(c, CoachBoard.counter_offer(c), job, GameState.season_year, 0, r)
		out.append([cid, keeps])
	return out


## Step 3: approach a rival's coach for an open job. He listens to a step up,
## or to the same job with a year or less left on his contract; his club
## answers by the market's rule; a no says why and holds for the window.
func _test_board_approach() -> void:
	_new_career("CAR")
	GameState.season.round_index = 1
	var any_rival := str(GameState.coach_board("rivals")[0]["cid"])
	_check(GameState.coach_approach_jobs(any_rival).is_empty(), "Mid-season nobody can be approached")
	_offseason_career("CAR")
	var year := GameState.season_year
	# The sideways rule, on a rival's forwards coach.
	var gfwd: Dictionary = GameState.coach(str(Coaches.staff(GameState.coaches, "GEE").get("FWD", ""))).duplicate(true)
	gfwd["contract_to"] = year + 3
	_check(not CoachMarket.would_listen(gfwd, "CAR", "FWD", year),
			"With years left on his contract he won't move across")
	gfwd["contract_to"] = year + 1
	gfwd["sacked_by"] = {}
	gfwd["not_renewed_by"] = {}
	_check(CoachMarket.would_listen(gfwd, "CAR", "FWD", year),
			"With a year or less left he listens to the same job")
	_check(not CoachMarket.would_listen(gfwd, "GEE", "FWD", year), "Nobody moves across within his own club")
	gfwd["sacked_by"] = {"CAR": year}
	_check(not CoachMarket.would_listen(gfwd, "CAR", "FWD", year), "A club that just sacked him still waits")
	# Open our senior assistant's and forwards coach's jobs.
	GameState.release_staff(str(Coaches.staff(GameState.coaches, "CAR").get("SA", "")))
	GameState.release_staff(str(Coaches.staff(GameState.coaches, "CAR").get("FWD", "")))
	var cases := _approach_cases("SA") + _approach_cases("FWD")
	_check(cases.size() > 0, "Some rival coaches would listen (%d)" % cases.size())
	var stay_case := []
	var join_case := []
	for k in cases:
		if bool(k[1]) and stay_case.is_empty():
			stay_case = k
		elif not bool(k[1]) and join_case.is_empty():
			join_case = k
	_check(not stay_case.is_empty() and not join_case.is_empty(),
			"Some clubs keep their coach and some lose him (%d cases)" % cases.size())
	if not stay_case.is_empty():
		var cid := str(stay_case[0])
		var c := GameState.coach(cid)
		var job := "SA" if GameState.coach_approach_jobs(cid).has("SA") else "FWD"
		var home := str(c["club"])
		var ans := GameState.approach_coach(cid, job)
		_check(not bool(ans.get("joined", true)), "His club keeps him, as the rule says")
		_check(str(c["club"]) == home, "He stays at his club")
		var line := str(ans.get("line", ""))
		_check(line.contains("turned us down") and line.contains(GameDB.club_short(home)),
				"The answer says who kept him and why (%s)" % line)
		_check(GameState.coach_approach_jobs(cid).is_empty(), "One approach a window: he can't be asked again")
		_check(CoachBoard.come_line(c, "CAR", year) == "Turned us down this off-season", "His row says he turned us down")
		_check(GameState.approach_coach(cid, job).is_empty(), "A second approach does nothing")
	if not join_case.is_empty():
		var cid := str(join_case[0])
		var c := GameState.coach(cid)
		var job := "SA" if GameState.coach_approach_jobs(cid).has("SA") else "FWD"
		var home := str(c["club"])
		var old_job := str(c["job"])
		var ans := GameState.approach_coach(cid, job)
		_check(bool(ans.get("joined", false)), "His club can't keep him, as the rule says")
		_check(str(Coaches.staff(GameState.coaches, "CAR").get(job, "")) == cid, "He takes our open job")
		var filled := str(Coaches.staff(GameState.coaches, home).get(old_job, ""))
		_check(filled != "" and filled != cid, "His old club fills the job he left")
		_check(str(GameState.coach(filled).get("club", "")) == home, "The new man works there")
		var said := false
		for n in GameState.news:
			if str(n.get("text", "")) == str(ans.get("line", "")):
				said = true
		_check(said, "The news says he joined us (%s)" % str(ans.get("line", "")))
	_check(GameState.approach_coach(any_rival, "MID").is_empty(), "A job that isn't open can't be offered")


## The board's Approach button and its answer.
func _test_ui_board_approach() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_offseason_career("CAR")
	GameState.release_staff(str(Coaches.staff(GameState.coaches, "CAR").get("SA", "")))
	var cases := _approach_cases("SA")
	_check(not cases.is_empty(), "A rival's coach would listen to our senior assistant job")
	if cases.is_empty():
		return
	var cid := str(cases[0][0])
	tree.root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/CoachBoardScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in range(3):
		await tree.process_frame
	var b := scene.find_child("BoardApproach_%s_SA" % cid, true, false) as Button
	_check(b != null and b.text == "Approach for senior assistant", "His row offers our senior assistant job")
	if b != null:
		await _press(b, "Approach for senior assistant")
		await tree.process_frame
		var offer := scene.find_child("OfferGo_%s_0" % cid, true, false) as Button
		_check(offer != null and not offer.disabled, "Nothing is asked yet: his offers open first")
		await _press(offer, "Offer")
		await tree.process_frame
	var ans := scene.find_child("BoardAnswer", true, false) as Label
	_check(ans != null and ans.text == str(GameState.news[0].get("text", "")), "The board shows his answer")
	_check(scene.find_child("BoardApproach_%s_SA" % cid, true, false) == null, "He can't be approached again")
	scene.queue_free()
	await tree.process_frame


## A coach out of work with a filled job at our club worth making room in.
func _room_coach() -> String:
	for c in GameState.coach_board("free"):
		if GameState.coach_room_job(str(c["cid"])) != "":
			return str(c["cid"])
	return ""


## True when no job at our club has two coaches in it.
func _one_per_job() -> bool:
	var seen := {}
	for cid in GameState.coaches:
		var c: Dictionary = GameState.coaches[cid]
		if str(c.get("status", "")) != "club" or str(c.get("club", "")) != "CAR":
			continue
		if seen.has(str(c["job"])):
			return false
		seen[str(c["job"])] = true
	return true


## Step 4's rules for the man in the job (director 12 Dec, Q5): he moves down
## if he agrees, by his record, to the highest open job below his; otherwise,
## or with no lower job open, he leaves.
func _test_board_room_rules() -> void:
	var year := 2026
	var inc := {"cid": "t1", "name": "Sam Test", "job": "SA", "rep": 80, "born": year - 45}
	_check(not CoachBoard.would_step_down(inc, year), "A senior assistant with a strong record won't step down")
	var ans := CoachBoard.room_answer(inc, ["DEV"], year)
	_check(str(ans["move"]) == "" and str(ans["line"]).contains("won't take a lower job"),
			"So he would leave the club (%s)" % str(ans["line"]))
	inc["rep"] = CoachMarket.keen_bar("SA") - 1
	_check(CoachBoard.would_step_down(inc, year), "One whose record is below the bar for his job agrees")
	inc["rep"] = 80
	inc["born"] = year + 1 - (CoachMarket.RETIRE_FROM - 4)
	_check(CoachBoard.would_step_down(inc, year), "So does one near the end of his career")
	ans = CoachBoard.room_answer(inc, ["DEV", "FWD"], year)
	_check(str(ans["move"]) == "FWD", "He takes the highest open job below his")
	_check(str(ans["line"]).contains("would step down to forwards coach"), "His answer says so (%s)" % str(ans["line"]))
	_check(CoachBoard.step_down_job(inc, ["SA"]) == "", "He never shares his own job")
	ans = CoachBoard.room_answer(inc, [], year)
	_check(str(ans["move"]) == "" and str(ans["line"]).contains("no lower job is open"),
			"With no lower job open he leaves (%s)" % str(ans["line"]))
	var dev := {"cid": "t2", "job": "DEV", "rep": 0, "born": year - 40}
	_check(CoachBoard.step_down_job(dev, ["DEV", "FWD"]) == "", "There is nothing below development coach")


## Step 4: sign a coach out of work for a filled job. You see what the man in
## it would do; Go ahead moves him down or out, and the newcomer takes the job.
func _test_board_room() -> void:
	_new_career("CAR")
	GameState.season.round_index = 1
	var any_free := str(GameState.coach_board("free")[0]["cid"])
	_check(GameState.coach_room_job(any_free) == "", "Mid-season nobody can be gone after")
	_offseason_career("CAR")
	_check(CoachBoard.window_line(true, 0).contains("making room"), "With every job filled the board says how it works")
	var year := GameState.season_year
	# Open the development job so the man in a higher job has somewhere to go.
	var dev := str(Coaches.staff(GameState.coaches, "CAR").get("DEV", ""))
	GameState.release_staff(dev)
	var cid := _room_coach()
	_check(cid != "", "A coach out of work is worth making room for")
	if cid == "":
		return
	var c := GameState.coach(cid)
	var job := GameState.coach_room_job(cid)
	_check(job != "SC" and job != "DEV", "The job is a filled one, never yours (%s)" % job)
	_check(CoachMarket.would_take(c, "CAR", job, year), "He would take it on the market")
	_check(CoachMarket.level(job) > CoachMarket.level("DEV") or not GameState.coach_sign_jobs(cid).has("DEV"),
			"It's only offered above any open job he'd take")
	_check(CoachBoard.room_label(c, job).begins_with("Sign as ") and CoachBoard.room_label(c, job).ends_with("…"),
			"The button says it's a signing, with more to come (%s)" % CoachBoard.room_label(c, job))
	var icid := str(Coaches.staff(GameState.coaches, "CAR").get(job, ""))
	var inc := GameState.coach(icid)
	# Make sure he agrees, then the answer and the move.
	inc["rep"] = 0
	var ans := GameState.coach_room_answer(job)
	_check(str(ans.get("cid", "")) == icid, "The answer is the man in the job's")
	_check(str(ans.get("move", "")) == "DEV", "He'd step down to the open development job")
	var before := GameState.news.size()
	_check(GameState.coach_room_go(cid, "MID" if job != "MID" else "FWD").is_empty(), "Only the job on his row can be gone after")
	var out := GameState.coach_room_go(cid, job)
	_check(bool(out.get("joined", false)), "Go ahead signs him")
	_check(str(Coaches.staff(GameState.coaches, "CAR").get(job, "")) == cid, "He holds the job")
	_check(str(inc["club"]) == "CAR" and str(inc["job"]) == "DEV", "The man in it moved down to development coach")
	_check(not GameState._vacancy_open("DEV") and not GameState._vacancy_open(job), "Neither job is left open")
	_check(_one_per_job(), "No job at our club has two coaches")
	_check(GameState.news.size() >= before + 2, "The news has the move and the signing")
	_check(str(out.get("line", "")).contains("moves down to development coach"), "The answer says what happened (%s)" % str(out.get("line", "")))
	# Next, one who won't step down: he leaves, as one we let go.
	var cid2 := _room_coach()
	_check(cid2 != "", "Another coach out of work is worth making room for")
	if cid2 == "":
		return
	var job2 := GameState.coach_room_job(cid2)
	var icid2 := str(Coaches.staff(GameState.coaches, "CAR").get(job2, ""))
	var inc2 := GameState.coach(icid2)
	inc2["rep"] = 95
	inc2["born"] = year - 40
	_check(str(GameState.coach_room_answer(job2).get("move", "x")) == "", "He won't step down")
	GameState.coach_room_go(cid2, job2)
	_check(str(Coaches.staff(GameState.coaches, "CAR").get(job2, "")) == cid2, "The newcomer holds the job")
	_check(str(inc2["status"]) == "free" and str(inc2["club"]) == "", "The man in it left the club")
	_check(int((inc2["sacked_by"] as Dictionary).get("CAR", -1)) == year, "He won't come straight back")
	_check(not GameState.relations.has(Council.KEY_PREFIX + icid2), "His loyalty to us goes with him")
	_check(_one_per_job(), "Still one coach a job")


## Step 4 with a rival's coach: if his club keeps him, the man in our job is
## untouched; if he comes, the man in our job moves down or leaves.
func _test_board_room_approach() -> void:
	_offseason_career("CAR")
	var year := GameState.season_year
	var results: Dictionary = GameState._coach_market_ctx({}, {})["results"]
	var stay := []
	var come := []
	for c in GameState.coach_board("rivals"):
		var cid := str(c["cid"])
		var job := GameState.coach_room_job(cid)
		if job == "":
			continue
		var home := str(c["club"])
		var r: Dictionary = (results.get(home, {}) as Dictionary).duplicate()
		r["flag"] = GameState.premier() == home
		var keeps := CoachMarket.stays(c, CoachBoard.counter_offer(c), job, year, 0, r)
		if keeps and stay.is_empty():
			stay = [cid, job]
		elif not keeps and come.is_empty():
			come = [cid, job]
	_check(not stay.is_empty() or not come.is_empty(), "A rival's coach is worth making room for")
	if not stay.is_empty():
		var job := str(stay[1])
		var icid := str(Coaches.staff(GameState.coaches, "CAR").get(job, ""))
		_check(CoachBoard.room_label(GameState.coach(str(stay[0])), job).begins_with("Approach for "),
				"For a rival's coach the button is an approach")
		var out := GameState.coach_room_go(str(stay[0]), job)
		_check(not bool(out.get("joined", true)), "His club keeps him")
		_check(str(Coaches.staff(GameState.coaches, "CAR").get(job, "")) == icid, "Our man keeps his job")
		_check(GameState.coach_room_job(str(stay[0])) == "", "One approach a window")
	if not come.is_empty():
		var cid := str(come[0])
		var job := str(come[1])
		var home := str(GameState.coach(cid)["club"])
		var old_job := str(GameState.coach(cid)["job"])
		var icid := str(Coaches.staff(GameState.coaches, "CAR").get(job, ""))
		var out := GameState.coach_room_go(cid, job)
		_check(bool(out.get("joined", false)), "His club can't keep him")
		_check(str(Coaches.staff(GameState.coaches, "CAR").get(job, "")) == cid, "He takes the job")
		_check(str(GameState.coach(icid).get("job", "")) != job or str(GameState.coach(icid).get("club", "")) != "CAR",
				"Our man made room")
		_check(str(Coaches.staff(GameState.coaches, home).get(old_job, "")) != "", "His old club fills his job")
		_check(_one_per_job(), "One coach a job")


## The board's making-room button: the answer first, Cancel leaves everything,
## Go ahead does it.
func _test_ui_board_room() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_offseason_career("CAR")
	var cid := _room_coach()
	_check(cid != "", "A coach out of work is worth making room for")
	if cid == "":
		return
	var job := GameState.coach_room_job(cid)
	var icid := str(Coaches.staff(GameState.coaches, "CAR").get(job, ""))
	tree.root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/CoachBoardScene.tscn").instantiate()
	tree.root.add_child(scene)
	for i in range(3):
		await tree.process_frame
	var label := CoachBoard.room_label(GameState.coach(cid), job)
	var b := scene.find_child("BoardRoom_%s_%s" % [cid, job], true, false) as Button
	_check(b != null and b.text == label, "His row offers the filled job (%s)" % label)
	if b == null:
		scene.queue_free()
		return
	await _press(b, label)
	await tree.process_frame
	var ans := scene.find_child("BoardRoomAnswer_" + cid, true, false) as Label
	_check(ans != null and ans.text == str(GameState.coach_room_answer(job)["line"]),
			"The row shows what our man in the job would do")
	_check(str(Coaches.staff(GameState.coaches, "CAR").get(job, "")) == icid, "Nothing has moved yet")
	var no := scene.find_child("BoardRoomCancel_" + cid, true, false) as Button
	if no != null:
		await _press(no, "Cancel")
		await tree.process_frame
	_check(scene.find_child("BoardRoomPanel_" + cid, true, false) == null, "Cancel closes the answer")
	_check(str(Coaches.staff(GameState.coaches, "CAR").get(job, "")) == icid, "Cancel changes nothing")
	b = scene.find_child("BoardRoom_%s_%s" % [cid, job], true, false) as Button
	if b != null:
		await _press(b, label)
		await tree.process_frame
	var go := scene.find_child("BoardRoomGo_" + cid, true, false) as Button
	_check(go != null, "Go ahead is there")
	if go != null:
		await _press(go, "Go ahead")
		await tree.process_frame
	_check(str(Coaches.staff(GameState.coaches, "CAR").get(job, "")) == cid, "Go ahead signs him into the job")
	var top := scene.find_child("BoardAnswer", true, false) as Label
	_check(top != null and top.text.contains("We have signed"), "The board says what happened")
	_check(_one_per_job(), "One coach a job")
	scene.queue_free()
	await tree.process_frame


# ---------------------------------------------------------------------------
# Step 5: rival clubs working the market by the same rules
# ---------------------------------------------------------------------------
const MKT_YEAR := 2026


## A league's coaches for a market test (CAR is ours), plus a star coach "ZZ"
## shaped like Geelong's man in `job`: much better, and barred from every
## club but Geelong (a recent sacking), so the test can say where he goes.
func _market_world(job: String) -> Dictionary:
	var coaches: Dictionary = Coaches.seed("CAR")
	for cid in coaches:
		CoachMarket.ensure_fields(coaches[cid], MKT_YEAR)
	var model: Dictionary = coaches[str(Coaches.staff(coaches, "GEE")[job])]
	var zz: Dictionary = model.duplicate(true)
	zz["cid"] = "ZZ"
	zz["generic_name"] = "Zed Zee"
	zz["real_name"] = ""
	zz["status"] = "free"
	zz["club"] = ""
	zz["job"] = ""
	zz["skills"] = {"teach": 92, "tactics": 92, "manage": 92}
	zz["rep"] = 85
	zz["born"] = MKT_YEAR - 45
	zz["stints"] = [["ADE", job, MKT_YEAR - 4, MKT_YEAR - 1]]
	zz["moves"] = []
	zz.erase("promise")
	zz.erase("contract_to")
	var barred := {}
	for club in GameDB.active_clubs(MKT_YEAR + 1):
		if club != "GEE":
			barred[club] = MKT_YEAR
	zz["sacked_by"] = barred
	zz["not_renewed_by"] = {}
	coaches["ZZ"] = zz
	# Nobody else from outside may join Geelong this off-season (a recent
	# sacking there), so the test reads ZZ's move alone.
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if cid != "ZZ" and not (str(c.get("status", "")) == "club" and str(c.get("club", "")) == "GEE"):
			if not (c.get("sacked_by") is Dictionary):
				c["sacked_by"] = {}
			(c["sacked_by"] as Dictionary)["GEE"] = MKT_YEAR
	return coaches


## The filled Geelong job ZZ is worth making room in: the first, in fill
## order, where he beats the man in it by ROOM_MARGIN ("" if none).
func _room_target(coaches: Dictionary) -> String:
	var staff := Coaches.staff(coaches, "GEE")
	var zz: Dictionary = coaches["ZZ"]
	for job in CoachMarket.FILL_ORDER:
		if job == "SC" or not staff.has(job) or not CoachMarket.would_listen(zz, "GEE", job, MKT_YEAR):
			continue
		var inc: Dictionary = coaches[str(staff[job])]
		if CoachMarket.hire_score(zz, "GEE", job, MKT_YEAR, 777) >= \
				CoachMarket.hire_score(inc, "GEE", job, MKT_YEAR, 777) + CoachMarket.ROOM_MARGIN:
			return job
	return ""


## One off-season on `coaches`, every club's season a pass; ctx adds to it.
func _run_market(coaches: Dictionary, extra := {}) -> Dictionary:
	var res := {}
	for club in GameDB.active_clubs(MKT_YEAR):
		res[club] = {"met": true, "severe": false, "finals": false}
	var ctx := {"coaches": coaches, "archive": {}, "year": MKT_YEAR, "my_club": "CAR",
			"clubs": GameDB.active_clubs(MKT_YEAR + 1), "results": res, "premier": "", "seed": 777}
	ctx.merge(extra, true)
	return CoachMarket.offseason(ctx)


## Every club has at most one coach in each job.
func _one_coach_a_job(coaches: Dictionary) -> bool:
	var seen := {}
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) != "club":
			continue
		var k := "%s|%s" % [c["club"], c["job"]]
		if seen.has(k):
			return false
		seen[k] = true
	return true


## Rivals fill an open job with a coach who moves sideways when his contract
## has a year or less left (director 11 Dec, Q3), the rule you play by; a
## senior coach never moves sideways to another senior coach's job.
func _test_rivals_sideways() -> void:
	var sc := {"cid": "s", "status": "club", "club": "ADE", "job": "SC", "contract_to": MKT_YEAR + 1,
			"sacked_by": {}, "not_renewed_by": {}, "former_sc": true, "since": MKT_YEAR - 4, "rep": 70}
	_check(not CoachMarket.would_listen(sc, "GEE", "SC", MKT_YEAR), "A senior coach doesn't move sideways")
	for left in [1, 3]:
		var coaches := _market_world("SA")
		var zz: Dictionary = coaches["ZZ"]
		# ZZ is Adelaide's senior assistant now, settled, with `left` years to run.
		var ade_sa := str(Coaches.staff(coaches, "ADE")["SA"])
		coaches[ade_sa]["status"] = "free"
		coaches[ade_sa]["club"] = ""
		coaches[ade_sa]["job"] = ""
		zz["status"] = "club"
		zz["club"] = "ADE"
		zz["job"] = "SA"
		zz["since"] = MKT_YEAR - 2
		zz["contract_to"] = MKT_YEAR + left
		zz["stints"] = [["ADE", "SA", MKT_YEAR - 2, 0]]
		# Geelong's senior assistant's job is open, and none of their own line
		# coaches has the record to step up to it.
		for cid in Coaches.staff(coaches, "GEE").values():
			coaches[str(cid)]["rep"] = CoachMarket.keen_bar("SA") - 10
		var gee_sa := str(Coaches.staff(coaches, "GEE")["SA"])
		coaches[gee_sa]["status"] = "retired"
		coaches[gee_sa]["club"] = ""
		coaches[gee_sa]["job"] = ""
		var out := _run_market(coaches)
		if left == 1:
			_check(str(zz["club"]) == "GEE" and str(zz["job"]) == "SA",
					"With a year left he moves across to Geelong's open senior assistant job (%s %s)" % [zz["club"], zz["job"]])
			_check(int(out["log"].get("lateral", 0)) >= 1, "The market counts the sideways move")
		else:
			_check(str(zz["club"]) == "ADE", "With three years left he stays put")
		_check(_one_coach_a_job(coaches), "Every club has one coach a job (%d years left)" % left)


## Rivals make room by your rule (Q5): a much better coach who would come
## takes a filled job; the man in it steps down to an open lower job if he
## agrees, otherwise he leaves as one the club let go. If the newcomer's club
## keeps him, nothing moves.
func _test_rivals_make_room() -> void:
	# He won't step down (a settled record, not near the end): he leaves.
	var coaches := _market_world("FWD")
	for cid in Coaches.staff(coaches, "GEE").values():
		var c: Dictionary = coaches[str(cid)]
		c["rep"] = CoachMarket.keen_bar(str(c["job"]))
		c["born"] = MKT_YEAR - 45
		c["contract_to"] = MKT_YEAR + 2
	var job := _room_target(coaches)
	_check(job != "", "ZZ is worth making room for at Geelong")
	if job == "":
		return
	var inc: Dictionary = coaches[str(Coaches.staff(coaches, "GEE")[job])]
	var out := _run_market(coaches)
	_check(str(coaches["ZZ"]["club"]) == "GEE" and str(coaches["ZZ"]["job"]) == job,
			"Geelong make room for the much better coach (%s %s)" % [coaches["ZZ"]["club"], coaches["ZZ"]["job"]])
	_check(int(out["log"].get("room", 0)) >= 1, "The market counts the room made")
	_check(str(inc["status"]) != "club" or str(inc["club"]) != "GEE",
			"The man in the job, with a settled record, leaves")
	_check(int((inc["sacked_by"] as Dictionary).get("GEE", -1)) == MKT_YEAR, "As one Geelong let go")
	_check(_one_coach_a_job(coaches), "Every club has one coach a job")
	# He agrees to step down (a record below the bar), and Geelong's
	# development job is open: he takes it.
	coaches = _market_world("FWD")
	for cid in Coaches.staff(coaches, "GEE").values():
		coaches[str(cid)]["contract_to"] = MKT_YEAR + 2
		coaches[str(cid)]["born"] = MKT_YEAR - 45
	var dev := str(Coaches.staff(coaches, "GEE")["DEV"])
	coaches[dev]["status"] = "retired"
	coaches[dev]["club"] = ""
	coaches[dev]["job"] = ""
	job = _room_target(coaches)
	_check(job != "" and job != "DEV", "ZZ is worth making room for above development coach")
	if job == "" or job == "DEV":
		return
	inc = coaches[str(Coaches.staff(coaches, "GEE")[job])]
	# Well below, so the season's reputation update leaves him below.
	inc["rep"] = CoachMarket.keen_bar(job) - 20
	inc["born"] = MKT_YEAR - 45
	_check(_room_target(coaches) == job, "A lower record leaves him the man to make room over")
	_run_market(coaches)
	_check(str(coaches["ZZ"]["job"]) == job and str(coaches["ZZ"]["club"]) == "GEE", "The newcomer takes the job")
	_check(str(inc["club"]) == "GEE" and str(inc["job"]) == "DEV",
			"The man in it steps down to the open development job (%s %s)" % [inc["club"], inc["job"]])
	_check(_one_coach_a_job(coaches), "Still one coach a job")
	# The newcomer is Adelaide's: their counter decides, and if they keep him
	# Geelong's man stays.
	coaches = _market_world("FWD")
	for cid in Coaches.staff(coaches, "GEE").values():
		coaches[str(cid)]["contract_to"] = MKT_YEAR + 2
	var ade_fwd := str(Coaches.staff(coaches, "ADE")["FWD"])
	coaches[ade_fwd]["status"] = "free"
	coaches[ade_fwd]["club"] = ""
	coaches[ade_fwd]["job"] = ""
	var zz: Dictionary = coaches["ZZ"]
	zz["status"] = "club"
	zz["club"] = "ADE"
	zz["job"] = "FWD"
	zz["since"] = MKT_YEAR - 2
	zz["contract_to"] = MKT_YEAR + 1
	zz["stints"] = [["ADE", "FWD", MKT_YEAR - 2, 0]]
	job = _room_target(coaches)
	_check(job != "", "Adelaide's man is worth making room for at Geelong")
	if job == "":
		return
	var inc_id := str(Coaches.staff(coaches, "GEE")[job])
	var kept := CoachMarket.stays(zz, CoachBoard.counter_offer(zz), job, MKT_YEAR, 0, {"met": true})
	_run_market(coaches)
	if kept:
		_check(str(zz["club"]) == "ADE", "Adelaide keep him, as their counter says")
		_check(str(coaches[inc_id]["club"]) == "GEE" and str(coaches[inc_id]["job"]) == job,
				"So Geelong's man keeps his job")
	else:
		_check(str(zz["club"]) == "GEE", "Adelaide can't keep him, so he goes")
	_check(_one_coach_a_job(coaches), "One coach a job")


## Your coaches: rivals take them only as before (not one you kept, at most
## two a season), and a move you agreed in the finals to a job someone holds
## goes through, the man in it making room.
func _test_rivals_and_yours() -> void:
	var coaches := _market_world("FWD")
	coaches.erase("ZZ")
	var mine := str(Coaches.staff(coaches, "CAR")["FWD"])
	var me: Dictionary = coaches[mine]
	me["skills"] = {"teach": 92, "tactics": 92, "manage": 92}
	me["rep"] = 85
	me["contract_to"] = MKT_YEAR + 1
	var protected := {}
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) == "club" and str(c.get("club", "")) == "CAR":
			protected[cid] = true
	_run_market(coaches, {"protected": protected})
	_check(str(me["club"]) == "CAR" and str(me["job"]) == "FWD", "A coach you kept stays, however good")
	# A deal you agreed: Geelong's forwards job, which someone holds.
	coaches = _market_world("FWD")
	coaches.erase("ZZ")
	mine = str(Coaches.staff(coaches, "CAR")["FWD"])
	me = coaches[mine]
	var inc_id := str(Coaches.staff(coaches, "GEE")["FWD"])
	var out := _run_market(coaches, {"promised": {mine: ["GEE", "FWD"]}})
	_check(str(me["club"]) == "GEE" and str(me["job"]) == "FWD", "Your coach joins Geelong as agreed")
	_check(str(coaches[inc_id]["club"]) != "GEE" or str(coaches[inc_id]["job"]) != "FWD",
			"Geelong's man made room")
	var open := false
	for v in out["vacancies"]:
		if str(v["job"]) == "FWD":
			open = true
	_check(open, "Our forwards job is open for us to fill")
	_check(_one_coach_a_job(coaches), "One coach a job")
