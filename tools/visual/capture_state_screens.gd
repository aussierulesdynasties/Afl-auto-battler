extends SceneTree
## Look-sheet capture for the state league screens (TODO row 128, part 2b),
## real game screens only: the career is started by the title screen's own
## taps, the club taken on Choose your club, and every later screen is shot
## when the career reaches it by the game's own rules (StateJob.step, the hub's
## buttons). Nothing is forced: no letter, sacking or result is set by hand.
##   godot --path . --rendering-method gl_compatibility --script tools/visual/capture_state_screens.gd
## Environment: CAP_DIR (folder for the pngs, default "."), CAP_CLUB (default
## "WER"), CAP_SEED (default 4242), CAP_PART: "start" (title to the first weeks
## of 2027, then saves) or "on" (loads that save and plays on until the next
## decision or CAP_BUDGET seconds, default 200, then saves; run it again to go
## on). Uses its own save, user://capture_state.save; set APPDATA to keep it
## off the real user folder.

const MainMenu := preload("res://tests/screens/main_menu.gd")
const NewCareer := preload("res://tests/screens/new_career.gd")
const S := preload("res://tests/screens/screen.gd")

const PHONE := Vector2i(390, 844)
const PC := Vector2i(1280, 720)

var _state: Node
var _router: Node
var _job
var _week
var _dir := "."


func _initialize() -> void:
	_run.call_deferred()


func _frames(n := 8) -> void:
	for i in range(n):
		await process_frame


func _idle(limit := 3000) -> void:
	for i in range(limit):
		if not S.busy(self):
			break
		await process_frame
	await _frames()


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


## The canvas is the size a player's screen gives the game (capture_art_draft.gd):
## this PC's own display scaling is taken out, so 1280 x 720 is laid out as a
## 1280 x 720 window and 390 x 844 as a phone.
func _size(size: Vector2i) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	await _frames(10)
	var layout = root.get_node("ScreenLayout")
	var base: float = layout.desktop_density(Vector2(root.size), DisplayServer.screen_get_scale(),
			DisplayServer.screen_get_dpi() if OS.get_name() == "Windows" else 0)
	layout.ui_scale = 1.0 / maxf(1.0, base)
	layout._update_scale()
	await _frames(12)
	print("canvas ", root.get_visible_rect().size)


func _shot(name: String) -> void:
	await _frames()
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var path := "%s/%s_%dx%d.png" % [_dir, name, root.size.x, root.size.y]
	if img.save_png(path) != OK:
		push_error("could not save " + path)
	print("wrote ", path)


## The hub's page scrolled so `node` sits near the top.
func _scroll_to(node_name: String) -> void:
	var target := S.find(self, node_name)
	var sc := S.find(self, "StateHubScroll") as ScrollContainer
	if target != null and sc != null:
		sc.ensure_control_visible(target)
	await _frames()


func _note(text: String) -> void:
	print("CAPTURE ", text)


func _run() -> void:
	await process_frame
	_dir = _env("CAP_DIR", ".")
	var club := _env("CAP_CLUB", "WER")
	var seed := int(_env("CAP_SEED", "4242"))
	_state = root.get_node("GameState")
	_router = root.get_node("Router")
	_job = load("res://scripts/state/StateJob.gd")
	_week = load("res://scripts/state/StateWeek.gd")
	load("res://scripts/ui/UiKit.gd").apply_palette()
	_state.event_sheets = false
	_state.save_path = "user://capture_state.save"
	_state.settings_path = "user://capture_state.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	await _size(PHONE)
	if _env("CAP_PART", "start") == "start":
		await _start(club, seed)
	else:
		await _play_on(float(_env("CAP_BUDGET", "200")))
	quit(0)


## The title's taps to Choose your club, the club's sheet, Take, the hub and
## its first weeks; saved for "on".
func _start(club: String, seed: int) -> void:
	_state.autosave_enabled = false
	_state.delete_saved_career()
	_state.reset()
	_state.replay_seed = seed
	_state.career_seed = seed
	if not await MainMenu.open(self):
		_note("the title did not open")
		return
	var why: String = await MainMenu.new_career(self)
	await _frames(8)
	why += await NewCareer.pick_year(self, "state")
	await _frames(8)
	var b := S.find(self, "StartCareer")
	if b != null:
		NewCareer._into_view(b)
		await _frames()
	why += await S.tap(self, "StartCareer")
	await _frames(8)
	if S.find(self, "ConfirmNewCareer") != null:
		why += await S.tap(self, "ConfirmNewCareer")
	if why != "" or not await S.at(self, "state_pick"):
		_note("no picker: %s (at %s)" % [why, _router.current()])
		return
	await _idle()
	await _shot("state_pick_vfl")
	await _size(PC)
	await _shot("state_pick_vfl")
	await _size(PHONE)
	var league := str(root.get_node("GameDB").state_clubs[club]["league"])
	if league != "VFL":
		await S.tap(self, "StateLeague_" + league)
		await _frames()
	var tile := S.find(self, "StatePick_" + club)
	var sc := S.find(self, "StatePickScroll") as ScrollContainer
	if sc != null and tile != null:
		sc.ensure_control_visible(tile)
		await _frames()
	why = await S.tap(self, "StatePick_" + club)
	await _shot("state_pick_sheet_" + club.to_lower())
	why += await S.tap(self, "StatePickTake")
	if why != "" or not await S.at(self, "state_hub"):
		_note("no hub: %s" % why)
		return
	await _idle()
	await _shot("state_hub_round1")
	# Real taps on Sim the week until his first few results are in.
	_state.autosave_enabled = true
	for i in range(5):
		await S.tap(self, "StateHubSim")
		await _idle()
	await _shot("state_hub_in_season")
	await _size(PC)
	await _shot("state_hub_in_season")
	await _size(PHONE)
	_note("saved at AFL week %d" % int(_week.afl_week(_state)))


## Loads the save and plays on, a week at a time by the game's own step, until
## a decision is on the hub or the budget runs out. Each decision is shot, then
## the hub's own button answers it: a new season starts; a letter is answered
## both ways from the same save (Take shot, then Stay and play on); offers stop
## the run (both choices shot from the same save).
func _play_on(budget: float) -> void:
	_state.autosave_enabled = true
	if not _state.load_career():
		_note("no save to load")
		return
	_router.stack = ["main"]
	_router.replace("state_hub")
	await _idle()
	var t0 := Time.get_ticks_msec()
	var shot_wait := false
	while (Time.get_ticks_msec() - t0) / 1000.0 < budget:
		var phase := str(_week.phase(_state))
		var year := int(_state.season_year)
		if phase == _week.WAIT and not shot_wait:
			_router.replace("state_hub")
			await _idle()
			await _shot("state_hub_wait_%d" % year)
			shot_wait = true
		if phase == _week.SEASON or phase == _week.WAIT:
			_job.step(_state)
			continue
		_router.replace("state_hub")
		await _idle()
		var h: Dictionary = (_state.state_job["history"] as Array)[-1] if not (_state.state_job["history"] as Array).is_empty() else {}
		_note("%d: phase %s, %s" % [year, phase, str(h)])
		if phase == _week.NEW_SEASON:
			await _shot("state_hub_season_over_%d" % year)
			await _size(PC)
			await _shot("state_hub_season_over_%d" % year)
			await _size(PHONE)
			await S.tap(self, "StateHubNewSeason")
			await _idle()
			shot_wait = false
			_state.save_career()
			continue
		if phase == _week.LETTER:
			await _shot("state_hub_letter_%d" % year)
			await _size(PC)
			await _shot("state_hub_letter_%d" % year)
			await _size(PHONE)
			_state.save_career()
			# His answer, both ways, from the same save: Take, then Stay and play on.
			# Take autosaves, so the letter's save is kept aside and put back.
			var keep := ProjectSettings.globalize_path("user://capture_state_letter.save")
			var live := ProjectSettings.globalize_path(_state.save_path)
			DirAccess.copy_absolute(live, keep)
			await _scroll_to("StateLetterTake")
			await S.tap(self, "StateLetterTake")
			await _idle()
			await _shot("state_letter_taken_%d" % year)
			_note("after Take: at %s" % _router.current())
			DirAccess.copy_absolute(keep, live)
			_state.load_career()
			_router.stack = ["main"]
			_router.replace("state_hub")
			await _idle()
			await _scroll_to("StateLetterStay")
			await S.tap(self, "StateLetterStay")
			await _idle()
			await _shot("state_letter_stayed_%d" % year)
			_note("after Stay: at %s, phase %s" % [_router.current(), str(_week.phase(_state))])
			continue
		if phase == _week.OFFERS:
			_state.save_career()
			await _shot("state_hub_offers_%d" % year)
			await _scroll_to("StateRetire")
			await _shot("state_hub_offers_%d_jobs" % year)
			await _size(PC)
			await _shot("state_hub_offers_%d" % year)
			await _size(PHONE)
			var offers: Array = _job.offers(_state)
			# His choice, both ways, from the same save.
			await _scroll_to("StateTakeOffer_" + str(offers[0]["code"]))
			await S.tap(self, "StateTakeOffer_" + str(offers[0]["code"]))
			await _idle()
			await _shot("state_hub_new_job_%d" % year)
			_state.load_career()
			_router.replace("state_hub")
			await _idle()
			await _scroll_to("StateRetire")
			await S.tap(self, "StateRetire")
			await _idle()
			await _shot("state_hub_career_over")
			await _size(PC)
			await _shot("state_hub_career_over")
			await _size(PHONE)
			_note("stopped at the offers")
			return
		if phase == _week.OVER:
			await _shot("state_hub_career_over")
			_note("career over")
			return
		_note("stopped at phase " + phase)
		return
	_state.save_career()
	_note("budget spent at %d, AFL week %d" % [int(_state.season_year), int(_week.afl_week(_state))])
