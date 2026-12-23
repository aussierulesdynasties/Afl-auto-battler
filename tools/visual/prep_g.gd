extends RefCounted
## The main menu, new career, forge, options, merger cut, press and interview states for the UI walk (group g).
## Before `open:` a state sets the game up; after it, a state works on the open screen.
##   play/<n>            n rounds of made-up scores: a ladder, a form line, a last match
##   disk                the career is saved and dropped from memory, as when the game is started again
##   disk2               the same, with the save from before it kept too (Restore last good save)
##   saves/<n>           saved n times, a round apart, the career still in memory (Settings' earlier saves)
##   none                no career and no save
##   broken, newer       a save that cannot be read; one from a newer version
##   made                a Club Forge club kept, and the save on disk is its career
##   forge/<what>        kept in the forge: club, player, both, none
##   press/<who>/<n>     a question is waiting: siren (four answers), geek (three, your record read),
##                       fan (a big win); <n> is how he stands with you, -2 to 2
##   pressall            prints how tall the answers page is for every question with a fourth answer
##   scenes/<on|off>     Settings' Scenes
##   phone/<on|off>      stands in for a phone (its browser), so Settings shows what a phone has
##   interview           the appointment interview is still to be sat
##   merger/<what>       your list is over the season's spots: fit (Fitzroy's best have come across to the Bears),
##                       held (the same, one of the lowest rated talked round to play on), 1994 (no merger)
## On the open screen:
##   pick/<n>            the merger cut's Delist pressed on the n lowest rated who can go (all: as many as must)
##   type/<node>/<words> types into that field, _ for a space
##   seated              waits until the coach is seated and the question is up
##   cover/<words>       holds the loading screen up with that line on it (cover/off takes it down)
##   splash              saves the boot splash: the ground and the board alone, on the splash's own colour
##   oldsaves/<n>[/out]  n earlier saves and one in place, each with the longest date there is (out: none in memory)
##   rects/<a>/<b>       prints where the named controls sit, for a gap or a target's size
##   tree/<a>            prints that control and all in it: place, size, least size, words
##   scrolls/<word>      prints every scroll on the screen: how much it holds in how much room
##   note/<which>        the menu's line after a restore (restored) or a browser's refusal (storage)
##   intro/<key>         that screen's first-visit tip over it (FirstVisitIntro.TEXT's key)
##   bay                 prints how a Club Forge page fills its window: the wall, the page, what is left
##   line/<name>         prints that name, to tell one line's shots from the next's
##   cast                prints the sizes the press answers are set in, their page's room and the picture's height


static func _wait(walk: SceneTree, n: int) -> void:
	for i in n:
		await walk.process_frame


static func run(walk: SceneTree, state: String) -> void:
	var gs = walk.gs
	var p := state.split("/")
	match p[0]:
		"play": _play(walk, int(p[1]))
		"disk", "disk2":
			gs.delete_saved_career()
			for i in (2 if p[0] == "disk2" else 1):
				gs.save_career()
			gs.reset()
		"saves":
			gs.delete_saved_career()
			for i in int(p[1]):
				gs.save_career()
				_play(walk, 1)
			gs.save_career()
		"oldsaves":
			# The longest date a save can carry: September, of another year.
			gs.delete_saved_career()
			for i in int(p[1]) + 1:
				var old: Dictionary = gs._save_meta()
				old["saved_at"] = "2025-09-28T22:28:31"
				old["stage"] = "Round %d" % (20 + i)
				load("res://scripts/state/CareerSave.gd").write(gs._save_state(), old, gs.save_path)
			if p.size() > 2:
				gs.reset()
		"none":
			gs.delete_saved_career()
			gs.reset()
		"broken":
			gs.delete_saved_career()
			var f := FileAccess.open(gs.save_path, FileAccess.WRITE)
			f.store_string("not a career")
			f.close()
			gs.reset()
		"newer":
			gs.delete_saved_career()
			load("res://scripts/state/CareerSave.gd").write({}, gs._save_meta(), gs.save_path, 99)
			gs.reset()
		"made":
			_forge(gs, "club")
			var made: Dictionary = gs.forge_club()
			var meta: Dictionary = gs._save_meta()
			meta["club"] = made["code"]
			meta["club_name"] = made["name"]
			gs.delete_saved_career()
			load("res://scripts/state/CareerSave.gd").write(gs._save_state(), meta, gs.save_path)
			gs.reset()
		"forge": _forge(gs, p[1])
		"press": _press(gs, p[1], int(p[2]) if p.size() > 2 else 0)
		"scenes": gs.set_vignettes_on(p[1] == "on")
		"phone":
			load("res://scripts/ui/Feel.gd").force_phone = p[1] == "on"
			load("res://scripts/core/ScreenLayout.gd").force_web_phone = p[1] == "on"
		"pressall": await _press_all(walk)
		"merger": _merger(walk, p[1])
		"pick": await _pick(walk, p[1])
		"interview":
			gs.interview_due = true
			gs.coach_arch = {}
			gs.coach_name = ""
		"type":
			var box := walk.scene.find_child(p[1], true, false) as LineEdit
			box.text = p[2].replace("_", " ")
			box.text_changed.emit(box.text)
			await _wait(walk, 3)
		"seated":
			for i in 900:
				var up := walk.scene.find_child("MediaPrompt", true, false) as Control
				if up == null or up.is_visible_in_tree():
					break
				await walk.process_frame
			await _wait(walk, 8)
		"splash": await _splash(walk)
		"intro":
			load("res://scripts/ui/FirstVisitIntro.gd").show(walk.scene, p[1])
			await _wait(walk, 6)
		"cast":
			await _wait(walk, 8)
			var pr = walk.scene
			var stage := pr._root.find_child("MediaConferenceStage", true, false) as Control
			print("WALK CAST %d: page needs %d in %d, picture %s" % [pr._cast, pr._column.get_combined_minimum_size().y, pr._page_room,
					str(stage.size.round()) if stage != null and stage.visible else "none"])
		"bay":
			await _wait(walk, 6)
			var f = walk.scene
			var step = f._steps[f._page]
			print("WALK BAY %s: wall %s%s, page needs %d in %d, foot %s" % [f._page, f._bay.size.round(), " gone" if not f._bay.visible else (" slim" if f._bay.slim else ""),
					step.get_combined_minimum_size().y, f._scroll.size.y, f._low.size.round()])
		"cover":
			var over := walk.root.get_node("ScreenTransition")
			if p[1] == "off":
				over._done()
			else:
				over._fit()
				over._mat.set_shader_parameter("base_color", UiKit.PANEL_ALT)
				over._rect.visible = true
				over._phase = over.Phase.HELD
				over._set_factor(1.0)
				over.show_line(p[1].replace("_", " "))
				await _wait(walk, 45)
		"newall":
			# New career: how its steps share the window, and the most any page runs past its room whatever is picked.
			await _wait(walk, 6)
			var m = walk.scene
			var worst := -9999.0
			var at := ""
			for page in m._step_pages():
				m._show_step(page[0])
				for start in ["redraft", "real"]:
					for dare in ["none", "youth", "goal", "rebuild"]:
						for yes in [true, false]:
							for n in ["StartMode_" + start, "Challenge_" + dare, "Canberra_" + ("yes" if yes else "no"),
									"ForgedClub_" + ("in" if yes else "out"), "Prospect_" + ("in" if yes else "out"),
									"Tutorials_" + ("on" if yes else "off"), "Controversies_" + ("on" if yes else "off"),
									"Supplements_" + ("on" if yes else "off")]:
								var b = m._content.find_child(n, true, false)
								# Not one of a question this start does not ask.
								var up = b
								while up != null and up.visible and not str(up.name).begins_with("Step_"):
									up = up.get_parent()
								if b != null and str(up.name).begins_with("Step_"):
									b.pressed.emit()
							await _wait(walk, 3)
							var past: float = m._content.get_combined_minimum_size().y - m._page.size.y
							if past > worst:
								worst = past
								at = "%s %s %s %s" % [page[0], start, dare, "yes" if yes else "no"]
			m._show_step("league")
			print("WALK NEW %s: %s, words %d, pages %s, worst %d at %s" % [p[1], "one page" if m._all_steps else ("two pages" if m._abreast else "turns"),
					m._say_fs, m._step_pages(), worst, at])
		"fs":
			await _wait(walk, 4)
			for n in p.slice(1):
				var one := walk.scene.find_child(n, true, false) as Control
				var words := one if one is Label or one is Button or one is RichTextLabel else (one.find_children("*", "Label", true, false)[0] if one != null else null) as Control
				print("WALK FS %s %s" % [n, "none" if words == null else str(words.get_theme_font_size("normal_font_size" if words is RichTextLabel else "font_size"))])
		"rects":
			for n in p.slice(1):
				var c := walk.scene.find_child(n, true, false) as Control
				print("RECT %s %s" % [n, c.get_global_rect() if c != null else "none"])
		"cutrows":
			# The list cut on a phone: the rows wholly on screen, and where the open card stands in the list's room.
			var room: Rect2 = walk.scene._scroll.get_global_rect()
			var whole := 0
			for b in walk.scene.find_children("MergerRow_*", "Button", true, false):
				if room.encloses((b as Control).get_global_rect()):
					whole += 1
			var open := walk.scene.find_child("MergerCard", true, false) as Control
			print("WALK CUTROWS %s: %d rows whole in %d..%d, card %s" % [p[1] if p.size() > 1 else "", whole, room.position.y, room.end.y,
					"%d..%d, row %s" % [open.get_global_rect().position.y, open.get_global_rect().end.y, (open.get_parent().get_child(0) as Control).get_global_rect()] if open != null else "none"])
		"line": print("WALK LINE %s" % p[1])
		"asked":
			# As Choose your club's Back leaves it: the next menu opens on the setup.
			gs.new_career_setup_requested = true
		"win":
			walk.root.size = Vector2i(int(p[1]), int(p[2]))
			await _wait(walk, 8)
		"scrolls":
			# From the root: the button before may have changed the page, and the walk's own is gone then.
			for sc in walk.root.find_children("*", "ScrollContainer", true, false):
				var held := (sc as ScrollContainer).get_child(0) as Control
				if (sc as Control).is_visible_in_tree() and held != null:
					var by: float = held.size.y - (sc as Control).size.y
					var name := str(sc.get_parent().name) + "/" + str(sc.name)
					print("WALK SCROLL %s: %s holds %d in %d%s" % [p[1] if p.size() > 1 else "", name.right(40), held.size.y, (sc as Control).size.y,
							" OVER BY %d" % by if by > 0.5 else ""])
		"measure":
			for sc in walk.scene.find_children("*", "ScrollContainer", true, false):
				var kid := (sc as ScrollContainer).get_child(0) as Control
				print("SCROLL %s %s: holds %s, needs %s, bar %s" % [sc.name, (sc as Control).size, kid.size, kid.get_combined_minimum_size(),
						(sc as ScrollContainer).get_v_scroll_bar().visible])
				for c in kid.get_children():
					print("   %s %s at %s needs %s" % [c.name, (c as Control).size, (c as Control).position, (c as Control).get_combined_minimum_size()])
		"tree":
			var top := walk.scene.find_child(p[1], true, false) as Control
			if top != null:
				_tree(top, 0)
		"note":
			if p[1] == "restored":
				walk.scene._restore_note = "Last good save restored."
				walk.scene._render()
			else:
				walk.scene._on_storage_answer("refused")
			await _wait(walk, 6)


static func _tree(c: Control, deep: int) -> void:
	if not c.visible:
		return
	print("TREE %s%s %s at %s size %s least %s '%s'" % ["  ".repeat(deep), c.get_class(), c.name, c.global_position.round(), c.size.round(),
			c.get_combined_minimum_size().round(), str(c.get("text")).left(60) if c.get("text") != null else ""])
	for k in c.get_children():
		if k is Control:
			_tree(k, deep + 1)


## A question from the press after a made-up match, asked by `who`, who stands at `standing` with you.
static func _press(gs, who: String, standing: int) -> void:
	var MC = load("res://scripts/sim/MediaConference.gd")
	var me: String = gs.my_club
	var one: Dictionary = gs.my_list[6]
	var named := {"id": str(one["id"]), "name": GameDB.player_display_name(one)}
	var ctx := {"club": me, "opponent_name": "Carlton", "round": 8, "year": gs.season_year,
			"named": {"heavy_loss": named, "big_win": named}, "result": {"home": me, "away": "CAR", "score": [55, 101]}}
	if who == "geek":
		ctx["round"] = 16
		ctx["named"] = {}
		ctx["result"] = {"home": me, "away": "CAR", "score": [80, 83], "team": [{"inside50": 54, "clearances": 36}, {"inside50": 41, "clearances": 38}]}
	elif who == "fan":
		ctx["result"]["score"] = [132, 70]
	gs.media_conference = MC.pick(ctx, {})
	gs.media_conference["opp"] = "Carlton"
	var by := str(gs.media_conference.get("journalist", ""))
	gs.media_memory["standing"] = {by: standing} if standing != 0 else {}
	gs.media_conference["lead"] = MC.lead_in(by, standing)
	print("PRESS %s, %d answers: %s" % [by, (gs.media_conference.get("options", []) as Array).size(), gs.media_conference.get("question", "")])


## Every question with a fourth answer, for each opinion he can have of you, laid over the open
## screen: how tall its page of answers is against the room it has.
static func _press_all(walk) -> void:
	var gs = walk.gs
	var MC = load("res://scripts/sim/MediaConference.gd")
	var me: String = gs.my_club
	var long: Dictionary = gs.my_list[0]
	for p in gs.my_list:
		if GameDB.player_display_name(p).length() > GameDB.player_display_name(long).length():
			long = p
	var one := {"id": str(long["id"]), "name": GameDB.player_display_name(long), "games": 150, "line": "kicked 7 goals"}
	var named := {"heavy_loss": one, "big_win": one, "young_side": one}
	var close := [92, 80]
	var cases := []
	for v in 6:
		cases.append([{"result": {"score": [55, 101], "goals": [8, 15]}}, {"heavy_loss": v}])
	for v in 3:
		cases.append([{"result": {"score": [132, 70]}}, {"big_win": v}])
		cases.append([{"result": {"score": close}, "young": 7}, {"young_side": v}])
		cases.append([{"result": {"score": close}, "milestone": one}, {"milestone": v}])
		cases.append([{"result": {"score": [80, 92]}, "injuries": [one]}, {"injury": v}])
	for v in 2:
		cases.append([{"result": {"score": close}, "star": one}, {"star": v}])
	cases.append([{"result": {"score": close}, "debut": one}, {}])
	cases.append([{"result": {"score": [80, 92]}, "losing_run": 5}, {}])
	cases.append([{"result": {"score": close}, "winning_run": 6}, {}])
	cases.append([{"result": {"score": [80, 92]}, "final": {"label": "preliminary final", "status": "eliminated"}}, {}])
	cases.append([{"result": {"score": close}, "final": {"label": "preliminary final", "status": "alive"}}, {}])
	for c in cases:
		for st in [-2, 0, 2]:
			var ctx: Dictionary = {"club": me, "opponent_name": "Greater Western Sydney", "round": 12, "year": gs.season_year, "named": named}
			ctx.merge(c[0])
			(ctx["result"] as Dictionary).merge({"home": me, "away": "GWS"})
			gs.media_conference = MC.pick(ctx, {"asked": c[1]})
			gs.media_conference["opp"] = "Greater Western Sydney"
			var by := str(gs.media_conference.get("journalist", ""))
			gs.media_memory["standing"] = {by: st} if st != 0 else {}
			gs.media_conference["lead"] = MC.lead_in(by, st)
			if st == 0 or c == cases[0]:
				for i in (gs.media_conference.get("options", []) as Array).size():
					var parts: Dictionary = gs.press_odds_parts(i)
					print("PARTS %s %d | %s | %d%% %s / %s | %s" % [gs.media_conference.get("qid", ""), st, gs.media_conference["options"][i]["label"],
							parts["chance"], parts["a"], parts["b"], " # ".join(parts["rest"])])
			var s = load("res://scripts/ui/PressScene.gd").embed(walk.scene)
			await _wait(walk, 3)
			for room in s.find_children("*", "MediaConferenceVignette", true, false):
				room.finish_now()
			if s._answer_go != null:
				s._show_answers(true)
			await _wait(walk, 5)
			var asked := s.find_child("MediaQuestion", true, false) as Control
			var need: float = s._column.get_combined_minimum_size().y
			print("PRESSALL %s %s %d: %d answers, needs %d of %d%s, question %d, stage %d, record '%s'" % [gs.media_conference.get("qid", ""), by, st,
					(gs.media_conference.get("options", []) as Array).size(), need, s._sheet.size.y, "" if need <= s._sheet.size.y + 0.5 else " OVER BY %d" % (need - s._sheet.size.y),
					asked.size.y, s.find_child("MediaConferenceStage", true, false).size.y, str(gs.press_record_line()).replace("\n", " / ")])
			s.queue_free()
			await _wait(walk, 2)
	gs.media_conference = {}


## Keeps a club and/or a player in the forge, or empties it.
static func _forge(gs, what: String) -> void:
	var Forge = load("res://scripts/sim/ClubForge.gd")
	gs.set_forge_club({})
	gs.set_forge_player({})
	if what in ["club", "both"]:
		for loc in Forge.locations():
			var spec: Dictionary = Forge.preset(loc)
			if spec.is_empty() or str(loc.get("place", "")).length() > 12:
				continue
			spec.merge({"name": str(loc["place"]) + " Rovers", "short": "Rovers", "code": str(loc["place"]).substr(0, 3).to_upper(),
					"location": str(loc["id"]), "ground": str(Forge.grounds(loc)[0])})
			if Forge.club_problem(spec) == "" and str(spec["design"]) != "plain":
				gs.set_forge_club(spec)
				print("FORGED ", spec)
				break
	if what in ["player", "both"]:
		gs.set_forge_player({"first": "Jarrod", "last": "Whitfield", "nickname": "Whitto", "role": "FWD", "height_cm": 185,
				"style": "small_forward", "strengths": ["goalkicking"], "weaknesses": ["kicking"], "foot": "L", "dna": ["Goalsneak", "Mosquito"]})


## `n` rounds of made-up scores, my club winning more than it loses.
static func _play(walk: SceneTree, n: int) -> void:
	var gs = walk.gs
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var s = gs.season
	for i in n:
		var played := []
		for m in s.fixture[s.round_index]:
			var home := str(m["home"])
			var away := str(m["away"])
			var a := rng.randi_range(58, 118)
			var b := rng.randi_range(55, 112)
			var mine := 0 if home == gs.my_club else (1 if away == gs.my_club else -1)
			if mine >= 0:
				var win := i % 4 != 1
				var gap := rng.randi_range(3, 40)
				var pts := [80 + (gap if win else 0), 80 + (0 if win else gap)]
				a = pts[mine]
				b = pts[1 - mine]
			elif a == b:
				a += 1
			var res := {"home": home, "away": away, "score": [a, b], "winner": 0 if a > b else 1, "margin": absi(a - b),
					"round": s.round_index + 1, "label": s.round_label(s.round_index), "players": {}, "goals": [a / 7, b / 7],
					"behinds": [a - a / 7 * 6, b - b / 7 * 6]}
			s.record_regular(res)
			played.append(res)
			if mine >= 0:
				gs.last_match = res
		s.results.append(played)
		gs.last_results = played
		s.round_index += 1
		s.recalc_ladder()
	gs.week_events = []


## The boot splash: the menu's ground and its board alone, on the menu's own page colour and melting
## into it at every edge (application/boot_splash/bg_color has to be that colour: the engine paints it
## round the picture). Drawn at twice its size and brought down to 1640 x 1640, saved as <out>_boot.png.
static func _splash(walk: SceneTree) -> void:
	const SIDE := 410
	const PX := 1640
	var paint: Color = UiKit.BG
	print("SPLASH colour %s = %s" % [paint.to_html(false), paint])
	var view := SubViewport.new()
	view.size = Vector2i(PX * 2, PX * 2)
	view.size_2d_override = Vector2i(SIDE, SIDE)
	view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	walk.root.add_child(view)
	var page := Control.new()
	page.name = "Splash"
	page.size = Vector2(SIDE, SIDE)
	page.clip_contents = true
	view.add_child(page)
	var ground: Control = load("res://scripts/ui/DuskGround.gd").hang(330.0, UiKit.team_button())
	page.add_child(ground)
	await _wait(walk, 2)
	ground.position = Vector2(0.0, 18.0)
	ground.size = Vector2(SIDE, 330.0)
	var edge := Control.new()
	edge.size = page.size
	var clear := Color(paint, 0.0)
	edge.draw.connect(func() -> void:
		edge.draw_rect(Rect2(0, 0, SIDE, 18.5), paint)
		for band in [[Vector2(0, 18), Vector2(SIDE, 18), Vector2(SIDE, 64), Vector2(0, 64)],
				[Vector2(0, SIDE - 2), Vector2(SIDE, SIDE - 2), Vector2(SIDE, SIDE - 66), Vector2(0, SIDE - 66)],
				[Vector2(2, 0), Vector2(2, SIDE), Vector2(66, SIDE), Vector2(66, 0)],
				[Vector2(SIDE - 2, 0), Vector2(SIDE - 2, SIDE), Vector2(SIDE - 66, SIDE), Vector2(SIDE - 66, 0)]]:
			edge.draw_polygon(PackedVector2Array(band), PackedColorArray([paint, paint, clear, clear]))
		for side in [Rect2(0, 0, 2, SIDE), Rect2(SIDE - 2, 0, 2, SIDE), Rect2(0, SIDE - 2, SIDE, 2)]:
			edge.draw_rect(side, paint))
	page.add_child(edge)
	await _wait(walk, 12)
	var board := ground.get_child(0) as Control
	print("SPLASH view %s, ground %s, board %s" % [view.get_visible_rect().size, ground.get_rect(), board.get_rect()])
	if DisplayServer.get_name() != "headless":
		var img := view.get_texture().get_image()
		img.resize(PX, PX, Image.INTERPOLATE_LANCZOS)
		img.save_png("%s_boot.png" % walk.out)
	view.queue_free()


## Your list over the season's spots, as tests/run_merger_cut_tests.gd sets it up.
static func _merger(walk: SceneTree, what: String) -> void:
	var gs = walk.gs
	var db = walk.root.get_node("GameDB")
	var Legacy = load("res://scripts/state/LegacyRollover.gd")
	var off: bool = gs.autosave_enabled
	gs.autosave_enabled = false
	gs.reset("1990")
	gs.begin_real_lists()
	gs.choose_real_club("BRL")
	gs.finish_intake_draft()
	gs.set_setting("seen_weekly_loop_intro", true)
	gs.media_conference = {}
	if what == "1994":
		gs.merger_cut_due = false
		gs.season_year = 1994
		db.apply_era(1994)
		gs._flag_list_cut()
	else:
		gs.legacy = {"fitzroy": "merged"}
		gs.season_year = Legacy.TALKS_YEAR + 1
		db.apply_era(Legacy.TALKS_YEAR + 1)
		gs._era_trim("BRL", false)
		Legacy._merge(gs, false)
		gs.merger_cut_due = true
		if what == "held":
			_lowest(gs)[1]["play_on"] = int(gs.season_year)
	gs.autosave_enabled = off
	print("MERGER %s: %s to go of %d" % [what, str(gs.merger_cut_needs()), gs.season.lists[gs.my_club].size()])


## Your list, the lowest rated first.
static func _lowest(gs) -> Array:
	var R = load("res://scripts/sim/Rating.gd")
	var list: Array = gs.season.lists[gs.my_club].duplicate()
	list.sort_custom(func(a, b):
		if int(R.ovr(a, 0)) != int(R.ovr(b, 0)):
			return int(R.ovr(a, 0)) < int(R.ovr(b, 0))
		return str(a["id"]) < str(b["id"]))
	return list


static func _pick(walk: SceneTree, how_many: String) -> void:
	var gs = walk.gs
	var scene: Node = walk.current_scene if walk.current_scene != null else walk.scene
	var all: int = gs.merger_cut_left()
	var want := all if how_many == "all" else int(how_many)
	var going: Array = scene.get("_going")
	for p in _lowest(gs):
		if going.size() >= want:
			break
		if int(p.get("play_on", 0)) == int(gs.season_year) or going.has(str(p["id"])):
			continue
		if scene.get("_side") != null:
			scene.call("_show_man", str(p["id"]))
		scene.call("_mark", str(p["id"]))
	await _wait(walk, 4)
