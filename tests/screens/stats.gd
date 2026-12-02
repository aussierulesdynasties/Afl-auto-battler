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
static func _all(t: SceneTree, pattern: String, type := "Control", under: Node = null) -> Array:
	return S.find_all(t, pattern, under, type)


# --- The screen: first-visit tips, section tabs, the scroll ------------------

static func intro(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonStatsIntro", under)


static func intro_ok(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SeasonStatsIntroOk", under)


## Got it on the first-visit tips.
static func close_intro(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SeasonStatsIntroOk", under)


## A section's tab: "ladder", "players", "ratings", "awards", "fixture", "coach".
static func section_tab(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Section_" + key, under)


static func section_tabs(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Section_*", "Button", under)


## A tap on a section's tab; the section rebuilds a frame later.
static func open_section(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Section_" + key, under)


## The tabs' sideways strip (only when they cannot all fit).
static func section_strip(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SectionStrip", under)


static func section_body(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SectionBody", under)


static func scroll(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StatsScroll", under)


## The open section's own node (SECTIONS).
static func section(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, str(SECTIONS.get(key, key)), under)


# --- Ladder (StatsLadder) ----------------------------------------------------

static func ladder_header(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LadderHeader", under)


static func ladder_table(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LadderTable", under)


## A column's heading label ("pos", "club", "w", "pts", "rating" ...).
static func head(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Head_" + key, under)


## A sort button: a column head on a PC, a word in the Sort by line on a phone
## (ladder: "pos", "w", "pts", "club", "rating", "pf", "home", "away"; players:
## "disposals", "goals", "efficiency" ...).
static func sort(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Sort_" + key, under)


static func sorts(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Sort_*", "Button", under)


static func sort_by(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Sort_" + key, under)


## The phone's Sort by line.
static func sort_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SortBy", under)


## A filter: ladder "all", "top10", "near"; players' sheet "club", "games", "trait".
static func filter(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Filter_" + key, under)


static func filter_by(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Filter_" + key, under)


## What the ladder is filtered or sorted by, said over it.
static func active_state(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ActiveState", under)


static func reset_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ResetLadder", under)


static func reset_ladder(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "ResetLadder", under)


## The old second way back (Ladder order), gone: a test proves it stays gone.
static func ladder_order(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "LadderOrder", under)


## A view word over the ladder: "ladder" or "team".
static func view(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "View_" + key, under)


static func pick_view(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "View_" + key, under)


static func team_board(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TeamBoard", under)


static func team_stat(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TeamStat", under)


## A club's row on the ladder (or the team board), by club code.
static func club_row(t: SceneTree, code: String, under: Node = null) -> Control:
	return S.find(t, "Club_" + code, under)


## Every club row (a trophies sheet's Club_premiership_* flags match too).
static func club_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Club_*", "Button", under)


## The first visible club row (any control).
static func first_club_row(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Club_*", under)


## A tap on a club's row: opens its club page.
static func open_club(t: SceneTree, code: String, under: Node = null) -> String:
	return await S.tap(t, "Club_" + code, under)


# --- Row parts (pass the row as `under`) -------------------------------------

static func rank(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Rank", row)


static func name_label(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Name", row)


static func club_label(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Club", row)


static func season_label(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Season", row)


static func per_game(t: SceneTree, row: Node) -> Control:
	return S.find(t, "PerGame", row)


static func club_mark(t: SceneTree, row: Node) -> Control:
	return S.find(t, "ClubMark", row)


static func meta(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Meta", row)


static func under_line(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Under", row)


## A stat's cell on a player row ("disposals" ...).
static func cell(t: SceneTree, row: Node, key: String) -> Control:
	return S.find(t, "Cell_" + key, row)


## The figure on a team-board row or an honour.
static func figure(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Figure", row)


static func others(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Others", row)


static func bar(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Bar", row)


# --- Players (StatsPlayers) --------------------------------------------------

## The PC's table / the phone's board of players.
static func players_table(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayersTable", under)


static func players_board(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayersBoard", under)


static func player_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "PlayerRow_*", "Button", under)


static func player_row(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "PlayerRow_" + id, under)


## A stat group's heading over the PC table ("Disposals" ...).
static func players_group(t: SceneTree, group: String, under: Node = null) -> Control:
	return S.find(t, "PlayersGroup_" + group, under)


static func players_qualify(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayersQualify", under)


static func players_more(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayersMore", under)


static func show_more(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "PlayersMore", under)


## The stat picker button (opens the stat sheet).
static func stat_pick(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StatPick", under)


static func open_stat_sheet(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "StatPick", under)


static func stat_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StatSheet", under)


## A stat on the stat sheet ("rating", "clangers" ...).
static func stat(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Stat_" + key, under)


static func pick_stat(t: SceneTree, key: String, under: Node = null) -> String:
	return await S.tap(t, "Stat_" + key, under)


## Totals / Per game: the row, and a word on it ("total", "per_game").
static func stat_modes(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "StatMode", under)


static func stat_mode(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "StatMode_" + key, under)


static func filters_toggle(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FiltersToggle", under)


static func open_filters(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "FiltersToggle", under)


static func filters_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FiltersSheet", under)


static func filters_done(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FiltersDone", under)


static func close_filters(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "FiltersDone", under)


## The active filters line, and its Reset.
static func active_filters(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ActiveFilters", under)


static func filters_reset(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FiltersReset", under)


static func reset_filters(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "FiltersReset", under)


## A player's season, opened from his row.
static func player_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerStatsSheet", under)


static func player_season_grid(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerSeasonGrid", under)


static func player_career(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerCareer", under)


## A player's profile (PlayerSheet) opened from a row, a leader or a medal.
static func player_profile(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerProfile", under)


# --- Ratings (StatsRatings) --------------------------------------------------

static func ratings_list(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RatingsList", under)


static func ratings_intro(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RatingsIntro", under)


static func ratings_rule(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RatingsRule", under)


static func ratings_unranked(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RatingsUnranked", under)


static func rating_rows(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "RatingRow_*", "Button", under)


static func rating_row(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "RatingRow_" + id, under)


# --- Awards (StatsAwards) ----------------------------------------------------

static func awards_provisional(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AwardsProvisional", under)


static func awards_honours(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AwardsHonours", under)


static func awards_awarded(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AwardsAwarded", under)


static func brownlow_sealed(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BrownlowSealed", under)


## A race's leader at `place` (1 = first): race is COLEMAN or COACHES_AWARD.
static func race_leader(t: SceneTree, race: String, place: int, under: Node = null) -> Control:
	return S.find(t, "%s_%d" % [race, place], under)


## A race's "nobody yet" line, and its "and N more" line.
static func race_empty(t: SceneTree, race: String, under: Node = null) -> Control:
	return S.find(t, race + "Empty", under)


static func race_more(t: SceneTree, race: String, under: Node = null) -> Control:
	return S.find(t, race + "More", under)


## The All-Australian team (a read-only TeamBuilder oval) and its heading words.
static func aa_team(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AATeam", under)


static func aa_named(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AANamed", under)


static func aa_projected(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AAProjected", under)


## A spot on a TeamBuilder oval ("RUCK" ...), every spot, its search and list.
static func spot(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Spot_" + key, under)


static func spots(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "*Spot_*", "Button", under)


static func builder_search(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BuilderSearch", under)


static func not_selected(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NotSelected", under)


## A card's third line on the TeamBuilder list (pass the card).
static func third_line(t: SceneTree, card: Node) -> Control:
	return S.find(t, "Third", card)


## The Rising Star nomination for a round, and the older-save gap line.
static func rising_star(t: SceneTree, round_no: int, under: Node = null) -> Control:
	return S.find(t, "RisingStar_%d" % round_no, under)


static func rising_star_unrecorded(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RisingStarUnrecorded", under)


## An honour (HonoursArt): "BrownlowMedal", "premiership_cup", "brownlow_2027",
## "my_bf_2026" ...; its drawn stand-in when the art is missing.
static func honour(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "Honour_" + key, under)


static func honour_stand_in(t: SceneTree, key: String, under: Node = null) -> Control:
	return S.find(t, "StandIn_" + key, under)


## A section heading (an awards race's or a trophy room's).
static func heading(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Title", under)


# --- Fixture (StatsFixture) --------------------------------------------------

static func round_picker(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RoundPicker", under)


static func open_round_picker(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "RoundPicker", under)


static func prev_round(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PrevRound", under)


static func next_round(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NextRound", under)


static func go_prev_round(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "PrevRound", under)


static func go_next_round(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "NextRound", under)


## A round on the picker sheet (0 = Round 1), and all of them.
static func round_pick(t: SceneTree, i: int, under: Node = null) -> Control:
	return S.find(t, "RoundPick_%d" % i, under)


static func round_picks(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "RoundPick_*", "Button", under)


## Open the picker and pick round index `i`.
static func pick_round(t: SceneTree, i: int, under: Node = null) -> String:
	var why := await S.tap(t, "RoundPicker", under)
	if why != "":
		return why
	return await S.tap(t, "RoundPick_%d" % i, under)


static func bye_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ByeLine", under)


## The round's matches (rows), in order.
static func matches(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Match_*", "Button", under)


## The sheet over the fixture (a match, or the round picker), its close.
static func fixture_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FixtureSheet", under)


static func close_sheet_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CloseSheet", under)


static func close_sheet(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "CloseSheet", under)


## A played match's box (MatchBox), the note when it was not kept, an unplayed
## match's preview.
static func match_box(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "MatchBox", under)


static func not_kept(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NotKept", under)


static func preview_box(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PreviewBox", under)


## Inside the match box (BoxScore).
static func box_score(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "BoxScore", under)


static func quarter_strip(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "QuarterStrip", under)


static func head_to_head(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HeadToHead", under)


static func box_players(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "BoxPlayer_*", "Button", under)


## Sir Doug Nicholls Round: the round's name, its blurb, the after-the-bye line.
static func sir_doug_name(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SirDougRoundName", under)


static func sir_doug_blurb(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SirDougRoundBlurb", under)


static func sir_doug_after_bye(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SirDougAfterBye", under)


# --- Coach (StatsCoach) ------------------------------------------------------

static func coach_record_line(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CoachRecordLine", under)


static func coach_record_empty(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CoachRecordEmpty", under)


static func draftees(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Draftees", under)


static func draftees_empty(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "DrafteesEmpty", under)


static func draftee(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "Draftee_" + id, under)


## A draftee row's honours and how he was drafted (pass the row).
static func draftee_honours(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Honours", row)


static func draftee_drafted(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Drafted", row)


static func verdicts(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Verdicts", under)


static func verdicts_empty(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "VerdictsEmpty", under)


## A board verdict's words and the goal line (pass the verdict row).
static func verdict_said(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Said", row)


static func verdict_goal(t: SceneTree, row: Node) -> Control:
	return S.find(t, "Goal", row)


# --- The club page a row opens (ClubPage, over the stats) ---------------------

static func club_page(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubPage", under)


static func close_club_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CloseClub", under)


static func side_on_ground(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SideOnGround", under)


static func open_side(t: SceneTree, under: Node = null) -> String:
	return await S.tap(t, "SideOnGround", under)


static func club_side(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubSide", under)


static func side_builder(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TeamBuilder", under)


static func side_note(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SideNote", under)


static func team_outlook(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TeamOutlook", under)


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


static func trophies_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubTrophiesSheet", under)


static func close_trophies_button(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "CloseTrophies", under)


static func trophies(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubTrophies", under)


static func trophies_tenure(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "TrophiesTenure", under)


static func tenure(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "Tenure", under)


static func no_premierships(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NoPremierships", under)


static func no_player_honours(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "NoPlayerHonours", under)


## The trophies' filter (an OptionButton).
static func award_filter(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AwardFilter", under)


## Your seasons: a year's row.
static func season_row(t: SceneTree, year: int, under: Node = null) -> Control:
	return S.find(t, "Season_%d" % year, under)


static func club_history(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubHistory", under)


static func history_title(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HistoryTitle", under)


static func history_years(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HistoryYears", under)


static func history_none(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "HistoryNone", under)


## The club's flags won under an older name ("Fitzroy"): the name, the years.
static func history_as(t: SceneTree, old_name: String, under: Node = null) -> Control:
	return S.find(t, "HistoryAs_" + old_name, under)


static func history_as_years(t: SceneTree, old_name: String, under: Node = null) -> Control:
	return S.find(t, "HistoryAsYears_" + old_name, under)


static func your_premierships(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "YourPremierships", under)


static func club_shelf(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubShelf", under)


static func club_honours(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubHonours", under)


static func player_honours(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "PlayerHonours", under)


## A club honour on the shelf: kind "premiership" or "minor_premiership".
static func club_flag(t: SceneTree, kind: String, year: int, under: Node = null) -> Control:
	return S.find(t, "Club_%s_%d" % [kind, year], under)


static func premiership_flags(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "Club_premiership_*", "Button", under)


## A player's honours group, every group, and inside one: shelf and name.
static func player_group(t: SceneTree, id: String, under: Node = null) -> Control:
	return S.find(t, "PlayerGroup_" + id, under)


static func player_groups(t: SceneTree, under: Node = null) -> Array:
	return _all(t, "PlayerGroup_*", "Control", under)


static func player_shelf(t: SceneTree, group: Node) -> Control:
	return S.find(t, "PlayerShelf", group)


static func group_player_name(t: SceneTree, group: Node) -> Control:
	return S.find(t, "PlayerName", group)


## An honour button's two lines (pass the button).
static func honour_top(t: SceneTree, honour_button: Node) -> Control:
	return S.find(t, "Top", honour_button)


static func honour_bottom(t: SceneTree, honour_button: Node) -> Control:
	return S.find(t, "Bottom", honour_button)


## An older save's gaps, said plainly.
static func aa_unrecorded(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "AAUnrecorded", under)


static func record_unrecorded(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "RecordUnrecorded", under)


static func finals_unrecorded(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "FinalsUnrecorded", under)


## An honour's sheet: the sheet, its title, its line `i`.
static func honour_sheet(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "ClubHonourSheet", under)


static func sheet_title(t: SceneTree, under: Node = null) -> Control:
	return S.find(t, "SheetTitle", under)


static func sheet_line(t: SceneTree, i: int, under: Node = null) -> Control:
	return S.find(t, "SheetLine_%d" % i, under)
