## Season stats (StatsHubScene, route "stats"): its section tabs, the ladder,
## players, ratings, awards, fixture and coach sections, their sorts, filters,
## round picker and sheets, and the club page (honour board, trophies, side)
## a ladder row opens over it, by name, in one place. See tests/screens/screen.gd.
##
## Every getter takes `under` last: the node to look in, when a suite opened the
## screen itself (instantiated, not routed) or looks inside a row or sheet.
## Row parts (rank(), cell(), figure() ...) take the row as `under`.

const S := preload("res://tests/screens/screen.gd")

## Section key -> the section's own node.
const SECTIONS := {
	"ladder": "StatsLadder", "players": "StatsPlayers", "ratings": "StatsRatings",
	"awards": "StatsAwards", "fixture": "StatsFixture", "coach": "StatsCoach",
}
## The awards races (StatsAwards.race): their node names.
const COLEMAN := "Coleman"
const COACHES_AWARD := "CoachesAward"


## Every visible control matching `pattern` (find_children order), of `type`.
static func _all(t: SceneTree, pattern: String, type := "Control", under: Node = null, hidden := false) -> Array:
	return S.find_all(t, pattern, under, type, hidden)


# --- The screen: first-visit tips, section tabs, the scroll ------------------

static func intro(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonStatsIntro", under, hidden)


static func intro_ok(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SeasonStatsIntroOk", under, hidden)


## Got it on the first-visit tips.
static func close_intro(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SeasonStatsIntroOk", under)


## A section's tab: "ladder", "players", "ratings", "awards", "fixture", "coach".
static func section_tab(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Section_" + key, under, hidden)


static func section_tabs(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Section_*", "Button", under)


## A tap on a section's tab; the section rebuilds a frame later.
static func open_section(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Section_" + key, under)


## The tabs' sideways strip (only when they cannot all fit).
static func section_strip(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SectionStrip", under, hidden)


static func section_body(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SectionBody", under, hidden)


static func scroll(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatsScroll", under, hidden)


## The open section's own node (SECTIONS).
static func section(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, str(SECTIONS.get(key, key)), under, hidden)


# --- Ladder (StatsLadder) ----------------------------------------------------

static func ladder_header(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LadderHeader", under, hidden)


static func ladder_table(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LadderTable", under, hidden)


## A column's heading label ("pos", "club", "w", "pts", "rating" ...).
static func head(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Head_" + key, under, hidden)


## A sort button: a column head on a PC, a word on the Sort by sheet on a phone (open_sort)
## (ladder: "pos", "w", "pts", "club", "rating", "pf", "home", "away"; players:
## "disposals", "goals", "efficiency" ...).
static func sort(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Sort_" + key, under, hidden)


static func sorts(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Sort_*", "Button", under, hidden)


static func sort_by(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Sort_" + key, under)


## The phone's Sort by button: what the ladder is sorted by, opening the sheet of its words.
static func sort_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SortBy", under, hidden)


## The phone's sheet of sorts and filters.
static func sort_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SortSheet", under, hidden)


## Opens that sheet, where there is one to open: a PC sorts by its heads and filters over the
## table. "" when the words can be tapped.
static func open_sort(t: SceneTree, under: Node = null) -> String:
	if sort_line(t, under) == null or sort_sheet(t, under) != null:
		return ""
	return await S.tap(t, "SortBy", under)


static func close_sort(t: SceneTree, under: Node = null) -> String:
	if sort_sheet(t, under) == null:
		return ""
	return await S.tap(t, "SortSheetClose", under)


## A filter: ladder "all", "top10", "near"; players' sheet "club", "games", "trait".
static func filter(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Filter_" + key, under, hidden)


static func filter_by(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Filter_" + key, under)


## What the ladder is filtered or sorted by, said over it.
static func active_state(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ActiveState", under, hidden)


static func reset_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ResetLadder", under, hidden)


static func reset_ladder(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "ResetLadder", under)


## The old second way back (Ladder order), gone: a test proves it stays gone.
static func ladder_order(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "LadderOrder", under, hidden)


## A view word over the ladder: "ladder" or "team".
static func view(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "View_" + key, under, hidden)


static func pick_view(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "View_" + key, under)


static func team_board(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TeamBoard", under, hidden)


## The team board's heads: each ranks the clubs by its fact.
static func team_stat(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TeamStat", under, hidden)


## One of those heads ("for", "inside50", "goals" ...).
static func team_head(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TeamStat_" + key, under, hidden)


## A club's row on the ladder (or the team board), by club code.
static func club_row(t: SceneTree, code: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Club_" + code, under, hidden)


## Every club row (a trophies sheet's Club_premiership_* flags match too).
static func club_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Club_*", "Button", under, hidden)


## The first visible club row (any control).
static func first_club_row(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Club_*", under, hidden)


## A tap on a club's row: opens its club page.
static func open_club(t: SceneTree, code: String, under: Node = null) -> String:
	return await S.tap(t, "Club_" + code, under)


# --- Row parts (pass the row as `under`) -------------------------------------

static func rank(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Rank", row, hidden)


static func name_label(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Name", row, hidden)


static func club_label(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Club", row, hidden)


static func season_label(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Season", row, hidden)


static func per_game(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "PerGame", row, hidden)


static func club_mark(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "ClubMark", row, hidden)


static func meta(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Meta", row, hidden)


static func under_line(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Under", row, hidden)


## A stat's cell on a player row ("disposals" ...).
static func cell(t: SceneTree, row: Node, key: String, hidden := false) -> Control:
	return S.find(t, "Cell_" + key, row, hidden)


## The figure on a team-board row or an honour.
static func figure(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Figure", row, hidden)


## A fact on a team-board row ("inside50", "goals" ...): its figure over its bar.
static func fact(t: SceneTree, key: String, row: Node, hidden := false) -> Control:
	return S.find(t, "Fact_" + key, row, hidden)


static func bar(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Bar", row, hidden)


## The word beside an honour's figure ("votes").
static func unit(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Unit", row, hidden)


## A ladder row's club: its guernsey, then its name where there is room for one.
static func club_cell(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "ClubCell", row, hidden)


# --- Players (StatsPlayers) --------------------------------------------------

## The PC's table / the phone's board of players.
static func players_table(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayersTable", under, hidden)


static func players_board(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayersBoard", under, hidden)


static func player_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "PlayerRow_*", "Button", under, hidden)


static func player_row(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "PlayerRow_" + id, under)


## A stat group's heading over the PC table ("Disposals" ...).
static func players_group(t: SceneTree, group: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayersGroup_" + group, under, hidden)


static func players_qualify(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayersQualify", under, hidden)


static func players_more(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayersMore", under, hidden)


static func show_more(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "PlayersMore", under)


## The stat picker button (opens the stat sheet).
static func stat_pick(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatPick", under, hidden)


static func open_stat_sheet(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "StatPick", under)


static func stat_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatSheet", under, hidden)


## A stat on the stat sheet ("rating", "clangers" ...), under its group's heading.
static func stat(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Stat_" + key, under, hidden)


static func pick_stat(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Stat_" + key, under)


## Totals / Per game: the row, and a word on it ("total", "per_game").
static func stat_modes(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatMode", under, hidden)


static func stat_mode(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StatMode_" + key, under, hidden)


static func filters_toggle(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FiltersToggle", under, hidden)


static func open_filters(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "FiltersToggle", under)


static func filters_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FiltersSheet", under, hidden)


static func filters_done(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FiltersDone", under, hidden)


static func close_filters(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "FiltersDone", under)


## The active filters line, and its Reset.
static func active_filters(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ActiveFilters", under, hidden)


static func filters_reset(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FiltersReset", under, hidden)


static func reset_filters(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "FiltersReset", under)


## A player's season, opened from his row.
static func player_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerStatsSheet", under, hidden)


static func player_season_grid(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerSeasonGrid", under, hidden)


static func player_career(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerCareer", under, hidden)


## A player's profile (PlayerSheet) opened from a row, a leader or a medal.
static func player_profile(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerProfile", under, hidden)


# --- Ratings (StatsRatings) --------------------------------------------------

static func ratings_list(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RatingsList", under, hidden)


static func ratings_intro(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RatingsIntro", under, hidden)


static func ratings_rule(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RatingsRule", under, hidden)


static func ratings_unranked(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RatingsUnranked", under, hidden)


static func rating_rows(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "RatingRow_*", "Button", under, hidden)


static func rating_row(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "RatingRow_" + id, under)


# --- Awards (StatsAwards) ----------------------------------------------------

## The page's three views: "races" (the honours once they are presented), "rising" (the
## Rising Star nominations) and "aa" (the All-Australian team).
static func awards_view(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AwardsView_" + key, under, hidden)


static func open_awards_view(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "AwardsView_" + key, under)


static func awards_provisional(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AwardsProvisional", under, hidden)


static func awards_honours(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AwardsHonours", under, hidden)


static func awards_awarded(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AwardsAwarded", under, hidden)


static func brownlow_sealed(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BrownlowSealed", under, hidden)


## A race's leader at `place` (1 = first): race is COLEMAN or COACHES_AWARD.
static func race_leader(t: SceneTree, race: String, place: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "%s_%d" % [race, place], under, hidden)


## A race's "nobody yet" line, and its "and N more" line.
static func race_empty(t: SceneTree, race: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, race + "Empty", under, hidden)


static func race_more(t: SceneTree, race: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, race + "More", under, hidden)


## The All-Australian team (a read-only TeamBuilder oval) and its heading words.
static func aa_team(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AATeam", under, hidden)


static func aa_named(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AANamed", under, hidden)


static func aa_projected(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AAProjected", under, hidden)


## A spot on a TeamBuilder oval ("RUCK" ...), every spot, its search and list.
static func spot(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Spot_" + key, under, hidden)


static func spots(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "*Spot_*", "Button", under, hidden)


static func builder_search(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BuilderSearch", under, hidden)


static func not_selected(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NotSelected", under, hidden)


## A card's third line on the TeamBuilder list (pass the card).
static func third_line(t: SceneTree, card: Node, hidden := false) -> Control:
	return S.find(t, "Third", card, hidden)


## The Rising Star nomination for a round, and the older-save gap line.
static func rising_star(t: SceneTree, round_no: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RisingStar_%d" % round_no, under, hidden)


static func rising_star_unrecorded(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RisingStarUnrecorded", under, hidden)


## An honour (HonoursArt): "BrownlowMedal", "premiership_cup", "brownlow_2027",
## "my_bf_2026" ...; its drawn stand-in when the art is missing.
static func honour(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Honour_" + key, under, hidden)


static func honour_stand_in(t: SceneTree, key: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "StandIn_" + key, under, hidden)


## A section heading (an awards race's or a trophy room's).
static func heading(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Title", under, hidden)


# --- Fixture (StatsFixture) --------------------------------------------------

static func round_picker(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RoundPicker", under, hidden)


static func open_round_picker(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "RoundPicker", under)


static func prev_round(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PrevRound", under, hidden)


static func next_round(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NextRound", under, hidden)


static func go_prev_round(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "PrevRound", under)


static func go_next_round(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "NextRound", under)


## A round on the picker sheet (0 = Round 1), and all of them.
static func round_pick(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RoundPick_%d" % i, under, hidden)


static func round_picks(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "RoundPick_*", "Button", under, hidden)


## Open the picker and pick round index `i`.
static func pick_round(t: SceneTree, i: int, under: Node = null) -> String:
	var why := await S.tap(t, "RoundPicker", under)
	if why != "":
		return why
	return await S.tap(t, "RoundPick_%d" % i, under)


static func bye_line(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ByeLine", under, hidden)


## The round's matches (rows), in order.
static func matches(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Match_*", "Button", under, hidden)


## A match row's parts (pass the row): a side's total (0 home, 1 away; none before it is
## played), the goals and behinds under that club's name, and the ground.
static func total(t: SceneTree, side: int, row: Node, hidden := false) -> Control:
	return S.find(t, "Total_%d" % side, row, hidden)


static func goals_behinds(t: SceneTree, side: int, row: Node, hidden := false) -> Control:
	return S.find(t, "Under_%d" % side, row, hidden)


static func ground(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Ground", row, hidden)


## The sheet over the fixture (a match, or the round picker), its close.
static func fixture_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FixtureSheet", under, hidden)


static func close_sheet_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CloseSheet", under, hidden)


static func close_sheet(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "CloseSheet", under)


## A played match's box (MatchBox), the note when it was not kept, an unplayed
## match's preview.
static func match_box(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "MatchBox", under, hidden)


static func not_kept(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NotKept", under, hidden)


static func preview_box(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PreviewBox", under, hidden)


## Inside the match box (BoxScore).
static func box_score(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "BoxScore", under, hidden)


static func quarter_strip(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "QuarterStrip", under, hidden)


static func head_to_head(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HeadToHead", under, hidden)


static func box_players(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "BoxPlayer_*", "Button", under, hidden)


## Sir Doug Nicholls Round: the round's name, its blurb, the after-the-bye line.
static func sir_doug_name(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SirDougRoundName", under, hidden)


static func sir_doug_blurb(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SirDougRoundBlurb", under, hidden)


static func sir_doug_after_bye(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SirDougAfterBye", under, hidden)


# --- Coach (StatsCoach) ------------------------------------------------------

## Your record as the page shows it: what you won, lost and drew, then each figure under it
## with its word: ["43-26-0", "3 Seasons", "1 Year in finals", "1 Premiership"].
static func coach_record(t: SceneTree, under: Node = null, hidden := false) -> Array:
	var board := S.find(t, "CoachRecord", under, hidden)
	var out := []
	var won := S.find(t, "CoachWonLost", board, hidden) as Label if board != null else null
	if won != null:
		out.append(won.text)
	var strip := S.find(t, "CoachRecordStrip", board, hidden) if board != null else null
	for value in strip.find_children("Value", "Label", true, false) if strip != null else []:
		out.append("%s %s" % [(value as Label).text, (value.get_parent().get_node("Caption") as Label).text])
	return out


static func coach_record_empty(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CoachRecordEmpty", under, hidden)


static func draftees(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Draftees", under, hidden)


static func draftees_empty(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "DrafteesEmpty", under, hidden)


static func draftee(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Draftee_" + id, under)


## A draftee row's honours and how he was drafted (pass the row).
static func draftee_honours(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Honours", row, hidden)


static func draftee_drafted(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Drafted", row, hidden)


static func verdicts(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Verdicts", under, hidden)


static func verdicts_empty(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "VerdictsEmpty", under, hidden)


## A board verdict's words and the goal line (pass the verdict row).
static func verdict_said(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Said", row, hidden)


static func verdict_goal(t: SceneTree, row: Node, hidden := false) -> Control:
	return S.find(t, "Goal", row, hidden)


# --- The club page a row opens (ClubPage, over the stats) ---------------------

static func club_page(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubPage", under, hidden)


static func close_club_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CloseClub", under)


static func side_on_ground(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SideOnGround", under, hidden)


static func open_side(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SideOnGround", under)


static func club_side(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubSide", under, hidden)


static func side_builder(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TeamBuilder", under, hidden)


static func side_note(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SideNote", under, hidden)


static func team_outlook(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TeamOutlook", under, hidden)


static func premiership_side(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PremiershipSide", under)


## The honour board (rulings no. 112): its button, a board row by key, head, name.
static func honour_board_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HonourBoardButton", under)


static func board_row(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Board_" + key, under)


static func board_head(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BoardHead", under)


static func board_name(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BoardName", under)


## The trophies (ClubTrophies): the page's link, its sheet and close.
static func trophies_link(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrophiesLink", under)


static func trophies_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubTrophiesSheet", under, hidden)


static func close_trophies_button(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "CloseTrophies", under, hidden)


static func trophies(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubTrophies", under, hidden)


static func trophies_tenure(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "TrophiesTenure", under, hidden)


static func tenure(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Tenure", under, hidden)


static func no_premierships(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NoPremierships", under, hidden)


static func no_player_honours(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "NoPlayerHonours", under, hidden)


## The trophies' filter (an OptionButton).
static func award_filter(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AwardFilter", under, hidden)


## Your seasons: a year's row.
static func season_row(t: SceneTree, year: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Season_%d" % year, under, hidden)


static func club_history(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubHistory", under, hidden)


static func history_title(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HistoryTitle", under, hidden)


static func history_years(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HistoryYears", under, hidden)


static func history_none(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HistoryNone", under, hidden)


## The club's flags won under an older name ("Fitzroy"): the name, the years.
static func history_as(t: SceneTree, old_name: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HistoryAs_" + old_name, under, hidden)


static func history_as_years(t: SceneTree, old_name: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HistoryAsYears_" + old_name, under, hidden)


## The years on a cord of pennants (history_years, history_as_years), in the order they hang.
static func pennants(cord: Node) -> Array:
	var out := []
	for year in cord.get_children() if cord != null else []:
		out.append(int((year as Label).text))
	return out


static func your_premierships(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "YourPremierships", under, hidden)


static func club_shelf(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubShelf", under, hidden)


static func club_honours(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubHonours", under, hidden)


static func player_honours(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerHonours", under, hidden)


## A club honour on the shelf: kind "premiership" or "minor_premiership".
static func club_flag(t: SceneTree, kind: String, year: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "Club_%s_%d" % [kind, year], under, hidden)


static func premiership_flags(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "Club_premiership_*", "Button", under, hidden)


## A player's honours group, every group, and inside one: shelf and name.
static func player_group(t: SceneTree, id: String, under: Node = null, hidden := false) -> Control:
	return S.find(t, "PlayerGroup_" + id, under, hidden)


static func player_groups(t: SceneTree, under: Node = null, hidden := false) -> Array:
	return _all(t, "PlayerGroup_*", "Control", under, hidden)


static func player_shelf(t: SceneTree, group: Node, hidden := false) -> Control:
	return S.find(t, "PlayerShelf", group, hidden)


static func group_player_name(t: SceneTree, group: Node, hidden := false) -> Control:
	return S.find(t, "PlayerName", group, hidden)


## An honour button's two lines (pass the button).
static func honour_top(t: SceneTree, honour_button: Node, hidden := false) -> Control:
	return S.find(t, "Top", honour_button, hidden)


static func honour_bottom(t: SceneTree, honour_button: Node, hidden := false) -> Control:
	return S.find(t, "Bottom", honour_button, hidden)


## An older save's gaps, said plainly.
static func aa_unrecorded(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "AAUnrecorded", under, hidden)


static func record_unrecorded(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "RecordUnrecorded", under, hidden)


static func finals_unrecorded(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "FinalsUnrecorded", under, hidden)


## An honour's sheet: the sheet, its title, its line `i`.
static func honour_sheet(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "ClubHonourSheet", under, hidden)


static func sheet_title(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SheetTitle", under, hidden)


static func sheet_line(t: SceneTree, i: int, under: Node = null, hidden := false) -> Control:
	return S.find(t, "SheetLine_%d" % i, under, hidden)


## The honour board's link on the trophy cabinet (HonourBoardLink): the
## cabinet no longer carries one; the board opens from the club's page.
static func honour_board_link(t: SceneTree, under: Node = null, hidden := false) -> Control:
	return S.find(t, "HonourBoardLink", under, hidden)
