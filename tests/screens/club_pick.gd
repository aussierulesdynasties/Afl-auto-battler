## Choose your club (the draft screen's first step, route "draft"): its club
## tiles, by name, in one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")


static func has(t: SceneTree, code: String) -> bool:
	return S.find(t, "Choose_" + code) != null


## Picks a club with two taps: one on its guernsey, which brings its strip up at the foot,
## and one on "Take <club>" there. A club that joins in a later year opens its own sheet at
## the first tap (wait_sheet) and is taken from that. Stays on the draft screen (where a
## coach with no interview due goes straight to the board).
static func tap_club(t: SceneTree, code: String) -> String:
	var why := await S.tap(t, "Choose_" + code)
	if why != "" or wait_sheet(t) != null:
		return why
	return await S.tap(t, "TakeClub")


## The club taken (tap_club), then wait to leave the draft screen (the press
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


# --- Getters and the wait sheet (a club that joins in a later year) ------------

## The grid of club tiles, every tile on show, and one club's tile.
static func club_grid(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubGrid", under)


static func tiles(t: SceneTree, under: Node = null) -> Array:
	var from: Node = under if under != null else t.current_scene
	var out := []
	if from == null:
		return out
	for c in from.find_children("Choose_*", "Control", true, false):
		if not c.is_queued_for_deletion() and (c as Control).is_visible_in_tree():
			out.append(c)
	return out


static func tile(t: SceneTree, code: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Choose_" + code, under, hidden)


## "Take <club>", in the strip of the club whose guernsey was tapped.
static func take_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TakeClub", under, hidden)


## "Start with <club> in <year>?": the sheet a tile of a club not yet in the
## league opens (Tasmania, Canberra, a Forge-made club joining later).
static func wait_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WaitForClub", under, hidden)


static func wait_back_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WaitBack", under, hidden)


static func wait_go_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WaitGo", under, hidden)


## Back on the wait sheet (it closes; Choose your club stays).
static func wait_back(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "WaitBack", under)


## "Take <club>" on the wait sheet: the seasons before the club joins play out
## without you, then the draft screen comes back. Waits while the game is busy
## (up to `limit` frames). The suite checks where it landed.
static func wait_go(t: SceneTree, limit := 6000) -> String:
	var why := await S.tap(t, "WaitGo")
	if why != "":
		return why
	for i in range(limit):
		if not S.busy(t) and S.find(t, "WaitForClub") == null:
			break
		await t.process_frame
	await S.settle(t)
	return "" if not S.busy(t) else "the seasons before the club joined were still playing"
