class_name StatsRatings
extends RefCounted
## Season stats > Ratings (director, 2026-10-11): every player in the comp
## ranked by Player rating a game, the season's total under it. Your own
## players carry your club's colour. A one-game wonder can't top it: a player
## is ranked once he has played at least half his club's games, and the rest
## follow below, still listed. One list, built once; it scrolls with the page.
## A phone gets a man a row, the rating big over its bar; a wide screen a table,
## the bars long enough to see one man pull away from the next.

## A row of the wide table, and the leader's.
const ROW_H := 36.0
const LEAD_H := 60.0
## The guernseys on it: the leader's, with his number, and everyone else's.
const LEAD_CREST := 46.0
const ROW_CREST := 24.0
## The bar beside a rating on the wide table: the leader's, and everyone else's.
const BAR_H := [10.0, 7.0]
## How strongly an unranked man's bar is drawn: he has not played enough to be placed.
const UNRANKED := 0.4
## Rows built with the section, then rows added each frame after it.
const FIRST := 40
## Rows added each frame after the first.
const BATCH := 25


## The Ratings page: how a man gets a place, then every player, ranked ones
## first; the first rows at once and the rest a batch a frame.
static func build(host: Control) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "StatsRatings"
	var wide: bool = host.call("wide")
	# The rule starts where the rows' words start, never on the section's own edge
	# (it sat flush against the viewport edge).
	var intro := MarginContainer.new()
	intro.name = "RatingsIntro"
	intro.add_theme_constant_override("margin_left", StatsSide.EDGE + UiKit.Space.CLOSE)
	intro.add_theme_constant_override("margin_right", UiKit.GAP)
	v.add_child(intro)
	var intro_box := UiKit.vbox(UiKit.GAP)
	intro.add_child(intro_box)
	var rule := UiKit.lbl("A player is ranked once he has played half his club's games.", UiKit.BODY)
	rule.name = "RatingsRule"
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_box.add_child(rule)
	var list := rows()
	if list.is_empty():
		var none := UiKit.lbl("No one has played a game yet.", UiKit.NAME, UiKit.TEXT, true)
		none.name = "RatingsEmpty"
		intro_box.add_child(none)
		return v
	var body := UiKit.vbox(0)
	body.name = "RatingsList"
	v.add_child(body)
	# The rows in order, with the line where the ranked players end.
	var items := []
	var rank := 0
	var split := false
	for row in list:
		var ranked := bool(row["qualified"])
		if not ranked and not split:
			split = true
			items.append({})
		if ranked:
			rank += 1
		items.append({"row": row, "rank": rank if ranked else 0, "at": items.size()})
	var size := _columns(host, list, rank, wide)
	body.add_child(_head(size, wide))
	# The first screenful at once; the rest a batch a frame after it, so the
	# section opens at once with 500-odd players in it.
	body.set_meta("filled", false)
	_add_items(host, body, items, 0, FIRST, size, wide)
	if items.size() > FIRST:
		_fill(host, body, items, size, wide)
	else:
		body.set_meta("filled", true)
	return v


## The widths the whole list keeps, measured from it: a place, and on a wide screen a
## name, a club, the games, the total and the rating, the bar taking what is left; with
## the best rating, which every bar is drawn against.
static func _columns(host: Control, list: Array, places: int, wide: bool) -> Dictionary:
	var best := 0.0
	for row in list:
		if bool(row["qualified"]) or places == 0:
			best = maxf(best, float(row["per_game"]))
	var out := {"best": best, "place": ceilf(StatsSide.wide(str(maxi(places, 10)), UiKit.BODY)) + 2.0}
	if not wide:
		return out
	var name_w := 0.0
	var club_w := StatsSide.wide("Club", UiKit.SECONDARY)
	for row in list:
		name_w = maxf(name_w, StatsSide.wide(str(row["name"]), UiKit.BODY))
		if str(row["club"]) != "":
			club_w = maxf(club_w, StatsSide.wide(GameDB.club_short(str(row["club"])), UiKit.SECONDARY))
	name_w = maxf(name_w, StatsSide.wide(str(list[0]["name"]), UiKit.HEADING))
	out["place"] = float(out["place"]) + UiKit.Space.LOOSE
	out["name"] = ceilf(name_w) + LEAD_CREST + UiKit.Space.COLUMN + UiKit.GAP
	out["club"] = ceilf(club_w) + UiKit.Space.COLUMN
	out["games"] = ceilf(maxf(StatsSide.wide("Games", UiKit.SECONDARY), StatsSide.wide("24", UiKit.BODY))) + UiKit.Space.PAD
	out["total"] = ceilf(maxf(StatsSide.wide("Total", UiKit.SECONDARY), StatsSide.wide("0000", UiKit.BODY))) + UiKit.Space.PAD
	out["rating"] = ceilf(StatsSide.wide("00.0", UiKit.NUMBER)) + UiKit.Space.LOOSE
	var used := UiKit.Space.ROOM + UiKit.Space.BROAD
	for k in ["place", "name", "club", "games", "total", "rating"]:
		used += float(out[k])
	out["bar"] = maxf(80.0, float(host.call("content_width")) - used - StatsSide.EDGE)
	return out


## The list's heads on their board: the man at the left, his rating at the right; each
## column's on a wide screen, the one it is ranked by lit and shaded to its foot.
static func _head(size: Dictionary, wide: bool) -> Control:
	var h := UiKit.hbox(0 if wide else UiKit.GAP)
	h.name = "RatingsHead"
	StatsSide.head_board(h)
	h.custom_minimum_size.y = 32.0 * UiKit.text_scale
	if not wide:
		h.add_child(_word("", StatsSide.EDGE + UiKit.Space.CLOSE + float(size["place"]) - UiKit.GAP, HORIZONTAL_ALIGNMENT_LEFT))
		var man := _word("Player", 0.0, HORIZONTAL_ALIGNMENT_LEFT)
		man.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(man)
		var fig := _word("Rating a game", 0.0, HORIZONTAL_ALIGNMENT_RIGHT, true)
		h.add_child(fig)
		h.add_child(_word("", UiKit.Space.SLIM, HORIZONTAL_ALIGNMENT_LEFT))
		return h
	h.add_child(_word("#", float(size["place"]), HORIZONTAL_ALIGNMENT_RIGHT))
	var name_at := UiKit.Space.LOOSE + LEAD_CREST + UiKit.GAP
	h.add_child(_word("", name_at, HORIZONTAL_ALIGNMENT_LEFT))
	h.add_child(_word("Player", float(size["name"]) - name_at + UiKit.Space.LOOSE, HORIZONTAL_ALIGNMENT_LEFT))
	h.add_child(_word("Club", float(size["club"]), HORIZONTAL_ALIGNMENT_LEFT))
	h.add_child(_word("Games", float(size["games"]), HORIZONTAL_ALIGNMENT_RIGHT))
	h.add_child(_word("Total", float(size["total"]), HORIZONTAL_ALIGNMENT_RIGHT))
	h.add_child(_word("", UiKit.Space.BROAD, HORIZONTAL_ALIGNMENT_LEFT))
	var ranked := PanelContainer.new()
	ranked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ranked.add_theme_stylebox_override("panel", _ranked_face(true))
	ranked.add_child(_word("Rating a game", 0.0, HORIZONTAL_ALIGNMENT_LEFT, true))
	h.add_child(ranked)
	return h


## One head: its word at its column's width, bright over the column the list is ranked by.
static func _word(text: String, w: float, align: HorizontalAlignment, lit := false) -> Label:
	var l := UiKit.line(text, UiKit.SECONDARY, UiKit.TEXT if lit else UiKit.MUTED, true)
	l.custom_minimum_size.x = w
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	return l


## The shade the ranked column stands on, with a rule in your colour under its head.
static func _ranked_face(head := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.TEXT, StatsSide.RANKED)
	sb.content_margin_left = UiKit.Space.LOOSE
	sb.content_margin_right = UiKit.Space.ROOM
	if head:
		sb.border_width_bottom = 3
		sb.border_color = UiKit.label_ink()
	return sb


## Adds rows from `from` to `to`, with the line where the ranked players end.
static func _add_items(host: Control, body: Control, items: Array, from: int, to: int, size: Dictionary, wide: bool) -> void:
	for i in range(from, mini(to, items.size())):
		var it: Dictionary = items[i]
		if it.is_empty():
			var gap := UiKit.section("Fewer than half their club's games")
			gap.name = "RatingsUnranked"
			body.add_child(UiKit.spacer(UiKit.Space.LOOSE))
			body.add_child(gap)
			body.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		else:
			body.add_child(_table_row(host, it, size) if wide else _row(host, it, size))


## The rest of the list, BATCH rows a frame, until it is all there ("filled");
## stops if the section is rebuilt or closed meanwhile.
static func _fill(host: Control, body: Control, items: Array, size: Dictionary, wide: bool) -> void:
	var at := FIRST
	while at < items.size():
		await host.get_tree().process_frame
		if not is_instance_valid(body) or body.is_queued_for_deletion() or not body.is_inside_tree():
			return
		_add_items(host, body, items, at, at + BATCH, size, wide)
		at += BATCH
	body.set_meta("filled", true)


## Every player who has played this season: {id, name, club, games, total,
## per_game, qualified}. Ranked players first, best rating a game first; the
## rest after them in the same order. Ties: the bigger season, then the name.
static func rows() -> Array:
	var index := StatsPlayers._index()
	var book: Dictionary = GameState.season_stats
	var out := []
	for id in book:
		var entry: Dictionary = book[id]
		var games := int(entry.get("games", 0))
		if games <= 0:
			continue
		var p: Dictionary = index.get(str(id), {})
		var club := str(p.get("club", ""))
		if club == "":
			club = str(entry.get("club", ""))
		var total := StatsPlayers.season_rating(entry.get("s", {}) as Dictionary)
		var name := GameDB.player_display_name(p) if not p.is_empty() \
				else GameDB.player_display_name_by_id(str(id), "Player")
		out.append({"id": str(id), "name": name, "club": club, "games": games, "total": total,
				"per_game": total / float(games),
				# A book begun part way through (an older save) asks half the games it saw.
				"qualified": games * 2 >= maxi(1, club_games(club) - int(GameState.season_stats_from))})
	out.sort_custom(func(a, b):
		if bool(a["qualified"]) != bool(b["qualified"]):
			return bool(a["qualified"])
		if not is_equal_approx(float(a["per_game"]), float(b["per_game"])):
			return float(a["per_game"]) > float(b["per_game"])
		if not is_equal_approx(float(a["total"]), float(b["total"])):
			return float(a["total"]) > float(b["total"])
		return str(a["name"]) < str(b["name"]))
	return out


## How many games a club has played this season (the ladder's P). A player
## with no club on record counts as having had a full season to play.
static func club_games(club: String) -> int:
	if GameState.season == null:
		return 0
	var ladder: Dictionary = GameState.season.ladder
	if ladder.has(club):
		return int((ladder[club] as Dictionary).get("p", 0))
	var most := 0
	for c in ladder:
		most = maxi(most, int((ladder[c] as Dictionary).get("p", 0)))
	return most


## "15 games · 213 total": what a man's rating was made over.
static func _season_words(row: Dictionary) -> String:
	var games := int(row["games"])
	return "%d %s · %d total" % [games, "game" if games == 1 else "games", int(round(float(row["total"])))]


## How far along the best man's bar a rating is, and the ink it is drawn in: his club's,
## fainter for a man without a place.
static func _bar_of(row: Dictionary, best: float) -> Array:
	var club := str(row["club"])
	var ink := UiKit.club_ink(club) if club != "" else UiKit.TEXT
	return [clampf(float(row["per_game"]) / best, 0.0, 1.0) if best > 0.0 else 0.0,
			ink if bool(row["qualified"]) else Color(ink, UNRANKED)]


## One player on a phone (director, 2026-10-11: whose team he plays for at a glance, and
## a real hierarchy): his place, his club's guernsey, his name in bold, his club, his
## games and season under it, and the rating a game big at the right over its bar. A tap
## opens his season.
static func _row(host: Control, item: Dictionary, size: Dictionary) -> Control:
	var row: Dictionary = item["row"]
	var id := str(row["id"])
	var club := str(row["club"])
	var under := HFlowContainer.new()
	under.add_theme_constant_override("h_separation", UiKit.GAP)
	under.add_theme_constant_override("v_separation", 0)
	under.add_child(StatsSide.club_line(club))
	var quiet := UiKit.line(_season_words(row), UiKit.SECONDARY, UiKit.MUTED)
	quiet.name = "Season"
	under.add_child(quiet)
	var bar := _bar_of(row, float(size["best"]))
	var rank := int(item["rank"])
	var b := StatsSide.man_row({"club": club, "num": _number(id) if rank == 1 else 0, "name": str(row["name"]), "place": rank,
			"place_w": float(size["place"]), "first": rank == 1, "band": int(item["at"]) % 2 == 1, "line": under,
			"figure": "%.1f" % float(row["per_game"]), "figure_name": "PerGame", "share": bar[0], "ink": bar[1]})
	b.name = "RatingRow_" + id
	b.pressed.connect(func(): StatsPlayers.open_player(host, id))
	return b


## The number on a man's back, 0 when he is on no list now.
static func _number(id: String) -> int:
	return int((StatsPlayers._index().get(id, {}) as Dictionary).get("num", 0))


## One player on the wide table: his place, guernsey and name, club, games, total, and
## his rating with its bar in the shaded column. The leader stands taller, his own number
## on the guernsey. A tap opens his season.
static func _table_row(host: Control, item: Dictionary, size: Dictionary) -> Control:
	var row: Dictionary = item["row"]
	var id := str(row["id"])
	var club := str(row["club"])
	var rank := int(item["rank"])
	var first := rank == 1
	var b := UiParts.RowButton.new()
	b.name = "RatingRow_" + id
	StatsSide.dress(b, club, int(item["at"]) % 2 == 1, club == GameState.my_club)
	b.inset(0, 0, 0)
	b.least = LEAD_H if first else ROW_H
	b.row.add_theme_constant_override("separation", 0)
	UiKit.feel(b, "soft")
	b.pressed.connect(func(): StatsPlayers.open_player(host, id))
	var place := StatsPlayers._cell(str(rank) if rank > 0 else "", float(size["place"]), true)
	place.name = "Rank"
	b.row.add_child(place)
	var man := UiKit.hbox(UiKit.GAP)
	man.custom_minimum_size.x = float(size["name"]) + UiKit.Space.LOOSE
	man.add_child(_clear(UiKit.Space.LOOSE - UiKit.GAP))
	# Every guernsey stands in the leader's room, so the names start on one line.
	var stand := CenterContainer.new()
	stand.custom_minimum_size.x = LEAD_CREST
	if club != "":
		var crest := StatsSide.guernsey(club, _number(id) if first else 0, LEAD_CREST if first else ROW_CREST)
		crest.name = "ClubMark"
		stand.add_child(crest)
	man.add_child(stand)
	var who := UiKit.line(str(row["name"]), UiKit.HEADING if first else UiKit.BODY, UiKit.TEXT, true)
	who.name = "Name"
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	man.add_child(who)
	b.row.add_child(man)
	var side := StatsSide.club_line(club)
	side.custom_minimum_size.x = float(size["club"])
	b.row.add_child(side)
	var games := StatsPlayers._cell(str(int(row["games"])), float(size["games"]))
	games.name = "Games"
	b.row.add_child(games)
	var total := StatsPlayers._cell(str(int(round(float(row["total"])))), float(size["total"]))
	total.name = "Season"
	b.row.add_child(total)
	b.row.add_child(_clear(UiKit.Space.BROAD))
	var ranked := PanelContainer.new()
	ranked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ranked.add_theme_stylebox_override("panel", _ranked_face())
	b.row.add_child(ranked)
	var fig := UiKit.hbox(UiKit.Space.LOOSE)
	ranked.add_child(fig)
	var share := _bar_of(row, float(size["best"]))
	var pg := UiKit.figure("%.1f" % float(row["per_game"]), UiKit.SCORE if first else UiKit.NAME)
	pg.name = "PerGame"
	pg.custom_minimum_size.x = float(size["rating"]) - UiKit.Space.LOOSE
	pg.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fig.add_child(pg)
	var bar := UiKit.meter(float(share[0]), share[1], BAR_H[0] if first else BAR_H[1])
	bar.name = "Bar"
	bar.set_meta("share", float(share[0]))
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fig.add_child(bar)
	for n in b.find_children("*", "Control", true, false):
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## A clear space `w` wide in a row.
static func _clear(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = w
	return c
