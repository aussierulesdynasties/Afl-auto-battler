## My list (ListScene, route "list"): the team shape and full list tabs (phone),
## the Best 23 and Full list stages (PC), the rows, the senior and rookie list
## heads, and the links to captaincy and the scouting list, by name, in one
## place. See tests/screens/screen.gd. `under` is the screen when a suite built
## it itself (not the current scene).

const S := preload("res://tests/screens/screen.gd")


## Phone tabs: "shape" (Team shape) or "full" (Full list).
static func tab(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListTabShape" if key == "shape" else "ListTabFull", under, hidden)


## A tap on a phone tab, then a few frames.
static func show_tab(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "ListTabShape" if key == "shape" else "ListTabFull", under)


## PC stages: the strip, and a stage by key ("best" or "full").
static func stages(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListStages", under, hidden)


static func stage(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Stage_" + key, under, hidden)


static func show_stage(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Stage_" + key, under)


static func best_stage(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BestStage", under)


static func full_stage(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FullStage", under)


## The Full list's columns (PC), and one by index.
static func full_columns(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FullColumns", under, hidden)


static func full_column(t: SceneTree, index: int, under: Node = null) -> Control:
	return S.find(t, "FullColumn_%d" % index, under)


## The team shape page and its scroll (phone), and the list page.
static func shape_page(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ShapePage", under)


static func shape_scroll(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ShapeScroll", under, hidden)


static func list_page(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ListPage", under)


## The Best 23 board (TeamBuilder, read-only), on a phone and a PC.
static func best22_board(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Best22Board", under, hidden)


## The players that board names: for each place on the oval and the interchange, the man whose plate
## shows his surname as the game writes it on a card, every letter inside his plate, at the least type
## size or larger.
static func board_names(t: SceneTree, board: Control) -> Array:
	var db := t.root.get_node("GameDB")
	var state := t.root.get_node("GameState")
	var least := int(load("res://scripts/ui/UiKit.gd").FINE)
	var out := []
	for b: Button in board.find_children("*", "Button", true, false):
		var id := str(b.get_meta("id", ""))
		var fit := b.find_child("NameFit", true, false)
		if str(b.get_meta("place", "")) == "" or id == "" or fit == null or fit.get_child_count() == 0:
			continue
		var l := fit.get_child(0) as Label
		if l != null and l.is_visible_in_tree() and l.text == db.card_surname(state.list_player(id)) \
				and l.size.x + 0.5 >= l.get_minimum_size().x and l.get_theme_font_size("font_size") >= least \
				and b.get_global_rect().grow(0.5).encloses(l.get_global_rect()):
			out.append(id)
	return out


## How we stack up: the facts block and the line standings.
static func facts(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListFacts", under, hidden)


static func line_standing(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LineStanding", under, hidden)


## The rows box, every player's row, and one player's row.
static func rows_box(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ListRows", under, hidden)


static func rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Row_*", under, hidden)


static func row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Row_" + id, under, hidden)


## A part of a row (pass the row as `under`): "RowIdentity", "RowOvr",
## "RowPot", "RowStatus", "RowInfo", "RowFamiliarity", "RowConcussions",
## "RowUntouchable", "Guernsey".
static func row_part(t: SceneTree, part: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, part, under, hidden)


## Every guernsey number on show.
static func guernseys(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Guernsey", under)


## The role heads on the full list (RoleHead_MID...).
static func role_head(t: SceneTree, role: String, under: Node = null) -> Control:
	return S.find(t, "RoleHead_" + role, under)


## The senior list, rookie list and category B heads, and their lines.
static func senior_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeniorListHead", under, hidden)


static func rookie_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RookieListHead", under, hidden)


static func rookie_none(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RookieListNone", under, hidden)


static func cat_b_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CatBListHead", under, hidden)


static func cat_b_why(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CatBListWhy", under, hidden)


## What a list's heading says, its name then its count ("Rookie list  1 of 6 spots").
static func head_words(head: Control) -> String:
	if head == null:
		return ""
	var said := PackedStringArray()
	for l in head.find_children("*", "Label", true, false):
		said.append((l as Label).text)
	return "  ".join(said)


## What a link row on My list is called (pass the link as `under`).
static func link_title(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Title", under, hidden)


## The Captaincy link (and its chevron: pass the link as `under`), and the Scouting
## list link.
static func captaincy_link(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CaptaincyOpen", under, hidden)


static func captaincy_chevron(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Chevron", under)


static func scouting_link(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ScoutingOpen", under, hidden)


## What a link says under its name ("0 of 8 prospects"), "" when it says nothing.
static func link_detail(t: SceneTree, link: Node) -> String:
	var l := S.find(t, "Detail", link, true) as Label
	return l.text if l != null else ""


## Captaincy: a tap on its link, then a few frames (the sheet opens over the list).
static func open_captaincy(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "CaptaincyOpen", under)


## Scouting list: a tap on its link, then wait for route "scouting".
static func open_scouting(t: SceneTree, under: Node = null) -> String:
	var why := await S.tap(t, "ScoutingOpen", under)
	if why != "":
		return why
	return "" if await S.at(t, "scouting") else "Scouting list did not open (at %s)" % S.router(t).current()


## A player's row: a tap on it, then a few frames (his sheet opens).
static func open_player(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "Row_" + id, under)


## An action on the player's sheet opened from his row: "Untouchable" or
## "Upgrade" (to the senior list).
static func sheet_action(t: SceneTree, action: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, action, under, hidden)


static func tap_sheet_action(t: SceneTree, action: String, under: Node = null) -> String:
	return await S.tap(t, action, under)


static func _all(t: SceneTree, pattern: String, under: Node, hidden := false) -> Array:
	return S.find_all(t, pattern, under, "Control", hidden)


## Every row's name-and-position label.
static func identities(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "RowIdentity", under, "Label", hidden)
