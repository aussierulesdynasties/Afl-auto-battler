## What every screen wrapper (tests/screens/*.gd) shares: waiting for a route,
## finding a control a finger could reach, and tapping it by name.
## Director, 2026-12-02 (screen wrappers, route screens first): a test names
## what a coach does ("new career", "pick Melbourne"), and each screen's file is
## the one place that knows its buttons' names. A renamed button is fixed once,
## in its screen's file.
##
## Every function takes the suite (a SceneTree) and is static, so a suite only
## preloads the file:  const MainMenu := preload("res://tests/screens/main_menu.gd")
## Taps return "" when the control got the touch, else what went wrong
## (tests/tap.gd), so a suite checks them as it checks Tap.tap.
## Autoloads are reached through root.get_node: a --script runner compiles
## before they exist, so no class_name that reaches one is named here.

const Tap := preload("res://tests/tap.gd")


static func settle(t: SceneTree, frames := 4) -> void:
	for i in range(frames):
		await t.process_frame


static func router(t: SceneTree) -> Node:
	return t.root.get_node("Router")


static func state(t: SceneTree) -> Node:
	return t.root.get_node("GameState")


static func busy(t: SceneTree) -> bool:
	return bool(t.root.get_node("ScreenTransition").busy)


## Wait (up to `limit` frames) until the route is `route` and no screen
## transition is running.
static func at(t: SceneTree, route: String, limit := 900) -> bool:
	for i in range(limit):
		if router(t).current() == route and not busy(t):
			break
		await t.process_frame
	await settle(t)
	return router(t).current() == route


## Wait (up to `limit` frames) until the route has left `route`.
static func off(t: SceneTree, route: String, limit := 900) -> bool:
	for i in range(limit):
		if router(t).current() != route and not busy(t):
			break
		await t.process_frame
	await settle(t)
	return router(t).current() != route


## The control called `name` on the current screen, if a finger could see it:
## in the tree, visible and not on its way out. With `hidden` true, the first
## match whatever its state (as find_child), for checks that a part is hidden.
static func find(t: SceneTree, name: String, under: Node = null, hidden := false) -> Control:
	var from: Node = under if under != null else t.current_scene
	if from == null:
		return null
	for c in from.find_children(name, "Control", true, false):
		if hidden or (not c.is_queued_for_deletion() and (c as Control).is_visible_in_tree()):
			return c
	return null


## Every control matching `pattern` (find_children) on the current screen or
## under `under`: only those a finger could see, unless `hidden` is true.
static func find_all(t: SceneTree, pattern: String, under: Node = null, cls := "Control", hidden := false) -> Array:
	var from: Node = under if under != null else t.current_scene
	var out: Array = []
	if from == null:
		return out
	for c in from.find_children(pattern, cls, true, false):
		if hidden or (c is Control and not c.is_queued_for_deletion() and (c as Control).is_visible_in_tree()):
			out.append(c)
	return out


## The first visible control whose name starts with `prefix`.
static func first_named(t: SceneTree, prefix: String) -> Control:
	return find(t, prefix + "*")


## A finger's tap on the control called `name`, then a few frames.
static func tap(t: SceneTree, name: String, under: Node = null) -> String:
	var c := find(t, name, under)
	if c == null:
		return "no %s on %s" % [name, router(t).current()]
	var why: String = await Tap.tap(c)
	await settle(t)
	return why


## A tap on the first visible button whose text is `text` (a button the
## screen leaves unnamed).
static func tap_text(t: SceneTree, text: String, under: Node = null) -> String:
	var from: Node = under if under != null else t.current_scene
	for b in from.find_children("*", "Button", true, false):
		if (b as Button).text == text and not b.is_queued_for_deletion() and (b as Control).is_visible_in_tree():
			var why: String = await Tap.tap(b)
			await settle(t)
			return why
	return "no '%s' button on %s" % [text, router(t).current()]


## Close the first-visit tips (FirstVisitIntro) over the screen by their Got it.
static func close_tips(t: SceneTree) -> String:
	var out := ""
	for i in range(3):
		var ok := find(t, "*IntroOk")
		if ok == null:
			break
		out += await Tap.tap(ok)
		await settle(t)
	return out
