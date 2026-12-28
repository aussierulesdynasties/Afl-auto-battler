extends RefCounted
## Opens one man's profile over the screen (ui_walk --prep). run(walk, state):
##   man/<name_with_underscores>   his profile, with My list's action when he is ours
##   run/<name>                    the same with Team selection's action
##   worn/<name>                   he is worn out, unhappy and out of form
##   out/<name>                    he is out three weeks
##   close                         the profile goes
static func run(walk: SceneTree, state: String) -> void:
	var what := state.get_slice("/", 0)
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
	if man.is_empty():
		print("MISSING man ", who)
		return
	if what == "worn":
		man["workload"] = 82.0
		man["morale"] = 31
		var f: Dictionary = gs.form_log.get(str(man["id"]), {})
		print("FORM ", f)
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
