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
