class_name FinalsBracket
extends VBoxContainer
## The finals series as one drawing (director, 2026-10-07: a bespoke Finals hub,
## wildcard included): every final of the season's own finals system
## (SeasonRules.BRACKETS: the wildcard round from 2026, the AFL final eight
## 2000-2025, the McIntyre final eight, the final six or the McIntyre final five
## before that), joined by the roads its results take, with the cup at the end.
## Read from the season's own bracket (Season.finals): results where played, this
## week's matches, and later matches named by the slot they wait on ("Winner of
## Semi Final 1"), never a simulated outcome.
## A phone draws the road upwards, the first week at the foot and the cup at the
## top; a wide screen draws it from left to right. Over it one final stands as a
## board, its ground and its scores in full: yours this week, until another is
## tapped. A tap also calls `on_match` with the match.
## Reads; changes nothing.

## Each week's short name, for where its full name does not fit.
const SHORT := {"Wildcard Round": "Wildcard", "Qualifying and Elimination Finals": "Qualifying",
		"Qualifying Finals": "Qualifying", "Semi Finals": "Semis", "Preliminary Finals": "Prelims",
		"Preliminary Final": "Prelim", "Grand Final": "Grand Final"}


## A finals system's weeks as the screen draws them: [name, short name,
## [[tag, label, home slot, away slot, order by ladder], ...]]. A slot is a
## seed ("S1"), a result ("W_WC1", "L_QF1") or a ranked one ("HI_EF", "RW1"),
## as Season fills them.
static func weeks_for(format: String) -> Array:
	var out := []
	var spec := SeasonRules.bracket(format)
	for w in range(spec.size()):
		var name := SeasonRules.week_name(format, w + 1)
		out.append([name, str(SHORT.get(name, name)), spec[w]])
	return out


## Where each result goes in a finals system, as far as the draw fixes it:
## [from tag, to tag, "W" winner / "L" loser]. A ranked slot ("HI_EF", "RW1")
## is joined once its club is known (_routes).
static func routes_for(format: String) -> Array:
	var out := []
	for week in SeasonRules.bracket(format):
		for m in week:
			for side in [str(m[2]), str(m[3])]:
				if side.begins_with("W_") or side.begins_with("L_"):
					out.append([side.substr(2), str(m[0]), side.substr(0, 1)])
	return out


## The view width (px) from which the series is drawn from left to right.
const WIDE := 900.0
## From this width a board stands its clubs up against their totals, not at its ends, and the
## series keeps a phone's width, so a club's score stays beside its name.
const CLUBS_IN := 500.0
## The width the series keeps there.
const ROAD_W := 480.0

## How each finals system is drawn. "wide": a column a week, each final [tag, how far
## down it stands, 0 to 1]. "tall": rows from the first week up, a left and a right place
## in each ("" for an empty one, a single final in the middle). Set out so the roads
## cross only where the draw itself crosses (the semi finals' winners).
const DRAWN := {
	"wildcard10": {
		"wide": [[["WC2", 0.375], ["WC1", 0.625]],
				[["QF1", 0.125], ["EF1", 0.375], ["EF2", 0.625], ["QF2", 0.875]],
				[["SF1", 0.25], ["SF2", 0.75]], [["PF1", 0.36], ["PF2", 0.64]], [["GF", 0.5]]],
		"tall": [["WC2", "WC1"], ["EF1", "EF2"], ["QF1", "QF2"], ["SF1", "SF2"], ["PF1", "PF2"], ["GF"]]},
	"afl8": {
		"wide": [[["QF1", 0.125], ["EF1", 0.375], ["EF2", 0.625], ["QF2", 0.875]],
				[["SF1", 0.25], ["SF2", 0.75]], [["PF1", 0.36], ["PF2", 0.64]], [["GF", 0.5]]],
		"tall": [["EF1", "EF2"], ["QF1", "QF2"], ["SF1", "SF2"], ["PF1", "PF2"], ["GF"]]},
	"mcintyre8": {
		"wide": [[["QF1", 0.125], ["QF2", 0.375], ["QF3", 0.625], ["QF4", 0.875]],
				[["SF1", 0.25], ["SF2", 0.75]], [["PF2", 0.3], ["PF1", 0.7]], [["GF", 0.5]]],
		"tall": [["QF3", "QF4"], ["QF1", "QF2"], ["SF1", "SF2"], ["PF2", "PF1"], ["GF"]]},
	"final6": {
		"wide": [[["QF", 0.17], ["EF1", 0.5], ["EF2", 0.83]], [["SF1", 0.25], ["SF2", 0.72]],
				[["PF", 0.72]], [["GF", 0.45]]],
		"tall": [["EF1", "EF2"], ["QF", ""], ["SF1", "SF2"], ["", "PF"], ["GF"]]},
	"mcintyre5": {
		"wide": [[["QF", 0.25], ["EF", 0.75]], [["SF2", 0.25], ["SF1", 0.75]], [["PF", 0.75]], [["GF", 0.5]]],
		"tall": [["QF", "EF"], ["SF2", "SF1"], ["", "PF"], ["GF"]]},
}

## The season whose finals show.
var _season: Season
## The player's club code.
var _me := ""
## Called with a final's details when it is tapped.
var _on_match: Callable
## The final on the board; "" until one is chosen (_lead).
var _picked := ""
## Where the board stands.
var _stand: Control
## The drawn series, and what stands over it.
var _series: Series
var _over: Control


## Sets the season, the player's club and the tap handler, and builds when in the tree.
func setup(season: Season, my_club: String, on_match: Callable = Callable()) -> FinalsBracket:
	_season = season
	_me = my_club
	_on_match = on_match
	name = "FinalsBracket"
	add_theme_constant_override("separation", UiKit.Space.ROOM)
	if is_inside_tree():
		_build()
	return self


## Builds once, when set up and still empty.
func _ready() -> void:
	if _season != null and get_child_count() == 0:
		_build()


## This finals week, 1 before the finals start.
func _week() -> int:
	return int(_season.finals.get("week", 1)) if not _season.finals.is_empty() else 1


## This season's finals weeks (weeks_for its format).
func _weeks() -> Array:
	return weeks_for(_season.finals_format())


## How this season's finals system is drawn (DRAWN; 1991's final six as the final six).
func _drawn() -> Dictionary:
	var format := _season.finals_format()
	return DRAWN.get("final6" if format == "final6_1991" else format, DRAWN["wildcard10"])


## The routes results take this season: the draw's own, and each ranked slot
## joined to the final its club came from once that club is known.
func _routes() -> Array:
	var out := routes_for(_season.finals_format())
	var slots: Dictionary = _season.finals.get("slots", {})
	var weeks := _weeks()
	for w in range(1, weeks.size()):
		for m in weeks[w][2]:
			for side in [str(m[2]), str(m[3])]:
				if not (side.begins_with("HI_") or side.begins_with("LO_") or side.begins_with("RW") or side.begins_with("RL")):
					continue
				var code := _season.finals_slot(side)
				if code == "":
					continue
				var kind := "L" if side.begins_with("RL") else "W"
				# Ranked slots rank week one's results (the McIntyre eight) or
				# the week before's (the final six's elimination finals).
				var from: Array = weeks[0 if side.begins_with("R") else w - 1][2]
				for pm in from:
					if str(slots.get(kind + "_" + str(pm[0]), "")) == code:
						out.append([str(pm[0]), str(m[0]), kind])
	return out


## From this height a wide screen stands the final on the board tall, its guernseys this big.
const HIGH := 640.0
const NEXT_CREST := 88.0
## How tall the page stands before the finals.
const WAITING_TALL := 320.0


## Builds the page: the ground waiting for the finals before they start; else where you stand,
## the board, and the series drawn under them.
func _build() -> void:
	UiKit.clear(self)
	if _season == null or _season.finals.is_empty():
		add_child(UiParts.nothing_yet("No finals yet", "The finals start after the last home-and-away round.",
				WAITING_TALL, "FinalsEmpty"))
		return
	var wide := UiKit.view_width(self) >= WIDE
	if _picked == "":
		_picked = _lead()
	var top: BoxContainer = UiKit.hbox(UiKit.Space.SPREAD) if wide else UiKit.vbox(UiKit.GAP)
	add_child(top)
	_over = top
	var stands := _status(wide)
	stands.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(stands)
	_stand = MarginContainer.new()
	_stand.name = "FinalsPoster"
	_stand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_stand)
	_series = Series.new()
	_series.name = "FinalsColumns" if wide else "FinalsRoad"
	add_child(_series)
	_series.setup(self, wide)
	if not wide and UiKit.view_width(self) >= CLUBS_IN:
		_series.custom_minimum_size.x = ROAD_W
		_series.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_show_board(wide)


## The final that stands on the board first: the Grand Final once it is won, else your own
## this week, else the week's first.
func _lead() -> String:
	if bool(_season.finals.get("done", false)):
		return "GF"
	var weeks := _weeks()
	var week: Array = weeks[clampi(_week(), 1, weeks.size()) - 1][2]
	for m in week:
		if _me != "" and (_slot(str(m[2])) == _me or _slot(str(m[3])) == _me):
			return str(m[0])
	return str(week[0][0])


## Puts the final chosen on the board and lights it in the series.
func _show_board(wide: bool) -> void:
	UiKit.clear(_stand)
	var f := _final(_picked)
	_stand.visible = not f.is_empty() and str(f["home"]) != "" and str(f["away"]) != ""
	if _stand.visible:
		_stand.add_child(_poster(f, wide))
	_series.light(_picked)


## A tap on a final: it takes the board, and `on_match` hears of it.
func _pick(tag: String) -> void:
	_picked = tag
	_show_board(UiKit.view_width(self) >= WIDE)
	if _on_match.is_valid():
		var f := _final(tag)
		_on_match.call({"tag": tag, "label": f["label"], "home": f["home"], "away": f["away"],
				"week": f["week"], "res": f["res"]})


## Where you stand: this week by name and your own finish in a line, or the premiers once it
## is decided.
func _status(wide: bool) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "FinalsStatus"
	var f: Dictionary = _season.finals
	var done := bool(f.get("done", false))
	if done:
		v.add_child(_premiers(str(f.get("premier", "")), wide))
	else:
		var weeks := _weeks()
		var full := str(weeks[clampi(_week(), 1, weeks.size()) - 1][0])
		var week := UiKit.fit_line(PackedStringArray([full, str(SHORT.get(full, full))]), UiKit.HEADING, UiKit.TEXT, true)
		week.name = "FinalsWeek"
		v.add_child(week)
	var top: Array = f.get("top", [])
	var words := ""
	if not top.has(_me):
		words = "We missed the top %d." % _season.finalists() + ("" if done else " The series plays on week by week.")
	else:
		var out_in := ""
		for week in _weeks():
			for m in week[2]:
				# A loser with a second chance plays on (a qualifying final's
				# double chance): only the others end a season.
				if str(f["slots"].get("L_" + str(m[0]), "")) == _me \
						and not _season.loser_goes_on(str(m[0]), _me):
					out_in = str(m[1])
		if done and str(f.get("premier", "")) == _me:
			words = ""   # the cup over this line already says it
		elif out_in != "":
			words = "Our season ended in the %s." % out_in + ("" if done else " The series plays on.")
		else:
			words = "We finished %s. Still alive." % _ordinal(top.find(_me) + 1)
	if words == "":
		return v
	var l := UiKit.lbl(words, UiKit.BODY, UiKit.TEXT)
	l.name = "FinalsYou"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	return v


## The premiers' cup size (px).
const HERO_CUP := 132.0
## The cup between the two Grand Finalists on a phone, before it is decided.
const STAGE_CUP := 120.0
## What a phone's sheet keeps for its own edges, either side of this page.
const SHEET_EDGES := 56.0


## The premiers over the drawn series, as large as the sheet lets them be.
func _premiers(prem: String, wide: bool) -> Control:
	return premiers(prem, "Premiers", UiKit.view_width(self) * (0.45 if wide else 1.0) - SHEET_EDGES)


## The premiers, as the occasion it is (director, 2026-10-14: the cup big, in
## the winner's colours): the cup standing in the premier's colour under a
## soft light, the club's name beside it as large as it fits (under it where it does
## not). The cup stays silver; the colour is the room it stands in. `said` goes over the
## name and `under` (when there is any) beneath it; `width` is the board's own.
static func premiers(prem: String, said: String, width: float, cup_h := HERO_CUP, under := "") -> Control:
	var p := PanelContainer.new()
	p.name = "FinalsHero"
	p.add_theme_stylebox_override("panel", UiKit.style(Color(0, 0, 0, 0), 0, UiKit.RADIUS))
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wash := Wash.new()
	wash.name = "FinalsWash"
	# White type on the wash must read at 3.5:1 even where it is darkened
	# only 0.2, a step stricter than the duel banner (0.25).
	var tone := ClubDuel._banner(UiKit.club_ink(prem))
	for _i in 12:
		if UiKit.contrast(tone.darkened(0.2), Color.WHITE) >= 3.5:
			break
		tone = tone.darkened(0.1)
	wash.colour = tone
	p.add_child(wash)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + e, UiKit.Space.LOOSE)
	p.add_child(m)
	# One name for the premiers on every screen: the name the series under it uses.
	var name_text := GameDB.club_short(prem)
	var room := width - 3.0 * UiKit.Space.LOOSE - cup_h
	var size_fits := 0
	for fs in [UiKit.HERO, 46, 40, UiKit.HEADING_MAX]:
		if StatsSide.wide(name_text, int(fs)) <= room:
			size_fits = int(fs)
			break
	var beside := size_fits > 0
	var row: BoxContainer = UiKit.hbox(UiKit.Space.LOOSE) if beside else UiKit.vbox(UiKit.GAP)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(row)
	var held := won_cup(prem, cup_h)
	held.name = "FinalsHeroCup"
	held.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Level with the name beside it, however tall the banner.
	held.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(held)
	var t := UiKit.vbox(0)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var who := UiKit.figure(name_text, size_fits if beside else UiKit.HEADING_MAX, Color.WHITE)
	who.name = "FinalsPremier"
	var lines := [UiKit.line(said, UiKit.HEADING, Color.WHITE, true), who]
	if under != "":
		lines.append(UiKit.lbl(under, UiKit.BODY, Color.WHITE, true))
		if beside:
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for l in lines:
		ClubDuel.on_colour(l)
		if not beside:
			(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_child(l)
	row.add_child(t)
	return p


## The premiership cup `height` tall, silver as drawn (never tinted).
static func _cup(height: float) -> Control:
	return HonoursArt.view("premiership_cup", height, "", 0, "Premiership cup")


## The cup in its premiers' hands ("" while it is still to be won): their ribbons on its handles, in
## the club's two colours (director, 2026-10-14: the silver cup with the premier's ribbon). Drawn in
## the cup art's own square, so they lie straight over it.
static func won_cup(prem: String, height: float) -> Control:
	var held := _cup(height)
	var ribbons := _ribbons(prem, height) if prem != "" else null
	if ribbons != null:
		held.add_child(ribbons)
	return held


## The premiers' ribbons: not an honour, so not in honours.json. Drawn in the
## cup art's own 512 square (same foot line), coloured by the honours tint
## shader: R of the mask takes the club's first colour, G its second.
const RIBBONS := "res://assets/honours/premiership_ribbons.png"
## The ribbons' colour mask.
const RIBBONS_MASK := "res://assets/honours/premiership_ribbons_mask.png"
## The shader that tints the ribbons in the club's colours.
const RIBBONS_SHADER := "res://assets/honours/honours_tint.gdshader"


## The ribbons at the cup's height in `club`'s colours, laid exactly over the
## cup's picture; null without the files.
static func _ribbons(club: String, height: float) -> Control:
	if not (ResourceLoader.exists(RIBBONS) and ResourceLoader.exists(RIBBONS_MASK) and ResourceLoader.exists(RIBBONS_SHADER)):
		return null
	var tex: Texture2D = load(RIBBONS)
	var cup_tex := HonoursArt.texture("premiership_cup")
	var scale := height / float(maxi(1, tex.get_height()))
	var art := TextureRect.new()
	art.name = "Art_premiership_ribbons"
	art.texture = tex
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.size = Vector2(round(tex.get_width() * scale), height)
	# The cup's picture sits with its foot on the slot's edge (HonoursArt's base_y).
	var base_y := float(HonoursArt.entry("premiership_cup").get("base_y", tex.get_height()))
	art.position.y = (float(tex.get_height()) - base_y) * scale if cup_tex != null else 0.0
	var colours := GameDB.club_colours(club)
	var m := ShaderMaterial.new()
	m.shader = load(RIBBONS_SHADER)
	m.set_shader_parameter("mask_tex", load(RIBBONS_MASK))
	m.set_shader_parameter("primary", colours[0])
	m.set_shader_parameter("secondary", colours[1])
	art.material = m
	var slot := Control.new()
	slot.name = "FinalsRibbons"
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(art)
	return slot


## The premier's colour as the room the cup stands in: full at the head,
## deeper toward the foot, a soft light where the cup is.
class Wash extends Control:
	## The premier's colour.
	var colour := Color.BLACK

	## Lets touches pass and redraws on resize.
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	## Draws the colour, darker toward the foot, a soft light behind the cup and a faint edge.
	func _draw() -> void:
		var top := colour.darkened(0.2)
		var foot := colour.darkened(0.68)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
				PackedColorArray([top, top, foot, foot]))
		var gs := maxf(size.y * 1.7, 260.0)
		draw_texture_rect(ClubDuel._glow_tex(), Rect2(Vector2(size.x / 2.0 - gs / 2.0, -gs * 0.3), Vector2(gs, gs)), false)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.10), false, 1.0)


# ---------------------------------------------------------------------------
# The board
# ---------------------------------------------------------------------------
## How a board stands its two clubs: either side of the totals on one line, upright (the
## guernsey over its name), or upright with the cup between them.
enum Look { LINE, STAND, CUP }


## The final on the board: which it is and its ground, over its two clubs. In Grand Final
## week a phone stands the cup between them.
func _poster(f: Dictionary, wide: bool) -> Control:
	var cup := str(f["tag"]) == "GF" and not wide and not bool(_season.finals.get("done", false))
	var said := str(f["label"]) + ("  ·  " + str(f["venue"]) if str(f["venue"]) != "" else "")
	# On a wide screen with the height for it, and beside the premiers, it stands tall.
	var tall := wide and not bool(_season.finals.get("done", false)) and UiKit.view_height(self) >= HIGH
	var stands := tall or (wide and bool(_season.finals.get("done", false)))
	var out := board(said, f, Look.CUP if cup else (Look.STAND if stands else Look.LINE),
			wide or (not cup and UiKit.view_width(self) >= CLUBS_IN), NEXT_CREST if tall else 44.0)
	out.name = "FinalsCupBand" if cup else "FinalsBoard"
	return out


## A final as a board in both clubs' colours: `said` over each club with its goals and
## behinds and the totals between them ("v" before it is played). `f` holds home, away and
## res (its score, goals and behinds, home first; {} before it is played). `crest`: how big the two
## guernseys are; the names and the totals grow with them.
static func board(said: String, f: Dictionary, look: Look, wide: bool, crest := 44.0) -> Control:
	var big := crest > 44.0
	var res: Dictionary = f["res"]
	var played := not res.is_empty()
	var cup := look == Look.CUP
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var head := UiKit.lbl(said, UiKit.BODY if big else UiKit.SECONDARY, Color.WHITE, true)
	head.name = "FinalsPosterHead"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ClubDuel.on_colour(head)
	v.add_child(head)
	var row := UiKit.hbox(UiKit.Space.CLOSE)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	row.add_child(_poster_side(f, 0, look, wide, crest))
	if cup:
		var stage := _cup(STAGE_CUP)
		stage.name = "FinalsCup"
		row.add_child(stage)
	elif played:
		for i in range(2):
			var total := UiKit.figure(str(int(res["score"][i])), UiKit.RATING if look == Look.STAND else UiKit.SCORE, Color.WHITE)
			total.name = "Total_%d" % i
			ClubDuel.on_colour(total)
			total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(total)
			if i == 0:
				var dash := UiKit.line("–", UiKit.NAME, Color.WHITE)
				ClubDuel.on_colour(dash)
				dash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(dash)
	else:
		var versus := UiKit.line("v", UiKit.TITLE if big else UiKit.NAME, Color.WHITE)
		ClubDuel.on_colour(versus)
		versus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(versus)
	row.add_child(_poster_side(f, 1, look, wide, crest))
	var band := ClubDuel.band(str(f["home"]), str(f["away"]), v, UiKit.Space.ROOM, 0.35)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return band


## One club on the board, at its own end: its guernsey, its name and its goals and behinds. On one
## line across a wide board it stands up against its total instead.
static func _poster_side(f: Dictionary, i: int, look: Look, wide: bool, tall := 44.0) -> Control:
	var stacked := look != Look.LINE
	var code := str(f["home"] if i == 0 else f["away"])
	var res: Dictionary = f["res"]
	var side: BoxContainer = UiKit.vbox(UiKit.Space.TIGHT) if stacked else UiKit.hbox(UiKit.Space.CLOSE)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var align := HORIZONTAL_ALIGNMENT_CENTER if stacked else (HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
	var who := UiKit.fit_line(PackedStringArray([GameDB.club_short(code), code]), UiKit.NUMBER if tall > 44.0 else (UiKit.NAME if wide else UiKit.BODY),
			Color.WHITE, true)
	who.horizontal_alignment = align
	ClubDuel.on_colour(who)
	words.add_child(who)
	if not res.is_empty():
		var kicked := UiKit.line("%d.%d" % [int(res["goals"][i]), int(res["behinds"][i])], UiKit.SECONDARY, Color.WHITE)
		kicked.name = "Goals_%d" % i
		kicked.horizontal_alignment = align
		ClubDuel.on_colour(kicked)
		words.add_child(kicked)
	# At the largest text a phone's board gives the guernsey's room to the name.
	var crest: Control = null
	if stacked or wide or UiKit.text_scale < 1.2:
		crest = UiKit.club_marker(code, tall if stacked or wide else 34.0)
		crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if crest != null and (stacked or i == 0):
		side.add_child(crest)
	side.add_child(words)
	if crest != null and not stacked and i == 1:
		side.add_child(crest)
	if wide and not stacked:
		side.alignment = BoxContainer.ALIGNMENT_END if i == 0 else BoxContainer.ALIGNMENT_BEGIN
		words.size_flags_horizontal = Control.SIZE_FILL
		var whole := ceilf(StatsSide.wide(GameDB.club_short(code), UiKit.NAME)) + 2.0
		side.resized.connect(func() -> void:
			words.custom_minimum_size.x = minf(whole, side.size.x - crest.custom_minimum_size.x - UiKit.Space.CLOSE))
	return side


# ---------------------------------------------------------------------------
# The series
# ---------------------------------------------------------------------------
## The guernsey beside a club's name in a final.
const CREST := 20.0
## The room at a final's own edges.
const PAD := 4.0


## The series drawn: a box for every final with its name over it, the roads its results take
## between them, and the cup over the Grand Final until it is won.
class Series extends Control:
	## A phone's lane down each side, for a road that goes round a row.
	const LANE := 9.0
	## A phone's gutter between the two places of a row.
	const GUTTER := 18.0
	## Where a road leaves a phone's box, in from its inner edge.
	const TURN := 22.0
	## The room for a road between one row (or column) and the next.
	const ROAD := 11.0
	const ROAD_WIDE := 32.0
	## The Grand Final is this much wider than the others on a phone.
	const GRAND := 1.28
	## The cup over the Grand Final: a wide screen's, and a phone's before its week.
	const CUP_WIDE := 130.0
	const CUP_TALL := 54.0

	## The page it draws for.
	var _fb: FinalsBracket
	## From left to right (a wide screen), else upwards.
	var _wide := false
	## Each final by its tag: what it is (FinalsBracket._final), its box, its name.
	var _finals := {}
	var _boxes := {}
	var _names := {}
	## The rows or columns, the first week's first: [[tag, how far down], ...] or [tag, ...].
	var _steps: Array = []
	## The step each final stands on.
	var _step_of := {}
	## The cup over the Grand Final; null once it is won or when it is on the board.
	var _cup: Control
	## How the clubs' rows are set (_look), and a row's height.
	var _look := {}
	var _row_h := 24.0
	## The width it was last set out for, and the height of what stood over it.
	var _laid := -1.0
	var _under := -1.0
	## A wide screen's drawing is this tall at most, and leaves the rest of its sheet this
	## much: the title, the lines over it and the button.
	const TALLEST := 640.0
	const SHEET := 190.0

	## Makes a box and a name for every final, and the cup until it is won.
	func setup(fb: FinalsBracket, wide: bool) -> void:
		_fb = fb
		_wide = wide
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_steps = _fb._drawn()["wide" if wide else "tall"]
		for s in range(_steps.size()):
			for place in _steps[s]:
				var tag := str(place[0]) if wide else str(place)
				if tag != "":
					_step_of[tag] = s
		var stage := Control.new()
		stage.name = "FinalsStage"
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(stage)
		stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var weeks := _fb._weeks()
		var done := bool(_fb._season.finals.get("done", false))
		for w in range(weeks.size()):
			var now := w + 1 == _fb._week() and not done
			var week := Control.new()
			week.name = "Week_%d" % (w + 1)
			week.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stage.add_child(week)
			for m in weeks[w][2]:
				var tag := str(m[0])
				var f := _fb._final(tag)
				_finals[tag] = f
				var full := str(f["label"])
				var said := PackedStringArray([full, full.replace("Preliminary", "Prelim"), full.replace(" Final ", " ").replace("Preliminary", "Prelim")])
				if wide and str(f["venue"]) != "":
					said.insert(0, full + "  ·  " + str(f["venue"]))
				var l := UiKit.fit_line(said, UiKit.FINE, UiKit.label_ink() if now else UiKit.MUTED, now)
				l.name = "Label"
				week.add_child(l)
				_names[tag] = l
				var b := Button.new()
				b.name = "Final_" + tag
				b.disabled = str(f["home"]) == "" or str(f["away"]) == ""
				UiKit.feel(b, "tick")
				b.pressed.connect(func() -> void: _fb._pick(tag))
				add_child(b)
				_boxes[tag] = b
		# On a phone in Grand Final week the cup is on the board, between the two clubs.
		if not done and (wide or _fb._picked != "GF"):
			_cup = FinalsBracket._cup(CUP_WIDE if wide else CUP_TALL)
			_cup.name = "FinalsCup"
			add_child(_cup)
		resized.connect(_place)
		_fb._over.resized.connect(_place)
		_place()

	## Lights the final on the board.
	func light(tag: String) -> void:
		for t in _boxes:
			var b: Button = _boxes[t]
			var on: bool = str(t) == tag and not b.disabled
			var face := StyleBoxFlat.new()
			face.set_corner_radius_all(4)
			face.bg_color = UiKit.SURFACE if on else UiKit.PANEL_ALT
			if on:
				face.set_border_width_all(2)
				face.border_color = UiKit.TEXT
			elif b.disabled:
				# Its clubs are still to come: an empty place.
				face.bg_color = Color.TRANSPARENT
				face.set_border_width_all(1)
				face.border_color = UiKit.LINE
			b.add_theme_stylebox_override("normal", face)
			b.add_theme_stylebox_override("disabled", face)
			for state in [["hover", 0.05], ["pressed", 0.12], ["hover_pressed", 0.12]]:
				var lit := face.duplicate() as StyleBoxFlat
				lit.bg_color = face.bg_color.blend(Color(UiKit.TEXT, float(state[1])))
				b.add_theme_stylebox_override(str(state[0]), lit)
			b.add_theme_stylebox_override("focus", UiKit.focus_ring())

	## Sets every box out for the width there is, fills them the first time and when the
	## width changes, and takes the height the drawing needs.
	func _place() -> void:
		if _fb == null or size.x < 100.0:
			return
		var over := _fb._over.size.y
		if is_equal_approx(size.x, _laid) and is_equal_approx(over, _under):
			queue_redraw()
			return
		_laid = size.x
		_under = over
		var columns := float(_steps.size())
		var box_w := clampf(floorf((size.x - ROAD_WIDE * (columns - 1.0)) / columns), 140.0, 230.0) if _wide \
				else floorf((size.x - 2.0 * LANE - GUTTER) / 2.0)
		_look = _fb._rows_look(box_w - 2.0 * FinalsBracket.PAD, _wide)
		_row_h = float(_look["tall"])
		for tag in _boxes:
			_fill(str(tag))
		if _wide:
			_across(box_w)
		else:
			_upwards(box_w)
		queue_redraw()

	## Puts a final's two clubs in its box.
	func _fill(tag: String) -> void:
		var b: Button = _boxes[tag]
		UiKit.clear(b)
		var v := UiKit.vbox(0)
		b.add_child(v)
		for i in range(2):
			v.add_child(_fb._club_row(_finals[tag], i, _look, _row_h))
		StatsFixture._ignore(v)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(FinalsBracket.PAD))

	## How tall a final's box is, and its name over it.
	func _box_h() -> float:
		return 2.0 * _row_h + 2.0 * FinalsBracket.PAD
	func _name_h() -> float:
		return ceilf(UiKit.FONT.get_height(UiKit.px(UiKit.FINE))) + 1.0

	## A phone's drawing: from the cup at the top down to the first week at the foot, two
	## places a row. A final's name stands over its outer half, so the roads up from it are
	## clear of it.
	func _upwards(box_w: float) -> void:
		var box_h := _box_h()
		var name_h := _name_h()
		var y := 0.0
		if _cup != null:
			_cup.position = Vector2((size.x - _cup.get_combined_minimum_size().x) / 2.0, 0.0)
			y += CUP_TALL
		for s in range(_steps.size() - 1, -1, -1):
			y += name_h
			var row: Array = _steps[s]
			for i in range(row.size()):
				var tag := str(row[i])
				if tag == "":
					continue
				var alone := row.size() == 1
				var w := floorf(minf(size.x - 2.0 * LANE, box_w * GRAND)) if alone else box_w
				var x := (size.x - w) / 2.0 if alone else (LANE if i == 0 else size.x - LANE - w)
				_set_box(tag, Rect2(x, y, w, box_h))
				var l: Label = _names[tag]
				var clear := 0.0 if alone else TURN + 6.0
				l.position = Vector2(x + 2.0 + (clear if i == 1 else 0.0), y - name_h)
				l.size = Vector2(w - 4.0 - clear, name_h)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if alone else (HORIZONTAL_ALIGNMENT_RIGHT if i == 1 else HORIZONTAL_ALIGNMENT_LEFT)
			y += box_h + ROAD
		_take(y - ROAD)

	## A wide screen's drawing: a column a week, the cup over the Grand Final.
	func _across(box_w: float) -> void:
		var box_h := _box_h()
		var name_h := _name_h()
		var block := box_h + name_h
		var most := 0
		for column in _steps:
			most = maxi(most, (column as Array).size())
		var tall := clampf(UiKit.view_height(self) - SHEET - _under, float(most) * (block + UiKit.Space.SNUG), TALLEST)
		var total := box_w * _steps.size() + ROAD_WIDE * (_steps.size() - 1)
		var x := floorf(maxf(0.0, (size.x - total) / 2.0))
		for column in _steps:
			for place in column:
				var tag := str(place[0])
				var top := floorf(tall * float(place[1]) - block / 2.0)
				_set_box(tag, Rect2(x, top + name_h, box_w, box_h))
				var l: Label = _names[tag]
				l.position = Vector2(x + 2.0, top)
				l.size = Vector2(box_w - 4.0, name_h)
			x += box_w + ROAD_WIDE
		if _cup != null:
			# As big as the room over the Grand Final lets it stand.
			var gf: Button = _boxes["GF"]
			var over := gf.position.y - name_h - UiKit.Space.TIGHT
			var scale_to := minf(1.0, over / CUP_WIDE)
			_cup.scale = Vector2(scale_to, scale_to)
			_cup.position = Vector2(gf.position.x + (gf.size.x - _cup.get_combined_minimum_size().x * scale_to) / 2.0,
					over - CUP_WIDE * scale_to)
		_take(tall)

	## Puts a final's box in its place.
	func _set_box(tag: String, at: Rect2) -> void:
		var b: Button = _boxes[tag]
		b.custom_minimum_size = at.size
		b.position = at.position
		b.size = at.size

	## Asks for the height the drawing takes.
	func _take(tall: float) -> void:
		if not is_equal_approx(custom_minimum_size.y, tall):
			custom_minimum_size.y = tall

	## Draws the roads: the ones still open faint, the ones taken plainer, and over them your
	## own and, once it is won, the premiers', in their inks. A second chance is dashed.
	func _draw() -> void:
		if _laid < 0.0:
			return
		var slots: Dictionary = _fb._season.finals.get("slots", {})
		var prem := str(_fb._season.finals.get("premier", ""))
		var roads := []
		for r in _fb._routes():
			if not _boxes.has(str(r[0])) or not _boxes.has(str(r[1])):
				continue
			var who := str(slots.get(str(r[2]) + "_" + str(r[0]), ""))
			var road := {"route": r, "who": who, "order": 0, "ink": Color(UiKit.TEXT, 0.24), "thick": 2.0}
			if who != "":
				road.merge({"order": 1, "ink": Color(UiKit.TEXT, 0.5)}, true)
				if who == prem:
					road.merge({"order": 3, "ink": UiKit.club_ink(prem), "thick": 4.0}, true)
				elif who == _fb._me:
					road.merge({"order": 2, "ink": UiKit.club_ink(who), "thick": 3.0 if prem != "" else 4.0}, true)
			roads.append(road)
		roads.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
		for road in roads:
			var way := _way(road["route"], str(road["who"]))
			if str(road["route"][2]) == "L":
				_dashes(way, road["ink"], float(road["thick"]))
			else:
				draw_polyline(way, road["ink"], float(road["thick"]), true)

	## The line one result takes from its final to the next.
	func _way(route: Array, who: String) -> PackedVector2Array:
		var from := str(route[0])
		var to := str(route[1])
		var into: Dictionary = _finals[to]
		var side := 0 if str(into["home_slot"]) == str(route[2]) + "_" + from else 1
		if who != "":
			side = 0 if str(into["home"]) == who else 1
		# From his own row to his row in the next, once he is known.
		var a: Control = _boxes[from]
		var b: Control = _boxes[to]
		var leaves := a.position.y + a.size.y / 2.0
		if who != "":
			leaves = _row_y(a, 0 if str((_finals[from] as Dictionary)["home"]) == who else 1)
		var enters := _row_y(b, side)
		if _wide:
			return _way_across(from, to, Vector2(a.position.x + a.size.x, leaves), Vector2(b.position.x, enters))
		return _way_up(from, to, leaves, enters)

	## The height a club's row stands at in a box.
	func _row_y(b: Control, side: int) -> float:
		return b.position.y + FinalsBracket.PAD + _row_h * (float(side) + 0.5)

	## A road from left to right: bends between the columns, and passes a column between them
	## clear of its finals.
	func _way_across(from: String, to: String, p: Vector2, q: Vector2) -> PackedVector2Array:
		var at := [p]
		for s in range(int(_step_of[from]) + 1, int(_step_of[to])):
			var lane := _clear_y(s, p.y)
			var beside: Control = _boxes[str(_steps[s][0][0])]
			at.append(Vector2(beside.position.x - 5.0, lane))
			at.append(Vector2(beside.position.x + beside.size.x + 5.0, lane))
		at.append(q)
		var out := PackedVector2Array()
		for i in range(0, at.size(), 2):
			out.append_array(_bend(at[i], at[i + 1], true))
		return out

	## The height nearest `y` at which a road passes a column clear of its finals.
	func _clear_y(step: int, y: float) -> float:
		var name_h := _name_h()
		var best := y
		var gap := INF
		var blocked := false
		var tries := []
		for place in _steps[step]:
			var b: Control = _boxes[str(place[0])]
			var top := b.position.y - name_h - 5.0
			var foot := b.position.y + b.size.y + 6.0
			blocked = blocked or (y > top and y < foot)
			tries.append_array([top, foot])
		if not blocked:
			return y
		for t in tries:
			if absf(float(t) - y) < gap:
				gap = absf(float(t) - y)
				best = float(t)
		return best

	## A road up a phone's drawing: straight up from the inner half of its box; where a row of
	## its own side is in the way, round the outside for a club that skips a week, else up
	## the middle.
	func _way_up(from: String, to: String, leaves: float, enters: float) -> PackedVector2Array:
		var a: Control = _boxes[from]
		var b: Control = _boxes[to]
		var left := a.position.x + a.size.x / 2.0 < size.x / 2.0
		var x := a.position.x + a.size.x - TURN if left else a.position.x + TURN
		var b_mid := b.position.x + b.size.x / 2.0
		var alone := absf(b_mid - size.x / 2.0) < 2.0
		var b_left := b_mid < size.x / 2.0
		var first := int(_step_of[from])
		var last := int(_step_of[to])
		if last - first == 1 or _clear_up(first + 1, last - 1, x):
			var end := x if alone else (b.position.x + b.size.x - TURN if b_left else b.position.x + TURN)
			end = clampf(end, b.position.x + 12.0, b.position.x + b.size.x - 12.0)
			var out := PackedVector2Array([Vector2(x, a.position.y)])
			if last - first > 1:
				var under: Control = _boxes[_first_tag(last - 1)]
				out.append(Vector2(x, under.position.y))
			out.append_array(_bend(out[-1], Vector2(end, b.position.y + b.size.y), false))
			return out
		var weeks := absi(int((_finals[to] as Dictionary)["week"]) - int((_finals[from] as Dictionary)["week"]))
		var outside := weeks > 1 and left == b_left and not alone
		var out_left := left == outside   # leaves by its left edge
		var ax := a.position.x if out_left else a.position.x + a.size.x
		var bx := b.position.x if (left if outside else not b_left) else b.position.x + b.size.x
		var lane := ax + (-5.0 if out_left else 5.0)
		return _rounded([Vector2(ax, leaves), Vector2(lane, leaves), Vector2(lane, enters), Vector2(bx, enters)], 5.0)

	## The first final standing on a step.
	func _first_tag(step: int) -> String:
		for t in _steps[step]:
			if str(t) != "":
				return str(t)
		return ""

	## Whether a road straight up at `x` passes these steps clear of their finals.
	func _clear_up(first: int, last: int, x: float) -> bool:
		for s in range(first, last + 1):
			for t in _steps[s]:
				if str(t) == "":
					continue
				var b: Control = _boxes[str(t)]
				if x > b.position.x - 4.0 and x < b.position.x + b.size.x + 4.0:
					return false
		return true

	## A smooth bend from p to q, leaving and arriving along the way the drawing runs.
	static func _bend(p: Vector2, q: Vector2, across: bool) -> PackedVector2Array:
		var pull := Vector2((q.x - p.x) * 0.55, 0.0) if across else Vector2(0.0, (q.y - p.y) * 0.55)
		var out := PackedVector2Array()
		for i in range(15):
			out.append(p.bezier_interpolate(p + pull, q - pull, q, float(i) / 14.0))
		return out

	## A line through these points with its corners rounded.
	static func _rounded(at: Array, radius: float) -> PackedVector2Array:
		var out := PackedVector2Array([at[0]])
		for i in range(1, at.size() - 1):
			var corner: Vector2 = at[i]
			var r := minf(radius, minf(corner.distance_to(at[i - 1]), corner.distance_to(at[i + 1])) / 2.0)
			var from: Vector2 = corner.move_toward(at[i - 1], r)
			var to: Vector2 = corner.move_toward(at[i + 1], r)
			for k in range(5):
				var t := float(k) / 4.0
				out.append(from.lerp(corner, t).lerp(corner.lerp(to, t), t))
		out.append(at[-1])
		return out

	## A dashed line along these points.
	func _dashes(way: PackedVector2Array, ink: Color, thick: float) -> void:
		var on := 6.0
		var off := 5.0
		var left := on
		var drawing := true
		for i in range(way.size() - 1):
			var p := way[i]
			var q := way[i + 1]
			while p.distance_to(q) > 0.01:
				var step := minf(left, p.distance_to(q))
				var r := p.move_toward(q, step)
				if drawing:
					draw_line(p, r, ink, thick, true)
				p = r
				left -= step
				if left <= 0.01:
					drawing = not drawing
					left = on if drawing else off


## How the clubs' rows are set in finals this wide: the same in every one, so the names line
## up. The largest name that fits, goals and behinds beside the total where there is room
## (a wide screen; the board always has them), and the club's letters where no name does.
func _rows_look(width: float, wide: bool) -> Dictionary:
	var total := StatsSide.wide("188", UiKit.BODY)
	var goals := StatsSide.wide("18.18", UiKit.FINE) + UiKit.Space.SNUG
	var tries := [[UiKit.BODY, false], [UiKit.SECONDARY, false]]
	if wide:
		tries = [[UiKit.BODY, true], [UiKit.SECONDARY, true]] + tries
	var room := width - CREST - UiKit.Space.SNUG - total - UiKit.Space.TIGHT - 2.0 * UiKit.Space.THIN
	var look := {"name": UiKit.BODY, "goals": false, "letters": true, "total": total}
	for t in tries:
		var most := 0.0
		for code in _season.finals.get("top", []):
			most = maxf(most, StatsSide.wide(GameDB.club_short(str(code)), int(t[0])))
		if most + (goals if bool(t[1]) else 0.0) <= room:
			look.merge({"name": int(t[0]), "goals": bool(t[1]), "letters": false}, true)
			break
	look["tall"] = ceilf(maxf(CREST + 2.0, UiKit.FONT.get_height(UiKit.px(UiKit.BODY)) + 1.0))
	return look


## One club in a final: its guernsey, its name and its score once played, the winner in
## bold and your own club in a wash of its ink. A slot still to be decided says what it
## waits on.
func _club_row(f: Dictionary, i: int, look: Dictionary, tall: float) -> Control:
	var code := str(f["home"] if i == 0 else f["away"])
	var res: Dictionary = f["res"]
	var p := PanelContainer.new()
	p.name = "Home" if i == 0 else "Away"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.y = tall
	var face := StyleBoxFlat.new()
	face.bg_color = Color(UiKit.club_ink(code), StatsSide.MINE) if code != "" and code == _me else Color.TRANSPARENT
	face.set_corner_radius_all(2)
	face.content_margin_left = UiKit.Space.THIN
	face.content_margin_right = UiKit.Space.THIN
	p.add_theme_stylebox_override("panel", face)
	var h := UiKit.hbox(UiKit.Space.SNUG)
	p.add_child(h)
	if code == "":
		var waits := UiKit.fit_line(_waiting(str(f["home_slot"] if i == 0 else f["away_slot"])), UiKit.FINE, UiKit.MUTED)
		waits.name = "Waits"
		waits.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(waits)
		return p
	var win := str((_season.finals["slots"] as Dictionary).get("W_" + str(f["tag"]), ""))
	var beaten := win != "" and win != code
	var ink := UiKit.MUTED if beaten and code != _me else UiKit.TEXT
	var crest := UiKit.club_marker(code, CREST)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(crest)
	var who := UiKit.line(code if bool(look["letters"]) else GameDB.club_short(code), int(look["name"]), ink, not beaten)
	who.name = "Name"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(who)
	if res.is_empty():
		return p
	if bool(look["goals"]):
		var kicked := UiKit.line("%d.%d" % [int(res["goals"][i]), int(res["behinds"][i])], UiKit.FINE, ink)
		kicked.name = "Goals"
		kicked.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(kicked)
	var total := UiKit.line(str(int(res["score"][i])), UiKit.BODY, ink, not beaten)
	total.name = "Total"
	total.custom_minimum_size.x = ceilf(float(look["total"]))
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(total)
	return p


## What final `tag` is: its name, its week, both clubs (or the slots they come from), its
## ground once a home side is known, and its result. {} for a tag not in the draw.
func _final(tag: String) -> Dictionary:
	var weeks := _weeks()
	for w in range(weeks.size()):
		for m in weeks[w][2]:
			if str(m[0]) != tag:
				continue
			var slots := [str(m[2]), str(m[3])]
			var clubs := [_slot(slots[0]), _slot(slots[1])]
			# A final ordered by the ladder (a past year's preliminary or Grand Final)
			# lists the higher-placed club first, as Season plays it.
			if m.size() > 4 and bool(m[4]) and str(clubs[0]) != "" and str(clubs[1]) != "" \
					and _season._seed_of(str(clubs[1])) < _season._seed_of(str(clubs[0])):
				slots.reverse()
				clubs.reverse()
			var venue := ""
			if str(clubs[0]) != "":
				venue = GameDB.ground_shown(_season.finals_venue({"tag": tag, "home": clubs[0], "away": clubs[1]}), _season.year)
			return {"tag": tag, "label": str(m[1]), "week": w + 1, "home": clubs[0], "away": clubs[1],
					"home_slot": slots[0], "away_slot": slots[1], "venue": venue, "res": _result(tag)}
	return {}


## The club code in a slot, or "".
func _slot(slot: String) -> String:
	return _season.finals_slot(slot)


## What an undecided ranked slot waits on, in a coach's words, the full words first.
const RANKED := {"HI_EF": ["Higher-placed elimination final winner", "Higher-placed EF winner", "Higher EF winner"],
		"LO_EF": ["Lower-placed elimination final winner", "Lower-placed EF winner", "Lower EF winner"],
		"RW1": ["Highest-placed qualifying final winner", "Highest-placed QF winner", "Highest QF winner"],
		"RW2": ["2nd-highest qualifying final winner", "2nd-highest QF winner"],
		"RW3": ["3rd-highest qualifying final winner", "3rd-highest QF winner"],
		"RW4": ["Lowest-placed qualifying final winner", "Lowest-placed QF winner", "Lowest QF winner"],
		"RL1": ["Highest-placed qualifying final loser", "Highest-placed QF loser", "Highest QF loser"],
		"RL2": ["2nd-highest qualifying final loser", "2nd-highest QF loser"]}


## What an undecided slot waits on, the full words first and shorter ones for a small box: a
## ranked slot's words, else the winner or loser of the final it comes from.
func _waiting(slot: String) -> PackedStringArray:
	if RANKED.has(slot):
		return PackedStringArray(RANKED[slot])
	var tag := slot.substr(2)
	for w in _weeks():
		for m in w[2]:
			if str(m[0]) == tag:
				var won := slot.begins_with("W_")
				var short := str(m[1]).replace(" Final", "").replace("Preliminary", "Prelim")
				return PackedStringArray([("Winner of " if won else "Loser of ") + str(m[1]),
						short + (" winner" if won else " loser")])
	return PackedStringArray(["To be decided"])


## Final `tag`'s result: the last time it was played, so a drawn final shows
## its replay (a replay is a week of its own in Season.finals["weeks"]).
func _result(tag: String) -> Dictionary:
	var out := {}
	for wk in _season.finals.get("weeks", []):
		for r in wk:
			if str(r.get("tag", "")) == tag:
				out = r
	return out


## n with its ordinal suffix, such as "1st" or "12th".
static func _ordinal(n: int) -> String:
	var s := "th"
	if n % 100 < 11 or n % 100 > 13:
		s = {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
	return "%d%s" % [n, s]
