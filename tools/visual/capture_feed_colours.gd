extends SceneTree
## Row 161: the match feed's colours (a goal in the colour of the club that
## kicked it, every other line grey). Plays a real live match at 8x and
## saves a frame when the game itself puts in the feed the first goal of ours,
## the first goal against, and the first other line after a goal. Nothing is
## forced into the feed. The 3D ground is on (Options: the player's own
## switch). Needs a real renderer (through gpu_slot.sh):
##   godot --path . --rendering-method gl_compatibility --script tools/visual/capture_feed_colours.gd -- \
##       --club RIC --size 390x844 --seed 2027 --out /tmp/feed_ric
## Writes <out>_ours.png, <out>_against.png, <out>_grey.png. Never touches a real save.


func _initialize() -> void:
	_run.call_deferred()


func _args() -> Dictionary:
	var out := {}
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var k := str(a[i])
		if k.begins_with("--"):
			var v := ""
			if i + 1 < a.size() and not str(a[i + 1]).begins_with("--"):
				v = str(a[i + 1])
				i += 1
			out[k.substr(2)] = v
		i += 1
	return out


func _run() -> void:
	await process_frame
	var a := _args()
	var out := str(a.get("out", "/tmp/feed"))
	var size_s := str(a.get("size", "390x844")).split("x")
	var w := int(size_s[0])
	var h := int(size_s[1])
	root.size = Vector2i(w, h)
	DisplayServer.window_set_size(Vector2i(w, h))
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_feed_colours.save"
	gs.settings_path = "user://capture_feed_colours.cfg"
	gs.tutorials = false
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		gs.set_setting("seen_%s_intro" % key, true)
	gs.replay_seed = int(str(a.get("seed", "2027")))
	var db = root.get_node("GameDB")
	var club := str(a.get("club", "RIC"))
	gs.reset()
	gs.start_season(club, db.club_list(club))
	gs.tutorials = false
	gs.set_match_3d_on(true)
	if not gs.prepare_interactive_match():
		print("CAPTURE FAIL: no live match")
		quit(1)
		return
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	for i in range(10):
		await process_frame
	var go := _go_on(m)
	if go == null:
		print("CAPTURE FAIL: no Start")
		quit(1)
		return
	go.pressed.emit()
	var pitch = m.get("_pitch")
	pitch.set_speed(8.0)
	var feed: Node = m.get("_feed")
	var want := {"good": "_ours", "bad": "_against", "grey": "_grey"}
	var rows_seen := 0
	var goals_seen := 0
	var guard := 0
	var max_frames := int(str(a.get("frames", "150000")))
	while not want.is_empty() and guard < max_frames:
		guard += 1
		await process_frame
		if guard % 300 == 0:
			print("PROGRESS frame %d, %d ms, minute %d, playing %s" % [guard, Time.get_ticks_msec(),
					int(m.get("_shown_min")), str(pitch.get("playing"))])
		# The first-time Momentum explainer: tapped away, as a player would.
		var ok: Button = m.find_child("MomentumInfoOk", true, false)
		if ok != null and ok.is_visible_in_tree():
			ok.pressed.emit()
		# A break or a coach's call stops play: carry on.
		if guard % 30 == 0 and not bool(pitch.get("playing")):
			var b := _go_on(m)
			if b != null:
				b.pressed.emit()
		var rows := feed.get_children().filter(func(c): return not c.is_queued_for_deletion())
		if rows.size() == rows_seen or rows.is_empty():
			rows_seen = rows.size()
			continue
		rows_seen = rows.size()
		var last: Node = rows[-1]
		var key := ""
		if str(last.get_meta("feed_kind", "")) == "goal":
			goals_seen += 1
			var tone := "good" if str(last.get_meta("club", "")) == club else "bad"
			if want.has(tone):
				key = str(want[tone])
				want.erase(tone)
		elif goals_seen > 0 and want.has("grey"):
			key = str(want["grey"])
			want.erase("grey")
		if key != "":
			# Let the row lay out and the feed scroll to it, then hold play still.
			var was: bool = pitch.get("playing")
			pitch.playing = false
			for i in range(20):
				await process_frame
			root.get_viewport().get_texture().get_image().save_png(out + key + ".png")
			print("CAPTURE %s%s.png | %dx%d | %s | 3D %s | frames %d | rows %d | %s: %s" % [out, key, w, h,
					club, str(pitch.get("three_d")), guard, rows.size(), str(last.get_meta("feed_kind", "")), _row_text(last)])
			pitch.playing = was
	print("CAPTURE done: missing %s" % str(want.values()))
	quit(0 if want.is_empty() else 1)


func _row_text(row: Node) -> String:
	if row is RichTextLabel:
		return (row as RichTextLabel).get_parsed_text()
	if row is Label:
		return (row as Label).text
	for n in row.find_children("*", "RichTextLabel", true, false):
		return (n as RichTextLabel).get_parsed_text()
	for n in row.find_children("*", "Label", true, false):
		return (n as Label).text
	return ""


const _NOT_OPTIONS := ["1x", "2x", "4x", "8x", "Skip to full time", "Skip to quarter time", "Pause", "Bench"]


## The control that carries play on: the next quarter's start, or a call's first option.
func _go_on(m: Node) -> Button:
	var first: Button = m.find_child("Moment_0", true, false)
	if first != null and first.is_visible_in_tree() and not first.disabled:
		return first
	var start: Button = m.find_child("StartQuarter", true, false)
	if start != null and start.is_visible_in_tree() and not start.disabled:
		return start
	for b in m.find_children("*", "Button", true, false):
		var btn := b as Button
		if not btn.is_visible_in_tree() or btn.disabled or _NOT_OPTIONS.has(btn.text) \
				or str(btn.name) == "MomentumBar":
			continue
		return btn
	return null
