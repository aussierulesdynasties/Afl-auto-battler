extends SceneTree
## godot --headless --path . --script tests/run_training_tests.gd
## Run a headless editor import first on a fresh clone to register global classes.

const Tap := preload("res://tests/tap.gd")
const Training := preload("res://tests/screens/training.gd")
const Sheets := preload("res://tests/screens/sheets.gd")

## The tallest a player's row stands on a PC's list and still holds one line of words.
const PC_ROW_MOST := 34.0

var _checks := 0
var _failures: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_isolate_saves()
	# A suite that fails to compile must fail the run, not hang it.
	var script = load("res://tests/test_training.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_training.gd")
		quit(1)
		return
	var suite = script.new()
	suite.run()
	_checks = suite.checks
	_failures.append_array(suite.failures)
	await _t("_test_training_hero")
	await _t("_test_training_grid")
	await _t("_test_stat_focus_tap")
	await _t("_test_training_results")
	await _t("_test_training_pc")
	await _t("_test_training_pc_tabs")
	await _t("_test_training_pc_bands")
	await _t("_test_training_pc_sheet")
	print(Ran.line("Training", self, [suite]))
	quit(0 if _failures.is_empty() else 1)


## The training gear on the Training screen (director, 2026-10-14): the real
## picture in the club's wash beside the week's news, never red, no word cut
## short, and a player still opens on a real tap. Without the file the news
## has the panel to itself.
func _test_training_hero() -> void:
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var art = load("res://scripts/ui/UiArt.gd")
	for club in ["FRE", "MEL"]:
		# One career per club: both screen sizes only look at the same screen.
		gs.reset()
		gs.set_setting("seen_training_intro", true)
		gs.start_season(club, db.club_list(club))
		for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
			var tag := "%s %dx%d" % [club, sz.x, sz.y]
			root.size = sz
			var scene: Control = load("res://scenes/TrainingScene.tscn").instantiate()
			root.add_child(scene)
			await _settle()
			var trade: Label = Training.trade_off(self, scene, true)
			var hero: TextureRect = Training.hero(self, scene, true)
			if sz.x < 600:
				# The phone list is compact: the news in a line or two, no picture
				# and no standing explanation, so the cards get the screen.
				_check(trade == null and hero == null,
						"%s: the phone list leaves the picture and the plan line to the intro" % tag)
				scene.queue_free()
				await _settle()
				continue
			_check(trade != null and trade.is_visible_in_tree() and trade.text.contains("His development focus decides which stats it lifts."),
					"%s: Training says in a line what a plan costs and what it buys (P-63)" % tag)
			var tex: Texture2D = hero.texture if hero != null else null
			_check(tex != null and tex.resource_path == "res://assets/ui/models/training_gear.png"
					and float(tex.get_height()) >= 2.0 * hero.size.y and hero.size.y >= 64.0,
					"%s: Training shows the training gear's own picture, sharp at this size (%s)" % [tag, tex.resource_path if tex != null else "missing"])
			if hero == null:
				scene.queue_free()
				await _settle()
				continue
			# Its own colours: orange cones at the foot on the left, never a club's wash.
			var gear := tex.get_image()
			var cone := gear.get_pixel(int(gear.get_width() * 0.2), int(gear.get_height() * 0.8))
			var bag := gear.get_pixel(int(gear.get_width() * 0.68), int(gear.get_height() * 0.45))
			_check(hero.modulate == Color.WHITE and cone.a > 0.9 and cone.h > 0.02 and cone.h < 0.12 and cone.s > 0.6
					and bag.a > 0.9 and bag.h > 0.58 and bag.h < 0.72 and bag.s > 0.6,
					"%s: the gear is in its own colours, orange cones and a blue bag, in no club's wash (%s, %s)" % [tag, cone.to_html(false), bag.to_html(false)])
			var panel: Control = hero.get_parent().get_parent()
			var whole := panel.get_global_rect().grow(0.5).encloses(hero.get_global_rect()) and hero.mouse_filter == Control.MOUSE_FILTER_IGNORE
			var words := 0
			for l in panel.find_children("*", "Label", true, false):
				var lab := l as Label
				if not lab.is_visible_in_tree() or lab.text == "":
					continue
				words += 1
				if lab.size.y + 1.0 < lab.get_combined_minimum_size().y or lab.get_global_rect().intersects(hero.get_global_rect()) 						or not panel.get_global_rect().grow(0.5).encloses(lab.get_global_rect()):
					whole = false
			var first_word: Control = null
			for l in panel.find_children("*", "Label", true, false):
				if (l as Label).is_visible_in_tree() and (l as Label).text != "":
					first_word = l
					break
			var beside := first_word != null and (hero.get_global_rect().end.x <= first_word.global_position.x if sz.x >= 760
					else hero.size.x <= 60.0 and hero.global_position.x >= first_word.get_global_rect().end.x - 1.0)
			_check(whole and words > 0 and beside,
					"%s: the gear stands inside the news panel beside the words (leading them on a PC; no wider than 60 on a phone), takes no tap, and no word is cut short or covered" % tag)
			var row: Button = null
			for b in Training.trainees(self, scene, true):
				row = b
				break
			if sz.x < 600:
				_check(row != null and row.size.y >= 44.0, "%s: a player's row is still a thumb tall (%d)" % [tag, int(row.size.y) if row != null else 0])
			else:
				# A PC's squad list is one line a player (Batch 5, the director's pick "A: one page").
				_check(row != null and row.size.y <= PC_ROW_MOST, "%s: a player's row is one line on a PC (%d)" % [tag, int(row.size.y) if row != null else 0])
			if sz.x < 600 and club == "FRE":
				var why: String = await Tap.tap(row)
				await _settle()
				_check(why == "" and bool(scene.get("_showing_detail")), "%s: a real tap still opens a player (%s)" % [tag, why])
			scene.queue_free()
			await _settle()
	art.dir = "res://assets/ui/no_such_folder"
	root.size = Vector2i(390, 844)
	var plain: Control = load("res://scenes/TrainingScene.tscn").instantiate()
	root.add_child(plain)
	await _settle()
	_check(Training.hero(self, plain, true) == null and not Training.trainees(self, plain, true).is_empty(),
			"Without the picture Training opens as it did, the list under the news")
	plain.queue_free()
	await _settle()
	art.dir = "res://assets/ui/models"


## Training list on a phone (row 24, critic round 2026-11-04): a card for every player, one
## across, every card inside the screen with the same parts, sentence-case words a thumb can
## read, tabs and back a thumb tall, the club's colour down each card, an opaque header, an
## outlined group bar, and a real tap on a card opens that player.
func _test_training_grid() -> void:
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var ui_kit = load("res://scripts/ui/UiKit.gd")
	gs.reset()
	gs.set_setting("seen_training_intro", true)
	gs.start_season("FRE", db.club_list("FRE"))
	# A long surname, to prove it is never cut.
	gs.my_list[0]["generic_name"] = "Alexander Papaioannou-Featherstone"
	# He is a real player, so the name shown is his real one: the long name goes there too.
	gs.my_list[0]["real_name"] = "Alexander Papaioannou-Featherstone"
	gs.my_list[0]["last"] = "Papaioannou-Featherstone"
	gs.my_list[1]["injury_weeks"] = 3
	root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/TrainingScene.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	var rows := []
	var one_across := true
	for g in Training.grids(self, scene, true):
		var foot := -INF
		for c in g.get_children():
			one_across = one_across and c is Button and (c as Control).get_global_rect().position.y >= foot - 0.5
			foot = (c as Control).get_global_rect().end.y
		rows.append_array(g.get_children())
	var cards := Training.trainees(self, scene, true)
	_check(one_across and rows.size() == cards.size(), "Grid: each player has a card to himself, one under another")
	_check(cards.size() == gs.my_list.size(), "Grid: every listed player has a card (%d of %d)" % [cards.size(), gs.my_list.size()])
	var inside := true
	var whole_words := ""
	var one_line := true
	var small := ""
	var shouting := ""
	var club_bar := 0
	var outlined := 0
	var slots := ""
	var grey_status := false
	var heights := {}
	var widths := {}
	var left_edge := 9999.0
	var right_edge := 0.0
	# His name, his position beside it and what he is doing under it: the name and the line under
	# it on one left edge, the position level with the name, and the name the same way down every
	# card (CLAUDE.md's confirmed name/second-line defect: the old row's name stack sat off centre).
	var stack_note := ""
	var drops := {}
	for c in cards:
		var card := c as Button
		var r := card.get_global_rect()
		heights[int(roundf(r.size.y))] = true
		widths[int(roundf(r.size.x))] = true
		left_edge = minf(left_edge, r.position.x)
		right_edge = maxf(right_edge, r.end.x)
		if r.position.x < -0.5 or r.end.x > 390.5 or r.size.x < 300.0 or r.size.y < 60.0:
			inside = false
		var face := card.get_theme_stylebox("normal") as StyleBoxFlat
		var plate := Training.card_part(self, "Guernsey", card, true) as Label
		if plate != null and (plate.get("ink") as Color).is_equal_approx(ui_kit.club_ink("FRE", ui_kit.PANEL_ALT)):
			club_bar += 1
		elif face.border_color.is_equal_approx(ui_kit.TEXT):
			outlined += 1
		for slot in ["Guernsey", "PlayerName", "Position", "RowIdentity", "TopThree", "RowOvr"]:
			if Training.card_part(self, slot, card, true) == null:
				slots = "%s: no %s" % [card.name, slot]
		for l in card.find_children("*", "Label", true, false):
			var lab := l as Label
			if lab.text == "" or not lab.is_visible_in_tree():
				continue
			if not r.grow(0.5).encloses(lab.get_global_rect()) or lab.text.ends_with("...") or lab.text.ends_with("…") \
					or (lab.clip_text or lab.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING) \
					and lab.get_theme_font("font").get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.get_theme_font_size("font_size")).x > lab.size.x + 0.5:
				whole_words = "%s: %s" % [card.name, lab.text]
			var fs := lab.get_theme_font_size("font_size")
			if fs < (11 if lab.text in ["OVR", "POT"] else 14) and small == "":
				small = "%s at %d" % [lab.text, fs]
			if lab.text != lab.text.to_lower() and lab.text == lab.text.to_upper() and lab.text.length() > 3 and shouting == "":
				shouting = lab.text
			if lab.get_line_count() > 1:
				one_line = false
		var nm: Label = Training.card_part(self, "PlayerName", card, true)
		var pos: Label = Training.card_part(self, "Position", card, true)
		var under: Label = Training.card_part(self, "RowStatus", card, true)
		var doing: Label = Training.card_part(self, "RowIdentity", card, true)
		if nm == null or pos == null or doing == null:
			continue
		if pos.text.contains("/"):
			one_line = false
		if doing.get_theme_color("font_color").is_equal_approx(ui_kit.MUTED):
			grey_status = true
		drops[int(roundf(nm.global_position.y - r.position.y))] = true
		var second := under if under != null else doing
		if absf(nm.global_position.x - second.global_position.x) > 0.5 or second.global_position.y < nm.get_global_rect().end.y - 0.5 \
				or pos.global_position.x < nm.get_global_rect().end.x - 0.5 \
				or absf(pos.get_global_rect().get_center().y - nm.get_global_rect().get_center().y) > 1.5:
			stack_note = "%s: name %s, position %s, under %s" % [card.name, nm.get_global_rect(), pos.get_global_rect(), second.get_global_rect()]
	_check(stack_note == "", "Grid: each name stands over what he is doing on one left edge, his position level beside it (%s)" % stack_note)
	_check(drops.size() == 1, "Grid: every name sits the same way down its card, DNA under him or not (%s)" % str(drops.keys()))
	# The page's bar stands in a strip of its own at the right of the cards.
	var bar_strip: VScrollBar = (scene.get("_list_scroll") as ScrollContainer).get_v_scroll_bar()
	var strip := bar_strip.size.x if bar_strip.visible else 0.0
	_check(widths.size() == 1, "Grid: every card is one width (%s)" % str(widths.keys()))
	_check(absf(left_edge - (390.0 - right_edge - strip)) <= 1.0,
			"Grid: the page keeps the same margin each side (%.1f left, %.1f right of the cards and the bar)" % [left_edge, 390.0 - right_edge - strip])
	_check(inside, "Grid: every card is inside the screen, at least 60 tall")
	# One height, and one line more where three long attributes wrap.
	_check(heights.size() <= 2 and heights.keys().max() - heights.keys().min() <= 20,
			"Grid: every card is the same height, or one line more (%s)" % str(heights.keys()))
	_check(slots == "" and club_bar + outlined == cards.size() and outlined <= 1,
			"Grid: every card has the club's colour and the same parts: number, name, position, what he is doing, top three, rating (%s)" % slots)
	_check(whole_words == "", "Grid: no card's words spill out of it or are cut short (%s)" % whole_words)
	_check(one_line, "Grid: every line on a card stays on one line, and a position is never a slash list")
	_check(small == "", "Grid: every word on a card is 13 or larger, the plate's OVR 11 (%s)" % small)
	_check(not grey_status, "Grid: no development line is in the dim grey")
	_check(shouting == "", "Grid: no all-capitals labels on a card (%s)" % shouting)
	# The long name is whole on its card.
	var long_card := Training.card(self, str(gs.my_list[0]["id"]), scene, true)
	var long_name: Label = Training.card_part(self, "PlayerName", long_card, true) if long_card != null else null
	_check(long_name != null and long_name.text.ends_with("Papaioannou-Featherstone") and long_name.get_line_count() <= 2,
			"Grid: a long surname is shown whole (%s)" % (long_name.text if long_name != null else "no card"))
	var hurt := Training.card(self, str(gs.my_list[1]["id"]), scene, true)
	var hurt_status: Label = Training.card_part(self, "RowIdentity", hurt, true) if hurt != null else null
	_check(hurt_status != null and hurt_status.text == "Injured 3 wks", "Grid: an injury reads in sentence case (%s)" % (hurt_status.text if hurt_status != null else "no card"))
	# Tabs in sentence case, a thumb tall; back and Stat guide too.
	var tabs := Training.role_tabs(self, scene, true)
	var tab_ok := tabs != null and tabs.get_child_count() == 5
	var tab_names := []
	if tabs != null:
		for t in tabs.get_children():
			var tb := t as Button
			tab_names.append(tb.text)
			if tb.size.y < 47.5 or tb.text != tb.text.capitalize():
				tab_ok = false
	_check(tab_ok, "Grid: the role tabs are sentence case and 48 tall (%s)" % str(tab_names))
	var back := Training.top_back(self, scene, true) as Control
	_check(back != null and back.size.y >= 47.5 and back.size.x >= 47.5, "Grid: Back is a thumb target (%s)" % str(back.size if back != null else "missing"))
	# The header stands on the club's stripes with no backing of its own: every word on it
	# reads on both (run_contrast_tests checks every club).
	var header := Training.header(self, scene, true)
	var stripes: Array = scene.find_child("ClubBackdrop", true, false).call("_colours")
	var words := 0
	var dim := []
	for w in header.find_children("*", "", true, false) if header != null else []:
		if not (w is Label or w is Button) or str(w.get("text")) == "":
			continue
		words += 1
		for stripe in stripes:
			var reads: float = ui_kit.contrast((w as Control).get_theme_color("font_color"), stripe)
			if reads < 4.5:
				dim.append("%s %.2f" % [w.get("text"), reads])
	_check(words >= 2 and dim.is_empty(), "Grid: the title and Stat guide read on the club's stripes (%d words, dim: %s)" % [words, str(dim)])
	# The hint, in words a thumb or a mouse can follow.
	var hint := Training.group_hint(self, scene, true) as Label
	_check(hint != null and hint.text.contains("Touch and hold") and not hint.text.contains("Click"), "Grid: the group hint says 'Touch and hold' on a phone (%s)" % (hint.text if hint != null else "missing"))
	# One scroll, the page's: no list scrolling inside a page, and at least
	# three rows of cards in view at the top.
	var scroll := scene.get("_list_scroll") as ScrollContainer
	var scrolls := scene.find_children("*", "ScrollContainer", true, false)
	_check(scrolls.size() == 1 and scroll != null, "Grid: the page is the only scroll (%d scrolling areas)" % scrolls.size())
	var seen_rows := 0
	var row_tops := []
	for r in rows:
		row_tops.append(int((r as Control).get_global_rect().position.y))
	for r in rows:
		if (r as Control).get_global_rect().position.y + 40.0 <= 844.0:
			seen_rows += 1
	# The squad here is small, so also prove a third row would fit: three row
	# pitches below the first row's top still end inside the screen.
	var pitch := 0.0
	if rows.size() >= 2:
		pitch = float(row_tops[1] - row_tops[0])
	var third_fits: bool = rows.size() >= 2 and float(row_tops[0]) + 3.0 * pitch <= 844.0
	_check(seen_rows >= mini(3, rows.size()) and third_fits, "Grid: three rows of cards fit in view before any scrolling (%d in view; tops %s)" % [seen_rows, str(row_tops)])
	var before_y := {}
	for c in cards:
		before_y[c.name] = (c as Control).get_global_rect().position.y
	# The group bar: how many are picked, Clear and Set training, which opens the choices.
	var first: Button = cards[0]
	var first_id: String = first.name.trim_prefix("Trainee_")
	var second_id: String = str(cards[1].name).trim_prefix("Trainee_")
	var why: String = await Tap.tap(first)
	await _settle()
	_check(why == "" and bool(scene.get("_showing_detail")) and str(scene.get("_selected")) == first_id,
			"Grid: a real tap on a card opens that player (%s)" % why)
	scene.set("_showing_detail", false)
	scene.set("_bulk_selected", {first_id: true, second_id: true})
	scene.call("_build")
	await _settle()
	var bar := Training.bulk_bar(self, scene, true)
	var shifted := ""
	for c in Training.trainees(self, scene, true):
		if before_y.has(c.name) and absf((c as Control).get_global_rect().position.y - float(before_y[c.name])) > 0.5 and (c as Control).get_global_rect().position.y < 600.0:
			shifted = "%s moved" % c.name
			break
	_check(shifted == "", "Grid: picking a group moves no card (%s)" % shifted)
	_check(Training.ticks(self, scene, true).size() == 2, "Grid: each picked player carries a tick")
	var clear_btn := Training.clear_bulk_button(self, scene, true) as Button
	var open_btn := Training.bulk_open_button(self, scene, true) as Button
	_check(bar != null and clear_btn != null and clear_btn.size.y >= 47.5 and open_btn != null and open_btn.size.y >= 47.5,
			"Grid: the group bar's Clear and Set training are 48 tall")
	_check(bar != null and bar.size.y <= 60.5, "Grid: the group bar is one row (%.0f px)" % (bar.size.y if bar != null else 0.0))
	var opened: String = await Tap.tap(open_btn)
	await _settle()
	var plan_buttons := Training.group_plans(self, scene, true)
	var worded := not plan_buttons.is_empty()
	for pb in plan_buttons:
		if not (pb as Control).get_rect().size.y >= 47.5 or (pb as Button).text == "" and pb.find_children("*", "Label", true, false).size() < 2:
			worded = false
	_check(opened == "" and worded, "Grid: Set training opens what they can all train as, each with what it does (%d)" % plan_buttons.size())
	scene.call("handle_back")
	await _settle()
	_check(Training.group_plans(self, scene, true).is_empty() and (scene.get("_bulk_selected") as Dictionary).size() == 2,
			"Grid: Back closes the choices and keeps the group picked")
	var sentence := false
	for l in scene.find_children("*", "Label", true, false):
		if (l as Label).text.contains("Apply one development focus"):
			sentence = true
	_check(not sentence, "Grid: the group bar has no sentence explaining itself")
	scene.queue_free()
	await _settle()


## Stat focus (row 97): on a phone, a real tap picks a stat, a second real tap
## locks it in, every target is a thumb tall and inside the screen, and once
## locked the picker is gone until next season.
func _test_stat_focus_tap() -> void:
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	gs.reset()
	gs.replay_seed = 2027
	gs.set_setting("seen_training_intro", true)
	gs.start_season("FRE", db.club_list("FRE"))
	var p: Dictionary = {}
	for q in gs.my_list:
		if gs.project_job(q) == "" and gs.focus_options(q).size() >= 2:
			p = q
			break
	_check(not p.is_empty(), "Stat focus tap: a player with stats to focus on")
	if p.is_empty():
		return
	var id := str(p["id"])
	root.size = Vector2i(390, 844)
	var scene: Control = load("res://scenes/TrainingScene.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	scene.call("_open_player", id)
	await _settle()
	var opts: Array = gs.focus_options(p)
	var key := str(opts[opts.size() - 1])
	var picks: Array = Training.stat_picks(self, scene, true)
	var thumb := picks.size() == opts.size()
	for b in picks:
		var r: Rect2 = (b as Control).get_global_rect()
		if r.size.y < 44.0 or r.position.x < 0.0 or r.end.x > 390.0:
			thumb = false
	_check(thumb, "Stat focus tap: one button per stat he can use (%d of %d), each a thumb tall and on screen" % [picks.size(), opts.size()])
	_check(Training.stat_lock_button(self, scene, true) == null, "Stat focus tap: nothing to lock in before a stat is picked")
	var pick: Button = Training.stat_pick(self, key, scene, true)
	var why: String = await Tap.tap(pick) if pick != null else "no button"
	await _settle()
	_check(why == "" and str(scene.get("_focus_choice")) == key and not gs.focus_locked(gs.list_player(id)),
			"Stat focus tap: a real tap picks %s without locking it (%s)" % [key, why])
	var lock: Button = Training.stat_lock_button(self, scene, true)
	_check(lock != null and lock.size.y >= 44.0 and lock.text.to_lower().contains(gs.train_stat_label(key).to_lower()),
			"Stat focus tap: a thumb-tall Lock in button names the stat (%s)" % [lock.text if lock != null else "missing"])
	why = await Tap.tap(lock) if lock != null else "no button"
	await _settle()
	var after: Dictionary = gs.list_player(id)
	_check(why == "" and gs.focus_locked(after) and gs.stat_focus(after) == key,
			"Stat focus tap: a real tap on Lock in sets his focus for the season (%s)" % why)
	var locked: Label = Training.stat_locked(self, scene, true)
	_check(locked != null and locked.is_visible_in_tree() and locked.text.contains(str(int(gs.season_year) + 1))
			and Training.stat_picks(self, scene, true).is_empty(),
			"Stat focus tap: once locked the picker is gone and the page says when it opens again")
	scene.queue_free()
	await _settle()

## Training results in the new look (row V5): the risers counted as the one big
## figure in the club's ink over a club rule, every riser named on his own row
## biggest rise first, the lead row larger, each new rating a GOOD figure, and a
## real tap on a riser's name opens his profile. Phone and PC.
func _test_training_results() -> void:
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	gs.reset()
	gs.set_setting("seen_training_intro", true)
	gs.start_season("FRE", db.club_list("FRE"))
	var a: Dictionary = gs.my_list[0]
	var b: Dictionary = gs.my_list[1]
	var c: Dictionary = gs.my_list[2]
	gs.last_training_report = {"count": 22, "label": "Round 4", "auto": {"rises": [
			[str(a["id"]), 60, 61], [str(b["id"]), 74, 76], [str(c["id"]), 50, 51]], "traits": [], "at_pot": []}}
	var ui = load("res://scripts/ui/UiKit.gd")
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		var tag := "Results %dx%d" % [sz.x, sz.y]
		root.size = sz
		var scene: Control = load("res://scenes/TrainingScene.tscn").instantiate()
		root.add_child(scene)
		await _settle()
		var fig: Label = Training.rise_count(self, scene, true)
		_check(fig != null and fig.text == "3" and fig.get_theme_font_size("font_size") >= ui.px(ui.HERO)
				and fig.get_theme_font("font") == ui.DISPLAY and fig.get_theme_color("font_color") == ui.label_ink(),
				"%s: three risers lead as the hero figure, Display, in the club's ink" % tag)
		var words: Label = Training.rise_words(self, scene, true)
		_check(words != null and words.text == "players rose in OVR", "%s: the figure says what it counts" % tag)
		var rule: ColorRect = Training.club_rule(self, scene, true)
		_check(rule != null and rule.color == ui.team_wash() and rule.size.y == 2.0, "%s: a 2 px club rule under the head" % tag)
		var grid: GridContainer = Training.rises(self, scene, true)
		var order := []
		for row in (grid.get_children() if grid != null else []):
			order.append(str(row.name).trim_prefix("Rise_"))
		_check(order == [str(b["id"]), str(a["id"]), str(c["id"])], "%s: every riser has a row, biggest rise first (%s)" % [tag, order])
		_check(grid != null and grid.columns == (1 if sz.x < 600 else 2), "%s: one column on a phone, two in a PC's band" % tag)
		if grid == null or grid.get_child_count() < 2:
			scene.queue_free()
			await _settle()
			continue
		var lead: Control = grid.get_child(0)
		var lead_to: Label = Training.rise_to(self, lead, true)
		var next_to: Label = Training.rise_to(self, grid.get_child(1), true)
		_check(lead_to.text == "76" and next_to.text == "61" and absf(lead_to.get_global_rect().end.x - next_to.get_global_rect().end.x) < (1.0 if grid.columns == 1 else INF),
				"%s: each riser's new rating, in one column down a phone" % tag)
		_check(lead_to.get_theme_color("font_color") == ui.GOOD and next_to.get_theme_color("font_color") == ui.GOOD
				and lead_to.get_theme_font_size("font_size") >= ui.px(ui.NUMBER),
				"%s: a riser's new rating is a GOOD figure" % tag)
		var on_screen := true
		var one_line := true
		for row in grid.get_children():
			var rr: Rect2 = (row as Control).get_global_rect()
			on_screen = on_screen and rr.position.x >= 0.0 and rr.end.x <= float(sz.x)
			# "74 to" never wraps into a column of letters: a row is one line tall.
			one_line = one_line and rr.size.y <= (48.0 if row == lead or sz.x >= 600 else 34.0)
		_check(on_screen, "%s: no row runs off the screen" % tag)
		_check(one_line, "%s: every riser's row is one line tall" % tag)
		var name_box: RichTextLabel = lead.find_children("*", "RichTextLabel", true, false).front()
		var why: String = await Tap.tap_at(name_box, Vector2(12, name_box.size.y * 0.5), false)
		await _settle()
		var sheet := Sheets.profile(self, root, true)
		_check(why == "" and sheet != null, "%s: a real tap on the lead riser's name opens his profile (%s)" % [tag, why])
		if sheet != null:
			sheet.queue_free()
		scene.queue_free()
		await _settle()


## Training on a PC (Batch 5, the director's pick "A: one page"): from 640
## tall the squad list sits beside the picked player, one line a man, and a
## real click on a name puts him on the right; Stats opens his full page, and
## All players or Back closes it. Under 640 tall the screen is two stages, the
## squad and the player. Nothing scrolls and nothing runs off the window.
func _test_training_pc() -> void:
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	gs.reset()
	gs.set_setting("seen_training_intro", true)
	gs.start_season("FRE", db.club_list("FRE"))
	root.size = Vector2i(1280, 720)
	var scene: Control = load("res://scenes/TrainingScene.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	var tag := "PC 1280x720"
	var body: Control = Training.body(self, scene, true)
	var list: Control = Training.list_panel(self, scene, true)
	var cols: Control = Training.player_columns(self, scene, true)
	_check(Training.band(self, scene, true) != null and body != null and list != null and cols != null
			and body.is_ancestor_of(list) and body.is_ancestor_of(cols)
			and list.get_global_rect().end.x <= cols.get_global_rect().position.x + 0.5,
			"%s: the week's band on top, the squad list beside the picked player" % tag)
	_pc_rows_fit(scene, tag)
	_pc_on_screen(scene, tag + " one page")
	var other: Button = null
	for r in Training.trainees(self, scene, true):
		if str(r.name).trim_prefix("Trainee_") != str(scene.get("_selected")):
			other = r
			break
	var pid := str(other.name).trim_prefix("Trainee_") if other != null else ""
	# The name he is shown by (a real player's real name), as his row and his head show it.
	var surname: String = str(db.player_display_name(gs.list_player(pid))).get_slice(" ", 1) if pid != "" else "?"
	var why: String = await Tap.tap(other)
	await _settle()
	var head: Control = Training.player_head(self, scene, true)
	var named := false
	if head != null:
		for c in head.find_children("*", "", true, false):
			if (c is Label or c is Button or c is RichTextLabel) and str(c.get("text")).contains(surname):
				named = true
	_check(why == "" and str(scene.get("_selected")) == pid and named and Training.list_panel(self, scene, true) != null,
			"%s: a real click on a name puts him beside the list (%s, %s)" % [tag, surname, why])
	why = await Tap.tap(Training.stats_toggle(self, scene, true))
	await _settle()
	_check(why == "" and bool(scene.get("_pc_page")) and Training.player_stats(self, scene, true) != null
			and Training.list_panel(self, scene, true) == null and Training.all_players_button(self, scene, true) != null,
			"%s: a real click on Stats opens his full page (%s)" % [tag, why])
	_pc_on_screen(scene, tag + " his page")
	why = await Tap.tap(Training.all_players_button(self, scene, true))
	await _settle()
	_check(why == "" and not bool(scene.get("_pc_page")) and Training.body(self, scene, true) != null,
			"%s: a real click on All players goes back to the list (%s)" % [tag, why])
	why = await Tap.tap(Training.stats_toggle(self, scene, true))
	await _settle()
	var back_page: bool = scene.call("handle_back")
	await _settle()
	_check(why == "" and back_page and not bool(scene.get("_pc_page")) and Training.body(self, scene, true) != null
			and scene.call("handle_back") == false,
			"%s: Back closes his page, then leaves Training (%s)" % [tag, why])
	scene.queue_free()
	await _settle()
	# The smallest PC window: two stages, the squad and the player.
	root.size = Vector2i(960, 540)
	tag = "PC 960x540"
	scene = load("res://scenes/TrainingScene.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	_check(Training.band(self, scene, true) != null and Training.list_panel(self, scene, true) != null
			and Training.player_columns(self, scene, true) == null,
			"%s: the squad stage is the band and the list" % tag)
	_pc_rows_fit(scene, tag)
	_pc_on_screen(scene, tag + " squad")
	why = await Tap.tap(Training.trainees(self, scene, true).front())
	await _settle()
	_check(why == "" and bool(scene.get("_showing_detail")) and Training.player_columns(self, scene, true) != null
			and Training.list_panel(self, scene, true) == null and Training.all_players_button(self, scene, true) != null,
			"%s: a real click on a name opens the player stage (%s)" % [tag, why])
	_pc_on_screen(scene, tag + " player")
	why = await Tap.tap(Training.stats_toggle(self, scene, true))
	await _settle()
	_check(why == "" and Training.player_stats(self, scene, true) != null, "%s: Stats shows his stats on the player stage (%s)" % [tag, why])
	_pc_on_screen(scene, tag + " stats")
	why = await Tap.tap(Training.all_players_button(self, scene, true))
	await _settle()
	_check(why == "" and not bool(scene.get("_showing_detail")) and Training.list_panel(self, scene, true) != null,
			"%s: a real click on All players goes back to the squad (%s)" % [tag, why])
	why = await Tap.tap(Training.trainees(self, scene, true).front())
	await _settle()
	var back_player: bool = scene.call("handle_back")
	await _settle()
	_check(why == "" and back_player and Training.list_panel(self, scene, true) != null
			and scene.call("handle_back") == false,
			"%s: Back goes from the player to the squad, then leaves Training (%s)" % [tag, why])
	scene.queue_free()
	await _settle()
	root.size = Vector2i(390, 844)


## Training on a PC (director, 2026-11-26: "A: two tabs for everyone"):
## Development focus | Stat focus are two tabs, one at a time across the
## panel, and the tab stays as you click down the list. Every player of the
## club fits the window in either tab, with a development focus just changed or
## a stat picked, at 1280x720 and 960x540.
func _test_training_pc_tabs() -> void:
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	gs.reset()
	gs.replay_seed = 20261126
	gs.set_setting("seen_training_intro", true)
	gs.start_season("FRE", db.club_list("FRE"))
	root.size = Vector2i(1280, 720)
	var scene: Control = load("res://scenes/TrainingScene.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	var tag := "PC tabs 1280x720"
	_check(Training.focus_tabs(self, scene, true) != null and Training.development_focus(self, scene, true) != null
			and Training.stat_focus(self, scene, true) == null,
			"%s: Development focus | Stat focus tabs, Development focus showing" % tag)
	var why: String = await Tap.tap(Training.focus_tab(self, "stat", scene, true))
	await _settle()
	_check(why == "" and str(scene.get("_pc_tab")) == "stat" and Training.stat_focus(self, scene, true) != null
			and Training.development_focus(self, scene, true) == null,
			"%s: a real click on Stat focus shows it in place of Development focus (%s)" % [tag, why])
	var other: Button = null
	for r in Training.trainees(self, scene, true):
		if str(r.name).trim_prefix("Trainee_") != str(scene.get("_selected")):
			other = r
			break
	var pid := str(other.name).trim_prefix("Trainee_") if other != null else ""
	why = await Tap.tap(other)
	await _settle()
	_check(why == "" and pid != "" and str(scene.get("_selected")) == pid and Training.stat_focus(self, scene, true) != null
			and Training.development_focus(self, scene, true) == null,
			"%s: the tab stays on Stat focus as you click down the list (%s)" % [tag, why])
	why = await Tap.tap(Training.focus_tab(self, "dev", scene, true))
	await _settle()
	_check(why == "" and Training.development_focus(self, scene, true) != null and Training.stat_focus(self, scene, true) == null,
			"%s: a real click on Development focus brings it back (%s)" % [tag, why])
	scene.queue_free()
	await _settle()
	for sz in [Vector2i(1280, 720), Vector2i(960, 540)]:
		root.size = sz
		scene = load("res://scenes/TrainingScene.tscn").instantiate()
		root.add_child(scene)
		await _settle()
		var players: Array = gs.my_list.duplicate()
		_check(players.size() >= 30, "PC %dx%d: a full list to fit (%d players)" % [sz.x, sz.y, players.size()])
		var past: Array = []
		for q in players:
			var qid := str(q["id"])
			for state in ["dev", "dev changed", "stat", "stat picked"]:
				scene.set("_selected", qid)
				scene.set("_showing_detail", sz.y < 640)
				scene.set("_pc_tab", "stat" if state.begins_with("stat") else "dev")
				scene.set("_notice", "")
				scene.set("_focus_choice", "")
				scene.call("_build")
				await _settle()
				# A real click on a choice he isn't on: a new development focus, or a stat.
				var pre: String = {"dev changed": "PlayerPlan_", "stat picked": "StatFocusPick_"}.get(state, "")
				if pre != "":
					var b: Button = null
					for c in scene.find_children(pre + "*", "Button", true, false):
						if not (c as Button).button_pressed and not (c as Button).disabled:
							b = c
							break
					why = await Tap.tap(b) if b != null else ""
					await _settle()
					if why != "":
						past.append("%s %s: %s" % [db.player_display_name(q), state, why])
				var off := _off_window(scene)
				if not off.is_empty():
					past.append("%s %s: %s" % [db.player_display_name(q), state, str(off.slice(0, 2))])
		_check(past.is_empty(), "PC %dx%d: all %d players fit the window in either tab, a focus changed or a stat picked (%d past: %s)" % [
				sz.x, sz.y, players.size(), past.size(), str(past.slice(0, 3))])
		scene.queue_free()
		await _settle()
	root.size = Vector2i(390, 844)


## The squad on a PC (director, 2026-11-26: "B: band per position"): each
## position's head runs across the list and its men fill three across beneath
## it, best first, every band on one grid of columns. At 960x540 the bands go
## wider rather than scroll, and every man's name still reads whole.
func _test_training_pc_bands() -> void:
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var ui = load("res://scripts/ui/UiKit.gd")
	gs.reset()
	gs.replay_seed = 20261126
	gs.set_setting("seen_training_intro", true)
	gs.start_season("FRE", db.club_list("FRE"))
	for sz in [Vector2i(1280, 720), Vector2i(960, 540)]:
		root.size = sz
		var tag := "PC bands %dx%d" % [sz.x, sz.y]
		var scene: Control = load("res://scenes/TrainingScene.tscn").instantiate()
		root.add_child(scene)
		await _settle()
		var bands := Training.bands(self, scene, true)
		var heads := Training.group_heads(self, scene, true)
		_check(bands.size() == 4 and heads.size() == 4,
				"%s: a head and a band for each of the four positions (%d heads, %d bands)" % [tag, heads.size(), bands.size()])
		var across: int = (bands[0] as GridContainer).columns if not bands.is_empty() else 0
		_check(across >= 3, "%s: %d across (three or more beside the player)" % [tag, across])
		var bad: Array = []
		var lefts := {}
		var w_lo := INF
		var w_hi := 0.0
		var men := 0
		for band in bands:
			var g := band as GridContainer
			var head: Control = g.get_parent().get_child(g.get_index() - 1) as Control if g.get_index() > 0 else null
			if head == null or str(head.name) != "GroupHead_" + str(g.name).trim_prefix("Band_") or head.get_global_rect().end.y > g.get_global_rect().position.y + 0.5 \
					or absf(head.get_global_rect().position.x - g.get_global_rect().position.x) > 0.5 or g.columns != across:
				bad.append("%s: not under its head" % g.name)
			var last := 999
			for c in g.get_children():
				if not (c is Button):
					continue
				men += 1
				var rc := (c as Control).get_global_rect()
				lefts[snappedf(rc.position.x, 1.0)] = true
				w_lo = minf(w_lo, rc.size.x)
				w_hi = maxf(w_hi, rc.size.x)
				var rating := Training.card_part(self, "Rating", (c as Control), true) as Label
				var ovr := int(rating.text.get_slice(" ", rating.text.get_slice_count(" ") - 1)) if rating != null else 0
				if ovr > last:
					bad.append("%s: %d after %d" % [c.name, ovr, last])
				last = ovr
				var nm := Training.card_part(self, "TraineeName", (c as Control), true) as Label
				var fs: int = nm.get_theme_font_size("font_size") if nm != null else 13
				if nm == null or ui.BOLD.get_string_size(nm.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > nm.size.x + 0.5:
					bad.append("%s: name cut (%s)" % [c.name, "none" if nm == null else nm.text])
		# A grid shares out its spare pixels whole, so columns may differ by one.
		_check(men == gs.my_list.size() and lefts.size() == across and w_hi - w_lo <= 1.0 and bad.is_empty(),
				"%s: all %d of %d men in bands on %d columns of one width, best first, names whole (%d left edges, widths %.1f-%.1f, %d bad: %s)" % [
				tag, men, gs.my_list.size(), across, lefts.size(), w_lo, w_hi, bad.size(), str(bad.slice(0, 3))])
		_pc_rows_fit(scene, tag)
		scene.queue_free()
		await _settle()
	root.size = Vector2i(390, 844)


## The focus choices on a PC. Development focus: a card for each kind of footballer, one under
## another, that names the stats it works most on, his own ticked, and the position to learn on
## the same left edge. Stat focus: a card for each stat, its name left and his number right on one
## line over a bar. One choice is ticked at a time, by a real click.
func _test_training_pc_sheet() -> void:
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var prof = load("res://scripts/sim/PlayerProfile.gd")
	gs.reset()
	gs.replay_seed = 20261126
	gs.set_setting("seen_training_intro", true)
	gs.start_season("FRE", db.club_list("FRE"))
	root.size = Vector2i(1280, 720)
	var tag := "PC sheet 1280x720"
	var scene: Control = load("res://scenes/TrainingScene.tscn").instantiate()
	root.add_child(scene)
	await _settle()
	# A man with a position to learn, so both development choices show.
	var learn: Array = []
	for q in gs.my_list:
		scene.set("_selected", str(q["id"]))
		scene.call("_build")
		await _settle()
		learn = Training.learn_choices(self, scene, true)
		if not learn.is_empty():
			break
	var p: Dictionary = gs.list_player(str(scene.get("_selected")))
	var plan := Training.plan_choices(self, scene, true)
	var bad: Array = []
	var foot := -INF
	for b: Button in plan:
		var key := str(b.name).trim_prefix("PlayerPlan_")
		bad.append_array(_ticked_faults(b, key == gs.plan_for(p)))
		var rc := b.get_global_rect()
		var words := _shown_words(b)
		if rc.position.y < foot - 0.5 or absf(rc.position.x - (plan[0] as Control).get_global_rect().position.x) > 0.5 \
				or absf(rc.size.x - (plan[0] as Control).size.x) > 0.5:
			bad.append("%s: not under the one before it" % b.name)
		foot = rc.end.y
		if key != "position" and not words.contains(gs.train_plan_label(key)):
			bad.append("%s: not named (%s)" % [b.name, words])
		var weights: Dictionary = gs.plan_weights(p, key)
		var most := weights.keys()
		most.sort_custom(func(x, y): return float(weights[x]) > float(weights[y]))
		for stat in most.slice(0, 3):
			if not words.contains("%s %s" % [gs.train_stat_label(str(stat)), prof.attr_text(p, str(stat))]):
				bad.append("%s: %s and his figure for it not shown (%s)" % [b.name, stat, words])
	for b: Button in learn:
		if absf(b.get_global_rect().position.x - (plan[0] as Control).get_global_rect().position.x) > 0.5 or b.get_global_rect().position.y < foot - 0.5:
			bad.append("%s: not under his development focus" % b.name)
	_check(plan.size() == gs.plans_for(p).filter(func(k): return not str(k).begins_with(gs.LEARN_PREFIX)).size() and plan.size() >= 2
			and not learn.is_empty() and bad.is_empty(),
			"%s: each development focus is a card with the stats it works most on, his own ticked, Learn under them (%d plans, %d learn, %d bad: %s)" % [
			tag, plan.size(), learn.size(), bad.size(), str(bad.slice(0, 3))])
	var why: String = await Tap.tap(Training.focus_tab(self, "stat", scene, true))
	await _settle()
	var rows := Training.stat_picks(self, scene, true)
	var other: Button = null
	var chosen := str(scene.get("_focus_choice")) if str(scene.get("_focus_choice")) != "" else str(gs.stat_focus(p))
	bad.clear()
	for b: Button in rows:
		var key := str(b.name).trim_prefix("StatFocusPick_")
		bad.append_array(_ticked_faults(b, key == chosen))
		bad.append_array(_stat_card_faults(b, gs.train_stat_label(key), prof.attr_text(p, key)))
		if key != chosen and other == null:
			other = b
	_check(why == "" and rows.size() >= 8 and bad.is_empty(),
			"%s: every stat is a card, its name left and his number right on one line (%d cards, %d bad: %s)" % [
			tag, rows.size(), bad.size(), str(bad.slice(0, 3))])
	var picked := str(other.name).trim_prefix("StatFocusPick_") if other != null else ""
	why = await Tap.tap(other) if other != null else "no other stat"
	await _settle()
	bad.clear()
	for b: Button in Training.stat_picks(self, scene, true):
		bad.append_array(_ticked_faults(b, str(b.name).trim_prefix("StatFocusPick_") == picked))
	_check(why == "" and str(scene.get("_focus_choice")) == picked and bad.is_empty(),
			"%s: a real click on %s ticks that stat alone (%s, %d bad: %s)" % [tag, picked, why, bad.size(), str(bad.slice(0, 3))])
	scene.queue_free()
	await _settle()
	root.size = Vector2i(390, 844)


## The words showing on a card, read across.
func _shown_words(b: Control) -> String:
	var out := PackedStringArray()
	for l in b.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text != "":
			out.append((l as Label).text)
	return " ".join(out)


## What is wrong with a choice's mark: the one picked has the ticked corner and an outline, no
## other has either.
func _ticked_faults(b: Button, on: bool) -> Array:
	var tick := b.get_node_or_null("ChoiceTick") as Control
	var ticked := tick != null and tick.visible
	var sb := b.get_theme_stylebox("normal") as StyleBoxFlat
	var outlined := sb != null and sb.border_width_top >= 2 and sb.border_width_bottom >= 2
	if ticked == on and outlined == on:
		return []
	return ["%s: %s, %s" % [b.name, "ticked" if ticked else "no tick", "outlined" if outlined else "no outline"]]


## What is wrong with one stat's card: his number stands at the right of its name, on one line.
func _stat_card_faults(b: Button, label: String, figure: String) -> Array:
	var words := Training.sheet_words(self, b, true) as Label
	var num := Training.sheet_number(self, b, true) as Label
	if words == null or num == null or words.text != label or num.text != figure:
		return ["%s: not %s %s" % [b.name, label, figure]]
	var wr := words.get_global_rect()
	var nr := num.get_global_rect()
	if words.get_line_count() > 1 or absf(wr.get_center().y - nr.get_center().y) > 1.0 or nr.position.x < wr.end.x - 0.5 \
			or not b.get_global_rect().encloses(nr) or b.get_global_rect().end.x - nr.end.x > 24.0:
		return ["%s: number not at the right on its line" % b.name]
	return []


## Every player's row is one line and inside the list's window: none is cut off below.
func _pc_rows_fit(scene: Control, tag: String) -> void:
	var box: Control = Training.list_scroll(self, scene, true)
	var rows := Training.trainees(self, scene, true)
	var bad: Array = []
	for r in rows:
		var rc := (r as Control).get_global_rect()
		if rc.size.y > PC_ROW_MOST or box == null or not box.get_global_rect().grow(0.5).encloses(rc):
			bad.append(str(r.name))
	_check(rows.size() >= 30 and bad.is_empty(),
			"%s: all %d players are one-line rows inside the list (%d out: %s)" % [tag, rows.size(), bad.size(), str(bad.slice(0, 4))])


## No word or button runs off the window: the screen needs no scroll.
func _pc_on_screen(scene: Control, tag: String) -> void:
	var past := _off_window(scene)
	_check(past.is_empty(), "%s: everything is on the window, no scroll (%d past: %s)" % [tag, past.size(), str(past.slice(0, 4))])


## The words and buttons that are not wholly on the window.
func _off_window(scene: Control) -> Array:
	var view := scene.get_viewport().get_visible_rect().grow(0.5)
	var past: Array = []
	for c in scene.find_children("*", "Control", true, false):
		if (c is Label or c is Button or c is RichTextLabel) and (c as Control).is_visible_in_tree() \
				and not view.encloses((c as Control).get_global_rect()):
			past.append(str(c.name))
	return past


func _settle() -> void:
	for i in range(6):
		await process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Never touch a real career save or settings file from a test run.

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
func _isolate_saves() -> void:
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://test_career.save"
	gs.settings_path = "user://test_settings.cfg"
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		gs.set_setting("seen_%s_intro" % key, true)
