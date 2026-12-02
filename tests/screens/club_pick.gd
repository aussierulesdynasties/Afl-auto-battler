## Choose your club (the draft screen's first step, route "draft"): its club
## tiles, by name, in one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")


static func has(t: SceneTree, code: String) -> bool:
	return S.find(t, "Choose_" + code) != null


## A tap on the club's tile, staying on the draft screen (where a coach with no
## interview due goes straight to the board).
static func tap_club(t: SceneTree, code: String) -> String:
	return await S.tap(t, "Choose_" + code)


## A tap on the club's tile, then wait to leave the draft screen (the press
## interview comes next on a new career).
static func choose(t: SceneTree, code: String) -> String:
	var why := await tap_club(t, code)
	if why != "":
		return why
	await S.off(t, "draft", 300)
	return ""


## The first club offered, whichever it is.
static func choose_first(t: SceneTree) -> String:
	var tile := S.first_named(t, "Choose_")
	if tile == null:
		return "no club tile"
	return await choose(t, str(tile.name).trim_prefix("Choose_"))
