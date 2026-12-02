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
