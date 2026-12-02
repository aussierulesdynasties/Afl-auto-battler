## The match (MatchScene, route "match"): the coach's box at a break, a call
## in play, the play and skip buttons and full time, by name, in one place.
## See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")

const SKIP := "Skip to full time"


## Start on the coach's box at a break (the quarter starts).
static func start_quarter(t: SceneTree) -> String:
	return await S.tap(t, "StartQuarter")


## A coach's call up in play (the moment card): tap its first answer.
## Returns "" when no card is up.
static func answer_call(t: SceneTree) -> String:
	var card := S.find(t, "MomentCard")
	if card == null:
		return ""
	return await S.tap(t, "Moment_0", card)


static func at_full_time(t: SceneTree) -> bool:
	var m := t.current_scene
	return m != null and bool(m.get("_fulltime_shown")) and S.find(t, "FullTime") != null


## Skip to full time on the play bar (the box's own "Skip to full time" when a
## break is up), answering a call that covers it first. Waits for full time.
static func skip_to_full_time(t: SceneTree) -> String:
	var why := "no '%s' reached" % SKIP
	for i in range(6):
		if at_full_time(t):
			return ""
		var answered := await answer_call(t)
		if answered != "":
			return "a call's answer: " + answered
		var box := S.find(t, "CoachBox")
		var bar := S.find(t, "MatchControls")
		why = await S.tap_text(t, SKIP, box if box != null else bar)
		if why == "":
			break
		await S.settle(t)
	for i in range(900):
		if at_full_time(t):
			return ""
		await t.process_frame
	return why if why != "" else "no full time after the skip"


## Close the farewell over full time, if one is up.
static func close_farewell(t: SceneTree) -> String:
	if S.find(t, "FarewellContinue") == null:
		return ""
	return await S.tap(t, "FarewellContinue")


## Continue on full time: back to where the match was started from.
static func leave(t: SceneTree) -> String:
	var why := await close_farewell(t)
	why += await S.tap(t, "FullTimeContinue")
	if why != "":
		return why
	return "" if await S.off(t, "match") else "Continue did not leave the match"
