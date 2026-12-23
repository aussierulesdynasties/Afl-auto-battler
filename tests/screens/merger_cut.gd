## The list cut after a merger (MergerCutScene, route "merger_cut"): the
## rows, the card, the pages and Confirm, by name, in one place.
## See tests/screens/screen.gd. Getters take `under` last: the node to look in
## (a player's row, the card, or a scene a suite instantiated itself).

const S := preload("res://tests/screens/screen.gd")


static func is_up(t: SceneTree) -> bool:
	return S.router(t).current() == "merger_cut"


## The row of page buttons; each button is this name, "_" and its page's key.
const PAGES := "MergerPages"


## The lead line and the count of players left to cut.
static func lead(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MergerLead", under, hidden)


static func left_figure(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LeftFigure", under, hidden)


# --- The rows ----------------------------------------------------------------

## A player's row by id, and every row (Buttons, hidden ones too).
static func row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MergerRow_" + id, under, hidden)


static func rows(t: SceneTree, under: Node = null) -> Array:
	var from: Node = under if under != null else t.current_scene
	return from.find_children("MergerRow_*", "Button", true, false) if from != null else []


## On a row or the card (pass it as `under`): Delist, Keep, Release (a held
## player), the side he came from, his name, the cross through a cut man,
## and the gain and the cost of cutting him.
static func delist_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Delist", under, hidden)


static func keep_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Keep", under, hidden)


static func release_held(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ReleaseHeld", under, hidden)


static func came_from(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "From", under, hidden)


static func player_name(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerName_*", under)


static func crossed_off(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CrossedOff", under, hidden)


static func delist_gain(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DelistGain", under, hidden)


static func delist_cost(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DelistCost", under, hidden)


## Mark player `id` to go (Delist on his row), or take him back (Keep).
static func delist(t: SceneTree, id: String) -> String:
	var r := row(t, id)
	if r == null:
		return "no row for %s" % id
	return await S.tap(t, "Delist", r)


static func keep(t: SceneTree, id: String) -> String:
	var r := row(t, id)
	if r == null:
		return "no row for %s" % id
	return await S.tap(t, "Keep", r)


# --- The PC room: columns, pages and the card ------------------------------

static func room(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MergerRoom", under, hidden)


static func columns(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MergerColumns", under, hidden)


static func column(t: SceneTree, i: int, under: Node = null) -> Control:
	return S.find(t, "MergerColumn_%d" % i, under)


## The page buttons, and the button for page `key`.
static func pages(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, PAGES, under, hidden)


static func page_button(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, PAGES + "_" + key, under)


static func turn_page(t: SceneTree, key: String) -> String:
	return await S.tap(t, PAGES + "_" + key)


## The card for the man picked, and his name on it.
static func card(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MergerCard", under, hidden)


static func card_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CardName", under, hidden)


# --- Confirm -----------------------------------------------------------------

static func confirm_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ConfirmCut", under, hidden)


## Confirm the cut (delists the marked men) and wait to leave the screen.
static func confirm(t: SceneTree) -> String:
	var why := await S.tap(t, "ConfirmCut")
	if why != "":
		return why
	return "" if await S.off(t, "merger_cut") else "Confirm did not leave the list cut"
