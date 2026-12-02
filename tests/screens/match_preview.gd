## The match preview (MatchPreviewScene, route "preview"): its button, the
## week page it shows (WeekPreview: the clubs, head to head, synergies, the
## tips, the assistant's report), by name, in one place.
## See tests/screens/screen.gd. Getters take `under` last: the node to look in
## (a part of the page, or a scene a suite instantiated itself).

const S := preload("res://tests/screens/screen.gd")


## Continue: kicks off and opens the match (route "match").
static func kick_off(t: SceneTree) -> String:
	var why := await S.tap(t, "PreviewContinue")
	if why != "":
		return why
	return "" if await S.at(t, "match") else "Continue did not open the match (at %s)" % S.router(t).current()


static func continue_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PreviewContinue", under)


static func scroll(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PreviewScroll", under)


## The top bar's back button.
static func back_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TopBarBack", under)


## Tap the top bar's back button and wait to leave the preview.
static func back(t: SceneTree) -> String:
	var why := await S.tap(t, "TopBarBack")
	if why != "":
		return why
	return "" if await S.off(t, "preview") else "Back did not leave the preview"


# --- The week page -----------------------------------------------------------

static func week_page(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WeekPage", under)


static func week_heading(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WeekHeading", under)


## The two clubs, and one side of it by `side` (mine, theirs).
static func week_clubs(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "WeekClubs", under)


static func club_side(t: SceneTree, side: String, under: Node = null) -> Control:
	return S.find(t, "ClubSide_" + side, under)


## Head to head, a line of it by key (overall, midfield, ruck, attack,
## defence), and on a line (pass it as `under`) each side's words by `side`
## (mine, theirs).
static func head_to_head(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HeadToHead", under)


static func h2h(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "H2H_" + key, under)


static func synergy_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SynergyLine", under)


## The tipsters: the box, every tip (hidden ones too), the pick on a tip
## (pass the tip as `under`), the headline.
static func tips(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Tips", under)


static func tip_rows(t: SceneTree, under: Node = null) -> Array:
	var from: Node = under if under != null else t.current_scene
	return from.find_children("Tip_*", "Control", true, false) if from != null else []


static func tip_pick(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TipPick", under)


static func tips_headline(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TipsHeadline", under)


## The assistant's report: its button and the sheet it opens.
static func assistant_report(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AssistantReport", under)


static func assistant_report_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AssistantReportSheet", under)


static func open_assistant_report(t: SceneTree) -> String:
	return await S.tap(t, "AssistantReport")
