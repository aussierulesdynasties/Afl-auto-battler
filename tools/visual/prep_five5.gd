extends RefCounted
## Draft night, our turn said: the board dropped, held for the picture. "turn/12" with the pick's number.
static func run(t: SceneTree, arg: String) -> void:
	if arg == "touch":
		load("res://scripts/core/ScreenLayout.gd").force_touch = true
		return
	if not arg.begins_with("turn"):
		await load("res://tools/visual/prep_c.gd").run(t, arg)
		return
	var s: Node = t.get("scene")
	s.set("_turn_said", -1)
	s.call("_say_our_turn", int(arg.get_slice("/", 1)))
	for i in 200:
		await t.process_frame
		var turn := s.find_child("OurTurn", true, false) as Control
		if turn != null and (turn.get("_board") as Control).size.y >= float(turn.get("_full")) - 0.5:
			break
	for tw in t.get_processed_tweens():
		tw.kill()
	await t.process_frame
	var at_rest := s.find_child("OurTurn", true, false)
	if at_rest != null:
		(at_rest.get("_pick") as Control).scale = Vector2.ONE
