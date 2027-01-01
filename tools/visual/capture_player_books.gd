extends SceneTree
## Retired players' books about the coach they had (PlayerBooks.gd) on a phone: the news of a bitter, a
## kind and a funny one by made-up players, the news of a real player's, and the card after the bitter one.
## The men's careers under you are staged; every word is the game's. Needs a real renderer:
##   godot --path . --script tools/visual/capture_player_books.gd -- --out /tmp/books [--club CAR]
## Writes <out>_<what>.png, one phone screen each.

const W := 390
const H := 844

var out := "/tmp/books"
var gs: Node
var books: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 8) -> void:
	for i in range(n):
		await process_frame


func _shot(what: String) -> void:
	await _wait(20)
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("%s_%s.png" % [out, what])
	print("wrote ", what)


func _hub(find := "") -> Node:
	var old := root.get_tree().current_scene
	if old != null:
		old.queue_free()
	var scene: Node = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(scene)
	root.get_tree().current_scene = scene
	for i in range(300):
		await process_frame
		if i > 30 and (find == "" or root.find_children(find, "", true, false).any(func(c): return c is Control and c.is_visible_in_tree())):
			break
	return scene


## This pre-season with `b` the book due, its news on the news page and its card if it has one.
func _book(what: String, name: String, b: Dictionary) -> void:
	var first := name.get_slice(" ", 0)
	gs.departed_names["shot"] = {"real_name": name if bool(b.get("real", false)) else "", "generic_name": name, "first": first, "last": name.substr(first.length() + 1)}
	var full := {"id": "shot", "real": false, "end": 2032, "out": 2034, "coach": "you", "club": str(gs.my_club), "games": 140, "flags": [], "feel": 50,
			"marks": [], "gone": [], "finals": [], "total": 160, "goals": 80, "whole": true, "clubs": 1, "hurt": ["", 0], "no_flag": false, "mates": []}
	full.merge(b, true)
	gs.player_books = {"shelf": {"shot": full}}
	gs.news = []
	gs.week_events = []
	gs.coach_arcs["nemesis"] = {}
	gs.preseason = {}
	gs.season_year = 2034
	gs.open_preseason(false)
	gs.news = gs.news.filter(func(n): return str(n["kind"]) == "player_book")
	# The hub goes straight to the pre-season while it is open: the news is read with it set aside.
	var open: Dictionary = gs.preseason
	var cards: Array = gs.week_events
	gs.preseason = {"year": 2034, "done": true}
	gs.week_events = []
	var hub := await _hub()
	hub.call("_show_news")
	await _shot(what)
	gs.preseason = open
	gs.week_events = cards
	if gs.preseason_stop() == "story":
		await _hub("PreSeasonCards")
		await _shot(what + "_card")


func _run() -> void:
	var club := "CAR"
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
		elif str(a[i]) == "--club":
			club = str(a[i + 1])
	await process_frame
	gs = root.get_node("GameState")
	books = load("res://scripts/state/PlayerBooks.gd")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_player_books.save"
	gs.settings_path = "user://capture_player_books.cfg"
	gs.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		gs.set_setting("seen_%s_intro" % key, true)
	DisplayServer.window_set_size(Vector2i(W, H) * 2)
	root.content_scale_factor = 2.0
	root.size = Vector2i(W, H) * 2   # twice the size, for sharp words
	gs.career_seed = 7
	gs.start_season(club, root.get_node("GameDB").club_list(club))
	gs.tutorials = false
	var mate := str(gs.my_list[3]["id"])
	await _book("bitter", "Lachie Brandt", {"feel": 20, "finals": [[2031, "Grand Final", "you", false]], "mates": [mate]})
	await _book("kind", "Toby Raines", {"feel": 85, "pick": [58, 2026], "flags": [2031], "mates": [mate],
			"marks": [[10, "You kept him in when the papers wanted him out", 2029, "Round 9"]]})
	await _book("funny", "Mitch Sorrell", {"goals": 3, "total": 214})
	await _book("real", "Patrick Cripps", {"real": true, "feel": 82, "flags": [2029, 2031]})
	quit(0)
