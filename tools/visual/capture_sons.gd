extends SceneTree
## Sons who remember how you treated their dads (Sons.gd): the bitter card, the grateful card and the
## bitter son's page before his draft. A made-up dad and son are put on a career's own kids; the text
## and figures are the game's. Needs a real renderer and a saved career some seasons in:
##   godot --path . --script tools/visual/capture_sons.gd -- --save /path/career.save --out /tmp/sons
## Writes <out>_<name>.png, one phone screen each.

const W := 390
const H := 844


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 10) -> void:
	for i in range(n):
		await process_frame


func _shot(path: String) -> void:
	await _wait()
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(path)
	print("wrote ", path)


func _run() -> void:
	var out := "/tmp/sons"
	var save := ""
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
		elif str(a[i]) == "--save":
			save = str(a[i + 1])
	await process_frame
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.settings_path = "user://capture_sons.cfg"
	gs.save_path = "user://capture_sons.save"
	DirAccess.copy_absolute(save, ProjectSettings.globalize_path("user://capture_sons.save"))
	if not gs.load_career():
		print("the save does not load")
		quit(1)
		return
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		gs.set_setting("seen_%s_intro" % key, true)
	gs.tutorials = false
	DisplayServer.window_set_size(Vector2i(W, H) * 2)
	root.content_scale_factor = 2.0
	root.size = Vector2i(W, H) * 2   # twice the size, for sharp words
	await _wait(3)
	gs.season_wrap = {}
	if gs.preseason_active():
		gs.preseason = {}
	var sons = load("res://scripts/state/Sons.gd")
	var stories = load("res://scripts/state/ClubStories.gd")
	var club := str(gs.my_club)
	var year := int(gs.season_year)
	var dads := {
		"bad": ["Col Brandt", "delisted", {"o": 24, "you": true, "marks": [[-20, "You left him out of the final", year - 9, "Grand Final"]]}],
		"good": ["Dan Rourke", "retired", {"o": 76, "you": true, "flags": [year - 11]}]}
	for id in dads:
		gs.departed_names[id] = {"generic_name": dads[id][0], "club": club, "age": 44.0, "year": year}
		load("res://scripts/sim/Departures.gd").add(gs.career_facts, id, year - 9, "", club, dads[id][1], "",
				{"coach": "you", "view": dads[id][2]})
	var kids := []
	for p in gs.my_list:
		if bool(p.get("generated", false)) and int(p.get("drafted_year", 0)) == year - 1 \
				and int(p.get("injury_weeks", 0)) <= 0 and not p.has("family"):
			kids.append(p)
	print("our kids ", kids.size())
	for row in [["son_bitter", "Tom Brandt", "bad"], ["son_grateful", "Jack Rourke", "good"]]:
		var p: Dictionary = kids.pop_front()
		_name(gs, p, row[1], row[2], club)
		p["drafted_club"] = club
		sons.class_in(gs, [p])
		gs.media_conference = {}
		gs.week_events = [stories.card_for(gs, row[0], p)]
		load("res://scripts/sim/Council.gd").pitch_cards(gs, gs.week_events)
		var old := root.get_tree().current_scene
		if old != null:
			old.queue_free()
		var scene: Node = load("res://scenes/HubScene.tscn").instantiate()
		root.add_child(scene)
		root.get_tree().current_scene = scene
		await _wait(80)
		await _shot("%s_%s.png" % [out, row[0]])
	# The bitter son's page, before his draft.
	for p in gs.draftee_pool:
		if bool(p.get("generated", false)) and int(p.get("draft_year", 0)) == year and not p.has("family"):
			_name(gs, p, "Tom Brandt", "bad", club)
			sons.class_in(gs, [p])
			load("res://scripts/ui/PlayerSheet.gd").open(root.get_tree().current_scene, p)
			await _wait(40)
			var said := root.find_child("ProfileSon", true, false) as Control
			if said != null:
				var up := said.get_parent()
				while up != null and not (up is ScrollContainer):
					up = up.get_parent()
				if up != null:
					(up as ScrollContainer).ensure_control_visible(said)
					await _wait(4)
					(up as ScrollContainer).scroll_vertical += 160
			await _shot(out + "_page.png")
			break
	quit(0)


func _name(gs, p: Dictionary, name: String, dad: String, club: String) -> void:
	p["generic_name"] = name
	p["name"] = name
	p.erase("family_real_last")
	p["family"] = [{"relation": "son of", "id": dad, "club": club, "former": true}]
	p["tied_club"] = club
	p["tied_type"] = "FS"
	gs.relations.erase("p:" + str(p["id"]))
