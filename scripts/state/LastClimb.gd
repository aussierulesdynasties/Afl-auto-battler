class_name LastClimb
extends RefCounted
## One last go, in a state league (director, 2027-01-01: "Yes", to the draft where a state league
## premiership is the only way back; TODO row 128, Director Bible 5.2.21).
##   the offer    an AFL coach sacked with no second chance left is offered one job in each state
##                league, at a club near the foot of it, and none in the AFL (ClubMoves._sacked). He can also carry on as his heir
##                straight away (Heirs), or retire
##   the way back a premiership there, and only that, brings an AFL board's letter
##                (StateJob.season_close). It earns no second chance: an AFL flag still does
##   once         a coach climbs once. Sacked by an AFL club after it with no second chance, or by
##                his state league club during it, his coaching career is over
## Never offered when he would be too old to take an AFL job after winning it.
##
## gs.coach_arcs.coach.climbed: the year he took it, 0 for never. gs.state_job.climb: true while he
## is on it. Every line a player reads about it is here. `gs` is GameState.


## Each league's job is at one of its lowest clubs, this many of them (those with no AFL club's players).
const FROM_BOTTOM := 3


## Could a sacking now still leave him a state league to climb back from?
static func possible(gs) -> bool:
	if not (gs.coach_arcs is Dictionary) or (gs.state_seasons as Dictionary).is_empty():
		return false
	return int(ClubArcs._st(gs)["coach"]["climbed"]) == 0 and int(gs.season_year) + 1 < Heirs.last_season(gs)


## The state league jobs for a coach sacked with no second chance left ([] when he has had his go).
static func jobs(gs) -> Array:
	return StateJob.jobs_after_afl_sack(gs, FROM_BOTTOM) if possible(gs) else []


## Sacked with no second chance left, and choosing whether to take a state league job.
static func choosing(gs) -> bool:
	return ClubMoves.choosing(gs) and ClubMoves.reprieves(gs) <= 0


## He is coaching a state league club to win his way back.
static func on(gs) -> bool:
	return StateJob.on(gs) and bool(gs.state_job.get("climb", false))


# ---------------------------------------------------------------------------
# What the player reads
# ---------------------------------------------------------------------------

## The news of the sacking: `names` are the clubs with a job for him.
static func sacked_news(club: String, names: PackedStringArray) -> String:
	return "%s have sacked you, and no other AFL club will hire you. %s %s you as their senior coach." % [
			club, ClubMoves._and_list(names), "wants" if names.size() == 1 else "want"]


## The same on the page where he chooses, which shows the clubs.
static func sacked_line(club: String, n: int) -> String:
	return "%s have sacked you, and no other AFL club will hire you. %s you as their senior coach." % [club,
			"One state league club wants" if n == 1 else "%s state league clubs want" % str(CoachTale.WORDS[n]).capitalize()]


## What a state league job is worth to him, and what it risks.
static func terms() -> String:
	return "If you win a premiership at a state league club, an AFL club will offer you its senior job. If your state league club sacks you, your coaching career is over."


## Over the coaches he could carry on as, while the state league jobs are still open to him. `c`: Heirs.your_record.
static func heir_line(him: String, c := {}) -> String:
	return "You can carry on in the same league as one of these coaches. If you do, %s won't take a state league job, and %s will never coach again." % [
			him, Coaches.pronouns(c)["he"]]


## The terms once he is there.
static func aim(gs) -> String:
	return "If %s win the %s premiership, an AFL club will offer you its senior job. If %s sack you, your coaching career is over." % [
			GameDB.club_name(StateJob.club(gs)), StateJob.league(gs), GameDB.club_name(StateJob.club(gs))]


## "Sandringham have won the 2034 VFL premiership, seven years after Collingwood sacked you."
static func won_line(gs) -> String:
	var from: Dictionary = gs.state_job.get("from_afl", {})
	var n := int(gs.season_year) - int(from.get("year", gs.season_year))
	var after := "a year" if n == 1 else "%s years" % (str(CoachTale.WORDS[n]) if n < CoachTale.WORDS.size() else str(n))
	return "%s have won the %d %s premiership, %s after %s sacked you." % [GameDB.club_name(StateJob.club(gs)),
			int(gs.season_year), StateJob.league(gs), after, GameDB.club_name(str(from.get("club", "")))]


## The news of an AFL club's offer after it.
static func letter_news(gs, club: String) -> String:
	return "%s %s have offered you their senior job." % [won_line(gs), club]


## Who offers it (`l`: StateJob.letter) and when he would start, under won_line on the letter.
static func offer_line(l: Dictionary) -> String:
	var club := CopyRules.possessive(str(l["name"]))
	var start := "You would start now, with %s contracts, trades and draft." % club
	if int(l.get("joins", 0)) > 0:
		start = "You would take over at the %d National Draft and make %s picks." % [int(l["year"]), club]
	return "%s president, %s, offers you the senior job. %s" % [club, str(l["president"]), start]


## What each answer to that offer means for him.
static func letter_risk(gs, club: String) -> String:
	return "If you take the job and %s sack you, your coaching career is over. If you stay at %s, you have to win another premiership to get another offer." % [
			club, GameDB.club_name(StateJob.club(gs))]


## Why a second AFL sacking after it is the end.
static func spent_line() -> String:
	return "You have used your second chance, and you have already won your way back from a state league once. Your coaching career is over."


## What the next AFL sacking would mean to a coach with no second chance left.
static func warning() -> String:
	return "If your board sacks you, no other AFL club will hire you. You would have to win a premiership in a state league to get back to the AFL. An AFL premiership earns you a second chance."


## What his second chance is worth, where he chooses a job to spend it on.
static func second_chance_line() -> String:
	return "This is your second chance. If an AFL club sacks you again, no AFL club will hire you until you win a premiership in a state league. If a state league club sacks you, your coaching career is over. A premiership earns you another second chance."
