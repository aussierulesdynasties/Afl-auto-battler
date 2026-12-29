extends RefCounted
## Match day's states for the UI walk (group e). On the capture branch the old engine plays the matches and every state
## is also written down (<out>_<name>.state); on this PC, where no match can be played, the same states are put back
## from those records (DIR), so the screens can be checked headless with the match engine off.
## States (step prep:<state>):
##   match/<VS>/<n>        your next match, against VS, with n quarters played (0-3); then open:match
##   ft/<VS>/<how>         a played match to look back on: win, loss, draw, close; then open:match
##   gf/<VS>/<how>         the same as a Grand Final; qf/... as a Qualifying Final
##   start                 on the open match: Start pressed
##   live/<n>              play on until the n-th event of the match has been shown
##   call/<n>              play on until a call comes up, n-th try (engine only)
##   shot/<band>           the set-shot call from that spot (engine only)
##   moment/<kind>[/plain] on the open match at a break: a call put up by hand, with its scene or (plain) as a card:
##                         bounce, run, hot, set_shot
##   hurt                  two of the side hurt, one named in it
##   week                  after ft: what the week adds to full time (two hurt in it, one cleared, three better)
##   quiet                 no first-match notes
##   score                 on the open match: the board shows the score the match stands at
##   draw/<name>           the screen written down for _mock/draw.py (this PC only)
##   fullest[/cover]       before open:match: the break with the most to say. Both sides play a loose man, ours the back with
##                         the longest name and twelve intercepts, a man is named in each job to play through, and with
##                         cover a forward is on their loose man
##   fit/<name>            how much each page on the screen holds against the room it has (printed)
##   state/pick            the state league's club picker, as the title leaves it; then open:state_pick
##   state/<CODE>/<n>      coach of that state club with n AFL weeks behind him, his league's rounds filled by its own quick
##                         model (never the match engine); then open:state_hub
##   state/<CODE>/<phase>  the same after his season: wait, new, letter, stayed, offers, over, joins; record (four seasons)
##   chem/<n>[/<value>]    before open:selection: the n men of our side with the longest names came from other clubs and one
##                         more is a draftee, all with the chemistry of Round 1 (70) or of <value>
##   board/<what>          on a team board (Team selection, Best 23): raise or drop the list; in (the first of those not
##                         picked comes in for the full forward), swap (centre and full forward), refuse (a hurt man)

const DIR := "D:/Temp/claude/s/306454430378/scratchpad/capbranch/prep/e_states/"


static func _on() -> bool:
	return bool(load("res://scripts/sim/MatchSim.gd").ENGINE_ON)


static func run(walk: SceneTree, state: String) -> void:
	var p := state.split("/")
	match p[0]:
		"match": await _match(walk, p[1], int(p[2]))
		"ft": await _full_time(walk, p[1], p[2], "", "")
		"gf": await _full_time(walk, p[1], p[2], "GF", "Grand Final")
		"qf": await _full_time(walk, p[1], p[2], "QF1", "Qualifying Final")
		"start":
			var go: Button = walk.scene.find_child("StartQuarter", true, false)
			if go != null:
				go.pressed.emit()
			await _wait(walk, 10)
		"live": await _live(walk, int(p[1]))
		"call": await _call(walk, int(p[1]))
		"shot": await _set_shot(walk, p[1])
		"moment": await _moment(walk, p[1], p.size() > 2 and p[2] == "plain")
		"quiet":
			for k in ["momentum", "coach_box", "selection", "match_preview"]:
				walk.gs.set_setting("seen_%s_intro" % k, true)
		"hurt": _hurt(walk)
		"week": _week(walk)
		"news": _news(walk, int(p[1]) if p.size() > 1 else 3)
		"score": await _score(walk)
		"draw": await load("D:/Temp/claude/uih/e/_mock/dump.gd").run(walk, p[1])
		"texts": _texts(walk)
		"feed": _feed(walk)
		"minder": _minder(walk)
		"state": await _state(walk, p[1], p[2] if p.size() > 2 else "")
		"fullest": _fullest(walk, p.size() > 1 and p[1] == "cover")
		"fit": await _fit(walk, p[1] if p.size() > 1 else "")
		"board": await _board(walk, p[1])
		"autopick":
			walk.scene._apply_strategy("best")
			await _wait(walk, 30)
		"chem": _chem(walk, int(p[1]), float(p[2]) if p.size() > 2 else 70.0)
		"resort":
			# Every list of rows that fit (UiParts.FitRows) says what it holds, then looks at its rows again: a probe.
			# With "/again" the rows out of sight are asked for their heights afresh first.
			for n in walk.root.find_children("*", "Container", true, false):
				if n.has_method("closing") and n.has_method("brief"):
					if p.size() > 1:
						for c in n.get_children():
							if not (c as Control).visible:
								for k in c.find_children("*", "Control", true, false):
									(k as Control).update_minimum_size()
					print("ROWS in %s size %s seen %s short %s" % [n.get_parent().get_parent().name, n.size, n.is_visible_in_tree(), n.short])
					for c in n.get_children():
						print("ROWS   %s %s shown %s size %s least %s" % [c.get_class(), c.name, c.visible, c.size, c.get_combined_minimum_size()])
					n.queue_sort()


## New men in our side: `n` from other clubs, the longest names first, and one draftee.
static func _chem(walk: SceneTree, n: int, value: float) -> void:
	var tf = load("res://scripts/sim/TeamFamiliarity.gd")
	var men: Array = walk.gs.familiarity_side().duplicate()
	men.sort_custom(func(a, b): return walk.db.player_display_name(a).length() > walk.db.player_display_name(b).length())
	for i in mini(n + (1 if n > 0 else 0), men.size()):
		var man: Dictionary = walk.gs.list_player(str(men[i]["id"]))
		if i < n:
			tf.arrive_club(man)
		else:
			tf.arrive_draftee(man)
		man["team_fam"] = value


## The board as the played quarters left it: a screen opened at a break has shown no event yet.
static func _score(walk: SceneTree) -> void:
	var m = walk.scene
	var teams: Array = m._res.get("quarter_teams", [])
	var n := teams.size()
	var g := [0, 0]
	var b := [0, 0]
	for i in n:
		for side in 2:
			g[side] += int(m._res["q_goals"][i][side])
			b[side] += int(m._res["q_behinds"][i][side])
	m._shown_goals = g
	m._shown_behinds = b
	m._shown_q = maxi(1, n)
	m._live_break = n
	if n > 0:
		for side in 2:
			m._live_i50[side] = int(round(float((teams[n - 1]["team"][side] as Dictionary).get("inside50", 0.0))))
	# The feed as those quarters left it.
	var sim = walk.gs.pending_sim
	if sim != null and m._feed.get_child_count() == 0:
		for ev in sim.events:
			m._feed_add(ev)
	m._paint_scoreboard()
	m._paint_live_stats()
	await _wait(walk, 8)


static func _wait(walk: SceneTree, n: int) -> void:
	for i in n:
		await walk.process_frame


## Your club and VS drawn together in the coming round: the two other clubs play each other.
static func _pair(walk: SceneTree, vs: String) -> void:
	var gs = walk.gs
	var me := str(gs.my_club)
	var round_matches: Array = gs.season.fixture[gs.season.round_index]
	var mine := {}
	var theirs := {}
	for m in round_matches:
		if m["home"] == me or m["away"] == me:
			mine = m
		elif m["home"] == vs or m["away"] == vs:
			theirs = m
	if mine.is_empty() or mine["home"] == vs or mine["away"] == vs or theirs.is_empty():
		return
	var side := "away" if mine["home"] == me else "home"
	var out := str(mine[side])
	mine[side] = vs
	theirs["home" if theirs["home"] == vs else "away"] = out


## prepare_interactive_match without the round's other matches: the same sides, seed and day.
static func _prepare(walk: SceneTree, vs: String, seed_n := 99) -> void:
	var gs = walk.gs
	_pair(walk, vs)
	if gs.pending_sim != null:
		gs._clear_pending()
	gs._refresh_coach_tactics()
	gs._settle_usual_plans()
	gs._stamp_conditioning()
	var s = gs.season
	for m in s.fixture[s.round_index]:
		if m["home"] == gs.my_club or m["away"] == gs.my_club:
			gs.pending_match = {"home": m["home"], "away": m["away"], "round": s.round_index + 1, "label": s.round_label(s.round_index)}
	var h := str(gs.pending_match["home"])
	var a := str(gs.pending_match["away"])
	gs._pending_build = {"at_home": s.round_at_home(s.round_index, h, a), "seed": s.next_seed(seed_n), "finals": false,
			"weather": s.weather_day(h, a, s.round_index)}
	gs._build_pending_sim()
	gs.pending_phase = "regular"
	gs.pending_label = str(gs.pending_match["label"])
	gs.last_results = []
	gs.last_match = {}


## Everything a match holds that can be written down (its squads by id, not the players themselves).
static func _record(sim) -> Dictionary:
	var out := {}
	for q in sim.get_property_list():
		if (int(q["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0 or str(q["name"]) == "squads":
			continue
		var v = sim.get(q["name"])
		if v is Object or v is Callable or v == null:
			continue
		out[str(q["name"])] = v
	out["#ground"] = [sim.squads[0].ground.map(func(x): return str(x["id"])), sim.squads[1].ground.map(func(x): return str(x["id"]))]
	out["#bench"] = [sim.squads[0].bench.map(func(x): return str(x["id"])), sim.squads[1].bench.map(func(x): return str(x["id"]))]
	return out


static func _put_back(sim, rec: Dictionary) -> void:
	for side in 2:
		var by := {}
		for x in sim.squads[side].ground + sim.squads[side].bench:
			by[str(x["id"])] = x
		var g: Array = (rec["#ground"][side] as Array).filter(func(i): return by.has(i)).map(func(i): return by[i])
		var b: Array = (rec["#bench"][side] as Array).filter(func(i): return by.has(i)).map(func(i): return by[i])
		sim.squads[side].ground.assign(g)
		sim.squads[side].bench.assign(b)
	for k in rec:
		if not str(k).begins_with("#") and k in sim:
			sim.set(k, rec[k])


static func _keep(walk: SceneTree, name: String, what: Dictionary) -> void:
	var f := FileAccess.open("%s_%s.state" % [walk.out, name], FileAccess.WRITE)
	if f != null:
		f.store_string(var_to_str(what))


static func _kept(name: String) -> Dictionary:
	var f := FileAccess.open(DIR + name + ".state", FileAccess.READ)
	if f == null:
		print("MISSING state ", name)
		return {}
	return str_to_var(f.get_as_text())


static func _match(walk: SceneTree, vs: String, n: int) -> void:
	_prepare(walk, vs)
	var name := "%s_%s_q%d" % [walk.gs.my_club, vs, n]
	if n == 0:
		return
	if _on():
		for i in n:
			walk.gs.pending_sim.run_quarter()
		_keep(walk, name, _record(walk.gs.pending_sim))
	else:
		var rec := _kept(name)
		if not rec.is_empty():
			_put_back(walk.gs.pending_sim, rec)


static func _full_time(walk: SceneTree, vs: String, how: String, tag: String, label: String) -> void:
	var gs = walk.gs
	var name := "%s_%s_%s" % [gs.my_club, vs, how]
	_prepare(walk, vs)
	var me := 0 if str(gs.pending_match["home"]) == str(gs.my_club) else 1
	var res := {}
	if _on():
		for t in 40:
			_prepare(walk, vs, 100 + t)
			for i in 4:
				gs.pending_sim.run_quarter()
			var r: Dictionary = gs.pending_sim.result()
			var by := int(r["score"][me]) - int(r["score"][1 - me])
			if (how == "win" and by >= 13) or (how == "loss" and by <= -13) or (how == "close" and by > 0 and by <= 6) \
					or (how == "draw" and absi(by) <= 4):
				res = r
				break
		if res.is_empty():
			print("MISSING result ", name)
			res = gs.pending_sim.result()
		if how == "draw":
			_level(res)
		res = res.duplicate(true)
		_keep(walk, name, res)
	else:
		res = _kept(name)
		if res.is_empty():
			return
	res["round"] = int(gs.pending_match["round"])
	res["label"] = str(gs.pending_match["label"]) if label == "" else label
	if tag != "":
		res["tag"] = tag
	gs._clear_pending()
	gs.last_match = res
	gs.last_results = [res]
	gs.last_pos_before = gs.my_position()
	gs.last_phase = "regular"
	gs.last_label = str(res["label"])
	gs.review_requested = true


## A close match made level by behinds in the last quarter (the one state the dice rarely give).
static func _level(res: Dictionary) -> void:
	var by := int(res["score"][0]) - int(res["score"][1])
	var low := 0 if by < 0 else 1
	for i in absi(by):
		res["behinds"][low] += 1
		res["score"][low] += 1
		res["q_behinds"][3][low] += 1
		res["quarters"][3][low] += 1
	res["winner"] = -1
	res["margin"] = 0


## Plays on, answering no call, until `upto` events have been shown or the break comes. Without the engine the recorded
## quarter's events are shown to the screen one by one.
static func _live(walk: SceneTree, upto: int) -> void:
	var m = walk.scene
	if not _on():
		var vs := str(m._res["away"]) if str(m._res["home"]) == str(walk.gs.my_club) else str(m._res["home"])
		var rec := _kept("%s_%s_q1" % [walk.gs.my_club, vs])
		if m.find_child("CoachBox", true, false) != null:
			m._close_coach()
		var n := 0
		for ev in rec.get("events", []):
			if n >= upto:
				break
			n += 1
			m._on_event(ev)
		await _wait(walk, 10)
		return
	await run(walk, "start")
	var pitch = m.get("_pitch")
	var sim = walk.gs.pending_sim
	pitch.set_speed(4.0)
	var guard := 0
	while guard < 5000 and m.find_child("CoachBox", true, false) == null and int(m.get("_playback_event_index")) < upto:
		guard += 1
		var mo = m.get("_moment_overlay")
		if mo != null and is_instance_valid(mo) and not sim.pending_moment.is_empty():
			m.call("_on_moment_choice", int(sim.pending_moment.get("default", 0)))
			await _wait(walk, 2)
			continue
		if pitch.playing:
			pitch._process(0.1)
		await walk.process_frame
	await _wait(walk, 8)


## Plays on until the n-th call is up.
static func _call(walk: SceneTree, nth: int) -> void:
	if not _on():
		return
	var m = walk.scene
	await run(walk, "start")
	var pitch = m.get("_pitch")
	var sim = walk.gs.pending_sim
	pitch.set_speed(4.0)
	var seen := 0
	var guard := 0
	while guard < 9000:
		guard += 1
		var mo = m.get("_moment_overlay")
		if mo != null and is_instance_valid(mo) and not sim.pending_moment.is_empty():
			seen += 1
			if seen >= nth:
				await _wait(walk, 40)
				print("CALL ", sim.pending_moment.get("kind", ""), " ", sim.pending_moment.get("key", ""))
				return
			m.call("_on_moment_choice", int(sim.pending_moment.get("default", 0)))
			await _wait(walk, 2)
			continue
		if m.find_child("CoachBox", true, false) != null:
			await run(walk, "start")
			continue
		if pitch.playing:
			pitch._process(0.1)
		await walk.process_frame
	print("MISSING call ", nth)


## The set-shot call from one of the spots the match kicks from (capture_set_shot.gd's own way).
static func _set_shot(walk: SceneTree, key: String) -> void:
	if not _on():
		return
	var m = walk.scene
	await run(walk, "start")
	m.set("_skipping", true)
	m.get("_pitch").release_all()
	m.set("_skipping", false)
	var sim = walk.gs.pending_sim
	var me := int(m.get("_my_side"))
	var mine: Array = sim.squads[me].ground
	var theirs: Array = sim.squads[1 - me].ground
	var shooter: Dictionary = mine.filter(func(p): return str(p["role"]) == "FWD")[0]
	var feeder: Dictionary = mine.filter(func(p): return str(p["role"]) == "MID")[0]
	var defender: Dictionary = theirs.filter(func(p): return str(p["role"]) == "DEF")[0]
	var band := {}
	for b in load("res://scripts/sim/MatchSim.gd").set_bands(0.34):
		if str(b["key"]) == key:
			band = b
	sim.pending_moment = {}
	sim.moment_side = me
	var goal_line := float((load("res://scripts/sim/Ratings.gd") as GDScript).get_script_constant_map()["T"]["goal_line"])
	sim._offer_set_shot(me, (1.0 if me == 0 else -1.0) * (goal_line - float(band["metres"])), shooter, defender, band, feeder)
	m.call("_show_moment")
	await _wait(walk, 60)


## A call put up by hand over a match at a break. MatchSim writes the calls it can with the engine off; the set shot,
## which only a match being played offers, is written here with GateOdds' own lines.
static func _moment(walk: SceneTree, kind: String, plain: bool) -> void:
	var gs = walk.gs
	var m = walk.scene
	var sim = gs.pending_sim
	var me := int(m.get("_my_side"))
	gs.set_vignettes_on(not plain)
	m._close_coach()
	sim.pending_moment = {}
	sim.moment_side = me
	var GO = load("res://scripts/sim/GateOdds.gd")
	match kind:
		"bounce":
			sim._fire_bounce(sim.score(me) - sim.score(1 - me))
		"run":
			sim._fire_run_moves(3)
		"hot":
			sim.set("_moments_this_q", 0)
			sim.set("_last_moment_chain", -1000)
			sim.set("_run", [0, 0])
			sim.tactics[me]["tag_id"] = ""
			var MS = load("res://scripts/sim/MatchSim.gd")
			for p in sim.squads[1 - me].ground:
				if MS.taggable(p):
					sim.player_stats[str(p["id"])] = {"goals": 3.0, "disposals": 11.0}
					break
			sim.call("_boundary_moment")
		"set_shot":
			var fwd: Array = sim.squads[me].ground.filter(func(p): return str(p["role"]) == "FWD")
			var db = walk.root.get_node("GameDB")
			var who := str(db.player_display_name(fwd[0]))
			var mate := str(db.player_display_name(fwd[1]))
			var opts := [
				{"key": "shoot", "label": "Take the shot", "goal": 0.72, "behind": 0.19},
				{"key": "pass", "label": "Play on to %s" % mate, "pass": 0.5, "mate_goal": 0.64},
				{"key": "bomb", "label": "Bomb it to the goal square", "goal": 0.3, "behind": 0.22, "show_goal": 0.3, "show_behind": 0.22}]
			for o in opts:
				var l: Array = GO.set_shot_lines(o)
				o["gain"] = l[0]
				o["cost"] = l[1]
			sim.pending_moment = {"kind": "set_shot", "player_id": str(fwd[0]["id"]), "default": 0, "q": sim.current_quarter - 1, "min": 40,
					"title": "%s marks from 35 metres, straight in front" % who,
					"text": "Your call. %s is a fair kick for goal, and he is fresh." % who, "options": opts}
	if sim.pending_moment.is_empty():
		print("MISSING moment ", kind)
		return
	print("MOMENT ", kind, " ", sim.pending_moment)
	m.call("_show_moment")
	await _wait(walk, 4)
	for v in ["DecisionVignette", "StoppageVignette"]:
		var scene = m.find_child(v, true, false)
		if scene != null:
			scene.finish_now()
	await _wait(walk, 40)


static func _hurt(walk: SceneTree) -> void:
	var gs = walk.gs
	var side: Dictionary = gs.current_side()
	for at in [["MID", 1], ["DEF", 3]]:
		var ids: Array = side.get(at[0], [])
		if ids.size() > int(at[1]):
			var man = gs.list_player(str(ids[int(at[1])]))
			man["injury_weeks"] = 3
			man["injury_kind"] = "hamstring"


## What the week adds to full time: two of ours hurt in the match, one the medical panel cleared, three better.
static func _week(walk: SceneTree) -> void:
	var gs = walk.gs
	var db = walk.root.get_node("GameDB")
	var side: Dictionary = gs.current_side()
	gs.last_injuries = []
	for at in [["MID", 1, "hamstring", 3], ["DEF", 3, "ankle", 1]]:
		var ids: Array = side.get(at[0], [])
		if ids.size() > int(at[1]):
			gs.last_injuries.append({"id": str(ids[int(at[1])]), "club": gs.my_club, "kind": at[2], "weeks": at[3]})
	var fwd: Array = side.get("FWD", [])
	if fwd.size() > 1:
		gs.last_medical = [{"club": gs.my_club, "name": db.player_display_name(gs.list_player(str(fwd[1]))), "cleared": true, "pct": 80}]
	gs.last_training_report = {"home": gs.last_match.get("home", ""), "away": gs.last_match.get("away", ""),
			"auto": {"rises": [{}, {}, {}]}}


## A week with news of ours: our best man hurt, and `n` men out of last week's side (hurt, left out,
## suspended, rested), so `n` others in for them.
static func _news(walk: SceneTree, n: int) -> void:
	var gs = walk.gs
	var rating = load("res://scripts/sim/Rating.gd")
	var best: Dictionary = gs.my_list[0]
	for p in gs.my_list:
		if rating.ovr(p, 64) > rating.ovr(best, 64):
			best = p
	best["injury_weeks"] = 4
	var side: Dictionary = gs.current_side()
	var now := []
	for k in side:
		for id in side[k]:
			now.append(str(id))
	var out: Array = gs.my_list.filter(func(p): return not now.has(str(p["id"])) and int(p.get("injury_weeks", 0)) == 0 and p != best)
	out.sort_custom(func(a, b): return rating.ovr(a, 64) > rating.ovr(b, 64))
	var last := now.duplicate()
	for i in mini(n, out.size()):
		last.erase(now[3 + i * 4])
		last.append(str(out[i]["id"]))
		match i % 4:
			0:
				out[i]["injury_weeks"] = 3
			2:
				out[i]["suspension_weeks"] = 1
			3:
				out[i]["rested"] = true
	gs.last_side = last
	print("NEWS ", gs.my_week_notes().map(func(f): return f["text"]), " | ", gs.week_changes_text())


## Every option of every call with what it gains and costs, printed (to size the option rows).
static func _texts(walk: SceneTree) -> void:
	var gs = walk.gs
	var sim = gs.pending_sim
	var me := 0 if str(gs.pending_match["home"]) == str(gs.my_club) else 1
	var CR = load("res://scripts/sim/CoachReport.gd")
	var GO = load("res://scripts/sim/GateOdds.gd")
	var MN = load("res://scripts/ui/match/MatchNotes.gd")
	for k in ["balanced", "attacking", "defensive", "contest", "controlled"]:
		print("PLAN ", k, " | ", CR.plan_label(k), " | ", CR.plan_parts(k), " | ", GO.plan_texts_for(sim.squads[me], k, "perfect"), " | ", gs.plan_fit_short(sim.squads[me].ground, k), " | ", gs.plan_known_line(k))
	for k in ["steady", "fire_up", "calm", "heat"]:
		print("PEP ", k, " | ", GO.pep_texts(k))
	var spare = sim._roaming_interceptor(1 - me) if sim.has_method("_roaming_interceptor") else {}
	var g: Array = sim.squads[me].ground
	for k in ["man", "loose", "cover", "both"]:
		print("DEF ", k, " | ", GO.defence_texts(k, g[0], g[1], spare if not spare.is_empty() else g[2]), " | ", MN.defence_setup_line(k, "Aaaa", "Bbbb", "Cccc"))
	for k in ["focus_mid", "focus_fwd", "focus_def"]:
		print("FOCUS ", k, " | ", GO.focus_texts(k, "Caleb Serong"), " | ", GO.focus_texts(k, ""))
	print("TAG ", GO.tag_break_texts("Finn Callaghan", "Hayden Young", 21, 29), " | ", GO.tag_break_texts("", "", 0, 0, "", "Finn Callaghan", 29))
	var BT = load("res://scripts/sim/BreakTalks.gd")
	print("SIT ", BT.gate_texts("sit", 1, "Serong"), BT.edge_lines("sit", 1.0, "", 60))
	print("SPEECH ", BT.gate_texts("speech", 0))
	print("SKIP ", GO.skip_line(1), " || ", GO.skip_line(2))


## Where the feed stands, printed: its place, its range, its rows (to see why it does not end on its newest line).
static func _feed(walk: SceneTree) -> void:
	var m = walk.scene
	var sc: ScrollContainer = m._feed_scroll
	var bar := sc.get_v_scroll_bar()
	print("FEED at ", sc.scroll_vertical, " of ", bar.max_value, " page ", bar.page, " | scroll ", sc.size, " | feed ", m._feed.size, " min ", m._feed.get_combined_minimum_size(),
			" gap ", m._feed.get_theme_constant("separation"), " | round ", m._feed_round)
	for i in range(maxi(0, m._feed.get_child_count() - 6), m._feed.get_child_count()):
		var c: Control = m._feed.get_child(i)
		print("   ", c.name, " y ", c.position.y, " h ", c.size.y, " min ", c.get_combined_minimum_size().y, " a ", c.modulate.a)


## Your forward sent to their loose defender from the first bounce (after "match", before the match opens), so
## a break says how the two are going.
static func _minder(walk: SceneTree) -> void:
	var sim = walk.gs.pending_sim
	var me := int(sim.moment_side)
	var mu = load("res://scripts/sim/Matchups.gd")
	var spare: Dictionary = sim._roaming_interceptor(1 - me)
	if spare.is_empty():
		spare = mu.best_interceptor((sim.squads[1 - me] as Object).ground, 0.0)
		sim.set_interceptor(1 - me, str(spare.get("id", "")), false)
	var df: Dictionary = mu.minder_candidates((sim.squads[me] as Object).ground)[0]
	var t: Dictionary = (sim.tactics[me] as Dictionary).duplicate()
	t["spare_accountable"] = true
	t["spare_minder_id"] = str(df["id"])
	sim.set_tactics(me, t)


## Every page on the screen with the height it holds and the height it shows, printed: more than it shows, it scrolls.
static func _fit(walk: SceneTree, name: String) -> void:
	await _wait(walk, 4)
	for n in walk.root.find_children("*", "ScrollContainer", true, false):
		var s := n as ScrollContainer
		if not s.is_visible_in_tree() or s.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			continue
		var held := 0.0
		for c in s.get_children():
			if c is Control and (c as Control).visible and not (c is ScrollBar):
				held = maxf(held, (c as Control).size.y)
		print("FIT %s %s holds %d of %d%s" % [name, s.name, int(held), int(s.size.y), "  SCROLLS" if held > s.size.y + 1.0 else ""])
		if name.ends_with("_tree") and held > s.size.y + 1.0:
			_tree(s, 0)


## Every control in `n` down five steps: its height and the least it asks for.
static func _tree(n: Node, deep: int) -> void:
	for c in n.get_children():
		if c is Control and (c as Control).visible:
			var k := c as Control
			print("TREE %s%s %s size %.0fx%.0f at %.0f least %.0f" % ["  ".repeat(deep), k.get_class(), k.name, k.size.x, k.size.y,
					k.position.y, k.get_combined_minimum_size().y])
			if deep < 5:
				_tree(c, deep + 1)


## A team board's own moves, as taps make them.
static func _board(walk: SceneTree, what: String) -> void:
	var tb = walk.scene.find_child("TeamBuilder", true, false)
	if tb == null:
		for n in walk.scene.find_children("*", "BoxContainer", true, false):
			if n.has_method("set_raised"):
				tb = n
	if tb == null:
		print("MISSING board ", what)
		return
	var side: Dictionary = tb.side()
	var ff := str(side["FWD"][0])
	var out := ""
	for p in tb.get("_list"):
		var id := str(p["id"])
		var fit := int(p.get("injury_weeks", 0)) == 0 and int(p.get("suspension_weeks", 0)) == 0
		if tb.call("_where", id).is_empty() and (fit or what == "refuse") and out == "":
			out = id
	match what:
		"raise": tb.set_raised(true, false)
		"drop": tb.set_raised(false, false)
		"in":
			tb.call("_tap", ff, "FWD:0")
			tb.call("_tap", out, "")
		"swap":
			tb.call("_tap", str(side["MID"][0]), "MID:0")
			tb.call("_tap", ff, "FWD:0")
		"refuse":
			for p in tb.get("_list"):
				if str(p["id"]) == out:
					p["injury_weeks"] = 3
			tb.call("_tap", ff, "FWD:0")
			tb.call("_tap", out, "")
	print("BOARD ", what, " pitch ", tb.get("_pitch").size, " plate ", tb.get("_one"), " name ", tb.get("_name_fs"), " gap ", tb.get("_gap"),
			" bench ", tb.get("_bench_h"), " layouts ", tb.get("layouts"), " rows ", tb.get("_row_cols"), " slim ", tb.get("_slim"), " ", tb.get("_row_h"))
	await _wait(walk, 12)


## The break with the most to say (see the list at the top).
static func _fullest(walk: SceneTree, cover: bool) -> void:
	var sim = walk.gs.pending_sim
	var me := int(sim.moment_side)
	var mu = load("res://scripts/sim/Matchups.gd")
	var db = walk.root.get_node("GameDB")
	var ms = load("res://scripts/sim/MatchSim.gd")
	var longest := func(roles: Array, not_him: Array) -> String:
		var best := ""
		for p in sim.squads[me].ground:
			var id := str(p["id"])
			if roles.has(str(p["role"])) and not not_him.has(id) \
					and (best == "" or db.player_display_name_by_id(id, "").length() > db.player_display_name_by_id(best, "").length()):
				best = id
		return best
	var spare: Dictionary = sim._roaming_interceptor(1 - me)
	if spare.is_empty():
		spare = mu.best_interceptor((sim.squads[1 - me] as Object).ground, 0.0)
	sim.set_interceptor(1 - me, str(spare.get("id", "")), true)
	var mine: String = longest.call(["DEF"], [])
	sim.coach_interceptor(me, mine)
	if not sim.player_stats.has(mine):
		sim.player_stats[mine] = {}
	(sim.player_stats[mine] as Dictionary)["intercepts"] = 12.0
	var t: Dictionary = (sim.tactics[me] as Dictionary).duplicate()
	var used := [mine]
	for slot in ["focus_fwd", "focus_mid", "focus_def"]:
		var id: String = longest.call(ms.FOCUS_SLOT_ROLES[slot], used)
		used.append(id)
		t[slot] = id
	if cover:
		t["spare_accountable"] = true
		t["spare_minder_id"] = longest.call(["FWD"], used)
	sim.set_tactics(me, t)
	print("FULLEST ours %s, theirs %s, cover %s" % [db.player_display_name_by_id(mine, "?"), db.player_display_name(spare), str(t.get("spare_minder_id", ""))])


## A state league career at one point of its first year (see the list above).
static func _state(walk: SceneTree, who: String, how: String) -> void:
	var gs = walk.gs
	var job = load("res://scripts/state/StateJob.gd")
	if who == "pick" or not job.on(gs) or job.club(gs) != who or (how.is_valid_int() and int(how) < gs.season.round_index):
		gs.reset()
		gs.real_after_draft = not walk.db.national_draft.is_empty()
		gs.challenge = {}
		gs.interview_due = false
		gs.state_picking = true
		gs.begin_real_lists()
		gs.draft.start_for_user("")
		gs.finish_intake_draft()
		gs.remove_meta("state_end")
		await _wait(walk, 2)
	if who == "pick":
		return
	if not job.on(gs):
		print("STATE %s begins: %s" % [who, job.begin(gs, who)])
		gs.state_picking = false
	if how.is_valid_int():
		if _on():
			# The capture branch plays the weeks for real, so the news is the week's own.
			var guard := 0
			while gs.season.round_index < int(how) and guard < 40:
				job.step(gs)
				guard += 1
				await _wait(walk, 1)
			return
		_state_weeks(gs, int(how))
		if int(how) > 0:
			_afl_news(walk, "Round %d" % int(how))
		return
	var s = job.season_of(gs)
	if not gs.has_meta("state_end"):
		# His league's whole season, then his board's verdict on it.
		_state_weeks(gs, 1 << 20)
		job._season_end(gs, s)
		gs.set_meta("state_end", gs.state_job.duplicate(true))
	gs.state_job = (gs.get_meta("state_end") as Dictionary).duplicate(true)
	var last: Dictionary = (gs.state_job["history"] as Array)[-1]
	if how == "wait":
		gs.season.round_index = gs.season.fixture.size() - 1
		gs.season.finals = {}
		return
	gs.season.round_index = gs.season.fixture.size()
	if gs.season.finals.is_empty():
		gs.season.start_finals()
	gs.season.finals["done"] = true
	match how:
		"letter", "stayed":
			last["met"] = true
			last["finals"] = true
			job._letter(gs)
			if how == "stayed":
				job.decline_letter(gs)
		"offers", "over":
			gs.state_job["board"]["sacked"] = true
			last["verdict"] = "The board has sacked you."
			last["met"] = false
			gs.state_job["reprieves"] = 1
			job._sacked(gs)
			if how == "over":
				job.retire(gs)
		"joins":
			last["met"] = true
			last["finals"] = true
			job._letter(gs)
			job.accept_letter(gs)
		"record":
			var rows: Array = gs.state_job["history"]
			for i in range(3):
				var row := last.duplicate(true)
				row["year"] = int(last["year"]) - 3 + i
				row["position"] = [14, 9, 2][i]
				row["record"] = ["5-13-0", "9-8-1", "14-4-0"][i]
				row["met"] = i > 0
				row["finals"] = i > 0
				row["premier"] = i == 2
				rows.insert(i, row)
	print("STATE %s %s: phase %s" % [who, how, load("res://scripts/state/StateWeek.gd").phase(gs)])


## A round's news as the played AFL week writes it (GameState), in its own sentences: with the engine
## off no match is played, and a page with one story in it says nothing about the usual week.
static func _afl_news(walk: SceneTree, when: String) -> void:
	var gs = walk.gs
	var rating = load("res://scripts/sim/Rating.gd")
	var men := {}
	for code in ["GEE", "SYD", "BRL", "HAW", "FRE", "MEL"]:
		var side: Array = (gs.season.lists[code] as Array).duplicate()
		side.sort_custom(func(a, b): return rating.ovr(a, 64) > rating.ovr(b, 64))
		men[code] = side.map(func(p): return walk.db.player_display_name(p))
	gs.add_news("injury", "%s (Brisbane Lions) is out for 4 weeks with a hamstring strain." % men["BRL"][1], when)
	gs.add_news("mro", "%s (Hawthorn) has been suspended for 2 matches for rough conduct." % men["HAW"][2], when)
	gs.add_news("game", "%s had 38 disposals for Fremantle against Melbourne." % men["FRE"][0], when)
	gs.add_news("game", "%s kicked 7 goals for Geelong against Sydney." % men["GEE"][3], when)
	gs.add_news("injury", "%s (Melbourne) is out for 2 weeks with a calf strain." % men["MEL"][3], when)
	gs.add_news("milestone", "%s kicked his first AFL goal for Sydney." % men["SYD"][8], when)


## Every state league's rounds and finals up to AFL week `upto`, each match by the league's quick model.
static func _state_weeks(gs, upto: int) -> void:
	var leagues = load("res://scripts/state/StateLeagues.gd")
	for id in gs.state_seasons:
		var s = gs.state_seasons[id]
		s.set_strengths(leagues.strengths(gs, s.clubs))
		while s.round_index < s.fixture.size() and int(s.weeks[s.round_index]) <= upto:
			var played := []
			for m in s.fixture[s.round_index]:
				# The model has no dice, so a match's margin leans on its round to make a season of it.
				var res: Dictionary = s.quick_result(m["home"], m["away"], [1.0, -2.5, 3.0, -1.0, 2.0, -3.5][(s.round_index + played.size()) % 6], 0)
				res["round"] = s.round_index + 1
				res["label"] = "Round %d" % (s.round_index + 1)
				s.record_regular(res)
				played.append(res)
			s.results.append(played)
			s.round_index += 1
			s.recalc_ladder()
		if s.is_regular_done() and not s.is_season_over():
			if s.finals.is_empty():
				s.start_finals()
			while not s.is_season_over() and s.finals_afl_week(int(s.finals["week"])) <= upto:
				var played := []
				for pair in s._finals_ready():
					var m: Dictionary = pair[1]
					var res: Dictionary = s.quick_result(m["home"], m["away"], 1.0, 0)
					s.record_final(m, res)
					played.append(res)
				s.complete_finals_week(played)
	gs.season.round_index = mini(upto, gs.season.fixture.size() - 1)
