extends SceneTree
## godot --headless --path . --script tests/run_planpane_tests.gd
## The break's Game plan, Pep talk and Rotations panes: the plan under the
## buttons as short separate lines (what it does, Gain, Cost, what it beats,
## who makes it work), and the "Calls so far" record under each pane.

const NB := "\u00A0"  # a name's spaces in the text drawn (NameInk.NBSP)
## The screens' controls, by name, in one place (tests/screens).
const Match := preload("res://tests/screens/match.gd")

var _state: Node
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
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_state.replay_seed = 2027
	await _t("_test_plan_lines")
	await _t("_test_calls_record")
	print(Ran.line("Plan pane", self))
	quit(0 if _failures.is_empty() else 1)


## Every plan's blurb has the parts it should, none of them grey or long.
func _test_plan_lines() -> void:
	var UK = load("res://scripts/ui/UiKit.gd")
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(420, 860)
	_state.set_club_plan("defensive")
	_check(_state.prepare_interactive_match(), "A live match is prepared (plan lines)")
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var box: Node = Match.coach_box(self, m, true)
	_check(box != null, "The pre-bounce box opens (plan lines)")
	if box != null:
			# The plan under the buttons: short separate lines, each plan with its parts.
			for pk in ["balanced", "attacking", "defensive", "contest", "controlled"]:
				var pb: Button = Match.plan_choice(self, pk, box, true)
				if pb == null:
					_check(false, "Plan button %s exists" % pk)
					continue
				pb.emit_signal("pressed")
				await _settle()
				var pn: Node = Match.plan_note(self, box, true)
				_check(pn != null and pn is VBoxContainer and Match.plan_does(self, pn, true) != null,
						"The plan blurb is separate lines with a lead line (%s)" % pk)
				if pn == null:
					continue
				# Balanced too (M2, director 2026-11-10): every plan states a gain and a cost.
				_check(Match.plan_gain(self, pn, true) != null and Match.plan_cost(self, pn, true) != null,
						"Every plan has Gain and Cost rows (%s)" % pk)
				_check((pk != "balanced") == (Match.plan_beats(self, pn, true) != null),
						"The beats line shows for every plan, Win Contest saying it is neutral (bug bash 5, G16) (%s)" % pk)
				_check((pk == "balanced") == (Match.plan_best(self, pn, true) == null),
						"The best-for-it line names players (%s)" % pk)
				# Every name on that line is in his club's ink (director A1, 2026-10-14), not plain white.
				var best: Node = Match.plan_best(self, pn, true)
				if best != null:
					var tx: Node = best.find_child("Text", true, false)
					_check(tx is RichTextLabel, "The best-for-it names are drawn in ink, not a plain label (%s)" % pk)
					if tx is RichTextLabel:
						var ink: String = UK.club_ink("COL").to_html(false)
						var shown: Array = str((tx as RichTextLabel).get_meta("plain", "")).split(", ", false)
						_check(shown.size() == 3, "Three names on the best-for-it line (%s: %d)" % [pk, shown.size()])
						for nm in shown:
							_check((tx as RichTextLabel).text.find("[color=#%s]%s[/color]" % [ink, nm.replace(" ", NB)]) >= 0,
									"%s wears his club's ink on the best-for-it line (%s)" % [nm, pk])
				var longest := 0
				for lb in pn.find_children("*", "Label", true, false):
					# The break sheet runs a gate's effects on one line, parted by " · " (MatchScene._break_line,
					# row 131): each effect is still one short line, so each is measured on its own.
					for part in (lb as Label).text.split(" · ", false):
						longest = maxi(longest, str(part).split(" ", false).size())
					_check((lb as Label).get_theme_color("font_color") != UK.MUTED, "Blurb text is not in muted grey (%s)" % pk)
				_check(longest <= 22, "No blurb line runs over 22 words (%s: %d)" % [pk, longest])
			var back: Button = Match.plan_choice(self, "defensive", box, true)
			back.emit_signal("pressed")
			await _settle()
	m.queue_free()
	await _settle()


## The record of calls under the Game plan, Pep talk and Rotations: nothing
## before the first bounce, then a line for each quarter played, in order,
## with the right clubs and calls (theirs only for the game plan). One match is
## played; the break is opened at each screen size over it.
func _test_calls_record() -> void:
	var db = root.get_node("GameDB")
	var Cr = load("res://scripts/sim/CoachReport.gd")
	var UK = load("res://scripts/ui/UiKit.gd")
	var sizes := [Vector2i(390, 844), Vector2i(1280, 720)]
	_state.reset()
	_state.start_season("MEL", db.club_list("MEL"))
	_check(_state.prepare_interactive_match(), "A live match is prepared (calls record)")
	var sim = _state.pending_sim
	var mine := int(sim.moment_side)
	for sz in sizes:
		root.size = sz
		var pre: Control = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(pre)
		await _settle()
		_check(Match.calls_record(self, "gameplan", pre, true) == null and Match.calls_record(self, "pep", pre, true) == null,
				"No record, and no header, before the first bounce (%s)" % str(sz))
		pre.queue_free()
		await _settle()
	var plans := ["attacking", "defensive"]
	var peps := ["fire_up", "heat"]
	var rots := ["hard", "stars"]
	for q in range(2):
		sim.set_tactics(mine, {"gameplan": plans[q], "pep": peps[q], "tag_id": ""})
		sim.set_rotation_policy(mine, rots[q])
		sim.run_quarter()
		if q == 0:
			var m0: Control = load("res://scenes/MatchScene.tscn").instantiate()
			root.add_child(m0)
			await _settle()
			_check(Match.calls_record(self, "gameplan", m0, true) != null,
					"After Q1 the record appears (%s)" % str(root.size))
			m0.queue_free()
			await _settle()
	var other := 1 - mine
	var mine_code := str(sim.squads[mine].code)
	var other_code := str(sim.squads[other].code)
	for sz in sizes:
		root.size = sz
		var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(m)
		await _settle()
		for kind in ["gameplan", "pep"]:
			var rec: Node = Match.calls_record(self, kind, m, true)
			_check(rec != null, "A record of %s calls shows at half time (%s)" % [kind, str(sz)])
			if rec == null:
				continue
			for q in range(2):
				var row: Node = Match.calls_record_row(self, q + 1, rec, true)
				_check(row != null, "Row for Q%d (%s, %s)" % [q + 1, kind, str(sz)])
				if row == null:
					continue
				var names := Match.club_names(self, row)
				var words := Match.call_words(self, row)
				# The plans name both clubs in full (Fremantle, not Dockers); the talks say "Demons call", as the scoreboard names us (director, 2026-12-08).
				var want_clubs: Array = [db.club_short(mine_code) + " call"] if kind != "gameplan" 						else [db.club_name(mine_code), db.club_name(other_code)]
				var got_clubs := []
				for n in names:
					got_clubs.append((n as Label).text.trim_suffix(": "))
				_check(got_clubs == want_clubs, "Right clubs on Q%d %s (%s)" % [q + 1, kind, str(got_clubs)])
				var want_mine: String = Cr.plan_label(plans[q]) if kind == "gameplan" 						else Cr.pep_label(peps[q])
				_check(words.size() == want_clubs.size() and (words[0] as Label).text == want_mine,
						"Right call on Q%d %s (%s)" % [q + 1, kind, (words[0] as Label).text if not words.is_empty() else "-"])
				if kind == "gameplan":
					var theirs: String = Cr.plan_label(str(((sim.tactics_history[q]["plans"] as Array)[other] as Dictionary).get("gameplan", "balanced")))
					_check(words.size() == 2 and (words[1] as Label).text == theirs, "Their plan in Q%d is theirs (%s)" % [q + 1, theirs])
					# Both clubs in their own ink, the away side too (director A1, 2026-10-14).
					var inks: Array = UK.club_ink_pair(str(_state.pending_sim.squads[0].code), str(_state.pending_sim.squads[1].code))
					_check(names.size() == 2 and (names[0] as Label).get_theme_color("font_color") == UK.club_name_colour(inks[mine] as Color)
							and (names[1] as Label).get_theme_color("font_color") == UK.club_name_colour(inks[other] as Color),
							"Both club names wear their club's ink (Q%d, %s)" % [q + 1, str(sz)])
		m.queue_free()
		await _settle()


func _settle() -> void:
	for i in range(6):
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
