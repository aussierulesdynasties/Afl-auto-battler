## The match preview (MatchPreviewScene, route "preview"): its button, by name,
## in one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")


## Continue: kicks off and opens the match (route "match").
static func kick_off(t: SceneTree) -> String:
	var why := await S.tap(t, "PreviewContinue")
	if why != "":
		return why
	return "" if await S.at(t, "match") else "Continue did not open the match (at %s)" % S.router(t).current()
