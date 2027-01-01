extends "res://tools/brain/draw_brain_log.gd"
## One centre ball-up of the players' brain as a film (footballing-brain N3, TODO row 232, AC-6):
## the two clubs' own sides at their usual places, every man his own mind and DNA, from the
## umpire's throw to the end of the ball-up (the first kick, a ball-up or a free kick), one picture for each
## tenth of a second the world logs, so the pictures played at ten a second run at real pace.
## On the left the whole ground, every man in his guernsey, his speed now beside him unless he
## is in the close view; on the right the clock from the throw, the 40 m round the ball close up
## (each man's number on his disc and his speed now beside it, one second of his running drawn
## from it, the man with the ball ringed) and what has happened so far, each man named, and in
## yellow the DNA of a man who is doing his DNA's own thing (DNA_DOES). A speed
## is measured from the picture before, as the behaviour probe measures it; one above the man's
## own top speed (his Speed rating as the world reckons it) shows red, and the top line names the
## fastest man now against his top.
##
##   godot --path . --script tools/brain/film_brain_centre.gd -- HOME AWAY GROUND SEED OUTDIR [tag=...] [watch=...] [smooth=...] [past_kick]
##
## tag=Jarrod Berry>Nick Daicos@IR sets the one to tag the other from that position in the square,
## changing places with the man who has it (no coach sets a tag yet, row 233; only a man with
## the Tagger DNA can be set to); watch=... is a line across the top of the film, and each man it
## names has his surname in yellow near his disc, with a line to him, so he can be found. The
## clubs' men by their real names. smooth=3 draws three pictures to each tenth of a second, every man and the ball on the
## straight line between the two moments the world logs, for a film at 30 a second. past_kick plays on past the first kick,
## to a mark, a ball-up, a free kick or the ball going out (BrainWorld.past_kick).
##
## writes the world's own log, OUTDIR/<ground>_<HOME>_<AWAY>_<SEED>.poslog.jsonl, and the pictures,
## OUTDIR/frames/frame_0000.png and on; then, for the film,
##   ffmpeg -framerate 10 (30 with smooth=3) -i OUTDIR/frames/frame_%04d.png -c:v libx264 -pix_fmt yuv420p FILM.mp4
## Windowed: a headless run draws nothing. Looks only: nothing here changes a match.

## The close view's width and height, in m.
const VIEW_M := 40.0
## Disc radii in pixels: on the whole ground, and in the close view.
const SMALL_PX := 6.0
const CLOSE_PX := 13.0
const FONT_SPEED := 12
const FONT_WATCH := 21
const EVENT_LINES := 10
const RING := Color("#ffd23f")
const TOO_FAST := Color("#ff5a5a")
## How far off his disc a watched man's name stands, in discs, and the line between them, in pixels.
const NAME_OUT := 1.25
const NAME_LINE_PX := 1.5
## The most steps the world takes: 30 s at its 1/40 s.
const MOST_STEPS := 1200
## The strip under the whole ground that says what the film shows, in pixels.
const FILM_KEY_H := 66.0
## Where a man's speed may go round his disc, in the order tried: under, over, right, left,
## then the corners.
const PLACES := [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1),
		Vector2(1, -1), Vector2(-1, -1)]
## What each happening is called, after the man it names when it names one.
const SAID := {"throwup": "the umpire throws it up", "hitout": "hits it out", "no_hitout": "neither ruck gets a hand to it",
		"landing": "the ball comes down", "gather": "gathers it", "tackle": "tackles the man with it",
		"broken_tackle": "misses his tackle", "spill": "spills it", "handball": "handballs it", "kick": "kicks it",
		"mark": "marks it", "ball_up": "is held with it: ball-up", "run_bounce": "bounces it on the run",
		"free": "gets the free kick", "knock_on": "taps it on", "spoil": "spoils it", "out": "the ball is out"}
## What a back has made up his mind to do, before the name of the man he leaves and after it.
const LEAVES := {"reads": ["reads the kick and comes off", ""], "goes": ["leaves", " to go at the man with it"]}
## The things a man's DNA pulls him to or makes him better at, and the DNA they belong to; the jobs
## among them by the reason his mind gives (BrainPlayer "why"). What a man without it does alike is
## not listed, but for the backs' (LEAVES).
const DNA_DOES := {"reads": ["Interceptor"], "tags": ["Tagger"], "goes in": ["Contested Bull", "Mobile Ruck"],
		"blocks": ["Two Way Runner"], "backs up": ["Two Way Runner"], "runs on": ["Playmaker"],
		"forward": ["Playmaker"], "feeds": ["Contested Bull"], "hitout": ["Tap Ruck"]}
const WHYS := {"he stays on the man he is set to tag": "tags",
		"a team-mate is nearer it: going in too is worth most": "goes in",
		"a team-mate goes for it: putting his body in the way for him is worth most": "blocks",
		"their ball: backing up the tackle is worth more than minding his man": "backs up"}
const DOES := {"goes in": "goes in for it too", "blocks": "puts his body in the way for a team-mate",
		"backs up": "goes at the man with it too, to back up", "runs on": "runs on with it"}
## How far a back has run from where he made up his mind before the film says he has come off his man (LEAVES), in m: a
## change of mind nobody can see on the picture is not one to tell.
const OFF_M := 2.0

var _frames: Array = []
## For each frame: was there a set-up since the frame before?
var _fresh: Array = []
## What happened, as the world has it: {t, kind, i}, with "to" the man a tap, a handball or a kick is
## meant for (-1 for nobody) and "dna" his DNA when he is doing its own thing; each back who comes
## off his own man, for a kick he reads or to go at the man with it: {t, kind (of LEAVES), i, off};
## and each man who does a thing of DNA_DOES: {t, kind, i, dna}, a tagger's man in "off".
var _events: Array = []
## The line across the top, from watch=, and who is set to tag whom, from tag=.
var _watch := ""
var _tag_line := ""
## How many pictures to each of the log's frames, from smooth=.
var _smooth := 1
var _past_kick := false
## The men the line across the top names, and which of PLACES each one's name last had in each view
## ("man radius" -> place), so that it does not jump from side to side.
var _named: Array = []
var _name_at := {}
## When the umpire threw it up.
var _thrown := NAN
## Each man's top speed in m/s and his name, as the world has them.
var _tops: Array = []
var _real_names: Array = []
## How it ended (BrainWorld.over), and what a free kick was for.
var _end := ""
var _free_for := ""
## Each man's job when it ended.
var _jobs_then: Array = []
## The moment it ended, as a frame, when that falls between two of the log's frames (the log
## keeps its own tenth of a second; the film shows the end too).
var _last: Dictionary = {}
var _panels: Array = []


func _initialize() -> void:
	_run.call_deferred()
	create_timer(1800.0).timeout.connect(func(): printerr("FILM TIMEOUT"); quit(1))


func _run() -> void:
	await process_frame
	_gdb = root.get_node("GameDB")
	root.get_node("GameState").autosave_enabled = false
	_pv = load("res://scripts/ui/PitchView.gd")
	for s in load("res://scripts/ui/FormationView.gd").SLOTS:
		_slots[str(s["key"])] = s
	_data = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
	_font = ThemeDB.fallback_font
	var args := OS.get_cmdline_user_args()
	var fault := ""
	var out_dir := ""
	if args.size() < 5:
		fault = "usage: -- HOME AWAY GROUND SEED OUTDIR"
	else:
		out_dir = str(args[4])
		for more in args.slice(5):
			if str(more).begins_with("watch="):
				_watch = str(more).trim_prefix("watch=")
			elif str(more).begins_with("tag="):
				_tag_line = str(more).trim_prefix("tag=")
			elif str(more).begins_with("smooth=") and int(str(more).trim_prefix("smooth=")) >= 1:
				_smooth = int(str(more).trim_prefix("smooth="))
			elif str(more) == "past_kick":
				_past_kick = true
			else:
				fault = "what is %s?" % str(more)
		var path := out_dir.path_join("%s_%s_%s_%s.poslog.jsonl" % [str(args[2]).to_lower().replace(" ", "_"),
				str(args[0]), str(args[1]), str(args[3])])
		if fault == "":
			fault = _play(str(args[0]), str(args[1]), str(args[2]), int(args[3]), path)
		if fault == "":
			fault = _load(path, 0.0)
		if fault == "":
			_scale = minf(MAIN.size.x / (_ground.length + 2.0 * MARGIN_M),
					(MAIN.size.y - FILM_KEY_H) / (_ground.width + 2.0 * MARGIN_M))
			fault = _read_frames(path)
			_only_who_went()
		if fault == "":
			fault = await _film(out_dir.path_join("frames"))
	if fault != "":
		printerr("FILM FAILED: " + fault)
		quit(1)
		return
	print("FILMED %d frames of %s to %s" % [_frames.size(), str(_head.get("label", "")), out_dir])
	quit(0)


## Plays the ball-up and writes the world's log to `path`, keeping what happened and each man's
## top speed and name; "" when it played.
func _play(home: String, away: String, ground_name: String, dice_seed: int, path: String) -> String:
	var squad = load("res://scripts/sim/Squad.gd")
	var fv = load("res://scripts/ui/FormationView.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(ground_name, _data)
	if not g.ok():
		return "no ground %s: %s" % [ground_name, str(g.problems)]
	var sides: Array = []
	for code in [home, away]:
		if (_gdb.club_list(code) as Array).is_empty():
			return "no club %s" % code
		var sq = squad.new(_gdb.club_name(code), _gdb.club_list(code), code == home, code)
		sides.append(fv.assign(sq.ground, sq.bench).map(func(e):
			var c: Dictionary = (e as Dictionary).duplicate()
			c["player"] = (c["player"] as Dictionary).duplicate(true)
			return c))
	var tags := {}
	if _tag_line != "":
		var fault_of := _set_tag(sides, tags)
		if fault_of != "":
			return fault_of
	var brain_log = load("res://scripts/sim/brain/BrainLog.gd").new()
	var minds: Array = load("res://scripts/sim/brain/BrainPlayer.gd").both_sides(_data, sides[0], sides[1], tags)
	var table = minds[0]._dna
	if tags.size() != table.tags.size():
		return "the tag will not stand: %s" % str(table.problems)
	var w = load("res://scripts/sim/brain/BrainWorld.gd").make(_data, g, sides[0], sides[1], dice_seed, minds,
			brain_log, true)
	if not w.ok():
		return "the world will not play: %s" % str(w.problems)
	w.past_kick = _past_kick
	var steps := 0
	var told := 0
	var runs := false
	while w.ok() and w.over == "" and steps < MOST_STEPS:
		w.step()
		steps += 1
		while told < w.happenings.size():
			var h: Dictionary = w.happenings[told]
			told += 1
			runs = runs and not str(h["kind"]) in ["gather", "handball", "spill", "knock_on", "kick"]
			_events.append(_told(w, minds, h))
		# He has made up his mind to run on with it: said once each time he gets it.
		var has: int = w.ball.holder if w.ball.mode == load("res://scripts/sim/brain/BrainBall.gd").Mode.HELD else -1
		if has >= 0 and not runs and w._plan == "run" and w._plan_by == has:
			runs = true
			var dna := _dna_for(minds, has, "runs on")
			if dna != "":
				_events.append({"t": w.now(), "kind": "runs on", "i": has, "dna": dna})
	if not w.ok():
		return "the world stopped: %s" % str(w.problems)
	if w.over != "" and w.steps % w.log_every != 0:
		var places: PackedVector2Array = w._places()
		var p: Array = []
		for at in places:
			p.append_array([at.x, at.y])
		_last = {"t": w.now(), "p": p, "b": [w.ball.pos.x, w.ball.pos.y, w.ball.pos.z],
				"bs": load("res://scripts/sim/brain/BrainLog.gd")._state(w.ball.mode),
				"h": w.ball.holder if w.ball.mode == load("res://scripts/sim/brain/BrainBall.gd").Mode.HELD else -1}
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var fault: String = brain_log.write(path)
	if fault != "":
		return fault
	for h in w.happenings:
		if str(h["kind"]) == "throwup" and is_nan(_thrown):
			_thrown = float(h["t"])
	for j in brain_log.jobs():
		var kind := "reads" if str(j["job"]) == "intercept" else ("goes" if "leaves his own man" in str(j["why"]) \
				else str(WHYS.get(str(j["why"]), "")))
		var dna := _dna_for(minds, int(j["i"]), kind)
		if kind == "" or (dna == "" and not LEAVES.has(kind)):
			continue
		var row := {"t": float(j["t"]), "kind": kind, "i": int(j["i"]), "dna": dna, "off": int(minds[int(j["i"])]._opposite), "until": INF}
		for later in brain_log.jobs():
			if int(later["i"]) == int(j["i"]) and float(later["t"]) > float(j["t"]) and str(later["job"]) != str(j["job"]):
				row["until"] = minf(float(row["until"]), float(later["t"]))
		_put_in(_events, row)
	for m in w.men:
		_tops.append(float(m["move"].top))
		var p: Dictionary = m["player"]
		_real_names.append(str(p.get("real_name", p.get("name", ""))))
		if str(_real_names.back()) != "" and _watch.contains(str(_real_names.back())):
			_named.append(_real_names.size() - 1)
	for k in w.men.size():
		_jobs_then.append(str(w._jobs[k]))
	_end = str(w.over)
	_free_for = str((w.freed as Dictionary).get("why", ""))
	print("PLAYED %s v %s, %s, seed %d: %s %.2f s from the throw" % [home, away, ground_name, dice_seed,
			_end if _end != "" else "nothing yet", w.now() - _thrown])
	return ""


## A back's leaving his man is told when he has gone OFF_M from where he made up his mind to, and not at all when the
## ball-up is over, or he has changed his mind, before he has.
func _only_who_went() -> void:
	var kept: Array = _events.filter(func(e): return not LEAVES.has(str(e["kind"])))
	for e in _events:
		if not LEAVES.has(str(e["kind"])):
			continue
		var from := Vector2.INF
		for f in _frames:
			var t := float(f["t"])
			if t < float(e["t"]) - 0.0005 or t > float(e["until"]):
				continue
			var at := Vector2(float(f["p"][2 * int(e["i"])]), float(f["p"][2 * int(e["i"]) + 1]))
			if from == Vector2.INF:
				from = at
			if at.distance_to(from) >= OFF_M:
				e["t"] = t
				_put_in(kept, e)
				break
	_events = kept


## Puts `e` in `events`, in the order they happened, after any at the same moment.
static func _put_in(events: Array, e: Dictionary) -> void:
	var at := events.size()
	while at > 0 and float(events[at - 1]["t"]) > float(e["t"]):
		at -= 1
	events.insert(at, e)


## The DNA man `i` holds that thing `kind` (DNA_DOES) belongs to, "" for none.
func _dna_for(minds: Array, i: int, kind: String) -> String:
	for dna in DNA_DOES.get(kind, []):
		if minds[i]._dna.holds(minds[i]._id, dna):
			return dna
	return ""


## What the world has just told, `h`, with the man it is meant for and the DNA at work in it.
func _told(w, minds: Array, h: Dictionary) -> Dictionary:
	var kind := str(h["kind"])
	var i := int(h.get("i", -1))
	var row := {"t": float(h["t"]), "kind": kind, "i": i}
	match kind:
		"hitout":
			row["to"] = minds[i]._tapped_to()
			row["dna"] = _dna_for(minds, i, "hitout")
			if int(row["to"]) >= 0:
				row["to_dna"] = _dna_for(minds, int(row["to"]), "runs on")
		"knock_on":
			row["to"] = int(w._meant_for)
		"handball", "kick":
			row["to"] = int(w._meant_for) if kind == "handball" else int(w.kicked["to"])
			row["astray"] = kind == "handball" and bool(w._astray)
			# A handball got away in a tackle is no choice of his, so no DNA of his is in it.
			row["held"] = kind == "handball" and int(w._let_go_by) >= 0
			if row["held"] or row["astray"]:
				return row
			if kind == "handball" and minds[i]._feeds.has(row["to"]):
				row["dna"] = _dna_for(minds, i, "feeds")
				row["to_dna"] = "Playmaker"
			elif "Playmaker/forward" in w._plan_acts:
				row["dna"] = _dna_for(minds, i, "forward")
	return row


## Puts the tagger of `_tag_line` in his position in the square, for the man who had it, and the tag in
## `tags` (tagger id -> his man's id); "" when both men are out there.
func _set_tag(sides: Array, tags: Dictionary) -> String:
	var tagger := _tag_line.get_slice(">", 0)
	var him := _tag_line.get_slice(">", 1).get_slice("@", 0)
	var slot := _tag_line.get_slice("@", 1)
	var mine = null
	var there = null
	var his := ""
	for side in sides:
		var out: Array = (side as Array).filter(func(e): return not bool((e as Dictionary).get("bench", false)))
		for e in out:
			var who := str(e["player"].get("real_name", e["player"].get("name", "")))
			if who == him:
				his = str(e["player"]["id"])
			if who == tagger:
				mine = e
				there = out.filter(func(o): return str(o["slot"]["key"]) == slot).front()
	if mine == null or there == null or his == "":
		return "no tag %s: both men have to be out there, and the position %s in the side" % [_tag_line, slot]
	var p = mine["player"]
	mine["player"] = there["player"]
	there["player"] = p
	tags[str(p["id"])] = his
	return ""


## Every frame of the log at `path`; "" when there are frames.
func _read_frames(path: String) -> String:
	var read: Dictionary = load(POSLOG).read(path)
	if str(read.get("error", "")) != "":
		return "%s: %s" % [path, str(read["error"])]
	var placed := false
	for row in read["rows"]:
		var r: Dictionary = row
		if r.has("p"):
			_frames.append(r)
			_fresh.append(placed)
			placed = false
		elif str(r.get("e", "")) == "setup":
			placed = true
	if _frames.is_empty():
		return "%s has no frames" % path
	if not _last.is_empty():
		_frames.append(_last)
		_fresh.append(false)
	if _places(_frames[0]).size() != _tops.size():
		return "the log has %d men, the world %d" % [_places(_frames[0]).size(), _tops.size()]
	# Each man's fastest between two frames, against his top.
	var over := 0
	for i in _tops.size():
		var most := 0.0
		for k in range(1, _frames.size()):
			if not bool(_fresh[k]):
				var dt := float(_frames[k]["t"]) - float(_frames[k - 1]["t"])
				most = maxf(most, _places(_frames[k])[i].distance_to(_places(_frames[k - 1])[i]) / dt)
		over += 1 if most > float(_tops[i]) + 0.05 else 0
		print("MAN %d %s: top %.2f, fastest %.2f m/s, job at the end %s" % [i, _who(i), float(_tops[i]), most,
				str(_jobs_then[i]) if str(_jobs_then[i]) != "" else "none"])
	print("ABOVE HIS TOP: %d men" % over)
	return ""


func _film(out_dir: String) -> String:
	OS.low_processor_usage_mode = false
	root.size = SIZE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.set_default_clear_color(BG)
	var close_top := SIDE.position.y + TITLE_H + GAP
	_add(Rect2(MAIN.position, MAIN.size - Vector2(0.0, FILM_KEY_H)), _paint_whole)
	_add(Rect2(MAIN.position.x, MAIN.end.y - FILM_KEY_H, MAIN.size.x, FILM_KEY_H), _paint_film_key)
	_add(Rect2(SIDE.position, Vector2(SIDE.size.x, TITLE_H)), _paint_head)
	_add(Rect2(SIDE.position.x, close_top, SIDE.size.x, SIDE.size.x), _paint_close)
	_add(Rect2(SIDE.position.x, close_top + SIDE.size.x + GAP, SIDE.size.x,
			SIDE.end.y - close_top - SIDE.size.x - GAP), _paint_events)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var drawn := 0
	for k in _frames.size():
		_prev = _frames[k - 1] if k > 0 and not bool(_fresh[k]) else {}
		var parts := 1 if _prev.is_empty() else _smooth
		for part in range(1, parts + 1):
			_frame = _frames[k] if part == parts else _between(_prev, _frames[k], float(part) / parts)
			for c in _panels:
				(c as Control).queue_redraw()
			for n in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_viewport().get_texture().get_image()
			if img == null or img.get_size() != SIZE:
				return "the window drew no %s picture (a headless run draws nothing)" % str(SIZE)
			var png := out_dir.path_join("frame_%04d.png" % drawn)
			if img.save_png(png) != OK:
				return "cannot write %s" % png
			drawn += 1
	return ""


## The moment `share` of the way from frame `a` to the next one, `b`: every man and the ball on the straight line between
## the two, the ball in whose hands it was at `a`.
func _between(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var mid := a.duplicate()
	mid["t"] = lerpf(float(a["t"]), float(b["t"]), share)
	for key in ["p", "b"]:
		var at: Array = []
		for i in (a[key] as Array).size():
			at.append(lerpf(float(a[key][i]), float(b[key][i]), share))
		mid[key] = at
	return mid


func _add(rect: Rect2, paint: Callable) -> void:
	var c := Control.new()
	c.position = rect.position
	c.size = rect.size
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): paint.call(c))
	root.add_child(c)
	_panels.append(c)


## Man `i`'s running now in m/s, from the frame before (none on the first frame or across a
## set-up).
func _velocity(i: int) -> Vector2:
	if _prev.is_empty():
		return Vector2.ZERO
	return (_places(_frame)[i] - _places(_prev)[i]) / (float(_frame["t"]) - float(_prev["t"]))


func _speed(i: int) -> float:
	return NAN if _prev.is_empty() else _velocity(i).length()


func _too_fast(i: int) -> bool:
	return not is_nan(_speed(i)) and _speed(i) > float(_tops[i]) + 0.05


## The middle of the close view: the ball where it is over the grass.
func _view_centre() -> Vector2:
	return _ball_on()


func _in_view(at: Vector2) -> bool:
	return absf(at.x - _view_centre().x) <= VIEW_M * 0.5 and absf(at.y - _view_centre().y) <= VIEW_M * 0.5


func _holder() -> int:
	return int(_frame.get("h", -1))


func _held() -> bool:
	return str(_frame.get("bs", "")) == "held"


## "Lachie Neale (BRL 9 C)": his name, club, number and position.
func _who(i: int) -> String:
	return "%s (%s)" % [str(_real_names[i]), _name_of(i)] if str(_real_names[i]) != "" else _name_of(i)


## The ball: in a man's hands, a red dot on the edge of the ring round him (`ring` px from his
## middle), so his number shows; else as the picture tool draws it, with its shadow on the
## grass while it is off the ground, or out of his hands in a running bounce.
func _paint_ball_now(ci: Control, xf: Transform2D, r: float, ring: float, discs: Array = []) -> void:
	if not _held() or _ball_on().distance_to(_places(_frame)[_holder()]) > 0.05:
		# A ball over a man's disc (just off his boot or hands, or at his feet) is drawn as a
		# red ring where it is, so his number still shows through it.
		var up := _ball_up(xf)
		for d in discs:
			if up.distance_to(d) < ring:
				if _ball_z() > 0.05:
					ci.draw_arc(xf * _ball_on(), r, 0.0, TAU, 24, SHADOW, 2.0, true)
				ci.draw_arc(up, r, 0.0, TAU, 24, BALL, 2.5, true)
				return
		_paint_ball(ci, xf, r)
		return
	var at := xf * _ball_on() + Vector2(0.7071, -0.7071) * ring
	ci.draw_circle(at, r, BALL)
	ci.draw_arc(at, r, 0.0, TAU, 24, TEXT, 1.0, true)


## Where words `size` across go beside a disc of radius `r` at `at`: the first place round it
## (PLACES) clear of every box in `taken`, which it adds its own to; with none clear, under it.
## A watched man's name (`key`, his in _name_at) stands further off, and keeps the place it had
## while that is clear.
func _beside(at: Vector2, r: float, size: Vector2, taken: Array, key := "") -> Vector2:
	var off := r * NAME_OUT if key != "" else 0.0
	var had := int(_name_at.get(key, 0))
	var first := Vector2.INF
	for n in PLACES.size():
		var place := (had + n) % PLACES.size()
		var dir: Vector2 = PLACES[place]
		var centre := at + Vector2(dir.x * (r + 2.0 + off + size.x * 0.5), dir.y * (r + 1.0 + off + size.y * 0.5))
		if first == Vector2.INF:
			first = centre
		var box := Rect2(centre - size * 0.5, size)
		if _is_clear(box, taken):
			taken.append(box)
			if key != "":
				_name_at[key] = place
			return centre
	taken.append(Rect2(first - size * 0.5, size))
	return first


## Man `i`'s speed now beside his disc of radius `r` at `at`, after his surname and in yellow with a
## line to him when he is one to watch: red when above his top.
func _speed_words(ci: Control, at: Vector2, r: float, i: int, size: int, taken: Array) -> void:
	var words := "" if is_nan(_speed(i)) else "%.1f" % _speed(i)
	var px := size
	if i in _named:
		var full := str(_real_names[i])
		words = ("%s %s" % [full.substr(full.find(" ") + 1), words]).strip_edges()
		px += 3
	if words == "":
		return
	var box := Vector2(_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 4.0, float(px) + 2.0)
	var centre := _beside(at, r, box, taken, "%d %.0f" % [i, r] if i in _named else "")
	if i in _named:
		var near := at.clamp(centre - box * 0.5, centre + box * 0.5)
		ci.draw_line(at + (near - at).normalized() * r, near, RING, NAME_LINE_PX, true)
	_text_centred(ci, centre, words, px, TOO_FAST if _too_fast(i) else (RING if i in _named else TEXT), OUTLINE)


## `men` with the ones to watch first, so that their names have first pick of the room.
func _named_first(men: Array) -> Array:
	return men.filter(func(i): return i in _named) + men.filter(func(i): return not i in _named)


func _paint_whole(ci: Control) -> void:
	var xf := _xf(ci, Vector2.ZERO, _scale)
	_paint_ground(ci, xf, 2.0)
	ci.draw_string(_font, Vector2(4.0, 21.0), _watch, HORIZONTAL_ALIGNMENT_LEFT, ci.size.x - 8.0, FONT_WATCH, RING)
	var c := _view_centre()
	var half := Vector2.ONE * VIEW_M * 0.5
	ci.draw_rect(Rect2(xf * (c - half), Vector2.ONE * VIEW_M * _scale), RING, false, 2.0)
	var pos := _places(_frame)
	var taken: Array = []
	for i in pos.size():
		taken.append(Rect2(xf * pos[i] - Vector2.ONE * SMALL_PX, Vector2.ONE * 2.0 * SMALL_PX))
	for i in pos.size():
		_pv.paint_disc(ci, xf * pos[i], SMALL_PX, _kits[_side(i)], "", 0, true)
	_paint_ball_now(ci, xf, 3.5, SMALL_PX)
	for i in _named_first(range(pos.size())):
		if i in _named or not _in_view(pos[i]):
			_speed_words(ci, xf * pos[i], SMALL_PX, i, FONT_SPEED - 1, taken)


func _paint_close(ci: Control) -> void:
	var px_m := ci.size.x / VIEW_M
	var xf := _xf(ci, _view_centre(), px_m)
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), BG)
	_paint_ground(ci, xf, 2.0)
	var pos := _places(_frame)
	var shown: Array = []
	for i in pos.size():
		if _in_view(pos[i]):
			shown.append(i)
	# One second of each man's running, from the edge of his disc, under everything.
	for i in shown:
		var v := _velocity(i)
		if v.length() >= STILL_MPS:
			var from := xf * pos[i] + v.normalized() * CLOSE_PX
			ci.draw_line(from, from + v * ARROW_S * px_m, Color(1, 1, 1, 0.5), 2.0, true)
	var taken: Array = [Rect2(0.0, 0.0, ci.size.x, 34.0)]
	for i in shown:
		taken.append(Rect2(xf * pos[i] - Vector2.ONE * CLOSE_PX, Vector2.ONE * 2.0 * CLOSE_PX))
	for i in shown:
		var p := xf * pos[i]
		_pv.paint_disc(ci, p, CLOSE_PX, _kits[_side(i)], _num_of(i), _pv.number_size(CLOSE_PX), true)
		if i == _holder() and _held():
			ci.draw_arc(p, CLOSE_PX + 3.0, 0.0, TAU, 32, RING, 3.0, true)
	_paint_ball_now(ci, xf, 5.0, CLOSE_PX + 3.0, shown.map(func(i): return xf * pos[i]))
	if not _held():
		var said := _ball_words(xf, 6.0, taken)
		if not said.is_empty():
			_text_centred(ci, said[0], said[1], FONT_NUM, TEXT, OUTLINE)
	for i in _named_first(shown):
		_speed_words(ci, xf * pos[i], CLOSE_PX, i, FONT_SPEED, taken)
	ci.draw_rect(Rect2(0.0, 0.0, ci.size.x, 34.0), BG)
	ci.draw_string(_font, Vector2(10.0, 23.0), "The 40 m round the ball", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SUB, TEXT)
	var right := ci.size.x - 12.0
	var left := right - 10.0 * px_m
	ci.draw_line(Vector2(left, 17.0), Vector2(right, 17.0), TEXT, 2.0)
	for x in [left, right]:
		ci.draw_line(Vector2(x, 11.0), Vector2(x, 23.0), TEXT, 2.0)
	ci.draw_string(_font, Vector2(left - 52.0, 23.0), "10 m", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_LABEL, TEXT)


## What the film shows, under the whole ground.
func _paint_film_key(ci: Control) -> void:
	var key := ["Each disc is a man in his guernsey, and beside it his speed now in m/s (in the yellow box, on the close view). Yellow names: men to watch.",
			"Close view: his number on his disc; a line from it is one second of his running; ringed, the man with the ball (red dot).",
			"A ball in the air: red, its shadow on the grass under it and its height beside it. A speed in red would be above the man's own top."]
	for n in key.size():
		ci.draw_string(_font, Vector2(4.0, 16.0 + 20.0 * n), str(key[n]), HORIZONTAL_ALIGNMENT_LEFT, ci.size.x - 8.0,
				FONT_LABEL, TEXT_DIM)


func _paint_head(ci: Control) -> void:
	var home := str(_gdb.club_name(str(_clubs[0])))
	var away := str(_gdb.club_name(str(_clubs[1])))
	var t := float(_frame["t"])
	var clock := "the set-up"
	if not is_nan(_thrown) and t >= _thrown - 0.0005:
		# The end moment can fall between two tenths: show it to the hundredth, as the list does.
		var dt := t - _thrown
		clock = ("%.1f s from the throw" if absf(dt * 10.0 - roundf(dt * 10.0)) < 0.01 else "%.2f s from the throw") % dt
	ci.draw_string(_font, Vector2(0, 30), "%s v %s" % [home, away], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_TITLE, TEXT)
	ci.draw_string(_font, Vector2(0, 30), clock, HORIZONTAL_ALIGNMENT_RIGHT, ci.size.x, FONT_TITLE, TEXT)
	ci.draw_string(_font, Vector2(0, 58), "%s, %s x %s m. %s kick to the right. Seed %s. Real pace." % [
			_ground.name, _num(_ground.length), _num(_ground.width), home, str(int(_head["seed"]))],
			HORIZONTAL_ALIGNMENT_LEFT, ci.size.x, FONT_SUB, TEXT_DIM)
	var best := -1
	var over: Array = []
	for i in _tops.size():
		if is_nan(_speed(i)):
			continue
		if best < 0 or _speed(i) > _speed(best):
			best = i
		if _too_fast(i):
			over.append(_name_of(i))
	var third := "No speeds before the first move."
	if best >= 0:
		third = "Fastest now: %s, %.1f m/s; his top %.1f." % [_who(best), _speed(best), float(_tops[best])]
	ci.draw_string(_font, Vector2(0, 84), third, HORIZONTAL_ALIGNMENT_LEFT, ci.size.x, FONT_SUB, TEXT_DIM)
	var fourth := "Nobody above his own top speed." if over.is_empty() else "ABOVE HIS TOP: " + ", ".join(PackedStringArray(over))
	ci.draw_string(_font, Vector2(0, 106), fourth, HORIZONTAL_ALIGNMENT_LEFT, ci.size.x, FONT_SUB,
			TEXT_DIM if over.is_empty() else TOO_FAST)


## What is said of `e`, one of _events, in pieces of [words, colour]: a man's DNA in yellow when he is
## doing its own thing. `before` is the kind of the last thing that happened.
func _words(e: Dictionary, before: String) -> Array:
	var kind := str(e["kind"])
	var who := int(e["i"])
	var what := str(DOES.get(kind, SAID.get(kind, kind.replace("_", " "))))
	# The ball comes down once; each landing after that, untouched, is a bounce.
	if kind == "landing" and before == "landing":
		what = "it bounces"
	var out: Array = [["%+.2f s   " % (float(e["t"]) - _thrown), TEXT]]
	if who < 0:
		out.append([what, TEXT])
		return out
	out.append([_who(who), TEXT])
	if str(e.get("dna", "")) != "":
		out.append([", %s," % str(e["dna"]), RING])
	var to := int(e.get("to", -1))
	if LEAVES.has(kind):
		var says: Array = LEAVES[kind]
		what = "%s %s%s" % [says[0], _who(int(e["off"])), says[1]]
	elif kind == "tags":
		what = "stays on %s, whom he is set to tag" % _who(int(e["off"]))
	elif kind == "hitout" and to >= 0:
		what = "taps it for %s" % _who(to)
	elif kind == "knock_on":
		what = "taps it on for himself" if to == who else "taps it on to %s" % _who(to)
	elif kind in ["handball", "kick"]:
		what = "%s it %s" % ["handballs" if kind == "handball" else "kicks", "to " + _who(to) if to >= 0 else "long"]
		if bool(e.get("astray", false)):
			what = "misses with his handball: it goes to %s" % _who(to)
		elif bool(e.get("held", false)):
			what = "gets a handball away in the tackle, to %s" % _who(to)
	out.append([" " + what, TEXT])
	if str(e.get("to_dna", "")) != "":
		out.append([", " + str(e["to_dna"]), RING])
	return out


func _paint_events(ci: Control) -> void:
	var t := float(_frame["t"])
	var lines: Array = []
	var before := ""
	for e in _events:
		if float(e["t"]) > t + 0.0005:
			continue
		lines.append(_words(e, before))
		if SAID.has(str(e["kind"])):
			before = str(e["kind"])
	if _end != "" and t >= float(_frames[_frames.size() - 1]["t"]) - 0.0005:
		lines.append([["The end of the ball-up: %s." % ("a free kick for %s" % _free_for if _end == "free" \
				else str({"mark": "a mark", "out": "the ball is out", "ball-up": "another ball-up"}.get(_end, "the first %s" % _end))), TEXT]])
	lines = lines.slice(maxi(lines.size() - EVENT_LINES, 0))
	ci.draw_string(_font, Vector2(0, 16), "What has happened, from the throw (in yellow, a man's DNA when he is doing its thing):",
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_LABEL, TEXT_DIM)
	for n in lines.size():
		var x := 0.0
		for piece in lines[n]:
			ci.draw_string(_font, Vector2(x, 36 + 17 * n), str(piece[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_LABEL, piece[1])
			x += _font.get_string_size(str(piece[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_LABEL).x
