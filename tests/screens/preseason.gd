## The pre-season (PreSeasonScene, route "preseason"): its buttons, by name,
## in one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")


## Sim to Round 1, and Go on the sheet that asks first (when Confirm before
## simming is on). Waits for the hub with the pre-season over.
static func sim_to_round_one(t: SceneTree) -> String:
	var why := await S.tap(t, "PreSeasonSim")
	if why != "":
		return why
	if S.find(t, "PreSeasonSimGo") != null:
		why = await S.tap(t, "PreSeasonSimGo")
		if why != "":
			return why
	for i in range(1800):
		if S.router(t).current() == "hub" and not S.busy(t) and not S.state(t).preseason_active():
			break
		await t.process_frame
	await S.settle(t)
	return "" if S.router(t).current() == "hub" else "the pre-season did not reach the hub (at %s)" % S.router(t).current()
