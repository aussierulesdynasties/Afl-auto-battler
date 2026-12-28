extends RefCounted
## States for the hub's own pictures (ui_walk --prep). run(walk, state):
##   quiet             no press conference, card or report waiting over the hub
##   final=<semi|gf|gfout>   the finals, ours or the Grand Final without us (after some weeks)
##   scene=<light|dark|move|none>   (after open) a picture made here stands behind the poster
##   arrive=<t>        (after open) the guernseys that far off their places
##   log=<name>        (after open) prints the poster's size and where its words start
##   full              every job of the week ticked off but one, as the list draws them
static func run(walk: SceneTree, state: String) -> void:
	var gs = walk.root.get_node("GameState")
	var arg := state.get_slice("=", 1)
	var poster = walk.root.find_child("MatchPoster", true, false)
	match state.get_slice("=", 0):
		"quiet":
			gs.skip_media_conference()
			load("res://scripts/state/TrainingReport.gd").dismiss(gs)
			gs.week_events = []
		"final":
			_finals(gs, arg)
			gs.week_events = []
		"scene":
			if poster == null:
				return
			poster.scene(null if arg == "none" else _picture(arg == "light"))
			for i in 4:
				await walk.process_frame
		"arrive":
			poster._come(float(arg))
			for i in 4:
				await walk.process_frame
		"log":
			if poster == null:
				print("POSTER %s none" % arg)
				return
			var top: float = poster.global_position.y
			var said := []
			for n in ["PosterNames", "MatchVenue", "PosterBoard", "MatchBall", "PosterBack"]:
				var c = poster.find_child(n, true, false)
				if c != null:
					var r: Rect2 = c.get_global_rect()
					said.append("%s x%.0f y%.0f %.0fx%.0f" % [n, r.position.x - poster.global_position.x, r.position.y - top, r.size.x, r.size.y])
			var g: Rect2 = poster._guernsey_rect(poster._crest_box)
			said.append("guernsey box y%.0f %.0f" % [g.position.y - top, g.size.y])
			print("POSTER %s at %s size %s names %d: %s" % [arg, poster.global_position, poster.size,
					poster._names[0].get_theme_font_size("font_size"), "; ".join(said)])


static func _finals(gs, how: String) -> void:
	var sea = gs.season
	var me: String = gs.my_club
	var codes: Array = sea.ladder.keys()
	codes.sort()
	codes.erase(me)
	codes.insert(0 if how != "gfout" else 6, me)
	for i in codes.size():
		var row: Dictionary = sea.ladder[codes[i]]
		row["w"] = 20 - i
		row["l"] = 3 + i
		row["d"] = 0
		row["p"] = 23
		row["pf"] = 2400 - i * 20
		row["pa"] = 2000
	sea.round_index = sea.fixture.size()
	sea.recalc_ladder()
	sea.start_finals()
	var t: Array = sea.finals["top"]
	if how == "semi":
		sea.finals["week"] = 3
		sea.finals["slots"] = {"L_QF1": me, "W_QF1": t[3], "W_QF2": t[1], "L_QF2": t[2], "W_EF1": t[4], "W_EF2": t[5]}
	elif how == "gf":
		sea.finals["week"] = 5
		sea.finals["slots"] = {"W_QF1": me, "L_QF1": t[3], "W_QF2": t[1], "L_QF2": t[2], "W_PF1": me, "W_PF2": t[1]}
	else:
		sea.finals["week"] = 5
		sea.finals["slots"] = {"W_QF1": t[0], "W_QF2": t[1], "L_EF1": me, "W_PF1": t[0], "W_PF2": t[1]}


## A stand-in for a ground: a gradient made here, nearly white or nearly black, with its own dark
## foot, as the poster asks of what stands behind it.
static func _picture(light: bool) -> Control:
	var back := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.55, 1.0])
	g.colors = PackedColorArray([Color("dfe9f2") if light else Color("101820"), Color("9db58a") if light else Color("22301f"),
			Color("0c1210"), Color("080a0a")])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	back.texture = t
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	return back
