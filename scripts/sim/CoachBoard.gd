class_name CoachBoard
extends RefCounted
## The coach board and watchlist (row 191, step 1; director's scope 2026-12-11/12):
## every coach you could go after on one screen, read only. Coaches out of work
## and coaches at rival clubs, each with his grades, his job, his contract and
## one plain line on whether he would come to us under the market's rules as
## they stand (CoachMarket.would_take). In the window you sign a coach out of
## work (step 2), approach a rival's (step 3) or make room in a filled job for
## either (step 4); the board itself changes no coach and no club.
##
## The watchlist is a mark on the coach's own record ("on_watchlist": true), so it
## rides in the save with the record and goes when the record goes. When the
## market moves at the season's close, each watched coach whose world changed
## gets one news line (watch_lines).

## The board's filters: [key, label].
const FILTERS := [["all", "All"], ["free", "Out of work"], ["rivals", "At clubs"], ["watch", "Watching"]]
## Statuses of a coach out of an AFL job who is still in the game.
const OUT_OF_WORK := ["free", "away", "out"]


## True when `c` is on your watchlist.
static func watched(c: Dictionary) -> bool:
	return bool(c.get("on_watchlist", false))


## Puts `c` on your watchlist, or takes him off.
static func set_watched(c: Dictionary, on: bool) -> void:
	if on:
		c["on_watchlist"] = true
	else:
		c.erase("on_watchlist")


## True when `c` belongs on the board: out of work, or coaching at a club that
## is not `my_club`. Retired coaches and your own staff are not on it.
static func on_board(c: Dictionary, my_club: String) -> bool:
	var status := str(c.get("status", ""))
	if OUT_OF_WORK.has(status):
		return true
	return status == "club" and str(c.get("club", "")) != my_club


## The board's coaches for `filter` (FILTERS keys), as records: senior jobs
## first, then by name. Never ranked by how good he is: the order says
## nothing about whom to chase.
## `trade`: the coaches (""), the list managers ("LM") or the heads of high
## performance ("HP").
static func entries(coaches: Dictionary, my_club: String, filter := "all", trade := "") -> Array:
	var out := []
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if Coaches.office(c) != trade or not on_board(c, my_club):
			continue
		var status := str(c.get("status", ""))
		match filter:
			"free":
				if not OUT_OF_WORK.has(status):
					continue
			"rivals":
				if status != "club":
					continue
			"watch":
				if not watched(c):
					continue
		out.append(c)
	out.sort_custom(func(a, b):
		var la := _sort_level(a)
		var lb := _sort_level(b)
		if la != lb:
			return la > lb
		var na := _name(a)
		var nb := _name(b)
		if na != nb:
			return na < nb
		return str(a.get("cid", "")) < str(b.get("cid", "")))
	return out


## A coach in a job sorts by that job's level; one out of work by the highest
## level he has held.
static func _sort_level(c: Dictionary) -> int:
	if str(c.get("status", "")) == "club":
		return CoachMarket.level(str(c.get("job", "")))
	return CoachMarket.held_level(c)


## The name a screen shows for him.
static func _name(c: Dictionary) -> String:
	return GameDB.player_display_name(c)


## The jobs at `my_club` he would take today (CoachMarket.would_take), highest first.
static func jobs_he_would_take(c: Dictionary, my_club: String, year: int) -> Array:
	var out := []
	for job in CoachMarket.FILL_ORDER:
		# You are the senior coach: that job is never open to him.
		if job == "SC":
			continue
		if CoachMarket.would_listen(c, my_club, job, year):
			out.append(job)
	return out


## One plain line on whether he would come to us, by the market's rules as
## they stand. `year` is the season being played (or just finished).
static func come_line(c: Dictionary, my_club: String, year: int) -> String:
	var status := str(c.get("status", ""))
	var sacked: Dictionary = c.get("sacked_by", {})
	var let_go: Dictionary = c.get("not_renewed_by", {})
	if my_club != "" and (str(c.get("shuns", "")) == my_club or OldPlayers.wont(c, my_club, "")):
		return Coaches.said("He doesn't want to work for you", c)
	for d in [sacked, let_go]:
		if (d as Dictionary).has(my_club) \
				and year + 1 - int((d as Dictionary)[my_club]) < CoachMarket.SACKED_CLUB_COOLDOWN:
			return "Won't come back to us until %d" % (int((d as Dictionary)[my_club]) + CoachMarket.SACKED_CLUB_COOLDOWN)
	if status == "out" and int(c.get("free_from", 0)) > year + 1:
		return "Not available until %d" % int(c.get("free_from", 0))
	if turned_us_down(c, my_club, year):
		return "Turned us down this off-season"
	var jobs := jobs_he_would_take(c, my_club, year)
	if OUT_OF_WORK.has(status):
		if jobs.is_empty():
			return "Out of work, but not after a job with us"
		return "Would join us as %s" % job_words(str(jobs[0]))
	if jobs.is_empty():
		if CoachMarket.tenure(c, year) < CoachMarket.MIN_TENURE:
			return "Just started at %s: not moving yet" % GameDB.club_short(str(c.get("club", "")))
		return "Settled at %s" % GameDB.club_short(str(c.get("club", "")))
	if CoachMarket.move_kind(str(c.get("job", "")), str(jobs[0])) == "lateral":
		return "Would move across as %s with us" % job_words(str(jobs[0]))
	return "Would step up to %s with us" % job_words(str(jobs[0]))


## His contract in words: "Contract ends after 2028", "" when he has none.
static func contract_line(c: Dictionary) -> String:
	if str(c.get("status", "")) != "club" or not c.has("contract_to"):
		return ""
	return "Contract ends after %d" % int(c["contract_to"])


## "senior assistant", "forwards coach": a job in a sentence.
static func job_words(job: String) -> String:
	return Coaches.job_name(job)


# ---------------------------------------------------------------------------
# The watchlist at the season's close
# ---------------------------------------------------------------------------
## Where each watched coach stands now: cid -> {status, club, job, contract_to}.
static func watch_snapshot(coaches: Dictionary) -> Dictionary:
	var out := {}
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if not watched(c):
			continue
		out[str(cid)] = {"status": str(c.get("status", "")), "club": str(c.get("club", "")),
				"job": str(c.get("job", "")), "contract_to": int(c.get("contract_to", 0)),
				"name": _name(c)}
	return out


## One news line for each watched coach whose world changed between `before`
## (watch_snapshot) and now, and for each whose contract runs out after the
## season about to start. `year` is the season just finished.
static func watch_lines(before: Dictionary, coaches: Dictionary, my_club: String, year: int) -> Array:
	var out := []
	for cid in before:
		var was: Dictionary = before[cid]
		var name := str(was["name"])
		if not coaches.has(cid):
			out.append("On your watchlist: %s has left coaching." % name)
			continue
		var c: Dictionary = coaches[cid]
		var status := str(c.get("status", ""))
		var club := str(c.get("club", ""))
		var job := str(c.get("job", ""))
		if status == "retired":
			out.append("On your watchlist: %s has retired." % name)
			continue
		if status == "club" and (club != str(was["club"]) or job != str(was["job"])):
			if club == my_club:
				out.append("On your watchlist: %s joins us as %s." % [name, job_words(job)])
			else:
				out.append("On your watchlist: %s is the new %s at %s." % [name, job_words(job), GameDB.club_short(club)])
			continue
		if str(was["status"]) == "club" and status != "club":
			var left := GameDB.club_short(str(was["club"]))
			out.append("On your watchlist: %s is out of work after leaving %s." % [name, left])
			continue
		if status == "club" and int(c.get("contract_to", 0)) == year + 1:
			var at := GameDB.club_short(club)
			out.append("On your watchlist: %s's contract at %s ends after %d." % [name, at, year + 1])
	return out


## The jobs among a club's open ones that a coach out of work would take, in
## job order. The senior coach's job is never on it: that's you.
static func sign_jobs(c: Dictionary, my_club: String, open: Array, year: int) -> Array:
	var out := []
	if not OUT_OF_WORK.has(str(c.get("status", ""))):
		return out
	for job in Coaches.ALL_JOBS:
		if job == "SC" or not open.has(job):
			continue
		if CoachMarket.would_take(c, my_club, str(job), year):
			out.append(str(job))
	return out


## The button that signs him: "Sign as forwards coach".
static func sign_label(job: String) -> String:
	return "Sign as %s" % job_words(job)


## The news when you sign a coach out of work.
static func signed_line(c: Dictionary, job: String) -> String:
	return "We have signed %s as our %s." % [GameDB.player_display_name(c), job_words(job)]


## The line under the filters: when you can sign a coach, and what stops you.
## `trade` as entries() takes it, `open_jobs` our open jobs for it.
static func window_line(window_open: bool, open_jobs: int, trade := "") -> String:
	if not window_open:
		return "Signings and approaches open at season close, until Round 1."
	if trade != "":
		return ("We need a %s: sign one out of work or approach a rival's." if open_jobs > 0
				else "We have a %s. Going after another means making room.") % Coaches.job_name(trade)
	if open_jobs == 0:
		return "Every coaching job at our club is filled. Going after a coach means making room."
	return "Sign a coach out of work or approach a rival's for our open jobs."


# ---------------------------------------------------------------------------
# Approaching a rival's coach (step 3)
# ---------------------------------------------------------------------------
## Whether he turned down our approach in this window. Saved on his record as
## approach_no: club -> the season it happened.
static func turned_us_down(c: Dictionary, my_club: String, year: int) -> bool:
	return int((c.get("approach_no", {}) as Dictionary).get(my_club, -1)) == year


## Records that he turned us down in this window: one approach a window.
static func mark_turned_down(c: Dictionary, my_club: String, year: int) -> void:
	if not c.has("approach_no"):
		c["approach_no"] = {}
	(c["approach_no"] as Dictionary)[my_club] = year


## The jobs among a club's open ones a coach at a rival club would listen to,
## in job order (CoachMarket.would_listen). Empty once he has turned us down.
static func approach_jobs(c: Dictionary, my_club: String, open: Array, year: int) -> Array:
	var out := []
	if str(c.get("status", "")) != "club" or str(c.get("club", "")) == my_club:
		return out
	if turned_us_down(c, my_club, year):
		return out
	for job in Coaches.ALL_JOBS:
		if job == "SC" or not open.has(job):
			continue
		if CoachMarket.would_listen(c, my_club, str(job), year):
			out.append(str(job))
	return out


## The button that approaches him: "Approach for forwards coach".
static func approach_label(job: String) -> String:
	return "Approach for %s" % job_words(job)


## What his club offers to keep him, by the same rule every club uses
## (CoachMarket.ai_counter): a succession promise to a line coach, or a plea to
## stay for a senior assistant or a coach already promised the job.
static func counter_offer(c: Dictionary) -> String:
	return CoachMarket.club_answer(c)


## The answer when he stays, in football terms: what his club offered, and
## the season that helped it.
static func stayed_line(c: Dictionary, home: String, offer: String, result: Dictionary) -> String:
	var name := GameDB.player_display_name(c)
	var club := GameDB.club_short(home)
	var him: String = Coaches.pronouns(c)["him"]
	var why := "%s promised %s their senior assistant job" % [club, him] if offer == "promise" \
			else "%s asked %s to stay" % [club, him]
	if bool(result.get("flag", false)):
		why += " after their flag"
	elif bool(result.get("finals", false)):
		why += " after their finals run"
	return "%s turned us down: %s." % [name, why]


## The answer when he comes.
static func joined_line(c: Dictionary, home: String, job: String) -> String:
	return "%s joins us from %s as our %s." % [GameDB.player_display_name(c),
			GameDB.club_short(home), job_words(job)]


# ---------------------------------------------------------------------------
# Making room in a filled job (step 4)
# ---------------------------------------------------------------------------
## The filled job at our club worth going after him for: the highest job he
## would take (a coach out of work) or listen to (a rival's), when no open job
## he'd take is as high. "" when there is none. `held`: our filled jobs, job ->
## the cid in it; `open_fits`: the open jobs he'd take now (sign or approach).
static func room_job(c: Dictionary, my_club: String, held: Dictionary, open_fits: Array, year: int) -> String:
	var status := str(c.get("status", ""))
	var rival := status == "club" and str(c.get("club", "")) != my_club
	if not OUT_OF_WORK.has(status) and not rival:
		return ""
	if rival and turned_us_down(c, my_club, year):
		return ""
	var top := 0
	for job in open_fits:
		top = maxi(top, CoachMarket.level(str(job)))
	for job in CoachMarket.FILL_ORDER:
		if job == "SC" or not held.has(job) or CoachMarket.level(job) <= top:
			continue
		var fits := CoachMarket.would_listen(c, my_club, job, year) if rival \
				else CoachMarket.would_take(c, my_club, job, year)
		if fits:
			return job
	return ""


## The button that starts it, before you see the answer of the man in the job:
## "Sign as senior assistant…" or "Approach for senior assistant…".
static func room_label(c: Dictionary, job: String) -> String:
	var label := sign_label(job) if OUT_OF_WORK.has(str(c.get("status", ""))) else approach_label(job)
	return label + "…"


## Whether the man in the job would take a lower one to make room
## (CoachMarket.would_step_down, the rule every club uses).
static func would_step_down(inc: Dictionary, year: int) -> bool:
	return CoachMarket.would_step_down(inc, year)


## The lower job he would move to (CoachMarket.step_down_job), "" when none.
static func step_down_job(inc: Dictionary, open: Array) -> String:
	return CoachMarket.step_down_job(inc, open)


## What the man in the job would do, before you go ahead: {"move": the lower
## job he'd take, or "" when he would leave the club, "line": it in words}.
static func room_answer(inc: Dictionary, open: Array, year: int) -> Dictionary:
	var name := GameDB.player_display_name(inc)
	var job := job_words(str(inc.get("job", "")))
	var he: String = Coaches.pronouns(inc)["he"]
	if not would_step_down(inc, year):
		return {"move": "", "line": "Our %s, %s, won't take a lower job, so %s would leave the club." % [job, name, he]}
	var lower := step_down_job(inc, open)
	if lower == "":
		return {"move": "", "line": "Our %s, %s, would step down, but no lower job is open, so %s would leave the club." % [job, name, he]}
	return {"move": lower, "line": "Our %s, %s, would step down to %s." % [job, name, job_words(lower)]}


## The news when the man in the job made room: he moved down, or he left.
static func made_room_line(inc: Dictionary, move: String) -> String:
	var name := GameDB.player_display_name(inc)
	if move == "":
		return "%s has left the club to make room." % name
	return "%s moves down to %s to make room." % [name, job_words(move)]
