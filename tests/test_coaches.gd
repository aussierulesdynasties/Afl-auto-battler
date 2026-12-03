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
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		GameState.set_setting("seen_%s_intro" % key, true)
	await _t("_test_ui")
	await _t("_test_ui_expiring")
	await _t("_test_ui_promise_fits")
	await _t("_test_ui_first_staff")
	await _t("_test_ui_pc")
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
		var want := 5 if code == "CAR" else 6
		if staff.size() != want:
			six = false
			bad = "%s has %d" % [code, staff.size()]
		for job in Coaches.JOBS:
			if job == "SC" and code == "CAR":
				continue
			if not staff.has(job):
				six = false
				bad = "%s has no %s" % [code, job]
	_check(six, "Every AI club has six coaches, yours five plus you (%s)" % bad)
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
	var again := Coaches.seed("CAR")
	_check(str(again) == str(cs), "Seeding is deterministic")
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
	_check(Coaches.staff(GameState.coaches, "ADE").size() == 5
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
	_check(GameState.first_staff_open() and GameState.staff_vacancies.size() == 5,
			"A created club's career opens with five jobs to fill")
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
		sided = sided and t.contains("Gain:") and t.contains("Consequence:") and t.contains("%")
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
	_check(GameDB.player_display_name(hired) == want and GameState.staff_vacancies.size() == 4,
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
	_check(GameState.club_staff("PMB").has("DEV") and GameState.staff_vacancies.size() == 3,
			"Auto-fill gives a job the club's pick")
	scene.queue_free()
	await tree.process_frame
