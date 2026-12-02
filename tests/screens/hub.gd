## The hub (HubScene, route "hub"): its buttons and the week's sheets over it,
## by name, in one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")

## What can sit over the hub on arrival, and the button that closes each.
const SHEETS := ["SkipOnboarding", "*IntroOk", "BackingTalkDone", "TrainingReportClose", "EventLater"]


## Close whatever the week put over the hub, by taps, until none is left.
## Returns the names closed (for a failure message) or "" for none.
static func clear_sheets(t: SceneTree) -> String:
	var closed := []
	for i in range(12):
		var hit := ""
		for n in SHEETS:
			if S.find(t, n) != null:
				hit = n
				break
		if hit == "":
			break
		var why := await S.tap(t, hit)
		closed.append(hit if why == "" else "%s (%s)" % [hit, why])
	return ", ".join(PackedStringArray(closed))


static func can_play(t: SceneTree) -> bool:
	return S.find(t, "PlayMatch") != null


## Play match: opens the match preview (route "preview").
static func play_match(t: SceneTree) -> String:
	var why := await S.tap(t, "PlayMatch")
	if why != "":
		return why
	return "" if await S.at(t, "preview") else "Play match did not open the preview (at %s)" % S.router(t).current()
