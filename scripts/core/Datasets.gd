class_name Datasets
extends RefCounted
## Which real league a career starts from (Legacy mode, TODO row 142). Each
## dataset is one season of real data - the lists, their ratings, the draft
## class - and the year the career then plays. GameDB.reload(id) loads one;
## the save keeps its id, and loading the save loads that set again.
##
## Every decade loads the same way: a row here names the data season (the
## season the lists are rated on, the one just played), the first playable
## year, the date ages are taken at, and the files. A file left out is a file
## that era has none of (no list additions in 1990, no overrides), never an
## error; only the players file is required.

## The dataset a career starts from unless another is chosen: the 2026 data.
const DEFAULT := "2026"

## Keys every row may carry, each a res:// path or left out:
## players (required): season totals plus bio, the players_enriched schema
## draftees: the real draft class taken after the data season
## history: draft pedigree, rated past seasons and career stints
## origin: each player's home state
## list_additions, list_addition_stats: listed players with no game that season
## list_types: which players who played that season were on a rookie list
## attributes: each listed player's AFL position that season and his 18
##   attributes, 1-99 on that season's league scale (tools/wheelo/attributes.py;
##   the rating rebuild, docs/RATING_REBUILD.md)
## departures, club_moves: who left or changed club before the first season
## list_signings: who joined a list after the National Draft (the Rookie Draft,
##   other signings, delisted men taken back), for the after-the-draft start
## ladder: the data season's final ladder (no "year" column needed)
## potential_overrides: the director's hand-set POTs
## coaches: the season's coaching staff (Coaches.seed reads either format:
##   2026's researched six jobs, or a past season's club,role,name rows)
## leadership: the season's captains and vice-captains (Leadership)
## A row without coaches or leadership uses 2026's (a test league).
const FILE_KEYS := ["players", "draftees", "history", "origin", "list_additions", "list_addition_stats",
		"attributes", "list_types", "departures", "club_moves", "ladder", "potential_overrides",
		"coaches", "leadership"]

## One more key, a folder rather than a file: state_leagues, the VFL, SANFL and
## WAFL of the data season (TODO row 128; data/state_leagues/, built by
## tools/state_leagues/build.py). A row without it plays with no state leagues,
## exactly as before they existed.
const STATE_LEAGUES_KEY := "state_leagues"

## And a Legacy start's second tier (TODO row 142, L7): the folder of each
## season's real leagues and sides below the AFL (data/legacy/second_tier/,
## SecondTier). Each season start lays that season's shape over the state
## leagues; a row with a state_leagues folder never reads it.
const SECOND_TIER_KEY := "second_tier"

## Every shipped dataset by id. A row holds data_season, start_year and
## start_date, then a path for each file key it has (FILE_KEYS) and the
## STATE_LEAGUES_KEY or SECOND_TIER_KEY folder. The 2026 row also names
## "indigenous", "national_draft", "bests", "player_roles" (the director's
## roles for each player, GameDB.mark_player_roles), "player_dna" (his DNA
## for each player, GameDB.mark_player_dna; the older starts carry it too,
## ranked on each man's three seasons before the start), "draftee_dna" (the draft
## class's) and "listed_dna" (listed men with no 2026 game), which FILE_KEYS
## does not list.
const _TABLE := {
	# The 2020 start: lists rated on 2019, built by
	# tools/legacy_1990s/build_start_2020.py (TODO row 142). 2020 plays its
	# real shortened season (EraFootball, the real fixture); the campaign then
	# runs on with no end year.
	"2020": {
		"data_season": 2019, "start_year": 2020, "start_date": "2020-03-01",
		"players": "res://data/legacy/2020/players_2020.csv",
		"coaches": "res://data/legacy/2020s/coaches_2020.csv",
		"leadership": "res://data/legacy/2020s/captains_2020.csv",
		"history": "res://data/legacy/2020/history_2020.csv",
		"list_additions": "res://data/legacy/2020/list_additions_2020.csv",
		"list_addition_stats": "res://data/legacy/2020/list_addition_stats_2020.csv",
		"attributes": "res://data/legacy/2020/attributes_2020.csv",
		"player_dna": "res://data/legacy/2020/player_dna_2020.csv",
		"list_types": "res://data/legacy/2020/list_types_2020.csv",
		"second_tier": "res://data/legacy/second_tier",
	},
	# Today's start: the completed 2026 season, careers from 2027.
	"2026": {
		"data_season": 2026, "start_year": 2027, "start_date": "2027-03-01",
		"players": "res://data/players_enriched_2026.csv",
		"draftees": "res://data/draftees_2026.csv",
		"history": "res://data/player_history_2026.csv",
		"bests": "res://data/player_bests_2026.csv",
		"origin": "res://data/player_origin_2026.csv",
		"indigenous": "res://data/player_indigenous_2026.csv",
		"list_additions": "res://data/list_additions_2026.csv",
		"list_addition_stats": "res://data/list_additions_stats.csv",
		"attributes": "res://data/attributes_2026.csv",
		"player_roles": "res://data/player_roles_2026.csv",
		"player_dna": "res://data/player_dna_2026.csv",
		"draftee_dna": "res://data/draftee_dna_2026.csv",
		"listed_dna": "res://data/listed_dna_2026.csv",
		"list_types": "res://data/list_types_2026.csv",
		"departures": "res://data/departures_2026.csv",
		"club_moves": "res://data/club_moves_2026.csv",
		"list_signings": "res://data/list_signings_2026.csv",
		"national_draft": "res://data/national_draft_2026.csv",
		"ladder": "res://data/ladder_2026.csv",
		"potential_overrides": "res://data/potential_overrides.csv",
		"coaches": "res://data/coaches_2026.csv",
		"leadership": "res://data/leadership_2026.csv",
		"state_leagues": "res://data/state_leagues",
	},
	# The 2000 start: lists rated on 1999, built by
	# tools/legacy_2000s/build_start_2000.py on the 1990 pipeline (row 142).
	"2000": {
		"data_season": 1999, "start_year": 2000, "start_date": "2000-03-01",
		"players": "res://data/legacy/2000/players_2000.csv",
		"coaches": "res://data/legacy/2000s/coaches_2000.csv",
		"leadership": "res://data/legacy/2000s/captains_2000.csv",
		"history": "res://data/legacy/2000/history_2000.csv",
		"list_additions": "res://data/legacy/2000/list_additions_2000.csv",
		"list_addition_stats": "res://data/legacy/2000/list_addition_stats_2000.csv",
		"attributes": "res://data/legacy/2000/attributes_2000.csv",
		"player_dna": "res://data/legacy/2000/player_dna_2000.csv",
		"second_tier": "res://data/legacy/second_tier",
	},
	# The 1990 start: lists rated on 1989, the season just played, built by
	# tools/legacy_1990s/build_start.py (TODO row 142, phase L1).
	"1990": {
		"data_season": 1989, "start_year": 1990, "start_date": "1990-03-01",
		"players": "res://data/legacy/1990/players_1990.csv",
		# The 1990 senior coaches (yours makes way, TODO row 142 L2) and the
		# clubs' 1990 captains and vice-captains.
		"coaches": "res://data/legacy/1990s/coaches_1990.csv",
		"leadership": "res://data/legacy/1990s/captains_1990.csv",
		"history": "res://data/legacy/1990/history_1990.csv",
		"list_additions": "res://data/legacy/1990/list_additions_1990.csv",
		"list_addition_stats": "res://data/legacy/1990/list_addition_stats_1990.csv",
		"attributes": "res://data/legacy/1990/attributes_1990.csv",
		"player_dna": "res://data/legacy/1990/player_dna_1990.csv",
		"second_tier": "res://data/legacy/second_tier",
	},
	# The 2010 start: lists rated on 2009, coaches rated from their records
	# before 2010, the 2010 captains (tools/legacy_2010s/build_start.py and
	# build_leaders.py; TODO row 142). Gold Coast (2011) and GWS (2012) enter
	# as the sim's own expansion.
	"2010": {
		"data_season": 2009, "start_year": 2010, "start_date": "2010-03-01",
		"players": "res://data/legacy/2010/players_2010.csv",
		"coaches": "res://data/legacy/2010/coaches_2010.csv",
		"leadership": "res://data/legacy/2010/captains_2010.csv",
		"history": "res://data/legacy/2010/history_2010.csv",
		"list_additions": "res://data/legacy/2010/list_additions_2010.csv",
		"list_addition_stats": "res://data/legacy/2010/list_addition_stats_2010.csv",
		"attributes": "res://data/legacy/2010/attributes_2010.csv",
		"player_dna": "res://data/legacy/2010/player_dna_2010.csv",
		"second_tier": "res://data/legacy/second_tier",
	},
}

## Sets added at runtime (tests load a small fixture league this way).
static var _added := {}


## The row for a dataset id, or {} when there is none.
static func get_set(id: String) -> Dictionary:
	if _added.has(id):
		return _added[id]
	return _TABLE.get(id, {})


## True when the dataset is known and its players file ships in this build.
static func ready(id: String) -> bool:
	var d := get_set(id)
	return not d.is_empty() and FileAccess.file_exists(str(d.get("players", "")))


## Every dataset this build can start, oldest data first.
static func ready_ids() -> Array:
	var out := []
	for id in _TABLE.keys() + _added.keys():
		if ready(str(id)) and not out.has(id):
			out.append(id)
	out.sort_custom(func(a, b): return int(get_set(a)["data_season"]) < int(get_set(b)["data_season"]))
	return out


## A dataset's file for `key`, or "" when the era has none.
static func file(id: String, key: String) -> String:
	return str(get_set(id).get(key, ""))


## Adds a dataset row under `id` for this session (tests). It hides a shipped
## row with the same id until remove() is called.
static func add(id: String, row: Dictionary) -> void:
	_added[id] = row


## Forgets a row added with add(); a shipped row is never removed.
static func remove(id: String) -> void:
	_added.erase(id)
