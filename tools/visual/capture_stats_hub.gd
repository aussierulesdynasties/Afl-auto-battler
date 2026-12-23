extends SceneTree
## Visual review tool for Season stats (the Stats patch, ROADMAP §1.11). Needs a
## real renderer; capture.yml runs it:
##   gh workflow run capture.yml --ref <branch> -f tool=capture_stats_hub \
##       -f args="--section fixture --size 390x844"
## Writes <out>_<section>.png, and for the fixture also <out>_fixture_played.png
## (the round before), <out>_fixture_match.png (a played match opened),
## <out>_fixture_preview.png (a match to come opened) and
## <out>_fixture_picker.png (the round picker). For the awards also
## <out>_awards_rising.png and <out>_awards_aa.png (scrolled to the Rising
## Star nominations and the projected team), <out>_awards_player.png (the
## Coleman leader's profile) and <out>_awards_awarded.png (once presented).
## For the ladder also <out>_ladder_sorted.png (sorted by W), <out>_ladder_top10.png, <out>_ladder_team.png
## (Team stats) and <out>_ladder_side.png (a club's side opened).
##   --section KEY   ladder, players, awards, fixture or trophies (default fixture)
##   --size WxH      window size (default 390x844)
##   --rounds N      rounds played before the capture (default 6)
##   --club CODE     the career's club (default COL)
##   --stat KEY      players: rank by this stat, then also write
##                   <out>_players_<KEY>_player.png (the leader's sheet, scrolled to its foot)
## A fresh career, seeded. Never touches a real save.

var _w := 390
var _h := 844


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "stats_hub"
	var section := "fixture"
	var rounds := 6
	var club := "COL"
	var stat := ""
	var a := OS.get_cmdline_user_args()
	for i in range(a.size()):
		match str(a[i]):
			"--out":
				out = str(a[i + 1])
			"--section":
				section = str(a[i + 1])
			"--size":
				var wh := str(a[i + 1]).split("x")
				_w = int(wh[0])
				_h = int(wh[1])
			"--rounds":
				rounds = int(str(a[i + 1]))
			"--club":
				club = str(a[i + 1])
			"--stat":
				stat = str(a[i + 1])
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var UK = load("res://scripts/ui/UiKit.gd")
	state.autosave_enabled = false
	state.save_path = "user://capture_stats.save"
	state.settings_path = "user://capture_stats.cfg"
	state.reset()
	state.career_seed = 2031
	state.replay_seed = 2031
	state.set_setting("seen_training_intro", true)
	state.set_setting("seen_season_stats_intro", true)
	state.start_season(club, db.club_list(club))
	for i in range(rounds):
		state.advance()
	UK.apply_palette()
	root.size = Vector2i(_w, _h)
	DisplayServer.window_set_size(Vector2i(_w, _h))
	# --size is in UI units: a scaled (HiDPI) desktop would otherwise lay a
	# 1280-pixel window out at 640 units, as a phone.
	var sl = root.get_node("ScreenLayout")
	sl.ui_scale = 96.0 / maxf(96.0, float(DisplayServer.screen_get_dpi()))
	sl.call("_update_scale")
	load("res://scripts/ui/StatsHubScene.gd").current = section
	if stat != "":
		load("res://scripts/ui/stats/StatsPlayers.gd").pick_stat(stat)
	var scene: Control = load("res://scenes/StatsHubScene.tscn").instantiate()
	root.add_child(scene)
	await _frames(10)
	_save(out + "_" + section + (("_" + stat) if stat != "" else "") + ".png")
	if section == "players" and stat != "":
		var top: Button = null
		for n in scene.find_children("PlayerRow_*", "Button", true, false):
			top = n
			break
		if top != null:
			top.emit_signal("pressed")
			await _frames(10)
			var sheet: Node = scene.find_child("PlayerStatsSheet", true, false)
			for sc in (sheet.find_children("*", "ScrollContainer", true, false) if sheet != null else []):
				sc.scroll_vertical = 100000
			await _frames(6)
			_save(out + "_players_" + stat + "_player.png")
	if section == "fixture":
		await _tap(scene, "PrevRound")
		_save(out + "_fixture_played.png")
		await _tap(scene, "Match_0")
		_save(out + "_fixture_match.png")
		scene.call("handle_back")
		await _frames(6)
		await _tap(scene, "NextRound")
		await _tap(scene, "Match_0")
		_save(out + "_fixture_preview.png")
		scene.call("handle_back")
		await _frames(6)
		await _tap(scene, "RoundPicker")
		_save(out + "_fixture_picker.png")
	if section == "awards":
		await _tap(scene, "AwardsView_rising")
		_save(out + "_awards_rising.png")
		await _tap(scene, "AwardsView_aa")
		_save(out + "_awards_aa.png")
		await _tap(scene, "AwardsView_races")
		await _scroll_to(scene, "CoachesAwardLeaders")
		await _tap(scene, "Coleman_1")
		_save(out + "_awards_player.png")
		scene.call("handle_back")
		await _frames(6)
		# The same season as if its awards had been presented.
		var tally: Dictionary = state.season_tally
		var players := {}
		for code in state.season.lists:
			for p in state.season.lists[code]:
				players[str(p["id"])] = p
		state.season_awards = load("res://scripts/sim/Awards.gd").season_awards(tally, players,
				state.season_year, state.rising_star_noms)
		scene.call("refresh")
		await _frames(10)
		var sc: ScrollContainer = scene.find_child("StatsScroll", true, false)
		if sc != null:
			sc.scroll_vertical = 0
			await _frames(4)
		_save(out + "_awards_awarded.png")
	if section == "ladder":
		await _sort(scene, "Sort_pts")
		_save(out + "_ladder_sorted.png")
		await _sort(scene, "Filter_top10")
		_save(out + "_ladder_top10.png")
		await _tap(scene, "ResetLadder")
		await _tap(scene, "View_team")
		_save(out + "_ladder_team.png")
		await _tap(scene, "View_ladder")
		await _tap(scene, "Club_" + _first_other(state))
		await _frames(10)
		_save(out + "_ladder_side.png")
	quit()


## Sorts or filters the ladder: a phone's words are on the sheet its "Sorted by" button opens
## (a choice closes it), a wide screen's stand over the table.
func _sort(scene: Node, node_name: String) -> void:
	if scene.find_child("SortBy", true, false) != null:
		await _tap(scene, "SortBy")
	await _tap(scene, node_name)


## Scroll the section so `node_name` sits at the top of the view.
func _scroll_to(scene: Node, node_name: String) -> void:
	var sc: ScrollContainer = scene.find_child("StatsScroll", true, false)
	var c: Control = scene.find_child(node_name, true, false)
	if sc == null or c == null:
		push_error("no " + node_name)
		return
	sc.scroll_vertical = int(c.global_position.y - sc.global_position.y) + sc.scroll_vertical
	await _frames(6)


## A club on the ladder other than yours.
func _first_other(state) -> String:
	for r in state.season.ladder_sorted():
		if str(r["code"]) != str(state.my_club):
			return str(r["code"])
	return ""


func _tap(scene: Node, node_name: String) -> void:
	var b: Button = scene.find_child(node_name, true, false)
	if b == null:
		push_error("no " + node_name)
		return
	b.emit_signal("pressed")
	await _frames(10)


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	if img.save_png(path) != OK:
		push_error("could not save " + path)
	print("wrote ", path)
