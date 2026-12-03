extends RefCounted
## Real game screens on look sheets (director, 2026-12-02: "to avoid this confusion, make it a
## rule you have to use real game screens in all look sheets"; CLAUDE.md, Verification).
## A capture may take a save to a moment (a club, a season, a week). Which story card comes
## and who it is about is the game's own call, made here by the deck's own rules
## (StoryEngine.eligible_subject on ClubStories.context), never picked or typed in by a tool.
## load() this from a capture's _run() once the autoloads exist.


## Who the game would deal story card `tid` to this week: his player facts with the deck's
## own extras ("_event", "_bind", "_b_id"), {"kind": "club"} for a club card, or {} when the
## game would not deal it now. Mirrors ClubStories.pick: a season's end deals only its own
## cards, a club out of the finals is dealt none. A bonding card is dealt by the pre-season's
## bonding stop (GameState._preseason_cards), so film it there; this returns {} for it.
static func subject(gs, tid: String) -> Dictionary:
	var t: Dictionary = StoryDeck.by_id(StoryDeck.all(), tid)
	if t.is_empty() or gs.season == null or gs.my_club == "" or not gs.stories_on:
		return {}
	var phases: Array = t.get("phase", ["regular"])
	if phases.has("bonding"):
		return {}
	var ph := ""
	if ClubStories.season_end_due(gs):
		if not phases.has("season_end"):
			return {}
		ph = "season_end"
	elif ClubStories.phase(gs) == "finals" and (gs.season.is_season_over() \
			or not ["alive", "bye"].has(gs.my_finals_status())):
		return {}
	var ctx: Dictionary = ClubStories.context(gs, ph)
	StoryEngine.ensure(gs.story)
	var w := StoryEngine.week_abs(int(ctx["year"]), int(ctx["week"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(ctx["seed"]), tid, w])
	return StoryEngine.eligible_subject(t, ctx, gs.story, w, rng)


## Takes the save on a week at a time (up to `weeks` weeks) until the game would deal `tid`.
## Returns its subject as subject() does, or {} if the game never deals it in that time.
static func until_dealt(gs, tid: String, weeks: int) -> Dictionary:
	for i in range(weeks + 1):
		var got := subject(gs, tid)
		if not got.is_empty():
			return got
		if i == weeks or gs.season == null or gs.season.is_season_over():
			break
		gs.advance()
	return {}


## The card as the hub builds it for the subject the game dealt (ClubStories.card_for).
static func card(gs, tid: String, got: Dictionary) -> Dictionary:
	var extra := {}
	for k in got:
		if str(k).begins_with("_"):
			extra[k] = got[k]
	var p: Dictionary = gs.list_player(str(got["id"])) if got.has("id") else {}
	return ClubStories.card_for(gs, tid, p, extra)
