extends RefCounted
## Drafts, Combine and scouting states for the UI walk (group c). Before `open:`
## a state sets the game up; after it, a state works on the open screen.
##   night/<n>          the National Draft as the off-season opens it, on your turn after n of your picks
##   league/<n>         the League draft (redraft) for the walk's club, on your turn after n picks
##   leagueend/<how>    the League draft played out: short, ready, or invalid (over the cap)
##   nightend           the National Draft played out
##   logged             (on the open draft) matched bids and a release in the pick log
##   list/<n>           the first n prospects of the class on your scouting list
##   first/<kind>       a real-lists career's first off-season: "" with a draft after it, or legacy
##   opening            (after first) that off-season closed and its draft open, on our turn
##   clubs/<kind>       choosing a club: real, redraft, rebuild, later (2030), legacy, legacyredraft
## On the open screen:
##   back/<n>           the board as it stood n picks ago (a rival on the clock)
##   upto/<n>           the board as it stood after the draft's first n picks
##   wait               our pick made and the rivals still choosing
##   page/<key>         a page of that sheet on a small PC: ratings or season
##   pickme             Pick for me, with the night's stage when motion is on
##   open/<k>           the k-th prospect's sheet; open/taken one a rival took
##   filter/<ROLE>      a position; search/<text> the search
##   tab/<key>          pool, picks, squad, order
##   fold/<n>           the first n rows of the order in view, opened
##   mypick/<n>         the n-th of our picks on My list, tapped
##   look/<CODE>        a club looked at on Choose your club (or its waiting sheet)
##   combine/<view>/<ROLE>/<search>/<page>   the Combine: day or a test, filtered, at a page (PC)
##   trade/<what>/<n>   the pick trade sheet: empty, refused, counter, yes, full, clubs, offers (n of them), deal (with offers waiting)
##   watch/<n>          (before open:) n weeks of the scouts watching your list
##   paged              check every paged list: rows out of their column, words cut or set small, room left empty
##   bid/<how>          (before open:draft) a rival's bid on our father-son: match, short, nopick or academy
##   bidnews/<n>        n bids that touched our club, told at once
##   bidtold            the last bid of the night told (after bid/short or bid/nopick and open:draft)
##   part/<key>         the scouting page's part on a small PC at the largest text: list or class
##   moved              (before open:scouting) both reads of everyone listed were wider when they went on
##   meeting            the recruiting panel before the draft
##   beat/<k>           our k-th pick read out on the stage (beat/<k>/plain without the drawn scene)
##   rookie/<kind>      the Rookie Draft waiting on us, over the hub: "", or youth (a challenge that bars the older)
##   spots/<how>        the sheet before the draft: passing, gate, maybe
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
		"logged": await _logged(walk)
		"league": await _league(walk, int(arg))
		"leagueend": await _league_end(walk, arg)
		"list": _list(walk, int(arg))
		"clubs": await _clubs(walk, arg)
		"first": await _first(walk, arg)
		"opening": await _opening(walk)
		"upto":
			walk.scene.set("_shown_upto", int(arg))
			walk.scene.call("_refresh_shown")
			walk.scene.call("_refresh_turn")
			await _wait(walk, 6)
		"look":
			(walk.scene.find_child("Choose_" + arg, true, false) as Button).pressed.emit()
			await _wait(walk, 10)
		"back":
			var d = walk.gs.draft
			walk.scene.set("_shown_upto", maxi(0, d.pick_history.size() - int(arg)) if int(arg) > 0 else -1)
			walk.scene.call("_refresh_shown")
			walk.scene.call("_refresh_turn")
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
		"combine": await _combine(walk, a)
		"trade": await _trade(walk, arg, int(a[2]) if a.size() > 2 else 2)
		"watch":
			var SL = load("res://scripts/state/ScoutingList.gd")
			for i in int(arg):
				SL.week(walk.gs)
			walk.gs.season.round_index = maxi(int(walk.gs.season.round_index), int(arg))
		"paged": _paged(walk)
		"bid": await _bid(walk, arg)
		"bidnews": await _bid_news(walk, int(arg))
		"bidtold":
			walk.scene.set("_bids_said", maxi(0, walk.gs.draft.bids.size() - 1))
			walk.scene.call("_bid_if_due")
			await _wait(walk, 8)
		"part":
			(walk.scene.find_child("ScoutPart_" + arg, true, false) as Button).pressed.emit()
			await _wait(walk, 8)
		"moved":
			for e: Dictionary in walk.gs.scouting_list:
				for key in ["overall", "potential"]:
					var was: Array = e["first"][key]
					e["first"][key] = [int(was[0]) - 3, int(was[1]) + 3]
		"meeting":
			walk.scene.call("_show_meeting")
			await _wait(walk, 8)
		"beat": await _beat(walk, int(arg), a.size() > 2)
		"rookie": await _rookie(walk, arg)
		"spots": await _spots(walk, arg)
		"topup": await _top_up(walk, int(arg))
		"midseason":
			var gs = walk.gs
			for p in (gs.draftee_pool as Array).slice(0, 14):
				p["draft_year"] = gs.season_year - 1
			gs.midseason = {"year": gs.season_year, "carnival": [], "carnival_seen": true, "order": [gs.my_club], "next": 0, "picks": [], "done": false}
		"small":   # the longest a man's card says: a small defender
			var man: Dictionary = load("res://scripts/state/MidseasonDraft.gd").pool(walk.gs)[1]
			man.merge({"role": "DEF", "role2": "", "height_cm": 176}, true)
		"measure": _measure()
		"heights": _heights(walk.scene.find_child(arg, true, false) as Control, 0)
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


## The log's newest picks as they read after bids: ours and another club's matched, and one of ours let
## go again. (on the open draft)
static func _logged(walk: SceneTree) -> void:
	var d = walk.gs.draft
	var mine := []
	var theirs := []
	for e in d.pick_history:
		(mine if str(e["club"]) == d.user_club else theirs).append(e)
	for e in [mine[-1], theirs[-1]]:
		e["matched"] = true
	mine[-1]["bid_by"] = "NTH"
	theirs[-1]["bid_by"] = "WBD"
	theirs[-2]["matched"] = true
	theirs[-2]["bid_by"] = "NTH"
	if mine.size() > 1:
		mine[-2]["released"] = true
	walk.scene.call("_refresh_history")
	await _wait(walk, 10)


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


## How tall and wide each part of `c` is, down to six levels.
static func _heights(c: Control, deep: int) -> void:
	if c == null or not c.is_visible_in_tree() or deep > 6:
		return
	print("H %s%s %.0f x %.0f (least %.0f x %.0f) at %.0f,%.0f %s" % ["  ".repeat(deep), c.name, c.size.x, c.size.y,
			c.get_combined_minimum_size().x, c.get_combined_minimum_size().y, c.global_position.x, c.global_position.y,
			str(c.get("text")).left(30) if c.get("text") != null else ""])
	for k in c.get_children():
		if k is Control:
			_heights(k, deep + 1)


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
		# The game plays those years live now, for its pre-made histories are of an older save:
		# one of them restored as an old save is stands at the same club choice.
		var path: String = load("res://scripts/state/PremadeHistory.gd").path_for(2030, 0)
		print("LATER ", gs._restore_career(load("res://scripts/state/CareerSave.gd").read_packed(path)), " choosing ", gs.choosing_club())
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
	# The Legacy start is 1990: a club of that season takes it.
	walk.gs.choose_real_club("MEL" if kind.begins_with("legacy") else walk.club)
	print("FIRST ", walk.gs.first_offseason)
	await _open_draft(walk)


## What Start the draft does, without its loading screen; then the recruiting panel is closed.
static func _opening(walk: SceneTree) -> void:
	walk.scene.call("_close_first_offseason")
	for i in 900:
		await walk.process_frame
		if not bool(walk.scene.call("rivals_running")):
			break
	var done := walk.scene.find_child("MeetingDone", true, false) as Button
	if done != null:
		done.pressed.emit()
		await _wait(walk, 6)
	walk.scene.call("_finish_night")
	await _wait(walk, 10)
	print("OPENING ", walk.gs.draft.pick_history.size(), " made, matched ",
			walk.gs.draft.pick_history.filter(func(e): return bool(e.get("matched", false))).map(func(e): return int(e["pick"])))


static func _combine(walk: SceneTree, a: PackedStringArray) -> void:
	var ui: Node = walk.scene
	if ui.get("_combine") == null or not is_instance_valid(ui.get("_combine")):
		ui.call("_open_combine")
		await _wait(walk, 8)
	var c: Node = ui.get("_combine")
	var place: Dictionary = c.get("place")
	place["role"] = a[2] if a.size() > 2 else ""
	place["search"] = a[3] if a.size() > 3 else ""
	c.call("_open_view", a[1])
	await _wait(walk, 10)
	if a.size() > 4 and c.get("_pc"):
		place["page"] = int(a[4])
		c.call("_fill_pc_rows", a[1])
	await _wait(walk, 6)


## Words that run out of the card or the button they are on: containers inside a button do not push it
## wider, so nothing else says so.
static func _in_card(c: Control, font: Font, fs: int, where: String) -> void:
	var words: String = c.text if c is Label else ""
	if words == "":
		return
	var card: Node = c.get_parent()
	while card != null and not (card is PanelContainer or card is BaseButton or card is ScrollContainer):
		card = card.get_parent()
	if card == null or card is ScrollContainer:   # a page that scrolls: what is past its foot is on its way
		return
	var at: Rect2 = c.get_global_rect()
	var ends := at.end.x
	if c.autowrap_mode == TextServer.AUTOWRAP_OFF and c.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
		ends = at.position.x + minf(at.size.x, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var edge: Rect2 = (card as Control).get_global_rect()
	if ends > edge.end.x + 0.6 or at.position.x < edge.position.x - 0.6 or at.end.y > edge.end.y + 1.0:
		print("LAP card '%s' %s ends at %.0f, card %s  %s" % [words.left(30), at, ends, edge, where])


## Every word on the page against the room it has: a line cut or set small, a word wider than the
## paragraph it is in (it breaks in the middle), a button's or a search's words cut, and a
## heading of my own lists with nothing under it.
static func _words(walk: SceneTree) -> void:
	var view: Rect2 = walk.root.get_visible_rect()
	for c in walk.scene.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or not view.intersects(c.get_global_rect()):
			continue
		var where := str(walk.scene.get_path_to(c)).right(60)
		var font: Font = c.get_theme_font("font")
		var fs: int = c.get_theme_font_size("font_size")
		_in_card(c, font, fs, where)
		if c is Label:
			if c.text == "":
				continue
			if c.get("_small") != null and int(c.get("_small")) > 0:
				print("SMALL word '%s' set at %d  %s" % [c.text.left(40), int(c.get("_small")), where])
			if c.autowrap_mode == TextServer.AUTOWRAP_OFF:
				# A line that trims shows its "..." as soon as it is a hair too long; no allowance there.
				var need: float = font.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				var spare := 1.0 if c.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and not c.clip_text else 0.0
				if need > c.size.x + spare and not "\n" in c.text:
					print("CUT word '%s' needs %.0f has %.0f  %s" % [c.text.left(40), need, c.size.x, where])
			else:
				# A dot between two facts that the line breaks after.
				var dot: int = c.text.find(" · ")
				while dot >= 0:
					if c.get_character_bounds(dot + 3).position.y > c.get_character_bounds(dot + 1).position.y + 2.0:
						print("DOT hangs '%s'  %s" % [c.text.replace("\n", "/").left(60), where])
						break
					dot = c.text.find(" · ", dot + 1)
				for word in c.text.replace("\n", " ").split(" ", false):
					var wide: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
					if wide > c.size.x + 0.5:
						print("CUT word '%s' of '%s' needs %.0f has %.0f  %s" % [word, c.text.left(30), wide, c.size.x, where])
						break
		elif c is LineEdit:
			var said: String = c.text if c.text != "" else c.placeholder_text
			var free: float = c.size.x - c.get_theme_stylebox("normal").get_minimum_size().x
			var need: float = font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if need > free + 0.5:
				print("CUT search '%s' needs %.0f has %.0f  %s" % [said, need, free, where])
		elif c is Button and c.text != "":
			var free: float = c.size.x - c.get_theme_stylebox("normal").get_minimum_size().x
			if c is OptionButton:
				free -= c.get_theme_icon("arrow").get_width() + c.get_theme_constant("h_separation")
			var need: float = font.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if need > free + 1.0:
				print("CUT button '%s' needs %.0f has %.0f  %s" % [c.text.left(40), need, free, where])
			elif not c is OptionButton and not c.has_meta("tab") and c.size.x - need < 8.0:
				print("NEAR button '%s' %.0f in %.0f  %s" % [c.text.left(40), need, c.size.x, where])
	# Figures that share a strip: one with less room than its words need runs into the next.
	for cells in walk.scene.find_children("Figures", "Container", true, false):
		for c: Control in cells.get_children():
			if cells.is_visible_in_tree() and c.size.x < c.get_combined_minimum_size().x - 0.5:
				print("LAP figures '%s' needs %.0f has %.0f  %s" % [str(c.get_child(1).get("text")), c.get_combined_minimum_size().x,
						c.size.x, str(walk.scene.get_path_to(cells)).right(60)])
	for box in walk.scene.find_children("*", "Container", true, false):
		if not box.has_method("next_page") or not box.is_visible_in_tree():
			continue
		var seen: Array = box.rows().filter(func(r): return r.visible)
		if not seen.is_empty() and seen[-1].has_meta("with_next") and box.first + box.shown < box.total:
			print("LAP heading %s: '%s' is the last thing on its page" % [box.name, seen[-1].name])


## What the walk's own checks pass over, for these lists clip what they hold.
static func _paged(walk: SceneTree) -> void:
	_words(walk)
	var K = load("res://scripts/ui/UiKit.gd")
	var wide: bool = walk.root.get_visible_rect().size.x >= 900.0
	for box in walk.scene.find_children("*", "Container", true, false):
		if not box.has_method("next_page") or not box.is_visible_in_tree():
			continue
		var rows: Array = box.rows()
		var seen: Array = rows.filter(func(r): return r.visible)
		print("PAGED %s first %d shown %d of %d in %.0f x %.0f" % [box.name, box.first, box.shown, box.total, box.size.x, box.size.y])
		if seen.is_empty():
			continue
		var last: Control = seen[-1]
		var next: int = box.first + box.shown
		if next < rows.size():
			var free: float = box.size.y - last.position.y - last.size.y - float(box.gap)
			var need := 0.0
			var i := next
			while i < rows.size():
				need += float(rows[i].get_meta("air", 0.0)) + rows[i].get_combined_minimum_size().y
				if not rows[i].has_meta("with_next"):
					break
				i += 1
			if need <= free:
				print("LAP paged %s: %.0f free, %s needs %.0f and is left for the next page" % [box.name, free, rows[next].name, need])
		for r in seen:
			var rr: Rect2 = r.get_global_rect()
			if rr.end.y > box.get_global_rect().end.y + 1.0:
				print("LAP paged %s: %s ends at %.0f of %.0f" % [box.name, r.name, rr.end.y, box.get_global_rect().end.y])
			for l in r.find_children("*", "Label", true, false) + ([r] if r is Label else []):
				if not l.is_visible_in_tree() or l.text == "":
					continue
				var lr: Rect2 = l.get_global_rect()
				if lr.end.y > rr.end.y + 0.6 or lr.position.y < rr.position.y - 0.6 or lr.end.x > rr.end.x + 1.0:
					print("LAP paged %s: '%s' %s out of its row %s" % [box.name, l.text.left(40), lr, rr])
				if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
					var need_w: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
					if need_w > l.size.x + 1.0:
						print("CUT paged %s: '%s' needs %.0f has %.0f" % [box.name, l.text.left(40), need_w, l.size.x])
				if l.get("_small") != null and int(l.get("_small")) > 0:
					print("SMALL paged %s: '%s' set at %d" % [box.name, l.text.left(40), int(l.get("_small"))])
	# The tables that count their own rows: none may end under its room.
	for room in walk.scene.find_children("ClassRoom", "Control", true, false) + walk.scene.find_children("CombineRoom", "Control", true, false):
		if not room.is_visible_in_tree():
			continue
		var foot: float = room.get_global_rect().end.y
		var held := 0
		for r in room.find_children("*", "Control", true, false):
			if ["ClassRow_", "Prospect_", "Missed_"].any(func(s): return str(r.name).begins_with(s)):
				held += 1
				if r.get_global_rect().end.y > foot + 1.0:
					print("LAP paged %s: %s ends at %.0f of %.0f" % [room.name, r.name, r.get_global_rect().end.y, foot])
		print("PAGED %s holds %d rows in %.0f x %.0f" % [room.name, held, room.size.x, room.size.y])
	if wide and K.text_scale <= 1.0:
		for sc in walk.scene.find_children("*", "ScrollContainer", true, false):
			if sc.is_visible_in_tree() and sc.get_v_scroll_bar().visible and sc.get_v_scroll_bar().max_value > sc.get_v_scroll_bar().page + 1.0:
				print("LAP scrolls on a PC: %s holds %.0f of %.0f" % [str(walk.scene.get_path_to(sc)).left(70), sc.get_v_scroll_bar().page, sc.get_v_scroll_bar().max_value])


static func _trade(walk: SceneTree, what: String, n: int) -> void:
	var gs = walk.gs
	var d = gs.draft
	var me: String = gs.my_club
	gs.trade_offers = []
	if what in ["offers", "deal"]:
		var at: int = d.pick_index
		var pick: String = gs.pick_id(gs.season_year, int(d.pick_rounds[at]), str(d.pick_origin[at]))
		for i in range(at + 1, d.pick_sequence.size()):
			var club := str(d.pick_sequence[i])
			var picks: Array = gs.club_picks(club)
			if club == me or picks.size() < 2 or gs.trade_offers.any(func(o): return o["club"] == club):
				continue
			gs.trade_offers.append({"club": club, "give": [str(picks[0]["id"]), str(picks[-1]["id"])],
					"take": [pick], "status": "open", "night": true})
			if gs.trade_offers.size() >= n:
				break
	var up = walk.scene.find_child("TradeSheet", true, false)
	if up != null:   # closed first, as a player would
		up.find_child("TradeSheetClose", true, false).pressed.emit()
		await _wait(walk, 3)
	walk.scene.call("_on_trade_picks")
	await _wait(walk, 8)
	var sheet = walk.scene.find_child("TradeSheet", true, false).get_meta("sheet")
	var mine: Array = gs.club_picks(me).map(func(pk): return str(pk["id"]))
	match what:
		"deal": sheet.set("_own_deal", true)
		"clubs": sheet.set("_choosing", true)
		"refused", "counter", "yes", "full":
			var found := _deal_that(gs, what, mine)
			print("TRADE %s: %s" % [what, found])
			sheet.set("_club", found[0])
			sheet.set("_mine", found[1])
			sheet.set("_theirs", found[2])
			sheet.set("_side", "mine")
	sheet.call("_build")
	await _wait(walk, 8)


## A deal with the answer wanted: [the club, what we give, what we get].
static func _deal_that(gs, what: String, mine: Array) -> Array:
	for club in ["GEE", "SYD", "HAW", "CAR", "WBD", "BRL", "ADE", "MEL"]:
		if club == gs.my_club:
			continue
		var theirs: Array = gs.club_picks(club).map(func(pk): return str(pk["id"]))
		if theirs.is_empty():
			continue
		if what == "full":
			return [club, mine.slice(0, 5), theirs.slice(0, 5)]
		for m in mine:
			for t in theirs:
				var v: Dictionary = gs.evaluate_trade(club, [m], [t])
				if what == "yes" and v["ok"]:
					return [club, [m], [t]]
				if what != "yes" and not v["ok"]:
					var c: Dictionary = gs.trade_counter(club, [m], [t])
					if c.is_empty() == (what == "refused"):
						return [club, [m], [t]]
	return ["GEE", mine.slice(0, 1), []]


## A rival's bid on one of ours, waiting when the draft screen opens. `how`: match (our
## later picks pay it), short (they do not reach), nopick (none left), academy.
static func _bid(walk: SceneTree, how: String) -> void:
	var gs = walk.gs
	var draft_gd = load("res://scripts/sim/Draft.gd")
	gs.season.round_index = gs.season.fixture.size()
	gs.season.finals = {"done": true, "premier": "GEE", "runner_up": "SYD"}
	gs.open_offseason()
	for i in range(8):
		gs.my_list.pop_back()
	gs.begin_intake_draft()
	gs.draft_meeting_year = gs.season_year
	gs.interview_due = false
	var d = gs.draft
	var me: String = d.user_club
	var guard := 0
	while not d.is_finished() and guard < 300:
		var on: String = d.current_club()
		var at: bool = d.pick_index + 1 < d.pick_sequence.size() and str(d.pick_sequence[d.pick_index + 1]) == me
		if on != me and at and not d.passed_clubs.has(on) and not d._list_full(on) and not d.passed_clubs.has(me):
			break
		guard += 1
		if d.is_user_turn():
			draft_gd.hold_rivals = true
			d.pick_for_me()
			draft_gd.hold_rivals = false
		else:
			d._rival_step()
	var bidder: String = d.current_club()
	var son: Dictionary = d._best_ai_pick(bidder)
	if son.is_empty():
		print("BID none")
		return
	d.bid_ties[str(son["id"])] = {"club": me, "kind": "NGA" if how == "academy" else "FS"}
	son["tied_club"] = me
	son["tied_type"] = "NGA" if how == "academy" else "FS"
	if how != "academy":
		son["family"] = [{"id": str(gs.my_list[0]["id"]), "relation": "son of"}]
	if how in ["nopick", "short"]:   # short: only our last pick is left to pay with
		var ours: Array = range(d.pick_index + 1, d.pick_sequence.size()).filter(func(i): return str(d.pick_sequence[i]) == me)
		if how == "short":
			ours.pop_back()
		for i in ours:
			d.pick_sequence[i] = "CAR"
	draft_gd.ask_bids = true
	d._ai_pick_made(bidder, son, {})
	print("BID %s waiting %s: %s plan %s" % [how, d.bid_waiting(), str(d.pending_bid), str(d.match_plan(me, son, int(d.pending_bid.get("pick", 1)) - 1))])


## `n` bids told at once: ours kept, then ours let go, then our bid on another's matched.
static func _bid_news(walk: SceneTree, n: int) -> void:
	var d = walk.gs.draft
	var me: String = d.user_club
	var men: Array = d.board("", "", "", "overall", true)
	var told := [{"id": str(men[3]["id"]), "bidder": "CAR", "pick": 12, "kind": "FS", "club": me, "matched": true, "why": "matched", "pays": [28, 36], "price": 1140, "short": 0},
			{"id": str(men[5]["id"]), "bidder": me, "pick": 14, "kind": "academy", "club": "SYD", "matched": true, "why": "matched", "pays": [31], "price": 900, "short": 0},
			{"id": str(men[7]["id"]), "bidder": "HAW", "pick": 22, "kind": "FS", "club": me, "matched": false, "why": "no_points", "pays": [], "price": 700, "short": 120}]
	for b in told.slice(0, n):
		d.bids.append(b)
	walk.scene.set("_bids_said", d.bids.size() - n)
	walk.scene.call("_bid_if_due")
	await _wait(walk, 8)


## Our `k`-th pick of the night read out on the stage; `plain` without the drawn scene.
static func _beat(walk: SceneTree, k: int, plain: bool) -> void:
	var gs = walk.gs
	gs.set_setting("vignettes", not plain)
	var mine: Array = gs.draft.pick_history.filter(func(e): return str(e["club"]) == str(gs.draft.user_club))
	if mine.is_empty():
		print("BEAT none")
		return
	walk.scene.call("_show_beat", mine[clampi(k, 0, mine.size() - 1)])
	(walk.scene.get("_beat_timer") as Timer).stop()
	await _wait(walk, 30)


## The Rookie Draft, our turn, over the screen that opens it.
static func _rookie(walk: SceneTree, kind: String) -> void:
	var gs = walk.gs
	gs.season.round_index = gs.season.fixture.size()
	gs.season.finals = {"done": true, "premier": "GEE", "runner_up": "SYD"}
	gs.open_offseason()
	gs.begin_intake_draft()
	var d = gs.draft
	var guard := 0
	while not d.is_finished() and guard < 400:
		guard += 1
		var c: Dictionary = d._best_ai_pick(d.current_club())
		if c.is_empty() or not d._draft_pick(d.current_club(), c):
			d._skip_current_pick()
	gs.finish_intake_draft()
	if gs.needs_season_wrap():
		gs.begin_season_from_wrap()
	if kind == "youth":   # one of the eight is too old for it
		gs.challenge = {"kind": "youth"}
		load("res://scripts/state/MidseasonDraft.gd").pool(gs)[2]["age"] = 27.0
	print("ROOKIE waiting ", load("res://scripts/state/RookieList.gd").waiting(gs), " preseason ", gs.preseason_active())
	await _wait(walk, 2)


## The sheet before the draft over the open screen, with a list that leaves picks no spot.
static func _spots(walk: SceneTree, how: String) -> void:
	var gs = walk.gs
	var rl = load("res://scripts/state/RookieList.gd")
	gs.season.round_index = gs.season.fixture.size()
	gs.season.finals = {"done": true, "premier": "CAR", "runner_up": "ESS"}
	gs.open_offseason()
	if how != "maybe":
		for p in gs.my_list:
			p["contract_years"] = 3
	# Padded with men who stay until so few spots are open.
	var stay: Array = gs.my_list.filter(func(p): return not gs.retiring_now(p) and not rl.is_rookie(p))
	var want: int = rl.senior_spots() - {"passing": 3, "gate": 1, "maybe": 4}.get(how, 2)
	var n := 0
	while int(gs.draft_list_spots()["held"]) < want and n < 40:
		var copy: Dictionary = (stay[n % stay.size()] as Dictionary).duplicate(true)
		copy["id"] = "pad_%d" % n
		gs.my_list.append(copy)
		n += 1
	print("SPOTS ", gs.draft_list_spots(), " | ", gs.draft_room_line())
	load("res://scripts/ui/DraftSpotsSheet.gd").open(walk.scene, func(): pass)
	await _wait(walk, 8)


## Ten top-up places for our banned players, `n` of them signed (then open:hub).
static func _top_up(walk: SceneTree, n: int) -> void:
	var gs = walk.gs
	var events = load("res://scripts/sim/YearEvents.gd")
	for p in (gs.draftee_pool as Array).slice(0, 12):
		p["draft_year"] = gs.season_year - 1
	events.state(gs)["top_up"] = {"year": gs.season_year, "club": gs.my_club, "left": 10, "most": 10, "signed": []}
	for i in n:
		events.sign_top_up(gs, str(load("res://scripts/state/MidseasonDraft.gd").pool(gs)[0]["id"]))
	await _wait(walk, 2)
