## The match preview (MatchPreviewScene, route "preview"): its button, the
## week page it shows (WeekPreview: the clubs, head to head, the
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


static func continue_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreviewContinue", under, hidden)


static func scroll(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreviewScroll", under, hidden)


## The top bar's back button.
static func back_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TopBarBack", under, hidden)


## Tap the top bar's back button and wait to leave the preview.
static func back(t: SceneTree) -> String:
	var why := await S.tap(t, "TopBarBack")
	if why != "":
		return why
	return "" if await S.off(t, "preview") else "Back did not leave the preview"


# --- The week page -----------------------------------------------------------

static func week_page(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekPage", under, hidden)


static func week_heading(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekHeading", under, hidden)


## The two clubs, and one side of it by `side` (mine, theirs).
static func week_clubs(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "WeekClubs", under, hidden)


static func club_side(t: SceneTree, side: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubSide_" + side, under, hidden)


## Head to head, a line of it by key (overall, midfield, ruck, attack,
## defence), and on a line (pass it as `under`) each side's league place by
## `side` (mine, theirs).
static func head_to_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HeadToHead", under, hidden)


static func h2h(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "H2H_" + key, under, hidden)


## And on a line (pass it as `under`) the word under each side's place ("Good"), by `side` (mine, theirs);
## the overall line has none.
static func h2h_word(t: SceneTree, side: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "H2HWord_" + side, under, hidden)


## The bar of a line (pass it as `under`), the two sides' shares meeting in its middle.
static func h2h_bar(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Bar", under, hidden)


## The tipsters: the box, every tip (hidden ones too), the pick on a tip
## (pass the tip as `under`), the headline.
static func tips(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Tips", under, hidden)


static func tip_rows(t: SceneTree, under: Node = null) -> Array:
	var from: Node = under if under != null else t.current_scene
	return from.find_children("Tip_*", "Control", true, false) if from != null else []


static func tip_pick(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TipPick", under, hidden)


static func tips_headline(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TipsHeadline", under, hidden)


## The assistant's report: its button and the sheet it opens.
static func assistant_report(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AssistantReport", under, hidden)


static func assistant_report_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AssistantReportSheet", under, hidden)


static func open_assistant_report(t: SceneTree) -> String:
	return await S.tap(t, "AssistantReport")


## The old key match-ups block (a check that it stays gone).
static func key_matchups(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "KeyMatchups", under, hidden)


## The old key forwards and key defenders rows (a check that they stay gone).
static func key_forwards(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "KeyForward_*", under, "Control", hidden)


static func key_defenders(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return S.find_all(t, "KeyDefender_*", under, "Control", hidden)


## The bar of club ink at the top of one side's column.
static func club_bar(t: SceneTree, column: Node, hidden := false) -> Control:
	return S.find(t, "ClubBar", column, hidden)


## The old line-against-line block (a check that it stays gone).
static func line_standings(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LineStandings", under, hidden)
