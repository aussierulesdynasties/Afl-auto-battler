extends RefCounted
## Opens one man's profile over the screen (ui_walk --prep). run(walk, state):
##   man/<name_with_underscores>   his profile, with My list's action when he is ours
##   run/<name>                    the same with Team selection's action
##   worn/<name>                   he is worn out, unhappy and out of form
##   sour/<name>                   his opinion of you is under 50
##   out/<name>                    he is out three weeks
##   kid/one                       the first draft prospect, with no club
##   close                         the profile goes
static func run(walk: SceneTree, state: String) -> void:
	var what := state.get_slice("/", 0)
	var said = walk.root.find_child("TraitInfo", true, false)
	if said != null:
		said.free()
	if what == "tap":   # a real press and release on the plate of that DNA
		var plate = walk.root.find_child("DNA_" + state.get_slice("/", 1), true, false)
		if plate == null:
			print("MISSING plate ", state)
			return
		for down in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			ev.position = plate.get_global_rect().get_center()
			ev.global_position = ev.position
			walk.root.push_input(ev, true)
			await walk.process_frame
		for i in 30:
			await walk.process_frame
		return
	var old = walk.root.find_child("PlayerProfile", true, false)
	if old != null:
		old.free()
	if what == "close":
		return
	var gs = walk.root.get_node("GameState")
	var db = walk.root.get_node("GameDB")
	var who := state.get_slice("/", 1).replace("_", " ")
	var man: Dictionary = {}
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			if db.player_display_name(p) == who:
				man = p
	if what == "kid":
		var kids: Array = gs._open_class(gs.season_year)
		if kids.is_empty():
			kids = load("res://scripts/sim/Prospects.gd").generate_class(gs.season_year + 1)
		man = kids[0]
		print("KID ", man.get("club"), " ", man.get("name"))
	if man.is_empty():
		print("MISSING man ", who)
		return
	# ui_walk gives the first of the list three pretend games, which ends his record of best games: put back.
	if man.get("highs") is Dictionary:
		man["highs"]["full"] = true
	if what == "worn":
		man["workload"] = 82.0
		man["morale"] = 31
		var f: Dictionary = gs.form_log.get(str(man["id"]), {})
		print("FORM ", f)
	if what == "sour":   # you called him out in the press: his opinion under 50
		var tr = load("res://scripts/sim/Trust.gd")
		tr.change(gs.relations, tr.player_key(str(man["id"])), -30, "You called him out in the press", gs.season_year, "Round 6")
	if what == "out":
		man["injury_weeks"] = 3
		man["injury_kind"] = "hamstring"
	var acts := []
	if not gs.list_player(str(man["id"])).is_empty():
		acts = [{"name": "Untouchable", "label": "Mark untouchable", "detail": "Rivals stop asking for him in trade talks.", "run": func(): pass}]
	if what == "run":
		acts = [{"name": "BackRun", "label": "Back him for 3 games", "detail": "He holds his spot for 3 games and his morale lifts. Drop him before then and he takes it harder.", "run": func(): pass}]
	load("res://scripts/ui/PlayerSheet.gd").open(walk.current_scene, man, Callable(), acts)
	for i in 30:
		await walk.process_frame
