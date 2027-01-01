extends SceneTree
## godot --headless --path . --script tests/run_traitlink_tests.gd
## A trait's name explains itself (director, 2026-10-19: "can we hover on traits and
## it shows us their effects?"). Hover gives the effect as a tooltip; a real touch on
## the name opens a small sheet with the exact effect and what earns it. Close, a tap
## outside and Back all return to the screen.
## Real touches at 390x844 and 1280x720.

const Tap := preload("res://tests/tap.gd")
const SUITE_SEED := 2027

## The screens' controls, by name, in one place (tests/screens).
const DraftBoard := preload("res://tests/screens/draft_board.gd")
const Sheets := preload("res://tests/screens/sheets.gd")
const Training := preload("res://tests/screens/training.gd")

var _checks := 0
var _failures: Array = []
var _gs: Node
var _db: Node
var _router: Node
var _tl: GDScript
var _ps: GDScript
## PlayerDNA, loaded after the autoloads (it names GameDB).
var _dna: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _settle(n := 6) -> void:
	for i in range(n):
		await process_frame


func _run() -> void:
	await process_frame
	_tl = load("res://scripts/ui/TraitLink.gd")
	_ps = load("res://scripts/ui/PlayerSheet.gd")
	_dna = load("res://scripts/sim/PlayerDNA.gd")
	_gs = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_router = root.get_node("Router")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_traitlink.save"
	_gs.settings_path = "user://test_traitlink.cfg"
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_gs.set_setting("seen_%s_intro" % key, true)
	await _t("_test_words")
	for club in ["FRE", "MEL"]:
		for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
			await _t("_test_sheet_flow", [club, sz])
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		await _t("_test_dormant_plain", [sz])
	await _t("_test_line_flow", [Vector2i(390, 844)])
	await _t("_test_line_flow", [Vector2i(1280, 720)])
	await _t("_test_training_news", [Vector2i(390, 844)])
	print(Ran.line("Trait link", self))
	for f in _failures:
		print("  FAIL: " + f)
	quit(0 if _failures.is_empty() else 1)


## Every trait has a name that can be tapped and words that explain it.
func _test_words() -> void:
	var all: Dictionary = _tl.names()
	# Counted by hand in Traits.gd: 2 traits (DEFS: Basketball background, Hothead),
	# 2 earned (Unicorn, Fine Wine) and the wet-weather player.
	var want := 5
	_check(all.size() == want, "every trait is a tappable name (%d of %d)" % [all.size(), want])
	for shown in all:
		var key := str(all[shown])
		var rows: Array = _tl.sheet_lines(key)
		_check(str(rows[0]) == str(shown) and str(rows[2]) != "", "%s: the sheet names it and says what it does" % key)
		_check(_tl.tip(key) == Traits.text(key) and Traits.text(key) != "", "%s: the hover is its exact effect" % key)
		_check(_tl.markup("Has %s here." % shown).contains("[url=trait:%s]" % key), "%s: found in a sentence" % key)
		if (Traits.EARNED.get(key, {}) as Dictionary).has("earn") or (Traits.DEFS.get(key, {}) as Dictionary).has("max"):
			_check(_tl.earn_text(key) != "", "%s: says what earns it" % key)
	_check(_tl.markup("Hotheads").find("[url") < 0, "a name inside a longer word is left alone")
	_check(_tl.earn_text("hothead").contains(str(Traits.DEFS["hothead"]["max"])), "Hothead says its line")
	_check(_tl.earn_text("wet_weather").contains(str(Traits.WET_WEATHER["contested_ball"])), "Wet-weather says its line")
	# The old Football DNA retired (director, 21 Dec 2026): its names are no longer traits.
	_check(not all.values().has("bull") and _tl.markup("Contested bull").find("[url") < 0,
			"An old Football DNA name is not a trait")


func _overlay(host: Node, name: String) -> Control:
	return host.get_node_or_null(name) as Control


func _touch(pos: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = pos
	t.pressed = down
	Input.parse_input_event(t)
	Input.flush_buffered_events()
	await process_frame


## A dormant DNA on the profile is its name greyed out with nothing beside it (director 31 Dec 2026);
## an active one has its tier. A tap on either opens its sheet.
func _test_dormant_plain(sz: Vector2i) -> void:
	_gs.reset()
	_gs.start_season("MEL", _db.club_list("MEL"))
	root.size = sz
	var host := Control.new()
	host.name = "Screen"
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	current_scene = host
	var men := [{}, {}]   # one with a dormant DNA, one with an active one
	for q in _gs.my_list:
		for d in _dna.of(q):
			var at := 0 if _dna.dormant(d) else 1
			if (men[at] as Dictionary).is_empty():
				men[at] = q
	for p in men:
		_check(not p.is_empty(), "%s: Melbourne has a dormant DNA and an active one" % sz)
		if p.is_empty():
			continue
		_ps.open(host, p)
		await _settle()
		for d in _dna.of(p):
			var plate := host.find_child("DNA_" + _dna.name_of(d).replace(" ", ""), true, false) as Control
			_check(plate != null and plate.size.y >= 44.0, "%s: %s stands 44 px or more" % [sz, _dna.name_of(d)])
			await Tap.tap(plate)
			await _settle()
			var opened := _overlay(host, _tl.SHEET_NAME)
			_check(opened != null, "%s: a tap on %s opens its sheet" % [sz, _dna.name_of(d)])
			if _dna.dormant(d):
				_check(plate.get_child_count() == 1 and plate.get_child(0) is Label
						and (plate.get_child(0) as Label).text == _dna.name_of(d),
						"%s: a dormant %s is its name alone" % [sz, _dna.name_of(d)])
			else:
				_check(plate.find_child("Tier", true, false) != null, "%s: %s shows its tier" % [sz, _dna.name_of(d)])
			if opened != null:
				opened.queue_free()
				await _settle()
		_overlay(host, "PlayerProfile").queue_free()
		await _settle()
	host.queue_free()
	await _settle()


## A player with traits, on a player sheet over a screen.
func _test_sheet_flow(club: String, sz: Vector2i) -> void:
	var tag := "%s %dx%d" % [club, sz.x, sz.y]
	_gs.reset()
	_gs.replay_seed = SUITE_SEED
	_gs.start_season(club, _db.club_list(club))
	root.size = sz
	var host := Control.new()
	host.name = "Screen"
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	current_scene = host
	var p: Dictionary = {}
	# The sheet shows his DNA in place of the old Football DNA (director 18 Dec
	# 2026), so the taps are on the traits that are not DNA (PlayerDNA.other_traits).
	for q in _gs.my_list:
		if not _dna.other_traits(q).is_empty():
			p = q
			break
	_check(not p.is_empty(), "%s: someone on the list has a trait" % tag)
	if p.is_empty():
		host.queue_free()
		return
	_ps.open(host, p)
	await _settle()
	if not _dna.of(p).is_empty():
		_check(host.find_child("DNA", true, false) != null, "%s: his DNA shows on his sheet" % tag)
		# A tap on his first DNA opens how it plays, in the director's words.
		var first: Dictionary = _dna.of(p)[0]
		var row := host.find_child("DNA_" + _dna.name_of(first).replace(" ", ""), true, false) as Control
		_check(row != null, "%s: his first DNA has a row" % tag)
		if row != null:
			await Tap.tap(row)
			await _settle()
			var dsheet := _overlay(host, _tl.SHEET_NAME)
			_check(dsheet != null, "%s: a tap on %s opens its sheet" % [tag, _dna.name_of(first)])
			if dsheet != null:
				var dt := Sheets.trait_title(self, dsheet, true) as Label
				var de := Sheets.trait_effect(self, dsheet, true) as Label
				_check(dt != null and dt.text == _dna.name_of(first), "%s: the sheet is %s" % [tag, _dna.name_of(first)])
				_check(de != null and de.text == str((_dna.WORDS[_dna.name_of(first)] as Array)[0]),
						"%s: the sheet gives his words" % tag)
				dsheet.queue_free()
				await _settle()
	for t in _dna.other_traits(p):
		var key := str(t)
		var line := DraftBoard.detail_trait(self, key, host, true) as Control
		_check(line != null, "%s: %s shows on his sheet" % [tag, key])
		if line == null:
			continue
		_check(line.tooltip_text == Traits.text(key), "%s: hovering %s shows its effect" % [tag, key])
		await Tap.tap(line)
		await _settle()
		var sheet := _overlay(host, _tl.SHEET_NAME)
		_check(sheet != null, "%s: a touch on %s opens its sheet" % [tag, key])
		if sheet == null:
			continue
		var title := Sheets.trait_title(self, sheet, true) as Label
		var effect := Sheets.trait_effect(self, sheet, true) as Label
		_check(title != null and title.text == Traits.label(key), "%s: the sheet is %s" % [tag, key])
		_check(effect != null and effect.text == Traits.text(key), "%s: the sheet gives its exact effect" % tag)
		_check(_overlay(host, "PlayerProfile") != null, "%s: his profile stays underneath" % tag)
		# Close.
		var close := Sheets.trait_close(self, sheet, true) as Button
		var why: String = await Tap.tap(close)
		await _settle()
		_check(why == "" and _overlay(host, _tl.SHEET_NAME) == null, "%s: Close puts the sheet away (%s)" % [tag, why])
		# Back.
		_tl.open(line, key)
		await _settle()
		_check(_overlay(host, _tl.SHEET_NAME) != null, "%s: it opens again" % tag)
		_router.handle_back()
		await _settle()
		_check(_overlay(host, _tl.SHEET_NAME) == null and _overlay(host, "PlayerProfile") != null,
				"%s: Back closes the trait and leaves his profile" % tag)
		# A tap outside.
		_tl.open(line, key)
		await _settle()
		await _touch(Vector2(3, 3), true)
		await _touch(Vector2(3, 3), false)
		await _settle()
		_check(_overlay(host, _tl.SHEET_NAME) == null, "%s: a tap outside closes it" % tag)
		break
	host.queue_free()
	await _settle()


## A trait named in a sentence: a real touch along the line finds it.
func _test_line_flow(sz: Vector2i) -> void:
	var tag := "line %dx%d" % [sz.x, sz.y]
	root.size = sz
	var host := Control.new()
	host.name = "Screen"
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	current_scene = host
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	host.add_child(box)
	var l: RichTextLabel = _tl.line("He is a %s." % Traits.label("unicorn"), 13, Color.WHITE)
	box.add_child(l)
	await _settle()
	var opened := await _scan(l, host)
	var sheet := _overlay(host, _tl.SHEET_NAME)
	_check(opened and sheet != null, "%s: a touch on the trait's name opens it" % tag)
	if sheet != null:
		var all := ""
		for c in sheet.find_children("*", "Label", true, false):
			all += (c as Label).text + "\n"
		_check(all.contains(Traits.label("unicorn")) and all.contains(Traits.text("unicorn")), "%s: it says what it does" % tag)
		_router.handle_back()
		await _settle()
		_check(_overlay(host, _tl.SHEET_NAME) == null, "%s: Back closes it" % tag)
	# Words that are not names do nothing.
	var plain: RichTextLabel = _tl.line("Nothing to see here.", 13, Color.WHITE)
	box.add_child(plain)
	await _settle()
	_check(not await _scan(plain, host), "%s: a line with no trait in it opens nothing" % tag)
	host.queue_free()
	await _settle()


func _test_training_news(sz: Vector2i) -> void:
	var tag := "news %dx%d" % [sz.x, sz.y]
	_gs.reset()
	_gs.replay_seed = SUITE_SEED
	_gs.set_setting("seen_training_intro", true)
	_gs.start_season("FRE", _db.club_list("FRE"))
	var a: Dictionary = _gs.my_list[0]
	_gs.last_training_report = {"count": 1, "label": "Round 1", "auto": {
			"rises": [], "traits": [[str(a["id"]), "wet_weather"]], "at_pot": []}}
	root.size = sz
	var scene: Control = load("res://scenes/TrainingScene.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	current_scene = scene
	var news := Training.news(self, scene, true)
	_check(news is RichTextLabel and (news as RichTextLabel).text.contains("[url=trait:wet_weather]"),
			"%s: the news line makes the unlocked trait a tap" % tag)
	_check(news is RichTextLabel and (news as RichTextLabel).text.contains("[url=player:" + str(a["id"]) + "]"),
			"%s: and still makes his name a tap" % tag)
	if news is RichTextLabel:
		var seen := await _scan(news, scene)
		var sheet := _overlay(scene, _tl.SHEET_NAME)
		var profile := _overlay(scene, "PlayerProfile")
		_check(seen and (sheet != null or profile != null), "%s: a touch along the line opens something" % tag)
		# A touch on the trait word itself.
		_router.handle_back()
		await _settle()
		_router.handle_back()
		await _settle()
		var r := news as RichTextLabel
		var parsed := r.get_parsed_text()
		var word := Traits.label("wet_weather")
		var idx := parsed.find(word)
		_check(idx >= 0, "%s: the line says %s" % [tag, word])
		if idx >= 0:
			var font := r.get_theme_font("bold_font")
			var size := r.get_theme_font_size("normal_font_size")
			var line_start := idx
			while line_start > 0 and r.get_character_line(line_start - 1) == r.get_character_line(idx):
				line_start -= 1
			var x0 := font.get_string_size(parsed.substr(line_start, idx - line_start), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var at := r.get_global_rect().position + Vector2(x0 + w * 0.5, 8.0 + 18.0 * r.get_character_line(idx))
			await _touch(at, true)
			await _touch(at, false)
			await _settle()
			var s2 := _overlay(scene, _tl.SHEET_NAME)
			_check(s2 != null and (Sheets.trait_title(self, s2, true) as Label).text == word,
					"%s: a touch on the word %s opens its sheet" % [tag, word])
			_router.handle_back()
			await _settle()
			_check(_overlay(scene, _tl.SHEET_NAME) == null, "%s: Back closes it" % tag)
	scene.queue_free()
	await _settle()


## Touch along the label's lines until a sheet (trait or profile) opens.
func _scan(label: Control, host: Node) -> bool:
	var r := label.get_global_rect()
	var y := r.position.y + 8.0
	while y < r.end.y:
		var x := r.position.x + 4.0
		while x < r.end.x:
			await _touch(Vector2(x, y), true)
			await _touch(Vector2(x, y), false)
			await _settle(2)
			if _overlay(host, _tl.SHEET_NAME) != null or _overlay(host, "PlayerProfile") != null:
				return true
			x += 5.0
		y += 14.0
	return false
