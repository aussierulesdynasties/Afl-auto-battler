class_name PlayerBooks
extends RefCounted
## Retired players write books about the coach they had (director 2027-01-01, "Build it with real
## players too", on the draft put to him that day; the numbers are the agent's).
##
## Who: a man who played GAMES games, or won a flag, under one senior coach. One who fell out with him writes
## after SORE_GAMES: a man his coach keeps leaving out seldom gets to a hundred. His book comes out FIRST to
## LAST years after he finishes, in the pre-season. It is kind, bitter or funny by what he thought of that
## coach the day he left him, and it says only what this save kept:
##   Departures  what he thought of the coach ("view"), his biggest marks and their flags, how he left
##   kept        finals he was left out of while fit, and what you did on an event card that moved him
##               most: both noted when they happen, because the marks themselves fade
##   the rest    his games and goals, the pick he was taken with, his injuries, his clubs
##
## An invented player is quoted. A real one never is, and his book has no title: the news says what the
## book covers and nothing else (DIRECTOR_BIBLE rule 37: no invented quotes, private lives or scandals for
## real players), and his family is left out of it.
##
## What it does: his close mates, and the kids he mentored, who still play for that coach think a bit more
## or a bit less of him (Opinion marks mate_praised and mate_wronged). After a bitter book about you there
## is a card: say sorry, say you would do it again, or say nothing. With none of his mates at your club the
## whole group judges what you say (Respect).
##
## Every coach by the same rules, at most one book about him every REST seasons. A rival answers his too.
## The news carries yours, and the biggest of the others.
##
## State, gs.player_books, saved with the career, all plain values:
##   kept   {player id: {"finals": [[year, final, coach, won]], "deeds": [[trust, reason, year, when]]}}
##   shelf  {player id: book} still to come (see leave)
##   last   {coach: [year of the last book about him, its tone]}
##   used   titles, last lines and flags ("coach|year") already read in this career, oldest first
##   card   the bitter book about you waiting for its card
## A save without it starts empty: a man who retired before then writes nothing.

const YOU := "you"
const NEWS_KIND := "player_book"
const TID := "player_book"
## Games under one coach that make a book.
const GAMES := 100
const SORE_GAMES := 50
## Years after he finishes: the first his book can come out, and the last.
const FIRST := 2
const LAST := 5
## Seasons from one book about a coach to the next.
const REST := 3
## His opinion of the coach out of 100: a kind book from here up, a bitter one from here down.
const KIND := 60
const BITTER := 40
## Trust an event card moves him by to be worth keeping, and how many of each are kept.
const DEED := 8
const KEEP := 3
## Games in a season that make him a regular, who remembers a final he was left out of.
const REGULAR := 10
## What being left out of a final weighs in a book, beside a mark's own trust.
const FINAL_WEIGHT := 30
const GONE_WEIGHT := 8
## What a book in the man's own words is worth over one the papers can only describe.
const OWN_WORDS := 20.0
## A pick this late is worth telling.
const LATE := 30
## Goals in a career that are few enough to joke about, injuries of one kind and clubs that are many.
const FEW_GOALS := 6
const HURT := 4
const CLUBS := 3
## What you say after a bitter book: his mates' opinion of you (out of 100) and your Authority, or your Respect.
const SORRY_MATES := 6
const AGAIN_MATES := -4
const SORRY_AUTHORITY := -2
const AGAIN_AUTHORITY := 2
const GROUP_RESPECT := 2
## Who asks you about a bitter book (MediaConference.JOURNALISTS).
const ASKS := "muckraker"
## Injuries a sentence can name as "his <kind>".
const BODY := ["hamstring", "ankle", "knee", "shoulder", "calf", "groin", "quad", "hip", "foot", "back", "hand"]

## What the coach did, as the player writes it. {y} is the year.
const WROTE := {
	"You left him out of a second final": "In {y} my coach left me out of a final for the second time.",
	"You dropped him after the papers pushed": "In {y} the papers wanted me dropped, and my coach dropped me.",
	"You dropped him in his last season": "In {y}, my last season, my coach dropped me.",
	"You ruled him out of a final against his word": "I said I was fit for a final in {y}, and my coach ruled me out of it.",
	"You didn't risk him in the Grand Final": "I was carrying an injury in {y}, and my coach left me out of the Grand Final.",
	"You passed him over for the captaincy": "In {y} my coach picked someone else as captain.",
	"You took the armband off him": "In {y} my coach took the captaincy off me.",
	"You took the armband you'd promised him": "My coach promised me I would stay captain, then took the captaincy off me in {y}.",
	"You called him out in the press": "In {y} I found out what my coach thought of me by reading the paper.",
	"You agreed with the papers about him": "In {y} the papers had a go at me, and my coach agreed with them.",
	"You broke your word on his run of games": "In {y} my coach promised me a run of games, then left me out of the side.",
	"You promised him a game and left him out": "In {y} my coach promised me a game, then left me out of the side.",
	"You promised him games in his new position and left him out": "In {y} my coach promised me games in a new position, then left me out of the side.",
	"You told him he was still valued, and it wasn't true": "In {y} my coach told me I was still wanted, then hardly picked me.",
	"You told him he isn't ready for a senior game": "In {y} my coach told me I wasn't ready for a senior game.",
	"You held him when he asked to go": "In {y} I asked to leave, and my coach wouldn't trade me.",
	"You took his coach's side against him": "In {y} I had an argument with my line coach, and my coach took the line coach's side.",
	"You brushed off a promise you'd broken": "My coach broke a promise to me, and brushed me off when I brought it up in {y}.",
	"You told him you'd make the same call on the captaincy again": "In {y} I asked about the captaincy, and my coach told me the decision had been right.",
	"You sent him back to the twos": "In {y} my coach sent me back to play in the twos.",
	"You asked him to play the week his first child was born": "My first child was born in {y}, and my coach asked me to play that week.",
	"You asked him to play while his dad was in hospital": "My dad was in hospital in {y}, and my coach asked me to play.",
	"You kept him in when the papers wanted him out": "In {y} the papers wanted me dropped, and my coach kept picking me.",
	"You gave him his chance": "In {y} my coach gave me my chance.",
	"You gave him his chance to play in the Grand Final": "In {y} my coach gave me the chance to play in a Grand Final.",
	"You gave him the final he'd missed": "My coach left me out of a final once, and made up for it by picking me for one in {y}.",
	"You made good on a promise you'd broken": "My coach broke a promise to me, then made up for it in {y}.",
	"You backed him over his coach": "In {y} I had an argument with my line coach, and my coach backed me.",
	"You went to him when he wanted out": "In {y} I wanted to leave the club, and my coach came and talked to me about it.",
	"You told him you got the captaincy wrong": "In {y} my coach told me the decision about the captaincy had been wrong.",
	"You told the papers you'd pick him again": "In {y} my coach told the papers that drafting me was the right call.",
	"You backed him for speaking up in the review": "In {y} I spoke up in a team review, and my coach backed me.",
	"You gave him the last word before a final": "In {y} my coach let me give the last speech before a final.",
	"You held his debut back so his family could be there": "My coach moved my first game so my family could be there to see it.",
	"You put him on a plane when his dad was in hospital": "My dad was in hospital in {y}, and my coach put me on the next plane home.",
	"You told him to be there for the birth": "My child was born in {y}, and my coach told me to miss the game and be there.",
	"You let him be best man at his brother's wedding": "My brother got married in {y}, and my coach gave me the weekend off to be best man.",
	"You let him go home when he was homesick": "In {y} I was homesick, and my coach let me go home.",
}
## The reasons Sons.retell has no clear words for, as the news tells them of {who}.
const TOLD := {
	"You brushed off a promise you'd broken": "you broke a promise to {who} and wouldn't talk about it",
	"You made good on a promise you'd broken": "you broke a promise to {who}, then made up for it",
	"You kept him in when the papers wanted him out": "you kept picking {who} after the papers said he had to go",
	"You ruled him out of a final against his word": "you ruled {who} out of a final, even though he said he was fit",
	"You told him he isn't ready for a senior game": "you told {who} he wasn't ready for a senior game",
	"You held him when he asked to go": "{who} asked to leave and you wouldn't trade him",
	"You went to him when he wanted out": "{who} wanted to leave and you talked to him about it",
	"You backed him for speaking up in the review": "you backed {who} for speaking up in a team review",
	"You gave him the last word before a final": "you let {who} give the last speech before a final",
	"You put him on a plane when his dad was in hospital": "you put {who} on a plane to see his dad in hospital",
	"You told him to be there for the birth": "you told {who} to miss a game and be there for the birth of his child",
	"You let him go home when he was homesick": "you let {who} go home because he was homesick",
	"You backed him over his coach": "you backed {who} in an argument with his line coach",
	"You took his coach's side against him": "you backed the line coach in an argument with {who}",
}
## The ones about his family: never told of a real player.
const PRIVATE := ["child", "birth", "dad", "family", "brother", "homesick"]

## The titles of an invented player's book, by what it is mostly about.
const TITLES := {
	"flag": ["That One Day in September", "Still Got the Medal", "A Premiership Player"],
	"pick": ["Pick {pick}", "Taken Late"],
	"good": ["The Coach Who Backed Me", "Thanks, Coach"],
	"loyal": ["Thanks, Coach", "A Good Coach to Have"],
	"final": ["Fit to Play", "I Was Available", "Watching from the Stands"],
	"armband": ["Captain for a While", "Nearly Captain"],
	"promise": ["You Have My Word", "Ask Me About Promises"],
	"press": ["I Read It in the Paper", "No Comment"],
	"traded": ["Pack Your Bags", "Traded"],
	"delisted": ["Thanks for Coming", "One Last Meeting"],
	"bad": ["Left Out", "For the Record"],
	"goals": ["One Week at a Time", "Not a Goalkicker"],
	"hurt": ["Three to Four Weeks", "In the Physio's Room"],
	"clubs": ["New Club, Same Boots", "Another New Jumper"],
	"no_flag": ["It's About the Journey", "Always Next Year"],
	"games": ["Full Credit to the Boys", "A Good Team Effort"],
}
## The last thing he says. {n} is the years since he finished, {games} his games under that coach.
const LAST_KIND := ["I still owe my coach a beer.", "If my coach rang me tomorrow, I'd go and find my boots.",
		"I played {games} games under my coach, and I'd sign up for every one of them again."]
const LAST_BITTER := ["People ask me if I'm over it. I wrote a book about it.",
		"I've had {n} years to get over it, and I spent them writing this book.",
		"My coach and I don't send each other Christmas cards."]


# ---------------------------------------------------------------------------
# The record
# ---------------------------------------------------------------------------

static func store(gs) -> Dictionary:
	for k in ["kept", "shelf", "last", "card"]:
		if not (gs.player_books.get(k) is Dictionary):
			gs.player_books[k] = {}
	if not (gs.player_books.get("used") is Array):
		gs.player_books["used"] = []
	return gs.player_books


static func _kept(gs, id: String, what: String) -> Array:
	var all: Dictionary = store(gs)["kept"]
	if not (all.get(id) is Dictionary):
		all[id] = {}
	if not ((all[id] as Dictionary).get(what) is Array):
		all[id][what] = []
	return all[id][what]


## A fit regular was left out of a final his club has just played (GameState._opinion_after_round), at
## every club. `won`: his club won it.
static func left_out_of_final(gs, p: Dictionary, club: String, final: String, won: bool) -> void:
	var id := str(p["id"])
	if int(gs.season_games(id)) < REGULAR:
		return
	var rows := _kept(gs, id, "finals")
	# One final a season is enough to hold against him: the latest, which is the biggest.
	if not rows.is_empty() and int(rows[-1][0]) == int(gs.season_year):
		rows.pop_back()
	rows.append([int(gs.season_year), final, gs.coach_of_record(club), won])
	while rows.size() > KEEP:
		rows.pop_front()


## You answered an event card about him, and it moved what he thinks of you by `d` trust (ClubStories).
static func deed(gs, p: Dictionary, d: int, why: String, when: String) -> void:
	if absi(d) < DEED or not WROTE.has(why):
		return
	var rows := _kept(gs, str(p["id"]), "deeds")
	rows.append([d, why, int(gs.season_year), when])
	if rows.size() > KEEP:
		rows.sort_custom(func(a, b): return absi(int(a[0])) > absi(int(b[0])) if absi(int(a[0])) != absi(int(b[0])) else int(a[2]) > int(b[2]))
		rows.pop_back()


# ---------------------------------------------------------------------------
# A career is over
# ---------------------------------------------------------------------------

## Who coached `club` in `year`: YOU, a coach's cid, or "" when it is not on record.
static func coached_by(gs, club: String, year: int) -> String:
	if year >= maxi(1, Heirs.since(gs)):
		if year == int(gs.season_year) and club == str(gs.my_club):
			return YOU
		for h in gs.honour_roll:
			if int(h.get("year", 0)) == year:
				if str(h.get("my_club", "")) == club and club != "":
					return YOU
				break
	for cid in gs.coaches:
		for s in (gs.coaches[cid] as Dictionary).get("stints", []):
			if str(s[0]) == club and str(s[1]) == "SC" and year >= int(s[2]) and (int(s[3]) == 0 or year <= int(s[3])):
				return str(cid)
	return ""


## Each coach he played under: {coach: {"games", "club" (the last with him), "from", "to"}}. A season with
## no line of its own (before the Stats patch) has an even share of the games of his time at the club.
static func years_under(gs, p: Dictionary) -> Dictionary:
	var c := Career.of(p)
	var by_year := {}
	for l in c.get("lines", []):
		by_year[int(l[0])] = int(l[2])
	var out := {}
	for s in c.get("stints", []):
		var left := int(s[3])
		var blank := 0
		for y in range(int(s[1]), int(s[2]) + 1):
			if by_year.has(y):
				left -= int(by_year[y])
			else:
				blank += 1
		for y in range(int(s[1]), int(s[2]) + 1):
			var who := coached_by(gs, str(s[0]), y)
			if who == "":
				continue
			if not out.has(who):
				out[who] = {"games": 0.0, "club": "", "from": y, "to": y}
			out[who]["games"] += float(by_year[y]) if by_year.has(y) else maxf(0.0, left) / maxi(1, blank)
			out[who]["club"] = str(s[0])
			out[who]["to"] = y
	return out


## Flags he played in under `coach`.
static func flags_under(gs, id: String, coach: String) -> Array:
	var out := []
	for h in gs.honour_roll:
		var club := str(h.get("premier", ""))
		if club != "" and (h.get("premier_side", []) as Array).has(id) and coached_by(gs, club, int(h["year"])) == coach:
			out.append(int(h["year"]))
	return out


## His career is over (GameState._career_over, every club): if he has a book in him, it goes on the shelf
## with everything it can say. What was kept on him is done with either way.
static func leave(gs, p: Dictionary) -> void:
	var st := store(gs)
	var id := str(p.get("id", ""))
	var kept: Dictionary = st["kept"].get(id, {})
	st["kept"].erase(id)
	if id == "" or gs.season == null:
		return
	var best := {}
	var under := years_under(gs, p)
	for coach in under:
		var b := _about_coach(gs, p, str(coach), under[coach], kept)
		# The coach he had most to do with; you before a rival he knew as well.
		if not b.is_empty() and (best.is_empty() or int(b["games"]) > int(best["games"]) or (coach == YOU and int(b["games"]) == int(best["games"]))):
			best = b
	if best.is_empty():
		return
	best["out"] = int(best["end"]) + _rng(gs, "out|" + id).randi_range(FIRST, LAST)
	st["shelf"][id] = best


## The book he has in him about `coach`, {} when there is none. `u`: his time under him (years_under).
static func _about_coach(gs, p: Dictionary, coach: String, u: Dictionary, kept: Dictionary) -> Dictionary:
	var id := str(p["id"])
	var games := roundi(float(u["games"]))
	var flags := flags_under(gs, id, coach)
	var enough := games >= GAMES or not flags.is_empty()
	if not enough and games < SORE_GAMES:
		return {}
	var club := str(u["club"])
	var seen := _how_it_ended(gs, p, coach, club)
	var c := Career.of(p)
	var ties := Bonds.of(gs.bonds, id) if gs.bonds is Dictionary else {}
	var b := {"id": id, "real": not bool(p.get("generated", false)), "end": int(gs.season_year), "coach": coach, "club": club,
			"games": games, "flags": flags, "feel": seen["feel"], "marks": seen["marks"], "gone": seen["gone"],
			"finals": (kept.get("finals", []) as Array).filter(func(r): return str(r[2]) == coach),
			"total": int(c["games"]), "goals": int(c["goals"]), "whole": Career.complete(p), "clubs": _clubs(c),
			"hurt": _hurt_most(gs, id), "no_flag": _no_flag(gs, p),
			"mates": ties.keys().filter(func(k): return str(ties[k]["k"]) in ["mate", "protege"])}
	if coach == YOU:
		for d in kept.get("deeds", []):
			if not (b["marks"] as Array).any(func(m): return str(m[1]) == str(d[1])):
				(b["marks"] as Array).append(d)
	if str(p.get("drafted_type", "")) == "national" and int(p.get("drafted_pick", 0)) >= LATE and str(p.get("drafted_club", "")) == club \
			and coached_by(gs, club, int(p.get("drafted_year", 0))) == coach:
		b["pick"] = [int(p["drafted_pick"]), int(p["drafted_year"])]
	var t := tone(b)
	return b if t != "" and (enough or t == "bitter") else {}


## How many AFL clubs he played for.
static func _clubs(c: Dictionary) -> int:
	var clubs := {}
	for s in c.get("stints", []):
		if int(s[3]) > 0:
			clubs[str(s[0])] = true
	return clubs.size()


## The injury he had most often, and how many times: ["hamstring", 5].
static func _hurt_most(gs, id: String) -> Array:
	var hurt := {}
	for f in CareerFacts.of(gs.career_facts, id):
		if str(f["k"]) == "injury" and BODY.has(str(f["out"])):
			hurt[str(f["out"])] = int(hurt.get(str(f["out"]), 0)) + 1
	var worst := ["", 0]
	for k in hurt:
		if int(hurt[k]) > int(worst[1]):
			worst = [k, int(hurt[k])]
	return worst


static func _rng(gs, key: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("book|%d|%s" % [int(gs.career_seed), key])
	return r


## What he thought of `coach` when they parted, his marks against or for him, and how he was sent away:
## {"feel": 0 to 100, "marks": [[trust, reason, year, when]], "gone": ["traded" or "delisted", year, to]}.
static func _how_it_ended(gs, p: Dictionary, coach: String, club: String) -> Dictionary:
	var id := str(p["id"])
	var view := {}
	var gone := []
	for d in Departures.all(gs.career_facts, id):
		if str(d["coach"]) != coach:
			continue
		view = d["view"]
		gone = [str(d["how"]), int(d["y"]), str(d["to"])] if str(d["how"]) in ["traded", "delisted"] and str(d["asked"]) == "" \
				and not bool(d["own"]) else []
	if view.is_empty() and str(p.get("club", "")) == club and gs.coach_of_record(club) == coach:
		view = Sons.parting(gs, club, p)
	var marks := (view.get("marks", []) as Array).filter(func(m): return WROTE.has(str(m[1])) or str(m[1]).ends_with(" was the better pick"))
	return {"feel": int(view.get("o", 50)), "marks": marks.duplicate(), "gone": gone}


## Every season of his is on record and none of them ended in a flag.
static func _no_flag(gs, p: Dictionary) -> bool:
	if not Career.complete(p) or not (PastHonours.of(p, gs.honour_roll)["flags"] as Array).is_empty():
		return false
	return not gs.honour_roll.any(func(h): return (h.get("premier_side", []) as Array).has(str(p["id"])))


## "kind", "bitter" or "funny", "" when he has nothing to write: a bitter book needs something the coach did.
static func tone(b: Dictionary) -> String:
	if int(b["feel"]) >= KIND:
		# A real man's book is told from the record alone, so it needs something on record.
		if not bool(b["real"]) or not (b["flags"] as Array).is_empty() or not thanks(b).is_empty() or b.has("pick"):
			return "kind"
	if int(b["feel"]) <= BITTER and not grievances(b).is_empty():
		return "bitter"
	if int(b["total"]) < GAMES or (bool(b["real"]) and joke_kind(b) in ["clubs", "games"]):
		return ""
	return "funny"


# ---------------------------------------------------------------------------
# What the book says
# ---------------------------------------------------------------------------

## What the coach did to him, the worst first: [{"k", "w", "y", and the rest}].
static func grievances(b: Dictionary) -> Array:
	var out := []
	for f in b["finals"]:
		out.append({"k": "final", "w": FINAL_WEIGHT + (10 if str(f[1]) == "Grand Final" else 0), "y": int(f[0]), "final": str(f[1]), "won": bool(f[3])})
	for m in b["marks"]:
		# A final is told from its own record, which knows which one it was.
		if int(m[0]) < 0 and _may_say(b, str(m[1])) and not (str(m[1]) == "You left him out of a second final" and not out.is_empty()):
			out.append({"k": _about(str(m[1])), "w": absi(int(m[0])), "y": int(m[2]), "why": str(m[1])})
	if not (b["gone"] as Array).is_empty():
		out.append({"k": str(b["gone"][0]), "w": GONE_WEIGHT, "y": int(b["gone"][1]), "to": str(b["gone"][2])})
	out.sort_custom(func(a, c): return int(a["w"]) > int(c["w"]) if int(a["w"]) != int(c["w"]) else int(a["y"]) > int(c["y"]))
	return out


## What the coach did for him, the best first.
static func thanks(b: Dictionary) -> Array:
	var out := []
	for m in b["marks"]:
		if int(m[0]) > 0 and _may_say(b, str(m[1])):
			out.append({"k": "good", "w": int(m[0]), "y": int(m[2]), "why": str(m[1])})
	out.sort_custom(func(a, c): return int(a["w"]) > int(c["w"]) if int(a["w"]) != int(c["w"]) else int(a["y"]) > int(c["y"]))
	return out


## His family is his own business when he is a real man.
static func _may_say(b: Dictionary, why: String) -> bool:
	return not bool(b["real"]) or not PRIVATE.any(func(w): return why.contains(w))


## Which titles suit a reason.
static func _about(why: String) -> String:
	if why.contains("captaincy") or why.contains("armband"):
		return "armband"
	if why.contains("promise") or why.contains("your word"):
		return "promise"
	if why.contains("press") or why.contains("papers"):
		return "press"
	return "bad"


static func _wrote(why: String, y: int) -> String:
	if why.ends_with(" was the better pick"):
		return "In %d my coach told the papers that our club had drafted the wrong bloke. I was the wrong bloke." % y
	return str(WROTE[why]).replace("{y}", str(y))


## His flags are in the book, unless another book about that coach has told them and he has more to say.
static func _tells_flag(b: Dictionary) -> bool:
	return not (b["flags"] as Array).is_empty() and (not bool(b.get("flag_told", false)) or thanks(b).is_empty())


static func _flag_words(years: Array) -> String:
	return "the %s %s" % [CareerTale._and_years(years), "flag" if years.size() == 1 else "flags"]


## The book of an invented player: {"about" (its titles), "says" (his own words)}.
static func quote(b: Dictionary, t: String, last: String) -> Dictionary:
	var says := []
	var about := ""
	if t == "kind":
		if b.has("pick"):
			says.append("In the %d draft, %d blokes were picked before me." % [int(b["pick"][1]), int(b["pick"][0]) - 1])
			about = "pick"
		var good := thanks(b)
		if not good.is_empty():
			says.append(_wrote(str(good[0]["why"]), int(good[0]["y"])))
			about = "good" if about == "" else about
		if _tells_flag(b):
			says.append("My coach and I won %s together." % _flag_words(b["flags"]))
			about = "flag" if about == "" else about
		if says.is_empty() and not last.contains("{games}"):
			says.append("I played %d games under the same coach." % int(b["games"]))
		about = "loyal" if about == "" else about
		says.append(last)
	elif t == "bitter":
		var bad := grievances(b).slice(0, 2)
		about = str(bad[0]["k"])
		for g in bad:
			says.append(_sore(g))
		says.append(last)
	else:
		about = joke_kind(b)
		says.append(_joke(b, about))
	return {"about": about, "says": " ".join(PackedStringArray(says))}


## One thing the coach did, in the player's words.
static func _sore(g: Dictionary) -> String:
	match str(g["k"]):
		"final":
			return "I was fit for the %d %s, and my coach left me out of the side. %s" % [int(g["y"]), g["final"],
					"The boys won it without me." if bool(g["won"]) else "We lost."]
		"traded":
			return "In %d my coach traded me to %s." % [int(g["y"]), GameDB.club_name(str(g["to"]))]
		"delisted":
			return "In %d my coach delisted me." % int(g["y"])
	return _wrote(str(g["why"]), int(g["y"]))


## Which joke his career tells on itself: the rarest first.
static func joke_kind(b: Dictionary) -> String:
	if bool(b["whole"]) and int(b["goals"]) <= FEW_GOALS:
		return "goals"
	if int(b["hurt"][1]) >= HURT:
		return "hurt"
	if int(b["clubs"]) >= CLUBS:
		return "clubs"
	return "no_flag" if bool(b["no_flag"]) else "games"


static func _joke(b: Dictionary, k: String) -> String:
	var n := int(b["total"])
	match k:
		"goals":
			var g := int(b["goals"])
			return "I took footy one week at a time, so this book has %d chapters, one for each game. I kicked %s in those %d games. My coach kept picking me anyway, and I've never asked why." % [
					n, "no goals at all" if g == 0 else ("one goal" if g == 1 else "%s goals" % MatchNotes.count_word(g)), n]
		"hurt":
			return "I hurt my %s %s times in my career. I've spent more time with the club physio than with my coach, and the physio laughed at more of my jokes." % [
					b["hurt"][0], MatchNotes.count_word(int(b["hurt"][1]))]
		"clubs":
			return "I played for %s AFL clubs, so I know %s club songs. I still start singing the wrong one. My coach only ever asked me to learn one of them." % [
					MatchNotes.count_word(int(b["clubs"])), MatchNotes.count_word(int(b["clubs"]))]
		"no_flag":
			return "I played %d games and never won a flag. People tell me footy is about the journey. Most of my journey was running laps for my coach in January." % n
	return "I played %d games, and after every one of them I said full credit to the boys. This book has some other answers in it. My coach hasn't read it yet." % n


## What a real player's book covers, in the news's words: the record and nothing more. `who` is his
## surname, `coach` "you" or the coach's name.
static func covers(b: Dictionary, t: String, who: String, coach: String) -> String:
	var parts := []
	var us := coach == YOU
	if t == "kind":
		if _tells_flag(b):
			parts.append("%s that %s won with %s" % [_flag_words(b["flags"]), who, coach])
		for g in thanks(b).slice(0, 1):
			parts.append("%d, when %s" % [int(g["y"]), told(str(g["why"]), who)])
		if b.has("pick") and parts.size() < 2:
			parts.append("the %d draft, when %d players were picked before %s" % [int(b["pick"][1]), int(b["pick"][0]) - 1, who])
	elif t == "bitter":
		for g in grievances(b).slice(0, 2):
			match str(g["k"]):
				"final":
					parts.append("the %d %s, when %s left %s out of the side" % [int(g["y"]), g["final"], coach, who])
				"traded":
					parts.append("%d, when %s traded %s to %s" % [int(g["y"]), coach, who, GameDB.club_name(str(g["to"]))])
				"delisted":
					parts.append("%d, when %s delisted %s" % [int(g["y"]), coach, who])
				_:
					var said := told(str(g["why"]), who) if us else ""
					if said != "":
						parts.append("%d, when %s" % [int(g["y"]), said])
	if parts.is_empty():
		return _covers_joke(b, who)
	return "The book covers %s." % parts[0] + (" It also covers %s." % parts[1] if parts.size() > 1 else "")


static func _covers_joke(b: Dictionary, who: String) -> String:
	var n := int(b["total"])
	match joke_kind(b):
		"goals":
			var g := int(b["goals"])
			if g == 0:
				return "The book covers all %d of %s games. %s never kicked a goal, so that chapter is short." % [n, CopyRules.possessive(who), who]
			return "The book covers all %d of %s games and %s." % [n, CopyRules.possessive(who),
					"the only goal %s ever kicked" % who if g == 1 else "%s of %s goals" % ["both" if g == 2 else "all " + MatchNotes.count_word(g), CopyRules.possessive(who)]]
		"hurt":
			return "The book covers %s %d games and the %s times %s hurt his %s." % [CopyRules.possessive(who), n,
					MatchNotes.count_word(int(b["hurt"][1])), who, b["hurt"][0]]
		"no_flag":
			return "The book covers %s %d games. It doesn't have a chapter on winning a flag." % [CopyRules.possessive(who), n]
	return "The book covers %s %d games." % [CopyRules.possessive(who), n]


## What you did to him, as the news says it: "you took the captaincy off Cripps".
static func told(why: String, who: String) -> String:
	if why.ends_with(" was the better pick"):
		return "you told the papers that another player was a better pick than %s" % who
	return str(TOLD[why]).replace("{who}", who) if TOLD.has(why) else Sons.retell(why, who)


# ---------------------------------------------------------------------------
# The pre-season: this year's books
# ---------------------------------------------------------------------------

## The pre-season opens (GameState.open_preseason): at most one book about each senior coach.
static func open(gs) -> void:
	if gs.season == null:
		return
	var st := store(gs)
	var year := int(gs.season_year)
	st["card"] = {}
	var due := {}
	for id in (st["shelf"] as Dictionary).keys():
		var b: Dictionary = st["shelf"][id]
		var coach := str(b["coach"])
		var club := _club_now(gs, coach)
		# Too late for him, or the coach has finished, or it was the coach before you (Heirs).
		if year - int(b["end"]) > LAST or (coach != YOU and not gs.coaches.has(coach)) or (coach == YOU and int(b["end"]) < Heirs.since(gs)):
			st["shelf"].erase(id)
			continue
		if year < int(b["out"]) or club == "":
			continue
		b["flag_told"] = not (b["flags"] as Array).is_empty() and (b["flags"] as Array).all(func(y): return (st["used"] as Array).has("%s|%d" % [coach, int(y)]))
		var before: Array = st["last"].get(coach, [])
		if not before.is_empty() and year - int(before[0]) < REST:
			continue
		if not due.has(coach) or _better(b, due[coach], str(before[1]) if not before.is_empty() else ""):
			due[coach] = b
	var biggest := {}
	for coach in due:
		var b: Dictionary = due[coach]
		st["shelf"].erase(str(b["id"]))
		st["last"][coach] = [year, tone(b)]
		for y in b["flags"]:
			if tone(b) == "kind" and not (st["used"] as Array).has("%s|%d" % [coach, int(y)]):
				(st["used"] as Array).append("%s|%d" % [coach, int(y)])
		_read_by_mates(gs, b)
		if coach == YOU:
			_say(gs, b)
			if tone(b) == "bitter":
				st["card"] = b
			continue
		if tone(b) == "bitter":
			_rival_answers(gs, b)
		if biggest.is_empty() or _size(b) > _size(biggest) or (_size(b) == _size(biggest) and str(b["id"]) < str(biggest["id"])):
			biggest = b
	if not biggest.is_empty():
		_say(gs, biggest)
	gs.mark_dirty()


## The club he coaches now, "" when he is out of the AFL.
static func _club_now(gs, coach: String) -> String:
	if coach == YOU:
		return str(gs.my_club) if not gs.is_sacked() else ""
	var c: Dictionary = gs.coaches.get(coach, {})
	return str(c.get("club", "")) if str(c.get("status", "")) == "club" and str(c.get("job", "")) == "SC" else ""


## How much there is to a book: how strongly he felt, what he has to tell, the games he played.
static func _size(b: Dictionary) -> float:
	var t := tone(b)
	var told := 0
	if t == "bitter":
		told = int(grievances(b)[0]["w"])
	elif t == "kind":
		told = (0 if bool(b.get("flag_told", false)) else 15 * (b["flags"] as Array).size()) + (int(thanks(b)[0]["w"]) if not thanks(b).is_empty() else 0)
	return absf(float(b["feel"]) - 50.0) * (0.0 if t == "funny" else 1.0) + told + float(b["total"]) / 20.0 \
			+ (0.0 if bool(b["real"]) else OWN_WORDS)


## Whether `a` comes out before `b`: not the same kind of book as last time, then the bigger one.
static func _better(a: Dictionary, b: Dictionary, last: String) -> bool:
	if (tone(a) == last) != (tone(b) == last):
		return tone(b) == last
	return _size(a) > _size(b) if _size(a) != _size(b) else str(a["id"]) < str(b["id"])


## His mates and the kids he mentored who play for that coach now.
static func mates(gs, b: Dictionary) -> Array:
	var club := _club_now(gs, str(b["coach"]))
	return ((gs.season.lists.get(club, []) as Array) if club != "" else []).filter(func(p): return (b["mates"] as Array).has(str(p["id"])))


static func _read_by_mates(gs, b: Dictionary) -> void:
	var t := tone(b)
	if t == "funny":
		return
	var coach := str(b["coach"])
	var name := name_of(b)
	var whom := "you" if coach == YOU else "his coach"
	for p in mates(gs, b):
		Opinion.add(gs.relations, Opinion.player_key(str(p["id"])), "mate_praised" if t == "kind" else "mate_wronged", int(gs.season_year),
				"Pre-season", _club_now(gs, coach), 1.0, str(b["id"]), 1.0,
				"His old teammate %s %s %s in a book" % [name, "thanked" if t == "kind" else "had a go at", whom] if not bool(b["real"])
				else "His old teammate %s wrote a book about playing for %s" % [name, whom])


static func name_of(b: Dictionary) -> String:
	return GameDB.player_display_name_by_id(str(b["id"]), "A former player")


## The next line or title of a list that this career hasn't read, in an order of its own.
static func _fresh(gs, b: Dictionary, all: Array, mark: bool) -> String:
	var used: Array = store(gs)["used"]
	var from := _rng(gs, "words|" + str(b["id"])).randi_range(0, all.size() - 1)
	var pick := str(all[from])
	for i in all.size():
		var one := str(all[(from + i) % all.size()])
		if not used.has(one):
			pick = one
			break
		# All read before: the one read longest ago.
		if used.find(one) < used.find(pick):
			pick = one
	if mark:
		used.erase(pick)
		used.append(pick)
	return pick


## The news of a book: {"headline", "standfirst"}.
static func words(gs, b: Dictionary, mark := false) -> Dictionary:
	var t := tone(b)
	var name := name_of(b)
	var who := Heirs.short(name)
	var us := str(b["coach"]) == YOU
	var coach := YOU if us else GameDB.player_display_name(gs.coaches.get(str(b["coach"]), {}))
	var head := "%s has written a book about his career" % name
	var said := ""
	if bool(b["real"]):
		said = covers(b, t, who, coach)
		if us and t != "funny":
			head = "%s has written a book about playing for you" % name
		elif t != "funny":
			head = "%s has written a book about playing for %s" % [name, coach]
	else:
		if t == "kind":
			head = "%s thanks %s in his new book" % [name, coach]
		elif t == "bitter":
			head = "%s has a go at %s in his new book" % [name, coach]
		var last := ""
		if t != "funny":
			last = _fresh(gs, b, LAST_KIND if t == "kind" else LAST_BITTER, mark)
		var q := quote(b, t, last)
		var title := _fresh(gs, b, TITLES[q["about"]], mark).replace("{pick}", str((b.get("pick", [0]) as Array)[0]))
		said = "The book is called \"%s\". %s writes: \"%s\"" % [title, who, str(q["says"]).replace("{games}", str(b["games"])).replace("{n}",
				MatchNotes.count_word(int(gs.season_year) - int(b["end"])))]
	if us:
		said = ("%s %s" % [said, mates_line(gs, b)]).strip_edges()
	return {"headline": head, "standfirst": said}


## Who at your club thinks differently of you now he has read it, "" when nobody does.
static func mates_line(gs, b: Dictionary) -> String:
	var t := tone(b)
	var men := mates(gs, b).map(func(p): return GameDB.player_display_name(p))
	if t == "funny" or men.is_empty():
		return ""
	return "%s, who used to play with %s, %s %s of you now." % [_and(men), Heirs.short(name_of(b)), "thinks" if men.size() == 1 else "think",
			"a bit more" if t == "kind" else "a bit less"]


static func _and(names: Array) -> String:
	if names.size() == 1:
		return str(names[0])
	return ", ".join(PackedStringArray(names.slice(0, names.size() - 1))) + " and " + str(names[-1])


static func _say(gs, b: Dictionary) -> void:
	var w := words(gs, b, true)
	gs.add_news(NEWS_KIND, "%s. %s" % [w["headline"], w["standfirst"]], "Pre-season", {"headline": w["headline"], "standfirst": w["standfirst"],
			"club": _club_now(gs, str(b["coach"])), "mine": str(b["coach"]) == YOU})


# ---------------------------------------------------------------------------
# What you say about a bitter one
# ---------------------------------------------------------------------------

static func _signed(n: int) -> String:
	return "+%d" % n if n > 0 else "\u2212%d" % -n


## The card about this pre-season's bitter book, {} when there is none.
static func card(gs) -> Dictionary:
	var b: Dictionary = store(gs)["card"]
	if b.is_empty() or str(gs.my_club) == "" or gs.is_sacked():
		return {}
	var name := name_of(b)
	var who := Heirs.short(name)
	var j: Dictionary = MediaConference.JOURNALISTS[ASKS]
	var men := mates(gs, b).map(func(p): return GameDB.player_display_name(p))
	var said := covers(b, "bitter", who, YOU) if bool(b["real"]) else "%s has a go at you in his new book. %s" % [name, covers(b, "bitter", who, YOU)]
	if bool(b["real"]):
		said = "%s has written a book about playing for you. %s" % [name, said]
	var sorry := []
	var again := []
	if men.is_empty():
		sorry = [Heirs._told("gain", "respect", _signed(GROUP_RESPECT), "", "Your Respect rises by %d, because the players saw you own up." % GROUP_RESPECT)]
		again = [Heirs._told("cost", "respect", _signed(-GROUP_RESPECT), "", "Your Respect falls by %d, because the players think %s deserved better." % [GROUP_RESPECT, who])]
	else:
		var each := _and(men)
		sorry = [Heirs._told("gain", "opinion", _signed(SORRY_MATES), each, "%s used to play with %s. %s opinion of you rises by %d out of 100." % [
				each, who, "His" if men.size() == 1 else "Each player's", SORRY_MATES])]
		again = [Heirs._told("cost", "opinion", _signed(AGAIN_MATES), each, "%s used to play with %s. %s opinion of you falls by %d out of 100." % [
				each, who, "His" if men.size() == 1 else "Each player's", -AGAIN_MATES])]
	sorry.append(Heirs._told("cost", "authority", _signed(SORRY_AUTHORITY), "", "Your Authority falls by %d, because you backed down in public." % -SORRY_AUTHORITY))
	again.push_front(Heirs._told("gain", "authority", _signed(AGAIN_AUTHORITY), "", "Your Authority rises by %d, because you stood by your decision." % AGAIN_AUTHORITY))
	return {"tid": TID, "player_id": "", "category": "media", "title": "%s book is about you" % CopyRules.possessive(name),
			"text": "%s %s from %s asks what you have to say about it." % [said, j["name"], j["outlet"]],
			"options": [{"key": "sorry", "label": "Say sorry to %s" % who, "effects": sorry, "result": ""},
				{"key": "again", "label": "Say you'd do the same again", "effects": again, "result": ""},
				{"key": "nothing", "label": "Say nothing", "effects": [
					_stays("gain", "authority", "No change to your Authority", "Your Authority stays where it is."),
					_stays("cost", "opinion-", "%s side is all people hear" % CopyRules.possessive(who), "%s book is the only side of the story that people hear." % CopyRules.possessive(who))],
					"result": ""}],
			"unanswered": {"text": "You said nothing about %s book." % CopyRules.possessive(name)},
			"coach_only": true, "facts": {}}


## A line of an answer that moves nothing, with the few words the card shows.
static func _stays(kind: String, what: String, short: String, text: String) -> Dictionary:
	var e := Heirs._told(kind, what, "", "", text)
	e["words"] = short
	return e


## The card answered (GameState.resolve_card). Returns what happened, "" for any other card.
static func answered(gs, c: Dictionary, choice: int) -> String:
	if str(c.get("tid", "")) != TID:
		return ""
	var st := store(gs)
	var b: Dictionary = st["card"]
	st["card"] = {}
	if b.is_empty() or choice < 0:
		return ""
	return answer(gs, b, ["sorry", "again", "nothing"][choice])


## What a coach says about a bitter book, and what that does: yours or a rival's.
static func answer(gs, b: Dictionary, what: String) -> String:
	var name := name_of(b)
	if what == "nothing":
		return "You didn't say anything about %s book." % CopyRules.possessive(name)
	var sorry := what == "sorry"
	var us := str(b["coach"]) == YOU
	var club := _club_now(gs, str(b["coach"]))
	var men := mates(gs, b)
	var why := "You said sorry to %s after he wrote a book" % name if sorry else "You told the papers you'd treat %s the same way again" % name
	if not us:
		why = "His coach said sorry to %s after he wrote a book" % name if sorry else "His coach said %s'd treat %s the same way again" % [Coaches.pronouns({"cid": str(b["coach"])})["he"], name]
	for p in men:
		Opinion.add_raw(gs.relations, Opinion.player_key(str(p["id"])), "book_answer", float(SORRY_MATES if sorry else AGAIN_MATES),
				float(Opinion.def("mate_wronged")["fade"]), "bond", why, int(gs.season_year), "Pre-season", club, str(b["id"]))
	var group := 0 if not men.is_empty() else (GROUP_RESPECT if sorry else -GROUP_RESPECT)
	Promises.move(gs, group, SORRY_AUTHORITY if sorry else AGAIN_AUTHORITY, why, "" if us else club)
	var who := Heirs.short(name)
	if sorry:
		return "You tell the papers you're sorry for how you treated %s." % name + (" %s old mates at the club think more of you for it." % CopyRules.possessive(who)
				if not men.is_empty() else " Your players think more of you for it.")
	return "You tell the papers you'd treat %s the same way again." % name + (" %s old mates at the club aren't happy about it." % CopyRules.possessive(who)
			if not men.is_empty() else " Your players aren't happy about it.")


## A rival coach answers the book about him: each of the three as likely.
static func _rival_answers(gs, b: Dictionary) -> void:
	answer(gs, b, ["sorry", "again", "nothing"][_rng(gs, "answer|%s" % b["id"]).randi_range(0, 2)])
