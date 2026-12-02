## Staff (StaffScene, route "staff"): the council's rows and cards, a coach's
## profile (CoachSheet), contracts and promises, other clubs' staff, and hiring
## from a shortlist, by name, in one place. See tests/screens/screen.gd.
##
## Jobs are the council's keys: "SC" (you), "SA", "FWD", "MID", "DEF", "DEV".
## Suites often build the screen themselves, so every getter takes `under`
## (the screen's root); without it, the current scene is searched.

const S := preload("res://tests/screens/screen.gd")


## Every visible, not-leaving control under `under` (or the scene) whose name
## matches `pattern`, of class `cls`.
static func _all(t: SceneTree, pattern: String, under: Node = null, cls := "Control") -> Array:
	return S.find_all(t, pattern, under, cls)


# --- the staff -----------------------------------------------------------------

## A job's row (a phone) or card (a PC): StaffRow_<job>.
static func row(t: SceneTree, job: String, under: Node = null) -> Control:
	return S.find(t, "StaffRow_" + job, under)


static func all_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "StaffRow_*", under)


## The PC's grid of cards (StaffGrid); a phone has none.
static func grid(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StaffGrid", under)


## A coach's grades on his PC card (Grades_<job>).
static func grades(t: SceneTree, job: String, under: Node = null) -> Control:
	return S.find(t, "Grades_" + job, under)


static func all_grades(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Grades_*", under)


## A row's contract line (ContractEnds_<job>), promise (Promise_<job>),
## Re-sign (Resign_<job>) and Release (Release_<job>).
static func contract_ends(t: SceneTree, job: String, under: Node = null) -> Control:
	return S.find(t, "ContractEnds_" + job, under)


static func promise(t: SceneTree, job: String, under: Node = null) -> Control:
	return S.find(t, "Promise_" + job, under)


static func resign_button(t: SceneTree, job: String, under: Node = null) -> Control:
	return S.find(t, "Resign_" + job, under)


static func resign_buttons(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Resign_*", under, "Button")


static func release_button(t: SceneTree, job: String, under: Node = null) -> Control:
	return S.find(t, "Release_" + job, under)


static func other_clubs_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "OtherClubs", under)


## Another club on the Other clubs picker (StaffClubPick_<code>).
static func club_pick(t: SceneTree, code: String, under: Node = null) -> Control:
	return S.find(t, "StaffClubPick_" + code, under)


# --- a coach's profile (CoachSheet) ----------------------------------------------

static func profile(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CoachProfile", under)


## A part of the profile: "CoachSkills", "CoachCareer", "CoachFit", "CoachWhere".
static func profile_part(t: SceneTree, part: String, under: Node = null) -> Control:
	return S.find(t, part, under)


# --- hiring --------------------------------------------------------------------------

## The first-staff step of a new club (FirstStaff).
static func first_staff(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FirstStaff", under)


## An open job (Vacancy_<job>), its "See the shortlist" (Shortlist_<job>) and
## Auto-fill (AutoFill_<job>).
static func vacancy(t: SceneTree, job: String, under: Node = null) -> Control:
	return S.find(t, "Vacancy_" + job, under)


static func shortlist_button(t: SceneTree, job: String, under: Node = null) -> Control:
	return S.find(t, "Shortlist_" + job, under)


static func auto_fill_button(t: SceneTree, job: String, under: Node = null) -> Control:
	return S.find(t, "AutoFill_" + job, under)


## Candidate `i` on a job's shortlist (Candidate_<job>_<i>) and his Appoint.
static func candidate(t: SceneTree, job: String, i: int, under: Node = null) -> Control:
	return S.find(t, "Candidate_%s_%d" % [job, i], under)


static func candidates(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Candidate_*", under)


static func appoint_button(t: SceneTree, job: String, i: int, under: Node = null) -> Control:
	return S.find(t, "Appoint_%s_%d" % [job, i], under)


# --- what the coach does ---------------------------------------------------------------

## Open a coach's profile from his row or card.
static func open_coach(t: SceneTree, job: String, under: Node = null) -> String:
	return await S.tap(t, "StaffRow_" + job, under)


## Other clubs, then a club: its staff.
static func open_other_clubs(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "OtherClubs", under)


static func pick_club(t: SceneTree, code: String, under: Node = null) -> String:
	return await S.tap(t, "StaffClubPick_" + code, under)


static func resign(t: SceneTree, job: String, under: Node = null) -> String:
	return await S.tap(t, "Resign_" + job, under)


static func release(t: SceneTree, job: String, under: Node = null) -> String:
	return await S.tap(t, "Release_" + job, under)


## Open a job's shortlist; appoint its candidate `i`; or auto-fill the job.
static func open_shortlist(t: SceneTree, job: String, under: Node = null) -> String:
	return await S.tap(t, "Shortlist_" + job, under)


static func appoint(t: SceneTree, job: String, i: int, under: Node = null) -> String:
	return await S.tap(t, "Appoint_%s_%d" % [job, i], under)


static func auto_fill(t: SceneTree, job: String, under: Node = null) -> String:
	return await S.tap(t, "AutoFill_" + job, under)
