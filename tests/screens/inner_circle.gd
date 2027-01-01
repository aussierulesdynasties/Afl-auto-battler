## The Inner Circle (InnerCircleScene, route "inner_circle"), by name, in one place. See
## tests/screens/screen.gd. `under` is the screen's root for a suite that builds it itself.

const S := preload("res://tests/screens/screen.gd")


## A phone's tab: "council", "players" or "groups".
static func tab(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "CircleTab_" + key, under)


## A page: "Council", "Players" or "Groups".
static func page(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Circle" + key, under)


## The Council's rows (Council_<job>), the players' (Player_<id>), the groups (Group_<kind>) and the ties.
static func council_rows(t: SceneTree, under: Node = null) -> Array:
	return S.find_all(t, "Council_*", under)


static func player_rows(t: SceneTree, under: Node = null) -> Array:
	return S.find_all(t, "Player_*", under)


static func group_rows(t: SceneTree, under: Node = null) -> Array:
	return S.find_all(t, "Group_*", under)


static func ties(t: SceneTree, under: Node = null) -> Array:
	return S.find_all(t, "Tie_*", under)


## The words of a part of a row ("PersonName", "Mood", "Figure").
static func words(row: Node, part: String) -> String:
	var l := row.find_child(part, true, false) as Label
	return l.text if l != null else ""
