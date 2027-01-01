class_name StoryDeck
extends RefCounted
## The week's story cards, as data (data/stories/<category>.json), and the
## checks every card must pass before the game will use it.
##
## A card marked "private" invents something about a player's private life,
## health of mind, family or misconduct: StoryEngine never picks a player
## shown under his real name for it.
##
## A card of a "series" (the international cards, "intl") counts its
## subject_cooldown from the last card of that series about the player, and
## waits StoryEngine.SERIES_GAP weeks after any other card about him.
##
## A card names: its category; who it is about (a player picked by conditions on
## saved facts, or the club); when it can come up; title and text variants;
## two or more choices, each with effects through levers the game already has
## (morale, development, the board, trust, selection, contracts) and flags that
## make later cards eligible (arcs). Effect sizes are capped here, so no card
## can carry a bigger swing than the game allows. StoryEngine picks and plays
## them; GameState applies the effects.

## The folder of story decks.
const DIR := "res://data/stories/"
## The card categories, one deck file each.
const CATEGORIES := ["training", "health", "family", "media", "contracts", "leadership",
		"community", "rivals", "board", "members", "selection", "bonding"]
## "season_end": the one card the week your season ends (knocked out, premiers or
## runners-up) (ClubStories.pick).
## "bonding": the pre-season's Team bonding week, one card from the bonding deck
## (data/stories/bonding.json; director, 2026-11-17, rule 69a).
const PHASES := ["regular", "finals", "preseason", "season_end", "bonding"]
## An arc card's beats.
const BEATS := ["start", "middle", "end"]

## The biggest effect one choice may carry, per lever.
const CAPS := {"morale": 15, "xp": 26, "board": 8, "trust": Trust.STEP_MAX}
## Who a group effect reaches: the card's player, this week's side, the whole
## list, everyone but him, or the vice-captain (a captain's card's morale only).
## The bonding deck adds: the leadership group (captain and vice-captains), the
## rest of the list, the club's Indigenous players, and one fit player picked at
## random when the card is dealt ("one": a sore on a club card).
const WHO := ["subject", "side", "all", "others", "vice", "leaders", "rest", "indigenous", "one", "b"]
## What can reach a card's second player (who: "b").
const B_OPS := ["morale", "trust", "xp", "forgo_xp"]
## Targets that let a player's lever (trust, sore) sit on a club card.
const GROUP_PLAYER_WHO := {"trust": ["leaders", "indigenous", "b"], "sore": ["one"]}
## Every effect a card can carry. Ops marked true need a player subject.
const OPS := {
	"morale": false, "xp": false, "board": false, "trust": true, "rest": true, "sore": true,
	"fresh": false, "heavy_legs": false, "expects_game": true, "start_backing": true,
	"extend_early": true, "promise_win": false, "flag": false, "explain": true, "talk_note": true,
	"role_trial": true,
	# The papers (pre-season): talking the club up puts a finish on the record (the
	# board's target never moves; mid-season, behind your own words, a card comes).
	"on_record": false,
	# Behind your own words: you own up, and the finish comes off the record.
	"own_up": false,
	# The captain's cards: a dispute left to the captain, settled by his Leadership and his
	# trust in you; a promised run for the young player the card names; the vice-captain
	# takes the armband (through the Captaincy rules and their costs).
	"delegate": true, "back_kid": false, "captaincy_swap": false,
	# The finals cards. A small chance (set on the effect, as a percentage no
	# bigger than RISK_MAX) that a player or the side takes the first bounce on
	# slow legs (MatchSim, ClubLife.SLOW_LEGS); a small chance that, if the
	# final is then lost, the side's morale falls by `d` instead of lifting; an
	# injured player made available at a sore player's risk; one line to the news.
	"slow_start": false, "loss_sting": false, "rush_back": true, "news": false,
	# A new club has asked about your out-of-contract player (ExpansionBuild):
	# re-sign him now at his asking price, or let him go at season's end.
	"new_club_keep": true, "new_club_go": true,
	# The pre-season cards: a step on one of the club's three culture strands
	# (Culture.gd), weeks of running toward the fitness base, weeks of drilling the
	# game plan (PreSeason.gd). They act on the club, not on a player.
	"culture": false, "running": false, "drill": false,
	# Lines with no lever of their own (director, 2026-10-18, row 24): a contract
	# talk put off names the early premium it does not pay; a choice that holds a
	# player (or the group, by `who`) back names the development (`d`, XP) the other
	# choice would give.
	"open_price": true, "forgo_xp": false,
	# The physio's plan for a player injured in the pre-season: the training and the
	# Round 1 he misses while the injury runs (ClubStories.preseason_miss).
	"keep_out": true,
	# The development talk (T5.r93): games in his new position promised if it
	# takes (a role trial when it does), or told it is for depth (no promise).
	"dev_promise": true, "no_promise": true,
	# Card Pass 1 (2026-11-26): a promise the choice says out loud, kept on the
	# coach's record and settled by its own test (Promises.card_made); a tie
	# between the card's two players (Bonds.form).
	"promise": false, "bond": true, "bond_seed": false,
	# A roll with its odds on the card (the club decks, row 157): `chance` percent of
	# the time the `hit` effects land, otherwise the `miss` effects.
	"odds": false,
	# A group of unhappy players (Factions.gd): the coach meets its demand,
	# refuses it, or breaks it up ("do"), on a card about its leader.
	"faction": true,
	# The restless coach the card seats (Council.restless): you pull him into line
	# or win him back ("do": called_out or won_back), and your standing as senior
	# coach moves ("r" Respect, "a" Authority). With a `seat` the loyalty is that
	# seat's instead (one of the card's advisors), by the council's own marks: the
	# choice goes his way or against it ("do": agenda_served or agenda_crossed).
	"council": false, "standing": false,
	# A rival's senior coach who once worked for you hears what you said about him
	# (OldAssistants.said): `d` on his opinion of you, out of 100, for good.
	"old_coach": false,
	# The first new dilemmas (row 214, director 2026-12-31; PlayerCalls, CultureCrisis).
	# A dropped man's mates may stand together (`chance` percent); his close mates see
	# you back him; the coach of his line remembers whose side you took ("do": a mark);
	# a veteran is told he will play in the twos ("do": valued or straight); a player
	# asks for a trade at the season's end (`next`: another one follows him); you ask
	# what will save your job, or you don't.
	"mates_band": true, "mates": true, "his_coach": true, "twos_talk": true, "asks_out": true, "crisis_goal": false,
	# What you promised a free agent to land him (RecruitPromises): he plays until he has
	# his games, he takes the captaincy or shares it, or you break your word ("do").
	"recruit": true,
	# Your president (Presidents.act): you promise him what he wants, or the members vote
	# with your backing for the challenger or without it ("do": promise, back or out).
	"president": false,
}
## The odds a rolled outcome may carry, in percent.
const ODDS_MIN := 5
## The highest odds.
const ODDS_MAX := 95
## Each club's own deck (TODO row 157), one file per deck: every card names its
## deck in `club` and comes up only for that club, in any era. A card marked
## `controversy` waits behind the Controversies switch: a club's own, or a shared
## one merged from club cards (the nights out, row 214).
const CLUBS_DIR := "res://data/stories/clubs/"
## The decks: every club's code, with the Brisbane Bears apart from the Lions
## (ClubStories.deck_code).
const CLUB_DECKS := ["ADE", "BRB", "BRL", "CANB", "CAR", "COL", "ESS", "FIT", "FRE", "GCS", "GEE",
		"GWS", "HAW", "MEL", "NTH", "PAD", "RIC", "STK", "SYD", "TAS", "WBD", "WCE"]
## The biggest step a card may give a culture strand, and the most weeks of
## running or drilling it may add or take.
const CULTURE_MAX := 3
## The most weeks of running.
const RUNNING_MAX := 2
## The most weeks of drilling.
const DRILL_MAX := 3
## The biggest chance a "small chance" may be, in percent.
const RISK_MAX := 30
## A role trial lasts this many of your games at most ("weeks" on the effect).
const TRIAL_GAMES_MAX := 6
## The rule a dispute left to the captain follows: the group listens to him if his
## Leadership is at least HOLDS_AT, or at least HOLDS_WITH_TRUST and he trusts you.
const HOLDS_AT := 60
## The Leadership that holds the group when he trusts you.
const HOLDS_WITH_TRUST := 45

## Facts a player card can test and print (GameState._story_player_facts).
const PLAYER_FACTS := ["temperament", "name", "first", "age", "games", "fit", "selected", "overall", "potential",
		"pot_gap", "contract_years", "morale", "trust", "trust_band", "discipline", "backed", "back_wait", "back_out",
		"fit_rank", "talk_case", "kpi", "kpi_or_need", "explain_label", "talk_text", "sore_odds",
		"sore_pct", "injury_pct", "trial_ovr", "ask", "early_price", "more_seasons", "extension_ok", "intl_extension_ok", "job", "real_named",
		"form", "form_games", "has_role2", "out_of_side", "starting", "form_low", "role_avg", "role_word", "trial_word", "trial_home", "trial_avg", "trial_par", "trial_tail",
		"leadership", "captain", "vice", "delegate_holds", "holds_at", "holds_trust_at",
		# His opinion of you out of 100 (Trust.opinion), the opinion the trust rule
		# starts at, and under 50 the odds he refuses to re-sign (director 2026-11-08).
		"opinion", "holds_opinion_at", "refuse_line",
		# Whether you told him the armband is his as long as he wants it.
		"armband_promised",
		# The week your season ends: his place in your best and fairest (1 to 3, else 0).
		"bf_place",
		"new_club", "keep_price", "keep_seasons", "keep_note", "comp_line",
		# The finals cards: the ageing rule says this is his last season, the finals he has
		# played in this save (and whether this save has seen every game he has played),
		# a debut year, the milestone game he is about to play (0 for none), his rank by
		# rating on the whole list, injury weeks to run, and whether you let the players hear
		# he may retire.
		"last_season", "finals_games", "save_debut", "debut_year", "milestone_next",
		"injured_weeks", "rushable", "overall_rank", "told_players",
		# The pre-season cards: arrived this summer (a recruit or a draftee), where he
		# finished in the time trial ("best", "worst" or ""), what he is injured with
		# (the stored kind, and the words for it: "a hamstring strain").
		"new_here", "trial_place", "injury_kind", "injury_word",
		# Injured in the pre-season: the Round 1 weeks the physio's plan costs him.
		"pre_miss_rounds",
		# The star you passed on to draft him (PassedOn.gd): in the papers since last season,
		# his name and surname, what he did and the draft's year.
		"passed_new", "passed_star", "passed_star_last", "passed_did", "passed_year",
		# International prospects (international.json): who he is, and where he is in his career.
		"intl", "intl_region", "from", "demonym", "home_club", "seasons_listed", "goals",
		# The extension card: what waiting for the off-season can cost (ClubLife.wait_words).
		"wait_price",
		# The development talk (T5.r93): his learning project, due in its first weeks,
		# the job's word, the week, his ratings there and in his own spot, the pass
		# margin, the odds it takes and where the line plays ("up forward").
		"dev_talk_due", "proj_word", "proj_week", "proj_weeks", "proj_there", "proj_own", "proj_pass",
		"take_odds", "proj_line",
		# The group he stands with (Factions.gd): its kind ("" for none), where it
		# is (forming, demanding, ultimatum), whether he leads it, how many stand
		# with it, what it is called and what it wants.
		"faction", "faction_state", "faction_leader", "faction_size", "faction_turned", "faction_group", "faction_demand",
		# The bench and the veteran (PlayerCalls.facts): he played your last game, the
		# coach of his line, what your state-league side plays in, whether he has asked to
		# go this season, is on his first deal, or has been told he will play in the twos.
		"played_last", "has_line_coach", "his_coach", "his_coach_role", "twos",
		"asked_out", "on_first_deal", "twos_told",
		# What you promised him to sign (RecruitPromises.facts): the promise still open, the
		# games he has had, the rounds left, whether he needs nearly all of them, whether you
		# have said he plays until he has them, and what breaking it costs.
		"recruit_owed", "recruit_played", "recruit_rounds", "recruit_tight", "recruit_held",
		# What you did to him in an earlier season that he still carries (Grudges.gd):
		# seasons ago (0 for nothing), what it was, when, and its year.
		"old_word_ago", "old_word_did", "old_word_when", "old_word_year",
		"old_captaincy_ago", "old_captaincy_did", "old_captaincy_when", "old_captaincy_year",
		"old_final_ago", "old_final_did", "old_final_when", "old_final_year",
		# What changed him (TemperTurns.take_card).
		"turn_why",
		# A son of a man you coached (Sons.facts): "grateful", "bitter" or "", what you did for his
		# dad or to him, and whether you've just drafted him.
		"son_side", "son_did", "son_came"]
## Facts about the club and the week (GameState._story_club_facts).
const CLUB_FACTS := ["club", "opp", "has_opp", "round", "year", "losing_run", "winning_run", "ladder",
		"board", "fit_count", "run_games", "finals_week", "captain_name", "vice_name", "vice_id",
		"has_vice", "kid_name", "kid_id", "has_kid",
		# The papers: who wrote it, the finish they tipped, the finish you named
		# (claim_*), the board's goal in a coach's words, and how far below your own
		# words the club now sits.
		"paper", "writer", "pred_word", "pred_rank", "claim_word", "claim_rank", "goal_line",
		"words_word", "words_behind", "ladder_word",
		# The finals cards: where you stand on the ten (in, out or live), a week off in the
		# finals, beaten in last week's final and still alive, and the Grand Final's story
		# with this opponent (consecutive Grand Finals against them, last year's result, an
		# established rival).
		"finals_math", "finals_bye", "lost_last_final", "gf_run", "gf_run_word", "gf_again", "rival",
		# The pre-season cards: weeks of it done (0 outside it) and the flag won last year.
		"pre_week", "premiers",
		# The finals cards' second slice: this week's opponent
		# finished above you; seasons since your last final in this save and its year;
		# the Grand Final's forecast; and the week your season ends, how it ended
		# ("eliminated", "premier", "runner_up"), the final you lost, and the Grand
		# Final's margin, the club's history and your best player, each as a line.
		"underdog", "years_since_final", "last_final_year", "forecast_line",
		"result", "lost_final", "lost_prelim", "margin", "margin_line", "history_line", "best_line",
		# The club decks: your deck and this week's opponent's (ClubStories.deck_code),
		# and whether the Controversies switch is on (1) or off (0).
		"club_deck", "opp_deck", "controversies",
		# A documentary crew is at the club this season (Documentary): 1, else 0.
		"filming",
		# A line or development coach gone restless (Council.restless): 1 when there is
		# one, 1 when he is backing one of the club's groups of unhappy players, and
		# what that group is called.
		"restless_staff", "restless_backing", "restless_group", "restless_name", "restless_role",
		# The bonding deck: the club's Indigenous players (the cultural day needs one,
		# director 2026-11-17), and the player a card's sore falls on, with his odds.
		"indigenous", "sore_one_name", "sore_one_pct",
		# The man of theirs a card about this week's opponent names (ClubStories._opp_man).
		"opp_man"]

## The values a card takes when it leaves them out.
const DEFAULTS := {"weight": 1, "cooldown": 40, "subject_cooldown": 8, "per_season": 0, "subject_per_season": 0,
		"phase": ["regular"], "default": -1, "bye": false, "priority": false, "always": false, "topical": false}

## The card about the star you passed on (PassedOn.gd).
const PASSED_ON_FILE := "res://data/stories/passed_on.json"
## The international prospects' cards (data/stories/international.json).
const INTERNATIONAL_FILE := "res://data/stories/international.json"
## The cards where a player brings up what you did to him seasons ago (Grudges.gd).
const GRUDGES_FILE := "res://data/stories/grudges.json"
## The cards that tell you one of your players has changed (TemperTurns.gd).
const TURNS_FILE := "res://data/stories/turns.json"
## The cards for a son whose dad you coached (Sons.gd).
const SONS_FILE := "res://data/stories/sons.json"

static var _cache: Array = []


## Every card in the game, loaded once.
static func all() -> Array:
	if _cache.is_empty():
		_cache = load_dir(DIR)
		_cache.append_array(load_file(PASSED_ON_FILE))
		_cache.append_array(load_file(INTERNATIONAL_FILE))
		_cache.append_array(load_file(GRUDGES_FILE))
		_cache.append_array(load_file(TURNS_FILE))
		_cache.append_array(load_file(SONS_FILE))
		_cache.append_array(club_decks())
	return _cache


## Forgets the loaded deck, so the next read loads the files again.
static func reload() -> void:
	_cache = []
	_roles = []


static var _roles: Array = []


## The second-player roles the deck's cards ask for (ClubStories.actors works
## out only these). Cached with the deck.
static func actor_roles() -> Array:
	if _roles.is_empty():
		var seen := {}
		for t in all():
			var role := str((t.get("actor_b", {}) as Dictionary).get("role", ""))
			if role != "":
				seen[role] = true
		_roles = seen.keys()
		if _roles.is_empty():
			_roles = [""]   # none asked for: never look again
	return _roles.filter(func(r): return str(r) != "")


## The cards in one folder, one file per category, with defaults filled in.
## A file that is missing or does not parse adds nothing (validate() says so).
static func load_dir(dir: String) -> Array:
	var out := []
	for cat in CATEGORIES:
		var path := "%s%s.json" % [dir, cat]
		if not FileAccess.file_exists(path):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Array:
			for t in parsed:
				if t is Dictionary:
					out.append(normalise(t))
	return out


## The cards in one file (a JSON array of cards), with defaults filled in.
static func load_file(path: String) -> Array:
	var out := []
	if not FileAccess.file_exists(path):
		return out
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Array:
		for t in parsed:
			if t is Dictionary:
				out.append(normalise(t))
	return out


## Every club's deck (CLUBS_DIR), one file each, named by its code.
static func club_decks() -> Array:
	var out := []
	for code in CLUB_DECKS:
		out.append_array(load_file("%s%s.json" % [CLUBS_DIR, str(code).to_lower()]))
	return out


## A copy of the card with DEFAULTS filled in and a club subject when it names none.
static func normalise(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	for k in DEFAULTS:
		if not n.has(k):
			n[k] = DEFAULTS[k] if not (DEFAULTS[k] is Array) else (DEFAULTS[k] as Array).duplicate()
	if not n.has("subject"):
		n["subject"] = {"kind": "club"}
	return n


## The card with id in deck, or empty.
static func by_id(deck: Array, id: String) -> Dictionary:
	for t in deck:
		if str(t.get("id", "")) == id:
			return t
	return {}


## Everything wrong with a deck, one line each ([] when it is fit to play).
static func validate(deck: Array) -> Array:
	var errs := []
	var ids := {}
	var flags_set := {}
	var flags_needed := {}
	var arc_ends := {}
	var arc_starts := {}
	for t in deck:
		var id := str(t.get("id", ""))
		if id == "":
			errs.append("A card has no id")
			continue
		if ids.has(id):
			errs.append("%s: the id is used twice" % id)
		ids[id] = true
		errs.append_array(_check_card(t))
		for c in t.get("choices", []):
			for e in (c as Dictionary).get("effects", []):
				if str((e as Dictionary).get("op", "")) == "flag":
					flags_set[str(e.get("name", ""))] = id
		var needs: Dictionary = t.get("needs", {})
		if not needs.is_empty():
			flags_needed[str(needs.get("flag", ""))] = id
		var arc := str(t.get("arc", ""))
		if arc != "":
			if str(t.get("beat", "")) == "end":
				arc_ends[arc] = true
			if str(t.get("beat", "")) == "start":
				arc_starts[arc] = id
	for f in flags_needed:
		if not flags_set.has(f):
			errs.append("%s: needs the flag '%s', which no card sets" % [flags_needed[f], f])
	for arc in arc_starts:
		if not arc_ends.has(arc):
			errs.append("%s: the arc '%s' has no ending" % [arc_starts[arc], arc])
	return errs


## The words a card's second player and advisors add ({player_b}, {advisor_name}):
## set while one card is checked.
static var _bind_facts: Array = []
static var _has_b := false


## The extra facts the card may name: its second player's, its advisors', and each advisor seat's.
static func bind_facts(t: Dictionary) -> Array:
	var out := []
	if not (t.get("actor_b", {}) as Dictionary).is_empty():
		out.append_array(["player_b", "first_b", "first_b_s", "b_id"])
	var advisors: Array = t.get("advisors", [])
	if not advisors.is_empty():
		out.append_array(["advisor_name", "advisor_role"])
	for a in advisors:
		var seat := str(a.get("seat", "")) if a is Dictionary else str(a)
		out.append_array(["%s_name" % seat, "%s_role" % seat])
	return out


## Every error in one card: its fields, category, subject, club deck, phases, beats, conditions, text and options.
static func _check_card(t: Dictionary) -> Array:
	var errs := []
	var id := str(t["id"])
	_bind_facts = bind_facts(t)
	_has_b = not (t.get("actor_b", {}) as Dictionary).is_empty()
	errs.append_array(_check_engine_fields(t))
	if not CATEGORIES.has(str(t.get("category", ""))):
		errs.append("%s: unknown category '%s'" % [id, str(t.get("category", ""))])
	var subject: Dictionary = t.get("subject", {})
	var kind := str(subject.get("kind", "club"))
	if kind != "player" and kind != "club":
		errs.append("%s: subject kind must be player or club" % id)
	var player := kind == "player"
	var deck := str(t.get("club", ""))
	if t.has("club") and not CLUB_DECKS.has(deck):
		errs.append("%s: unknown club deck '%s'" % [id, deck])
	if bool(t.get("private", false)) and not player:
		errs.append("%s: a private card must be about a player" % id)
	for ph in t.get("phase", []):
		if not PHASES.has(str(ph)):
			errs.append("%s: unknown phase '%s'" % [id, str(ph)])
	for k in (subject.get("where", {}) as Dictionary):
		if not _known_condition(str(k), PLAYER_FACTS):
			errs.append("%s: unknown player condition '%s'" % [id, str(k)])
	for k in (subject.get("prefer", {}) as Dictionary):
		if not player or not _known_condition(str(k), PLAYER_FACTS):
			errs.append("%s: unknown preferred player condition '%s'" % [id, str(k)])
	for k in (t.get("when", {}) as Dictionary):
		if not _known_condition(str(k), CLUB_FACTS):
			errs.append("%s: unknown club condition '%s'" % [id, str(k)])
	var pick := str(subject.get("pick", "random"))
	if not _known_pick(pick):
		errs.append("%s: unknown subject pick '%s'" % [id, pick])
	var arc := str(t.get("arc", ""))
	if arc != "" and not BEATS.has(str(t.get("beat", ""))):
		errs.append("%s: an arc card needs a beat (start, middle or end)" % id)
	if arc != "" and str(t.get("beat", "")) != "start" and (t.get("needs", {}) as Dictionary).is_empty():
		errs.append("%s: a follow-up needs a flag to follow" % id)
	for field in ["title", "text"]:
		var v = t.get(field, [])
		if not (v is Array) or (v as Array).is_empty():
			errs.append("%s: %s needs at least one variant" % [id, field])
			continue
		for s in v:
			if s is Dictionary:
				# A case: the first one whose facts hold is the text (B1's "again").
				errs.append_array(_check_text(id, str((s as Dictionary).get("text", "")), player))
				for k in ((s as Dictionary).get("when", {}) as Dictionary):
					if not _known_condition(str(k), (CLUB_FACTS + PLAYER_FACTS) if player else CLUB_FACTS):
						errs.append("%s: unknown condition '%s' in a %s case" % [id, str(k), field])
			else:
				errs.append_array(_check_text(id, str(s), player))
	# What's at risk, in one short line under the text (optional).
	errs.append_array(_check_text(id, str(t.get("stakes", "")), player))
	if bool(t.get("always", false)) and not player:
		errs.append("%s: a card that always comes needs a player, once each a season" % id)
	var choices: Array = t.get("choices", [])
	if choices.size() < 2 and not (bool(t.get("scripted", false)) and choices.size() == 1):
		errs.append("%s: a card needs at least two choices" % id)
	var d := int(t.get("default", -1))
	if d < -1 or d >= choices.size():
		errs.append("%s: the default choice does not exist" % id)
	var keys := {}
	for c in choices:
		var ck := str((c as Dictionary).get("key", ""))
		if ck == "" or keys.has(ck):
			errs.append("%s: every choice needs its own key" % id)
		keys[ck] = true
		if str(c.get("label", "")) == "":
			errs.append("%s/%s: the choice has no label" % [id, ck])
		for field in ["label", "note", "rule", "result"]:
			errs.append_array(_check_text("%s/%s" % [id, ck], str(c.get(field, "")), player, field == "result"))
		for k in (c.get("when", {}) as Dictionary):
			if not _known_condition(str(k), (CLUB_FACTS + PLAYER_FACTS) if player else CLUB_FACTS):
				errs.append("%s/%s: unknown choice condition '%s'" % [id, ck, str(k)])
		for e in c.get("effects", []):
			errs.append_array(_check_effect("%s/%s" % [id, ck], e, player))
	var un: Dictionary = t.get("unanswered", {})
	if absi(int(un.get("board", 0))) > int(CAPS["board"]):
		errs.append("%s: saying nothing costs more than the board cap" % id)
	if int(un.get("trust", 0)) != 0 and (not player or str(un.get("why", "")) == ""):
		errs.append("%s: saying nothing can cost trust only on a player card, with a reason" % id)
	if un.has("scar") and (not (un["scar"] is bool) or int(un.get("trust", 0)) == 0):
		errs.append("%s: a scar (true or false) marks only a trust cost" % id)
	return errs


## The engine's card fields (director, 2026-11-26): its tier, the event that
## triggers it, its second player, its advisors and each club's own words.
static func _check_engine_fields(t: Dictionary) -> Array:
	var errs := []
	var id := str(t["id"])
	var player := str((t.get("subject", {}) as Dictionary).get("kind", "club")) == "player"
	if t.has("tier") and not StoryEngine.CARD_TIERS.has(str(t["tier"])):
		errs.append("%s: unknown tier '%s' (urgent, reactive or ambient)" % [id, str(t["tier"])])
	var trig: Variant = t.get("trigger", {})
	if not (trig is Dictionary):
		errs.append("%s: a trigger must be an object" % id)
		trig = {}
	if not (trig as Dictionary).is_empty():
		if str(trig.get("event", "")) == "":
			errs.append("%s: a trigger needs the event it answers" % id)
		var wn := int(trig.get("within", StoryEngine.REACTIVE_WITHIN))
		if wn < 0 or wn > StoryEngine.REACTIVE_WITHIN_MAX:
			errs.append("%s: a trigger stays fresh 0..%d weeks, not %d" % [id, StoryEngine.REACTIVE_WITHIN_MAX, wn])
	elif str(t.get("tier", "")) == "reactive" and not bool(t.get("topical", false)):
		errs.append("%s: a reactive card needs a trigger (or the club's run, topical)" % id)
	var ab: Variant = t.get("actor_b", {})
	if not (ab is Dictionary):
		errs.append("%s: actor_b must be an object" % id)
		ab = {}
	if not (ab as Dictionary).is_empty():
		if not player:
			errs.append("%s: a second player needs a card about a player" % id)
		var role := str(ab.get("role", ""))
		if not StoryEngine.ACTOR_ROLES.has(role):
			errs.append("%s: unknown second-player role '%s'" % [id, role])
		if role == "other" and (trig as Dictionary).is_empty():
			errs.append("%s: the event's other player needs a trigger" % id)
		for k in (ab.get("where", {}) as Dictionary):
			if not _known_condition(str(k), PLAYER_FACTS):
				errs.append("%s: unknown second-player condition '%s'" % [id, str(k)])
		if ab.has("pick") and (role != "teammate" or not _known_pick(str(ab["pick"]))):
			errs.append("%s: a second player is picked ('%s') only as a teammate, by a known pick" % [id, str(ab["pick"])])
		if ab.has("required") and not (ab["required"] is bool):
			errs.append("%s: actor_b required must be true or false" % id)
		if not bool(ab.get("required", true)) and str(ab.get("fallback", "")) == "":
			errs.append("%s: a second player who may be missing needs fallback words" % id)
	var advisors: Variant = t.get("advisors", [])
	if not (advisors is Array):
		errs.append("%s: advisors must be a list" % id)
		advisors = []
	for a in advisors:
		var seat := str(a.get("seat", "")) if a is Dictionary else str(a)
		if not StoryEngine.ADVISOR_SEATS.has(seat):
			errs.append("%s: unknown advisor seat '%s'" % [id, seat])
	var cv: Variant = t.get("club_variants", {})
	if not (cv is Dictionary):
		return errs + ["%s: club_variants must be an object" % id]
	if not (cv as Dictionary).is_empty() and t.has("club"):
		errs.append("%s: a club's own card needs no club variants" % id)
	var keys := {}
	for c in t.get("choices", []):
		keys[str((c as Dictionary).get("key", ""))] = true
	for code in cv:
		var where := "%s[%s]" % [id, str(code)]
		if not CLUB_DECKS.has(str(code)):
			errs.append("%s: unknown club deck" % where)
		var v: Variant = cv[code]
		if not (v is Dictionary):
			errs.append("%s: a club's words must be an object" % where)
			continue
		for field in ["title", "text"]:
			if not (v as Dictionary).has(field):
				continue
			if not (v[field] is Array) or (v[field] as Array).is_empty():
				errs.append("%s: %s needs at least one variant" % [where, field])
				continue
			for line in v[field]:
				errs.append_array(_check_text(where, str((line as Dictionary).get("text", "")) if line is Dictionary else str(line), player))
		errs.append_array(_check_text(where, str(v.get("stakes", "")), player))
		var ch: Variant = v.get("choices", {})
		if not (ch is Dictionary):
			errs.append("%s: a club's choice words must be an object" % where)
			continue
		for k in ch:
			if not keys.has(str(k)):
				errs.append("%s: no choice '%s' to reword" % [where, str(k)])
				continue
			for f in (ch[k] as Dictionary):
				if not ["label", "result", "note"].has(str(f)):
					errs.append("%s/%s: a club may reword the label, result or note only, not '%s'" % [where, str(k), str(f)])
				else:
					errs.append_array(_check_text("%s/%s" % [where, str(k)], str(ch[k][f]), player, str(f) == "result"))
	return errs


## Every error in one effect: its op, target, and the op's own limits.
static func _check_effect(where: String, e, player: bool) -> Array:
	var errs := []
	if not (e is Dictionary):
		return ["%s: an effect must be an object" % where]
	var op := str(e.get("op", ""))
	if not OPS.has(op):
		return ["%s: unknown effect '%s'" % [where, op]]
	var who := str(e.get("who", "subject"))
	if not WHO.has(who):
		errs.append("%s: unknown target '%s'" % [where, who])
	if who == "b" and (not _has_b or not B_OPS.has(op)):
		errs.append("%s: only %s can reach a card's second player, and only on a card that has one" % [where, ", ".join(B_OPS)])
	if op == "promise":
		var pk := str(e.get("kind", ""))
		if not (pk in Promises.CARD_KINDS):
			errs.append("%s: a promise's kind '%s' is not one of %s" % [where, pk, ", ".join(Promises.CARD_KINDS)])
		elif pk in Promises.PLAYER_KINDS and not player:
			errs.append("%s: a promise to a player needs a player card" % where)
		elif pk == "finish":
			errs.append("%s: a finish goes on the record with on_record, which knows the place you named" % where)
		var pw := int(e.get("weeks", Promises.CARD_WEEKS.get(pk, 0)))
		if pw < 0 or pw > 26 or (pk == "wins" and pw < 1):
			errs.append("%s: a promise runs 0..26 weeks (wins at least one), not %d" % [where, pw])
		if pk == "wins" and (int(e.get("need", 2)) < 1 or int(e.get("need", 2)) > pw):
			errs.append("%s: wins needed must be 1..%d" % [where, pw])
		if e.has("season") and not (str(e["season"]) in ["this", "next"]):
			errs.append("%s: a finals promise is for this season or next" % where)
	if op == "bond_seed" and (int(e.get("n", 1)) < 1 or int(e.get("n", 1)) > 3):
		errs.append("%s: a camp makes 1..3 new mateships" % where)
	if op == "bond":
		var to_kid := str(e.get("with", "b")) == "kid"
		if not (str(e.get("with", "b")) in ["b", "kid"]) or (not to_kid and not _has_b) or str(e.get("who", "subject")) != "subject":
			errs.append("%s: a bond ties the card's player to its second player (or the young player it names)" % where)
		if not (str(e.get("kind", "")) in StoryEngine.BOND_WORDS):
			errs.append("%s: a bond's kind '%s' is not one of %s" % [where, str(e.get("kind", "")), ", ".join(StoryEngine.BOND_WORDS.keys())])
		if int(e.get("s", 1)) < 1 or int(e.get("s", 1)) > Bonds.STRENGTH_MAX:
			errs.append("%s: a bond's strength is 1..%d" % [where, Bonds.STRENGTH_MAX])
	if e.has("temper"):
		# His own morale, or his opinion of you (director 2026-12-06, row 214: the
		# flat opinion moves are sized by temperament). A group's opinion move is
		# sized man by man; the second player's by his own temperament (director
		# 2026-12-06: the man who misses the captaincy, "Yes, sized by temperament").
		var temper_who := str(e.get("who", "subject"))
		var temper_ok: bool = (op == "morale" and temper_who == "subject") or (op == "trust"
				and temper_who in ["subject", "leaders", "indigenous", "b"])
		if not (str(e["temper"]) in Temperament.LEVERS) or not temper_ok:
			errs.append("%s: temper sizes his own morale or opinion move by one of %s" % [where, ", ".join(Temperament.LEVERS)])
	# A permanent mark (director, 2026-11-26): only a trust move can leave one.
	if e.has("scar") and (not (e["scar"] is bool) or op != "trust"):
		errs.append("%s: a scar (true or false) marks only a trust move" % where)
	if op == "council" and e.has("seat"):
		var cs := str(e["seat"])
		if not Council.SEAT_JOB.has(cs) or not _bind_facts.has(cs + "_name"):
			errs.append("%s: the seat '%s' is not one of the card's advisors" % [where, cs])
		if not (str(e.get("do", "")) in ["agenda_served", "agenda_crossed"]) or str(e.get("why", "")) == "":
			errs.append("%s: a seat's loyalty moves by agenda_served or agenda_crossed, with a reason" % where)
	if op == "mates_band" and (int(e.get("chance", 0)) < ODDS_MIN or int(e.get("chance", 0)) > ODDS_MAX):
		errs.append("%s: the chance his mates band together must be %d..%d percent" % [where, ODDS_MIN, ODDS_MAX])
	if op == "his_coach" and Opinion.def(str(e.get("do", ""))).is_empty():
		errs.append("%s: his coach's mark '%s' is not a known mark" % [where, str(e.get("do", ""))])
	if op == "mates" and str(e.get("do", "back")) != "back":
		errs.append("%s: his mates see you back him, nothing else" % where)
	if op == "twos_talk" and not ["valued", "straight"].has(str(e.get("do", ""))):
		errs.append("%s: he is told he is valued, or told straight" % where)
	if op == "recruit" and not ["play", "captain", "share", "break"].has(str(e.get("do", ""))):
		errs.append("%s: a promised recruit plays, is captain, shares it, or the promise is broken" % where)
	if op == "president" and not ["promise", "back", "out"].has(str(e.get("do", ""))):
		errs.append("%s: you promise the president, back his challenger or stay out of it" % where)
	if op == "faction" and not Factions.ANSWERS.has(str(e.get("do", ""))):
		errs.append("%s: a faction answer is one of %s" % [where, ", ".join(Factions.ANSWERS)])
	var group_ok: bool = (GROUP_PLAYER_WHO.get(op, []) as Array).has(who)
	if who == "one" and op != "sore":
		errs.append("%s: only a sore can fall on one player picked at random" % where)
	if not group_ok and (bool(OPS[op]) or ((op == "morale" or op == "xp" or op == "slow_start" or op == "forgo_xp") and (who == "subject" or who == "others"))) and not player:
		errs.append("%s: '%s' needs a player card" % [where, op])
	if who == "vice" and op != "morale":
		errs.append("%s: only a morale move can reach the vice-captain" % where)
	if CAPS.has(op):
		var dv := int(e.get("d", 0))
		if dv == 0 or absi(dv) > int(CAPS[op]):
			errs.append("%s: %s of %d is outside 1..%d" % [where, op, dv, int(CAPS[op])])
	if op == "xp" and int(e.get("d", 0)) < 0 and who != "subject":
		errs.append("%s: development can only be taken from the card's own player" % where)
	if op == "forgo_xp" and (int(e.get("d", 0)) < 1 or int(e.get("d", 0)) > int(CAPS["xp"])):
		errs.append("%s: development given up of %d is outside 1..%d" % [where, int(e.get("d", 0)), int(CAPS["xp"])])
	if op == "slow_start" or op == "loss_sting":
		var ch := int(e.get("chance", 0))
		if ch < 1 or ch > RISK_MAX:
			errs.append("%s: a small chance must be 1..%d percent, not %d" % [where, RISK_MAX, ch])
	if op == "loss_sting" and (int(e.get("d", 0)) >= 0 or absi(int(e.get("d", 0))) > int(CAPS["morale"])):
		errs.append("%s: a morale fall after a loss needs a negative size within the morale cap" % where)
	if op == "news":
		if str(e.get("text", "")) == "":
			errs.append("%s: a news line needs its text" % where)
		errs.append_array(_check_text(where, str(e.get("text", "")), player))
	if op == "trust" and str(e.get("why", "")) == "":
		errs.append("%s: a trust change needs its reason" % where)
	if op == "trust":
		errs.append_array(_check_text(where, str(e.get("why", "")), player))
	if op == "culture":
		var strands := Culture.STRANDS.map(func(x): return str(x[0]))
		if not strands.has(str(e.get("strand", ""))):
			errs.append("%s: culture strand '%s' is not one of %s" % [where, str(e.get("strand", "")), ", ".join(strands)])
		var cd := int(e.get("d", 0))
		if cd == 0 or absi(cd) > CULTURE_MAX:
			errs.append("%s: a culture step of %d is outside 1..%d" % [where, cd, CULTURE_MAX])
		if str(e.get("why", "")) == "":
			errs.append("%s: a culture step needs its reason" % where)
		errs.append_array(_check_text(where, str(e.get("why", "")), player))
	if op == "running" and (int(e.get("d", 0)) == 0 or absi(int(e.get("d", 0))) > RUNNING_MAX):
		errs.append("%s: running of %d weeks is outside 1..%d" % [where, int(e.get("d", 0)), RUNNING_MAX])
	if op == "drill" and (int(e.get("d", 0)) < 1 or int(e.get("d", 0)) > DRILL_MAX):
		errs.append("%s: drilling of %d weeks is outside 1..%d" % [where, int(e.get("d", 0)), DRILL_MAX])
	if op == "role_trial":
		var wk := int(e.get("weeks", 0))
		if wk < 1 or wk > TRIAL_GAMES_MAX:
			errs.append("%s: a role trial of %d games is outside 1..%d" % [where, wk, TRIAL_GAMES_MAX])
	if op == "flag" and str(e.get("name", "")) == "":
		errs.append("%s: a flag needs a name" % where)
	if op == "odds":
		var oc := int(e.get("chance", 0))
		if oc < ODDS_MIN or oc > ODDS_MAX:
			errs.append("%s: odds of %d percent are outside %d..%d" % [where, oc, ODDS_MIN, ODDS_MAX])
		if (e.get("hit", []) as Array).is_empty() and (e.get("miss", []) as Array).is_empty():
			errs.append("%s: a roll needs an outcome" % where)
		for side in ["hit", "miss"]:
			for ne in (e.get(side, []) as Array):
				if ["odds", "delegate"].has(str((ne as Dictionary).get("op", ""))):
					errs.append("%s: a rolled outcome cannot roll or delegate again" % where)
				else:
					errs.append_array(_check_effect(where + "/" + side, ne, player))
		for field in ["hit_result", "miss_result"]:
			errs.append_array(_check_text(where, str(e.get(field, "")), player))
	if op == "delegate":
		if (e.get("held", []) as Array).is_empty() and (e.get("failed", []) as Array).is_empty():
			errs.append("%s: a dispute left to the captain needs an outcome" % where)
		for side in ["held", "failed"]:
			var nested: Array = e.get(side, [])
			for ne in nested:
				if str((ne as Dictionary).get("op", "")) == "delegate":
					errs.append("%s: a delegated outcome cannot delegate again" % where)
				else:
					errs.append_array(_check_effect(where + "/" + side, ne, player))
		for field in ["held_result", "failed_result"]:
			errs.append_array(_check_text(where, str(e.get(field, "")), player))
	return errs


## Placeholders must be facts the game supplies: {name} only on a player card.
static func _check_text(where: String, s: String, player: bool, ranked := false) -> Array:
	var errs := []
	# {best3} / {worst2} name players from a ranked list: a result line on a
	# club card only (StoryEngine.fill_ranked).
	var rk := RegEx.create_from_string(StoryEngine.RANKED_TOKEN)
	if not rk.search_all(s).is_empty() and not (ranked and not player):
		errs.append("%s: {best3} and {worst2} belong in a club card's result line" % where)
	var re := RegEx.create_from_string("\\{([a-z_]+)\\}")
	for m in re.search_all(s):
		var f: String = m.get_string(1)
		if CLUB_FACTS.has(f) or _bind_facts.has(f):
			continue
		if player and PLAYER_FACTS.has(f):
			continue
		errs.append("%s: '{%s}' is not a fact this card has" % [where, f])
	return errs


## Whether condition key k reads a known fact, with or without a "_min", "_max", "_every", "_any" or "_none" suffix; flags always count.
static func _known_condition(k: String, facts: Array) -> bool:
	if k == "flag" or k == "no_flag":
		return true
	for suffix in ["_min", "_max", "_every", "_any", "_none"]:
		if k.ends_with(suffix):
			return facts.has(k.trim_suffix(suffix))
	return facts.has(k)


## Whether a subject pick is valid: "random", "highest:<fact>", "lowest:<fact>" or "random_top:<n>:<fact>".
static func _known_pick(pick: String) -> bool:
	if pick == "random":
		return true
	var parts := pick.split(":")
	if parts.size() == 2 and (parts[0] == "highest" or parts[0] == "lowest"):
		return PLAYER_FACTS.has(parts[1])
	if parts.size() == 3 and parts[0] == "random_top":
		return parts[1].is_valid_int() and PLAYER_FACTS.has(parts[2])
	return false
