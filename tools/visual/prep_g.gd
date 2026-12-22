extends RefCounted
## The main menu, new career, forge, options, merger cut, press and interview states for the UI walk (group g).
## Before `open:` a state sets the game up; after it, a state works on the open screen.
##   play/<n>            n rounds of made-up scores: a ladder, a form line, a last match
##   disk                the career is saved and dropped from memory, as when the game is started again
##   disk2               the same, with the save from before it kept too (Restore last good save)
##   saves/<n>           saved n times, a round apart, the career still in memory (Settings' earlier saves)
##   none                no career and no save
##   broken, newer       a save that cannot be read; one from a newer version
##   made                a Club Forge club kept, and the save on disk is its career
##   forge/<what>        kept in the forge: club, player, both, none
## On the open screen:
##   splash              the boot splash: the ground and the board alone, on the splash's own colour
##   rects/<a>/<b>       prints where the named controls sit, for a gap or a target's size
##   note/<which>        the menu's line after a restore (restored) or a browser's refusal (storage)


static func _wait(walk: SceneTree, n: int) -> void:
	for i in n:
		await walk.process_frame


static func run(walk: SceneTree, state: String) -> void:
	var gs = walk.gs
	var p := state.split("/")
	match p[0]:
		"play": _play(walk, int(p[1]))
		"disk", "disk2":
			gs.delete_saved_career()
			for i in (2 if p[0] == "disk2" else 1):
				gs.save_career()
			gs.reset()
		"saves":
			gs.delete_saved_career()
			for i in int(p[1]):
				gs.save_career()
				_play(walk, 1)
			gs.save_career()
		"none":
			gs.delete_saved_career()
			gs.reset()
		"broken":
			gs.delete_saved_career()
			var f := FileAccess.open(gs.save_path, FileAccess.WRITE)
			f.store_string("not a career")
			f.close()
			gs.reset()
		"newer":
			gs.delete_saved_career()
			load("res://scripts/state/CareerSave.gd").write({}, gs._save_meta(), gs.save_path, 99)
			gs.reset()
		"made":
			_forge(gs, "club")
			var made: Dictionary = gs.forge_club()
			var meta: Dictionary = gs._save_meta()
			meta["club"] = made["code"]
			meta["club_name"] = made["name"]
			gs.delete_saved_career()
			load("res://scripts/state/CareerSave.gd").write(gs._save_state(), meta, gs.save_path)
			gs.reset()
		"forge": _forge(gs, p[1])
		"splash": await _splash(walk)
		"rects":
			for n in p.slice(1):
				var c := walk.scene.find_child(n, true, false) as Control
				print("RECT %s %s" % [n, c.get_global_rect() if c != null else "none"])
		"measure":
			for sc in walk.scene.find_children("*", "ScrollContainer", true, false):
				var kid := (sc as ScrollContainer).get_child(0) as Control
				print("SCROLL %s %s: holds %s, needs %s, bar %s" % [sc.name, (sc as Control).size, kid.size, kid.get_combined_minimum_size(),
						(sc as ScrollContainer).get_v_scroll_bar().visible])
				for c in kid.get_children():
					print("   %s %s at %s needs %s" % [c.name, (c as Control).size, (c as Control).position, (c as Control).get_combined_minimum_size()])
		"note":
			if p[1] == "restored":
				walk.scene._restore_note = "Last good save restored."
				walk.scene._render()
			else:
				walk.scene._on_storage_answer("refused")
			await _wait(walk, 6)


## Keeps a club and/or a player in the forge, or empties it.
static func _forge(gs, what: String) -> void:
	var Forge = load("res://scripts/sim/ClubForge.gd")
	gs.set_forge_club({})
	gs.set_forge_player({})
	if what in ["club", "both"]:
		for loc in Forge.locations():
			var spec: Dictionary = Forge.preset(loc)
			if spec.is_empty() or str(loc.get("place", "")).length() > 12:
				continue
			spec.merge({"name": str(loc["place"]) + " Rovers", "short": "Rovers", "code": str(loc["place"]).substr(0, 3).to_upper(),
					"location": str(loc["id"]), "ground": str(Forge.grounds(loc)[0])})
			if Forge.club_problem(spec) == "" and str(spec["design"]) != "plain":
				gs.set_forge_club(spec)
				print("FORGED ", spec)
				break
	if what in ["player", "both"]:
		gs.set_forge_player({"first": "Jarrod", "last": "Whitfield", "nickname": "Whitto", "role": "FWD", "height_cm": 185,
				"style": "small_forward", "strengths": ["goalkicking"], "weaknesses": ["kicking"], "foot": "L", "dna": []})


## `n` rounds of made-up scores, my club winning more than it loses.
static func _play(walk: SceneTree, n: int) -> void:
	var gs = walk.gs
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var s = gs.season
	for i in n:
		var played := []
		for m in s.fixture[s.round_index]:
			var home := str(m["home"])
			var away := str(m["away"])
			var a := rng.randi_range(58, 118)
			var b := rng.randi_range(55, 112)
			var mine := 0 if home == gs.my_club else (1 if away == gs.my_club else -1)
			if mine >= 0:
				var win := i % 4 != 1
				var gap := rng.randi_range(3, 40)
				var pts := [80 + (gap if win else 0), 80 + (0 if win else gap)]
				a = pts[mine]
				b = pts[1 - mine]
			elif a == b:
				a += 1
			var res := {"home": home, "away": away, "score": [a, b], "winner": 0 if a > b else 1, "margin": absi(a - b),
					"round": s.round_index + 1, "label": s.round_label(s.round_index), "players": {}, "goals": [a / 7, b / 7],
					"behinds": [a - a / 7 * 6, b - b / 7 * 6]}
			s.record_regular(res)
			played.append(res)
			if mine >= 0:
				gs.last_match = res
		s.results.append(played)
		gs.last_results = played
		s.round_index += 1
		s.recalc_ladder()
	gs.week_events = []


## The boot splash, for a square window: the menu's ground and its board alone, painted on the colour
## the engine puts round the picture and melting into it at every edge. Last in a walk: it repaints
## the page's colour.
static func _splash(walk: SceneTree) -> void:
	const SIDE := 410
	for c in walk.scene.get_children():
		if c is CanvasItem:
			(c as CanvasItem).hide()
	walk.root.content_scale_size = Vector2i(SIDE, SIDE)
	await _wait(walk, 12)
	var paint: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	print("SPLASH view %s, colour %s, the cover's %s" % [walk.root.get_visible_rect().size, paint.to_html(false), UiKit.PANEL_ALT.to_html(false)])
	UiKit.BG = paint
	var page := Control.new()
	page.name = "Splash"
	page.size = Vector2(SIDE, SIDE)
	page.clip_contents = true
	walk.scene.add_child(page)
	var ground: Control = load("res://scripts/ui/DuskGround.gd").hang(330.0, UiKit.team_button())
	ground.position = Vector2(0.0, 18.0)
	ground.size = Vector2(SIDE, 330.0)
	page.add_child(ground)
	var edge := Control.new()
	edge.size = page.size
	var clear := Color(paint, 0.0)
	edge.draw.connect(func() -> void:
		edge.draw_rect(Rect2(0, 0, SIDE, 18.5), paint)
		for band in [[Vector2(0, 18), Vector2(SIDE, 18), Vector2(SIDE, 64), Vector2(0, 64)],
				[Vector2(0, SIDE - 2), Vector2(SIDE, SIDE - 2), Vector2(SIDE, SIDE - 66), Vector2(0, SIDE - 66)],
				[Vector2(2, 0), Vector2(2, SIDE), Vector2(66, SIDE), Vector2(66, 0)],
				[Vector2(SIDE - 2, 0), Vector2(SIDE - 2, SIDE), Vector2(SIDE - 66, SIDE), Vector2(SIDE - 66, 0)]]:
			edge.draw_polygon(PackedVector2Array(band), PackedColorArray([paint, paint, clear, clear]))
		for side in [Rect2(0, 0, 2, SIDE), Rect2(SIDE - 2, 0, 2, SIDE), Rect2(0, SIDE - 2, SIDE, 2)]:
			edge.draw_rect(side, paint))
	page.add_child(edge)
	await _wait(walk, 8)
