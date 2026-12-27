## The almanac (AlmanacScene, route "almanac"): the coach's card, each
## season's page, the club records and the legends, by name, in one place.
## See tests/screens/screen.gd. Every getter takes `under` last: the node to
## look in (a season's card, or a scene a suite instantiated itself).

const S := preload("res://tests/screens/screen.gd")


static func page(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AlmanacPage", under)


## A phone shows the almanac as two pages, "seasons" and "records" (the club records and the
## legends); a wide screen shows both at once and has no tabs. `open_view` puts one on.
static func view_tab(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "AlmanacView_" + key, under)


static func open_view(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "AlmanacView_" + key, under)


## The line shown before any season is written.
static func empty_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AlmanacEmpty", under)


## The coach's card: the card, its flags, its line, and your goal on it.
static func coach_record(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachRecord", under, hidden)


static func coach_flags(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CoachFlags", under)


static func coach_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CoachLine", under)


static func coach_goal(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachGoal", under, hidden)


## A season's page (the annual's card for that year).
static func season_card(t: SceneTree, year: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AlmanacSeason_%d" % year, under, hidden)


## On a season's card (pass the card as `under`): the story, the leading
## goalkicker, the best and fairest, the goal met.
static func story(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StoryOfTheSeason", under, hidden)


## Every story of the season drawn (any node, find_children order).
static func stories(t: SceneTree, under: Node = null) -> Array:
	var from: Node = under if under != null else t.current_scene
	return from.find_children("StoryOfTheSeason", "", true, false) if from != null else []


static func goalkicker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Goalkicker", under, hidden)


static func best_and_fairest(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BestAndFairest", under, hidden)


static func challenge_met(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ChallengeMet", under, hidden)


static func season_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonLine", under)


static func partial_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PartialNote", under)


## The club records card and its club picker (an OptionButton).
static func club_records(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubRecords", under, hidden)


static func club_records_pick(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubRecordsPick", under, hidden)


## The legends card, and a legend's row by id.
static func legends_card(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LegendsCard", under, hidden)


static func legend_row(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LegendRow_" + id, under, hidden)
