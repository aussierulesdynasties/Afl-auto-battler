class_name MediaConference
extends RefCounted
## Post-match press conference rules. Questions come only from facts in the
## completed match/season. Consequences are deliberately smaller than results.
##
## The questions come from five recurring journalists (ROADMAP §9.4 RPG-002,
## the director's five types), each asking what suits them: the Muckraker
## after a heavy loss, a lead let slip, an upset loss, a losing run or a finals
## exit; the Sycophant after a big win, a winning run, a final won or a
## milestone; the Stats Geek on a close one (with a number that was true of
## the match), a comeback, an upset win or a wayward loss; the Bogan on a star,
## a debut or an injury; the Philosopher on a young side. A question with two
## or three written versions takes turns between them (director 2026-11-07:
## variety; audit 19/60 gave the most-asked ones a third version,
## docs/PRESS_REPEAT_EVIDENCE_2026-11-10.md). They are invented people at invented
## outlets. What you say can come back: claim your method after a big win, and
## the Muckraker quotes it to you after the next heavy loss that season, once
## for each time you said it (`quoted` on the memory).

## Rounds a question waits before it can be asked again (the young side waits YOUNG_SIDE_COOLDOWN).
const COOLDOWN_ROUNDS := 3
## Players this young in your side, this many of them, and the Philosopher asks.
## "21 or younger" counts a player until his 22nd birthday (is_young).
const YOUNG_AGE := 21.0
## How many young players in your side bring the Philosopher's question (see the comment above YOUNG_AGE).
const YOUNG_SIDE := 5
## She writes the long piece, so she asks less often than the others: about one
## conference in six (director 2026-11-07; tools/audit/press_impl.gd measures it).
const YOUNG_SIDE_COOLDOWN := 7
## A gap this wide in inside 50s or clearances is worth a Stats Geek question.
const STAT_GAP := 8

## The five journalists by type: name, outlet, and whether she is a woman.
const JOURNALISTS := {
	"muckraker": {"name": "Gary Haddon", "outlet": "The Siren"},
	"sycophant": {"name": "Trish Lomax", "outlet": "Footy Tonight", "her": true},
	"stats": {"name": "Dev Mehta", "outlet": "Ladder Watch"},
	"bogan": {"name": "Kev Pollard", "outlet": "Outer Wing Radio"},
	"philosopher": {"name": "Margaret Ashby", "outlet": "The Long Kick", "her": true},
}


## Whether a player of this age is "21 or younger": ages are fractional, so a
## 21-and-a-half-year-old still counts.
static func is_young(age: float) -> bool:
	return age < YOUNG_AGE + 1.0


## "Gary Haddon, The Siren"
static func byline(journalist: String) -> String:
	var j: Dictionary = JOURNALISTS.get(journalist, {})
	return "%s, %s" % [str(j.get("name", "")), str(j.get("outlet", ""))] if not j.is_empty() else "Journalist"


## Quarter breaks, for a comeback or a lead let slip.
const BREAKS := ["quarter time", "half-time", "three-quarter time"]
## A deficit (or a lead) this big at a break makes a comeback (or a collapse).
const TURN_GAP := 18
## Ladder places apart for an upset, asked from this round on.
const UPSET_GAP := 8
## The first round an upset is asked about (see the comment above UPSET_GAP).
const UPSET_FROM_ROUND := 6
## The day's other stories, held back the round after any conference.
const STORY_KEYS := ["comeback", "blown_lead", "milestone", "debut", "upset_loss", "upset_win",
		"losing_run", "winning_run", "wayward", "big_contract", "over_cap", "afl_help"]
## Asked once a season: the off-season's news doesn't change until the next.
const YEARLY_KEYS := ["over_cap", "afl_help"]
## A wage the press asks about (director 2026-12-13: $1m or more).
const BIG_WAGE := 1000000
## A poor game for him: among this many lowest rated of your side.
const POOR_LAST := 4
## Rounds after any conference before a story of the day can be asked.
const STORY_GAP := 2
## The losing run first asked about, then every second loss after it.
const LOSING_RUN_AT := 3
## The winning run first asked about, then every second win after it.
const WINNING_RUN_AT := 4


## This match's press conference question, or none: it lists every question the match's facts allow (a final first), then asks the first one off its cooldown, with stories of the day held back the round after any conference.
static func pick(ctx: Dictionary, recent: Dictionary) -> Dictionary:
	var res: Dictionary = ctx.get("result", {})
	if res.is_empty():
		return {}
	var club := str(ctx.get("club", ""))
	var side := 0 if str(res.get("home", "")) == club else 1
	var score: Array = res.get("score", [0, 0])
	if score.size() < 2:
		return {}
	var margin := int(score[side]) - int(score[1 - side])
	var opp := str(ctx.get("opponent_name", "the opposition"))
	var round_no := int(ctx.get("round", 0))
	var year := int(ctx.get("year", 0))
	var candidates := []
	# Who a fourth answer can name, per question (director 2026-11-06, Q3).
	var named: Dictionary = ctx.get("named", {})
	# How often each question has been asked this career: its written versions
	# take turns, so the same words come round only after the other's have.
	var asked: Dictionary = recent["asked"] if recent.get("asked") is Dictionary else {}

	# A final: the season goes on or ends on it, so it comes first.
	var fin: Dictionary = ctx.get("final", {})
	if not fin.is_empty():
		var label := str(fin.get("label", "final"))
		if margin < 0 and str(fin.get("status", "")) in ["eliminated", "runner_up"]:
			candidates.append(_q("final_loss", "muckraker", "Your season ends in the %s. Where did it fall short?" % label,
					round_no, "Too many didn't stand up in September.", "We'll review how we play, top to bottom.",
					"I'm proud of this group's year.",
					_named(named.get("heavy_loss", {}), "criticise_named", "%s went missing when it counted.")))
		elif margin > 0 and str(fin.get("status", "")) == "alive":
			candidates.append(_q("final_win", "sycophant", "You've won the %s against %s. Is this the year?" % [label, opp],
					round_no, "Not on that effort. Some were off today.", "We stick to what got us here.",
					"The players have earned this shot.",
					_named(named.get("big_win", {}), "back_named", "%s was enormous today.")))

	if margin <= -40:
		# What you told the Sycophant after a big win this season comes back.
		var said: Dictionary = recent["said|big_win"] if recent.get("said|big_win") is Dictionary else {}
		if not said.is_empty() and int(said.get("year", -1)) == year and int(said.get("option", -1)) == 1 \
				and not bool(said.get("quoted", false)):
			var cb := _q("heavy_loss", "muckraker",
					"After beating %s you said your method was the standard. Where was it today against %s?" % [
					str(said.get("opp", "them")), opp], round_no,
					"The players didn't live up to it.", "One bad day doesn't change it.",
					"The players still believe in it.",
					_named(named.get("heavy_loss", {}), "criticise_named", "%s went missing today."))
			cb["qid"] = "heavy_loss.said"
			candidates.append(cb)
		else:
			var goals: Array = res.get("goals", [])
			# Six versions: a struggling side gets four or five heavy losses a
			# season, and three came round again within the year (bug bash 4).
			var hv := _turn(asked, "heavy_loss", 6)
			if hv == 5:
				candidates.append(_q("heavy_loss", "muckraker", "Supporters were walking out before three-quarter time. What do you say to them?",
						round_no, "That they deserved more from the players.", "That we'll fix how we play, and fast.",
						"That this group will make it up to them.",
						_named(named.get("heavy_loss", {}), "criticise_named", "%s went missing today."), 5))
			elif hv == 4:
				candidates.append(_q("heavy_loss", "muckraker", "You were never in it against %s. Have the players stopped listening?" % opp,
						round_no, "Some of them have. That changes now.", "They're listening. The plan broke down.",
						"They haven't. They'll show it next week.",
						_named(named.get("heavy_loss", {}), "criticise_named", "%s went missing today."), 4))
			elif hv == 3:
				candidates.append(_q("heavy_loss", "muckraker", "%d points down to %s. Is this as low as it gets?" % [-margin, opp],
						round_no, "Only if the players decide it is.", "We've found where it's breaking. We'll fix it.",
						"This group will bounce back.",
						_named(named.get("heavy_loss", {}), "criticise_named", "%s went missing today."), 3))
			elif hv == 2:
				candidates.append(_q("heavy_loss", "muckraker", "That's %s %d-point hiding from %s. Do your players still believe in what you're selling?" % [
						LeagueStories.an(-margin), -margin, opp], round_no,
						"Some of them need a hard look at themselves.", "The plan's sound. We didn't carry it out.",
						"They believe. They'll show it next week.",
						_named(named.get("heavy_loss", {}), "criticise_named", "%s went missing today."), 2))
			elif goals.size() >= 2 and hv == 1:
				candidates.append(_q("heavy_loss", "muckraker", "%s kicked %d goals to your %d. Where do you even start?" % [
						opp, int(goals[1 - side]), int(goals[side])], round_no,
						"With the players. Too many dropped their heads.", "With our structure. It let us down.",
						"With belief. This group will respond.",
						_named(named.get("heavy_loss", {}), "criticise_named", "%s went missing today."), 1))
			else:
				candidates.append(_q("heavy_loss", "muckraker", "%s beat you by %d. Was that acceptable?" % [opp, -margin],
						round_no, "That was soft from the players.",
						"Our execution let the system down.", "The players will respond.",
						_named(named.get("heavy_loss", {}), "criticise_named", "%s went missing today.")))
	elif margin >= 40:
		var bv := _turn(asked, "big_win", 3)
		if bv == 2:
			candidates.append(_q("big_win", "sycophant", "Beautiful footy against %s. Are you the team to beat now?" % opp,
					round_no, "Not yet. We switched off for patches.", "When we play our way, we take some stopping.",
					"The players made it look easy.",
					_named(named.get("big_win", {}), "back_named", "%s was enormous today."), 2))
		elif bv == 1:
			candidates.append(_q("big_win", "sycophant", "%s %d-point win over %s. Has this side ever looked better?" % [_a_an(margin), margin, opp],
					round_no, "Some of them got sloppy. Not good enough.", "That's our system done right.",
					"That's all the players. They were superb.",
					_named(named.get("big_win", {}), "back_named", "%s was enormous today."), 1))
		else:
			candidates.append(_q("big_win", "sycophant", "That was a clinic against %s. Is this the best side in the competition?" % opp,
					round_no, "Plenty of it was sloppy.", "Our method's the standard now.",
					"All credit to the players.",
					_named(named.get("big_win", {}), "back_named", "%s was enormous today.")))
	elif absi(margin) <= 6:
		var cv := _turn(asked, "close_game", 3)
		# A close win is asked and answered as a win (director 2026-12-07: "the
		# questions and answers are framed as if I lost, when I won").
		var cq: Dictionary
		if margin > 0:
			cq = _q("close_game", "stats", _close_question(res, side, margin, opp, cv), round_no,
					"We made hard work of that late.", "We held our shape when it got tight.",
					"The players stood up when it counted.")
		else:
			cq = _q("close_game", "stats", _close_question(res, side, margin, opp, cv), round_no,
					"Too many went missing late.", "That's how tight games go.",
					"The players did everything right.")
		cq["qid"] = _close_qid(res, side, margin, cv)
		candidates.append(cq)

	# A big turn at a quarter break: a comeback won, or a lead let slip.
	var turn := _turnaround(res, side, margin)
	if not turn.is_empty():
		if margin > 0:
			candidates.append(_q("comeback", "stats", "You trailed by %d at %s and won by %d. What changed?" % [
					int(turn["gap"]), str(turn["at"]), margin], round_no,
					"Too many were asleep early. Not good enough.", "We changed the setup at the break.",
					"The players never stopped believing."))
		else:
			candidates.append(_q("blown_lead", "muckraker", "You led by %d at %s and lost by %d. How does that happen?" % [
					int(turn["gap"]), str(turn["at"]), -margin], round_no,
					"Some of them switched off. Not good enough.", "We stopped playing our way. We'll fix it.",
					"They're hurting. They'll learn from it.",
					_named(named.get("heavy_loss", {}), "criticise_named", "%s went missing today.")))

	var star: Dictionary = ctx.get("star", {})
	if not star.is_empty():
		var line := str(star.get("line", "had a huge night"))
		var who := str(star.get("name", "One of your players"))
		if _turn(asked, "star", 2) == 1:
			candidates.append(_q("star", "bogan", "%s %s. Do you just get it to him and stand back?" % [who, line], round_no,
					"Some days it looks that way. That's a worry.", "That's the plan. Our setup feeds him.",
					"No. The blokes around him made it happen.",
					_named(star, "back_named", "%s's the best in the comp."), 1))
		else:
			candidates.append(_q("star", "bogan", "%s %s. Is there a better player in the comp right now?" % [who, line],
					round_no, "Too many others were passengers.", "Our structure set him up.",
					"Credit to him and the whole group.",
					_named(star, "back_named", "%s's the best in the comp.")))

	# The Philosopher's young side comes before the day's other stories (about one
	# conference in six, director ruling).
	var young := int(ctx.get("young", 0))
	if young >= YOUNG_SIDE:
		var yv := _turn(asked, "young_side", 3)
		if yv == 2:
			candidates.append(_q("young_side", "philosopher",
					"%s players %d or younger out there today. What do you owe them, and what do they owe the club?" % [
					MatchNotes.count_word(young).capitalize(), int(YOUNG_AGE)], round_no,
					"They owe us effort. Spots are earned.", "Patience. We'll wear the bad days with them.",
					"They've earned their games already.",
					_named(named.get("young_side", {}), "criticise_named", "%s has to learn quicker."), 2))
		elif yv == 1:
			candidates.append(_q("young_side", "philosopher",
					"You picked %s players %d or under today. Are you playing for this year or for later?" % [
					MatchNotes.count_word(young), int(YOUNG_AGE)], round_no,
					"This year. They earn spots or lose them.", "Both. We're building a way that lasts.",
					"They're good enough now. That's why they play.",
					_named(named.get("young_side", {}), "criticise_named", "%s has to learn quicker."), 1))
		else:
			candidates.append(_q("young_side", "philosopher",
					"%s of your side today were %d or younger. Is this the club you're building?" % [
					MatchNotes.count_word(young).capitalize(), int(YOUNG_AGE)], round_no,
					"Perform or they'll be dropped.", "We'll wear the bad days for it.",
					"I'm proud of every one of them.",
					_named(named.get("young_side", {}), "criticise_named", "%s has to learn quicker.")))

	# A player's milestone or first game, on the day.
	var ms: Dictionary = ctx.get("milestone", {})
	if not ms.is_empty():
		var mname := str(ms.get("name", "He"))
		var mgames := int(ms.get("games", 100))
		var mv := _turn(asked, "milestone", 3)
		var mq := "%s played his %s game today. What has he meant to this club?" % [mname, _ordinal(mgames)]
		if mv == 1:
			mq = "Game %d for %s today. Where does he sit among this club's greats?" % [mgames, mname]
		elif mv == 2:
			mq = "What a day for %s: game %d. What's he like behind closed doors?" % [mname, mgames]
		candidates.append(_q("milestone", "sycophant", mq, round_no,
				"The rest have to match his standards.", "He sets the standard for how we play.",
				"The whole group lifted for him.",
				_named(ms, "back_named", "%s has earned every one of them."), mv))
	var debut: Dictionary = ctx.get("debut", {})
	if not debut.is_empty():
		# Asked after any result: after a win nobody "let him down".
		candidates.append(_q("debut", "bogan", "%s played his first game today. Do you keep him in the side?" %
				str(debut.get("name", "The new boy")), round_no,
				"The senior blokes left him to do too much." if margin > 0 else "The senior blokes let him down today.",
				"He did the job we picked him for.",
				"The whole group got around him.",
				_named(debut, "back_named", "%s belongs at this level.")))

	var injuries: Array = ctx.get("injuries", [])
	# Asked after a loss only: its answers say the injury cost the game.
	if not injuries.is_empty() and margin < 0:
		var hurt := str(injuries[0].get("name", "a player"))
		var iv := _turn(asked, "injury", 3)
		if iv == 2:
			candidates.append(_q("injury", "bogan", "You lost %s during the game. Did that cost you the four points?" % hurt, round_no,
					"The blokes who came in weren't up to it.", "We were a man down on the bench and it showed.",
					"It hurt us, but the boys gave everything.",
					_named(injuries[0], "back_named", "%s will come back better."), 2))
		elif iv == 1:
			candidates.append(_q("injury", "bogan", "Losing %s hurt. Have you got the depth to cover him?" % hurt, round_no,
					"The depth players fell short today.", "We'll cover it with a change of setup.",
					"Our depth will stand up. I trust them.",
					_named(injuries[0], "back_named", "%s will come back better."), 1))
		else:
			candidates.append(_q("injury", "bogan", "Tough blow losing %s. How much did that hurt you out there?" % hurt,
					round_no, "The blokes who came in fell short.", "We had to adjust. That's footy.",
					"That injury cost us the game.",
					_named(injuries[0], "back_named", "%s will come back better.")))

	# The ladder says it was an upset (home-and-away only).
	var my_pos := int(ctx.get("my_pos", 0))
	var opp_pos := int(ctx.get("opp_pos", 0))
	if fin.is_empty() and my_pos > 0 and opp_pos > 0 and round_no >= UPSET_FROM_ROUND:
		if margin < 0 and opp_pos - my_pos >= UPSET_GAP:
			candidates.append(_q("upset_loss", "muckraker", "%s are %s on the ladder and they beat you. Is that embarrassing?" % [
					opp, _ordinal(opp_pos)], round_no,
					"Yes. Some of ours thought it was a gimme.", "Our pressure was off. We'll fix that.",
					"No. They earned it. We'll bounce back."))
		elif margin > 0 and my_pos - opp_pos >= UPSET_GAP:
			candidates.append(_q("upset_win", "stats", "You're %s, %s are %s, and you beat them. Do you read much into it?" % [
					_ordinal(my_pos), opp, _ordinal(opp_pos)], round_no,
					"Not much. Too many of ours were off.", "Yes. The plan works against anyone.",
					"Yes. It shows what this group can do."))

	# A run of results, asked as it reaches a length worth a headline.
	var lost_run := int(ctx.get("losing_run", 0))
	var won_run := int(ctx.get("winning_run", 0))
	if margin < 0 and lost_run >= LOSING_RUN_AT and (lost_run - LOSING_RUN_AT) % 2 == 0:
		candidates.append(_q("losing_run", "muckraker", "That's %s losses in a row. Is the message still getting through?" %
				MatchNotes.count_word(lost_run), round_no,
				"Some aren't doing what's asked of them.", "The plan's right. We're not executing it.",
				"Yes. This group hasn't stopped working.",
				_named(named.get("heavy_loss", {}), "criticise_named", "%s has to lift, starting now.")))
	elif margin > 0 and won_run >= WINNING_RUN_AT and (won_run - WINNING_RUN_AT) % 2 == 0:
		candidates.append(_q("winning_run", "sycophant", "That's %s wins in a row. Can anyone stop this side?" %
				MatchNotes.count_word(won_run), round_no,
				"We've got away with some sloppy footy.", "We're winning because the plan works.",
				"The players deserve every bit of it.",
				_named(named.get("big_win", {}), "back_named", "%s has driven this run.")))

	# Lost with as many shots at goal: the kicking.
	var gl: Array = res.get("goals", [])
	var bh: Array = res.get("behinds", [])
	if margin < 0 and gl.size() >= 2 and bh.size() >= 2 and int(bh[side]) > int(gl[side]) \
			and int(gl[side]) + int(bh[side]) >= int(gl[1 - side]) + int(bh[1 - side]):
		candidates.append(_q("wayward", "stats", "You kicked %d.%d and lost by %d. Is goal kicking costing you games?" % [
				int(gl[side]), int(bh[side]), -margin], round_no,
				"Our forwards have to kick straighter.", "We're creating the shots. They'll come.",
				"They'll kick them next week. I back them."))

	candidates.append_array(_money_questions(ctx, asked, round_no))

	# Not every ordinary match earns a conference. A notable factual trigger is required.
	var last_any := -999
	for k in recent:
		var v = recent[k]
		if v is Dictionary and v.has("round") and int(v.get("year", -1)) == year:
			last_any = maxi(last_any, int(v["round"]))
	for q in candidates:
		var key := str(q["key"])
		var last = recent.get(key, -999)
		if key in YEARLY_KEYS and last is Dictionary and int(last.get("year", 0)) == year:
			continue
		# {"year", "round"}: rounds restart each season, so last year's ask is off cooldown.
		if last is Dictionary:
			last = int(last.get("round", -999)) if int(last.get("year", 0)) == int(ctx.get("year", 0)) else -999
		if typeof(last) != TYPE_INT and typeof(last) != TYPE_FLOAT:
			last = -999
		# A story of the day (a milestone, a run, an upset) is not asked the week
		# after a conference: fewer, weightier pressers.
		if key in STORY_KEYS and round_no - last_any < STORY_GAP:
			continue
		var wait := YOUNG_SIDE_COOLDOWN if key in ["young_side", "big_contract"] else COOLDOWN_ROUNDS
		if round_no - int(last) > wait:
			# A young side moves the odds of every answer (see chance()).
			q["young"] = young
			# The result, so a lift after a loss can be held under a win's.
			q["margin"] = margin
			return q
	return {}


## Which written version of a question comes up: they take turns by how often
## the question has been asked this career.
static func _turn(asked: Dictionary, key: String, versions: int) -> int:
	return int(asked.get(key, 0)) % maxi(1, versions)


## The biggest turn at a quarter break against the result: {"gap", "at"} when
## you won from TURN_GAP or more down, or lost from TURN_GAP or more up; else {}.
static func _turnaround(res: Dictionary, side: int, margin: int) -> Dictionary:
	var qs: Array = res.get("quarters", [])
	if margin == 0 or qs.size() < 4:
		return {}
	var run := 0
	var best := {}
	for i in range(BREAKS.size()):
		var q: Array = qs[i]
		run += int(q[side]) - int(q[1 - side])
		var gap := -run if margin > 0 else run
		if gap >= TURN_GAP and gap > int(best.get("gap", 0)):
			best = {"gap": gap, "at": BREAKS[i]}
	return best


## Which of the Stats Geek's close-game questions _close_question wrote.
static func _close_qid(res: Dictionary, side: int, margin: int, version := 0) -> String:
	if margin == 0:
		return "close_game.draw"
	var teams: Array = res.get("team", [])
	if teams.size() >= 2:
		for k in ["inside50", "clearances"]:
			var a := int((teams[side] as Dictionary).get(k, 0))
			var b := int((teams[1 - side] as Dictionary).get(k, 0))
			if margin < 0 and a - b >= STAT_GAP:
				return "close_game.won_%s_lost" % k
			if margin > 0 and b - a >= STAT_GAP:
				return "close_game.lost_%s_won" % k
	if (res.get("goals", []) as Array).size() >= 2 and (res.get("behinds", []) as Array).size() >= 2:
		var v := _shots_version(res, side, margin, version)
		return "close_game.shots" if v == 0 else "close_game.shots.%d" % v
	return "close_game.late"


## True when the losing side had as many scoring shots as the winner or more: the
## only time the "in front of goal" question is asked (director 2026-12-07, row
## 236, after it was asked of a 15.9 to 14.9 win: "when loser had the shots").
static func _loser_had_shots(res: Dictionary, side: int, margin: int) -> bool:
	var goals: Array = res.get("goals", [])
	var behinds: Array = res.get("behinds", [])
	if margin == 0 or goals.size() < 2 or behinds.size() < 2:
		return false
	var winner := side if margin > 0 else 1 - side
	return int(goals[1 - winner]) + int(behinds[1 - winner]) >= int(goals[winner]) + int(behinds[winner])


## The scoring-shots question's version for this match: `version`, except that the
## "in front of goal" one (1) gives way to the first when the loser lacked the shots.
static func _shots_version(res: Dictionary, side: int, margin: int, version: int) -> int:
	if version == 1 and not _loser_had_shots(res, side, margin):
		return 0
	return version


## A named answer's option, {} when nobody fits (no id).
static func _named(who: Dictionary, kind: String, label: String) -> Dictionary:
	var id := str(who.get("id", ""))
	if id == "":
		return {}
	var name := str(who.get("name", "He"))
	return {"id": id, "name": name, "kind": kind, "label": label % name}


## The Stats Geek's close-game question, from a number that was true of the
## match: a big gap in inside 50s or clearances against the result, or else the
## scoring shots (three versions of that one, taking turns by `version`). A win
## is asked as a win and a loss as a loss.
static func _close_question(res: Dictionary, side: int, margin: int, opp: String, version := 0) -> String:
	# A draw: nothing decided it.
	if margin == 0:
		return "Level at the final siren against %s. Was a draw a fair result?" % opp
	var teams: Array = res.get("team", [])
	if teams.size() >= 2:
		var mine: Dictionary = teams[side]
		var theirs: Dictionary = teams[1 - side]
		for k in [["inside50", "inside 50s"], ["clearances", "clearances"]]:
			var a := int(mine.get(k[0], 0))
			var b := int(theirs.get(k[0], 0))
			if margin < 0 and a - b >= STAT_GAP:
				return "You won the %s %d to %d and still lost by %d. What went wrong?" % [k[1], a, b, -margin]
			if margin > 0 and b - a >= STAT_GAP:
				return "%s won the %s %d to %d, and you still got there by %d. How?" % [opp, k[1], b, a, margin]
	var goals: Array = res.get("goals", [])
	var behinds: Array = res.get("behinds", [])
	if goals.size() >= 2 and behinds.size() >= 2:
		var won := margin > 0
		var v := _shots_version(res, side, margin, version)
		if v == 1:
			return "%d.%d to %d.%d against %s. Did you %s it in front of goal?" % [
					int(goals[side]), int(behinds[side]), int(goals[1 - side]), int(behinds[1 - side]), opp,
					"win" if won else "lose"]
		var pts := "%d point%s" % [absi(margin), "" if absi(margin) == 1 else "s"]
		if v == 2:
			if won:
				return "You beat %s by %s. Where did you win it?" % [opp, pts]
			return "%s beat you by %s. Where did the game turn?" % [opp, pts]
		var mine := int(goals[side]) + int(behinds[side])
		var theirs := int(goals[1 - side]) + int(behinds[1 - side])
		if won:
			return "Scoring shots were %d to %d and you beat %s by %s. What got you home?" % [mine, theirs, opp, pts]
		return "Scoring shots were %d to %d and %s beat you by %s. What decided it?" % [mine, theirs, opp, pts]
	if margin > 0:
		return "It came down to the last few minutes and you held off %s. What got you home?" % opp
	return "It came down to the last few minutes against %s. What decided it?" % opp


## Every answer is a roll based on logic (bible: "An answer is a dice roll
## based on logic"; director 2026-10-18, ch. 30 row 33: "Code follows the
## bible"). Each has two outcomes, and the gate shows both with their odds and
## sizes (bible §4), never which answer is better. Option order is the
## questions' order: criticise the players, talk the method, back them, and on
## some questions a fourth answer about one named player (director 2026-11-06).
const KINDS := ["criticise", "method", "back"]
## The fourth answers, about one named player.
const NAMED_KINDS := ["back_named", "criticise_named"]

## Caps. Every press move fades (FADE_ROUNDS). Sizes and stacking stay inside
## these; none is tied to what the match itself moved.
const LIST_CAP := 2
## The most a named player's morale move can reach either way (see the comment above LIST_CAP).
const NAMED_CAP := 3
## The board (director 2026-11-07): a press answer can move the board's view
## further than the match result moved it (a win moves it +2 or +3,
## ClubLife.after_match). This only stops stacked answers running away.
const BOARD_CAP := 3
## Morale after a loss (director 2026-11-07, replacing the 2026-11-06 "below
## the match result's own" cap): an answer can lift a player up to just below
## what a win would have given him. A player who played gets
## ClubLife.MATCH_MORALE_LOSS for a loss and MATCH_MORALE_WIN for a win, so the
## press lift after a loss stops one short of that gap (+2 today).
const LOSS_LIFT_CAP := 2   # ClubLife.MATCH_MORALE_WIN - MATCH_MORALE_LOSS - 1 (tests pin it)

## Calling a player out by name (director 2026-11-08): his morale goes up a
## point whichever way it lands; if he takes it personally, his opinion of you
## (Trust.opinion, out of 100) also falls this many points. Backing him by name
## later gives those points back (GameState.resolve_media_conference).
const CALLOUT_OPINION_DROP := 1

## Per answer: the chance of outcome "a" before the facts move it ("base"),
## which way the mood moves it ("pull": +1 a settled player or group takes it
## better, -1 a flat one needs it more), what youth does to it, and what the
## match result does to it. Each outcome moves board confidence ("board"),
## every listed player's morale ("morale") or one named player's ("his"), and
## may move his opinion of you ("opinion", in points out of 100);
## "odds" is its words at the gate, "after" what the coach reads once it has
## landed (%s is the named player). "won" replaces "odds" and "after" when the
## match was won, so no outcome reads as a loss after a win (effects()).
## "both" names what moves the same way whichever way it lands, by the sign of
## the shared board move.
const ANSWERS := {
	"criticise": {"base": 50, "pull": 1, "young": -15, "result": {},
		"both": {0: "board unchanged"},
		"a": {"board": 1, "morale": 1, "his": 0, "odds": "resolve tightens", "after": "The players' resolve tightened"},
		"b": {"board": 1, "morale": -2, "his": 0, "odds": "hung out to dry", "after": "The players felt hung out to dry"}},
	"method": {"base": 50, "pull": 0, "young": 0, "result": {"heavy_loss": -15, "big_win": 15},
		"both": {0: "morale unchanged"},
		"a": {"board": 1, "morale": 0, "his": 0, "odds": "the board buys it", "after": "The board bought it"},
		"b": {"board": -1, "morale": 0, "his": 0, "odds": "the board hears excuses", "after": "The board heard excuses",
			# After a win there is nothing to excuse (director 2026-11-12: "i won
			# the game, why would the board hear excuses?"). Same odds, same size.
			"won": {"odds": "the board isn't convinced", "after": "The board wasn't convinced"}}},
	"back": {"base": 60, "pull": -1, "young": 10, "result": {},
		"both": {0: "board unchanged"},
		"a": {"board": -1, "morale": 2, "his": 0, "odds": "the players lift", "after": "The players lifted"},
		"b": {"board": -1, "morale": -1, "his": 0, "odds": "it rings hollow", "after": "It rang hollow with the players"}},
	"back_named": {"base": 60, "pull": -1, "young": 0, "result": {},
		"both": {0: "nothing else moves"},
		"a": {"board": 0, "morale": 0, "his": 2, "odds": "%s grows another leg", "after": "%s grew another leg"},
		"b": {"board": 0, "morale": 0, "his": -1, "odds": "the spotlight weighs on him", "after": "The spotlight weighed on %s"}},
	"criticise_named": {"base": 45, "pull": 1, "young": -15, "result": {},
		"both": {0: "nothing else moves"},
		"a": {"board": 0, "morale": 0, "his": 1, "odds": "%s's resolve tightens", "after": "%s's resolve tightened"},
		"b": {"board": 0, "morale": 0, "his": 1, "opinion": -CALLOUT_OPINION_DROP, "odds": "he takes it personally", "after": "%s took it personally"}},
}

## The five journalists' personalities (director 2026-11-06: personality
## changes what an answer does, shown openly on the gate). "likes" and
## "dislikes" move your standing with him by one; "odds" moves outcome "a";
## "board_up" adds one to every board size (to the cap), "named_up" one to
## every named size (to the cap);
## "record" means the record check decides his standing and odds.
const PERSONA := {
	"muckraker": {"likes": ["criticise", "criticise_named"], "dislikes": ["back", "back_named"],
		"odds": {"criticise": -10, "criticise_named": -10}, "odds_note": "%s's headline",
		"board_up": true, "board_note": "The Siren gets read upstairs",
		"rule": "The Siren gets read upstairs: a board move that hangs on how it lands is a point bigger."},
	"sycophant": {"likes": ["back", "back_named"], "dislikes": ["criticise"],
		"odds": {"back": -5, "back_named": -5}, "odds_note": "Praise is expected"},
	"stats": {"likes": [], "dislikes": [], "odds": {}, "record": true,
		"rule": "The board reads Ladder Watch: when the record says otherwise, confidence drops a point more."},
	"bogan": {"likes": ["back"], "dislikes": ["method"], "odds": {},
		"named_up": true, "named_note": "The players listen to his show",
		"rule": "The players listen to his show: a named player's move is a point bigger."},
	"philosopher": {"likes": ["method"], "dislikes": ["criticise", "criticise_named"], "odds": {}},
}

## Standing with each journalist, -2..+2 (director 2026-11-06, Q1): each step
## moves outcome "a" of every answer to him by this much. Only your answers
## move it; it never fades with time (director 2026-11-17).
const STANDING_MIN := -2
## The highest standing with a journalist (see the comment above STANDING_MIN).
const STANDING_MAX := 2
## How far each step of standing moves an answer's odds, in percent (see the comment above STANDING_MIN).
const STANDING_ODDS := 5
## His opinion of you, one word per step (director 2026-11-07: "it should
## read opinion of you: neutral"; he chose the five words).
const STANDING_WORDS := {-2: "Hostile", -1: "Wary", 0: "Neutral", 1: "Warm", 2: "Firm fan"}
## "Gary's opinion of you is Wary: every answer is 5% less likely to land well."
const STANDING_EFFECT := "%s's opinion of you is %s: every answer is %d%% %s likely to land well."
## The question body never changes (5.50); standing only adds a lead-in.
const LEAD_INS := {
	"muckraker": ["You ducked me last time, so I'll try again.", "You've always fronted up, so here goes."],
	"sycophant": ["Let's try this one more time, coach.", "Coach, what a day for the club."],
	"stats": ["Your numbers didn't back you last time.", "Your numbers have stacked up so far."],
	"bogan": ["The outer's not happy with you, coach.", "The fans are right behind you, coach."],
	"philosopher": ["Last time you gave me the short version.", "You always give me the long answer."],
}

## The Stats Geek's record check (ruling 5.48, P-43): a claim the record
## contradicts costs you, one it supports lands harder. He checks every
## journalist's question (director 2026-12-06). Every threshold and size is in
## this file; record_check() reads it.
const RECORD_PATH := "res://data/press_record_check.json"
static var _record_data := {}
## The record check's verdict in a sentence.
const RECORD_CLAUSE := {"supported": "The record backs this.", "contradicted": "The record says otherwise.",
		"neutral": "The record doesn't settle it.", "early": "Too early for the record to say."}
## The same, as a reason on the gate: "Record backs it: 10% more likely".
const RECORD_REASON := {"supported": "Record backs it", "contradicted": "Record says otherwise"}
## The note added when the board reads the Stats Geek's outlet.
const RECORD_BOARD_NOTE := "the board reads Ladder Watch"
## His line under someone else's question: "Dev Mehta, Ladder Watch: \"...\""
const RECORD_QUOTE := "%s: \"%s\""
## The kids fact, by how many debuted (MatchNotes.count_word for three or more).
const KIDS_NONE := "No player 21 or under has debuted for you this year."
## One young debut this season (see the comment above KIDS_NONE).
const KIDS_ONE := "One player 21 or under has debuted for you this year."
## Two or more young debuts this season (see the comment above KIDS_NONE).
const KIDS_MANY := "%s players 21 or under have debuted for you this year."

## The group's (or the named player's) morale against the settled line moves
## the odds by half a point per point, at most this far either way.
const MORALE_WEIGHT := 0.5
## The most morale moves the odds either way (see the comment above MORALE_WEIGHT).
const MORALE_CAP := 10.0
## Odds are shown in steps of five, never a sure thing.
const ODDS_STEP := 5
## The lowest odds an outcome is shown at.
const ODDS_MIN := 20
## The highest odds an outcome is shown at.
const ODDS_MAX := 80
## How many rounds each point of a press move lasts (director 2026-11-07,
## "Fade every 2nd round"): a player's morale move fades a point every second
## round (+1 lasts 2 rounds, -2 lasts 4), whoever asked (director 2026-11-07:
## no journalist slows it); the board's fades a point a round.
const FADE_ROUNDS := 2
## Rounds each point of a board move lasts (see the comment above FADE_ROUNDS).
const BOARD_FADE_ROUNDS := 1

## The gate's templates: no digits here, every number comes from the tables.
## One answer's line (director 2026-11-07, "Trim odds lines"): "40% resolve
## tightens, morale +1% · 60% hung out to dry, morale -2% · Board +1% either
## way · Gary's headline: 10% less likely · Gary warms to you: +5% next time".
const ODDS_TEMPLATE := "%d%% %s, %s · %d%% %s, %s"
## What joins the parts of an answer's line.
const SEP := " · "
## A move that is the same for both outcomes.
const EITHER_WAY := "%s either way"
## The group's morale move on the gate.
const MORALE_SIZE := "morale %+d%%"
## A named player's morale move on the gate.
const HIS_SIZE := "his morale %+d%%"
## The board move on the gate.
const BOARD_SIZE := "board %+d%%"
## A named player's opinion move on the gate.
const OPINION_SIZE := "his opinion of you %+d"
## The board part when the answer does not move the board.
const NO_BOARD := "board unchanged"
## The list's morale move after the answer.
const AFTER_MORALE := "morale %+d%% across the list"
## A player's morale move after the answer, by name.
const AFTER_HIS := "%s's morale %+d%%"
## The named player's morale move after the answer.
const AFTER_HIS_NAMED := "his morale %+d%%"
## The board confidence move after the answer.
const AFTER_BOARD := "board confidence %+d%%"
## A named player's opinion of you after the answer, out of 100.
const AFTER_OPINION := "%s's opinion of you: %d → %d out of 100."
## One odds twist on the gate: "Heavy loss: 15% less likely".
const REASON := "%s: %d%% %s likely"
## Said once on the screen, not under every answer: how long the moves last.
const FADE_NOTE := "Morale moves wear off a point every second round, board moves a point a round."
## Your standing with him moves: what that does to his later questions.
const LIKES := "%s warms to you: +%d%% next time"
## What a cooler standing does to his later questions (see the comment above LIKES).
const DISLIKES := "%s cools on you: -%d%% next time"


## The answer an option is. A save from before the roll kept fixed effects on
## its pending options; those map by their place in the list.
static func kind_of(option: Dictionary, index: int) -> String:
	var k := str(option.get("kind", ""))
	if ANSWERS.has(k):
		return k
	return str(KINDS[clampi(index, 0, KINDS.size() - 1)])


## Whether the pending conference followed a loss. A save from before the
## margin was kept reads it from the question: only a loss asks these.
static func after_loss(mc: Dictionary) -> bool:
	if mc.has("margin"):
		return int(mc["margin"]) < 0
	return ["heavy_loss", "injury"].has(str(mc.get("key", "")))


## Questions only a win asks, for a save from before the margin was kept.
const WIN_KEYS := ["big_win", "final_win", "comeback", "upset_win", "winning_run"]


## Whether the pending conference followed a win (margin, or for an old save
## the question: only a win asks these).
static func after_win(mc: Dictionary) -> bool:
	if mc.has("margin"):
		return int(mc["margin"]) > 0
	return WIN_KEYS.has(str(mc.get("key", "")))


## Whether an answer is a fourth answer about one named player.
static func is_named(kind: String) -> bool:
	return NAMED_KINDS.has(kind)


## The chance (percent) that an answer lands its first way, from the facts:
## {"morale": the group's average, "young": young players in the side,
## "journalist": who asked, "key": what the question is about, "standing":
## your standing with him, "verdict": the record check (Stats Geek),
## "his_morale" and "his_age": the named player's, for a named answer}.
static func chance(kind: String, facts: Dictionary) -> int:
	var s: Dictionary = ANSWERS.get(kind, ANSWERS["method"])
	var c := int(s["base"])
	for part in chance_parts(kind, facts):
		c += int(part["pct"])
	c += clampi(int(facts.get("standing", 0)), STANDING_MIN, STANDING_MAX) * STANDING_ODDS
	return clampi(roundi(float(c) / ODDS_STEP) * ODDS_STEP, ODDS_MIN, ODDS_MAX)


## Every twist that moves one answer's odds apart from your standing (the
## byline states that once, for every answer), each in football words:
## [{"why", "pct"}], in whole steps of five so the gate's sum is exact.
## `facts` also takes "name": the named player's.
static func chance_parts(kind: String, facts: Dictionary) -> Array:
	var s: Dictionary = ANSWERS.get(kind, ANSWERS["method"])
	var out := []
	var named := is_named(kind)
	var name := str(facts.get("name", "He"))
	var mood_of := float(facts.get("his_morale", ClubLife.MORALE_BASE)) if named \
			else float(facts.get("morale", ClubLife.MORALE_BASE))
	var mood := mood_of - float(ClubLife.MORALE_BASE)
	var m := int(s["pull"]) * roundi(clampf(mood * MORALE_WEIGHT, -MORALE_CAP, MORALE_CAP) / ODDS_STEP) * ODDS_STEP
	if m != 0:
		var feel := "up and about" if mood > 0.0 else "flat"
		out.append({"pct": m, "why": ("%s is %s" % [name, feel]) if named else ("The group is %s" % feel)})
	if named:
		if is_young(float(facts.get("his_age", 30.0))) and int(s["young"]) != 0:
			out.append({"pct": int(s["young"]), "why": "%s is young" % name})
	elif int(facts.get("young", 0)) >= YOUNG_SIDE and int(s["young"]) != 0:
		out.append({"pct": int(s["young"]), "why": "Young side"})
	var j: Dictionary = PERSONA.get(str(facts.get("journalist", "")), {})
	var jo := int((j.get("odds", {}) as Dictionary).get(kind, 0))
	if jo != 0:
		var note := str(j.get("odds_note", ""))
		if note.contains("%s"):
			note = note % first_name(str(facts.get("journalist", "")))
		out.append({"pct": jo, "why": note})
	var key := str(facts.get("key", ""))
	var r := int((s["result"] as Dictionary).get(key, 0))
	if r != 0:
		out.append({"pct": r, "why": "Heavy loss" if key == "heavy_loss" else "Big win"})
	var verdict := str(facts.get("verdict", ""))
	if RECORD_REASON.has(verdict):
		out.append({"pct": record_odds() if verdict == "supported" else -record_odds(), "why": str(RECORD_REASON[verdict])})
	return out


## "Heavy loss: 15% less likely" (to land well).
static func reason_line(part: Dictionary) -> String:
	var pct := int(part["pct"])
	return REASON % [str(part["why"]), absi(pct), "more" if pct > 0 else "less"]


## What an answer does once the journalist's personality and the record check
## have had their say: {"a": {board, morale, his, odds, after}, "b": ..., "both",
## "notes": the twists that changed it, in words}. `ctx`: {"journalist",
## "verdict", "name": the named player, "lost": the match was a loss, "won":
## it was a win (an outcome's "won" words),
## "restore": opinion points backing him gives back from an earlier call-out}.
## Every size stays inside its cap (LOSS_LIFT_CAP for a lift after a loss). A
## named answer lists every size on both outcomes ("full").
static func effects(kind: String, ctx: Dictionary = {}) -> Dictionary:
	var s: Dictionary = ANSWERS.get(kind, ANSWERS["method"])
	var j: Dictionary = PERSONA.get(str(ctx.get("journalist", "")), {})
	var verdict := str(ctx.get("verdict", ""))
	var name := str(ctx.get("name", "him"))
	var out := {"notes": [], "full": is_named(kind)}
	for w in ["a", "b"]:
		var o: Dictionary = (s[w] as Dictionary).duplicate()
		# A win's words for an outcome that would read as a loss (sizes unchanged).
		var won: Dictionary = o.get("won", {})
		o.erase("won")
		if bool(ctx.get("won", false)) and not won.is_empty():
			o["odds"] = str(won["odds"])
			o["after"] = str(won["after"])
		o["opinion"] = int(o.get("opinion", 0))
		# Backing him by name gives back what calling him out cost, either way it lands.
		if kind == "back_named":
			o["opinion"] += maxi(0, int(ctx.get("restore", 0)))
		# His paper amplifies the board's read of the answer, never a move it
		# makes whichever way it lands (no free, sure-thing lever).
		if bool(j.get("board_up", false)) and int(o["board"]) != 0 \
				and int((s["a"] as Dictionary)["board"]) != int((s["b"] as Dictionary)["board"]):
			o["board"] = clampi(int(o["board"]) + signi(int(o["board"])), -BOARD_CAP, BOARD_CAP)
		if bool(j.get("named_up", false)) and int(o["his"]) != 0:
			o["his"] = clampi(int(o["his"]) + signi(int(o["his"])), -NAMED_CAP, NAMED_CAP)
		if verdict == "supported" and w == "a":
			# The lead size of "a" lands harder, within its cap.
			var bonus := int(record_check().get("lead_bonus", 1))
			if kind == "method":
				o["board"] = clampi(int(o["board"]) + bonus, -BOARD_CAP, BOARD_CAP)
			elif int(o["morale"]) > 0:
				o["morale"] = clampi(int(o["morale"]) + bonus, -LIST_CAP, LIST_CAP)
		elif verdict == "contradicted":
			o["board"] = clampi(int(o["board"]) - int(record_check().get("board_cost", 1)), -BOARD_CAP, BOARD_CAP)
		if bool(ctx.get("lost", false)):
			# After a loss, a lift stops just below what a win gave.
			o["morale"] = mini(int(o["morale"]), LOSS_LIFT_CAP)
			o["his"] = mini(int(o["his"]), LOSS_LIFT_CAP)
		if is_named(kind):
			# Named once per line: the second outcome says "he".
			if str(o["odds"]).contains("%s"):
				o["odds"] = str(o["odds"]) % name
			o["after"] = str(o["after"]) % name
		out[w] = o
	var a: Dictionary = out["a"]
	var b: Dictionary = out["b"]
	# What moves the same whichever way it lands, with its size, or what
	# does not move at all ("Board unchanged").
	var same := "" if bool(out["full"]) else _shared_size(a, b)
	out["both"] = EITHER_WAY % _cap_first(same) if same != "" else _cap_first(str((s["both"] as Dictionary).get(0, "")))
	var notes: Array = out["notes"]
	if bool(j.get("board_up", false)) and int((s["a"] as Dictionary)["board"]) != int((s["b"] as Dictionary)["board"]):
		notes.append(str(j["board_note"]))
	if bool(j.get("named_up", false)) and is_named(kind):
		notes.append(str(j["named_note"]))
	if verdict == "contradicted":
		notes.append(_cap_first(RECORD_BOARD_NOTE))
	return out


## How your standing with the journalist who asked moves when you give this
## answer: +1, 0 or -1. The Stats Geek goes by the record check instead.
static func standing_move(journalist: String, kind: String, verdict := "") -> int:
	var j: Dictionary = PERSONA.get(journalist, {})
	if bool(j.get("record", false)):
		return 1 if verdict == "supported" else (-1 if verdict == "contradicted" else 0)
	if (j.get("likes", []) as Array).has(kind):
		return 1
	if (j.get("dislikes", []) as Array).has(kind):
		return -1
	return 0


## Standing after one more move, inside -2..+2.
static func standing_after(v: int, move: int) -> int:
	return clampi(v + move, STANDING_MIN, STANDING_MAX)


## His opinion of you in one word: "Warm".
static func standing_word(v: int) -> String:
	return str(STANDING_WORDS.get(clampi(v, STANDING_MIN, STANDING_MAX), ""))


## "Gary's opinion of you is Warm: every answer is 5% more likely to land
## well."; "" when Neutral.
static func standing_effect(journalist: String, v: int) -> String:
	if v == 0:
		return ""
	return STANDING_EFFECT % [first_name(journalist), standing_word(v), absi(v) * STANDING_ODDS,
			"more" if v > 0 else "less"]


## The lead-in for a question at this standing, "" when even.
static func lead_in(journalist: String, v: int) -> String:
	var pair: Array = LEAD_INS.get(journalist, ["", ""])
	if v <= -1:
		return str(pair[0])
	if v >= 1:
		return str(pair[1])
	return ""


## A journalist's first name.
static func first_name(journalist: String) -> String:
	return str(JOURNALISTS.get(journalist, {}).get("name", "")).get_slice(" ", 0)


## Whether a journalist is a woman.
static func is_woman(journalist: String) -> bool:
	return bool(JOURNALISTS.get(journalist, {}).get("her", false))


## How many rounds a player's press lift of this size takes to fade (fade_lift
## counts its rounds from the presser, so this is exact).
static func fade_rounds(size: int) -> int:
	return absi(size) * FADE_ROUNDS


## How many rounds the board's press move of this size takes to fade.
static func board_fade_rounds(size: int) -> int:
	return absi(size) * BOARD_FADE_ROUNDS


## The record check's file, read once; empty when unreadable.
static func record_check() -> Dictionary:
	if _record_data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(RECORD_PATH))
		_record_data = parsed if parsed is Dictionary else {}
	return _record_data


## Under this many games the record is too early to say.
static func record_min_games() -> int:
	return int(record_check().get("min_games", 4))


## How far the record check moves the odds, in percent.
static func record_odds() -> int:
	return int(record_check().get("odds", 10))


## Whether answer `kind` to question `key` claims we back our young players
## (the file's "kids" list). A named answer counts only when the player it
## names is 21 or younger (`named_young`).
static func is_kids_claim(key: String, kind: String, named_young := false) -> bool:
	var qs: Dictionary = (record_check().get("kids", {}) as Dictionary).get("questions", {})
	if not (qs.get(key, []) as Array).has(kind):
		return false
	return named_young if is_named(kind) else true


## The record the Stats Geek reads: {"w", "l", "d", "pct", "pos", "form" (-1..1),
## "last" ("WWLWW"), "streak" (losses in a row), "young_debuts" (players 21 or
## under who debuted for us this season)}. `kids`: the answer is a kids claim
## (is_kids_claim), read against the young debuts instead of wins and losses.
static func record_verdict(kind: String, rec: Dictionary, kids := false) -> String:
	var w := int(rec.get("w", 0))
	var l := int(rec.get("l", 0))
	var games := w + l + int(rec.get("d", 0))
	if games < record_min_games():
		return "early"
	var pct := float(rec.get("pct", 100.0))
	var form := float(rec.get("form", 0.0))
	var data := record_check()
	if kids:
		var k: Dictionary = data.get("kids", {})
		return "supported" if int(rec.get("young_debuts", 0)) >= int(k.get("supported_debuts_at_least", 1)) \
				else "contradicted"
	match kind:
		"method":
			var m: Dictionary = data.get("method", {})
			if pct < float(m.get("contradicted_pct_below", 95.0)) or form <= float(m.get("contradicted_form_at_most", -0.25)):
				return "contradicted"
			if pct >= float(m.get("supported_pct_at_least", 110.0)) and form >= float(m.get("supported_form_at_least", 0.25)):
				return "supported"
		"back", "back_named":
			var b: Dictionary = data.get("back", {})
			if l >= w + int(b.get("contradicted_losses_over_wins", 2)):
				return "contradicted"
			if w >= l + int(b.get("supported_wins_over_losses", 2)):
				return "supported"
		"criticise", "criticise_named":
			var c: Dictionary = data.get("criticise", {})
			if form >= float(c.get("contradicted_form_at_least", 0.6)):
				return "contradicted"
			if int(rec.get("streak", 0)) >= int(c.get("supported_losing_streak", 2)) \
					or form <= float(c.get("supported_form_at_most", -0.25)):
				return "supported"
	return "neutral"


## "No player 21 or under has debuted for you this year."
static func kids_line(debuts: int) -> String:
	if debuts <= 0:
		return KIDS_NONE
	if debuts == 1:
		return KIDS_ONE
	return KIDS_MANY % MatchNotes.count_word(debuts).capitalize()


## "Our record: 7-3, 4th, 118%, form WWLWW."
static func record_line(rec: Dictionary) -> String:
	var w := int(rec.get("w", 0))
	var l := int(rec.get("l", 0))
	var d := int(rec.get("d", 0))
	var wl := "%d-%d" % [w, l] if d == 0 else "%d-%d-%d" % [w, l, d]
	var bits: PackedStringArray = [wl]
	if int(rec.get("pos", 0)) > 0:
		bits.append(_ordinal(int(rec["pos"])))
	bits.append("%d%%" % roundi(float(rec.get("pct", 0.0))))
	var last := str(rec.get("last", ""))
	if last != "":
		bits.append("form " + last)
	return "Our record: %s." % ", ".join(bits)


## What an answer can do, under its button: both outcomes with their odds and
## sizes, what moves the same either way (bible §4), each twist in the odds,
## and how your standing with him moves. How long the moves last and why his
## personality changes a size are said once on the screen (rules_line), not
## under every answer. `fx` is effects() (the base answer when empty); `ctx`
## {"journalist", "verdict", "name", "standing", "facts"}.
static func odds_line(kind: String, chance_a: int, fx: Dictionary = {}, ctx: Dictionary = {}) -> String:
	var o := odds_parts(kind, chance_a, fx, ctx)
	var parts: PackedStringArray = [_outcome(chance_a, str(o["a"]), ""), _outcome(100 - chance_a, str(o["b"]), "")]
	parts.append_array(o["rest"])
	return SEP.join(parts)


## odds_line in its pieces, for the split bar under an answer (row 167, director
## 2026-11-12: "odds as split bars"): {"chance": A's odds, "a" and "b": each
## outcome's words and sizes without its odds ("resolve tightens, morale +1%"),
## "rest": what moves either way, the twists and his warming or cooling}.
static func odds_parts(kind: String, chance_a: int, fx: Dictionary = {}, ctx: Dictionary = {}) -> Dictionary:
	if fx.is_empty():
		fx = effects(kind, ctx)
	var a: Dictionary = fx["a"]
	var b: Dictionary = fx["b"]
	var full := bool(fx.get("full", false))
	var sa := _sizes(a, b, full)
	var sb := _sizes(b, a, full)
	var parts: PackedStringArray = []
	if str(fx["both"]) != "":
		parts.append(str(fx["both"]))
	var journalist := str(ctx.get("journalist", ""))
	var verdict := str(ctx.get("verdict", ""))
	# Every twist in the odds, named (director 2026-11-06: shown openly).
	var facts: Dictionary = ctx.get("facts", {})
	if not facts.is_empty():
		for part in chance_parts(kind, facts):
			parts.append(reason_line(part))
	elif RECORD_REASON.has(verdict):
		parts.append(reason_line({"pct": record_odds() if verdict == "supported" else -record_odds(),
				"why": RECORD_REASON[verdict]}))
	var now := int(ctx.get("standing", 0))
	var move := standing_after(now, standing_move(journalist, kind, verdict)) - now if journalist != "" else 0
	if move > 0:
		parts.append(LIKES % [first_name(journalist), STANDING_ODDS])
	elif move < 0:
		parts.append(DISLIKES % [first_name(journalist), STANDING_ODDS])
	return {"chance": chance_a, "rest": parts,
			"a": str(a["odds"]) if sa == "" else "%s, %s" % [a["odds"], sa],
			"b": str(b["odds"]) if sb == "" else "%s, %s" % [b["odds"], sb]}


## Said once on the gate, above the answers: how long a press move lasts, and
## what this journalist's personality does to the sizes.
static func rules_line(journalist: String) -> String:
	var rule := str((PERSONA.get(journalist, {}) as Dictionary).get("rule", ""))
	return FADE_NOTE if rule == "" else "%s %s" % [rule, FADE_NOTE]


## How it landed, for the sheet after the tap and the news.
static func after_line(kind: String, landed: String, fx: Dictionary = {}, name := "") -> String:
	if fx.is_empty():
		fx = effects(kind, {"name": name})
	var o: Dictionary = fx.get(landed, fx["b"])
	var bits: PackedStringArray = []
	if int(o["morale"]) != 0:
		bits.append(AFTER_MORALE % int(o["morale"]))
	if int(o["his"]) != 0:
		# The line already names him ("The spotlight weighed on Josh Treacy"):
		# say "his morale", not his name a third time (bug bash 4).
		if name != "" and str(o["after"]).contains(name):
			bits.append(AFTER_HIS_NAMED % int(o["his"]))
		else:
			bits.append(AFTER_HIS % [name if name != "" else "the player", int(o["his"])])
	if int(o["board"]) != 0:
		bits.append(AFTER_BOARD % int(o["board"]))
	var tail := ", ".join(bits)
	return "%s: %s." % [str(o["after"]), tail] if tail != "" else str(o["after"]) + "."


## Questions about one player: their answers may say "him" without his name.
const ABOUT_ONE := ["star", "milestone", "debut", "injury"]
static var _bare_him: RegEx


## How the news quotes an answer: "Post-match", or "Post-match, on Isaiah
## Dudley" when the answer says him/his/he about the player the question named
## (bug bash 4: "Credit to him" stood bare in the news).
static func news_lead(mc: Dictionary, label: String) -> String:
	if not ABOUT_ONE.has(str(mc.get("key", ""))):
		return "Post-match"
	if _bare_him == null:
		_bare_him = RegEx.new()
		_bare_him.compile("(?i)\\b(him|his|he)\\b")
	if _bare_him.search(label) == null:
		return "Post-match"
	for o in mc.get("options", []):
		if o is Dictionary and str(o.get("player", "")) != "" and not (str(o.get("name", "")) in ["", "him", "He"]):
			return "Post-match, on %s" % str(o["name"])
	return "Post-match"


## "Jack Smith's opinion of you: 50 → 49 out of 100." from GameState's {"name",
## "from", "to"}; "" when it did not move.
static func opinion_after(moved: Dictionary) -> String:
	if moved.is_empty() or int(moved.get("from", 0)) == int(moved.get("to", 0)):
		return ""
	return AFTER_OPINION % [str(moved.get("name", "")), int(moved["from"]), int(moved["to"])]


## The board's reason gains one sentence when an answer moved it (director
## 2026-11-06: add to the match reason, never overwrite it). "" for no move.
static func board_sentence(journalist: String, board: int) -> String:
	if board == 0:
		return ""
	var who := str(JOURNALISTS.get(journalist, {}).get("name", "the press"))
	return ("The board liked what you told %s: confidence %+d%%." if board > 0
			else "The board didn't like what you told %s: confidence %+d%%.") % [who, board]


## Moves one player's press lift by `delta` within `cap`, through his morale:
## stacking can never pass the cap, and only what really moved his morale is
## kept to fade. `up` (>= 0) caps a lift lower than `cap`: LOSS_LIFT_CAP after
## a loss. Returns the change applied.
static func apply_lift(p: Dictionary, delta: int, cap: int, up := -1) -> int:
	if delta == 0:
		return 0
	var old := int(p.get("press_lift", 0))
	var lo := mini(-cap, old)
	var hi := maxi(mini(cap, up) if up >= 0 else cap, old)
	var want := clampi(clampi(old + delta, lo, hi), -NAMED_CAP, NAMED_CAP)
	var before := ClubLife.morale(p)
	ClubLife.add_morale(p, want - old)
	var moved := ClubLife.morale(p) - before
	var now := old + moved
	p.erase("press_wait")
	if now == 0:
		p.erase("press_lift")
	else:
		p["press_lift"] = now
	return moved


## One round's fade of a player's press lift: a point back toward where he was
## every FADE_ROUNDS rounds, counted from when it was set. True when it moved.
static func fade_lift(p: Dictionary, _round_no: int) -> bool:
	p.erase("press_slow")  # an old save's Philosopher flag: every lift now fades at the one pace
	var lift := int(p.get("press_lift", 0))
	if lift == 0:
		return false
	# "press_wait" counts the rounds since the last step (an old save's true reads as 1).
	var waited := int(p.get("press_wait", 0)) + 1
	if waited < FADE_ROUNDS:
		p["press_wait"] = waited
		return false
	p.erase("press_wait")
	ClubLife.add_morale(p, -signi(lift))
	lift -= signi(lift)
	if lift == 0:
		p.erase("press_lift")
		p.erase("press_wait")
	else:
		p["press_lift"] = lift
	return true


## The press stream's draw for one answer, 1..100: seeded from the career's
## seed, the season, the round, the question and the answer (as the story
## stream's risk_hit), so the same career gives the same answer the same way
## however often it is reloaded. Never the clock.
static func roll(seed: int, year: int, round_no: int, key: String, option: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("press|%d|%d|%d|%s|%d" % [seed, year, round_no, key, option])
	return rng.randi_range(1, 100)


## The sizes that differ between the two outcomes, for one outcome.
## One outcome on the gate: "45% Jack's resolve tightens, his morale +1%".
static func _outcome(pct: int, odds: String, sizes: String) -> String:
	return "%d%% %s" % [pct, odds] if sizes == "" else "%d%% %s, %s" % [pct, odds, sizes]


## An outcome's sizes: what differs from the other outcome, or with `full`
## every move it makes (a named answer, director 2026-11-08).
static func _sizes(o: Dictionary, other: Dictionary, full := false) -> String:
	var bits: PackedStringArray = []
	if int(o["morale"]) != int(other["morale"]) or (full and int(o["morale"]) != 0):
		bits.append(MORALE_SIZE % int(o["morale"]))
	if int(o["his"]) != int(other["his"]) or (full and int(o["his"]) != 0):
		bits.append(HIS_SIZE % int(o["his"]))
	# His opinion of you only where it moves: no "+0" beside the outcome that leaves it.
	if int(o.get("opinion", 0)) != 0 and (full or int(o.get("opinion", 0)) != int(other.get("opinion", 0))):
		bits.append(OPINION_SIZE % int(o.get("opinion", 0)))
	if int(o["board"]) != int(other["board"]) or (full and int(o["board"]) != 0):
		bits.append(BOARD_SIZE % int(o["board"]) if int(o["board"]) != 0 else NO_BOARD)
	return ", ".join(bits)


## The size both outcomes share (the same move either way), or "".
static func _shared_size(a: Dictionary, b: Dictionary) -> String:
	var bits: PackedStringArray = []
	if int(a["morale"]) == int(b["morale"]) and int(a["morale"]) != 0:
		bits.append(MORALE_SIZE % int(a["morale"]))
	if int(a["his"]) == int(b["his"]) and int(a["his"]) != 0:
		bits.append(HIS_SIZE % int(a["his"]))
	if int(a.get("opinion", 0)) == int(b.get("opinion", 0)) and int(a.get("opinion", 0)) != 0:
		bits.append(OPINION_SIZE % int(a["opinion"]))
	if int(a["board"]) == int(b["board"]) and int(a["board"]) != 0:
		bits.append(BOARD_SIZE % int(a["board"]))
	return ", ".join(bits)


## `s` with its first letter in capitals; "" stays "".
static func _cap_first(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s


## "A" or "An" before a number said aloud: "An 80-point win", "A 52-point win".
static func _a_an(n: int) -> String:
	return "An" if str(n).begins_with("8") or n == 11 or n == 18 else "A"


## A number with its ordinal ending: 1st, 2nd, 3rd, 11th, 21st.
static func _ordinal(n: int) -> String:
	var suffix := "th"
	if n % 100 < 11 or n % 100 > 13:
		match n % 10:
			1: suffix = "st"
			2: suffix = "nd"
			3: suffix = "rd"
	return "%d%s" % [n, suffix]


## The club's money in the news (director 2026-12-13: "A big contract, Over the salary cap,
## AFL help"), behind every question about the match itself.
static func _money_questions(ctx: Dictionary, asked: Dictionary, round_no: int) -> Array:
	var out := []
	var fine := str(ctx.get("breach", ""))
	if fine != "":
		out.append(_q("over_cap", "muckraker", "The AFL caught you over the salary cap and took %s off this year's cap. Was it worth it?" % fine,
				round_no, "Only if these players win us games.", "We backed our plan and paid for it.",
				"These players were worth every dollar."))
	var help: Dictionary = ctx.get("afl_help", {})
	if not help.is_empty() and bool(help["mine"]):
		out.append(_q("afl_help", "muckraker", "The AFL gave you an extra pick after three years under five wins. Do you need its help to win?",
				round_no, "We do if the players keep losing.", "It's one pick. Our plan does the rest.",
				"No. This group can win without it."))
	elif not help.is_empty():
		out.append(_q("afl_help", "bogan", "%s got an extra pick for three years under five wins. Is that fair on your mob?" % str(help["name"]),
				round_no, "Our players get no favours. They have to earn it.", "Same rule for every club. We plan around it.",
				"My players don't need a leg-up.", {}, 1))
	var deal: Dictionary = ctx.get("contract", {})
	if not deal.is_empty():
		var great := bool(deal["great"])
		var v := _turn(asked, "big_contract", 2)
		var who := [str(deal["name"]), str(deal["wage"])]
		if great:
			out.append(_q("big_contract", "sycophant", ("%s is on %s this year and was your best today. Is that what you pay for?" if v == 0
					else "%s earns %s and led the way today. Is he a bargain?") % who, round_no,
					"For that money we need it every week.", "Yes. We built the plan around him.",
					"He's worth it. The group knows it.", {}, v))
		else:
			out.append(_q("big_contract", "muckraker", ("%s is on %s this year. Was that good enough today?" if v == 0
					else "%s earns %s and you barely saw him today. Are you getting your money's worth?") % who, round_no,
					"No. He has to give us more.", "We didn't get him into the game. We'll fix that.",
					"One quiet day. I'd sign him again.", {}, v + 2))
	return out


## Builds one question: its key, the written version's id, round, words and journalist, and the three answers (criticise, method, back) plus a fourth about a named player when one is given.
static func _q(key: String, journalist: String, question: String, round_no: int, accountable: String,
		tactical: String, protective: String, named: Dictionary = {}, version := 0) -> Dictionary:
	var opts := [
		{"label": accountable, "kind": "criticise"},
		{"label": tactical, "kind": "method"},
		{"label": protective, "kind": "back"},
	]
	# The fourth answer, about one named player (director 2026-11-06, Q3).
	if not named.is_empty() and str(named.get("id", "")) != "":
		opts.append({"label": str(named["label"]), "kind": str(named["kind"]), "player": str(named["id"]),
				"name": str(named.get("name", "him"))})
	# "qid": which written question this is, before names and numbers fill it.
	return {"key": key, "qid": "%s.%d" % [key, version], "round": round_no, "question": question,
		"journalist": journalist, "by": byline(journalist), "options": opts}
