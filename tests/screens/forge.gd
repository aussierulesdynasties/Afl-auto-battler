## Club Forge (ClubForgeScene, route "forge"): the home cards, the player form
## and the club form, by name, in one place. See tests/screens/screen.gd.
## Every getter takes `under` last (the node to look in; the screen by default).
## A form is short pages turned by their tabs: a getter for something on a page turns
## to that page first, as a coach would, unless `hidden` asks for it where it is.

const S := preload("res://tests/screens/screen.gd")


## The control called `name`, its page turned to. A Football DNA of his other position
## has that position's list brought up too.
static func _there(t: SceneTree, name: String, under: Node, hidden := false) -> Control:
	var c := S.find(t, name, under, true)
	if hidden or c == null:
		return c
	var at: Node = c
	while at != null and not str(at.name).begins_with("ForgeStep_"):
		if str(at.name).begins_with("ForgeDNARow_") and not (at as Control).visible:
			_press(t, "ForgeDNAFor_" + str(at.get_meta("role")), under)
		at = at.get_parent()
	if at != null and not (at as Control).visible:
		_press(t, str(at.name).replace("ForgeStep_", "ForgeTab_"), under)
	return S.find(t, name, under)


## A form's Save. It stands on the last page, and on every page once the thing can be saved.
static func _save(t: SceneTree, name: String, under: Node, hidden := false) -> Control:
	var c := S.find(t, name, under, true)
	if hidden or c == null or c.is_visible_in_tree():
		return c
	var tabs := S.find_all(t, "ForgeTab_*", under, "Button", true)
	if not tabs.is_empty():
		(tabs[-1] as Button).pressed.emit()
	return S.find(t, name, under)


static func _press(t: SceneTree, name: String, under: Node) -> void:
	var b := S.find(t, name, under, true) as Button
	if b != null:
		b.pressed.emit()


## A page's tab: "name", "position", "play", "dna", "look"; "home", "name", "guernsey", "colours" (on a tall
## PC window some pages hold two of these). Next turns to the one after it.
static func tab(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "ForgeTab_" + key, under)


static func next_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgeNext", under, hidden)


# --- Home: your player and your club -----------------------------------------

static func create_player_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgeCreatePlayer", under, hidden)


static func create_club_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgeCreateClub", under, hidden)


## Create (or edit) a player / a club: opens its form.
static func open_player_form(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "ForgeCreatePlayer", under)


static func open_club_form(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "ForgeCreateClub", under)


## The saved player's name on his card; the saved club's title on its card.
static func player_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgePlayerName", under, hidden)


static func club_title(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgeClubTitle", under, hidden)


# --- The player form ---------------------------------------------------------

## The 3D footballer (PlayerPreview), front and back.
static func player_preview(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgePlayerPreview", under, hidden)


static func first_name_field(t: SceneTree, under: Node = null) -> Control:
	return _there(t, "ForgeFirst", under)


static func last_name_field(t: SceneTree, under: Node = null) -> Control:
	return _there(t, "ForgeLast", under)


## Position ("FWD", "MID", "DEF", "RUCK"); the second position ("" = none).
static func role(t: SceneTree, key: String, under: Node = null) -> Control:
	return _there(t, "ForgeRole_" + key, under)


static func role2(t: SceneTree, key: String, under: Node = null) -> Control:
	return _there(t, "ForgeRole2_" + key, under)


## Style ("small_forward" ...), a strength, a weakness ("kicking", "ruckwork" ...).
static func style(t: SceneTree, key: String, under: Node = null) -> Control:
	return _there(t, "ForgeStyle_" + key, under)


static func strength(t: SceneTree, key: String, under: Node = null) -> Control:
	return _there(t, "ForgeStrength_" + key, under)


static func weakness(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgeWeakness_" + key, under, hidden)


## Preferred foot: "R" or "L".
static func foot(t: SceneTree, key: String, under: Node = null) -> Control:
	return _there(t, "ForgeFoot_" + key, under)


## His look: hair style ("mullet", "quiff" ...), skin tone and hair colour by index.
static func hair(t: SceneTree, key: String, under: Node = null) -> Control:
	return _there(t, "ForgeHair_" + key, under)


static func skin(t: SceneTree, i: int, under: Node = null) -> Control:
	return _there(t, "ForgeSkin_%d" % i, under)


static func hair_colour(t: SceneTree, i: int, under: Node = null) -> Control:
	return _there(t, "ForgeHairColour_%d" % i, under)


## The line that says Save needs a weakness first.
static func need_weakness(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgeNeedWeakness", under, hidden)


## The line that says Save needs a Football DNA first.
static func need_dna(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgeNeedDNA", under, hidden)


## A Football DNA's pick button ("Contested Bull" ...), and its row (button, what he does, its boost).
static func dna(t: SceneTree, name: String, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgeDNA_" + name.replace(" ", ""), under, hidden)


static func dna_row(t: SceneTree, name: String, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgeDNARow_" + name.replace(" ", ""), under, hidden)


## The saved player's Football DNA on his home card.
static func player_dna(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgePlayerDNA", under, hidden)


static func save_player_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return _save(t, "ForgeSavePlayer", under, hidden)


static func save_player(t: SceneTree, under: Node = null) -> String:
	_save(t, "ForgeSavePlayer", under)
	await S.settle(t)
	return await S.tap(t, "ForgeSavePlayer", under)


## Why a save was refused (either form).
static func problem(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgeProblem", under, hidden)


# --- The club form -----------------------------------------------------------

## Where the club is from: a state ("VIC" ...), and a place in the state picked ("port-melbourne" ...).
static func state(t: SceneTree, key: String, under: Node = null) -> Control:
	return _there(t, "ForgeState_" + key, under)


static func place(t: SceneTree, key: String, under: Node = null) -> Control:
	return _there(t, "ForgePlace_" + key, under)


static func club_name_field(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgeClubName", under, hidden)


static func club_nickname_field(t: SceneTree, under: Node = null) -> Control:
	return _there(t, "ForgeClubNickname", under)


static func club_code_field(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgeClubCode", under, hidden)


## The guernsey preview, and the club's name on it.
static func preview(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgePreview", under, hidden)


static func preview_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgePreviewName", under, hidden)


## A guernsey design ("hoops" ...).
static func design(t: SceneTree, key: String, under: Node = null) -> Control:
	return _there(t, "ForgeDesign_" + key, under)


## The colour palette, a colour on it ("bottle", "green" ...).
static func palette(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgePalette", under, hidden)


static func colour(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgeColour_" + key, under, hidden)


## A part of the guernsey to paint: "body", "pattern", "trim".
static func part(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return _there(t, "ForgePart_" + key, under, hidden)


## Pick a colour, then tap the part to paint it.
static func paint(t: SceneTree, colour_key: String, part_key: String, under: Node = null) -> String:
	_there(t, "ForgeColour_" + colour_key, under)
	await S.settle(t)
	var why := await S.tap(t, "ForgeColour_" + colour_key, under)
	if why != "":
		return why
	return await S.tap(t, "ForgePart_" + part_key, under)


## The colour slots and guernsey/pattern rows, gone since 2026-10-07 (you paint
## the guernsey): a test proves they stay gone.
static func colour_slot(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgeSlot_" + key, under, hidden)


static func base_row(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ForgeBase_" + key, under, hidden)


static func save_club_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return _save(t, "ForgeSaveClub", under, hidden)


static func save_club(t: SceneTree, under: Node = null) -> String:
	_save(t, "ForgeSaveClub", under)
	await S.settle(t)
	return await S.tap(t, "ForgeSaveClub", under)
