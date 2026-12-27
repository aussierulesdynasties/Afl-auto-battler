class_name ClubTrophies
extends RefCounted
## A club's trophies, opened from its page (director, 2026-11-06: "Trophies ->
## club page"; rulings 118 and 118a). Every club has them; only what this save
## recorded is shown, never guessed.
##
## They stand in timber cabinets (Cabinet): cups and statues on the shelves, medals hung
## over them, and on the front of the shelf what each is and its year. A place nothing has
## filled yet is drawn as one, the honour's outline on the boards.
##
## Your club: your time there. Three groups, kept apart: the club's honours
## (premierships, minor premierships, its achievement), your players' honours
## (each player, his awards under him), and your own seasons in charge.
## Another club: its premierships and its players' league honours in the
## seasons of this career, after the flags it won before it. A filter shows
## one kind of honour.
##
## Tenure: a coach stays with the club he starts a career at (the sack ends
## the career), and every honour roll entry records the club you coached
## that season. Only entries for your club count, and the honour roll holds
## only seasons played in this save, so nothing from before your time is ever
## credited. What an older save didn't record is said plainly, never filled in.

## How tall an honour stands, on a phone and on a wide screen (px): the club's own, a
## player's, and a place still empty.
const CLUB_TALL := [124.0, 140.0]
const PLAYER_TALL := [104.0, 118.0]
const EMPTY_TALL := [58.0, 66.0]
## How tall the club's own places stand on a wide screen while your time there has won neither: in the
## first season, when the whole sheet shows at once, and after it, beside your seasons and achievements.
const BARE_TALL := [92.0, 190.0]
## From this height a flag's year reads whole beside its cup. Under it only the shelf says it.
const YEAR_FROM := 120.0
## A premiership's width as a share of its height: the flag, and the cup standing before it.
const PAIR_W := 1.32
## An honour's own width as a share of its height. The pictures are squares with room at
## the sides, which on a shelf would stand them apart.
const SHARE := {"league_bnf_medal": 0.64, "leading_goalkicker_medal": 0.77, "rising_star": 0.44,
		"coaches_award": 0.34, "club_bnf": 0.7, "all_australian": 0.92, "minor_premiership": 0.77}
## The shelf's lip, clear over the words on its front, and the clear space under them (px).
const LIP := 7
const UNDER := 6
## The largest an honour's art is drawn on its sheet (px), and as a share of the window's height.
const SHEET_ART := 280.0
const SHEET_TALL := 0.42
## The honour sheet's widest (px).
const SHEET_MAX_W := 480.0
## The trophies sheet's widest (ClubPage.open_trophies): your club's, its seasons beside the
## cabinets, and another club's.
const ROOM_W := [1120.0, 780.0]
## From this width your seasons stand beside the club's cabinet, in a column between these widths.
const WIDE := 900.0
const SIDE_W := [330.0, 400.0]
## The most seasons (this one apart) that leave room for the achievements under them there.
const FEW := 2
## The honours a player can win, as the honour roll stores them: the entry's
## key, the art's id, the honour's name, the count's key and its unit.
const PLAYER_HONOURS := [
	["brownlow", "league_bnf_medal", "Brownlow Medal", "votes", "vote"],
	["coleman", "leading_goalkicker_medal", "Coleman Medal", "goals", "goal"],
	["rising_star", "rising_star", "Rising Star", "", ""],
	["norm_smith", "norm_smith_medal", "Norm Smith Medal", "", ""],
	["golden_fist", "golden_fist", Awards.GOLDEN_FIST, "", ""],
	["coaches_award", "coaches_award", "Coaches Award", "coaches", "vote"],
	["my_bf", "club_bnf", "Best and fairest", "bf", "best and fairest vote"],
]
## Kept for your club alone: its best and fairest and its All-Australians.
const MINE_ONLY := ["my_bf", "all_australian", "minor_premiership"]
## A final's name by the first two letters of its tag.
const FINALS := {"WC": "Wildcard round", "QF": "Qualifying final", "EF": "Elimination final",
		"SF": "Semi final", "PF": "Preliminary final", "GF": "Grand Final"}
## Every kind of honour, in the filter's order: its key and its name.
const AWARD_KINDS := [
	["premiership", "Premierships"],
	["minor_premiership", "Minor premierships"],
	["brownlow", "Brownlow Medal"],
	["coleman", "Coleman Medal"],
	["all_australian", "All-Australian"],
	["rising_star", "Rising Star"],
	["norm_smith", "Norm Smith Medal"],
	["golden_fist", Awards.GOLDEN_FIST],
	["coaches_award", "Coaches Award"],
	["my_bf", "Best and fairest"],
]
## The honour kinds the club holds, not a player.
const CLUB_KINDS := ["premiership", "minor_premiership"]

## The one kind of honour the room shows (director, 2026-10-08: a long save's
## room "might get really massive"), or "" for all of them.
static var award_filter := ""


## The trophies of `code`. `rebuild` lays them out afresh (the filter changed).
static func build(host: Control, code: String, rebuild: Callable) -> Control:
	var v := UiKit.vbox(UiKit.Space.LOOSE)
	v.name = "ClubTrophies"
	var mine := code == GameState.my_club
	var wide := UiKit.view_width(host) >= WIDE
	var seasons := tenure() if mine else seasons_of_career()
	var in_progress := mine and _in_progress()
	var first := career_start()
	if mine:
		first = int(seasons[0]["year"]) if not seasons.is_empty() else GameState.season_year
	var kinds := kinds_won(seasons, code)
	if not kinds.has(award_filter):
		award_filter = ""
	# A wide screen: your seasons stand beside the club's cabinet, and your players' runs the
	# whole way across under both (beside your seasons while the filter shows one kind). A
	# phone, and another club: one column.
	var inside := minf(UiKit.view_width(host) - 24.0, float(ROOM_W[0 if mine else 1])) - 2.0 * UiKit.Space.COLUMN
	var side := clampf(inside * 0.37, float(SIDE_W[0]), float(SIDE_W[1])) if wide and mine else 0.0
	var across := side > 0.0 and award_filter == ""
	var intro: Label = null
	if mine:
		var count := seasons.size() + (1 if in_progress else 0)
		# The page's one headline fact, in your colour where it reads.
		intro = UiKit.lbl("Your time at %s: %d %s, from %d." % [GameDB.club_name(code), count,
				"season" if count == 1 else "seasons", first], UiKit.BODY, StatsSide.mine_ink(), true)
		intro.name = "TrophiesTenure"
		intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		intro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# It shares its line with the filter; with nothing to filter yet it heads your seasons where
	# they stand on their own, and the cabinets move up.
	var top: BoxContainer = UiKit.hbox(UiKit.Space.COLUMN) if wide else UiKit.vbox(UiKit.GAP)
	var heads := side > 0.0 and kinds.size() <= 1
	if intro != null and (heads or not wide):
		StatsSide.balance(intro, side if heads else inside, UiKit.BODY)
	if intro != null and not heads:
		top.add_child(intro)
	if kinds.size() > 1:
		top.add_child(_filter(kinds, code, wide, rebuild))
	if top.get_child_count() > 0:
		v.add_child(top)
	else:
		top.free()
	var won := UiKit.vbox(UiKit.Space.LOOSE)
	won.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if award_filter == "" or CLUB_KINDS.has(award_filter):
		won.add_child(_club_honours(host, seasons, code, first, wide))
	var men: Control = null
	if award_filter == "" or not CLUB_KINDS.has(award_filter):
		men = _player_honours(host, seasons, code, kinds,
				inside - (side + UiKit.Space.SPREAD if side > 0.0 and not across else 0.0), wide)
		if not across:
			won.add_child(men)
	if not mine:
		v.add_child(won)
		return v
	var yours := UiKit.vbox(UiKit.Space.LOOSE)
	yours.add_child(_tenure_table(seasons, in_progress, intro if heads else null))
	if side > 0.0:
		var page := UiKit.hbox(UiKit.Space.SPREAD)
		yours.custom_minimum_size.x = side
		page.add_child(won)
		page.add_child(yours)
		v.add_child(page)
	else:
		v.add_child(won)
		v.add_child(yours)
	if across:
		v.add_child(men)
	# Under a short run of seasons there is room for the achievements; a long one sends them
	# to the foot of the sheet.
	var foot := across and seasons.size() > FEW
	var ach := _achievement(seasons, foot, inside if foot or side <= 0.0 else side) if award_filter == "" else null
	if ach != null:
		(v if foot else yours).add_child(ach)
	return v


## Every completed season of this career, oldest first (the honour roll).
static func seasons_of_career() -> Array:
	var out: Array = GameState.honour_roll.duplicate()
	out.sort_custom(func(a, b): return int(a["year"]) < int(b["year"]))
	return out


## The first season of this career: the honour roll holds nothing before it.
static func career_start() -> int:
	var first := GameState.season_year
	for e in GameState.honour_roll:
		first = mini(first, int(e.get("year", first)))
	return first


## The kinds of honour a club won in these seasons, in the filter's order.
static func kinds_won(seasons: Array, club := GameState.my_club) -> Array:
	var have := {}
	for e in seasons:
		if str(e.get("premier", "")) == club:
			have["premiership"] = true
		if club == GameState.my_club and int(e.get("my_position", 0)) == 1:
			have["minor_premiership"] = true
	for it in player_honours(seasons, club):
		have[str(it["key"])] = true
	var out := []
	for k in AWARD_KINDS:
		if have.has(str(k[0])):
			out.append(str(k[0]))
	return out


## An honour's name as the coach knows it: the club best and fairest carries
## the club's own medal name (BestAndFairest); the rest keep their league names.
static func honour_name(key: String, name: String, club := GameState.my_club) -> String:
	return BestAndFairest.award_name(club) if key == "my_bf" else name


## All honours, or one kind of them.
static func _filter(kinds: Array, club: String, wide: bool, rebuild: Callable) -> Control:
	var o := UiKit.option()
	o.name = "AwardFilter"
	o.size_flags_horizontal = Control.SIZE_SHRINK_END if wide else Control.SIZE_EXPAND_FILL
	o.custom_minimum_size = Vector2(260 if wide else 220, 44)
	var keys := [""]
	o.add_item("All honours", 0)
	for k in AWARD_KINDS:
		if kinds.has(str(k[0])):
			o.add_item(honour_name(str(k[0]), str(k[1]), club), keys.size())
			keys.append(str(k[0]))
	o.select(maxi(0, keys.find(award_filter)))
	o.item_selected.connect(func(i: int):
		award_filter = str(keys[i])
		rebuild.call())
	return o


## Your completed seasons at your club, oldest first (the honour roll).
static func tenure() -> Array:
	var out := []
	if GameState.my_club == "":
		return out
	for e in GameState.honour_roll:
		if str(e.get("my_club", "")) == GameState.my_club:
			out.append(e)
	out.sort_custom(func(a, b): return int(a["year"]) < int(b["year"]))
	return out


## This season, while it is still being played.
static func _in_progress() -> bool:
	if GameState.season == null:
		return false
	for e in GameState.honour_roll:
		if int(e.get("year", 0)) == GameState.season_year:
			return false
	return true


## This season's Finals cell while it is being played (director, 2026-11-06):
## before the finals, how far the home-and-away season has gone ("Round 3 of
## 24"); during them, the final you last played ("Qualifying final"), or the
## week's name when you were not in it; once the Grand Final is played, the
## result, as a past season reads.
static func progress(season, club: String) -> String:
	if season == null:
		return ""
	var weeks: Array = season.finals.get("weeks", []) if not season.finals.is_empty() else []
	if weeks.is_empty():
		var total: int = season.fixture.size() if not season.fixture.is_empty() else Season.REGULAR_ROUNDS
		return season.round_progress(clampi(int(season.round_index), 1, total) - 1)
	if bool(season.finals.get("done", false)):
		if str(season.finals.get("premier", "")) == club:
			return "Premiers"
		if str(season.finals.get("runner_up", "")) == club:
			return "Runners-up"
	var tag := ""
	for week in weeks:
		for res in week:
			if str(res.get("home", "")) == club or str(res.get("away", "")) == club:
				tag = str(res.get("tag", ""))
	if bool(season.finals.get("done", false)):
		return str(FINALS.get(tag.substr(0, 2), ""))
	for res in weeks[weeks.size() - 1]:
		if str(res.get("home", "")) == club or str(res.get("away", "")) == club:
			return str(FINALS.get(str(res.get("tag", "")).substr(0, 2), ""))
	# Not in this week's finals: the week as the Fixture names it.
	var names: Array = StatsFixture.week_titles(season)
	return str(names[weeks.size() - 1]) if weeks.size() <= names.size() else ""


# ---------------------------------------------------------------------------
# Club honours
# ---------------------------------------------------------------------------
## The club honours section: flags from before the career on their cord, then its premierships
## (and, for your club, minor premierships) in this save, newest first, in the cabinet.
static func _club_honours(host: Control, seasons: Array, club: String, first: int, wide: bool) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "ClubHonours"
	_title(v, "Club honours")
	var mine := club == GameState.my_club
	var tall: float = CLUB_TALL[1 if wide else 0]
	if wide and mine and not seasons.any(func(e): return str(e.get("premier", "")) == club or int(e.get("my_position", 0)) == 1):
		tall = BARE_TALL[0 if seasons.is_empty() else 1]
	var shelf := Cabinet.new(club)
	shelf.name = "ClubShelf"
	var flags := 0
	var minors := 0
	for i in range(seasons.size() - 1, -1, -1):
		var e: Dictionary = seasons[i]
		var year := int(e["year"])
		if str(e.get("premier", "")) == club:
			flags += 1
			if award_filter != "minor_premiership":
				shelf.add_child(_club_item(host, {"kind": "premiership", "year": year, "entry": e, "club": club}, tall))
		if mine and int(e.get("my_position", 0)) == 1:
			minors += 1
			if award_filter != "premiership":
				shelf.add_child(_club_item(host, {"kind": "minor_premiership", "year": year, "entry": e, "club": club}, tall))
	# The club's flags from before your time, kept quieter than the career's.
	# A rival that has never won one says so once, not before and since.
	var past := ClubHistory.before_career(club)
	var never: bool = not mine and flags == 0 and bool(past["known"]) \
			and (past["years"] as Array).is_empty() and (past.get("also", {}) as Dictionary).is_empty()
	var history := _history(club, "Before you" if mine else "Before %d" % first) \
			if not never and (award_filter == "" or award_filter == "premiership") else null
	if history != null:
		v.add_child(history)
		var since := UiKit.lbl("Your premierships" if mine else "Since %d" % first, UiKit.BODY,
				UiKit.club_name_colour(UiKit.club_ink(club)), true)
		since.name = "YourPremierships"
		v.add_child(since)
	# What is not won yet keeps its place on the shelf.
	if flags == 0:
		var none := empty_place(premiership(tall, club, 0), tall, "No premierships yet.", "NoPremierships")
		if wide:
			one_row(none.get_node("NoPremierships"))
		shelf.add_child(none)
		shelf.move_child(none, 0)
	if mine and minors == 0 and award_filter == "":
		shelf.add_child(empty_place(shown("minor_premiership", tall, club, 0, "Minor premiership"), tall,
				"No minor premierships yet.", "NoMinorPremierships"))
	v.add_child(shelf)
	return v


## "Before you": the premierships the club won before the career began
## (data/club_premierships.csv), counted, with a pennant for each. Null when the
## file has nothing for the club yet: nothing is guessed.
static func _history(club: String, before: String) -> Control:
	var h := ClubHistory.before_career(club)
	if not bool(h["known"]):
		return null
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "ClubHistory"
	var years: Array = h["years"]
	var also: Dictionary = h.get("also", {})
	var title := UiKit.lbl(before if years.is_empty() else _count(before, years.size()), UiKit.BODY, UiKit.TEXT, true)
	title.name = "HistoryTitle"
	if years.is_empty() and also.is_empty():
		var row := UiKit.hbox(UiKit.Space.PAD)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(title)
		var words := UiKit.lbl("No premierships yet.", UiKit.BODY)
		words.name = "HistoryNone"
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		v.add_child(row)
		return v
	v.add_child(title)
	if not years.is_empty():
		var cord := Pennants.new(club, years)
		cord.name = "HistoryYears"
		v.add_child(cord)
	for label in also:
		var ys: Array = also[label]
		var al := UiKit.lbl(_count(str(label), ys.size()), UiKit.BODY, UiKit.TEXT, true)
		al.name = "HistoryAs_" + str(label)
		v.add_child(al)
		var theirs := Pennants.new(club, ys)
		theirs.name = "HistoryAsYears_" + str(label)
		v.add_child(theirs)
	return v


## "Before you: 13 premierships".
static func _count(lead: String, n: int) -> String:
	return "%s: %d %s" % [lead, n, "premiership" if n == 1 else "premierships"]


## A club honour on the shelf (the cup before its flag for a premiership), which opens its sheet.
static func _club_item(host: Control, it: Dictionary, tall: float) -> Button:
	var club := str(it["club"])
	var year := int(it["year"])
	var flag := str(it["kind"]) == "premiership"
	var b := Piece.new(premiership(tall, club, year) if flag
			else shown("minor_premiership", tall, club, year, "Minor premiership"), tall,
			"Premiers" if flag else "Minor premiers", str(year))
	b.name = "Club_%s_%d" % [str(it["kind"]), year]
	b.pressed.connect(func(): _open_club(host, it))
	return b


## Your club's two achievements (Achievements.gd), when each came or what it
## asks, then the coach achievements you have earned, in `room` px; `across` the whole sheet
## in columns.
static func _achievement(seasons: Array, across: bool, room: float) -> Control:
	var forge: Array = []
	if bool((GameDB.clubs.get(GameState.my_club, {}) as Dictionary).get("custom", false)):
		forge = [GameState.my_club]
	var defs := Achievements.for_code(GameState.my_club, forge)
	if defs.is_empty():
		return null
	var v := UiKit.vbox(UiKit.Space.PAD)
	v.name = "ClubAchievement"
	_title(v, "Achievements")
	var start := int(seasons[0]["year"]) if not seasons.is_empty() else GameState.season_year
	var quests: BoxContainer = UiKit.hbox(UiKit.Space.SPREAD) if across else UiKit.vbox(UiKit.Space.PAD)
	v.add_child(quests)
	for d in defs:
		var year := int((GameState.achievements.get(str(d["id"]), {}) as Dictionary).get("year", 0))
		var quest := _quest(str(d["name"]), str(d["desc"]), year if year >= start else 0,
				(room - UiKit.Space.SPREAD) / 2.0 if across else room)
		quest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quests.add_child(quest)
	var coach := Achievements.coach_list()
	var earned := []
	for d in coach:
		var got: Dictionary = GameState.achievements.get(str(d["id"]), {})
		if not got.is_empty():
			earned.append([str(d["name"]), int(got.get("year", 0))])
	var yours := UiKit.vbox(UiKit.Space.CLOSE)
	var head := UiKit.lbl("Your coaching: %d of %d achievements" % [earned.size(), coach.size()],
			UiKit.BODY, UiKit.TEXT, true)
	head.name = "CoachAchievements"
	StatsSide.company(head, room, UiKit.BODY)
	yours.add_child(head)
	yours.add_child(UiKit.meter(float(earned.size()) / maxf(1.0, coach.size()), UiKit.club_ink(GameState.my_club)))
	var list := GridContainer.new()
	list.columns = 3 if across else 1
	list.add_theme_constant_override("h_separation", UiKit.Space.APART)
	list.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	yours.add_child(list)
	for e in earned:
		var row := UiKit.hbox(UiKit.Space.PAD)
		row.name = "Earned"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Its year first, so the years stand in one line and each beside what was won.
		row.add_child(UiKit.line(str(e[1]), UiKit.BODY, UiKit.TEXT, true))
		var what := UiKit.lbl(str(e[0]), UiKit.BODY)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		list.add_child(row)
	v.add_child(yours)
	return v


## One of the club's achievements, `room` px wide: ticked with its year once it is done, an
## open ring and "Not yet" until then beside its name, and what it asks under that.
static func _quest(what: String, asks: String, year: int, room: float) -> Control:
	var h := UiKit.hbox(UiKit.Space.PAD)
	var mark := UiParts.Tick.new(year > 0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(mark)
	var words := UiKit.vbox(UiKit.Space.HAIR)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	top.add_theme_constant_override("v_separation", UiKit.Space.HAIR)
	top.add_child(UiKit.line(what, UiKit.BODY, UiKit.TEXT, true))
	top.add_child(UiKit.line(str(year) if year > 0 else "Not yet", UiKit.BODY, UiKit.TEXT, year > 0))
	words.add_child(top)
	var ask := _para(asks)
	StatsSide.balance(ask, room - mark.custom_minimum_size.x - UiKit.Space.PAD - UiKit.Space.HAIR, UiKit.SECONDARY)
	words.add_child(ask)
	h.add_child(words)
	return h


# ---------------------------------------------------------------------------
# Players' honours
# ---------------------------------------------------------------------------
## A club's players' honours in these seasons, newest first. Its best and
## fairest and All-Australians are kept for your club alone.
static func player_honours(seasons: Array, club := GameState.my_club) -> Array:
	var mine := club == GameState.my_club
	var out := []
	for i in range(seasons.size() - 1, -1, -1):
		var e: Dictionary = seasons[i]
		var year := int(e["year"])
		for h in PLAYER_HONOURS:
			var rows: Array = e.get(str(h[0]), [])
			if rows.is_empty() or (not mine and MINE_ONLY.has(str(h[0]))):
				continue
			var r: Dictionary = rows[0]
			# The club best and fairest is always one of yours.
			if str(h[0]) != "my_bf" and str(r.get("club", "")) != club:
				continue
			var count := ""
			if str(h[3]) != "":
				var n := int(r.get(str(h[3]), 0))
				count = "%d %s" % [n, str(h[4]) if n == 1 else str(h[4]) + "s"]
			elif str(h[0]) == "golden_fist":
				# What won it: his season's counts on his own path.
				count = Awards.golden_fist_line(r)
			out.append({"key": str(h[0]), "art": str(h[1]), "name": honour_name(str(h[0]), str(h[2]), club),
					"id": str(r.get("id", "")), "year": year, "count": count, "club": club})
		for id in e.get("my_aa", []) if mine else []:
			out.append({"key": "all_australian", "art": "all_australian", "name": "All-Australian",
					"id": str(id), "year": year, "count": "", "club": club})
	return out


## Honours by player (director, 2026-10-08: the player, then all his awards
## under him): the most decorated first, then the latest; each player's
## newest first.
static func by_player(items: Array) -> Array:
	var groups := {}
	var order := []
	for it in items:
		var id := str(it["id"])
		if not groups.has(id):
			groups[id] = {"id": id, "items": []}
			order.append(id)
		(groups[id]["items"] as Array).append(it)
	var out := []
	for id in order:
		out.append(groups[id])
	out.sort_custom(func(a, b):
		var na := (a["items"] as Array).size()
		var nb := (b["items"] as Array).size()
		if na != nb:
			return na > nb
		return int(a["items"][0]["year"]) > int(b["items"][0]["year"]))
	return out


## The players' honours section: each player's honours in his own part of the cabinet, the
## places nothing has filled yet, and the seasons whose All-Australians were not kept.
static func _player_honours(host: Control, seasons: Array, club: String, kinds: Array, room: float, wide: bool) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "PlayerHonours"
	var items := player_honours(seasons, club)
	if award_filter != "":
		items = items.filter(func(it): return str(it["key"]) == award_filter)
	var tall: float = PLAYER_TALL[1 if wide else 0]
	var none: Label = null
	if items.is_empty():
		none = UiKit.lbl("No player honours yet.", UiKit.BODY)
		none.name = "NoPlayerHonours"
	_title(v, "Players' honours", none if wide else null)
	if none != null:
		if not wide:
			v.add_child(none)
	else:
		var shelves := Cabinet.new(club, true)
		shelves.name = "PlayerShelves"
		# A man with more than one shelf has them to himself: nobody stands beside a shelf that
		# doesn't carry its name.
		var alone := false
		for g in by_player(items):
			var parts := _groups(host, g, club, tall, room - 2.0 * Cabinet.POST)
			for i in parts.size():
				(parts[i] as Control).set_meta("shelf", alone or parts.size() > 1)
				shelves.add_child(parts[i])
			alone = parts.size() > 1
		v.add_child(shelves)
	if award_filter == "" and club == GameState.my_club:
		_empty_places(v, seasons, club, kinds, not items.is_empty(), wide)
	var missing := []
	for e in seasons if club == GameState.my_club else []:
		if not e.has("my_aa"):
			missing.append(int(e["year"]))
	if not missing.is_empty() and (award_filter == "" or award_filter == "all_australian"):
		var gap := _para("All-Australian selections weren't kept for %s in this save." % _years(missing))
		gap.name = "AAUnrecorded"
		v.add_child(gap)
	return v


## One player's honours side by side under his name. What one shelf can't hold goes on along the
## next ones, which are his as well and say so by carrying no name.
static func _groups(host: Control, g: Dictionary, club: String, tall: float, room: float) -> Array:
	var id := str(g["id"])
	var pieces := []
	for it in g["items"]:
		var b := Piece.new(shown(str(it["art"]), tall, club, int(it["year"]), str(it["name"]), id), tall,
				str(it["name"]), str(it["year"]))
		b.name = "Honour_%s_%d" % [str(it["key"]), int(it["year"])]
		b.pressed.connect(func(): _open_player(host, it))
		pieces.append(b)
	var out := []
	for line in _shelved(pieces, room):
		var part := _group(GameState.award_name({"id": id}) if out.is_empty() else "", tall)
		part.name = "PlayerGroup_" + id if out.is_empty() else "PlayerMore_%s_%d" % [id, out.size()]
		for b in line:
			part.get_node("PlayerShelf").add_child(b)
		out.append(part)
	return out


## `pieces` in turn on as few shelves `room` px across as hold them, each about as full as the next.
static func _shelved(pieces: Array, room: float) -> Array:
	var most := pieces.size()
	var lines := _filled(pieces, room, most)
	while most > 1:
		most -= 1
		var evener := _filled(pieces, room, most)
		if evener.size() > lines.size():
			break
		lines = evener
	return lines


## `pieces` in turn, a shelf taking what `room` px hold and `most` of them at the most.
static func _filled(pieces: Array, room: float, most: int) -> Array:
	var lines := []
	var used := 0.0
	for b: Piece in pieces:
		var w := b.least_wide()
		if lines.is_empty() or (lines[-1] as Array).size() == most or used + Cabinet.GAP + w > room:
			lines.append([])
			used = -Cabinet.GAP
		used += Cabinet.GAP + w
		(lines[-1] as Array).append(b)
	return lines


## A player's part of the cabinet with nothing in it yet, his name on the strip over it ("" for
## none).
static func _group(who: String, tall: float) -> VBoxContainer:
	var block := UiKit.vbox(0)
	var strip := float(UiKit.px(28)) if who != "" else 0.0
	block.set_meta("strip", strip)
	block.set_meta("stands", strip + tall)
	if who != "":
		var name_l := UiKit.line(who, UiKit.BODY, UiKit.HEAD, true)
		name_l.name = "PlayerName"
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_l.custom_minimum_size = Vector2(ceilf(StatsSide.wide(who, UiKit.BODY)) + UiKit.Space.PAD, strip)
		block.add_child(name_l)
	var shelf := UiKit.hbox(int(Cabinet.GAP))
	shelf.name = "PlayerShelf"
	shelf.alignment = BoxContainer.ALIGNMENT_CENTER
	shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	block.add_child(shelf)
	return block


## The honours none of your players has won yet, each as an empty place on a low shelf. One
## this save did not keep for every season is left out: whether it was won isn't known.
static func _empty_places(v: Control, seasons: Array, club: String, kinds: Array, some: bool, wide: bool) -> void:
	var tall: float = EMPTY_TALL[1 if wide else 0]
	var shelf := Cabinet.new(club)
	shelf.name = "EmptyPlaces"
	for k in AWARD_KINDS:
		var key := str(k[0])
		var kept := "my_aa" if key == "all_australian" else key
		if CLUB_KINDS.has(key) or kinds.has(key) or not seasons.all(func(e): return (e as Dictionary).has(kept)):
			continue
		var art_id := key
		for h in PLAYER_HONOURS:
			if str(h[0]) == key:
				art_id = str(h[1])
		shelf.add_child(empty_place(hang(shown(art_id, tall, "", 0, str(k[1])), art_id), tall,
				honour_name(key, str(k[1]), club), "Empty_" + key))
	if shelf.get_child_count() == 0:
		shelf.free()
		return
	if some:
		v.add_child(UiKit.lbl("Not won yet", UiKit.BODY, UiKit.TEXT, true))
	v.add_child(shelf)


# ---------------------------------------------------------------------------
# Your seasons
# ---------------------------------------------------------------------------
## Your seasons (season, finish, record, finals), the season in progress first, with
## the win-loss totals and the seasons whose records were not kept; `intro`, when given,
## stands over them.
static func _tenure_table(seasons: Array, in_progress: bool, intro: Label = null) -> Control:
	var v := UiKit.vbox(0)
	v.name = "Tenure"
	_title(v, "Your seasons")
	if intro != null:
		v.add_child(UiKit.spacer(UiKit.GAP))
		v.add_child(intro)
	v.add_child(UiKit.spacer(UiKit.Space.SNUG))
	v.add_child(_season_head())
	var n := 0
	if in_progress:
		# Where you sit on the ladder, once there is a ladder to sit on.
		var played: bool = GameState.my_record() != "0-0-0"
		v.add_child(_season_row(GameState.season_year, GameState.ordinal(GameState.my_position()) if played else "",
				GameState.my_record(), progress(GameState.season, GameState.my_club), false))
		n += 1
	var club := GameState.my_club
	var no_record := []
	var no_finals := []
	var w := 0
	var l := 0
	var d := 0
	for i in range(seasons.size() - 1, -1, -1):
		var e: Dictionary = seasons[i]
		var year := int(e["year"])
		var finals := ""
		if str(e.get("premier", "")) == club:
			finals = "Premiers"
		elif str(e.get("runner_up", "")) == club:
			finals = "Runners-up"
		elif e.has("my_finals"):
			finals = str(FINALS.get(str(e["my_finals"]).substr(0, 2), ""))
		else:
			no_finals.append(year)
		var rec := str(e.get("my_record", ""))
		if rec == "":
			no_record.append(year)
		else:
			var parts := rec.split("-")
			if parts.size() == 3:
				w += int(parts[0])
				l += int(parts[1])
				d += int(parts[2])
		var pos := int(e.get("my_position", 0))
		v.add_child(_season_row(year, GameState.ordinal(pos) if pos > 0 else "", rec, finals, n % 2 == 1))
		n += 1
	var kept := seasons.size() - no_record.size()
	if kept > 0:
		var span := "Over %d %s" % [kept, "season" if kept == 1 else "seasons"] if no_record.is_empty() \
				else "Over the %s with a record" % ("one season" if kept == 1 else "%d seasons" % kept)
		var tally := "%d %s, %d %s" % [w, "win" if w == 1 else "wins", l, "loss" if l == 1 else "losses"]
		if d > 0:
			tally += ", %d %s" % [d, "draw" if d == 1 else "draws"]
		_note(v, "%s: %s." % [span, tally], "TenureTotals")
	if not no_record.is_empty():
		_note(v, "Win-loss records weren't kept for %s in this save." % _years(no_record), "RecordUnrecorded")
	if not no_finals.is_empty():
		_note(v, "How far the finals went wasn't kept for %s in this save." % _years(no_finals), "FinalsUnrecorded")
	return v


## A line under your seasons, clear of what is over it.
static func _note(v: Control, text: String, node: String) -> void:
	v.add_child(UiKit.spacer(UiKit.GAP))
	var l := _para(text)
	l.name = node
	v.add_child(l)
	StatsSide.keep_company(l, UiKit.SECONDARY)


## The widths of a season's year, finish and record (px at the text size in Settings).
static func _season_wide() -> Array:
	return [ceilf(StatsSide.wide("2000", UiKit.NAME)) + UiKit.Space.PAD,
			ceilf(StatsSide.figure_wide("18th", UiKit.HEADING)) + UiKit.Space.COLUMN,
			ceilf(StatsSide.wide("22-22-2", UiKit.BODY)) + UiKit.Space.LOOSE]


## The words over your seasons' columns.
static func _season_head() -> Control:
	var h := UiKit.hbox(0)
	h.name = "SeasonHead"
	var pad := UiKit.spacer(0)
	pad.custom_minimum_size.x = StatsSide.EDGE + UiKit.Space.ROOM
	h.add_child(pad)
	var wides := _season_wide()
	for i in 4:
		if i == 3 and UiParts.one_column():
			continue
		var l := UiKit.line(["Season", "Finish", "Record", "Finals"][i], UiKit.FINE, UiKit.MUTED)
		if i < 3:
			l.custom_minimum_size.x = wides[i]
		h.add_child(l)
	return h


## One of your seasons: its year, where you finished as a figure, the record over the share of
## it won, and how the finals went. A premiership season is washed in your colour, as the
## ladder marks your row, with the cup by it.
static func _season_row(year: int, finish: String, rec: String, finals: String, band: bool) -> Control:
	var club := GameState.my_club
	var won := finals == "Premiers"
	var p := PanelContainer.new()
	p.name = "Season_%d" % year
	var face := StatsSide.row_style(club, band, won)
	face.content_margin_left = StatsSide.EDGE + UiKit.Space.ROOM
	face.content_margin_right = UiKit.Space.CLOSE
	face.content_margin_top = UiKit.Space.TIGHT
	face.content_margin_bottom = UiKit.Space.TIGHT
	p.add_theme_stylebox_override("panel", face)
	# At the largest text on a phone the finals take a line of their own.
	var stacked := UiParts.one_column()
	var lines := UiKit.vbox(0)
	p.add_child(lines)
	var h := UiKit.hbox(0)
	h.custom_minimum_size.y = UiKit.px(38)
	lines.add_child(h)
	var wides := _season_wide()
	var y := UiKit.line(str(year), UiKit.NAME, UiKit.TEXT, true)
	y.custom_minimum_size.x = wides[0]
	h.add_child(y)
	var place := UiKit.figure(finish, UiKit.HEADING, UiKit.club_ink(club))
	place.custom_minimum_size.x = wides[1]
	h.add_child(place)
	var tally := UiKit.vbox(UiKit.Space.THIN)
	tally.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tally.custom_minimum_size.x = wides[2]
	tally.add_child(UiKit.line(rec, UiKit.BODY))
	var parts := rec.split("-")
	var games := 0
	for n in parts:
		games += int(n)
	if parts.size() == 3 and games > 0:
		var bar := UiKit.meter(float(int(parts[0])) / games, UiKit.club_ink(club), 5.0)
		bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		bar.custom_minimum_size.x = wides[2] - UiKit.Space.LOOSE
		tally.add_child(bar)
	h.add_child(tally)
	var last := UiKit.hbox(UiKit.Space.CLOSE)
	last.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if won:
		last.add_child(small_art("premiership_cup", UiKit.px(28)))
	var how := UiKit.lbl(finals, UiKit.BODY, UiKit.TEXT, won or finals == "Runners-up")
	how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	last.add_child(how)
	if not stacked:
		h.add_child(last)
	elif finals != "":
		lines.add_child(last)
	else:
		last.free()
	return p


## A small picture of an honour beside words, no wider than it fills.
static func small_art(id: String, side: int) -> Control:
	var c := _hold(HonoursArt.view(id, side, "", 0, ""), side * 0.8, side)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


# ---------------------------------------------------------------------------
# What stands on a shelf
# ---------------------------------------------------------------------------
## A picture held in the middle of a place `w` px across and `tall` high, its foot on the
## place's bottom edge.
static func _hold(art: Control, w: float, tall: float) -> Control:
	var hold := Control.new()
	hold.custom_minimum_size = Vector2(ceilf(w), tall)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var own := art.custom_minimum_size
	art.anchor_left = 0.5
	art.anchor_right = 0.5
	art.offset_left = -roundf(own.x * 0.5)
	art.offset_right = own.x - roundf(own.x * 0.5)
	art.offset_top = tall - own.y
	art.offset_bottom = tall
	hold.add_child(art)
	return hold


## An honour `tall` px high, no wider than it fills: its picture, or for an award with none a
## frame with its winner's guernsey (`man`'s number on it while he is still at the club).
static func shown(id: String, tall: float, club: String, year: int, what: String, man := "") -> Control:
	if HonoursArt.has_art(id):
		return _hold(HonoursArt.view(id, tall, club, year, what), tall * float(SHARE.get(id, 1.0)), tall)
	var p := StatsAwards._find(man) if man != "" else {}
	var num := int(p.get("num", 0)) if str(p.get("club", "")) == club else 0
	var frame := HonoursArt.frame(tall, StatsSide.guernsey(club, num, roundf(tall * HonoursArt.FRAMED)) if club != "" else null)
	return _hold(frame, frame.custom_minimum_size.x, tall)


## A medal with no name over it goes up to the board above, which its ribbon hangs from (its
## picture ends where the ribbon does). Anything that stands stays where it is.
static func hang(hold: Control, id: String) -> Control:
	if HonoursArt.has_art(id) and not HonoursArt.entry(id).has("base_y") and id != "all_australian":
		var art := hold.get_child(0) as Control
		art.offset_top -= Cabinet.AIR
		art.offset_bottom -= Cabinet.AIR
	return hold


## A premiership `tall` px high: the flag with its year (none for 0, nor where the cup would cover
## it), and before it the cup in the club's ribbons.
static func premiership(tall: float, club: String, year: int) -> Control:
	var both := Control.new()
	both.name = "CupAndFlag"
	both.custom_minimum_size = Vector2(ceilf(tall * PAIR_W), tall)
	both.size = both.custom_minimum_size
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flag := HonoursArt.view("premiership_flag", tall, club, year if tall >= YEAR_FROM else 0, "Premiership flag")
	flag.position.x = roundf(tall * -0.11)
	both.add_child(flag)
	var cup := HonoursArt.view("premiership_cup", tall, club, 0, "Premiership cup")
	cup.position.x = roundf(tall * 0.43)
	both.add_child(cup)
	var ribbons := FinalsBracket._ribbons(club, tall) if year > 0 else null
	if ribbons != null:
		ribbons.name = "CupRibbons"
		ribbons.position = cup.position
		both.add_child(ribbons)
	return _hold(both, both.size.x, tall)


## An honour on a shelf with nothing to press: its art, and on the shelf's front what it is and
## its years ("" for none).
static func standing(art: Control, tall: float, what: String, years := "") -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_meta("stands", tall)
	v.add_child(art)
	v.add_child(UiKit.spacer(LIP))
	var top := _on_board(what, UiKit.SECONDARY)
	top.name = "Top"
	# Words too long for one row break about half way, not where the place happens to end.
	if StatsSide.wide(what, UiKit.SECONDARY) > maxf(art.custom_minimum_size.x, top.custom_minimum_size.x):
		top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(top)
	if years != "":
		var when := _on_board(years, UiKit.BODY)
		when.name = "Bottom"
		when.size_flags_vertical = Control.SIZE_FILL
		when.add_theme_color_override("font_color", UiKit.TEXT)
		v.add_child(when)
	v.add_child(UiKit.spacer(UNDER))
	return v


## A place on a shelf nothing has filled yet: the honour's outline, and what goes there (`node`
## names the words).
static func empty_place(art: Control, tall: float, words: String, node: String) -> Control:
	for t in art.find_children("Art_*", "TextureRect", true, false):
		(t as TextureRect).material = outline(Cabinet.BACK[0])
	for f in art.find_children("Frame", "Control", true, false):
		(f as Control).modulate.a = 0.5
	var v := standing(art, tall, words)
	v.name = "Place_" + node
	v.get_node("Top").name = node
	return v


## An empty place's words on one row, where the shelf has the room: on two the last would stand alone.
static func one_row(words: Label) -> void:
	words.custom_minimum_size.x = StatsSide.wide(words.text, UiKit.SECONDARY) + UiKit.Space.CLOSE


## Words on the front of a shelf: centred, in the cream of painted lettering, never narrower
## than sets them on two lines.
static func _on_board(text: String, fs: int) -> Label:
	var l := UiKit.lbl(text, fs, UiKit.HEAD, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = StatsSide.two_lines(text, fs) + UiKit.Space.CLOSE
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return l


## An empty place: the honour's shape a shade lighter than the boards, with a line round it.
const OUTLINE := """
shader_type canvas_item;
uniform vec4 fill : source_color;
uniform vec4 line : source_color;
void fragment() {
	vec2 by = fwidth(UV) * 1.3;
	vec4 here = texture(TEXTURE, UV);
	vec4 right = texture(TEXTURE, UV + vec2(by.x, 0.0));
	vec4 left = texture(TEXTURE, UV - vec2(by.x, 0.0));
	vec4 under = texture(TEXTURE, UV + vec2(0.0, by.y));
	vec4 over = texture(TEXTURE, UV - vec2(0.0, by.y));
	float in_it = smoothstep(0.3, 0.7, here.a) * step(0.012, max(here.r, max(here.g, here.b)));
	float deep = smoothstep(0.3, 0.7, min(min(right.a, left.a), min(under.a, over.a)));
	COLOR = vec4(mix(line.rgb, fill.rgb, deep), in_it);
}
"""
## The outline's material on each ground it has been drawn on, made as first asked for.
static var _outlines := {}


## The material an honour nobody has won yet is drawn with on `ground`.
static func outline(ground: Color) -> ShaderMaterial:
	if not _outlines.has(ground):
		var sh := Shader.new()
		sh.code = OUTLINE
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("fill", ground.lerp(UiKit.HEAD, 0.07))
		mat.set_shader_parameter("line", ground.lerp(UiKit.HEAD, 0.45))
		_outlines[ground] = mat
	return _outlines[ground]


## One honour on a shelf: it, and on the shelf's front what it is and its year. The whole of
## it takes the tap.
class Piece extends Button:
	var _face: VBoxContainer

	## `art`, `tall` px high, over what it is (`top`) and when (`bottom`).
	func _init(art: Control, tall: float, top: String, bottom: String) -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_NONE
		set_meta("stands", tall)
		for state in ["normal", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("hover", UiKit.row_hover(0.07, UiKit.RADIUS))
		for state in ["pressed", "hover_pressed"]:
			add_theme_stylebox_override(state, UiKit.row_hover(0.14, UiKit.RADIUS))
		_face = UiKit.vbox(0)
		_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_face.offset_bottom = -ClubTrophies.UNDER
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.add_child(art)
		var lip := UiKit.spacer(ClubTrophies.LIP)
		lip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.add_child(lip)
		var what := ClubTrophies._on_board(top, UiKit.SECONDARY)
		what.name = "Top"
		_face.add_child(what)
		var when := UiKit.line(bottom, UiKit.BODY, UiKit.TEXT, true)
		when.name = "Bottom"
		when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_face.add_child(when)
		add_child(_face)
		_face.minimum_size_changed.connect(_fit)

	## Fits once its words are measured in the game's own type.
	func _ready() -> void:
		_fit()

	## Room for what it holds: a button does not ask for it by itself.
	func _fit() -> void:
		custom_minimum_size = _face.get_combined_minimum_size() + Vector2(0.0, ClubTrophies.UNDER)

	## How wide it stands at least, known before it is on show: the picture or the words.
	func least_wide() -> float:
		return maxf((_face.get_child(0) as Control).custom_minimum_size.x, (_face.get_node("Top") as Control).custom_minimum_size.x)


## Dark boards standing side by side, lighter at the top: the back of a cabinet, an honour board.
static func boards(on: CanvasItem, r: Rect2) -> void:
	on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Cabinet.BACK[0], Cabinet.BACK[0], Cabinet.BACK[1], Cabinet.BACK[1]]))
	var n := maxi(1, roundi(r.size.x / Cabinet.BOARD))
	for i in range(1, n):
		var x := roundf(r.position.x + r.size.x * i / n)
		on.draw_rect(Rect2(x, r.position.y, 1, r.size.y), Color(0, 0, 0, 0.35))
		on.draw_rect(Rect2(x + 1, r.position.y, 1, r.size.y), Color(HonoursArt.Frame.LIT, 0.18))


## Timber shelves for what is put in them, left to right and shelf under shelf, every foot on
## the shelf's edge. A child says how far under its own top it meets the edge (meta "stands")
## and, when it opens with a name, how deep that name's strip is (meta "strip"); what it has
## below the edge is painted on the shelf's front. One with the meta "shelf" starts a shelf of
## its own. The board across the top is in the club's colours.
class Cabinet extends Container:
	## The posts at the sides, the board across the top and the foot (px).
	const POST := 8.0
	const TOP := 12.0
	const FOOT := 7.0
	## The least room between two things on a shelf, the post between two players' parts, and
	## the clear space over what stands under a shelf with no name strip.
	const GAP := 6.0
	const DIVIDER := 5.0
	const AIR := 12.0
	## The back boards, lighter at the top, each board's width, the shelf's front and the strip
	## a name is on.
	const BACK := [Color("432c19"), Color("21150c")]
	const BOARD := 58.0
	const FRONT := Color("5a3a21")
	const STRIP := Color("2a1a0d")
	var _colours := []
	var _divided := false
	var _shelves := []
	var _tall := TOP + FOOT

	## `divided` stands a post between two neighbours: each child is a player's own part.
	func _init(club := "", divided := false) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_divided = divided
		if club != "":
			_colours = GameDB.club_marker_colours(club)

	func _get_minimum_size() -> Vector2:
		var w := 0.0
		for c: Control in _held():
			w = maxf(w, c.get_combined_minimum_size().x)
		return Vector2(w + 2.0 * POST, _tall)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN:
			_arrange()

	func _held() -> Array:
		return get_children().filter(func(c): return c is Control and (c as Control).visible)

	## Fills the shelves in turn, then stands each one's things on its edge.
	func _arrange() -> void:
		var room := size.x - 2.0 * POST
		var between := GAP * 2.0 + DIVIDER if _divided else GAP
		var lines := []
		var used := 0.0
		for c: Control in _held():
			var w := c.get_combined_minimum_size().x
			if lines.is_empty() or used + between + w > room + 0.5 or bool(c.get_meta("shelf", false)):
				lines.append([])
				used = -between
			used += between + w
			(lines[-1] as Array).append(c)
		_shelves = []
		var y := TOP
		for line in lines:
			y = _stand(line, y, room, between)
		if not is_equal_approx(y + FOOT, _tall):
			_tall = y + FOOT
			update_minimum_size()
		queue_redraw()

	## Stands `line` on the shelf that opens at `y`, what room is left shared between them;
	## returns where the shelf's front ends.
	func _stand(line: Array, y: float, room: float, between: float) -> float:
		var strip := 0.0
		var stands := 0.0
		var front := 0.0
		var spare := room - between * (line.size() - 1)
		for c: Control in line:
			var least := c.get_combined_minimum_size()
			var up := float(c.get_meta("stands", least.y))
			strip = maxf(strip, float(c.get_meta("strip", 0.0)))
			stands = maxf(stands, up)
			front = maxf(front, least.y - up)
			spare -= least.x
		var edge := y + (0.0 if strip > 0.0 else AIR) + stands
		var x := POST
		var posts := []
		for c: Control in line:
			if x > POST:
				posts.append(roundf(x - between * 0.5))
			var up := float(c.get_meta("stands", c.get_combined_minimum_size().y))
			var w := c.get_combined_minimum_size().x + maxf(0.0, spare) / line.size()
			fit_child_in_rect(c, Rect2(roundf(x), edge - up, floorf(w), up + front))
			x += w + between
		_shelves.append({"top": y, "strip": strip, "edge": edge, "foot": edge + front, "posts": posts if _divided else []})
		return edge + front

	## The case, then each shelf: its back boards in the shade of what is over them, the posts
	## between players, the name strip and the shelf's front.
	func _draw() -> void:
		var wood := HonoursArt.Frame.WOOD
		var lit := HonoursArt.Frame.LIT
		var dark := HonoursArt.Frame.SHADE
		var w := size.x
		draw_rect(Rect2(Vector2.ZERO, size), dark)
		for s in _shelves:
			var top: float = s["top"]
			var edge: float = s["edge"]
			var foot: float = s["foot"]
			var strip: float = s["strip"]
			ClubTrophies.boards(self, Rect2(POST, top, w - 2.0 * POST, edge - top))
			for px in s["posts"]:
				var post := Rect2(px - DIVIDER * 0.5, top, DIVIDER, edge - top)
				draw_rect(post, wood)
				draw_rect(Rect2(post.position, Vector2(1, post.size.y)), lit)
			if strip > 0.0:
				draw_rect(Rect2(POST, top, w - 2.0 * POST, strip), STRIP)
				draw_rect(Rect2(POST, top + strip - 1.0, w - 2.0 * POST, 1), Color(HonoursArt.Frame.BEAD, 0.55))
			_blend(Rect2(POST, top + strip, w - 2.0 * POST, 14.0), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.0))
			draw_rect(Rect2(POST, edge, w - 2.0 * POST, foot - edge), FRONT)
			draw_rect(Rect2(POST, edge, w - 2.0 * POST, 3), lit)
			draw_rect(Rect2(POST, foot - 2.0, w - 2.0 * POST, 2), dark)
		for px in [0.0, w - POST]:
			draw_rect(Rect2(px, 0, POST, size.y), wood)
			draw_rect(Rect2(px, 0, 1, size.y), lit)
			draw_rect(Rect2(px + POST - 1.0, 0, 1, size.y), dark)
		draw_rect(Rect2(0, size.y - FOOT, w, FOOT), wood)
		draw_rect(Rect2(0, size.y - FOOT, w, 1), lit)
		# Across the top: the club's colours, a wide band of the first over the rest.
		draw_rect(Rect2(0, 0, w, TOP), wood)
		if not _colours.is_empty():
			var rest := _colours.slice(1)
			draw_rect(Rect2(0, 0, w, TOP), _colours[0])
			for i in rest.size():
				var h := 4.0 / rest.size()
				draw_rect(Rect2(0, TOP - 5.0 + i * h, w, h), rest[i])
		draw_rect(Rect2(0, 0, w, 1), lit)
		draw_rect(Rect2(0, TOP - 1.0, w, 1), dark)

	## A block shaded from `from` at its top to `to` at its foot.
	func _blend(r: Rect2, from: Color, to: Color) -> void:
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([from, from, to, to]))


## The flags a club won before this career: a small pennant for each, its year on it, strung
## on a cord that runs over as many lines as it needs. In the club's colours, faded: they are
## its history, and quieter than what this career puts on the shelf.
class Pennants extends Container:
	## A pennant's tail, and the room between two and between two lines of them (px).
	const TAIL := 8.0
	const APART := Vector2(5, 9)
	## How far their colours have faded into the page.
	const FADED := 0.24
	var _fill := Color.BLACK
	var _band := Color.WHITE
	var _tall := 0.0

	func _init(club: String, years: Array) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cols: Array = GameDB.club_marker_colours(club)
		_fill = (cols[0] as Color).lerp(UiKit.PANEL, FADED)
		_band = (cols[1 % cols.size()] as Color).lerp(UiKit.PANEL, FADED)
		for y in years:
			var l := UiKit.line(str(y), UiKit.SECONDARY, UiKit.readable_on(_fill), true)
			l.name = "Year_%s" % str(y)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			add_child(l)

	## One pennant's size.
	func _each() -> Vector2:
		var least := Vector2.ZERO
		for c in get_children():
			least = least.max((c as Control).get_combined_minimum_size())
		return least + Vector2(UiKit.Space.LOOSE, TAIL + 6.0)

	func _get_minimum_size() -> Vector2:
		return Vector2(_each().x, _tall)

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var one := _each()
		var across := maxi(1, int((size.x + APART.x) / (one.x + APART.x)))
		for i in get_child_count():
			var at := Vector2(i % across, i / across) * (one + APART)
			fit_child_in_rect(get_child(i), Rect2(at + Vector2(0, 5), Vector2(one.x, one.y - TAIL - 6.0)))
		var lines := ceili(float(get_child_count()) / across)
		var tall := lines * one.y + maxi(0, lines - 1) * APART.y
		if not is_equal_approx(tall, _tall):
			_tall = tall
			update_minimum_size()
		queue_redraw()

	func _draw() -> void:
		var one := _each()
		var rim := UiKit.OUTLINE if UiKit.contrast(_fill, UiKit.PANEL) < 1.5 else Color.TRANSPARENT
		for c in get_children():
			var at := (c as Control).position - Vector2(0, 5)
			var cloth := PackedVector2Array([at, at + Vector2(one.x, 0), at + one, at + Vector2(one.x * 0.5, one.y - TAIL), at + Vector2(0, one.y)])
			draw_colored_polygon(cloth, _fill)
			draw_rect(Rect2(at, Vector2(one.x, 4)), _band)
			if rim.a > 0.0:
				draw_polyline(cloth + PackedVector2Array([at]), rim, 1.0)
			draw_rect(Rect2(at - Vector2(APART.x, 0), Vector2(one.x + APART.x * 2.0, 1)), UiKit.HEAD.darkened(0.25))


# ---------------------------------------------------------------------------
# An honour's own sheet
# ---------------------------------------------------------------------------
## Opens a club honour's sheet: it on its shelf, and what the season held.
static func _open_club(host: Control, it: Dictionary) -> void:
	var year := int(it["year"])
	var e: Dictionary = it["entry"]
	var club := str(it["club"])
	var lines := []
	var art: Control
	var title := ""
	var tall := _sheet_tall(host)
	if str(it["kind"]) == "premiership":
		# Its ribbons hang clear of the posts.
		tall = minf(tall, floorf((_sheet_w(host) - 2.0 * (Cabinet.POST + UiKit.Space.COLUMN)) / PAIR_W))
		art = premiership(tall, club, year)
		title = "Premiers %d" % year
		var opp := str(e.get("runner_up", ""))
		if opp != "":
			lines.append("Beat %s in the Grand Final." % GameDB.club_name(opp))
		var pos := int(e.get("my_position", 0)) if club == GameState.my_club else 0
		if pos > 0:
			lines.append("Finished %s on the ladder." % GameState.ordinal(pos))
	else:
		art = shown("minor_premiership", tall, club, year, "Minor premiership")
		title = "Minor premiers %d" % year
		lines.append("Top of the ladder after the home and away season.")
		var rec := str(e.get("my_record", ""))
		if rec != "":
			lines.append("Record: %s." % rec)
	_sheet(host, "ClubHonourSheet", art, tall, club, title, lines)


## Opens a player honour's sheet: it on its shelf, its winner and the award's count.
static func _open_player(host: Control, it: Dictionary) -> void:
	var tall := _sheet_tall(host)
	var id := str(it["id"])
	var art := hang(shown(str(it["art"]), tall, str(it["club"]), int(it["year"]), str(it["name"]), id), str(it["art"]))
	var lines := [GameState.award_name({"id": id})]
	var count := str(it["count"])
	if count != "":
		lines.append(count.substr(0, 1).to_upper() + count.substr(1) + ".")
	_sheet(host, "PlayerHonourSheet", art, tall, str(it["club"]), "%s %d" % [str(it["name"]), int(it["year"])], lines, id)


## The width inside an honour's sheet: 480 at most, less its padding.
static func _sheet_w(host: Control) -> float:
	return minf(SHEET_MAX_W, UiKit.view_width(host) - 24.0) - 2.0 * UiKit.Space.COLUMN


## How tall an honour stands on its sheet: as large as leaves the words and the button in view.
static func _sheet_tall(host: Control) -> float:
	return floorf(minf(SHEET_ART, UiKit.view_height(host) * SHEET_TALL))


## Opens a modal sheet over host: the honour on a shelf of its own with its title on the
## front, the lines about it, and Close. `man` is its winner: his name, the first line, opens
## his profile while he is still in the game.
static func _sheet(host: Control, node: String, art: Control, tall: float, club: String, title: String,
		lines: Array, man := "") -> void:
	var box := UiKit.modal_box(host, SHEET_MAX_W, 0.0, ClubPage._wash(club))
	var overlay: Control = box["overlay"]
	overlay.name = node
	# Over the trophies, as they are over the club's page: Back closes the newest.
	overlay.set_meta("club_link", true)
	UiKit.close_on_outside_tap(box)
	var body: VBoxContainer = box["body"]
	var shelf := Cabinet.new(club)
	var stand := UiKit.vbox(0)
	stand.set_meta("stands", tall)
	stand.add_child(art)
	stand.add_child(UiKit.spacer(LIP))
	var t := UiKit.sheet_title(title)
	t.name = "SheetTitle"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stand.add_child(t)
	stand.add_child(UiKit.spacer(UNDER + 2))
	shelf.add_child(stand)
	body.add_child(shelf)
	for i in range(lines.size()):
		var l := UiKit.lbl(str(lines[i]), UiKit.NAME, UiKit.TEXT, i == 0 and man != "")
		l.name = "SheetLine_%d" % i
		if i == 0 and man != "" and not GameState._any_player(man).is_empty():
			var row := UiParts.RowButton.new()
			row.name = "HonourWinner"
			row.dress(UiKit.club_ink(club), UiKit.PANEL_ALT, UiKit.Space.PAD)
			row.row.add_child(UiKit.club_marker(club, 26))
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.row.add_child(l)
			row.row.add_child(UiKit.chevron())
			row.pressed.connect(func(): ClubLink.keep(host, NameLink.open(host, man)))
			body.add_child(row)
			continue
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		StatsSide.balance(l, _sheet_w(host), UiKit.NAME, Control.SIZE_SHRINK_CENTER)
		body.add_child(l)
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "SheetClose"
	close.pressed.connect(func(): overlay.queue_free())
	UiParts.foot(box["footer"], null, [close], UiKit.view_width(host) >= WIDE)
	ClubLink.keep(host, overlay)


## A section's title; `says`, when given, stands beside it on its line.
static func _title(v: Control, text: String, says: Label = null) -> void:
	var t := UiKit.section(text)
	t.name = "Title"
	if says == null:
		v.add_child(t)
		return
	var row := UiKit.hbox(UiKit.Space.COLUMN)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	says.autowrap_mode = TextServer.AUTOWRAP_OFF
	says.size_flags_vertical = Control.SIZE_SHRINK_END
	# Both stand on one line: the smaller type hangs less below it.
	var foot := StyleBoxEmpty.new()
	foot.content_margin_bottom = maxf(0.0, roundf(UiKit.DISPLAY.get_descent(UiKit.px(UiKit.SECTION_HEAD)) - UiKit.FONT.get_descent(UiKit.px(UiKit.BODY))))
	says.add_theme_stylebox_override("normal", foot)
	row.add_child(t)
	row.add_child(says)
	var part := UiKit.vbox(0)
	part.add_child(UiKit.SectionRule.new())
	part.add_child(row)
	v.add_child(part)


## "2027", "2027 and 2028", "2026, 2027 and 2028".
static func _years(years: Array) -> String:
	var s: PackedStringArray = []
	for y in years:
		s.append(str(y))
	if s.size() == 1:
		return s[0]
	return ", ".join(s.slice(0, s.size() - 1)) + " and " + s[s.size() - 1]


## A word-wrapped line of quiet size.
static func _para(text: String) -> Label:
	return UiKit.lbl(text, UiKit.SECONDARY)
