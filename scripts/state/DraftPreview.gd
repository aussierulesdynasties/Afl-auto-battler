class_name DraftPreview
extends RefCounted
## The draft preview in the news (TODO row 165; director, 2026-11-12: "during
## the finals the news will put out an article predicting the top 10 draft
## picks in order (its never completely accurate)"; "each prediction will
## include a short bio of the player discussing their actual traits and
## skills"). Written by Pal Threemey (director, 2026-12-30), an invented
## journalist, after the first week of the finals, once a season.
##
## The order is a guess, read off this year's class the way a club's recruiters
## read it (DraftScouting), never off the draft to come. The bios are true: his
## DNA, his traits and his own ratings, in words. Every club's coach reads the
## same article. No rating, board or price reads it; draft night reads the first
## name (Draft.preview_first).
##
## The item in GameState.news: {year, when, kind, text} as every item, and
## "headline", "standfirst", "by", "picks": [{"name", "role", "facts", "bio"}].

## The news item's kind.
const KIND := "draft_preview"
## Who writes it.
const WRITER := "Pal Threemey"
## How many picks he calls.
const PICKS := 10
## How far down his own list he looks for the name to start with.
const FIELD := 24
## How often he plays them through; how often a pick has changed hands in a run,
## and a list its shortage; and how far a club's mind wanders, in rating points.
const RUNS := 200
const MOVES := 0.2
const TURNS := 0.35
const WAVER := 1.0

## How a man with each DNA plays, after "he": cut down from the director's own
## words for it (PlayerDNA.WORDS, docs/DNA.md), nothing added. More than one way
## to say each, so two of a kind in one article read apart.
const PLAYS := {
	"Tap Ruck": ["wins the hitout and hits it to advantage", "gets first hand to it and puts it to advantage"],
	"Mobile Ruck": ["hunts the ball after the tap", "runs with his mids once the tap is won"],
	"Tagger": ["sticks to his man and limits his impact", "makes sure his man has a horrible day"],
	"Contested Bull": ["gets the ground ball in tight places", "goes into the contest and scrubs out a quick clearance",
			"thinks only about getting the ball"],
	"Playmaker": ["gets it on the move and pushes it forward", "thinks about the score every time he has it"],
	"Engine": ["runs hard to give an option either side of the ball", "keeps his shape around the contest and keeps running"],
	"Two Way Runner": ["gets back fast to lend his defence a hand", "blocks at the stoppage and helps at both ends"],
	"Sharpshooter": ["takes the tougher shots and hits them", "backs himself from anywhere, wet or dry"],
	"Mosquito": ["goes after tackles in the front half", "forces the turnover and turns it into attack",
			"tackles hard up forward and is off again the other way"],
	"Goalsneak": ["reads the crumbs", "hits the stoppage at pace for a quick snap"],
	"Gorilla": ["crashes the packs and brings the ball to ground", "looks for the body contact and wins it on strength"],
	"Ruckcraft": ["takes the ruck contests inside 50", "turns a forward stoppage into a score"],
	"Aerial Threat": ["runs and jumps at the ball to claim the mark", "gets clear on his leap and his pace", "wins it with his leap and his hands"],
	"Interceptor": ["leaves early to mark or spoil the next contest", "reads the kick in and gets there first",
			"looks for the outnumber in the air"],
	"Backline General": ["does the team thing and plays the percentages", "gets his runners into the game"],
	"Brick Wall": ["grounds tall forwards with his body work", "at least halves the one-on-one"],
	"Dasher": ["moves the ball out of defence with pace", "takes his metres with the boot or on the run",
			"runs it out of defence and links up by hand"],
	"Distributor": ["bites off kicks out of defence others would not dare", "is the one you want with the ball at half-back"],
	"Lockdown": ["stays at ground level and applies the pressure", "takes the dangerous small forward"],
}
## What he does well, by rating, after "he"; more than one way to say each.
const DOES := {
	"speed": ["has real pace", "burns his man on the run"],
	"endurance": ["runs games out", "has the tank for four quarters"],
	"strength": ["is hard to move off the ball", "holds his ground against bigger bodies"],
	"work_rate": ["never stops working", "gets to contest after contest", "works as hard without the ball as with it"],
	"kicking": ["is a good kick", "hits his targets by foot", "can be trusted with a kick"],
	"handballing": ["is clean by hand", "gets the handball away in traffic"],
	"marking": ["has safe hands", "takes his marks"],
	"contested_marking": ["marks it in a pack", "clunks marks with a man on him", "holds his marks under pressure"],
	"one_on_one": ["is hard to beat one-on-one", "wins his one-on-ones"],
	"contested_ball": ["wins his own ball", "gets his hands on it first in close"],
	"goalkicking": ["kicks straight", "finishes his work in front of goal", "takes his chances"],
	"ruck": ["gives his mids first use", "wins his ruck contests"],
	"reading_play": ["reads the play early", "knows where the ball is going", "gets to the right spot before the ball does"],
	"pressure": ["brings the pressure", "makes the other side rush it", "doesn't let his man settle"],
	"forward_craft": ["knows how to find a goal", "gets himself to the right spots inside 50", "makes his own chances up forward"],
}
## What he is short of, by rating, a clause of its own; two ways to say each.
const LACKS := {
	"speed": ["he isn't quick", "he gets caught on the run"],
	"endurance": ["the tank isn't there yet", "he fades late in games"],
	"strength": ["he gets pushed off the ball", "he gives away strength in the contest"],
	"work_rate": ["he goes missing between contests", "he doesn't run hard enough without the ball"],
	"kicking": ["his kicking lets him down", "he misses targets by foot"],
	"handballing": ["his handballing gets sloppy", "he isn't clean by hand yet"],
	"marking": ["his hands aren't sure yet", "he drops marks he is under"],
	"contested_marking": ["he gets beaten in a pack", "he struggles to mark with a man on him"],
	"one_on_one": ["he can be beaten one-on-one", "a good forward can work him over one-on-one"],
	"contested_ball": ["he doesn't win enough of his own ball", "he waits outside the contest for it"],
	"goalkicking": ["he misses shots at goal", "he sprays his set shots"],
	"ruck": ["his ruck work is raw", "he is still learning the ruck craft"],
	"reading_play": ["he is late to read the play", "he can get caught ball-watching"],
	"pressure": ["he doesn't bring enough pressure", "he lets his man out too easily"],
	"forward_craft": ["he is still learning to play as a forward", "he doesn't always know where to lead"],
}
## Fine Wine as it reads on a man of 18: his scouts' line speaks of a man getting on.
const LASTS := "He looks built for a long career."


## Called from GameState._after_round: files the article once the first week of
## this season's finals is in.
static func after_round(gs) -> void:
	if gs.season == null or gs.last_phase != "finals":
		return
	var field := prospects(gs)
	if field.size() < PICKS or not Milestones.tell_once(gs, _key(gs)):
		return
	var men := order(gs, field)
	gs.milestone_log["told"][_key(gs)] = str(men[0]["id"])
	var a := article(men, int(gs.season_year))
	gs.add_news(KIND, str(a["text"]), "", a)


## This season's article in the log of stories told (Milestones.tell_once).
static func _key(gs) -> String:
	return "%s|%d" % [KIND, gs.season_year]


## The id of the first name in this season's article, "" when none has run. Kept
## in the log, because the news feed is trimmed.
static func first_id(gs) -> String:
	var told = gs.milestone_log.get("told")
	return str((told as Dictionary).get(_key(gs), "")) if told is Dictionary else ""


## Everyone who can be called at this year's National Draft.
static func prospects(gs) -> Array:
	return gs.draftee_pool.filter(func(p): return not gs.drafted_draftees.has(str(p["id"])) and _open(gs, p))


## False for a prospect who joins the club he is tied to before the draft
## (GameState.begin_intake_draft), so no club calls his name.
static func _open(gs, p: Dictionary) -> bool:
	if ExpansionBuild.academy_club(gs, p) != "":
		return false
	return str(p.get("tied_club", "")) == "" or int(p.get("draft_year", 0)) != int(gs.season_year) or gs.bid_tie(p)


## The ten he calls, in order: he starts with the name the clubs holding the
## early picks are keenest on, then goes by his own read of the class.
static func order(gs, field: Array) -> Array:
	var seed: int = gs.prospect_read_seed()
	var own := _best_first(field, func(p): return DraftScouting.scouted_worth(p, WRITER, seed, Draft.AI_POT_WEIGHT_INTAKE))
	# A club set for rucks leaves one alone early (Draft._intake_ruck_need).
	var talk := own.slice(0, FIELD).filter(func(p): return str(p.get("role", "")) != "RUCK")
	if not talk.is_empty():
		var first := _keenest(gs, talk)
		own.erase(first)
		own.push_front(first)
	return own.slice(0, PICKS)


## The name of `talk` he starts with. He plays the first picks through RUNS times
## on what the clubs think of each man (their own reads, GameState.club_scouting_mult),
## a covered position marked down as a club does (Draft.AI_INTAKE_COVERED), and
## goes with the name that comes up most. A pick can change hands and a list can
## change before the night, so each run rolls both. Our own picks are left out:
## nobody knows what we will do.
static func _keenest(gs, talk: Array) -> Dictionary:
	var seed: int = gs.prospect_read_seed()
	var early := early_clubs(gs)
	var rivals: Array = gs.season.clubs.filter(func(c): return str(c) != str(gs.my_club))
	var reads := {}
	var short := {}
	for code in rivals + early:
		if reads.has(code):
			continue
		var mult: float = gs.club_scouting_mult(str(code))
		reads[code] = talk.map(func(p): return DraftScouting.scouted_worth(p, str(code), seed, Draft.AI_POT_WEIGHT_INTAKE, mult))
		short[code] = _short_at(gs.season.lists.get(code, []))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WRITER, seed])
	var called := PackedInt32Array()
	called.resize(talk.size())
	for run in RUNS:
		var gone := {}
		var needs := {}
		for holder in early:
			var code = rivals[rng.randi_range(0, rivals.size() - 1)] if rng.randf() < MOVES else holder
			if str(code) == str(gs.my_club):
				continue
			if not needs.has(code):
				needs[code] = {}
				for role in short[code]:
					needs[code][role] = short[code][role] != (rng.randf() < TURNS)
			var best := -1
			var most := -INF
			for i in talk.size():
				if gone.has(i):
					continue
				var worth := float(reads[code][i]) + rng.randf_range(-WAVER, WAVER)
				if not needs[code].get(str(talk[i]["role"]), true):
					worth -= (1.0 - Draft.AI_INTAKE_COVERED) * (worth - Rating.SCALE_ZERO)
				if worth > most:
					most = worth
					best = i
			gone[best] = true
			called[best] += 1
	var first := 0
	for i in talk.size():
		if called[i] > called[first]:
			first = i
	return talk[first]


## Which positions a list is short at (Draft._ideal_counts, on a full senior list).
static func _short_at(list: Array) -> Dictionary:
	var have := {"MID": 0, "DEF": 0, "FWD": 0}
	for p in list:
		if have.has(str(p["role"])):
			have[str(p["role"])] += 1
	var out := {}
	for role in have:
		out[role] = have[role] < roundi(float(Draft.AI_LIST_SHARE[role]) * RookieList.senior_spots())
	return out


## The clubs holding the early picks (Draft.EARLY_PICKS) as things stand, in pick
## order: the ladder reversed, picks already traded with their new clubs, and a new club's
## extra picks in their places (GameState.begin_intake_draft).
static func early_clubs(gs) -> Array:
	var year := int(gs.season_year)
	var out := []
	for code in gs.intake_order():
		var owner: String = gs.pick_owner_of(year, 1, str(code))
		if owner != Draft.FORFEIT:
			out.append(owner)
	var extra := []
	for picks in ExpansionBuild._year_picks(gs, year, out.size(), 1).values():
		extra.append_array(picks)
	extra.sort_custom(func(a, b): return int(a["pick"]) < int(b["pick"]))
	for e in extra:
		out.insert(mini(int(e["pick"]) - 1, out.size()), str(e["club"]))
	return out.slice(0, Draft.EARLY_PICKS)


## `men` by `worth`, highest first; ties go to the id.
static func _best_first(men: Array, worth: Callable) -> Array:
	var rows := men.map(func(p): return [float(worth.call(p)), str(p["id"]), p])
	rows.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	return rows.map(func(r): return r[2])


## The article on the men he calls, as the news item's own fields.
static func article(men: Array, year: int) -> Dictionary:
	var picks := []
	var names: PackedStringArray = []
	var used := {}
	for i in men.size():
		var p: Dictionary = men[i]
		var who := GameDB.player_display_name(p)
		names.append("%d. %s" % [i + 1, who])
		picks.append({"name": who, "role": str(p.get("role", "")), "facts": facts(p), "bio": bio(p, i, used)})
	return {"headline": "%s to go first: the top 10, pick by pick" % str((picks[0] as Dictionary)["name"]),
			"standfirst": "%s calls the first ten picks of the %d National Draft." % [WRITER, year],
			"by": WRITER, "picks": picks,
			"text": "%s's top 10 for the %d National Draft: %s." % [WRITER, year, ", ".join(names)]}


## Who he is in a line: "Key forward · 195 cm · Sandringham Dragons".
static func facts(p: Dictionary) -> String:
	var bits: PackedStringArray = [_cap(DraftNight.position_words(p))]
	if float(p.get("height_cm", 0.0)) > 0.0:
		bits.append("%d cm" % int(p["height_cm"]))
	var from := InternationalProspects.country_name(p)
	if from == "":
		from = str(p.get("draft_team", ""))
	if from != "":
		bits.append(_cap(from))
	return " · ".join(bits)


## His short bio: how he plays (his DNA), the best of his game and where it
## falls short (his own ratings), and any trait. `at` is his place in the
## article, which turns the shape of the sentences; `used` counts the lines the
## article has already run, so the second of a kind is told in other words.
static func bio(p: Dictionary, at := 0, used := {}) -> String:
	var said: PackedStringArray = []
	var plays := _plays_line(p, at, used)
	var s := skills(p)
	var good := _good_line(s["best"], used)
	for line in ([plays, good] if at % 2 == 0 else [good, plays]):
		if str(line) != "":
			said.append(str(line))
	if str(s["worst"]) != "":
		said.append(["The knock: %s.", "To work on: %s.", "Against that, %s."][at % 3] \
				% _turn(LACKS[s["worst"]], "lacks " + str(s["worst"]), used))
	for t in PlayerDNA.other_traits(p):
		# A real young man's bio says nothing against him but his football ratings.
		if not Traits.is_bad(str(t)) or bool(p.get("generated", false)):
			said.append(LASTS if str(t) == "fine_wine" else Traits.scout(str(t)))
	return " ".join(said)


## "A Dasher who moves the ball out of defence with pace." and any other DNA he
## has; "" for a man with none.
static func _plays_line(p: Dictionary, at: int, used: Dictionary) -> String:
	var dna := PlayerDNA.of(p).map(func(d): return PlayerDNA.name_of(d)).filter(func(n): return PLAYS.has(n))
	if dna.is_empty():
		return ""
	var n := str(dna[0])
	var a := "an" if n.left(1) in ["A", "E", "I"] else "a"
	var line: String = ["%s %s who %s.", "Think of him as %s %s: he %s.", "He's %s %s who %s."][at % 3] \
			% [_cap(a) if at % 3 == 0 else a, n, _turn(PLAYS[n], n, used)]
	return line if dna.size() < 2 else "%s Some %s in him too." % [line, " and ".join(PackedStringArray(dna.slice(1, 3)))]


## "He kicks straight and has safe hands.", and how the first of them stands
## beside the AFL when it stands high.
static func _good_line(best: Array, used: Dictionary) -> String:
	if best.is_empty():
		return ""
	var does := best.map(func(r): return _turn(DOES[r["key"]], str(r["key"]), used))
	var line := "He %s." % " and ".join(PackedStringArray(does))
	var word := _cap(str(PlayerProfile.ATTR_LABELS[best[0]["key"]]).to_lower())
	match str(best[0]["grade"]):
		"Elite":
			return "%s %s among the top tenth at his position in the AFL already." % [line, word]
		"Strong":
			return "%s %s that would hold up in the AFL now." % [line, word]
	return line


## The next way to say `key` that this article has not used, in turn.
static func _turn(ways: Array, key: String, used: Dictionary) -> String:
	var n := int(used.get(key, 0))
	used[key] = n + 1
	return str(ways[n % ways.size()])


## What his position is judged on (PlayerProfile.rated_on), against the AFL's
## men in his position: {"best": the two he stands highest in, each {"key",
## "grade"}, "worst": the key he stands lowest in when that is their bottom
## quarter, else ""}. A rating his DNA rests on is never the worst.
static func skills(p: Dictionary) -> Dictionary:
	var out := {"best": [], "worst": ""}
	if (p.get("attr", {}) as Dictionary).is_empty():
		return out
	var rows := PlayerProfile.rated_on(p).filter(func(k): return DOES.has(k)).map(func(k):
		var pct := PlayerProfile.percentile(p, str(k))
		return {"key": str(k), "grade": PlayerProfile.grade(pct), "pct": pct})
	rows.sort_custom(func(a, b):
		return a["pct"] > b["pct"] if a["pct"] != b["pct"] else str(a["key"]) < str(b["key"]))
	out["best"] = rows.slice(0, 2)
	var rests := []
	for d in PlayerDNA.of(p):
		rests.append_array(MadeUpDNA.rating_keys(PlayerDNA.name_of(d)))
	for i in range(rows.size() - 1, 1, -1):
		if float(rows[i]["pct"]) >= PlayerProfile.WEAK_SHARE:
			break
		if not rests.has(rows[i]["key"]):
			out["worst"] = rows[i]["key"]
			break
	return out


## s with its first letter capitalised.
static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)
