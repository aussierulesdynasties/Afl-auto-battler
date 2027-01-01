class_name SeasonPosters
extends RefCounted
## What a season you coached keeps for its poster (SeasonPoster.gd): how it ended in one line, who
## coached, and the men who stand on it. Written onto the almanac page as the season closes
## (Almanac.season_entry), so a poster is still right years after those men have gone. No dice.

## The page's key for it.
const KEY := "poster"
## As many men as a side names: the most a poster ever stands.
const MEN := 23


## What the page of the season just closed keeps, its arc (Almanac.ARC_KEY) already on it.
static func kept(gs, entry: Dictionary) -> Dictionary:
	return {"how": how(entry, last_final(gs)), "coach": str(gs.coach_name).strip_edges(), "men": side(gs)}


## Your last final's result this season, {} when you played none.
static func last_final(gs) -> Dictionary:
	var out := {}
	for week in gs.season.finals.get("weeks", []):
		for res in week:
			if gs.is_my_match(res):
				out = res
	return out


## Your named side as it stood, best first, as a figure needs each man: his number, skin, hair.
static func side(gs) -> Array:
	var squad: Squad = gs.my_squad()
	var men: Array = (squad.ground + squad.bench + squad.sub).duplicate()
	men.sort_custom(func(a, b):
		var x := float(Rating.ovr(a))
		var y := float(Rating.ovr(b))
		return str(a["id"]) < str(b["id"]) if x == y else x > y)
	return men.slice(0, MEN).map(func(p):
		var look := GameDB.figure_look(p)
		return {"num": int(p.get("num", 0)), "skin": int(look.get("skin", 1)), "hair": int(look.get("hair", 0)),
				"hair_style": str(look.get("hair_style", ""))})


## How the season ended, in the coach's words: your last final by its margin, or with no finals the
## run that made the year. "" when there is nothing to say of it. `res` {} for a page without its result.
static func how(entry: Dictionary, res: Dictionary) -> String:
	var tag := str(entry.get("finals_tag", ""))
	if tag == "":
		return _year(entry)
	var game := Almanac.finals_text(tag, false, false).trim_prefix("Out in ")
	var my := str(entry.get("club", ""))
	var won := bool(entry.get("flag", false))
	if res.is_empty():
		return "We won the Grand Final." if won else "We lost in %s." % game if tag != "GF" else "We lost the Grand Final."
	var at := 0 if str(res.get("home", "")) == my else 1
	var them := GameDB.club_name(str(res.get("away" if at == 0 else "home", "")))
	var score: Array = res.get("score", [0, 0])
	var by := absi(int(score[0]) - int(score[1]))
	if by == 0:
		return "We finished level with %s in %s, and %s." % [them, game,
				"we won it because we finished higher on the ladder" if won
				else "they went through because they finished higher on the ladder"]
	return "We %s %s by %d point%s in %s." % ["beat" if int(score[at]) > int(score[1 - at]) else "lost to", them, by,
			"" if by == 1 else "s", game]


## The run or the turn that made a year without finals, from the page's arc.
static func _year(entry: Dictionary) -> String:
	var arc: Dictionary = entry.get(Almanac.ARC_KEY, {})
	var f: Dictionary = arc.get("facts", {})
	var run := int(f.get("run", 0))
	match str(arc.get("angle", "")):
		"surge", "fade":
			return "We won %d of our first %d games, then %d of the next %d." % [int(f["first_w"]),
					int(f["first_w"]) + int(f["first_l"]) + int(f.get("first_d", 0)), int(f["late_w"]), int(f["late_n"])]
		"won_first":
			return "We won our first %d games." % run
		"lost_first":
			# All of them: what was won and lost has said so.
			return "" if int(entry.get("w", 0)) + int(entry.get("d", 0)) == 0 else "We lost our first %d games." % run
		"lost_last":
			return "We lost our last %d games." % run
		"win_run":
			return "We won %d games in a row from Round %d." % [run, int(f["from_round"])]
		"lose_run":
			return "We lost %d games in a row from Round %d." % [run, int(f["from_round"])]
	return ""
