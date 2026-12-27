extends SceneTree
const Ovr := preload("res://tests/ovr.gd")
## godot --headless --path . --script tests/run_player_condition_tests.gd
## Fatigue, morale and form as numbers (TODO row 183; director, 2026-11-14:
## team selection "should show a numerical value of their fatigue level", and
## "also need somewhere to display player morale and form as a number too").
## Each number on a selection card and on the player sheet equals the value
## the game keeps (Workload.value, ClubLife.morale, the form log), for two
## players with different loads, morale and form; a real tap at 390x844 opens
## the sheet; a rival's cards show none; the PC names each number. The cards
## show one number at a time: the switch over the oval says which, and a real
## tap turns it.

const Tap := preload("res://tests/tap.gd")
const Ran := preload("res://tests/functions_ran.gd")
const SUITE_SEED := 5183

## The screens' controls, by name, in one place (tests/screens).
const Selection := preload("res://tests/screens/selection.gd")
const Sheets := preload("res://tests/screens/sheets.gd")

var _checks := 0
var _failures: Array = []
var _gs: Node
var _db: Node
var _router: Node
var _workload: GDScript
var _club_life: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _settle(n := 6) -> void:
	for i in range(n):
		await process_frame


func _run() -> void:
	await process_frame
	_gs = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_router = root.get_node("Router")
	_workload = load("res://scripts/sim/Workload.gd")
	_club_life = load("res://scripts/sim/ClubLife.gd")
	_gs.autosave_enabled = false
	_gs.event_sheets = false
	_gs.save_path = "user://test_player_condition.save"
	_gs.settings_path = "user://test_player_condition.cfg"
	_gs.replay_seed = SUITE_SEED
	await _t("_test_numbers_match_the_sim")
	await _t("_test_pot_on_tiles")
	await _t("_test_rival_shows_none")
	await _t("_test_pc_cards_name_them")
	print(Ran.line("PlayerCondition", self))
	for f in _failures:
		print("  FAIL: " + f)
	quit(0 if _failures.is_empty() else 1)


func _fresh(club: String) -> void:
	_gs.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_gs.set_setting("seen_%s_intro" % key, true)
	_gs.career_seed = SUITE_SEED
	_gs.replay_seed = SUITE_SEED
	_gs.start_season(club, _db.club_list(club))


## The form the game keeps for him: his last senior games' rating a game, or
## his twos games when he has no senior game. -1 when neither.
func _kept_form(id: String) -> int:
	var f: Dictionary = _gs.form_log.get(id, {})
	if int(f.get("n", 0)) > 0:
		var t := 0.0
		for x in f["last"]:
			t += float(x)
		return int(round(t / float((f["last"] as Array).size())))
	var r: Dictionary = _gs.reserves_log.get(id, {})
	if int(r.get("n", 0)) > 0:
		var t := 0.0
		for g in r["last"]:
			t += float((g as Dictionary).get("pts", 0))
		return int(round(t / float((r["last"] as Array).size())))
	return -1


func _shown(scene: Node, word: String, id: String) -> Label:
	return Selection.condition_value(self, word, id, scene, true) as Label


## The value the game keeps for him: his load, his morale or his form.
func _kept(word: String, p: Dictionary) -> int:
	match word:
		"Fatigue":
			return int(round(_workload.value(p)))
		"Morale":
			return int(_club_life.morale(p))
	return _kept_form(str(p["id"]))


## Two players in the side, one carrying a heavy load and flat, one fresh and
## flying, after six rounds of real football (so their form logs differ).
func _two_players() -> Array:
	var side: Dictionary = _gs.current_side()
	var ids: Array = []
	for line in ["MID", "DEF", "FWD"]:
		for id in side.get(line, []):
			var f := _kept_form(str(id))
			if ids.size() < 2 and f >= 0 and (ids.is_empty() or f != _kept_form(str(ids[0]))):
				ids.append(str(id))
	var a: Dictionary = _gs.list_player(ids[0])
	var b: Dictionary = _gs.list_player(ids[1])
	a["workload"] = 61.4
	a["morale"] = 36
	b["workload"] = 7.0
	b["morale"] = 91
	return [a, b]


func _test_numbers_match_the_sim() -> void:
	_fresh("FRE")
	for i in range(6):
		_gs.advance()
	var pair := _two_players()
	_check(_kept_form(str(pair[0]["id"])) != _kept_form(str(pair[1]["id"])), "The two players' form differs")
	root.size = Vector2i(390, 844)
	_router.go("selection")
	await _settle(10)
	var scene: Node = current_scene
	_check(Selection.condition_key(self, scene, true) != null, "The switch names the numbers a card can show")
	# Fatigue last: it is still on when his load changes below.
	var kit: Script = load("res://scripts/ui/UiKit.gd")
	var flat := str(pair[0]["id"])
	var fresh := str(pair[1]["id"])
	for word in ["Form", "Morale", "Fatigue"]:
		var turned: String = await Selection.show_figure(self, word.to_lower(), scene)
		_check(turned == "", "A real tap turns the cards to %s (%s)" % [word, turned])
		for p in pair:
			var id := str(p["id"])
			var l := _shown(scene, word, id)
			var want := _kept(word, p)
			_check(l != null and l.text == str(want), "%s on the card is the game's own (%s, want %d)" % [word, l.text if l else "-", want])
			# The number sits inside its tile on a 390 px phone.
			var tile := Selection.tile_of(self, id, scene, true)
			_check(l != null and tile != null and tile.get_global_rect().grow(0.5).encloses(l.get_global_rect()),
					"%s sits inside %s's tile" % [word, id])
			_check(l != null and l.get_global_rect().end.x <= 390.0, "...and on the screen")
		if word == "Fatigue":
			_check(_shown(scene, word, flat).get_theme_color("font_color") == kit.BAD, "A load past Needs a break shows in the bad colour")
			_check(Selection.reds(self, "fatigue", scene) >= 1, "...and the switch counts him among the side's reds")
		elif word == "Morale":
			_check(_shown(scene, word, fresh).get_theme_color("font_color") == kit.GOOD, "Morale of 85 or more shows in the good colour")
	# A real tap on the first one's tile, then on Profile: the sheet's numbers are the same.
	var a := pair[0] as Dictionary
	var aid := str(a["id"])
	var why: String = await Tap.tap(Selection.tile_of(self, aid, scene, true))
	await _settle()
	_check(why == "", "A real tap reaches his tile (%s)" % why)
	var prof: Button = Selection.picked_profile_button(self, null, true)
	why = (await Tap.tap(prof)) if prof != null else "missing"
	await _settle()
	_check(why == "", "A real tap on Profile opens him (%s)" % why)
	for pair_v in [["Fatigue", str(int(round(_workload.value(a))))], ["Morale", str(_club_life.morale(a))],
			["Form", str(_kept_form(aid))]]:
		var l := Sheets.profile_condition(self, pair_v[0], aid, null, true) as Label
		_check(l != null and l.is_visible_in_tree() and l.text == str(pair_v[1]),
				"His sheet's %s is %s (%s)" % [pair_v[0], pair_v[1], l.text if l else "-"])
	# The second player's sheet, opened as the screen does.
	var b := pair[1] as Dictionary
	var bid := str(b["id"])
	current_scene.call("_open_profile", bid)
	await _settle()
	for pair_v in [["Fatigue", str(int(round(_workload.value(b))))], ["Morale", str(_club_life.morale(b))],
			["Form", str(_kept_form(bid))]]:
		var l := Sheets.profile_condition(self, pair_v[0], bid, null, true) as Label
		_check(l != null and l.text == str(pair_v[1]), "%s's sheet: %s %s (%s)" % [bid, pair_v[0], pair_v[1], l.text if l else "-"])
	# A move rebuilds the cards from the same numbers: change his load and look again.
	a["workload"] = 22.0
	current_scene.call("_build")
	await _settle()
	var fat2 := _shown(current_scene, "Fatigue", aid)
	_check(fat2 != null and fat2.text == "22", "The card follows his load (%s)" % (fat2.text if fat2 else "-"))


## His potential on every tile of Pick the side (director, 2026-11-15: "the
## player tiles should also show their POT"): on the oval as OVR/POT under his
## name, whole on a 390 px phone; on a row of the players not picked beside his
## rating. The number is the one the game keeps.
func _test_pot_on_tiles() -> void:
	var scene: Node = current_scene
	scene.call("_close_profile")   # the last test left a profile open
	scene.call("_build")
	await _settle()
	_check(root.size.x == 390, "On the phone")
	var turned: String = await Selection.show_figure(self, "rating", scene)
	_check(turned == "", "A real tap turns the cards back to rating and potential (%s)" % turned)
	var key_words := Selection.figure_words(self, scene)
	_check(key_words.has("OVR/POT"), "The switch names OVR/POT (%s)" % str(key_words))
	var side: Dictionary = _gs.current_side()
	var seen := 0
	for line in ["RUCK", "MID", "WING", "DEF", "FWD"]:
		for id in side.get(line, []):
			var p: Dictionary = _gs.list_player(str(id))
			var want := "%d/%d" % [int(Ovr.of(p)), maxi(int(Ovr.of(p)), int(p.get("potential", Ovr.of(p))))]
			var parts := [Selection.card_ovr(self, str(id), scene, true), Selection.card_pot(self, str(id), scene, true)]
			_check(not parts.has(null), "%s's tile has his rating and his potential" % id)
			if parts.has(null):
				continue
			seen += 1
			var read := "%s%s" % [(parts[0] as Label).text, (parts[1] as Label).text]
			_check(read == want, "%s's tile reads %s (%s)" % [id, want, read])
			var tile := Selection.tile_of(self, str(id), scene, true)
			for l: Label in parts:
				var w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
				_check(w <= l.size.x + 0.5, "%s's %s is whole, not cut short (%.0f of %.0f px)" % [id, l.text, w, l.size.x])
				# A figure has nothing under its line: its box may pass the tile's foot there, its ink not.
				var ink := l.get_global_rect()
				ink.size.y = l.get_theme_font("font").get_ascent(l.get_theme_font_size("font_size"))
				_check(tile != null and tile.get_global_rect().grow(0.5).encloses(ink), "%s's %s sits inside his tile" % [id, l.text])
				_check(l.get_global_rect().end.x <= 390.5, "...and on the screen")
	_check(seen >= 18, "Every tile on the oval shows OVR/POT (%d)" % seen)
	# The players not picked: the first row's POT beside his rating, inside the row, with the list
	# pulled up over the oval as a phone has it.
	var grid: Node = Selection.not_selected(self, scene, true)
	_check(grid != null and grid.get_child_count() > 0, "The players not picked are listed")
	if grid == null or grid.get_child_count() == 0:
		return
	var tb: Node = Selection.builder(self, scene, true)
	tb.call("set_raised", true, false)
	await _settle()
	var card: Control = grid.get_child(0)
	var cid := str(card.name).trim_prefix("Card_")
	var q: Dictionary = _gs.list_player(cid)
	var pot := Selection.card_pot(self, cid, scene, true) as Label
	_check(pot != null and pot.text.trim_prefix("/") == str(maxi(int(Ovr.of(q)), int(q.get("potential", Ovr.of(q))))),
			"The card's POT is his potential (%s)" % (pot.text if pot else "-"))
	_check(pot != null and card.get_global_rect().grow(0.5).encloses(pot.get_global_rect()), "...inside his card")
	_check(pot != null and pot.get_global_rect().end.x <= 390.5, "...and on the screen")
	# Every card's name fits beside OVR/POT, never cut short (CI sweep, 2026-11-15:
	# "Andy Moniz-Wakefield" lost his tail at 109 px); a long one takes his initial.
	var cut: PackedStringArray = []
	for nl in Selection.card_names(self, grid, true):
		var l := nl as Label
		if l.is_visible_in_tree() and l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				l.get_theme_font_size("font_size")).x > l.size.x + 0.5:
			cut.append(l.text)
	_check(cut.is_empty(), "Every name on the list fits its card (%s)" % ", ".join(cut))
	_check(Selection.card_names(self, grid).size() == grid.get_child_count(), "...and every one is there to read (%d of %d)" % [
			Selection.card_names(self, grid).size(), grid.get_child_count()])
	var kit: Script = load("res://scripts/ui/UiKit.gd")
	var fs: int = kit.call("px", 14)
	var short: String = load("res://scripts/ui/match/BenchDrawer.gd").call("_fit_name", "Andy Moniz-Wakefield", 109.0, fs)
	var bold: Font = load("res://assets/fonts/ARDSignwriter-Bold.ttf")
	_check(short == "A. Moniz-Wakefield" and bold.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= 109.0,
			"A long name in 109 px reads \"%s\"" % short)
	# A real tap on that row still picks him (the POT takes no taps).
	var at: Vector2 = card.get_global_transform().affine_inverse() * pot.get_global_rect().get_center() if pot != null else card.size * 0.5
	var why: String = await Tap.tap_at(card, at)
	await _settle()
	_check(why == "", "A real tap on his POT reaches the card (%s)" % why)
	_check(str(tb.call("picked")) == cid, "...and picks him")
	current_scene.call("_build")
	await _settle()


## Their side, read-only: his load and mood are his club's business.
func _test_rival_shows_none() -> void:
	var scene: Node = current_scene
	scene.set("_view", "opp")
	scene.call("_build")
	await _settle()
	_check(Selection.condition_values(self, scene, true).is_empty(), "A rival's cards show no fatigue, morale or form")
	_check(Selection.card_pots(self, scene, true).is_empty(), "...and no POT on a card (his is only scouted)")
	# "MID/FWD" is where he plays; a slash before a number would be a potential.
	var potential := RegEx.create_from_string("/ *[0-9]")
	var tiles: Array = Selection.spots(self, scene, true) + Selection.bench_spots(self, scene, true)
	_check(tiles.size() >= 18, "Their side stands on the oval (%d)" % tiles.size())
	for tile: Node in tiles:
		for l in tile.find_children("*", "Label", true, false):
			_check(potential.search((l as Label).text) == null, "A rival's tile has no OVR/POT (%s)" % (l as Label).text)
	_check(Selection.condition_key(self, scene, true) == null, "...and no switch")
	scene.set("_view", "mine")
	scene.call("_build")
	await _settle()


## On a PC the players not picked stand beside the oval (his board, row 171): the
## switch on screen names the three numbers in order, and each turns the rows to it.
func _test_pc_cards_name_them() -> void:
	root.size = Vector2i(1920, 1080)
	await _settle(8)
	var scene: Node = current_scene
	var grid: Node = Selection.not_selected(self, scene, true)
	_check(grid != null and grid.get_child_count() > 0, "PC: the players not picked are listed")
	if grid == null or grid.get_child_count() == 0:
		return
	var card: Control = grid.get_child(0)
	var id := str(card.name).trim_prefix("Card_")
	var key: Control = Selection.condition_key(self, scene, true)
	var key_words := " · ".join(Selection.figure_words(self, scene))
	_check(key != null and key.is_visible_in_tree() and key_words.contains("Fatigue · Morale · Form"),
			"PC: the switch on screen names the row's numbers in order (%s)" % key_words)
	var p: Dictionary = _gs.list_player(id)
	for word in ["Fatigue", "Morale", "Form"]:
		var turned: String = await Selection.show_figure(self, word.to_lower(), scene)
		_check(turned == "", "PC: a real click turns the rows to %s (%s)" % [word, turned])
		var l := _shown(scene, word, id)
		card = Selection.tile_of(self, id, scene, true)
		_check(l != null and card != null and card.get_global_rect().grow(0.5).encloses(l.get_global_rect()), "PC: %s sits inside the row" % word)
		var want := _kept(word, p)
		_check(l != null and l.text == (str(want) if want >= 0 else "-"), "PC: the row's %s is the game's own (%s, want %d)" % [
				word.to_lower(), l.text if l else "nothing", want])
