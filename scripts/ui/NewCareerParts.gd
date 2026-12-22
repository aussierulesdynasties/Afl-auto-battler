extends RefCounted
## The new career's own parts (Main.gd): a season hung in tin number plates, the way a suburban
## ground's scoreboard shows its figures, and the option card that says on its face what picking
## it changes.


## A number as a scoreboard hangs it: a painted plate for each figure, side by side on their
## hooks. `lit` plates are painted the other way round, for the season that is yours.
class Tins extends Control:
	## A plate's width for its height, the gap between two, and how tall the figure stands on it.
	const WIDE := 0.66
	const GAP := 2.0
	const STANDS := 0.62
	## What the plates say, and how tall they are.
	var words := ""
	var tall := 40.0
	## True for a light plate with a dark figure.
	var lit := false

	func _init(number := "", height := 40, bright := false) -> void:
		words = number
		tall = float(UiKit.px(height))
		lit = bright
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		custom_minimum_size = Vector2(words.length() * (_across() + GAP) - GAP, tall)

	## A plate's width in whole pixels.
	func _across() -> float:
		return roundf(tall * WIDE)

	func _draw() -> void:
		var w := _across()
		var face := UiKit.TEXT if lit else UiKit.INK
		var ink := UiKit.INK if lit else UiKit.TEXT
		var fs := int(roundf(tall * STANDS / GameLogo.CAP))
		for i in words.length():
			var x := i * (w + GAP)
			draw_rect(Rect2(x, 0.0, w, tall), face)
			# The light falls from above: a bright top edge, a dark foot.
			draw_rect(Rect2(x, 0.0, w, 1.0), Color(1, 1, 1, 0.55 if lit else 0.2))
			draw_rect(Rect2(x, tall - 2.0, w, 2.0), Color(0, 0, 0, 0.3))
			for hook in [0.22, 0.78]:
				draw_circle(Vector2(x + w * hook, tall * 0.09), 1.2, Color(ink, 0.45))
			var across := UiKit.DISPLAY.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(UiKit.DISPLAY, Vector2(x + (w - across) / 2.0, roundf(tall * (1.0 + STANDS) / 2.0) + 1.0),
					words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## One option of a question: its name, and under it what picking it changes, the whole card one
## tap. Outlined; the one picked is filled, with a ticked corner (UiKit.paint_choice).
class Option extends Button:
	## The clear space round its words: at the sides, above and below, and between the two.
	const SIDE := 12.0
	const EDGE := 9.0
	const BETWEEN := 1.0
	## What picking it changes.
	var line: Label

	func _init(title := "", says := "") -> void:
		text = title
		UiKit.style_button(self, UiKit.NAME)
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line = UiKit.lbl(says, UiKit.SECONDARY, UiKit.TEXT)
		line.name = "Says"
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
		resized.connect(fit)
		line.minimum_size_changed.connect(fit)

	## Paints it picked or not, and names its line `named` ("Says" when not picked).
	func paint(on: bool, named: String) -> void:
		UiKit.paint_choice(self, on, true)
		line.name = named if on else "Says"
		fit()

	## Sets the name over its line and the card as tall as the two.
	func fit() -> void:
		var room := size.x - 2.0 * SIDE
		if room < 40.0:
			return
		# The words wrap to the width they are given first; only then is their height known.
		if not is_equal_approx(line.size.x, room):
			line.size = Vector2(room, line.size.y)
		var said := line.get_minimum_size().y
		line.size = Vector2(room, said)
		var head := UiKit.BOLD.get_height(UiKit.px(UiKit.NAME))
		var need := EDGE + head + BETWEEN + said + EDGE
		var face := get_theme_stylebox("normal") as StyleBoxFlat
		face.content_margin_left = SIDE
		face.content_margin_right = SIDE
		face.content_margin_top = EDGE
		face.content_margin_bottom = need - EDGE - head
		custom_minimum_size.y = need
		# Taller than it needs (stretched), the two stay together in its middle.
		line.position = Vector2(SIDE, roundf((maxf(size.y, need) - need) / 2.0 + EDGE + head + BETWEEN))
