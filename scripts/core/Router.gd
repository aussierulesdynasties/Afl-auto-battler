extends Node
## Router (autoload) - scene navigation with a back stack, so the back button
## works the same on desktop and mobile.

## Every screen go() can open, by key. A key not listed here is taken as a scene path.
const SCENES := {
	"main": "res://scenes/Main.tscn",
	"draft": "res://scenes/DraftScene.tscn",
	"hub": "res://scenes/HubScene.tscn",
	"match": "res://scenes/MatchScene.tscn",
	"preview": "res://scenes/MatchPreviewScene.tscn",
	"stats": "res://scenes/StatsHubScene.tscn",
	"list": "res://scenes/ListScene.tscn",
	"scouting": "res://scenes/ScoutingScene.tscn",
	"selection": "res://scenes/SelectionScene.tscn",
	"offseason": "res://scenes/OffseasonScene.tscn",
	"training": "res://scenes/TrainingScene.tscn",
	"staff": "res://scenes/StaffScene.tscn",
	"coach_board": "res://scenes/CoachBoardScene.tscn",
	"coaching": "res://scenes/CoachingScene.tscn",
	"inner_circle": "res://scenes/InnerCircleScene.tscn",
	"season_review": "res://scenes/SeasonReviewScene.tscn",
	"forge": "res://scenes/ClubForgeScene.tscn",
	"preseason": "res://scenes/PreSeasonScene.tscn",
	"almanac": "res://scenes/AlmanacScene.tscn",
	"press": "res://scenes/PressScene.tscn",
	"interview": "res://scenes/InterviewScene.tscn",
	"merger_cut": "res://scenes/MergerCutScene.tscn",
	"awards_night": "res://scenes/AwardsNightScene.tscn",
	"brownlow_night": "res://scenes/BrownlowNightScene.tscn",
	"state_pick": "res://scenes/StatePickScene.tscn",
	"state_hub": "res://scenes/StateHubScene.tscn",
	"club_night": "res://scenes/ClubNightScene.tscn",
	"phone": "res://scenes/PhoneScene.tscn",
}

## Screens whose opening takes a while on a phone (their _ready builds a lot):
## the cover says what is coming before the work starts (Android pass,
## 2026-11-07: My list took 6-16 s on desktop with a frozen screen). Every
## line on the cover says what is happening now, in the same shape:
## "Loading our list...", "Playing Round 7...", "Starting the new season...".
const LINES := {
	"draft": "Opening the draft room...",
	"list": "Loading our list...",
	"selection": "Loading the team...",
	"offseason": "Opening the trade period...",
	"season_review": "Looking back on the season...",
	"preseason": "Starting the pre-season...",
}
## A screen load still going after this long shows ScreenTransition.LOADING.
const SLOW_MS := 150

## The screen keys opened so far, oldest first; the last is the current one.
var stack: Array = []
## Tests: load the next screen as a browser build does.
var test_main_thread_load := false
## Tests: screens loaded straight away on the main thread, and whether the
## cover's line was on screen when the last one started.
var direct_loads := 0
## Tests: whether the cover's line was on screen when the last direct load started.
var direct_load_under_line := false
## Tests: let warm() start its background load in a headless run.
var test_warm := false


## Opens the screen `key` (a SCENES key or a scene path) and pushes it on the
## stack. With the screen cover on, the save and the swap happen under it
## (_covered_swap); otherwise the save and swap happen at once and the screen
## eases in. A path that does not exist is reported with push_error and nothing
## changes. The key is pushed before the swap, so a swap that fails later still
## leaves it on the stack.
func go(key: String) -> void:
	var path := str(SCENES.get(key, key))
	if not ResourceLoader.exists(path):
		push_error("Router: scene not found for '%s' (%s)" % [key, path])
		return
	stack.append(key)
	# Under the cover (ScreenTransition; still with Reduced motion) the save
	# and the swap happen after the cover is drawn, and the scene loads on a
	# thread while the dots sweep in. A headless test run swaps at once.
	var wipe := get_node_or_null("/root/ScreenTransition")
	if wipe != null and bool(wipe.call("cover_on")):
		# A browser build loads on the main thread, which would freeze the dots
		# half way through their sweep. There it starts under full cover, once
		# the line is on screen (_covered_swap).
		if not load_on_main_thread():
			ResourceLoader.load_threaded_request(path)
		wipe.call("cover", _covered_swap.bind(key, path, wipe), str(LINES.get(key, "")))
		return
	_swap(key, path, true)


## Start loading a screen in the background, so opening it later finds it
## loaded: the Hub's first opening of a launch took 3-6 s under the cover
## (bug bash M-9), most of it loading its code and art. The screen and the
## career are the same; only when the loading happens changes. A browser
## loads on the main thread (load_on_main_thread), so there nothing starts,
## and a headless run (the tests) starts nothing unless test_warm is set.
## go() asks for the same path and takes this load over.
func warm(key: String) -> void:
	if load_on_main_thread() or (DisplayServer.get_name() == "headless" and not test_warm):
		return
	var path := str(SCENES.get(key, key))
	if ResourceLoader.has_cached(path) or not ResourceLoader.exists(path):
		return
	ResourceLoader.load_threaded_request(path)


## True where the next screen loads on the main thread: every browser build.
## In a browser the background load of the match screen sat at 0% for over a
## minute after the warm-up (2026-11-24, first match of a fresh browser), while
## loading it straight away takes 0.2-1.4 s; so a browser never queues a screen
## (director, 2026-11-24: "Yes, build it"). Tests set test_main_thread_load.
func load_on_main_thread() -> bool:
	return test_main_thread_load or OS.has_feature("web")


## Under full cover: save, wait for the threaded load (LOADING goes up if it
## is slow and no line is on the cover yet), then swap. A named line
## ("Loading your list...") is never replaced by the generic one.
func _covered_swap(key: String, path: String, wipe: Node) -> void:
	if GameState._dirty and not bool(wipe.call("line_visible")):
		wipe.call("show_line", ScreenTransition.LOADING)
		await wipe.call("drawn")
	GameState.autosave_if_dirty()
	if load_on_main_thread():
		if not bool(wipe.call("line_visible")):
			wipe.call("show_line", ScreenTransition.LOADING)
			await wipe.call("drawn")
		direct_load_under_line = bool(wipe.call("line_visible"))
		direct_loads += 1
		var direct := ResourceLoader.load(path) as PackedScene
		if direct == null:
			_swap(key, path, false)
			return
		if get_tree().change_scene_to_packed(direct) != OK:
			push_error("Router: change_scene_to_packed failed for %s" % path)
			return
		MusicManager.set_context(key)
		return
	var started := Time.get_ticks_msec()
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if Time.get_ticks_msec() - started >= SLOW_MS and not bool(wipe.call("line_visible")):
			wipe.call("show_line", ScreenTransition.LOADING)
		await get_tree().process_frame
	var packed: PackedScene = null
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		packed = ResourceLoader.load_threaded_get(path) as PackedScene
	if packed == null:
		_swap(key, path, false)
		return
	var err := get_tree().change_scene_to_packed(packed)
	if err != OK:
		push_error("Router: change_scene_to_packed failed (%d) for %s" % [err, path])
		return
	MusicManager.set_context(key)


## Saves if anything is unsaved, changes to the scene at `path` and tells
## MusicManager. A failed change is reported with push_error, and the music
## and the ease-in are skipped. Eases the new screen in when `ease_in`.
func _swap(key: String, path: String, ease_in: bool) -> void:
	# Every screen change is a safe point to save (GameState skips it while a
	# live match is half played). With the wipe on, this runs under full
	# cover, so the dots answer the tap at once and the save happens behind
	# them, still before the next screen reads anything.
	GameState.autosave_if_dirty()
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Router: change_scene_to_file failed (%d) for %s" % [err, path])
		return
	MusicManager.set_context(key)
	if ease_in:
		_ease_in()


## The new screen eases in rather than cutting (director, 2026-10-08: motion).
func _ease_in() -> void:
	if not UiKit.motion_on():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var scene := get_tree().current_scene as CanvasItem
	if scene == null:
		return
	scene.modulate.a = 0.0
	# Never linear: an ease-out, quick at first and settling.
	scene.create_tween().tween_property(scene, "modulate:a", 1.0, UiKit.Motion.DUR_FAST) \
			.set_trans(UiKit.Motion.TRANS_IN).set_ease(UiKit.Motion.EASE_IN)


## Open `key` with `under` beneath it, unloaded: Back from `key` lands on
## `under` (a created club's first staff step opens over the Hub). An earlier
## `under` on the stack is dropped with everything above it, so the stack
## holds it once (F-055: a draft's first staff step left two hubs).
func go_over(under: String, key: String) -> void:
	_drop_from(under)
	stack.append(under)
	go(key)


## Replace the current entry instead of pushing - used for boot -> menu.
func replace(key: String) -> void:
	if not stack.is_empty():
		stack.pop_back()
	# Going "back" to a screen already on the stack must not stack it twice
	# (draft -> menu left the menu two deep; Season review's draft -> hub left
	# a second hub, F-055): drop the earlier copy and everything above it.
	_drop_from(key)
	go(key)


## Open `key` as the one copy on the stack: an earlier `key` and everything
## above it are dropped first (loading a save from the Hub's Settings, F-055).
func go_once(key: String) -> void:
	_drop_from(key)
	go(key)


## Drops the earliest `key` on the stack and every entry above it; nothing
## when `key` is not on the stack.
func _drop_from(key: String) -> void:
	var at := stack.find(key)
	if at >= 0:
		stack.resize(at)


## Steps back one screen: drops the current entry and opens the one below it.
## Does nothing with one screen or none on the stack.
func back() -> void:
	if stack.size() <= 1:
		return
	# Take both this screen and the one we return to off the stack: go()
	# pushes the target again. Leaving it on made it appear twice, so every
	# later back landed on the same screen.
	stack.pop_back()
	go(str(stack.pop_back()))


## The current screen's key, or "" with an empty stack.
func current() -> String:
	return str(stack[stack.size() - 1]) if not stack.is_empty() else ""


## True when there is a screen below the current one.
func can_go_back() -> bool:
	return stack.size() > 1


# ---------------------------------------------------------------------------
# Back button (Android back gesture, Escape on desktop)
# ---------------------------------------------------------------------------
## The browser's Back callback, held here so it is not freed (_hook_browser_back).
var _web_back = null    # keeps the browser callback alive


## Adds the long-press word help (WordPress) under the autoload, and on the
## web takes over the browser's Back.
func _ready() -> void:
	UiKit.dress_engine()
	# Long-press a football word for its rule (row T3.R43, P-61), on every screen.
	var words := WordPress.new()
	words.name = "WordPress"
	add_child(words)
	if OS.has_feature("web"):
		_hook_browser_back()


## In a browser the Back button / Android back gesture would leave the page
## (and the career with it). Keep one history entry ahead: a Back press lands
## on it, is turned into the game's own Back, and the entry is put back.
func _hook_browser_back() -> void:
	_web_back = JavaScriptBridge.create_callback(func(_args): handle_back(false))
	JavaScriptBridge.get_interface("window").set("__aflBack", _web_back)
	JavaScriptBridge.eval("history.pushState({afl:1},'');"
			+ "window.addEventListener('popstate',function(){history.pushState({afl:1},'');"
			+ "if(window.__aflBack){window.__aflBack();}});")


## The OS back request (Android's back gesture) goes to handle_back as an OS press.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back(true)


## Escape (ui_cancel) steps back, never quits, once nothing else has used the key.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		handle_back(false)


## The mouse's back button (the thumb button on most mice) steps back like
## Escape. It is read before the GUI, so it works over any panel or overlay,
## not only over empty ground.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_XBUTTON1:
		get_viewport().set_input_as_handled()
		handle_back(false)


## The current scene gets first say through an optional handle_back() -> bool
## (close a popup, refuse to leave a live match). Otherwise step back one
## screen. Only the OS back button on the main menu leaves the app; Escape on
## desktop never quits.
func handle_back(from_os := false) -> void:
	var wipe := get_node_or_null("/root/ScreenTransition")
	if wipe != null and bool(wipe.get("busy")):
		return
	var scene := get_tree().current_scene
	if NameLink.close_open(scene):
		return
	if scene != null and scene.has_method("handle_back") and bool(scene.call("handle_back")):
		return
	match current():
		"main", "":
			if from_os:
				quit_game()
		"hub", "preseason", "state_hub":
			to_main_menu(false)
		"draft":
			# The draft knows whether it is on Choose your club (one step back is
			# the New career options) or on its board (the title).
			if scene != null and scene.has_method("back_to_menu"):
				scene.call("back_to_menu")
			else:
				replace("main")
		_:
			if can_go_back():
				back()
			else:
				to_main_menu(false)


## A test stands in here for leaving the app (it cannot quit the test run).
var quit_hook := Callable()


## Leave the game: save first if there is anything unsaved (the same save a
## close request or the OS pausing the app makes), then quit. Nothing is lost:
## every step of a career saves as it happens, and a match half played keeps
## the save from before it, as on any other way out.
func quit_game() -> void:
	GameState.autosave_if_dirty()
	if quit_hook.is_valid():
		quit_hook.call()
	else:
		get_tree().quit()


## Clears history and returns to the main menu, resetting the season.
## The career stays on disk: the main menu offers Continue Career.
func to_main_menu(wipe_save := true) -> void:
	if wipe_save:
		GameState.autosave()
		GameState.reset()
	stack = []
	go("main")


## Open New career setup from inside a career without deleting the existing
## save. The normal New career confirmation remains the destructive gate.
func to_new_career_setup() -> void:
	GameState.autosave()
	# The season picked on the year step stays picked (Legacy mode, row 142 L2).
	GameState.reset(GameState.dataset)
	GameState.new_career_setup_requested = true
	stack = []
	go("main")
