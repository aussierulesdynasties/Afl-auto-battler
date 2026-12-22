extends SceneTree
## How often each man with a DNA does its thing, with his DNA's pull and without it, in the same
## moments (DIR-2026-12-22-DNA-PULL: "12 for 10, measured"). Each pull in dna.json rules pulls is
## set so that, over 400 centre ball-ups, a holder does his DNA's thing 12 times for every 10 the
## same man would without the pull (holder_tries, non_holder_tries: the check). At each moment a
## man thinks, his mind thinks twice on the same picture: once with every pull at 1 (no DNA pull),
## then, all of it put back as it was (his mind, the dice), for real. Only the real choice plays.
## Run it again whenever the brain changes, and set each pull from what it prints.
##
##   godot --headless --path . --script tools/brain/dna_pulls.gd -- COL BRL MCG 42000 400
##
## Clubs, ground, the first ball-up's seed and how many. DNA_PULLS="Playmaker/runs on=1.1;..."
## tries pulls without changing dna.json. Prints one line a DNA thing: the moments he could do it,
## how often he does it with the pull and without, and with / without (the target 1.2). An
## Interceptor's is making up his mind to leave his man for a kick he reads: a side reads the kick
## once for all of its men, so it is counted as each read is worked out, whoever thinks then, and not
## for the man already off for it, who only goes on.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size() < 5:
		push_error("dna_pulls: give HOME AWAY GROUND SEED COUNT")
		quit(1)
		return
	var gdb = root.get_node("GameDB")
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	var squad = load("res://scripts/sim/Squad.gd")
	var fv = load("res://scripts/ui/FormationView.gd")
	var d = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
	var bp = load("res://scripts/sim/brain/BrainPlayer.gd")
	var bw = load("res://scripts/sim/brain/BrainWorld.gd")
	var ground_name := args[2]
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(ground_name, d)
	var sides: Array = []
	for n in 2:
		var code := args[n]
		var sq = squad.new(gdb.club_name(code), gdb.club_list(code), n == 0, code)
		sides.append(fv.assign(sq.ground, sq.bench).map(func(e):
			var c: Dictionary = (e as Dictionary).duplicate()
			c["player"] = (c["player"] as Dictionary).duplicate(true)
			return c))

	var tries := {}
	for part in OS.get_environment("DNA_PULLS").split(";", false):
		tries[part.get_slice("=", 0).strip_edges()] = float(part.get_slice("=", 1))
	var tally := {}
	var edges := {}
	for part in OS.get_environment("DNA_EDGES").split(";", false):
		edges[part.get_slice("=", 0)] = Array(part.get_slice("=", 1).split(",")).map(func(x): return float(x))
	for k in int(args[4]):
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var table = ms[0].dna_table()
		for th in tries:
			if not table.pulls.has(th):
				push_error("dna_pulls: no DNA thing %s" % th)
				quit(1)
				return
			table.pulls[th] = tries[th]
		var twins: Array = []
		for m in ms:
			twins.append(Twin.new(m, tally, edges))
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + k, twins, null, true)
		var st := 0
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
		if not w.ok():
			push_error("dna_pulls: ball-up %d failed: %s" % [int(args[3]) + k, str(w.problems)])
	var keys := tally.keys()
	keys.sort()
	for key in keys:
		var e: Dictionary = tally[key]
		var ratio := float(e["real"]) / float(e["cf"]) if int(e["cf"]) > 0 else INF
		print("PULL %s: moments %d, with the pull %d, without %d, changed %d, %.2f for 1" % [key, int(e["moments"]), int(e["real"]), int(e["cf"]), int(e["changed"]), ratio])
	quit(0)


class Twin extends RefCounted:
	const DNAS := ["Playmaker", "Contested Bull", "Mobile Ruck", "Two Way Runner"]
	var inner
	var tally: Dictionary
	var edges: Dictionary
	func _init(mind, into: Dictionary, at: Dictionary) -> void:
		inner = mind
		tally = into
		edges = at
	func dna_table():
		return inner.dna_table()
	func think(k: int, view, ground, dice) -> Dictionary:
		var table = inner._dna
		if table == null:
			return inner.think(k, view, ground, dice)
		var saved := _save()
		var dstate = dice.state
		var copy = view.get_script().new(view.t, view.steps, view.roster, view._pos.duplicate(), view._vel.duplicate(),
				view.ball_pos, view.ball_vel, view.ball_mode, view.ball_holder, view.news)
		for what in ["ball_bounced", "ball_out_t", "ball_meant_for", "ball_astray", "ball_let_go_by", "ball_ran",
				"ball_back_t"]:
			copy.set(what, view.get(what))
		var pulls: Dictionary = table.pulls
		var off := {}
		for th in pulls:
			off[th] = 1.0
		var before = _tap()
		var known := _read()
		table.pulls = off
		var cf: Dictionary = inner.think(k, copy, ground, dice).duplicate(true)
		var cf_tap = _tap()
		var cf_read := _read()
		_restore(saved)
		dice.state = dstate
		var tried := {}
		var more_taps := {}
		var more_reads := {}
		for th in edges:
			var dna: String = str(th).get_slice("/", 0)
			var kind: String = str(th).get_slice("/", 1)
			var taps: bool = th == "Playmaker/gets the tap"
			var reads: bool = th == "Interceptor/reads the pass"
			if taps or reads:
				if taps and not (cf_tap is Array and not (before is Array and before == cf_tap)):
					continue
				if reads and not (known.get("t") != view.t and cf_read.get("t") == view.t):
					continue
				for v in edges[th]:
					var on2: Dictionary = pulls.duplicate()
					on2[th] = v
					table.pulls = on2
					var c3 = view.get_script().new(view.t, view.steps, view.roster, view._pos.duplicate(), view._vel.duplicate(),
							view.ball_pos, view.ball_vel, view.ball_mode, view.ball_holder, view.news)
					for what in ["ball_bounced", "ball_out_t", "ball_meant_for", "ball_astray", "ball_let_go_by", "ball_ran", "ball_back_t"]:
						c3.set(what, view.get(what))
					inner.think(k, c3, ground, dice)
					if taps:
						more_taps["%s@%.4f" % [th, v]] = _tap()
					else:
						more_reads["%s@%.4f" % [th, v]] = _read()
					_restore(saved)
					dice.state = dstate
				continue
			if not table.holds(inner._id, dna) or (view.ball_mode == 4) != (not kind in ["goes in", "blocks"]):
				continue
			if (dna == "Playmaker" or kind == "feeds his playmaker") and not _picks(k, view):
				continue
			for v in edges[th]:
				var on: Dictionary = pulls.duplicate()
				on[th] = v
				table.pulls = on
				var c2 = view.get_script().new(view.t, view.steps, view.roster, view._pos.duplicate(), view._vel.duplicate(),
						view.ball_pos, view.ball_vel, view.ball_mode, view.ball_holder, view.news)
				for what in ["ball_bounced", "ball_out_t", "ball_meant_for", "ball_astray", "ball_let_go_by", "ball_ran", "ball_back_t"]:
					c2.set(what, view.get(what))
				tried["%s@%.4f" % [th, v]] = str(th) in _things(k, view, inner.think(k, c2, ground, dice).duplicate(true))
				_restore(saved)
				dice.state = dstate
		table.pulls = pulls
		var real: Dictionary = inner.think(k, view, ground, dice)
		for key in tried:
			var th2: String = str(key).get_slice("@", 0)
			_add(key, tried[key], th2 in _things(k, view, cf))
		_count(k, view, real, cf)
		var real_tap = _tap()
		if real_tap is Array and not (before is Array and before == real_tap):
			_count_tap(view, int(real_tap[1]), int(cf_tap[1]) if cf_tap is Array else -1)
			for key in more_taps:
				if more_taps[key] is Array and cf_tap is Array:
					_count_tap(view, int(more_taps[key][1]), int(cf_tap[1]), key)
		var read := _read()
		if known.get("t") != view.t and read.get("t") == view.t and cf_read.get("t") == view.t:
			_count_read(view, int(read["who"]), int(cf_read["who"]), int(known["who"]) if known.get("k") == read["k"] else -1)
			for key in more_reads:
				_count_read(view, int(more_reads[key]["who"]), int(cf_read["who"]), int(known["who"]) if known.get("k") == read["k"] else -1, key)
		return real
	# The kick a side reads the other to be after, as last worked out (BrainPlayer._read).
	func _read() -> Dictionary:
		return (inner._shared["read"] as Dictionary).duplicate()
	# A read worked out this think: each Interceptor of the side free to leave his man, and not
	# already off for it.
	func _count_read(view, real_who: int, cf_who: int, was: int, as_ := "Interceptor/reads the pass") -> void:
		for i in view.roster.size():
			if int(view.roster[i]["side"]) != inner._side or i == was or i == int(inner._goers(view)[0]) or i == int(inner._goers(view)[4]) or inner._bound(view, i) \
					or not inner._dna.holds(str(view.roster[i]["id"]), "Interceptor"):
				continue
			_add(as_, real_who == i, cf_who == i)
	# This side's tap as its ruck has made up his mind, [the throw's time, the mid], or null.
	func _tap():
		var taps = inner._shared.get("tap", {})
		var t = (taps as Dictionary).get(inner._side) if taps is Dictionary else null
		return (t as Array).duplicate() if t is Array else null
	# A tap made up this think: counted when one of the side's mids is a Playmaker.
	func _count_tap(view, real_to: int, cf_to: int, as_ := "Playmaker/gets the tap") -> void:
		var table = inner._dna
		var pm := func(m: int) -> bool: return m >= 0 and table.holds(str(view.roster[m]["id"]), "Playmaker")
		var any := false
		for m in inner._winners:
			any = any or pm.call(m)
		if not any:
			return
		_add(as_, pm.call(real_to), pm.call(cf_to))
	func _add(key: String, real: bool, cf: bool) -> void:
		if not tally.has(key):
			tally[key] = {"moments": 0, "real": 0, "cf": 0, "changed": 0}
		var e: Dictionary = tally[key]
		e["moments"] += 1
		e["real"] += 1 if real else 0
		e["cf"] += 1 if cf else 0
		e["changed"] += 1 if real != cf else 0
	func _save() -> Dictionary:
		var out := {}
		for p in inner.get_property_list():
			if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
				continue
			var n: String = p["name"]
			var v = inner.get(n)
			if v is Object:
				continue
			if v is Dictionary or v is Array:
				out[n] = {"ref": v, "copy": v.duplicate(true)}
			elif typeof(v) >= TYPE_PACKED_BYTE_ARRAY:
				out[n] = {"val": v.duplicate()}
			else:
				out[n] = {"val": v}
		return out
	func _restore(saved: Dictionary) -> void:
		for n in saved:
			var e: Dictionary = saved[n]
			if e.has("val"):
				var v = e["val"]
				inner.set(n, v.duplicate() if typeof(v) >= TYPE_PACKED_BYTE_ARRAY else v)
				continue
			var ref = e["ref"]
			if ref is Dictionary:
				ref.clear()
				ref.merge((e["copy"] as Dictionary).duplicate(true))
			else:
				ref.assign((e["copy"] as Array).duplicate(true))
			inner.set(n, ref)
	# True when he has it and has a choice to make: not with it out of his hands in a running bounce.
	func _picks(k: int, view) -> bool:
		return view.ball_mode == 4 and view.ball_holder == k and view.ball_back_t < 0.0
	func _things(k: int, view, out: Dictionary) -> Array:
		var got: Array = []
		var why := str(out.get("why", ""))
		if _picks(k, view) and out.has("ball"):
			var ball := str(out["ball"])
			var here: Vector2 = view.pos_of(k)
			var goal: Vector2 = inner._attack
			var to := int(out.get("to", -1))
			var moving: bool = view.vel_of(k) != Vector2.ZERO
			if ball == "run":
				got.append("Playmaker/runs on")
			elif to >= 0 and moving:
				var at: Vector2 = view.pos_of(to) if ball == "handball" else out.get("at", view.pos_of(to))
				if at.distance_to(goal) < here.distance_to(goal):
					got.append("Playmaker/forward on the move")
			if ball == "handball" and (inner._feeds as Array).has(to):
				got.append("Contested Bull/feeds his playmaker")
		elif why == "a team-mate is nearer it: going in too is worth most":
			got.append("Contested Bull/goes in")
			got.append("Mobile Ruck/goes in")
		elif why == "a team-mate goes for it: putting his body in the way for him is worth most":
			got.append("Two Way Runner/blocks")
		elif why == "their ball: backing up the tackle is worth more than minding his man":
			got.append("Two Way Runner/backs up")
		return got
	func _count(k: int, view, real: Dictionary, cf: Dictionary) -> void:
		var a := _things(k, view, real)
		var b := _things(k, view, cf)
		var holder := _picks(k, view)
		var whys := ["a team-mate is nearer it: going in too is worth most", "a team-mate goes for it: putting his body in the way for him is worth most",
				"a team-mate goes for it: being the option for the handball is worth most"]
		for dna in DNAS:
			if not inner._dna.holds(inner._id, dna):
				continue
			var kinds: Array = {"Playmaker": ["runs on", "forward on the move"], "Contested Bull": ["feeds his playmaker", "goes in"],
					"Mobile Ruck": ["goes in"], "Two Way Runner": ["blocks", "backs up"]}[dna]
			for kind in kinds:
				var key := "%s/%s" % [dna, kind]
				var mine := key in a or key in b
				var asked := false
				if kind in ["runs on", "forward on the move", "feeds his playmaker"]:
					asked = holder
				elif kind in ["goes in", "blocks"]:
					asked = str(real.get("why", "")) in whys or str(cf.get("why", "")) in whys
				else:
					asked = str(real.get("why", "")).begins_with("their ball: backing up") or str(cf.get("why", "")).begins_with("their ball: backing up") \
							or (str(real.get("why", "")) in ["their ball: he minds his man", "their ball: he reads the kick and plays off his man to cut it off"] \
							and view.ball_mode == 4)
				if not asked and not mine:
					continue
				_add(key, key in a, key in b)
