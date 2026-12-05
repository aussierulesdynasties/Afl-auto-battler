extends SceneTree
## Scratch (never commit): film passage one of the brains engine (GEE v HAW, seed 16) on the 3D
## oval at real pace: one second of film is one second of the engine's football. The camera is
## worked out from the logged positions: every frame it must hold the ball, the man who last had
## it and the man who has it next; the heading with the fewest men standing between the lens and
## those two (and no eye outside the fence) wins, then the closest.
##   godot --path . --script film_brains.gd -- OUTDIR [plan]
const W := 1920
const H := 1080
const DT := 1.0 / 24.0
const SEED := 16
const HOME := "GEE"
const AWAY := "HAW"
var BD
var OV
var E
var _db
var _cap: Label
var _eye_mid := Vector3.INF
var _eye_dir := Vector3.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _director():
	var d = BD.new()
	var seed := SEED
	if OS.get_environment("FILM_SEED") != "":
		seed = int(OS.get_environment("FILM_SEED"))
	d.setup_brains([E.line_up(_db.club_list(HOME)), E.line_up(_db.club_list(AWAY))], seed)
	return d


func _run() -> void:
	await process_frame
	_db = root.get_node("GameDB")
	_db.reload()
	BD = load("res://scripts/ui/match/BrainsDirector.gd")
	OV = load("res://scripts/ui/match/Oval3D.gd")
	E = load("res://scripts/sim/brains/BrainsEngine.gd")
	OS.low_processor_usage_mode = false
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(W, H)
	DisplayServer.window_set_size(Vector2i(W, H))
	var args := OS.get_cmdline_user_args()
	var out := str(args[0])
	var plan_only := args.size() > 1 and str(args[1]) == "plan"

	# Pass A: the director and the oval, no pictures: where every man is drawn on every frame.
	var d = _director()
	for ev in d.events:
		print("PEVENT %5.1f %-12s %d -> %d %s" % [ev["t"], ev["kind"], int(ev["id"]), int(ev["other"]), ev["how"]])
	var ov0 = OV.new()
	root.add_child(ov0)
	ov0.build(d, HOME, AWAY)
	if OS.get_environment("FORCE_PAIR") != "":
		for k in ov0.anim._pairs.keys():
			if k != OS.get_environment("FORCE_PAIR"):
				ov0.anim._pairs.erase(k)
	var win := []      # [et, drawn[36], ball pos, ball mode, ball h, token pos[36]]
	var rk: Dictionary = ov0.anim._moments.get("ruck_jump_01", {})
	print("RUCK moment on the figure: ", rk)
	var hit := {}
	for ev in d.events:
		if str(ev["kind"]) == "hitout":
			hit = ev
			break
	var best := [INF, 0.0, 0.0, "", ""]
	while not d.idle() and win.size() < 4000:
		d.advance(DT)
		ov0.sync(DT)
		if not hit.is_empty() and d.et < float(hit["t"]) + 0.05 and ov0._ump_job >= 0:
			var uu: Dictionary = ov0.umpires[ov0._ump_job]
			var cc: Dictionary = uu.get("clip", {})
			var pr: Array = ov0._umpire_palm_r(uu)
			print("UMP et %.3f clip %s t %.3f held %s ball %s palmR %s eng mode %s h %.2f" % [d.et, str(cc.get("kind", "-")), float(cc.get("t", -1.0)), str(ov0._ump_ball), str(ov0.ball.global_position.snapped(Vector3.ONE * 0.01)), str((pr[0] as Vector3).snapped(Vector3.ONE * 0.01)), str(d.ball["mode"]), float(d.ball.get("h", 0.0))])
		if not hit.is_empty() and absf(d.et - float(hit["t"])) < 0.6:
			var w := int(hit["id"])
			var pw: Dictionary = ov0.anim.players[w]
			var palm: Vector3 = (pw["node"] as Node3D).transform * (ov0.anim._palms(pw)[1] as Vector3)
			var bp: Vector2 = d.ball["pos"]
			var b3 := Vector3(bp.x, float(d.ball.get("h", 0.0)), bp.y)
			var gap := palm.distance_to(b3)
			var ow: Dictionary = ov0.anim._once[w]
			var mvs := ""
			for k in range(d.tokens.size()):
				var mv: Dictionary = d.tokens[k].get("move", {})
				if not mv.is_empty():
					mvs += " man%d %s c %.2f" % [k, str(mv["name"]), float(mv["c"])]
			print("TAPF et %.3f hit %.2f mode %s ball %s palm %s gap %.2f moves%s" % [d.et, float(hit["t"]), str(d.ball["mode"]), str(b3.snapped(Vector3.ONE * 0.01)), str(palm.snapped(Vector3.ONE * 0.01)), gap, mvs])
			if gap < float(best[0]):
				var hips := []
				for r in range(d.tokens.size()):
					if str((ov0.anim._once[r] as Dictionary).get("kind", "")) == "ruck":
						var hw: Transform3D = ov0.anim._hips_world(ov0.anim.players[r])
						hips.append("%s hips %s feet-up %.2f" % [str(d.tokens[r].get("surname", "")), str(Vector2(hw.origin.x, hw.origin.z).snapped(Vector2.ONE * 0.01)), hw.origin.y])
				best = [gap, d.et, b3.y, str(palm.snapped(Vector3.ONE * 0.01)), str(hips)]
		if d.et > 38.6 and d.et < 40.4:
			var t2: Dictionary = ov0.anim._in[12]
			print("TC et %.2f in %s c %.3f cs %.3f up %.3f len %.3f gap %s onfeet %s ins %s" % [d.et, str(not t2.is_empty()), float(t2.get("c", -1)), float(t2.get("cs", -1)), float(t2.get("up", -1)), float(t2.get("len", -1)), str((ov0.anim._gap[12] as Vector2).snapped(Vector2.ONE*0.01)), str(d._on_feet(12)), str(ov0.anim._count_in(t2) if not t2.is_empty() else 0)])
		if d.et > 99.0 and d.et < 37.6:
			var tk: Dictionary = ov0.anim._in[26]
			if not tk.is_empty():
				print("TK et %.2f %s c %.3f cs %.3f adj %s K %s V %s" % [d.et, str(tk["name"]), float(tk["c"]), float(tk["cs"]), str((tk["adj"] as Transform3D).origin.snapped(Vector3.ONE*0.01)), str(ov0.anim._drawn(26).snapped(Vector2.ONE*0.01)), str(ov0.anim._drawn(14).snapped(Vector2.ONE*0.01))])
		if OS.get_environment("TRACE_PAIR") != "" and d.et > 9.3 and d.et < 13.6:
			var pr3: Dictionary = ov0.anim._in[29]
			var pv3: Dictionary = ov0.anim._in[17]
			var yaw3 := 0.0
			var c3 := -1.0
			if not pr3.is_empty():
				yaw3 = rad_to_deg((pr3["adj"] as Transform3D).basis.get_euler().y)
				c3 = float(pr3["c"])
			elif not pv3.is_empty():
				yaw3 = rad_to_deg((pv3["adj"] as Transform3D).basis.get_euler().y)
				c3 = float(pv3["c"])
			print("TP et %.2f c %.3f in29 %s in17 %s yaw %.1f K %s V %s tK %s tV %s feet %s %s" % [d.et, c3, str(not pr3.is_empty()), str(not pv3.is_empty()), yaw3, str(ov0.anim._drawn(29).snapped(Vector2.ONE*0.01)), str(ov0.anim._drawn(17).snapped(Vector2.ONE*0.01)), str((d.tokens[29]["pos"] as Vector2).snapped(Vector2.ONE*0.01)), str((d.tokens[17]["pos"] as Vector2).snapped(Vector2.ONE*0.01)), str(d._on_feet(29)), str(d._on_feet(17))])
		if OS.get_environment("TRACE_PAIR") != "" and d.et >= 13.6:
			quit(0)
			return
		var dr := []
		var tp := []
		for i in range(d.tokens.size()):
			dr.append(ov0.anim._drawn(i))
			tp.append(d.tokens[i]["pos"])
		var ep := []
		var ff: float = d.et / 0.1
		var fi: int = clampi(int(floor(ff)), 0, d.frames.size() - 1)
		var fj: int = mini(fi + 1, d.frames.size() - 1)
		for i in range(d.tokens.size()):
			ep.append((d.frames[fi]["pos"][i] as Vector2).lerp(d.frames[fj]["pos"][i], clampf(ff - fi, 0.0, 1.0)))
		win.append([d.et, dr, d.ball["pos"], str(d.ball["mode"]), float(d.ball.get("h", 0.0)), tp, ep])
	for tr in ov0.anim.tackles:
		print("TAKE ", str(tr))
	ov0.queue_free()
	var cons: Array = d.engine.contacts
	for c in cons:
		if float(c["t"]) > 36.5 and float(c["t"]) < 39.5:
			print("CON ", str(c))
	var ruck := []
	for p in d.engine.players:
		if str(p["line"]) == "RUCK":
			ruck.append(int(p["id"]))
	# Each frame's two men: the last to touch it and the next (the ruckmen before the first tap).
	var subj := []
	for f in win:
		var et: float = f[0]
		var last := -1
		var nxt := -1
		for c in cons:
			var who := int(c["who"])
			if who < 0:
				continue
			if float(c["t"]) <= et:
				last = who
			else:
				nxt = who
				break
		var s := []
		if last < 0:
			s = ruck.duplicate()
		else:
			s.append(last)
			if nxt >= 0 and nxt != last:
				s.append(nxt)
		subj.append(s)

	# Speeds from where the men are drawn: every man moving faster than 2 m/s, over 0.25 s.
	var lag := int(0.25 / DT)
	var runs := []
	var carry := []
	for i in range(lag, win.size()):
		for m in range((win[i][1] as Array).size()):
			var v := ((win[i][1][m] as Vector2) - (win[i - lag][1][m] as Vector2)).length() / (lag * DT)
			if v >= 2.0:
				runs.append(v)
			if (subj[i] as Array).has(m) and v >= 2.0:
				carry.append(v)
	runs.sort()
	carry.sort()
	var top := runs.slice(int(runs.size() * 0.9))
	print("SPEED all men moving: median %.1f m/s, top tenth from %.1f, fastest %.1f; the two named men median %.1f, fastest %.1f" % [
			runs[runs.size() / 2], top[0], runs[runs.size() - 1], carry[carry.size() / 2], carry[carry.size() - 1]])
	var gapmax := 0.0
	for f in win:
		for m in range((f[1] as Array).size()):
			gapmax = maxf(gapmax, (f[1][m] as Vector2).distance_to(f[6][m]))
	print("DRAWN vs engine position: largest gap %.2f m" % gapmax)
	print("TAP: winner's right palm closest to the ball %.2f m at et %.2f (ball %.2f m up, palm %s); men in the leap: %s" % best)
	if plan_only:
		for i in range(lag, win.size()):
			for m in range((win[i][1] as Array).size()):
				var vd := ((win[i][1][m] as Vector2) - (win[i - lag][1][m] as Vector2)).length() / (lag * DT)
				var vt := ((win[i][5][m] as Vector2) - (win[i - lag][5][m] as Vector2)).length() / (lag * DT)
				var g := (win[i][1][m] as Vector2).distance_to(win[i][6][m])
				vt = ((win[i][6][m] as Vector2) - (win[i - lag][6][m] as Vector2)).length() / (lag * DT)
				if vd > 9.3 or vt > 9.3 or g > 1.2 or (m in [24, 12, 26, 14] and float(win[i][0]) > 36.6 and float(win[i][0]) < 40.6 and i % 3 == 0):
					print("  frame %d et %.2f man %d (%s): drawn %.1f m/s, engine %.1f m/s, gap %.2f m, drawn %s eng %s, ball %s holder-near %s" % [i, win[i][0], m, str(d.tokens[m].get("surname", "")), vd, vt, g, str((win[i][1][m] as Vector2).snapped(Vector2.ONE * 0.1)), str((win[i][6][m] as Vector2).snapped(Vector2.ONE * 0.1)), win[i][3], str(subj[i])])

	if plan_only:
		quit(0)
		return

	var oval = OV.new()
	root.add_child(oval)
	d = _director()
	oval.build(d, HOME, AWAY)
	if OS.get_environment("FORCE_PAIR") != "":
		for k in oval.anim._pairs.keys():
			if k != OS.get_environment("FORCE_PAIR"):
				oval.anim._pairs.erase(k)
	# The game's own TV coverage (Oval3DBroadcast), as a match on the 3D picture uses it.
	var tv = load("res://scripts/ui/match/Oval3DBroadcast.gd").new(oval)
	var cam: Camera3D = tv.camera
	# The first frames render before the lights and sky are up: they are played but not kept.
	var skip := 3

	var layer := CanvasLayer.new()
	root.add_child(layer)
	_cap = Label.new()
	_cap.position = Vector2(28, 20)
	_cap.add_theme_font_size_override("font_size", 30)
	_cap.add_theme_color_override("font_color", Color.WHITE)
	_cap.add_theme_color_override("font_outline_color", Color.BLACK)
	_cap.add_theme_constant_override("outline_size", 10)
	layer.add_child(_cap)
	var names := {}
	var full := {}
	for i in range(d.tokens.size()):
		names[i] = str(d.tokens[i].get("surname", d.tokens[i].get("name", "?")))
		full[i] = str(d.tokens[i].get("name", "?"))
	for ev in d.events:
		print("EVENT %5.1f %-10s %s %s" % [ev["t"], ev["kind"], full.get(int(ev["id"]), "-"), ev["how"]])
	var tags := []
	for j in range(2):
		var tl := Label.new()
		tl.add_theme_font_size_override("font_size", 28)
		tl.add_theme_color_override("font_color", Color(1.0, 1.0, 0.55))
		tl.add_theme_color_override("font_outline_color", Color.BLACK)
		tl.add_theme_constant_override("outline_size", 9)
		layer.add_child(tl)
		tags.append(tl)
	var ends := "a turnover"
	for ev in d.events:
		if str(ev["kind"]) in ["goal", "behind"]:
			ends = "a score"
	var head := "Passage one: Geelong v Hawthorn, centre ball-up to %s. 36 players choosing for themselves.\nReal pace: 1 s of film = 1 s of football. Men moving run %.1f m/s (median); top tenth %.1f-%.1f m/s." % [ends,
			runs[runs.size() / 2], top[0], runs[runs.size() - 1]]
	DirAccess.make_dir_recursive_absolute(out)
	var said := ""
	var drift := 0.0
	var off := 0
	var offs := []
	for i in range(win.size()):
		var evs: Array = d.advance(DT)
		oval.sync(DT)
		for ev in evs:
			said = _line(ev, full)
		drift = maxf(drift, (d.ball["pos"] as Vector2).distance_to(win[i][2]))
		tv.frame(DT, DT)
		if OS.get_environment("PAIR_EYE") != "" and d.et >= 7.5:
			var pp: PackedStringArray = OS.get_environment("PAIR").split(",")
			var ha: Vector3 = oval.anim._hips_world(oval.anim.players[int(pp[0])]).origin
			var hb: Vector3 = oval.anim._hips_world(oval.anim.players[int(pp[1])]).origin
			var m3 := (ha + hb) * 0.5
			m3.y = 0.0
			if _eye_mid == Vector3.INF:
				_eye_mid = m3
				var ln := Vector3(hb.x - ha.x, 0, hb.z - ha.z).normalized()
				_eye_dir = Vector3(-ln.z, 0, ln.x)
				if _eye_dir.dot(-m3) < 0.0:
					_eye_dir = -_eye_dir
			_eye_mid = _eye_mid.lerp(m3, 0.15)
			cam.fov = 30.0
			cam.near = 0.1
			cam.global_position = _eye_mid + _eye_dir * 22.0 + Vector3(0, 9, 0)
			cam.look_at(_eye_mid + Vector3(0, 0.6, 0))
		var placed := []
		for j in range(2):
			var tl: Label = tags[j]
			if j >= (subj[i] as Array).size():
				tl.visible = false
				continue
			var s: int = subj[i][j]
			tl.visible = true
			tl.text = "%s (%s)" % [names[s], HOME if int(d.tokens[s]["side"]) == 0 else AWAY]
			var rg: Vector3 = (oval.players[s]["ring"] as Node3D).global_position
			var tow := cam.global_position - rg
			tow.y = 0.0
			var lowq := rg + tow.normalized() * 0.8
			var hs := cam.unproject_position(lowq)
			if i >= skip and (cam.is_position_behind(lowq) or hs.x < 0 or hs.x > W or hs.y < 0 or hs.y > H):
				off += 1
				offs.append("%.2f %s" % [d.et, names[s]])
			var sz := tl.get_minimum_size()
			var at := hs + Vector2(-sz.x * 0.5, 2.0)
			for q in placed:
				if Rect2(at, sz).intersects(q):
					at.y = q.position.y + q.size.y + 1.0
			tl.position = at
			placed.append(Rect2(at, sz))
		_cap.text = "%s\n%s" % [head, said]
		await RenderingServer.frame_post_draw
		if i < skip:
			continue
		var kf := float(OS.get_environment("KEEP_FROM")) if OS.get_environment("KEEP_FROM") != "" else -1.0
		var kt := float(OS.get_environment("KEEP_TO")) if OS.get_environment("KEEP_TO") != "" else 999.0
		if d.et < kf or d.et > kt:
			continue
		if OS.get_environment("PAIR") != "":
			var pl := "PAIRXY %d et %.3f" % [i - skip, d.et]
			for ps in OS.get_environment("PAIR").split(","):
				var pn: Node3D = oval.players[int(ps)]["node"]
				var sp2 := cam.unproject_position(pn.global_position + Vector3(0, 0.6, 0))
				pl += " %d %.0f %.0f" % [int(ps), sp2.x, sp2.y]
			print(pl)
		root.get_viewport().get_texture().get_image().save_png(out.path_join("f%04d.png" % (i - skip)))
		if (i - skip) % 24 == 0:
			print("TV %.2f s: shot %s, %.0f m across, eye %s" % [d.et, tv.shot, tv.tv_width, str(cam.global_position.snapped(Vector3.ONE * 0.1))])
	print("FILMED %s: %d frames kept on the game's TV camera; ball drift vs pass A %.3f m; named man off screen %d times" % [
			out, win.size() - skip, drift, off])
	for o in offs.slice(0, 40):
		print("  OFF ", o)
	quit(0)


## What the commentator would say about an engine event.
func _line(ev: Dictionary, full: Dictionary) -> String:
	var nm := str(full.get(int(ev.get("id", -1)), ev.get("name", "")))
	var how := str(ev.get("how", ""))
	var k := str(ev["kind"])
	var s := ""
	match k:
		"bounce": s = "Centre ball-up: the umpire throws it up"
		"hitout": s = "%s taps it down" % nm
		"gather": s = "%s gathers" % nm
		"kick": s = "%s kicks" % nm
		"handball": s = "%s handballs" % nm
		"mark": s = "%s marks" % nm
		"tackle": s = "%s tackles" % nm
		"goal": s = "GOAL to %s" % nm
		"behind": s = "Behind, %s" % nm
		_: s = "%s: %s" % [nm, k]
	return s + (" (%s)" % how if how != "" else "")


## Per frame, the closest distance (from 8 m, in 0.5 m steps) at which the ball (not in the air)
## and the frame's two men sit inside the frame's margins; then the widest of those over the
## second either side, smoothed over half a second.
func _dolly(win: Array, subj: Array, look: Array, dir: Vector2, cam: Camera3D, xf: Transform3D) -> Array:
	var need := []
	for i in range(win.size()):
		var lk: Vector2 = look[i]
		var bp: Vector2 = win[i][2]
		var pts := [] if str(win[i][3]) == "flight" else [Vector3(bp.x, 0.1, bp.y)]
		for s in subj[i]:
			var p: Vector2 = win[i][1][s]
			pts.append(Vector3(p.x, 0.1, p.y))
			pts.append(Vector3(p.x, 2.0, p.y))
		var r := 8.0
		while r < 90.0:
			cam.global_position = xf * Vector3(lk.x + dir.x * r, 0.42 * r, lk.y + dir.y * r)
			cam.look_at(xf * Vector3(lk.x, 1.0, lk.y), Vector3.UP)
			var fits := true
			for q in pts:
				var wq: Vector3 = xf * q
				var sc := cam.unproject_position(wq)
				if cam.is_position_behind(wq) or sc.x < W * 0.08 or sc.x > W * 0.92 or sc.y < H * 0.20 or sc.y > H * 0.88:
					fits = false
					break
			if fits:
				break
			r += 0.5
		need.append(r)
	var span := int(1.0 / DT)
	var wide := []
	for i in range(need.size()):
		var m := 0.0
		for j in range(maxi(0, i - span), mini(need.size(), i + span + 1)):
			m = maxf(m, float(need[j]))
		wide.append(m)
	var half := int(0.25 / DT)
	var res := []
	for i in range(wide.size()):
		var a := 0.0
		var n := 0
		for j in range(maxi(0, i - half), mini(wide.size(), i + half + 1)):
			a += float(wide[j])
			n += 1
		res.append(a / float(n))
	return res
