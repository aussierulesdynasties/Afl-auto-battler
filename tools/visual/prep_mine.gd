extends RefCounted
## States for the lead's own screens (ui_walk --prep). run(walk, state):
##   plan=<week>   the season stands at that week (13 = round 14, 20 = the last month, 6 = locked)
##   quiet         no press conference, card or report waiting over the hub
##   peak          Peak for September is the plan in force
##   learning      the first who can is learning another position ("@learning" in the walk)
##   report        a training report of last month, with risers, fallers and learners
##   reportfull    the same, two already learning
##   culture       things have moved the culture, over three seasons
##   results       (after weeks and open:hub) the round's results sheet; resultsall, resultsloss
##   pitch         this week's card has a coach backing one answer; clash: two who disagree
##   sacked        the season is over and the board has sacked him, three clubs with a job open;
##                 sackednew: one of them joins next year; sackedover: none; retired: he retired
##   letter        a rival board's letter waits for his answer
##   offers=<n>    rival clubs want n of our coaches
##   left=<n>      n of our coaches have left, their jobs open
##   tribunal=<weeks>/<roll>/<appeal roll>   one of ours is up on a charge (0 weeks: a fine)
##   wrap          the off-season, wrapped up; wrapours: our changes only
##   carnival, midseason, talk, talkbroken   the week's sheet of that kind
##   flag          (after open:hub) our premiership's page, still; flaglong: the longest facts, another club's
##   nothing       a page with nothing on it yet (UiParts.nothing_yet), as the stats pages hang it
##   skip=<step>/<season|home_away>   (after open:hub) the skip's survey at a step, 9 = what it asks last
static func run(walk: SceneTree, state: String) -> void:
	var gs = walk.root.get_node("GameState")
	match state.get_slice("=", 0):
		"quiet":
			gs.skip_media_conference()
			load("res://scripts/state/TrainingReport.gd").dismiss(gs)
			gs.week_events = []
		"plan":
			gs.season.round_index = int(state.get_slice("=", 1))
		"peak":
			gs.set_fitness_plan("peak")
		"learning":
			for p in gs.my_list:
				var jobs: Array = gs.open_jobs(p)
				if not jobs.is_empty():
					gs.set_player_plan(str(p["id"]), gs.LEARN_PREFIX + str(jobs[0]))
					return
		"report", "reportfull":
			_report(gs, state == "reportfull")
		"culture":
			_culture(gs)
		"pitch", "clash":
			_pitch(gs, state == "clash")
		"results", "resultsall", "resultsloss":
			await _results(walk, gs, state.trim_prefix("results"))
		"sacked", "sackednew", "sackedover", "retired":
			_sacked(gs, state)
		"letter":
			_letter(gs)
		"offers":
			_offers(gs, int(state.get_slice("=", 1)))
		"left":
			gs.staff_vacancies = [{"job": "MID", "reason": "Joel Corey left to become midfield & ruck coach at North Melbourne."},
					{"job": "FWD", "reason": "Jade Rawlings left to become forwards coach at Hawthorn."}].slice(0, int(state.get_slice("=", 1)))
		"tribunal":
			var a := state.get_slice("=", 1).split("/")
			_charged(gs, int(a[0]), float(a[1]), float(a[2]))
		"nothing":
			await _nothing(walk)
		"wrap", "wrapours":
			_wrap(gs, state == "wrap")
		"carnival":
			var M = load("res://scripts/state/MidseasonDraft.gd")
			gs.midseason = {}
			M._carnival(gs)
		"midseason":
			for p in (gs.draftee_pool as Array).slice(0, 14):
				p["draft_year"] = gs.season_year - 1
			gs.midseason = {"year": gs.season_year, "carnival": [], "carnival_seen": true, "order": [gs.my_club], "next": 0, "picks": [], "done": false}
		"talk", "talkbroken":
			var B = load("res://scripts/sim/Backing.gd")
			var kid: Dictionary = gs.my_list.filter(func(q): return B.kpi_kind(q) == "mid")[0]
			gs.backing_talk = B.talk(kid, {"state": "done" if state == "talk" else "broken", "games": 3, "played": 3 if state == "talk" else 1,
					"tot": {"disposals": 28 if state == "talk" else 9, "clearances": 2}})
		"foots":
			_foots(walk)
		"flag", "flaglong":
			await _flag(walk, gs, state == "flaglong")
		"skip":
			var bits := state.get_slice("=", 1).split("/")
			var hub = walk.current_scene
			hub._skip_to = str(bits[1])
			hub._skip_answers = load("res://scripts/sim/SkipOrders.gd").defaults(gs.club_plan)
			hub.call("_skip_show", mini(int(bits[0]), gs.skip_questions(hub._skip_to).size()))
			for i in 24:
				await walk.process_frame


## A season played out, its ladder filled in by hand, our club finishing at `place`.
static func _ended(gs, place: int) -> void:
	var codes: Array = gs.season.ladder.keys()
	codes.sort()
	codes.erase(gs.my_club)
	codes.insert(place - 1, gs.my_club)
	for i in codes.size():
		var row: Dictionary = gs.season.ladder[codes[i]]
		var w := clampi(19 - i, 2, 19)
		row["p"] = 23; row["w"] = w; row["l"] = 23 - w; row["d"] = 0
		row["pf"] = 2260 - i * 41; row["pa"] = 1700 + i * 37
	gs.season.recalc_ladder()
	gs.season.round_index = gs.season.fixture.size()
	gs.season.finals = {"week": 4, "top": codes.slice(0, 8), "slots": {}, "weeks": [], "premier": codes[0], "runner_up": codes[1], "done": true}
	gs.postseason_intro_seen = true
	gs.media_conference = {}
	gs.week_events = []


static func _sacked(gs, how: String) -> void:
	var arcs = load("res://scripts/sim/CoachArcs.gd")
	var moves = load("res://scripts/state/ClubMoves.gd")
	_ended(gs, 17)
	gs.coach_arcs = arcs.ensure(gs.coach_arcs)
	var st: Dictionary = gs.coach_arcs
	var year := int(gs.season_year)
	st["coach"]["start"] = year - 2
	for h in st["coach"]["clubs"]:
		h["from"] = year - 2
	gs.honour_roll = [{"year": year - 2, "my_club": gs.my_club, "my_record": "13-10-0", "my_finals": "Elimination final", "premier": "GEE"},
			{"year": year - 1, "my_club": gs.my_club, "my_record": "8-14-1", "premier": "BRL"},
			{"year": year, "my_club": gs.my_club, "my_record": "3-20-0", "premier": "SYD"}]
	gs.board["sacked"] = true
	st["sack"] = {"from": gs.my_club, "year": year, "heir": ""}
	st["offers"] = moves._jobs_after_sack(gs, st) if how in ["sacked", "sackednew"] else []
	if how == "sackednew":
		st["offers"][0] = moves._new_club_offer(gs, "TAS", year, 18)
	if how in ["sackedover", "retired"]:
		st["coach"]["reprieves"] = 0
	if how == "retired":
		st["coach"]["retired"] = year


static func _letter(gs) -> void:
	var arcs = load("res://scripts/sim/CoachArcs.gd")
	_ended(gs, 3)
	gs.coach_arcs = arcs.ensure(gs.coach_arcs)
	var year := int(gs.season_year)
	gs.board["history"] = [{"year": year, "met": true, "confidence": 81}]
	gs.honour_roll = [{"year": year, "my_club": gs.my_club, "my_record": "17-6-0", "my_finals": "Preliminary final", "premier": "SYD"}]
	load("res://scripts/state/ClubMoves.gd")._rival_letter(gs, gs.coach_arcs)


static func _charged(gs, weeks: int, roll: float, appeal: float) -> void:
	var p: Dictionary = gs.my_list[2]
	var row := {"side": 0, "id": str(p["id"]), "name": gs.get_node("/root/GameDB").player_display_name(p), "victim_id": "v1",
			"victim_name": "Victim", "reason": "rough conduct", "outcome": "suspension" if weeks > 0 else "fine",
			"weeks": weeks, "tribunal_roll": roll, "appeal_roll": appeal, "challenged": false, "appealed": false}
	gs._process_discipline([{"home": gs.my_club, "away": "MEL" if gs.my_club != "MEL" else "GEE", "reports": [row]}])


static func _wrap(gs, league: bool) -> void:
	var db = gs.get_node("/root/GameDB")
	gs.season.round_index = gs.season.fixture.size()
	gs.season.finals = {"done": true, "premier": "GEE", "runner_up": "SYD"}
	gs.open_offseason()
	var open: Array = gs.open_trade_offers()
	if not open.is_empty():
		gs.decline_trade_offer(int(open[0]))
	var lines := []
	var ids := []
	for e in gs.offseason_log:
		if str(e.get("kind", "")) in ["ai_trade", "offer_declined"]:
			lines.append(str(e.get("text", "")))
			ids.append(((e.get("in", []) as Array) + (e.get("out", []) as Array) + (e.get("take", []) as Array)).filter(func(x): return not str(x).begins_with("pick")))
	var ins := []
	for i in 6:
		var p: Dictionary = gs.my_list[i * 5 + 1]
		ins.append({"id": str(p["id"]), "name": db.player_display_name(p), "how": ["pick 7", "free agent", "trade", "pick 24", "father-son", "pick 61"][i]})
	var outs := []
	var others: Array = gs.season.lists[["SYD", "ESS", "ADE", "WBD"].filter(func(c): return c != gs.my_club)[0]]
	for i in 5:
		var p: Dictionary = others[i * 4 + 2]
		outs.append({"id": str(p["id"]) if i < 2 else "gone_%d" % i, "name": db.player_display_name(p),
				"how": ["signed with Sydney; compensation pick after pick 12", "trade", "retired", "delisted", "retired, medical panel"][i]})
	var stars: Array = gs.season.lists["PAD"]
	gs.fa_lost = [{"id": str(stars[3]["id"]), "name": db.player_display_name(stars[3]), "club": "PAD", "code": "fa_money"},
			{"id": str(stars[6]["id"]), "name": db.player_display_name(stars[6]), "club": "GCS", "code": "fa_wants_senior_football"}]
	gs.season_wrap = {"year": gs.season_year, "seen": false, "ins": ins, "outs": outs,
			"staff": ["Brendon Lade left: assistant coach at Richmond.", "New head of fitness: Darren Burgess."],
			"trades": lines if league else [], "trade_ids": ids if league else [],
			"league_coaches": ["Carlton: Josh Fraser replaces Michael Voss as senior coach.", "Essendon: Dean Solomon is the new senior coach."] if league else [],
			"goal": "Make the finals", "reason": "Our list ranks 9th on paper, and we finished 11th."}
	gs.almanac = [{"year": gs.season_year - 1, "story_of_the_season": "We won 11 of 23 and finished 11th. More of it follows."}]
	print("WRAP ", lines.size(), " trades: ", lines.slice(0, 4))


static func _report(gs, full: bool) -> void:
	var Rate = load("res://scripts/sim/Rating.gd")
	var risers := []; var fallers := []; var rises := []
	var words := [["One-on-one defence", 62, 65], ["Contested marking", 58, 61], ["Endurance", 74, 75], ["Forward craft", 29, 32]]
	for i in 8:
		var p: Dictionary = gs.my_list[i * 3]
		var o := int(Rate.ovr(p))
		risers.append({"id": str(p["id"]), "ovr0": o - (1 if i < 3 else 0), "ovr1": o, "points": 6, "stats": words.slice(0, 1 + i % 4)})
		if i < 3:
			rises.append([str(p["id"]), o - 1, o])
	for i in 3:
		var p: Dictionary = gs.my_list[i * 3 + 1]
		var o := int(Rate.ovr(p))
		fallers.append({"id": str(p["id"]), "ovr0": o + (1 if i < 2 else 0), "ovr1": o, "stats": [["Goalkicking", 60, 58], ["Durability", 71, 70]].slice(0, 1 + i % 2)})
	var fresh := []
	for p in gs.my_list:
		if not gs.open_jobs(p).is_empty() and fresh.size() < 2:
			fresh.append(str(p["id"]))
	gs.training_report = {"year": gs.season_year, "from": 1, "to": 4, "label": "Rounds 1-4", "risers": risers, "fallers": fallers,
			"reserves": {"count": 14, "each": 40}, "new_retrain": fresh, "dismissed": true}
	gs.last_training_report = {"label": "Round 4, beat Carlton", "count": 23, "reserves_count": 14, "auto": {"rises": rises, "traits": [], "at_pot": []}, "projects": [], "rows": []}


static func _culture(gs) -> void:
	var C = load("res://scripts/sim/Culture.gd")
	var y: int = gs.season_year
	for m in [["standards", 6, "A run of four wins", y, "Round 6"], ["standards", -4, "You kept a player who missed training", y, "Round 3"],
			["together", -8, "Two leaders asked for a trade", y - 1, "Off-season"], ["together", 5, "You backed a young captain", y, "Round 1"],
			["ambition", 7, "We played in a grand final", y - 1, "Grand final"]]:
		C.change(gs.relations, gs.my_club, str(m[0]), int(m[1]), str(m[2]), int(m[3]), str(m[4]))


static func _pitch(gs, clash: bool) -> void:
	var who: Dictionary = gs.my_list[4]
	var card: Dictionary = gs.story_card("family_homesick", who)
	card["pitch"] = {"name": "Kevin Lawson", "role": "Senior assistant", "option": 0, "line": "He is no good to us homesick"}
	if clash:
		card["clash"] = {"name": "Sam Priddis", "role": "Head of fitness", "option": 1, "line": "We need him on the park this week"}
	gs.week_events = [card]


## After "open:hub": the sheet of a round just played, as Sim the week opens it. all: the
## round without your match in front; loss: a loss with everything that can be said of it.
static func _results(walk: SceneTree, gs, how: String) -> void:
	var rows: Array = gs.last_results
	if how == "all":
		gs.last_match = {}
	if how == "loss":
		var res: Dictionary = gs.last_match
		var me := 0 if str(res["home"]) == gs.my_club else 1
		res["goals"][me] = 7; res["behinds"][me] = 11; res["goals"][1 - me] = 22; res["behinds"][1 - me] = 9
		res["score"][me] = 53; res["score"][1 - me] = 141
		var a: Dictionary = gs.my_list[7]; var b: Dictionary = gs.my_list[9]
		gs.last_injuries = [{"club": gs.my_club, "id": str(a["id"]), "kind": "Hamstring strain", "weeks": 3},
				{"club": gs.my_club, "id": str(b["id"]), "kind": "Broken collarbone", "weeks": 7}]
		gs.last_mro = [{"club": gs.my_club, "id": str(gs.my_list[3]["id"]), "name": "", "outcome": "suspension", "weeks": 2}]
	walk.current_scene.call("_show_results", rows)
	for i in 30:
		await walk.process_frame


## The premiership's page over the hub at its final frame.
static func _flag(walk: SceneTree, gs, long: bool) -> void:
	var db = walk.root.get_node("GameDB")
	var us: String = "GWS" if long else str(gs.my_club)
	var them := "NTH" if us != "NTH" else "SYD"
	var men: Array = gs.season.lists[us]
	var names := [db.player_display_name(men[3]), db.player_display_name(men[0]), db.player_display_name(men[1]), db.player_display_name(men[2])]
	gs.set_reduced_motion(true)
	load("res://scripts/ui/match/PremiershipCeremony.gd").open(walk.current_scene, {"premier": us, "loser": them, "year": gs.season_year,
			"eyebrow": "%d Grand Final" % gs.season_year, "callouts": [
			("Level with %s after extra time, 12.12 (84) apiece: premiers as the higher-ranked side." % db.club_name(them)) if long
			else "Beat %s by 27 points, 14.11 (95) to 10.8 (68)." % db.club_name(them),
			"Norm Smith Medal: %s" % names[0],
			("Captains: %s, %s and %s" % [names[1], names[2], names[3]]) if long else "Captain: %s" % names[1],
			"The club's first premiership. Ever." if long else "Back-to-back."]})
	await walk.process_frame


## Says how strongly each page on screen eases out at its foot, and into what colour.
static func _foots(walk: SceneTree) -> void:
	var kit = load("res://scripts/ui/UiKit.gd")
	for s: ScrollContainer in walk.root.find_children("*", "ScrollContainer", true, false):
		if not s.is_visible_in_tree():
			continue
		var bar := s.get_v_scroll_bar()
		print("FOOT %s: strength %.2f max %.0f page %.0f at %.0f, bar shown %s size %s at %s, scroll %s ends %.0f, ground %s" % [s.name, kit.soft_foot(s),
				bar.max_value, bar.page, bar.value, bar.visible, bar.size, bar.position, s.size, s.get_global_rect().end.y, kit._ground_of(s).to_html()])


static func _nothing(walk: SceneTree) -> void:
	var ui = load("res://scripts/ui/UiKit.gd")
	if walk.get("scene") != null and is_instance_valid(walk.get("scene")):
		walk.get("scene").queue_free()
	var page := Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = ui.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(bg)
	page.add_child(load("res://scripts/ui/ClubBackdrop.gd").new().setup(walk.root.get_node("GameState").my_club))
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	page.add_child(pad)
	var v: VBoxContainer = ui.vbox(8)
	pad.add_child(v)
	v.add_child(ui.top_bar("Season stats", true))
	var gap := Control.new()
	gap.custom_minimum_size.y = 40
	v.add_child(gap)
	walk.root.add_child(page)
	walk.set("scene", page)
	walk.current_scene = page
	var tall: float = walk.root.get_visible_rect().size.y - 16.0 - 44.0 - 40.0 - 16.0
	var body: VBoxContainer = ui.vbox(0)
	body.add_child(load("res://scripts/ui/UiParts.gd").nothing_yet("No games yet", "Every player's numbers are listed here once Round 1 is played.", tall))
	var sc: ScrollContainer = ui.scroll(body)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	for i in 20:
		await walk.process_frame


## Rival clubs want `n` of our coaches, long with us (the checks' own case: run_matchup_tests.gd).
static func _offers(gs, n: int) -> void:
	var staff: Dictionary = gs.club_staff(gs.my_club)
	gs.coach_approaches = []
	for one in [["MID", "HAW", "SA"], ["FWD", "CAR", "FWD"], ["DEF", "SYD", "DEF"]].slice(0, n):
		if staff.has(one[0]):
			staff[one[0]]["since"] = gs.season_year - 10
			gs.coach_approaches.append({"cid": str(staff[one[0]]["cid"]), "from_job": one[0], "club": one[1], "job": one[2],
					"choice": "", "kept": false, "text": ""})
