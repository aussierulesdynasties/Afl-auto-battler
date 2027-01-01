class_name StoryEngine
extends RefCounted
## Picks the week's story cards and keeps the story's memory: what came up and
## when, the flags choices set, and the arcs those flags start. Pure rules over
## the facts GameState hands in; GameState applies the effects.
##
## The week: a due arc beat comes first (it does not wait for a busy week),
## then, in about seven weeks of ten, a new arc start or else a one-off. A big
## week (round 1, the last home-and-away round, each finals week) may bring a
## second card from another category, about a different player.
##
## Nothing repeats too soon: each card has its own cooldown, each player one
## too (no player on two cards within his card's subject cooldown), and no
## category comes up more than twice in five weeks. Cards of one series (the
## international cards) count that player cooldown from the last card of their
## own series about him, and wait SERIES_GAP weeks after any other card about
## him: counted from any card, another card about him every ten weeks kept a
## twelve-week wait from ever ending (director 2026-11-11: a story that can
## never fire is a bug).
##
## Arcs: a choice can set a flag on its player or on the club, stamped with
## the week. A follow-up card names the flag and a window ("after" weeks, up to
## "within"), plus live conditions, so which beat comes depends on what has
## happened since. An end beat closes the arc; an arc nobody returns to before
## its window shuts closes as lapsed. Either way it never starts again for him.
##
## Randomness: a story stream of its own, seeded from the save seed, the year
## and the week, so drawing cards never moves the match dice or the draft.

## The chance an ordinary week is not a quiet one; finals weeks and the week your season ends are never quiet.
const EVENT_CHANCE := 0.7
## A big week's second card comes this often.
const SECOND_CHANCE := 0.5
## The weeks looked back over for the mix of card categories.
const DIVERSITY_WEEKS := 5
## Cards of one category in those weeks before that category is held back (priority, always and bonding-week cards excepted).
const DIVERSITY_MAX := 2
## Played weeks a card of a series waits after any other card about its player.
const SERIES_GAP := 4
## Weeks counted per season, finals included (24 rounds and up to 5 finals
## weeks fit inside), so a cooldown runs on across seasons.
const SEASON_WEEKS := 30
## The pre-season's own block of weeks, after last season's finals and before
## Round 1 (director 2026-11-03): pre-season weeks -9..0 (week_in_season) sit
## here, so they never share a week with any season's rounds or finals.
const PRESEASON_WEEKS := 10
## The off-season between last season's last week and the pre-season block, so
## September's cards are well behind the pre-season's (DIVERSITY_WEEKS). Cooldowns
## skip it: they count played weeks only (played_between).
const OFFSEASON_WEEKS := 12
## One year on the stories' calendar (52 weeks): off-season, pre-season block,
## then rounds and finals. Week 1 of year Y is (Y-2000)*52 + 22 + 1.
const YEAR_SPAN := OFFSEASON_WEEKS + PRESEASON_WEEKS + SEASON_WEEKS
## The calendar's version in a saved story; saves without it used year * 30 + week.
const CALENDAR := 2
## A trust move on a group (the bonding deck): whose opinion moves.
const GROUP_TRUST := {"leaders": "Each leader's", "indigenous": "Each of our Indigenous players'", "b": "{first_b_s}"}
## Whose opinion that is, in the few words under the figure on the card.
const GROUP_WHOSE := {"leaders": "each leader", "indigenous": "each Indigenous player", "b": "{first_b}"}
## The week stored for something that has never happened.
const NEVER := -99999
## The kinds of card in the draw: an arc beat, an arc start and a one-off (tier()).
const TIERS := ["beat", "start", "one_off"]
## The week's three tiers (director, 2026-11-26): urgent cards (a due arc beat, an
## ultimatum, a broken promise come home) come first, then reactive ones (what you
## did this week has a consequence: a mate dropped, a clash), then ambient flavour
## fills a calm week. A card may name its tier; otherwise an arc follow-up is
## urgent, a card about the club's run (topical) reactive, and the rest ambient.
const CARD_TIERS := ["urgent", "reactive", "ambient"]
## A reactive card's trigger stays fresh this many played weeks after the event
## unless the card says otherwise: then it has passed.
const REACTIVE_WITHIN := 1
## The most played weeks a card can say its trigger stays fresh for (see the comment above REACTIVE_WITHIN).
const REACTIVE_WITHIN_MAX := 4
## Who a card's second player can be, from the subject's ties (GameState.bond_actor),
## or "other": the other player of the event that triggered the card.
const ACTOR_ROLES := ["close_mate", "positional_rival", "mentor", "protege", "brother", "incumbent",
		"ally", "family", "other", "teammate", "understudy"]
## A card's advisors: the council seat, and what the seat is called. A seat the
## club has nobody in (an older save, or a seat not yet filled) skips the card,
## unless the card says the seat is not required (then {x_name} is "the <role>").
const ADVISOR_SEATS := {"list_manager": "list manager", "high_performance": "head of high performance",
		"line_coach": "midfield coach", "senior_assistant": "senior assistant", "development": "development coach",
		"fwd_coach": "forwards coach", "def_coach": "backline coach", "restless": "coach"}
## A result line may name players from a ranked list: {best3}, {worst2}.
const RANKED_TOKEN := "\\{(best|worst)([1-9])\\}"


## A season week as a week on the stories' calendar (see the comment above YEAR_SPAN).
static func week_abs(year: int, week: int) -> int:
	return (year - 2000) * YEAR_SPAN + OFFSEASON_WEEKS + PRESEASON_WEEKS + week


## Played weeks in a year: the pre-season's weeks, then rounds and finals.
static func played_per_year() -> int:
	return PreSeason.weeks() + 1 + SEASON_WEEKS


## An absolute week as a count of played weeks (director 2026-11-03): the
## off-season and unused pre-season slots count for nothing, so a card's
## cooldown means what it was written to mean.
static func played_index(w: int) -> int:
	# Each year counted from its first pre-season week; its off-season weeks clamp to the next year's start.
	var first := OFFSEASON_WEEKS + PRESEASON_WEEKS - PreSeason.weeks()
	var y := floori(float(w - first) / float(YEAR_SPAN))
	return y * played_per_year() + mini(w - first - y * YEAR_SPAN, played_per_year())


## Played weeks from `from` to `to` (cooldowns). NEVER stays far away.
static func played_between(from: int, to: int) -> int:
	if from <= NEVER / 2:
		return to - from
	return played_index(to) - played_index(from)


## An absolute week from the old calendar (year * 30 + week, pre-season
## overlapping last season's last weeks) on the new one. An old pre-season
## week reads as last season's late weeks: older, so it blocks less.
static func from_old_week(v: int) -> int:
	if v <= NEVER / 2:
		return v
	var y := floori(float(v) / float(SEASON_WEEKS))
	return y * YEAR_SPAN + OFFSEASON_WEEKS + PRESEASON_WEEKS + (v - y * SEASON_WEEKS)


## Is this saved story on the old calendar?
static func is_old_calendar(story: Variant) -> bool:
	return story is Dictionary and not (story as Dictionary).is_empty() and not (story as Dictionary).has("calendar")


## Moves every stored week of an old save's story onto the new calendar.
static func migrate_calendar(story: Dictionary) -> void:
	if story.has("calendar"):
		return
	for key in ["last", "subj"]:
		var d: Variant = story.get(key)
		if d is Dictionary:
			for k in (d as Dictionary).keys():
				d[k] = from_old_week(int(d[k]))
	var flags: Variant = story.get("flags")
	if flags is Dictionary:
		for who in (flags as Dictionary).keys():
			var f: Variant = flags[who]
			if f is Dictionary:
				for k in (f as Dictionary).keys():
					f[k] = from_old_week(int(f[k]))
	var cats: Variant = story.get("cats")
	if cats is Array:
		for row in (cats as Array):
			if row is Array and (row as Array).size() > 0:
				row[0] = from_old_week(int(row[0]))
	var arcs: Variant = story.get("arcs")
	if arcs is Dictionary:
		for k in (arcs as Dictionary).keys():
			var rec: Variant = arcs[k]
			if rec is Dictionary:
				for f2 in ["start", "until", "ended"]:
					if (rec as Dictionary).has(f2):
						rec[f2] = from_old_week(int(rec[f2]))
	story["calendar"] = CALENDAR


## A fresh, empty story state on the current calendar.
static func new_state() -> Dictionary:
	return {"flags": {}, "last": {}, "subj": {}, "cats": [], "seen": {}, "season": {}, "arcs": {}, "events": {}, "calendar": CALENDAR}


## An older save, or a partial one: every key present.
static func ensure(story: Dictionary) -> Dictionary:
	var fresh := new_state()
	for k in fresh:
		if not story.has(k) or typeof(story[k]) != typeof(fresh[k]):
			story[k] = fresh[k]
	return story


## A new season: the per-season counts start again; cooldowns and arcs run on.
static func new_season(story: Dictionary) -> void:
	ensure(story)
	story["season"] = {}


## The week's cards (0, 1 or 2). `ctx`: seed, year, week (1.. in season),
## phase ("regular" or "finals"), big (bool), club (club facts), players
## (one fact dict per player of yours, with "id"). Records what it picks.
static func pick_week(deck: Array, ctx: Dictionary, story: Dictionary) -> Array:
	ensure(story)
	var w := week_abs(int(ctx.get("year", 2000)), int(ctx.get("week", 0)))
	lapse_arcs(story, w)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("story|%d|%d|%d" % [int(ctx.get("seed", 0)), int(ctx.get("year", 0)), int(ctx.get("week", 0))])
	# September always has something to say (finals weeks); the rest of the year is as quiet as it was.
	# The week your season ends always has its card too (finals_cards_2).
	var quiet := rng.randf() >= EVENT_CHANCE and not ["finals", "season_end"].has(str(ctx.get("phase", "regular")))
	# A card written to come every time takes the week, quiet or not.
	var due := _due_cards(deck, ctx, story, rng, w)
	if not due.is_empty():
		return due
	var out := []
	var first := _pick_one(deck, ctx, story, rng, w, quiet, "", "")
	if first.is_empty():
		return out
	out.append(first)
	_record_pick(story, first, w)
	# A crisis week: an urgent card took the week while a reactive one is fresh. The
	# reactive card comes too, or its moment would pass unseen.
	if str(first.get("tier", "")) == "urgent":
		var react := _pick_one(deck, ctx, story, rng, w, false, "", str(first.get("player_id", "")), "reactive")
		if not react.is_empty():
			out.append(react)
			_record_pick(story, react, w)
			return out
	var second_chance := 1.0 if int((ctx.get("club", {}) as Dictionary).get("finals_week", 0)) == 5 else SECOND_CHANCE
	if bool(ctx.get("big", false)) and rng.randf() < second_chance:
		var second := _pick_one(deck, ctx, story, rng, w, false, str(first["category"]), str(first.get("player_id", "")))
		if not second.is_empty():
			out.append(second)
			_record_pick(story, second, w)
	return out


## A Team bonding week's one card (director, 2026-11-17, rule 69a: "one card"):
## never a quiet week, one card from those the club can draw this week (ctx's
## phase is "bonding"). Records what it picks. [] only when no card fits.
static func pick_card(deck: Array, ctx: Dictionary, story: Dictionary) -> Array:
	ensure(story)
	var w := week_abs(int(ctx.get("year", 2000)), int(ctx.get("week", 0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("story|bond|%d|%d|%d" % [int(ctx.get("seed", 0)), int(ctx.get("year", 0)), int(ctx.get("week", 0))])
	var card := _pick_one(deck, ctx, story, rng, w, false, "", "")
	if card.is_empty():
		return []
	_record_pick(story, card, w)
	return [card]


## The cards marked `always` (director 2026-11-08, the running-again card "comes every
## time"): one for each player who fits, each player once a season. Never drawn or held
## back by the week's mix; the season's counts hold who has had his.
static func _due_cards(deck: Array, ctx: Dictionary, story: Dictionary, rng: RandomNumberGenerator, w: int) -> Array:
	var out := []
	for t in deck:
		if not bool(t.get("always", false)):
			continue
		var subj := eligible_subject(t, ctx, story, w, rng)
		while not subj.is_empty():
			var card := build(deck, t, subj, ctx.get("club", {}), rng, w)
			out.append(card)
			_record_pick(story, card, w)
			story["season"][_always_key(str(t["id"]), str(subj["id"]))] = 1
			subj = eligible_subject(t, ctx, story, w, rng)
	return out


## The key the story keeps for a card about one player.
static func _always_key(id: String, pid: String) -> String:
	return "%s|%s" % [id, pid]


## Does the card speak of this week's opponent ({opp} anywhere in it)? Asked
## only in a week with no opponent.
static func names_opp(t: Dictionary) -> bool:
	var s := JSON.stringify(t)
	return s.contains("{opp}") or s.contains("{opp_man}")


## One card for the week, by tier: urgent first, then reactive, then the
## club's run (topical), then ambient arc starts and one-offs (a quiet week has
## none of those). `only` "reactive" draws from the fresh reactive cards alone.
static func _pick_one(deck: Array, ctx: Dictionary, story: Dictionary, rng: RandomNumberGenerator, w: int,
		quiet: bool, skip_cat: String, skip_pid: String, only := "") -> Dictionary:
	var tiers := {"beat": [], "start": [], "one_off": []}
	var topical := []
	var reactive := []
	for t in deck:
		if str(t["category"]) == skip_cat:
			continue
		var ct := card_tier(t)
		if only != "" and ct != only:
			continue
		var subj := eligible_subject(t, ctx, story, w, rng, skip_pid)
		if subj.is_empty():
			continue
		if ct == "urgent":
			tiers["beat"].append([t, subj])
		elif bool(t.get("topical", false)) and int(story["season"].get(str(t["id"]), 0)) == 0:
			topical.append([t, subj])
		elif ct == "reactive" and not (t.get("trigger", {}) as Dictionary).is_empty():
			reactive.append([t, subj])
		elif only == "":
			tiers[tier(t)].append([t, subj])
	if only == "" and not (tiers["beat"] as Array).is_empty():
		_middle_before_end(deck, tiers, story, w)
		var urgent := _weighted(tiers["beat"], rng, true)
		if not urgent.is_empty():
			return _tagged(build(deck, urgent[0], urgent[1], ctx.get("club", {}), rng, w), "urgent")
	# What you did this week comes home: the freshest event first.
	if not reactive.is_empty():
		var newest := NEVER
		for c in reactive:
			newest = maxi(newest, int((c[1] as Dictionary).get("_event_at", NEVER)))
		var fresh: Array = reactive.filter(func(c): return int((c[1] as Dictionary).get("_event_at", NEVER)) == newest)
		var r := _weighted(fresh, rng, true)
		return _tagged(build(deck, r[0], r[1], ctx.get("club", {}), rng, w), "reactive")
	if only != "":
		return {}
	# A card about the run the club is on right now (a losing or winning streak) is
	# this week's story: it comes before the running stories and in a quiet week too.
	# Behind them it was never drawn, there is always an older story waiting. Each
	# leads once a season, the one dealt longest ago first, so one card never takes
	# every run (bug bash 4: the board's call took 68% of its weeks and shut out the
	# members' and the captain's); after that it waits in the draw like any other.
	if not topical.is_empty():
		var oldest := NEVER + 1
		var pool := []
		for c in topical:
			var last := int(story["last"].get(str(c[0]["id"]), NEVER))
			if pool.is_empty() or last < oldest:
				oldest = last
				pool = [c]
			elif last == oldest:
				pool.append(c)
		var c: Array = pool[rng.randi_range(0, pool.size() - 1)]
		return _tagged(build(deck, c[0], c[1], ctx.get("club", {}), rng, w), "reactive")
	# A priority card (the Grand Final week's, a week off's) comes before the older ones.
	for name in TIERS:
		var first: Array = (tiers[name] as Array).filter(func(c): return bool(c[0].get("priority", false)))
		if not first.is_empty():
			tiers[name] = first
	for name in TIERS:
		if name != "beat" and quiet:
			break
		var pool: Array = tiers[name]
		if pool.is_empty():
			continue
		var total := 0
		for c in pool:
			total += maxi(1, int(c[0].get("weight", 1)))
		var roll := rng.randi_range(1, total)
		for c in pool:
			roll -= maxi(1, int(c[0].get("weight", 1)))
			if roll <= 0:
				return _tagged(build(deck, c[0], c[1], ctx.get("club", {}), rng, w), "ambient")
	return {}


## One of the candidates by weight ([card, subject]); a priority card first.
static func _weighted(pool: Array, rng: RandomNumberGenerator, priority_first: bool) -> Array:
	if pool.is_empty():
		return []
	if priority_first:
		var first: Array = pool.filter(func(c): return bool(c[0].get("priority", false)))
		if not first.is_empty():
			pool = first
	var total := 0
	for c in pool:
		total += maxi(1, int(c[0].get("weight", 1)))
	var roll := rng.randi_range(1, total)
	for c in pool:
		roll -= maxi(1, int(c[0].get("weight", 1)))
		if roll <= 0:
			return c
	return pool[pool.size() - 1]


## Marks a built card with its week tier; an empty card is left as it is.
static func _tagged(card: Dictionary, t: String) -> Dictionary:
	if not card.is_empty():
		card["tier"] = t
	return card


## A card's tier: its own, else an arc follow-up is urgent, a card about the
## club's run reactive, and the rest ambient.
static func card_tier(t: Dictionary) -> String:
	var own := str(t.get("tier", ""))
	if CARD_TIERS.has(own):
		return own
	if not (t.get("needs", {}) as Dictionary).is_empty():
		return "urgent"
	if bool(t.get("topical", false)):
		return "reactive"
	return "ambient"


## Something happened that a reactive card answers (a mate dropped, a clash at
## training): stamped on its holder (a player id, or "club") with the week and,
## if it has one, the other player in it. A newer one of the same name replaces it.
static func note_event(story: Dictionary, name: String, who: String, w: int, other := "") -> void:
	ensure(story)
	if not story["events"].has(who):
		story["events"][who] = {}
	story["events"][who][name] = {"w": w, "other": other}


## The event a card's trigger names, still fresh for this holder and not yet
## answered by a card: {"w", "other"}, or {} when there is none.
static func fresh_event(t: Dictionary, story: Dictionary, who: String, w: int) -> Dictionary:
	var trig: Dictionary = t.get("trigger", {})
	var ev: Dictionary = (story.get("events", {}) as Dictionary).get(who, {})
	var rec: Variant = ev.get(str(trig.get("event", "")), {})
	if not (rec is Dictionary) or (rec as Dictionary).is_empty() or bool((rec as Dictionary).get("used", false)):
		return {}
	var at := int((rec as Dictionary).get("w", NEVER))
	if at <= NEVER / 2 or played_between(at, w) > clampi(int(trig.get("within", REACTIVE_WITHIN)), 0, REACTIVE_WITHIN_MAX):
		return {}
	return rec


## An arc is told in order: while its middle beat can still come for him (its
## flag set, its window open, not yet dealt), the arc's end waits, and once an
## end is due the middle comes first among the beats. Behind a busy run of
## other beats the captain's contract was signed before the talk about it was
## ever had (story suite, Linux, 2026-11-15).
static func _middle_before_end(deck: Array, tiers: Dictionary, story: Dictionary, w: int) -> void:
	var held := {}
	var rushed := {}
	for c in tiers["beat"]:
		var t: Dictionary = c[0]
		if str(t.get("beat", "")) != "end" or str(t.get("arc", "")) == "":
			continue
		var who := str((c[1] as Dictionary).get("id", "club")) if str((c[1] as Dictionary).get("kind", "")) != "club" else "club"
		for m in _middles_waiting(deck, str(t["arc"]), who, story, w):
			held[str(t["id"])] = true
			rushed[m] = true
	if held.is_empty():
		return
	var beats: Array = (tiers["beat"] as Array).filter(func(c): return not held.has(str(c[0]["id"])))
	var first: Array = beats.filter(func(c): return rushed.has(str(c[0]["id"])))
	tiers["beat"] = first if not first.is_empty() else beats


## The middle beats of an arc that can still come for this subject: flag set,
## window not shut, none of the arc's middles dealt since it began.
static func _middles_waiting(deck: Array, arc: String, who: String, story: Dictionary, w: int) -> Array:
	var rec: Dictionary = story["arcs"].get(arc + "|" + who, {})
	if str(rec.get("state", "")) != "open" or rec.has("middle"):
		return []
	var out := []
	for m in deck:
		if str(m.get("arc", "")) != arc or str(m.get("beat", "")) != "middle":
			continue
		var needs: Dictionary = m.get("needs", {})
		var set_at := int((story["flags"].get(who, {}) as Dictionary).get(str(needs.get("flag", "")), NEVER))
		if set_at == NEVER or w - set_at > int(needs.get("within", 30)):
			continue
		if int(story["last"].get(str(m["id"]), NEVER)) >= int(rec.get("start", w)):
			return []   # dealt already (a save made before the middle was marked)
		out.append(str(m["id"]))
	return out


## A card's kind in the draw: "beat" when it needs an arc's earlier step, "start" when it opens an arc, otherwise "one_off".
static func tier(t: Dictionary) -> String:
	if not (t.get("needs", {}) as Dictionary).is_empty():
		return "beat"
	if str(t.get("arc", "")) != "":
		return "start"
	return "one_off"


## Who the card would be about this week, or {} when it cannot come up:
## {"kind": "club"} or the chosen player's facts.
static func eligible_subject(t: Dictionary, ctx: Dictionary, story: Dictionary, w: int,
		rng: RandomNumberGenerator, skip_pid := "") -> Dictionary:
	var id := str(t["id"])
	if bool(t.get("scripted", false)):
		return {}   # dealt by the game itself (the result of a role trial), never drawn
	# A club deck's card comes up only for its club; a controversy only with the switch on.
	var deck := str(t.get("club", ""))
	if deck != "" and deck != str((ctx.get("club", {}) as Dictionary).get("club_deck", "")):
		return {}
	if bool(t.get("controversy", false)) and int((ctx.get("club", {}) as Dictionary).get("controversies", 1)) == 0:
		return {}
	if not (t.get("phase", ["regular"]) as Array).has(str(ctx.get("phase", "regular"))):
		return {}
	# A week off in the finals: only the cards written for it.
	if bool((ctx.get("club", {}) as Dictionary).get("finals_bye", false)) and not bool(t.get("bye", false)):
		return {}
	if played_between(int(story["last"].get(id, NEVER)), w) < int(t.get("cooldown", 0)):
		return {}
	var per := int(t.get("per_season", 0))
	if per > 0 and int(story["season"].get(id, 0)) >= per:
		return {}
	# A priority card (September's) is not held back by the mix of the last five weeks.
	# A bonding week deals from the bonding deck alone, so the mix never holds it back.
	if category_count(story, str(t["category"]), w) >= DIVERSITY_MAX and not bool(t.get("priority", false)) and not bool(t.get("always", false)) 			and str(ctx.get("phase", "")) != "bonding":
		return {}
	var club: Dictionary = ctx.get("club", {})
	if not meets(club, t.get("when", {}), story["flags"].get("club", {})):
		return {}
	# A card about this week's opponent waits out a week with no opponent (a bye).
	if not bool(club.get("has_opp", true)) and names_opp(t):
		return {}
	var subject: Dictionary = t.get("subject", {})
	var trig: Dictionary = t.get("trigger", {})
	# The council seats the card speaks through: none filled, no card.
	var bind := advisor_facts(t, club)
	if bind.is_empty() and not (t.get("advisors", []) as Array).is_empty():
		return {}
	if str(subject.get("kind", "club")) != "player":
		if not _arc_open_ok(t, story, "club", w):
			return {}
		var cs := {"kind": "club"}
		if not trig.is_empty():
			var ev := fresh_event(t, story, "club", w)
			if ev.is_empty():
				return {}
			cs["_event_at"] = int(ev["w"])
			cs["_event"] = str(trig["event"])
		if not bind.is_empty():
			cs["_bind"] = bind
		return cs
	var fits := []
	var extra := {}
	for p in ctx.get("players", []):
		var pid := str(p["id"])
		if pid == skip_pid:
			continue
		if bool(t.get("always", false)) and story["season"].has(_always_key(id, pid)):
			continue
		# The same card about the same player at most this often in a season (a kid told
		# he isn't ready is not asked again ten weeks later).
		var sps := int(t.get("subject_per_season", 0))
		if sps > 0 and int(story["season"].get(_always_key(id, pid), 0)) >= sps:
			continue
		# No wait means no wait: Round 1's cards are drawn when the season is made, so
		# their stamp is later than a pre-season week and the gap reads negative.
		var wait := int(t.get("subject_cooldown", 0))
		if wait > 0:
			var since := played_between(int(story["subj"].get(pid, NEVER)), w)
			var series := str(t.get("series", ""))
			if series == "":
				if since < wait:
					continue
			elif since < mini(wait, SERIES_GAP) or played_between(int(story["subj"].get(_series_key(series, pid), NEVER)), w) < wait:
				continue
		if not meets(p, subject.get("where", {}), story["flags"].get(pid, {})):
			continue
		if not _arc_open_ok(t, story, pid, w):
			continue
		var add := {}
		if not trig.is_empty():
			var ev := fresh_event(t, story, pid, w)
			if ev.is_empty():
				continue
			add["_event_at"] = int(ev["w"])
			add["_event"] = str(trig["event"])
			add["_event_other"] = str(ev.get("other", ""))
		if not (t.get("actor_b", {}) as Dictionary).is_empty():
			var b := actor_b_facts(t, p, ctx.get("players", []), str(add.get("_event_other", "")), story, w)
			if b.is_empty():
				continue   # nobody fits the second part: the card cannot come for him
			add.merge(b, true)
		extra[pid] = add
		fits.append(p)
	# A card that leans to one kind of player (its subject's "prefer") goes to him
	# when anyone fits, and to the rest only when nobody does.
	var lean: Dictionary = subject.get("prefer", {})
	if not lean.is_empty():
		var first_choice := fits.filter(func(q): return meets(q, lean, story["flags"].get(str(q["id"]), {})))
		if not first_choice.is_empty():
			fits = first_choice
	var got := choose(fits, str(subject.get("pick", "random")), rng)
	if got.is_empty():
		return got
	var add2: Dictionary = extra.get(str(got["id"]), {})
	if add2.is_empty() and bind.is_empty():
		return got
	got = got.duplicate()
	var b2: Dictionary = (add2.get("_bind", {}) as Dictionary).duplicate()
	b2.merge(bind, true)
	add2.erase("_bind")
	got.merge(add2, true)
	if not b2.is_empty():
		got["_bind"] = b2
	return got


## The card's second player for the subject `p`: who he is to him (the role),
## found on your list among `players`, and meeting the card's conditions on him.
## {"_b_id", "_bind": {player_b, first_b, first_b_s, b_id}}, or {} when nobody fits
## (an older save has no ties, so a card that needs one simply does not come).
static func actor_b_facts(t: Dictionary, p: Dictionary, players: Array, event_other: String, story: Dictionary, w := 0) -> Dictionary:
	var ab: Dictionary = t.get("actor_b", {})
	var role := str(ab.get("role", ""))
	var bid := event_other if role == "other" else str((p.get("actors", {}) as Dictionary).get(role, ""))
	if role == "teammate":
		# Anyone on the list but him who fits, picked as a subject is (a bond
		# the card is about to make, not one he already has).
		var fits := players.filter(func(q): return str(q["id"]) != str(p["id"]) \
				and meets(q, ab.get("where", {}), story["flags"].get(str(q["id"]), {})))
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([str(t.get("id", "")), str(p["id"]), w])
		bid = str(choose(fits, str(ab.get("pick", "random")), rng).get("id", ""))
	if role == "incumbent":
		# Always the man holding his spot this week, never an older tie: a rival
		# from last year may be out of the side or in another position now.
		bid = spot_holder(p, players, ab.get("where", {}), story)
	if role == "understudy":
		bid = understudy(p, players, ab.get("where", {}), story, int(ab.get("gap", UNDERSTUDY_GAP)))
	if bid == "" or bid == str(p["id"]):
		return _b_fallback(ab)
	for q in players:
		if str(q["id"]) != bid:
			continue
		if not meets(q, ab.get("where", {}), story["flags"].get(bid, {})):
			return _b_fallback(ab)
		var nm := str(q.get("name", ""))
		var first := str(q.get("first", nm))
		# His levers (player_facts "temper"), so a move on him is sized as he feels it.
		return {"_b_id": bid, "_bind": {"player_b": nm, "first_b": first, "first_b_s": CopyRules.possessive(first), "b_id": bid,
				"b_temper": (q.get("temper", {}) as Dictionary).duplicate()}}
	return _b_fallback(ab)


## The man in his spot (director 2026-12-06, row 214: "Find him by position"):
## the best man in the side who plays his position and is rated above him,
## or "" when nobody is (or his position is unknown).
static func spot_holder(p: Dictionary, players: Array, where: Dictionary, story: Dictionary) -> String:
	var pos := str(p.get("pos", ""))
	if pos == "":
		return ""
	var flags: Dictionary = story.get("flags", {})
	var best := ""
	var best_ovr := int(p.get("overall", 0))
	for q in players:
		var qid := str(q.get("id", ""))
		if qid == str(p["id"]) or not bool(q.get("selected", false)) or str(q.get("pos", "")) != pos:
			continue
		if int(q.get("overall", 0)) > best_ovr and meets(q, where, flags.get(qid, {})):
			best = qid
			best_ovr = int(q.get("overall", 0))
	return best


## An understudy is this young at most.
const UNDERSTUDY_AGE := 23.0
## And rates within this many points of the man ahead of him, when the card does not say.
const UNDERSTUDY_GAP := 5


## The kid ready to take his spot: the one he has taught (his protege) if that kid
## is out of the side and close enough, else the best-rated kid who plays his
## position and is out of the side. "" when nobody is close (or his position is unknown).
static func understudy(p: Dictionary, players: Array, where: Dictionary, story: Dictionary, gap: int) -> String:
	var pos := str(p.get("pos", ""))
	if pos == "":
		return ""
	var flags: Dictionary = story.get("flags", {})
	var taught := str((p.get("actors", {}) as Dictionary).get("protege", ""))
	var best := ""
	var best_ovr := -1
	for q in players:
		var qid := str(q.get("id", ""))
		var ovr := int(q.get("overall", 0))
		if qid == str(p["id"]) or bool(q.get("selected", false)) or int(p.get("overall", 0)) - ovr > gap \
				or not meets(q, where, flags.get(qid, {})):
			continue
		if qid == taught:
			return qid
		if str(q.get("pos", "")) == pos and float(q.get("age", 99.0)) <= UNDERSTUDY_AGE and ovr > best_ovr:
			best = qid
			best_ovr = ovr
	return best


## No second player fits: a card that needs one is not dealt ({}); one marked
## `"required": false` reads its `fallback` words ("a senior teammate") and
## its "b" effects reach nobody.
static func _b_fallback(ab: Dictionary) -> Dictionary:
	if bool(ab.get("required", true)):
		return {}
	var words := str(ab.get("fallback", "a teammate"))
	return {"_b_id": "", "_bind": {"player_b": words, "first_b": words,
			"first_b_s": words + "'s", "b_id": "", "b_temper": {}}}


## The facts for the card's advisors ({advisor_name}, {advisor_role}, and
## {<seat>_name} / {<seat>_role} for each seat), from the club's council
## (club facts "advisors": {seat: {"name", "role"}}). {} when a required seat is empty.
static func advisor_facts(t: Dictionary, club: Dictionary) -> Dictionary:
	var out := {}
	var seated: Dictionary = club.get("advisors", {})
	for a in (t.get("advisors", []) as Array):
		var seat := str(a.get("seat", "")) if a is Dictionary else str(a)
		var required := bool(a.get("required", true)) if a is Dictionary else true
		var who: Dictionary = seated.get(seat, {})
		var role := str(who.get("role", ADVISOR_SEATS.get(seat, seat)))
		var nm := str(who.get("name", ""))
		if nm == "":
			if required:
				return {}
			nm = "the " + role
		out["%s_name" % seat] = nm
		out["%s_role" % seat] = role
		if not out.has("advisor_name"):
			out["advisor_name"] = nm
			out["advisor_role"] = role
	return out


## Arc rules for one subject: a follow-up needs his flag inside its window and
## his arc still open; a start needs no earlier run of that arc for him.
static func _arc_open_ok(t: Dictionary, story: Dictionary, who: String, w: int) -> bool:
	var arc := str(t.get("arc", ""))
	var needs: Dictionary = t.get("needs", {})
	if not needs.is_empty():
		var set_at := int((story["flags"].get(who, {}) as Dictionary).get(str(needs.get("flag", "")), NEVER))
		if set_at == NEVER:
			return false
		var since := w - set_at
		if since < int(needs.get("after", 1)) or since > int(needs.get("within", 30)):
			return false
		if arc != "":
			return str((story["arcs"].get(arc + "|" + who, {}) as Dictionary).get("state", "")) == "open"
		return true
	if arc != "":
		return not story["arcs"].has(arc + "|" + who)
	return true


## Do these facts meet the conditions? `x_min`, `x_max`, `x_every` (a positive
## multiple), plain equality, and flag / no_flag against the holder's flags.
static func meets(facts: Dictionary, cond: Dictionary, flags: Dictionary) -> bool:
	for k in cond:
		var key := str(k)
		var v = cond[k]
		if key == "flag":
			if not flags.has(str(v)):
				return false
		elif key == "no_flag":
			if flags.has(str(v)):
				return false
		elif key.ends_with("_min"):
			if float(facts.get(key.trim_suffix("_min"), -INF)) < float(v):
				return false
		elif key.ends_with("_max"):
			if float(facts.get(key.trim_suffix("_max"), INF)) > float(v):
				return false
		elif key.ends_with("_any") or key.ends_with("_none"):
			# A list fact (his temperament): any of these, or none of them.
			var any := key.ends_with("_any")
			var have_list: Array = facts.get(key.trim_suffix("_any" if any else "_none"), [])
			var hit := false
			for x in (v if v is Array else [v]):
				if have_list.has(str(x)):
					hit = true
			if hit != any:
				return false
		elif key.ends_with("_every"):
			var n := int(facts.get(key.trim_suffix("_every"), 0))
			if n <= 0 or n % maxi(1, int(v)) != 0:
				return false
		else:
			# A number in a card (JSON reads 5 as 5.0) equals the same number in a fact.
			var have = facts.get(key, "")
			if (v is float or v is int) and (have is float or have is int):
				if float(have) != float(v):
					return false
			elif str(have) != str(v):
				return false
	return true


## The card's player among those who fit: "random", "highest:<fact>",
## "lowest:<fact>" or "random_top:<n>:<fact>" (one of the top n). {} for none.
static func choose(fits: Array, pick: String, rng: RandomNumberGenerator) -> Dictionary:
	if fits.is_empty():
		return {}
	var parts := pick.split(":")
	if parts[0] == "random":
		return fits[rng.randi_range(0, fits.size() - 1)]
	var fact := parts[parts.size() - 1]
	var sorted := fits.duplicate()
	sorted.sort_custom(func(a, b): return float(a.get(fact, 0)) > float(b.get(fact, 0)) \
			or (float(a.get(fact, 0)) == float(b.get(fact, 0)) and str(a["id"]) < str(b["id"])))
	if parts[0] == "lowest":
		return sorted[sorted.size() - 1]
	if parts[0] == "random_top":
		var n := mini(int(parts[1]), sorted.size())
		return sorted[rng.randi_range(0, n - 1)]
	return sorted[0]


## Where the story keeps the week a card of this series was last about him.
static func _series_key(series: String, pid: String) -> String:
	return "%s|%s" % [series, pid]


## How many cards of a category came in the last DIVERSITY_WEEKS weeks.
static func category_count(story: Dictionary, cat: String, w: int) -> int:
	var n := 0
	for row in story["cats"]:
		if str(row[1]) == cat and w - int(row[0]) < DIVERSITY_WEEKS:
			n += 1
	return n


## Records a dealt card: its week, its counts, the event it answers as used, the week its player and series were last dealt, and its category (the last ten kept).
static func _record_pick(story: Dictionary, card: Dictionary, w: int) -> void:
	var id := str(card["tid"])
	story["last"][id] = w
	story["seen"][id] = int(story["seen"].get(id, 0)) + 1
	story["season"][id] = int(story["season"].get(id, 0)) + 1
	var pid := str(card.get("player_id", ""))
	# The event the card answers is answered: it never brings another card.
	if str(card.get("event", "")) != "":
		var holder := pid if pid != "" else "club"
		var ev: Variant = ((story.get("events", {}) as Dictionary).get(holder, {}) as Dictionary).get(str(card["event"]), {})
		if ev is Dictionary and not (ev as Dictionary).is_empty():
			ev["used"] = true
	if pid != "":
		story["subj"][pid] = w
		var k := _always_key(id, pid)
		story["season"][k] = int(story["season"].get(k, 0)) + 1
		if str(card.get("series", "")) != "":
			story["subj"][_series_key(str(card["series"]), pid)] = w
	(story["cats"] as Array).append([w, str(card["category"])])
	while (story["cats"] as Array).size() > 10:
		(story["cats"] as Array).pop_front()


## The card as the hub shows it, with what each choice does already worded
## (so the hint is generated from the very effects that will apply).
static func build(deck: Array, t: Dictionary, subj: Dictionary, club: Dictionary, rng: RandomNumberGenerator, w: int) -> Dictionary:
	var player := str(subj.get("kind", "")) != "club"
	var facts: Dictionary = club.duplicate()
	if player:
		facts.merge(subj, true)
	# The second player's and the advisors' names, for the card's words.
	facts.merge(subj.get("_bind", {}), true)
	# One mechanic, each club's own words (club_variants): the club's title,
	# text, stakes and choice words over the shared card's.
	var cv: Dictionary = (t.get("club_variants", {}) as Dictionary).get(str(club.get("club_deck", "")), {})
	var titles: Array = cv.get("title", t["title"])
	var texts: Array = cv.get("text", t["text"])
	var cv_choices: Dictionary = cv.get("choices", {})
	var options := []
	for c0 in t["choices"]:
		var c: Dictionary = c0
		if cv_choices.has(str(c["key"])):
			c = c.duplicate()
			c.merge(cv_choices[str(c["key"])], true)
		if not meets(facts, c.get("when", {}), {}):
			continue
		var detail := " ".join(PackedStringArray([describe(c, facts), fill(str(c.get("note", "")), facts)])).strip_edges()
		options.append({"key": str(c["key"]), "label": fill(str(c["label"]), facts), "detail": detail,
				"rule": fill(str(c.get("rule", "")), facts),
				"effects": (c.get("effects", []) as Array).duplicate(true), "result": fill(str(c.get("result", "")), facts)})
	var card := {"key": str(t["id"]), "tid": str(t["id"]), "story": true, "category": str(t["category"]),
			"default": int(t.get("default", -1)), "week": w, "facts": facts,
			"title": variant(titles, facts, rng),
			"text": variant(texts, facts, rng),
			"options": options}
	var stakes := str(cv.get("stakes", t.get("stakes", "")))
	if stakes != "":
		card["stakes"] = fill(stakes, facts)
	if subj.has("_b_id"):
		card["player_b_id"] = str(subj["_b_id"])
	if str(subj.get("_event", "")) != "":
		card["event"] = str(subj["_event"])
	if bool(t.get("choice_notes", false)):
		card["choice_notes"] = true
	if player:
		card["player_id"] = str(subj["id"])
		if str(t.get("series", "")) != "":
			card["series"] = str(t["series"])
	if str(t.get("arc", "")) != "":
		card["arc"] = str(t["arc"])
		card["beat"] = str(t.get("beat", ""))
		card["window"] = arc_window(deck, str(t["arc"]), t)
	var un: Dictionary = t.get("unanswered", {})
	var cost := int(un.get("board", 0))
	if cost != 0:
		card["unanswered"] = {"board": cost, "text": fill(str(un.get("text", "")), facts),
				"hint": "Say nothing: %s" % _board_words(cost).to_lower()}
	# Saying nothing can cost the player's trust instead (a card about what he asked for).
	var trust_cost := int(un.get("trust", 0))
	if trust_cost != 0 and player:
		card["unanswered"] = {"trust": trust_cost, "why": fill(str(un.get("why", "")), facts),
				"text": fill(str(un.get("text", "")), facts),
				"hint": "Say nothing: %s" % fill(_trust_words(trust_cost, int(facts.get("trust", 0))), facts)}
	return card


## One of a card's title or text variants. A variant may be a case,
## {"when": {facts}, "text": "..."}: the first case whose facts hold is the one
## (the card says what is true this week); else one plain line, chosen by the
## story stream as it always was.
static func variant(list: Array, facts: Dictionary, rng: RandomNumberGenerator) -> String:
	var pick := rng.randi_range(0, list.size() - 1)
	for v in list:
		if v is Dictionary and meets(facts, (v as Dictionary).get("when", {}), {}):
			return fill(str((v as Dictionary).get("text", "")), facts)
	var plain := list.filter(func(v): return not (v is Dictionary))
	if plain.is_empty():
		return ""
	return fill(str(list[pick] if not (list[pick] is Dictionary) else plain[0]), facts)


## A small chance that was written on a card, rolled once from the save's
## seed, the year, the week and the card, so the same save gives the same
## answer however often it is reloaded.
static func risk_hit(seed: int, year: int, week: int, key: String, chance: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("risk|%d|%d|%d|%s" % [seed, year, week, key])
	return rng.randi_range(1, 100) <= chance


## How long an arc waits for its next beat: the longest window of its
## follow-ups (a card may carry "_window" to say so itself, as tests do).
static func arc_window(deck: Array, arc: String, t: Dictionary = {}) -> int:
	if t.has("_window"):
		return int(t["_window"])
	var most := 0
	for c in deck:
		if str(c.get("arc", "")) == arc:
			most = maxi(most, int((c.get("needs", {}) as Dictionary).get("within", 0)))
	return maxi(most, 1)


## After a card is answered (or settles by default): flags its choice sets,
## and the arc it belongs to opens, moves on or ends.
static func record_choice(story: Dictionary, card: Dictionary, choice: int, w: int) -> void:
	ensure(story)
	var opts: Array = card.get("options", [])
	var pid := str(card.get("player_id", ""))
	var set_any := false
	if choice >= 0 and choice < opts.size():
		for e in (opts[choice] as Dictionary).get("effects", []):
			if str(e.get("op", "")) != "flag":
				continue
			var who := "club" if str(e.get("on", "subject")) == "club" or pid == "" else pid
			if not story["flags"].has(who):
				story["flags"][who] = {}
			story["flags"][who][str(e.get("name", ""))] = w
			set_any = true
	var arc := str(card.get("arc", ""))
	if arc == "":
		return
	var key := arc + "|" + (pid if pid != "" else "club")
	var beat := str(card.get("beat", ""))
	if beat == "end":
		if story["arcs"].has(key):
			story["arcs"][key]["state"] = "done"
			story["arcs"][key]["ended"] = w
		return
	if beat == "start" and not set_any:
		return   # a start whose choice sets nothing never began
	var rec: Dictionary = story["arcs"].get(key, {"start": w, "state": "open"})
	rec["until"] = w + int(card.get("window", 1))
	if beat == "middle":
		rec["middle"] = w
	story["arcs"][key] = rec


## Arcs nobody came back to inside their window close as lapsed.
static func lapse_arcs(story: Dictionary, w: int) -> void:
	for key in story["arcs"]:
		var rec: Dictionary = story["arcs"][key]
		if str(rec.get("state", "")) == "open" and w > int(rec.get("until", w)):
			rec["state"] = "lapsed"
			rec["ended"] = w


## A lever's size after trust: an effect marked "scale": "trust" lands harder
## with a player who trusts you (Trust.scaled). Used for the hint and the apply.
static func effect_d(e: Dictionary, facts: Dictionary) -> int:
	var d := int(e.get("d", 0))
	if str(e.get("scale", "")) == "trust":
		d = Trust.scaled(d, int(facts.get("trust", 0)))
	# Sized by how he takes it (Temperament.scale, lever `temper`): his own
	# move, or the second player's by his (b_temper), so the gate shows the
	# number the man will feel.
	var lever := str(e.get("temper", ""))
	var temper_who := str(e.get("who", "subject"))
	if lever != "" and (temper_who == "subject" or temper_who == "b"):
		var levers: Dictionary = facts.get("temper" if temper_who == "subject" else "b_temper", {})
		var mult := float(levers.get(lever, 1.0))
		if mult != 1.0 and d != 0:
			d = int(signf(d)) * maxi(1, roundi(absf(d) * mult))
			# An opinion move never passes the step a card may make (Opinion.card_move).
			if str(e.get("op", "")) == "trust":
				d = clampi(d, -Opinion.STEP_MAX, Opinion.STEP_MAX)
	return d


## A group opinion move (the leaders, the Indigenous players) sized for one
## man by his own temperament, when the card marks a lever.
static func group_d(e: Dictionary, q: Dictionary) -> int:
	var d := int(e.get("d", 0))
	var lever := str(e.get("temper", ""))
	if lever == "" or d == 0:
		return d
	var mult := Temperament.scale(q, lever)
	if mult == 1.0:
		return d
	return clampi(int(signf(d)) * maxi(1, roundi(absf(d) * mult)), -Opinion.STEP_MAX, Opinion.STEP_MAX)


## Fills a card line's {tokens} from the facts, adding {name_s} (his possessive) when the line needs it.
static func fill(s: String, facts: Dictionary) -> String:
	if not s.contains("{"):
		return s
	# {name_s}: the player's possessive ("Smith's", "Daniels'"), for any card that has his name.
	if s.contains("{name_s}") and facts.has("name") and not facts.has("name_s"):
		facts = facts.duplicate()
		facts["name_s"] = CopyRules.possessive(str(facts["name"]))
	return s.format(facts).replace("Bulldogs's", "Bulldogs'")


## Names from a ranked list of players, in a card's result line: {best3} is
## the three at the top, {worst2} the two at the bottom (never the same player
## as one of the best). `rows` are {"name": String} already best first, so the
## caller decides what "best" means (a time trial ranks running fitness).
## Without enough names a token says "nobody" rather than leave braces.
static func fill_ranked(s: String, rows: Array) -> String:
	if not s.contains("{"):
		return s
	var re := RegEx.create_from_string(RANKED_TOKEN)
	var best_n := 0
	for m in re.search_all(s):
		if m.get_string(1) == "best":
			best_n = maxi(best_n, int(m.get_string(2)))
	var out := s
	for m in re.search_all(s):
		var n := int(m.get_string(2))
		var picked: Array
		if m.get_string(1) == "best":
			picked = rows.slice(0, n)
		else:
			picked = rows.slice(maxi(best_n, rows.size() - n), rows.size())
			picked.reverse()
		var names: Array = picked.map(func(r): return str(r["name"]))
		out = out.replace(m.get_string(), name_list(names))
	return out


## "A", "A and B", "A, B and C".
static func name_list(names: Array) -> String:
	if names.is_empty():
		return "nobody"
	if names.size() == 1:
		return str(names[0])
	return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), str(names[names.size() - 1])]


## What a choice does, in a coach's words, from its effects.
static func describe(c: Dictionary, facts: Dictionary) -> String:
	var out: PackedStringArray = []
	for e in c.get("effects", []):
		var s := _trial_words(e) if str(e.get("op", "")) == "role_trial" else _effect_words(e, facts)
		if s != "":
			out.append(fill(s, facts))
	return " ".join(out)


## The marker that opens the Gain line.
const GAIN_MARK := "Gain: "
## The marker that opens the Consequence line.
const COST_MARK := "Consequence: "
## What the lines quote, from the rules they describe (tests/test_story.gd pins
## each against the rule's own constant, so a retune cannot leave a line behind).
## A full senior game's development (GameState.XP_SENIOR_GAME).
const SENIOR_GAME_XP := 37
## His legs at the first bounce after a heavy week (MatchSim._start_energy).
const HEAVY_LEGS_START := 88
## An early extension's premium over today's price (ClubLife.early_price) and
## the lift signing gives him (ClubStories._extend).
const EARLY_PREMIUM_PCT := 15
## The morale lift signing an early extension gives him (see the comment above EARLY_PREMIUM_PCT).
const EXTEND_MORALE := 8
## What a promise to the board moves on top of the result (GameState._board_after_round).
const PROMISE_WIN_UP := 8
## What a promise to the board costs on a loss or draw (see the comment above PROMISE_WIN_UP).
const PROMISE_WIN_DOWN := 10
## What a broken promise costs the group's togetherness (GameState._board_after_round).
const BROKEN_TOGETHER := 2
## Trust lost when a promise made on a card is broken after the match: a game, a run.
const BROKEN_PROMISE_TRUST := -8
## Trust lost when a promised run of games is broken (see the comment above BROKEN_PROMISE_TRUST).
const BROKEN_RUN_TRUST := -10


## What a choice does, as the coach weighs it: what he gains, then what it
## costs, each its own short line behind a plain marker, from the very effects
## that will apply, so the line cannot drift from the mechanic and a new card
## gets it for free. Every line carries its size, in percentages a coach reads
## the way he reads a ladder (director, 2026-10-18: "his morale up 15%",
## "about 20% of the time"): morale and board confidence run 0 to 100 and trust
## and togetherness -100 to 100, so one step is 1%. A dice roll says its chance.
## A cost that only happens if the coach later breaks a promise or the dice
## fall wrong says so. The game never says which choice is better. Effects that
## change nothing the coach feels (a flag, a note) show nothing; no lines at all
## when a choice does nothing mechanical.
## As lines: any notes, then the Gain line, then the Consequence line. Morale
## moves for the same group the same way print once, with their total.
static func stakes_lines(effects: Array, facts: Dictionary) -> PackedStringArray:
	var gains: PackedStringArray = []
	var costs: PackedStringArray = []
	var notes: PackedStringArray = []
	# Morale moves for the same group the same way are one move: two of them (a
	# card's own lift and a promise's thrill) print once, with their total.
	var morale_at := {}   # "gain|subject" -> [line index, total]
	for e in effects:
		for part in _effect_parts(e, facts):
			var s := fill(str(part[1]), facts)
			var into: PackedStringArray = notes if str(part[0]) == "note" else (gains if str(part[0]) == "gain" else costs)
			if part.size() > 3:
				var mk := "%s|%s" % [str(part[0]), str(part[2])]
				if morale_at.has(mk):
					var slot: Array = morale_at[mk]
					slot[1] = int(slot[1]) + int(part[3])
					into[int(slot[0])] = _morale_words(int(slot[1]), str(part[2]))
					continue
				morale_at[mk] = [into.size(), int(part[3])]
				into.append(s)
				continue
			if not into.has(s):
				into.append(s)
	var out: PackedStringArray = []
	if not notes.is_empty():
		out.append(" ".join(notes))
	if not gains.is_empty():
		out.append(GAIN_MARK + " ".join(_named(gains, facts)))
	if not costs.is_empty():
		out.append(COST_MARK + " ".join(_named(costs, facts)))
	return out


## The same stakes as chips (row 167, director 2026-11-12: "Gain and Cost as
## chips (icon and number, sentence on tap)"). One chip for each thing a choice
## moves: {kind, what, fig, when, text}. `what` is what it moves (its icon),
## `fig` its size as a signed figure, `when` the condition it happens on ("" when
## it always does), `text` its own sentence in stakes_lines' words. Notes first,
## then gains, then costs; two morale moves for one group are one chip, with
## their total.
static func stakes_chips(effects: Array, facts: Dictionary) -> Array:
	var notes := []
	var gains := []
	var costs := []
	var morale_at := {}
	for e in effects:
		for c0 in _chips_of(e, facts, ""):
			var c: Dictionary = c0
			var into: Array = notes if c["kind"] == "note" else (gains if c["kind"] == "gain" else costs)
			if c.has("who"):
				var mk := "%s|%s" % [c["kind"], c["who"]]
				if morale_at.has(mk):
					var was: Dictionary = morale_at[mk]
					was["d"] = int(was["d"]) + int(c["d"])
					was["fig"] = _signed(int(was["d"]), "%")
					was["text"] = fill(_morale_words(int(was["d"]), str(was["who"])), facts)
					continue
				morale_at[mk] = c
			var dup := false
			for o in into:
				if str(o["text"]) == str(c["text"]) and str(o["what"]) == str(c["what"]):
					dup = true
			if not dup:
				into.append(c)
	var out := notes + gains + costs
	# Two players' opinions on one choice: each says whose it is.
	if str(facts.get("b_id", "none")) != "" and effects.any(func(e): return str(e.get("op", "")) == "trust" and str(e.get("who", "")) == "b"):
		# First names do, unless they share one ("Jack" and "Jack").
		var same := str(facts.get("first", "")) == str(facts.get("first_b", ""))
		for c in out:
			if str(c["what"]) != "opinion":
				continue
			if str(c["when"]) == "":
				c["when"] = str(facts.get("name" if same else "first", ""))
			elif same and str(c["when"]) == str(facts.get("first_b", "")):
				c["when"] = str(facts.get("player_b", ""))
	for c in out:
		c["text"] = _named_one(str(c["text"]), facts)
		c.erase("who")
		c.erase("d")
	return out


## The chips one effect makes, `when` the condition it sits under (a roll's
## odds, the captain being listened to).
static func _chips_of(e: Dictionary, facts: Dictionary, when: String) -> Array:
	var op := str(e.get("op", ""))
	if bool(e.get("quiet", false)):
		return []
	var worded := str(e.get("line", "")) != ""
	if op == "odds" and not worded:
		var rolled := []
		var hit := int(e.get("chance", 0))
		for side in [["hit", hit], ["miss", 100 - hit]]:
			for ne in e.get(str(side[0]), []):
				for c in _chips_of(ne, facts, _and_when(when, "%s chance" % _pct(int(side[1])))):
					c["text"] = "%s chance: %s" % [_pct(int(side[1])), c["text"]]
					c.erase("who")
					rolled.append(c)
		return rolled
	if op == "delegate" and not worded:
		var held := [{"kind": "note", "what": "captain", "fig": "", "when": "", "text": fill(_standing_words(facts), facts)}]
		for pair in [["held", "If the group listens, ", "if they listen"], ["failed", "If it doesn't, ", "if they don't"]]:
			for ne in e.get(str(pair[0]), []):
				for c in _chips_of(ne, facts, _and_when(when, str(pair[2]))):
					c["text"] = str(pair[1]) + _lower_first(str(c["text"]))
					c.erase("who")
					held.append(c)
		return held
	var parts := _effect_parts(e, facts)
	var specs := [] if worded else _chip_specs(e, facts)
	var out := []
	if parts.is_empty():
		return out
	# A sentence that states two figures (heavy legs: short of fresh and the injury
	# risk) has a chip for each; the extra chip taps to the same sentence.
	for i in range(maxi(parts.size(), specs.size())):
		var p: Array = parts[mini(i, parts.size() - 1)]
		var text := fill(str(p[1]), facts)
		var sp: Array = specs[i] if i < specs.size() else _chip_guess(text)
		var c := {"kind": str(p[0]), "what": str(sp[0]), "fig": str(sp[1]), "text": text,
				"when": _and_when(when, str(sp[2]) if sp.size() > 2 else "")}
		# A line that names its own picture and few words (OffseasonCards).
		if e.has("words"):
			c.merge({"what": str(e["what"]), "fig": "", "words": str(e["words"]), "when": str(e.get("when", ""))}, true)
		if i < parts.size() and p.size() > 3 and when == "":
			c["who"] = str(p[2])
			c["d"] = int(p[3])
		if sp.size() > 3:
			c["say"] = fill(str(sp[3]), facts)
			c["more"] = sp.size() > 4
		out.append(c)
	return out


## The legs chip of a sore player: how far short of fresh he starts.
static func _sore_legs() -> String:
	return _signed(-(100 - roundi(ClubLife.SORE_LEGS)), "%")


## Two parts joined with a comma, or whichever one is not empty.
static func _and_when(a: String, b: String) -> String:
	return b if a == "" else (a if b == "" else "%s, %s" % [a, b])


## [what, figure(, when)] for each part _effect_parts gives an effect, in its
## order. An op not named here is read from its sentence (_chip_guess).
static func _chip_specs(e: Dictionary, facts: Dictionary) -> Array:
	var op := str(e.get("op", ""))
	var d := effect_d(e, facts)
	var who := str(e.get("who", "subject"))
	match op:
		"council":
			var v := int(round(float(Opinion.def(str(e.get("do", ""))).get("v", 0))))
			return [["loyalty", _signed(v, ""), str(facts.get("%s_name" % str(e.get("seat", "restless")), ""))]]
		"standing":
			var out := []
			if int(e.get("r", 0)) != 0:
				out.append(["respect", _signed(int(e["r"]), "")])
			if int(e.get("a", 0)) != 0:
				out.append(["authority", _signed(int(e["a"]), "")])
			return out
		"old_coach":
			var moved := [["opinion", _signed(d, ""), str(facts.get("old_name", ""))]]
			if str(e.get("said", "")) == "admitted":
				moved.append(["together", "He would work for you", ""])
			return moved
		"mates_band":
			return [["together", "A group forms", _pct(int(e.get("chance", 0))) + " chance"]]
		"mates":
			return [["opinion", _signed(int(round(float(Opinion.def("mate_backed").get("v", 0)))), ""), "each of his mates"]]
		"his_coach":
			return [["loyalty", _signed(int(round(float(Opinion.def(str(e.get("do", ""))).get("v", 0)))), "")]]
		"twos_talk":
			return [["opinion", _signed(-PlayerCalls.LIE_COST, ""), "if it was a lie"]]
		"asks_out":
			return [["leaves", "", "another player" if bool(e.get("next", false)) else ""]]
		"recruit":
			# [what, figure, when, words of its own, "more" for one only the tap tells].
			match str(e.get("do", "")):
				"play":
					var n := int(facts.get("recruit_short", 1))
					return [["respect", _signed(int(Promises.KEPT["recruit_games"][0]), ""), "once he has played 10 games"],
							["promise", "", "if he is fit", "He plays %s" % ("our next game" if n == 1 else "our next %s games" % MatchNotes.count_word(n))]]
				"captain", "share":
					var falls := _signed(Trust.opinion_move(0, RecruitPromises.HANDED_TRUST if str(e["do"]) == "captain" else RecruitPromises.SHARED_TRUST), "")
					return [["promise", "", "", "You keep your promise"], ["opinion", falls, fill("{captain_name}", facts), falls + " opinion of you"]]
			var games := str(facts.get("recruit_owed", "games")) == "games"
			return [["role", "", "", "You can leave him out"] if games else ["captain", "", "", "{captain_name} stays captain"],
					["opinion", _signed(-int(facts.get("recruit_drop", 8)), ""), fill("{name}", facts), _signed(-int(facts.get("recruit_drop", 8)), "") + " opinion of you"],
					["respect", _signed(int(Promises.BROKEN["recruit_games"][0]), "")],
					["leaves", "", "%s chance" % _pct(roundi(RecruitPromises.ASK_OUT * 100.0)), "{name} asks for a trade" if not games else "He asks for a trade"],
					["promise", "", "", "", "more"]]
		"president":
			return Presidents.effect_chips(facts, str(e.get("do", "")))
		"told":
			var chip := [str(e.get("what", "other")), str(e.get("fig", "")), str(e.get("when", ""))]
			# The few words on the card, when its picture and figure don't say it.
			if str(e.get("words", "")) != "":
				chip.append(str(e["words"]))
			return [chip]
		"crisis_goal":
			return [["board", "You know the target" if bool(e.get("ask", false)) else "No target given"]]
		"morale":
			return [["morale", _signed(d, "%")]]
		"board":
			return [["board", _signed(d, "%")]]
		"culture":
			return [["culture", _signed(d, "%")]]
		"trust":
			if GROUP_TRUST.has(who):
				return [["opinion", _signed(Trust.opinion_move(0, d), ""), fill(str(GROUP_WHOSE[who]), facts)]]
			var o := Trust.opinion_move(int(facts.get("trust", 0)), d)
			return [["opinion", _signed(o, "") if o != 0 else ("+" if d > 0 else "−") + "<1"]]
		"xp":
			return [["development", _signed(d, "")]]
		"forgo_xp":
			return [["development", _signed(-d, "")]]
		"fresh":
			return [["injury", _signed(-roundi((1.0 - ClubLife.FRESH_RISK) * 100.0), "%")]]
		"rest":
			# The risk he is spared, as a drop (a chip's sign carries the direction):
			# "playing, he would carry about a 3% chance" is injury −3%.
			var spared := _first_pct(fill("{sore_pct}" if str(e.get("spares", "")) == "sore" else "{injury_pct}", facts)) if facts.has("injury_pct") else ""
			return [["injury", "−" + spared if spared != "" else ""], ["games", _games(1)]]
		"sore":
			var chance := str(facts.get("sore_one_pct", "")) if who == "one" else _sore_chance(facts)
			return [["injury", _first_pct(fill(chance, facts))], ["legs", _sore_legs()]]
		"rush_back":
			if int(facts.get("pre_week", 0)) > 0:
				return []
			return [["games", ""], ["injury", _first_pct(fill(_sore_chance(facts), facts))], ["legs", _sore_legs()]]
		"heavy_legs":
			return [["legs", _signed(-(100 - HEAVY_LEGS_START), "%")],
					["injury", _signed(roundi((ClubLife.HEAVY_RISK - 1.0) * 100.0), "%")]]
		"expects_game":
			return [["promise", _games(1)]]
		"start_backing", "back_kid":
			return [["morale", _signed(Backing.THRILL, "%")], ["promise", _games(Backing.RUN_GAMES)]]
		"promise_win":
			return [["board", _signed(PROMISE_WIN_UP, "%"), "if we win"], ["board", _signed(-PROMISE_WIN_DOWN, "%"), "if we lose or draw"]]
		"slow_start":
			return [["slow", _pct(int(e.get("chance", 0)))]]
		"loss_sting":
			return [["morale", _signed(-absi(int(e.get("d", 0))), "%"), "%s chance if we lose" % _pct(int(e.get("chance", 0)))]]
		"role_trial":
			return [["role", _games(int(e.get("weeks", 3)))], ["role", _games(int(e.get("weeks", 3)))]]
		# The development talk: the promise is games in his new spot; the honest
		# "it's for depth" answer owes none.
		"dev_promise":
			return [["promise", _games(GameState.DEV_PROMISE_GAMES)]]
		"no_promise":
			return [["promise", _games(0)]]
		"on_record":
			return [["record", ""], ["authority", _signed(int(Promises.KEPT["finish"][1]), ""), "if we make it"],
					["respect", _signed(int(Promises.BROKEN["finish"][0]), ""), "if we miss"],
					["authority", _signed(int(Promises.BROKEN["finish"][1]), ""), "if we miss"]]
		"own_up":
			return [["promise", _games(0)]]
		"open_price":
			return [["money", _signed(-EARLY_PREMIUM_PCT, "%")]]
		"bond":
			return [["bond", "", str(facts.get("kid_name" if str(e.get("with", "b")) == "kid" else "player_b", ""))]]
		"bond_seed":
			return [["bond", _signed(int(e.get("n", 1)), "")]]
	return []


## A chip read from its own sentence, for an effect _chip_specs does not name:
## what the sentence is about, and the first size it gives.
static func _chip_guess(text: String) -> Array:
	var low := text.to_lower()
	var what := "other"
	for pair in [["promise", "promise"], ["expects", "promise"], ["re-sign", "contract"], ["signs on", "contract"],
			["stays for", "contract"], ["a season against our cap", "money"], ["premium", "money"], ["locked in", "money"],
			["become", "bond"], ["armband", "captain"], ["plays as a", "role"], ["usual spot", "role"],
			["on the record", "record"], ["running", "running"], ["game plan", "drill"], ["joins", "leaves"],
			["traded", "leaves"], ["pick", "pick"], ["morale", "morale"], ["opinion of you", "opinion"],
			["loyalty", "loyalty"], ["board confidence", "board"], ["development points", "development"],
			["togetherness", "together"], ["respect", "respect"], ["authority", "authority"], ["club culture", "culture"],
			["injur", "injury"], ["hurt", "injury"], ["fresh", "legs"], ["slowly", "slow"], ["round 1", "games"],
			["group", "together"]]:
		if low.contains(str(pair[0])):
			what = str(pair[1])
			break
	var rx := RegEx.create_from_string("\\b(up|down|falls|rises|drops|gets|loses)\\s+(?:about\\s+|up to\\s+)?(\\d+)(%?)")
	var m := rx.search(low)
	if m != null:
		var sign := "+" if m.get_string(1) in ["up", "rises", "gets"] else "−"
		return [what, sign + m.get_string(2) + m.get_string(3)]
	var pc := _first_pct(text)
	if pc != "":
		return [what, pc]
	var cash := RegEx.create_from_string("\\$\\d[\\d.,]*[km]?").search(low)
	if cash != null:
		return [what, cash.get_string()]
	var count := RegEx.create_from_string("\\b(\\d+|one|two|three|four|five|six)\\s+(?:more\\s+)?(game|week|season)s?\\b(\\s+less)?").search(low)
	if count != null:
		var w := count.get_string(1)
		var n := int(w) if w.is_valid_int() else ["one", "two", "three", "four", "five", "six"].find(w) + 1
		return [what, "%s%d %s%s" % ["−" if count.get_string(3) != "" else "", n, count.get_string(2), "" if n == 1 else "s"]]
	# A sum of money ("$705k a season against our cap"), else the sentence's
	# one figure ("25 closer to its final word", "after pick 27").
	var money := RegEx.create_from_string("\\$\\d[\\d.,]*[km]?").search(text)
	if money != null:
		return [what, money.get_string()]
	var bare := RegEx.create_from_string("\\b\\d+\\b").search(text)
	if bare != null:
		return [what, bare.get_string()]
	return [what, ""]


## A whole number with its sign (a minus sign for a negative) and its unit.
static func _signed(n: int, unit: String) -> String:
	return "%s%d%s" % ["+" if n >= 0 else "−", absi(n), unit]


## "1 game", "3 games".
static func _games(n: int) -> String:
	return "%d game%s" % [n, "" if n == 1 else "s"]


## The first percentage in a line ("15%"); "" when there is none.
static func _first_pct(s: String) -> String:
	var m := RegEx.create_from_string("(\\d+)%").search(s)
	return "" if m == null else m.get_string(1) + "%"


## One chip's sentence stands alone, so it names him before it says "he".
static func _named_one(s: String, facts: Dictionary) -> String:
	return _named(PackedStringArray([s]), facts)[0]


## A block of lines says who it is about before it says "he" (director,
## 2026-11-11: "arbitrarily calling players He ... is a bug"): the first line
## that opens with "He" or "His" opens with his first name instead. A block
## that already names him is left alone.
static func _named(lines: PackedStringArray, facts: Dictionary) -> PackedStringArray:
	var first := str(facts.get("first", ""))
	if first == "":
		return lines
	var out := PackedStringArray(lines)
	for i in range(out.size()):
		var s := out[i]
		if s.contains(first):
			return out
		if s.begins_with("He "):
			out[i] = first + s.substr(2)
			return out
		if s.begins_with("His "):
			out[i] = first + "'s" + s.substr(3)
			return out
	return out


## What happens if the coach leaves the card when the week is played, in one
## line under the text, from the card's own data: the choice it settles as (its
## gain and cost sit under that choice's button, so they are not said twice) or
## the price of saying nothing. "" when leaving it changes nothing.
static func silence_line(card: Dictionary) -> String:
	var un: Dictionary = card.get("unanswered", {})
	if str(un.get("hint", "")) != "":
		return str(un["hint"])
	var d := int(card.get("default", -1))
	var opts: Array = card.get("options", [])
	if d < 0 or d >= opts.size():
		return ""
	return "If you leave this, it goes as \"%s\"." % str((opts[d] as Dictionary).get("label", ""))


## The lines under one choice on a card (the hub shows these). Every choice
## carries a gain and a cost (bible §4): a choice whose own effects gain nothing
## states, as its gain, the other choices' costs it does not carry, from their
## effects (no slow-start chance, no promise to keep, the board untouched).
static func card_lines(card: Dictionary, i: int) -> PackedStringArray:
	var opts: Array = card.get("options", [])
	var facts: Dictionary = card.get("facts", {})
	var mine: Array = (opts[i] as Dictionary).get("effects", [])
	var lines := stakes_lines(mine, facts)
	for l in lines:
		if l.begins_with(GAIN_MARK):
			return lines
	var own := {}
	for e in mine:
		own[str(e.get("op", ""))] = true
	var spared: PackedStringArray = []
	for j in range(opts.size()):
		if j == i:
			continue
		for e in (opts[j] as Dictionary).get("effects", []):
			if own.has(str(e.get("op", ""))):
				continue
			var s := fill(_spared_words(e, facts), facts)
			if s != "" and not spared.has(s):
				spared.append(s)
	if spared.is_empty():
		return lines
	var out: PackedStringArray = []
	var placed := false
	for l in lines:
		if not placed and l.begins_with(COST_MARK):
			out.append(GAIN_MARK + " ".join(spared))
			placed = true
		out.append(l)
	if not placed:
		out.append(GAIN_MARK + " ".join(spared))
	return out


## Who makes way when he goes into the side for a run (ClubStories back_out):
## ", and he goes straight into the side, in place of Name".
## Nothing for a player already in this week's side.
static func _backing_out_words(facts: Dictionary) -> String:
	if bool(facts.get("selected", false)):
		return ""
	var out := str(facts.get("back_out", ""))
	return ", and he goes straight into the side" + (", in place of %s" % out if out != "" else "")


## What a choice spares him that another choice on the card would cost, in the
## same sizes; "" for a cost that is not spared by not choosing it (a mood).
static func _spared_words(e: Dictionary, facts: Dictionary) -> String:
	match str(e.get("op", "")):
		"slow_start":
			return "No %s chance of a slow start." % _pct(int(e.get("chance", 0)))
		"expects_game", "start_backing":
			return "No promise to keep: he is not owed a game."
		"back_kid":
			return "No promise to keep: {kid_name} is not owed a game."
		"promise":
			return "No promise to keep." if str(e.get("kind", "")) in Promises.PLAYER_KINDS else "No promise to the board to keep."
		"promise_win":
			return "No promise to the board: a loss or draw costs %s less than a broken promise would." % _pct(PROMISE_WIN_DOWN)
		"board":
			var d := effect_d(e, facts)
			return "Board confidence stays where it is. The other choice costs it %s." % _pct(absi(d)) if d < 0 else ""
		"role_trial":
			return "He stays in his usual spot as a {trial_home}."
		"heavy_legs":
			return "No heavy legs on game day."
		"rest":
			return "He is free to play this week."
	return ""


## A new club's approach for your out-of-contract player (ExpansionBuild).
const NEW_CLUB_KEEP_GAIN := "He stays for {keep_seasons}."
## The cost of keeping him: his price against our cap (see the comment above NEW_CLUB_KEEP_GAIN).
const NEW_CLUB_KEEP_COST := "{keep_price} a season against our cap."
## The cost of letting him go: he joins the new club when the season ends.
const NEW_CLUB_GO_COST := "He joins {new_club} when this season ends."


## The one effect-phrase function: [kind, words] for each thing an effect does
## ("gain", "cost" or "note"); an effect that moves nothing the coach feels gives none.
static func _effect_parts(e: Dictionary, facts: Dictionary) -> Array:
	var op := str(e.get("op", ""))
	var d := effect_d(e, facts)
	var who := str(e.get("who", "subject"))
	# A lever that is not a gain or a cost on this card (a development week's
	# rest: he was not in the side, so missing the game costs nothing) says nothing.
	if bool(e.get("quiet", false)):
		return []
	if str(e.get("line", "")) != "":
		# A card may word an effect itself; it is still a gain or a cost by its sign.
		var k := str(e.get("side", "gain" if d > 0 or (op == "xp" and d >= 0) or op == "fresh" else "cost"))
		return [[k, str(e["line"])]]
	match op:
		"odds":
			# A roll: each outcome under its own gain or cost, with its odds.
			var rolled: Array = []
			var hit := int(e.get("chance", 0))
			for side in [["hit", "%s chance: " % _pct(hit)], ["miss", "%s chance: " % _pct(100 - hit)]]:
				for ne in e.get(side[0], []):
					for np in _effect_parts(ne, facts):
						rolled.append([np[0], side[1] + str(np[1])])
			return rolled
		"council":
			var mk := str(e.get("do", ""))
			var v := int(round(float(Opinion.def(mk).get("v", 0))))
			if v == 0:
				return []
			var coach_name := str(facts.get("%s_name" % str(e.get("seat", "restless")), "the coach"))
			return [["gain" if v > 0 else "cost", "%s loyalty to you %s %d." % [CopyRules.possessive(coach_name), "up" if v > 0 else "down", absi(v)]]]
		"mates_band":
			return [["cost", "%s chance their mates band together against you: at least %d players, each thinking less of you." % [
					_pct(int(e.get("chance", 0))), Factions.num("min_members")]]]
		"mates":
			return [["gain", "Each of his close mates: opinion of you up about %d out of 100." % int(round(float(Opinion.def("mate_backed").get("v", 0))))]]
		"his_coach":
			var hv := int(round(float(Opinion.def(str(e.get("do", ""))).get("v", 0))))
			return [["gain" if hv > 0 else "cost", "%s loyalty to you %s %d." % [
					CopyRules.possessive(str(facts.get("his_coach", "his line coach"))), "up" if hv > 0 else "down", absi(hv)]]]
		"twos_talk":
			# Told straight there is nothing to find out.
			if str(e.get("do", "")) != "valued":
				return []
			return [["cost", "Fewer than %d games by Round %d next year and he knows it was a lie: his opinion of you falls %d, for good." % [
					PlayerCalls.VALUED_GAMES, PlayerCalls.VALUED_ROUND, PlayerCalls.LIE_COST]]]
		"asks_out":
			if bool(e.get("next", false)):
				return [["cost", "Another player who doesn't like you asks for a trade when this season ends."]]
			return [["cost", "He asks for a trade when this season ends."]]
		"recruit":
			match str(e.get("do", "")):
				"play":
					var n := int(facts.get("recruit_short", 1))
					return [["gain", "{name} plays every week he is fit until he has played %d games, and then you have kept your promise. Your Respect score goes up %d points." % [RecruitPromises.GAMES, int(Promises.KEPT["recruit_games"][0])]],
							["cost", "{name} must play in %s, if he is fit%s." % ["our next game" if n == 1 else "our next %s games" % MatchNotes.count_word(n), _backing_out_words(facts)]]]
				"captain":
					return [["gain", "{name} becomes captain, and you have kept your promise to him."],
							["cost", "{captain_name} loses the captaincy, and %s opinion of you falls %d points." % [CopyRules.possessive(str(facts.get("captain_name", ""))), -Trust.opinion_move(0, RecruitPromises.HANDED_TRUST)]]]
				"share":
					return [["gain", "{name} becomes captain alongside {captain_name}, and you have kept your promise to {name}."],
							["cost", "{captain_name} has to share the captaincy, and %s opinion of you falls %d points." % [CopyRules.possessive(str(facts.get("captain_name", ""))), -Trust.opinion_move(0, RecruitPromises.SHARED_TRUST)]]]
			return [["gain", "You can leave {name} out of the side." if str(facts.get("recruit_owed", "games")) == "games" else "{captain_name} stays captain."],
					["cost", "You break your promise to {name}, and {name_s} opinion of you falls %d points for good." % int(facts.get("recruit_drop", 8))],
					["cost", "Your Respect score falls %d points." % -int(Promises.BROKEN["recruit_games"][0])],
					["cost", "There is a %s chance {name} asks for a trade after the season." % _pct(roundi(RecruitPromises.ASK_OUT * 100.0))],
					["cost", "Free agents trust your promises half as much for %s off-seasons." % MatchNotes.count_word(RecruitPromises.HALF_SEASONS)]]
		"president":
			return Presidents.effect_parts(facts, str(e.get("do", "")))
		"told":
			# What a card built in code does for itself (Heirs): it says it, and nothing here applies it.
			return [[str(e.get("kind", "gain")), str(e.get("text", ""))]]
		"crisis_goal":
			return [["gain", "You find out what it takes to keep your job."]] if bool(e.get("ask", false)) \
					else [["cost", "You still don't know what it takes to keep your job."]]
		"standing":
			var parts: Array = []
			for pair in [[int(e.get("r", 0)), "Your Respect"], [int(e.get("a", 0)), "Your Authority"]]:
				if int(pair[0]) != 0:
					parts.append(["gain" if int(pair[0]) > 0 else "cost", "%s %s %d." % [pair[1], "up" if int(pair[0]) > 0 else "down", absi(int(pair[0]))]])
			return parts
		"old_coach":
			return [["gain" if d > 0 else "cost", "%s opinion of you %s %d, for good." % [
					CopyRules.possessive(str(facts.get("old_name", "the coach"))), "up" if d > 0 else "down", absi(d)]]] \
					+ ([["gain", "%s would work for you again." % str(facts.get("old_last", "He"))]] if str(e.get("said", "")) == "admitted" else [])
		"faction":
			return Factions.effect_parts(str(e.get("do", "")), int(facts.get("faction_size", 0)),
					str(facts.get("faction_state", "")) == "ultimatum", bool(facts.get("faction_turned", false)))
		"delegate":
			# Left to the captain: where the group stands now, then what each
			# outcome does, each under its own gain or cost.
			var parts: Array = [["note", _standing_words(facts)]]
			for pair in [["held", "If the group listens, "], ["failed", "If it doesn't, "]]:
				for ne in e.get(pair[0], []):
					for np in _effect_parts(ne, facts):
						parts.append([np[0], pair[1] + _lower_first(str(np[1]))])
			return parts
		"morale":
			if d == 0:
				return []
			var s := _morale_words(d, who)
			if str(e.get("scale", "")) == "trust" and d > 0:
				var b := str(facts.get("trust_band", "neutral"))
				var o := Trust.opinion(int(facts.get("trust", 0)))
				if b == "close" or b == "trusts":
					s += " It counts for more: his opinion of you is %d out of 100." % o
				elif b == "wary" or b == "lost":
					s += " It counts for less: his opinion of you is %d out of 100." % o
			if s != _morale_words(d, who):
				return [["gain" if d > 0 else "cost", s]]
			# A plain move carries who and how much, so stakes_lines can add two together.
			return [["gain" if d > 0 else "cost", s, who, d]]
		"board":
			return [] if d == 0 else [["gain" if d > 0 else "cost", _board_words(d)]]
		"trust":
			if d == 0:
				return []
			if who == "b" and facts.has("b_id") and str(facts["b_id"]) == "":
				return []   # nobody fits the second part, so it reaches nobody
			if GROUP_TRUST.has(who):
				# Each player's own opinion moves from where it stands: the size is
				# a neutral player's, and says so.
				var om := Trust.opinion_move(0, d)
				return [["gain" if d > 0 else "cost", "%s opinion of you %s about %d out of 100." % [
						GROUP_TRUST[who], "up" if om >= 0 else "down", absi(om)]]]
			var tw := _trust_words(d, int(facts.get("trust", 0)))
			# Knocked back, he remembers it at contract time (director 2026-11-10):
			# under Contracts.REFUSE_BELOW he may refuse to re-sign with you.
			if d < 0 and bool(e.get("contract", false)):
				tw += " " + _refuse_words(d, int(facts.get("trust", 0)))
			return [["gain" if d > 0 else "cost", tw]]
		"xp":
			if d < 0 and who == "subject":
				# A session he misses: development he already had in hand is lost
				# (never below none, ClubStories.apply_choice).
				return [["cost", "He loses %d development points. A senior game gives %d." % [-d, SENIOR_GAME_XP]]]
			var whom: String = "He gets" if who == "subject" else ("{first_b} gets" if who == "b" else ("Each player in the side gets" if who == "side" else ("Each of the others gets" if who == "others" else "Every player gets")))
			return [["gain", "%s %d development points. A senior game gives %d." % [whom, d, SENIOR_GAME_XP]]]
		"fresh":
			return [["gain", "Fresh legs: %d%% less likely to be injured this week." % roundi((1.0 - ClubLife.FRESH_RISK) * 100.0)]]
		"rest":
			# He cannot be hurt in a game he does not play: the chance he is spared
			# (playing sore, on the cards that say so).
			var risk := "{sore_pct}" if str(e.get("spares", "")) == "sore" else "{injury_pct}"
			var spare := ("He can't get hurt this week: playing, he would carry %s chance of an injury." % risk) 					if facts.has("injury_pct") else "He can't get hurt in this week's game."
			return [["gain", spare], ["cost", "He misses this week's game."]]
		"sore":
			if who == "one":
				var named := str(facts.get("sore_one_name", ""))
				return [["cost", "%s pulls up sore and plays his next game sore: %s chance he is injured. %s. He starts %s short of fresh legs." % [
						named if named != "" else "One player", str(facts.get("sore_one_pct", "a higher")), _injury_length_words(),
						_pct(100 - roundi(ClubLife.SORE_LEGS))]]]
			return [["cost", "He plays sore: %s chance he is injured. %s. He starts %s short of fresh legs." % [
					_sore_chance(facts), _injury_length_words(), _pct(100 - roundi(ClubLife.SORE_LEGS))]]]
		"heavy_legs":
			var rise := roundi((ClubLife.HEAVY_RISK - 1.0) * 100.0)
			var short := 100 - HEAVY_LEGS_START
			if who == "subject":
				return [["cost", "Heavy legs on game day: he starts %d%% short of fresh. He is %d%% more likely to be injured." % [short, rise]]]
			if who == "leaders":
				return [["cost", "Heavy legs for the leadership group on game day: each leader starts %d%% short of fresh. Each is %d%% more likely to be injured." % [short, rise]]]
			return [["cost", "Heavy legs across the %s on game day: each player starts %d%% short of fresh. Each is %d%% more likely to be injured." % [
					"side" if who == "side" else "whole list", short, rise]]]
		"expects_game":
			return [["cost", "He expects a game this week. He goes straight into the side. Leave him out fit and the promise breaks: %s" % _broken_words(int(e.get("sting", 12)), BROKEN_PROMISE_TRUST, facts)]]
		"start_backing":
			return [["gain", _morale_words(Backing.THRILL, "subject"), "subject", Backing.THRILL],
					["cost", "He expects to be picked for the next {run_games} games%s. Leave him out fit and the promise breaks: %s" % [
							_backing_out_words(facts), _broken_words(Backing.STING, BROKEN_RUN_TRUST, facts)]]]
		"back_kid":
			return [["gain", "{kid_name}'s morale up %s." % _pct(Backing.THRILL)],
					["cost", "{kid_name} is promised the next {run_games} games. He goes straight into the side. Leave him out fit and the promise breaks: %s" % _broken_words(Backing.STING, BROKEN_RUN_TRUST, {})]]
		"extend_early":
			var extend := [["gain", "He signs on for {more_seasons}, and his morale goes up %s." % _pct(EXTEND_MORALE)],
					["cost", "Locked in at {early_price} a season, whatever he does next. That is %s over his worth today." % _pct(EARLY_PREMIUM_PCT)]]
			# Under 50 he may refuse (director 2026-11-08): the odds before you ask.
			if str(facts.get("refuse_line", "")) != "":
				extend.append(["cost", "{refuse_line} If he refuses, %s when the season ends." % (
						"he goes to free agency" if EraRules.on("free_agency") else "he is delisted")])
			return extend
		"new_club_keep":
			var keep := [["gain", NEW_CLUB_KEEP_GAIN], ["cost", NEW_CLUB_KEEP_COST
					+ ("" if bool(facts.get("keep_room", true)) else " {keep_note}")]]
			# Under 50 he may refuse (director 2026-11-08): the odds before you ask.
			if str(facts.get("refuse_line", "")) != "":
				keep.append(["cost", "{refuse_line} If he refuses, he joins {new_club} when the season ends."])
			return keep
		"new_club_go":
			if int(facts.get("comp_after", 0)) > 0:
				return [["gain", "{comp_line}"], ["cost", NEW_CLUB_GO_COST]]
			return [["cost", NEW_CLUB_GO_COST + " {comp_line}"]]
		"promise_win":
			return [["gain", "Win and board confidence goes up %s more than a win alone." % _pct(PROMISE_WIN_UP)],
					["cost", "Lose or draw and board confidence falls %s more than a loss alone." % _pct(PROMISE_WIN_DOWN)]]
		"promise":
			return _promise_parts(e, facts)
		"bond":
			var bk := str(e.get("kind", "mate"))
			# A rivalry for a spot is a cost to the coach; every other tie is a gain.
			var bond_side := "cost" if bk == "rival" else "gain"
			if str(e.get("with", "b")) == "kid":
				return [[bond_side, "{name} and {kid_name} become %s." % str(BOND_WORDS.get(bk, "close mates"))]]
			if str(facts.get("b_id", "")) == "":
				return []
			return [[bond_side, "{first} and {first_b} become %s." % str(BOND_WORDS.get(bk, "close mates"))]]
		"bond_seed":
			var n := int(e.get("n", 1))
			return [["gain", "%s new close mates in the group." % ("A pair of" if n == 1 else MatchNotes.count_word(n).capitalize() + " pairs of")]]
		"captaincy_swap":
			return [["gain", "{vice_name} takes the armband. {name} stays in the leadership group."],
					["cost", "Taking it off {name} mid-season: his morale falls %s and his opinion of you falls %d. It uses your one change this season." % [
						_pct(absi(Captaincy.STRIPPED_MORALE)), -Trust.opinion_move(int(facts.get("trust", 0)), Captaincy.STRIPPED_TRUST)]]] \
					+ ([] if not bool(facts.get("armband_promised", false)) else [["cost",
						"You promised him the armband. Breaking your word costs %d Respect, and his opinion of you falls %d more." % [
						-int(Promises.BROKEN["armband"][0]), -Trust.opinion_move(int(facts.get("trust", 0)), int(Promises.CARD_BROKEN_TRUST["armband"]))]]])
		"rush_back":
			if int(facts.get("pre_week", 0)) > 0:
				return _rush_preseason(facts)
			return [["gain", "He is cleared to play, and you name him."],
					["cost", "He plays sore: %s chance he is hurt again, by any injury. %s. He starts %s short of fresh legs." % [
						_sore_chance(facts), _injury_length_words(), _pct(100 - roundi(ClubLife.SORE_LEGS))]]]
		"slow_start":
			return [["cost", _slow_words(e, facts)]]
		"loss_sting":
			# Outside the finals the sting is this week's game (GameState._settle_loss_sting).
			var game := "this week's game" if facts.has("finals_week") and int(facts["finals_week"]) == 0 else "that final"
			return [["cost", "If we lose %s, about a %s chance our morale also falls %s." % [
					game, _pct(int(e.get("chance", 0))), _pct(absi(int(e.get("d", 0))))]]]
		"role_trial":
			return [["gain", _trial_words(e)], ["cost", _trial_cost_words(e, facts)]]
		# The development talk (T5.r93, GameState.dev_talk): games there if it takes.
		"dev_promise":
			return [["cost", "It takes {take_odds} times. If it does, he expects his next three games as a {proj_word}. He is picked there. Leave him out of them fit and the promise breaks: %s Three games away from his usual spot." % _broken_words(
					GameState.DEV_PROMISE_STING, BROKEN_PROMISE_TRUST, facts)]]
		"no_promise":
			return [["gain", "No promise to keep."]]
		"on_record":
			var kept: Array = Promises.KEPT["finish"]
			var missed: Array = Promises.BROKEN["finish"]
			return [["cost", _record_words(facts)],
					["gain", "Your Authority up %d if we finish there or better." % int(kept[1])],
					["cost", "Your Respect down %d if we miss it." % -int(missed[0])],
					["cost", "Your Authority down %d if we miss it." % -int(missed[1])]]
		"own_up":
			return [["gain", "No promise to keep."]]
		# The pre-season cards' club levers: a culture strand (-100 to 100, so one
		# step is 1%), weeks of running toward the fitness base, weeks of drilling.
		"culture":
			return [] if d == 0 else [["gain" if d > 0 else "cost", _culture_words(e, d)]]
		"running":
			return [] if d == 0 else [["gain" if d > 0 else "cost", _running_words(d, facts)]]
		"drill":
			return [] if d <= 0 else [["gain", _drill_words(d, facts)]]
		# Contract talk put off: the early deal's premium is not paid now.
		"open_price":
			return [["gain", "No %s early premium. His price waits on his form: lower if it drops, higher if he improves." % _pct(EARLY_PREMIUM_PCT)]]
		# A choice that holds a player back from development the other choice gives.
		"forgo_xp":
			var without: String = {"side": "each player in the side goes", "all": "every player goes",
					"others": "each of the others goes", "b": "{first_b} goes"}.get(who, "he goes")
			return [] if d <= 0 else [["cost", "Slower growth: %s without %d development points. A senior game gives %d." % [without, d, SENIOR_GAME_XP]]]
		# The physio's plan in the pre-season: he stays out as long as the injury runs.
		"keep_out":
			var out := []
			if int(facts.get("pre_miss_rounds", 0)) > 0:
				out.append(["cost", "He is still out at Round 1, with %s to run." % _weeks_of(int(facts["pre_miss_rounds"]))])
			return out
	return []


## Clearing a player the physio still has in the pre-season: the Round 1 he
## would miss on the physio's plan (ClubStories.preseason_miss; no summer
## development to miss, rule 69a), against carrying soreness to Round 1.
static func _rush_preseason(facts: Dictionary) -> Array:
	var out := []
	var rounds := int(facts.get("pre_miss_rounds", 0))
	if rounds > 0:
		out.append(["gain", "He is right for Round 1, where on the physio's plan he would still be out with %s to run." % _weeks_of(rounds)])
	else:
		# Nearly right anyway (director 2026-11-08: the card comes every time).
		out.append(["gain", "He trains with the group from now. On the physio's plan he is back before Round 1 anyway, so clearing him gains no Round 1 game."])
	# The card comes after the week's time trial or pre-season match (GameState.preseason_advance).
	# The pre-season match carries a share of a normal match's risk (GameState._practice_squad).
	var games := "Round 1"
	var starts := "it"
	# No pre-season match with no match engine (row 233), so no share of its risk.
	if MatchSim.ENGINE_ON and int(facts.get("pre_week", 0)) < int(PreSeason.tune("practice_week")):
		var share := float(PreSeason.tune("practice_injury_rate"))
		starts = "each match"
		games += " and %s in the pre-season match" % ("half that" if is_equal_approx(share, 0.5) else "%s of that" % _pct(roundi(share * 100.0)))
	out.append(["cost", "He is sore until Round 1: %s chance he is hurt in %s, by any injury. %s. He starts %s %s short of fresh legs." % [
			_sore_chance(facts), games, _injury_length_words(), starts, _pct(100 - roundi(ClubLife.SORE_LEGS))]])
	return out


## A count of weeks in words ("three weeks").
static func _weeks_of(n: int) -> String:
	return "%s week%s" % [_count(n), "" if n == 1 else "s"]


## A finish put on the record (the papers, pre-season): when the papers can come
## back for it and what answering them then costs, read from the card that does
## it (media_papers_reckoning), so the line cannot drift from it.
const RECKONING_CARD := "media_papers_reckoning"


## The line for a finish put on the record (see the comment above RECKONING_CARD): the rounds when the papers can come back for it and the board confidence answering then costs, read from that card.
static func _record_words(facts: Dictionary) -> String:
	var t := StoryDeck.by_id(StoryDeck.all(), RECKONING_CARD)
	var head := "You have put that finish on the record."
	if t.is_empty():
		return head + " The board's target stays where it is."
	var costs := []
	for c in t.get("choices", []):
		for ce in c.get("effects", []):
			if str(ce.get("op", "")) == "board" and int(ce.get("d", 0)) < 0:
				costs.append(absi(int(ce["d"])))
	costs.sort()
	var needs: Dictionary = t.get("needs", {})
	# The window counts from the week the finish goes on the record (this card's week).
	var at := maxi(0, int(facts.get("round", 0)))
	var quiet := absi(int((t.get("unanswered", {}) as Dictionary).get("board", 0)))
	var price := ""
	if not costs.is_empty():
		price = _pct(int(costs[0])) if int(costs[0]) == int(costs[costs.size() - 1]) else "%s to %s" % [_pct(int(costs[0])), _pct(int(costs[costs.size() - 1]))]
		price = ", and answering them then costs board confidence %s%s" % [price, (", or %s if you say nothing" % _pct(quiet)) if quiet > 0 else ""]
	return "%s If we are below it between rounds %d and %d, the papers can come back for it once%s. The board's target stays where it is." % [
			head, at + int(needs.get("after", 0)), at + int(needs.get("within", 0)), price]


## The words for one effect, gains and costs together (a choice's detail and a
## captain's outcome read this).
static func _effect_words(e: Dictionary, facts: Dictionary) -> String:
	if str(e.get("op", "")) == "explain":
		return "{kpi_or_need}"
	var out: PackedStringArray = []
	for part in _effect_parts(e, facts):
		if str(part[0]) != "note":
			out.append(str(part[1]))
	if str(e.get("op", "")) == "delegate":
		return _delegate_words(e, facts)
	return " ".join(out)


## "8%".
static func _pct(n: int) -> String:
	return "%d%%" % n


## His chance of an injury playing sore, as a percentage ("about 20%"); an
## older card that only carried the "1 in N" odds keeps them.
static func _sore_chance(facts: Dictionary) -> String:
	return "{sore_pct}" if facts.has("sore_pct") else "{sore_odds}"


## How long an injury keeps him out, from the injury table: "66% of injuries
## are two weeks or less".
static func _injury_length_words() -> String:
	var short := 0.0
	for row in Injuries.SEVERITY:
		if int(row[1]) <= 2:
			short += float(row[2])
	return "%s of injuries are two weeks or less" % _pct(roundi(short * 100.0))


## A tie a card makes between its two players (op "bond", Bonds.form).
const BOND_WORDS := {"mate": "close mates", "rival": "rivals for the spot", "mentor": "mentor and protege",
		"protege": "mentor and protege", "ally": "allies in the leadership group"}


## A card's promise (op "promise", Promises.card_made): what is owed, by when,
## and what breaking it costs, in the words of the gate.
static func _promise_parts(e: Dictionary, facts: Dictionary) -> Array:
	var kind := str(e.get("kind", ""))
	var weeks := int(e.get("weeks", Promises.CARD_WEEKS.get(kind, 0)))
	var by := (" within %s" % ("a week" if weeks == 1 else "%d weeks" % weeks)) if weeks > 0 else ""
	var trust := int(Promises.CARD_BROKEN_TRUST.get(kind, 0))
	var drop := -Trust.opinion_move(int(facts.get("trust", 0)), trust) if trust != 0 else 0
	match kind:
		"senior_game":
			return [["cost", "He is promised a senior game%s. If it doesn't come, the promise breaks: his opinion of you falls %d." % [
					by if by != "" else " this season", drop]]]
		"deal":
			return [["cost", "He is promised a new deal%s. If he isn't signed by then, the promise breaks: his opinion of you falls %d." % [
					by if by != "" else " by season's end", drop]]]
		"armband":
			return [["cost", "He is promised the armband for as long as he wants it. Take it off him or move him on and the promise breaks: his opinion of you falls %d." % drop]]
		"stays":
			return [["cost", "He is promised a future here. Trade or delist him this season and the promise breaks: his opinion of you falls %d." % drop]]
		"finals":
			var when := "next season" if str(e.get("season", "this")) == "next" else "this season"
			return [["gain", "Make finals %s and board confidence goes up %s." % [when, _pct(int(Promises.CARD_BOARD["finals"]))]],
					["cost", "Miss them and board confidence falls %s." % _pct(int(Promises.CARD_BOARD["finals"]))]]
		"wins":
			var need := int(e.get("need", 2))
			return [["gain", "Win %s of the next %s and board confidence goes up %s." % [
					MatchNotes.count_word(need), MatchNotes.count_word(weeks), _pct(int(Promises.CARD_BOARD["wins"]))]],
					["cost", "Fall short and board confidence falls %s." % _pct(int(Promises.CARD_BOARD["wins"]))]]
	return []


## A broken promise's price, in the order it lands. `trust` is the move
## (negative); the opinion it costs is from his trust in `facts` today.
static func _broken_words(sting: int, trust: int, facts: Dictionary) -> String:
	# His temperament sizes it, as Promises.broken_trust charges it.
	trust = clampi(roundi(float(trust) * float(facts.get("broken_scale", 1.0))), -Trust.STEP_MAX, Trust.STEP_MAX)
	return "his morale falls up to %s, his opinion of you falls %d and the group's togetherness drops %s." % [
			_pct(sting), -Trust.opinion_move(int(facts.get("trust", 0)), trust), _pct(BROKEN_TOGETHER)]


## A slow start: the chance, the match it is for and what it costs at the first bounce.
static func _slow_words(e: Dictionary, facts: Dictionary = {}) -> String:
	var who := str(e.get("who", "subject"))
	# "on": "week" is this week's game (a card in the season), "grand_final" is
	# Saturday; a finals card's chance is for the next final. A card with no
	# "on" dealt outside the finals is for this week's game too.
	var when := "his next final" if who == "subject" else "its next final"
	if str(e.get("on", "")) == "grand_final":
		when = "Saturday"
	elif str(e.get("on", "")) == "week" or (facts.has("finals_week") and int(facts["finals_week"]) == 0):
		when = "this week's game"
	var legs := _pct(100 - roundi(ClubLife.SLOW_LEGS))
	var chance := _pct(int(e.get("chance", 0)))
	if who == "subject":
		return "About a %s chance he starts %s slowly: %s short of his best running at the first bounce, coming back as he gets a rest on the bench." % [chance, when, legs]
	var group := {"side": "the side", "leaders": "the leadership group"}.get(who, "the whole list") as String
	return "About a %s chance %s starts %s slowly: %s short of their best running at the first bounce, coming back as they rotate through the bench." % [
			chance, group, when, legs]


## A culture strand's step: "Standards rises 1%."
static func _culture_words(e: Dictionary, d: int) -> String:
	var label := "Standards"
	for st in Culture.STRANDS:
		if str(st[0]) == str(e.get("strand", "")):
			label = str(st[1])
	return "Club culture: %s %s %s." % [label, "up" if d > 0 else "down", _pct(absi(d))]


## Weeks of running, in plain football maths (director, 2026-10-19: "plain
## football language with simple to understand maths"): the weeks of running
## toward what the fitness plan books (rule 69a), or, the week the season
## ends, what next pre-season books on top.
static func _running_words(d: int, facts := {}) -> String:
	var n := absi(d)
	var weeks := "a week" if n == 1 else "%s weeks" % _count(n)
	if str(facts.get("result", "")) != "" and d < 0:
		# The week the season ends (B8, director 2026-11-17 rule 69a: "One more
		# running week"): next pre-season books it on top of the plan's.
		return "Next pre-season books %s more running than the plan needs." % ("one week" if n == 1 else weeks)
	if d > 0:
		return "%d week%s more running toward the weeks the plan books." % [n, "" if n == 1 else "s"]
	return "%d week%s less running toward the weeks the plan books." % [n, "" if n == 1 else "s"]

## Weeks of drilling the plan the side plays, in plain words: where its
## fluency goes and what that is worth (PreSeason familiar_mult), from the
## pre-season facts (drill_plan, drill_level, drill_credit).
static func _drill_words(d: int, facts := {}) -> String:
	var head := "%s more week%s on the game plan" % [_count(d).capitalize(), "" if d == 1 else "s"]
	if not facts.has("drill_plan"):
		return "%s: every %d weeks of drilling raises our fluency in a plan one step, from low to medium to high." % [head, int(PreSeason.tune("drill_step_weeks"))]
	var plan := str(facts["drill_plan"])
	var base := float(facts.get("drill_level", PreSeason.WELL))
	var credit := float(facts.get("drill_credit", 0.0))
	var l0 := PreSeason.drilled_fluency(base, credit)
	var l1 := PreSeason.drilled_fluency(base, credit + float(d))
	if l1 != l0:
		return "%s: our fluency in %s goes from %s to %s. The plan works at %d%% of its strength, not %d%%." % [
				head, plan, PreSeason.fluency_long(l0), PreSeason.fluency_long(l1),
				roundi(PreSeason.familiar_mult(l1) * 100.0), roundi(PreSeason.familiar_mult(l0) * 100.0)]
	return "%s: we already know %s as well as we can. Nothing more to gain." % [head, plan]


## A role trial: where he plays and for how long.
static func _trial_words(e: Dictionary) -> String:
	var n := int(e.get("weeks", 3))
	return "He plays as a {trial_word} for the next %s %s, then goes back to being a {trial_home}." % [_count(n), "game" if n == 1 else "games"]


## What a role trial costs the side: those games away from his usual spot, and
## how he rates there against where he plays now.
static func _trial_cost_words(e: Dictionary, facts: Dictionary) -> String:
	var n := int(e.get("weeks", 3))
	var head := "%s %s away from his usual spot" % [_count(n).capitalize(), "game" if n == 1 else "games"]
	if not facts.has("trial_ovr"):
		return head + "."
	return "%s: he rates {trial_ovr} as a {trial_word}, against {overall} as a {trial_home}." % head


## A count from one to six in words; outside that range it is kept to one or six.
static func _count(n: int) -> String:
	return (["one", "two", "three", "four", "five", "six"][clampi(n, 1, 6) - 1]) as String


## Left to the captain: which way the group stands now.
static func _standing_words(facts: Dictionary) -> String:
	if bool(facts.get("delegate_holds", false)):
		return "As it stands the group would listen to {name}."
	return "As it stands the group wouldn't listen to {name}."


## Left to the captain: which way the group stands now, what happens if it
## listens and what if it doesn't, worded from the choice's own held / failed effects.
static func _delegate_words(e: Dictionary, facts: Dictionary) -> String:
	var held := _lower_first(_outcome_words(e.get("held", []), facts))
	var failed := _lower_first(_outcome_words(e.get("failed", []), facts))
	if bool(facts.get("delegate_holds", false)):
		return "As it stands the group would listen to {name}: %s If they didn't, %s" % [held, failed]
	return "As it stands the group wouldn't listen to {name}: %s If they did, %s" % [failed, held]


## A list of effects as one run of words; "nothing changes." when none has words.
static func _outcome_words(effects: Array, facts: Dictionary) -> String:
	var out: PackedStringArray = []
	for ne in effects:
		var w := _effect_words(ne, facts)
		if w != "":
			out.append(w)
	return " ".join(out) if not out.is_empty() else "nothing changes."


## The line with its first letter lowered.
static func _lower_first(s: String) -> String:
	return s.substr(0, 1).to_lower() + s.substr(1)


## Every phrase names the thing that moves (morale, trust, board confidence),
## its direction and its size, in the names the game shows the player.
static func _morale_words(d: int, who: String) -> String:
	var move := "%s %s" % ["up" if d > 0 else "down", _pct(absi(d))]
	if who == "subject":
		return "His morale %s." % move
	if who == "vice":
		return "{vice_name}'s morale %s." % move
	if who == "b":
		return "{first_b_s} morale %s." % move
	var group: String = {"side": "across the side", "all": "across the whole list", "others": "in the rest of the group",
			"leaders": "in the leadership group", "rest": "for everyone outside the leadership group",
			"indigenous": "among our Indigenous players"}.get(who, "in the group")
	return "Morale %s %s." % [move, group]


## A board confidence move in words, up or down with its size.
static func _board_words(d: int) -> String:
	return "Board confidence %s %s." % ["up" if d > 0 else "down", _pct(absi(d))]


## A trust move as the opinion the game shows, from his trust `t` today:
## "{name_s} opinion of you down 2, to 48 out of 100." ({name_s}: "Smith's", filled with the card)
static func _trust_words(d: int, t: int) -> String:
	var o := Trust.opinion_move(t, d)
	# A move too small to show on the 100 still moves him (bug bash 4: "stays 47"
	# under Cost named no cost): say which way, and where it stands.
	if o == 0:
		return "{name_s} opinion of you %s, still %d out of 100." % ["warms a little" if d > 0 else "slips a little", Trust.opinion(t)]
	return "{name_s} opinion of you %s %d, to %d out of 100." % ["up" if o > 0 else "down", absi(o), Trust.opinion(t) + o]


## What a fall in his opinion of you does to his next contract talks, from the
## refusal rule (Contracts.refuse_chance): the odds he won't re-sign, or how
## close the fall takes him to them.
static func _refuse_words(d: int, t: int) -> String:
	var after := Trust.opinion(t) + Trust.opinion_move(t, d)
	var chance := Contracts.refuse_chance(after)
	if chance > 0:
		return "At contract time that is %s %d%% chance {name} won't re-sign with us." % [LeagueStories.an(chance), chance]
	return "Under %d out of 100 {name} may refuse to re-sign with us, %d%% for each point under." % [
			Contracts.REFUSE_BELOW, Contracts.REFUSE_PER_POINT]


## What changed, for the card's result line: only the levers a player feels.
static func aftermath(applied: Dictionary) -> String:
	var out: PackedStringArray = []
	var o: Array = applied.get("opinion", [])
	if o.size() == 2 and int(o[0]) != int(o[1]):
		# Named, so it never reads as someone else's (the journalist on a media card).
		var who := str(applied.get("opinion_name", ""))
		out.append("%s opinion of you: %d → %d out of 100." % [(who + "'s") if who != "" else "The player's", int(o[0]), int(o[1])])
	var b := int(applied.get("board", 0))
	if b != 0:
		out.append("Board confidence went up." if b > 0 else "Board confidence went down.")
	return " ".join(out)
