extends SceneTree
## One story card on the hub (data/stories), on a phone, for the director's
## look: the card as it asks, then after its first answer. Seeded; never
## touches a real save. The game deals each card (tools/visual/real_deal.gd): the save
## plays on a week at a time (up to --weeks, 26) until the deck's own rules would deal it,
## and it is about the player they pick. Nothing is forced onto a player.
##   godot --path . --script tools/visual/capture_story_card.gd -- --out PREFIX \
##       [--cards training_kid_pushing,health_pulled_up_sore] [--club COL] [--seed 2031] [--size 390x844] [--choice 0] [--weeks 26]
##       [--text-size standard|largest]
## Writes <prefix>_<card>_card.png and <prefix>_<card>_answered<choice>.png for each card.

var W := 390
var H := 844
var CHOICE := 0
var WEEKS := 26
var TEXT := "standard"


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _run() -> void:
	var out := "story"
	var ids := "training_kid_pushing"
	var club := "COL"
	var seed := 2031
	var cli := OS.get_cmdline_user_args()
	for i in range(cli.size() - 1):
		match str(cli[i]):
			"--out": out = str(cli[i + 1])
			"--cards": ids = str(cli[i + 1])
			"--club": club = str(cli[i + 1])
			"--seed": seed = int(cli[i + 1])
			"--choice": CHOICE = int(cli[i + 1])
			"--weeks": WEEKS = int(cli[i + 1])
			"--text-size": TEXT = str(cli[i + 1])
			"--size":
				var wh := str(cli[i + 1]).split("x")
				W = int(wh[0])
				H = int(wh[1])
	await process_frame
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_story.save"
	gs.settings_path = "user://capture_story.cfg"
	seed(seed)
	gs.reset()
	gs.career_seed = seed
	gs.replay_seed = seed
	gs.set_setting("seen_training_intro", true)
	gs.set_setting("seen_season_stats_intro", true)
	gs.set_setting("seen_weekly_loop_intro", true)
	gs.set_text_size(TEXT)  # the Options text size a player picks
	load("res://scripts/sim/StoryDeck.gd").reload()
	gs.start_season(club, db.club_list(club))
	for i in range(3):
		gs.advance()
	# The canvas a player's screen gives the game (390x844 on a phone, 1280x720 on a PC):
	# ScreenLayout would scale it by this machine's display density, so undo that.
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(W, H))
	for i in range(10):
		await process_frame
	var layout = root.get_node("ScreenLayout")
	layout.ui_scale = 1.0 / maxf(1.0, layout.desktop_density(Vector2(root.size), DisplayServer.screen_get_scale(),
			DisplayServer.screen_get_dpi() if OS.get_name() == "Windows" else 0))
	layout._update_scale()
	for i in range(10):
		await process_frame
	print("canvas ", root.get_visible_rect().size)
	var Real = load("res://tools/visual/real_deal.gd")
	for tid in ids.split(","):
		gs.media_conference = {}
		# Real game screens (director, 2026-12-02; tools/visual/real_deal.gd): the game deals the
		# card, this week or a later one, to the player its own rules pick. One it never deals in
		# this career is not filmed.
		var got: Dictionary = Real.until_dealt(gs, str(tid), WEEKS)
		# The weeks it played may leave a press conference waiting, which the hub
		# shows over the card: the coach skips it first (its Skip button).
		if gs.media_conference_pending():
			gs.skip_media_conference()
		if got.is_empty():
			push_error("capture_story_card: the game does not deal %s in this career within %d weeks (try another --seed or --club)" % [tid, WEEKS])
			continue
		var who: Dictionary = gs.list_player(str(got["id"])) if got.has("id") else {}
		var e: Dictionary = Real.card(gs, str(tid), got)
		if e.is_empty():
			push_error("capture_story_card: no card %s for this career" % tid)
			continue
		print("dealt %s in week %d to %s" % [tid, load("res://scripts/state/ClubStories.gd").week_in_season(gs), db.player_display_name(who) if not who.is_empty() else "the club"])
		gs.week_events = [e]
		var scene: Control = load("res://scenes/HubScene.tscn").instantiate()
		root.add_child(scene)
		await _frames(60)  # the hub fades its cards in: wait it out, or contrast cannot be judged
		await _show_card(scene)
		await _frames(30)
		root.get_viewport().get_texture().get_image().save_png("%s_%s_card.png" % [out, tid])
		# Row 167: the first choice's last chip (its Cost) tapped open, its sentence
		# under the chips, then shut again.
		# The card on screen is the hub's sheet over the list (EventSheet), a second
		# copy of the one in the list under it: tap the sheet's.
		var host: Node = scene.find_child("EventSheet", true, false)
		if host == null:
			host = scene
		var last: Button = null
		for k in range(12):
			var c: Button = host.find_child("EventChip_0_%d_%d" % [CHOICE, k], true, false)
			if c != null:
				last = c
		if last != null:
			last.emit_signal("pressed")
			await _frames(20)
			root.get_viewport().get_texture().get_image().save_png("%s_%s_chip.png" % [out, tid])
			last.emit_signal("pressed")
			await _frames(5)
		var whoid := str(who.get("id", ""))
		if str(tid) == "media_papers_again" and whoid != "":
			print("ROLE before: home ", who.get("role", ""), " line ", gs._line_of(gs.current_side(), whoid), " trial ", gs.role_trial)
		var b = scene.find_child("Event_%d" % CHOICE, true, false)
		if b != null:
			b.emit_signal("pressed")
		if str(tid) == "media_papers_again" and whoid != "":
			print("ROLE after: line ", gs._line_of(gs.current_side(), whoid), " trial ", gs.role_trial)
		await _frames(60)
		await _show_card(scene)
		await _frames(30)
		root.get_viewport().get_texture().get_image().save_png("%s_%s_answered%d.png" % [out, tid, CHOICE])
		scene.queue_free()
		await _frames(2)
	quit()


func _show_card(scene: Control) -> void:
	var card = scene.find_child("WeekEvent", true, false)
	if card == null:
		return
	var n: Node = card.get_parent()
	while n != null and not (n is ScrollContainer):
		n = n.get_parent()
	if n != null:
		(n as ScrollContainer).ensure_control_visible(card)
	await _frames(40)

