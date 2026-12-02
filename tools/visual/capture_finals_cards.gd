extends SceneTree
## The finals and Grand Final cards on the hub, one image each, at phone size. Needs a real renderer:
##   godot --path . --script tools/visual/capture_finals_cards.gd -- --out /tmp/finals --club FRE \
##       [--only id,id] [--size 1920x1080] [--seed 21] [--tries 6]
## Real game screens (director, 2026-12-02: "to avoid this confusion, make it a rule you have to use
## real game screens in all look sheets"; tools/visual/real_deal.gd). A seeded career plays its
## season through to the Grand Final. Each week the hub would show, a card the deck's own rules
## would deal is filmed, about the player they pick (the game's own copy when it dealt it that
## week). Nothing is set by hand: not the ladder, the bracket, the honour roll or a player's facts.
## A card this season never deals is tried in the next seed's career (up to --tries); one never
## dealt is reported, not faked.
## Writes <out>_<card id>_<r22 or fw3>_<club>.png (rN: round N; fwN: finals week N, 5 the Grand Final).

const IDS := ["finals_in", "finals_gone", "finals_last_season", "finals_first_final", "finals_week_off",
		"finals_second_chance", "finals_fitness_test", "finals_family_tickets", "finals_club_greats",
		"finals_captain_last_word", "gf_the_opponent", "gf_last_game", "gf_debut_year",
		"gf_racing_the_clock", "gf_milestone", "gf_week"]

var W := 390
var H := 844


func _initialize() -> void:
	_run.call_deferred()


func _shot(path: String) -> void:
	for i in range(30):
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(path)
	print("wrote ", path)


## A new seeded career for `club`, at the start of its first season.
func _career(state, db, club: String, seed: int) -> void:
	seed(seed)
	state.reset()
	state.set_setting("seen_weekly_loop_intro", true)
	state.set_setting("seen_training_intro", true)
	state.set_setting("seen_season_stats_intro", true)
	state.career_seed = seed
	state.replay_seed = seed
	state.start_season(club, db.club_list(club))


## Where the season stands: "r22" in the home and away, "fw3" in the finals.
func _when(state) -> String:
	if state.season.is_regular_done():
		return "fw%d" % int(state.season.finals.get("week", 0))
	return "r%d" % load("res://scripts/state/ClubStories.gd").week_in_season(state)


## The hub showing `card` as this week's event. The week's own events come back afterwards, so
## the career plays on as the game dealt it.
func _film(state, card: Dictionary, path: String) -> void:
	var own: Array = state.week_events
	var conference: Dictionary = state.media_conference
	state.media_conference = {}
	state.week_events = [card]
	var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	for i in range(90):
		await process_frame
	var node: Control = hub.find_child("WeekEvent", true, false)
	var sc := node.get_parent() if node != null else null
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc != null:
		(sc as ScrollContainer).ensure_control_visible(node)
		for i in range(6):
			await process_frame
	await _shot(path)
	hub.queue_free()
	for i in range(2):
		await process_frame
	state.week_events = own
	state.media_conference = conference


func _run() -> void:
	var out := "/tmp/finals"
	var club := "FRE"
	var only := []
	var seed := 21
	var tries := 6
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		match str(a[i]):
			"--out": out = str(a[i + 1])
			"--club": club = str(a[i + 1])
			"--only": only = Array(str(a[i + 1]).split(","))
			"--seed": seed = int(a[i + 1])
			"--tries": tries = int(a[i + 1])
			"--size":
				W = int(str(a[i + 1]).split("x")[0])
				H = int(str(a[i + 1]).split("x")[1])
	await process_frame
	var Real = load("res://tools/visual/real_deal.gd")
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	state.autosave_enabled = false
	state.save_path = "user://capture_finals.save"
	state.settings_path = "user://capture_finals_settings.cfg"
	load("res://scripts/sim/StoryDeck.gd").reload()
	DisplayServer.window_set_size(Vector2i(W, H))
	root.size = Vector2i(W, H)
	for i in range(3):
		await process_frame
	# A PC window is laid out at its desktop density, as the game does (capture_story_card).
	var layout = root.get_node("ScreenLayout")
	layout.ui_scale = 1.0 / maxf(1.0, layout.desktop_density(Vector2(root.size), DisplayServer.screen_get_scale(),
			DisplayServer.screen_get_dpi() if OS.get_name() == "Windows" else 0))
	layout._update_scale()
	for i in range(10):
		await process_frame
	var left: Array = IDS.duplicate() if only.is_empty() else only.duplicate()
	for t in range(tries):
		if left.is_empty():
			break
		_career(state, db, club, seed + t)
		print("career %s, seed %d: looking for %s" % [club, seed + t, ", ".join(left)])
		for week in range(40):
			var sea = state.season
			if sea == null or sea.is_season_over():
				break
			# Out of the finals race: the game deals this club no more finals cards this season.
			if sea.is_regular_done() and not ["alive", "bye"].has(state.my_finals_status()):
				print("  %s out of the finals at %s" % [club, _when(state)])
				break
			for id in left.duplicate():
				var got: Dictionary = Real.subject(state, str(id))
				if got.is_empty():
					continue
				var card := {}
				for e in state.week_events:
					if str((e as Dictionary).get("tid", "")) == str(id):
						card = e
				if card.is_empty():
					card = Real.card(state, str(id), got)
				if card.is_empty():
					continue
				var who: Dictionary = state.list_player(str(got["id"])) if got.has("id") else {}
				print("  dealt %s at %s to %s" % [id, _when(state), db.player_display_name(who) if not who.is_empty() else "the club"])
				await _film(state, card, "%s_%s_%s_%s.png" % [out, id, _when(state), club])
				left.erase(id)
			if left.is_empty():
				break
			state.advance()
	for id in left:
		push_error("capture_finals_cards: the game never dealt %s to %s in %d seasons from seed %d (try another --seed or --club)" \
				% [id, club, tries, seed])
	quit(0)
