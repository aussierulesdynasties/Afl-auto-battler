extends RefCounted
## Drafts, Combine and scouting states for the UI walk (group c). Before `open:`
## a state sets the game up; after it, a state works on the open screen.
##   night/<n>          the National Draft as the off-season opens it, on your turn after n of your picks
##   league/<n>         the League draft (redraft) for the walk's club, on your turn after n picks
##   leagueend/<how>    the League draft played out: short, ready, or invalid (over the cap)
##   nightend           the National Draft played out
##   list/<n>           the first n prospects of the class on your scouting list
##   first/<kind>       a real-lists career's first off-season: "" with a draft after it, or legacy
##   clubs/<kind>       choosing a club: real, redraft, rebuild, later (2030), legacy, legacyredraft
## On the open screen:
##   back/<n>           the board as it stood n picks ago (a rival on the clock)
##   wait               our pick made and the rivals still choosing
##   page/<key>         a page of that sheet on a small PC: ratings or season
##   pickme             Pick for me, with the night's stage when motion is on
##   open/<k>           the k-th prospect's sheet; open/taken one a rival took
##   filter/<ROLE>      a position; search/<text> the search
##   tab/<key>          pool, picks, squad, order
##   fold/<n>           the first n rows of the order in view, opened
##   mypick/<n>         the n-th of our picks on My list, tapped
##   look/<CODE>        a club looked at on Choose your club (or its waiting sheet)
##   measure            print the width of the words a row has to hold
##   wide/<node>        print what sets the least width of a node (the screen, without one)


static func _wait(walk: SceneTree, n: int) -> void:
	for i in n:
		await walk.process_frame


static func run(walk: SceneTree, state: String) -> void:
	var a := state.split("/")
	var arg := a[1] if a.size() > 1 else ""
	match a[0]:
		"night": _night(walk, int(arg))
		"nightend": _night(walk, 99)
		"league": await _league(walk, int(arg))
		"leagueend": await _league_end(walk, arg)
		"list": _list(walk, int(arg))
		"clubs": await _clubs(walk, arg)
		"first": await _first(walk, arg)
		"look":
			(walk.scene.find_child("Choose_" + arg, true, false) as Button).pressed.emit()
			await _wait(walk, 10)
		"back":
			var d = walk.gs.draft
			walk.scene.set("_shown_upto", maxi(0, d.pick_history.size() - int(arg)) if int(arg) > 0 else -1)
			walk.scene.call("_refresh_shown")
			await _wait(walk, 6)
		"wait":
			var draft_gd = load("res://scripts/sim/Draft.gd")
			draft_gd.hold_rivals = true
			walk.gs.draft.pick_for_me()
			draft_gd.hold_rivals = false
			walk.scene.call("_refresh")
			await _wait(walk, 8)
		"page":
			var page: Node = walk.scene.find_child("DetailPage_" + arg, true, false)
			if page != null:
				(page as Button).pressed.emit()
			await _wait(walk, 8)
		"pickme":
			walk.scene.call("_on_pick_for_me")
			await _wait(walk, 60)
		"open": await _open(walk, arg)
		"filter":
			walk.scene.call("_set_role", arg)
			await _wait(walk, 6)
		"search":
			walk.scene.set("_search", arg)
			walk.scene.call("_refresh_board", true)
			await _wait(walk, 6)
		"tab":
			walk.scene.call("_select_tab", arg)
			await _wait(walk, 6)
		"fold": await _fold(walk, int(arg))
		"mypick":
			var cells: Array = walk.scene.find_children("MyPick_*", "Button", true, false)
			(cells[mini(int(arg), cells.size() - 1)] as Button).pressed.emit()
			await _wait(walk, 6)
		"measure": _measure()
		"wide": _wide_chain(walk.scene.find_child(arg, true, false) as Control if arg != "" else walk.scene as Control)


## The National Draft, opened the way the game opens it.
static func _night(walk: SceneTree, mine: int) -> void:
	var gs = walk.gs
	gs.season.round_index = gs.season.fixture.size()
	gs.season.finals = {"done": true, "premier": "GEE", "runner_up": "SYD"}
	gs.open_offseason()
	gs.begin_intake_draft()
	gs.draft_meeting_year = gs.season_year
	gs.interview_due = false
	var d = gs.draft
	var guard := 0
	var made := 0
	while not d.is_finished() and guard < 400:
		guard += 1
		if not d.is_user_turn():
			d.auto_until_user_turn()
			continue
		if made >= mine:
			break
		d.pick_for_me()
		made += 1


static func _draft_for_league(walk: SceneTree) -> void:
	var gs = walk.gs
	gs.reset()
	gs.replay_seed = 4242
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT.keys():
		gs.set_setting("seen_%s_intro" % key, true)
	gs.tutorials = false
	gs.draft = load("res://scripts/sim/Draft.gd").new(walk.db.all_players_sorted(), walk.db.active_clubs(2026).duplicate(), 12345)


static func _open_draft(walk: SceneTree) -> void:
	if walk.scene != null and is_instance_valid(walk.scene):
		walk.scene.queue_free()
		await _wait(walk, 2)
	walk.scene = load("res://scenes/DraftScene.tscn").instantiate()
	walk.root.add_child(walk.scene)
	walk.current_scene = walk.scene
	await _wait(walk, 10)


static func _league(walk: SceneTree, mine: int) -> void:
	_draft_for_league(walk)
	await _open_draft(walk)
	walk.scene.call("_on_club_chosen", walk.club)
	await _wait(walk, 8)
	var d = walk.gs.draft
	for i in mine:
		if d.is_user_turn():
			d.pick_for_me()
		if not d.is_user_turn() and not d.is_finished():
			d.auto_until_user_turn()
	walk.scene.call("_refresh")
	await _wait(walk, 8)


static func _league_end(walk: SceneTree, how: String) -> void:
	_draft_for_league(walk)
	await _open_draft(walk)
	walk.scene.call("_on_club_chosen", walk.club)
	await _wait(walk, 6)
	var d = walk.gs.draft
	var guard := 0
	while not d.is_finished() and guard < 80:
		guard += 1
		var want := ""
		if how == "ready":
			var status: Dictionary = d.position_status()
			for role in ["RUCK", "DEF", "MID", "FWD"]:
				if int((status[role] as Dictionary)["short"]) > 0:
					want = role
					break
		var board: Array = d.board(want, "", "", "overall", true)
		board = board.filter(func(p): return d.can_pick_player(p))
		if how != "ready":
			board = board.filter(func(p): return str(p["role"]) != "DEF" and str(p.get("role2", "")) != "DEF")
		if board.is_empty():
			break
		board.sort_custom(func(x, y): return d.price(x) < d.price(y))
		walk.scene.call("_on_pick", board[0])
	if how == "invalid":
		d.budget = d.spent() - 1000
	walk.scene.call("_refresh")
	await _wait(walk, 8)


static func _list(walk: SceneTree, n: int) -> void:
	var SL = load("res://scripts/state/ScoutingList.gd")
	var gs = walk.gs
	var pool: Array = gs.draft.board("", "", "", "overall", true) if gs.draft != null else SL.pool(gs)
	for i in range(mini(n, pool.size())):
		var id := str(pool[i * 2 + 1]["id"])
		if not SL.has(gs, id):
			SL.add(gs, id)


static func _open(walk: SceneTree, arg: String) -> void:
	var d = walk.gs.draft
	var id := ""
	if arg == "taken":
		for i in range(d.pick_history.size() - 1, -1, -1):
			if str(d.pick_history[i]["club"]) != str(d.user_club):
				id = str(d.pick_history[i]["player_id"])
				break
	else:
		id = str(d.board("", "", "", "overall", true)[int(arg)]["id"])
	walk.scene.call("_open_player", id)
	await _wait(walk, 8)


static func _fold(walk: SceneTree, n: int) -> void:
	var clock: int = walk.scene.call("_clock_pick")
	for i in n:
		var row: Node = walk.scene.find_child("OrderRow_%d" % (clock - 1 + i * 2), true, false)
		if row != null:
			(row as Button).pressed.emit()
	await _wait(walk, 8)


static func _wide_chain(at: Control, depth := 0) -> void:
	if at == null or not at.visible:
		return
	var least := at.get_combined_minimum_size()
	print("WIDE %s%s %s %.0f x %.0f in %.0f x %.0f %s" % ["  ".repeat(depth), at.name, at.get_class(), least.x, least.y,
			at.size.x, at.size.y, str(at.get("text")).left(40) if at.get("text") != null else ""])
	var kids: Array = at.get_children().filter(func(c): return c is Control and c.visible)
	if kids.is_empty():
		return
	if at is HBoxContainer or at is GridContainer:
		for k in kids:
			_wide_chain(k, depth + 1)
		return
	var widest: Control = kids[0]
	for k in kids:
		if k.get_combined_minimum_size().x > widest.get_combined_minimum_size().x:
			widest = k
	_wide_chain(widest, depth + 1)


static func _measure() -> void:
	var K = load("res://scripts/ui/UiKit.gd")
	for w in [["66-70", 24], ["66-70", 20], ["66-70", 18], ["66-70", 17], ["88", 24], ["Pick 27: Greater Western Sydney", 22],
			["Pick 20: Fremantle", 22], ["National Draft", 28], ["2026 National Draft", 28]]:
		print("DISPLAY %d '%s' %.0f h %.0f" % [w[1], w[0], K.DISPLAY.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1]).x, K.DISPLAY.get_height(w[1])])
	for w in [["66-70", 18], ["66-70", 16], ["Harry Ashcroft", 18], ["Christian Petracca", 18], ["Greater Western Sydney", 18],
			["You're on the clock", 16], ["Pick for me", 16], ["Pick", 16], ["Prospects", 16], ["Picks (64)", 16], ["DEF 12", 16], ["MID 13", 16]]:
		print("BOLD %d '%s' %.0f h %.0f" % [w[1], w[0], K.BOLD.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1]).x, K.BOLD.get_height(w[1])])
	for w in [["90 prospects left", 14], ["Round 1", 14], ["light 1", 13], ["covered", 13], ["small defender · 178 cm · Sandringham Dragons", 14],
			["key forward · 196 cm", 14], ["Inside Midfielder · 187 cm", 14], ["Cap left $15.8m", 14], ["Up to $1.2m this pick", 14]]:
		print("FONT %d '%s' %.0f h %.0f" % [w[1], w[0], K.FONT.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[1]).x, K.FONT.get_height(w[1])])


## A career about to choose its club, started the way the menu starts it.
static func _new_career(walk: SceneTree, kind: String) -> void:
	var gs = walk.gs
	var K = load("res://scripts/ui/UiKit.gd")
	K.club_override = ""
	var past := kind.begins_with("legacy")
	gs.reset("1990" if past else "2026")
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT.keys():
		gs.set_setting("seen_%s_intro" % key, true)
	gs.tutorials = false
	gs.interview_due = false
	if kind == "later":
		print("LATER ", gs.begin_from_history(2030))
		return
	gs.replay_seed = 4242
	gs.real_after_draft = not past and kind != "open" and not walk.db.national_draft.is_empty()
	gs.challenge = {"kind": "rebuild"} if kind == "rebuild" else {}
	if kind == "rebuild":
		gs.set_canberra(true)
	if kind.ends_with("redraft"):
		gs.begin_draft()
	else:
		gs.begin_real_lists()


static func _clubs(walk: SceneTree, kind: String) -> void:
	_new_career(walk, kind)
	await _open_draft(walk)
	await _wait(walk, 30)


static func _first(walk: SceneTree, kind: String) -> void:
	_new_career(walk, kind if kind != "" else "open")
	walk.gs.choose_real_club(walk.club)
	print("FIRST ", walk.gs.first_offseason)
	await _open_draft(walk)
