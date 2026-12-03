## The press interview for the job (route "interview"): the name field and its
## buttons, by name, in one place. See tests/screens/screen.gd.

const S := preload("res://tests/screens/screen.gd")

## The answers the suites give, one per question.
const ANSWERS := [1, 0, 2, 1, 3, 0, 1]


## Type the coach's name (the field enables Start).
static func type_name(t: SceneTree, coach: String) -> String:
	var nf := S.find(t, "CoachName") as LineEdit
	if nf == null:
		return "no CoachName"
	nf.text = coach
	nf.text_changed.emit(nf.text)
	await S.settle(t)
	return ""


## The whole interview by taps: the name, Start, one answer a question, Done.
## Returns every tap's "" joined (so "" when all landed).
static func sit(t: SceneTree, coach := "Pat Reid", answers: Array = ANSWERS) -> String:
	var why := await type_name(t, coach)
	why += await S.tap(t, "InterviewStart")
	for a in answers:
		why += await S.tap(t, "InterviewAnswer%d" % int(a))
	why += await S.tap(t, "InterviewDone")
	return why


## Every getter below returns the visible control or null (S.find).

static func name_field(t: SceneTree) -> Control:
	return S.find(t, "CoachName")


static func start_button(t: SceneTree) -> Control:
	return S.find(t, "InterviewStart")


## The press room scene behind the questions.
static func stage(t: SceneTree, hidden := false, under: Node = null) -> Control:
	return S.find(t, "InterviewStage", under, hidden)


static func room_view(t: SceneTree) -> Control:
	return S.find(t, "InterviewRoomView")


## The sheet the questions sit on.
static func sheet(t: SceneTree) -> Control:
	return S.find(t, "InterviewSheet")


## Who is asking.
static func byline(t: SceneTree) -> Control:
	return S.find(t, "InterviewByline")


static func question(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "InterviewQuestion", null, hidden)


## Answer `a` (from 0) to the question on screen.
static func answer_button(t: SceneTree, a: int, hidden := false, under: Node = null) -> Control:
	return S.find(t, "InterviewAnswer%d" % a, under, hidden)


## The coach the answers made, by archetype set key; "" = the one shown.
static func archetype(t: SceneTree, set_key := "") -> Control:
	return S.find(t, "Archetype_" + (set_key if set_key != "" else "*"))


static func done_button(t: SceneTree, hidden := false) -> Control:
	return S.find(t, "InterviewDone", null, hidden)


## Start (after the name).
static func start(t: SceneTree) -> String:
	return await S.tap(t, "InterviewStart")


## Answer `a` (from 0) to the question on screen.
static func answer(t: SceneTree, a: int) -> String:
	return await S.tap(t, "InterviewAnswer%d" % a)


## Done on the last page: waits to leave the interview.
static func done(t: SceneTree) -> String:
	var why := await S.tap(t, "InterviewDone")
	if why != "":
		return why
	return "" if await S.off(t, "interview") else "Done did not leave the interview"


## The name field and Face the press, in a scene a suite built itself (`under`).
static func coach_name_field(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachName", under, hidden)


static func face_the_press(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "InterviewStart", under, hidden)
