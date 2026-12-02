## The press conference (PressScene, route "press"): its way out, by name, in
## one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")


static func is_up(t: SceneTree) -> bool:
	return S.router(t).current() == "press"


## Skip the conference (no answers given).
static func skip(t: SceneTree) -> String:
	var why := await S.tap(t, "MediaSkip")
	if why != "":
		return why
	return "" if await S.off(t, "press") else "Skip did not leave the press conference"
