## The main menu (scenes/Main.tscn, route "main"): its buttons, by name, in one
## place. See tests/screens/screen.gd for how the wrappers work.

const S := preload("res://tests/screens/screen.gd")


## A fresh launch: nothing behind the menu.
static func open(t: SceneTree) -> bool:
	S.router(t).stack = []
	S.router(t).go("main")
	return await S.at(t, "main")


static func new_career(t: SceneTree) -> String:
	return await S.tap(t, "NewCareer")


## Continue the career saved on disk (a fresh launch's Continue).
static func continue_saved(t: SceneTree) -> String:
	return await S.tap(t, "ContinueCareer")


## Back to the career in memory (the menu's Resume).
static func resume(t: SceneTree) -> String:
	return await S.tap(t, "ResumeCareer")


static func has_continue(t: SceneTree) -> bool:
	return S.find(t, "ContinueCareer") != null


static func has_resume(t: SceneTree) -> bool:
	return S.find(t, "ResumeCareer") != null


## Every getter below returns the visible control or null (S.find).

# ---------------------------------------------------------------------------
# The menu itself
# ---------------------------------------------------------------------------

static func logo(t: SceneTree) -> Control:
	return S.find(t, "Logo")


static func tagline(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "Tagline", null, hidden)


## The column of the menu's buttons.
static func menu_buttons(t: SceneTree) -> Control:
	return S.find(t, "MenuButtons")


static func new_career_button(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "NewCareer", under, hidden)


static func continue_button(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "ContinueCareer", under, hidden)


static func resume_button(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "ResumeCareer", null, hidden)


## The saved career's line under Continue (club, season, round).
static func career_meta(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "CareerMeta", under, hidden)


## The note under Continue after a restore.
static func restore_note(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "RestoreNote", under, hidden)


## The line saying the save could not be read.
static func save_problem(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "SaveProblem", under, hidden)


## The line saying the player data is missing (New career is off).
static func data_error(t: SceneTree) -> Control:
	return S.find(t, "DataError")


static func club_forge_button(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "ClubForge", null, hidden)


## How to play.
static func help_button(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "MenuHelp", null, hidden)


static func settings_button(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "MenuSettings", under, hidden)


static func exit_button(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "ExitGame", null, hidden)


## Restore last good save.
static func restore_button(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "RestoreLastGood", under, hidden)


static func offline_promise(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "OfflinePromise", null, hidden)


## The web build's note on where the save is kept.
static func storage_notice(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "StorageNotice", null, hidden)


## The build line (on a release, it opens What's new).
static func build_label(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "BuildLabel", under, hidden)


## Club Forge: waits to leave the menu (route "forge").
static func open_club_forge(t: SceneTree) -> String:
	var why := await S.tap(t, "ClubForge")
	if why != "":
		return why
	return "" if await S.off(t, "main") else "Club Forge did not leave the menu"


## How to play (the help panel over the menu).
static func open_help(t: SceneTree) -> String:
	return await S.tap(t, "MenuHelp")


## Settings (the shared sheet: see sheets.gd).
static func open_settings(t: SceneTree) -> String:
	return await S.tap(t, "MenuSettings")


# ---------------------------------------------------------------------------
# Its dialogs: start a new career over a saved one, restore, What's new, help
# ---------------------------------------------------------------------------

## Start new career, on the question that it replaces the saved career.
static func confirm_new_career_button(t: SceneTree) -> Control:
	return S.find(t, "ConfirmNewCareer")


## New career over a saved one: New career, then Start new career on the question.
static func confirm_new_career(t: SceneTree) -> String:
	return await S.tap(t, "ConfirmNewCareer")


## The restore question (its overlay).
static func restore_sheet(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "RestoreConfirm", under, hidden)


## The question's line naming the save it goes back to.
static func restore_which(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "RestoreWhich", under, hidden)


static func confirm_restore_button(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "ConfirmRestore", under, hidden)


static func cancel_restore_button(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "CancelRestore", under, hidden)


## Restore last good save: opens the question.
static func ask_restore(t: SceneTree) -> String:
	return await S.tap(t, "RestoreLastGood")


static func confirm_restore(t: SceneTree) -> String:
	return await S.tap(t, "ConfirmRestore")


static func cancel_restore(t: SceneTree) -> String:
	return await S.tap(t, "CancelRestore")


## What's new (the patch notes overlay).
static func patch_notes(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "PatchNotes", under, hidden)


static func patch_notes_lines(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "PatchNotesLines", under, hidden)


static func patch_notes_close(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "PatchNotesClose", under, hidden)


## What's new, from the build line.
static func open_patch_notes(t: SceneTree) -> String:
	return await S.tap(t, "BuildLabel")


static func close_patch_notes(t: SceneTree) -> String:
	return await S.tap(t, "PatchNotesClose")


## Stat guide, on How to play.
static func stat_guide_button(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "MenuStatGuide", null, hidden)


## How to play, then Stat guide (the guide itself: sheets.gd).
static func open_stat_guide(t: SceneTree) -> String:
	var why := await open_help(t)
	if why != "":
		return why
	return await S.tap(t, "MenuStatGuide")
