class_name SeasonPosterWall
extends RefCounted
## Your season posters in the Club Almanac: a row of them, newest first, and one opened over the page
## as large as the screen takes it, with the season before and the season after a press away.

## How wide a poster stands in the row, on a phone and on a wide screen.
const WIDE := [112.0, 132.0]
## The opened poster's name over its page.
const SHEET := "SeasonPosterSheet"
## The widest the buttons under an opened poster run.
const FOOT := 460.0


## The row, null without a season or in a build with no footballers to stand on them. `seasons` are
## the almanac's pages, newest first.
static func row(host: Control, seasons: Array, wide: bool) -> Control:
	if seasons.is_empty() or not SeasonPoster.can():
		return null
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "SeasonPosters"
	v.add_child(UiKit.section("Your season posters"))
	var line := UiKit.hbox(UiKit.Space.ROOM)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var w: float = WIDE[1 if wide else 0]
	for i in seasons.size():
		line.add_child(_small(host, seasons, i, w))
	var sc := UiKit.strip(line, line.get_combined_minimum_size().y)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(sc)
	return v


## One of the row: the poster over its year; a press opens it.
static func _small(host: Control, seasons: Array, i: int, w: float) -> Control:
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
	b.pressed.connect(func(): open(host, seasons, i))
	return b


## Opens season `i`'s poster over `host`.
static func open(host: Control, seasons: Array, i: int) -> Control:
	close(host)
	var over := UiKit.cover(host, 0.92)
	over.name = SHEET
	over.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close(host))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.apply_insets(margin, 12)
	over.add_child(margin)
	var page := UiKit.vbox(UiKit.Space.PAD)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(page)
	var foot := _foot(host, seasons, i)
	var sides := margin.get_theme_constant("margin_left") + margin.get_theme_constant("margin_right")
	var ends := margin.get_theme_constant("margin_top") + margin.get_theme_constant("margin_bottom")
	var size := SeasonPosterFrame.fit(Vector2(UiKit.view_width(host) - sides,
			UiKit.view_height(host) - ends - UiKit.Space.PAD - foot.get_combined_minimum_size().y))
	var frame := SeasonPosterFrame.new(seasons[i], size.x)
	frame.name = "SeasonPosterLarge"
	SeasonPosterFrame.first = frame
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(frame)
	page.add_child(foot)
	over.set_meta("at", i)
	return over


## The season before, close, and the season after; a place is kept for one there is not.
static func _foot(host: Control, seasons: Array, i: int) -> Control:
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
			b.pressed.connect(func(): open(host, seasons, to))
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
