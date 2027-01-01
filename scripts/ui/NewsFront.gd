class_name NewsFront
extends RefCounted
## League news as a footy website's front page for the round (director,
## 2026-10-14: "make it look like website frontpage rather than a ticker feed").
##
## build() is the page's content, with no nodes: a lead story ranked by a fixed
## rule (rank()), a few secondary stories, and everything else grouped into
## briefs ("First AFL goals", "Injuries", "Tribunal and MRO", "Milestones").
## Every item of the round lands in exactly one place. fill() and mini() draw it.
## The items are the plain {year, when, kind, text} lines the game already keeps,
## so older saves read the same.

## The most secondary stories beside the lead.
const SECONDARY_MAX := 3
## A story needs this much weight to be a secondary headline; the rest are briefs.
const SECONDARY_MIN := 40
## A six-goal haul's weight; each goal more adds 7 (to 94 at twelve).
const HAUL_WEIGHT := 52
## How many rounds back front() looks to know last round's lead.
const LEAD_MEMORY := 6

## The first goals brief's key.
const _FIRST_GOAL := "first_goals"
## The milestones brief's key.
const _MILESTONE := "milestones"
## The injuries brief's key.
const _INJURY := "injuries"
## The tribunal and MRO brief's key.
const _MRO := "mro"
## Your club's brief's key.
const _YOURS := "yours"
## The around the league brief's key.
const _AROUND := "around"
## The briefs in the order they show.
const BRIEF_ORDER := [_FIRST_GOAL, _INJURY, _MRO, _MILESTONE, _YOURS, _AROUND]
## Each brief's title by key.
const BRIEF_TITLE := {
	_FIRST_GOAL: "First AFL goals", _INJURY: "Injuries", _MRO: "Tribunal and MRO",
	_MILESTONE: "Milestones", _YOURS: "Our club", _AROUND: "Around the league",
}
## The numbers 0 to 10 in words.
const WORDS := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]

static var _rx := {}
static var _codes := {}
## Players by name (NameInk), so names in plain lines wear their club's ink.
static var _names := {}


# ---------------------------------------------------------------------------
# Reading an item
# ---------------------------------------------------------------------------
## The compiled regex for key, compiled once from pattern.
static func _re(key: String, pattern: String) -> RegEx:
	if not _rx.has(key):
		var r := RegEx.new()
		r.compile(pattern)
		_rx[key] = r
	return _rx[key]


## Club code for a club's full name ("" when it is none).
static func code_of(club_name: String) -> String:
	if _codes.is_empty() or _codes.size() != GameDB.clubs.size():
		_codes = {}
		for code in GameDB.clubs:
			_codes[GameDB.club_name(str(code))] = str(code)
	return str(_codes.get(club_name, ""))


## n in words up to ten, else as digits.
static func _word(n: int) -> String:
	return WORDS[n] if n >= 0 and n < WORDS.size() else str(n)


## s with its first letter capitalised.
static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


## One item as a story: {kind, text, group, club, name, headline, standfirst,
## weight, mine}. `club` is the club the story is about (colours its headline).
static func story(item: Dictionary, my_club := "") -> Dictionary:
	var text := str(item.get("text", ""))
	var kind := str(item.get("kind", ""))
	var s := {"kind": kind, "text": text, "group": _AROUND, "club": "", "name": "",
			"headline": text, "standfirst": "", "weight": 25, "mine": false, "round": 0}
	var m: RegExMatch
	if kind == "game":
		m = _re("goals", "^(.+) kicked (\\d+) goals for (.+) against (.+)\\.$").search(text)
		if m != null:
			var n := int(m.get_string(2))
			# Bug bash 4: a six-goal haul led the page in half of all weeks. A
			# six or seven now sits under your match's story and the big
			# comebacks; nine and up lead over your own match.
			s.merge({"name": m.get_string(1), "club": code_of(m.get_string(3)), "weight": HAUL_WEIGHT + 7 * mini(n - 6, 6),
					"family": "haul",
					"headline": "%s bags %s against %s" % [m.get_string(1), _word(n), m.get_string(4)],
					"standfirst": "%s goals for %s." % [_cap(_word(n)), m.get_string(3)]}, true)
			return _mine(s, my_club)
		m = _re("disp", "^(.+) had (\\d+) disposals for (.+) against (.+)\\.$").search(text)
		if m != null:
			s.merge({"name": m.get_string(1), "club": code_of(m.get_string(3)), "weight": 45,
					"headline": "%s racks up %s" % [m.get_string(1), m.get_string(2)],
					"standfirst": "Disposals for %s against %s." % [m.get_string(3), m.get_string(4)]}, true)
			return _mine(s, my_club)
	elif kind == "milestone":
		m = _re("first", "^(.+) kicked his first AFL goal for (.+)\\.$").search(text)
		if m != null:
			s.merge({"group": _FIRST_GOAL, "name": m.get_string(1), "club": code_of(m.get_string(2)), "weight": 20,
					"headline": m.get_string(1), "standfirst": m.get_string(2)}, true)
			return _mine(s, my_club)
		s["group"] = _MILESTONE
		s["weight"] = 35
	elif kind == "injury":
		s["group"] = _INJURY
		m = _re("injury", "^(.+) \\((.+)\\) is out for (.+) with an? (.+)\\.$").search(text)
		if m != null:
			var wk := int(m.get_string(3).split(" ")[0])
			s.merge({"name": m.get_string(1), "club": code_of(m.get_string(2)), "weight": 40 + 3 * wk,
					"headline": "%s out for %s" % [m.get_string(1), m.get_string(3)],
					"standfirst": "%s will be without him: %s." % [m.get_string(2), m.get_string(4)]}, true)
			return _mine(s, my_club)
	elif kind == "mro":
		s["group"] = _MRO
		m = _re("sus", "^(.+) \\((.+)\\) has been suspended for (\\d+) match(?:es)? for (.+)\\.$").search(text)
		if m != null:
			var w := int(m.get_string(3))
			s.merge({"name": m.get_string(1), "club": code_of(m.get_string(2)), "weight": 50 + 4 * w,
					"headline": "%s suspended for %s" % [m.get_string(1), "a match" if w == 1 else "%s matches" % _word(w)],
					"standfirst": "%s lose him for %s." % [m.get_string(2), m.get_string(4)]}, true)
			return _mine(s, my_club)
		# "fined $1,000 by the MRO", or "by the Tribunal" before 2005 (TribunalFines.body).
		m = _re("fine", "^(.+) \\((.+)\\) was fined (?:\\$[\\d,]+ )?by (the MRO|the Tribunal) for (.+)\\.$").search(text)
		if m != null:
			s.merge({"name": m.get_string(1), "club": code_of(m.get_string(2)), "weight": 30,
					"headline": "%s fined" % m.get_string(1),
					"standfirst": "%s: cited by %s for %s." % [m.get_string(2), m.get_string(3), m.get_string(4)]}, true)
			return _mine(s, my_club)
	elif kind == "tribunal":
		s["group"] = _MRO
		s["weight"] = 45
	elif kind == "award":
		m = _re("award", "^(.+) \\((.+)\\) won the (.+) with (\\d+) (votes|goals)\\.$").search(text)
		if m != null:
			s.merge({"name": m.get_string(1), "club": code_of(m.get_string(2)),
					"weight": 90 if m.get_string(3) == "Brownlow Medal" else 80,
					"headline": "%s wins the %s" % [m.get_string(1), m.get_string(3)],
					"standfirst": "%s, with %s %s." % [m.get_string(2), m.get_string(4), m.get_string(5)]}, true)
			return _mine(s, my_club)
		s["weight"] = 75
	elif kind == "premiers":
		# A second sentence is the club's flag history (row 76).
		m = _re("prem", "^(.+) are the (\\d+) premiers\\.(?: (.+))?$").search(text)
		if m != null:
			var history := m.get_string(3)
			s.merge({"club": code_of(m.get_string(1)), "weight": 100,
					"headline": "%s are the %s premiers" % [m.get_string(1), m.get_string(2)],
					"standfirst": history if history != "" else "The flag is theirs."}, true)
			return _mine(s, my_club)
	elif kind == "league_story":
		# A round's big story (LeagueStories): its own headline and beats.
		var beats: Array = item.get("beats", []) if item.get("beats") is Array else []
		s.merge({"club": str(item.get("club", "")), "weight": int(item.get("weight", 45)),
				"headline": str(item.get("headline", text)), "standfirst": " ".join(PackedStringArray(beats)),
				"short": str(beats[0]) if not beats.is_empty() else "",
				"group": _INJURY if str(item.get("angle", "")) == "injury" else _AROUND}, true)
		return _mine(s, my_club)
	elif kind == "almanac_story":
		# The season wrap's front item: the first sentence
		# of the story of the season.
		s.merge({"club": my_club, "weight": 80, "headline": text,
				"standfirst": "The story of the season is in the club almanac."}, true)
		s["mine"] = true
		return s
	elif kind == "draft_class":
		# A draft class gets its name, or its lasting one (DraftClasses): the item carries both halves.
		s.merge({"weight": int(item.get("weight", 60)), "headline": str(item.get("headline", text)),
				"standfirst": str(item.get("standfirst", ""))}, true)
		return s
	elif kind == "club_era":
		# A club's great, terrible or near-miss years get a name, or end (ClubEras): the item carries both halves.
		s.merge({"club": str(item.get("club", "")), "weight": int(item.get("weight", 60)),
				"headline": str(item.get("headline", text)), "standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == HallOfFame.NEWS_KIND:
		# The Australian Football Hall of Fame: who went in, and who missed out.
		s.merge({"club": str(item.get("club", "")), "weight": int(item.get("weight", 60)),
				"headline": str(item.get("headline", text)), "standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == "match_story":
		# Your match's hero: "<headline>. <hero>: <his game>."
		m = _re("hero", "^((.+) stars as (.+?) (?:beat|and) .+?)\\. (.+)$").search(text)
		if m != null:
			s.merge({"name": m.get_string(2), "club": code_of(m.get_string(3)), "weight": 62, "family": "hero",
					"headline": m.get_string(1), "standfirst": m.get_string(4)}, true)
			s = _mine(s, my_club)
			s["mine"] = true
			return s
	elif kind == "media":
		# GameState writes "Post-match: '<answer>' <after-line>", or "Post-match,
		# on <player>: ..." when the answer says "him": the answer is the headline.
		m = _re("media", "^Post-match(?:, on (.+?))?: '(.*?)'(?: .*)?$").search(text)
		var on := m.get_string(1) if m != null else ""
		s.merge({"club": my_club, "weight": 66, "mine": true, "name": on,
				"headline": "“%s”" % (m.get_string(2) if m != null else text),
				"standfirst": ("Your word on %s after the match." % on) if on != "" else "Your word after the match."}, true)
		return s
	elif kind == "board":
		s.merge({"club": my_club, "weight": 75, "mine": true, "standfirst": "From our board."}, true)
		return s
	elif kind in ["club", "captaincy", "achievement"] and not rivals_named(text, my_club).is_empty():
		# The same kinds carry the rest of the league too: a line about other clubs is theirs.
		var theirs := rivals_named(text, my_club)
		s.merge({"club": str(theirs[0]) if theirs.size() == 1 else "", "weight": 30}, true)
		return s
	elif kind in ["club", "captaincy", "coaching", "achievement"]:
		# Your own club's business, told as yours.
		s.merge({"group": _YOURS, "club": my_club, "weight": 30, "mine": true}, true)
		return s
	elif kind == "old_assistant":
		# One who worked for you is a rival's senior coach (OldAssistants.top_jobs).
		s.merge({"club": str(item.get("club", "")), "weight": 70, "headline": str(item.get("headline", text)),
				"standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == Nemesis.NEWS_KIND:
		# Your nemesis (Nemesis.gd): his headline and what he had to say.
		s.merge({"club": str(item.get("club", "")), "weight": 74, "headline": str(item.get("headline", text)),
				"standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == Standoffs.KIND:
		# A star who won't train until he is paid (Standoffs): what he did, or what a journalist makes of it.
		s.merge({"club": str(item.get("club", "")), "name": str(item.get("name", "")), "weight": 72, "headline": str(item.get("headline", text)),
				"standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == OldPlayers.NEWS_KIND:
		# One who played for you has a coaching job, or wants one of yours (OldPlayers).
		s.merge({"club": str(item.get("club", "")), "weight": 70, "headline": str(item.get("headline", text)),
				"standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == Presidents.KIND:
		# A president, yours or a rival's (Presidents): the first sentence is the headline.
		var told := text.split(". ", true, 1)
		s.merge({"headline": str(told[0]).trim_suffix("."), "standfirst": str(told[1]) if told.size() > 1 else ""}, true)
		if Presidents.is_rivals_news(text):
			s["weight"] = 35
			return s
		s.merge({"group": _YOURS, "club": my_club, "weight": 76, "mine": true}, true)
		return s
	elif kind == ClubRivals.KIND:
		# Two clubs are rivals now, or a star has gone to his club's rival (ClubRivals).
		s.merge({"club": str(item.get("club", "")), "weight": 82 if bool(item.get("mine", false)) else 58,
				"headline": str(item.get("headline", text)), "standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == "medical":
		# The concussion medical panel sat (MedicalPanel): the item carries who and how it went.
		var who := str(item.get("name", ""))
		var ok := bool(item.get("cleared", false))
		s.merge({"group": _INJURY, "club": str(item.get("club", "")), "name": who, "weight": 55 if ok else 85,
				"standfirst": text}, true)
		if who != "":
			s["headline"] = ("Medical panel clears %s" % who) if ok else ("Medical panel ends %s's career" % who)
		return _mine(s, my_club)
	elif kind == "ground":
		# A ground's new name for the season (GameState._ground_rename_news).
		if str(item.get("old", "")) != "" and str(item.get("new", "")) != "":
			s["headline"] = "%s becomes %s" % [str(item["old"]), str(item["new"])]
			s["standfirst"] = text
		s.merge({"club": str(item.get("club", "")), "weight": 40}, true)
		return _mine(s, my_club)
	elif kind == "rumour":
		# The papers link a player to a club (TradeRumours); the words name who says so. It runs
		# over a six-goal haul and under our own match, and never leads two weeks running.
		s.merge({"club": str(item.get("club", "")), "weight": 56, "family": "rumour", "headline": str(item.get("headline", text)),
				"standfirst": str(item.get("words", ""))}, true)
		s = _mine(s, my_club)
		if my_club != "" and str(item.get("to", "")) == my_club:
			s["weight"] = int(s["weight"]) + 8
		return s
	elif kind == DraftPreview.KIND:
		# The draft preview: its headline here, the article itself under the stories (_preview).
		s.merge({"weight": 68, "headline": str(item.get("headline", text)), "standfirst": str(item.get("standfirst", ""))}, true)
		return s
	elif kind == LifetimeKid.KIND:
		# The once-in-a-lifetime kid (LifetimeKid): a rumour a year, then his name on draft night.
		s.merge({"club": str(item.get("club", "")), "weight": 90 if item.has("club") else 66,
				"headline": str(item.get("headline", text)), "standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == Documentary.KIND:
		# The documentary crew (Documentary): who she is filming, a scene cut, and the show going on TV.
		s.merge({"club": str(item.get("club", "")), "weight": int(item.get("weight", 60)),
				"headline": str(item.get("headline", text)), "standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == "trade":
		s["weight"] = 35
	elif kind == "own_prospect":
		# The prospect you created (row 64): his club colours the headline.
		s.merge({"club": str(item.get("club", "")), "weight": 70,
				"standfirst": "The player you created."}, true)
		return _mine(s, my_club)
	elif kind == GreatNumbers.NEWS_KIND:
		# A club great's old number: who has it, or that it is back on the peg.
		s.merge({"club": str(item.get("club", "")), "weight": int(item.get("weight", 40)),
				"headline": str(item.get("headline", text)), "standfirst": str(item.get("standfirst", ""))}, true)
		return _mine(s, my_club)
	elif kind == PlayerBooks.NEWS_KIND:
		# A retired player's book about the coach he had (PlayerBooks): yours leads the pre-season.
		var yours := bool(item.get("mine", false))
		s.merge({"club": str(item.get("club", "")), "weight": 80 if yours else 45, "mine": yours, "headline": str(item.get("headline", text)),
				"standfirst": str(item.get("standfirst", ""))}, true)
		return s
	elif kind == "trade_verdict":
		# The papers judge an old trade of yours (TradeVerdicts): under the flag and the Brownlow,
		# over the season's other awards. Yours even at a club you have left.
		s.merge({"club": str(item.get("club", "")), "weight": 84, "mine": true, "headline": str(item.get("headline", text)),
				"standfirst": str(item.get("standfirst", ""))}, true)
		return s
	elif kind == PassedOn.KEY:
		# A star you passed on in a draft, or one another club left for you (PassedOn): under the trade verdict.
		s.merge({"club": str(item.get("club", "")), "weight": 82, "mine": true, "headline": str(item.get("headline", text)),
				"standfirst": str(item.get("standfirst", ""))}, true)
		return s
	return s


## The other clubs a line is about, by code: those it names, when it neither names ours nor speaks for
## us ("our", "we"). Empty when the line is ours.
static func rivals_named(text: String, my_club: String) -> Array:
	if my_club == "" or _re("ours", "(?i)\\b(we|us|our|you|your)\\b").search(text) != null:
		return []
	code_of("")
	# The longest names first, each taken out once found: "North Melbourne" is not Melbourne.
	var names := _codes.keys()
	names.sort_custom(func(a, b): return str(a).length() > str(b).length())
	var left := text
	var out := []
	for n in names:
		if str(n) == "" or not left.contains(str(n)):
			continue
		if str(_codes[n]) == my_club:
			return []
		out.append(str(_codes[n]))
		left = left.replace(str(n), "")
	return out


## Marks a story about your club as yours and raises its weight by 8.
static func _mine(s: Dictionary, my_club: String) -> Dictionary:
	if my_club != "" and str(s["club"]) == my_club:
		s["mine"] = true
		s["weight"] = int(s["weight"]) + 8
	return s


## The lead-story rule: highest weight first; equal weights keep the feed's own
## order (the newest first), so the same round always gives the same page.
static func rank(stories: Array) -> Array:
	var idx: Array = range(stories.size())
	idx.sort_custom(func(a, b) -> bool:
		var wa := int((stories[a] as Dictionary)["weight"])
		var wb := int((stories[b] as Dictionary)["weight"])
		return wa > wb or (wa == wb and a < b))
	var out := []
	for i in idx:
		out.append(stories[i])
	return out


# ---------------------------------------------------------------------------
# The page
# ---------------------------------------------------------------------------
## Items of the newest round: those sharing the first item's year and label.
static func latest_round(items: Array) -> Array:
	if items.is_empty():
		return []
	var out := []
	var first: Dictionary = items[0]
	for it in items:
		if int(it.get("year", 0)) == int(first.get("year", 0)) and str(it.get("when", "")) == str(first.get("when", "")):
			out.append(it)
		else:
			break
	return out


## The whole feed in rounds, newest first: [[items of a round], ...].
static func rounds(items: Array) -> Array:
	var out := []
	var rest := items
	while not rest.is_empty():
		var r := latest_round(rest)
		out.append(r)
		rest = rest.slice(r.size())
	return out


## {dateline, lead, secondary: [story], briefs: [{key, title, entries: [story]}], count}.
## `prev_lead` is last round's lead story ({} for none): the same headline never
## leads twice running, and a goal haul doesn't follow a goal haul (nor your
## match's hero your match's hero) as the lead while another story is big
## enough to lead instead (bug bash 4).
static func build(items: Array, my_club := "", prev_lead := {}) -> Dictionary:
	var page := {"dateline": "", "lead": {}, "secondary": [], "briefs": [], "count": items.size()}
	if items.is_empty():
		return page
	var first: Dictionary = items[0]
	page["dateline"] = "%d  %s" % [int(first.get("year", 0)), str(first.get("when", ""))]
	var stories := []
	for it in items:
		stories.append(story(it, my_club))
	var ranked := rank(stories)
	if not prev_lead.is_empty():
		for i in range(ranked.size()):
			var st: Dictionary = ranked[i]
			if int(st["weight"]) < SECONDARY_MIN:
				break
			if not _repeats_lead(st, prev_lead):
				if i > 0:
					ranked.remove_at(i)
					ranked.insert(0, st)
				break
	page["lead"] = ranked[0]
	var taken := {0: true}
	var side := []
	for i in range(1, ranked.size()):
		if side.size() >= SECONDARY_MAX:
			break
		var st: Dictionary = ranked[i]
		if int(st["weight"]) >= SECONDARY_MIN and str(st["group"]) != _FIRST_GOAL:
			side.append(st)
			taken[i] = true
	page["secondary"] = side
	var groups := {}
	for i in range(ranked.size()):
		if taken.has(i):
			continue
		var g := str(ranked[i]["group"])
		if not groups.has(g):
			groups[g] = []
		groups[g].append(ranked[i])
	var briefs := []
	for key in BRIEF_ORDER:
		if groups.has(key):
			briefs.append({"key": key, "title": BRIEF_TITLE[key], "entries": groups[key]})
	page["briefs"] = briefs
	return page


## True when the story has the same headline or family as the previous lead.
static func _repeats_lead(st: Dictionary, prev: Dictionary) -> bool:
	if str(st["headline"]) == str(prev.get("headline", "")):
		return true
	var fam := str(st.get("family", ""))
	return fam != "" and fam == str(prev.get("family", ""))


## The newest round's page, knowing the leads of the rounds before it, so a
## lead is not repeated from one week to the next.
static func front(items: Array, my_club := "") -> Dictionary:
	var rs := rounds(items).slice(0, LEAD_MEMORY)
	var prev := {}
	var page := {}
	for i in range(rs.size() - 1, -1, -1):
		page = build(rs[i], my_club, prev)
		prev = page["lead"]
	return page if not rs.is_empty() else build([], my_club)


## Every story on a page, lead first (the count test and the hub card use it).
static func all_stories(page: Dictionary) -> Array:
	var out := []
	if not (page["lead"] as Dictionary).is_empty():
		out.append(page["lead"])
	out.append_array(page["secondary"])
	for b in page["briefs"]:
		out.append_array(b["entries"])
	return out


## This season's draft preview, the newest there is, or {}: it stays on the page after its own round,
## as long as the feed holds it.
static func preview_of(items: Array) -> Dictionary:
	for it in items:
		if int(it.get("year", 0)) != int((items[0] as Dictionary).get("year", 0)):
			break
		if str(it.get("kind", "")) == DraftPreview.KIND and it.get("picks") is Array:
			return it
	return {}


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------
## A club's ink on `surface` (the lead's club-tinted panel reads it lifted).
static func _ink(code: String, surface := UiKit.AUTO_COLOUR) -> Color:
	return UiKit.club_ink(code, surface) if code != "" else UiKit.TEXT


## The story's headline label, in its club's ink, or with names coloured when it has no one subject.
static func _headline(st: Dictionary, fs: int, surface := UiKit.AUTO_COLOUR) -> Control:
	var l: Control
	if str(st["name"]) == "" and str(st["club"]) == "":
		l = NameInk.label(str(st["headline"]), _names, fs, UiKit.TEXT, true)
	else:
		l = UiKit.lbl(str(st["headline"]), fs, _ink(str(st["club"]), surface), true)
	l.name = "Headline"
	return l


## The small "Our club" tag.
static func _yours_tag() -> Label:
	var t := UiKit.lbl("Our club", UiKit.FINE, UiKit.EMPH, true)
	t.name = "YoursTag"
	return t


## A story on its club's card; big=true for the lead, whose caller draws the card.
## `short`: the hub's card, where a multi-beat story shows its first beat only.
## `bare`: the words alone, for where there is no room for a card.
static func _story_block(st: Dictionary, big: bool, short := false, bare := false) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "Lead" if big else "Story"
	# The lead sits on its club's tinted panel (_wash); its club ink reads there.
	var surface := _wash(str(st["club"])) if big and str(st["club"]) != "" else UiKit.AUTO_COLOUR
	# The lead's crest and club name say whose it is, and so does a rival's own card.
	if bool(st["mine"]) and not big and str(st["club"]) in ["", GameState.my_club]:
		v.add_child(_yours_tag())
	if str(st["club"]) != "" and big:
		var head := UiKit.hbox(UiKit.GAP)
		head.add_child(UiKit.club_marker(str(st["club"]), 34.0))
		head.add_child(UiKit.line(GameDB.club_name(str(st["club"])), UiKit.NAME, _ink(str(st["club"]), surface), true))
		v.add_child(head)
	# On the hub the lead stays under the page's own section heads.
	v.add_child(_headline(st, (UiKit.HEADING if short else UiKit.H1) if big else UiKit.NAME, surface))
	var stand := str(st.get("short", "")) if short and str(st.get("short", "")) != "" else str(st["standfirst"])
	if stand != "":
		v.add_child(NameInk.label(stand, _names, UiKit.SECONDARY if big else UiKit.SMALL, UiKit.TEXT))
	if str(st["club"]) == "" or big or bare:
		return v
	return UiKit.club_section_body(str(st["club"]), v, UiKit.club_ink(str(st["club"])))


## A brief: its title, a rule and its rows (first goals in columns, three across when wide).
static func _brief_block(b: Dictionary, wide: bool) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "Brief_" + str(b["key"])
	v.add_child(UiKit.section(str(b["title"])))
	if str(b["key"]) == _FIRST_GOAL:
		# Names and clubs in columns, so fifteen of them read as a list, not a column.
		var g := GridContainer.new()
		g.columns = 3 if wide else 1
		g.add_theme_constant_override("h_separation", UiKit.Space.COLUMN)
		g.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
		for st in b["entries"]:
			var r := _brief_row(st, str(b["key"]))
			r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g.add_child(r)
		v.add_child(g)
		return v
	for st in b["entries"]:
		v.add_child(_brief_row(st, str(b["key"])))
	return v


## A brief's row: for a first goal the club's guernsey, the name and club; otherwise the story's
## line.
static func _brief_row(st: Dictionary, key: String) -> Control:
	var club := str(st["club"])
	if key == _FIRST_GOAL and club != "":
		var h := UiKit.hbox(UiKit.Space.CLOSE)
		h.name = "BriefRow"
		h.add_child(UiKit.club_marker(club, 20.0))
		h.add_child(UiKit.line(str(st["name"]), UiKit.SECONDARY, _ink(club), true))
		h.add_child(UiKit.line(GameDB.club_short(club), UiKit.SECONDARY, UiKit.TEXT))
		return h
	var row := UiKit.vbox(0)
	row.name = "BriefRow"
	var t := str(st["headline"]) if str(st["standfirst"]) != "" else str(st["text"])
	var l: Control
	if str(st["name"]) != "":
		l = UiKit.lbl(t, UiKit.SECONDARY, _ink(club), true)
	else:
		# With a line under it, it is that story's headline.
		l = NameInk.label(t, _names, UiKit.SECONDARY, UiKit.TEXT, str(st["standfirst"]) != "")
	row.add_child(l)
	if str(st["standfirst"]) != "" and key != _FIRST_GOAL:
		row.add_child(NameInk.label(str(st["standfirst"]), _names, UiKit.SMALL, UiKit.TEXT))
	return row


## One round as a front page into `body`. `wide` lays it out in columns.
## `now` dates the page by the week the coach is in ("1990  Round 1"); empty
## keeps the newest story's own date ("Off-season").
static func fill(body: Container, items: Array, my_club: String, wide: bool, names := {}, now := "") -> void:
	_names = names
	# The front page is the newest round; older rounds go under "Earlier" below.
	var page := front(items, my_club)
	if now != "":
		page["dateline"] = now
	var head := UiKit.hbox(UiKit.GAP)
	var title := UiKit.heading("League news", UiKit.H1)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(title)
	var date := UiKit.lbl(str(page["dateline"]), UiKit.NAME, UiKit.MUTED)
	date.name = "Dateline"
	date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(date)
	body.add_child(head)
	body.add_child(UiKit.rule())
	if (page["lead"] as Dictionary).is_empty():
		return
	var lead_panel := UiKit.panel(_wash(str(page["lead"]["club"])), UiKit.Space.COLUMN)
	lead_panel.name = "LeadStory"
	lead_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lead_panel.add_child(_story_block(page["lead"], true))
	var side := UiKit.vbox(UiKit.Space.ROOM)
	side.name = "SecondaryStories"
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in page["secondary"]:
		var block := _story_block(st, false)
		if str(st["club"]) != "":
			side.add_child(block)
			continue
		# A story about no one club has no card of its own.
		var card := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
		card.add_child(block)
		side.add_child(card)
	var preview := preview_of(items)
	var long_one: Control = null
	var blocks := []
	for b in page["briefs"]:
		var blk := _brief_block(b, wide)
		blk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if wide and str(b["key"]) == _FIRST_GOAL:
			long_one = blk  # the long list goes where there is room for it
		else:
			blocks.append([blk, _depth(b["entries"])])
	if wide:
		# Two columns that each end where their own stories end: the lead and
		# some briefs on the left, the secondary stories and the rest on the right.
		# With nothing for the right, the lead takes the whole width.
		var cols := UiKit.hbox(UiKit.Space.GUTTER)
		var left := UiKit.vbox(UiKit.Space.COLUMN)
		var right := UiKit.vbox(UiKit.Space.COLUMN)
		for c in [left, right]:
			(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(c as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		left.size_flags_stretch_ratio = 1.4
		right.size_flags_stretch_ratio = 1.0
		lead_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		left.add_child(lead_panel)
		if not page["secondary"].is_empty():
			right.add_child(side)
		# Each brief goes under the shorter column, so neither ends far above the other.
		var deep := [LEAD_DEPTH, 0.0]
		for st in page["secondary"]:
			deep[1] += STORY_DEPTH
		for b in blocks:
			var at := 0 if deep[0] <= deep[1] else 1
			(left if at == 0 else right).add_child(b[0])
			deep[at] += float(b[1])
		# A list of first goals that fits beside the longer column fills the shorter one's foot, two
		# across; a longer one takes the whole row under both.
		if long_one != null:
			var goals := (long_one.get_child(1) as GridContainer)
			var short := 0 if deep[0] <= deep[1] else 1
			if absf(deep[0] - deep[1]) >= HEAD_DEPTH + ceilf(goals.get_child_count() / 2.0) - 1.0:
				goals.columns = 2
				(left if short == 0 else right).add_child(long_one)
				long_one = null
		cols.add_child(left)
		if right.get_child_count() > 0:
			cols.add_child(right)
		else:
			right.free()
		body.add_child(cols)
		if not preview.is_empty():
			body.add_child(_preview(preview, true))
		if long_one != null:
			body.add_child(long_one)
	else:
		body.add_child(lead_panel)
		if not page["secondary"].is_empty():
			body.add_child(side)
		if not preview.is_empty():
			body.add_child(_preview(preview, false))
		for b in blocks:
			body.add_child(b[0])
	# Earlier rounds: the same grouping, as plain lines under a dateline.
	var older := rounds(older_items(items))
	if not older.is_empty():
		body.add_child(UiKit.lbl("Earlier", UiKit.H2, UiKit.TEXT, true))
		for r in older:
			var pg := build(r, my_club)
			body.add_child(UiKit.lbl(str(pg["dateline"]), UiKit.SECONDARY, UiKit.EMPH, true))
			for st in all_stories(pg):
				body.add_child(_earlier_line(st))


## About how deep the page's parts stand on a wide screen, in lines: the lead, another story's card
## and a brief's heading with the space over it. They only choose a column (fill).
const LEAD_DEPTH := 6.0
const STORY_DEPTH := 4.5
const HEAD_DEPTH := 3.0


## About how deep a brief of `entries` stands, in lines: its heading, then a line for each and two
## more for one with something under its headline.
static func _depth(entries: Array) -> float:
	var out := HEAD_DEPTH
	for st in entries:
		out += 3.0 if str(st["standfirst"]) != "" else 1.5
	return out


## The items before the latest round's.
static func older_items(items: Array) -> Array:
	return items.slice(latest_round(items).size())


## An earlier story's line, in its club's ink when it names a player.
static func _earlier_line(st: Dictionary) -> Control:
	var row := UiKit.vbox(0)
	row.name = "EarlierLine"
	var named := str(st["name"]) != ""
	var t := str(st["headline"]) if str(st["standfirst"]) != "" else str(st["text"])
	if named:
		row.add_child(UiKit.lbl(t, UiKit.SECONDARY, _ink(str(st["club"])), true))
	else:
		row.add_child(NameInk.label(t, _names, UiKit.SECONDARY, UiKit.TEXT))
	return row


## The draft preview as an article: who wrote it, then his picks in order, each a card with its
## number, the player, who he is and his bio. `wide`: the first half beside the second.
static func _preview(item: Dictionary, wide: bool) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "DraftPreview"
	v.add_child(UiKit.section_row("The top %d, in order" % (item["picks"] as Array).size(), "By %s" % str(item.get("by", ""))))
	var cols := UiKit.hbox(UiKit.Space.COLUMN)
	v.add_child(cols)
	var picks: Array = item["picks"]
	var each := ceili(picks.size() / 2.0) if wide else picks.size()
	for i in picks.size():
		if i % each == 0:
			var col := UiKit.vbox(UiKit.GAP)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			cols.add_child(col)
		cols.get_child(-1).add_child(_preview_pick(i + 1, picks[i]))
	return v


## One pick of the draft preview, in his position's colour.
static func _preview_pick(number: int, pick: Dictionary) -> Control:
	var ink: Color = UiKit.ROLE_COLOUR.get(str(pick.get("role", "")), UiKit.TEXT)
	var card := UiKit.card(ink, UiKit.Space.PAD)
	card.name = "PreviewPick_%d" % number
	var row := UiKit.hbox(UiKit.Space.PAD)
	card.add_child(row)
	var n := UiKit.figure(str(number), UiKit.RATING)
	n.name = "PickNumber"
	n.custom_minimum_size.x = UiKit.px(38.0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(n)
	var says := UiKit.vbox(UiKit.Space.TIGHT)
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(says)
	var who := UiKit.lbl(str(pick.get("name", "")), UiKit.NAME, UiKit.TEXT, true)
	who.name = "PickName"
	says.add_child(who)
	var facts := UiKit.lbl(str(pick.get("facts", "")), UiKit.SECONDARY, ink, true)
	facts.name = "PickFacts"
	says.add_child(facts)
	var bio := UiKit.lbl(str(pick.get("bio", "")), UiKit.BODY, UiKit.TEXT)
	bio.name = "PickBio"
	says.add_child(bio)
	return card


## A story card's background: tinted by the club's ink, or the panel colour for no club.
static func _wash(club: String) -> Color:
	if club == "":
		return UiKit.PANEL
	return UiKit.tinted("story", UiKit.club_ink(club))


## The hub's small front page: the lead and up to three more headlines, the
## whole card one tap (the button named NewsMore sits behind the words).
static func mini(items: Array, my_club: String, on_open: Callable, names := {}, now := "", fits := false) -> Control:
	_names = names
	var page := front(items, my_club)
	if now != "":
		page["dateline"] = now
	var card := MarginContainer.new()
	card.name = "NewsCard"
	# The whole card is one tap: names in it are inked but open nothing (NameInk).
	card.set_meta(NameInk.NO_LINKS, true)
	var tap := Button.new()
	tap.name = "NewsMore"
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.custom_minimum_size = Vector2(0, 44)
	tap.pressed.connect(on_open)
	card.add_child(tap)
	var v := UiKit.vbox(UiKit.GAP)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	# "2027  Round 7", or the round alone where the two don't fit beside the heading.
	var top := UiKit.section_row("League news", str(page["dateline"]), str(page["dateline"]).get_slice("  ", 1))
	var d := top.find_child("Side", true, false) as Label
	d.name = "Dateline"
	var more := UiKit.chevron()
	more.size_flags_vertical = Control.SIZE_SHRINK_END
	d.get_parent().add_child(more)
	v.add_child(top)
	# In a page that holds the week in one view, as many stories as there is room for.
	var stories: Container = v
	if fits:
		stories = UiParts.FitRows.new(UiKit.Space.PAD)
		v.add_child(stories)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not (page["lead"] as Dictionary).is_empty():
		var lead := UiKit.panel(_wash(str(page["lead"]["club"])), UiKit.Space.PAD)
		lead.add_child(_story_block(page["lead"], true, true))
		stories.add_child(lead)
		for st in page["secondary"]:
			stories.add_child(_story_block(st, false, true))
		# Too little room for the lead's own panel: its headline as the others stand.
		if fits:
			(stories as UiParts.FitRows).brief(_story_block(page["lead"], false, true, true))
	_ignore_mouse(v)
	return card


## Makes n and every control under it ignore the mouse.
static func _ignore_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse(c)
