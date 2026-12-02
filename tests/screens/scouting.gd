## The scouting list (ScoutingScene, route "scouting"): the prospects your
## scouts watch and the rest of the class to add from, by name, in one place.
## See tests/screens/screen.gd. `under` is the screen when a suite built it
## itself (not the current scene).

const S := preload("res://tests/screens/screen.gd")


## "Nobody yet" when the list is empty.
static func empty_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ScoutListEmpty", under, hidden)


## "The next draft class is not out yet" when there is no class to scout.
static func no_class_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ScoutNoClass", under)


static func intro(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ScoutIntro", under)


## The listed players' block, and the class's block below it.
static func listed(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ScoutListed", under)


static func class_block(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ScoutClass", under)


static func scroll(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ScoutScroll", under)


## A prospect's row on your scouting list, and his row in the class.
static func listed_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ScoutRow_" + id, under, hidden)


static func class_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClassRow_" + id, under, hidden)


## Every Add button in the class (one per prospect not on the list).
static func add_buttons(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "ClassAdd_*", under, "Control", hidden)


## A prospect's Add (in the class) and Remove (on the list) buttons.
static func add_button(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClassAdd_" + id, under, hidden)


static func remove_button(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ScoutRemove_" + id, under, hidden)


## How the read of a listed prospect moved since he went on.
static func change_line(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ScoutChange_" + id, under, hidden)


## Add: a tap on the prospect's Add, then a few frames.
static func add(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "ClassAdd_" + id, under)


## Remove: a tap on the listed prospect's Remove, then a few frames.
static func remove(t: SceneTree, id: String, under: Node = null) -> String:
	return await S.tap(t, "ScoutRemove_" + id, under)


static func _all(t: SceneTree, pattern: String, under: Node) -> Array:
	return S.find_all(t, pattern, under)
