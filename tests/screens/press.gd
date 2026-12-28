## The press conference (PressScene, route "press"): the room, the question,
## the answers, the result and the ways out, by name, in one place.
## See tests/screens/screen.gd. Getters take `under` last: the node to look in
## (an answer, the result's meter, or a scene a suite instantiated itself).

const S := preload("res://tests/screens/screen.gd")


static func is_up(t: SceneTree) -> bool:
	return S.router(t).current() == "press"


## Skip the conference (no answers given).
static func skip(t: SceneTree) -> String:
	var why := await S.tap(t, "MediaSkip")
	if why != "":
		return why
	return "" if await S.off(t, "press") else "Skip did not leave the press conference"


# --- The ways out ------------------------------------------------------------

static func skip_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaSkip", under, hidden)


## The way out in the top bar: Skip over the room, "Skip, say nothing" in its place once the answers
## are on the page.
static func top_skip(t: SceneTree, under: Node = null, hidden := false) -> Control:
	var top := S.find(t, "MediaTopSkip", under, true)
	if top != null and not top.visible:
		var out := S.find(t, "MediaSkip", under)
		if out != null:
			return out
	return top if hidden or (top != null and top.is_visible_in_tree()) else null


static func skip_from_top(t: SceneTree) -> String:
	var why := await S.tap(t, "MediaTopSkip")
	if why != "":
		return why
	return "" if await S.off(t, "press") else "Top skip did not leave the press conference"


# --- The room and the question ---------------------------------------------

static func conference(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaConference", under, hidden)


static func room(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaConferenceRoom", under, hidden)


static func stage(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaConferenceStage", under, hidden)


static func where(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaWhere", under, hidden)


static func byline(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaByline", under, hidden)


static func journalist(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaJournalist", under, hidden)


static func journalist_pin(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaJournalistPin", under, hidden)


static func record(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaRecord", under, hidden)


static func question(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaQuestion", under, hidden)


## The rules line and its tap target; the standing row and its word.
static func rules(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaRules", under, hidden)


static func rules_tap(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaRulesTap", under, hidden)


static func standing_row(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MediaStandingRow", under)


static func standing_word(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaStandingWord", under, hidden)


# --- The answers -------------------------------------------------------------

## "Answer" on a phone's first page (it shows the answers).
static func answer_go(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaAnswerGo", under, hidden)


static func show_answers(t: SceneTree) -> String:
	return await S.tap(t, "MediaAnswerGo")


static func answers(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaAnswers", under, hidden)


static func answer_grid(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaAnswerGrid", under, hidden)


## Answer `i` (0 first): its button, its line, its odds (the bar and each
## side's figure by `side`, a or b) and each way it can land.
static func answer_button(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaAnswer_%d" % i, under, hidden)


static func answer_line(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaAnswerLine_%d" % i, under, hidden)


static func answer_odds_bar(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaAnswerOdds_%dBar" % i, under, hidden)


static func answer_odds_figure(t: SceneTree, i: int, side: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaAnswerOdds_%dFig_%s" % [i, side], under, hidden)


static func answer_way(t: SceneTree, i: int, side: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaAnswerWay_%d_%s" % [i, side], under, hidden)


## What way `side` (a or b) of answer `i` does, one line of words for each thing ("Resolve tightens",
## "Morale +1%"), and the facts on its line, one each.
static func answer_way_words(t: SceneTree, i: int, side: String, under: Node = null, hidden := false) -> PackedStringArray:
	return _words(answer_way(t, i, side, under, hidden))


static func answer_line_words(t: SceneTree, i: int, under: Node = null, hidden := false) -> PackedStringArray:
	return _words(answer_line(t, i, under, hidden))


static func _words(of: Control) -> PackedStringArray:
	var out: PackedStringArray = []
	if of != null:
		for l in of.find_children("Words", "Control", true, false):
			out.append(str(l.get_meta("plain")) if l.has_meta("plain") else str(l.get("text")))
	return out


## Give answer `i` (a tap, then a few frames: the result shows).
static func answer(t: SceneTree, i: int) -> String:
	return await S.tap(t, "MediaAnswer_%d" % i)


# --- The result --------------------------------------------------------------

static func outcome(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaOutcome", under, hidden)


static func outcome_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaOutcomeLine", under, hidden)


static func outcome_opinion(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaOutcomeOpinion", under, hidden)


static func said(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaSaid", under, hidden)


## The result's meter, each side's figure on it (a or b), and the fill of a
## side's bar (pass the meter as `under`, or leave it to find the meter).
static func outcome_meter(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaOutcomeMeter", under, hidden)


static func outcome_meter_figure(t: SceneTree, side: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaOutcomeMeterFig_" + side, under, hidden)


static func outcome_meter_fill(t: SceneTree, side: String, under: Node = null) -> Control:
	var meter: Node = under if under != null else outcome_meter(t)
	var part: Node = meter.find_child("Side_" + side, true, false) if meter != null else null
	return part.get_node_or_null("Fill") as Control if part != null else null


static func outcome_done(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaOutcomeDone", under, hidden)


## Done on the result: leaves the press conference.
static func done(t: SceneTree) -> String:
	var why := await S.tap(t, "MediaOutcomeDone")
	if why != "":
		return why
	return "" if await S.off(t, "press") else "Done did not leave the press conference"


## The old chance line on the result (a check that it stays gone).
static func outcome_chance(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MediaOutcomeChance", under, hidden)
