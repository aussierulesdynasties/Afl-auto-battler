extends SceneTree
## The season posters (SeasonPoster.gd) where they hang: the Club Almanac's row of them, one opened, and the
## Season review's own page, after six seasons at one club, a different finish each. The matches are made
## up (tests/made_season.gd); every page and poster is then the game's own. Needs a real renderer and the
## 3D footballers:
##   godot --path . --script tools/visual/capture_season_posters.gd -- --out /tmp/posters [--club FRE] [--pc]
## Writes <out>_<what>.png.

const Made := preload("res://tests/made_season.gd")
## The years, oldest first: where the club ranks among them all,
## and the final it went out in ("" its first, "flag" none lost).
const YEARS := [[2026, 18, ""], [2027, 13, ""], [2028, 9, ""], [2029, 4, "PF"], [2030, 2, "GF"], [2031, 1, "flag"]]

var out := "/tmp/posters"
var club := "FRE"
var pc := false
var gs: Node
var dice := RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 8) -> void:
	for i in range(n):
		await process_frame


func _shot(what: String) -> void:
	await _wait(6)
	# A poster still being drawn is waited for.
	var guard := 0
	while guard < 9000 and _drawing():
		guard += 1
		await process_frame
	await _wait(6)
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("%s_%s.png" % [out, what])
	print("wrote ", what)


## A made-up result: the better placed club mostly wins, and the club's own finals go as planned.
func _result(m: Dictionary, order: Array, ends: String) -> Dictionary:
	var h := str(m["home"])
	var a := str(m["away"])
	var gap := order.find(a) - order.find(h)
	var home := dice.randf() < 1.0 / (1.0 + exp(-gap * 0.22))
	if m.has("tag") and club in [h, a]:
		home = (h == club) == (ends == "flag" or (ends != "" and str(m["tag"]).left(2) != ends))
	var lost := [dice.randi_range(6, 12), dice.randi_range(5, 12)]
	var won := [lost[0] + dice.randi_range(1, 6), lost[1] + dice.randi_range(-3, 5)]
	var two := [won, lost] if home else [lost, won]
	return {"home": h, "away": a, "goals": [two[0][0], two[1][0]], "behinds": [two[0][1], two[1][1]],
			"score": [two[0][0] * 6 + two[0][1], two[1][0] * 6 + two[1][1]]}


## Who won what in a made-up season, from the club's own list.
func _awards(e: Dictionary) -> Dictionary:
	var db := root.get_node("GameDB")
	var men: Array = gs.my_list.duplicate()
	men.sort_custom(func(a, b): return int(a["num"]) < int(b["num"]))
	var row := func(p: Dictionary, more: Dictionary) -> Dictionary:
		var r := {"id": str(p["id"]), "name": db.player_display_name(p), "club": club}
		r.merge(more)
		return r
	e["bf"] = [row.call(men[dice.randi_range(0, 9)], {})]
	e["season_hero"] = [row.call(men[dice.randi_range(0, 12)], {"count": dice.randi_range(3, 6)})]
	e["goalkicker"] = row.call(men[dice.randi_range(12, 24)], {"goals": dice.randi_range(31, 58)})
	var other := "CAR" if club != "CAR" else "SYD"
	var star: Dictionary = gs.season.lists[other][dice.randi_range(0, 9)]
	e["brownlow"] = [{"id": str(star["id"]), "name": db.player_display_name(star), "club": other}]
	var won := str(e.get("premier", ""))
	if gs.season.lists.has(won):
		var best: Dictionary = gs.season.lists[won][dice.randi_range(0, 9)]
		e["norm_smith"] = [{"id": str(best["id"]), "name": db.player_display_name(best), "club": won}]
	return e


## The light crossing the opened premiers' poster, a picture a step, when --film asks for it: the last one
## kept is the light halfway.
func _film(size: String) -> void:
	await _shot(size + "_open_still")
	var large := root.find_child("SeasonPosterLarge", true, false) as Control
	var shine := (large.material as ShaderMaterial).duplicate()
	large.material = shine
	for n in (48 if "--film" in OS.get_cmdline_user_args() else 0):
		shine.set_shader_parameter("at", lerpf(-0.35, 1.35, n / 47.0))
		await _wait(2)
		root.get_viewport().get_texture().get_image().save_png("%s_film_%02d.png" % [out, n])
	shine.set_shader_parameter("at", 0.55)


func _drawing() -> bool:
	var frames = load("res://scripts/ui/SeasonPosterFrame.gd")
	if is_instance_valid(frames.drawer):
		return true
	for c in root.find_children("*", "Control", true, false):
		if c.get_script() == frames and c.picture == null and c.is_visible_in_tree() \
				and root.get_visible_rect().intersects(c.get_global_rect()):
			return true
	return false


func _scene(path: String) -> Node:
	if current_scene != null:
		current_scene.queue_free()
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _wait(12)
	return scene


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		match args[i]:
			"--out":
				out = args[i + 1]
			"--club":
				club = args[i + 1]
			"--pc":
				pc = true
	await process_frame
	gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_posters.save"
	gs.settings_path = "user://capture_settings.cfg"
	root.size = Vector2i(120, 180)
	gs.replay_seed = 77
	var poster = load("res://scripts/ui/SeasonPoster.gd")
	var wall = load("res://scripts/ui/SeasonPosterWall.gd")
	dice.seed = 9
	var pages := []
	for y in YEARS:
		gs.reset()
		gs.career_seed = 77
		gs.start_season(club, root.get_node("GameDB").club_list(club))
		gs.coach_name = "Dan Mercer"
		gs.season_year = int(y[0])
		var order: Array = gs.season.ladder.keys()
		order.sort()
		order.erase(club)
		order.insert(int(y[1]) - 1, club)
		Made._play(gs.season, _result.bind(order, str(y[2])))
		gs.call("_close_season_awards")
		pages.append(_awards(gs.almanac.back()))
		print(y, " ", pages.back()["finals_text"], " | ", " ".join(poster.lines(pages.back())))
	gs.almanac = pages
	gs.season_awards["presentation_seen"] = true
	gs.set("tips_on", false)
	# Each is drawn once in a small window first: the pages then only show them.
	for e in pages:
		var frame: Control = load("res://scripts/ui/SeasonPosterFrame.gd").new(e, 120.0)
		root.add_child(frame)
		await frame.shown
		frame.queue_free()
	var px := Vector2i(1440, 900) if pc else Vector2i(390, 844)
	root.content_scale_factor = 1.0 if pc else 2.0
	root.size = px if pc else px * 2
	DisplayServer.window_set_size(root.size)
	var size := "pc" if pc else "phone"
	var review := await _scene("res://scenes/SeasonReviewScene.tscn")
	load("res://scripts/ui/FirstVisitIntro.gd").close_open(review)
	await _shot(size + "_review")
	review.set("_view", "poster")
	review.call("_build")
	await _shot(size + "_review_poster")
	var almanac := await _scene("res://scenes/AlmanacScene.tscn")
	await _shot(size + "_almanac")
	for i in [0, 3]:
		wall.open(almanac, load("res://scripts/sim/Almanac.gd").rows(gs.almanac, gs.honour_roll), i, almanac._about)
		if i == 0:
			await _film(size)
		await _shot("%s_open_%d" % [size, i])
	quit()
