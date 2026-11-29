extends SceneTree
const Ovr := preload("res://tests/ovr.gd")
const Tap := preload("res://tests/tap.gd")
## godot --headless --path . --script tests/run_roles_tests.gd
## Roles (tests/test_roles.gd), then the Selection screen on a phone: the
## wings as their own group, a football identity on every row, fit notes
## where they matter, a Wing move, and old sides split into wings.

var _state: Node
var _checks := 0
var _failures: Array[String] = []

## Every season in this suite starts from a fixed seed (C15), never the clock.
const SUITE_SEED := 2027


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_state.autosave_enabled = false
	_state.save_path = "user://test_career.save"
	_state.settings_path = "user://test_settings.cfg"
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	# Training keeps its own first-visit sheet (TrainingScene._show_intro), which is not
	# in that table. Left due, it covers the list on a clean device and takes the
	# real tap meant for a card; an earlier suite on the same device used to hide that.
	_state.set_setting("seen_training_intro", true)
	_state.replay_seed = SUITE_SEED
	var script = load("res://tests/test_roles.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_roles.gd")
		quit(1)
		return
	var suite = script.new()
	suite.run()
	_checks += suite.checks
	_failures.append_array(suite.failures)
	await _t("_test_selection_tests")
	await _t("_test_selection_pages_tests")
	await _t("_test_selection_narrow_phones")
	await _t("_test_spot_taps_change_one_card")
	await _t("_test_skip_match_tests")
	await _t("_test_week_ink_tests")
	await _t("_test_team_changes_tests")
	await _t("_test_backing_ui_tests")
	await _t("_test_captaincy_ui_tests")
	await _t("_test_culture_ui_tests")
	await _t("_test_captain_card_ui_tests")
	await _t("_test_top_attributes_on_cards")
	await _t("_test_top_three_on_compact_cards")
	await _t("_test_list_pc")
	print(Ran.line("Roles + selection", self, [suite]))
	_state.replay_seed = 0
	quit(0 if _failures.is_empty() else 1)


func _test_selection_tests() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	# Melbourne: its auto-picked side can complete Supply line (Collingwood's
	# already has it on since every Mid-Forward can be picked forward, director
	# 2026-11-28).
	_state.start_season("MEL", db.club_list("MEL"))
	# A PC window: the side and the week are both in view (a phone's two pages
	# are tested in run_selection_pages_tests.gd).
	root.size = Vector2i(1280, 720)
	var ui := await _open()
	var text := _screen_text(ui)
	# The side on the field: 18 spots in their lines, five on the interchange,
	# everyone else in the grid (director's PC playtest, 2026-10-07).
	var spots := ui.find_children("Spot_*", "Button", true, false)
	var bench_spots := ui.find_children("BenchSpot_*", "Button", true, false)
	_check(spots.size() == 18 and bench_spots.size() == 5, "The side is on the field: 18 spots and a five-man interchange (%d, %d)" % [spots.size(), bench_spots.size()])
	_check(ui.find_child("Spot_C", true, false) != null and ui.find_child("Spot_WL", true, false) != null
			and ui.find_child("Spot_RUCK", true, false) != null and ui.find_child("Spot_FF", true, false) != null,
			"The midfield reads as centre square and wings, with ruck and full forward placed")
	var grid: Node = ui.find_child("NotSelected", true, false)
	_check(grid != null and grid.get_child_count() == _state.my_list.size() - 23,
			"Everyone not in the 23 is in the grid beside the field")
	_check(ui.find_child("MySelection", true, false) == null and ui.find_child("AutoPick", true, false) is MenuButton,
			"One team viewer: no My selection mode, Auto-pick is a dropdown action")
	var pv := await _preview()
	# This week, line against line: both sides in the same words.
	var h2h: Node = pv.find_child("HeadToHead", true, false)
	var h2h_lines: Array = h2h.get_children() if h2h != null else []
	# The overall team rank first, then every line (director, 2026-11-07: "show
	# every line and overall team rank too"), each side with its league rank.
	var h2h_keys: Array = h2h_lines.map(func(l): return str(l.name))
	var h2h_ok := h2h_keys == ["H2H_overall", "H2H_midfield", "H2H_ruck", "H2H_attack", "H2H_defence"]
	var rank_rx := RegEx.new()
	rank_rx.compile("^(Yours|Theirs) [^0-9]*[0-9]+(st|nd|rd|th)$")
	for l in h2h_lines:
		if not (_plain(l).contains("yours") or _plain(l).contains("even, both")):
			h2h_ok = false
		for side in ["H2H_mine", "H2H_theirs"]:
			var said: Label = l.find_child(side, true, false)
			if said == null or rank_rx.search(said.text) == null:
				h2h_ok = false
		if str(l.name) != "H2H_overall" and not (l.find_child("H2H_mine", true, false) as Label).text.contains(" · "):
			h2h_ok = false
	_check(h2h_ok, "The matchup reads overall, then every line, each side with its league rank (%s)" %
			" | ".join(h2h_lines.map(func(l): return _plain(l))))
	var mid_line: Control = pv.find_child("H2H_midfield", true, false)
	_check(mid_line != null and _plain(mid_line).begins_with("Midfield: "), "Midfield sets yours against theirs")
	# The ranks are the league's: each between 1st and the number of clubs, and
	# the overall rank is the list strength's (Squad.strength) on the side as picked.
	var rows_h2h: Array = _state.my_head_to_head(str(_state.my_next_opponent().get("code", "")))
	var ranks_ok := rows_h2h.size() == 5
	for r in rows_h2h:
		for k in ["mine_rank", "theirs_rank"]:
			if int(r[k]) < 1 or int(r[k]) > int(r["n"]):
				ranks_ok = false
	if ranks_ok:
		var better := 0
		var mine_s: float = _state.my_squad().strength()
		for c in _state.season.lists:
			if str(c) != _state.my_club and not (_state.season.lists[c] as Array).is_empty() \
					and load("res://scripts/sim/Squad.gd").new(str(c), _state.season.lists[c], false, str(c), _state.season.selections.get(c, {})).strength() > mine_s:
				better += 1
		ranks_ok = int(rows_h2h[0]["mine_rank"]) == better + 1
	_check(ranks_ok, "Every rank is a league place, the overall one by list strength (%s)" %
			str(rows_h2h.map(func(r): return [r["key"], r["mine_rank"], r["theirs_rank"]])))
	# You and them head the week; the key forwards and defenders are cut
	# (director, 2026-11-07: "We don't need this section. It's pointless").
	var km: Node = pv.find_child("WeekClubs", true, false)
	_check(km != null and km.find_child("ClubSide_mine", true, false) != null
			and km.find_child("ClubSide_theirs", true, false) != null
			and str(_screen_text(km)).contains("You") and str(_screen_text(km)).contains("Them"),
			"The week heads with you and them, side by side")
	_check(pv.find_child("KeyMatchups", true, false) == null
			and pv.find_children("KeyForward_*", "Control", true, false).is_empty()
			and pv.find_children("KeyDefender_*", "Control", true, false).is_empty()
			and not str(_screen_text(pv)).contains("Key forwards, marking"),
			"No key forwards or defenders on the week")
	var small_text := 0
	for kl in (km.find_children("*", "Label", true, false) if km != null else []):
		if (kl as Label).get_theme_font_size("font_size") < 13:
			small_text += 1
	_check(km != null and small_text == 0, "You and them read at 13 px or more (%d smaller)" % small_text)
	_check(ui.find_child("ChangeMatchup", true, false) == null and ui.find_child("ChangePlan", true, false) == null
			and ui.find_child("PlanLine", true, false) == null and km != null
			and not str(_screen_text(km)).contains(" is on "),
			"Selection no longer asks for the match-ups or the game plan")
	_check(ui.find_child("SetLater", true, false) == null, "No footnote under the week: the sheet says what it holds")
	var field: Node = ui.find_child("BuilderField", true, false)
	var formation_players := field.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("id") and str(b.get_meta("id")) != "") if field != null else []
	_check(formation_players.size() == 23, "Every picked player appears on the field or the interchange (%d)" % formation_players.size())
	_check(ui.find_child("HeadToHead", true, false) == null and ui.find_child("WeekHeading", true, false) == null
			and pv.find_child("WeekPage", true, false) != null and pv.find_child("HeadToHead", true, false) != null,
			"The match-up is the match preview's, not selection's (director, 2026-11-11)")
	pv.queue_free()
	await _settle()
	# The synergy rules are one tap away, in full, without progress counts.
	var rules_btn: Button = ui.find_child("SynergyRules", true, false)
	_check(rules_btn != null and rules_btn.size.y >= 44, "A Synergies button opens the rules")
	# The nearest synergy the side doesn't have, as a fact (director: "Build it").
	var short_l: RichTextLabel = ui.find_child("SynergyShort", true, false)
	var short_want := Traits.short_words(_state.my_squad().ground)
	_check((short_l == null and short_want == "") or (short_l != null and short_l.get_parsed_text() == short_want),
			"Selection says the nearest synergy and what it's short (%s)" % short_want)
	var lock := func(n: int) -> Array:
		var out := []
		for i in range(n):
			out.append({"id": "lk%d" % i, "role": "MID", "gm": 250, "attr": {"pressure": Traits.DEFS["lockdown"]["min"] + 5, "discipline": 50}})
		return out
	_check(Traits.short_text(lock.call(2)) == "Lockdown unit: 1 lockdown player short.",
			"One traited player missing says which synergy and what it's short: %s" % Traits.short_text(lock.call(2)))
	_check(Traits.short_words(lock.call(2)) == "One short: Lockdown unit (needs one more stopper).",
			"The sheet says it in a coach's words: %s" % Traits.short_words(lock.call(2)))
	_check(Traits.short_text(lock.call(3)) == "", "A synergy that's on isn't short")
	_check(Traits.short_text(lock.call(1)) == "" and Traits.short_text([]) == "",
			"Two or more short says nothing")
	var guide_copy := ""
	for t in load("res://scripts/ui/StatGuide.gd").TOPICS:
		if str(t[0]) == "Football DNA and synergies":
			guide_copy = str(t[1])
	_check(guide_copy.contains("when one is a player short") and guide_copy.contains(Traits.short_text(lock.call(2)).trim_suffix(".")),
			"The Stat Guide says what Selection shows, in the same words")
	if rules_btn != null:
		rules_btn.emit_signal("pressed")
		await _settle()
		var guide: Node = ui.find_child("SynergyGuide", true, false)
		var all_rules := guide != null
		if guide != null:
			for key in Traits.SYNERGIES:
				var row: Node = guide.find_child("Synergy_" + str(key), true, false)
				var req: Label = row.find_child("Requires", true, false) if row != null else null
				if req == null or not req.text.begins_with("Requires "):
					all_rules = false
		_check(all_rules, "Every synergy states exactly what it requires")
		var carriers_ok := guide != null
		if guide != null:
			for key in Traits.SYNERGIES:
				var row2: Node = guide.find_child("Synergy_" + str(key), true, false)
				var cl: Control = row2.find_child("Carriers", true, false) if row2 != null else null
				if cl == null or not _plain(cl).contains("in your side:"):
					carriers_ok = false
				else:
					for c in Traits.carriers(str(key), _state.my_squad().ground):
						for p in c[1]:
							if not _plain(cl).contains(str(root.get_node("GameDB").player_display_name(p))):
								carriers_ok = false
		_check(carriers_ok, "Each synergy names who in your side carries what it needs")
		var gtext := _screen_text(guide) if guide != null else ""
		var prog := RegEx.new()
		prog.compile("\\d/\\d")
		_check(prog.search(gtext) == null and not gtext.to_lower().contains("one more"),
				"The rules carry no progress counts or advice")
		_check(gtext.contains("Requires 4 Contested bulls on the ground.")
				and gtext.contains("Requires 2 Aerial threats and 2 Crumbers in the forward line."),
				"Requirements read in plain words")
		_check(ui.call("handle_back") == true and not is_instance_valid(ui.get("_week").get("_overlay")),
				"Back closes the synergy guide first")
		await _settle()
	# Complete synergy: one tap switches it on, says who came in, and can be
	# undone (director, 2026-10-07). With Football DNA a list's best side has
	# most synergies on already, so leave one out first: swap the holders of
	# one of its parts for players off the side, and the guide can complete it.
	if _drop_a_synergy():
		ui.queue_free()
		await _settle()
		ui = await _open()
	(ui.find_child("SynergyRules", true, false) as Button).emit_signal("pressed")
	await _settle()
	# Which synergies the list can complete follows its Football DNA, so the
	# first one it can complete is used, and any one it can't.
	var complete: Button = null
	var blocked: Node = null
	var done_label := ""
	for key in Traits.SYNERGIES:
		var cb: Button = ui.find_child("Complete_" + str(key), true, false)
		if complete == null and cb != null and not cb.disabled:
			complete = cb
			done_label = str(Traits.SYNERGIES[key]["label"])
		if blocked == null:
			blocked = ui.find_child("CompleteWhy_" + str(key), true, false)
	var n_on := 0
	var n_btn := 0
	for key in Traits.SYNERGIES:
		var cb2: Button = ui.find_child("Complete_" + str(key), true, false)
		if cb2 != null:
			n_btn += 1
			n_on += 0 if cb2.disabled else 1
	_check(complete != null and blocked != null,
			"The guide offers Complete where the list can, and says why where it can't (%d of %d can, guide open %s)" % [
			n_on, n_btn, str(ui.find_child("SynergyGuide", true, false) != null)])
	if complete == null:
		ui.call("handle_back")
		await _settle()
	if complete != null:
		complete.emit_signal("pressed")
		await _settle()
		_check(_screen_text(ui).contains("%s on:" % done_label) and ui.find_child("UndoPick", true, false) != null,
				"Completing it changes the side, says who came in, and offers Undo")
		(ui.find_child("UndoPick", true, false) as Button).emit_signal("pressed")
		await _settle()
		_state.set_selection({})
		ui.queue_free()
		await _settle()
		ui = await _open()
	# The opposition on the same oval, read-only, and the assistant's report.
	var mine_side: Dictionary = _state.current_side()
	var view_opp: Button = null
	for b in ui.find_child("OvalView", true, false).get_children():
		if b is Button and str(b.name) != "OvalView_mine":
			view_opp = b
	_check(view_opp != null, "You can flip the oval to this week's opponent")
	if view_opp != null:
		view_opp.emit_signal("pressed")
		await _settle()
		_check(ui.find_child("OppProjected", true, false) != null and ui.find_child("ReadOnlyHint", true, false) != null,
				"Their side is marked projected and read-only")
		var their_card: Button = ui.find_child("Spot_C", true, false)
		their_card.emit_signal("pressed")
		await _settle()
		_check(ui.find_child("PlayerProfile", true, false) != null and _state.current_side() == mine_side,
				"Tapping their player opens his profile and changes nothing of yours")
		ui.call("handle_back")
		await _settle()
		(ui.find_child("OvalView_mine", true, false) as Button).emit_signal("pressed")
		await _settle()
		_check(ui.find_child("OppProjected", true, false) == null and _state.current_side() == mine_side,
				"Back to your team, as you left it")
	# The report is the match preview's (director, 2026-11-11: "the assistant report doesnt need to live here").
	_check(ui.find_child("AssistantReport", true, false) == null, "Selection carries no assistant's report")
	var pv2 := await _preview()
	var rep_btn: Button = pv2.find_child("AssistantReport", true, false)
	_check(rep_btn != null, "The assistant's report is one tap away")
	if rep_btn != null:
		var psc: ScrollContainer = pv2.find_child("PreviewScroll", true, false)
		if psc != null:
			psc.ensure_control_visible(rep_btn)
			await _settle()
		_check((await Tap.tap(rep_btn)) == "", "The report button takes a tap")
		await _settle()
		var sheet_r: Node = pv2.find_child("AssistantReportSheet", true, false)
		var rtext := _screen_text(sheet_r) if sheet_r != null else ""
		_check(sheet_r != null and rtext.contains("Assistant's report") and not rtext.to_lower().contains("you should")
				and not rtext.to_lower().contains("to beat them"), "The assistant's report describes them, never how to beat them")
		# Each fact once: not twice in the report, not again on the screen.
		var week_text := _screen_text(pv2.find_child("WeekPage", true, false))
		var once := true
		var said := {}
		for part in _state.opponent_report(str(_state.my_next_opponent()["code"])):
			for t in part[1]:
				if said.has(str(t)) or week_text.contains(str(t)):
					once = false
				said[str(t)] = true
		_check(once, "Every fact in the report is said once, and not again under This week")
		pv2.call("handle_back")
		await _settle()
	pv2.queue_free()
	await _settle()
	var recipe := RegEx.new()
	recipe.compile("\\d/\\d [A-Z][a-z]")
	_check(recipe.search(text) == null, "Synergies are not a recipe: no 'one more X' counts")
	_check(not text.to_lower().contains("best available") and not text.contains("best 23"),
			"Auto-pick is described as sensible, not best")
	_check(ui.find_child("SelectionHint", true, false) == null and not text.contains("could tag")
			and not text.contains("coach box"), "Selection surfaces the problem, not the answer")

	# Tap one player, then another: they swap. A real tap, the way a finger
	# (or a mouse) reaches the card.
	var side0: Dictionary = _state.current_side()
	var centre := str(side0["MID"][0])
	var wing := str(side0["WING"][0])
	var c_card: Button = ui.find_child("Spot_C", true, false)
	_check((await Tap.tap(c_card)) == "", "The centre's card takes a tap")
	await _settle()
	_check(ui.find_child("PickedBar", true, false) != null, "Picking a player says what happens next")
	var wl_card: Button = ui.find_child("Spot_WL", true, false)
	_check((await Tap.tap(wl_card)) == "", "The wing's card takes a tap")
	await _settle()
	var sel: Dictionary = _state.my_selection()
	_check(str(sel["MID"][0]) == wing and str(sel["WING"][0]) == centre,
			"Tapping the centre then a wing swaps them, and the side is yours from then on")
	_check(_screen_text(ui).contains("swap"), "The screen says what changed")
	# A grid player comes in for a field player.
	var out_card: Button = null
	for c in ui.find_child("NotSelected", true, false).get_children():
		if c is Button and load("res://scripts/sim/Ratings.gd").available(_state.list_player(str(c.get_meta("id")))):
			out_card = c
			break
	var in_id := str(out_card.get_meta("id")) if out_card != null else ""
	var ff_id := str(_state.my_selection()["FWD"][0])
	if out_card != null:
		out_card.emit_signal("pressed")
		await _settle()
		(ui.find_child("Spot_FF", true, false) as Button).emit_signal("pressed")
		await _settle()
	sel = _state.my_selection()
	_check(str(sel["FWD"][0]) == in_id and not _state.current_side()["FWD"].has(ff_id),
			"A player from the grid comes in for the full forward")
	# An injured player can't be put in the side.
	var hurt: Dictionary = {}
	for p in _state.my_list:
		if not _state.current_side()["DEF"].has(str(p["id"])) and not _state.current_side()["BENCH"].has(str(p["id"])):
			hurt = p
			break
	hurt["injury_weeks"] = 3
	ui.queue_free()
	await _settle()
	ui = await _open()
	var hurt_card: Button = _card_of(ui, str(hurt["id"]))
	var fb_before := str(_state.my_selection()["DEF"][0])
	if hurt_card != null:
		hurt_card.emit_signal("pressed")
		await _settle()
		(ui.find_child("Spot_FB", true, false) as Button).emit_signal("pressed")
		await _settle()
	_check(str(_state.my_selection()["DEF"][0]) == fb_before and _screen_text(ui).contains("can't play"),
			"An injured player can't come into the side, and the screen says why")
	hurt["injury_weeks"] = 0
	# Drag one card onto another (a PC): the same swap.
	var builder: Node = ui.find_child("TeamBuilder", true, false)
	var a_id := str(_state.my_selection()["DEF"][0])
	var b_id := str(_state.my_selection()["DEF"][1])
	builder.call("_swap", a_id, b_id, "")
	await _settle()
	_check(str(_state.my_selection()["DEF"][0]) == b_id and str(_state.my_selection()["DEF"][1]) == a_id,
			"Dropping one player on another swaps them")
	# Auto-pick strategies set the side; Undo puts yours back.
	var mine_before: Dictionary = _state.my_selection()
	ui.call("_apply_strategy", "best")
	await _settle()
	_check(_state.my_selection() != mine_before and ui.find_child("UndoPick", true, false) != null,
			"Auto-pick Best side sets the side, and offers Undo")
	(ui.find_child("UndoPick", true, false) as Button).emit_signal("pressed")
	await _settle()
	_check(_state.my_selection() == mine_before, "Undo puts your side back")
	for strat in ["rest", "youth"]:
		ui.call("_apply_strategy", strat)
		await _settle()
		var s2: Dictionary = _state.my_selection()
		var n := 0
		for k in s2:
			n += (s2[k] as Array).size()
		_check(n == 23 and str(ui.find_child("BuilderHint", true, false).text) != "",
				"Auto-pick %s fields 23 and says what it did" % strat)
	# Save your Best 23, change the side, choose it again.
	(ui.find_child("SaveBest23", true, false) as Button).emit_signal("pressed")
	await _settle()
	var saved: Dictionary = _state.best23.duplicate(true)
	ui.call("_apply_strategy", "best")
	await _settle()
	ui.call("_apply_strategy", "mine")
	await _settle()
	var back23: Dictionary = _state.my_selection()
	_check(not saved.is_empty() and back23["DEF"] == saved["DEF"] and back23["FWD"] == saved["FWD"],
			"My Selected Best 23 brings your saved side back")
	_state.set_selection({})
	ui.queue_free()
	await _settle()

	# A side saved before wings existed is split on first open.
	var old: Dictionary = _state.current_side()
	old["MID"] = (old["MID"] as Array) + (old["WING"] as Array)
	old.erase("WING")
	_state.set_selection(old)
	ui = await _open()
	var fixed: Dictionary = _state.my_selection()
	_check((fixed.get("WING", []) as Array).size() == 2 and (fixed.get("MID", []) as Array).size() == 3,
			"An old five-man midfield is split into three and two wings")
	ui.queue_free()
	await _settle()
	await _list_tests()
	await _selection_profile_tests()


## Team selection on a phone (director, 2026-11-25): every card on the oval
## one size and all 18 inside the boundary line, 8 px apart; a long surname
## drawn narrower to fit its card; on a phone narrower than 390 the key line
## and the interchange go up with the list and the ground runs off the sides;
## a picked player's line takes the filter row's place at rest, so the oval
## never moves, and sits above the filter row when the list is pulled up.
func _test_selection_narrow_phones() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("MEL", db.club_list("MEL"))
	_state.set_selection({})
	var sizes := [Vector2i(360, 740), Vector2i(360, 800), Vector2i(384, 832), Vector2i(390, 844), Vector2i(412, 915)]
	_check(sizes.size() == 5, "Five phone sizes checked")
	for sz in sizes:
		var tag := "%dx%d" % [sz.x, sz.y]
		root.size = sz
		var ui := await _open(false)
		for i in range(20):
			await process_frame
		var tb: Node = ui.find_child("TeamBuilder", true, false)
		var pitch: Control = ui.find_child("Pitch", true, false)
		var sheet: Control = ui.find_child("ListSheet", true, false)
		var consts: Dictionary = tb.get_script().get_script_constant_map()
		var narrow: bool = tb._narrow
		_check(narrow == (sz.x < 390), "%s: the narrow layout is on only under 390 wide (%s)" % [tag, str(narrow)])
		var cards: Array = ui.find_children("Spot_*", "Button", true, false)
		_check(cards.size() == 18, "%s: 18 cards on the oval (%d)" % [tag, cards.size()])
		var one: Vector2 = (cards[0] as Control).size if not cards.is_empty() else Vector2.ZERO
		var odd := cards.filter(func(c): return not (c as Control).size.is_equal_approx(one))
		_check(odd.is_empty(), "%s: every card on the oval is one size, %s (%d differ)" % [tag, str(one), odd.size()])
		# The white line as _draw_pitch draws it.
		var line := Rect2(Vector2.ZERO, pitch.size).grow(-2.0)
		if narrow:
			var out: float = pitch.size.x * (float(consts["NARROW_GROUND"]) - 1.0) * 0.5
			line = line.grow_individual(out, 0.0, out, 0.0)
		var c := line.get_center()
		var half := line.size * 0.5
		var over := []
		for card in cards:
			var p: Vector2 = (card as Control).position
			var s: Vector2 = (card as Control).size
			for corner in [p, p + Vector2(s.x, 0), p + Vector2(0, s.y), p + s]:
				if ((corner - c) / half).length_squared() > 1.0001:
					over.append(str(card.name))
					break
		_check(over.is_empty(), "%s: all 18 cards inside the boundary line (over: %s)" % [tag, str(over)])
		var gap := 1e9
		var pair := ""
		for i in range(cards.size()):
			for j in range(i + 1, cards.size()):
				var a := (cards[i] as Control).get_rect()
				var b := (cards[j] as Control).get_rect()
				var g := maxf(maxf(b.position.x - a.end.x, a.position.x - b.end.x), maxf(b.position.y - a.end.y, a.position.y - b.end.y))
				if g < gap:
					gap = g
					pair = "%s-%s" % [cards[i].name, cards[j].name]
		_check(gap >= float(consts["TOKEN_GAP"]) - 0.05, "%s: every card at least 8 px from the next (%.1f, %s)" % [tag, gap, pair])
		# A long surname is drawn narrower, still inside its card.
		var spilt := []
		for card in cards:
			var nf := (card as Node).find_child("NameFit", true, false) as Control
			if nf == null or nf.get_child_count() == 0:
				continue
			var l := nf.get_child(0) as Label
			var drawn := Rect2(l.global_position, Vector2(l.size.x * l.scale.x, l.size.y))
			if not (card as Control).get_global_rect().grow(0.5).encloses(drawn):
				spilt.append(l.text)
		_check(spilt.is_empty(), "%s: every name sits inside its card (%s)" % [tag, str(spilt)])
		# Under 390 the key line and the interchange wait in the list.
		var bench := ui.find_children("BenchSpot_*", "Button", true, false)
		var word: Control = ui.find_child("InterchangeWord", true, false)
		_check(not bench.is_empty() and word != null and sheet.is_ancestor_of(bench[0]) == narrow and sheet.is_ancestor_of(word) == narrow,
				"%s: the interchange is %s" % [tag, "in the list" if narrow else "by the oval"])
		var save: Control = ui.find_child("SaveBest23", true, false)
		var confirm: Control = ui.find_child("ConfirmSide", true, false)
		_check(save != null and not sheet.is_ancestor_of(save) and (confirm == null or not sheet.is_ancestor_of(confirm)),
				"%s: Save as my Best 23 and Confirm side stay by the oval" % tag)
		_check(_no_scroll(ui.find_child("SelectionScroll", true, false)), "%s: the page does not scroll" % tag)
		# A real tap on a card: his line takes the filter row's place.
		var row: Control = ui.find_child("BuilderControls", true, false)
		var row_y := (row.get_child(0) as Control).global_position.y
		var oval_at := pitch.get_global_rect()
		var why: String = await Tap.tap(ui.find_child("Spot_RUCK", true, false))
		for i in range(20):
			await process_frame
		pitch = ui.find_child("Pitch", true, false)
		var bar: Control = ui.find_child("PickedBar", true, false)
		_check(why == "" and bar != null and bar.is_visible_in_tree() and absf(bar.global_position.y - row_y) < 1.5,
				"%s: a real tap picks him and his line takes the filter row's place (%s, bar y %.0f, row y %.0f)" % [tag, why, bar.global_position.y if bar else -1.0, row_y])
		_check(pitch.get_global_rect().is_equal_approx(oval_at), "%s: the oval does not move when you pick" % tag)
		_check(_no_scroll(ui.find_child("SelectionScroll", true, false)), "%s: the page does not scroll with a player picked" % tag)
		# Pulled up with a real tap: his line on top, the filter row under it.
		sheet = ui.find_child("ListSheet", true, false)
		var pull: Control = ui.find_child("ListPull", true, false)
		var why_up: String = await Tap.tap(pull) if pull != null else "no pull"
		await Tap.steady(sheet)
		tb = ui.find_child("TeamBuilder", true, false)
		row = ui.find_child("BuilderControls", true, false)
		bar = ui.find_child("PickedBar", true, false)
		_check(why_up == "" and tb.is_raised() and bar != null and row != null and bar.global_position.y < row.global_position.y,
				"%s: pulled up, his line sits above the filter row (%s)" % [tag, why_up])
		tb.set_raised(false, false)
		await Tap.steady(sheet)
		var why_c: String = await Tap.tap(ui.find_child("PickedCancel", true, false))
		for i in range(20):
			await process_frame
		row = ui.find_child("BuilderControls", true, false)
		bar = ui.find_child("PickedBar", true, false)
		_check(why_c == "" and (bar == null or not bar.is_visible_in_tree()) and row != null
				and absf((row.get_child(0) as Control).global_position.y - row_y) < 1.5,
				"%s: Cancel brings the filter row back (%s)" % [tag, why_c])
		# A swap from the list by real taps: his note rests in the filter row's
		# place (director, 2026-11-25), the oval does not move, and the next
		# tap on a player brings the filter row back.
		var why_s: String = await Tap.tap(ui.find_child("Spot_FF", true, false))
		await _settle()
		sheet = ui.find_child("ListSheet", true, false)
		why_s += await Tap.tap(ui.find_child("ListPull", true, false))
		await Tap.steady(sheet)
		var grid: Node = ui.find_child("NotSelected", true, false)
		var first: Control = grid.get_child(0) as Control if grid != null and grid.get_child_count() > 0 else null
		if first != null:
			(ui.find_child("NotSelectedScroll", true, false) as ScrollContainer).ensure_control_visible(first)
			await _settle()
		why_s += await Tap.tap(first) if first != null else "no card"
		for i in range(20):
			await process_frame
		tb = ui.find_child("TeamBuilder", true, false)
		var note := ui.find_child("BuilderHint", true, false) as Label
		var slot := ui.find_child("ListSlot", true, false) as Control
		_check(why_s == "" and not tb.is_raised() and note != null and note.text.contains(" comes in")
				and absf(note.global_position.y - row_y) < 1.5 and slot.get_global_rect().grow(0.5).encloses(note.get_global_rect()),
				"%s: after a swap his note rests in the filter row's place (%s, %s)" % [tag, why_s, note.text if note != null else "none"])
		_check(note != null and note.get_theme_color("font_color").is_equal_approx(load("res://scripts/ui/UiKit.gd").GOOD), "%s: the note in green" % tag)
		pitch = ui.find_child("Pitch", true, false)
		_check(pitch.get_global_rect().is_equal_approx(oval_at), "%s: the oval does not move with the note up" % tag)
		var why_n: String = await Tap.tap(ui.find_child("Spot_RUCK", true, false))
		await _settle()
		why_n += await Tap.tap(ui.find_child("PickedCancel", true, false))
		for i in range(20):
			await process_frame
		row = ui.find_child("BuilderControls", true, false)
		_check(why_n == "" and row != null and absf((row.get_child(0) as Control).global_position.y - row_y) < 1.5,
				"%s: the next tap on a player brings the filter row back (%s)" % [tag, why_n])
		ui.queue_free()
		await _settle()


## Gap between two controls' boxes across the page, 0 when they overlap in x.
func _gap_x(a: Control, b: Control) -> float:
	var ra := a.get_global_rect()
	var rb := b.get_global_rect()
	return maxf(0.0, maxf(rb.position.x - ra.end.x, ra.position.x - rb.end.x))


func _gap_y(a: Control, b: Control) -> float:
	var ra := a.get_global_rect()
	var rb := b.get_global_rect()
	return maxf(0.0, maxf(rb.position.y - ra.end.y, ra.position.y - rb.end.y))


## True when the scroller shows no bar and its page fits inside it.
func _no_scroll(sc: ScrollContainer) -> bool:
	if sc == null:
		return false
	var page: Control = null
	for c in sc.get_children():
		if c is Control and not (c is ScrollBar):
			page = c
	return not sc.get_v_scroll_bar().visible and page != null and page.get_combined_minimum_size().y <= sc.size.y + 0.5


func _synergy_words() -> String:
	var on: PackedStringArray = []
	for r in Traits.progress(_state.my_squad().ground):
		if bool(r["active"]):
			on.append(Traits.with_effect(str(r["key"])))
	return "Your side has: " + ", ".join(on) + "." if not on.is_empty() else "No synergies in this side."


## Team selection without scrolling (director, 2026-10-13): a phone has "The
## side" and "This week" a tap apart, a PC shows both; nothing scrolls for a
## normal side; every control sits beside the line it belongs to.
func _test_selection_pages_tests() -> void:
	var db = root.get_node("GameDB")
	for club in ["FRE", "WBD"]:
		_state.reset()
		_state.start_season(club, db.club_list(club))
		_state.set_selection({})
		var tag := "%s phone" % club
		# --- phone 390x844 ---
		root.size = Vector2i(390, 844)
		var ui := await _open(false)
		# The week has its own step between Play match and the setup (the match
		# preview, director 2026-11-07): no link to it here.
		_check(ui.find_child("SelectionPage_side", true, false) == null and ui.find_child("SelectionPage_week", true, false) == null
				and ui.find_child("SidePage", true, false) != null and ui.find_child("WeekPage", true, false) == null
				and ui.find_child("WeekRow", true, false) == null,
				"Phone: one page, the side; the week is the match preview's, no link to it here (%s)" % tag)
		_check(_no_scroll(ui.find_child("SelectionScroll", true, false)),
				"Phone: the page does not scroll for a 23-man side (%s)" % tag)
		_check(ui.find_child("NotSelectedScroll", true, false) != null,
				"Phone: the not-picked list scrolls inside its own area (%s)" % tag)
		_check(ui.find_children("Spot_*", "Button", true, false).size() == 18
				and ui.find_children("BenchSpot_*", "Button", true, false).size() == 5,
				"Phone: the 18 and the bench are all on the page (%s)" % tag)
		var phone_hint: Label = ui.find_child("BuilderHint", true, false)
		_check(phone_hint != null and phone_hint.text.contains("Tap two of our players to swap them. Or drag one onto the other.")
				and not phone_hint.text.contains("Click"), "Phone: the help line says Tap, not Click (%s)" % tag)
		var inter := ui.find_child("InterchangeRow", true, false)
		var save: Button = ui.find_child("SaveBest23", true, false)
		_check(inter != null and save != null and _gap_x(inter.get_child(0), save) < 48.0 and save.size.y >= 44,
				"Phone: Save as my Best 23 sits beside the interchange it saves (%s)" % tag)
		var list_h := (ui.find_child("NotSelectedScroll", true, false) as Control).size.y
		var rest_slot: Control = ui.find_child("ListSlot", true, false)
		var rest_row: Control = ui.find_child("BuilderControls", true, false)
		_check(rest_slot != null and rest_row != null and rest_row.get_child_count() > 0
				and rest_slot.get_global_rect().grow(0.5).encloses((rest_row.get_child(0) as Control).get_global_rect()),
				"Phone: at rest the list shows its filter buttons (%s)" % tag)
		# The list pulls up over the bottom half of the oval (director, 2026-11-11).
		var tb_p: Node = ui.find_child("TeamBuilder", true, false)
		var pull: Control = ui.find_child("ListPull", true, false)
		var sheet_p: Control = ui.find_child("ListSheet", true, false)
		var pitch_p: Control = ui.find_child("Pitch", true, false)
		_check(pull != null and (await Tap.tap(pull)) == "", "Phone: the list's top edge takes a tap (%s)" % tag)
		await Tap.steady(sheet_p)
		var up_h := (ui.find_child("NotSelectedScroll", true, false) as Control).size.y
		var mid_y := pitch_p.global_position.y + pitch_p.size.y * 0.5
		_check(tb_p.is_raised() and absf(sheet_p.global_position.y - mid_y) < 2.0 and up_h >= list_h + 180.0,
				"Phone: a tap on the top edge raises the list to the middle of the oval (%d px of list, sheet at %d, middle %d) (%s)" % [int(up_h), int(sheet_p.global_position.y), int(mid_y), tag])
		_check(_no_scroll(ui.find_child("SelectionScroll", true, false)), "Phone: the page still does not scroll with the list raised (%s)" % tag)
		await Tap.tap_at(pitch_p, Vector2(6, 6))
		await Tap.steady(sheet_p)
		_check(not tb_p.is_raised() and is_equal_approx((ui.find_child("NotSelectedScroll", true, false) as Control).size.y, list_h),
				"Phone: a tap on the oval drops the list back (%s)" % tag)
		tb_p.set_raised(true, false)
		_check((await Tap.tap(ui.find_child("Spot_FF", true, false))) == "" and not tb_p.is_raised() and tb_p.picked() != "",
				"Phone: tapping a player above a raised list picks him and drops the list (%s)" % tag)
		await Tap.tap(ui.find_child("PickedCancel", true, false))
		# A real tap swaps two players.
		var side0: Dictionary = _state.current_side()
		var centre := str(side0["MID"][0])
		var wing := str(side0["WING"][0])
		var why1: String = await Tap.tap(ui.find_child("Spot_C", true, false))
		await _settle()
		var why2: String = await Tap.tap(ui.find_child("Spot_WL", true, false))
		await _settle()
		_check(why1 == "" and why2 == "" and str(_state.my_selection()["MID"][0]) == wing
				and str(_state.my_selection()["WING"][0]) == centre,
				"Phone: two real taps swap a centre and a wing (%s, %s)" % [why1, why2])
		_check(ui.find_child("BuilderHint", true, false) != null
				and str(ui.find_child("BuilderHint", true, false).text).contains("swap"),
				"Phone: the swap is said under the interchange (%s)" % tag)
		ui.queue_free()
		await _settle()
		# The match preview carries the swap: the week as the side stands now.
		ui = load("res://scenes/MatchPreviewScene.tscn").instantiate()
		root.add_child(ui)
		await _settle()
		var sl: RichTextLabel = ui.find_child("SynergyLine", true, false)
		_check(ui.find_child("WeekPage", true, false) != null and sl != null and sl.get_parsed_text() == _synergy_words(),
				"Phone: the preview's synergies follow the swap (%s)" % tag)
		var rules: Button = ui.find_child("SynergyRules", true, false)
		_check(sl != null and rules != null and _gap_x(sl, rules) < 48.0 and _gap_y(sl, rules) < 24.0
				and rules.get_global_rect().end.y <= sl.get_global_rect().position.y + 0.5,
				"Phone: Synergies heads its own lines (%s)" % tag)
		var rep: Button = ui.find_child("AssistantReport", true, false)
		var cont: Button = ui.find_child("PreviewContinue", true, false)
		_check(rep != null and rep.size.y >= 48.0 and rules != null and rules.size.y >= 48.0
				and cont != null and cont.size.y >= 56.0,
				"Phone: the report and Synergies are 48 tall or more, Continue 56 (%s)" % tag)
		var sc: ScrollContainer = ui.find_child("PreviewScroll", true, false)
		if sc != null and rules != null:
			sc.ensure_control_visible(rules)
			await _settle()
		var why3: String = await Tap.tap(rules)
		await _settle()
		_check(why3 == "" and ui.find_child("SynergyGuide", true, false) != null,
				"Phone: a real tap on Synergies opens the rules over the preview (%s %s)" % [tag, why3])
		var back_ok: bool = ui.call("handle_back") == true
		await _settle()
		_check(back_ok and ui.find_child("SynergyGuide", true, false) == null and ui.call("handle_back") == false,
				"Phone: Back closes the rules, then leaves the preview (%s)" % tag)
		ui.queue_free()
		await _settle()
		# --- PC: both in view, no toggle, no scroll ---
		for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
			var ptag := "%s %dx%d" % [club, size.x, size.y]
			root.size = size
			_state.set_selection({})
			ui = await _open(false)
			_check(ui.find_child("SidePage", true, false) != null and ui.find_child("WeekPage", true, false) != null
					and ui.find_child("SelectionPage_side", true, false) == null,
					"PC: the side and the week are both in view, no toggle (%s)" % ptag)
			_check(_no_scroll(ui.find_child("SelectionScroll", true, false)) and _no_scroll(ui.find_child("WeekScroll", true, false)),
					"PC: neither column scrolls (%s)" % ptag)
			var pc_hint: Label = ui.find_child("BuilderHint", true, false)
			_check(pc_hint != null and pc_hint.text.contains("Click two of our players"), "PC: the help line says Click (%s)" % ptag)
			var week_w := (ui.find_child("WeekColumn", true, false) as Control).size.x
			_check(week_w >= 460.0 and week_w <= 600.5, "PC: the right column keeps a readable width, %d wide (%s)" % [int(week_w), ptag])
			var sl2: RichTextLabel = ui.find_child("SynergyLine", true, false)
			var rules2: Button = ui.find_child("SynergyRules", true, false)
			var rep2: Button = ui.find_child("AssistantReport", true, false)
			var head2: Control = ui.find_child("WeekHeading", true, false)
			_check(_gap_x(sl2, rules2) < 48.0 and _gap_y(sl2, rules2) < 24.0
					and rules2.get_global_rect().end.y <= sl2.get_global_rect().position.y + 0.5
					and head2 == null and rep2 == null and ui.find_child("HeadToHead", true, false) == null,
					"PC: Synergies heads its own lines; the report and the match-up are the preview's (%s)" % ptag)
			var inter2 := ui.find_child("InterchangeRow", true, false)
			_check(_gap_x(inter2.get_child(0), ui.find_child("SaveBest23", true, false)) < 48.0,
					"PC: Save as my Best 23 is beside the interchange (%s)" % ptag)
			_check(ui.find_child("BenchHost", true, false) == null
					and ui.find_child("BuilderField", true, false).is_ancestor_of(inter2),
					"PC: from 1280 wide the interchange stays under the ground (%s)" % ptag)
			# A real swap on the left updates the right at once.
			var sline_before := ui.find_child("SynergyLine", true, false).get_instance_id()
			var s0: Dictionary = _state.current_side()
			var c0 := str(s0["MID"][0])
			var w0 := str(s0["WING"][0])
			var ta: String = await Tap.tap(ui.find_child("Spot_C", true, false))
			await _settle()
			var tb: String = await Tap.tap(ui.find_child("Spot_WL", true, false))
			await _settle()
			_check(ta == "" and tb == "" and str(_state.my_selection()["MID"][0]) == w0
					and str(_state.my_selection()["WING"][0]) == c0
					and ui.find_child("SynergyLine", true, false).get_instance_id() != sline_before
					and (ui.find_child("SynergyLine", true, false) as RichTextLabel).get_parsed_text() == _synergy_words(),
					"PC: a real swap rebuilds the synergies and match facts at once (%s)" % ptag)
			var why4: String = await Tap.tap(ui.find_child("SynergyRules", true, false))
			await _settle()
			_check(why4 == "" and ui.find_child("SynergyGuide", true, false) != null, "PC: a real tap opens Synergies (%s)" % ptag)
			ui.call("handle_back")
			await _settle()
			_check(ui.call("handle_back") == false, "PC: Back leaves selection (%s)" % ptag)
			_check(ui.find_child("ChangeMatchup", true, false) == null and ui.find_child("ChangePlan", true, false) == null,
					"PC: no match-up or game plan control is left on selection (%s)" % ptag)
			# The players not picked fill the right column: two across, a real tap picks one.
			var col2: Control = ui.find_child("NotPickedColumn", true, false)
			var lsc: Control = ui.find_child("NotSelectedScroll", true, false)
			var grid2: GridContainer = ui.find_child("NotSelected", true, false)
			_check(col2 != null and lsc != null and col2.is_ancestor_of(lsc) and grid2 != null and grid2.columns == 2
					and lsc.size.y >= size.y * 0.5,
					"PC: the players not picked take the right column, two across, %d tall (%s)" % [int(lsc.size.y) if lsc != null else 0, ptag])
			# One line a man (Batch 5, the director's board): the old card's extras stay in his tooltip and profile.
			_check(grid2.get_child_count() > 0 and (grid2.get_child(0) as Control).size.y <= 30.0,
					"PC: a player not picked is a one-line row (%s, %d tall)" % [ptag, int((grid2.get_child(0) as Control).size.y) if grid2.get_child_count() > 0 else 0])
			var tl: String = await Tap.tap(grid2.get_child(0))
			await _settle()
			_check(tl == "" and ui.find_child("PickedBar", true, false) != null,
					"PC: a real tap on a player not picked picks him up (%s %s)" % [ptag, tl])
			ui.queue_free()
			await _settle()
		# The smallest PC window (960x540, 3.C.41): the week column gives way,
		# so Auto-pick and the players not picked stay on the screen.
		root.size = Vector2i(960, 540)
		_state.set_selection({})
		ui = await _open(false)
		var edge := ui.get_viewport().get_visible_rect().size.x
		var past: Array = []
		for c in ui.find_children("*", "Control", true, false):
			if (c as Control).is_visible_in_tree() and (c as Control).get_global_rect().end.x > edge + 0.5:
				past.append(str(c.name))
		_check(ui.find_child("WeekColumn", true, false) != null and past.is_empty(),
				"PC 960x540: nothing runs past the right edge (%s, %d past: %s)" % [club, past.size(), str(past.slice(0, 5))])
		# Ground across (director, 2026-11-25): the oval takes the full height on
		# the left, the interchange heads the right-hand column, and no two of the
		# 18 on the ground cover each other.
		var bhost: Control = ui.find_child("BenchHost", true, false)
		var wcol: Control = ui.find_child("WeekColumn", true, false)
		var irow9: Control = ui.find_child("InterchangeRow", true, false)
		var bench9: Control = ui.find_child("Bench", true, false)
		_check(bhost != null and wcol != null and wcol.is_ancestor_of(bhost) and irow9 != null and bhost.is_ancestor_of(irow9)
				and bench9 != null and bhost.is_ancestor_of(bench9),
				"PC 960x540: the interchange heads the right-hand column (%s)" % club)
		var bottom := ui.get_viewport().get_visible_rect().size.y
		var low: Array = []
		for n in [ui.find_child("BuilderField", true, false), irow9, bench9]:
			if n == null or (n as Control).get_global_rect().end.y > bottom + 0.5:
				low.append(str(n.name) if n != null else "missing")
		_check(low.is_empty() and _no_scroll(ui.find_child("SelectionScroll", true, false)),
				"PC 960x540: the ground and the interchange are all on the screen, no scroll (%s: %s)" % [club, str(low)])
		var spots9 := ui.find_children("Spot_*", "Button", true, false)
		var hits: Array = []
		for i in range(spots9.size()):
			for j in range(i + 1, spots9.size()):
				var ra: Rect2 = (spots9[i] as Control).get_global_rect().grow(-0.5)
				if ra.intersects((spots9[j] as Control).get_global_rect().grow(-0.5)):
					hits.append("%s/%s" % [spots9[i].name, spots9[j].name])
		_check(spots9.size() == 18 and hits.is_empty(),
				"PC 960x540: no two of the 18 on the ground cover each other (%s, %d on the ground, %s)" % [club, spots9.size(), str(hits)])
		# ...and a finger reaches them there: Auto-pick opens its menu, a player
		# not picked is picked up (both sat past the edge before 2026-11-25).
		var ap: MenuButton = ui.find_child("AutoPick", true, false)
		var tap_ap: String = await Tap.tap(ap)
		await _settle()
		_check(tap_ap == "" and ap != null and ap.get_popup().visible,
				"PC 960x540: a real tap on Auto-pick opens its menu (%s: %s)" % [club, tap_ap])
		if ap != null:
			ap.get_popup().hide()
			await _settle()
		# Our side | Not picked (Batch 5, the director's board): the players not
		# picked have a stage of their own, and Back from it goes to the oval.
		var field9: Control = ui.find_child("BuilderField", true, false)
		var rest9: Control = ui.find_child("NotPickedStage", true, false)
		var tap_rest: String = await Tap.tap(ui.find_child("SelectionStages_rest", true, false))
		await _settle()
		_check(tap_rest == "" and rest9 != null and rest9.is_visible_in_tree() and not field9.is_visible_in_tree(),
				"PC 960x540: a real click on Not picked shows the players not picked on a stage of their own (%s: %s)" % [club, tap_rest])
		_check(ui.call("handle_back") == true and field9.is_visible_in_tree() and not rest9.is_visible_in_tree(),
				"PC 960x540: Back from the players not picked goes to the oval (%s)" % club)
		tap_rest = await Tap.tap(ui.find_child("SelectionStages_rest", true, false))
		await _settle()
		# ...and a real click on one takes him back to the oval, held, his line under the switch.
		var grid9: GridContainer = ui.find_child("NotSelected", true, false)
		var tap_np: String = "no player not picked"
		if tap_rest != "":
			tap_np = "Not picked: " + tap_rest
		elif grid9 != null and grid9.get_child_count() > 0:
			tap_np = await Tap.tap(grid9.get_child(0))
		await _settle()
		var bar9: Control = ui.find_child("PickedBar", true, false)
		var note9: Control = ui.find_child("StageNote", true, false)
		_check(tap_np == "" and bar9 != null and note9 != null and note9.is_ancestor_of(bar9) and bar9.is_visible_in_tree()
				and field9.is_visible_in_tree() and str(ui.get("_stage")) == "side",
				"PC 960x540: a real click on a player not picked takes him back to the oval, held (%s: %s)" % [club, tap_np])
		ui.queue_free()
		await _settle()
	root.size = Vector2i(420, 860)
	_state.set_selection({})


## A tap on the side changes only the cards it touched (bug bash 2026-11-25,
## M-2: every tap built the whole builder again and froze it 250-565 ms). Picking
## and putting a man down redraw his card alone, in its place, and the oval is not
## laid out again; a swap redraws the two cards it moved.
func _test_spot_taps_change_one_card() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	_state.set_selection({})
	var ui := await _open()
	var tb := ui.find_child("TeamBuilder", true, false)
	_check(tb != null, "The selection screen has its side builder")
	if tb == null:
		ui.queue_free()
		return
	var before := _spot_cards(ui)
	_check(before.size() == 23, "The side's 23 cards are on screen (%d)" % before.size())
	var tb_script: Script = tb.get_script()
	var laid: int = tb_script.get("layouts")
	_check(laid > 0, "The oval was laid out when the screen opened (%d)" % laid)
	# Pick the centre.
	_check((await Tap.tap(ui.find_child("Spot_C", true, false))) == "", "The centre's card takes a tap")
	await _settle()
	_check(tb.picked() != "", "The tap picks the centre")
	var after := _spot_cards(ui)
	_check(_changed(before, after) == ["Spot_C"],
			"Picking the centre redraws his card alone (%s)" % str(_changed(before, after)))
	_check(_moved(before, after).is_empty(), "No card moves when the centre is picked (%s)" % str(_moved(before, after)))
	_check(int(tb_script.get("layouts")) == laid, "The oval is not laid out again for a pick")
	# Put him down again.
	before = after
	_check((await Tap.tap(ui.find_child("Spot_C", true, false))) == "", "The picked card takes a second tap")
	await _settle()
	_check(tb.picked() == "", "A second tap puts the centre down")
	after = _spot_cards(ui)
	_check(_changed(before, after) == ["Spot_C"],
			"Putting him down redraws his card alone (%s)" % str(_changed(before, after)))
	_check(_moved(before, after).is_empty(), "No card moves when he is put down (%s)" % str(_moved(before, after)))
	_check(int(tb_script.get("layouts")) == laid, "The oval is not laid out again when he is put down")
	# Swap the centre and a wing: their two cards, nothing else.
	before = after
	await Tap.tap(ui.find_child("Spot_C", true, false))
	await _settle()
	_check((await Tap.tap(ui.find_child("Spot_WL", true, false))) == "", "The wing's card takes a tap")
	await _settle()
	after = _spot_cards(ui)
	var swapped := _changed(before, after)
	swapped.sort()
	_check(swapped == ["Spot_C", "Spot_WL"], "A swap redraws the two cards it moved (%s)" % str(swapped))
	ui.queue_free()
	await _settle()
	_state.set_selection({})


## Every card on the oval and the bench: name -> [instance id, position].
func _spot_cards(ui: Node) -> Dictionary:
	var out := {}
	for pat in ["Spot_*", "BenchSpot_*"]:
		for c in ui.find_children(pat, "Button", true, false):
			if (c as Control).is_visible_in_tree():
				out[str(c.name)] = [c.get_instance_id(), (c as Control).position]
	return out


func _changed(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k in a:
		if not b.has(k) or b[k][0] != a[k][0]:
			out.append(k)
	return out


func _moved(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k in a:
		if b.has(k) and not (b[k][1] as Vector2).is_equal_approx(a[k][1]):
			out.append(k)
	return out


## A coach who skips the match: the plan he last used (set in the pre-bounce
## menu) is the plan the sim plays; the match-ups are always the sim's own
## (key match-ups cut, director 2026-11-07).
func _test_skip_match_tests() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("FRE", db.club_list("FRE"))
	_state.set_club_plan("contest")
	_check(_state.season.plans.get("FRE", "") == "contest", "The standing plan reaches the sim")
	var out: String = _state.advance()
	_check(out != "none" and _state.club_plan == "contest" and _state.season.plans.get("FRE", "") == "contest",
			"Skipping the match plays the round and keeps the plan he last used")


## My list on a phone: one line per player, a profile a tap away, Back closes it.
## (A PC's list is one screen of compact rows: _test_list_pc.)
func _list_tests() -> void:
	var was := root.size
	root.size = Vector2i(420, 860)
	var ls: Control = load("res://scenes/ListScene.tscn").instantiate()
	root.add_child(ls)
	await _settle()
	for b in ls.find_children("*", "Button", true, false):
		if b.text == "Full list":
			b.emit_signal("pressed")
	await _settle()
	var rows := ls.find_children("Row_*", "Button", true, false)
	_check(rows.size() == _state.my_list.size(), "Every listed player has a row (%d)" % rows.size())
	var ids := ls.find_children("RowIdentity", "Label", true, false)
	_check(not ids.is_empty() and not str(ids[0].text).contains("XP"), "Rows say who a player is, not his XP")
	var tall := true
	for r in rows:
		if r.is_visible_in_tree() and r.size.y < 44:
			tall = false
	_check(tall, "Each row is a thumb-sized tap")
	var list_rows := ls.find_child("ListRows", true, false)
	_check(list_rows != null and list_rows.find_children("*", "GridContainer", true, false).is_empty(),
			"No attribute grids on the list itself")
	if not rows.is_empty():
		rows[0].emit_signal("pressed")
		await _settle()
		var prof: Node = ls.find_child("PlayerProfile", true, false)
		_check(prof != null and prof.find_child("ProfileAttributes", true, false) != null
				and prof.find_child("ProfileDevelopment", true, false) != null,
				"A tap opens the profile, attributes and development included")
		_check(prof != null and prof.find_child("ProfileLeadership", true, false) != null
				and prof.find_child("ProfileLeadershipNote", true, false) != null,
				"The profile shows Leadership beside his other ratings, with what it comes from")
		var groups: Node = prof.find_child("ProfileAttributes", true, false) if prof != null else null
		var group_rows := 0
		if groups != null:
			for g in groups.find_children("AttrGrid_*", "GridContainer", false, false):
				group_rows += g.get_child_count()
		_check(groups != null and groups.find_children("AttrGroup_*", "Label", false, false).size() == 4
				and group_rows == Attributes.CARD_ROWS.size() + 1,
				"The profile lists every rating in four groups under their headings, Leadership last (%d rows)" % group_rows)
		_check(ls.call("handle_back") == true, "Back is handled on the profile")
		await _settle()
		_check(ls.find_child("PlayerProfile", true, false) == null, "Back closes the profile")
	ls.queue_free()
	await _settle()
	root.size = was


## My list on a PC (the director's pick B, 2026-11-26, row 171): two stages.
## Best 23: the oval beside how we stack up, captaincy and scouting; the oval
## names its players at 1280x720 and shows numbers only at 960x540. Full list:
## every player ranked best first, down then across, with his OVR and POT.
## Neither scrolls. A row shows what keeps him out, else who he is: his marks
## (untouchable, chemistry, past concussions) are on his profile only (the
## director's pick B, 2026-11-26).
func _test_list_pc() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	var n: int = _state.my_list.size()
	_check(n > 23, "Collingwood has more men than a Best 23 to show (%d)" % n)
	# His marks are on his profile only (director's pick, 2026-11-26): one man carries all three.
	var CF = load("res://scripts/sim/CareerFacts.gd")
	var TF = load("res://scripts/sim/TeamFamiliarity.gd")
	var marked: Dictionary = _state.my_list[0]
	var mid := str(marked["id"])
	_state.set_untouchable(mid, true)
	TF.arrive_club(marked)
	for k in range(3):
		CF.add(_state.career_facts, mid, CF.row(int(_state.season_year), "R%d" % (k + 1), "injury", _state.my_club, "", "concussion"))
	_check(_state.is_untouchable(mid) and str(TF.tag(marked)) != "" and _state.concussions_in_window(marked) >= 3,
			"One man is untouchable, new to the club and has three concussions this season")
	for sz in [Vector2i(1280, 720), Vector2i(960, 540)]:
		var tag := "%dx%d" % [sz.x, sz.y]
		root.size = sz
		var ls: Control = load("res://scenes/ListScene.tscn").instantiate()
		root.add_child(ls)
		await _settle()
		var full: Button = ls.find_child("Stage_full", true, false)
		var oval: Control = ls.find_child("Best22Oval", true, false)
		var facts: Control = ls.find_child("ListFacts", true, false)
		_check(ls.find_child("Stage_best", true, false) != null and full != null and oval != null and facts != null
				and facts.find_child("LineStanding", true, false) != null
				and facts.find_child("CaptaincyOpen", true, false) != null
				and facts.find_child("ScoutingOpen", true, false) != null,
				"PC %s: My list opens on Best 23, the oval beside how we stack up, captaincy and scouting" % tag)
		_check(oval != null and bool(oval.get("names_shown")) == (sz.y >= 640),
				"PC %s: the oval %s" % [tag, "names its players" if sz.y >= 640 else "shows numbers only"])
		var f1 := _pc_fits(ls)
		_check(f1 == "", "PC %s: Best 23 fits the window, nothing scrolls (%s)" % [tag, f1])
		var why: String = await Tap.tap(full) if full != null else "no Full list"
		await _settle()
		var cols: Control = ls.find_child("FullColumns", true, false)
		var rows: Array = []
		if cols != null:
			for c in cols.get_children():
				rows.append_array(c.find_children("Row_*", "Button", true, false))
		_check(why == "" and cols != null and cols.get_child_count() == 3 and rows.size() == n,
				"PC %s: a finger on Full list shows every player in three columns (%d of %d, %s)" % [tag, rows.size(), n, why])
		# Best first, down the first column, then the next: the OVRs never rise.
		var ovrs: Array = []
		var both := 0
		for r in rows:
			var ov: Label = r.find_child("RowOvr", true, false)
			var pot: Label = r.find_child("RowPot", true, false)
			if ov != null and pot != null and ov.text.is_valid_int() and pot.text.is_valid_int():
				both += 1
				ovrs.append(int(ov.text))
		var ranked := true
		for i in range(1, ovrs.size()):
			if ovrs[i] > ovrs[i - 1]:
				ranked = false
		_check(both == n and ranked,
				"PC %s: each row shows his OVR and POT, ranked best first down then across (%d of %d)" % [tag, both, n])
		var marks := 0
		for r in rows:
			for mark in ["RowUntouchable", "RowFamiliarity", "RowConcussions"]:
				if r.find_child(mark, true, false) != null:
					marks += 1
		var his: Button = ls.find_child("Row_" + mid, true, false)
		_check(his != null and marks == 0 and his.find_child("RowIdentity", true, false) != null,
				"PC %s: the marked man's row shows who he is, and no row carries a mark (%d found)" % [tag, marks])
		var f2 := _pc_fits(ls)
		_check(f2 == "", "PC %s: the Full list fits the window, nothing scrolls (%s)" % [tag, f2])
		var last: Button = rows[rows.size() - 1] if not rows.is_empty() else null
		var why_r: String = await Tap.tap(last) if last != null else "no rows"
		await _settle()
		_check(why_r == "" and ls.find_child("PlayerProfile", true, false) != null,
				"PC %s: a finger on the last man in the list opens his profile (%s)" % [tag, why_r])
		ls.call("_close_profile")
		await _settle()
		var why_m: String = await Tap.tap(his) if his != null else "no row"
		await _settle()
		var prof: Node = ls.find_child("PlayerProfile", true, false)
		var mark_btn: Button = prof.find_child("Untouchable", true, false) if prof != null else null
		_check(why_m == "" and mark_btn != null and mark_btn.text == "Remove untouchable mark"
				and prof.find_child("ProfileFamiliarity", true, false) != null
				and prof.find_child("ProfileConcussions", true, false) != null,
				"PC %s: a finger on his name opens his profile with his marks: untouchable, chemistry, concussions (%s)" % [tag, why_m])
		ls.queue_free()
		await _settle()
	# A phone keeps its Shape | Full list tabs.
	root.size = Vector2i(390, 844)
	var ph: Control = load("res://scenes/ListScene.tscn").instantiate()
	root.add_child(ph)
	await _settle()
	_check(ph.find_child("ListStages", true, false) == null and ph.find_child("ListTabShape", true, false) != null
			and ph.find_child("ListTabFull", true, false) != null,
			"A phone's My list keeps its Shape and Full list tabs")
	ph.queue_free()
	await _settle()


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


## Selection: a tap on a player opens his profile over the list, and closing
## it leaves the side, the mode and your place in the list as they were.
func _selection_profile_tests() -> void:
	_state.set_selection(_state.current_side())
	var before: Dictionary = _state.my_selection().duplicate(true)
	var ui := await _open()
	var sc: ScrollContainer = ui.find_child("SelectionScroll", true, false)
	var card: Button = ui.find_child("Spot_C", true, false)
	card.emit_signal("pressed")
	await _settle()
	var prof_btn: Button = ui.find_child("PickedProfile", true, false)
	_check(prof_btn != null and prof_btn.size.y >= 44, "A picked player's profile is a thumb-sized tap away")
	if prof_btn != null:
		prof_btn.emit_signal("pressed")
		await _settle()
		var prof: Node = ui.find_child("PlayerProfile", true, false)
		_check(prof != null and prof.find_child("ProfileAttributes", true, false) != null,
				"The tap opens his profile over Selection")
		_check(ui.call("handle_back") == true, "Back is handled on the profile")
		await _settle()
		_check(ui.find_child("PlayerProfile", true, false) == null and _state.my_selection() == before
				and is_instance_valid(sc), "Back returns to Selection as it was: same side")
	# On a small phone every spot sits on the field and no two overlap.
	root.size = Vector2i(360, 740)
	await _settle()
	await _settle()
	var cards := ui.find_children("Spot_*", "Button", true, false)
	var pitch: Control = ui.find_child("Pitch", true, false)
	var clash := ""
	for x in range(cards.size()):
		var rx: Rect2 = cards[x].get_global_rect()
		if pitch != null and not pitch.get_global_rect().grow(1.0).encloses(rx):
			clash = "%s off the field" % cards[x].name
		for y in range(x + 1, cards.size()):
			if rx.grow(-1.0).intersects(cards[y].get_global_rect().grow(-1.0)):
				clash = "%s on %s" % [cards[x].name, cards[y].name]
	_check(clash == "", "At 360 wide every spot is on the field, none on another (%s)" % clash)
	root.size = Vector2i(420, 860)
	ui.queue_free()
	await _settle()
	_state.set_selection({})


## The team sheet: after a match, a player who is injured is out, and the
## player who comes in is named in for him.
func _test_team_changes_tests() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.autosave_enabled = false
	_state.start_season("COL", db.club_list("COL"))
	var before := await _open()
	_check(before.find_child("TeamChanges", true, false) == null, "No team changes before the first match")
	before.queue_free()
	_state.advance()
	_check(not _state.last_side.is_empty(), "Your last match's side is remembered (%d)" % _state.last_side.size())
	var hurt: Dictionary = _state.list_player(str(_state.last_side[0]))
	hurt["injury_weeks"] = 2
	var ch: Dictionary = _state.week_changes()
	var out_ok := false
	for o in ch["outs"]:
		if str(o["id"]) == str(hurt["id"]) and str(o["why"]) == "injured, 2 wks":
			out_ok = true
	_check(out_ok, "An injured player is out, with how long (%s)" % str(ch["outs"]))
	var for_ok := false
	for i in ch["ins"]:
		if str(i["for"]) == str(hurt["id"]):
			for_ok = true
	_check(for_ok, "Someone comes in for him (%s)" % str(ch["ins"]))
	var ui := await _open()
	var line: Control = ui.find_child("TeamChanges", true, false)
	var name: String = db.player_display_name(hurt)
	_check(line != null and _plain(line).contains("Outs: ") and _plain(line).contains(name)
			and _plain(line).contains("for " + name), "Selection reads the team sheet (%s)" % (_plain(line) if line else "-"))
	var said := 0
	for l in ui.find_children("*", "Control", true, false):
		if not (l is Label or l is RichTextLabel):
			continue
		if _plain(l).contains(name) and _plain(l).contains("injur"):
			said += 1
	_check(said == 1, "His injury is said once, on the team sheet (%d)" % said)
	ui.queue_free()
	var kid := {"id": "KID", "career": {"games": 0, "goals": 0, "stints": [], "through": 2026, "unknown": []}}
	_check(_state.games_note(kid) == "debut", "A player yet to play a senior game is on debut")
	await _settle()


## Selection: a player with few senior games can be backed from his profile;
## the screen then says what was promised, and the profile says so too. A
## player with a long record is not offered it.
func _test_backing_ui_tests() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(420, 860)
	var kid: Dictionary = {}
	var best: Dictionary = {}
	for p in _state.my_list:
		if str(p["role"]) != "RUCK" and (kid.is_empty() or int(Ovr.of(p)) < int(Ovr.of(kid))):
			kid = p
		if best.is_empty() or int(Ovr.of(p)) > int(Ovr.of(best)):
			best = p
	var through: int = _state.season_year - 1
	kid["career"] = {"games": 2, "goals": 0, "stints": [], "through": through, "unknown": []}
	best["career"] = {"games": 150, "goals": 0, "stints": [], "through": through, "unknown": []}
	var kid_id := str(kid["id"])
	root.size = Vector2i(420, 860)
	var ui := await _open(false)
	var tile: Node = _card_of(ui, str(best["id"]))
	_check(tile != null, "The best player is on the field")
	if tile != null:
		await _profile_of(ui, str(best["id"]))
		var sheet: Node = ui.find_child("PlayerProfile", true, false)
		_check(sheet != null and sheet.find_child("BackRun", true, false) == null,
				"A player with a long record is not offered a run")
		ui.call("handle_back")
		await _settle()
		# Director, 2026-11-12: "the game is asking if i wanna give a run of games
		# to a player already in the team". A picked young player is offered his
		# place kept, not a run he already has.
		var keep_career = best["career"]
		best["career"] = {"games": 2, "goals": 0, "stints": [], "through": through, "unknown": []}
		await _profile_of(ui, str(best["id"]))
		var sheet_p: Node = ui.find_child("PlayerProfile", true, false)
		var act_p: Node = sheet_p.find_child("BackRun", true, false) if sheet_p != null else null
		var detail_p: Node = sheet_p.find_child("Detail_BackRun", true, false) if sheet_p != null else null
		_check(act_p != null and str(act_p.text) == "Keep in for three games"
				and detail_p != null and not str(detail_p.text).contains("A run of"),
				"A young player already in the side is offered his place kept, not a run (%s)" % (str(act_p.text) if act_p != null else "none"))
		ui.call("handle_back")
		await _settle()
		best["career"] = keep_career
	var row: Node = _card_of(ui, kid_id)
	_check(row != null and ui.find_child("Backing_" + kid_id, true, false) == null,
			"The kid is in the list, with nothing promised yet")
	if row != null:
		await _profile_of(ui, kid_id)
		var sheet2: Node = ui.find_child("PlayerProfile", true, false)
		var act: Node = sheet2.find_child("BackRun", true, false) if sheet2 != null else null
		var detail: Node = sheet2.find_child("Detail_BackRun", true, false) if sheet2 != null else null
		_check(act != null and str(act.text) == "Back for three games" and act.size.y >= 44,
				"A player with few senior games is offered a run, as a thumb-sized outline button")
		_check(detail != null and str(detail.text).contains("breaks"),
				"The action says what it costs")
		if act != null:
			# On a small phone the action and Close both still sit on screen.
			root.size = Vector2i(360, 740)
			await _settle()
			var screen := Rect2(Vector2.ZERO, Vector2(360, 740))
			var close: Node = null
			for b in sheet2.find_children("*", "Button", true, false):
				if str(b.text) == "Close":
					close = b
			_check(close != null and screen.encloses(act.get_global_rect()) and screen.encloses(close.get_global_rect()),
					"The run and Close both sit on screen at 360 wide")
			root.size = Vector2i(420, 860)
			await _settle()
			act.emit_signal("pressed")
			await _settle()
			_check(ui.find_child("PlayerProfile", true, false) == null, "Backing him closes his profile")
			# (No direct class reference here: this runner compiles before the
			# autoloads exist, so it reads the ledger as data.)
			var ledger: Array = kid.get("backed", [])
			_check(ledger.size() == 1 and str(ledger[0]["state"]) == "active", "He is on a run")
			_check(_screen_text(ui).contains("has your word for three games"), "Selection says what changed")
			root.size = Vector2i(1280, 720)  # the week is in view beside the side
			await _settle()
			var line: Control = ui.find_child("Backing_" + kid_id, true, false)
			_check(line != null and _plain(line) == "You promised %s a run: game one of three." % db.player_display_name(kid),
					"Selection reminds you of the run (%s)" % (_plain(line) if line else "-"))
			var tile2: Node = _card_of(ui.find_child("BuilderField", true, false), kid_id)
			_check(tile2 != null, "Auto-pick now names him")
			if tile2 != null:
				await _profile_of(ui, kid_id)
				var sheet3: Node = ui.find_child("PlayerProfile", true, false)
				_check(sheet3 != null and sheet3.find_child("ProfileBacking", true, false) != null
						and sheet3.find_child("BackRun", true, false) == null,
						"His profile says what you promised and offers no second run")
				ui.call("handle_back")
				await _settle()
	ui.queue_free()
	await _settle()
	# With no next opponent (the finals), a run still on is said all the same.
	_state.season.round_index = _state.season.fixture.size()
	var fin := await _open()
	_check(fin.find_child("Backing_" + kid_id, true, false) != null, "A run still on is said in the finals too")
	fin.queue_free()
	await _settle()


## A player's card on the team builder, wherever he is (field, bench, grid).
func _card_of(ui: Node, id: String) -> Node:
	if ui == null:
		return null
	var found: Node = null
	for b in ui.find_children("*", "Button", true, false):
		if b.has_meta("id") and str(b.get_meta("id")) == id and not b.is_queued_for_deletion():
			if b.is_visible_in_tree():
				return b
			found = b
	return found


## A player's profile on the team builder: pick his card, then Profile.
func _profile_of(ui: Node, id: String) -> void:
	var card: Node = _card_of(ui, id)
	if card == null:
		return
	card.emit_signal("pressed")
	await _settle()
	var prof: Node = ui.find_child("PickedProfile", true, false)
	if prof != null:
		prof.emit_signal("pressed")
		await _settle()


## Captaincy over My list, by real taps: the way in, the rules and costs on the
## page, a pick from the list, Confirm, and the record afterwards.
func _test_captaincy_ui_tests() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.career_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(420, 860)
	var ls: Control = load("res://scenes/ListScene.tscn").instantiate()
	root.add_child(ls)
	await _settle()
	var open_btn: Button = ls.find_child("CaptaincyOpen", true, false)
	_check(open_btn != null and open_btn.size.y >= 44, "My list has a thumb-sized way into Captaincy")
	if open_btn == null:
		ls.queue_free()
		return
	var why: String = await Tap.tap(open_btn)
	await _settle()
	_check(why == "", "A tap opens Captaincy (%s)" % why)
	var sheet: Node = ls.find_child("CaptaincySheet", true, false)
	_check(sheet != null and not _screen_text(sheet).contains("only get one change a season")
			and sheet.find_child("CaptaincyHow", true, false) != null,
			"The rules sit behind one tap, not on the page")
	var how: Button = sheet.find_child("CaptaincyHow", true, false) if sheet != null else null
	why = await Tap.tap(how)
	await _settle()
	var rules: Node = ls.find_child("CaptaincyRules", true, false)
	_check(why == "" and rules != null and _screen_text(rules).contains("Overlooking a senior player")
			and _screen_text(rules).contains("only get one change a season"),
			"How captaincy works says what a pick can cost (%s)" % why)
	if rules != null:
		why = await Tap.tap(rules.find_child("RulesClose", true, false))
		await _settle()
	_check(sheet != null and sheet.find_child("CaptaincyConfirmWhy", true, false) != null
			and (sheet.find_child("CaptaincyConfirm", true, false) as Button).disabled,
			"Confirm waits until something changes, and says so")
	var slot: Button = sheet.find_child("CaptaincySlot_0", true, false) if sheet != null else null
	why = await Tap.tap(slot)
	await _settle()
	var picker: Node = ls.find_child("CaptaincyPicker", true, false)
	_check(why == "" and picker != null, "A tap on a spot opens the list to pick from (%s)" % why)
	var rows: Array = picker.find_children("Pick_*", "Button", true, false) if picker != null else []
	var shows_lead := picker != null and _screen_text(picker).contains("Leadership")
	_check(rows.size() == _state.my_list.size() and shows_lead, "Everyone on the list is there with his Leadership (%d rows)" % rows.size())
	var target: Button = null
	var current := Captaincy.ids(_state.captaincy_record("COL"), "captain")
	for r in rows:
		if current.is_empty() or str(r.name) != "Pick_" + str(current[0]):
			target = r
			break
	var picked := str(target.name).trim_prefix("Pick_") if target != null else ""
	why = await Tap.tap(target)
	await _settle()
	_check(why == "" and ls.find_child("CaptaincyPicker", true, false) == null, "A tap on a player names him to the spot (%s)" % why)
	var confirm: Button = ls.find_child("CaptaincyConfirm", true, false)
	_check(confirm != null and not confirm.disabled, "Confirm is ready once a pick changes something")
	why = await Tap.tap(confirm)
	await _settle()
	_check(why == "" and Captaincy.ids(_state.captaincy_record("COL"), "captain").has(picked),
			"Confirm names him captain (%s)" % why)
	# A second mid-season change is refused, and the page says why. Mid-season
	# is a round played (GameState.captaincy_mid_season), not a simmed week.
	_state.season.results.append([])
	_state.season.round_index = 1
	_check(_state.captaincy_mid_season(), "Round 2: the season has begun")
	_state.captaincy[ "COL" ]["changes"][str(_state.season_year)] = Captaincy.MID_SEASON_CHANGES
	ls.queue_free()
	await _settle()
	ls = load("res://scenes/ListScene.tscn").instantiate()
	root.add_child(ls)
	await _settle()
	await Tap.tap(ls.find_child("CaptaincyOpen", true, false))
	await _settle()
	await Tap.tap(ls.find_child("CaptaincySlot_0", true, false))
	await _settle()
	var other: Button = null
	for r2 in ls.find_children("Pick_*", "Button", true, false):
		if str(r2.name) != "Pick_" + picked:
			other = r2
			break
	await Tap.tap(other)
	await _settle()
	var refused: Node = ls.find_child("CaptaincyWhyNot", true, false)
	_check(refused != null and str(refused.text).contains("already taken the armband")
			and (ls.find_child("CaptaincyConfirm", true, false) as Button).disabled,
			"A second mid-season change is refused on the page, with the reason")
	ls.queue_free()
	await _settle()


## A captain's card on the hub: what each choice does sits under its button, the
## buttons are thumb-sized, and a real tap answers it.
func _test_captain_card_ui_tests() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.career_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(420, 860)
	var cap: Dictionary = {}
	var rec: Dictionary = _state.captaincy_record("COL")
	for p in _state.my_list:
		if Captaincy.role_of(rec, str(p["id"])) == "captain":
			cap = p
	_check(not cap.is_empty(), "Collingwood has a captain for the card")
	if cap.is_empty():
		return
	_state.set_setting("seen_weekly_loop_intro", true)
	var card: Dictionary = _state.story_card("captain_group_flat", cap)
	# Already opened over the hub (Later): this test is the card on the page.
	card["popped"] = true
	_state.week_events = [card]
	var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	for i in range(60):
		await process_frame
	var tall := true
	var notes := 0
	for i in range((card["options"] as Array).size()):
		var b: Button = hub.find_child("Event_%d" % i, true, false)
		if b == null or b.size.y < 47.5:
			tall = false
		if hub.find_child("EventNote_0_%d" % i, true, false) != null or hub.find_child("EventGain_0_%d" % i, true, false) != null or hub.find_child("EventCost_0_%d" % i, true, false) != null:
			notes += 1
	_check(tall, "Every choice on a captain's card is a thumb-sized tap (48 px)")
	_check(notes == (card["options"] as Array).size(), "Every choice says what it does, under its button (%d lines)" % notes)
	var rule: Control = hub.find_child("EventNote_0_2", true, false)
	_check(rule != null and _plain(rule).contains("would listen to") and not _plain(rule).to_lower().contains("settle"),
			"The choice left to the captain says what happens now, without the rule")
	var see: Button = hub.find_child("EventRule_2", true, false)
	_check(see != null and see.size.y >= 43.5, "The rule is one tap away, thumb-high")
	var tapped: String = await Tap.tap(see)
	for i in range(6):
		await process_frame
	var sheet: Control = hub.get("_rule_overlay")
	var shown: Label = hub.find_child("RuleText", true, false)
	_check(tapped == "" and sheet != null and is_instance_valid(sheet) and shown != null and shown.text.contains("Leadership"),
			"A real tap opens the rule (%s)" % tapped)
	var close_btn: Button = hub.find_child("RuleClose", true, false)
	var closed: String = await Tap.tap(close_btn)
	for i in range(6):
		await process_frame
	_check(closed == "" and hub.find_child("RuleText", true, false) == null, "A real tap on Close shuts the rule (%s)" % closed)
	await Tap.tap(see)
	for i in range(6):
		await process_frame
	var back_ok: bool = hub.call("handle_back") == true
	for i in range(4):
		await process_frame
	_check(back_ok and hub.find_child("RuleText", true, false) == null, "Android Back closes the rule")
	var ev0: Button = hub.find_child("Event_0", true, false)
	var why: String = await Tap.tap(hub.find_child("Event_0", true, false))
	for i in range(10):
		await process_frame
	_check(why == "" and bool((_state.week_events[0] as Dictionary).get("resolved", false)), "A real tap answers the card (%s)" % why)
	hub.queue_free()
	await _settle()


## Club culture under the leaders in the Captaincy panel (TODO row 100), by real
## taps: the way in is Captaincy, the words, what each strand does, the reasons;
## the old Culture sheet and its row on My list are gone.
func _test_culture_ui_tests() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.career_seed = SUITE_SEED
	_state.start_season("FRE", db.club_list("FRE"))
	root.size = Vector2i(420, 860)
	Culture.change(_state.relations, "FRE", "together", 6, "A run of four losses", _state.season_year, "Round 6")
	for i in range(3):
		Culture.change(_state.relations, "FRE", "together", 6, "Played finals", _state.season_year, "Round 24")
	var ls: Control = load("res://scenes/ListScene.tscn").instantiate()
	root.add_child(ls)
	await _settle()
	# The old sheet cannot be opened: no row on My list, no script, no caller.
	_check(ls.find_child("CultureOpen", true, false) == null and ls.find_child("CultureSheet", true, false) == null,
			"My list has no Club culture row of its own any more")
	_check(not ResourceLoader.exists("res://scripts/ui/CultureSheet.gd"), "The old Culture sheet's script is gone")
	# That nothing in scripts/ names CultureSheet is a static lint: tools/lint/boundaries.py.
	# The way in is a real tap on Captaincy; the culture sits under the leaders.
	var open_btn: Button = ls.find_child("CaptaincyOpen", true, false)
	var why: String = await Tap.tap(open_btn)
	await _settle()
	var cap: Node = ls.find_child("CaptaincySheet", true, false)
	var sheet: Node = cap.find_child("CaptaincyCulture", true, false) if cap != null else null
	_check(why == "" and sheet != null and _screen_text(sheet).contains("A tight group")
			and _screen_text(sheet).contains("Nothing stands out yet"),
			"The Captaincy panel says the strands in words, and what has nothing to say (%s)" % why)
	var spots: Control = cap.find_child("CaptaincySpots", true, false) if cap != null else null
	_check(spots != null and sheet != null
			and (sheet as Control).get_global_rect().position.y >= spots.get_global_rect().end.y - 1.0,
			"The culture sits under the captain and vice-captains")
	var title: Label = sheet.find_child("CultureTitle", true, false) if sheet != null else null
	_check(title != null and title.text == "%s culture" % db.club_short("FRE"), "The section names whose culture it is")
	var effect_of := func(id: String) -> String:
		var row: Node = sheet.find_child("Strand_" + id, true, false) if sheet != null else null
		var e: Label = row.find_child("StrandEffect", true, false) if row != null else null
		return e.text if e != null and e.is_visible_in_tree() else ""
	_check(effect_of.call("together") == "Players win a little more of the ball at stoppages and take a missed game a little better.",
			"An active band says what it does for you, in one football line (%s)" % effect_of.call("together"))
	_check(effect_of.call("standards") == "" and effect_of.call("ambition") == "",
			"A band in the middle says nothing it does not do")
	var trade: Label = sheet.find_child("CultureTradeOff", true, false) if sheet != null else null
	_check(trade != null and trade.is_visible_in_tree() and not trade.text.contains("no effect")
			and trade.text.contains("costs you"),
			"The section names what culture touches and what it costs (P-63)")
	_check(trade != null and trade.get_global_rect().position.y < sheet.find_child("Strand_standards", true, false).get_global_rect().position.y,
			"That line sits above the strands")
	_check(sheet != null and _screen_text(sheet).contains(Culture.moves_line("ambition")), "Each strand says what moves it")
	var reasons: Node = sheet.find_child("CultureReasons", true, false) if sheet != null else null
	_check(reasons != null and reasons.is_visible_in_tree() and _screen_text(reasons).contains("layed finals. Togetherness rose."),
			"Each reason is one event in football words")
	# With the culture below, the spots still take a finger's tap.
	why = await Tap.tap(cap.find_child("CaptaincySlot_0", true, false) if cap != null else null)
	await _settle()
	var picker: Node = ls.find_child("CaptaincyPicker", true, false)
	_check(why == "" and picker != null, "With the culture below, a tap on a spot still opens the picker (%s)" % why)
	if picker != null:
		why = await Tap.tap(picker.find_child("PickerBack", true, false))
		await _settle()
	# The strand emblems: the real art with each strand's name, tinted by the club,
	# never moving the words; and the section still stands without the files.
	# Loaded here, not named: the script needs the autoloads to compile.
	var sheet_script = load("res://scripts/ui/CultureSection.gd")
	var icon_px := float(sheet_script.ICON)
	var words_x := {}
	for st in Culture.STRANDS:
		var id := str(st[0])
		var path := "res://assets/ui/culture/%s.png" % id
		var row: Node = sheet.find_child("Strand_" + id, true, false) if sheet != null else null
		var icon: TextureRect = row.find_child("StrandIcon", true, false) if row != null else null
		var tex: Texture2D = icon.texture if icon != null else null
		_check(ResourceLoader.exists(path) and tex != null and tex.resource_path == path
				and tex.get_width() >= int(icon_px) * 2 and tex.get_width() == tex.get_height(),
				"The %s emblem is its own art, big enough for a sharp phone (%s)" % [id, tex.resource_path if tex != null else "missing"])
		var img: Image = tex.get_image() if tex != null else null
		_check(img != null and img.get_pixel(0, 0).a < 0.05 and _emblem_cover(img) > 0.12,
				"The %s emblem is a shape on a clear background, not a blank or a block" % id)
		var name_lbl: Control = _label_with(row, str(st[1]))
		_check(icon != null and icon.is_visible_in_tree() and icon.size.is_equal_approx(Vector2(icon_px, icon_px))
				and name_lbl != null and (name_lbl as Label).horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
				and absf(icon.get_global_rect().get_center().x - name_lbl.get_global_rect().get_center().x) < 1.0
				and absf(name_lbl.get_global_rect().position.y - icon.get_global_rect().end.y) < 8.0,
				"The %s emblem is drawn at its size, its name centred right under it" % id)
		var words: Control = row.find_child("StrandWords", true, false) if row != null else null
		words_x[id] = Rect2(words.get_global_rect().position - (sheet as Control).get_global_rect().position, words.size) if words != null else Rect2()
	var tint: Color = sheet_script.emblem_tint("FRE")
	_check(tint.s > 0.08 and tint.s < 0.5 and tint.v > 0.75, "Fremantle's emblems carry a light wash of purple (%s)" % tint.to_html(false))
	var dogs: Color = sheet_script.emblem_tint("WBD")
	var dees: Color = sheet_script.emblem_tint("MEL")
	_check(dogs.s > 0.08 and dogs.h > 0.5 and dogs.h < 0.72, "The Bulldogs' emblems carry their blue (%s)" % dogs.to_html(false))
	_check(dees.s > 0.08 and dees.h > 0.5 and dees.h < 0.72, "Melbourne's emblems carry the navy, not the red (%s)" % dees.to_html(false))
	for red in ["ESS", "SYD", "STK"]:
		var rt: Color = sheet_script.emblem_tint(red)
		_check(rt.s < 0.08, "%s's emblems stay plain, so none reads as a warning (%s)" % [red, rt.to_html(false)])
	var all_icons: Array = sheet.find_children("StrandIcon", "TextureRect", true, false) if sheet != null else []
	_check(all_icons.size() == 3 and (all_icons[0] as TextureRect).modulate.is_equal_approx(tint), "Each strand has one emblem, in the club's wash")
	ls.handle_back()
	await _settle()
	_check(ls.find_child("CaptaincySheet", true, false) == null, "Android Back closes the Captaincy panel, culture and all")
	# Without the files: no emblem, the same words in the same place.
	sheet_script.icon_dir = "res://assets/ui/no_such_folder"
	why = await Tap.tap(ls.find_child("CaptaincyOpen", true, false))
	await _settle()
	cap = ls.find_child("CaptaincySheet", true, false)
	sheet = cap.find_child("CaptaincyCulture", true, false) if cap != null else null
	_check(why == "" and sheet != null and sheet.find_child("StrandIcon", true, false) == null
			and _screen_text(sheet).contains("A tight group"), "Without the emblem files the section still says the strands (%s)" % why)
	for st in Culture.STRANDS:
		var row2: Node = sheet.find_child("Strand_" + str(st[0]), true, false) if sheet != null else null
		var words2: Control = row2.find_child("StrandWords", true, false) if row2 != null else null
		var was: Rect2 = words_x[str(st[0])]
		var at2: Vector2 = words2.get_global_rect().position - (sheet as Control).get_global_rect().position if words2 != null else Vector2.ZERO
		_check(words2 != null and is_equal_approx(at2.x, was.position.x) and is_equal_approx(words2.size.x, was.size.x),
				"The %s emblem takes no width from the strand's words" % str(st[0]))
	sheet_script.icon_dir = "res://assets/ui/culture"
	ls.handle_back()
	await _settle()
	ls.queue_free()
	await _settle()


## The share of an emblem's pixels that are drawn.
func _emblem_cover(img: Image) -> float:
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if img.get_pixel(x, y).a > 0.5:
				n += 1
	return float(n) / float((img.get_width() / 2) * (img.get_height() / 2))


func _label_with(under: Node, text: String) -> Control:
	if under == null:
		return null
	for l in under.find_children("*", "Label", true, false):
		if (l as Label).text == text:
			return l
	return null


## The match preview: the week (the match-up, line against line, and the
## assistant's report) lives there, not on Team selection (director, 2026-11-11).
func _preview() -> Control:
	var pv: Control = load("res://scenes/MatchPreviewScene.tscn").instantiate()
	root.add_child(pv)
	await _settle()
	return pv


## `pc`: open it in a PC window, where the side and the week are both in view.
func _open(pc := true) -> Control:
	if pc:
		root.size = Vector2i(1280, 720)
	var ui: Control = load("res://scenes/SelectionScene.tscn").instantiate()
	root.add_child(ui)
	await _settle()
	return ui


func _screen_text(node: Node) -> String:
	var out := ""
	for n in node.find_children("*", "Label", true, false):
		out += str(n.text) + "\n"
	return out


func _settle() -> void:
	for i in range(6):
		await process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## The week's headings are the club's readable ink on the dark page, for every
## club (the raw club colour was dark purple on dark purple), and the week
## says each fact once.

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
## The ink rule is checked directly, for every pairing the week can show (each
## club against each other club, both columns), and the week itself is built
## once, for Fremantle: its bars are that rule's colours and the opponent is
## named under Them. (A career per club, 18 resets of 3,000 players, only ever
## met one opponent each.)
func _test_week_ink_tests() -> void:
	var db = root.get_node("GameDB")
	var uk = load("res://scripts/ui/UiKit.gd")
	var bad := []
	var codes: Array = db.clubs.keys()
	_check(codes.size() >= 18, "All the clubs were checked (%d)" % codes.size())
	var pairs := 0
	for mine in codes:
		for theirs in codes:
			if mine == theirs:
				continue
			pairs += 1
			var inks: Array = uk.club_ink_pair(str(mine), str(theirs))
			for i in range(2):
				var ratio: float = uk.contrast(inks[i], uk.BG)
				if ratio < 4.5:
					bad.append("%s v %s %s %.1f" % [mine, theirs, ["mine", "theirs"][i], ratio])
	_check(pairs == codes.size() * (codes.size() - 1), "Every pairing of clubs was checked (%d)" % pairs)
	_check(bad.is_empty(), "Every club's week headings read at 4.5:1 or better on the dark page (%s)" % str(bad))
	_state.reset()
	_state.start_season("FRE", db.club_list("FRE"))
	var ui := await _preview()
	var opp := str(_state.my_next_opponent().get("code", ""))
	_check(opp != "", "Fremantle has an opponent this week")
	var h: Label = null
	for l in ui.find_children("*", "Label", true, false):
		if str(l.text) == db.club_name(opp) and h == null and ui.find_child("ClubSide_theirs", true, false).is_ancestor_of(l):
			h = l
	_check(h != null, "The opponent is named once, under Them, beside its guernsey (FRE v %s)" % opp)
	# Both columns carry the pair's readable ink as a bar: the rule checked above.
	var want: Array = uk.club_ink_pair("FRE", opp)
	var i := 0
	for side in ["ClubSide_mine", "ClubSide_theirs"]:
		var col: Node = ui.find_child(side, true, false)
		var bar: ColorRect = col.find_child("ClubBar", true, false) if col != null else null
		_check(bar != null and bar.color == want[i], "The %s column's bar is the club's readable ink (FRE v %s)" % [side, opp])
		i += 1
	_check(ui.find_child("LineStandings", true, false) == null and ui.find_child("H2H_midfield", true, false) != null,
			"The week says line against line once, not twice")
	var long_tag := false
	var sel_ui := await _open()
	for c in sel_ui.find_children("Spot_*", "Button", true, false):
		for l in c.find_children("*", "Label", true, false):
			# The position tag only: "RUCK/MID 89/94" ends in his OVR/POT, not a third position.
			var tag := str(l.text)
			var last := tag.get_slice(" ", tag.get_slice_count(" ") - 1)
			if last.replace("/", "").is_valid_int():
				tag = tag.trim_suffix(last)
			if tag.count("/") >= 2:
				long_tag = true
	_check(not long_tag, "No oval tile lists three positions")
	sel_ui.queue_free()
	await _settle()
	ui.queue_free()
	await _settle()


## The words a line shows, whether a Label or a tinted RichTextLabel carries them.
func _plain(c: Control) -> String:
	if c.has_meta("plain"):
		return str(c.get_meta("plain"))
	if c is Label:
		return (c as Label).text
	return (c as RichTextLabel).get_parsed_text() if c is RichTextLabel else ""


## The profile sheet shows the three with their ratings and the Needs work sentence.
func _test_top_attributes_on_cards() -> void:
	var tree: SceneTree = self
	tree.root.size = Vector2i(390, 844)
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree.root.add_child(host)
	var sheet_s = load("res://scripts/ui/PlayerSheet.gd")
	var profile = load("res://scripts/sim/PlayerProfile.gd")
	var p := {}
	for q in root.get_node("GameDB").players:
		if str(q.get("real_name", "")) == "Wil Dawson":
			p = q
	var sheet: Control = sheet_s.open(host, p)
	for i in range(3):
		await tree.process_frame
	var top: Array = profile.top_attributes(p)
	var shown := true
	for t in top:
		var row := sheet.find_child("TopAttr_" + str(t["key"]), true, false)
		shown = shown and row != null and row.is_visible_in_tree()
	_check(shown and sheet.find_child("TopAttributesHead", true, false) != null,
			"Wil Dawson's profile shows his top three with ratings")
	var nw := sheet.find_child("NeedsWork", true, false) as Label
	var want: String = profile.needs_work_line(p)
	_check((want == "" and nw == null) or (nw != null and nw.text == want),
			"The Needs work line is the positional sentence (%s)" % want)
	sheet.queue_free()
	await tree.process_frame
	host.queue_free()


## Row 150 (director, 2026-11-10: "Yes, add them"): the compact cards on Team
## builder, Training and Off-season show each player's top three attributes,
## at 390 px wide with nothing cut short, and a finger on them still picks him.
func _test_top_three_on_compact_cards() -> void:
	var db = root.get_node("GameDB")
	var profile = load("res://scripts/sim/PlayerProfile.gd")
	_state.reset()
	_state.start_season("FRE", db.club_list("FRE"))
	_state.set_selection({})
	root.size = Vector2i(390, 844)
	# Team builder: everyone outside the 23.
	var ui := await _open(false)
	var grid: Node = ui.find_child("NotSelected", true, false)
	var cards: Array = grid.get_children() if grid != null else []
	_check(cards.size() == _state.my_list.size() - 23 and cards.size() >= 4,
			"Team builder: everyone outside the 23 has a card (%d)" % cards.size())
	var bad := ""
	for c in cards:
		bad = _top_three_fault(c, _state.list_player(str(c.get_meta("id"))), profile) if bad == "" else bad
	_check(bad == "", "Team builder: every compact card shows the top three whole at 390 px (%s)" % bad)
	var first: Button = cards[0] if not cards.is_empty() else null
	var three: Control = first.find_child("TopThree", true, false) if first != null else null
	var first_id := str(first.get_meta("id")) if first != null else ""
	# The phone's list stays two cards across, as it was before the top three
	# went on (one to a row is a layout the director has not ruled on).
	_check(grid != null and int(grid.get("columns")) == 2 and cards.size() >= 2
			and absf(cards[0].global_position.y - cards[1].global_position.y) < 0.5
			and cards[1].global_position.x > cards[0].global_position.x + cards[0].size.x - 0.5,
			"Team builder: the phone's list is still two cards across (%s columns)" % (str(grid.get("columns")) if grid != null else "no grid"))
	# At rest the phone's list shows its filter row (director, 2026-11-25): a
	# real tap pulls it up, then a finger's scroll brings the first card's top
	# three whole into its window.
	var pull: Control = ui.find_child("ListPull", true, false)
	_check(pull != null and (await Tap.tap(pull)) == "", "Team builder: a real tap pulls the phone's list up")
	await Tap.steady(ui.find_child("ListSheet", true, false))
	var window: ScrollContainer = ui.find_child("NotSelectedScroll", true, false)
	if window != null and three != null:
		window.ensure_control_visible(three)
		await _settle()
	_check(window != null and three != null and window.get_global_rect().grow(0.5).encloses(three.get_global_rect()),
			"Team builder: the first card's top three show whole in the phone's list (%s in %s)" % [
			str(three.get_global_rect()) if three != null else "none", str(window.get_global_rect()) if window != null else "none"])
	var why := "no card"
	if three != null:
		why = await Tap.tap_at(first, three.global_position + three.size * 0.5 - first.global_position)
		await _settle()
	var builder: Node = ui.find_child("TeamBuilder", true, false)
	_check(why == "" and first_id != "" and builder != null and str(builder.get("_picked")) == first_id,
			"Team builder: a real tap on the top three picks that player (%s)" % why)
	ui.queue_free()
	await _settle()
	# Training: the whole list, two across.
	var tr: Control = load("res://scenes/TrainingScene.tscn").instantiate()
	root.add_child(tr)
	await _settle()
	var tcards: Array = tr.find_children("Card_*", "PanelContainer", true, false)
	_check(tcards.size() == _state.my_list.size() and tcards.size() >= 30,
			"Training: every player has a card (%d of %d)" % [tcards.size(), _state.my_list.size()])
	bad = ""
	var heights := {}
	for c in tcards:
		bad = _top_three_fault(c, _state.list_player(str(c.name).trim_prefix("Card_")), profile) if bad == "" else bad
		heights[int((c as Control).size.y)] = true
	_check(bad == "", "Training: every card shows the top three whole at 390 px (%s)" % bad)
	_check(heights.size() == 1, "Training: the cards are still one height (%s)" % str(heights.keys()))
	var tcard: Control = tcards[0] if not tcards.is_empty() else null
	var tid := str(tcard.name).trim_prefix("Card_") if tcard != null else ""
	var tbtn: Button = tcard.find_child("Trainee_" + tid, true, false) if tcard != null else null
	var t3: Control = tcard.find_child("TopThree", true, false) if tcard != null else null
	why = "no card"
	if tbtn != null and t3 != null:
		await Tap.steady(tbtn)
		why = await Tap.tap_at(tbtn, t3.global_position + t3.size * 0.5 - tbtn.global_position)
		await _settle()
	_check(why == "" and bool(tr.get("_showing_detail")) and str(tr.get("_selected")) == tid,
			"Training: a real tap on the top three opens that player (%s)" % why)
	tr.queue_free()
	await _settle()
	# Off-season: the player rows, as wide as the page. The page opens as the
	# off-season does (season over, contracts in place, offseason_year set), and
	# each rival lets one out-of-contract man go to free agency through the
	# game's own release (GameState._release). open_offseason's league-wide
	# re-signing cost this test most of its time and builds the same rows.
	var contracts = load("res://scripts/sim/Contracts.gd")
	_state.season.round_index = _state.season.fixture.size()
	_state.ensure_contracts()
	_state.offseason_year = _state.season_year
	for code in _state.season.lists.keys():
		var gone: Array = contracts.expiring(_state.season.lists[code])
		if str(code) != _state.my_club and not gone.is_empty():
			_state._release(str(code), gone[0], true, false)
	_check(_state.offseason_open() and _state.free_agents.size() >= 10
			and not contracts.expiring(_state.my_list).is_empty(),
			"Off-season: the page is open, with free agents and men out of contract (%d)" % _state.free_agents.size())
	for tab in ["contracts", "agents"]:
		var off: Control = load("res://scenes/OffseasonScene.tscn").instantiate()
		root.add_child(off)
		off.set("_tab", tab)
		off.call("_build")
		await _settle()
		var names: Array = off.find_children("PlayerName_*", "", true, false)
		var threes: Array = off.find_children("TopThree", "", true, false)
		_check(names.size() >= 1 and threes.size() == names.size(),
				"Off-season %s: every player row has his top three (%d of %d)" % [tab, threes.size(), names.size()])
		bad = ""
		for n in names:
			var q: Dictionary = _find_player(str(n.name).trim_prefix("PlayerName_"))
			var holder: Node = n
			while holder != null and holder.find_child("TopThree", true, false) == null:
				holder = holder.get_parent()
			bad = _top_three_fault(holder, q, profile) if bad == "" else bad
		_check(bad == "", "Off-season %s: every row shows the top three whole at 390 px (%s)" % [tab, bad])
		if tab == "agents":
			await _agents_build_on_scroll(off)
		off.queue_free()
		await _settle()


## Bug bash batch F (M-4; director 2026-11-25, "As now, built on scroll"): the
## Agents tab opens with its first cards and builds the rest as the list
## scrolls down, one list, every free agent in it by the bottom.
func _agents_build_on_scroll(off: Control) -> void:
	var batch: int = int(off.get_script().get_script_constant_map()["AGENT_BATCH"])
	var total: int = _state.free_agents.size()
	var count := func() -> int:
		return off.find_children("Agent_*", "", true, false).size()
	var first: int = count.call()
	_check(total > batch and first == batch,
			"Agents: the list opens with its first %d cards of %d (%d built)" % [batch, total, first])
	var sc: ScrollContainer = off.get("_scroll_box")
	var steps := 0
	while sc != null and count.call() < total and steps < 40:
		steps += 1
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
		await _settle()
	_check(count.call() == total,
			"Agents: scrolling down builds the rest a few at a time, every one there by the bottom (%d of %d, %d scrolls)" % [
			count.call(), total, steps])


## One of yours or a free agent, by id.
func _find_player(id: String) -> Dictionary:
	var p: Dictionary = _state.list_player(id)
	if not p.is_empty():
		return p
	for q in _state.free_agents:
		if str(q.get("id", "")) == id:
			return q
	return {}


## "" when `card` shows p's top three, best first, with every word whole and
## inside the card and the screen; else what is wrong, with his name.
func _top_three_fault(card: Node, p: Dictionary, profile) -> String:
	var who := str(p.get("generic_name", p.get("id", "?")))
	var box: Control = card.find_child("TopThree", true, false) if card != null else null
	if box == null or p.is_empty():
		return "%s has no top three" % who
	var top: Array = profile.top_attributes(p)
	if top.size() != 3 or box.get_child_count() != 3:
		return "%s shows %d of %d" % [who, box.get_child_count(), top.size()]
	var outer := (card as Control).get_global_rect().grow(0.5)
	var last_end := -1.0
	for i in range(3):
		var row: Control = box.get_child(i)
		var attr: Label = row.get_node("Attr")
		var val: Label = row.get_node("Value")
		if row.name != "TopAttr_" + str(top[i]["key"]) or attr.text != str(top[i]["label"]) or val.text != str(int(top[i]["value"])):
			return "%s row %d reads %s %s" % [who, i, attr.text, val.text]
		for l in [attr, val]:
			var fs: int = l.get_theme_font_size("font_size")
			var need: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if need > l.size.x + 0.5 or l.size.y < l.get_theme_font("font").get_height(fs) - 0.5:
				return "%s: %s is cut short (%d px for %d)" % [who, l.text, int(l.size.x), int(need)]
		var r := row.get_global_rect()
		if not outer.encloses(r) or r.end.x > 390.5 or r.position.x < 0.0:
			return "%s: %s runs outside the card (%s in %s)" % [who, attr.text, str(r), str(outer)]
		# Rows under each other or side by side: never one on top of another.
		if i > 0 and r.intersects((box.get_child(i - 1) as Control).get_global_rect().grow(-0.5)):
			return "%s: %s sits over the row before it" % [who, attr.text]
		last_end = maxf(last_end, r.end.y)
	# Nothing else on the card is drawn over the three.
	var parent := box.get_parent()
	if box.get_index() + 1 < parent.get_child_count():
		var after := parent.get_child(box.get_index() + 1) as Control
		if after != null and after.is_visible_in_tree() and after.get_global_rect().position.y < last_end - 0.5:
			return "%s: %s sits over the top three" % [who, after.name]
	return ""


## Leaves one of the side's synergies out: the holders of one part swapped
## for list players who aren't in the side and don't hold it. True if done.
func _drop_a_synergy() -> bool:
	var side: Dictionary = _state.current_side()
	var in_side := {}
	for k in side:
		for id in side[k]:
			in_side[str(id)] = true
	for key in Traits.active(_state.my_squad().ground):
		for c in Traits.carriers(str(key), _state.my_squad().ground):
			var spare: Array = []
			for q in _state.my_list:
				if not in_side.has(str(q["id"])) and Traits.tier(q, str(c[0])) == 0 \
						and int(q.get("injury_weeks", 0)) == 0:
					spare.append(q)
			if spare.size() < (c[1] as Array).size():
				continue
			var work: Dictionary = side.duplicate(true)
			var i := 0
			for q in c[1]:
				for k in work:
					var at: int = (work[k] as Array).find(str(q["id"]))
					if at >= 0:
						work[k][at] = str(spare[i]["id"])
				i += 1
			_state.set_selection(work)
			if not Traits.active(_state.my_squad().ground).has(key) \
					and str(_state.complete_synergy(str(key), _state.current_side())["problem"]) == "":
				return true
			_state.set_selection(side)
	return false
