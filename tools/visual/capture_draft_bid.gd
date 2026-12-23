extends SceneTree
## Row 214 part C: the National Draft's bid sheet as the game deals it, for the
## director's look. Needs a real renderer:
##   godot --path . --script tools/visual/capture_draft_bid.gd -- --out /tmp/bid [--size 390x844]
##         [--seed 2027] [--clubs GCS,SYD]
## For each club in turn: a seeded career's first season played through the
## shipped code, the off-season opened, the National Draft begun on its screen
## (the recruiting panel closed by a tap, our picks made with Pick for me),
## until a rival's bid on one of our father-son or academy prospects puts the
## bid sheet up. Nothing is planted: a club whose prospect no rival bids on is
## skipped. Writes <out>_<club>_open.png, _meeting.png and <out>_<club>.png.

var W := 390
var H := 844


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "/tmp/bid"
	var seed := 2027
	var clubs: Array = ["GCS", "SYD", "BRL", "GWS"]
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		match str(a[i]):
			"--out":
				out = str(a[i + 1])
			"--seed":
				seed = int(a[i + 1])
			"--clubs":
				clubs = Array(str(a[i + 1]).split(","))
			"--size":
				var wh := str(a[i + 1]).split("x")
				W = int(wh[0])
				H = int(wh[1])
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var moves: GDScript = load("res://scripts/state/ClubMoves.gd")
	state.autosave_enabled = false
	state.save_path = "user://capture_bid.save"
	state.settings_path = "user://capture_bid_settings.cfg"
	root.size = Vector2i(W, H)
	DisplayServer.window_set_size(Vector2i(W, H))
	for club in clubs:
		var t0 := Time.get_ticks_msec()
		state.reset()
		for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
			state.set_setting("seen_%s_intro" % key, true)
		state.replay_seed = seed
		state.start_season(str(club), db.club_list(str(club)))
		var guard := 0
		while not state.season.is_season_over() and not state.is_sacked() and guard < 60:
			guard += 1
			state.advance()
		moves.settle_letter(state)
		if not state.offseason_open():
			state.open_offseason()
		if not state.begin_intake_draft():
			print("SKIP %s: no National Draft" % club)
			continue
		var d = state.draft
		var ours: Array = []
		for id in d.bid_ties:
			if str(d.bid_ties[id]["club"]) == str(club):
				ours.append(id)
		print("CLUB %s season %.0f s, our tied prospects %s" % [club, (Time.get_ticks_msec() - t0) / 1000.0, str(ours)])
		if ours.is_empty():
			continue
		# The draft screen opens at the draft's start, as in play: the panel
		# meets first (captured), a finger closes it, and the screen runs the
		# rivals itself; Pick for me makes our picks.
		var ui: Control = load("res://scenes/DraftScene.tscn").instantiate()
		root.add_child(ui)
		for i in range(30):
			await process_frame
		_shot("%s_%s_open.png" % [out, club])
		var shown := false
		for frame in range(6000):
			await process_frame
			var sheet: Control = ui.find_child("DraftBid", true, false)
			if sheet != null and sheet.is_visible_in_tree():
				shown = true
				break
			var done: Button = ui.find_child("MeetingDone", true, false)
			if done != null and done.is_visible_in_tree():
				for i in range(20):
					await process_frame
				_shot("%s_%s_meeting.png" % [out, club])
				done.emit_signal("pressed")
				continue
			if d.is_finished():
				break
			if d.is_user_turn() and not d.bid_waiting() and frame % 60 == 59:
				var me: Button = ui.find_child("PickForMe", true, false)
				if me != null and not me.disabled:
					me.emit_signal("pressed")
		if not shown:
			_shot("%s_%s_end.png" % [out, club])
			print("SKIP %s: no rival bid on our prospects (pick %d, finished %s, bids %s)" % [club, d.pick_index + 1,
					str(d.is_finished()), str(d.bids)])
			ui.queue_free()
			await process_frame
			continue
		print("BID %s" % str(d.pending_bid))
		for i in range(20):
			await process_frame
		_shot("%s_%s.png" % [out, club])
		ui.queue_free()
		await process_frame
		quit(0)
		return
	print("NO BID in %s" % str(clubs))
	quit(1)


func _shot(path: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(path)
	print("wrote ", path)
