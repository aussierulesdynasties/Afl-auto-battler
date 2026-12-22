extends RefCounted
## The live match view (PitchView, MatchDirector, MatchMotion) is presentation
## only: these checks hold it to that. Run through
## tests/run_match_visual_tests.gd.

var failures: Array[String] = []
var checks := 0

## Every season and draft here is seeded (C15): a clock seed makes a different
## league each run.
const SUITE_SEED := 2027


func run() -> void:
	failures.clear()
	checks = 0
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	var res := _result(42)
	_t("_test_sim_untouched", [res])
	_t("_test_full_playback", [res])
	_t("_test_every_ground_size", [res])
	_t("_test_open_play_shots", [res])
	_t("_test_rushed_behind_staged", [res])
	_t("_test_speed_sequencing", [res])
	_t("_test_rng_isolation", [res])
	_t("_test_appended_segments")
	_t("_test_pitch_view_api", [res])
	_t("_test_empty_view")
	_t("_test_ends_swap", [res])
	_t("_test_ballup_is_informational")
	_t("_test_wings_and_lineups")
	_t("_test_score_colour")
	_t("_test_no_wrong_way_kicks", [res])
	_t("_test_match_flow", [res])
	_t("_test_boundary_collect", [res])
	_t("_test_fence_pull_up")
	_t("_test_bodies_apart", [res])
	_t("_test_smother_at_the_kick", [res])
	_t("_test_tactical_timeline")
	var truth_hb: Array = await _t("_test_truth", [res])
	var tail_pauses: Array = await _t("_test_tail_seeds", [truth_hb])
	_t("_test_collection_pauses", [res, tail_pauses])
	_t("_test_play_when_idle", [res])
	_t("_test_numbers_readable")
	_t("_test_oval_people", [res])
	_t("_test_broadcast_vignettes")
	_t("_test_set_shot_calls")
	_t("_test_role_labels", [res])
	_t("_test_flood_shape", [res])
	_t("_test_press_shape", [res])
	_t("_test_centre_setups", [res])
	_t("_test_call_shapes", [res])
	_t("_test_call_playback", [res])
	_t("_test_call_lines", [res])
	_t("_test_farewell")
	_t("_test_match_ground")
	_t("_test_ground_models")
	_t("_test_night_towers")
	_t("_test_sun_bearing")
	_t("_test_ground_terrain")
	_t("_test_traced_boundaries")
	_t("_test_traced_ground_playback", [res])
	_t("_test_ground_screens")
	_t("_test_ground_backdrop")
	_t("_test_stand_light")
	_t("_test_mcg_crowd", [res])
	_t("_test_crowd_attendance")
	_t("_test_graphics_levels", [res])
	_t("_test_discs_apart")
	_t("_test_clash_kit")
	_t("_test_clash_guernsey_3d")
	_t("_test_label_overlap")
	_t("_test_bench_strip")
	_t("_test_ends_change_at_restart", [res])
	_t("_test_upright_oval", [res])
	_t("_test_plan_tint_every_quarter")
	_t("_test_three_d_view", [res])
	_t("_test_three_d_hair", [res])
	_t("_test_three_d_numbers")
	await _t("_test_three_d_cameras", [res])
	_t("_test_contacts", [res])
	_t("_test_feet_planted", [res])
	_t("_test_slow_gaits", [res])
	_t("_test_sprint_blend", [res])
	_t("_test_held_ball_after_ends_change", [res])
	_t("_test_umpire_stoppages", [res])
	_t("_test_match_crew", [res])
	_t("_test_free_taker_kicks")
	_t("_test_tackled_frees")
	_t("_test_tackle_cuts", [res])
	_t("_test_frees_and_subs", [res])
	_t("_test_injury_staging")
	GameState.replay_seed = 0
	print(Ran.line("Match visual", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
const Tap := preload("res://tests/tap.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _sim(seed: int, a := "RIC", b := "SYD") -> MatchSim:
	return MatchSim.new(Squad.new(a, GameDB.club_list(a), true, a),
			Squad.new(b, GameDB.club_list(b), false, b), seed)


func _result(seed: int) -> Dictionary:
	var res := _sim(seed).run()
	res["home"] = "RIC"
	res["away"] = "SYD"
	res["label"] = "Round 1"
	return res


## How far past the line a rushed behind's man may be: sent RUSH_OVER (3 m) past it, he pulls
## up (2.3 m at most measured, seed 42 at the MCG).
const OVER_LINE_ROOM := 5.0


## Play `events` through a director in steps of `dt` until everything is
## released. Returns the released events and what was seen on the way.
func _play(res: Dictionary, events: Array, dt: float, watch := true) -> Dictionary:
	var d := MatchDirector.new()
	d.setup(res, events)
	var out := []
	var nan := 0
	var outside := 0
	var max_step := 0.0
	var prev := []
	for t in d.tokens:
		prev.append(t["pos"])
	var guard := 0
	var limit := int(6000.0 / dt)
	while not d.idle() and guard < limit:
		guard += 1
		out.append_array(d.advance(dt))
		if not watch:
			continue
		for i in range(d.tokens.size()):
			var p: Vector2 = d.tokens[i]["pos"]
			if not p.is_finite():
				nan += 1
			elif not MatchMotion.inside_oval(p, -0.01):
				# Over the line on purpose: a rushed behind's man runs it over the line and his
				# presser follows (director 2026-11-27: "hed simply run over the line"). Only a man
				# flagged over the line, and no further than his pull-up past it.
				if not (bool(d.tokens[i].get("over_line", false)) and MatchMotion.inside_oval(p, -OVER_LINE_ROOM)):
					outside += 1
			max_step = maxf(max_step, p.distance_to(prev[i]))
			prev[i] = p
		if not (d.ball["pos"] as Vector2).is_finite() or not is_finite(float(d.ball["h"])):
			nan += 1
	return {"out": out, "director": d, "nan": nan, "outside": outside,
			"max_step": max_step, "stalled": guard >= limit}


# ---------------------------------------------------------------------------
func _test_sim_untouched(res: Dictionary) -> void:
	var before: Array = (res["events"] as Array).duplicate(true)
	var played := _play(res, res["events"], 1.0 / 15.0, false)
	_check(played["out"].size() == before.size(), "Every event is released once")
	_check(res["events"] == before, "Playback never writes to an event")
	# The same fixture replayed from scratch is identical: the view has no
	# path back into the match.
	var again := _result(42)
	_check(again["events"] == before, "Event log identical after a playback")
	_check(again["score"] == res["score"] and again["winner"] == res["winner"],
			"Score and winner identical after a playback")
	_check(again["players"] == res["players"] and again["team"] == res["team"],
			"Player and team stats identical after a playback")


func _test_full_playback(res: Dictionary) -> void:
	_full_playback(res, "")


## Row 202 2b: a match plays as well on the smallest, the narrowest and the longest grounds
## (Windy Hill 145 m long, North Hobart 109 m wide, Bruce 197 m long) as on the MCG: nobody off
## the oval, nobody jumping, the ball at every logged spot as this ground places it.
func _test_every_ground_size(res: Dictionary) -> void:
	# The first half of the match at each (a whole match at three grounds is minutes of the suite).
	var half: Array = (res["events"] as Array).slice(0, (res["events"] as Array).size() / 2)
	for g in ["Windy Hill", "North Hobart Oval", "Bruce Stadium"]:
		var at := res.duplicate()
		at["venue"] = g
		at["events"] = half
		_full_playback(at, " at %s" % g, 400)
		# A traced ground plays on its real line (it ends just beyond the goal lines); else on the model's size.
		var own := (MatchMotion.HALF_LEN >= MatchMotion.GOAL_X and MatchMotion.HALF_LEN < MatchMotion.GOAL_X + 3.0) \
				if MatchMotion.shaped() else is_equal_approx(MatchMotion.HALF_LEN, GroundModels.field_for(g).x)
		_check(own, "The match at %s is played at its own size (%.0f x %.0f m)" % [g, MatchMotion.HALF_LEN * 2.0, MatchMotion.HALF_WID * 2.0])
	MatchMotion.use_field(GroundModels.field_for(VignetteGround.ground_of(res)))


func _full_playback(res: Dictionary, at: String, min_arrivals := 800) -> void:
	var played := _play(res, res["events"], 1.0 / 60.0 * 4.0)
	var d: MatchDirector = played["director"]
	var out: Array = played["out"]
	_check(not played["stalled"], "Playback reaches the end of the log" + at)
	_check(out.size() == (res["events"] as Array).size(), "All %d events released (%d)" % [
			(res["events"] as Array).size(), out.size()])
	var in_order := true
	for i in range(mini(out.size(), (res["events"] as Array).size())):
		if not is_same(out[i], res["events"][i]):
			in_order = false
			break
	_check(in_order, "Events are released in log order, as the same dictionaries" + at)
	_check(int(played["nan"]) == 0, ("No NaN positions (%d)" % int(played["nan"])) + at)
	_check(int(played["outside"]) == 0, ("Every player stays on the oval (%d outside)" % int(played["outside"])) + at)
	# 4x at 60 fps: a sprinter covers well under 2 m a frame. More would be a
	# visible jump.
	_check(float(played["max_step"]) < 2.2, ("No player jumps (largest frame step %.2f m)" % float(played["max_step"])) + at)
	var arrivals: Array = d.arrivals
	var close := 0
	var worst := 0.0
	for a in arrivals:
		var err := absf((a["pos"] as Vector2).x - float(a["want_x"]))
		worst = maxf(worst, err)
		if err <= 3.0:
			close += 1
	_check(arrivals.size() > min_arrivals, ("Arrivals are logged (%d)" % arrivals.size()) + at)
	_check(float(close) >= 0.99 * float(arrivals.size()),
			("The ball is at the logged spot when the event is released (%d of %d within 3 m)" % [close, arrivals.size()]) + at)
	_check(worst < 15.0, ("No release far from the logged spot (worst %.1f m)" % worst) + at)
	var scores := 0
	for a in arrivals:
		if str(a["kind"]) == "goal" or str(a["kind"]) == "behind":
			scores += 1
			if absf((a["pos"] as Vector2).x) < MatchMotion.GOAL_X - 1.0:
				scores -= 1000
	_check(scores > 0, "Every goal and behind is released at the goal line" + at)


func _test_speed_sequencing(res: Dictionary) -> void:
	var evs: Array = (res["events"] as Array).slice(0, 220)
	var slow: Array = _play(res, evs, 1.0 / 60.0, false)["out"]
	var fast: Array = _play(res, evs, 1.0 / 60.0 * 8.0, false)["out"]
	var lumpy: Array = _play(res, evs, 0.4, false)["out"]
	_check(slow.size() == evs.size() and fast.size() == evs.size() and lumpy.size() == evs.size(),
			"Every speed releases every event")
	var same := true
	for i in range(evs.size()):
		if i >= slow.size() or i >= fast.size() or i >= lumpy.size() \
				or not is_same(slow[i], evs[i]) or not is_same(fast[i], evs[i]) \
				or not is_same(lumpy[i], evs[i]):
			same = false
			break
	_check(same, "1x, 8x and long frames release the same events in the same order")


func _test_rng_isolation(res: Dictionary) -> void:
	var evs: Array = (res["events"] as Array).slice(0, 150)
	seed(12345)
	var expect := [randi(), randi(), randi()]
	seed(12345)
	var a := _play(res, evs, 1.0 / 15.0, false)
	var got := [randi(), randi(), randi()]
	_check(got == expect, "Playback draws nothing from the global random stream")
	var b := _play(res, evs, 1.0 / 15.0, false)
	var sa: Dictionary = (a["director"] as MatchDirector).snapshot()
	var sb: Dictionary = (b["director"] as MatchDirector).snapshot()
	_check(var_to_str(sa) == var_to_str(sb), "The same match plays out the same way twice")
	# A different fixture label reseeds the presentation only.
	var other := res.duplicate()
	other["label"] = "Round 2"
	var c := _play(other, evs, 1.0 / 15.0, false)
	_check(c["out"].size() == evs.size(), "Another presentation seed still releases every event")


func _test_appended_segments() -> void:
	var res := _result(7)
	var all: Array = res["events"]
	var cut := 0
	for i in range(all.size()):
		if str(all[i]["kind"]) == "quarter":
			cut = i + 1
			break
	var events := all.slice(0, cut)
	var d := MatchDirector.new()
	d.setup(res, events)
	var out := []
	var guard := 0
	while not d.idle() and guard < 100000:
		guard += 1
		out.append_array(d.advance(1.0 / 15.0))
	_check(out.size() == cut, "The first segment plays to its end (%d/%d)" % [out.size(), cut])
	events.append_array(all.slice(cut))
	_check(not d.idle(), "Appended events wake the view")
	guard = 0
	while not d.idle() and guard < 200000:
		guard += 1
		out.append_array(d.advance(1.0 / 15.0))
	var ok := out.size() == all.size()
	for i in range(mini(out.size(), all.size())):
		if not is_same(out[i], all[i]):
			ok = false
			break
	_check(ok, "Appended segments release every event in order (%d/%d)" % [out.size(), all.size()])


func _test_pitch_view_api(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(800, 600)
	var seen := []
	var fin := [0]
	pv.event_played.connect(func(ev): seen.append(ev))
	pv.finished.connect(func(): fin[0] += 1)
	pv.setup(res)
	_check(pv.events == res["events"] and not is_same(pv.events, res["events"]),
			"The view keeps its own copy of the event list")
	pv.set_speed(8.0)
	pv.play()
	for i in range(400):
		pv._process(1.0 / 60.0)
	_check(seen.size() > 0 and pv.current_index() == seen.size(), "current_index() counts released events")
	var before := seen.size()
	pv.skip_to_end()
	_check(fin[0] == 1, "skip_to_end() finishes at once")
	_check(seen.size() == before, "skip_to_end() does not replay the feed")
	_check(pv.current_index() == (res["events"] as Array).size() and is_equal_approx(pv.progress(), 1.0),
			"skip_to_end() leaves the view at the end of the log")
	_check(not pv.playing, "Nothing plays after a skip")
	# Playing to the final siren closes playback with one finished signal.
	var pv2 := PitchView.new()
	pv2.size = Vector2(800, 600)
	var fin2 := [0]
	var last := [""]
	pv2.finished.connect(func(): fin2[0] += 1)
	pv2.event_played.connect(func(ev): last[0] = str(ev["kind"]))
	var short := res.duplicate()
	short["events"] = (res["events"] as Array).slice(0, 40) + [(res["events"] as Array)[-1]]
	pv2.setup(short)
	pv2.set_speed(8.0)
	pv2.play()
	var guard := 0
	while pv2.playing and guard < 20000:
		guard += 1
		pv2._process(1.0 / 60.0)
	_check(last[0] == "final" and fin2[0] == 1 and not pv2.playing,
			"The final siren ends playback with one finished signal")
	pv.free()
	pv2.free()


func _test_empty_view() -> void:
	# The main menu draws the oval with no match behind it.
	var pv := PitchView.new()
	pv.size = Vector2(640, 480)
	pv.setup({"events": [], "roster": [[], []], "home": "", "away": ""})
	pv.play()
	pv._process(0.1)
	_check(not pv.playing and pv.director.tokens.is_empty(), "An empty view idles safely")
	pv.free()


## A logged ball-up only stages the stoppage: it leaves the momentum meter and
## the commentary feed exactly as they were.
func _test_ballup_is_informational() -> void:
	var scene = load("res://scripts/ui/MatchScene.gd").new()
	scene._momentum = 0.5
	scene._track_momentum({"kind": "sub", "side": 0, "fp": 20.0})
	_check(is_equal_approx(scene._momentum, 0.5), "An event without the engine's momentum leaves the meter")
	scene._track_momentum({"kind": "ballup", "side": -1, "fp": 20.0, "mom": 0.5})
	_check(is_equal_approx(scene._momentum, 0.5), "A ball-up does not move the momentum meter")
	scene._track_momentum({"kind": "kick", "side": 0, "fp": 20.0, "mom": -0.32})
	_check(is_equal_approx(scene._momentum, -0.32), "The meter shows the engine's momentum, nothing of its own")
	_check(scene.QUIET_KINDS.has("ballup"), "Ball-ups stay out of the commentary feed")
	scene.free()



## The players the match plays on the wings are drawn on the wings, a replay
## opens with the 18 who started (not the 18 who finished), and the player
## each event names is on the oval when it plays.
func _test_wings_and_lineups() -> void:
	var named := 0
	var drawn := 0
	var starters_ok := true
	var seen := 0
	var found := 0
	for i in range(3):
		var sim := _sim(200 + i, ["COL", "SYD", "MEL"][i], ["CAR", "GEE", "ESS"][i])
		var wings := [[], []]
		var start := [[], []]
		for s in range(2):
			for p in (sim.squads[s] as Squad).ground:
				start[s].append(int(p["num"]))
				if Roles.on_wing(p):
					wings[s].append(int(p["num"]))
		var res := sim.run()
		res["home"] = "A%d" % i
		res["away"] = "B%d" % i
		var fresh := MatchDirector.new()
		fresh.setup(res, (res["events"] as Array).duplicate())
		for t in fresh.tokens:
			var s := int(t["side"])
			if not (start[s] as Array).has(int(t["num"])):
				starters_ok = false
			if str(t["slot"]) == "WL" or str(t["slot"]) == "WR":
				drawn += 1
				if (wings[s] as Array).has(int(t["num"])):
					named += 1
		# Play the log, counting who is on the oval as each event plays.
		var guard := 0
		while not fresh.idle() and guard < 200000:
			guard += 1
			for ev in fresh.advance(0.25):
				if int(ev.get("num", 0)) > 0 and str(ev.get("kind", "")) != "sub":
					seen += 1
					if fresh._actor_id(ev) >= 0:
						found += 1
	_check(drawn == 12 and named == drawn, "The named wings play the wings (%d of %d)" % [named, drawn])
	_check(starters_ok, "A replay opens with the players who started")
	_check(float(found) >= 0.95 * float(seen), "The player an event names is on the oval (%d of %d)" % [found, seen])


## A set shot is staged (the shooter steps back and the ground holds); a shot
## in open play is kicked on the move while forwards crumb and defenders chase.
func _test_open_play_shots(res: Dictionary) -> void:
	var set_k := -1
	var open_k := -1
	var tagged := true
	var evs: Array = res["events"]
	for i in range(evs.size()):
		var ev: Dictionary = evs[i]
		if not ["goal", "behind"].has(str(ev.get("kind", ""))):
			continue
		if not ev.has("set_shot"):
			tagged = false
		elif bool(ev["set_shot"]) and set_k < 0:
			set_k = i
		elif not bool(ev["set_shot"]) and open_k < 0 and not ev.has("rusher_id"):
			open_k = i
	_check(tagged, "Every score says whether it came from a set shot")
	_check(set_k >= 0 and open_k >= 0, "A match has set shots and open-play shots")
	if set_k < 0 or open_k < 0:
		return
	var d := MatchDirector.new()
	d.setup(res, evs)
	var staged := func(k: int) -> Dictionary:
		var ph: Array = d._shot_phases(k)
		var hold := 0.0
		var crumb := false
		for p in ph:
			if str(p["t"]) == "hold":
				hold = maxf(hold, float(p.get("dur", 0.0)))
			if str(p["t"]) == "crumb":
				crumb = true
		return {"hold": hold, "crumb": crumb}
	var a: Dictionary = staged.call(set_k)
	var b: Dictionary = staged.call(open_k)
	_check(a["hold"] > 0.3 and not a["crumb"], "A set shot is lined up")
	_check(b["hold"] == 0.0 and b["crumb"], "An open-play shot is kicked on the run, the play going on around it")


## A defender rushing it through (P2-1) is drawn doing it: the man the log
## names gathers it and runs straight over his own goal line with it, inside the
## behind posts, the man who closed him down chasing him over. No kick, no one
## leads up to crumb it, and he never had it from a mark. Only a man backed up
## on his own line rushes it (about one match in two has one), so this plays the
## suite's seeds on from 42 until three rushed behinds are found.
func _test_rushed_behind_staged(res: Dictionary) -> void:
	var seed := 42
	var seen := 0
	while true:
		var evs: Array = res["events"]
		var ks := []
		for i in range(evs.size()):
			if (evs[i] as Dictionary).has("rusher_id"):
				ks.append(i)
		if not ks.is_empty():
			_check_rushed_behinds(res, ks)
		seen += ks.size()
		if seen >= 3 or seed >= 72:
			break
		seed += 1
		res = _result(seed)
	_check(seen >= 3, "The suite's matches have defenders rushing it through (%d in seeds 42-%d)" % [seen, seed])


func _check_rushed_behinds(res: Dictionary, ks: Array) -> void:
	var evs: Array = res["events"]
	var d := MatchDirector.new()
	d.setup(res, evs)
	var ok := 0
	var chased := 0
	var pressed := 0
	var downs := 0
	var disposed := 0
	var takers := 0
	var called := 0
	for k in range(evs.size()):
		var ev: Dictionary = evs[k]
		if str(ev.get("kind", "")) == "sub":
			# As playback does: the man coming on takes the slot, so a rusher or
			# presser who came off the bench is found.
			d._sub(ev)
		if not ev.has("rusher_id"):
			continue
		var who := d._token_by_pid(str(ev["rusher_id"]))
		# Read from the beat before (where a loose ball lands, who it is played to), the
		# rushed behind is his ball: its log line names nobody.
		takers += int(who >= 0 and d._taker_id(ev) == who)
		var from: Vector2 = d.ball["pos"]
		var ph: Array = d._shot_phases(k)
		var first: Dictionary = ph[0]
		var flown := false
		var crumb := false
		for p in ph:
			flown = flown or str(p["t"]) == "flight"
			crumb = crumb or str(p["t"]) == "crumb"
		var run: Dictionary = ph[2] if ph.size() > 2 else {}
		var carry: Vector2 = run.get("carry", Vector2.ZERO)
		var chaser := d._token_by_pid(str(ev.get("presser_id", "")))
		if chaser >= 0 and chaser != who:
			chased += int(int(run.get("chaser", -1)) == chaser and int(d.tokens[chaser]["side"]) == int(ev["side"])
					and absf((run["chase_to"] as Vector2).x) > MatchMotion.GOAL_X)
		else:
			chased += 1
		# He sets off for the rusher before the rush: from the beat before it, he is aimed
		# at the rusher's spot on the goal line, on the field side (unless that beat is his own touch).
		var pk: int = d._prev_real(k)
		if chaser >= 0 and chaser != who and who >= 0 and pk >= 0 and d._actor_id(evs[pk]) != chaser:
			d._busy = {}
			d._press_rusher(pk)
			var aim: Vector2 = d.tokens[chaser]["pending"]
			var lim := 9.6 - MatchDirector.RUSH_POSTS_IN
			var spot := Vector2(MatchMotion.GOAL_X * d._dir(int(ev["side"])),
					clampf((d.tokens[who]["pos"] as Vector2).y, -lim, lim))
			pressed += int(aim.distance_to(spot) <= MatchDirector.RUSH_PRESS_BACK + 0.01
					and absf(aim.x) < MatchMotion.GOAL_X)
		else:
			pressed += 1
		# Straight over the line: square to it from where he has it, inside the behind posts, past the line.
		var posts := 9.6 - MatchDirector.RUSH_POSTS_IN
		if (who >= 0 and int(d.tokens[who]["side"]) == 1 - int(ev["side"])
				and str(first["t"]) == "collect" and int(first["who"]) == who and not crumb and not flown
				and str(run.get("t", "")) == "hold" and int(run.get("who", -1)) == who and bool(run.get("past_line", false))
				and is_equal_approx(absf(carry.x), MatchMotion.GOAL_X + MatchDirector.RUSH_OVER)
				and is_equal_approx(carry.y, clampf(from.y, -posts, posts))):
			ok += 1
		# The call comes once he is a stride over the line, measured square to it, and the man
		# chasing him stays at his back (seed 25 film: he ran past him and over it first).
		if str(run.get("t", "")) == "hold" and who >= 0:
			var p2: Dictionary = run.duplicate()
			var sg := signf(carry.x)
			var line_x := carry.x - sg * MatchDirector.RUSH_OVER
			var rt: Dictionary = d.tokens[who]
			var was: Vector2 = rt["pos"]
			d._pt = 0.0
			rt["pos"] = Vector2(line_x - sg * 0.5, carry.y + 1.0)
			var short_called: bool = d._done(p2)
			var behind := not p2.has("chaser") 					or absf((d.tokens[int(p2["chaser"])]["pending"] as Vector2).x) < absf(line_x - sg * 0.5)
			rt["pos"] = Vector2(line_x + sg * 1.05, carry.y + 1.0)
			var over_called: bool = d._done(p2)
			behind = behind and (not p2.has("chaser")
					or absf((d.tokens[int(p2["chaser"])]["pending"] as Vector2).x) < absf(line_x + sg * 1.05))
			rt["pos"] = was
			called += int(not short_called and over_called and behind)
		# At the umpire's call he puts the ball down where he stands, unless the kick-in is his.
		var nk: int = d._next_real(k)
		var his_kick_in := nk >= 0 and str((evs[nk] as Dictionary).get("player_id", "")) == str(ev["rusher_id"])
		downs += int(bool((ph[ph.size() - 1] as Dictionary).get("down", false)) == (not his_kick_in))
		# He ran it over the line: no kick or handball of his is logged just before it.
		var bk := k - 1
		while bk >= 0 and str((evs[bk] as Dictionary).get("kind", "")) == "sub":
			bk -= 1
		if (bk >= 0 and str((evs[bk] as Dictionary).get("player_id", "")) == str(ev["rusher_id"])
				and str((evs[bk] as Dictionary).get("kind", "")) in ["kick", "handball"]):
			disposed += 1
	_check(ok == ks.size(), "Each rushed behind is the defender's: he runs it straight over his own line with it, inside the behind posts, no kick (%d of %d)" % [ok, ks.size()])
	_check(chased == ks.size(), "The man who closed him down chases him over the line (%d of %d)" % [chased, ks.size()])
	_check(pressed == ks.size(), "The man who closed him down is running at him before he gathers it (%d of %d)" % [pressed, ks.size()])
	_check(called == ks.size(), "It is called once he is a stride over the line, the man chasing him at his back (%d of %d)" % [called, ks.size()])
	_check(downs == ks.size(), "At the call he puts the ball down where he stands, unless the kick-in is his (%d of %d)" % [downs, ks.size()])
	_check(takers == ks.size(), "Reading ahead, the rushed behind is the rusher's ball, so the ball before it goes his way (%d of %d)" % [takers, ks.size()])
	_check(disposed == 0, "He runs it over the line: no kick or handball of his is logged just before it (%d were)" % disposed)
	# Put down, it lies on the turf (the 3D draws it there, not in the nearest man's hands)
	# until a man picks it up.
	d.ball["mode"] = "held"
	d.ball["holder"] = 0
	d._put_down()
	var lies := str(d.ball["mode"]) == "dead" and bool(d.ball.get("down", false))
	d._update_ball(0.1)
	lies = lies and bool(d.ball.get("down", false))
	d.ball["mode"] = "held"
	d.ball["holder"] = 0
	d._update_ball(0.1)
	_check(lies and not d.ball.has("down"), "A ball put down lies on the turf until a man picks it up")
	# Still running out of his run over the line at the call: he keeps it in his hands until he
	# pulls up, then it lies half a metre in front of him (seed 25: put down at the call, it hung
	# in the air behind him for 0.7 s as he ran on 1.5 m).
	var rt0: Dictionary = d.tokens[0]
	var vel_was: Vector2 = rt0["vel"]
	d.ball["mode"] = "held"
	d.ball["holder"] = 0
	rt0["vel"] = Vector2(6.0, 0.0)
	var cel := {"t": "celebrate", "who": 0, "dur": 0.45, "down": true}
	d._enter(cel)
	var kept := str(d.ball["mode"]) == "held"
	d._pt = 0.5
	var waited := not d._done(cel) and str(d.ball["mode"]) == "held"
	rt0["vel"] = Vector2(0.8, 0.0)
	var ended: bool = d._done(cel)
	var ahead := ((d.ball["pos"] as Vector2) - (rt0["pos"] as Vector2)).x
	_check(kept and waited and ended and str(d.ball["mode"]) == "dead"
			and absf(ahead - MatchDirector.DOWN_AHEAD) < 0.01,
			"At the call he keeps it until he pulls up, then puts it down in front of him")
	rt0["vel"] = vel_was
	d.ball["mode"] = "held"
	d._update_ball(0.1)
	# A man who has marked, or been paid a free, takes his kick: none of the
	# rusher's own touches before it is a mark or a free, and the ball did not
	# come to him straight off a free to his own side (seed 20: Weddle was paid
	# it, the match gave it to Day beside him, and Day rushed it).
	var from_mark := 0
	var from_free := 0
	for k in ks:
		var pid := str((evs[k] as Dictionary)["rusher_id"])
		var side := 1 - int((evs[k] as Dictionary).get("side", -1))  # the behind is the other side's
		var j: int = k - 1
		while j >= 0 and str((evs[j] as Dictionary).get("player_id", "")) == pid:
			if str((evs[j] as Dictionary).get("kind", "")) == "mark":
				from_mark += 1
			elif str((evs[j] as Dictionary).get("kind", "")) in ["free", "fifty"]:
				from_free += 1
			j -= 1
		while j >= 0 and str((evs[j] as Dictionary).get("kind", "")) in ["sub", "moment", "injury"]:
			j -= 1
		if j >= 0 and str((evs[j] as Dictionary).get("kind", "")) in ["free", "fifty"] \
				and int((evs[j] as Dictionary).get("side", -2)) == side:
			from_free += 1
	_check(from_mark == 0, "Nobody rushes it through after marking it: he takes his kick (%d did)" % from_mark)
	_check(from_free == 0, "Nobody rushes it through off his own side's free: the man paid it takes his kick (%d did)" % from_free)


## Teams change ends every quarter: the home side attacks one end of the
## screen in the 1st and 3rd quarters and the other in the 2nd and 4th.
func _test_ends_swap(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(400, 700)
	pv.camera_enabled = false
	var ok := [true]
	var sides := {}
	pv.event_played.connect(func(ev):
		var q := int(ev.get("q", 0))
		if str(ev.get("kind", "")) == "quarter" or q < 1 or q > 4:
			return
		if pv.period != q:
			ok[0] = false
		# Which side of the screen the home side's goal (field +x) is on.
		var home_goal: Vector2 = pv._w2s(Vector2(MatchMotion.GOAL_X, 0.0))
		sides[q] = home_goal.x > pv.size.x * 0.5)
	pv.setup(res)
	pv.set_speed(8.0)
	pv.play()
	var guard := 0
	while pv.playing and guard < 200000:
		guard += 1
		pv._process(1.0 / 30.0)
	_check(ok[0], "The ground shows the quarter being played")
	_check(sides.size() == 4 and sides[1] and not sides[2] and sides[3] and not sides[4],
			"The home side kicks to one end in Q1 and Q3, the other in Q2 and Q4 (%s)" % str(sides))
	pv.setup(res)
	_check(pv.period == 1, "A new match starts at the first end again")
	pv.free()



## ARD-M1-005: no staged kick sails back towards the kicker's own goal. Every
## flight on screen is checked against where the side in possession attacks
## that quarter (ends change each quarter), with your club home and away.
func _test_no_wrong_way_kicks(res: Dictionary) -> void:
	var away := _sim(43, "SYD", "RIC").run()
	away["home"] = "SYD"
	away["away"] = "RIC"
	for r in [res, away]:
		var pv := PitchView.new()
		pv.size = Vector2(400, 700)
		pv.camera_enabled = false
		pv.setup(r)
		pv.playing = true
		var events: Array = pv.events
		var last := [Vector2.INF, Vector2.INF, -2]
		var flights := 0
		var wrong := 0
		var flipped := 0
		var period := 1
		var first_bad := ""
		var guard := 0
		while pv.playing and guard < 120000:
			guard += 1
			pv._process(1.0 / 15.0)
			var ball: Dictionary = pv.director.ball
			if str(ball.get("mode", "")) != "flight":
				continue
			var from: Vector2 = ball["from"]
			var to: Vector2 = ball["to"]
			# The same flight is the same beat too: two centre bounces either side
			# of a break both fly (0,0) to (0,0) and are not one ball in the air.
			var beat_k := int(pv.director._beat.get("k", -1))
			if from == last[0] and to == last[1] and beat_k == int(last[2]):
				if pv.period != period:
					flipped += 1   # the ends changed with the ball in the air
					period = pv.period
				continue
			last = [from, to, beat_k]
			period = pv.period
			flights += 1
			var k := int(pv.director._beat.get("k", -1))
			if k < 0:
				continue
			var ev: Dictionary = events[k]
			var pk := pv.director._prev_real(k)
			var kicker := int(ev.get("side", 0))
			if pk >= 0 and not (str(ev.get("kind", "")) in ["goal", "behind", "inside50"]):
				kicker = int((events[pk] as Dictionary).get("side", kicker))
			var attack := (1.0 if kicker == 0 else -1.0) * PitchView.end_sign(pv.period)
			var metres := (pv._w2s(to).x - pv._w2s(from).x) / pv._scale()
			if -metres * attack > 30.0:
				wrong += 1
				if first_bad == "":
					first_bad = "event %d (%s), period %d" % [k, str(ev.get("kind", "")), pv.period]
		pv.free()
		_check(flights > 500 and wrong == 0,
				"No kick flies 30 m+ back towards the kicker's own goal (%s: %d flights, %d wrong way %s)" % [
				str(r["home"]), flights, wrong, first_bad])
		_check(flipped == 0, "The ends never change with the ball in the air (%s)" % str(r["home"]))


## Playtest gate (roadmap 1.11): a watched match flows. No beat hangs (a
## freeze), and the ball is not left on the deck while a far-off receiver
## runs half the ground to it: a loose ball is scrapped for and knocked on.
func _test_match_flow(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(400, 700)
	pv.camera_enabled = false
	pv.setup(res)
	pv.set_speed(1.0)
	pv.playing = true
	var d = pv.director
	d.want_contacts = true
	var h := 1.0 / 30.0
	var t := 0.0
	var far := 0.0
	var far_entry := 0.0
	var worst := 0.0
	var still := 0.0
	var last: Vector2 = d.ball["pos"]
	var guard := 0
	while pv.playing and guard < 400000:
		guard += 1
		pv._process(h)
		t += h
		var pos: Vector2 = d.ball["pos"]
		var moving := pos.distance_to(last) > 0.05
		last = pos
		var ph: Dictionary = d._phases[d._pi] if d._pi < d._phases.size() else {}
		if str(ph.get("t", "")) == "collect" and not moving:
			var who := int(ph.get("who", -1))
			if who >= 0 and (d.tokens[who]["pos"] as Vector2).distance_to(pos) > 12.0:
				far += h
				var pk: int = d._prev_real(int(d._beat.get("k", 0)))
				if pk >= 0 and str((d.events[pk] as Dictionary).get("kind", "")) == "inside50":
					far_entry += h
		# A ball no man holds or touches, lying still (director 2026-11-18: "Count untouched
		# time": a real scrap knocked about for 8.5 s is one moment, not a hang).
		var touched: bool = not (d.contacts as Array).is_empty()
		(d.contacts as Array).clear()
		if touched or moving or int(d.ball.get("holder", -1)) >= 0:
			still = 0.0
		else:
			still += h
			worst = maxf(worst, still)
	pv.free()
	_check(worst <= 8.0, "No moment of a watched match hangs (the ball lies untouched at most %.1f s)" % worst)
	_check(far <= 0.12 * t, "The ball is rarely left waiting on a far-off receiver (%.0f s of %.0f)" % [far, t])
	# Playtest: after a forward-50 entry the rebounding defender used to run
	# 30 m to a ball landing among others. The entry now lands toward him and
	# he starts for it during the play before.
	_check(far_entry <= 0.012 * t, "An entry is not left waiting on a far-off rebounder (%.1f s of %.0f)" % [far_entry, t])


## ARD-M8-003 step 2: the match records its calls as it plays, without
## touching the dice, and the view puts the named players on each other.
func _test_tactical_timeline() -> void:
	var a := _sim(11)
	var b := _sim(11)
	for i in range(3):
		a._note_tactics()
	a.timeline.clear()
	a._timeline_last = ["", ""]
	_check(a.run()["events"] == b.run()["events"], "A match is the same with its calls recorded")
	var res := _result(42)
	var tl: Array = res.get("timeline", [])
	var starts := [false, false]
	for e in tl:
		if int(e["at"]) == 0:
			starts[int(e["side"])] = true
	_check(starts[0] and starts[1], "Both sides' calls are recorded from the first bounce")
	# A match-up the sim changes at quarter time shows from the next quarter.
	var sim := _sim(5)
	sim.run_quarter()
	var duels: Dictionary = sim.duels[0]
	var fwd := ""
	var def := ""
	for fid in duels:
		for p in (sim.squads[0] as Squad).ground:
			if str(p.get("role", "")) == "DEF" and str(p["id"]) != str(duels[fid]) 					and str(p["id"]) != str(sim.interceptor[0]):
				fwd = str(fid)
				def = str(p["id"])
				break
		if fwd != "":
			break
	var cut := sim.events.size()
	_check(fwd != "" and sim.set_matchup(0, fwd, def), "A defender can be moved onto a forward at the break")
	while sim.current_quarter <= 4:
		sim.run_quarter()
	var full := sim.result()
	full["home"] = "RIC"
	full["away"] = "SYD"
	var entry := {}
	for e in full["timeline"]:
		if int(e["side"]) == 0 and int(e["at"]) >= cut and str((e["duels"] as Dictionary).get(fwd, "")) == def:
			entry = e
			break
	_check(not entry.is_empty(), "The change is in the timeline, from the next quarter")
	if entry.is_empty():
		return
	var d := MatchDirector.new()
	d.setup(full, full["events"])
	var guard := 0
	while d.cursor <= int(entry["at"]) and not d.idle() and guard < 200000:
		guard += 1
		d.advance(1.0 / 15.0)
	var di := -1
	var fi := -1
	for t in d.tokens:
		if str(t["pid"]) == def:
			di = int(t["id"])
		elif str(t["pid"]) == fwd:
			fi = int(t["id"])
	_check(di >= 0 and fi >= 0 and int(d.tokens[di]["match"]) == fi and int(d.tokens[fi]["match"]) == di,
			"On the oval, the moved defender now stands on that forward")
	var loose := str((d._tac[0] as Dictionary).get("loose", ""))
	var named := 0
	for t in d.tokens:
		if int(t["side"]) == 0 and bool(t.get("loose", false)):
			named += 1
			_check(str(t["pid"]) == loose, "The loose man on the oval is the one the match named")
	_check(named == (1 if loose != "" else 0), "At most one loose man a side")


## Bodies go round each other, not through (2026-11-16: bodies eased apart only
## at a walk while running at a sprint, so a running man passed straight through
## another: 1,361 times in three matches, 261 pairs hip to hip inside 0.4 m).
## Over a first quarter, no two players come within 0.7 m unless the play
## means them to touch (a tackle, a smother, a pack, a ruck or marking contest:
## MatchDirector._meant), no two ever get one inside the other (0.4 m), and the
## meant contact still happens.
func _test_bodies_apart(res: Dictionary) -> void:
	var r := res.duplicate()
	var all: Array = res["events"]
	var cut := all.size()
	for k in range(all.size()):
		if str(all[k].get("kind", "")) == "quarter":
			cut = k + 1
			break
	r["events"] = all.slice(0, cut)
	var d := MatchDirector.new()
	d.setup(r, r["events"])
	var through := {}
	var merged := {}
	var meant_close := 0
	var worst := INF
	var guard := 0
	while not d.idle() and guard < 40000:
		guard += 1
		d.advance(1.0 / 30.0)
		var meant: Dictionary = d._meant_now()
		var toks: Array = d.tokens
		for i in range(toks.size()):
			var a: Vector2 = toks[i]["pos"]
			for j in range(i + 1, toks.size()):
				var b: Vector2 = toks[j]["pos"]
				if absf(a.x - b.x) >= 0.7 or absf(a.y - b.y) >= 0.7:
					continue
				var g := a.distance_to(b)
				if g >= 0.7:
					continue
				var ph := str((d._phases[d._pi] as Dictionary).get("t", "-")) if d._pi < d._phases.size() else "-"
				if meant.has(i) and meant.has(j):
					meant_close += 1
					if g < 0.4:
						merged["%d-%d" % [i, j]] = "%.2f m in %s" % [g, ph]
					continue
				worst = minf(worst, g)
				through["%d-%d" % [i, j]] = "%.2f m in %s" % [g, ph]
	_check(d.idle() and through.is_empty(),
			"No two players run into each other unless the play means them to touch (%d pairs inside 0.7 m: %s; closest %.2f m)" % [
			through.size(), through.values().slice(0, 4), worst])
	_check(merged.is_empty(), "Players meant to touch meet chest to chest, never one inside the other (%d pairs inside 0.4 m: %s)" % [
			merged.size(), merged.values().slice(0, 4)])
	_check(meant_close > 0, "Meant contact still happens: a tackle's pair, a pack, a contest (%d close frames)" % meant_close)


## Playtest freeze (near the boundary): a ball resting against the fence sat
## where the collector's run could never reach within touching distance, and
## collecting had no time limit, so play stopped. It now always completes.
## Row 201 gap 13: a man running at the fence went from 4-5 m/s to 1.1 m/s in
## one step (the clamp halved his whole speed). He pulls up within his braking
## limit, and on the fence he keeps his speed along it.
func _test_fence_pull_up() -> void:
	var dt := MatchDirector.SUBSTEP
	var worst := 0.0
	var reached := false
	for start in [Vector2(70, 0), Vector2(0, 52), Vector2(55, 40), Vector2(-60, -35)]:
		var t := MatchMotion.make_token(start, 7.0, 0.0)
		var out := MatchMotion.fence_normal(start)
		t["vel"] = out * 5.0
		MatchMotion.set_goal(t, start + out * 60.0, 1.0, true)
		var last: Vector2 = t["vel"]
		for i in range(240):
			var clip := t.has("move")
			MatchMotion.step(t, dt)
			var v: Vector2 = t["vel"]
			# Not while a mocap move (stop_run and the like) carries him: it moves as recorded,
			# braking up to 24.7 m/s2 in a frame (director 2026-12-05, "Skip clip frames").
			if not (clip or t.has("move")):
				worst = maxf(worst, (last - v).length() / dt)
			last = v
		reached = reached or not MatchMotion.inside_oval(t["pos"], 2.5)
	_check(worst <= MatchMotion.BRAKE * 1.05,
			"A man running at the fence pulls up within his braking limit (hardest %.1f m/s2, limit %.0f)" % [worst, MatchMotion.BRAKE])
	_check(reached, "...and he still gets to the fence")
	# Along the fence: running round it, he keeps his pace.
	var a := MatchMotion.clamp_to_oval(Vector2(0, 80), 1.2)
	var r := MatchMotion.make_token(a, 7.0, 0.0)
	var along := MatchMotion.fence_normal(a).orthogonal()
	r["vel"] = along * 5.0
	MatchMotion.set_goal(r, a + along * 30.0 + MatchMotion.fence_normal(a) * 3.0, 1.0, true)
	var slowest := 99.0
	for i in range(30):
		MatchMotion.step(r, dt)
		slowest = minf(slowest, (r["vel"] as Vector2).length())
	_check(slowest > 4.0, "A man running along the fence keeps his pace (slowest %.1f m/s)" % slowest)


func _test_boundary_collect(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(400, 700)
	pv.camera_enabled = false
	pv.setup(res)
	var d = pv.director
	var worst := 0.0
	var all_done := true
	for ang in [0.3, 1.2, 1.57, 2.4, 3.0, 4.4]:
		# The ball on the fence (as a loose ball can settle), the collector
		# well away, and team-mates crowding in beside the ball.
		var at := MatchMotion.clamp_to_oval(Vector2(cos(ang), sin(ang)) * 200.0, 1.0)
		d.ball["pos"] = at
		d.ball["mode"] = "dead"
		d.ball["holder"] = -1
		var who := 5
		d.tokens[who]["pos"] = at * 0.7
		for j in range(6, 9):
			d.tokens[j]["pos"] = at + Vector2(0.4 * j - 3.0, 0.3)
			MatchMotion.set_goal(d.tokens[j], at, 1.0, true)
		var p := {"t": "collect", "who": who, "roll": true}
		d._pt = 0.0
		var done := false
		for step in range(600):
			d._pt += 1.0 / 30.0
			for t in d.tokens:
				MatchMotion.step(t, 1.0 / 30.0)
			MatchMotion.separate(d.tokens, 1.0 / 30.0)
			if d._done(p):
				done = true
				break
		worst = maxf(worst, d._pt)
		all_done = all_done and done
	pv.free()
	_check(all_done and worst <= MatchDirector.COLLECT_LIMIT + 0.1,
			"A ball against the fence is always collected, never a freeze (longest %.1f s)" % worst)


## A smother is released at the kick it blocks. Fixture log (no seed): after a
## centre kick, SYD 27 kicks to a spot and RIC 42 smothers it there, with the
## receiver a long way off. The kick used to roll the ball on toward its
## receiver, so the smother came out 15.8 m from its logged spot (seed 42,
## event 1322).
func _test_smother_at_the_kick(res: Dictionary) -> void:
	var worst := 0.0
	var released := true
	for fp in [-6.755, 25.0, -45.0]:
		var stamp := {"q": 4, "min": 117, "score": [70, 72], "goals": [10, 11], "behinds": [10, 6]}
		var kick := {"kind": "kick", "side": 1, "num": 27, "player_id": "SYD_27",
				"name": "Fixture Kicker", "club": "SYD", "fp": fp, "text": "Fixture Kicker kicks"}
		var smother := {"kind": "smother", "side": 0, "num": 42, "player_id": "RIC_42",
				"name": "Fixture Smotherer", "club": "RIC", "fp": fp, "text": "Fixture Smotherer smothers the kick"}
		var bounce := {"kind": "kick", "side": 1, "num": 4, "player_id": "SYD_4",
				"name": "Fixture Ruck", "club": "SYD", "fp": 0.0, "text": "Fixture Ruck kicks"}
		bounce.merge(stamp)
		kick.merge(stamp)
		smother.merge(stamp)
		var events := [bounce, kick, smother]
		var d := MatchDirector.new()
		d.setup(res, events)
		var guard := 0
		while not d.idle() and guard < 20000:
			guard += 1
			d.advance(1.0 / 30.0)
		released = released and d.arrivals.size() == 3
		for a in d.arrivals:
			worst = maxf(worst, absf((a["pos"] as Vector2).x - float(a["want_x"])))
	_check(released, "The kick and its smother are both released")
	_check(worst < 5.0, "A smother is released at the kick it blocks (worst %.1f m)" % worst)


## Research truth fixes (ARD-M8-003 step 1): a handball is drawn as a
## handball, a bobbling ball never steers toward its collector, and the ball is
## not left waiting long on a receiver.
func _test_truth(res: Dictionary) -> Array:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var h := 1.0 / 30.0
	var hb_total := 0
	var hb_as_kick := 0
	var hb_dists := []
	var steer := 0
	var roll_ticks := 0
	var last_vel := Vector2.ZERO
	var last_pos: Vector2 = d.ball["pos"]
	var last_from := Vector2.INF
	var collect_t := {}
	var snaps := 0
	var takes := 0
	var prev_mode := str(d.ball["mode"])
	var guard := 0
	while not d.idle() and guard < 400000:
		guard += 1
		d.advance(h)
		var mode := str(d.ball["mode"])
		var pos: Vector2 = d.ball["pos"]
		if mode == "flight" and (d.ball["from"] as Vector2) != last_from:
			last_from = d.ball["from"]
			var k := int(d._beat.get("k", -1))
			var pk: int = d._prev_real(k) if k >= 0 else -1
			if pk >= 0 and str((d.events[pk] as Dictionary).get("kind", "")) == "handball" 					and MatchDirector.DISPOSALS.has(str((d.events[k] as Dictionary).get("kind", ""))) 					and d._restart(k) == "open":
				hb_total += 1
				var dist := (d.ball["from"] as Vector2).distance_to(d.ball["to"])
				hb_dists.append(dist)
				if float(d.ball["apex"]) >= 2.5:
					hb_as_kick += 1
		# A ball on the ground runs straight: its heading changes only when it
		# is pushed afresh (a knock, a bobble) or slides along the fence, never
		# by bending toward a player.
		if mode == "roll_to":
			roll_ticks += 1
		if mode == "loose" and prev_mode == "loose":
			var v: Vector2 = d.ball["vel"]
			var pushed := v.distance_to(last_vel * exp(-3.0 * h * MatchDirector.TEMPO)) > 0.05 * maxf(1.0, v.length())
			var fence := not MatchMotion.inside_oval(pos, 2.0)
			if not pushed and not fence and v.length() > 0.5 and last_vel.length() > 0.5 					and absf(v.angle_to(last_vel)) > 0.05:
				steer += 1
		last_vel = d.ball["vel"] if d.ball.has("vel") else Vector2.ZERO
		if mode == "held" and prev_mode != "held":
			takes += 1
			var holder: Dictionary = d.tokens[int(d.ball["holder"])]
			if last_pos.distance_to(holder["pos"]) > 3.0:
				snaps += 1
		var ph: Dictionary = d._phases[d._pi] if d._pi < d._phases.size() else {}
		if str(ph.get("t", "")) == "collect" and ph.has("roll"):
			var key := "%d:%d" % [int(d._beat.get("k", -1)), d._pi]
			collect_t[key] = float(collect_t.get(key, 0.0)) + h * MatchDirector.TEMPO
		last_pos = pos
		prev_mode = mode
	var long2 := 0
	var long4 := 0
	var worst := 0.0
	for key in collect_t:
		var t := float(collect_t[key])
		worst = maxf(worst, t)
		if t > 2.0:
			long2 += 1
		if t > 4.0:
			long4 += 1
	hb_dists.sort()
	var med := float(hb_dists[hb_dists.size() / 2]) if not hb_dists.is_empty() else 0.0
	var p90 := float(hb_dists[int(hb_dists.size() * 0.9)]) if not hb_dists.is_empty() else 0.0
	print("TRUTH handballs %d, drawn as kicks %d, median %.1f m, p90 %.1f m" % [hb_total, hb_as_kick, med, p90])
	print("TRUTH homing ticks %d, unpushed turns %d" % [roll_ticks, steer])
	print("TRUTH collects %d, over 2 s %d, over 4 s %d, longest %.1f s; snaps into hands %d" % [collect_t.size(), long2, long4, worst, snaps])
	_check(roll_ticks == 0 and steer == 0,
			"A ball on the ground never bends toward a player (%d homing ticks, %d turns without a push)" % [roll_ticks, steer])
	# Sim-sensitive, so a share and the hard cap, not an exact count.
	_check(long4 * 40 <= collect_t.size() and worst <= MatchDirector.COLLECT_LIMIT + 0.1,
			"The ball is rarely left waiting on its collector (%d of %d over 4 s, longest %.1f s)" % [long4, collect_t.size(), worst])
	# A share too: any sim change redraws the seeded match.
	_check(snaps * 40 <= takes, "The ball rarely jumps into a player's hands (%d of %d takes from more than 3 m)" % [snaps, takes])
	return [hb_total, hb_as_kick]


## Collection pauses (ROADMAP §1.11, "urgent regression"; register row 10):
## the ball waits while the player the log names runs over from far off. The
## view's role allocation now reads the log ahead: a set-up never claims a
## player the log needs next, and a presser closes on the carrier from the
## possession before his act (the 2026-10-08 record's named approach).
## Yardstick as tools/visual/trace_collect.gd: a collect of 1.5 s or more of
## match time. Seed 42: 31 such pauses (4 right after a pressure act, the named
## player 40 m off on average) before, 9 (0, 30 m) after; four trace seeds
## 139 -> 47. The caps leave room for sim changes redrawing the match (the
## 1.0.7 tuning measured 13: 14, director 2026-11-06, loosen to measured).
## Key posts (2026-11-07) re-lay each line, which redraws seed 42 to 18; over
## seeds 42 and 1-5 the total is unchanged (96 before, 95 after): 18.
## Clearing it out of defence (2026-11-07) kicks long from defensive 50 and a
## kick may hang longer for its receiver (MatchDirector KICK_HANG_MAX), and the
## weather merge redraws the match again: seed 42 has 15 (main 8; it swung 18
## to 8 on main from weather alone), over trace_collect's 12 matches 183 long
## collects (main 196). No worse than main, so main's cap stands: 18.
## Pooled over the tail seeds (2026-11-16): one match is a coin flip here too.
## Seed 42 alone swings 8 to 31 on changes that never touch the view, and on
## main c9f2b0cd7 it read 27 (Linux and Windows alike) while every PR's own run
## had passed 18: main was red on a redraw. Seeds 42 and 1-3 on that main:
## 27 + 26 + 28 + 29 = 110 (seeds 42 and 1-5: 142, up from 95 on 2026-11-07).
## The cap is main plus about one match's spread: 120; pressure at most 1 a match.
## A team-mate's hands on it are not a wait (row 197, 2026-11-16): while a man is
## down for a loose ball in the scrap (from going down to his hands reaching it),
## the ball is being played, so that time is not counted against the collect.
## Main has no such man (its scrap moved the ball with nobody on it): its 110 is
## unchanged. On main 739db4b22: 91; the spilled-ball scrap: 116, 1 after pressure.
## Set from the spread (2026-11-23, #2080): main 354ceeb9 read 118 and #2005 with
## #2080 read 123 with no real shift. Paired over 44 seeds (1-44) the change is
## -0.07 pauses a match (standard error 0.63); a match averages 25.7 with a
## spread of 5.5 to 5.8, so the four seeds sum to about 103 give or take 11.5.
## 120 sat 1.5 spreads above that and failed about one redraw in fourteen. 130 is
## 2.3 spreads up (about 1 in 100 at random). The price: a rise of 7 pauses a
## match (a quarter more, 28 on the four seeds) trips it more often than not;
## a smaller rise needs the paired seeds to see it.
const PAUSE_S := 1.5
const PAUSE_MAX := 130
const PAUSE_PRESSURE_MAX := 4


## Seed 42's pauses with the tail seeds' (from _test_tail_seeds), checked pooled.
func _test_collection_pauses(res: Dictionary, tail: Array) -> void:
	var own := _pauses(res)
	print("PAUSES %d of %.1f s or more (%d after pressure), named player %.0f m off on average" % [
			own[0], PAUSE_S, own[1], own[2]])
	var pauses := int(own[0]) + int(tail[0])
	var after_pressure := int(own[1]) + int(tail[1])
	print("PAUSES over seeds 42 and 1-3: %d (%d after pressure)" % [pauses, after_pressure])
	_check(pauses <= PAUSE_MAX,
			"Play rarely waits on a far collector (%d pauses of %.1f s or more over four seeds, at most %d)" % [pauses, PAUSE_S, PAUSE_MAX])
	_check(after_pressure <= PAUSE_PRESSURE_MAX,
			"A presser is already closing when he wins it (%d pauses after pressure over four seeds, at most %d)" % [after_pressure, PAUSE_PRESSURE_MAX])


## A match's collects of PAUSE_S or more: [pauses, after a pressure act, mean metres off].
func _pauses(res: Dictionary) -> Array:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var h := 1.0 / 30.0
	var cur = null
	var start := 0.0
	var dist := 0.0
	var kind := ""
	var pauses := 0
	var after_pressure := 0
	var far_sum := 0.0
	var hands := 0.0
	var guard := 0
	while not d.idle() and guard < 400000:
		guard += 1
		d.advance(h)
		var p = d._phases[d._pi] if d._pi < d._phases.size() else null
		if p == cur:
			if p != null and p.has("_by"):
				hands += h * MatchDirector.TEMPO
			continue
		if cur != null and str(cur.get("t", "")) == "collect" and kind != "" and d.time - start - hands >= PAUSE_S:
			pauses += 1
			far_sum += dist
			if kind == "pressure":
				after_pressure += 1
		cur = p
		kind = ""
		hands = 0.0
		if p != null and str(p.get("t", "")) == "collect" and int(p.get("who", -1)) >= 0:
			start = d.time
			dist = (d.tokens[int(p["who"])]["pos"] as Vector2).distance_to(d.ball["pos"])
			kind = str((d.events[d.cursor - 1] as Dictionary).get("kind", "")) if d.cursor > 0 else "?"
	return [pauses, after_pressure, far_sum / maxf(1.0, float(pauses))]


## The two tail checks, over four fixed seeds (42 and 1-3) rather than one:
## one match is a coin flip at a tail.
##  - A release is never far from its logged spot (under 15 m) on every seed.
##  - A handball is drawn as a handball: pooled over the seeds at most 2% are
##    drawn as kicks, no seed over 3%, each with over 100 handballs.
## Why 3% a seed and not 2%: a match has about 240 handballs and the true rate
## of drawing one as a kick is about 0.7% (1.7 expected). Five or more is a
## 3% chance, so a 2% bar per match fails at random on a healthy build (seed 42
## did, at 5 of 241, with the rate unchanged: 48 paired seeds showed no shift).
## Eight or more (3%) is about 0.04%, so a real fault still trips the cap, and
## pooled over about 1000 handballs the 2% bar is much stricter than the old
## single-match one. Do not tighten the per-seed cap back to 2%.
## Returns the seeds' collection pauses pooled, [pauses, after pressure], for
## _test_collection_pauses.
func _test_tail_seeds(truth_hb: Array) -> Array:
	var hb_total := int(truth_hb[0])
	var hb_kick := int(truth_hb[1])
	var worst_all := 0.0
	var worst_at := ""
	var worst_share := float(hb_kick) / maxf(1.0, float(hb_total))
	var all_over_100 := hb_total > 100
	var pooled := [0, 0]
	for seed in [1, 2, 3]:
		var res := _result(seed)
		var pa := _pauses(res)
		pooled[0] += int(pa[0])
		pooled[1] += int(pa[1])
		var w: Dictionary = _worst_release(res)
		print("TAIL seed %d worst release %.1f m: %s" % [seed, float(w["off"]), str(w["at"])])
		if float(w["off"]) > worst_all:
			worst_all = float(w["off"])
			worst_at = "seed %d, %s" % [seed, str(w["at"])]
		var hb := _handball_counts(res)
		hb_total += hb[0]
		hb_kick += hb[1]
		worst_share = maxf(worst_share, float(hb[1]) / maxf(1.0, float(hb[0])))
		all_over_100 = all_over_100 and hb[0] > 100
	_check(worst_all < 15.0, "No release far from the logged spot on seeds 1-3 either (worst %.1f m, %s)" % [worst_all, worst_at])
	_check(all_over_100 and hb_kick <= hb_total / 50,
			"A handball is drawn as a handball over four seeds (%d of %d drawn as kicks)" % [hb_kick, hb_total])
	_check(worst_share <= 0.03, "No seed draws over 3%% of its handballs as kicks (worst %.1f%%)" % (worst_share * 100.0))
	return pooled


## The release furthest from its logged spot: {off, at}, `at` the arrival itself, so a
## failure names the event to look at.
func _worst_release(res: Dictionary) -> Dictionary:
	var played := _play(res, res["events"], 1.0 / 60.0 * 4.0, false)
	var worst := {"off": 0.0, "at": {}}
	for a in (played["director"] as MatchDirector).arrivals:
		var off := absf((a["pos"] as Vector2).x - float(a["want_x"]))
		if off > float(worst["off"]):
			worst = {"off": off, "at": a}
	return worst


## Handballs of a match, and how many are drawn as kicks (a high arc), counted
## the way _test_truth counts them.
func _handball_counts(res: Dictionary) -> Array:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var hb_total := 0
	var hb_kick := 0
	var last_from := Vector2.INF
	var guard := 0
	while not d.idle() and guard < 400000:
		guard += 1
		d.advance(1.0 / 30.0)
		if str(d.ball["mode"]) == "flight" and (d.ball["from"] as Vector2) != last_from:
			last_from = d.ball["from"]
			var k := int(d._beat.get("k", -1))
			var pk: int = d._prev_real(k) if k >= 0 else -1
			if pk >= 0 and str((d.events[pk] as Dictionary).get("kind", "")) == "handball" 					and MatchDirector.DISPOSALS.has(str((d.events[k] as Dictionary).get("kind", ""))) 					and d._restart(k) == "open":
				hb_total += 1
				if float(d.ball["apex"]) >= 2.5:
					hb_kick += 1
	return [hb_total, hb_kick]


## Playtest freeze (mid play, live): resuming after a moment with no new
## events to show left the view idle without saying so, so the next moment
## card never came. play() on an idle view now reports finished.
func _test_play_when_idle(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.setup(res)
	pv.director.flush()
	var got := [false]
	pv.finished.connect(func(): got[0] = true)
	pv.play()
	_check(got[0] and not pv.playing, "Resuming with nothing new to show still hands back to the match screen")
	pv.free()


## Every club's numbers read on its own token: the number sits on the inner
## (secondary) disc, so it must contrast with that, not the outer ring.
func _test_numbers_readable() -> void:
	var pv := PitchView.new()
	var bad := []
	for code in GameDB.active_clubs(2027):
		var cols: Array = GameDB.club_colours(str(code))
		var disc: Color = cols[1]
		var num: Color = pv._readable_on(disc)
		var lum := func(c: Color) -> float: return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
		if absf(float(lum.call(disc)) - float(lum.call(num))) < 0.35:
			bad.append(str(code))
	_check(bad.is_empty(), "Every club's player numbers stand out on the token (%s)" % ", ".join(bad))
	pv.free()


## Your people on the oval: every token knows its player, a substitute takes the
## ring and the name with the slot, MatchRings picks the calls and the runs
## (yours only, capped), and the view names a scorer, and a ringed player with
## the ball, for a moment in real seconds. All of it presentation: nothing
## here writes to the match.
func _test_oval_people(res: Dictionary) -> void:
	var before: Array = (res["events"] as Array).duplicate(true)
	# Tokens carry the player, and a surname that fits a caption.
	var played := _play(res, res["events"], 1.0 / 15.0, false)
	var d: MatchDirector = played["director"]
	var by_num := [{}, {}]
	for side in range(2):
		for r in (res["roster"] as Array)[side]:
			(by_num[side] as Dictionary)[int(r["num"])] = str(r["id"])
	var who_ok := not d.tokens.is_empty()
	var swapped_ok := true
	for t in d.tokens:
		var sn := str(t.get("surname", ""))
		if str(t.get("pid", "")) == "" or sn == "" or sn.length() > 10:
			who_ok = false
		# After every interchange, the token is the player on now.
		if str((by_num[int(t["side"])] as Dictionary).get(int(t["num"]), "")) != str(t["pid"]):
			swapped_ok = false
	_check(who_ok, "Every token carries its player's id and a surname that fits a caption")
	var subs := 0
	for ev in res["events"]:
		if str(ev.get("kind", "")) == "sub":
			subs += 1
	_check(subs > 0 and swapped_ok, "A substitute takes the ring and the name with the slot (%d interchanges)" % subs)
	_check(GameDB.player_surname({"name": "Ari Bramble"}) == "Bramble"
			and GameDB.player_surname({"name": "Jack Papaioannou"}) == "Papaioann."
			and GameDB.player_surname({"name": ""}) == "Player",
			"A surname is the last word, and a long one is cut")

	# The ring: the runs, then the calls, yours only, no repeats, capped.
	var sim := _sim(7)
	var me := 0
	var mine: Array = (sim.squads[me] as Squad).ground
	var theirs: Array = (sim.squads[1] as Squad).ground
	var their_mid := {}
	var their_fwds := []
	for p in theirs:
		if their_mid.is_empty() and str(p["role"]) == "MID":
			their_mid = p
		if str(p["role"]) == "FWD":
			their_fwds.append(p)
	var defenders: Array = Matchups.defenders(mine)
	# A forward, so he is none of the defenders below nor the midfielder who tags.
	var focus := {}
	for p in mine:
		if focus.is_empty() and str(p["role"]) == "FWD":
			focus = p
	var on_sim := {}
	for p in mine + (sim.squads[me] as Squad).bench:
		on_sim[str(p["id"])] = true
	var list := []
	for p in GameDB.club_list("RIC"):
		list.append((p as Dictionary).duplicate(true))
	var tagger_id := str(MatchSim.tagger_for(mine)["id"])
	# Play through, the forward target (back 2026-11-07).
	sim.set_tactics(me, {"gameplan": "balanced", "focus_fwd": str(focus["id"]),
			"tag_id": str(their_mid["id"]), "pep": "steady"})
	# The sim sets up its own match-ups; those are not your calls, so not ringed.
	_check(MatchRings.ids(sim, me, list) == [str(focus["id"]), tagger_id],
			"With a play-through and a tag, the player and the tagger are ringed, not the default match-ups (%s)" % str(MatchRings.ids(sim, me, list)))
	_check(sim.set_interceptor(me, str(defenders[0]["id"]), false), "A spare is set on the sim")
	var kid := {}
	for p in list:
		if not on_sim.has(str(p["id"])):
			kid = p
			break
	Backing.start(kid, 2027, 1, 0)
	var ids := MatchRings.ids(sim, me, list)
	_check(ids == [str(kid["id"]), str(focus["id"]), tagger_id, str(defenders[0]["id"])],
			"A run comes first, then the calls: play-through, tagger, spare (%s)" % str(ids))
	# A match-up the sim makes is never a call of yours, so never ringed.
	var on_him := str((sim.duels[me] as Dictionary).get(str(their_fwds[1]["id"]), ""))
	var switched := {}
	for p in defenders:
		var pid := str(p["id"])
		if switched.is_empty() and pid != on_him and pid != str(defenders[0]["id"]):
			switched = p
	sim.set_matchup(me, str(their_fwds[1]["id"]), str(switched["id"]), true)
	ids = MatchRings.ids(sim, me, list)
	_check(not ids.has(str(switched["id"])) and ids.size() == 4,
			"A match-up the sim makes is not ringed (%s)" % str(ids))
	var theirs_ids := {}
	for p in (sim.squads[1] as Squad).ground + (sim.squads[1] as Squad).bench:
		theirs_ids[str(p["id"])] = true
	var only_mine := true
	for id in ids:
		if theirs_ids.has(str(id)):
			only_mine = false
	_check(only_mine, "Only your own players are ringed, never the man you tag or the forward you match up")
	var tt: Dictionary = sim.tactics[me]
	tt["focus_def"] = str(defenders[0]["id"])
	sim.set_tactics(me, tt)
	_check(MatchRings.ids(sim, me, list).count(str(defenders[0]["id"])) == 1,
			"A player with two calls on him is ringed once")
	for i in range(12):
		Backing.start(list[i], 2027, 1, 0)
	var capped := MatchRings.ids(sim, me, list)
	_check(capped.size() == MatchRings.MAX, "The most rings on the oval is %d" % MatchRings.MAX)

	# The view: rings, a scorer's name, a ringed player's name.
	var pv := PitchView.new()
	pv.size = Vector2(800, 600)
	pv.setup(res)
	var tok: Dictionary = pv.director.tokens[3]
	pv.set_rings([tok["pid"]])
	_check(pv.ringed(str(tok["pid"])) and not pv.ringed("nobody"), "The view rings the players it is given")
	pv.set_rings([])
	_check(not pv.ringed(str(tok["pid"])), "Clearing the rings clears them")
	var named := [""]
	var scorer := [""]
	pv.event_played.connect(func(ev):
		if str(ev.get("kind", "")) == "goal" and scorer[0] == "":
			var k: int = pv.director.token_of(ev)
			scorer[0] = str(pv.director.tokens[k]["surname"]) if k >= 0 else "?"
			named[0] = pv.caption_text())
	pv.set_speed(8.0)
	pv.play()
	var guard := 0
	while scorer[0] == "" and guard < 60000:
		guard += 1
		pv._process(1.0 / 60.0)
	_check(scorer[0] != "" and named[0] == scorer[0],
			"A goal names its scorer on the oval (%s)" % named[0])
	pv.pause()
	for i in range(20):
		pv._process(0.05)
	_check(pv.caption_text() == scorer[0], "The name is still there a second later, whatever the playback speed")
	for i in range(20):
		pv._process(0.05)
	_check(pv.caption_text() == "", "The name goes after a couple of seconds")
	# A ringed player who gets the ball is named, and a goal's name outranks it.
	var pv2 := PitchView.new()
	pv2.size = Vector2(800, 600)
	pv2.setup(res)
	var a: Dictionary = pv2.director.tokens[5]
	var b: Dictionary = pv2.director.tokens[6]
	pv2.set_rings([a["pid"]])
	pv2.director.actor = int(b["id"])
	pv2._process(0.0)
	_check(pv2.caption_text() == "", "A player with no ring is not named when he has the ball")
	pv2.director.actor = int(a["id"])
	pv2._process(0.0)
	_check(pv2.caption_text() == str(a["surname"]), "A ringed player is named when he has the ball")
	pv2.director.actor = int(b["id"])
	pv2._process(0.5)
	_check(pv2.caption_text() == str(a["surname"]), "His name stays long enough to read after the ball moves on")
	# A change of possession says nothing over the play (director, 2026-12-08:
	# "Remove it"): not when the other side wins it, not when it is forced.
	var pv3 := PitchView.new()
	pv3.size = Vector2(800, 600)
	pv3.setup(res)
	var home := -1
	var away := -1
	for t in pv3.director.tokens:
		if int(t["side"]) == 0 and home < 0:
			home = int(t["num"])
		if int(t["side"]) == 1 and away < 0:
			away = int(t["num"])
	pv3._cue_clanger({"kind": "kick", "side": 0, "num": home})
	pv3._cue_clanger({"kind": "handball", "side": 1, "num": away})
	_check(pv3.caption_text() == "", "The other side winning it in play carries no word")
	pv3._cue_clanger({"kind": "pressure", "side": 1, "num": away})
	_check(pv3.caption_text() == "", "A forced turnover carries no word")
	pv3._cue_clanger({"kind": "rebound", "side": 0, "num": home})
	pv3._cue_clanger({"kind": "mark", "side": 1, "num": away, "intercept": true})
	_check(pv3.caption_text() == "" and not pv3.shaking(), "A rebound or an intercept mark carries no word and no shake")
	# A clanger that says why names the cause over the player who erred, and the
	# change of possession that follows does not cover it; one with no cause says nothing.
	pv3._cue_clanger({"kind": "clanger", "side": 0, "num": home})
	_check(pv3.caption_text() == "", "A clanger with no cause says nothing")
	pv3._cue_clanger({"kind": "clanger", "side": 0, "num": home, "why": "wet"})
	_check(pv3.caption_text() == "Slippery ball", "A clanger names why it went astray")
	pv3._cue_clanger({"kind": "kick", "side": 1, "num": away})
	_check(pv3.caption_text() == "Slippery ball", "The possession after it does not cover the cause")
	for i in range(40):
		pv3._process(0.05)
	_check(pv3.caption_text() == "", "The cause goes after a second or two")
	# The club banner's light (UiKit.drift) is smooth: a pure function of time, monotone,
	# near-constant change per unit time, the same position at 30 and 60 fps.
	for fps in [30.0, 60.0]:
		var prev := 0.0
		var prev_step := -1.0
		var smooth := true
		var mono := true
		for f in range(1, 61):
			var v := UiKit.drift_at(float(f) / fps, 12.0)
			var step := v - prev
			if step < 0.0:
				mono = false
			if prev_step > 0.0 and absf(step - prev_step) > prev_step * 0.05:
				smooth = false
			prev = v
			prev_step = step
		_check(mono and smooth, "The banner light moves monotonically and smoothly across 60 frames at %d fps" % int(fps))
	_check(is_equal_approx(UiKit.drift_at(1.0, 12.0), UiKit.drift_at(30.0 / 30.0, 12.0)),
			"The light's place depends on time, not on the frame rate")
	# A layout refresh mid-sweep does not reset it.
	var duel := ClubDuel.new().setup("COL", "CAR")
	duel.size = Vector2(390, 120)
	duel._settle = 0.5
	duel.resized.emit()
	duel.size = Vector2(380, 120)
	_check(is_equal_approx(duel._settle, 0.5), "A layout refresh mid-sweep leaves the light where it is")
	duel.free()
	# The goal shake: the only one. Capped at a share of the oval's height at any screen
	# size (about 4 px on a phone), replaced and not stacked, and zero with it off.
	var was := GameState.screen_shake_on()
	GameState.set_screen_shake_on(true)
	for sz in [Vector2(390, 844), Vector2(1920, 1080)]:
		var pv4 := PitchView.new()
		pv4.size = sz
		pv4.setup(res)
		var sc := -1
		for t in pv4.director.tokens:
			if sc < 0:
				sc = int(t["num"])
		var cap := minf(pv4.pitch_rect().size.y * PitchView.SHAKE_SHARE, PitchView.SHAKE_MAX_PX)
		var worst := 0.0
		pv4._name_the_scorer({"kind": "goal", "side": 0, "num": sc})
		pv4._name_the_scorer({"kind": "goal", "side": 0, "num": sc})
		_check(pv4.shaking(), "A goal shakes the oval at %s" % [sz])
		for i in range(200):
			worst = maxf(worst, pv4.shake_offset().length())
			pv4._shake = maxf(0.0, pv4._shake - 0.001)
		_check(worst <= cap + 0.001 and worst > 0.0, "Shake offset %.2f px stays within the cap %.2f at %s" % [worst, cap, sz])
		_check(PitchView.SHAKE_TIME <= 0.2, "The shake lasts under a fifth of a second")
		if sz.x < 500:
			_check(cap <= 4.5, "On a phone the cap is about 4 px (%.2f)" % cap)
		else:
			_check(cap <= 4.0, "On a big monitor the cap stays small (%.2f)" % cap)
		pv4._shake = PitchView.SHAKE_TIME
		GameState.set_screen_shake_on(false)
		pv4._name_the_scorer({"kind": "goal", "side": 0, "num": sc})
		_check(pv4.shake_offset() == Vector2.ZERO, "With Screen shake off the offset is zero at %s" % [sz])
		GameState.set_screen_shake_on(true)
	GameState.set_screen_shake_on(false)
	pv3._cue_clanger({"kind": "clanger", "side": 0, "num": home, "why": "wet"})
	_check(pv3.caption_text() == "Slippery ball" and not pv3.shaking(), "With it off, the cause shows and the screen stays still")
	GameState.set_screen_shake_on(was)
	pv2._process(0.6)
	_check(pv2.caption_text() == "", "...and goes")
	pv2._name_the_scorer({"kind": "goal", "side": int(b["side"]), "num": int(b["num"])})
	pv2.director.actor = int(a["id"])
	pv2._process(0.0)
	_check(pv2.caption_text() == str(b["surname"]), "A goal's name outranks a touch")
	pv.free()
	pv2.free()
	_check(res["events"] == before, "Rings and names never write to an event")



## The dramatic close-ups are chosen from the presentation facts already in
## the log. They never roll their own football outcome, and every sequence is
## short enough to stay a beat rather than become a cutscene.
func _test_broadcast_vignettes() -> void:
	var final := {"kind": "final"}
	var close_set := {
		"kind": "goal", "side": 0, "q": 4, "set_shot": true,
		"goals": [10, 9], "behinds": [5, 4], "num": 10,
	}
	var ordinary_snap := {
		"kind": "goal", "side": 0, "q": 3, "set_shot": false,
		"goals": [8, 7], "behinds": [6, 8], "num": 23,
	}
	var mark := {"kind": "mark", "side": 0, "q": 2, "num": 4, "speccy": true}
	var ordinary_mark := {"kind": "mark", "side": 0, "q": 2, "num": 5, "speccy": false}
	var front := {"actor_pos": Vector2(10, 2), "ball_pos": Vector2(10, 2), "nearby": 4}
	var flank := {"actor_pos": Vector2(18, 31), "ball_pos": Vector2(18, 31), "nearby": 4}
	var defensive := {"actor_pos": Vector2(-32, 4), "ball_pos": Vector2(-32, 4), "nearby": 4}
	var boundary := {"actor_pos": Vector2(50, 38), "ball_pos": Vector2(83, 18), "nearby": 2}
	var line := {"actor_pos": Vector2(62, 4), "ball_pos": Vector2(85, 3), "nearby": 4}

	_check(BroadcastVignette.pick_kind(close_set, {}, final, front) == BroadcastVignette.AFTER_SIREN,
			"A close final set shot gets the final-kick broadcast scene")
	# The scene as a real match hands it over (T3.F-defects, audit 29): the sim logs
	# "End of quarter 4" between the last score and the siren, so the scene must
	# look past that line. A real full-time event list, its last score made a close
	# set shot: the after-the-siren scene must play from MatchScene's own lookup.
	var real: Array = _sim(4101).run()["events"].duplicate(true)
	var last := -1
	for i in range(real.size()):
		if str((real[i] as Dictionary).get("kind", "")) in ["goal", "behind"]:
			last = i
	_check(last >= 0 and str((real[real.size() - 1] as Dictionary).get("kind", "")) == "final",
			"A full match ends with the siren after its last score")
	if last >= 0:
		real = real.slice(0, last + 1) + real.slice(real.size() - 2)
		var shot: Dictionary = real[last]
		shot["kind"] = "goal"
		shot["set_shot"] = true
		shot["q"] = 4
		shot["side"] = 0
		shot["goals"] = [10, 9]
		shot["behinds"] = [5, 4]
		_check(str((real[last + 1] as Dictionary).get("kind", "")) == "quarter",
				"The end-of-quarter line sits between the last score and the siren")
		var nxt := BroadcastVignette.next_play_event(real, last)
		_check(BroadcastVignette.pick_kind(shot, real[last - 1], nxt, front) == BroadcastVignette.AFTER_SIREN,
				"A close set shot that is the match's last kick plays the after-the-siren scene")
	var easy_set := close_set.duplicate(true)
	easy_set["goals"] = [15, 9]
	_check(BroadcastVignette.pick_kind(easy_set, {}, final, front) != BroadcastVignette.AFTER_SIREN,
			"A comfortable final set shot is not dressed up as a dramatic final kick")
	_check(BroadcastVignette.pick_kind(ordinary_mark, {}, {}, front) == "",
			"An ordinary crowded mark is not silently promoted to a speccy")
	_check(BroadcastVignette.pick_kind(mark, {}, {}, front) == BroadcastVignette.SPECCY_FRONT,
			"A real speccy through the corridor gets the front-on speccy shot")
	# The front-on shot (director, 2026-10-14) is the low, tight staging frozen on the grab.
	_check(BroadcastVignette._sf_ready(), "The sheets hold the front-on speccy moves (the low, tight staging)")
	_check(BroadcastVignette.duration_for(BroadcastVignette.SPECCY_FRONT) > BroadcastVignette.SF_FREEZE,
			"The front-on speccy runs past the grab, so the still holds on it")
	var vig_on := BroadcastVignette.new()
	vig_on.setup(BroadcastVignette.SPECCY_FRONT, {"kind": "mark", "side": 0, "num": 4, "speccy": true}, {}, {"home": "FRE", "away": "MEL"})
	var on_figures := vig_on._sf_ready()
	vig_on.free()
	_check(on_figures, "A speccy event draws the front-on shot")
	_check(BroadcastVignette.pick_kind(mark, {}, {}, flank) == BroadcastVignette.SPECCY_SIDE,
			"A crowded mark near the flank gets the side-sit speccy shot")
	_check(BroadcastVignette.pick_kind(mark, {}, {}, defensive) == BroadcastVignette.SPECCY_DEFENSIVE,
			"A crowded mark running back in defence gets the defensive-mark shot")
	_check(BroadcastVignette.pick_kind(ordinary_snap, {}, {}, boundary) == BroadcastVignette.BOUNDARY_SNAP,
			"An open-play score from the pocket gets the boundary-snap shot")
	_check(BroadcastVignette.pick_kind(ordinary_snap, {}, {}, line) == "",
			"A snap from 23 metres is not a goal-line scramble, however crowded the goal square")
	var crumb := ordinary_snap.duplicate(true)
	crumb["crumb"] = true
	_check(BroadcastVignette.pick_kind(crumb, {}, {}, line) == BroadcastVignette.GOAL_LINE,
			"A crumb off a spoil gets the goal-line scramble")
	var crumb_behind := crumb.duplicate(true)
	crumb_behind["kind"] = "behind"
	_check(BroadcastVignette.pick_kind(crumb_behind, {}, {}, line) == BroadcastVignette.GOAL_LINE,
			"A crumb that misses gets the same scene")
	_check(BroadcastVignette.category(BroadcastVignette.SPECCY_FRONT)
			== BroadcastVignette.category(BroadcastVignette.SPECCY_SIDE),
			"Speccy variations share one frequency category")

	var quotas := []
	var quota_total := 0
	for i in range(200):
		var q := MatchSim.speccy_quota(8100 + i)
		quotas.append(q)
		quota_total += q
	var mean := float(quota_total) / float(quotas.size())
	_check(quotas.min() >= 0 and quotas.max() <= 2,
			"MatchSim hard-caps speccies at two in every match")
	_check(mean >= 0.65 and mean <= 0.95,
			"The deterministic MatchSim allowance averages about 0.8 per match (%.2f)" % mean)

	var all := [
		BroadcastVignette.SPECCY_FRONT, BroadcastVignette.SPECCY_SIDE,
		BroadcastVignette.SPECCY_DEFENSIVE, BroadcastVignette.AFTER_SIREN,
		BroadcastVignette.GOAL_LINE, BroadcastVignette.BOUNDARY_SNAP,
	]
	var short := true
	for kind in all:
		short = short and BroadcastVignette.duration_for(kind) <= 6.0
	_check(short, "Every broadcast vignette stays under six seconds")

	seed(271828)
	var expect := [randi(), randi(), randi()]
	seed(271828)
	BroadcastVignette.pick_kind(mark, {}, {}, front)
	BroadcastVignette.pick_kind(ordinary_snap, {}, {}, line)
	var got := [randi(), randi(), randi()]
	_check(got == expect, "Vignette selection draws nothing from the match/global RNG")

	# The close-ups are drawn with the pre-rendered figures (ARD-M8-007), not
	# silhouettes: the sheet holds every move they play, from the side they play it.
	var moves := {"idle": ["front", "back"], "jog": ["back_r"], "leap": ["front", "back"],
			"kick": ["back_r"], "snap": ["back_r"], "gather": ["back_r"], "lunge": ["side_l"]}
	var sheet_ok := true
	for anim in moves:
		for facing in moves[anim]:
			var strip: Dictionary = ((VignetteFigures.BODIES["average"]["anims"] as Dictionary).get(anim, {}) \
					as Dictionary).get(facing, {})
			sheet_ok = sheet_ok and int(strip.get("frames", 0)) > 0
	_check(sheet_ok, "The figure sheet holds every move the broadcast close-ups play")
	# Small men are drawn small: a crumber is a small forward, from his real height.
	var small_ok := BroadcastVignette.build_for({"height_cm": 178.0}) == "small" 			and BroadcastVignette.build_for({"height_cm": 190.0}) == "average" 			and BroadcastVignette.build_for({}) == "average"
	for anim in ["ready", "jog", "gather", "snap", "kick"]:
		small_ok = small_ok and VignetteFigures.has("small", anim, "back_r" if anim in ["gather", "snap", "kick", "jog"] else "back")
	_check(small_ok, "Small players are drawn on the small build, which holds the crumb and snap")
	# Both clubs wear their own guernseys; the featured player wears his own look.
	var star: Dictionary = GameDB.club_list("COL")[0]
	var vig := BroadcastVignette.new()
	vig.setup(BroadcastVignette.GOAL_LINE, {"kind": "goal", "side": 0, "crumb": true,
			"num": int(star["num"]), "player_id": str(star["id"])}, {}, {"home": "COL", "away": "CAR"})
	var bases: Array = (vig.material as ShaderMaterial).get_shader_parameter("kit_base")
	_check(bases.size() == 4 and bases[0] == GameDB.club_guernsey("COL")["base"]
			and bases[1] == GameDB.club_guernsey("CAR")["base"]
			and vig.get("_look") == GameDB.figure_look(star),
			"A broadcast close-up dresses both clubs and shows the featured player's own look")
	vig.free()


## A live score is painted in a club's own colour only where it can be read.
## Sydney's black accent on the dark panel was invisible (1.00:1).
func _test_score_colour() -> void:
	var unreadable: Array = []
	UiKit.apply_palette()
	for code in GameDB.club_order:
		if UiKit.contrast(UiKit.score_colour(str(code)), UiKit.PANEL) < 4.5:
			unreadable.append(str(code))
	# Collected and checked once: a floor counts rules, not data.
	_check(unreadable.is_empty(), "Every club's live score reads at 4.5:1 on the panel (%s)" % ", ".join(unreadable))
	var syd: Color = UiKit.score_colour("SYD")
	_check(syd != (GameDB.club_colours("SYD") as Array)[2], "Sydney's black accent is not used for its score on the dark panel")
	var legible: String = ""
	for code in GameDB.club_order:
		var cols: Array = GameDB.club_colours(str(code))
		if UiKit.contrast(cols[2], UiKit.PANEL) >= 4.5:
			legible = str(code)
			break
	_check(legible != "" and UiKit.score_colour(legible) == (GameDB.club_colours(legible) as Array)[2],
			"A club whose accent reads keeps its own colour for its score")


## ARD-M4-013: the three set-shot calls are three visibly different
## sequences, staged only from the players the log names.
func _test_set_shot_calls() -> void:
	var played_all := true
	var pass_ok := 0
	var pass_seen := 0
	var pack_ok := 0
	var pack_seen := 0
	var outcomes := {}
	# A bomb's pack can end several ways; a match whose bombs all end the
	# same way is followed by the next one (up to three) until two show.
	var runs := [["pass", 0], ["bomb", 0]]
	var r := -1
	while r + 1 < runs.size():
		r += 1
		var key := str(runs[r][0])
		var res := _set_call_match(key, int(runs[r][1]))
		if res.is_empty():
			played_all = false
			continue
		var evs: Array = res["events"]
		var d := MatchDirector.new()
		d.setup(res, evs)
		for k in range(evs.size()):
			var ev: Dictionary = evs[k]
			var kind := str(ev.get("kind", ""))
			if kind == "sub":
				# As playback does: the man coming on takes his number, so a pass to him finds him.
				d._sub(ev)
			elif kind == "pass":
				pass_seen += 1
				var nk := d._next_real(k)
				var want := d._actor_id(evs[nk]) if nk >= 0 else -1
				if want < 0:
					# The next event names nobody (a ball-up off his chance): the man it is kicked to.
					want = d._token_by_pid(str(ev.get("to_id", "")))
				for ph in d._pass_phases(k):
					if str(ph["t"]) == "flight" and int(ph.get("recv", -1)) == want and want >= 0:
						pass_ok += 1
			elif kind == "pack":
				pack_seen += 1
				var out := str(ev.get("outcome", ""))
				outcomes[out] = true
				var phs: Array = d._pack_phases(k)
				var members := []
				var recv := -2
				for ph in phs:
					if str(ph["t"]) == "pack":
						members = ph["members"]
					if str(ph["t"]) == "flight":
						recv = int(ph.get("recv", -1))
				var good := members.size() >= 4
				for id_key in ["marker_id", "spoiler_id", "defender_id"]:
					var tk := d._token_by_pid(str(ev.get(id_key, "")))
					if tk >= 0 and not members.has(tk):
						good = false
				if out == "marked":
					good = good and recv == d._token_by_pid(str(ev.get("marker_id", "")))
				if good:
					pack_ok += 1
		var played := _play(res, evs, 1.0 / 60.0 * 4.0, false)
		if played["stalled"] or (played["out"] as Array).size() != evs.size():
			played_all = false
		if key == "bomb" and outcomes.size() < 2 and runs.size() < 4:
			runs.append(["bomb", int(res["seed_i"]) + 1])
	_check(pass_seen > 0 and pass_ok == pass_seen,
			"Playing on is a kick to the teammate leading up, or to the man who cuts it off (%d of %d)" % [pass_ok, pass_seen])
	_check(pack_seen > 0 and pack_ok == pack_seen and outcomes.size() >= 2,
			"A bomb goes up into a pack of the players the log names, and ends as logged (%d of %d, %s)" % [
					pack_ok, pack_seen, str(outcomes.keys())])
	_check(played_all, "Matches with every set-shot call play through to the end")


## A live match where the home coach makes `key` at every set shot offered.
func _set_call_match(key: String, from := 0) -> Dictionary:
	for i in range(from, 40):
		var sim := _sim(600 + i)
		sim.moment_side = 0
		var picked := 0
		var guard := 0
		while sim.current_quarter <= 4 and guard < 8:
			guard += 1
			sim.begin_quarter()
			while not sim.continue_quarter():
				var m := sim.pending_moment
				var c := int(m.get("default", 0))
				if str(m["kind"]) == "set_shot":
					var opts: Array = m["options"]
					for j in range(opts.size()):
						if str((opts[j] as Dictionary).get("key", "")) == key:
							c = j
							picked += 1
				sim.resolve_moment(c)
			sim.end_quarter()
		if picked >= 3:
			var res := sim.result()
			res["home"] = "RIC"
			res["away"] = "SYD"
			res["label"] = "Round 1"
			res["seed_i"] = i
			return res
	return {}

## ARD-M8-003 persistent identity: only the players whose job the match
## recorded are named on the oval (tagger and his man, the loose defender),
## and nobody is when the match recorded no jobs.
func _test_role_labels(res: Dictionary) -> void:
	var plain := MatchDirector.new()
	var bare := res.duplicate()
	bare["timeline"] = []
	plain.setup(bare, res["events"])
	_check(plain.role_labels().is_empty(), "No recorded jobs, no names on the oval")
	var d := MatchDirector.new()
	d.setup(bare, res["events"])
	var pick := func(side: int, role: String) -> Dictionary:
		for t in d.tokens:
			if int(t["side"]) == side and str(t["role"]) == role:
				return t
		return {}
	var tagger: Dictionary = pick.call(1, "MID")
	var target: Dictionary = pick.call(0, "MID")
	var loose: Dictionary = pick.call(1, "DEF")
	d._tac[1] = {"side": 1, "bursts": [], "tagger": str(tagger["pid"]), "tag": str(target["pid"]),
			"loose": str(loose["pid"]), "duels": {}}
	d._assign()
	var got: Array = d.role_labels()
	var want := [int(tagger["id"]), int(target["id"]), int(loose["id"])]
	var same := got.size() == want.size()
	for id in want:
		same = same and got.has(id)
	_check(same, "The tagger, his man and the loose defender are named, and only them (%s against %s)" % [str(got), str(want)])

## ARD-M8-003 step 3, the first demonstration: a side that floods behind the
## ball (its own recorded call) has visibly more players between the ball and
## its goal on the opposition's entries than ordinary coverage, and only when
## the match recorded the call.
func _test_flood_shape(res: Dictionary) -> void:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var behind := func(bursts: Array) -> int:
		d._tac[1] = {"side": 1, "bursts": bursts}
		var n := 0
		# Side 0 attacks toward +x: the ball in side 1's half, near and far.
		for bx in [20.0, 40.0, 55.0]:
			for t in d.tokens:
				if int(t["side"]) == 1 and (d._structure_spot(t, Vector2(bx, 0.0), 0) as Vector2).x > bx:
					n += 1
		return n
	var plain: int = behind.call([])
	var other: int = behind.call(["push"])   # a call made with the ball only (Throw numbers at it goes to the ball both ways: gap 14)
	var flood: int = behind.call(["flood"])
	_check(flood >= plain + 6,
			"Flooding puts more players behind the ball on the opposition's entries (%d against %d over three entries)" % [flood, plain])
	_check(other == plain, "Only a recorded flood changes the shape (%d with another call, %d without)" % [other, plain])
	d._tac[1] = {}


## High Press pilot, V1-V3 (director, 2026-10-11): from its recorded plan, a
## side that presses stands higher while the ball is in its opponents' back half
## or the middle, narrower, and only then; the plan changes nothing else.
func _test_press_shape(res: Dictionary) -> void:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	# Side 0 attacks toward +x; side 1 defends the +x goal and presses (or not).
	# Its height is how far up the ground it stands, from its own goal end, over
	# three balls in its opponents' back half, plus its width (spread across).
	var stand := func(plan: String, bx0: float) -> Dictionary:
		d._tac[1] = {"side": 1, "plan": plan, "bursts": []}
		var high := 0.0
		var wide := 0.0
		var n := 0
		var front := -1.0e9
		var back := 1.0e9
		var mid_gap := 0.0
		var mids := 0
		var back_h := 0.0
		var backs := 0
		for t in d.tokens:
			if int(t["side"]) == 1:
				var p: Vector2 = d._structure_spot(t, Vector2(bx0, 0.0), 0)
				high += -p.x
				wide += absf(p.y)
				front = maxf(front, -p.x)
				back = minf(back, -p.x)
				if str(t["role"]) == "DEF":
					back_h += -p.x
					backs += 1
				if str(t["role"]) != "FWD" and str(t["role"]) != "DEF":
					mid_gap += absf(p.x - bx0)
					mids += 1
				n += 1
		return {"high": high / n, "wide": wide / n, "span": front - back, "mid_gap": mid_gap / maxi(1, mids), "back": back_h / maxi(1, backs)}
	var worst := 1.0e9
	for bx in [5.0, -10.0, -30.0, -50.0]:
		# Side 1 faces -x, so its own goal end is +x: "up the ground" is -x.
		var base: Dictionary = stand.call("balanced", bx)
		var press: Dictionary = stand.call("defensive", bx)
		worst = minf(worst, float(press["back"]) - float(base["back"]))
		_check(float(press["wide"]) < float(base["wide"]), "The press stands narrower (ball at %d: %.1f v %.1f)" % [int(bx), float(press["wide"]), float(base["wide"])])
	# One band around the ball: front to back inside 70 m, the midfield within
	# 25 m of the ball (balls in the opponents' back half and the middle).
	for bx in [5.0, -10.0, -30.0]:
		var pb: Dictionary = stand.call("defensive", bx)
		_check(float(pb["span"]) <= 70.0 and float(pb["mid_gap"]) <= 25.0,
				"The press is one band round the ball (ball at %d: %.0f m front to back, midfield %.0f m off it)" % [int(bx), float(pb["span"]), float(pb["mid_gap"])])
	_check(worst >= 12.0, "The press side's back line stands at least 12 m higher with the ball in their opponents' back half or the middle (least gain %.1f m)" % worst)
	# The ball deep at the press side's own end (world x of 60): no change.
	var far_base: Dictionary = stand.call("balanced", 60.0)
	var far_press: Dictionary = stand.call("defensive", 60.0)
	_check(absf(float(far_press["high"]) - float(far_base["high"])) < 0.01, "The shape is the same when the ball is at their own end")
	# The faint press zone (director, 2026-10-11): strongest over the opponents'
	# back third, a quarter of it in the middle, none in their forward third (the
	# sim's own zone table); it fades in and out, never pops.
	_check(is_equal_approx(MatchDirector.press_zone_strength(40.0), 1.0)
			and is_equal_approx(MatchDirector.press_zone_strength(0.0), 0.25)
			and MatchDirector.press_zone_strength(-40.0) == 0.0,
			"The press zone follows the sim's zones: full in their back third, a quarter in the middle, none in their forward third")
	# The field is soft-edged (no step between zones, none anywhere), and full / none far in.
	var jump := 0.0
	var xs := -70.0
	while xs < 70.0:
		jump = maxf(jump, absf(MatchDirector.press_zone_field(xs + 0.5) - MatchDirector.press_zone_field(xs)))
		xs += 0.5
	_check(jump < 0.06 and is_equal_approx(MatchDirector.press_zone_field(60.0), 1.0) and MatchDirector.press_zone_field(-60.0) == 0.0,
			"The press zone's edges are feathered, never a step (largest change per half metre %.3f)" % jump)
	d._tac[1] = {"side": 1, "plan": "defensive", "bursts": []}
	d._poss = 0
	d.ball["pos"] = Vector2(-30.0, 0.0)
	_check(d.press_zone_on(1) and not d.press_zone_on(0), "The zone is on for the press side only, while it hunts")
	d._poss = 1
	_check(d.press_zone_on(1), "...and stays on when it has the ball: the tint follows the plan")
	_check(d.press_zone_level(1) == MatchDirector.PRESS_ZONE_STANDING and not d.press_zone_hunting(1), "...at half strength while it has the ball")
	d._poss = 0
	_check(d.press_zone_level(1) == 1.0 and d.press_zone_hunting(1), "...and at full strength while it hunts without the ball")
	d._poss = 1
	d.ball["pos"] = Vector2(40.0, 0.0)
	_check(d.press_zone_on(1), "...wherever the ball is")
	d._tac[1] = {"side": 1, "plan": "balanced", "bursts": []}
	_check(not d.press_zone_on(1) and d.press_zone_level(1) == 0.0, "...and off under any other plan")
	d._tac[1] = {"side": 1, "plan": "defensive", "bursts": []}
	d.ball["pos"] = Vector2(-30.0, 0.0)
	d._poss = 0
	MatchDirector.debug_no_press_shape = true
	_check(not d.press_zone_on(1), "No zone when the shape is off")
	MatchDirector.debug_no_press_shape = false
	var pvs = load("res://scripts/ui/PitchView.gd")
	_check(pvs.ease_fade(0.0) == 0.0 and pvs.ease_fade(1.0) == 1.0 and pvs.ease_fade(0.1) < 0.05
			and is_equal_approx(pvs.ease_fade(0.5), 0.5) and float(pvs.PRESS_FADE_SECS) >= 2.0,
			"The zone eases in and out over 2.5 s, not linearly")
	# The tint is the press club's own colour and shows on a phone (director,
	# 2026-10-13: 0.12 moved a channel 8-11 of 255, a darker turf stripe). At full
	# strength the mix with the turf must move a channel by at least 12% of the range
	# (30/255) and keep the club's hue, whatever the club (navy and brown included).
	var turf: Color = pvs.PRESS_TURF
	var pa := float(pvs.PRESS_ZONE_ALPHA)
	# Director, 2026-10-13: "right colour, about half as strong" (0.4 -> 0.3: 0.2 lost the hue).
	_check(is_equal_approx(pa, 0.3), "The press tint is laid at 0.3, lighter than the first 0.4 and not so light the club colour is lost")
	var tint_ok := true
	var tint_note := ""
	for code in ["FRE", "MEL", "WBD", "STK", "CAR", "HAW"]:
		var w: Color = pvs.press_zone_colour(code)
		var mix := Color(turf.r * (1.0 - pa) + w.r * pa, turf.g * (1.0 - pa) + w.g * pa, turf.b * (1.0 - pa) + w.b * pa)
		var shift := maxf(absf(mix.r - turf.r), maxf(absf(mix.g - turf.g), absf(mix.b - turf.b)))
		var slot := 1 if code == "WBD" else 0
		var club_h: float = (GameDB.club_colours(code)[slot] as Color).h * 360.0
		var dh := absf(fposmod(mix.h * 360.0 - club_h + 180.0, 360.0) - 180.0)
		if shift < 0.12 or dh > 30.0:
			tint_ok = false
			tint_note += " %s shift %.0f/255 hue off %.0f" % [code, shift * 255.0, dh]
	_check(tint_ok, "The press tint shows on a phone and is the press club's colour:" + tint_note)
	var black: Color = pvs.press_zone_colour("COL")
	_check(black.v < 0.2 and float(turf.g) - (turf.g * (1.0 - pa) + black.g * pa) >= 0.05,
			"A club with no hue (Collingwood) gets a dark wash that still darkens the turf visibly")
	# The end a side kicks to is drawn in that side's colour (director, 2026-11-11:
	# "need to make it more obvious somehow which end your team is kicking toward").
	# The colour is the disc's own, bright enough for a dark club to read on the turf,
	# and the two ends never look alike.
	var end_ok := true
	var end_note := ""
	for code in GameDB.clubs.keys():
		var kit: Dictionary = pvs.kits_for(code, "FRE" if code != "FRE" else "MEL")[0]
		var ec: Color = pvs.end_colour(kit)
		var kb: Color = kit.get("base", Color.WHITE)
		var same_hue: bool = kb.s < 0.2 or absf(fposmod((ec.h - kb.h) * 360.0 + 180.0, 360.0) - 180.0) < 1.0
		var bright: bool = ec.v >= 0.9 or ec == pvs.END_BLACK
		if not bright or not same_hue or UiKit.colour_distance(ec, turf) < 25.0:
			end_ok = false
			end_note += " %s (%s on turf %.0f)" % [code, ec.to_html(false), UiKit.colour_distance(ec, turf)]
	_check(end_ok, "Every club's kicking-end colour is its disc's hue and reads on the turf:" + end_note)
	var ends_apart := true
	var apart_note := ""
	for pair in [["FRE", "MEL"], ["CAR", "GEE"], ["COL", "STK"], ["WCE", "RIC"], ["BRL", "MEL"]]:
		var ks: Array = pvs.kits_for(pair[0], pair[1])
		var gap: float = UiKit.colour_distance(pvs.end_colour(ks[0]), pvs.end_colour(ks[1]))
		if gap < 15.0:
			ends_apart = false
			apart_note += " %s v %s %.0f" % [pair[0], pair[1], gap]
	_check(ends_apart, "The two ends are told apart by colour:" + apart_note)
	_check(float(pvs.END_LINE_W) >= 2.5 and float(pvs.END_FILL_ALPHA) >= 0.4,
			"The goal square a side kicks to is drawn heavier than the ground's white lines, and filled")
	# Director, 2026-11-11: "the 50 metre arcs should also have the number 50 in them".
	_check(int(pvs.fifty_font_size(2.2)) >= 13 and int(pvs.fifty_font_size(6.0)) == 42,
			"The painted 50 grows with the ground and never drops under the oval's 13 px text floor")
	_check(float(pvs.FIFTY_FROM_BOUNDARY_M) >= 8.0 and float(pvs.FIFTY_FROM_BOUNDARY_M) <= 25.0,
			"Each arc's two 50s sit near the boundary, not in the corridor")
	d._tac[1] = {}
	# The line, once: only the pressing side's opponents' disposals open it.
	var tl := [{"at": 0, "side": 1, "plan": "defensive"}, {"at": 0, "side": 0, "plan": "balanced"}]
	var said := [false, false]
	_check(MatchNotes.press_trigger(tl, 3, {"kind": "kick", "side": 1}, said) == -1, "No line when the press side has the ball")
	_check(MatchNotes.press_trigger(tl, 3, {"kind": "goal", "side": 0}, said) == -1, "No line on a goal")
	_check(MatchNotes.press_trigger(tl, 3, {"kind": "kick", "side": 0}, said) == 1, "The line comes the first time the press side defends")
	said[1] = true
	_check(MatchNotes.press_trigger(tl, 9, {"kind": "kick", "side": 0}, said) == -1, "...and only once")
	_check(MatchNotes.press_trigger([{"at": 5, "side": 1, "plan": "defensive"}], 3, {"kind": "kick", "side": 0}, [false, false]) == -1, "No line before the plan is set")
	_check(MatchNotes.press_line("RIC").ends_with("push up to press."), "The line reads as a commentator would say it")


## ARD-M8-003 step 3, the second demonstration: attacking (stack) against
## defensive (flood) setups at the 2026 centre ball-up, each from the side's
## recorded call, and every setup legal under 6-6-6 (four in the square, six
## in each arc, the wings outside the square).
func _test_centre_setups(res: Dictionary) -> void:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var wings := func(bursts: Array) -> Array:
		d._tac[0] = {"side": 0, "bursts": bursts}
		var out := []
		for t in d.tokens:
			if int(t["side"]) == 0 and (str(t["slot"]) == "WL" or str(t["slot"]) == "WR"):
				out.append(d._centre_spot(t, -1))
		return out
	var legal := true
	for bursts in [[], ["stack"], ["flood"]]:
		d._tac[0] = {"side": 0, "bursts": bursts}
		var sq := 0
		var arcs := [0, 0]
		for t in d.tokens:
			if int(t["side"]) != 0:
				continue
			var p: Vector2 = d._centre_spot(t, -1)
			if absf(p.x) <= 25.0 and absf(p.y) <= 25.0:
				sq += 1
			if p.x >= MatchMotion.GOAL_X - 50.0:
				arcs[0] += 1
			elif p.x <= -(MatchMotion.GOAL_X - 50.0):
				arcs[1] += 1
		if sq != 4 or arcs[0] != 6 or arcs[1] != 6:
			legal = false
	var plain: Array = wings.call([])
	var stack: Array = wings.call(["stack"])
	var flood: Array = wings.call(["flood"])
	var crashed := stack.size() == 2
	for w in stack:
		crashed = crashed and absf((w as Vector2).x) <= 5.0 and absf((w as Vector2).y) > 25.0 and absf((w as Vector2).y) < absf((plain[0] as Vector2).y)
	var dropped := flood.size() == 2
	for w in flood:
		dropped = dropped and (w as Vector2).x < -12.0
	_check(legal, "Every centre ball-up setup keeps 6-6-6: four in the square, six in each arc")
	_check(crashed and dropped,
			"Stacking puts the wings on the square's edge; flooding drops them behind the ball (%s / %s / %s)" % [str(plain), str(stack), str(flood)])
	d._tac[0] = {}


## P-12 (director, 2026-10-18: "the oval answers a structural call"): each call
## that had no drawn shape now has one, from what the engine does with it,
## measured against Balanced at three balls (side 0's back half, the middle, its
## forward half), and only for the side whose recorded call it is.
func _test_call_shapes(res: Dictionary) -> void:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var balls := [Vector2(-30.0, 6.0), Vector2(0.0, -4.0), Vector2(30.0, 8.0)]
	# Side 0 (attacking +x) with `call`, `poss` in possession: where each of its
	# players stands for each ball, and what the shape is made of.
	var stand := func(call: Dictionary, poss: int, side := 0) -> Dictionary:
		d._tac[side] = call.duplicate()
		d._tac[side]["side"] = side
		var pos := []
		var wide := 0.0
		var deep := 0.0
		var ahead := 0
		var mid_gap := 0.0
		var span := 0.0
		var back := 0.0
		var n := 0
		for bp in balls:
			var front := -1.0e9
			var rear := 1.0e9
			for t in d.tokens:
				if int(t["side"]) != 0:
					continue
				var p: Vector2 = d._structure_spot(t, bp, poss)
				pos.append(p)
				wide += absf(p.y)
				deep += p.x
				n += 1
				front = maxf(front, p.x)
				rear = minf(rear, p.x)
				if p.x > (bp as Vector2).x:
					ahead += 1
				if str(t["role"]) == "MID" or str(t["role"]) == "RUCK":
					mid_gap += p.distance_to(bp)
				if str(t["role"]) == "DEF":
					back += p.x
			span += front - rear
		d._tac[side] = {}
		return {"pos": pos, "wide": wide / n, "deep": deep / n, "ahead": ahead, "mid_gap": mid_gap,
				"span": span / 3.0, "back": back}
	var same := func(a: Dictionary, b: Dictionary) -> bool:
		for i in range((a["pos"] as Array).size()):
			if ((a["pos"] as Array)[i] as Vector2).distance_to((b["pos"] as Array)[i]) > 0.01:
				return false
		return true
	var plain := {"plan": "balanced", "bursts": []}
	var bal_has: Dictionary = stand.call(plain, 0)
	var bal_not: Dictionary = stand.call(plain, 1)
	# Attack Corridor: narrower with the ball, the corridor full; nothing without it.
	var att: Dictionary = stand.call({"plan": "attacking", "bursts": []}, 0)
	_check(float(att["wide"]) <= 0.75 * float(bal_has["wide"]) and same.call(stand.call({"plan": "attacking", "bursts": []}, 1), bal_not),
			"Attack Corridor narrows into the corridor with the ball, by a quarter or more (%.1f m from the centre line against %.1f), and only with it" % [float(att["wide"]), float(bal_has["wide"])])
	# Controlled Tempo: wider with the ball and its lines in short around it.
	var con: Dictionary = stand.call({"plan": "controlled", "bursts": []}, 0)
	_check(float(con["wide"]) >= 1.15 * float(bal_has["wide"]) and float(con["span"]) <= float(bal_has["span"]) - 8.0
			and same.call(stand.call({"plan": "controlled", "bursts": []}, 1), bal_not),
			"Controlled Tempo spreads wide with the ball (%.1f m against %.1f) and its lines come in short (%.0f m front to back against %.0f), only with the ball" % [float(con["wide"]), float(bal_has["wide"]), float(con["span"]), float(bal_has["span"])])
	# Win Contest: the midfield on the ball, both ways.
	var ctn_has: Dictionary = stand.call({"plan": "contest", "bursts": []}, 0)
	var ctn_not: Dictionary = stand.call({"plan": "contest", "bursts": []}, 1)
	_check(float(ctn_has["mid_gap"]) <= 0.7 * float(bal_has["mid_gap"]) and float(ctn_not["mid_gap"]) <= 0.7 * float(bal_not["mid_gap"]),
			"Win Contest keeps its midfield on the ball, a third closer or more (%.0f and %.0f m in all against %.0f and %.0f)" % [float(ctn_has["mid_gap"]), float(ctn_not["mid_gap"]), float(bal_has["mid_gap"]), float(bal_not["mid_gap"])])
	# ...and extra numbers at every stoppage: the centre bounce set up as a
	# stack (a flood or stack burst still has the say), and a bigger pack at a
	# ball-up.
	d._tac[0] = {"side": 0, "plan": "contest", "bursts": []}
	var centre_ok := d._centre_setup(0) == "stack" and d._centre_setup(1) == ""
	d._tac[0] = {"side": 0, "plan": "contest", "bursts": ["flood"]}
	centre_ok = centre_ok and d._centre_setup(0) == "flood"
	var bu := -1
	for i in range((res["events"] as Array).size()):
		if str(res["events"][i].get("kind", "")) == "ballup" and d._next_real(i) >= 0:
			bu = i
			break
	var packs := func(plan: String) -> Array:
		d._tac[0] = {"side": 0, "plan": plan, "bursts": []}
		var per := [0, 0]
		for ph in d._ballup_phases(bu):
			if str((ph as Dictionary)["t"]) == "pack":
				for id in (ph as Dictionary)["members"]:
					per[int(d.tokens[id]["side"])] += 1
		return per
	var pack_bal: Array = packs.call("balanced")
	var pack_ctn: Array = packs.call("contest")
	_check(centre_ok and bu >= 0 and int(pack_ctn[0]) > int(pack_bal[0]) and int(pack_ctn[0]) >= 3 + MatchDirector.CONTEST_PACK and int(pack_ctn[1]) == int(pack_bal[1]),
			"Win Contest sends extra numbers to every stoppage: a stacked centre bounce, a ball-up pack of %d against %d (the other side's %d unchanged)" % [int(pack_ctn[0]), int(pack_bal[0]), int(pack_ctn[1])])
	d._tac[0] = {}
	# Throw numbers at it (row 201 gap 14): more men at the ball wherever it is,
	# with it and without it, not the whole side lifted forward like Push.
	var sg_has: Dictionary = stand.call({"plan": "balanced", "bursts": ["surge"]}, 0)
	var sg_not: Dictionary = stand.call({"plan": "balanced", "bursts": ["surge"]}, 1)
	var near20 := func(st: Dictionary) -> int:
		var k := 0
		var per := int((st["pos"] as Array).size() / balls.size())
		for i in range((st["pos"] as Array).size()):
			if ((st["pos"] as Array)[i] as Vector2).distance_to(balls[i / per]) <= 20.0:
				k += 1
		return k
	_check(int(near20.call(sg_has)) >= int(near20.call(bal_has)) + 6 and int(near20.call(sg_not)) >= int(near20.call(bal_not)) + 6,
			"Throw numbers at it puts at least six more men within 20 m of the ball over three balls, with it (%d against %d) and without it (%d against %d)" % [
				int(near20.call(sg_has)), int(near20.call(bal_has)), int(near20.call(sg_not)), int(near20.call(bal_not))])
	_check(absf(float(sg_has["deep"]) - float(bal_has["deep"])) < 8.0,
			"...without lifting the whole side forward like Push (its centre %.1f m against %.1f)" % [float(sg_has["deep"]), float(bal_has["deep"])])
	# Slow it down: deeper both ways, wider with the ball.
	var hd_has: Dictionary = stand.call({"plan": "balanced", "bursts": ["hold"]}, 0)
	var hd_not: Dictionary = stand.call({"plan": "balanced", "bursts": ["hold"]}, 1)
	_check(float(hd_has["deep"]) <= float(bal_has["deep"]) - 10.0 and float(hd_not["deep"]) <= float(bal_not["deep"]) - 10.0
			and float(hd_has["wide"]) >= 1.15 * float(bal_has["wide"]),
			"Slow it down sits at least 10 m deeper both ways (%.0f / %.0f against %.0f / %.0f) and spreads wide with the ball" % [float(hd_has["deep"]), float(hd_not["deep"]), float(bal_has["deep"]), float(bal_not["deep"])])
	# The pace each call moves at comes from the engine's legs.
	var paces := []
	for c in [{"plan": "balanced", "bursts": []}, {"plan": "attacking", "bursts": []}, {"plan": "controlled", "bursts": []},
			{"plan": "balanced", "bursts": ["surge"]}, {"plan": "balanced", "bursts": ["hold"]}]:
		d._tac[0] = c
		paces.append(d._call_pace(0))
	d._tac[0] = {}
	_check(is_equal_approx(float(paces[0]), 1.0) and float(paces[1]) > 1.0 and float(paces[2]) < 1.0 and float(paces[3]) > 1.0 and float(paces[4]) < 1.0,
			"Attack Corridor and Throw numbers at it move quicker, Controlled Tempo and Slow it down slower (%s)" % str(paces))
	# Only the recorded call: another side's call, a call with no shape here
	# (the stack) and the capture switch all leave Balanced as it was.
	var only := true
	for c in [{"plan": "attacking", "bursts": []}, {"plan": "controlled", "bursts": ["hold"]}, {"plan": "contest", "bursts": ["surge"]}]:
		d._tac[1] = c.duplicate()
		only = only and same.call(stand.call(plain, 0), bal_has) and same.call(stand.call(plain, 1), bal_not)
		d._tac[1] = {}
	only = only and same.call(stand.call({"plan": "balanced", "bursts": ["stack"]}, 0), bal_has)
	MatchDirector.debug_no_press_shape = true
	for c in [{"plan": "attacking", "bursts": ["surge"]}, {"plan": "contest", "bursts": ["hold"]}]:
		only = only and same.call(stand.call(c, 0), bal_has)
	MatchDirector.debug_no_press_shape = false
	_check(only, "A shape changes only for the side whose call it is, and --noshape draws every call as Balanced")


## Every call drawn through real playback: the calls change each passage (both
## sides, every plan and short call), and nobody jumps, leaves the oval or
## holds up the log.
func _test_call_playback(res: Dictionary) -> void:
	var evs: Array = (res["events"] as Array).slice(0, 640)
	var opening := [{}, {}]
	for e in res["timeline"]:
		if int(e["at"]) == 0:
			opening[int(e["side"])] = e
	var calls := [[["attacking", ["surge"]], ["contest", ["hold"]]],
			[["controlled", ["hold"]], ["defensive", ["surge"]]],
			[["balanced", []], ["attacking", ["flood"]]],
			[["contest", ["surge"]], ["controlled", []]]]
	var tl := []
	for k in range(calls.size()):
		for side in range(2):
			var e: Dictionary = (opening[side] as Dictionary).duplicate(true)
			e["at"] = k * 160
			e["side"] = side
			e["plan"] = calls[k][side][0]
			e["bursts"] = calls[k][side][1]
			tl.append(e)
	var r2 := res.duplicate()
	r2["timeline"] = tl
	var played := _play(r2, evs, 1.0 / 60.0 * 4.0)
	_check(not played["stalled"] and (played["out"] as Array).size() == evs.size(),
			"With every call drawn, playback releases all %d events (%d)" % [evs.size(), (played["out"] as Array).size()])
	_check(int(played["nan"]) == 0 and int(played["outside"]) == 0 and float(played["max_step"]) < 2.2,
			"With every call drawn, nobody leaves the oval or jumps (%d outside, largest step %.2f m)" % [int(played["outside"]), float(played["max_step"])])


## The feed marks a call (P-12): a plan set at quarter time gives one start line,
## carried on over a break it says so, and a short call running out gives one
## end line - mid-quarter or at the break, never both. A short call's start
## has the coach's call line already, so no second line.
func _test_call_lines(res: Dictionary) -> void:
	var evs: Array = res["events"]
	var qs := []
	for i in range(evs.size()):
		if str(evs[i].get("kind", "")) == "quarter":
			qs.append(i)
	var walk := func(tl: Array) -> Array:
		var mem := MatchNotes.call_state()
		var out := []
		for i in range(evs.size()):
			for text in MatchNotes.call_lines(tl, i, evs[i], mem, "RIC", "SYD"):
				out.append([i, str(text)])
		return out
	var ric := GameDB.club_name("RIC")
	var open := [{"at": 0, "side": 0, "plan": "balanced", "bursts": []}, {"at": 0, "side": 1, "plan": "balanced", "bursts": []}]
	var lines: Array = walk.call(open + [{"at": int(qs[0]) + 1, "side": 0, "plan": "attacking", "bursts": []}])
	var starts := lines.filter(func(l): return str(l[1]).contains("is on until"))
	var kept := lines.filter(func(l): return str(l[1]).contains("stays on until"))
	_check(starts.size() == 1 and int(starts[0][0]) == int(qs[0]) + 1
			and str(starts[0][1]) == "%s: Attack Corridor is on until half time." % ric,
			"A plan set at quarter time gives one start line, at the next bounce (%s)" % str(starts))
	_check(kept.size() == 2 and str(kept[0][1]) == "%s: Attack Corridor stays on until three-quarter time." % ric,
			"...and a line at each later break while it stays on (%s)" % str(kept))
	var burst: Array = walk.call(open + [{"at": 10, "side": 0, "plan": "balanced", "bursts": ["surge"]},
			{"at": 40, "side": 0, "plan": "balanced", "bursts": []}])
	_check(burst.size() == 1 and int(burst[0][0]) == 40 and str(burst[0][1]) == "%s: Throw numbers at it ends." % ric,
			"A short call running out gives one end line, and its start none of its own (%s)" % str(burst))
	var at_break: Array = walk.call(open + [{"at": 10, "side": 0, "plan": "balanced", "bursts": ["flood"]},
			{"at": int(qs[0]) + 1, "side": 0, "plan": "balanced", "bursts": []}])
	_check(at_break.size() == 1 and int(at_break[0][0]) == int(qs[0]) and str(at_break[0][1]) == "%s: Flood behind the ball ends at the break." % ric,
			"A short call the break ends gives one line, at the break (%s)" % str(at_break))
	var off: Array = walk.call([{"at": 0, "side": 0, "plan": "defensive", "bursts": []}, open[1],
			{"at": int(qs[0]) + 1, "side": 0, "plan": "balanced", "bursts": []}])
	_check(off.size() == 2 and str(off[0][1]) == "%s: High Press is on until quarter time." % ric
			and str(off[1][1]) == "%s: High Press ends at quarter time." % ric
			and int(off[1][0]) == int(qs[0]) + 1,
			"A plan from the first bounce is marked, and its end at the break names the break, once (%s)" % str(off))
	# The director's half-time feed: both coaches drop their plans at the break.
	# Each end is said once, as the break's (no new-quarter clock), never as
	# if it ended at the first bounce of the third quarter.
	var syd := GameDB.club_name("SYD")
	var mem := MatchNotes.call_state()
	var tl := [{"at": 0, "side": 0, "plan": "controlled", "bursts": []}, {"at": 0, "side": 1, "plan": "attacking", "bursts": []},
			{"at": int(qs[1]) + 1, "side": 0, "plan": "balanced", "bursts": []},
			{"at": int(qs[1]) + 1, "side": 1, "plan": "balanced", "bursts": []}]
	var ht := []
	var stamped := 0
	for i in range(evs.size()):
		var got: Array = MatchNotes.call_lines(tl, i, evs[i], mem, "RIC", "SYD")
		for k in range(got.size()):
			if str(got[k]).contains(" ends"):
				ht.append([i, str(got[k])])
				if k >= int(mem["break_lines"]):
					stamped += 1
	_check(ht.size() == 2 and int(ht[0][0]) == int(qs[1]) + 1
			and str(ht[0][1]) == "%s: Controlled Tempo ends at half time." % ric
			and str(ht[1][1]) == "%s: Attack Corridor ends at half time." % syd and stamped == 0,
			"Plans dropped at half time are said once each, as the break's, unclocked (%s, %d clocked)" % [str(ht), stamped])
	var mid: Array = walk.call([{"at": 0, "side": 0, "plan": "defensive", "bursts": []}, open[1],
			{"at": int(qs[0]) + 20, "side": 0, "plan": "balanced", "bursts": []}])
	_check(mid.size() == 3 and str(mid[2][1]) == "%s: High Press ends." % ric and int(mid[2][0]) == int(qs[0]) + 20,
			"A plan dropped during a quarter keeps its plain line, at the play (%s)" % str(mid))


## FL-007: the guard of honour and chaired off after a milestone game. Who it honours,
## and that every move it draws is on the figure sheet, no frame past a strip's end.
func _test_farewell() -> void:
	_check(FarewellVignette.caption({"player": "Smith", "games": 200}) == "Smith's 200th game",
			"A 200th game is honoured")
	_check(FarewellVignette.caption({"player": "Smith", "games": 250, "club": true}) == "Smith's 250th game for the club",
			"A club milestone says so (%s)" % FarewellVignette.caption({"player": "Smith", "games": 250, "club": true}))
	_check(FarewellVignette.caption({"player": "Smith", "games": "farewell"}) == "A farewell for Smith",
			"His last game is honoured")
	_check(FarewellVignette.caption({"player": "Smith", "games": 150}) == ""
			and FarewellVignette.caption({"player": "Smith", "games": 100, "club": true}) == ""
			and FarewellVignette.caption({"player": "Smith", "games": 50}) == ""
			and FarewellVignette.caption({"player": "Smith", "games": 1}) == ""
			and FarewellVignette.caption({}) == "", "Under 200 games (director), a debut or no milestone gets no scene")
	_check(FarewellVignette._ordinal(111) == "111th" and FarewellVignette._ordinal(122) == "122nd"
			and FarewellVignette._ordinal(253) == "253rd", "Ordinals read as said")
	# Director, 2026-10-10: "A on PC, B on phone" - the framing follows the screen's shape.
	_check(FarewellVignette.framing(Vector2(390, 844)) == FarewellVignette.PORTRAIT
			and FarewellVignette.PORTRAIT == Vector2(1.25, 0.43),
			"A portrait phone gets the pulled-back framing (B: lens 1.25, horizon 0.43)")
	_check(FarewellVignette.framing(Vector2(1920, 1080)) == FarewellVignette.LANDSCAPE
			and FarewellVignette.framing(Vector2(3840, 2160)) == FarewellVignette.LANDSCAPE
			and FarewellVignette.LANDSCAPE == Vector2(1.68, 0.508),
			"A wide window gets the close framing (A: lens 1.68, horizon 0.508)")
	for need in [["clap", "side_l"], ["walk_wave", "front"], ["carrier", "front"], ["carrier_near", "front"], ["chaired", "front"]]:
		_check(VignetteFigures.has("average", need[0], need[1]), "The sheet has the farewell's %s (%s)" % need)
	var mine := []
	var theirs := []
	for i in range(23):
		mine.append({"id": "m%d" % i, "num": i + 1})
		theirs.append({"id": "t%d" % i, "num": i + 1})
	var v := FarewellVignette.new()
	v.setup_farewell({"player": "Smith", "games": 200, "id": "m0"}, mine[0], "COL", "GEE", mine, theirs)
	_check(v.tokens.size() == 2 * FarewellVignette.LINE, "Two lines of the guard (%d)" % v.tokens.size())
	_check(v.tokens.all(func(t): return str(t["id"]) != "m0"), "He walks through the guard, not in it")
	StoppageVignette.log_frames = true
	StoppageVignette.frame_log.clear()
	var t := 0.0
	while t < FarewellVignette.END:
		v.set("_t", t)
		for tok in v.tokens:
			var pick: Array = v._frame(tok, 0.0)
			StoppageVignette.figure_frame(VignetteFigures.strip("average", pick[0], pick[3]), int(pick[1]), pick[0], pick[3])
		for role in (["walker"] if t < FarewellVignette.GUARD else ["carrier", "rider", "carrier_hand"]):
			for mirror in [false, true]:
				var pick: Array = v._frame(v._role(v._man, role, {"mirror": mirror}), 0.0)
				StoppageVignette.figure_frame(VignetteFigures.strip("average", pick[0], pick[3]), int(pick[1]), pick[0], pick[3])
		t += 0.05
	var past := StoppageVignette.frame_log.filter(func(e): return int(e["wanted"]) >= int(e["frames"]))
	_check(past.is_empty(), "No farewell frame past the end of its move (%s)" % str(past.slice(0, 3)))
	StoppageVignette.log_frames = false
	v.free()


## The real sun over every ground (Oval3DSunClock.sun_basis): each ground's bearing is known and
## agrees with its model's own axis (models are laid x east, z south) but for the four turned off
## true north; and the light comes out of the north at an Australian ground, whichever way the
## ground lies, so its north side is the sunlit one.
func _test_sun_bearing() -> void:
	var places: Dictionary = Oval3DSunClock.place("MCG")
	_check(places.has("axis"), "The MCG's bearing is known (%s)" % str(places))
	# Traeger Park's model is turned 25.4 degrees to north (tools/grounds/traeger/measure/outline.py).
	var off_true := ["marvel", "ikon_park", "blacktown", "traeger"]
	var bad := []
	for g in GroundModels.GROUNDS:
		var slug: String = GroundModels.GROUNDS[g]
		var p := Oval3DSunClock.place(g)
		if not p.has("axis"):
			bad.append(g + " has no bearing")
			continue
		if GroundModels.FIT.has(slug):
			var model := fposmod(90.0 + float(GroundModels.FIT[slug][3]), 360.0)
			var axis := Oval3DSunClock.axis_for(g)
			var off := absf(angle_difference(deg_to_rad(model), deg_to_rad(axis)))
			if off > deg_to_rad(30.0 if slug in off_true else 10.0):
				bad.append("%s %.1f, its model %.1f" % [g, axis, model])
	_check(bad.is_empty(), "Every ground's bearing faces its model's +x end, within 10 degrees (%s)" % str(bad))
	# North in a ground's frame, for a sun due north 30 degrees up: the light travels due south.
	for axis in [0.0, 75.7, 86.7, 180.0, 335.3]:
		var fwd := -Oval3DSunClock.sun_basis(30.0, 0.0, axis).z
		var south := Vector3(cos(deg_to_rad(180.0 - axis)), 0.0, sin(deg_to_rad(180.0 - axis)))
		_check(Vector3(fwd.x, 0.0, fwd.z).normalized().dot(south) > 0.999 and fwd.y < -0.49,
				"A sun due north over a ground lying %.0f degrees shines due south (%s)" % [axis, str(fwd)])
	# A day and a late game at Optus and at Marvel: the light comes from the north half of the sky.
	for g in ["Optus Stadium", "Marvel Stadium", "MCG"]:
		var oval := Oval3D.new()
		oval.ground = g
		(Engine.get_main_loop() as SceneTree).root.add_child(oval)
		oval._environment()
		oval._ground()
		var axis := Oval3DSunClock.axis_for(g)
		for slot in [VignetteKickoff.DAY, VignetteKickoff.TWILIGHT]:
			oval.turf.apply("", slot)
			var fwd: Vector3 = -oval._sun.basis.z
			var phi := atan2(-fwd.z, -fwd.x)   # the way to the sun, from the ground's +x end
			var bearing := fposmod(axis + rad_to_deg(phi), 360.0)
			_check(bearing > 270.0 or bearing < 90.0,
					"At %s (%s) the sun is in the north (bearing %.0f)" % [g, slot, bearing])
		oval.queue_free()


## A night game at the MCG under its own towers (rule 2.82, Oval3DTowers): the six towers found
## in the model's lamp banks, every one lighting, the men alone throwing their shadows, as many
## shadowed beams as the graphics level allows; off by day, heads lit at a twilight game.
func _test_night_towers() -> void:
	var pts := PackedVector3Array()
	for a in [10.0, 130.0, 250.0]:
		for k in range(10):
			var r := deg_to_rad(a + k * 0.5)
			pts.append(Vector3(cos(r) * 140.0, 70.0, sin(r) * 120.0))
	pts.append(Vector3(0.0, 3.0, -120.0))   # a gate lamp on a wall: no tower
	_check(Oval3DTowers.bank_middles(pts).size() == 3, "Lamps group into a bank per tower; a low lamp is no tower")
	var spills: Array[float] = []
	for level in [Oval3DQuality.HIGH, Oval3DQuality.LOW]:
		var d := MatchDirector.new()
		var res := _result(42)
		d.setup(res, res["events"])
		var oval := Oval3D.new()
		oval.ground = "MCG"
		oval.quality = level
		(Engine.get_main_loop() as SceneTree).root.add_child(oval)
		oval.build(d, str(res.get("home", "ADE")), str(res.get("away", "MEL")))
		var t: Oval3DTowers = oval.towers
		_check(t != null and t.banks.size() == 6, "The MCG's six light towers come from its model (%d)" % (t.banks.size() if t else -1))
		if t == null or t.banks.is_empty():
			oval.queue_free()
			continue
		oval.turf.apply("", VignetteKickoff.NIGHT)
		var lit := t.spots.filter(func(s): return s.visible and s.light_energy > 0.0).size()
		var shadowed := t.beams.filter(func(b): return b.visible and b.shadow_enabled).size()
		var want := int(Oval3DQuality.preset(level)["tower_shadows"])
		_check(lit == 6 and shadowed == want and not oval._sun.visible,
				"At night (%s) all six towers light the ground, %d throw shadows, the old night light is off (%d, %d)" % [level, want, lit, shadowed])
		var men_only := true
		for b in t.beams:
			men_only = men_only and b.shadow_caster_mask == Oval3DTowers.SHADOW_LAYER
		var p0: Node3D = oval.players[0]["node"]
		var on_layer := false
		for g in p0.find_children("*", "GeometryInstance3D", true, false):
			on_layer = on_layer or (g.layers & Oval3DTowers.SHADOW_LAYER) != 0
		_check(men_only and on_layer, "Only the men throw the towers' shadows, not the stadium")
		# The beams light the field and the men, not the stadium and the land round it: those take
		# the spill alone, which fades away, and the spill carries the same share at every level.
		var beams_off := true
		for b in t.beams:
			beams_off = beams_off and b.light_cull_mask & Oval3DTowers.SURROUND_LAYER == 0 and b.light_cull_mask & 1 != 0
		var model: Node = oval.find_child("Ground", true, false)
		var stadium_ok := model != null
		var pieces := 0
		for g in (model.find_children("*", "VisualInstance3D", true, false) if model else []):
			if str(g.get_path()).contains("/Crowd/"):
				continue   # the crowd keeps the beams, as bright as the grass (rule 2.82)
			pieces += 1
			stadium_ok = stadium_ok and g.layers & Oval3DTowers.SURROUND_LAYER != 0 and g.layers & 1 == 0
		var men_lit: bool = p0.find_children("*", "GeometryInstance3D", true, false).all(func(g): return g.layers & 1 != 0)
		_check(beams_off and stadium_ok and pieces > 0 and men_lit,
				"The towers' beams leave the stadium and the land round it to the spill, not the crowd (%d pieces)" % pieces)
		var spill := 0.0
		for i in t.spots.size():
			spill += t.spots[i].light_energy / t._spill_k[i]
		spills.append(spill)
		oval.turf.apply("", VignetteKickoff.TWILIGHT)
		_check(t.level > 0.0 and t.beams.all(func(b): return not b.visible) and oval._sun.visible,
				"At a twilight game the towers are on but the sun still throws the shadows")
		oval.turf.apply("", VignetteKickoff.DAY)
		_check(t.level == 0.0 and t.spots.all(func(s): return not s.visible), "By day the towers are off")
		oval.queue_free()
	_check(spills.size() == 2 and absf(spills[0] - spills[1]) < 0.001 * spills[0],
			"The stands get the same spill at every graphics level (%s)" % [spills])


## Row 202 2b: every ground with a 3D model plays in it, at its own size. Each model's files are
## in the game, every club's home ground and the Grand Final resolve to theirs, and on its own
## field (GroundModels.field) each is laid unstretched with its measured boundary fence on the
## match's fence, end to end and wing to wing.
func _test_ground_models() -> void:
	for g in GroundModels.grounds():
		var slug := GroundModels.slug_for(g)
		_check(slug != "" and GroundModels.FIT.has(slug), "%s has a model and its measured fence" % g)
		var files := GroundModels.files(slug)
		_check(files.size() > 0, "%s's model is in assets/grounds/%s" % [g, slug])
		for f in files:
			_check(ResourceLoader.exists(f), "%s is imported (%s)" % [g, f])
		MatchMotion.use_field(GroundModels.field_for(g))
		if not GroundModels.shape_for(slug).is_empty():
			continue   # laid on its traced goals instead: _test_traced_boundaries
		var fence := GroundModels.match_fence()
		var f: Array = GroundModels.FIT[slug]
		var t := GroundModels.fit_transform(slug)
		var c := Vector3(float(f[0]), float(f[2]), float(f[1]))
		var a := deg_to_rad(float(f[3]))
		var along := Vector3(cos(a), 0.0, sin(a))
		var across := Vector3(-sin(a), 0.0, cos(a))
		var end := t * (c + along * float(f[4]))
		var wing := t * (c + across * float(f[5]))
		_check(end.distance_to(Vector3(fence.x, -GroundModels.UNDER_TURF, 0.0)) < 0.01
				or end.distance_to(Vector3(-fence.x, -GroundModels.UNDER_TURF, 0.0)) < 0.01,
				"%s's fence meets the match's fence behind the goals (%s)" % [g, end])
		_check(absf(absf(wing.z) - fence.y) < 0.01 and absf(wing.x) < 0.01,
				"%s's fence meets the match's fence on the wing (%s)" % [g, wing])
		var s := GroundModels.stretch(slug)
		_check(s.is_equal_approx(Vector2.ONE), "%s plays at its own size, not stretched (%s)" % [g, s])
		_check(is_equal_approx(MatchMotion.GOAL_X, MatchMotion.HALF_LEN - MatchMotion.GOAL_IN)
				and is_equal_approx(MatchMotion.gx(MatchMotion.STD_GOAL_X), MatchMotion.GOAL_X)
				and is_equal_approx(MatchMotion.gx(MatchMotion.STD_GOAL_X - 40.0), MatchMotion.GOAL_X - 40.0)
				and is_equal_approx(MatchMotion.sx(MatchMotion.gx(20.0)), 20.0),
				"%s: the sim's goal line is its goal line and a 40 m shot is 40 m out" % g)
	MatchMotion.use_field(Vector2.ZERO)
	_check(MatchMotion.HALF_LEN == MatchMotion.STD_HALF_LEN and MatchMotion.gx(37.3) == 37.3,
			"A ground with no size of its own plays on the standard oval, every spot as before")
	# (Adelaide Oval has had a model in matches since #1948; Victoria Park has none.)
	_check(GroundModels.field_for("Victoria Park").is_equal_approx(Vector2(80.0, 65.0)),
			"A ground with no model plays at its published size (Victoria Park 160 x 130)")
	for code in GameDB.clubs.keys():
		var home := VignetteGround.ground_of({"home": code})
		if GroundModels.GROUNDS.has(GameDB.ground_key(home)):
			_check(GroundModels.slug_for(home) != "", "%s's home ground (%s) plays in its model" % [code, home])
	_check(GroundModels.slug_for("MCG") == "mcg", "The Grand Final at the MCG plays in the MCG")
	_check(GroundModels.slug_for("Carrara") == "people_first", "A ground's other names find its model (Carrara)")
	_check(GroundModels.slug_for("Alan Ray Oval") == "", "A ground without a model keeps the stand")
	# Built in a match: the model in place of the stand and crowd, the turf stopping at its fence.
	var d := MatchDirector.new()
	var res := _result(42)
	d.setup(res, res["events"])
	var oval := Oval3D.new()
	oval.ground = "Engie Stadium"
	(Engine.get_main_loop() as SceneTree).root.add_child(oval)
	oval.build(d, str(res.get("home", "ADE")), str(res.get("away", "MEL")))
	var model: Node3D = oval.get_node_or_null("Ground")
	# Its crowd, if any, sits on the model's own seats (Engie has had seat files since #2037), as at
	# the MCG (_test_mcg_crowd), never on the plain stand.
	_check(model != null and model.find_children("*", "MeshInstance3D", true, false).size() > 0
			and (oval.crowd == null or oval.crowd.get_parent() == model),
			"A match at Engie Stadium plays in its model, with no plain stand; any crowd is on the model's seats (%s)" % [
			"no model" if model == null else ("crowd on " + str(oval.crowd.get_parent().name) if oval.crowd != null else "no crowd")])
	_check(oval._turf_mat.get_shader_parameter("fence_clip") == GroundModels.match_fence()
			and GroundModels.stretch("engie").is_equal_approx(Vector2.ONE),
			"The turf stops at the model's fence")
	oval.queue_free()


## The real land round a ground (tools/grounds/terrain): a ground whose surrounds the game draws
## itself lays its ring on the measured bare-earth heights, not flat. At Norwood the land falls about
## 2 m from the ground to Beulah Road (Google Earth and Geoscience Australia's LiDAR agree); the
## ring never rises above the model's street where it meets the model; trees and buildings stand
## on the land.
func _test_ground_terrain() -> void:
	var fit: Array = GroundModels.FIT["norwood"]
	var land := GroundTerrain.load_for("res://assets/grounds/norwood/", fit)
	_check(land != null, "Norwood's land is in the game (assets/grounds/norwood/terrain.bin)")
	if land == null:
		return
	# Model metres: x east, z south. Beulah Road is about 165 m north, 10 m west of the centre circle.
	var turf := land.height(float(fit[0]), float(fit[1]))
	var beulah := land.height(float(fit[0]) - 10.0, float(fit[1]) - 165.0)
	_check(absf(turf - float(fit[2])) < 0.05, "The land at the centre circle is the turf (%.2f)" % turf)
	_check(absf(beulah - turf + 2.0) < 0.3, "Beulah Road is about 2 m below the turf (%.2f)" % (beulah - turf))
	var mcg := GroundModels.instantiate("mcg")
	var ring: MeshInstance3D = mcg.get_node_or_null("Surrounds")
	var mland := GroundTerrain.load_for("res://assets/grounds/mcg/", GroundModels.FIT["mcg"])
	var s: Dictionary = GroundModels.SURROUNDS["mcg"]
	var off := 0.0
	var count := 0
	# The MCG's plazas lie on the real concourse, 1.2-2 m over the model's own street (#2412, follow_land),
	# so its ring lies on the real land all the way in to the model, with no bank down to the street
	# (director, 2026-12-02: "Keep real land").
	_check(bool(s.get("follow_land", false)), "The MCG's ring follows the real land in to the model")
	if ring != null and mland != null:
		var v: PackedVector3Array = ring.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in v:
			var r := Vector2(p.x, p.z).length()
			if r < 900.0:
				off = maxf(off, absf(p.y - (mland.height(p.x, p.z) - 0.03)))
				count += 1
	_check(ring != null and mland != null and count > 1000 and off < 0.01,
			"The MCG's Yarra Park ring lies on the real land, from the model out (%d points, worst %.3f m)"
			% [count, off])
	mcg.free()
	# A ground whose ring banks (no follow_land): where it meets the model the ring is never above the
	# model's street, though the real land there stands higher. Bellerive's land is 2.3 m over its street
	# at the ring's inner edge, so the bank is really tested. Its ring alone, built as the ground builds it
	# (its 13,000 trees and the houses are not what this measures).
	var bdir := "res://assets/grounds/bellerive/"
	var bland := GroundTerrain.load_for(bdir, GroundModels.FIT["bellerive"])
	var bs: Dictionary = GroundModels.SURROUNDS["bellerive"]
	var bring_only := bs.duplicate()
	for k in ["trees", "gum_trees", "buildings"]:
		bring_only.erase(k)
	var bel := Node3D.new()
	GroundModels._add_surrounds(bel, bring_only, bdir, GroundModels.FIT["bellerive"], bland)
	var bring: MeshInstance3D = bel.get_node_or_null("Surrounds")
	var above := 0.0
	var rise := 0.0
	var edge := 0
	if bring != null and bland != null:
		var bv: PackedVector3Array = bring.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in bv:
			if Vector2(p.x, p.z).length() < float(bs["inner"]) + 0.5:
				above = maxf(above, p.y - float(bs["y"]))
				rise = maxf(rise, bland.height(p.x, p.z) - 0.03 - float(bs["y"]))
				edge += 1
	_check(not bool(bs.get("follow_land", false)) and edge > 100 and rise > 1.0,
			"Bellerive's ring banks, and its land at the ring's edge is over its street (%d points, %.2f m)"
			% [edge, rise])
	_check(bring != null and bland != null and above <= 0.001,
			"Where it meets the model the ring is never above Bellerive's street (%.3f)" % above)
	bel.free()
	# Norwood's ring starts on the venue's own edge (63-100 m round): every spoke has the same rings, so each
	# triangle joins neighbouring rings. Spokes with different ring counts once joined near rings to far ones,
	# a fan of spikes over the turf from straight above (2026-11-26).
	var nw := GroundModels.instantiate("norwood")
	var nring: MeshInstance3D = nw.get_node_or_null("Surrounds")
	var spread := 0.0
	var tris := 0
	if nring != null:
		var arrs := nring.mesh.surface_get_arrays(0)
		var nv: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var ni: PackedInt32Array = arrs[Mesh.ARRAY_INDEX]
		for t in range(0, ni.size(), 3):
			var r0 := Vector2(nv[ni[t]].x, nv[ni[t]].z).length()
			var r1 := Vector2(nv[ni[t + 1]].x, nv[ni[t + 1]].z).length()
			var r2 := Vector2(nv[ni[t + 2]].x, nv[ni[t + 2]].z).length()
			if minf(r0, minf(r1, r2)) < 300.0:
				spread = maxf(spread, maxf(r0, maxf(r1, r2)) - minf(r0, minf(r1, r2)))
				tris += 1
	_check(nring != null and tris > 1000 and spread < 2.0 * GroundModels.LAND_STEP,
			"Norwood's land ring joins neighbouring rings only (%d triangles, widest %.1f m)" % [tris, spread])
	nw.free()


## A ground whose boundary was traced on Google Earth (tools/grounds/boundary) plays on that line, not an ellipse:
## measured, every traced point of the painted line is where the match's boundary is (within the fit's own error),
## its goals are where the traced goals are, the model is laid on them unstretched, and the field's own sums
## (inside, clamp, the width at x, the normal) agree with one another on the real shape.
func _test_traced_boundaries() -> void:
	var dir := "res://tools/grounds/boundary/traced/"
	var names := DirAccess.get_files_at(dir)
	_check(names.size() > 0, "At least one ground's boundary has been traced (%s)" % dir)
	for fname in names:
		if not fname.ends_with(".json"):
			continue
		var tr: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + fname))
		var slug := str(tr.get("slug", fname.get_basename()))
		var sh := GroundModels.shape_for(slug)
		_check(not sh.is_empty() and GroundModels.FIT.has(slug),
				"%s's traced boundary is fitted into data/ground_boundaries.json (rerun fit_boundary.py)" % slug)
		if sh.is_empty():
			continue
		GroundModels.play_on(slug, GroundModels.field(slug))
		_check(MatchMotion.shaped(), "%s plays on its traced boundary" % slug)
		var t := GroundModels.fit_transform(slug)
		_check(t.basis.get_scale().is_equal_approx(Vector3.ONE), "%s's model is laid unstretched" % slug)
		# The model's metres to the match's: every traced point of the line against the line the match plays on.
		var worst := 0.0
		var sq := 0.0
		var line: Array = tr["line"]
		for q in line:
			var w := t * Vector3(float(q[0]), 0.0, float(q[1]))
			var p := Vector2(w.x, w.z)
			var off := absf(p.length() - MatchMotion.edge_r(p.angle()))
			worst = maxf(worst, off)
			sq += off * off
		var rms := sqrt(sq / line.size())
		_check(rms < 0.5 and worst < 1.5 + (2.0 if (sh["boundary_fit"] as Dictionary).has("left_out") else 0.0),
				"%s: the match's boundary is on the traced line (rms %.2f m, worst %.2f m over %d points)" % [slug, rms, worst, line.size()])
		for k in 2:
			var gq: Array = (tr["goals"] as Array)[k]
			var g := t * Vector3(float(gq[0]), 0.0, float(gq[1]))
			_check(absf(absf(g.x) - MatchMotion.GOAL_X) < 0.01 and absf(g.z) < 0.01,
					"%s: traced goal %d is on the match's goal line (%.2f, %.2f; goal line at %.2f)" % [slug, k, g.x, g.z, MatchMotion.GOAL_X])
		# The field's sums on the real shape, round the whole ground.
		var bad := 0
		for i in 360:
			var a := TAU * i / 360.0
			var e := MatchMotion.edge_point(a)
			var c := MatchMotion.clamp_to_oval(e * 1.3, 2.0)
			if not MatchMotion.inside_oval(c, 1.99) or MatchMotion.inside_oval(e * 1.01, 0.0) \
					or MatchMotion.fence_normal(e).dot(e.normalized()) <= 0.2:
				bad += 1
			# edge_y at this x on this side lands back on the line.
			if absf(e.x) < MatchMotion.GOAL_X - 2.0:
				var side := signf(e.y) if e.y != 0.0 else 1.0
				var y := MatchMotion.edge_y(e.x, side)
				var back := Vector2(e.x, y * side)
				if absf(back.length() - MatchMotion.edge_r(back.angle())) > 0.05:
					bad += 1
		_check(bad == 0, "%s: inside, clamp, normal and width agree on the traced line all the way round (%d misses)" % [slug, bad])
	# An untraced ground keeps its ellipse exactly.
	MatchMotion.use_field(GroundModels.field_for("SCG"))
	var ell := (MatchMotion.HALF_WID - 4.0) * sqrt(maxf(0.0, 1.0 - pow(31.0 / (MatchMotion.HALF_LEN - 1.0), 2.0)))
	_check(not MatchMotion.shaped() and MatchMotion.edge_y(31.0, -1.0, 4.0, 1.0) == ell,
			"An untraced ground plays on the same ellipse as before, to the last bit")
	MatchMotion.use_field(Vector2.ZERO)


## A match at a traced ground plays inside its real line: nobody off the ground, the ball's out-of-bounds
## spots on the traced line, the boundary umpires just over it.
func _test_traced_ground_playback(res: Dictionary) -> void:
	var half: Array = (res["events"] as Array).slice(0, (res["events"] as Array).size() / 2)
	for g in GroundModels.grounds():
		var slug := GroundModels.slug_for(g)
		if GroundModels.shape_for(slug).is_empty():
			continue
		var at := res.duplicate()
		at["venue"] = g
		at["events"] = half
		_full_playback(at, " at %s" % g, 400)
		_check(MatchMotion.shaped() and is_equal_approx(MatchMotion.GOAL_X, float(GroundModels.shape_for(slug)["goal_x"])),
				"The match at %s is played on its traced boundary and goals" % g)
		var d := MatchDirector.new()
		d.setup(at, at["events"])
		var on_line := 0
		var out := 0
		for k in range((at["events"] as Array).size()):
			if str((at["events"][k] as Dictionary).get("kind", "")) in ["throwin", "last_disposal", "out_on_full"]:
				var p := d._loc(k)
				out += 1
				if absf(p.length() - MatchMotion.edge_r(p.angle()) * 0.985) < 1.5:
					on_line += 1
		_check(out == 0 or on_line == out, "At %s the ball goes out on the traced line (%d of %d)" % [g, on_line, out])
	MatchMotion.use_field(GroundModels.field_for(VignetteGround.ground_of(res)))


## Guernsey numbers on the 3D player (row 202 2d): the digits are read from one padded layer each,
## with mipmaps, so a number a dozen pixels tall on the main camera holds its shape instead of
## breaking into stray texels (tools/visual/capture_oval3d_numbers.gd shows each shot and level).
func _test_three_d_numbers() -> void:
	var layers := Oval3D.digit_layers()
	var sized := layers.size() == 10
	for im: Image in layers:
		sized = sized and im.get_size() == Vector2i(96, 128) and im.has_mipmaps()
	_check(sized, "The 3D numbers' digits: ten padded layers with mipmaps")
	var inked := Rect2i()
	var four: Image = layers[4]
	for y in range(four.get_height()):
		for x in range(four.get_width()):
			if four.get_pixel(x, y).g > 0.0:
				inked = Rect2i(x, y, 1, 1) if inked.size == Vector2i.ZERO else inked.expand(Vector2i(x, y))
	_check(inked.size.x > 40 and Rect2i(16, 16, 65, 97).encloses(inked),
			"A digit's layer is inked inside a clear margin (%s)" % inked)
	var oval := Oval3D.new()
	var m: ShaderMaterial = oval._kit(GameDB.club_guernsey("RIC"))
	_check(m.get_shader_parameter("digits_arr") == Oval3D.digits_3d(), "Every kit reads its numbers from the mipmapped digits")
	oval.free()


## The 3D away side wears its club's real clash guernsey (data/kits_clash.csv, its own picture) when the 2D
## discs call a clash, and its home guernsey otherwise. Every club has its own picture, holding a real
## drawing, and each binding colour is set with its width.
func _test_clash_guernsey_3d() -> void:
	var g: Dictionary = Oval3D.away_guernsey("FRE", "MEL")
	_check(bool(g["today"].get("clash", false)) and str(g["today"].get("picture", "")) == str(GameDB.club_clash_kit("MEL")["picture"]),
			"Melbourne at Fremantle wear their clash guernsey in 3D")
	_check(not bool(Oval3D.away_guernsey("HAW", "WCE")["today"].get("clash", false)),
			"West Coast at Hawthorn wear their home guernsey in 3D")
	var oval := Oval3D.new()
	var m: ShaderMaterial = oval._kit(g)
	_check(m.get_shader_parameter("kit_edges") == GameDB.kit_picture(GameDB.club_clash_kit("MEL")), "A clash guernsey wears its clash picture")
	m = oval._kit(GameDB.club_guernsey("MEL"))
	_check(m.get_shader_parameter("kit_edges") == GameDB.kit_picture(GameDB.club_guernsey("MEL")["today"]), "A home guernsey wears its home picture")
	_check(m.get_shader_parameter("kit_edges") != GameDB.kit_picture(GameDB.club_clash_kit("MEL")), "The two pictures are different")
	oval.free()
	var painted := true
	var lossless := true
	var bound := true
	for code in ["ADE", "BRL", "CAR", "COL", "ESS", "FRE", "GEE", "GCS", "GWS", "HAW", "MEL", "NTH", "PAD", "RIC", "STK", "WCE", "WBD"]:
		var k: Dictionary = GameDB.club_clash_kit(code)
		if k.is_empty():
			painted = false
			continue
		for kit in [k, GameDB.club_guernsey(code)["today"]]:
			var pic := GameDB.kit_picture(kit)
			if pic == null:
				painted = false
				continue
			var img: Image = pic.get_image()
			# Graphics-card compression runs one colour's distances into another's: ragged edges up close.
			lossless = lossless and not img.is_compressed()
			var p := img.get_pixel(img.get_width() / 4, img.get_height() * 3 / 4)
			painted = painted and maxf(maxf(p.r, p.g), maxf(p.b, p.a)) > 0.5 and (kit["colours"] as Array).size() > 0
		var c: Color = k.get("collar", Color(0, 0, 0, 0))
		if c.a > 0.0:
			bound = bound and float(k.get("collar_cm", 0.0)) > 0.0
	_check(painted, "Every club has its home and clash pictures, drawn on")
	_check(lossless, "Guernsey pictures are stored without compression, so colour edges stay clean")
	_check(bound, "Every clash collar has its width")
	for code in ["FRE", "WBD"]:
		m = _clash_material(code)
		_check((m.get_shader_parameter("kit_collar_end") as Vector3).x > 0.0, "%s's away collar stops short of the front" % code)
	_check((_clash_material("STK").get_shader_parameter("kit_collar_end") as Vector3).x == 0.0, "St Kilda's away collar runs all the way round")
	_check((_clash_material("WBD").get_shader_parameter("kit_lip") as Color).a > 0.0, "The Bulldogs' away collar has its red inside edge")
	_check(GameDB.club_clash_kit("SYD").is_empty(), "Sydney has no clash guernsey on file, so they wear their own")


## A club's away guernsey as the 3D player wears it.
func _clash_material(code: String) -> ShaderMaterial:
	var oval := Oval3D.new()
	var kit := GameDB.club_guernsey(code).duplicate()
	kit["today"] = GameDB.club_clash_kit(code)
	var m: ShaderMaterial = oval._kit(kit)
	oval.free()
	return m


## Settings > Graphics (Oval3DQuality): High is the look as built; Low draws every supporter as a
## card (no 3D people built), takes the seats' own shadows and the blades away, and draws the
## picture at three-quarter size. At every level the seats are drawn in slices round the bowl, so
## the camera draws only those in view. Rain falls at both, Low with fewer drops.
func _test_graphics_levels(res: Dictionary) -> void:
	var spills: Array[float] = []
	for level in [Oval3DQuality.HIGH, Oval3DQuality.LOW]:
		var d := MatchDirector.new()
		d.setup(res, res["events"])
		var vp := SubViewport.new()
		vp.own_world_3d = true
		(Engine.get_main_loop() as SceneTree).root.add_child(vp)
		var oval := Oval3D.new()
		oval.ground = "MCG"
		oval.quality = level
		Oval3DQuality.apply_viewport(level, vp)
		vp.add_child(oval)
		oval.build(d, "COL", "GEE")
		oval.turf.apply("", VignetteKickoff.DAY)
		# The body is rebuilt at load (guernsey cut, scalp, kit edges); its far detail levels are
		# made again, or every player is drawn whole at any distance and in every shadow band.
		var body: MeshInstance3D = null
		for mi in (oval.players[0]["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
			if mi.has_meta("kit"):
				body = mi
		var lods: Array = RenderingServer.mesh_get_surface(body.mesh.get_rid(), 0).get("lods", []) if body else []
		_check(lods.size() >= 2, "%s: a player's body keeps its far detail levels (%d)" % [level, lods.size()])
		var slices := 0
		var far_slices := 0   # (G3FAR) each slice's far chairs: the same seats again, not counted as seats
		var seats := 0
		var seat_casting := 0
		var bowl_casting := 0
		for g: GeometryInstance3D in oval.find_child("Ground", false, false).find_children("*", "GeometryInstance3D", true, false):
			if g.has_meta("seats_lod"):
				far_slices += 1 if g.visibility_range_begin == GroundModels.SEAT_NEAR_TO["mcg"] else 0
			elif g.has_meta("seats"):
				slices += 1
				seats += (g as MultiMeshInstance3D).multimesh.instance_count
				seat_casting += 1 if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
			elif str(g.name).begins_with("bowl"):
				bowl_casting += 1 if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		_check(slices >= GroundModels.SEAT_SECTORS / 2 and seats > 55000 and bowl_casting > 0,
				"%s: the MCG's %d seats are drawn in %d slices round the bowl; the bowl casts its shade" % [level, seats, slices])
		_check(far_slices == (slices if FileAccess.file_exists("res://assets/grounds/mcg/far_seat_tmpl.bin") else 0),
				"%s: every slice of the MCG's seats has its far chairs past %d m (%d of %d)"
				% [level, int(GroundModels.SEAT_NEAR_TO["mcg"]), far_slices, slices])
		var people := 0
		for ch: Dictionary in oval.crowd._chunks:
			people += (ch["people"] as Array).size()
		if level == Oval3DQuality.HIGH:
			_check(people > 0 and seat_casting == slices and vp.scaling_3d_scale == 1.0 and vp.msaa_3d == Viewport.MSAA_4X
					and oval.turf.blades_on and oval.crowd.mix_d == Oval3DCrowd.MIX_D,
					"High: 3D people within 55 m, the seats cast shadows, full size, edges smoothed 4x (%d people batches)" % people)
		else:
			var first: MultiMeshInstance3D = oval.crowd._chunks[0]["cards"]
			_check(people == 0 and first.visibility_range_begin == 0.0 and seat_casting == 0
					and vp.scaling_3d_scale < 1.0 and not oval.turf.blades_on and vp.msaa_3d == Viewport.MSAA_DISABLED
					and vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR,
					"Low: every supporter a card, no seat shadows, no blades, a smaller picture (%d casting)" % seat_casting)
		# A wet day (rule 2.83): rain falls at every level, fewer drops lower down; the far stands
		# grey in it, the men look wet, the towers are on by day. A dry day after it takes all that away.
		_check(oval.turf.rain == null and oval.turf.wet_kit == 0.0,
				"%s: no rain and dry kit on a fine day" % level)
		oval.turf.apply(VignetteWeather.WET, VignetteKickoff.DAY)
		var rain: Oval3DRain = oval.turf.rain
		_check(rain != null and rain.amount == int(Oval3DQuality.preset(level)["rain"]) and rain.get_parent() == oval
				and oval._env.fog_enabled and oval.turf.wet_kit == 1.0
				and oval.turf.fill.visible,
				"%s wet: %d drops falling, haze, wet kit, the towers on" % [level, rain.amount if rain else -1])
		_check(((rain.draw_pass_1 as QuadMesh).material as BaseMaterial3D).render_priority == Material.RENDER_PRIORITY_MAX,
				"%s wet: the rain is drawn over the match film, not wiped by it" % level)
		oval.turf.apply("", VignetteKickoff.DAY)
		var env: Environment = oval._env
		var rain_haze := env.fog_enabled and env.fog_mode == Environment.FOG_MODE_DEPTH
		_check(oval.turf.rain == null and not rain_haze
				and oval.turf.wet_kit == 0.0 and not oval.turf.fill.visible,
				"%s: a fine day after a wet one has no rain, rain haze or wet kit" % level)
		# The air's own thin haze on a dry day (Oval3DTurf._haze): the seen sky's horizon colour,
		# thin enough to leave the ground itself clear; none at night.
		var sm: ShaderMaterial = env.sky.sky_material
		var hc: Color = sm.get_shader_parameter("seen_horizon")
		_check(env.fog_enabled and env.fog_mode == Environment.FOG_MODE_EXPONENTIAL
				and is_equal_approx(env.fog_density, Oval3DTurf.HAZE_DENSITY) and env.fog_density * 150.0 < 0.01
				and env.fog_light_color.is_equal_approx(Color(hc, 1.0)) and env.fog_sky_affect == 0.0,
				"%s fine day: a thin haze in the sky's horizon colour (density %.6f)" % [level, env.fog_density])
		_check(sm.get_shader_parameter("zenith") == Oval3DTurf.DAY_LIGHT_ZENITH
				and (sm.get_shader_parameter("seen_zenith") as Color).b > Oval3DTurf.DAY_LIGHT_ZENITH.b,
				"%s fine day: the sky's light a paler blue than the deep blue sky you see" % level)
		oval.turf.apply("", VignetteKickoff.NIGHT)
		_check(not env.fog_enabled, "%s night: no haze" % level)
		oval.turf.apply("", VignetteKickoff.DAY)
		vp.queue_free()


## The ground's big screens and fence signs (Oval3DScreens, row 202 2b): a match at a ground whose
## model has screens lays a face over each, facing the ground, that shows the score, a goal and
## the clock; the boards ring the fence in both clubs' colours; the inspector (no clubs) gets none.
## Row 202 2b, background scenes: a ground with its surroundings builds them with its model, they
## cast no shadow into the stadium, the cameras see out to them through a haze that starts well past
## the stadium, and none of the scene's own ground is left over the arena (the park's ground once lay
## 4 m over the MCG's turf). A ground without surroundings keeps the 900 m view and no haze.
func _test_ground_backdrop() -> void:
	_check(GroundModels.has_backdrop("mcg") and GroundModels.has_backdrop("gmhba"),
			"The MCG and GMHBA Stadium have their surroundings")
	_check(not GroundModels.has_backdrop("gabba"), "The Gabba has none (its own surrounds, #2020)")
	for g in ["MCG", "WACA", "The Gabba"]:   # the WACA: the first ground rebuilt as the real place
		var d := MatchDirector.new()
		var res := _result(42)
		d.setup(res, res["events"])
		var oval := Oval3D.new()
		oval.ground = g
		(Engine.get_main_loop() as SceneTree).root.add_child(oval)
		oval.build(d, "COL", "GEE")
		var bds := oval.find_children("Backdrop", "", true, false)
		if g == "The Gabba":
			# The thin air haze every dry day has (Oval3DTurf._haze, _test_graphics_levels) is no backdrop's haze.
			var far_haze := oval._env.fog_enabled and oval._env.fog_mode == Environment.FOG_MODE_DEPTH
			_check(bds.is_empty() and oval.camera.far < 1000.0 and not far_haze,
					"A ground without surroundings keeps the 900 m view and no distance haze (%d backdrops, far %.0f m, fog %s mode %d)" % [
					bds.size(), oval.camera.far, str(oval._env.fog_enabled), oval._env.fog_mode])
			oval.free()
			continue
		_check(bds.size() == 1 and (bds[0] as Node).get_parent().name == "Ground",
				"%s's surroundings are laid with its model (%d)" % [g, bds.size()])
		if bds.size() != 1:
			oval.free()
			continue
		var geo := (bds[0] as Node).find_children("*", "GeometryInstance3D", true, false)
		_check(geo.size() > 10, "The surroundings have their pieces (%d)" % geo.size())
		var shadow := geo.filter(func(n): return (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_check(shadow.is_empty(), "The surroundings cast no shadow (%d do)" % shadow.size())
		_check(oval.camera.far >= GroundModels.BACKDROP_FAR, "The camera sees out to the skyline (%.0f m)" % oval.camera.far)
		_check(oval._env.fog_enabled and oval._env.fog_depth_begin >= 500.0,
				"%s: the haze starts well past the stadium (%.0f m)" % [g, oval._env.fog_depth_begin])
		var over := 0
		var fence := GroundModels.match_fence()
		for n in geo:
			var mi := n as MeshInstance3D
			if mi == null or not str(mi.name).begins_with("bg_near_ground"):
				continue
			var xf := oval.global_transform.affine_inverse() * mi.global_transform
			for i in mi.mesh.get_surface_count():
				for v in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					var p: Vector3 = xf * v
					# inside the fence it lies under the model's own ground (GroundModels.UNDER_TURF, 0.1 m
					# under the turf); out to 15% past the fence (the stands at most grounds, the grass banks
					# at the WACA's ends) none of it rises over the turf
					var e := pow(p.x / fence.x, 2) + pow(p.z / fence.y, 2)
					if (e < 1.0 and p.y > -0.2) or (e < 1.3225 and p.y > 0.0):
						over += 1
		_check(over == 0, "%s: none of the park's ground lies over the arena (%d points)" % [g, over])
		oval.free()
## The stands' light (director, 2026-11-21: roof undersides "grey, a faint green tint"): the model's
## surfaces take the stand shader; a face turned up keeps the sky's light, one turned down loses the
## grass's green; at night nothing changes; the men and the turf keep their own materials.
func _test_stand_light() -> void:
	var d := MatchDirector.new()
	var res := _result(42)
	d.setup(res, res["events"])
	var oval := Oval3D.new()
	oval.ground = "MCG"
	(Engine.get_main_loop() as SceneTree).root.add_child(oval)
	oval.build(d, "COL", "GEE")
	var stand := 0
	var other := 0
	for mi: MeshInstance3D in oval.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not oval.get_node("Ground").is_ancestor_of(mi):
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			if m != null and m.shader == Oval3DTurf.STAND_SHADER:
				stand += 1
				_check(m.resource_name != "", "A stand surface keeps its material's name")
			else:
				other += 1
	_check(stand > 50, "The MCG's surfaces take the stands' light (%d, %d others)" % [stand, other])
	var sm: ShaderMaterial = oval.turf.env.sky.sky_material
	var grey: Array = oval.turf.stand_light(sm, 1.0, Oval3DTurf.STAND_GREEN)
	var sky: Array = oval.turf.stand_light(sm, 1.0, 1.0)
	_check((grey[4] - sky[4]).length() < 0.002, "A face turned up is lit as before (%s)" % (grey[4] - sky[4]))
	# Turned down, a stand sees sunlit ground in the sun's colour, not the grass's green
	# (Oval3DTurf._bounce_tint): much less green over red than the centre square's light.
	var gd: Vector3 = grey[0]
	var sd: Vector3 = sky[0]
	_check(gd.y / gd.x < 1.15 and gd.y / gd.x < sd.y / sd.x - 0.3 and gd.z <= gd.x * 1.05,
			"A face turned down loses the grass's green and is not blue (%s against %s)" % [gd, sd])
	oval.turf.apply("", VignetteKickoff.NIGHT)
	var m0: ShaderMaterial = oval.turf._stand_mats[0]
	_check(m0.get_shader_parameter("amb_down") == Vector3.ZERO, "At night the stands' light is unchanged")
	oval.queue_free()


func _test_ground_screens() -> void:
	var d := MatchDirector.new()
	var res := _result(42)
	d.setup(res, res["events"])
	var oval := Oval3D.new()
	oval.ground = "MCG"
	(Engine.get_main_loop() as SceneTree).root.add_child(oval)
	oval.build(d, "COL", "GEE")
	var sc := oval.screens
	_check(sc != null and sc.faces.size() == 2, "The MCG's two big screens are live (%d)" % (sc.faces.size() if sc else -1))
	for f in sc.faces:
		var mi := f as MeshInstance3D
		var to_mid := -Vector3(mi.position.x, 0.0, mi.position.z).normalized()
		_check(mi.transform.basis.z.dot(to_mid) > 0.6, "Each screen faces the ground (%s)" % mi.name)
		_check(absf(mi.position.x) > MatchMotion.HALF_LEN, "Each screen is beyond the boundary (%s)" % mi.position)
		var q := mi.mesh as QuadMesh
		_check(q.size.x > 8.0 and q.size.x < 40.0 and q.size.y > 4.0 and q.size.y < 20.0,
				"Each screen is a big screen's size (%s)" % q.size)
	sc.show_score([7, 9], [4, 11], "Q3 18'")
	_check(sc.goals == [7, 9] and sc.behinds == [4, 11] and sc.clock == "Q3 18'",
			"The screens show the score and clock they are given")
	_check(Oval3DScreens.clock_words("Q3 18'") == {"box": "3rd QTR", "left": "18th min"},
			"The big screen words the clock as the real screens: the minute at the left, the quarter in the box")
	_check(Oval3DScreens.clock_words("3/4 time") == {"box": "3/4 TIME", "left": ""},
			"A break's name fills the box, as the real screen's FINAL SCORE")
	_check(Oval3DScreens.ordinal(11) == "11th" and Oval3DScreens.ordinal(22) == "22nd",
			"The minute's ordinal is right past ten")
	sc.show_goal(1, "Max King", 12)
	_check(int(sc.goal["side"]) == 1, "A goal puts the GOAL card up")
	sc.frame(Oval3DScreens.GOAL_HOLD + 0.1, false, oval.camera)
	_check(sc.goal.is_empty(), "The GOAL card comes down and the score is back")
	_check(sc.signs != null and sc.signs.mesh.get_surface_count() == 2, "The fence signs ring the ground")
	oval.queue_free()
	_check(Oval3DScreens._is_screen_name("screen_off") and Oval3DScreens._is_screen_name("Screen2")
			and not Oval3DScreens._is_screen_name("screen_leg") and not Oval3DScreens._is_screen_name("glass_screen"),
			"Only a screen's face is taken for a screen, not its legs or a glass screen")
	var plain := Oval3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(plain)
	# As the ground inspector builds it (tools/inspect): the match's world first, then the model.
	plain._environment()
	plain._ground()
	plain._ground_model("mcg")
	var none := Oval3DScreens.new()
	plain.add_child(none)
	none.build(plain, plain.get_node_or_null("Ground"), GroundModels.match_fence(), "", "")
	_check(none.faces.is_empty() and none.signs == null, "The ground inspector shows the model's own screens")
	plain.queue_free()

## FL-003: the vignettes draw the MCG where the match is played there - a club's home
## game at its MCG home, and the Grand Final - and the plain ground everywhere else.
## The MCG model's own seats hold the crowd (director 2026-11-20, "Seat the crowd in the MCG";
## Bible 2.92's mix): most seats taken, 3D people within 55 m and cards beyond, each supporter
## sitting on his seat facing the ground, and the goal cheer wired as on the plain stand.
func _test_mcg_crowd(res: Dictionary) -> void:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var oval := Oval3D.new()
	oval.ground = "MCG"
	(Engine.get_main_loop() as SceneTree).root.add_child(oval)
	oval.build(d, "COL", "GEE")
	var crowd := oval.crowd
	var seats := 0
	for mi in oval.find_child("Ground", false, false).get_children():
		if mi is MultiMeshInstance3D and str(mi.name).begins_with("seats_"):
			seats += (mi as MultiMeshInstance3D).multimesh.instance_count
	# About 60,000 since the seat rule (seats only on a sloped row with a floor, in the open or
	# under at least 2.6 m of headroom) took the ones the model had floating or under a tier.
	_check(crowd != null and crowd.get_parent().name == "Ground" and seats > 55000,
			"The MCG has its crowd, on the model (%d seats)" % seats)
	_check(crowd.supporters > seats * 0.88 and crowd.supporters < seats * 0.96,
			"Most of the MCG's seats are taken, a few left empty (%d of %d)" % [crowd.supporters, seats])
	var people := 0
	var cards := 0
	var carded := 0
	for ch: Dictionary in crowd._chunks:
		for p: MultiMeshInstance3D in ch["people"]:
			people += 1 if p.visibility_range_end == Oval3DCrowd.MIX_D else 0
		cards += 1 if (ch["cards"] as MultiMeshInstance3D).visibility_range_begin == Oval3DCrowd.MIX_D else 0
		carded += (ch["cards"] as MultiMeshInstance3D).multimesh.instance_count
	_check(cards == crowd._chunks.size() and people == cards * crowd._people_mats.size()
			and carded == crowd.supporters and cards > Oval3DCrowd.SECTORS,
			"Near the camera the MCG's supporters are 3D people, beyond 55 m cards (%d chunks)" % cards)
	# He sits on the seat: his feet on the floor under it, facing away from the backrest.
	var tmpl := FileAccess.get_file_as_bytes("res://assets/grounds/mcg/seat_tmpl.bin").to_float32_array()
	var pts := PackedVector3Array()
	for i in range(0, tmpl.size(), 3):
		pts.append(Vector3(tmpl[i], tmpl[i + 1], tmpl[i + 2]))
	var spot := Oval3DCrowd.sitting_spot(pts)
	var lo := INF
	var back := Vector3.ZERO
	var nb := 0
	for v in pts:
		lo = minf(lo, v.y)
	for v in pts:
		if v.y > 0.4:
			back += v
			nb += 1
	back /= float(nb)
	var facing := spot.basis.z
	_check(is_equal_approx(spot.origin.y, lo) and facing.dot(Vector3(spot.origin.x - back.x, 0, spot.origin.z - back.z)) > 0.0
			and Vector2(spot.origin.x, spot.origin.z).length() < 0.15,
			"A supporter sits on the MCG seat facing out over it (%s, facing %s)" % [spot.origin, facing])
	# Every supporter looks in, toward the ground's middle (read from the seat files: a headless
	# MultiMesh keeps no transforms to read back).
	var inward := 0
	var n := 0
	for f in DirAccess.get_files_at("res://assets/grounds/mcg/"):
		if not (f.begins_with("seats_") and f.ends_with(".bin")):
			continue
		var buf := FileAccess.get_file_as_bytes("res://assets/grounds/mcg/" + f).to_float32_array()
		for i in range(0, buf.size(), 12 * 97):
			var t := Transform3D(Basis(Vector3(buf[i], buf[i + 4], buf[i + 8]),
					Vector3(buf[i + 1], buf[i + 5], buf[i + 9]), Vector3(buf[i + 2], buf[i + 6], buf[i + 10])),
					Vector3(buf[i + 3], buf[i + 7], buf[i + 11])) * spot
			n += 1
			inward += 1 if t.basis.z.normalized().dot(-Vector3(t.origin.x, 0, t.origin.z).normalized()) > 0.5 else 0
	_check(n > 500 and inward == n, "Every supporter looks in at the ground (%d of %d sampled)" % [inward, n])
	var r := _crowd_goal(oval)
	_check(r.size() > 0 and is_equal_approx(r[-1].x, oval._crowd_t),
			"A goal at the MCG raises its supporters as on the plain stand")
	# Brought up to standard (2026-11-21): each club's cheer squad behind its goal, the away
	# supporters gathered toward their end, the MCC members' reserve in its own clothes.
	var c := crowd.census
	_check(int(c["squad"]) > 300 and int(c["members"]) > 2000 and int(c["away"]) > crowd.supporters * 0.2
			and int(c["home"]) > int(c["away"]) and int(c["neutral"]) > 0,
			"The MCG crowd has its cheer squads, members and both clubs' supporters (%s)" % str(c))
	oval.queue_free()


## A goal in the director's events shown to the oval's crowd: the reactions it set ([] if none).
func _crowd_goal(oval: Oval3D) -> Array:
	var d := oval.director
	var k := -1
	for i in range(d.events.size()):
		if str((d.events[i] as Dictionary).get("kind", "")) == "goal":
			k = i
			break
	if k < 0:
		return []
	var keep := d.emitted
	oval._crowd_seen = k
	d.emitted = k + 1
	oval._sync_crowd(0.5)
	d.emitted = keep
	oval._crowd_seen = keep
	var side := float((d.events[k] as Dictionary).get("side", 0))
	var people: PackedVector4Array = oval.crowd._people_mats[0].get_shader_parameter("react")
	var cards: PackedVector4Array = oval.crowd._card_mat.get_shader_parameter("react")
	var out := []
	for v in people:
		if v.x > -50.0:
			out.append(v)
	# The scorers' supporters rise (the cheer), people and cards alike; a few of the others hold
	# their heads.
	if out.size() < 2 or cards != people or out[-2] != Vector4(oval._crowd_t, side, Oval3DCrowd.CHEER, out[-2].w) \
			or out[-1] != Vector4(oval._crowd_t, 1.0 - side, Oval3DCrowd.HEAD, out[-1].w):
		return []
	return out.slice(0, out.size() - 1)


func _test_match_ground() -> void:
	VignetteGround.use_match({"home": "COL", "away": "GEE", "venue": ""})
	_check(VignetteGround.venue == "MCG", "A Collingwood home game draws the MCG")
	VignetteGround.use_match({"home": "GEE", "away": "COL", "venue": ""})
	_check(VignetteGround.venue != "MCG", "A Geelong home game draws its own ground (%s)" % VignetteGround.venue)
	VignetteGround.use_match({"home": "GEE", "away": "COL", "venue": "MCG"})
	_check(VignetteGround.venue == "MCG", "A final at the MCG draws the MCG (the Grand Final)")
	# Row 33: every club's home ground resolves to its own entry, at its own size and look.
	var seen := {}
	for code in GameDB.clubs.keys():
		var ground: String = GameDB.club(code).get("ground", "")
		VignetteGround.use_match({"home": code, "away": "COL", "venue": ""})
		var s: Dictionary = VignetteGround.spec
		_check(bool(s.get("known", false)), "%s's ground (%s) has its own look in grounds.json" % [code, ground])
		_check(is_equal_approx(VignetteGround.L * 2.0, float(s["length"])) and is_equal_approx(VignetteGround.A * 2.0, float(s["width"])),
				"%s is drawn at its own size" % ground)
		_check(VignetteGround.GOAL_Y > 0.0 and VignetteGround.GOAL_Y < VignetteGround.L, "%s's goal line sits on its boundary" % ground)
		seen[ground] = [s["length"], s["width"], s["seat"], s["roof"], s["towers"], s.get("tower_count"), s.get("hill", false), s["tiers"].size()]
	var looks := {}
	for g in seen:
		looks[str(seen[g])] = g
	_check(looks.size() == seen.size(), "Every ground looks different from every other (%d grounds, %d looks)" % [seen.size(), looks.size()])
	_check(not bool(VignetteGround.spec_of("Alan Ray Oval").get("known", true)), "A ground without its own look draws the default")
	# Looks only: the sim's result for a fixed seed is the same whichever ground is drawn.
	VignetteGround.venue = "MCG"
	var at_mcg := JSON.stringify(_sim(4242).run())
	VignetteGround.venue = "Bellerive Oval"
	var at_bellerive := JSON.stringify(_sim(4242).run())
	_check(at_mcg == at_bellerive, "The ground drawn never changes the match (seed 4242)")
	VignetteGround.venue = ""


## Discs that would overlap are drawn apart (director, 2026-10-14): on a phone
## and on a PC no two drawn centres are closer than a disc's diameter, the
## players stay where the match has them, a disc never jumps from one frame to
## the next, and a held ball is drawn at its holder's disc.
func _test_discs_apart() -> void:
	var res := _sim(31, "FRE", "MEL").run()
	res["home"] = "FRE"
	res["away"] = "MEL"
	res["label"] = "Round 1"
	# The first quarter is enough: every kind of pack and set-up happens in it.
	var all: Array = res["events"]
	var cut := all.size()
	for k in range(all.size()):
		if str(all[k].get("kind", "")) == "quarter":
			cut = k + 1
			break
	res["events"] = all.slice(0, cut)
	for view in [[Vector2(370, 490), true, "phone", false], [Vector2(760, 590), false, "PC", false],
			[Vector2(370, 490), true, "phone, fully apart", true]]:
		PitchView.nudge_full = view[3]
		var pv := PitchView.new()
		pv.size = view[0]
		pv.camera_enabled = view[1]
		pv.setup(res)
		pv.set_speed(4.0)
		var worst_nudge_discs := 0.0
		var top_ok := true
		pv.play()
		var closest := INF
		var real_closest := INF
		var moved_engine := 0
		var worst_nudge_m := 0.0
		var ball_off := 0.0
		var guard := 0
		while pv.playing and guard < 60000:
			guard += 1
			pv._process(1.0 / 30.0)
			var before := []
			for t in pv.director.tokens:
				before.append(t["pos"])
			var drawn := pv.disc_positions()
			var tr := pv.token_radius()
			var real := PackedVector2Array()
			for i in range(before.size()):
				real.append(pv._w2s(before[i]))
			for i in range(pv.director.tokens.size()):
				if pv.director.tokens[i]["pos"] != before[i]:
					moved_engine += 1
				worst_nudge_m = maxf(worst_nudge_m, drawn[i].distance_to(real[i]) / pv._scale())
				# Each disc at the size it is drawn (smaller in a pack).
				var ri: float = pv.disc_radius(i)
				worst_nudge_discs = maxf(worst_nudge_discs, drawn[i].distance_to(real[i]) / (2.0 * ri))
				for j in range(i + 1, drawn.size()):
					closest = minf(closest, drawn[i].distance_squared_to(drawn[j]) / pow(ri + pv.disc_radius(j), 2.0))
					real_closest = minf(real_closest, real[i].distance_squared_to(real[j]) / (4.0 * tr * tr))
			var holder := int(pv.director.ball.get("holder", -1))
			if str(pv.director.ball.get("mode", "")) == "held" and holder >= 0:
				ball_off = maxf(ball_off, pv.ball_point().distance_to(drawn[holder]) / pv._scale())
				var order := pv.draw_order()
				if order.size() != drawn.size() or int(order[-1]) != holder:
					top_ok = false
		closest = sqrt(closest)
		real_closest = sqrt(real_closest)
		if bool(view[3]):
			_check(not pv.playing and closest >= 0.97,
					"%s: no two discs are drawn closer than a diameter (closest %.2f of one; the players themselves get to %.2f)" % [
					str(view[2]), closest, real_closest])
		else:
			_check(not pv.playing and worst_nudge_discs <= PitchView.NUDGE_CAP + 0.01,
					"%s: a disc is drawn within half its width of its player (%.2f of a disc at most; closest pair %.2f of one, the players %.2f)" % [
					str(view[2]), worst_nudge_discs, closest, real_closest])
		_check(top_ok, "%s: the man with the ball is drawn on top of every disc" % str(view[2]))
		_check(moved_engine == 0, "%s: drawing the discs apart moves no player" % str(view[2]))
		_check(ball_off <= 1.0, "%s: a held ball is drawn at its holder's disc (%.2f m off)" % [str(view[2]), ball_off])
		# Fully apart lifts the cap, for the comparison capture only; the player never sees
		# it, and its distance is not checked (director 2026-11-19: "i dont care about 2d
		# disc view atall / 3d is the only thing that matters now"). The capped view keeps
		# its 20 m bar.
		if not bool(view[3]):
			_check(worst_nudge_m < 20.0, "%s: no disc is drawn far from its player (%.1f m at most)" % [str(view[2]), worst_nudge_m])
		print("  discs apart, %s: closest %.2f diameters (players %.2f), biggest nudge %.1f m" % [
				str(view[2]), closest, real_closest, worst_nudge_m])
		pv.free()
	PitchView.nudge_full = false
	# Frame to frame: two players standing still on one spot are drawn the same
	# way every frame (no jitter, no swapping sides).
	var pv2 := PitchView.new()
	pv2.size = Vector2(370, 490)
	pv2.setup(res)
	var first := pv2.disc_positions().duplicate()
	var settled := PackedVector2Array()
	var drift := 0.0
	for k in range(40):
		var now := pv2.disc_positions().duplicate()
		if k >= 20:
			if settled.is_empty():
				settled = now
			for i in range(now.size()):
				drift = maxf(drift, now[i].distance_to(settled[i]))
	_check(drift < 0.5, "Discs at rest are drawn in the same place every frame (%.2f px of drift)" % drift)
	var sides_kept := true
	for i in range(first.size()):
		for j in range(i + 1, first.size()):
			if first[i].distance_to(first[j]) < 40.0 and (first[j] - first[i]).dot(settled[j] - settled[i]) < 0.0:
				sides_kept = false
	_check(sides_kept, "Two discs drawn apart keep their sides of each other")
	pv2.free()


## Two sides whose discs look alike: the away side wears its clash strip, its
## own kit with the two colours changed over. Fremantle v Melbourne is one; the
## Bulldogs v St Kilda is not. And the call over the play covers no disc.
func _test_clash_kit() -> void:
	var fm: Array = PitchView.kits_for("FRE", "MEL")
	var mel: Dictionary = GameDB.club_guernsey("MEL")
	_check(bool(fm[1].get("clash", false)) and fm[1]["base"] != mel["base"],
			"Melbourne change their body colour at Fremantle")
	_check(fm[0]["base"] == GameDB.club_guernsey("FRE")["base"] and fm[0]["design"] == GameDB.club_guernsey("FRE")["design"],
			"The home side always wears its own kit")
	var hw: Array = PitchView.kits_for("HAW", "WCE")
	_check(not hw[1].has("clash") and hw[1]["base"] == GameDB.club_guernsey("WCE")["base"],
			"Hawthorn and West Coast do not clash: both wear their own kit")
	# Adelaide v Melbourne, the pair the director found alike (2026-10-14): each way.
	for pair in [["ADE", "MEL"], ["MEL", "ADE"]]:
		var k: Array = PitchView.kits_for(str(pair[0]), str(pair[1]))
		_check(PitchView.disc_distance(k[0], k[1]) >= PitchView.DISC_CLASH,
				"%s v %s: the two discs are plainly different (%.0f)" % [pair[0], pair[1], PitchView.disc_distance(k[0], k[1])])
	# The third colour defines the club: Adelaide's disc carries its gold.
	var ade: Dictionary = PitchView.with_trim("ADE", GameDB.club_guernsey("ADE"))
	_check(ade.get("ring", null) != null and (ade["ring"] as Color).is_equal_approx(GameDB.club_colours("ADE")[2]),
			"Adelaide's disc has a ring of its gold")
	_check(PitchView.with_trim("MEL", GameDB.club_guernsey("MEL")).get("ring", null) == null,
			"Melbourne's disc has no third colour")
	# Every one of the 306 home-and-away pairs of today's 18 clubs, after the clash rule.
	var swaps := 0
	var worst := 1000.0
	var alike := []
	var foreign := []
	for h in GameDB.CLUB_ORDER.slice(0, 18):
		for a in GameDB.CLUB_ORDER.slice(0, 18):
			if h == a:
				continue
			var k2: Array = PitchView.kits_for(str(h), str(a))
			var d: float = PitchView.disc_distance(k2[0], k2[1])
			worst = minf(worst, d)
			if bool(k2[1].get("clash", false)):
				swaps += 1
				# Only the club's own colours (or its white) are ever used.
				var own: Array = GameDB.club_colours(str(a))
				var okc := false
				own.append(Color.WHITE)
				for c in own:
					if (c as Color).is_equal_approx(k2[1]["base"]):
						okc = true
				if not okc:
					foreign.append("%s v %s" % [h, a])
			if d < PitchView.DISC_CLASH:
				alike.append("%s v %s (%.0f)" % [h, a, d])
	print("  clash strips, %d of 306 home-and-away pairs; closest pair %.0f" % [swaps, worst])
	_check(alike.is_empty(), "All 306 pairs: the two discs are plainly different (%s)" % ", ".join(alike))
	_check(swaps > 0 and swaps < 306, "Some, not all, of the pairs put the away side in a clash strip (%d)" % swaps)
	_check(foreign.is_empty(), "A clash strip uses only that club's own colours (%s)" % ", ".join(foreign))
	# The number reads: near-black on a light body, white on a dark one.
	var ric: Array = PitchView.number_inks(GameDB.club_guernsey("RIC").merged({"base": Color("#FFD200"), "design": "plain", "pattern": Color("#FFD200")}))
	_check((ric[0] as Color).get_luminance() < 0.2, "The number is dark on a yellow disc")
	_check((PitchView.number_inks(GameDB.club_guernsey("MEL"))[0] as Color).get_luminance() > 0.8, "The number is white on a navy disc")
	var pv := PitchView.new()
	pv.size = Vector2(370, 490)
	var res := _sim(31, "FRE", "MEL").run()
	res["home"] = "FRE"
	res["away"] = "MEL"
	pv.setup(res)
	_check(pv.clash, "The view knows the away side is in its clash strip")
	# The call over the play (a scorer's name, a clanger's cause) never covers a disc.
	pv.set_speed(4.0)
	pv.play()
	var covered := 0
	var shown := 0
	var guard := 0
	while pv.playing and guard < 4000:
		guard += 1
		pv._process(1.0 / 30.0)
		var drawn := pv.disc_positions()
		var box := pv.caption_box()
		if box.size.x <= 0.0:
			continue
		shown += 1
		var tr := pv.token_radius()
		for d2 in drawn:
			if box.grow(tr).has_point(d2):
				covered += 1
	_check(shown > 50 and covered == 0, "The call over the play covers no disc (%d frames with a call, %d discs covered)" % [shown, covered])
	pv.free()


## The surnames under the discs never run over one another or over another
## player's disc and number (director, 2026-10-14: "van Rooyenrell"), and the
## ball carrier's is never dropped. Seeded match, every frame of play at a phone
## size, checked on the frames with the most names.
func _test_label_overlap() -> void:
	# A real match (three of your players ringed) and the most names a frame can
	# carry (everyone ringed).
	_label_run("a few ringed", 3)
	_label_run("everyone ringed", 99)


func _label_run(what: String, ringed_count: int) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(370, 490)
	var res := _sim(31, "ADE", "MEL").run()
	res["home"] = "ADE"
	res["away"] = "MEL"
	pv.setup(res)
	var ringed := {}
	for t in pv.director.tokens:
		if ringed.size() < ringed_count:
			ringed[str(t.get("pid", ""))] = true
	pv.rings = ringed
	pv.set_speed(4.0)
	pv.play()
	var frames := 0
	var names := 0
	var bad := 0
	var far := 0
	var twice := 0
	var missing := 0
	var guard := 0
	while pv.playing and guard < 3000:
		guard += 1
		pv._process(1.0 / 30.0)
		if guard % 6 != 0:
			continue
		var tr := pv.token_radius()
		var fs := PitchView.role_label_size(tr)
		var discs := pv.disc_positions()
		var lay := pv.role_label_layout(tr, fs)
		var wanted := pv.label_wanted()
		var captioned := int(pv._caption["tok"]) if not pv._caption.is_empty() else -1
		frames += 1
		names += lay.size()
		var seen := {}
		for i in range(lay.size()):
			var id := int(lay[i]["id"])
			var r: Rect2 = lay[i]["rect"]
			if seen.has(id) or id == captioned:
				twice += 1
			seen[id] = true
			for j in range(i + 1, lay.size()):
				if r.intersects(lay[j]["rect"] as Rect2):
					bad += 1
			var c: Vector2 = discs[id]
			if Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y)).distance_to(c) > tr * 2.2:
				far += 1
		# Every player who should be named, and is on screen, has his name.
		for id in wanted:
			var t: Dictionary = pv.director.tokens[id]
			var p: Vector2 = discs[id]
			if int(id) == captioned or float(t.get("down", 0.0)) > 0.0 or str(t.get("surname", "")) == "" 					or p.x < 0.0 or p.y < 0.0 or p.x > pv.size.x or p.y > pv.size.y:
				continue
			if not seen.has(int(id)):
				missing += 1
	print("  labels (%s): frames %d, names %d, name overlaps %d, far from disc %d, named twice %d, missing %d" % [what, frames, names, bad, far, twice, missing])
	_check(frames > 50 and names > frames, "The name test saw busy frames, %s (%d frames, %d names)" % [what, frames, names])
	_check(bad == 0, "No name overlaps another name, %s (%d)" % [what, bad])
	# With everyone ringed 36 names cannot all fit beside their discs; a real
	# match (a few ringed) must, but for a pack so tight that a name finds no free
	# place beside its disc: that is allowed in at most 1 frame in 50.
	var real_match := ringed_count < 10
	_check(far == 0 or not real_match, "Every name sits beside its own disc, %s (%d too far)" % [what, far])
	_check(twice == 0, "A player's name is drawn once, not under his disc and again in the caption, %s (%d)" % [what, twice])
	_check(missing <= frames / 50 or not real_match, "Every named player on screen has his name, %s (%d missing in %d frames)" % [what, missing, frames])
	pv.free()


## The bench drawer (director, 2026-11-12: "Bigger discs, bench drawer"): no bench
## disc is drawn on the view; a tab on the oval's bottom edge opens a panel of both
## benches, five a side, each with his number and his name; and an interchange
## swaps the man coming on for the man going off, when the oval shows it.
func _test_bench_strip() -> void:
	var res := _sim(31, "FRE", "MEL").run()
	res["home"] = "FRE"
	res["away"] = "MEL"
	_check((res["bench"] as Array).size() == 2 and (res["bench"][0] as Array).size() == 5
			and (res["bench"][1] as Array).size() == 5, "A match says who started on each bench: five a side")
	var root := (Engine.get_main_loop() as SceneTree).root
	for view in [[Vector2(370, 490), true, "phone"], [Vector2(900, 590), false, "PC"]]:
		var pv := PitchView.new()
		root.add_child(pv)
		pv.size = view[0]
		pv.camera_enabled = view[1]
		pv.upright = str(view[2]) == "phone"
		pv.setup(res)
		var what := str(view[2])
		var drawer: BenchDrawer = pv.bench_drawer()
		var tab := pv.bench_tab_rect()
		_check(drawer.tab().visible and tab.size.x > 0.0 and Rect2(Vector2.ZERO, pv.size).encloses(tab),
				"%s: the bench's tab is inside the view (%s)" % [what, str(tab)])
		_check(drawer.tab().size.y >= 48.0 and drawer.tab().size.x >= 48.0, "%s: the tab is a thumb's target (%s)" % [what, str(drawer.tab().size)])
		_check(tab.end.x < pv.size.x * 0.5 and tab.position.y > pv.size.y * 0.5, "%s: the tab sits in the view's bottom corner" % what)
		_check(not pv.bench_open(), "%s: the drawer starts shut" % what)
		pv.open_bench()
		_check(pv.bench_open(), "%s: the drawer opens" % what)
		var panel := drawer.panel_rect()
		_check(Rect2(Vector2.ZERO, pv.size).encloses(panel) and not panel.intersects(tab),
				"%s: the open panel is inside the view and clear of its tab (%s)" % [what, str(panel)])
		var rows := drawer.rows()
		var per := [[], []]
		var fits := true
		var named := true
		for row in rows:
			(per[int(row["side"])] as Array).append(int(row["num"]))
			if not panel.encloses(row["rect"]):
				fits = false
			if str(row["name"]) == "" or str(row["pid"]) == "":
				named = false
			var half: float = panel.position.x + panel.size.x * 0.5
			if (int(row["side"]) == 0) != ((row["disc"] as Vector2).x < half):
				fits = false
		var want := [[], []]
		for side in range(2):
			for b in pv.director.bench[side]:
				(want[side] as Array).append(int(b["num"]))
		_check(per == want and (per[0] as Array).size() == 5 and (per[1] as Array).size() == 5,
				"%s: the panel lists both benches, five a side, by jumper number (%s)" % [what, str(per)])
		_check(fits, "%s: every row is inside the panel, the home side's on the left" % what)
		_check(named, "%s: every player on the bench has his name beside his number" % what)
		_check(pv.close_bench() and not pv.bench_open() and not pv.close_bench(),
				"%s: the drawer shuts, and says so once (Back stops there only when it was open)" % what)
		pv.free()
	# Rotations: at every interchange the bench stays five, the man on leaves it
	# and the man off joins it, and nobody is on the ground and the bench at once.
	var pv3 := PitchView.new()
	root.add_child(pv3)
	pv3.size = Vector2(370, 490)
	var wrong := []
	var subs := [0]
	pv3.event_played.connect(func(ev):
		if str(ev.get("kind", "")) != "sub":
			return
		subs[0] += 1
		var side := int(ev["side"])
		var nums := []
		for b in pv3.director.bench[side]:
			nums.append(int(b["num"]))
		var on_ground := []
		for t in pv3.director.tokens:
			if int(t["side"]) == side:
				on_ground.append(int(t["num"]))
		var both := nums.filter(func(n): return on_ground.has(n))
		if nums.size() != 5 or nums.has(int(ev["num"])) or not nums.has(int(ev["off_num"])) or not both.is_empty():
			wrong.append("event %d" % pv3.current_index()))
	pv3.setup(res)
	var opening := []
	for b in pv3.director.bench[0]:
		opening.append(int(b["num"]))
	pv3.set_speed(8.0)
	pv3.play()
	var guard := 0
	while pv3.playing and guard < 200000:
		guard += 1
		pv3._process(1.0 / 30.0)
	var closing := []
	for b in pv3.director.bench[0]:
		closing.append(int(b["num"]))
	_check(subs[0] > 0 and wrong.is_empty(), "Every interchange swaps one man on the bench (%d interchanges; wrong at %s)" % [
			subs[0], ", ".join(wrong.slice(0, 5))])
	_check(opening != closing, "The bench changes as the match rotates")
	var listed := []
	for row in pv3.bench_drawer().rows():
		if int(row["side"]) == 0:
			listed.append(int(row["num"]))
	_check(listed == closing, "The drawer lists the bench as the rotations left it (%s, the match says %s)" % [str(listed), str(closing)])
	pv3.free()
	var old := res.duplicate()
	old.erase("bench")
	var pv4 := PitchView.new()
	root.add_child(pv4)
	pv4.size = Vector2(370, 490)
	pv4.setup(old)
	pv4.open_bench()
	_check(not pv4.bench_drawer().tab().visible and pv4.bench_tab_rect().size.x == 0.0 and not pv4.bench_open(),
			"An old result with no bench shows no tab and opens no drawer, and plays")
	pv4.free()


## The sides change ends when the next quarter restarts, not at the siren, and
## never after the last one; the match itself is the same watched or not.
func _test_ends_change_at_restart(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(370, 490)
	var at_siren := []
	var changes := []
	pv.ends_changed.connect(func(p): changes.append(p))
	pv.event_played.connect(func(ev):
		if str(ev.get("kind", "")) == "quarter":
			at_siren.append([int(ev.get("q", 0)), pv.period]))
	var copy: Array = (res["events"] as Array).duplicate(true)
	pv.setup(res)
	pv.set_speed(8.0)
	pv.play()
	var guard := 0
	while pv.playing and guard < 200000:
		guard += 1
		pv._process(1.0 / 30.0)
	var held := true
	for row in at_siren:
		if int(row[1]) != int(row[0]):
			held = false
	_check(at_siren.size() >= 3 and held, "At each siren the ground still shows the quarter just played (%s)" % str(at_siren))
	_check(changes == [2, 3, 4] and pv.period == 4, "Ends change three times, at each restart, and not after the final siren (%s)" % str(changes))
	_check(res["events"] == copy, "Watching the match changes nothing in it")
	var again := _result(42)
	_check(again["score"] == res["score"] and again["goals"] == res["goals"] and again["behinds"] == res["behinds"]
			and (again["events"] as Array).size() == (res["events"] as Array).size(),
			"The same seed gives the same score and the same match after one has been watched")
	# Skipped, not watched: the same ends.
	var pv2 := PitchView.new()
	pv2.size = Vector2(370, 490)
	pv2.setup(res)
	pv2.skip_to_end()
	_check(pv2.period == 4, "A skipped match ends at the fourth quarter's ends (%d)" % pv2.period)
	pv.free()
	pv2.free()


## The oval upright (a phone held upright): the same picture as the ground lying
## flat, turned a quarter turn, the whole ground in view, the home side kicking
## up the screen first and down it after the change of ends, the bench clear of
## the turf, and a point on a disc finding that player, upright and flat.
func _test_upright_oval(res: Dictionary) -> void:
	var up := PitchView.new()
	up.size = Vector2(370, 490)
	up.camera_enabled = false
	up.upright = true
	var flat := PitchView.new()
	flat.size = Vector2(490, 370)
	flat.camera_enabled = false
	var turn := func(q: Vector2) -> Vector2:
		var v := q - flat.size * 0.5
		return up.size * 0.5 + Vector2(v.y, -v.x)
	var ends := []
	up.ends_changed.connect(func(_p): ends.append(up._w2s(Vector2(MatchMotion.GOAL_X, 0.0)).y < up.size.y * 0.5))
	up.setup(res)
	flat.setup(res)
	var gr: Rect2 = up.pitch_rect()
	_check(Rect2(Vector2.ZERO, up.size).encloses(gr) and gr.size.y > gr.size.x * 1.2
			and is_equal_approx(gr.size.x, flat.pitch_rect().size.y) and is_equal_approx(gr.size.y, flat.pitch_rect().size.x),
			"Upright, the whole ground is in view and runs top to bottom (%s)" % str(gr))
	var home_goal: Vector2 = up._w2s(Vector2(MatchMotion.GOAL_X, 0.0))
	_check(home_goal.y < up.size.y * 0.5 and absf(home_goal.x - up.size.x * 0.5) < 0.5,
			"In the first quarter the home side kicks up the screen, the goal on the centre line")
	up.set_speed(8.0)
	flat.set_speed(8.0)
	up.play()
	flat.play()
	var worst := 0.0
	var ball_worst := 0.0
	var wrong_hit := 0
	var carrier_missed := 0
	var guard := 0
	while up.playing and guard < 200000:
		guard += 1
		up._process(1.0 / 30.0)
		flat._process(1.0 / 30.0)
		if guard % 5 != 0:
			continue
		for i in range(up.director.tokens.size()):
			var a2: Vector2 = up._w2s(up.director.tokens[i]["pos"])
			var b2: Vector2 = turn.call(flat._w2s(flat.director.tokens[i]["pos"]))
			worst = maxf(worst, a2.distance_to(b2))
		ball_worst = maxf(ball_worst, up._w2s(up.director.ball["pos"]).distance_to(turn.call(flat._w2s(flat.director.ball["pos"]))))
		if guard % 50 != 0:
			continue
		for pv in [up, flat]:
			var drawn: PackedVector2Array = pv.disc_positions()
			var tr: float = pv.token_radius()
			for i in range(drawn.size()):
				var hit: int = pv.disc_at_point(drawn[i])
				if hit < 0 or drawn[hit].distance_to(drawn[i]) > tr * 1.25:
					wrong_hit += 1
			var holder := int(pv.director.ball.get("holder", -1))
			if holder >= 0 and pv.disc_at_point(drawn[holder]) != holder:
				carrier_missed += 1
	_check(not up.playing and worst < 0.01 and ball_worst < 0.01,
			"Every player and the ball are in the same place upright as flat, turned (%.3f px, ball %.3f px)" % [worst, ball_worst])
	_check(ends == [false, true, false], "Upright, the home side kicks down, up, then down the screen after each change of ends (%s)" % str(ends))
	_check(wrong_hit == 0, "A point on a disc finds a player drawn there, upright and flat (%d misses)" % wrong_hit)
	_check(carrier_missed == 0, "A point on the ball carrier's disc finds him, upright and flat (%d misses)" % carrier_missed)
	up.free()
	flat.free()
	# The bench's tab, upright: in the bottom corner, inside the view, off the turf.
	var bres := _sim(31, "FRE", "MEL").run()
	bres["home"] = "FRE"
	bres["away"] = "MEL"
	var pv2 := PitchView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(pv2)
	pv2.size = Vector2(370, 490)
	pv2.camera_enabled = false
	pv2.upright = true
	pv2.setup(bres)
	var tab := pv2.bench_tab_rect()
	var s := pv2._scale()
	var on_turf := 0
	for corner in [tab.position, tab.end, Vector2(tab.end.x, tab.position.y), Vector2(tab.position.x, tab.end.y)]:
		var q: Vector2 = (corner as Vector2) - pv2.size * 0.5
		var ex := q.x / (MatchMotion.HALF_WID * s)
		var ey := q.y / (MatchMotion.HALF_LEN * s)
		if ex * ex + ey * ey < 1.0:
			on_turf += 1
	_check(tab.size.x > 0.0 and Rect2(Vector2.ZERO, pv2.size).encloses(tab) and on_turf == 0,
			"Upright, the bench's tab sits in the view and off the turf (%s, %d corners on the turf)" % [str(tab), on_turf])
	# A goal's ring at either end: never past the view's edge, never over the tab.
	var bad := []
	for gx in [MatchMotion.GOAL_X, -MatchMotion.GOAL_X]:
		var at: Vector2 = pv2._w2s(Vector2(gx, 0.0))
		var biggest := minf(MatchMotion.HALF_LEN * s, MatchMotion.HALF_WID * s) * 0.42
		var r := minf(biggest, pv2.flash_room(at, pv2.token_radius()))
		if at.y - r < 0.0 or at.y + r > pv2.size.y or at.x - r < 0.0 or at.x + r > pv2.size.x:
			bad.append("off the view at %s" % str(at))
		var near := Vector2(clampf(at.x, tab.position.x, tab.end.x), clampf(at.y, tab.position.y, tab.end.y))
		if near.distance_to(at) < r:
			bad.append("over the bench's tab (ring %.1f px, tab %.1f px away)" % [r, near.distance_to(at)])
	_check(bad.is_empty(), "Upright, a goal's ring stays in the view and off the bench's tab at both ends (%s)" % ", ".join(bad))
	pv2.free()


## The press tint follows the game plan in every quarter, and a plan changed at
## a break shows from the next quarter (director, 2026-10-14: seen in Q1, then
## gone). A match played quarter by quarter as the coach plays it live: the plan
## set at each break, the new events and timeline handed to the same director.
func _test_plan_tint_every_quarter() -> void:
	var plans := ["defensive", "defensive", "balanced", "defensive"]
	for my_side in [0, 1]:
		var sim := MatchSim.new(Squad.new("ADE", GameDB.club_list("ADE"), true, "ADE"),
				Squad.new("MEL", GameDB.club_list("MEL"), false, "MEL"), 11)
		var d := MatchDirector.new()
		var evs: Array = []
		var cursor := 0
		var shown := []
		for q in range(4):
			sim.set_tactics(my_side, {"gameplan": plans[q], "tag_id": "", "pep": "steady"})
			sim.set_tactics(1 - my_side, {"gameplan": "balanced", "tag_id": "", "pep": "steady"})
			var res := sim.run_quarter()
			res["home"] = "ADE"
			res["away"] = "MEL"
			res["label"] = "Round 1"
			if q == 0:
				d.setup(res, evs)
			var all: Array = res["events"]
			evs.append_array(all.slice(cursor))
			cursor = all.size()
			d.set_timeline(res["timeline"])
			var on := 0
			var ticks := 0
			var guard := 0
			while not d.idle() and guard < 100000:
				guard += 1
				d.advance(1.0 / 15.0)
				ticks += 1
				if d.press_zone_on(my_side):
					on += 1
			shown.append(float(on) / float(maxi(1, ticks)))
		_check(float(shown[0]) > 0.97 and float(shown[1]) > 0.97 and float(shown[3]) > 0.97,
				"Side %d: the press tint shows through the quarters of its plan (%s)" % [my_side, str(shown)])
		_check(float(shown[2]) < 0.03, "Side %d: the tint is gone in the quarter the plan was changed (%s)" % [my_side, str(shown)])


## The 3D turf (Oval3DTurf): every weather and time of day lights it green, the wet one with a
## sheen, the play wears it where the players run, and the standing blades follow the ball.
## The crowd (Bible 2.92): a supporter on most seats, 3D people within 55 m of the camera and
## cards beyond, and the scoring side's supporters rise the moment a goal shows.
func _check_crowd3d(oval: Oval3D) -> void:
	var crowd := oval.crowd
	_check(crowd != null and crowd.supporters > 30000,
			"The 3D stand is full of supporters (%d)" % (crowd.supporters if crowd else -1))
	var people := 0
	var cards := 0
	for ch: Dictionary in crowd._chunks:
		for p: MultiMeshInstance3D in ch["people"]:
			people += 1 if p.visibility_range_end == Oval3DCrowd.MIX_D and p.visibility_range_begin == 0.0 else 0
		var c: MultiMeshInstance3D = ch["cards"]
		cards += 1 if c.visibility_range_begin == Oval3DCrowd.MIX_D and c.visibility_range_end == 0.0 else 0
	_check(crowd._chunks.size() >= Oval3DCrowd.SECTORS * 2 and cards == crowd._chunks.size()
			and people == cards * crowd._people_mats.size(),
			"Near the camera the supporters are 3D people, beyond 55 m cards (%d people batches, %d card batches)"
			% [people, cards])
	_check(crowd._card_mat.get_shader_parameter("atlas") != null
			and crowd._people_mats[0].get_shader_parameter("pos_tex") != null,
			"The crowd's baked bodies and card pictures loaded")
	var r := _crowd_goal(oval)
	_check(r.size() > 0 and is_equal_approx(r[-1].x, oval._crowd_t) and r[-1].w > 0.5,
			"A goal shown sets the scoring side's supporters cheering, people and cards")
	# A near miss: the kicker's supporters hold their heads.
	var behind := {"kind": "behind", "side": 1}
	oval.crowd.on_event(behind, 9.0)
	var last := Vector4.ZERO
	for v: Vector4 in oval.crowd._people_mats[0].get_shader_parameter("react"):
		last = v if v.x == 9.0 else last
	_check(last == Vector4(9.0, 1.0, Oval3DCrowd.HEAD, last.w) and last.w > 0.2,
			"A behind has the kicker's supporters hold their heads (%s)" % str(last))
	# Each body knows its arms, shins, neck and scalp, so supporters dress their own way.
	var cs: Oval3DCrowdSet = load(Oval3DCrowd.CROWD_SET)
	var parted := 0
	var scarved := 0
	for body: Dictionary in cs.bodies:
		var dr := Oval3DCrowdDress.dress(body)
		var uv: PackedVector2Array = (dr["mesh"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var seen := {}
		for v in uv:
			seen[int(v.y + 0.5)] = true
		parted += 1 if seen.has(Oval3DCrowdDress.ARM) and (dr["head"] as Vector2i).y > 30 \
				and (dr["pump"] as Vector2i).y > 30 else 0
		scarved += 1 if seen.has(Oval3DCrowdDress.NECK) else 0
	# Every adult can wear a scarf (the girl's collar is under her hair: she goes without).
	_check(parted == cs.bodies.size() and scarved >= cs.bodies.size() - 1,
			"Every crowd body is dressed by its parts, with its two sitting reactions (%d of %d, %d with a scarf)"
			% [parted, cs.bodies.size(), scarved])


func _check_turf3d(oval: Oval3D) -> void:
	var turf: Oval3DTurf = oval.turf
	_check(turf != null and turf.mat.get_shader_parameter("blades_tex") != null
			and turf.mat.get_shader_parameter("wear_map") != null,
			"The 3D turf has its blade texture and its wear map")
	for look in [["", VignetteKickoff.DAY], ["", VignetteKickoff.TWILIGHT], ["", VignetteKickoff.NIGHT],
			[VignetteWeather.WET, VignetteKickoff.DAY], [VignetteWeather.WET, VignetteKickoff.NIGHT],
			[VignetteWeather.HOT, VignetteKickoff.DAY]]:
		turf.apply(look[0], look[1])
		var g: Color = turf.mat.get_shader_parameter("grass_a")
		var wet: float = turf.mat.get_shader_parameter("wet")
		_check(g.g > g.r and g.g > g.b and wet == (1.0 if look[0] == VignetteWeather.WET else 0.0)
				and turf.env.tonemap_exposure >= 1.0,
				"%s %s: the turf is green and the weather's sheen is set (%s, wet %.0f)" % [look[1], look[0], str(g), wet])
	_check_sun_clock(turf)
	# Rule 2.114: the broadcast colour, the turf's colour read once and the film's white balance
	# (at night: the loop above ends on a hot day, whose balance is the day's).
	turf.apply("", VignetteKickoff.NIGHT)
	var film_ok: bool = turf.film == null or turf.film.get_shader_parameter("balance") == Oval3DTurf.BALANCE[VignetteKickoff.NIGHT]
	_check(turf.broadcast == 1.0 and float(turf.mat.get_shader_parameter("true_colour")) == 1.0 and film_ok,
			"The 3D picture is in broadcast colour: turf colour read once, the night's white balance on the film")
	# E4: a wet overcast day's seen sky is neutral grey cloud (no clear day's blue left in it), darker upward; the fill is
	# neutral and the camera balance neutral.
	turf.apply(VignetteWeather.WET, VignetteKickoff.DAY)
	var wet_sm: ShaderMaterial = turf.env.sky.sky_material if turf.env.sky != null else null
	var wet_sz = wet_sm.get_shader_parameter("seen_zenith") if wet_sm != null else null
	var wet_sh = wet_sm.get_shader_parameter("seen_horizon") if wet_sm != null else null
	var wet_bal_ok: bool = turf.film == null or turf.film.get_shader_parameter("balance") == Vector3.ONE
	# grey, at most a slight blue (the rain photo's top of frame 106, 112, 121), never warm or green
	var grey := func(c) -> bool: return c is Color and c.b - c.r > -0.01 and c.b - c.r < 0.05 \
			and absf(c.g - c.r) < 0.02 and c.g <= c.b + 0.01
	_check(grey.call(wet_sz) and grey.call(wet_sh) and (wet_sz as Color).r < (wet_sh as Color).r
			and turf.fill.light_color.is_equal_approx(Color(0.98, 0.98, 0.98)) and wet_bal_ok,
			"Wet overcast day: grey cloud (slightly blue at most) darker upward, neutral balance/fill")
	turf.apply("", VignetteKickoff.DAY)
	var day_bal_ok: bool = turf.film == null or turf.film.get_shader_parameter("balance") == Oval3DTurf.BALANCE[VignetteKickoff.DAY]
	_check(day_bal_ok, "Clear day keeps day white balance")
	# Each ground's own cut and grass (Oval3DTurf.MOWING); the grass shifts the day's colour, the
	# weather and light still set it; a ground with no row, or the game's own oval, the default.
	var keep := turf.ground
	var known := GroundModels.GROUNDS.values()
	var rows_ok := true
	for slug: String in Oval3DTurf.MOWING:
		var m: Array = Oval3DTurf.MOWING[slug]
		rows_ok = rows_ok and slug in known and int(m[0]) >= Oval3DTurf.ACROSS and int(m[0]) <= Oval3DTurf.DIAMONDS \
				and float(m[1]) >= 8.0 and float(m[1]) <= 16.0 and Oval3DTurf.GRASS_TINT.has(m[2])
	_check(rows_ok, "Every ground's cut is a real ground with a pattern, an 8-16 m band and a grass")
	turf.set_ground("")
	var plain: Color = turf.mat.get_shader_parameter("grass_a")
	turf.set_ground("people_first")
	var couch: Color = turf.mat.get_shader_parameter("grass_a")
	_check(int(turf.mat.get_shader_parameter("mow_pattern")) == Oval3DTurf.DIAMONDS
			and couch.g > couch.r and couch.r > plain.r and couch.b < plain.b,
			"People First Stadium is cut in diamonds on warmer couch grass (%s from %s)" % [str(couch), str(plain)])
	turf.set_ground("no_such_ground")
	_check(int(turf.mat.get_shader_parameter("mow_pattern")) == Oval3DTurf.ACROSS
			and is_equal_approx(float(turf.mat.get_shader_parameter("mow_width")), 12.0)
			and turf.mat.get_shader_parameter("grass_a") == plain,
			"A ground with no cut of its own takes 12 m stripes across the ground and the plain grass")
	turf.set_ground(keep)
	var before := _wear_total(turf)
	for i in range(60):
		turf._process(1.0 / 30.0)
	_check(_wear_total(turf) > before, "The players' running wears the 3D turf (%.2f to %.2f)" % [before, _wear_total(turf)])
	var ball: Node3D = oval.ball
	var centre = turf._bmat.get_shader_parameter("centre")
	_check(not turf.blades.visible or Vector2(centre).distance_to(Vector2(ball.position.x, ball.position.z)) < 0.01,
			"The standing blades are round the ball")


## The match clock's light (plan 2a.4): Sky3D's sun over the ground, and the approved looks it
## blends between. A winter twilight game at the MCG starts in low sun and ends under the towers.
func _check_sun_clock(turf: Oval3DTurf) -> void:
	var noon := Oval3DSunClock.for_match("MCG", "Round 12", VignetteKickoff.DAY).sun_at(12.3)
	_check(absf(noon.x - 30.3) < 1.0 and (noon.y < 5.0 or noon.y > 355.0),
			"Sky3D's sun at the MCG at noon on 30 May is 30 degrees up in the north (%.1f, %.0f)" % [noon.x, noon.y])
	var perth := Oval3DSunClock.for_match("Optus Stadium", "Opening Round", VignetteKickoff.NIGHT)
	var mcg := Oval3DSunClock.for_match("MCG", "Opening Round", VignetteKickoff.NIGHT)
	_check(is_equal_approx(perth.utc, 8.0) and is_equal_approx(mcg.utc, 11.0) and mcg.month == 3,
			"Perth keeps no daylight saving; Melbourne's March games do (%.1f, %.1f)" % [perth.utc, mcg.utc])
	_check(Oval3DTurf.look_weights(40.0)[1] == VignetteKickoff.DAY
			and Oval3DTurf.look_weights(8.0) == [VignetteKickoff.TWILIGHT, VignetteKickoff.TWILIGHT, 0.0]
			and Oval3DTurf.look_weights(-10.0)[0] == VignetteKickoff.NIGHT
			and Oval3DTurf.look_weights(-10.0, true)[0] == VignetteKickoff.TWILIGHT,
			"High sun is the day look, low sun the late game, after dusk the night; a hot day never the night")
	var clock := Oval3DSunClock.for_match("MCG", "Round 12", VignetteKickoff.TWILIGHT)
	turf.follow_clock("", clock)
	_check(turf.env.sky != null and not turf.tower.visible and turf._shade,
			"A winter twilight game starts in the late game's low sun with the stands' shade")
	turf.set_hour(clock.hour_at(1, 25.0))
	var dusk := turf.tower.visible and turf.fill.visible and turf.env.sky != null
	turf.set_hour(clock.hour_at(4, 100.0))
	_check(dusk and turf.env.sky == null and turf.fill.visible and not turf.tower.visible
			and turf.env.background_mode == Environment.BG_COLOR,
			"Through the first quarter the towers come on as the sun sets; by the last it is the night look")
	turf.clock = null


func _wear_total(turf: Oval3DTurf) -> float:
	var t := 0.0
	for y in range(Oval3DTurf.WEAR_H):
		for x in range(Oval3DTurf.WEAR_W):
			t += turf._thin[y * Oval3DTurf.WEAR_W + x]
	return t


## Settings > Match view "3D oval" (row 197): the same director's match on a 3D ground. It plays
## and releases the feed (its own timing: the bodies' physics changes the play, director 2026-12-05
## "i dont care about 2d"), a footballer for every token, the
## ground turning at each change of ends, and the flat oval back when the setting is off.
func _test_three_d_view(res: Dictionary) -> void:
	# At a ground with no model (one the game has no look for), so the stand and its crowd are built and
	# checked; the grounds with models are _test_ground_models'.
	var at_stand := res.duplicate()
	at_stand["venue"] = "Alan Ray Oval"
	var pv := PitchView.new()
	pv.size = Vector2(360, 480)
	pv.three_d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(pv)
	var seen := []
	pv.event_played.connect(func(ev): seen.append(ev))
	pv.setup(at_stand)
	var oval: Oval3D = pv._oval3d
	_check(oval != null and oval.players.size() == pv.director.tokens.size(),
			"The 3D oval puts a footballer on every token (%d)" % (oval.players.size() if oval else -1))
	# The run, the carry and the stand are the motion-capture loops, looping, on his own bones.
	var ap0: AnimationPlayer = oval.players[0]["anim"]
	var skel0: Skeleton3D = oval.players[0]["skel"]
	var on_bones := 0
	var tracks := 0
	var looping := 0
	for n in ["jog", "carry", "idle"]:
		var a: Animation = ap0.get_animation(n)
		if a == null:
			continue
		looping += 1 if a.loop_mode == Animation.LOOP_LINEAR and a.length >= 2.4 else 0
		for t in range(a.get_track_count()):
			tracks += 1
			on_bones += 1 if skel0.find_bone(a.track_get_path(t).get_concatenated_subnames()) >= 0 else 0
	_check(looping == 3 and tracks > 0 and on_bones == tracks,
			"Run, carry and stand are the capture loops on his bones (%d of 3 looping, %d of %d tracks)"
			% [looping, on_bones, tracks])
	_check(pv._view3d != null and pv._view3d.texture == pv._vp3d.get_texture() and pv._vp3d.size.x >= 360,
			"The 3D picture is shown in the view, at least at the canvas's size")
	_check(pv._view3d.show_behind_parent,
			"The 3D picture lies under the view's own drawing, so the overlays show over it")
	pv.set_speed(8.0)
	pv.play()
	for i in range(300):
		pv._process(1.0 / 60.0)
		# Past the replays (rule 2.96), so the feed runs on.
		pv.skip_replay()
	_check(seen.size() > 0, "The 3D oval releases the feed (%d events)" % seen.size())
	_check_turf3d(oval)
	_check_crowd3d(oval)
	# The body size below is the main camera's: play on until the picture is back on it, off a ruckman's
	# close-up at a ball-up (rule 2.103), a tackle, an injury, the goals camera or a replay.
	var tv: Oval3DBroadcast = pv._tv
	var wait := 0
	while wait < 600 and pv.playing and (tv.shot != "main" or tv._close_who >= 0
			or not tv._inc.is_empty() or not tv._hurt.is_empty() or tv.on_replay()):
		pv.skip_replay()
		pv._process(1.0 / 60.0)
		wait += 1
	_check(tv.shot == "main" and tv._close_who < 0 and tv._inc.is_empty()
			and tv._hurt.is_empty() and not tv.on_replay(),
			"The 3D view is back on the main camera within %d frames (shot %s, close-up %d)"
			% [wait, tv.shot, tv._close_who])
	# The ground paint lies on the 3D turf, under the bodies: the ring round the man on the ball.
	pv.director.actor = 0
	pv._paint_ground_3d()
	var paint: MeshInstance3D = oval.find_child("GroundPaint", true, false)
	_check(paint != null and pv._paint3d.get_surface_count() == 1 and paint.mesh == pv._paint3d,
			"In 3D the ground paint (rings, marks, press wash) is a mesh on the turf, under the bodies")
	# The overlays: each body is a disc round his middle where the 3D camera shows him.
	pv._layout_3d()
	var tr := pv.token_radius()
	_check(tr > pv.size.y * 0.01 and tr < pv.size.y * 0.15,
			"In 3D a body's size is what the camera shows (%.1f px half-height)" % tr)
	var on_view := 0
	var upright := 0
	for i in range(pv.director.tokens.size()):
		var p: Vector2 = pv.director.tokens[i]["pos"]
		var feet: Vector2 = pv._project3d(Vector3(p.x, 0.0, p.y))
		if Rect2(Vector2.ZERO, pv.size).has_point(pv._disc_at(i)):
			on_view += 1
			if feet.y > pv._disc_at(i).y and absf(feet.y - pv._disc_at(i).y - pv.disc_radius(i)) < 1.0:
				upright += 1
	_check(on_view > 0 and upright == on_view,
			"Every body on view has its disc round his middle, his feet below it (%d of %d)" % [upright, on_view])
	var near := -1
	for i in range(pv.director.tokens.size()):
		if Rect2(Vector2.ZERO, pv.size).has_point(pv._disc_at(i)):
			near = i
			break
	if near >= 0:
		var hit := pv.disc_at_point(pv._disc_at(near))
		_check(hit >= 0 and pv._disc_at(hit).distance_to(pv._disc_at(near)) <= pv.disc_radius(hit),
				"A press on a body in 3D finds the player drawn there")
		pv._caption = {"tok": near, "text": "Walters", "left": 1.0}
		var box := pv.caption_box()
		var body_top := pv._disc_at(near).y - pv.disc_radius(near)
		var body_bottom := pv._disc_at(near).y + pv.disc_radius(near)
		_check(box.size.x > 0.0 and (box.end.y <= body_top or box.position.y >= body_bottom),
				"A caption in 3D sits clear of the player's body, above or below it")
		pv._caption = {}
	var off := -1
	for i in range(pv.director.tokens.size()):
		if not Rect2(Vector2.ZERO, pv.size).has_point(pv._disc_at(i)):
			off = i
			break
	if off >= 0:
		pv._caption = {"tok": off, "text": "Walters", "left": 1.0}
		_check(pv.caption_box().size.x == 0.0,
				"In 3D a caption for a player off the view is not written over someone else")
		pv._caption = {}
	pv.period = 1
	pv._change_ends()
	_check(is_equal_approx(oval.rotation.y, PI), "At a change of ends the 3D ground turns half a turn")
	pv._change_ends()
	_check(is_equal_approx(oval.rotation.y, 0.0), "And back at the next")
	pv.three_d = false
	pv.setup(res)
	_check(pv._oval3d == null and pv._vp3d == null, "With the setting off the flat oval comes back")
	pv.free()


## The TV coverage on the 3D oval (row 202, 2e): the real AFL main camera (rule 2.93: centre
## line, 15 m up, 25 m back from the boundary, 57 m across where it aims; nobody within 20 m of
## the lens, rule 2.101) keeps the ball in the picture; a set shot cuts live to the camera
## behind the goals it is kicked at, then back (rule 2.102); a ball-up shows each ruckman close
## (2.103); a goal gets one replay from behind the goals, the centre bounce waiting for it, and
## a skip brings the picture back live at once (2.96).
func _test_three_d_cameras(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(360, 480)
	pv.three_d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(pv)
	pv.setup(res)
	var oval: Oval3D = pv._oval3d
	var cam := oval.camera
	var eye := Oval3DBroadcast.main_eye()
	_check(cam.global_position.is_equal_approx(Vector3(0.0, 15.0, MatchMotion.HALF_WID + 25.0)) and eye == cam.global_position,
			"The main camera stands on the centre line, 15 m up and 25 m back from the boundary (%s)" % [cam.global_position])
	_check(is_equal_approx(cam.near, 20.0) and cam.keep_aspect == Camera3D.KEEP_WIDTH,
			"Nobody within 20 m of the lens is drawn, and the picture's width sets the zoom")
	pv.set_speed(4.0)
	pv.play()
	var frames := 0
	var outs := {}
	var inside := 0
	var wide := 0.0
	var vs := Vector2(pv._vp3d.size)
	var tv_k := 9.0 / 16.0 * vs.x / vs.y  # a 16:9 TV picture's top and bottom on the taller picture
	var tv_w := Oval3DBroadcast.TV_TIGHT * tv_k  # ...at its tightest
	var tight_sum := 0.0  # the TV picture's width at ball-ups and in open play
	var tight_n := 0
	var open_sum := 0.0
	var open_n := 0
	var lead_ok := 0  # frames a carried or kicked ball is ahead of the picture's middle, or on it
	var lead_n := 0
	var was_close := false
	var at_tv := 0
	var at_wide := 0
	var wide_long := 0  # wide-shot frames on a kick of 40 m or more (fully wide just after it lands)
	var wide_bounce := 0  # ...and while the players walk back for a centre bounce
	var goals_frames := 0
	var cut_ks := {}  # the set shots the goals camera cut to: one cut each
	var goals_eyes := {}
	var behind_kicker := 0  # goals-camera frames from the far end, behind the kicker's back
	var cuts := 0
	var back := 0
	var last := "main"
	var shot_ok := 0
	var closes := {}
	var close_ok := 0
	var close_frames := 0
	var replays := 0
	var skipped := 0
	var goals := 0
	var held := 0
	var moved_in_hold := 0
	var sting_in := 0
	var sting_out := 0
	var ends := 0  # replays that ran to their end (not the tapped one)
	var was_replay := false
	var tv: Oval3DBroadcast = pv._tv
	var goals_seen := {}
	# The goal kicker's stat card waits for the replay (director, 2026-12-08: "B. After the
	# replay"): asked for at each goal, as MatchScene asks, it runs with the picture live.
	var card := {"asked": 0, "ran": 0, "over_replay": 0, "early": 0, "waiting": false}
	pv.event_played.connect(func(ev: Dictionary) -> void:
		if str(ev.get("kind", "")) == "goal":
			goals_seen[goals_seen.size()] = true
			card["asked"] += 1
			card["waiting"] = true
			pv.after_goal_replay(func() -> void:
				card["ran"] += 1
				card["waiting"] = false
				card["over_replay"] += 1 if tv.on_replay() else 0))
	for i in range(12000):
		var held_now := tv.replaying and pv.director.bounce_next()
		var t0 := pv.director.time
		pv._process(1.0 / 60.0)
		if held_now:
			held += 1
			moved_in_hold += 1 if pv.director.time != t0 else 0
		if not pv.playing:
			break
		# The sting covers the picture whole at its middle: the cut in and out happens there.
		var mid := tv.sting() >= 0.5 and tv.sting() < 0.55
		if tv.replaying and not was_replay:
			sting_in += 1 if mid else 0
		if was_replay and not tv.replaying:
			sting_out += 1 if mid else 0
			ends += 1
		if tv.replaying and not was_replay:
			replays += 1
			card["early"] += 0 if card["waiting"] else 1  # it ran before its goal's replay
			if replays == 2:
				# The coach taps the picture during the second one (a real tap): the picture is
				# live again at once.
				var why: String = await Tap.tap_at(pv, pv.size * 0.5)
				pv._process(1.0 / 60.0)
				skipped += 1 if why == "" and not tv.replaying and tv.shot == "main" and tv.sting() < 0.0 else 0
		was_replay = tv.replaying
		if tv.replaying:
			continue
		var from_close := was_close and tv._close_who < 0
		was_close = tv._close_who >= 0
		if tv._close_who >= 0:
			close_frames += 1
			if not closes.has(tv._close_who):
				closes[tv._close_who] = true
				var t: Dictionary = pv.director.tokens[tv._close_who]
				close_ok += 1 if str(t["role"]) == "RUCK" and is_equal_approx(tv._close_eye.y, 15.0) else 0
			continue
		if not tv._inc.is_empty() and tv.shot == "main":
			continue  # close on a tackle that stopped play (_test_tackle_cuts)
		if not tv._hurt.is_empty() and tv.shot == "main":
			continue  # close on a man down hurt (INJURY_WIDTH; director 2026-12-02, row 217)
		if tv.shot != last:
			if tv.shot == "goals":
				cuts += 1
				var s := pv.director.shot_now()
				shot_ok += 1 if not s.is_empty() and bool(s["set"]) else 0
				if not s.is_empty():
					cut_ks[int(s["k"])] = true
			else:
				back += 1
			last = tv.shot
		if tv.shot == "goals":
			goals_frames += 1
			goals_eyes[snappedf(absf(cam.global_position.x), 0.1)] = true
			var to := oval.global_transform * Vector3(tv._end_x, 0.0, 0.0)
			behind_kicker += 1 if signf(cam.global_position.x) == -signf(to.x) else 0
			continue
		frames += 1
		var bp := oval.ball.global_position
		var at := cam.unproject_position(bp)
		if not cam.is_position_behind(bp) and Rect2(Vector2.ZERO, Vector2(pv._vp3d.size)).has_point(at):
			inside += 1
		else:
			var why := "high" if at.y < 0.0 else ("low" if at.y > pv._vp3d.size.y else "side")
			outs[why] = int(outs.get(why, 0)) + 1
		if not cam.global_position.is_equal_approx(eye):
			wide = 999.0
		var look := oval._world(oval._look)
		var d := cam.global_position.distance_to(Vector3(look.x, Oval3DBroadcast.AIM_Y, look.z))
		var w := 2.0 * d * tan(deg_to_rad(cam.fov) * 0.5)
		wide = maxf(wide, maxf(tv_w - w, w - 57.0))
		if tv._zoom <= 0.0:
			if absf(w - tv.tv_width * tv_k) < 0.5:
				at_tv += 1
			if from_close:  # back from the ruckmen's close-ups for the throw
				tight_sum += tv.tv_width
				tight_n += 1
			else:
				if str(pv.director.ball["mode"]) in ["carry", "held"]:
					open_sum += tv.tv_width
					open_n += 1
				var bv := tv._lead(bp, tv.tv_width)
				tv._ball_trail.pop_back()
				if bv.length() > 2.0:
					lead_n += 1
					var centre := cam.unproject_position(oval._world(oval._look) + Vector3(0.0, Oval3DBroadcast.AIM_Y, 0.0))
					var bx := cam.unproject_position(bp + bv) - at
					lead_ok += 1 if (at - centre).dot(bx) <= 0.0 else 0
		elif absf(w - 57.0) < 0.5:
			at_wide += 1
			var ph: Array = pv.director._phases
			if not ph.is_empty() and str((ph[0] as Dictionary).get("mode", "")) == "centre":
				wide_bounce += 1
			elif tv._kick_wide:
				wide_long += 1
	_check(frames > 600 and inside >= frames * 0.97,
			"The main camera keeps the ball in the picture (%d of %d frames; out: %s)" % [inside, frames, outs])
	_check(wide < 0.5, "The main camera stays on its mount, %.0f to 57 m across where it aims (off by %.2f m)" % [tv_w, wide])
	_check(at_tv > frames / 2 and at_wide > 0 and wide_long > 0 and wide_bounce > 0,
			"Rule 2.111: mostly at TV's height (%d of %d frames), wide (57 m) on long kicks (%d) and the walk back to a centre bounce (%d)" % [at_tv, frames, wide_long, wide_bounce])
	var tight := tight_sum / maxf(1.0, tight_n)
	var open := open_sum / maxf(1.0, open_n)
	_check(tight_n > 0 and open_n > 0 and tight <= 36.0 and open >= tight + 4.0,
			"As on real TV (19-42 m across at a contest, to about 60 in open play), tight at a ball-up's throw (%.0f m across the TV picture) and wider in open play (%.0f m)" % [tight, open])
	_check(lead_n > 50 and lead_ok >= lead_n * 0.6,
			"The aim leads the ball: it sits behind the picture's middle, open grass ahead of it (%d of %d frames)" % [lead_ok, lead_n])
	_check(cuts > 0 and shot_ok == cuts and back >= cuts - 1,
			"Set shots cut live to the camera behind the goals and back (%d cuts, %d set shots, %d back)" % [cuts, shot_ok, back])
	_check(cut_ks.size() == cuts,
			"Each set shot is one cut: no flick back to the main camera while he lines up (%d cuts, %d shots)" % [cuts, cut_ks.size()])
	goals = goals_seen.size()
	_check(closes.size() >= 2 and close_ok == closes.size() and close_frames > 0,
			"Ball-ups show the ruckmen close, from a wing camera (%d ruckmen, %d from the wing)" % [closes.size(), close_ok])
	_check(card["asked"] > 0 and card["ran"] >= replays and card["over_replay"] == 0 and card["early"] == 0,
			"A goal's stat card waits for its replay to end (%d goals, %d cards, %d over a replay, %d before one)"
			% [card["asked"], card["ran"], card["over_replay"], card["early"]])
	_check(goals > 0 and replays >= mini(goals, 2) and replays <= goals,
			"A goal gets one replay (%d goals, %d replays)" % [goals, replays])
	_check(skipped == 1, "A tap on the picture skips the replay: live again at once, with no sting")
	_check(replays > 0 and sting_in == replays and ends > 0 and sting_out == ends,
			"Into and out of a replay the picture cuts under the sting's full cover (%d of %d in, %d of %d out)"
			% [sting_in, replays, sting_out, ends])
	_check(moved_in_hold == 0, "The centre bounce waits for the replay (%d of %d held frames moved on)" % [moved_in_hold, held])
	_check(goals_eyes.size() == 1 and goals_eyes.has(snappedf(MatchMotion.HALF_LEN + 25.0, 0.1)),
			"The goals camera stands 25 m behind a goal line, on the ground's middle (%s)" % [goals_eyes.keys()])
	_check(goals_frames > 0 and behind_kicker == goals_frames,
			"A set shot is filmed from behind the far goals, at the kicker's back, as on TV (%d of %d frames)" % [behind_kicker, goals_frames])
	pv.free()


## Club Forge hair on the 3D oval (director, 2026-11-15: "make the forge haircuts actually
## work"): every man wears his own skin, hair colour and style, each style its own shell from
## hair_styles.glb on his head bone, and a look chosen in Club Forge is the one he wears.
func _test_three_d_hair(res: Dictionary) -> void:
	var shells := Oval3D.hair_shells()
	var meshes := {}
	var real := 0
	# On the MetaHuman each shell is refitted to his skull (#1976): a new mesh made from the
	# file's, so it has no path of its own; on the old body it is the file's mesh itself.
	var refit := Oval3D.player_glb != Oval3D.HAIR_FIT_GLB
	for st in shells:
		var m: Mesh = shells[st]["mesh"]
		meshes[m] = true
		var from_file := m.resource_path == "" if refit else m.resource_path.begins_with(Oval3D.HAIR_GLB)
		if from_file and str(shells[st]["bone"]) == "head":
			real += 1
	_check(Oval3D.hair_glb == Oval3D.HAIR_GLB and shells.size() == real and real == meshes.size() and real > 0,
			"Each 3D hair style is its own mesh from %s, on the head bone (%d of %d)" % [Oval3D.HAIR_GLB, real, shells.size()])
	var none := []
	for st in Appearance.HAIR_STYLES:
		if not shells.has(st) and not Oval3D.SCALP.has(st):
			none.append(st)
	_check(none.is_empty(), "Every Club Forge hair style draws on the 3D footballer (missing: %s)" % [none])
	var pv := PitchView.new()
	pv.size = Vector2(360, 480)
	pv.three_d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(pv)
	pv.setup(res)
	var oval: Oval3D = pv._oval3d
	var right := 0
	var styles := {}
	for i in range(oval.players.size()):
		var p: Dictionary = oval.players[i]
		var who = GameDB.player_by_id(str(pv.director.tokens[i].get("pid", "")))
		if who == null:
			continue
		styles[p["hair_style"]] = true
		if _wears(p, GameDB.figure_look(who)):
			right += 1
	# Real players without a curated look all wear the neutral one, so no count of styles here:
	# the Forge look below proves a chosen style shows.
	_check(right == oval.players.size() and right > 0,
			"Every 3D footballer wears his own skin, hair colour and style (%d of %d, %d styles)" % [right, oval.players.size(), styles.size()])
	# A look chosen in Club Forge: the afro, the darkest skin, black hair.
	var t: Dictionary = pv.director.tokens[0]
	var who = GameDB.player_by_id(str(t.get("pid", "")))
	var had = who.get("look")
	who["look"] = {"skin": 4, "hair": 0, "hair_style": "afro"}
	oval._dress(oval.players[0], t)
	var p0: Dictionary = oval.players[0]
	_check(p0["hair_style"] == "afro" and _wears(p0, GameDB.figure_look(who)),
			"A look chosen in Club Forge is the one he wears on the 3D oval (the afro, skin 4, black hair)")
	# Bald and buzz have no shell: the scalp is his skin, or clippered.
	oval.look(p0, {"skin": 2, "hair": 1, "hair_style": "bald"})
	_check(not p0.has("hair_node") and _scalp(p0) == 1, "Bald on the 3D oval: no hair, bare scalp")
	oval.look(p0, {"skin": 2, "hair": 1, "hair_style": "buzz"})
	# Clippered is 2 on the old body and 4 on the MetaHuman (bare at his hairline, #1976).
	var clippered := Oval3D.SCALP_CLIPPERED_MH if Oval3D.player_glb != Oval3D.HAIR_FIT_GLB else 2
	_check(not p0.has("hair_node") and _scalp(p0) == clippered,
			"A buzz cut on the 3D oval: clippered scalp (%d, want %d)" % [_scalp(p0), clippered])
	if had == null:
		who.erase("look")
	else:
		who["look"] = had
	# The body's scalp sits on his skull, not 1 cm out as the old painted crop had it.
	var body: MeshInstance3D = null
	for mi in (p0["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("kit"):
			body = mi
	var glb: Node = (load(Oval3D.PLAYER_GLB) as PackedScene).instantiate()
	var src: ArrayMesh = (glb.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	glb.free()
	var hair := -1
	for s in range(src.get_surface_count()):
		if src.surface_get_material(s) != null and src.surface_get_material(s).resource_name == Oval3D.HAIR_SURFACE:
			hair = s
	var a: PackedVector3Array = src.surface_get_arrays(hair)[Mesh.ARRAY_VERTEX] if hair >= 0 else PackedVector3Array()
	var b: PackedVector3Array = (body.mesh as ArrayMesh).surface_get_arrays(hair)[Mesh.ARRAY_VERTEX] if hair >= 0 else PackedVector3Array()
	var drawn_in := 0
	for k in range(a.size()):
		if absf(a[k].distance_to(b[k]) - Oval3D._scalp_lift(Oval3D.player_glb)) < 0.001:
			drawn_in += 1
	_check(hair >= 0 and drawn_in == a.size() and a.size() > 0,
			"The 3D body's scalp is drawn back onto his skull under the hair (%d of %d)" % [drawn_in, a.size()])
	pv.free()


## p (an Oval3D figure) wears look l: skin and hair colour on the body, his style's own shell
## on his head bone tinted his hair colour, or the scalp bald and buzz have.
func _wears(p: Dictionary, l: Dictionary) -> bool:
	var style := str(l.get("hair_style", ""))
	var skin: Color = Appearance.SKIN[int(l["skin"])]
	var hair: Color = Appearance.HAIR[int(l["hair"])]
	if p.get("hair_style") != style:
		return false
	for mi in (p["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("kit"):
			var g := mi as GeometryInstance3D
			if g.get_instance_shader_parameter("skin") != skin or g.get_instance_shader_parameter("hair") != hair:
				return false
	var shell: Dictionary = Oval3D.hair_shells().get(style, {})
	if shell.is_empty():
		return not p.has("hair_node") and Oval3D.SCALP.has(style) and _scalp(p) == Oval3D.scalp_for(style)
	var on: BoneAttachment3D = p.get("hair_node")
	if on == null or on.get_parent() != p["skel"] or on.bone_name != str(shell["bone"]) or on.get_child_count() != 1:
		return false
	var mi := on.get_child(0) as MeshInstance3D
	return mi.mesh == shell["mesh"] and (mi.material_override as StandardMaterial3D).albedo_color == hair \
			and _scalp(p) == Oval3D.scalp_for(style)


func _scalp(p: Dictionary) -> int:
	for mi in (p["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("kit"):
			return int((mi as GeometryInstance3D).get_instance_shader_parameter("scalp"))
	return -1


## The 3D figures' clips start at the moment of contact (row 198): the director records
## each touch of the ball with who, what and where the ball goes, and only when asked.
## Planted feet (row 198, "no skating"): the run plays at the pace the man is drawn moving (the
## picture runs MatchDirector.TEMPO times the movement clock), its stride read off the loop, and a
## foot on the turf is held there until the clip lifts it. Before, 60% of planted-foot frames slid
## faster than 0.5 m/s (tools/visual/measure_oval3d_feet.gd, seed 31: 2.6 m/s on average).
func _test_feet_planted(res: Dictionary) -> void:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var oval := Oval3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(oval)
	oval.build(d, str(res.get("home", "")), str(res.get("away", "")))
	var anim: Oval3DAnim = oval.anim
	var jog := anim.loop_speed("jog")
	_check(jog > 4.5 and jog < 7.5, "The run loop's stride is read off the loop itself (%.2f m/s at rate 1)" % jog)
	var skel0: Skeleton3D = oval.players[0]["skel"]
	var feet := [skel0.find_bone("ball_l"), skel0.find_bone("ball_r")]
	var lo: float = minf(float(anim._floor[0]), float(anim._floor[1]))
	var last := {}
	var n := 0
	var skate := 0
	var dt := 1.0 / 60.0
	for k in range(1200):
		d.advance(dt)
		oval.sync(dt)
		for j in range(oval.players.size()):
			var pj: Dictionary = oval.players[j]
			if not (anim._in[j] as Dictionary).is_empty() or not (anim._once[j] as Dictionary).is_empty():
				last.erase(j)
				continue
			var sk: Skeleton3D = pj["skel"]
			var now := []
			for f in feet:
				now.append(sk.global_transform * sk.get_bone_global_pose(f).origin)
			if last.has(j):
				var floor_y := lo * float(pj.get("leg", 1.0)) + Oval3DAnim.FOOT_DOWN
				for f in range(2):
					var a: Vector3 = last[j][f]
					var b: Vector3 = now[f]
					if a.y < floor_y and b.y < floor_y:
						n += 1
						skate += 1 if Vector2(b.x - a.x, b.z - a.z).length() / dt > 0.5 else 0
			last[j] = now
	var share := 100.0 * skate / maxf(1.0, n)
	_check(n > 1000 and share < 25.0,
			"A foot on the turf stays put: %.1f%% of %d planted-foot frames slide over 0.5 m/s (was 60%%)" % [share, n])
	oval.queue_free()


## The slow gaits (row 198): a man off the ball moving slowly walks, backpedals or side-steps
## (motion-capture loops, Oval3D.GAITS_GLB), never a slow-motion run; each gait carries him the way
## its feet go against the way he faces, and he faces so; and a gait is never the run played slow.
func _test_slow_gaits(res: Dictionary) -> void:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var oval := Oval3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(oval)
	oval.build(d, str(res.get("home", "")), str(res.get("away", "")))
	var anim: Oval3DAnim = oval.anim
	var ap0: AnimationPlayer = oval.players[0]["anim"]
	var loaded := 0
	for g in Oval3DAnim.GAITS:
		var a: Animation = ap0.get_animation(g) if ap0.has_animation(g) else null
		# Read off its feet: not JOG_SPEED, the pace given a loop with no foot to read, and no faster
		# than the quickest any slow gait is used for (the side-run's top; the backpedal, Jog_B since
		# #2337, covers 2.6 m/s, its own top).
		if a != null and a.loop_mode == Animation.LOOP_LINEAR and anim.loop_speed(g) > 0.2 and anim.loop_speed(g) <= Oval3DAnim.SIDE_TO:
			loaded += 1
	_check(loaded == Oval3DAnim.GAITS.size(), "Every slow gait is loaded as a loop, its pace read off its feet (%d of %d)"
			% [loaded, Oval3DAnim.GAITS.size()])
	var dt := 1.0 / 60.0
	var slow := 0         # frames a man off the ball is drawn moving between WALK_FROM and RUN_FROM
	var slow_run := 0     # of those, in the run loop played slow
	var gait := 0         # frames in a gait
	var way_ok := 0       # of those, moving within 50 degrees of the gait's own way
	for k in range(1800):
		d.advance(dt)
		oval.sync(dt)
		var holder := int(d.ball.get("holder", -1)) if str(d.ball.get("mode", "")) == "held" else -1
		for j in range(oval.players.size()):
			if j == holder or not (anim._in[j] as Dictionary).is_empty() or not (anim._once[j] as Dictionary).is_empty():
				continue
			var cur := str((oval.players[j]["anim"] as AnimationPlayer).current_animation)
			var v: Vector2 = anim._pace[j]
			var sp := v.length()
			if sp > Oval3DAnim.WALK_FROM * 1.2 and sp < Oval3DAnim.RUN_FROM * 0.8 and float(anim._still[j]) == 0.0:
				slow += 1
				slow_run += 1 if cur == "jog" and float(anim._gait_t[j]) > 0.5 else 0
			if cur in Oval3DAnim.GAITS and sp > 0.8 and float(anim._gait_t[j]) > 0.3:
				gait += 1
				var face := (oval.players[j]["node"] as Node3D).rotation.y + float(Oval3DAnim.GAIT_WAY[cur])
				if absf(angle_difference(face, atan2(v.x, v.y))) < deg_to_rad(50.0):
					way_ok += 1
	_check(slow > 500 and slow_run < slow / 20, "A man moving slowly off the ball walks, not a slow-motion run (%d of %d slow frames in the run loop)"
			% [slow_run, slow])
	_check(gait > 500 and way_ok > gait * 9 / 10, "Each gait carries him the way its feet go (%d of %d gait frames within 50 degrees)"
			% [way_ok, gait])
	oval.queue_free()


## A man flat out off the ball runs the sprint (row 198): it is loaded as a loop, it takes over
## the run loop as he speeds up, and laid over the run its feet reach the turf where the sprint's
## own do (its hips scaled to his legs as the player scales them, not sunk into the ground).
func _test_sprint_blend(res: Dictionary) -> void:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var oval := Oval3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(oval)
	oval.build(d, str(res.get("home", "")), str(res.get("away", "")))
	var anim: Oval3DAnim = oval.anim
	var p: Dictionary = oval.players[0]
	var ap: AnimationPlayer = p["anim"]
	if not ap.has_animation(Oval3DAnim.FAST):
		_check(false, "The sprint is loaded (assets/oval3d/sprint_clips.glb, fetched from the private repo)")
		oval.queue_free()
		return
	_check(ap.get_animation(Oval3DAnim.FAST).loop_mode == Animation.LOOP_LINEAR
			and anim._fast_stride.size() == Oval3DAnim.FAST_STEPS + 1,
			"The sprint is a loop and its strides laid over the run are measured (%d of %d)"
			% [anim._fast_stride.size(), Oval3DAnim.FAST_STEPS + 1])
	_check(int(anim._cycles.get(Oval3DAnim.FAST, 0)) == 1, "The sprint loop is one stride (%d)" % int(anim._cycles.get(Oval3DAnim.FAST, 0)))
	# A man whose legs are not the average build's: the hips scaled to his legs are what is checked.
	for j in range(oval.players.size()):
		if absf(float(oval.players[j].get("leg", 1.0)) - 1.0) > 0.03:
			p = oval.players[j]
			break
	ap = p["anim"]
	_check(absf(float(p.get("leg", 1.0)) - 1.0) > 0.03, "A man of other than average build is checked (legs %.2f)" % float(p.get("leg", 1.0)))
	var skel: Skeleton3D = p["skel"]
	var node: Node3D = p["node"]
	var feet := [skel.find_bone("ball_l"), skel.find_bone("ball_r")]
	var low := func(blend: bool) -> float:
		ap.play("jog" if blend else Oval3DAnim.FAST)
		var length := ap.current_animation_length
		var lo := INF
		for k in range(241):
			ap.seek(length * k / 240, true)
			if blend:
				anim._blend_fast(p, 1.0)
			for f in feet:
				lo = minf(lo, (skel.global_transform * skel.get_bone_global_pose(f).origin).y - node.global_position.y)
		ap.play("idle")
		return lo
	var played: float = low.call(false)
	var laid: float = low.call(true)
	_check(absf(laid - played) < 0.01, "Laid over the run, the sprint's feet reach the turf where its own do (%.3f m vs %.3f m)"
			% [laid, played])
	var dt := 1.0 / 60.0
	var flat := 0       # frames a man off the ball runs at the sprint's full speed
	var sprinting := 0  # of those, with the sprint fully laid over his run
	var planted := 0    # frames a foot of a man mostly sprinting is down (at his blend's floor)
	var slid := 0       # of those, sliding over the turf faster than 0.5 m/s
	var last := {}
	var eased := 0      # frames a man has just come out of a full sprint (easing into another clip)
	var eased_ok := 0   # of those, with the planted-foot test still at the sprint's feet
	# The sprint's and the run's lowest left foot. Since the run became the motion-capture Jog_F
	# (#2337) the two are millimetres apart, so "at the sprint's height" is the nearer of the two.
	var sprint_lo := float((anim._fast_floor[Oval3DAnim.FAST_STEPS] as Array)[0])
	var run_lo := float(anim._floor[0])
	# The first 30 s are measured whole; after that it plays on (to 150 s) only until a few men
	# have eased out of a full sprint (seed 42 has none in its first 30 s since #2337).
	for k in range(9000):
		if k >= 1800 and eased >= 5:
			break
		d.advance(dt)
		oval.sync(dt)
		for j in range(oval.players.size()):
			var pj: Dictionary = oval.players[j]
			var cur := str((pj["anim"] as AnimationPlayer).current_animation)
			var bl: Dictionary = anim._blend[j]
			if not bl.is_empty() and float(bl.get("fast", 0.0)) > 0.9 and float(bl["t"]) < Oval3DAnim.BLEND * 0.25:
				# Just out of a sprint: the planted-foot test still has the sprint's lower feet.
				eased += 1
				var ff := anim.foot_floor(j, 0)
				eased_ok += 1 if absf(ff - sprint_lo) < absf(ff - run_lo) else 0
			if k >= 1800:
				continue
			if cur != "jog" or not bl.is_empty() or float(anim._fast[j]) < 0.5:
				last.erase(j)
				continue
			if (anim._pace[j] as Vector2).length() > Oval3DAnim.FAST_FULL * 1.05:
				flat += 1
				sprinting += 1 if float(anim._fast[j]) > 0.99 else 0
			var sk: Skeleton3D = pj["skel"]
			var y0 := (pj["node"] as Node3D).global_position.y
			var now := []
			for f in range(2):
				now.append(sk.global_transform * sk.get_bone_global_pose(feet[f]).origin)
			if last.has(j):
				for f in range(2):
					var lo := anim.foot_floor(j, f) * float(pj.get("leg", 1.0)) + 0.03
					var a: Vector3 = last[j][f]
					var b: Vector3 = now[f]
					if a.y - y0 < lo and b.y - y0 < lo:
						planted += 1
						slid += 1 if Vector2(b.x - a.x, b.z - a.z).length() / dt > 0.5 else 0
			last[j] = now
	_check(flat > 100 and sprinting > flat * 9 / 10, "A man flat out off the ball sprints (%d of %d flat-out frames)"
			% [sprinting, flat])
	_check(eased > 0 and eased_ok == eased, "Easing out of a sprint, his feet are judged at the sprint's height, not snapped up to the run's (%d of %d frames)"
			% [eased_ok, eased])
	_check(planted > 500 and slid < planted / 10, "A sprinting man's planted feet stay put (%d of %d planted-foot frames sliding)"
			% [slid, planted])
	oval.queue_free()


## The ball in a man's hands is in his hands at either end (bug bash 2026-11-23): in the second
## and fourth quarters the ground turns half a turn (set_ends) and the held ball was drawn at the
## mirror spot, at the far end of the ground, with the main camera chasing it there.
func _test_held_ball_after_ends_change(res: Dictionary) -> void:
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	var oval := Oval3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(oval)
	oval.build(d, str(res.get("home", "")), str(res.get("away", "")))
	var dt := 1.0 / 30.0
	var held := {-1.0: 0, 1.0: 0}
	var near := {-1.0: 0, 1.0: 0}
	for sign in [1.0, -1.0]:
		oval.set_ends(sign)
		for k in range(900):
			d.advance(dt)
			oval.sync(dt)
			var h := int(d.ball.get("holder", -1)) if str(d.ball.get("mode", "")) == "held" else -1
			if h < 0 or oval._ump_ball:
				continue
			held[sign] += 1
			var hips: Vector3 = oval.global_transform * oval.anim._hips_world(oval.players[h]).origin
			var b := oval.ball.global_position
			if Vector2(b.x - hips.x, b.z - hips.z).length() < 1.2:
				near[sign] += 1
	_check(held[1.0] > 50 and near[1.0] == held[1.0] and held[-1.0] > 50 and near[-1.0] == held[-1.0],
			"A held ball is in its holder's hands at either end (%d of %d frames, ends changed %d of %d)"
			% [near[1.0], held[1.0], near[-1.0], held[-1.0]])
	oval.queue_free()


func _test_contacts(res: Dictionary) -> void:
	var off := MatchDirector.new()
	off.setup(res, res["events"])
	for i in range(600):
		off.advance(0.05)
	_check(off.contacts.is_empty(), "With no 3D oval watching, the director records no touches")
	var d := MatchDirector.new()
	d.setup(res, res["events"])
	d.want_contacts = true
	var kinds := {}
	var bad := []
	var guard := 0
	var scoop_ball := Vector2.INF   # where his hands go down (the ground_ball touch's spot)
	var off_hands := 0.0            # worst gap between that spot and the ball as it comes off them
	var scoop_who := -1
	var scoop_kind := MatchDirector.SCOOP_AT_PACE
	var scoops := 0
	var slow := []        # scoops he came into short of the scoop's pace
	var near_scoops := 0  # scoops gathered from a stand (the near gather)
	var knock_who := -1   # the man whose scoop just ended, until the ball comes off him
	var knocks := 0
	var rests := 0        # loose balls MatchSim gave a resting spot
	var rest_off := []    # ...that the replay sent anywhere else
	var beat_k := -1
	var stops := []       # men whose speed dropped more than a step's braking as they went down for it
	var stands := []      # men stood still beside a loose ball in a scrap (director 2026-11-16)
	var overs := []       # men who ran straight across a loose ball upright, not going down for it
	var over := {}
	var still := {}
	var last_scoop := {}
	var scrap_s := 0.0
	var drop_ok := MatchMotion.BRAKE * 0.05 * MatchDirector.TEMPO + MatchDirector.SCOOP_EASE + 0.01
	while not d.idle() and guard < 120000:
		guard += 1
		var speeds := []
		for t in d.tokens:
			speeds.append((t["vel"] as Vector2).length())
		var ball_before: Vector2 = d.ball["pos"]
		var speed_before: float = (d.ball.get("vel", Vector2.ZERO) as Vector2).length()
		d.advance(0.05)
		# A beat whose ball MatchSim knocked loose leaves it rolling to MatchSim's spot, before
		# anyone has it (director, 2026-11-17: "the visual sim needs to marry up to the match sim").
		var now_k := int(d._beat.get("k", -1))
		if now_k != beat_k:
			if beat_k >= 0 and (d.events[beat_k] as Dictionary).has("loose_to"):
				rests += 1
				var off_m := 99.0
				if int(d.ball.get("holder", -1)) < 0:
					off_m = d._ball_rest().distance_to(d._rest_spot(beat_k))
				if off_m > 0.3:
					rest_off.append("k%d %s %.1f m" % [beat_k, str(d.events[beat_k].get("kind", "")), off_m])
			beat_k = now_k
		if scoop_ball.is_finite() and not (d._pi < d._phases.size() and (d._phases[d._pi] as Dictionary).has("scoop")):
			knock_who = scoop_who
		if knock_who >= 0 and (int(d.ball.get("holder", -1)) >= 0 or str(d.ball["mode"]) == "flight"):
			# He took it cleanly, or it was kicked on: nothing came off his hands, so a later loose
			# ball is not his knock.
			scoop_ball = Vector2.INF
			knock_who = -1
		# The knock: the ball jumps off his hands (it may still be rolling the last of the way in).
		if knock_who >= 0 and str(d.ball["mode"]) == "loose" \
				and (d.ball.get("vel", Vector2.ZERO) as Vector2).length() > speed_before + 1.0:
			knocks += 1
			# A loose ball rolls the last of the way into his hands, and comes off them there.
			off_hands = maxf(off_hands, ball_before.distance_to(scoop_ball))
			scoop_ball = Vector2.INF
			knock_who = -1
		for c in d.contacts:
			if c["kind"] == &"ground_ball":
				scoop_ball = c["at"]
				scoop_who = int(c["who"])
				scoops += 1
				# The scoop at pace is taken at its pace; the near gather starts from a stand.
				var v := (d.tokens[scoop_who]["vel"] as Vector2).length()
				scoop_kind = int(d.tokens[scoop_who].get("scoop_k", MatchDirector.SCOOP_AT_PACE))
				last_scoop[scoop_who] = d.time
				if float(speeds[scoop_who]) - v > drop_ok:
					stops.append("%.1f to %.1f m/s" % [float(speeds[scoop_who]), v])
				if scoop_kind == MatchDirector.SCOOP_AT_PACE:
					if v < MatchDirector.SCOOP_SPEED * 0.8:
						slow.append("%.1f m/s" % v)
				else:
					near_scoops += 1
			kinds[c["kind"]] = int(kinds.get(c["kind"], 0)) + 1
			var who := int(c["who"])
			if c["kind"] == &"bounce":
				if who != -1:
					bad.append("bounce by %d" % who)
			elif who < 0 or who >= d.tokens.size():
				bad.append("%s by %d" % [c["kind"], who])
			if (c["kind"] == &"tackle" or c["kind"] == &"smother") and int(c["other"]) < 0:
				bad.append("%s with no man" % c["kind"])
			if not (c["at"] as Vector2).is_finite():
				bad.append("%s nowhere" % c["kind"])
		d.contacts.clear()
		# In a scrap (spilled, fumbled, or the winner down for it), nobody on his feet stands
		# within 2 m of the ball for 0.4 s, other than a man just gathering it.
		var sp: Dictionary = d._phases[d._pi] if d._pi < d._phases.size() else {}
		var st := str(sp.get("t", ""))
		var scrap: bool = str(d.ball["mode"]) in ["loose", "dead"] and int(d.ball.get("holder", -1)) < 0 				and (st == "fumble" or (st == "collect" and sp.get("pace", false)) or (st == "wait" and sp.has("scoop")))
		if scrap:
			scrap_s += 0.05
		for t in d.tokens:
			var id := int(t["id"])
			if scrap and (t["pos"] as Vector2).distance_to(d.ball["pos"]) < 2.0 and (t["vel"] as Vector2).length() < 0.6 					and d._on_feet(id) and d.time - float(last_scoop.get(id, -99.0)) >= 1.5 * MatchDirector.TEMPO:
				still[id] = float(still.get(id, 0.0)) + 0.05
				if absf(float(still[id]) - 0.4) < 0.025:
					stands.append("%.0f s, %s" % [d.time / MatchDirector.TEMPO, st])
			else:
				still[id] = 0.0
			# Nor does anyone's own run carry him across it upright, at any pace (seed 31: one walked
			# over it at the scoop's 2.9 m/s for half a second): only a man going down for it is on top
			# of it. (A ball rolling past a man's boots is the ball moving, not him.)
			var on_it: bool = scrap and (t["pos"] as Vector2).distance_to(d.ball["pos"]) < 0.6 \
					and (t["vel"] as Vector2).length() >= 0.6 and d._on_feet(id) \
					and (t["vel"] as Vector2).dot((d.ball["pos"] as Vector2) - (t["pos"] as Vector2)) > 0.0 \
					and d.time - float(last_scoop.get(id, -99.0)) >= 1.5 * MatchDirector.TEMPO
			if on_it and not over.get(id, false):
				overs.append("%.0f s, %s, %.1f m/s" % [d.time / MatchDirector.TEMPO, st, (t["vel"] as Vector2).length()])
			over[id] = on_it
	_check(off_hands <= 0.25, "A loose ball comes off a man's hands where they go down for it (worst %.2f m off)" % off_hands)
	_check(scoops > near_scoops and slow.is_empty(), "A man on the run goes down for a loose ball at pace, not from a stop (%d scoops, %d gathered from a stand, slow: %s)" % [scoops, near_scoops, slow.slice(0, 5)])
	_check(stops.is_empty(), "A man goes down for a loose ball near its own pace, never stopping dead from a run (%d of %d: %s)" % [stops.size(), scoops, stops.slice(0, 5)])
	_check(scrap_s > 10.0 and stands.is_empty(), "Nobody stands still beside a loose ball in a scrap (%d in %.0f s: %s)" % [stands.size(), scrap_s, stands.slice(0, 5)])
	_check(scrap_s > 10.0 and overs.is_empty(), "Nobody runs straight across a loose ball upright in a scrap (%d: %s)" % [overs.size(), overs.slice(0, 5)])
	_check(rests > 20 and rest_off.is_empty(), "A ball knocked loose rolls to where MatchSim says it comes to rest, and no further (%d loose balls, off it: %s)" % [rests, rest_off.slice(0, 5)])
	_check(scoops > 0 and knocks > 0, "A man fumbles a loose ball on the run, and it comes off his hands (%d scoops, %d knocks)" % [scoops, knocks])
	for k in [&"kick", &"handball", &"mark", &"gather", &"handball_receive", &"tackle", &"bounce", &"ruck_tap",
			&"ground_ball"]:
		_check(int(kinds.get(k, 0)) > 0, "A full match records %s touches (%d)" % [k, int(kinds.get(k, 0))])
	_check(bad.is_empty(), "Every touch names a real player (or the umpire for a bounce) and a spot: %s" % [bad.slice(0, 5)])
	_check(int(kinds.get(&"kick", 0)) > int(kinds.get(&"goal_celebrate", 0)) and int(kinds.get(&"goal_celebrate", 0)) > 0,
			"Goals are celebrated, and fewer times than the ball is kicked (%s)" % [kinds])


## The match crew on the 3D oval (row 202): a 2026 AFL match's officials (four field umpires, four
## boundary, two goal; the round 1 appointments) in their own clothes (Oval3DCrew: the shirt on
## every umpire, the goal umpire's trousers, belt and cap, a real number on each field umpire's
## back, four different), each club's four trainers at the 50-metre arcs against the fence and its
## runner at the bench. Through a match: a trainer is on the ground only in a break (a set shot
## being lined up, or after a goal), a runner only after a goal (Regulation 12.13), and both are
## back off before play goes on.
func _test_match_crew(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(360, 640)
	pv.three_d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(pv)
	var at := res.duplicate()
	at["venue"] = "Alan Ray Oval"
	pv.setup(at)
	var oval: Oval3D = pv._oval3d
	var d: MatchDirector = pv.director
	var roles := {}
	var dressed := true
	var numbers := {}
	for u in oval.umpires:
		var r := str(u["role"])
		roles[r] = int(roles.get(r, 0)) + 1
		for piece in Oval3DCrew.OUTFITS[r]:
			dressed = dressed and (u.get("crew", {}) as Dictionary).has(piece)
		if r == "field":
			for mi in (u["node"] as Node3D).find_children("crew_shirt", "MeshInstance3D", true, false):
				numbers[(mi as GeometryInstance3D).get_instance_shader_parameter("number")] = true
	_check(int(roles.get("field", 0)) == 4 and int(roles.get("boundary", 0)) == 4 and int(roles.get("goal", 0)) == 2,
			"A match has 4 field, 4 boundary and 2 goal umpires: %s" % roles)
	_check(dressed, "Every umpire wears his role's clothes (Oval3DCrew.OUTFITS)")
	_check(numbers.size() == 4 and not numbers.has(-1), "Each field umpire wears his own real number: %s" % [numbers.keys()])
	var trainers := 0
	var runners := 0
	var at_fence := true
	for c in oval.crew.crew:
		var home: Vector2 = c["home"]
		var e := pow(home.x / MatchMotion.HALF_LEN, 2.0) + pow(home.y / MatchMotion.HALF_WID, 2.0)
		at_fence = at_fence and e > 1.0
		if str(c["role"]) == "trainer":
			trainers += 1
			at_fence = at_fence and absf(Oval3DCrewMotion.arc_spot(signf(home.x), signf(home.y), 0.0).distance_to(
					Vector2(signf(home.x) * MatchMotion.GOAL_X, 0.0)) - 50.0) < 0.5
		else:
			runners += 1
	_check(trainers == 8 and runners == 2, "Each club has four trainers and a runner (%d trainers, %d runners)" % [trainers, runners])
	_check(at_fence, "Trainers wait outside the boundary where the 50-metre arcs meet it; runners at the benches")
	pv.set_speed(1.0)
	pv.play()
	var dt := 1.0 / 30.0
	var frames := 0
	var drinks := 0
	var runs := 0
	var wrong := []
	var was_drinks := false
	var was_runner := false
	var scores := {}          # shot k -> its goal umpire's signal ("" until he gives one)
	var signal_wrong := []
	# The goal umpires' flags (Oval3DGoalUmpire): drawn after goals, and never jumping when they
	# go from the padding to a hand, hand to hand, or back.
	var flag_at := {}
	var flag_in := {}
	var flag_jumps := []
	var drawn := 0
	var was_drawn := {}
	while d.time < 600.0 and frames < 40000 and pv.playing:
		pv._process(dt)
		frames += 1
		var shot := d.shot_now()
		if not shot.is_empty() and str(shot.get("phase", "")) in ["emit", "celebrate"]:
			var k := int(shot["k"])
			if not scores.has(k):
				scores[k] = ""
			for u in oval.umpires:
				if str(u["role"]) != "goal" or not u.has("clip") or str(u["clip"]["kind"]) != "signal":
					continue
				var given := str((u["anim"] as AnimationPlayer).current_animation)
				if scores[k] == "":
					scores[k] = given
					var want := Oval3DCrew.GOAL_SIGNAL if bool(shot["goal"]) else Oval3DCrew.BEHIND_SIGNAL
					# A goal while he still has both flags out from the last score is waved.
					if bool(shot["goal"]) and given == Oval3DCrew.GOAL_WAVE:
						want = given
					if given != want or signf((u["node"] as Node3D).position.x) != signf((shot["to"] as Vector2).x):
						signal_wrong.append("%s at %.0f s for a %s" % [given, d.time, "goal" if shot["goal"] else "behind"])
		for u in oval.umpires:
			if not u.has("flag"):
				continue
			var two := Oval3DGoalUmpire.holding(u) == 2
			if two and not bool(was_drawn.get(u["k"], false)):
				drawn += 1
			was_drawn[u["k"]] = two
			# A hand's attachment follows its bone when the skeleton next updates (a drawn
			# frame); this loop draws none, so bring them up to date.
			(u["skel"] as Skeleton3D).force_update_all_bone_transforms()
			for side in ["r", "l"]:
				(u["flags"][side]["on"] as BoneAttachment3D).on_skeleton_update()
			for side in ["r", "l"]:
				var fn: Node3D = u["flags"][side]["node"]
				var key := "%d%s" % [u["k"], side]
				var par := fn.get_parent()
				if pv._tv.replaying:
					flag_at.erase(key)
				elif flag_at.has(key) and flag_in.get(key) != par and (flag_at[key] as Vector3).distance_to(fn.global_position) > 0.05:
					flag_jumps.append("%.2f m at %.0f s" % [(flag_at[key] as Vector3).distance_to(fn.global_position), d.time])
				if not pv._tv.replaying:
					flag_at[key] = fn.global_position
				flag_in[key] = par
		var set_break := not shot.is_empty() and bool(shot.get("set", false))
		var goal := not shot.is_empty() and bool(shot.get("goal", false))
		var st := d.stoppage_now()
		var t_on := false
		var r_on := false
		for c in oval.crew.crew:
			if int(c["job"]) < 0:
				continue
			if str(c["role"]) == "trainer":
				t_on = true
				if not set_break and not goal and not bool(st.get("centre", false)):
					wrong.append("trainer on at %.0f s with no set shot or goal" % d.time)
			else:
				r_on = true
				if not goal and not bool(st.get("centre", false)):
					wrong.append("runner on at %.0f s with no goal" % d.time)
		if t_on and not was_drinks:
			drinks += 1
		if r_on and not was_runner:
			runs += 1
		was_drinks = t_on
		was_runner = r_on
	_check(drinks > 0 and runs > 0, "Drinks go out before set shots (%d) and runners after goals (%d)" % [drinks, runs])
	_check(wrong.is_empty(), "Trainers and runners are on the ground only when the rules let them: %s" % [wrong.slice(0, 4)])
	var unsignalled := scores.keys().filter(func(k): return scores[k] == "")
	_check(scores.size() > 0 and unsignalled.is_empty(),
			"The goal umpire at the scoring end signals every score (%d scores, %d not signalled)" % [scores.size(), unsignalled.size()])
	_check(signal_wrong.is_empty(), "Two hands for a goal, one for a behind, from the scoring end: %s" % [signal_wrong.slice(0, 4)])
	_check(drawn > 0, "The goal umpire draws both flags after a goal (%d times)" % drawn)
	_check(flag_jumps.is_empty(), "His flags never jump going in or out of his hands: %s" % [flag_jumps.slice(0, 4)])
	pv.queue_free()

## The umpires at stoppages on the 3D oval (row 197; the field umpire passed, rule 2.75): at a
## centre bounce the field umpire has the ball and bounces it with his clip, the ball leaving his
## hands and on the turf at the director's bounce; at a ball-up a field umpire, and at a throw-in
## the boundary umpire on that wing, has it in his hands until it goes up. A ball an umpire holds
## sits between his palms and never jumps. The 3D umpires change nothing in the play: the feed's
## times are the flat oval's (_test_three_d_view).
func _test_umpire_stoppages(res: Dictionary) -> void:
	# Through the match view, as a match is watched: its goal replays (the play holding for
	# them, rule 2.96) and the ends changing at the breaks cut away from the live picture.
	var pv := PitchView.new()
	pv.size = Vector2(360, 640)
	pv.three_d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(pv)
	var at_stand := res.duplicate()
	at_stand["venue"] = "Alan Ray Oval"
	pv.setup(at_stand)
	var oval: Oval3D = pv._oval3d
	var d: MatchDirector = pv.director
	pv.set_speed(1.0)
	pv.play()
	var dt := 1.0 / 30.0
	var centres := 0          # centre throw-ups (no bounces since 2026: director "he clearly doesnt bounce it")
	var centre_held := 0      # ...the umpire had the ball in his hands before he threw it up
	var ups := {"throwup": 0, "throwin": 0}
	var held := {"throwup": 0, "throwin": 0}
	var gap := 0.0
	var jump := 0.0
	var last := Vector3.INF
	var last_hands := Vector3.INF
	var held_prev := false
	var in_stop := ""
	var frames := 0
	while d.time < 420.0 and frames < 30000 and pv.playing:
		pv._process(dt)
		frames += 1
		var st: Dictionary = d.stoppage_now()
		var kind := str(st.get("kind", ""))
		if kind != in_stop:
			if ups.has(kind):
				ups[kind] += 1
			if bool(st.get("centre", false)):
				centres += 1
			in_stop = kind
		var job: Dictionary = oval.umpires[oval._ump_job] if oval._ump_job >= 0 else {}
		var c: Dictionary = job.get("clip", {})
		if oval._ump_ball and ups.has(kind) and int(held[kind]) < int(ups[kind]):
			held[kind] += 1
			if bool(st.get("centre", false)):
				centre_held += 1
		var now := oval.ball.global_position
		var hands := oval._umpire_hands(job) if not job.is_empty() else now
		var live := not pv._replaying()
		if live and oval._ump_ball and held_prev and not job.is_empty() \
				and not (str(c.get("kind", "")) == "bounce" and float(c["t"]) >= Oval3D.UMP_T_REL):
			# (Out of his hands at a bounce, it is thrown at the turf: that is no jump.) A jump is
			# the ball moving other than with his hands: taking it from the turf, it comes up to
			# them over a few frames.
			if oval._ump_pick < 0.0:
				gap = maxf(gap, hands.distance_to(now))
			jump = maxf(jump, (now - last).distance_to(hands - last_hands))
			if (now - last).distance_to(hands - last_hands) > 0.3: print("JUMPDBG t=%.2f k=%s kind=%s clip=%s pick=%.2f ph=%s" % [d.time, d._beat.get("k", -1), kind, str(c.get("kind", "")), oval._ump_pick, str((d._phases[d._pi] as Dictionary).get("t","")) if d._pi < d._phases.size() else ""])
		last = now
		last_hands = hands
		held_prev = oval._ump_ball and live
	_check(centres >= 2 and centre_held >= centres - 1,
			"At a centre throw-up the umpire has the ball in his hands until he throws it up (%d of %d)"
			% [centre_held, centres])
	_check(int(ups["throwup"]) >= 3 and int(held["throwup"]) * 10 >= int(ups["throwup"]) * 7,
			"At a ball-up a field umpire has the ball until he throws it up (%d of %d)" % [held["throwup"], ups["throwup"]])
	_check(int(ups["throwin"]) == 0 or int(held["throwin"]) >= 1,
			"At a throw-in the boundary umpire has the ball (%d of %d)" % [held["throwin"], ups["throwin"]])
	# (No player goes through an umpire: his body is a real one, Oval3DBodies, and the physics
	# engine that parts them does not run in this headless loop.)
	_check(gap < 0.02 and jump < 0.6,
			"A ball an umpire holds is between his palms (%.3f m) and never jumps from them (%.2f m in a frame)" % [gap, jump])
	pv.queue_free()


## A free kick is taken by the man it is paid to, with the ball in his hands,
## and every kick leaves from the kicker's boot. Seed 31 FRE v STK on main
## (2026-11-16): after the clanger (k52) the free (k53) to FRE_32 rolled loose
## through the whistle with nobody holding it, and the next kick (k54) flew
## with no man within 4 m of the ball and no kick touch at all.
func _test_free_taker_kicks() -> void:
	var res := MatchSim.new(Squad.new("FRE", GameDB.club_list("FRE"), true, "FRE"),
			Squad.new("STK", GameDB.club_list("STK"), false, "STK"), 31).run()
	res["home"] = "FRE"
	res["away"] = "STK"
	res["label"] = "Round 1"
	var evs: Array = res["events"]
	var d := MatchDirector.new()
	d.setup(res, evs)
	d.want_contacts = true
	var frees := 0
	var taken := 0
	var not_taken := []
	var far := []
	var kicks := 0
	var taker := -1
	var free_k := -1
	var restart_k := -1
	var kicked := false
	var held := false
	var last_k := -1
	var guard := 0
	# The man on the mark: where the free was paid, who stands it and where the kick goes.
	var mark_spot := Vector2.INF
	var mark_man := -1
	var mark_p := {}
	var over_mark := 0
	var off_mark := []
	while not d.idle() and guard < 200000:
		guard += 1
		d.advance(0.05)
		var k := int(d._beat.get("k", -1))
		if k != last_k:
			if restart_k >= 0 and not kicked:
				# Played on to himself (the next event is his own), he runs it
				# on with the ball in his hands and disposes of it a beat later.
				if d._actor_id(evs[restart_k]) == taker and held:
					taken += 1
				else:
					not_taken.append("k%d %s by %d: no kick off the taker %d's boot" % [restart_k,
							str(evs[restart_k].get("kind", "")), d._actor_id(evs[restart_k]), taker])
			restart_k = -1
			if str(d._beat.get("kind", "")) in ["free", "last_disposal", "out_on_full", "fifty"]:
				free_k = k
				taker = d._actor_id(evs[k])
				frees += 1
			elif free_k >= 0 and d._prev_real(k) == free_k:
				# The beat the free is taken in: its first kick is the taker's
				# (not a quarter's siren or a ball-up called before he kicks).
				var nkind := str(evs[k].get("kind", ""))
				restart_k = k if taker >= 0 and not nkind in ["quarter", "final", "ballup", "throwin"] else -1
				kicked = false
				held = false
				free_k = -1
				mark_spot = Vector2.INF
				for p: Dictionary in d._phases:
					if int(p.get("stand", -1)) >= 0 and str(p.get("how", "")) != "":
						mark_spot = p["mark"]
						mark_man = int(p["stand"])
						mark_p = p
			last_k = k
		if k == restart_k and str(d.ball["mode"]) == "held" and int(d.ball["holder"]) == taker:
			held = true
		for c in d.contacts:
			if c["kind"] != &"kick":
				continue
			kicks += 1
			var who := int(c["who"])
			# Where the ball left from: the flight's start, the frame it is kicked.
			var from: Vector2 = d.ball["from"] if str(d.ball["mode"]) == "flight" else d.ball["pos"]
			var gap: float = (d.tokens[who]["pos"] as Vector2).distance_to(from)
			if gap > 1.5:
				far.append("k%d: kicker %.1f m from the ball" % [k, gap])
			if who == taker and mark_spot.is_finite():
				# His free's kick: the man on the mark stands on it, and he kicks from behind it,
				# over him, toward where the kick is going.
				over_mark += 1
				var on: float = (d.tokens[mark_man]["pos"] as Vector2).distance_to(mark_spot)
				var behind := from.distance_to(mark_spot)
				# Over him: the mark lies on the line of the kick (within 15 degrees).
				var line := (mark_spot - from).normalized().dot(((mark_p["aim"] as Vector2) - from).normalized())
				if on > 1.5 or behind < 2.0 or line < cos(deg_to_rad(15.0)):
					off_mark.append("k%d: man on the mark %.1f m off it, kicked from %.1f m behind it, %.0f degrees off the line"
							% [k, on, behind, rad_to_deg(acos(clampf(line, -1.0, 1.0)))])
				mark_spot = Vector2.INF
			if k == restart_k and not kicked:
				kicked = true
				if who == taker:
					taken += 1
				else:
					not_taken.append("k%d: kicked by %d, the free was paid to %d" % [k, who, taker])
		d.contacts.clear()
	print("  frees: %d paid, %d taken off the taker's boot; %d kicks" % [frees, taken, kicks])
	_check(frees > 10 and taken > 10, "Seed 31 pays frees and their takers kick them (%d paid, %d taken)" % [frees, taken])
	_check(not_taken.is_empty(), "Every free's taker has the ball and kicks it himself (%d not: %s)" % [not_taken.size(), not_taken.slice(0, 5)])
	_check(far.is_empty(), "No kick leaves with its kicker more than 1.5 m from the ball (%d: %s)" % [far.size(), far.slice(0, 5)])
	print("  frees kicked over the man on the mark: %d" % over_mark)
	_check(over_mark >= 5 and off_mark.is_empty(),
			"A free is kicked over the man on the mark: he stands on it, the kicker goes back behind it (%d kicked, %d not: %s)"
			% [over_mark, off_mark.size(), off_mark.slice(0, 5)])


## The crowd fills to the match's attendance (MatchAttendance, fitted to real AFL crowds): a big
## fixture fills more than a small one, a Grand Final sells out, a crowd never passes the ground's
## capacity, the same match always draws the same crowd, and the stands fill the way a real ground
## does (cheer squads full, the lower rows before the upper). Looks only: the sim never reads it.
func _test_crowd_attendance() -> void:
	var big := MatchAttendance.crowd("MCG", "COL", "CAR", "night", "Round 3", 11)
	var small := MatchAttendance.crowd("MCG", "MEL", "GCS", "day", "Round 14", 11)
	_check(big > 60000 and small < 45000 and small > 10000,
			"A Collingwood-Carlton night at the MCG draws far more than Melbourne-Gold Coast by day (%d v %d)" % [big, small])
	var cap := MatchAttendance.capacity("MCG")
	_check(MatchAttendance.crowd("MCG", "GEE", "SYD", "day", "Grand Final", 5) >= int(cap * 0.95),
			"A Grand Final sells out the MCG")
	var over := 0
	var grounds := ["MCG", "Adelaide Oval", "SCG", "York Park", "Waverley Park", "Accor Stadium", "Summit Park"]
	for g: String in grounds:
		for k in range(60):
			var n := MatchAttendance.crowd(g, "COL", "CAR", "night", "Preliminary Final 1", k)
			over += 1 if n > MatchAttendance.capacity(g) or n <= 0 else 0
	_check(over == 0, "No crowd passes its ground's capacity, at grounds with and without real crowds (%d over)" % over)
	_check(MatchAttendance.crowd("Adelaide Oval", "ADE", "PAD", "night", "Round 8", 3)
			== MatchAttendance.crowd("Adelaide Oval", "ADE", "PAD", "night", "Round 8", 3)
			and MatchAttendance.crowd("Nowhere", "ADE", "PAD", "night", "Round 8", 3) == 0
			and MatchAttendance.fill("Nowhere", 0) < 0.0,
			"The same match always draws the same crowd; an unknown ground none")
	var sim_reads := 0
	for f: String in DirAccess.get_files_at("res://scripts/sim"):
		if f.ends_with(".gd") and FileAccess.get_file_as_string("res://scripts/sim/" + f).contains("MatchAttendance"):
			sim_reads += 1
	_check(sim_reads == 0, "The match sim never reads the crowd")
	# The stands: a synthetic ground of 40 rows round an oval, filled to 30%.
	var crowd := Oval3DCrowd.new()
	crowd.fill = 0.3
	var pos := []
	for r in range(40):
		for k in range(400):
			var th := TAU * k / 400.0
			pos.append(Vector3(cos(th) * (90.0 + r), 1.0 + r * 0.5, sin(th) * (75.0 + r)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var lay := crowd._layout(rng, pos, "")
	var taken: Array = crowd._taken(rng, pos, lay)
	var low := 0
	var high := 0
	var squad := 0
	var squad_n := 0
	for i in range(pos.size()):
		var p: Vector3 = pos[i]
		low += 1 if taken[i] and i < 400 * 10 else 0
		high += 1 if taken[i] and i >= 400 * 30 else 0
		if p.y <= float(lay["low"]) and absf(atan2(p.z, p.x)) < Oval3DCrowd.SQUAD_W:
			squad_n += 1
			squad += 1 if taken[i] else 0
	_check(absi(taken.count(true) - 4800) <= 1 and crowd.census["taken"] == taken.count(true),
			"The stands fill to the crowd's share exactly (%d of %d)" % [taken.count(true), pos.size()])
	_check(low > high * 3 and squad == squad_n and squad_n > 0,
			"A part-full ground fills its lower rows first (%d v %d) and its cheer squad's rows are full (%d of %d)" % [low, high, squad, squad_n])
	crowd.free()


## Holding the ball and dropping it are paid off a tackle (row 202, 2e, 2026-11-21): the man
## paid the free runs down the man caught (the director's chase), the tackle lands on him
## (a "tackle" contact, so the 3D tackle clips play), and the tackler then has the ball.
## Watched through the match view: at a free kick the field umpire who paid it runs in and
## stands off its mark until it is taken; a man coming off jogs to the gate and is gone, and
## the man coming on runs onto the ground from it (no new clips, the art freeze of 2026-11-21).
func _test_frees_and_subs(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(360, 640)
	pv.three_d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(pv)
	var at_stand := res.duplicate()
	at_stand["venue"] = "Alan Ray Oval"
	pv.setup(at_stand)
	var oval: Oval3D = pv._oval3d
	var d: MatchDirector = pv.director
	pv.set_speed(4.0)
	pv.play()
	var dt := 1.0 / 30.0
	var frees := 0
	var reached := 0
	var long_frees := 0       # frees held 3 director seconds or more: time to get there
	var long_reached := 0
	var cur := -1
	var best := INF
	var held := 0.0
	var seen := {}            # leaver figure -> [slot, director time it left, gap it ran on with, least gap since]
	var off := 0              # men who reached the gate and were gone
	var on := 0               # men coming on who were on their spot within 20 director seconds
	var subs := 0
	var frames := 0
	var rot := oval.rotation.y
	var replay := false
	while d.time < 1500.0 and frames < 30000 and pv.playing:
		var t0 := d.time
		pv._process(dt)
		frames += 1
		# The picture cut away this frame: a goal's replay ended, or the ends changed.
		var cut_now := oval.rotation.y != rot or (replay and not pv._replaying())
		rot = oval.rotation.y
		replay = pv._replaying()
		var fr: Dictionary = d.free_now()
		if not fr.is_empty() and int(fr["k"]) == cur:
			held += d.time - t0
		if fr.is_empty() or int(fr["k"]) != cur:
			if cur >= 0:
				reached += 1 if best < 1.0 else 0
				if held >= 3.0:
					long_frees += 1
					long_reached += 1 if best < 1.0 else 0
			cur = -1 if fr.is_empty() else int(fr["k"])
			frees += 0 if fr.is_empty() else 1
			best = INF
			held = 0.0
		if not fr.is_empty() and oval._ump_free >= 0:
			var un: Node3D = (oval.umpires[oval._ump_free] as Dictionary)["node"]
			best = minf(best, Vector2(un.position.x, un.position.z).distance_to(oval._free_spot(fr["at"])))
		for l in oval._leavers:
			var q: Dictionary = l["p"]
			if not seen.has(q["node"]) or (seen[q["node"]] as Array).is_empty():
				var i := int(l["slot"])
				seen[q["node"]] = [i, d.time, (oval.anim._gap[i] as Vector2).length(), INF]
				subs += 1
		for n in seen:
			var s: Array = seen[n]
			if s.is_empty():
				continue
			# His closest to his spot so far: once there, a later tackle's get-up may draw him off
			# it again before the man going off is gone.
			s[3] = minf(float(s[3]), (oval.anim._gap[int(s[0])] as Vector2).length())
			var gone := not (n as Node3D).visible
			if gone and not oval._leavers.any(func(l): return (l["p"] as Dictionary)["node"] == n):
				var np: Vector3 = (n as Node3D).position
				# (A cut away, the ends changing at a break, ends the interchange off screen.)
				off += 1 if Vector2(np.x, np.z).distance_to(oval._gate()) < 1.0 or cut_now else 0
				on += 1 if float(s[2]) > 10.0 and float(s[3]) < 1.0 else 0
				seen[n] = []
	# Men still on their way when the watch ends are not counted.
	subs -= seen.values().filter(func(v): return not (v as Array).is_empty()).size()
	pv.queue_free()
	print("  frees %d, umpire within 1 m of his spot at %d (held 3 s or more: %d of %d); subs %d, off %d, on %d" % [
			frees, reached, long_reached, long_frees, subs, off, on])
	_check(frees >= 5, "frees are paid in the first %d director seconds (%d)" % [int(d.time), frees])
	_check(long_frees > 0 and long_reached == long_frees,
			"a free held 3 s or more has its umpire standing off the mark (%d of %d)" % [long_reached, long_frees])
	_check(subs > 0, "a man comes off in the first %d director seconds" % int(d.time))
	_check(off == subs, "every man coming off jogs to the gate and is gone (%d of %d)" % [off, subs])
	_check(on == subs, "every man coming on runs on from the gate to his spot (%d of %d)" % [on, subs])


func _test_tackled_frees() -> void:
	var res := MatchSim.new(Squad.new("FRE", GameDB.club_list("FRE"), true, "FRE"),
			Squad.new("STK", GameDB.club_list("STK"), false, "STK"), 31).run()
	var evs: Array = res["events"]
	var d := MatchDirector.new()
	d.setup(res, evs)
	d.want_contacts = true
	var tackled := 0
	var right := 0
	var hit := 0
	var got := 0
	var last_k := -1
	var want := {}   # the tackled free being played: {k, who, victim}
	var guard := 0
	while not d.idle() and guard < 200000:
		guard += 1
		d.advance(0.05)
		var k := int(d._beat.get("k", -1))
		if k == last_k:
			for c in d.contacts:
				if not want.is_empty() and str(c["kind"]) == "tackle" and int(c["who"]) == int(want["who"]) \
						and int(c["other"]) == int(want["victim"]):
					hit += 1
			d.contacts.clear()
			continue
		if not want.is_empty():
			got += 1 if str(d.ball["mode"]) == "held" and int(d.ball["holder"]) == int(want["who"]) else 0
			want = {}
		last_k = k
		var ev: Dictionary = evs[k]
		if str(ev.get("kind", "")) != "free" or not str(ev.get("free_cause", "")) in ["holding_ball", "incorrect_disposal"]:
			continue
		var v := d._tackled_for(k)
		if v < 0:
			continue
		tackled += 1
		var ts := (d._phases as Array).map(func(q): return str((q as Dictionary).get("t", "")))
		right += 1 if ts.has("chase") and ts.has("down") and ts.find("down") < ts.find("emit") else 0
		want = {"k": k, "who": d._actor_id(ev), "victim": v}
		# The beat can start and land its tackle within one step.
		for c in d.contacts:
			if str(c["kind"]) == "tackle" and int(c["who"]) == int(want["who"]) and int(c["other"]) == v:
				hit += 1
		d.contacts.clear()
	_check(tackled >= 5 and right == tackled,
			"A holding-the-ball or dropped-ball free is run down and tackled before it is paid (%d of %d)" % [right, tackled])
	_check(hit == tackled, "Each tackled free lands its tackle on the man caught (%d of %d)" % [hit, tackled])
	_check(got >= tackled - 1, "...and the man paid it has the ball before play goes on (%d of %d)" % [got, tackled])


## The close cut on a tackle that stops play (Oval3DBroadcast.incident_cuts, chosen
## 2026-11-21): only with both men in one tackle clip, from a wing camera, and only on a
## tackle held to a ball-up or paid as a free; never on one that spills the ball free.
func _test_tackle_cuts(res: Dictionary) -> void:
	var pv := PitchView.new()
	pv.size = Vector2(360, 480)
	pv.three_d = true
	(Engine.get_main_loop() as SceneTree).root.add_child(pv)
	pv.setup(res)
	var tv: Oval3DBroadcast = pv._tv
	_check(tv.incident_cuts, "Tackles that stop play cut close (chosen 2026-11-21: B, close cut)")
	pv.set_speed(4.0)
	pv.play()
	var frames := 0
	var ok := 0
	var cut_ks := {}
	var wrong := []
	for i in range(9000):
		pv._process(1.0 / 60.0)
		if not pv.playing:
			break
		if tv._inc.is_empty() or tv.replaying or tv._close_who >= 0 or tv.shot != "main":
			continue
		frames += 1
		var k := int(tv._inc["k"])
		cut_ks[k] = true
		var ev: Dictionary = pv.director.events[k]
		var kind := str(ev.get("kind", ""))
		var nk: int = pv.director._next_real(k)
		var stops := kind == "free" or (kind == "tackle" and nk >= 0
				and str((pv.director.events[nk] as Dictionary).get("kind", "")) == "ballup")
		if stops and tv._paired(int(tv._inc["who"]), int(tv._inc["victim"])) \
				and is_equal_approx(pv._oval3d.camera.global_position.y, Oval3DBroadcast.EYE_UP):
			ok += 1
		elif wrong.size() < 3:
			wrong.append(k)
	_check(cut_ks.size() >= 2 and frames > 0 and ok == frames,
			"Tackles that stop play cut close from a wing camera, both men in the clip (%d tackles, %d of %d frames; wrong: %s)" % [cut_ks.size(), ok, frames, wrong])
	pv.free()


## In-match injuries (row 202 2e, MatchDirector.hurt): a hurt man with a replacement goes down after
## his last part in the play and before his interchange; from then no event released names him,
## the ball never comes to his token, he stays down for his time (at least until his trainers
## could reach him) and then only walks, at his pace, toward the interchange gate; his
## replacement takes the slot at the logged interchange; and the match plays out unchanged.
func _test_injury_staging() -> void:
	var seen := 0
	var with_sub := 0
	var named_after := 0
	var held := 0
	var early_walk := 0
	var wrong_way := 0
	var too_fast := 0
	var off_by_swap := 0
	var reached := 0
	for seed in range(1, 9):
		var res := _result(seed)
		var evs: Array = res["events"]
		var d := MatchDirector.new()
		d.setup(res, evs.duplicate())
		var out := []
		var watch := {}        # token id -> {pid, t0, down, prev}
		var guard := 0
		while not d.idle() and guard < 300000:
			guard += 1
			var t_was := d.time
			var rel := d.advance(1.0 / 30.0)
			out.append_array(rel)
			for id in d.hurt:
				if not watch.has(id):
					var r: Dictionary = d.hurt[id]
					watch[id] = {"pid": r["pid"], "t0": float(r["t0"]), "down": float(r["down"]),
							"prev": d.tokens[id]["pos"], "swapped": false, "eta": MatchDirector.trainers_eta(r["at"]) if MatchDirector.waits_for_trainers(str(r["kind"])) else 0.0}
					seen += 1
			for id in watch:
				var w: Dictionary = watch[id]
				if bool(w["swapped"]):
					continue
				for e in rel:
					if MatchDirector._names(e, str(w["pid"])):
						named_after += 1
				if not d.hurt.has(id):
					w["swapped"] = true
					with_sub += 1
					if str(d.tokens[id]["pid"]) == str(w["pid"]):
						off_by_swap += 1
					if (d.tokens[id]["pos"] as Vector2).distance_to(d.gate) < 1.0:
						reached += 1
					continue
				if int(d.ball.get("holder", -1)) == id and str(d.ball.get("mode", "")) == "held":
					held += 1
				var now: Vector2 = d.tokens[id]["pos"]
				var step := now.distance_to(w["prev"] as Vector2)
				# (His first PULL_UP seconds he is still pulling up from his run.)
				if step > 0.0001 and d.time - float(w["t0"]) > MatchDirector.PULL_UP + 0.05:
					if d.time - float(w["t0"]) < float(w["down"]) - 0.05:
						early_walk += 1
					if now.distance_to(d.gate) > (w["prev"] as Vector2).distance_to(d.gate):
						wrong_way += 1
					if step > MatchDirector.HURT_WALK_DEFAULT * (d.time - t_was) + 0.01:
						too_fast += 1
				w["prev"] = now
		_check(out.size() == evs.size(), "Injury staging: seed %d plays every event (%d/%d)" % [seed, out.size(), evs.size()])
		_check(float(watch.values().map(func(w): return float(w["down"]) - float(w["eta"])).min() if not watch.is_empty() else 1.0) > 0.0,
				"Injury staging: seed %d, every hurt man is down until his trainers could reach him" % seed)
	_check(seen >= 4, "Injury staging: hurt men seen over 8 matches (%d)" % seen)
	_check(with_sub == seen, "Injury staging: every hurt man is replaced at his interchange (%d of %d)" % [with_sub, seen])
	_check(named_after == 0, "Injury staging: no event names a man once he is down hurt (%d)" % named_after)
	_check(held == 0, "Injury staging: the ball never in a hurt man's hands (%d frames)" % held)
	_check(early_walk == 0, "Injury staging: nobody walks before his time down is up (%d frames)" % early_walk)
	_check(wrong_way == 0 and too_fast == 0, "Injury staging: a hurt man only walks toward the gate, at a walk (%d away, %d fast)" % [wrong_way, too_fast])
	_check(off_by_swap == 0, "Injury staging: the slot is his replacement's after the interchange (%d)" % off_by_swap)
	print("Injury staging: %d hurt men, %d at the gate by their interchange" % [seen, reached])
