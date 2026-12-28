extends SceneTree
## godot --headless --path . --script tests/run_rowgap_tests.gd [-- --explore]
## A number sits next to the name it belongs to (director, 2026-10-14: "having all
## this space between divorces the number from the source and harms readability").
## Screens are opened at 1280x720, 2560x1440 and 390x844; on each, every row that
## puts a label and a figure side by side must leave no more than MAX_GAP logical
## pixels between the end of the label's text and the start of the figure.

## The screens' controls, by name, in one place (tests/screens).
const Match := preload("res://tests/screens/match.gd")

var _state: Node
var _router: Node
var _db: Node
var _checks := 0
var _failures: Array[String] = []
var _explore := false

const SUITE_SEED := 2027
const MAX_GAP := 160.0
const SCREENS := ["list", "training", "coaching", "staff", "stats", "offseason", "season_review", "forge", "hub", "selection"]
## The smallest type a stats sheet may use on a wide screen: UiKit.SMALL, the smallest
## body size the hub itself uses (the calls block used to run at 12 and 11).
const BODY_FLOOR := 13
## A wide sheet fills its screen (to its 12 unit margins); the breaks and full time.
const SHEET_FILL := 0.97
const SIZES := [Vector2i(1280, 720), Vector2i(2560, 1440), Vector2i(390, 844)]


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


func _settle(n := 6) -> void:
	for i in range(n):
		await process_frame


func _run() -> void:
	await process_frame
	_explore = "--explore" in OS.get_cmdline_user_args()
	_state = root.get_node("GameState")
	_router = root.get_node("Router")
	_db = root.get_node("GameDB")
	_state.autosave_enabled = false
	_state.save_path = "user://test_rowgap.save"
	_state.settings_path = "user://test_rowgap.cfg"
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_state.delete_saved_career()
	for size in SIZES:
		root.size = size
		await _settle()
		await _t("_test_box_score", [size])
		await _t("_test_match_sheets", [size])
		if size == SIZES[0]:
			await _t("_test_calls_seeds", [size])
		for key in SCREENS:
			await _screen(str(key), size)
		for section in ["ladder", "players", "ratings", "awards"]:
			load("res://scripts/ui/StatsHubScene.gd").current = section
			await _open("stats")
			_audit(current_scene, "stats %s %dx%d" % [section, size.x, size.y])
		load("res://scripts/ui/StatsHubScene.gd").current = "fixture"
	print(Ran.line("Row gap", self))
	for f in _failures:
		print("  FAIL: " + f)
	quit(1 if not _failures.is_empty() else 0)


func _open(key: String) -> void:
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("MEL", _db.club_list("MEL"))
	_state.tutorials = false
	_router.stack = []
	_router.go("main")
	await _settle()
	_router.go("hub")
	await _settle()
	_router.go(key)
	for i in range(90):
		var sc := current_scene as CanvasItem
		if sc == null or sc.modulate.a >= 0.99:
			break
		await process_frame
	await _settle(8)


func _screen(key: String, size: Vector2i) -> void:
	await _open(key)
	_audit(current_scene, "%s %dx%d" % [key, size.x, size.y])


## The match stats sheet as MatchScene hosts it: the box score in a full-width body.
func _test_box_score(size: Vector2i) -> void:
	var squad = load("res://scripts/sim/Squad.gd")
	var sim = load("res://scripts/sim/MatchSim.gd").new(
			squad.new("ADE", _db.club_list("ADE"), true, "ADE"),
			squad.new("MEL", _db.club_list("MEL"), false, "MEL"), 42)
	for q in range(4):
		sim.run_quarter()
	var res: Dictionary = sim.result()
	var bg := Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var body := VBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(body)
	body.add_child(load("res://scripts/ui/match/BoxScore.gd").new().setup(res))
	await _settle(8)
	_audit(bg, "boxscore %dx%d" % [size.x, size.y])
	_inked(bg, res, "boxscore %dx%d" % [size.x, size.y])
	bg.queue_free()
	await _settle(2)


## The break's Match stats sheet and full time's Stats tab, on a real MatchScene. On a
## PC the score and the team numbers fit one screen (director, 2026-10-14: "having to
## scroll down to see the stats part is bad"), which a 1280x720 window must show with
## nothing to scroll; a phone stacks them and scrolls.
func _test_match_sheets(size: Vector2i) -> void:
	_state.reset()
	_state.career_seed = 2026
	_state.replay_seed = 2026
	_state.set_setting("seen_training_intro", true)
	_state.start_season("ADE", _db.club_list("ADE"))
	_state.prepare_interactive_match()
	var sim = _state.pending_sim
	sim.run_quarter()
	sim.run_quarter()
	var scene = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(scene)
	await _settle(16)
	scene.call("_show_break_stats")
	await _settle(14)
	_score_played(scene)
	var sheet = Match.break_stats_sheet(self, scene, true)
	_check(sheet != null, "break stats sheet opens at %dx%d" % [size.x, size.y])
	if sheet != null:
		_audit(sheet, "break stats %dx%d" % [size.x, size.y])
		var bres: Dictionary = scene.get("_res")
		_inked(sheet, bres, "break stats %dx%d" % [size.x, size.y], size.x < 1280)
		if size.x >= 1280:
			_one_page(sheet, "break stats %dx%d" % [size.x, size.y])
			_wide_sheet(sheet, "break stats %dx%d" % [size.x, size.y], size)
	scene.call("_close_report")
	await _settle(4)
	sim.run_quarter()
	sim.run_quarter()
	scene.set("_res", sim.result())
	scene.set("_finished", true)
	scene.call("_show_fulltime")
	await _settle(14)
	scene.set("_ft_tab", "stats")
	scene.call("_render_ft")
	_score_played(scene)
	await _settle(14)
	var ft = Match.full_time(self, scene, true)
	_check(ft != null, "full time opens at %dx%d" % [size.x, size.y])
	if ft != null:
		_audit(ft, "full time stats %dx%d" % [size.x, size.y])
		var fres: Dictionary = scene.get("_res")
		_inked(ft, fres, "full time stats %dx%d" % [size.x, size.y], size.x < 1280)
		if size.x >= 1280:
			_one_page(Match.stats_columns(self, ft, true), "full time stats %dx%d" % [size.x, size.y])
			_wide_sheet(ft, "full time stats %dx%d" % [size.x, size.y], size)
			_stats_in_view(ft, "full time stats %dx%d" % [size.x, size.y])
			await _turn_to_calls(scene)
			_calls_in_view(ft, "full time, our calls %dx%d" % [size.x, size.y])
			scene.set("_ft_tab", "stats")
			scene.call("_render_ft")
			await _settle(14)
		else:
			_phone_scorers(ft, "full time stats %dx%d" % [size.x, size.y])
		await _player_table(ft, "full time player stats %dx%d" % [size.x, size.y])
	scene.queue_free()
	await _settle(4)


## Nothing is played out on the ground here: the scoreboard is told the score as the match's own events tell it.
func _score_played(scene: Node) -> void:
	var res: Dictionary = scene.get("_res")
	scene.call("_update_scoreboard", {"goals": res["goals"], "behinds": res["behinds"]})


## The player table, a tab away: a row a player, every name in full and no more than MAX_GAP from his
## first figure.
func _player_table(ft: Node, tag: String) -> void:
	var tab := Match.stats_view(self, "players", ft, true) as Button
	_check(tab != null, tag + ": the table is a tab away")
	if tab == null:
		return
	tab.pressed.emit()
	await _settle(14)
	var table: Control = Match.player_stats(self, ft, true)
	_check(table != null, tag + ": the table opens")
	if table == null:
		return
	_audit(table, tag)
	var rows: Array = Match.player_row_buttons(self, table)
	var cut := []
	for row in rows:
		var who := (row as Node).find_child("PlayerName_*", true, false) as Label
		# Its tooltip is the whole of it: the line itself shortens a name that has no room.
		if who == null or who.text != who.tooltip_text \
				or who.get_theme_font("font").get_string_size(who.text, HORIZONTAL_ALIGNMENT_LEFT, -1, who.get_theme_font_size("font_size")).x > who.size.x + 1.0:
			cut.append(who.text if who != null else str(row.name))
	_check(rows.size() >= 20 and cut.is_empty(), "%s: every one of %d names is whole (not: %s)" % [tag, rows.size(), str(cut)])


## Both clubs treated alike (director A1, 2026-10-14: club ink wherever a club or a player is
## named): each club's name and score, and every goalkicker and best-rated name under it, wear
## that club's ink (UiKit.club_ink_pair), not plain white for one of them. `on_board`: a phone's sheet
## leaves the score on the scoreboard over it instead of writing it a second time.
func _inked(node: Node, res: Dictionary, tag: String, on_board := false) -> void:
	var kit = load("res://scripts/ui/UiKit.gd")
	var inks: Array = kit.club_ink_pair(str(res["home"]), str(res["away"]))
	for side in [0, 1]:
		var points := str(int(res["goals"][side]) * 6 + int(res["behinds"][side]))
		var head: Node = Match.box_header(self, side, node, true)
		if on_board:
			var shown := Match.final_score(self, side, root) as Label
			_check(shown != null and shown.text == points, "%s: side %d's score stands on the scoreboard (%s)" % [tag, side, points])
			_check(shown != null and shown.is_visible_in_tree()
					and shown.get_global_rect().end.y <= (node as Control).get_global_rect().position.y + 1.0,
					"%s: the sheet leaves side %d's score in view" % [tag, side])
		else:
			_check(head != null, "%s: the score header for side %d is there" % [tag, side])
		if head != null:
			var fig: Node = Match.box_side_score(self, side, head, true)
			_check(fig is Label and (fig as Label).text == points
					and (fig as Label).get_theme_color("font_color") == (inks[side] as Color),
					"%s: side %d's score is in its club's ink" % [tag, side])
		var col: Node = Match.box_column(self, side, node, true)
		var club: Node = Match.box_club_name(self, col, true) if col != null else null
		_check(club is Label and (club as Label).get_theme_color("font_color") == kit.club_name_colour(inks[side] as Color),
				"%s: side %d's club is named in its ink" % [tag, side])
		var names: Array = Match.box_player_names(self, col) if col != null else []
		_check(names.size() >= 2, "%s: side %d lists goalkickers and best-rated players (%d)" % [tag, side, names.size()])
		var plain := []
		for n in names:
			if (n as Label).get_theme_color("font_color") != kit.club_name_colour(inks[side] as Color):
				plain.append((n as Label).text)
		_check(plain.is_empty(), "%s: every player name for side %d is in his club's ink (not: %s)" % [tag, side, str(plain)])


## The score and team numbers sit side by side, and the sheet's scroll holds them all.
func _one_page(node: Node, tag: String) -> void:
	if node == null:
		_check(false, tag + ": the score and team numbers share a page (StatsColumns)")
		return
	var cols = node if node.name == "StatsColumns" else Match.stats_columns(self, node, true)
	_check(cols != null, tag + ": the score and team numbers share a page (StatsColumns)")
	if cols == null:
		return
	var sc: Node = cols
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc != null:
		var room: float = (sc as Control).size.y
		var held: float = (cols as Control).size.y
		print("PAGE %s: columns %d px, room %d px; width %d, kids %s" % [tag, int(held), int(room), int((cols as Control).size.x),
				", ".join((cols.get_children() as Array).map(func(c): return "%s %d min %d" % [c.name, int((c as Control).size.x), int((c as Control).get_combined_minimum_size().x)]))])
		_check(held <= room + 1.0, "%s: score and team numbers fit without scrolling (%d of %d px)" % [tag, int(held), int(room)])


## Full time at 1280x720 over several matches (different seeds and numbers of calls): the Stats tab
## and Our calls each fit their page every time, not in one lucky game.
## One career: Adelaide's round 1 is made again on each match seed (GameState's own
## _build_pending_sim, as a changed side remakes it), so the calls differ (the blocks
## print, 229 to 414 px of the 487 px page on 2026-11-14) without a new career a game.
func _test_calls_seeds(size: Vector2i) -> void:
	_state.reset()
	_state.career_seed = 2026
	_state.replay_seed = 2026
	_state.set_setting("seen_training_intro", true)
	_state.start_season("ADE", _db.club_list("ADE"))
	_check(_state.prepare_interactive_match(), "Adelaide's round 1 is ready to play")
	var seeds := [2026, 2031, 2040, 2052, 2067, 2075]
	var heights := {}
	for match_seed in seeds:
		var pair := ["ADE", match_seed]
		_state._pending_build["seed"] = match_seed
		_state._build_pending_sim()
		var sim = _state.pending_sim
		for q in range(4):
			sim.run_quarter()
		var scene = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(scene)
		await _settle(16)
		scene.set("_res", sim.result())
		scene.set("_finished", true)
		scene.call("_show_fulltime")
		await _settle(14)
		scene.set("_ft_tab", "stats")
		scene.call("_render_ft")
		await _settle(14)
		var ft = Match.full_time(self, scene, true)
		_check(ft != null, "%s %d: full time opens" % [str(pair[0]), int(pair[1])])
		if ft != null:
			_stats_in_view(ft, "%s %d full time stats %dx%d" % [str(pair[0]), int(pair[1]), size.x, size.y])
			await _turn_to_calls(scene)
			_calls_in_view(ft, "%s %d full time, our calls %dx%d" % [str(pair[0]), int(pair[1]), size.x, size.y])
			var calls := Match.calls_readout(self, ft, true) as Control
			if calls != null:
				heights[int(calls.size.y)] = true
		scene.queue_free()
		await _settle(4)
	_check(heights.size() >= 3, "The seeds make calls blocks of different sizes, not one game six times (%s)" % str(heights.keys()))


## Turns full time to Our calls.
func _turn_to_calls(scene: Node) -> void:
	scene.set("_ft_tab", "calls")
	scene.call("_render_ft")
	await _settle(14)


## The scroll `page` sits in, and how much its content holds: [scroll or null, px].
func _scroll_of(page: Node) -> Array:
	var sc: Node = page
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	var held := 0.0
	for ch in (sc.get_children() if sc != null else []):
		if ch is Control and not (ch is ScrollBar):
			held = maxf(held, (ch as Control).size.y)
	return [sc, held]


## The whole Stats tab shows at once: its scroll holds no more than it shows.
func _stats_in_view(ft: Node, tag: String) -> void:
	var at := _scroll_of(Match.match_stats(self, ft, true))
	_check(at[0] != null, tag + ": the Stats tab sits in a scroll")
	if at[0] == null:
		return
	var room: float = (at[0] as Control).size.y
	_check(float(at[1]) <= room + 1.0, tag + ": the Stats tab needs no scrolling (%d of %d px)" % [int(at[1]), int(room)])


## The whole of Our calls shows at once: the scroll holds no more than it shows, and the block (first heading to
## last line) lies inside the visible page.
func _calls_in_view(ft: Node, tag: String) -> void:
	var calls := Match.calls_readout(self, ft, true) as Control
	_check(calls != null and calls.is_visible_in_tree(), tag + ": the calls have their page")
	var sat := _scroll_of(calls)
	var sc: Control = sat[0]
	_check(sc != null, tag + ": the page sits in a scroll")
	if calls == null or sc == null:
		return
	var view := sc.get_global_rect()
	var at := calls.get_global_rect()
	var held: float = sat[1]
	print("CALLS %s: block %d px at y %d..%d, page %d..%d, scroll holds %d of %d" % [tag, int(at.size.y),
			int(at.position.y), int(at.end.y), int(view.position.y), int(view.end.y), int(held), int(view.size.y)])
	_check(at.position.y >= view.position.y - 1.0 and at.end.y <= view.end.y + 1.0,
			tag + ": the calls block is inside the page without scrolling (%d..%d of %d..%d)" % [int(at.position.y), int(at.end.y),
			int(view.position.y), int(view.end.y)])
	_check(at.position.x >= view.position.x - 1.0 and at.end.x <= view.end.x + 1.0, tag + ": the calls block is inside the page's width")
	_check(held <= view.size.y + 1.0, tag + ": Our calls needs no scrolling (%d of %d px)" % [int(held), int(view.size.y)])


## On a wide screen the sheet grows with it (to its margins) and no word on it is under
## BODY_FLOOR: the type is the hub's, not smaller.
func _wide_sheet(sheet: Node, tag: String, size: Vector2i) -> void:
	var sc: Node = Match.stats_columns(self, sheet, true)
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc == null:
		_check(false, tag + ": the sheet has a scroll")
		return
	var shell := (sc as Control).get_parent().get_parent() as Control
	var w := shell.size.x
	var most := float(size.x) - 24.0
	print("SHEET %s: %d of %d px wide" % [tag, int(w), int(most)])
	_check(w <= most + 1.0, tag + ": the sheet fits its screen (%d of %d)" % [int(w), int(most)])
	_check(w >= most * SHEET_FILL, tag + ": the sheet grows with the screen (%d of %d)" % [int(w), int(most)])
	var low := 99
	var where := ""
	for n in sheet.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree():
			continue
		var fs := 0
		var txt := ""
		if c is Label:
			txt = (c as Label).text
			fs = c.get_theme_font_size("font_size")
		elif c is RichTextLabel:
			txt = (c as RichTextLabel).get_parsed_text()
			fs = c.get_theme_font_size("normal_font_size")
		if txt.strip_edges() != "" and fs < low:
			low = fs
			where = txt.left(24)
	print("FONT %s: smallest %d px ('%s')" % [tag, low, where])
	_check(low >= BODY_FLOOR, tag + ": the smallest type is %d px, not under %d ('%s')" % [low, BODY_FLOOR, where])


## A phone's scorer rows lead from the name to its figure (the PR's own near_figure rule), not across an
## empty screen: his name, a bar, and the figure at the bar's end, no gap between two of them over MAX_GAP.
func _phone_scorers(sheet: Node, tag: String) -> void:
	var worst := 0.0
	var seen := 0
	var who := ""
	for b in Match.box_players(self, sheet):
		var parts := Match.box_player_parts(b)
		if parts.is_empty():
			continue
		seen += 1
		var bar := (parts[1] as Control).get_global_rect()
		var gap := maxf(bar.position.x - _text_end(parts[0]), _text_start(parts[2]) - bar.end.x)
		if gap > worst:
			worst = gap
			who = (parts[0] as Label).text
	_check(seen >= 4, tag + ": scorer rows found (%d)" % seen)
	print("SCORERS %s: %d rows, widest gap on the way from name to figure %d px ('%s')" % [tag, seen, int(worst), who])
	_check(worst <= MAX_GAP, tag + ": a scorer's name, bar and figure %d px apart ('%s')" % [int(worst), who])


## How far under a row of heads its cells are looked for.
const HEADS_OVER := 320.0


func _audit(scene: Node, tag: String) -> void:
	var worst := 0.0
	var where := ""
	for h in scene.find_children("*", "BoxContainer", true, false):
		if not (h is HBoxContainer) or not (h as Control).is_visible_in_tree():
			continue
		var kids: Array = []
		for c in h.get_children():
			if c is Control and (c as Control).visible:
				kids.append(c)
		if str(h.name) == "DuelNames":
			_over_their_figures(h, tag)    # two heads, each over its own column of figures
			continue
		if str(h.name).ends_with("Heads"):
			_over_their_cells(h, tag)    # the head of each column, not a name and its figure
			continue
		for i in range(kids.size() - 1):
			var a = kids[i]
			if not (a is Label) or str((a as Label).text).strip_edges() == "":
				continue
			if kids[i + 1] is Label and str((kids[i + 1] as Label).text).ends_with("›"):
				continue    # a way on, not a figure
			var b = null
			for j in range(i + 1, kids.size()):
				if kids[j] is Label and str((kids[j] as Label).text).strip_edges() != "":
					b = kids[j]
					break
				if (kids[j] as Control).size.x > 1.0 or kids[j] is Label:
					break
			# A card's dateline (NewsFront "Dateline") dates the page; it is not a
			# figure of the title beside it (row 108: arc news opens a new career,
			# so the hub's League news card shows from day one).
			if b == null or str((b as Label).name) == "Dateline":
				continue
			# A training card's corner tag (where he plays) is not the label of the
			# rating across the card; "OVR" is, and it sits beside its figure.
			if str((a as Label).name) == "Position" and str((b as Label).text) == "OVR":
				continue
			var gap := _text_start(b) - _text_end(a)
			if gap > worst:
				worst = gap
				where = "'%s' / '%s'" % [(a as Label).text.left(24), (b as Label).text.left(16)]
			if gap > MAX_GAP and _explore:
				print("GAP %s %d px: %s" % [tag, int(gap), "'%s' / '%s'" % [(a as Label).text.left(24), (b as Label).text.left(16)]])
	_check(worst <= MAX_GAP, "%s: label and figure %d px apart (%s)" % [tag, int(worst), where])


## The two clubs' names over a run of duels (MatchStatsView.duel_names) are no label and figure: each is the head of
## its club's figures, so each must stand over every one of them, at the same edge.
func _over_their_figures(heads: Control, tag: String) -> void:
	var home := heads.get_child(0) as Label
	var away := heads.get_child(1) as Label
	var rows := 0
	var off := 0.0
	for fig in heads.get_parent().find_children("Home", "Label", true, false):
		var other := fig.get_parent().get_node_or_null("Away") as Control
		if other == null:
			continue
		rows += 1
		off = maxf(off, absf(_text_start(home) - (fig as Control).global_position.x))
		off = maxf(off, absf(_text_end(away) - other.get_global_rect().end.x))
	_check(rows > 0, "%s: '%s' and '%s' head a run of figures" % [tag, home.text, away.text])
	_check(off <= 2.0, "%s: '%s' and '%s' stand over their own figures (%.0f px off)" % [tag, home.text, away.text, off])


## A row of column heads: each starts, ends or is centred where something under it does.
func _over_their_cells(heads: Control, tag: String) -> void:
	var foot := heads.get_global_rect().end.y - 1.0
	var cells: Array = []
	var from: Node = heads
	while cells.is_empty() and from.get_parent() is Control:
		from = from.get_parent()
		for c in from.find_children("*", "Control", true, false):
			var box := (c as Control).get_global_rect()
			if (c as Control).get_child_count() == 0 and (c as Control).is_visible_in_tree() and box.size.x > 1.0 \
					and box.position.y >= foot and box.position.y < foot + HEADS_OVER:
				cells.append(Vector2(_text_start(c), _text_end(c)) if c is Label else Vector2(box.position.x, box.end.x))
	for l in heads.find_children("*", "Label", true, false):
		if not (l as Control).is_visible_in_tree() or str((l as Label).text).strip_edges() == "":
			continue
		var a := _text_start(l)
		var b := _text_end(l)
		_check(cells.any(func(c): return absf(c.x - a) <= 4.0 or absf(c.y - b) <= 4.0 or absf((c.x + c.y) - (a + b)) <= 8.0),
				"%s: '%s' stands over its own column" % [tag, (l as Label).text])


func _text_w(l: Label) -> float:
	var f := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	return minf(f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, l.size.x)


func _text_end(l: Label) -> float:
	var x := l.global_position.x
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_RIGHT: return x + l.size.x
		HORIZONTAL_ALIGNMENT_CENTER: return x + (l.size.x + _text_w(l)) * 0.5
	return x + _text_w(l)


func _text_start(l: Label) -> float:
	var x := l.global_position.x
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_RIGHT: return x + l.size.x - _text_w(l)
		HORIZONTAL_ALIGNMENT_CENTER: return x + (l.size.x - _text_w(l)) * 0.5
	return x
