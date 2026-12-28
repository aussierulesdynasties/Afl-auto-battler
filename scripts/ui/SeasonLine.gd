class_name SeasonLine
extends Control
## The season line (season fitness): your planned legs against the legs your
## high-performance department delivers, week by week, over the whole year.
## Words, not numbers: Fresh above, Heavy below, the months along the bottom,
## the finals shaded, and a marker where the season is now.
## Dotted is the plan; solid is what you get; the dot is where the season is. legend()
## says which is which, with a sample of each.

## The left gutter's width (px).
const GUTTER := 44.0       # the Fresh / Heavy words
## The space above the plot (px).
const TOP := 8.0
## The space below the plot (px).
const BOTTOM := 22.0       # the months
## The lowest condition the plot shows.
const LOW := -0.65
## The highest condition the plot shows.
const HIGH := 1.1

## The conditioning record drawn.
var _rec := {}
## The high performance level used for the actual line.
var _hp := 2
## The week the marker stands on.
var _now := 0


## Sets the record, level and week, 150 px tall, ignoring touches; returns self.
func setup(rec: Dictionary, hp_level: int, now_week: int) -> SeasonLine:
	_rec = rec
	_hp = hp_level
	_now = now_week
	custom_minimum_size = Vector2(0, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()
	return self


## The x position of week w.
func _x(w: float) -> float:
	return GUTTER + (size.x - GUTTER) * w / float(Conditioning.LAST_WEEK)


## The y position of condition c.
func _y(c: float) -> float:
	var plot := size.y - TOP - BOTTOM
	return TOP + plot * (HIGH - c) / (HIGH - LOW)


## Draws the finals shading, the level line, the Fresh and Heavy words, the months, the plan
## dotted, the actual line solid and the now marker.
func _draw() -> void:
	if size.x < 80.0 or _rec.is_empty():
		return
	var fine := UiKit.px(UiKit.FINE)
	# The finals, shaded.
	var fx := _x(Conditioning.FINALS_FIRST - 0.5)
	draw_rect(Rect2(fx, TOP, size.x - fx, size.y - TOP - BOTTOM), Color(UiKit.TEXT, 0.12))
	# Level legs: the line Steady runs along.
	draw_line(Vector2(GUTTER, _y(0.0)), Vector2(size.x, _y(0.0)), UiKit.LINE, 1.0)
	draw_string(UiKit.FONT, Vector2(0, TOP + float(fine)), "Fresh",
			HORIZONTAL_ALIGNMENT_LEFT, -1, fine, UiKit.MUTED)
	draw_string(UiKit.FONT, Vector2(0, size.y - BOTTOM - 2.0), "Heavy",
			HORIZONTAL_ALIGNMENT_LEFT, -1, fine, UiKit.MUTED)
	# The months, each where it starts; one that would run into the last is left out.
	var free_at := 0.0
	for m in Conditioning.MONTH_STARTS:
		var mx := _x(float(m[0]) - 0.5) + 2.0 if int(m[0]) > 0 else GUTTER
		var label := str(m[1]).substr(0, 3)
		var wide := UiKit.FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fine).x
		if mx < free_at:
			continue
		draw_string(UiKit.FONT, Vector2(mx, size.y - 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fine, UiKit.MUTED)
		free_at = mx + wide + 3.0
	# The plan, dotted.
	var planned := PackedVector2Array()
	var actual := PackedVector2Array()
	for w in range(Conditioning.LAST_WEEK + 1):
		planned.append(Vector2(_x(w), _y(Conditioning.planned(_rec, w))))
		actual.append(Vector2(_x(w), _y(Conditioning.actual(_rec, w, _hp))))
	_dotted(planned, UiKit.TEXT)
	draw_polyline(actual, UiKit.label_ink(), 3.0, true)
	# Now: a line with its word on a flag at the top, clear of the season line under it.
	var nx := _x(_now)
	draw_line(Vector2(nx, TOP), Vector2(nx, size.y - BOTTOM), Color(UiKit.TEXT, 0.5), 1.0)
	var word := UiKit.BOLD.get_string_size("Now", HORIZONTAL_ALIGNMENT_LEFT, -1, fine)
	var flag := Rect2(nx, TOP, word.x + 2.0 * UiKit.Space.TIGHT, word.y)
	if flag.end.x > size.x:
		flag.position.x = nx - flag.size.x
	draw_rect(flag, UiKit.TEXT)
	draw_string(UiKit.BOLD, Vector2(flag.position.x + UiKit.Space.TIGHT, flag.position.y + UiKit.BOLD.get_ascent(fine)), "Now",
			HORIZONTAL_ALIGNMENT_LEFT, -1, fine, UiKit.INK)
	draw_circle(actual[clampi(_now, 0, actual.size() - 1)], 5.0, UiKit.TEXT)


## Which line is which: a sample of each beside its words, in a row that wraps.
static func legend() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "SeasonLineLegend"
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.add_theme_constant_override("h_separation", UiKit.Space.COLUMN)
	flow.add_theme_constant_override("v_separation", 0)
	for k in [["plan", "Your plan"], ["legs", "The legs you get"], ["finals", "Finals"]]:
		var one := UiKit.hbox(UiKit.Space.CLOSE)
		one.add_child(Sample.new(str(k[0])))
		one.add_child(UiKit.line(str(k[1]), UiKit.SECONDARY, UiKit.TEXT))
		flow.add_child(one)
	return flow


## A sample of a line of the chart, for its legend: "plan" (dotted), "legs" (solid) or
## "finals" (their shading).
class Sample extends Control:
	## Which one.
	var kind := ""

	func _init(p_kind := "") -> void:
		kind = p_kind
		custom_minimum_size = Vector2(24, 14)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y / 2.0
		match kind:
			"plan":
				draw_dashed_line(Vector2(0, y), Vector2(size.x, y), UiKit.TEXT, 2.0, 5.0)
			"legs":
				draw_line(Vector2(0, y), Vector2(size.x, y), UiKit.label_ink(), 3.0)
			_:
				draw_rect(Rect2(4, 0, size.x - 8, size.y), Color(UiKit.TEXT, 0.16))


## A plan's own shape over a year, small, for the plan's card: level legs as a hairline,
## the finals shaded, and the plan's line over them. Which plan peaks when, at a glance. With the
## room for words it names the level line, the finals and the months.
class Shape extends Control:
	## The plan drawn (Conditioning.PLANS).
	var plan := ""

	func _init(p_plan := "", least := Vector2(96, 30)) -> void:
		plan = p_plan
		name = "PlanShape"
		custom_minimum_size = least
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if size.x < 20.0:
			return
		var rec := {"changes": [[0, plan]]}
		var fine := UiKit.px(UiKit.FINE)
		var says := size.x >= 170.0 and size.y >= 60.0
		var tall := size.y - (fine + 6.0 if says else 0.0)
		var at := func(w: float, c: float) -> Vector2:
			return Vector2(size.x * w / float(Conditioning.LAST_WEEK), 2.0 + (tall - 4.0) * (1.0 - c) / 1.6)
		var fx: float = at.call(Conditioning.FINALS_FIRST - 0.5, 0.0).x
		draw_rect(Rect2(fx, 0, size.x - fx, tall), Color(UiKit.TEXT, 0.12))
		if says:
			_name_parts(fx, at.call(0.0, 0.0).y, tall, fine)
		draw_line(at.call(0.0, 0.0), at.call(float(Conditioning.LAST_WEEK), 0.0), UiKit.OUTLINE, 1.0)
		var line := PackedVector2Array()
		for w in range(Conditioning.LAST_WEEK + 1):
			line.append(at.call(float(w), Conditioning.planned(rec, w)))
		draw_polyline(line, UiKit.label_ink(), 2.5, true)

	## The words on it: the level line at `level`, the finals from `fx` on, and the months
	## under the plot, `tall` high.
	func _name_parts(fx: float, level: float, tall: float, fine: int) -> void:
		draw_string(UiKit.FONT, Vector2(2, level - 4.0), "Usual legs", HORIZONTAL_ALIGNMENT_LEFT, -1, fine, UiKit.MUTED)
		var word := UiKit.FONT.get_string_size("Finals", HORIZONTAL_ALIGNMENT_LEFT, -1, fine).x
		draw_string(UiKit.FONT, Vector2(minf(fx + 3.0, size.x - word), level - 4.0), "Finals", HORIZONTAL_ALIGNMENT_LEFT, -1, fine, UiKit.TEXT)
		var free_at := 0.0
		for m in Conditioning.MONTH_STARTS:
			var x := size.x * maxf(0.0, float(m[0]) - 0.5) / float(Conditioning.LAST_WEEK)
			var label := str(m[1]).substr(0, 3)
			var wide := UiKit.FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fine).x
			if x < free_at or x + wide > size.x:
				continue
			draw_string(UiKit.FONT, Vector2(x, tall + fine + 1.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fine, UiKit.MUTED)
			free_at = x + wide + 8.0


## Draws the points as a dashed line, dashed by distance along it.
func _dotted(points: PackedVector2Array, colour: Color) -> void:
	# Dashes by distance along the whole line, so a short week-to-week step
	# does not draw as solid.
	var run := 0.0
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var length := a.distance_to(b)
		var at := 0.0
		while at < length:
			var piece := minf(2.0, length - at)
			if int(run / 5.0) % 2 == 0:
				draw_line(a.lerp(b, at / length), a.lerp(b, (at + piece) / length), colour, 2.0)
			at += piece
			run += piece
