extends RefCounted
## Run by tests/run_key_duels_tests.gd (suite "key_duels").
## Key forward v key defender (row 94, T8.Q6, director 2026-11-06): a key
## forward and his direct opponent meet
## more often (his marking contests up the ground are against his man, and
## sides look for him more inside 50), every contest the full-time line counts
## traces to the play, and the line's "N marks from M contests" is the log.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []
## The seeds and lists the matches are played on.
const SEEDS := [9401, 9402, 9403, 9404, 9405, 9406, 9407, 9408]
## Matches for the every-match checks (seeds 9401 on): the same eight
## matches every check reads, played once (director 2026-11-14: "shrink the
## tests"). "No key forward contests his own kick" is also tested on the rule
## itself (_key_lead), not only by scanning matches for it.
const MORE := 8
const PAIRS := [["COL", "CAR"], ["GEE", "SYD"], ["BRL", "MEL"], ["HAW", "WCE"],
		["FRE", "ADE"], ["STK", "ESS"], ["GWS", "NTH"], ["RIC", "WBD"]]


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run(tree: SceneTree) -> void:
	_tree = tree
	await _tree.process_frame
	GameDB.reload()
	_t("_test_key_target")
	_t("_test_more_contests")
	_t("_test_contests_trace_to_play")
	_t("_test_no_lead_at_own_kick")
	_t("_test_line_reads_the_log")
	_t("_test_defenders_by_trade")
	_t("_test_key_defender_takes_key_forward")
	_t("_test_rematch_and_refill_keep_defenders")
	_t("_test_bench_for_back_slot")
	_t("_test_duel_handed_on_at_interchange")
	_t("_test_oval_back_line_by_trade")
	_t("_test_loose_man_leaves_key_forward_covered")
	_t("_test_every_man_has_a_man")
	_t("_test_tag_swaps_onto_tagged")
	_t("_test_loose_mans_forward_free")
	_t("_test_resting_key_forward_swap")
	_t("_test_off_trade_sub_never_on_forward")
	_t("_test_pairs_match_the_oval")
	_t("_test_uneven_lines_and_every_call")
	_t("_test_loose_man_off_back_line_minds")
	print(Ran.line("Key duels", self))
	for f in failures:
		print("  FAIL: " + f)


## One match per seed: [sim, result], played once and shared (the checks
## only read it).
var _played := {}
func _play(i: int) -> Array:
	if not _played.has(i):
		_played[i] = _play_new(i)
	return _played[i]


func _play_new(i: int) -> Array:
	var p: Array = PAIRS[i % PAIRS.size()]
	var h := str(p[0])
	var a := str(p[1])
	var sim := MatchSim.new(Squad.new(h, GameDB.club_list(h), true, h),
			Squad.new(a, GameDB.club_list(a), false, a), 9401 + i)
	var r: Dictionary = sim.run()
	return [sim, r]


## Contests per key forward who had a direct opponent, over one match.
func _per_duel(sim: MatchSim, r: Dictionary) -> Array:
	var out := []
	for side in range(2):
		for fid in (sim.duels[side] as Dictionary):
			out.append(int(MatchNotes.duel_tally(r, str(fid))[0]))
	return out


func _mean(a: Array) -> float:
	var s := 0.0
	for x in a:
		s += float(x)
	return s / maxf(1.0, float(a.size()))


func _test_key_target() -> void:
	var m := MatchSim.new(Squad.new("COL", GameDB.club_list("COL"), true, "COL"),
			Squad.new("CAR", GameDB.club_list("CAR"), false, "CAR"), 1)
	_check(is_equal_approx(m.key_target(), Matchups.KEY_TARGET_DUELS),
			"A side looks for its key forwards on KEY_TARGET_DUELS of entries")


## Every match has duels, and general-play contests reach the duel log.
func _test_more_contests() -> void:
	var on := []
	var gp_on := 0
	for i in range(MORE):
		var b := _play(i)
		on.append_array(_per_duel(b[0], b[1]))
		for ev in (b[1] as Dictionary)["events"]:
			if (ev as Dictionary).get("general_play", false) and (ev as Dictionary).has("duel_contest"):
				gp_on += 1
	_check(on.size() >= 2 * MORE,
			"Every match has key forwards with direct opponents (%d)" % on.size())
	print("Key duels: contests per duel %.2f (%d matches)" % [_mean(on), MORE])
	_check(gp_on > 0, "General-play contests reach the duel log (%d)" % gp_on)


## Every logged mark is a mark the forward took, against the man the log names;
## every tagged general-play contest is in the log.
func _test_contests_trace_to_play() -> void:
	var fids := 0
	for i in range(SEEDS.size()):
		var g := _play(i)
		var r: Dictionary = g[1]
		var log: Dictionary = r["duels"]
		for fid in log:
			fids += 1
			var contests: Array = log[fid]["contests"]
			var logged_marks := 0
			var men := {}
			for c in contests:
				men[str(c[1])] = true
				if bool(c[2]):
					logged_marks += 1
			var mark_events := 0
			var tagged := 0
			var wrong_man := 0
			for ev in r["events"]:
				var e: Dictionary = ev
				if str(e.get("duel_contest", "")) != str(fid):
					continue
				tagged += 1
				var pid := str(e.get("player_id", ""))
				if str(e.get("kind", "")) == "mark" and pid == str(fid):
					mark_events += 1
					if e.has("against_id") and not men.has(str(e["against_id"])):
						wrong_man += 1
				elif not men.has(pid):
					# A contest he lost is his man's: an intercept mark or a spoil.
					wrong_man += 1
			_check(mark_events == logged_marks,
					"%s: %d marks logged, %d mark events tagged to him" % [fid, logged_marks, mark_events])
			_check(tagged <= contests.size() and wrong_man == 0,
					"%s: %d tagged contests within %d logged, %d against another man" % [fid, tagged, contests.size(), wrong_man])
	_check(fids >= SEEDS.size(), "Key forwards with logged contests: %d" % fids)


## A key forward never leads up at his own kick: no tagged general-play
## contest (his mark, his man's intercept or spoil) is on a ball he kicked
## himself (the last kick before it), over MORE matches.
func _test_no_lead_at_own_kick() -> void:
	var gp := 0
	var own := 0
	for i in range(MORE):
		var g := _play(i)
		var last_kicker := ""
		for ev in (g[1] as Dictionary)["events"]:
			var e: Dictionary = ev
			if str(e.get("kind", "")) == "kick":
				last_kicker = str(e.get("player_id", ""))
			elif e.get("general_play", false) and e.has("duel_contest"):
				gp += 1
				var fid := str(e["duel_contest"])
				if fid == last_kicker or fid == str(e.get("from_id", "-")):
					own += 1
	print("Key duels: %d of %d tagged general-play contests on his own kick" % [own, gp])
	_check(gp > 0 and own == 0,
			"No key forward contests his own kick: %d of %d tagged general-play contests" % [own, gp])
	# The rule itself: with a key forward kicking in his front half, the lead
	# never falls to him, though with someone else kicking it falls to him.
	var sim: MatchSim = _play(0)[0]
	var tries := 0
	var to_kicker := 0
	var led := 0
	for side in range(2):
		var fp := 30.0 if side == 0 else -30.0
		for fid in (sim.duels[1 - side] as Dictionary):
			var kicker := sim._on_ground(side, str(fid))
			if kicker.is_empty():
				continue
			for n in range(200):
				tries += 1
				var lead := sim._key_lead(side, fp, kicker)
				if not lead.is_empty() and str(lead["id"]) == str(fid):
					to_kicker += 1
				var other := sim._key_lead(side, fp, null)
				if not other.is_empty() and str(other["id"]) == str(fid):
					led += 1
	_check(tries > 0 and led > 0 and to_kicker == 0,
			"A key forward never leads up at his own kick (%d of %d tries), though he leads at others' (%d)" % [to_kicker, tries, led])


## The full-time line's numbers are the log's, and its verdict is the rule's.
func _test_line_reads_the_log() -> void:
	var lines := 0
	for i in range(SEEDS.size()):
		var g := _play(i)
		var r: Dictionary = g[1]
		var log: Dictionary = r["duels"]
		for fid in log:
			var n := 0
			var won := 0
			var men := {}
			for c in log[fid]["contests"]:
				n += 1
				won += 1 if bool(c[2]) else 0
				men[str(c[1])] = true
			if n < MatchNotes.MIN_DUELS or men.size() != 1:
				continue
			var theirs := int(log[fid]["side"]) != 0
			var line: String = MatchNotes._duel_line(r, str(fid), theirs, 0)
			var want := "%d marks from %d contests" % [won, n]
			_check(line.contains(want), "%s's line says '%s': %s" % [fid, want, line])
			var v := MatchNotes.duel_verdict(won, n)
			var reads := 1 if line.contains(" beat ") else (-1 if line.contains(" held ") else 0)
			_check(reads == v, "%s's line reads the verdict the rule gives (%d): %s" % [fid, v, line])
			lines += 1
	_check(lines >= SEEDS.size(), "Full-time duel lines checked: %d" % lines)


# ---------------------------------------------------------------------------
# Only a defender by trade minds a forward (director, 2026-11-07: "Somehow
# arki butler ended up playing on Taylor Walker. Shouldn't be possible").
# ---------------------------------------------------------------------------
func _player(list: Array, last: String) -> Dictionary:
	for p in list:
		if str(p.get("last", "")) == last:
			return p
	return {}


## Arki Butler, a 2026 draftee: a forward-midfielder, 182 cm.
func _butler() -> Dictionary:
	var b := _player(GameDB.draftees, "Butler")
	if b.is_empty():
		return {}
	b = b.duplicate(true)
	b["id"] = "BUTLER"
	b["num"] = 99
	return b


## A defender by trade, from his own positions: never the back slot he is
## standing in.
func _by_trade(p: Dictionary) -> bool:
	return not p.is_empty() and Ratings.positions(p).has("DEF")


func _pure_defender(club: String) -> Dictionary:
	for p in GameDB.club_list(club):
		if str(p["role"]) == "DEF" and Ratings.second_positions(p).is_empty():
			return p
	return {}


## A forward-midfielder and a ruck in back slots are not defenders; a real
## defender is, and only while he stands in the back line.
func _test_defenders_by_trade() -> void:
	var butler := _butler()
	var ruck := _player(GameDB.club_list("CAR"), "Pittonet")
	var back := _pure_defender("CAR")
	_check(not butler.is_empty() and not ruck.is_empty() and not back.is_empty(),
			"Arki Butler, Marc Pittonet and a Carlton defender are on record")
	if butler.is_empty() or ruck.is_empty() or back.is_empty():
		return
	var up := back.duplicate()
	up["id"] = "UP_THE_GROUND"
	var ground := [Ratings._for_slot(butler, "DEF"), Ratings._for_slot(ruck, "DEF"),
			Ratings._for_slot(back, "DEF"), Ratings._for_slot(up, "MID")]
	var ids := Matchups.defenders(ground).map(func(p): return str(p["id"]))
	_check(ids == [str(back["id"])],
			"Only the defender by trade in the back line can mind a forward: %s" % str(ids))
	_check(not Matchups.is_defender(Ratings._for_slot(ruck, "DEF")), "A ruck in a back slot is not a defender")
	_check(not Matchups.is_defender(Ratings._for_slot(butler, "DEF")),
			"A forward-midfielder in a back slot is not a defender")


## With a key defender on the ground, a tall key forward's default direct
## opponent is a key defender, never the ruck standing in a back slot.
func _test_key_defender_takes_key_forward() -> void:
	var ade := Squad.new("ADE", GameDB.club_list("ADE"), false, "ADE")
	var car := Squad.new("CAR", GameDB.club_list("CAR"), true, "CAR")
	var ruck := _player(GameDB.club_list("CAR"), "Pittonet")
	# The ruck takes a back slot from a defender who is not a key defender (under
	# the Wheelo ratings Carlton pick one, and he can come first in the line).
	for i in range(car.ground.size()):
		if str(car.ground[i]["role"]) == "DEF" \
				and PlayerProfile.player_type(car.ground[i]) != "Key defender":
			car.ground[i] = Ratings._for_slot(ruck, "DEF")
			break
	var keys := Matchups.defenders(car.ground).filter(
			func(p): return PlayerProfile.player_type(p) == "Key defender")
	_check(not keys.is_empty(), "Carlton have a key defender on the ground")
	var d := Matchups.defaults(ade.ground, car.ground)
	var kf := Matchups.key_forwards(ade.ground)
	_check(not kf.is_empty() and d.has(str(kf[0]["id"])), "Adelaide's first key forward has a direct opponent")
	if keys.is_empty() or kf.is_empty() or not d.has(str(kf[0]["id"])):
		return
	_check(str(d[str(kf[0]["id"])]) == str(keys[0]["id"]),
			"%s (%d cm) is picked up by a key defender, not %s" % [str(kf[0]["id"]),
			int(kf[0].get("height_cm", 0)), str(d[str(kf[0]["id"])])])
	for fid in d:
		_check(str(d[fid]) != str(ruck["id"]), "The ruck in a back slot gets no forward by default")


## The breaks' re-match and an injury's refill pick only defenders by trade:
## with the rest of the back line rucks and midfielders, a forward goes
## without a direct opponent rather than to one of them.
func _test_rematch_and_refill_keep_defenders() -> void:
	var sim := MatchSim.new(Squad.new("CAR", GameDB.club_list("CAR"), true, "CAR"),
			Squad.new("ADE", GameDB.club_list("ADE"), false, "ADE"), 4)
	var sq: Squad = sim.squads[0]
	var d: Dictionary = sim.duels[0]
	_check(not d.is_empty(), "Carlton start with direct opponents on Adelaide's key forwards")
	if d.is_empty():
		return
	var holding := {}
	for fid in d:
		holding[str(d[fid])] = true
	var on := {}
	for g in sq.ground:
		on[str(g["id"])] = true
	var spare := []
	for p in GameDB.club_list("CAR"):
		if not _by_trade(p) and not on.has(str(p["id"])):
			spare.append(p)
	# Rucks first: the tallest men a back line could be filled with.
	spare.sort_custom(func(a, b): return str(a["role"]) == "RUCK" and str(b["role"]) != "RUCK")
	var k := 0
	for i in range(sq.ground.size()):
		var g: Dictionary = sq.ground[i]
		if str(g["role"]) == "DEF" and not holding.has(str(g["id"])) and k < spare.size():
			sq.ground[i] = Ratings._for_slot(spare[k], "DEF")
			k += 1
	sim.interceptor[0] = ""
	for fid in d.keys():
		sim._rematch(0, str(fid), {})
	for fid in d:
		_check(_by_trade(sim._on_ground(0, str(d[fid]))),
				"After a re-match %s is minded by a defender by trade, not %s" % [fid, str(d[fid])])
	# A key defender goes off hurt and another ruck takes his place: no other
	# defender by trade is free, so his forward goes without one.
	var fid0 := str(d.keys()[0])
	var gone := str(d[fid0])
	for i in range(sq.ground.size()):
		if str(sq.ground[i]["id"]) == gone and k < spare.size():
			sq.ground[i] = Ratings._for_slot(spare[k], "DEF")
	sim._refill_duel(0, gone)
	_check(not d.has(fid0), "After an injury %s goes to nobody rather than to %s" % [fid0, str(d.get(fid0, ""))])


## A back slot waits for a defender: a tired one off the bench before a fresh
## midfielder; a defender too tired for that holds the routine change; and
## the man who last stood in a back slot is not a defender for it.
func _test_bench_for_back_slot() -> void:
	var sim := MatchSim.new(Squad.new("CAR", GameDB.club_list("CAR"), true, "CAR"),
			Squad.new("ADE", GameDB.club_list("ADE"), false, "ADE"), 4)
	var sq: Squad = sim.squads[0]
	var back := _pure_defender("CAR")
	var mid := {}
	for p in GameDB.club_list("CAR"):
		if mid.is_empty() and str(p["role"]) == "MID" and not _by_trade(p):
			mid = p
	sim._held = {}
	sq.bench = [mid, back]
	sim.energy[str(mid["id"])] = 100.0
	sim.energy[str(back["id"])] = 70.0
	_check(sim._bench_for(0, "DEF", 85.0, true) == 1,
			"A tired defender goes into the back line before a fresh midfielder")
	sim.energy[str(back["id"])] = 40.0
	_check(sim._bench_for(0, "DEF", 85.0, true) == -1,
			"A spent defender on the bench holds the back line's routine change")
	_check(sim._bench_for(0, "DEF", 0.0) == 1, "For a man off hurt, the defender still comes on first")
	sq.bench = [Ratings._for_slot(_butler(), "DEF"), back]
	sim.energy["BUTLER"] = 100.0
	sim.energy[str(back["id"])] = 90.0
	_check(sim._bench_for(0, "DEF", 85.0, true) == 1,
			"A forward-midfielder who last stood in a back pocket is not a defender for it")
	sq.bench = [mid]
	_check(sim._bench_for(0, "DEF", 85.0, true) == 0,
			"With no defender on the bench another line's player goes on")


## A defender going to the bench keeps his forward (he picks him up again
## when he comes back on): a forward-midfielder coming on in his place never
## takes the forward.
func _test_duel_handed_on_at_interchange() -> void:
	var sim := MatchSim.new(Squad.new("CAR", GameDB.club_list("CAR"), true, "CAR"),
			Squad.new("ADE", GameDB.club_list("ADE"), false, "ADE"), 4)
	var sq: Squad = sim.squads[0]
	var d: Dictionary = sim.duels[0]
	_check(not d.is_empty(), "Carlton start with a direct opponent on a key forward")
	if d.is_empty():
		return
	var fid := str(d.keys()[0])
	var dfn := str(d[fid])
	var gi := -1
	for i in range(sq.ground.size()):
		if str(sq.ground[i]["id"]) == dfn:
			gi = i
	sq.bench = [_butler()]
	sim.energy["BUTLER"] = 100.0
	sim._swap(0, gi, 0)
	var now := str(d.get(fid, ""))
	_check(now == dfn, "Arki Butler on for the key defender does not take his forward: %s" % now)
	_check(sim._duel_man(1, sim._on_ground(1, fid)).is_empty(),
			"While his defender rests, the forward has no direct opponent")


## The oval's direct opponents (MatchDirector) through every interchange of
## whole matches with Arki Butler on the list (the director's report came from
## West Coast v Adelaide, seed 4, with him on Taylor Walker): whoever minds a
## forward from the back line is a defender by trade, and so is every
## direct opponent the match itself recorded.
func _test_oval_back_line_by_trade() -> void:
	var subs := 0
	var minded := 0
	for c in [["WCE", 4], ["MEL", 2], ["CAR", 2]]:
		var club := str(c[0])
		var lst: Array = GameDB.club_list(club).duplicate(true)
		var b := _butler()
		b["club"] = club
		lst.append(b)
		var mine := Squad.new(club, lst, true, club)
		mine.assistant = true
		var theirs := Squad.new("ADE", GameDB.club_list("ADE"), false, "ADE")
		theirs.ai_plans = true
		var sim := MatchSim.new(mine, theirs, int(c[1]))
		var res: Dictionary = sim.run()
		var trade := {}
		for side_roster in res["roster"]:
			for p in side_roster:
				var rec = GameDB.player_by_id(str(p["id"]))
				var def := str(p.get("list_role", "")) == "DEF"
				if rec is Dictionary:
					def = def or Ratings.second_positions(rec).has("DEF")
				trade[str(p["id"])] = def
		for e in res.get("timeline", []):
			var duels: Dictionary = (e as Dictionary).get("duels", {})
			for fid in duels:
				_check(bool(trade.get(str(duels[fid]), false)),
						"%s v ADE seed %d: the match put %s, not a defender, on %s" % [club, int(c[1]), str(duels[fid]), fid])
		var md := MatchDirector.new()
		var evs: Array = res["events"]
		md.setup(res, evs)
		for k in range(evs.size()):
			md._apply_timeline(k)
			var ev: Dictionary = evs[k]
			if str(ev.get("kind", "")) != "sub":
				continue
			subs += 1
			md._sub(ev)
			for t in md.tokens:
				if str(t["role"]) != "FWD" or int(t["match"]) < 0:
					continue
				var o: Dictionary = md.tokens[int(t["match"])]
				if str(o["role"]) != "DEF" or bool(o.get("tagging", false)):
					continue
				minded += 1
				if not bool(trade.get(str(o["pid"]), false)):
					_check(false, "%s v ADE seed %d, event %d: %s (not a defender) minds %s" % [
							club, int(c[1]), k, str(o["name"]), str(t["name"])])
	_check(subs > 0 and minded > 0, "Interchanges replayed: %d; forwards minded checked: %d" % [subs, minded])


## The loose man a rival coach or your assistant picks is never the key
## defender a key forward needs: Carlton's best reader of the ball is
## Weitering, on Fogarty; sending him loose would leave Fogarty (193 cm) to
## Cowan (188). A key forward is on a key defender whenever one is not
## already on another key forward.
func _test_loose_man_leaves_key_forward_covered() -> void:
	var seen := 0
	for club in ["CAR", "GEE", "SYD", "ESS", "HAW", "STK"]:
		var mine := Squad.new(club, GameDB.club_list(club), true, club)
		mine.assistant = true
		var theirs := Squad.new("ADE", GameDB.club_list("ADE"), false, "ADE")
		theirs.ai_plans = true
		var sim := MatchSim.new(mine, theirs, 1)
		for side in range(2):
			var d: Dictionary = sim.duels[side]
			var kds := Matchups.defenders((sim.squads[side] as Squad).ground).filter(
					func(p): return PlayerProfile.player_type(p) == "Key defender")
			var on_key := 0
			for fid in d:
				if Matchups.is_key_forward(sim._on_ground(1 - side, str(fid))) 						and PlayerProfile.player_type(sim._on_ground(side, str(d[fid]))) == "Key defender":
					on_key += 1
			for fid in d:
				var f := sim._on_ground(1 - side, str(fid))
				if not Matchups.is_key_forward(f):
					continue
				seen += 1
				var dp := sim._on_ground(side, str(d[fid]))
				_check(PlayerProfile.player_type(dp) == "Key defender" or on_key >= kds.size(),
						"%s v ADE side %d: %s (%d cm) is on %s, %s, with key defender %s loose" % [club, side,
						str(fid), int(f.get("height_cm", 0)), str(d[fid]), PlayerProfile.player_type(dp),
						str(sim.interceptor[side])])
	_check(seen > 0, "Key forwards with a direct opponent checked: %d" % seen)


## Every man has a man (director, 2026-12-10): a sim for the five checks below.
func _man_sim(seed_n: int) -> MatchSim:
	return MatchSim.new(Squad.new("CAR", GameDB.club_list("CAR"), true, "CAR"),
			Squad.new("ADE", GameDB.club_list("ADE"), false, "ADE"), seed_n)


## Who minds whom on `side` is one to one, and every minder is on the ground.
func _one_to_one(sim: MatchSim, side: int, label: String) -> void:
	var g: Dictionary = sim._guard(side)
	var seen := {}
	for t in g:
		var m := str(g[t])
		_check(not seen.has(m), "%s: %s minds two men" % [label, m])
		seen[m] = true
		_check(not sim._on_ground(side, m).is_empty(), "%s: minder %s is not on the ground" % [label, m])
		_check(not sim._on_ground(1 - side, str(t)).is_empty(), "%s: %s is minded but not on the ground" % [label, t])


## All 18 have a direct opponent at the first bounce: ruck on ruck, every
## forward on a back by trade, one to one.
func _test_every_man_has_a_man() -> void:
	var sim := _man_sim(4)
	for side in range(2):
		sim.interceptor[side] = ""
		var g: Dictionary = sim._guard(side)
		var ag: Array = (sim.squads[1 - side] as Squad).ground
		_check(g.size() == ag.size(), "Side %d: %d of %d men have a man" % [side, g.size(), ag.size()])
		var lines: Dictionary = MatchSim._pair_lines(ag)
		var in_lines := 0
		for k in lines:
			in_lines += (lines[k] as Array).size()
		_check(in_lines == ag.size(), "Side %d: %d of %d men sit in a line that minds" % [1 - side, in_lines, ag.size()])
		_one_to_one(sim, side, "Side %d" % side)
		for t in ag:
			var m := sim._minder_of(side, t)
			if m.is_empty():
				continue
			if str(t.get("role", "")) == "RUCK":
				_check(str(m.get("role", "")) == "RUCK", "Side %d: the ruck %s is minded by %s, not a ruck" % [side, t["id"], m["id"]])
			if str(t.get("role", "")) == "FWD":
				_check(Matchups.is_defender(m), "Side %d: forward %s is minded by %s, not a back by trade" % [side, t["id"], m["id"]])


## The tag (his answer, 10 Dec: "Swap"): the tagger takes the man he tags and
## the tagged man's old minder takes the tagger's old man.
func _test_tag_swaps_onto_tagged() -> void:
	var sim := _man_sim(4)
	sim.interceptor[0] = ""
	var before: Dictionary = sim._guard(0).duplicate()
	var tg = sim.tagger_of(0)
	_check(tg != null, "Carlton have a tagger")
	if tg == null:
		return
	var tgid := str(tg["id"])
	var old_man := ""
	for t in before:
		if str(before[t]) == tgid:
			old_man = str(t)
	var target := ""
	for p in (sim.squads[1] as Squad).ground:
		if str(p.get("role", "")) == "MID" and str(p["id"]) != old_man and before.has(str(p["id"])):
			target = str(p["id"])
			break
	var target_minder := str(before.get(target, ""))
	sim.tactics[0]["tag_id"] = target
	sim.tactics[0]["tagger_id"] = tgid
	var after: Dictionary = sim._guard(0)
	_check(str(after.get(target, "")) == tgid, "The tagger %s minds %s: %s" % [tgid, target, str(after.get(target, ""))])
	_check(old_man == "" or str(after.get(old_man, "")) == target_minder,
			"The tagger's old man %s goes to %s: %s" % [old_man, target_minder, str(after.get(old_man, ""))])
	_one_to_one(sim, 0, "Tag")


## The loose man (his answer, 10 Dec: "loose man's forward free"): he minds
## nobody and his forward has no man.
func _test_loose_mans_forward_free() -> void:
	var sim := _man_sim(4)
	sim.interceptor[0] = ""
	var before: Dictionary = sim._guard(0).duplicate()
	var loose := ""
	var his := ""
	for t in before:
		var m := sim._on_ground(0, str(before[t]))
		if str(m.get("role", "")) == "DEF" and not (sim.duels[0] as Dictionary).values().has(str(m["id"])):
			loose = str(m["id"])
			his = str(t)
			break
	_check(loose != "", "Carlton have a back off the key forwards to send loose")
	if loose == "":
		return
	sim.interceptor[0] = loose
	var after: Dictionary = sim._guard(0)
	_check(not after.has(his), "The loose man's forward %s is free: %s" % [his, str(after.get(his, ""))])
	_check(not after.values().has(loose), "The loose man %s minds nobody" % loose)
	_check(after.size() == before.size() - 1, "Only his forward is free: %d of %d minded" % [after.size(), before.size()])


## A key forward on the bench (his answer, 10 Dec: "Swap onto other key
## forward"): his key defender picks up the other key forward.
func _test_resting_key_forward_swap() -> void:
	var sim := _man_sim(4)
	sim.interceptor[0] = ""
	var d: Dictionary = sim.duels[0]
	_check(d.size() >= 2, "Carlton have two key-forward match-ups (%d)" % d.size())
	if d.size() < 2:
		return
	var f1 := str(d.keys()[0])
	var f2 := str(d.keys()[1])
	var kd1 := str(d[f1])
	var sq: Squad = sim.squads[1]
	var gi := -1
	for i in range(sq.ground.size()):
		if str(sq.ground[i]["id"]) == f1:
			gi = i
	var bi := -1
	for i in range(sq.bench.size()):
		if str(sq.bench[i].get("role", "")) != "FWD":
			bi = i
			break
	_check(gi >= 0 and bi >= 0, "Adelaide can rest %s for a non-forward" % f1)
	if gi < 0 or bi < 0:
		return
	sim._swap(1, gi, bi)
	var g: Dictionary = sim._guard(0)
	_check(str(g.get(f2, "")) == kd1, "With %s resting, his key defender %s minds %s: %s" % [f1, kd1, f2, str(g.get(f2, ""))])
	_one_to_one(sim, 0, "Resting key forward")
	# The contests follow the swap: his marking contests and entries meet kd1.
	var f2p := sim._on_ground(1, f2)
	var dm: Dictionary = sim._duel_man(1, f2p)
	_check(str(dm.get("id", "")) == kd1, "%s's contests go against %s: %s" % [f2, kd1, str(dm.get("id", ""))])


## Whoever comes on takes the slot and its man; a man who isn't a back by
## trade never minds a forward (his answer, 10 Dec: "Replacement takes him if
## a back"; the Arki Butler ruling).
func _test_off_trade_sub_never_on_forward() -> void:
	var sim := _man_sim(4)
	sim.interceptor[0] = ""
	var sq: Squad = sim.squads[0]
	var gi := -1
	for i in range(sq.ground.size()):
		if str(sq.ground[i].get("role", "")) == "DEF" and not (sim.duels[0] as Dictionary).values().has(str(sq.ground[i]["id"])):
			gi = i
			break
	_check(gi >= 0, "Carlton have a back off the key forwards")
	if gi < 0:
		return
	sq.bench = [_butler()]
	sim.energy["BUTLER"] = 100.0
	sim._swap(0, gi, 0)
	var g: Dictionary = sim._guard(0)
	var minded := 0
	for t in (sim.squads[1] as Squad).ground:
		if str(t.get("role", "")) != "FWD":
			continue
		var m := str(g.get(str(t["id"]), ""))
		if m == "":
			continue
		minded += 1
		_check(m != "BUTLER", "Arki Butler, on for a back, minds forward %s" % t["id"])
		_check(Matchups.is_defender(sim._on_ground(0, m)), "Forward %s is minded by %s, not a back by trade" % [t["id"], m])
	_check(minded > 0, "Forwards minded after the interchange: %d" % minded)
	_one_to_one(sim, 0, "Interchange")


## The sim's pairs are the oval's (MatchDirector.OPPOSITE: full back on full
## forward, pocket on pocket, flank on flank, wing on wing, centre on centre)
## at the first bounce, and after a whole match the pairs are still one to
## one with every man minded but the loose man's forward and a forward no
## back by trade was spare for.
func _test_pairs_match_the_oval() -> void:
	var fresh := _man_sim(4)
	var start := [MatchSim.opponent_pairs((fresh.squads[0] as Squad).ground, (fresh.squads[1] as Squad).ground),
			MatchSim.opponent_pairs((fresh.squads[1] as Squad).ground, (fresh.squads[0] as Squad).ground)]
	var sim := _man_sim(4)
	var res: Dictionary = sim.run()
	var md := MatchDirector.new()
	md.setup(res, res["events"])
	var compared := 0
	for t in md.tokens:
		var mi := int(t.get("slot_match", -1))
		if mi < 0:
			continue
		var o: Dictionary = md.tokens[mi]
		var side := int(t["side"])
		compared += 1
		_check(str((start[side] as Dictionary).get(str(o["pid"]), "")) == str(t["pid"]),
				"The oval puts %s (%s) on %s (%s); the sim puts %s on him" % [t["pid"], t["slot"], o["pid"], o["slot"],
				str((start[side] as Dictionary).get(str(o["pid"]), ""))])
	_check(compared == 36, "Oval pairs compared: %d of 36" % compared)
	for side in range(2):
		_one_to_one(sim, side, "Full time, side %d" % side)
		var g: Dictionary = sim._guard(side)
		_check(g.size() >= 16, "Full time, side %d: %d of 18 minded" % [side, g.size()])


## Lines of different sizes (two wings against one, a second ruck) still pair
## one to one with all 18 minded; and every coach's call at once (a tag, a
## loose man, a key forward resting, a non-back on for a back) keeps it one to one.
func _test_uneven_lines_and_every_call() -> void:
	var sim := _man_sim(4)
	var dg: Array = (sim.squads[0] as Squad).ground.duplicate(true)
	var ag: Array = (sim.squads[1] as Squad).ground.duplicate(true)
	for p in ag:
		if str(p.get("role", "")) == "MID" and Roles.on_wing(p):
			p["line"] = ""
			break
	for p in dg:
		if str(p.get("role", "")) == "MID" and not Roles.on_wing(p):
			p["role"] = "RUCK"
			break
	var g := MatchSim.opponent_pairs(dg, ag)
	var minders := {}
	for t in g:
		minders[str(g[t])] = true
	_check(g.size() == 18 and minders.size() == 18, "Uneven lines: %d minded by %d men" % [g.size(), minders.size()])
	sim.interceptor[0] = ""
	var d: Dictionary = sim.duels[0]
	var tg = sim.tagger_of(0)
	if tg != null:
		for p in (sim.squads[1] as Squad).ground:
			if str(p.get("role", "")) == "MID":
				sim.tactics[0]["tag_id"] = str(p["id"])
				sim.tactics[0]["tagger_id"] = str(tg["id"])
				break
	var sq: Squad = sim.squads[0]
	var gi := -1
	for i in range(sq.ground.size()):
		var pid := str(sq.ground[i]["id"])
		if str(sq.ground[i].get("role", "")) == "DEF" and not d.values().has(pid) and gi < 0:
			gi = i
		elif str(sq.ground[i].get("role", "")) == "DEF" and not d.values().has(pid) and sim.interceptor[0] == "":
			sim.interceptor[0] = pid
	if gi >= 0:
		sq.bench = [_butler()]
		sim.energy["BUTLER"] = 100.0
		sim._swap(0, gi, 0)
	var asq: Squad = sim.squads[1]
	if not d.is_empty():
		for i in range(asq.ground.size()):
			if str(asq.ground[i]["id"]) == str(d.keys()[0]) and not asq.bench.is_empty():
				sim._swap(1, i, 0)
				break
	_one_to_one(sim, 0, "Every call at once")
	var g2: Dictionary = sim._guard(0)
	_check(g2.size() >= 15, "Every call at once: %d of 18 minded" % g2.size())
	_check(not g2.values().has(str(sim.interceptor[0])), "The loose man minds nobody")


## A loose man who is no longer a back on the ground stops roaming
## (_roaming_interceptor), so he minds his man again.
func _test_loose_man_off_back_line_minds() -> void:
	var sim := _man_sim(4)
	var sq: Squad = sim.squads[0]
	var loose := {}
	for p in sq.ground:
		if str(p.get("role", "")) == "DEF" and not (sim.duels[0] as Dictionary).values().has(str(p["id"])):
			loose = p
			break
	if loose.is_empty():
		_check(false, "Carlton have a spare back")
		return
	sim.interceptor[0] = str(loose["id"])
	_check(not sim._guard(0).values().has(str(loose["id"])), "A roaming loose man minds nobody")
	loose["role"] = "MID"
	sim._guard_sig[0] = ""
	_check(sim._guard(0).values().has(str(loose["id"])), "Moved into the midfield he minds a man again")
	_one_to_one(sim, 0, "Loose man off the back line")
