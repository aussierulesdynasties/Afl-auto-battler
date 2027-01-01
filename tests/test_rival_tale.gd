extends RefCounted
## Run by tests/run_rival_tale_tests.gd (suite "rival_tale").
## A rival senior coach's career as a story (RivalTale.gd): three pinned careers the director read
## before it was built, every way a job can start and end, every sentence whole and every number a
## fact, nothing claimed that the save can't show, and the screens it is read on. Seasons are made up.

const NAMES := {"FRE": "Fremantle", "GEE": "Geelong", "NTH": "North Melbourne", "SYD": "Sydney", "GWS": "Greater Western Sydney",
		"WBD": "the Western Bulldogs", "PAD": "Port Adelaide", "STK": "St Kilda", "GCS": "Gold Coast", "COL": "Collingwood", "ESS": "Essendon"}
const Ran := preload("res://tests/functions_ran.gd")

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run(tree: SceneTree) -> void:
	_tree = tree
	await _tree.process_frame
	GameState.replay_seed = 2027
	GameState.career_seed = 2027
	GameState.autosave_enabled = false
	GameState.save_path = "user://test_rival_tale.save"
	GameState.settings_path = "user://test_rival_tale.cfg"
	GameState.delete_saved_career()
	_t("_test_bank_is_sound")
	_t("_test_great")
	_t("_test_sad")
	_t("_test_your_old_job")
	_t("_test_endings")
	_t("_test_only_what_is_known")
	_t("_test_nothing_to_tell")
	_t("_test_she")
	_t("_test_you_are_an_heir")
	_t("_test_archive_keeps_how_he_went")
	_t("_test_reads_right")
	await _t("_test_screens")
	GameState.reset()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Rival tale", self))
	for f in failures:
		print("  FAIL: " + f)


# ---------------------------------------------------------------------------
# Made-up careers
# ---------------------------------------------------------------------------
## One season: who played the Grand Final and where the clubs in `at` ({code: place}) finished of 18.
func _year(y: int, premier: String, runner: String, at := {}) -> Dictionary:
	var ladder := []
	for i in range(18):
		ladder.append("X%d" % i)
	for code in at:
		ladder[int(at[code]) - 1] = code
	var finals := [premier, runner]
	for i in range(10):
		if not finals.has(ladder[i]):
			finals.append(ladder[i])
	return {"year": y, "premier": premier, "runner_up": runner, "ladder_order": ladder, "finalists": finals}


func _coach(name: String, stints: Array, more := {}) -> Dictionary:
	var c := {"cid": "C_" + name, "real_name": name, "stints": stints, "status": "club", "sacked_by": {}, "not_renewed_by": {}}
	c.merge(more, true)
	return c


func _ctx(c: Dictionary, roll: Array, you := [["FRE", 2027, 0, ""]], bosses := {}) -> Dictionary:
	return {"coach": c, "roll": roll, "you": you.map(func(s): return {"code": s[0], "from": s[1], "to": s[2], "left": s[3]}), "start": int(you[0][1]),
			"boss": func(code, year): return str((bosses.get(code, {}) as Dictionary).get(year, "")), "club_name": func(code): return str(NAMES.get(code, code))}


func _text(ctx: Dictionary) -> String:
	return "\n".join(PackedStringArray(RivalTale.tell(ctx).map(func(ch): return str(ch["text"]))))


func _says(ctx: Dictionary, want: Array, why: String) -> void:
	var said := _text(ctx)
	for w in want:
		_check(said.contains(str(w)), "%s says \"%s\": %s" % [why, w, said])


## Geelong won or lost every Grand Final from 2033 to 2041, two of them to your Fremantle.
func _great() -> Dictionary:
	var roll := [_year(2027, "STK", "COL", {"NTH": 4}), _year(2028, "STK", "COL", {"NTH": 1}), _year(2029, "STK", "COL", {"NTH": 11})]
	for y in [2030, 2031, 2032]:
		roll.append(_year(y, "STK", "COL", {"GEE": 17}))
	for y in range(2033, 2042):
		roll.append(_year(y, "FRE", "GEE", {"FRE": 1, "GEE": 2}) if y in [2037, 2039] else _year(y, "GEE", "GWS", {"GEE": 1, "GWS": 2}))
	return _ctx(_coach("Sam Great", [["NTH", "SC", 2026, 2029], ["SYD", "SA", 2030, 2032], ["GEE", "SC", 2033, 2041]], {"left": 2042}), roll)


## Greater Western Sydney lost to Geelong every year he had them.
func _sad() -> Dictionary:
	var roll := [_year(2032, "STK", "COL", {"GWS": 17})]
	for y in range(2033, 2038):
		roll.append(_year(y, "GEE", "GWS", {"GEE": 1, "GWS": 2}))
	roll.append(_year(2038, "GEE", "COL", {"GWS": 4}))
	return _ctx(_coach("Ben Sad", [["GWS", "SA", 2028, 2032], ["GWS", "SC", 2033, 0]]), roll, [["FRE", 2027, 0, ""]],
			{"GEE": {2033: "Sam Great", 2034: "Sam Great", 2035: "Sam Great", 2036: "Joe Other", 2037: "Joe Other"}})


## The Bulldogs signed him, then hired you; he got the job you were sacked from and beat you with it.
func _odd() -> Dictionary:
	return _ctx(_coach("Jay Odd", [["WBD", "SA", 2026, 2029], ["STK", "FWD", 2030, 2037], ["PAD", "DEF", 2038, 2041], ["WBD", "SC", 2042, 2041], ["FRE", "SC", 2042, 2043]],
			{"left": 2044}), [_year(2041, "STK", "COL", {"FRE": 18}), _year(2042, "STK", "COL", {"FRE": 16}), _year(2043, "FRE", "WBD", {"FRE": 1, "WBD": 2})],
			[["FRE", 2027, 2041, "sacked"], ["WBD", 2042, 0, ""]])


# ---------------------------------------------------------------------------
# The tests
# ---------------------------------------------------------------------------
func _test_bank_is_sound() -> void:
	var angles: Dictionary = RivalTale.bank()["angles"]
	_check(CareerTale.validate(angles) == [], "the phrase bank is sound: %s" % [CareerTale.validate(angles)])
	var code := FileAccess.get_file_as_string("res://scripts/sim/RivalTale.gd")
	for a in angles:
		for ph in angles[a]["coach"]:
			_check(CopyRules.check(str(ph).replace("_", "")) == [], "%s keeps the copy rules: %s" % [a, ph])
			_check(str(ph).ends_with("."), "%s is a sentence" % a)
	# Every phrase the code names is in the bank, and its endings for when the club then hired you.
	for m in RegEx.create_from_string("[^a-z]_beat\\(\"([a-z_]+)\"(?! \\+)").search_all(code):
		_check(angles.has(m.get_string(1)), "the bank has %s" % m.get_string(1))
	for a in ["end_sacked", "end_sacked_bare", "end_sacked_flag", "end_sacked_flags", "end_sacked_anyway", "end_not_renewed", "end_not_renewed_bare"]:
		_check(angles.has(a + "_you"), "%s has its version for you" % a)
	for a in ["made_was", "first_lost_was"]:
		_check(angles.has(a) and angles.has(a + "_last"), "%s has its version for a club that finished last" % a)


func _test_great() -> void:
	var story := RivalTale.tell(_great())
	_check(story.map(func(c): return [c["club"], c["from"], c["to"]]) == [["NTH", 2026, 2029], ["GEE", 2033, 2041]], "a chapter for each senior job")
	_check(str(story[0]["text"]) == "Great was coaching North Melbourne when you got your first job in 2027. North Melbourne finished on top of the ladder in 2028, but didn't make the Grand Final. They finished 11th in 2029, and in 2030 Great became Sydney's senior assistant.",
			"the first chapter: %s" % story[0]["text"])
	_check(str(story[1]["text"]) == "Geelong had just finished 17th when they made Great their senior coach for 2033. He won the flag in his first season there, and took Geelong to the Grand Final in all nine of his seasons. He won seven flags. He lost only two Grand Finals, in 2037 and 2039, and your Fremantle beat him both times. He won the flag in 2041 and then retired.",
			"the second: %s" % story[1]["text"])
	_check(RivalTale.tell(_great()) == story, "the same career always tells the same story")


func _test_sad() -> void:
	_says(_sad(), ["Sad was Greater Western Sydney's senior assistant for five seasons before they made him senior coach for 2033.",
			"Greater Western Sydney had just finished 17th, and Sad took them to the Grand Final in his first season, but Geelong beat them.",
			"He has now lost five Grand Finals in six seasons, and Geelong won all five.", "Sam Great coached Geelong in three of them.",
			"have never finished lower than 4th under Sad", "He is still waiting for his first flag."], "the nearly man")


func _test_your_old_job() -> void:
	_says(_odd(), ["Odd was an assistant coach for 16 seasons, at three different clubs, before the Western Bulldogs made him their senior coach for 2042.",
			"He never coached a game for the Western Bulldogs, because their board decided it wanted you instead.",
			"Fremantle had just sacked you, so they gave Odd your old job.", "They finished 16th in his first season.",
			"In 2043 Odd's Fremantle beat your Western Bulldogs in the Grand Final.", "Odd then retired."], "the man with your old job")
	# He worked for you, and you walked out of the job he got.
	_says(_ctx(_coach("Ned Aide", [["FRE", "SA", 2027, 2030], ["FRE", "SC", 2031, 0]]), [_year(2030, "STK", "COL", {"FRE": 5}), _year(2031, "STK", "COL", {"FRE": 12})],
			[["FRE", 2027, 2030, "poached"], ["GEE", 2031, 0, ""]]), ["He worked for you at Fremantle from 2027 to 2030.",
			"You had just left Fremantle, so they gave Aide your old job for 2031."], "your old assistant")


func _test_endings() -> void:
	var roll := [_year(2029, "STK", "COL", {"ESS": 9}), _year(2030, "ESS", "COL", {"ESS": 1, "COL": 2}), _year(2031, "STK", "GEE", {"ESS": 14}), _year(2032, "STK", "GEE", {"ESS": 18}),
			_year(2033, "STK", "GEE", {"ESS": 10}), _year(2034, "STK", "GEE", {"ESS": 9}), _year(2035, "STK", "GEE", {"ESS": 10})]
	var stints := [["ESS", "SC", 2030, 2032], ["COL", "FWD", 2033, 0]]
	_says(_ctx(_coach("Al Gone", stints, {"sacked_by": {"ESS": 2032}}), roll), ["Two years after the flag, Essendon finished last and sacked Gone.", "In 2033 Gone became Collingwood's forwards coach."], "sacked after a flag")
	_says(_ctx(_coach("Al Gone", stints, {"sacked_by": {"ESS": 2032}}), roll, [["GEE", 2027, 2032, "poached"], ["ESS", 2033, 0, ""]]), ["finished last, sacked Gone and hired you."], "his job went to you")
	_says(_ctx(_coach("Al Gone", [["ESS", "SC", 2033, 2035], ["ESS", "SA", 2036, 0]], {"sacked_by": {"ESS": 2035}}), roll),
			["They made the finals in all three of his seasons. They finished 10th in 2035 and sacked Gone anyway."], "sacked with finals every year")
	_says(_ctx(_coach("Al Gone", [["ESS", "SC", 2031, 2032]], {"not_renewed_by": {"ESS": 2032}, "status": "free"}), roll),
			["Essendon had just won the flag when they made Gone their senior coach for 2031.", "finished last in 2032 and didn't give Gone a new contract.", "hasn't had another job since."], "not kept on")
	_says(_ctx(_coach("Al Gone", [["ESS", "SC", 2031, 2032], ["COL", "FWD", 2033, 2034], ["GEE", "MID", 2035, 2036], ["ESS", "SA", 2037, 0]], {"sacked_by": {"ESS": 2032}}), roll),
			["Gone has been an assistant coach at three clubs since then. He is now Essendon's senior assistant, back at the club that sacked him in 2032."], "back where he was sacked")


## A coach put away before the save kept how his jobs ended: the story says where they finished, not why he went.
func _test_only_what_is_known() -> void:
	var roll := [_year(2030, "STK", "COL", {"ESS": 12}), _year(2031, "STK", "COL", {"ESS": 15}), _year(2032, "STK", "COL", {"ESS": 16})]
	var said := _text(_ctx({"cid": "C_x", "real_name": "Al Gone", "stints": [["ESS", "SC", 2031, 2032]], "left": 2036}, roll))
	_check(said.contains("They finished 16th in 2032, Gone's last season there.") and not said.contains("sacked") and not said.contains("contract") and not said.contains("retired"),
			"an old archive claims nothing: %s" % said)
	# The save starts in 2030: he may have made finals before it.
	said = _text(_ctx(_coach("Al Gone", [["ESS", "SC", 2026, 0]]), roll, [["FRE", 2030, 0, ""]]))
	_check(said.contains("missed the finals in every season from 2030 to 2032") and not said.contains("never"), "no claim about seasons the save never saw: %s" % said)
	# A roll from before the ladder was kept.
	var bare := [{"year": 2031, "premier": "STK", "runner_up": "COL"}, {"year": 2032, "premier": "ESS"}]
	_says(_ctx(_coach("Al Gone", [["ESS", "SC", 2031, 0]]), bare), ["He won the flag in 2032."], "an old season")


## Collingwood call Chloe McMillan "she", so her story does, in every sentence that could say otherwise.
func _test_she() -> void:
	var seeded := Coaches.seed("FRE")
	_check(Coaches.SHE.all(func(cid): return seeded.has(cid)), "each is in the coach file")
	_check(str(seeded["C_chloe_mcmillan"]["real_name"]) == "Chloe McMillan", "by the right id")
	var he := RegEx.create_from_string("(?i)\\b(he|him|his)\\b")
	for base in [_great(), _sad(), _odd()]:
		for more in [{}, {"sacked_by": {"WBD": 2040, "GEE": 2030}}]:
			var ctx: Dictionary = base.duplicate()
			ctx["coach"] = (base["coach"] as Dictionary).merged({"cid": "C_chloe_mcmillan", "real_name": "Chloe McMillan"}, true).merged(more, true)
			var said := _text(ctx)
			_check(he.search(said) == null, "never he: %s" % said)
			_check(said.contains("She ") and said.contains(" her "), "she and her: %s" % said)
	# A phrase with the word written in would say it of everyone.
	for a in RivalTale.bank()["angles"]:
		_check(he.search(str(RivalTale.bank()["angles"][a]["coach"][0]).replace("{him}", "").replace("{his}", "")) == null, "%s leaves the word to the coach" % a)
	_check(Coaches.pronouns({"cid": "C_ben_rutten"})["he"] == "he", "everyone else as before")


func _test_nothing_to_tell() -> void:
	_check(RivalTale.tell(_ctx(_coach("New Man", [["ESS", "SC", 2026, 0]]), [])) == [], "no season finished: no story")
	_check(RivalTale.tell(_ctx(_coach("New Man", []), [_year(2030, "STK", "COL")])) == [], "no job: no story")
	_check(RivalTale.tell(_ctx(_coach("New Man", [["ESS", "SA", 2026, 0]]), [_year(2030, "STK", "COL")])) == [], "never a senior coach: no story")


## What the coach before you did is not "you": his old club is only a club.
func _test_you_are_an_heir() -> void:
	var ctx := _great()
	ctx["you"] = [{"code": "FRE", "from": 2040, "to": 0, "left": ""}]
	ctx["start"] = 2040
	var said := _text(ctx)
	_check(not said.contains("your Fremantle") and said.contains("He lost two Grand Finals in nine seasons, and Fremantle won both.") and said.contains("They finished 11th in 2029, and in 2030"), "another man's Grand Finals are not yours: %s" % said)


func _test_archive_keeps_how_he_went() -> void:
	var coaches := {"a": _coach("Al Gone", [["ESS", "SC", 2030, 2031]], {"status": "retired", "former_sc": true, "sacked_by": {"ESS": 2031}}),
			"b": _coach("Bo Gone", [["COL", "SC", 2028, 2029]], {"status": "free", "former_sc": true, "not_renewed_by": {"COL": 2029}, "unemployed_since": 2030})}
	var archive := {}
	CoachMarket._prune(coaches, archive, 2033, "FRE", {"archived": 0, "pruned": 0})
	_check(archive.size() == 2 and archive["a"]["sacked_by"] == {"ESS": 2031} and archive["a"]["retired"] == true, "a retired coach keeps who sacked him")
	_check(archive["b"]["not_renewed_by"] == {"COL": 2029} and archive["b"]["retired"] == false, "one nobody hired is not called retired")
	_check(Coaches.whereabouts(archive["a"]) == "Retired" and Coaches.whereabouts(archive["b"]) == "No longer coaching", "and his page says so")
	_says(_ctx(archive["b"], [_year(2028, "STK", "ESS", {"COL": 12}), _year(2029, "STK", "ESS", {"COL": 13})]), ["didn't give Gone a new contract. He never got another job."], "nobody hired him")


func _test_reads_right() -> void:
	for ctx in [_great(), _sad(), _odd()]:
		for ch in RivalTale.tell(ctx):
			_check((ch["lines"] as Array).size() <= RivalTale.MAX_LINES + 1, "a chapter is short: %s" % ch["text"])
			for l in ch["lines"]:
				var line := str(l)
				_check(not line.contains("{") and not line.contains("  ") and not line.contains(" .") and line.ends_with(".") and line[0] == line[0].to_upper(), "a whole sentence: %s" % line)
				_check(CopyRules.check(line) == [], "keeps the copy rules: %s" % line)


func _test_screens() -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.start_season("FRE", GameDB.club_list("FRE"))
	GameState.tutorials = false
	var sc: Dictionary = GameState.club_staff("GEE")["SC"]
	GameState.honour_roll = [_year(2027, "GEE", "COL", {"GEE": 1, "COL": 2}), _year(2028, "STK", "GEE", {"GEE": 2})]
	GameState.coach_archive["C_old"] = {"cid": "C_old", "real_name": "Old Hand", "generic_name": "", "stints": [["GEE", "SC", 2020, 2025]], "former_sc": true, "left": 2026, "retired": true}
	var before := var_to_str(GameState.coaches) + var_to_str(GameState.coach_archive)
	for size in [Vector2i(390, 844), Vector2i(1600, 900)]:
		_tree.root.size = size
		var host := Control.new()
		host.set_anchors_preset(Control.PRESET_FULL_RECT)
		_tree.root.add_child(host)
		var page := ClubPage.open(host, "GEE")
		await _tree.process_frame
		var name: RichTextLabel = page.find_child("Coach", true, false)
		_check(name.text.contains("[url=%s%s]" % [PastCoaches.SCHEME, sc["cid"]]), "the senior coach's name opens his page at %s: %s" % [size, name.text])
		var sheet := NameLink.open(name, PastCoaches.SCHEME + str(sc["cid"]))
		await _tree.process_frame
		_check(sheet != null and sheet.find_child("RivalStory", true, false) != null and sheet.find_child("CoachSkills", true, false) != null, "with his story and his grades")
		var row: Button = page.find_child("PastCoachesLink", true, false)
		_check(row != null, "the club's page lists its past coaches")
		row.pressed.emit()
		await _tree.process_frame
		var listed := host.find_child(PastCoaches.SHEET_NAME, true, false)
		var one: Button = listed.find_child("PastCoach_2020", true, false)
		_check(one != null and listed.find_children("PastCoach_*", "Button", true, false).size() == 1, "only the ones who have gone")
		var old := PastCoaches.open_coach(host, "C_old")
		await _tree.process_frame
		_check(old != null and old.find_child("CoachCareer", true, false) != null and old.find_child("CoachSkills", true, false) == null, "a retired coach's page opens without grades")
		_check(NameLink.close_open(host), "Back closes it")
		_check(ClubPage.open(host, "FRE").find_child("Coach", true, false).text.contains("You"), "your own name is still You")
		host.queue_free()
		await _tree.process_frame
	_check(before == var_to_str(GameState.coaches) + var_to_str(GameState.coach_archive), "reading changes nothing")
	_check(PastCoaches.open_coach(null, "nobody") == null and PastCoaches.find("nobody") == {}, "a coach the save no longer has opens nothing")
