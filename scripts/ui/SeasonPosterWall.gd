class_name SeasonPosterWall
extends RefCounted
## Your seasons in the Club Almanac as their posters, newest first, filling the page's width, and one
## opened over the page: the poster large, what else the season's page holds under it (beside it on a wide
## screen), and the seasons before and after a press away.

## The least a poster is wide on the wall, and the most across.
const LEAST := 100.0
const WIDER := 132.0
## The opened poster's name over its page.
const SHEET := "SeasonPosterSheet"
## The widest the buttons under an opened poster run, and the column beside one on a wide screen.
const FOOT := 460.0
const ASIDE := 420.0
## From this width an opened poster has its season beside it.
const WIDE := 900.0
## The most of a phone's page an opened poster takes: the season under it must be seen to be there.
const TALLEST := 0.76


## The posters under their heading in `room` px. `seasons` are the almanac's pages, newest first;
## `about` gives what stands with one opened: (page, width) -> Control.
static func build(host: Control, seasons: Array, room: float, about: Callable) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "SeasonPosters"
	v.add_child(UiKit.section("The history"))
	var gap := float(UiKit.Space.ROOM)
	var across := maxi(2, int((room + gap) / ((LEAST if room < WIDE * 0.6 else WIDER) + gap)))
	var w := floorf((room - gap * (across - 1)) / across)
	var wall := GridContainer.new()
	wall.columns = across
	wall.add_theme_constant_override("h_separation", int(gap))
	wall.add_theme_constant_override("v_separation", UiKit.Space.PAD)
	for i in seasons.size():
		wall.add_child(_small(host, seasons, i, w, about))
	v.add_child(wall)
	return v


## One on the wall: the poster over its year; a press opens it.
static func _small(host: Control, seasons: Array, i: int, w: float, about: Callable) -> Control:
	var e: Dictionary = seasons[i]
	var year := int(e.get("year", 0))
	var b := Button.new()
	b.name = "SeasonPoster_%d" % year
	b.flat = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "%d: %s" % [year, " ".join(SeasonPoster.lines(e))]
	UiKit.feel(b, "soft")
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(SeasonPosterFrame.new(e, w, int(w * 2.0)))
	var when := UiKit.figure(str(year), UiKit.BODY)
	when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	when.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(when)
	b.add_child(v)
	b.custom_minimum_size = v.get_combined_minimum_size()
	b.pressed.connect(func(): open(host, seasons, i, about))
	return b


## Opens season `i`'s poster over `host`.
static func open(host: Control, seasons: Array, i: int, about: Callable) -> Control:
	close(host)
	var over := UiKit.cover(host, 1.0)
	over.name = SHEET
	over.color = UiKit.BG
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.apply_insets(margin, 12)
	over.add_child(margin)
	var page := UiKit.vbox(UiKit.Space.PAD)
	margin.add_child(page)
	var foot := _foot(host, seasons, i, about)
	var room := Vector2(UiKit.view_width(host) - margin.get_theme_constant("margin_left") - margin.get_theme_constant("margin_right"),
			UiKit.view_height(host) - margin.get_theme_constant("margin_top") - margin.get_theme_constant("margin_bottom")
			- UiKit.Space.PAD - foot.get_combined_minimum_size().y)
	var wide := room.x >= WIDE
	# The scroll bar's own lane, clear of the poster and the words.
	var lane := 20.0
	var size := SeasonPosterFrame.fit(Vector2(room.x - ASIDE - UiKit.Space.SPREAD, room.y) if wide else Vector2(room.x - lane, room.y * TALLEST))
	var frame := SeasonPosterFrame.new(seasons[i], floorf(size.x))
	frame.name = "SeasonPosterLarge"
	SeasonPosterFrame.first = frame
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var words: Control = about.call(seasons[i], (ASIDE if wide else room.x) - lane)
	if wide:
		var row := UiKit.hbox(UiKit.Space.SPREAD)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(frame)
		var sc := UiKit.scroll(words)
		sc.custom_minimum_size.x = ASIDE
		sc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row.add_child(sc)
		page.add_child(row)
	else:
		var v := UiKit.vbox(UiKit.Space.LOOSE)
		frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(frame)
		v.add_child(words)
		page.add_child(UiKit.scroll(v))
	page.add_child(foot)
	over.set_meta("at", i)
	return over


## The season before, close, and the season after; a place is kept for one there is not.
static func _foot(host: Control, seasons: Array, i: int, about: Callable) -> Control:
	var row := UiKit.hbox(UiKit.GAP)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.custom_minimum_size.x = minf(FOOT, UiKit.view_width(host) - 24.0)
	for way in [[i + 1, "PosterBefore", "\u2039 %d"], [-1, "PosterClose", "Close"], [i - 1, "PosterAfter", "%d \u203a"]]:
		var to := int(way[0])
		var b: Button
		if str(way[1]) == "PosterClose":
			b = UiKit.btn(str(way[2]), UiKit.NAME, true)
			b.pressed.connect(func(): close(host))
		elif to >= 0 and to < seasons.size():
			b = UiKit.btn(str(way[2]) % int((seasons[to] as Dictionary).get("year", 0)), UiKit.NAME)
			b.pressed.connect(func(): open(host, seasons, to, about))
		else:
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(gap)
			continue
		b.name = str(way[1])
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	return row


## The opened poster's season in `seasons`, -1 with none open.
static func at(host: Control) -> int:
	var over := host.get_node_or_null(SHEET)
	return int(over.get_meta("at")) if over != null else -1


## Closes an open poster. True when there was one.
static func close(host: Control) -> bool:
	var over := host.get_node_or_null(SHEET)
	if over == null:
		return false
	over.name = SHEET + "Gone"
	(over as Control).visible = false
	over.queue_free()
	return true
