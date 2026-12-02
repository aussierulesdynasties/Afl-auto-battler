## New career (the year step and the setup form on the menu, Main.gd): its
## buttons, by name, in one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")


## The year step (Legacy mode): a tap on the year, "2026" being today's league.
## No step on screen (no Legacy sets), no tap: returns "".
static func pick_year(t: SceneTree, id := "2026") -> String:
	var b := S.find(t, "StartYear_" + id)
	if b == null:
		return ""
	var sc := S.find(t, "StartsScroll") as ScrollContainer
	if sc != null:
		sc.ensure_control_visible(b)
		await S.settle(t)
	return await S.tap(t, "StartYear_" + id)


## The Start row: "redraft" (League redraft) or "real" (Real lists).
static func pick_start(t: SceneTree, key: String) -> String:
	var b := S.find(t, "StartMode_" + key)
	if b == null:
		return "no StartMode_%s" % key
	_into_view(t, b)
	await S.settle(t)
	return await S.tap(t, "StartMode_" + key)


## Start: begins the career and waits for Choose your club (route "draft").
static func start(t: SceneTree) -> String:
	var b := S.find(t, "StartCareer")
	if b == null:
		return "no StartCareer"
	_into_view(t, b)
	await S.settle(t)
	var why := await S.tap(t, "StartCareer")
	if why != "":
		return why
	return "" if await S.at(t, "draft") else "Start did not reach the draft (at %s)" % S.router(t).current()


## Scroll the form so a finger can reach `c`.
static func _into_view(t: SceneTree, c: Control) -> void:
	var p := c.get_parent()
	while p != null and not (p is ScrollContainer):
		p = p.get_parent()
	if p != null:
		(p as ScrollContainer).ensure_control_visible(c)
