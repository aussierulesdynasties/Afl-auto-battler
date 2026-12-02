## The season review (SeasonReviewScene, route "season_review"): the finish,
## the board's verdict, awards night over it, and the way on to the National
## Draft, by name, in one place. See tests/screens/screen.gd. `under` is the
## screen when a suite built it itself (not the current scene).

const S := preload("res://tests/screens/screen.gd")


## The review's page (inside its scroll).
static func page(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ReviewPage", under)


## Where the club finished ("3rd, lost a preliminary final"), and its line.
static func finish(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonFinish", under)


static func record(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonRecord", under)


static func finals_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonFinalsLine", under)


static func facts(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonFacts", under)


static func board_verdict(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BoardVerdict", under)


static func awards_panel(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AwardsPanel", under)


static func achievements(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AchievementsPanel", under)


static func history_records(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HistoryRecords", under)


## The button that opens awards night again, and the awards program.
static func replay_awards_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ReplayAwards", under)


static func awards_program_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AwardsProgram", under)


static func awards_program(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AwardsProgramModal", under)


## Awards night (SeasonAwards) when it is up over the review, and its buttons.
static func awards_night(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonAwards", under)


static func awards_next(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AwardsNext", under)


static func awards_skip_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AwardsSkip", under)


static func draft_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NationalDraft", under)


static func main_menu_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MainMenu", under)


## Skip awards night when it is up (no tap when it is not: returns "").
static func skip_awards(t: SceneTree, under: Node = null) -> String:
	if S.find(t, "AwardsSkip", under) == null:
		return ""
	return await S.tap(t, "AwardsSkip", under)


## The National Draft button (it reads "Back" when sacked, or names a rival
## board's letter, and then goes to the hub): skips awards night if it is up,
## taps it, waits to leave the review. The suite checks where it landed.
static func national_draft(t: SceneTree) -> String:
	var why := await skip_awards(t)
	if why != "":
		return why
	why = await S.tap(t, "NationalDraft")
	if why != "":
		return why
	return "" if await S.off(t, "season_review") else "National Draft did not leave the review"


## Main menu: taps it and waits for the menu (route "main").
static func to_main_menu(t: SceneTree) -> String:
	var why := await skip_awards(t)
	if why != "":
		return why
	why = await S.tap(t, "MainMenu")
	if why != "":
		return why
	return "" if await S.at(t, "main") else "Main menu did not reach the menu (at %s)" % S.router(t).current()
