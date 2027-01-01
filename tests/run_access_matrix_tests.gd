extends SceneTree
## godot --headless --path . --script tests/run_access_matrix_tests.gd
## The access matrix in docs/security/authorization.md, one row per cell
## (intake:testing-authorization). The game has no accounts or roles: the three
## columns are the one person on the device with a career in play, sacked, or
## over. Each row is named <operation>-<column> so a reviewer finds it from the
## matrix and back. Besides the matrix: object rows (an operation given an id
## that is not there), field rows (the career's state fields a backup or an
## earlier save brings in), transition rows (the ways into and out of the two
## blocking states), blocking rows (the rules that hold in a state, and where
## only a screen holds them), and the ratchet, which reads the game's autoloads,
## screens, main scenes and boundary hooks at run time and fails on one with
## no row.
##
## After every write the row reads the career back from the save file
## (CareerSave.read or load_career), never from what the call returned alone.
## A row that cannot run here prints "SKIP: BLOCKED: <reason>"; a cell the
## matrix marks n/a prints "SKIP: n/a: <reason>". A row for a known bug comes
## in two: the -current row pins what the code does today, and its -intended
## twin is a strict expected-fail (_xfail) that fails once the bug is fixed.
## Classes that reach an autoload are load()ed: a --script runner compiles
## before the autoloads exist.

const Tap := preload("res://tests/tap.gd")
const Hub := preload("res://tests/screens/hub.gd")
const Sheets := preload("res://tests/screens/sheets.gd")
const MainMenu := preload("res://tests/screens/main_menu.gd")
const Ran := preload("res://tests/functions_ran.gd")
const Ovr := preload("res://tests/ovr.gd")

var _state: Node
var _router: Node
var _db: Node
var _checks := 0
var _failures: Array[String] = []
var _moves: GDScript
var _arcs: GDScript

## The three principal columns, as the matrix names them.
const COLS := ["local-player", "sacked", "career-over"]
## Each column's career is a different club on its own seed, and the backup
## the rows load is another again, so whose career is on disk is never a coincidence.
const CLUB := {"local-player": "FRE", "sacked": "GEE", "career-over": "RIC"}
const SEED := {"local-player": 4403, "sacked": 4417, "career-over": 4431}
const BACKUP_CLUB := "SYD"
const BACKUP_SEED := 4457
## The finished career with its season over and the off-season open.
const OFFSEASON := "career-over-offseason"

## The matrix: every operation in the inventory (docs/architecture/api-reference.md,
## Operations) with its three cells (local player, sacked, career-over) as the
## doc states them, and how this suite reaches it: "run", or why it cannot.
const WEB_ONLY := "BLOCKED: the operation exists only in the Web build (JavaScriptBridge); the harness has no browser"
const MATRIX := {
	"OP-001": [["allow", "allow", "allow"], WEB_ONLY],
	"OP-002": [["allow", "allow", "allow"], "run"],
	"OP-003": [["allow", "allow", "allow"], "run"],
	"OP-004": [["allow", "n/a", "n/a"], "BLOCKED: needs a build with the perf_probe feature tag; a test run cannot add a feature"],
	"OP-005": [["allow", "allow", "allow"], "run"],
	"OP-006": [["allow", "allow", "allow"], "run"],
	"OP-007": [["allow", "allow", "allow"], "run"],
	"OP-008": [["allow", "allow", "allow"], "run"],
	"OP-009": [["allow", "allow", "allow"], WEB_ONLY],
	"OP-010": [["allow", "allow", "allow"], WEB_ONLY],
	"OP-011": [["allow", "allow", "allow"], WEB_ONLY],
	"OP-012": [["allow", "allow", "allow"], WEB_ONLY],
	"OP-013": [["allow", "allow", "allow"], "run"],
	"OP-014": [["allow", "allow", "allow"], "run"],
	"OP-015": [["allow", "allow", "allow"], "run"],
	"OP-016": [["allow", "allow", "allow"], "run"],
	"OP-017": [["allow", "allow", "allow"], "run"],
	"OP-018": [["allow", "allow", "allow"], "BLOCKED: no build carries res://ground_packs.json and the row would need a pack host; the suite never opens a network connection"],
	"OP-019": [["allow", "allow", "allow"], "run"],
	"OP-020": [["allow", "allow", "allow"], "run"],
	"OP-021": [["allow", "allow", "allow"], "BLOCKED: ScreenLayout._fit_first_window returns on a headless display before it reads the launch arguments"],
	"OP-022": [["n/a", "n/a", "n/a"], "run"],
	"OP-023": [["allow", "allow", "allow"], "run"],
	"OP-024": [["allow", "allow", "allow"], "run"],
	"OP-025": [["allow", "allow", "allow"], "run"],
}
## Why a cell is n/a, by operation.
const NA := {
	"OP-004": "the probe build opens a tool scene and loads no career, so it is never sacked or over",
	"OP-022": "Oval3D.socket_head and its HEAD_SSS read were removed (F-048)",
}

## The ratchet's table. Every autoload the project registers, and the operations it hosts.
const AUTOLOADS := {
	"WebPacks": ["OP-001"],
	"ScreenLayout": ["OP-012", "OP-021", "OP-024", "OP-025"],
	"GameDB": [],
	"GameState": ["OP-002", "OP-008", "OP-013", "OP-014", "OP-015", "OP-016", "OP-017"],
	"MusicManager": [],
	"ScreenTransition": [],
	"Router": ["OP-005", "OP-006", "OP-007", "OP-009", "OP-023"],
}
## Every main scene the project can open at launch, by its setting.
const MAIN_SCENES := {
	"application/run/main_scene": "OP-003",
	"application/run/main_scene.perf_probe": "OP-004",
}
## The inventory's own search for boundary hooks (api-reference.md, Operations),
## run over res://scripts at test time.
const HOOK_PATTERN := "JavaScriptBridge\\.(create_callback|eval|download_buffer)|func _notification|func _(unhandled_)?input\\(|get_cmdline_args|OS\\.get_environment|load_resource_pack|FileDialog\\.new|clipboard_set|HTTPRequest\\.new"
## Each function the search finds (an inner class's as "Class.function"): its operation, or
## "screen: <why>" for a handler that works inside one screen and starts nothing from outside
## the game.
const HOOKS := {
	"scripts/core/ProblemReport.gd::copy": "OP-020",
	"scripts/core/Router.gd::_hook_browser_back": "OP-009",
	"scripts/core/Router.gd::_input": "OP-007",
	"scripts/core/Router.gd::_notification": "OP-005",
	"scripts/core/Router.gd::_unhandled_input": "OP-006",
	"scripts/core/ScreenLayout.gd::_fit_first_window": "OP-021",
	"scripts/core/ScreenLayout.gd::_hold_page_portrait": "OP-012",
	"scripts/core/ScreenLayout.gd::_input": "OP-024",
	"scripts/core/ScreenLayout.gd::_web_ratio": "OP-012",
	"scripts/core/ScreenLayout.gd::is_touch": "OP-012",
	"scripts/core/ScreenLayout.gd::set_fullscreen": "OP-021",
	"scripts/core/WebPacks.gd::_init": "OP-001",
	"scripts/core/WebStorage.gd::answer": "OP-010",
	"scripts/core/WebStorage.gd::ask": "OP-010",
	"scripts/state/GameState.gd::_notification": "OP-008",
	"scripts/ui/SaveFiles.gd::_dialog": "OP-013",
	"scripts/ui/SaveFiles.gd::_web_pick": "OP-011",
	"scripts/ui/SaveFiles.gd::save_to_device": "OP-014",
	"scripts/ui/match/GroundPacks.gd::_load": "OP-018",
	"scripts/ui/match/GroundPacks.gd::base_url": "OP-018",
	"scripts/ui/match/GroundPacks.gd::fetch": "OP-018",
	# The inventory names this hook in its Gotchas, not among its screen-only files.
	"scripts/core/ScreenTransition.gd::_input": "screen: swallows input while the screen cover is up",
	"scripts/ui/ClubTrophies.gd::Cabinet._notification": "screen: its shelves laid out at its width",
	"scripts/ui/ClubTrophies.gd::Pennants._notification": "screen: its flags laid out at its width",
	"scripts/ui/DealParts.gd::Capped._notification": "screen: what it holds is no wider than its most",
	"scripts/ui/DealParts.gd::Facts._notification": "screen: a line of facts breaks between facts at its width",
	"scripts/ui/DraftParts.gd::Crowd._notification": "screen: resize",
	"scripts/ui/DraftParts.gd::Ends._notification": "screen: a row's two ends, the most that fits its width",
	"scripts/ui/DraftParts.gd::Figures._notification": "screen: a strip's figures side by side, on as many lines as they need",
	"scripts/ui/DraftParts.gd::Latest._notification": "screen: as many of the last picks as fit its width",
	"scripts/ui/DraftParts.gd::Places._notification": "screen: resize",
	"scripts/ui/DraftParts.gd::SameLine._notification": "screen: a line that is freed no longer counts in its list",
	"scripts/ui/DraftParts.gd::Turn._input": "screen: takes every press while the turn board is up, and the first ends it",
	"scripts/ui/FormationView.gd::_notification": "screen: resize",
	"scripts/ui/Main.gd::_notification": "screen: resize",
	"scripts/ui/MatchPoster.gd::CrestRoom._notification": "screen: the guernsey drawn as large as its room",
	"scripts/ui/MatchScene.gd::_notification": "screen: resize",
	"scripts/ui/MatchScene.gd::TwoColumns._notification": "screen: a page's parts in one column or two, by its width",
	"scripts/ui/PagedRows.gd::_notification": "screen: resize",
	"scripts/ui/PitchView.gd::_notification": "screen: resize",
	"scripts/ui/SkipTap.gd::_input": "screen: long press",
	"scripts/ui/StaffScene.gd::CardBody._notification": "screen: a card's spare lines, where its height has room for them",
	"scripts/ui/UiKit.gd::FitLine._notification": "screen: the longest words that fit its width",
	"scripts/ui/UiKit.gd::Page._notification": "screen: a page draws its soft edge again when it moves",
	"scripts/ui/UiKit.gd::SectionLabel._notification": "screen: a heading opens with a rule when something stands over it",
	"scripts/ui/UiKit.gd::SectionRule._notification": "screen: the same rule, over a heading's whole row",
	"scripts/ui/UiParts.gd::FitRows._notification": "screen: as many rows as fit its height",
	"scripts/ui/UiParts.gd::NumberPlate._notification": "screen: a number in a row stands on its club's plate",
	"scripts/ui/WordPress.gd::_input": "screen: long press for a word's rule",
	"scripts/ui/match/BenchDrawer.gd::_input": "screen: drawer drag",
	"scripts/ui/match/CallParts.gd::TileGrid._notification": "screen: tiles laid out at its width",
	"scripts/ui/match/ScoreBug.gd::FactLines._notification": "screen: its facts on as many lines as they need",
	"scripts/ui/match/Oval3DBodies.gd::Home._notification": "screen: a man of the 3D match lets his joints go as he is freed",
}
## The career's state fields (the Flags column of docs/architecture/data-model.md)
## that a backup or an earlier save brings in. The matrix's accepted deviation
## (director, 2026-12-03, "Acceptable, note it"): every one is taken from the file.
const FIELDS := ["my_club", "season_year", "start_mode", "offseason_year", "fa_closed_year",
		"first_offseason", "opening_draft", "interview_due", "salary_cap", "dead_cap",
		"department_budget", "department_budget_year", "rival_budgets", "cap_book", "afl_help", "board_pitch", "club_money", "compensation", "pick_owner",
		"xp_grant_key", "challenge", "board", "coach_arcs"]

## The careers each column starts from, as backup bytes, and the backup the rows load.
var _fixture := {}
var _backup := PackedByteArray()
var _backup_fields := {}
## Rows run, by kind, for the closing count.
var _rows := {"matrix": 0, "object": 0, "field": 0, "transition": 0, "blocking": 0}
var _row_skips := {"blocked": 0, "n/a": 0}


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## A strict expected-fail for an intended-behaviour row: `holds` is what the
## finding says should be true and is not yet. It passes while the bug stands
## and fails once it is fixed, so the -current row is deleted then and this
## becomes a plain check. Every call names its finding id itself.
func _xfail(finding: String, holds: bool, row: String) -> void:
	_checks += 1
	if holds:
		var why := "%s %s now holds: the bug looks fixed; delete the -current row and make this a plain check" % [finding, row]
		_failures.append(why)
		push_error(why)
	else:
		print("XFAIL %s: %s" % [finding, row])


func _skip(row: String, reason: String) -> void:
	print("SKIP: %s (%s)" % [reason, row])


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_router = root.get_node("Router")
	_db = root.get_node("GameDB")
	_moves = load("res://scripts/state/ClubMoves.gd")
	_arcs = load("res://scripts/sim/CoachArcs.gd")
	_state.autosave_enabled = false
	# Its own files per process: every worktree shares one user:// folder.
	var tag := OS.get_process_id()
	_state.save_path = "user://test_access_matrix_%d.save" % tag
	_state.settings_path = "user://test_access_matrix_%d.cfg" % tag
	_state.delete_saved_career()
	root.size = Vector2i(390, 844)
	_make_fixtures()
	await _t("_test_access_ratchet")
	await _t("_test_access_matrix")
	await _t("_test_object_rows")
	await _t("_test_field_rows")
	await _t("_test_transition_rows")
	await _t("_test_blocking_rows")
	_state.pending_match = {}
	_state.delete_saved_career()
	DirAccess.remove_absolute(_state.settings_path)
	_state.replay_seed = 0   # every career here set its own seed (SEED, BACKUP_SEED)
	print("Access matrix rows: matrix %d (%d blocked, %d n/a), object %d, field %d, transition %d, blocking %d" % [
			_rows["matrix"], _row_skips["blocked"], _row_skips["n/a"], _rows["object"], _rows["field"],
			_rows["transition"], _rows["blocking"]])
	print(Ran.line("Access matrix", self))
	for f in _failures:
		print("  FAIL: " + f)
	quit(1 if not _failures.is_empty() else 0)


# ---------------------------------------------------------------------------
# Fixtures: one career per column, saved and exported once
# ---------------------------------------------------------------------------
func _make_fixtures() -> void:
	for col in COLS:
		_fixture[col] = _make_career(col)
	_state.delete_saved_career()
	_reset()
	_state.career_seed = BACKUP_SEED
	_state.replay_seed = BACKUP_SEED
	_state.start_season(BACKUP_CLUB, _db.club_list(BACKUP_CLUB))
	_mark_backup_fields()
	_state.save_career()
	_backup = CareerSave.export_bytes(_state.save_path)
	_check(not _backup.is_empty(), "the %s backup exports" % BACKUP_CLUB)
	# What the backup holds, read back from the file.
	_reset()
	_load()
	for f in FIELDS:
		_backup_fields[f] = _copy(_state.get(_prop(f)))
	# A field row proves where a value came from only when the backup's value
	# differs from the career it replaces.
	for col in COLS:
		_put(col)
		for f in FIELDS:
			_check(var_to_str(_state.get(_prop(f))) != var_to_str(_backup_fields[f]),
					"the backup's %s differs from the %s career's, so its field row can tell the files apart" % [f, col])
	_state.delete_saved_career()
	_reset()


## A career for `col`: a season under way, then sacked with jobs on offer, or
## sacked with none left (the setup tests/run_career_ui_tests.gd uses).
func _make_career(col: String) -> PackedByteArray:
	_state.delete_saved_career()
	_reset()
	_state.career_seed = int(SEED[col])
	_state.replay_seed = int(SEED[col])
	var club: String = CLUB[col]
	_state.start_season(club, _db.club_list(club))
	_state.week_events = []
	if col != "local-player":
		_state.coach_arcs = _arcs.ensure(_state.coach_arcs)
		var st: Dictionary = _state.coach_arcs
		_state.board["sacked"] = true
		st["sack"] = {"from": club, "year": int(_state.season_year), "heir": ""}
		st["offers"] = _moves._jobs_after_sack(_state, st)
		if col == "career-over":
			st["offers"] = []
			st["coach"]["reprieves"] = 0
			_state.board["warned"] = true
			_state.board["confidence"] = 25
	_check(_state.save_career(), "the %s career saves" % col)
	var bytes := CareerSave.export_bytes(_state.save_path)
	_check(not bytes.is_empty(), "the %s career exports" % col)
	return bytes


## Values in the backup that no column's career has, so a field read after a
## load shows which file it came from.
func _mark_backup_fields() -> void:
	_state.offseason_year = 2025
	_state.fa_closed_year = 2025
	_state.opening_draft = true
	_state.interview_due = true
	_state.salary_cap = int(_state.salary_cap) + 12345
	_state.dead_cap = {BACKUP_CLUB: {"year": int(_state.season_year), "amount": 54321}}
	_state.department_budget_year = 2025
	_state.rival_budgets = {BACKUP_CLUB: {"recruiting": 0, "development": 0, "high_performance": 0}}
	_state.cap_book = {BACKUP_CLUB: {"year": 2025, "bank": {"2024": 100000}, "fine": 0, "over": 0}}
	_state.afl_help = {"year": 2025, "bad": {BACKUP_CLUB: 2}, "given": {}}
	_state.board_pitch = {"asked": {BACKUP_CLUB: {"year": 2026, "yes": true, "chance": 64}}}
	_state.club_money = {BACKUP_CLUB: {"revenue": 1234567, "was": 0, "finish": "", "over": [2024]}, "settled": 2025}
	_state.compensation = [{"club": BACKUP_CLUB, "player": "access_matrix_comp", "name": "Access Row",
			"to": "MEL", "salary": 1, "years": 1, "value": 1, "after": 1}]
	_state.pick_owner = {"2027:1:%s" % BACKUP_CLUB: "MEL"}
	_state.set(_prop("xp_grant_key"), "access|matrix|%s|MEL" % BACKUP_CLUB)
	_state.board["confidence"] = 61
	# A year no column's career is in, so the year tells the files apart.
	_state.season_year = int(_state.season_year) + 1
	_state.start_mode = "real"
	_state.first_offseason = 3
	_state.department_budget = {"recruiting": 0, "development": 2, "high_performance": 1}
	_state.challenge = {"access_matrix_mark": BACKUP_CLUB}


## The GameState property a save field is kept in (the save key and the
## property differ for one field).
func _prop(field: String) -> String:
	return "_xp_grant_key" if field == "xp_grant_key" else field


## Clears the career in memory, or opens the one on disk, without parsing
## the game's data files again. reset() reparses them once a career has
## touched the player records (about two seconds); every row here starts
## from a save that carries its own lists, and no row reads a rating, so the
## suite reuses what is loaded.
func _reset() -> void:
	_db.pristine = true
	_state.reset()


func _load() -> bool:
	_db.pristine = true
	return _state.load_career()


func _copy(v):
	return v.duplicate(true) if (v is Dictionary or v is Array) else v


## Makes `col`'s career the only save on disk and loads it, as Continue does.
func _put(col: String) -> bool:
	_state.pending_match = {}
	_state.delete_saved_career()
	if CareerSave.import_bytes(_fixture[col], _state.save_path) != "":
		return false
	return _load()


## `col`'s career with `earlier` (backup bytes) as its newest earlier save (slot 1).
func _put_with_earlier(col: String, earlier: PackedByteArray) -> bool:
	_state.pending_match = {}
	_state.delete_saved_career()
	if CareerSave.import_bytes(earlier, _state.save_path) != "":
		return false
	if CareerSave.import_bytes(_fixture[col], _state.save_path) != "":
		return false
	return _load()


func _disk() -> Dictionary:
	return CareerSave.read(_state.save_path)


func _disk_club() -> String:
	return str(_disk().get("my_club", ""))


func _disk_bytes() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(_state.save_path)


func _settle(frames := 4) -> void:
	for i in range(frames):
		await process_frame


## The hub for the career in memory, past anything the week put over it.
func _to_hub() -> bool:
	_router.stack = ["main"]
	_router.go("hub")
	await _settle()
	if _router.current() == "press":
		_router.handle_back(true)
		await _settle(8)
	await Hub.clear_sheets(self)
	return _router.current() == "hub" and current_scene != null


## Scrolls `c` into its sheet's view before a finger reaches for it.
func _reveal(c: Control) -> void:
	if c == null:
		return
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			(p as ScrollContainer).ensure_control_visible(c)
			break
		p = p.get_parent()
	await _settle()


func _tap(c: Control) -> String:
	if c == null:
		return "no control"
	await _reveal(c)
	var why: String = await Tap.tap(c)
	await _settle()
	return why


## The column's state, read from the career in memory.
func _state_of() -> String:
	if _moves.career_over(_state):
		return "career-over"
	return "sacked" if _state.is_sacked() else "local-player"


# ---------------------------------------------------------------------------
# The ratchet
# ---------------------------------------------------------------------------
## Reads what the game exposes at run time and fails on anything with no row:
## an autoload, a main scene, a screen key, a boundary hook. A new one needs
## its access decision here and in docs/security/authorization.md first.
func _test_access_ratchet() -> void:
	# The matrix itself: 25 operations, three cells each.
	_check(MATRIX.size() == 25, "the matrix holds the inventory's 25 operations (%d)" % MATRIX.size())
	for i in range(1, 26):
		var op := "OP-%03d" % i
		_check(MATRIX.has(op) and (MATRIX[op][0] as Array).size() == COLS.size(), "%s has a row with three cells" % op)
	# Autoloads.
	var seen := []
	for p in ProjectSettings.get_property_list():
		var n := str(p["name"])
		if n.begins_with("autoload/"):
			seen.append(n.trim_prefix("autoload/"))
	_check(seen.size() == AUTOLOADS.size(), "the project registers %d autoloads, the table %d" % [seen.size(), AUTOLOADS.size()])
	for a in seen:
		_check(AUTOLOADS.has(a), "autoload %s has a row in the ratchet's table" % a)
	# Main scenes.
	var mains := 0
	for p in ProjectSettings.get_property_list():
		var n := str(p["name"])
		if n == "application/run/main_scene" or n.begins_with("application/run/main_scene."):
			mains += 1
			_check(MAIN_SCENES.has(n), "main scene setting %s has an operation" % n)
	_check(mains == MAIN_SCENES.size(), "%d main scene settings, %d in the table" % [mains, MAIN_SCENES.size()])
	# Screens: every Router key opens through OP-023, so each must resolve.
	var scenes: Dictionary = load("res://scripts/core/Router.gd").SCENES
	_check(scenes.size() >= 20, "Router lists its screens (%d)" % scenes.size())
	for key in scenes:
		_check(ResourceLoader.exists(str(scenes[key])), "OP-023 screen key %s opens %s" % [key, scenes[key]])
	# Boundary hooks: the inventory's own search, run now.
	var re := RegEx.create_from_string(HOOK_PATTERN)
	var fn_re := RegEx.create_from_string("^(\\t?)(?:static )?func ([A-Za-z0-9_]+)")
	var class_re := RegEx.create_from_string("^class ([A-Za-z0-9_]+)")
	var found := {}
	var matches := 0
	for path in _scripts("res://scripts"):
		var fn := ""
		var inner := ""
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var opens := class_re.search(line)
			if opens != null:
				inner = opens.get_string(1) + "."
			var m := fn_re.search(line)
			if m != null:
				if m.get_string(1) == "":
					inner = ""
				fn = inner + m.get_string(2)
			if re.search(line) != null:
				matches += 1
				found["%s::%s" % [path.trim_prefix("res://"), fn]] = true
	print("Access ratchet: %d autoloads, %d main scenes, %d screen keys, %d boundary hook lines in %d functions" % [
			seen.size(), mains, scenes.size(), matches, found.size()])
	for k in found:
		_check(HOOKS.has(k), "boundary hook %s has a row (an operation, or a screen's own handler)" % k)
	for k in HOOKS:
		_check(found.has(k), "the ratchet's row %s still matches a boundary hook" % k)


func _scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out


# ---------------------------------------------------------------------------
# The matrix: 25 operations x 3 columns
# ---------------------------------------------------------------------------
func _test_access_matrix() -> void:
	var ops := MATRIX.keys()
	ops.sort()
	for op in ops:
		var cells: Array = MATRIX[op][0]
		var how: String = MATRIX[op][1]
		for i in COLS.size():
			var col: String = COLS[i]
			var row := "%s-%s" % [op, col]
			_rows["matrix"] += 1
			if str(cells[i]) == "n/a":
				_row_skips["n/a"] += 1
				_skip(row, "n/a: " + str(NA[op]))
				continue
			if how != "run":
				_row_skips["blocked"] += 1
				_skip(row, how)
				continue
			_check(str(cells[i]) == "allow", "%s: the matrix says %s" % [row, cells[i]])
			_check(_put(col) and _state_of() == col, "%s: the %s career loads in its state" % [row, col])
			await call("_op_" + op.substr(3), col, row)
	_state.autosave_enabled = false
	_state.pending_match = {}


## OP-002, launch reads the settings file. Run in this process on the live
## GameState: a real relaunch is not run (the closest layer). Old sound keys
## in the file are carried over and rewritten.
func _op_002(col: String, row: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(_state.settings_path)
	cfg.set_value("ui", "music_level", 0.5)
	if cfg.has_section_key("ui", "volume"):
		cfg.erase_section_key("ui", "volume")
	cfg.save(_state.settings_path)
	_state._ready()
	var after := ConfigFile.new()
	after.load(_state.settings_path)
	_check(not after.has_section_key("ui", "music_level") and after.has_section_key("ui", "volume"),
			"%s: launch carries the old sound level over and rewrites the settings file" % row)
	_check(_state_of() == col, "%s: reading the settings leaves the career as it was" % row)


## OP-003, the main scene opens at launch with the career on disk: Continue is offered.
func _op_003(_col: String, row: String) -> void:
	_reset()
	_router.stack = []
	change_scene_to_file("res://scenes/Main.tscn")
	await _settle(8)
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/Main.tscn",
			"%s: the main scene opens" % row)
	_check(MainMenu.has_continue(self), "%s: the main menu offers Continue for the saved career" % row)


## OP-005, the OS back request (Android's gesture), handed to the Router's own
## handler. The engine sends it down the whole tree; sent that way here, the
## headless screen swap (no cover) runs inside the walk and the engine refuses
## it, so the row starts at Router._notification (the closest layer).
func _op_005(col: String, row: String) -> void:
	await _back_from_hub(col, row, func(): _router.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST))
	# On the main menu the OS back leaves the game, saving first.
	var left := [false]
	_router.quit_hook = func(): left[0] = true
	_load()
	_state.board["access_matrix_mark"] = row
	_state.mark_dirty()
	_state.autosave_enabled = true
	_router.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _settle()
	_state.autosave_enabled = false
	_router.quit_hook = Callable()
	_check(left[0], "%s: OS back on the main menu leaves the game" % row)
	_check(str((_disk().get("board", {}) as Dictionary).get("access_matrix_mark", "")) == row,
			"%s: leaving saves the career first (read back from the file)" % row)


## OP-006, Escape, through the window's input like a key press.
func _op_006(col: String, row: String) -> void:
	await _back_from_hub(col, row, func():
		var k := InputEventKey.new()
		k.keycode = KEY_ESCAPE
		k.physical_keycode = KEY_ESCAPE
		k.pressed = true
		root.push_input(k)
		var up := k.duplicate()
		up.pressed = false
		root.push_input(up))


## OP-007, the mouse's back button, through the window's input.
func _op_007(col: String, row: String) -> void:
	await _back_from_hub(col, row, func():
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_XBUTTON1
		b.position = Vector2(100, 100)
		b.pressed = true
		root.push_input(b)
		var up := b.duplicate()
		up.pressed = false
		root.push_input(up))


## Back from the hub, sent by `send`, lands on the main menu with the career kept on disk.
func _back_from_hub(col: String, row: String, send: Callable) -> void:
	_check(await _to_hub(), "%s: the %s hub opens" % [row, col])
	_db.pristine = true
	send.call()
	await _settle(8)
	_check(_router.current() == "main", "%s: back from the hub opens the main menu (at %s)" % [row, _router.current()])
	_check(_disk_club() == CLUB[col], "%s: the career stays on disk" % row)


## OP-008, the OS pausing, defocusing or closing the app: a dirty career is saved.
func _op_008(col: String, row: String) -> void:
	_state.autosave_enabled = true
	for what in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_CLOSE_REQUEST]:
		var mark := "%s-%d" % [row, what]
		_state.board["access_matrix_mark"] = mark
		_state.mark_dirty()
		_state.propagate_notification(what)
		_check(str((_disk().get("board", {}) as Dictionary).get("access_matrix_mark", "")) == mark,
				"%s: notification %d saves the career (read back from the file)" % [row, what])
	_state.autosave_enabled = false
	_check(_state_of() == col and _disk_club() == CLUB[col], "%s: the saved career is still the %s one" % [row, col])


## OP-013, Load a backup: the backup becomes the career save, and the career
## it replaces is kept as an earlier save. The picker is native, so the row
## starts at GameState.import_career (the closest layer).
func _op_013(col: String, row: String) -> void:
	var why: String = _state.import_career(_backup)
	_check(why == "", "%s: the backup loads (%s)" % [row, why])
	_check(_disk_club() == BACKUP_CLUB, "%s: the save on disk is the backup's career (%s)" % [row, _disk_club()])
	var earlier: Array = _state.saved_career_history()
	_check(not earlier.is_empty() and str((earlier[0] as Dictionary).get("club", "")) != ""
			and CareerSave.read(_state.save_path + ".old1").get("my_club", "") == CLUB[col],
			"%s: the %s career is kept as the newest earlier save" % [row, col])


## OP-014, Back up: the career is saved first and its file handed over whole.
func _op_014(col: String, row: String) -> void:
	_state.board["access_matrix_mark"] = row
	var bytes: PackedByteArray = _state.export_career()
	_check(not bytes.is_empty(), "%s: the backup has bytes" % row)
	var scratch: String = _state.save_path + ".export_check"
	CareerSave.delete(scratch)
	_check(CareerSave.import_bytes(bytes, scratch) == "", "%s: the backup reads as a career file" % row)
	var back := CareerSave.read(scratch)
	_check(str(back.get("my_club", "")) == CLUB[col]
			and str((back.get("board", {}) as Dictionary).get("access_matrix_mark", "")) == row,
			"%s: the backup is the %s career as it is now (saved first)" % [row, col])
	CareerSave.delete(scratch)


## OP-015, Continue: the career on disk opens in the state it was saved in.
func _op_015(col: String, row: String) -> void:
	_reset()
	_check(_load(), "%s: Continue opens the save" % row)
	_check(str(_state.my_club) == CLUB[col] and _state_of() == col, "%s: the career opens as %s at %s" % [row, col, CLUB[col]])


## OP-016, Restore an earlier save: real taps from the hub's Settings.
func _op_016(col: String, row: String) -> void:
	_check(_put_with_earlier(col, _backup), "%s: the %s career has the backup as an earlier save" % [row, col])
	_check(await _to_hub(), "%s: the %s hub opens" % [row, col])
	_check(await _tap(Hub.settings_button(self)) == "", "%s: a finger reaches Settings on the %s hub" % [row, col])
	var line := Sheets.earlier_save(self, 1, null, true)
	_check(line != null, "%s: Settings lists the earlier save" % row)
	var why := "no earlier save line"
	if line != null:
		_check(await Sheets.turn_to(self, line) == "", "%s: a finger turns Settings to the saves" % row)
		_db.pristine = true
		why = await _tap(Sheets.restore_save(self, line))
	await _settle(8)
	_check(why == "", "%s: a finger reaches Restore (%s)" % [row, why])
	_check(_disk_club() == BACKUP_CLUB, "%s: the save on disk is the earlier career (%s)" % [row, _disk_club()])
	_check(str(_state.my_club) == BACKUP_CLUB, "%s: the restored career is the one in play" % row)


## OP-017, Delete career: real taps from the hub's Settings, then its question.
func _op_017(col: String, row: String) -> void:
	_check(await _to_hub(), "%s: the %s hub opens" % [row, col])
	_check(await _tap(Hub.settings_button(self)) == "", "%s: a finger reaches Settings on the %s hub" % [row, col])
	_check(await Sheets.turn_to(self, Sheets.options_delete(self, null, true)) == "", "%s: a finger turns Settings to the career" % row)
	_check(await _tap(Sheets.options_delete(self, null, true)) == "", "%s: a finger reaches Delete career" % row)
	_db.pristine = true
	_check(await _tap(Sheets.options_delete_confirm(self, null, true)) == "", "%s: a finger reaches the confirm" % row)
	await _settle(8)
	_check(not _state.has_saved_career() and not FileAccess.file_exists(_state.save_path),
			"%s: the career file is gone" % row)
	_check(not _state.has_career() and _router.current() == "main", "%s: no career in play, on the main menu" % row)


## OP-019, the cached ground packs are tidied: a pack the build does not list goes.
func _op_019(col: String, row: String) -> void:
	var gp: GDScript = load("res://scripts/ui/match/GroundPacks.gd")
	DirAccess.make_dir_recursive_absolute(gp.DIR)
	var stray: String = gp.DIR + "access_matrix_stray.pck"
	var f := FileAccess.open(stray, FileAccess.WRITE)
	f.store_string("not a pack")
	f.close()
	gp.tidy()
	_check(not FileAccess.file_exists(stray), "%s: a pack the build does not list is removed" % row)
	_check(_disk_club() == CLUB[col], "%s: the career is untouched" % row)


## OP-020, Report a problem. A headless display has no clipboard to read back,
## so the row checks the note copy() hands to it.
func _op_020(_col: String, row: String) -> void:
	var report: GDScript = load("res://scripts/core/ProblemReport.gd")
	var text: String = report.copy("hub")
	_check(text.contains("Seed: %d" % int(_state.career_seed)) and text.contains("Screen: hub"),
			"%s: the report names this career's seed and the screen" % row)


## OP-022 has no runnable cell (n/a in every column).
func _op_022(_col: String, _row: String) -> void:
	pass


## OP-023, open a screen by key: the screen opens and a dirty career is saved on the way.
func _op_023(_col: String, row: String) -> void:
	_state.autosave_enabled = true
	_state.board["access_matrix_mark"] = row
	_state.mark_dirty()
	_router.stack = ["main"]
	_router.go("almanac")
	await _settle(8)
	_state.autosave_enabled = false
	_check(_router.current() == "almanac" and current_scene != null
			and current_scene.scene_file_path == "res://scenes/AlmanacScene.tscn", "%s: the almanac opens" % row)
	_check(str((_disk().get("board", {}) as Dictionary).get("access_matrix_mark", "")) == row,
			"%s: the dirty career is saved on the way (read back from the file)" % row)


## OP-024, Alt+Enter on a desktop: fullscreen flips in the settings file.
func _op_024(_col: String, row: String) -> void:
	var before: bool = _state.fullscreen()
	var k := InputEventKey.new()
	k.keycode = KEY_ENTER
	k.physical_keycode = KEY_ENTER
	k.alt_pressed = true
	k.pressed = true
	root.push_input(k)
	await _settle()
	var cfg := ConfigFile.new()
	cfg.load(_state.settings_path)
	_check(bool(cfg.get_value("ui", "fullscreen", true)) == (not before),
			"%s: Alt+Enter flips fullscreen in the settings file" % row)
	_state.set_setting("fullscreen", before)


## OP-025, the window is resized: the screen's units are worked out again.
func _op_025(_col: String, row: String) -> void:
	root.size = Vector2i(700, 1000)
	await _settle()
	var wide: Vector2i = root.content_scale_size
	root.size = Vector2i(390, 844)
	await _settle()
	var narrow: Vector2i = root.content_scale_size
	_check(wide != narrow and narrow.x > 0 and absf(float(narrow.x) / narrow.y - 390.0 / 844.0) < 0.01,
			"%s: a resize sets the screen's units again (%s, then %s)" % [row, wide, narrow])


# ---------------------------------------------------------------------------
# Object rows: an operation given an id that is not there
# ---------------------------------------------------------------------------
func _test_object_rows() -> void:
	for col in COLS:
		for slot in [99, -1]:
			var row := "OP-016-%s-slot-%s" % [col, "past-history" if slot == 99 else "negative"]
			_rows["object"] += 1
			_check(_put_with_earlier(col, _backup), "%s: the career loads" % row)
			var before := _disk_bytes()
			_check(not _state.restore_saved_career(slot), "%s: restoring slot %d is refused" % [row, slot])
			_check(_disk_bytes() == before, "%s: the save on disk is unchanged" % row)
		var row := "OP-023-%s-unknown-screen-refused" % col
		_rows["object"] += 1
		_check(_put(col), "%s: the career loads" % row)
		_router.stack = ["main"]
		var scene_before := current_scene
		_router.go("access_matrix_no_such_screen")
		await _settle()
		_check(_router.stack == ["main"] and current_scene == scene_before,
				"%s: a screen key that does not exist opens nothing and is not pushed" % row)


# ---------------------------------------------------------------------------
# Field rows: the career's state fields a backup or an earlier save brings in
# ---------------------------------------------------------------------------
func _test_field_rows() -> void:
	_check(FIELDS.size() == 23, "23 state fields in the table (%d)" % FIELDS.size())
	for col in COLS:
		# OP-013: Load a backup, then open it as the menu does.
		_check(_put(col), "OP-013-%s: the career loads" % col)
		_check(_state.import_career(_backup) == "" and _load(), "OP-013-%s: the backup loads" % col)
		_fields_match("OP-013", col)
		# OP-016: Restore an earlier save, then open it.
		_check(_put_with_earlier(col, _backup), "OP-016-%s: the career loads" % col)
		_check(_state.restore_saved_career(1) and _load(), "OP-016-%s: the earlier save restores" % col)
		_fields_match("OP-016", col)


func _fields_match(op: String, col: String) -> void:
	for f in FIELDS:
		var row := "%s-%s-field-%s" % [op, col, f]
		_rows["field"] += 1
		var now = _state.get(_prop(f))
		_check(var_to_str(now) == var_to_str(_backup_fields[f]),
				"%s: the field is taken from the file (%s, file %s)" % [row, _short(now), _short(_backup_fields[f])])


func _short(v) -> String:
	var s := var_to_str(v)
	return s if s.length() <= 80 else s.substr(0, 80) + "..."


# ---------------------------------------------------------------------------
# Transition rows: into and out of sacked and career-over
# ---------------------------------------------------------------------------
func _test_transition_rows() -> void:
	# Take the job: sacked to the off-season at the new club.
	var row := "T-sacked-take-job"
	_rows["transition"] += 1
	_check(_put("sacked"), "%s: the sacked career loads" % row)
	var offers: Array = _moves.offers(_state)
	_check(not offers.is_empty(), "%s: the sacked coach has offers" % row)
	if not offers.is_empty():
		var to := str((offers[0] as Dictionary)["code"])
		_check(_moves.take_job(_state, to), "%s: he takes the job at %s" % [row, to])
		_check(_state.save_career() and _load(), "%s: saves and opens again" % row)
		_check(not _state.is_sacked() and _moving_to() == to, "%s: no longer sacked, his move to %s booked" % [row, to])
	# Retire: sacked to career-over.
	row = "T-sacked-retire"
	_rows["transition"] += 1
	_check(_put("sacked"), "%s: the sacked career loads" % row)
	_moves.retire_coach(_state)
	_check(_state.save_career() and _load(), "%s: saves and opens again" % row)
	_check(_moves.career_over(_state) and _moves.retired(_state), "%s: the career is over, retired" % row)
	# Restore and Load a backup bring back a moment from before the sacking.
	for col in ["sacked", "career-over"]:
		row = "T-%s-restore-earlier" % col
		_rows["transition"] += 1
		_check(_put_with_earlier(col, _fixture["local-player"]), "%s: the career loads" % row)
		_check(_state.restore_saved_career(1) and _load(), "%s: the earlier save restores" % row)
		_check(_state_of() == "local-player" and str(_state.my_club) == CLUB["local-player"],
				"%s: the restored career is in play, not sacked (%s)" % [row, _state_of()])
		row = "T-%s-load-backup" % col
		_rows["transition"] += 1
		_check(_put(col), "%s: the career loads" % row)
		_check(_state.import_career(_fixture["local-player"]) == "" and _load(), "%s: the backup loads" % row)
		_check(_state_of() == "local-player", "%s: the loaded career is not sacked (%s)" % [row, _state_of()])
	# Delete career: career-over to no career (Options' confirm runs these two).
	row = "T-career-over-delete"
	_rows["transition"] += 1
	_check(_put("career-over"), "%s: the career loads" % row)
	_state.delete_saved_career()
	_reset()
	_check(not _state.has_saved_career() and not _state.has_career(), "%s: no career on disk or in play" % row)
	# A sacked coach cannot skip ahead (a deny; deny-proof sample).
	row = "T-sacked-skip-begin-refused"
	_rows["transition"] += 1
	_check(_put("sacked"), "%s: the career loads" % row)
	var round_before := int(_state.season.round_index)
	var r: Dictionary = _state.skip_begin()
	# A refusal answers ok false and done; a skip that starts answers neither.
	_check(not bool(r.get("ok", true)) and bool(r.get("done", false))
			and int(_state.season.round_index) == round_before and _state.is_sacked(),
			"%s: skipping ahead is refused and the season stands" % row)
	_state.save_career()
	_check(int((_disk().get("season", {}) as Dictionary).get("round_index", -1)) == round_before,
			"%s: the season on disk stands" % row)
	# A season step reached while sacked, headless, takes the first offer.
	row = "T-sacked-season-step-takes-first-offer"
	_rows["transition"] += 1
	_check(_put("sacked"), "%s: the career loads" % row)
	var first := str(((_moves.offers(_state) as Array)[0] as Dictionary).get("code", "")) if not _moves.offers(_state).is_empty() else ""
	_state.start_next_season()
	_check(not _state.is_sacked() and first != "" and _moving_to() == first,
			"%s: headless, the sacking settles on the first job (%s, booked %s)" % [row, first, _moving_to()])
	# A finished career never rolls on, even with its season over (denies; deny-proof sample).
	row = "T-career-over-start-next-season-refused"
	_rows["transition"] += 1
	_check(_career_over_at_offseason(), "%s: the finished career reaches its off-season" % row)
	var year := int(_state.season_year)
	_check(not _state.start_next_season() and int(_state.season_year) == year and _moves.career_over(_state),
			"%s: the next season does not start" % row)
	row = "T-career-over-begin-intake-draft-refused"
	_rows["transition"] += 1
	_check(_career_over_at_offseason(), "%s: the finished career reaches its off-season" % row)
	var draft_before = _state.draft
	_check(not _state.begin_intake_draft() and _state.draft == draft_before and _moves.career_over(_state),
			"%s: the intake draft does not open" % row)


## The club his booked move goes to (a joining club takes him when it joins,
## so my_club can stay put until then).
func _moving_to() -> String:
	var mv = (_state.coach_arcs as Dictionary).get("move", {})
	return str(mv.get("to", "")) if mv is Dictionary else ""


## The career-over career with its season marked over and the off-season open,
## as tests/run_recruit_undo_tests.gd reaches it (no match played).
## Built once (opening the off-season takes about 20 seconds); each row loads it.
func _career_over_at_offseason() -> bool:
	if not _fixture.has(OFFSEASON):
		if not _put("career-over"):
			return false
		_state.season.round_index = _state.season.fixture.size()
		_state.ensure_finals()
		_state.season.finals["done"] = true
		# As a save from before 31 December 2026 has it: since then the off-season waits
		# while someone can carry the career on (Heirs.choosing).
		_state.board["sacked"] = false
		_state.open_offseason()
		_state.board["sacked"] = true
		_spare_players()
		_state.save_career()
		_fixture[OFFSEASON] = CareerSave.export_bytes(_state.save_path)
	return _put(OFFSEASON) and _moves.career_over(_state) and _state.offseason_open()


# ---------------------------------------------------------------------------
# Blocking rows: what holds in a state, and where only a screen holds it
# ---------------------------------------------------------------------------
func _test_blocking_rows() -> void:
	# The hub of a sacked or finished career shows no list or trade buttons.
	for col in ["sacked", "career-over"]:
		var row := "B-%s-hub-no-recruiting-buttons" % col
		_rows["blocking"] += 1
		_check(_put(col) and await _to_hub(), "%s: the hub opens" % row)
		_check(Hub.week_actions(self, null, true) == null and Hub.settings_button(self) != null,
				"%s: no week's actions (Trades & Contracts among them), Settings stays" % row)
	# Mid-match, autosave refuses (a deny; deny-proof sample).
	var row := "B-mid-match-autosave-refused"
	_rows["blocking"] += 1
	_check(_put("local-player"), "%s: the career loads" % row)
	var before := _disk_bytes()
	_state.pending_match = {"home": CLUB["local-player"], "away": "STK", "access_matrix": true}
	_state.board["access_matrix_mark"] = row
	_state.mark_dirty()
	_state.autosave_enabled = true
	_check(not _state.autosave(), "%s: autosave refuses" % row)
	_state.autosave_enabled = false
	_check(_disk_bytes() == before, "%s: the save on disk is unchanged" % row)
	# Mid-match, Settings' file buttons are disabled (a deny; deny-proof sample).
	row = "B-mid-match-file-buttons-disabled"
	_rows["blocking"] += 1
	_check(_put_with_earlier("local-player", _backup) and await _to_hub(), "%s: the hub opens" % row)
	_state.pending_match = {"home": CLUB["local-player"], "away": "STK", "access_matrix": true}
	before = _disk_bytes()
	_check(await _tap(Hub.settings_button(self)) == "", "%s: a finger reaches Settings" % row)
	var exp := Sheets.saves_export(self, null, true) as Button
	var imp := Sheets.saves_import(self, null, true) as Button
	var line := Sheets.earlier_save(self, 1, null, true)
	_check(line != null and await Sheets.turn_to(self, line) == "", "%s: a finger turns Settings to the saves" % row)
	var res: Button = Sheets.restore_save(self, line) as Button if line != null else null
	_check(exp != null and imp != null and res != null, "%s: Back up, Load a backup and Restore are on the sheet" % row)
	_check(exp != null and exp.disabled and imp != null and imp.disabled and res != null and res.disabled,
			"%s: all three are disabled mid-match" % row)
	if res != null:
		await _tap(res)
	_check(_disk_bytes() == before and str(_state.my_club) == CLUB["local-player"],
			"%s: a finger on Restore changes nothing" % row)
	_state.pending_match = {}
	# F-060: in a finished career's off-season, GameState itself refuses
	# recruiting calls, not only the screens.
	row = "B-career-over-release-player"
	_rows["blocking"] += 1
	_check(_career_over_at_offseason(), "%s: the finished career reaches its off-season" % row)
	var pid := str((_state.my_list[_state.my_list.size() - 1] as Dictionary)["id"])
	var rel: Dictionary = _state.release_player(pid)
	_state.save_career()
	_check(not bool(rel.get("ok", false)) and str(rel.get("code", "")) == "career_over",
			"%s: the release is refused (%s)" % [row, rel.get("reason", "")])
	_check(_disk_list_has(pid), "%s: the player is still on the list on disk" % row)
	var re: Dictionary = _state.offer_contract(pid, 500000, 1)
	_check(str(re.get("code", "")) == "career_over", "%s: a re-signing offer is refused too (%s)" % [row, re.get("reason", "")])
	if not _state.free_agents.is_empty():
		var fa: Dictionary = _state.offer_free_agent(str((_state.free_agents[0] as Dictionary)["id"]), 500000, 1)
		_check(str(fa.get("code", "")) == "career_over", "%s: a free-agent offer is refused too (%s)" % [row, fa.get("reason", "")])
	row = "B-career-over-make-trade"
	_rows["blocking"] += 1
	_check(_career_over_at_offseason(), "%s: the finished career reaches its off-season" % row)
	var mine := _best(_state.my_list)
	var theirs := _worst((_state.season.lists as Dictionary).get(BACKUP_CLUB, []))
	var trade: Dictionary = _state.make_trade(BACKUP_CLUB, [mine], [theirs])
	_state.save_career()
	_check(not bool(trade.get("ok", false)), "%s: the trade is refused (%s)" % [row, trade.get("reason", "")])
	_check(_disk_list_has(mine) and not _disk_list_has(theirs), "%s: both lists on disk are unchanged" % row)
	# F-061: mid-match, GameState itself refuses Load a backup and Restore.
	row = "B-mid-match-import"
	_rows["blocking"] += 1
	_check(_put("local-player"), "%s: the career loads" % row)
	_state.pending_match = {"home": CLUB["local-player"], "away": "STK", "access_matrix": true}
	before = _disk_bytes()
	var why: String = _state.import_career(_backup)
	_check(why != "", "%s: loading a backup mid-match is refused (%s)" % [row, why])
	_check(_disk_bytes() == before, "%s: the save on disk is unchanged" % row)
	row = "B-mid-match-restore"
	_rows["blocking"] += 1
	_check(_put_with_earlier("local-player", _backup), "%s: the career loads" % row)
	_state.pending_match = {"home": CLUB["local-player"], "away": "STK", "access_matrix": true}
	before = _disk_bytes()
	var restored: bool = _state.restore_saved_career(1)
	_check(not restored, "%s: restoring an earlier save mid-match is refused" % row)
	_check(_disk_bytes() == before, "%s: the save on disk is unchanged" % row)
	_state.pending_match = {}


## Room on the list for one release (tests/run_recruit_undo_tests.gd does the same).
func _spare_players() -> void:
	var base: Dictionary = _state.my_list[_state.my_list.size() - 1]
	for i in range(3):
		var extra: Dictionary = base.duplicate(true)
		extra["id"] = "access_matrix_extra_%d" % i
		extra["contract_years"] = 2
		extra.erase("resigned")
		extra.erase("retiring")
		_state.my_list.append(extra)


## Whether `pid` is on a club's list in the save file: `club`'s, or by
## default the career's own club's.
func _disk_list_has(pid: String, club := "") -> bool:
	var d := _disk()
	if club == "":
		club = str(d.get("my_club", ""))
	var season = d.get("season", {})
	var list = (season.get("lists", {}) as Dictionary).get(club, []) if season is Dictionary else []
	for p in list:
		if p is Dictionary and str(p.get("id", "")) == pid:
			return true
	return false


func _best(list: Array) -> String:
	var best: Dictionary = {}
	for p in list:
		if best.is_empty() or int(Ovr.of(p)) > int(Ovr.of(best)):
			best = p
	return str(best.get("id", ""))


## Their weakest player who has not asked out (one who has goes only where he named).
func _worst(list: Array) -> String:
	var worst: Dictionary = {}
	for p in list:
		if _state.trade_requests.has(str(p["id"])):
			continue
		if worst.is_empty() or int(Ovr.of(p)) < int(Ovr.of(worst)):
			worst = p
	return str(worst.get("id", ""))
