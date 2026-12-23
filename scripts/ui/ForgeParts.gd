extends RefCounted
## What the Club Forge is built of: the clubrooms' timber wall with the guernsey on its hook (Bay,
## Locker), the paints (Swatch) and the cards you pick from. The screen (ClubForgeScene) keeps the
## flow and the facts; this file draws and measures, and knows no rule.


## The clubrooms' woodwork, drawn on any control.
class Timber:
	## How wide the wall's boards are.
	const BOARD := 32.0

	## The posts', rails' and bench's wood.
	static func wood() -> Color:
		return UiKit.SURFACE.lerp(Color("6b5a40"), 0.35)

	## A wall of upright boards over `r`, one in the middle, in shade at its top.
	static func wall(on: CanvasItem, r: Rect2) -> void:
		on.draw_rect(r, UiKit.BG.lerp(UiKit.PANEL, 0.75).lerp(Color("3a3226"), 0.22))
		var mid := r.position.x + r.size.x / 2.0
		var each := ceili(r.size.x / 2.0 / BOARD)
		for i in range(-each - 1, each + 1):
			var x := roundf(mid + (i + 0.5) * BOARD)
			var left := maxf(x, r.position.x)
			var right := minf(x + BOARD, r.end.x)
			if right <= left:
				continue
			if posmod(i, 2) == 0:
				on.draw_rect(Rect2(left, r.position.y, right - left, r.size.y), Color(1, 1, 1, 0.02))
			if x > r.position.x:
				on.draw_rect(Rect2(x, r.position.y, 1.2, r.size.y), Color(0, 0, 0, 0.28))
				on.draw_rect(Rect2(x + 1.2, r.position.y, 0.8, r.size.y), Color(1, 1, 1, 0.035))
		fall(on, Rect2(r.position, Vector2(r.size.x, minf(60.0, r.size.y))), 0.35)

	## The shade under something that stands off the wall: `dark` along the top of `r`, gone at its foot.
	static func fall(on: CanvasItem, r: Rect2, dark: float) -> void:
		var none := Color(0, 0, 0, 0)
		var top := Color(0, 0, 0, dark)
		on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([top, top, none, none]))

	## A soft round patch of light (or, in black, of shade) in the middle of `at`, `reach` from there
	## to its rim.
	static func patch(on: CanvasItem, at: Vector2, reach: Vector2, ink: Color) -> void:
		on.draw_texture_rect(GameLogo.light(), Rect2(at - reach, reach * 2.0), false, ink)

	## A rail over `r`, lit along its top, with its shade on the wall under it.
	static func rail(on: CanvasItem, r: Rect2) -> void:
		fall(on, Rect2(r.position.x, r.end.y, r.size.x, 24.0), 0.4)
		on.draw_rect(r, wood().lightened(0.05))
		on.draw_rect(Rect2(r.position, Vector2(r.size.x, 1.5)), Color(1, 1, 1, 0.14))
		on.draw_rect(Rect2(r.position.x, r.end.y - 2.0, r.size.x, 2.0), Color(0, 0, 0, 0.35))

	## A post over `r`, lit down its left side.
	static func post(on: CanvasItem, r: Rect2) -> void:
		on.draw_rect(r, wood())
		on.draw_rect(Rect2(r.position, Vector2(2.0, r.size.y)), Color(1, 1, 1, 0.1))
		on.draw_rect(Rect2(r.end.x - 3.0, r.position.y, 3.0, r.size.y), Color(0, 0, 0, 0.28))

	## The peg a guernsey hangs from, in the middle of `x`, from the rail at `from` down to its collar.
	static func peg(on: CanvasItem, x: float, from: float, to: float) -> void:
		on.draw_rect(Rect2(x - 3.0, from, 6.0, to - from), Color("8f8a7c"))
		on.draw_circle(Vector2(x, to), 3.0, Color("8f8a7c"))
		on.draw_rect(Rect2(x - 3.0, from, 1.5, to - from), Color(1, 1, 1, 0.18))

	## An open tin of `paint` with the brush in it, standing on `at`.
	static func tin(on: CanvasItem, at: Vector2, paint: Color) -> void:
		var r := Rect2(at.x - 13.0, at.y - 25.0, 26.0, 25.0)
		on.draw_rect(Rect2(r.position + Vector2(4.0, 22.0), Vector2(26.0, 3.0)), Color(0, 0, 0, 0.35))
		on.draw_rect(r, Color("b9bcc0"))
		on.draw_rect(Rect2(r.position.x, r.position.y + 7.0, r.size.x, 12.0), paint)
		on.draw_rect(Rect2(r.end.x - 6.0, r.position.y, 6.0, r.size.y), Color(0, 0, 0, 0.16))
		on.draw_set_transform(Vector2(at.x, r.position.y), 0.0, Vector2(1.0, 0.3))
		on.draw_circle(Vector2.ZERO, 13.0, Color("d3d6d9"))
		on.draw_circle(Vector2.ZERO, 11.0, paint)
		on.draw_set_transform(Vector2.ZERO)
		on.draw_line(Vector2(at.x + 2.0, r.position.y + 1.0), Vector2(at.x + 12.0, r.position.y - 21.0), Color("a9763f"), 4.5, true)


## The wall a player or a club stands against while it is made: the name painted on a board, under
## it the guernsey on its peg (or the player himself) between two posts, and along the foot the line
## that says the rest. `big` is a PC's, down the window's whole left side. `slim` keeps the name and
## the line and nothing else, for a page the look plays no part in.
class Bay extends Control:
	## The posts' width, and the depth of the beam under the board and of the bench.
	const POST := 12.0
	const BEAM := 8.0
	const BENCH := 10.0
	## The least a phone's wall shows of him where his look is picked: too low a wall for that is his alone.
	## The name comes down first, then the line at his feet; both hang on every other page.
	const HIS := 160.0

	## The guernsey (GuernseyCrest) or the player (PlayerPreview) in it.
	var hero: Control
	## The name on the board.
	var title := Label.new()
	## The line along the foot.
	var line := UiKit.lbl("", UiKit.SECONDARY)
	## The colour in the tin on the bench; no tin while it is clear.
	var brush := Color.TRANSPARENT:
		set(v):
			brush = v
			queue_redraw()
	## See the class.
	var big := false
	var slim := false:
		set(v):
			slim = v
			lay()
	## The board's paint, its letters' and its border's.
	var _wood := GameLogo.wood()
	var _ink := GameLogo.CREAM
	var _edge := Color(GameLogo.CREAM, 0.85)
	## True while the board is down (HIS).
	var _bare := false
	## Where the board hangs, the beam's top and the bench's.
	var _board := Rect2()
	var _beam := 0.0
	var _bench := 0.0

	## Hangs `what` in it, and names the two lines for the screen's own use.
	func setup(what: Control, title_name: String, line_name: String, wide: bool) -> Bay:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		big = wide
		hang(what)
		title.name = title_name
		title.add_theme_font_override("font", UiKit.DISPLAY)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(title)
		line.name = line_name
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
		resized.connect(lay)
		line.minimum_size_changed.connect(lay)
		paint(_wood, _edge)
		return self

	## Takes down what hangs in it and puts `what` there.
	func hang(what: Control) -> void:
		if hero != null:
			UiKit.drop(hero)
		hero = what
		add_child(hero)
		lay()

	## Puts `words` on the board and `facts` along the foot.
	func say(words: String, facts: String) -> void:
		if title.text == words and line.text == facts:
			return
		title.text = words
		line.text = facts
		lay()

	## Paints the board in `main` with its border in `trim`, a club's own; the letters are cream, or
	## dark where cream would not read on it.
	func paint(main: Color, trim: Color) -> void:
		_wood = main
		_ink = GameLogo.CREAM
		if UiKit.contrast(_ink, main) < 4.5 and UiKit.contrast(UiKit.INK, main) > UiKit.contrast(_ink, main):
			_ink = UiKit.INK
		_edge = trim if UiKit.contrast(trim, main) >= 2.0 else Color(_ink, 0.85)
		title.add_theme_color_override("font_color", _ink)
		title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7 if _ink == GameLogo.CREAM else 0.0))
		queue_redraw()

	## How tall it is with only its name and its line.
	func slim_height() -> float:
		return ceilf(_board.end.y + UiKit.Space.CLOSE + line.get_minimum_size().y + UiKit.GAP + BEAM)

	## How far the posts stand in from the sides.
	func _in() -> float:
		return clampf(size.x * 0.115, 24.0, 60.0)

	## Puts everything where it goes for the size and the words it has now.
	func lay() -> void:
		if hero == null or size.x < 40.0:
			return
		var long := minf(340.0 if big else 300.0, size.x - (120.0 if big else 2.0 * UiKit.Space.COLUMN))
		var tall := roundf((60.0 if big else 44.0) * minf(UiKit.text_scale, 1.2))
		_board = Rect2(roundf((size.x - long) / 2.0), 22.0 if big else 10.0, long, tall)
		_letter()
		var room := size.x - 2.0 * UiKit.Space.COLUMN
		if not is_equal_approx(line.size.x, room):
			line.size = Vector2(room, line.size.y)
		var said := line.get_minimum_size().y
		line.size = Vector2(room, said)
		hero.visible = not slim
		var floor_h := maxf(said + (UiKit.Space.GUTTER if big else UiKit.Space.LOOSE), 56.0 if big else 0.0)
		var his := size.y - floor_h - BENCH
		_bare = not slim and not big and hero.get("close") == true and his - _board.end.y - UiKit.GAP - BEAM < HIS
		title.visible = not _bare
		line.visible = not _bare or his >= HIS
		if slim:
			line.position = Vector2(UiKit.Space.COLUMN, _board.end.y + UiKit.Space.CLOSE)
			queue_redraw()
			return
		line.position = Vector2(UiKit.Space.COLUMN, roundf(size.y - floor_h + (floor_h - said) / 2.0))
		if not line.visible:
			floor_h = 0.0
		_beam = -BEAM if _bare else _board.end.y + UiKit.GAP
		_bench = size.y - floor_h - BENCH
		var top := _beam + BEAM
		if hero is GuernseyCrest:
			# As big as the wall between the posts takes: a guernsey is 0.64 of its square wide and 0.91
			# of it tall, from 0.045 down. What is left over goes above it and below.
			var tall_room := _bench - top - UiKit.GAP - UiKit.Space.CLOSE
			var s := maxf(40.0, floorf(minf(tall_room / 0.91, (size.x - 2.0 * (_in() + POST) - UiKit.Space.WIDE) / 0.64)))
			var collar := top + UiKit.GAP + maxf(0.0, tall_room - s * 0.91) * 0.4
			_put(Rect2(roundf((size.x - s) / 2.0), roundf(collar - 0.045 * s), s, s))
		else:
			# His preview's own floor is a touch above its lower edge: his boots stand on the bench. Close
			# up, the bench cuts him off at the chest.
			var close: bool = hero.get("close")
			_put(Rect2(0.0, top, size.x, _bench + (0.0 if close else BENCH) - top))
		queue_redraw()

	## Gives the hero its place.
	func _put(r: Rect2) -> void:
		hero.custom_minimum_size = Vector2.ZERO
		hero.position = r.position
		hero.size = r.size
		if hero is GuernseyCrest:
			hero.queue_redraw()

	## The name as big as the board takes it.
	func _letter() -> void:
		var most := int(_board.size.y * 0.6)
		var wide := GameLogo.wide(title.text, 100) / 100.0
		var fs := clampi(int((_board.size.x - 40.0) / maxf(0.1, wide)), 12, most)
		if title.get_theme_font_size("font_size") != fs or not title.has_theme_font_size_override("font_size"):
			UiKit.set_font_size(title, fs, "font_size", true)
			title.add_theme_constant_override("shadow_offset_x", maxi(1, roundi(fs * 0.04)))
			title.add_theme_constant_override("shadow_offset_y", maxi(1, roundi(fs * 0.07)))
		title.position = _board.position
		title.size = _board.size

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, size)
		Timber.wall(self, all)
		var mid := size.x / 2.0
		if slim:
			Timber.patch(self, _board.get_center(), Vector2(size.x * 0.5, _board.size.y * 1.6), Color(1, 1, 1, 0.5))
			_hang_board()
			Timber.rail(self, Rect2(0.0, size.y - BEAM, size.x, BEAM))
			return
		var top := _beam + BEAM
		Timber.patch(self, Vector2(mid, (top + _bench) / 2.0), Vector2(size.x * 0.6, (_bench - top) * 0.72), Color(1, 1, 1, 0.55))
		for x in [_in(), size.x - _in() - POST]:
			Timber.post(self, Rect2(x, 0.0, POST, _bench))
		Timber.rail(self, Rect2(_in() - 4.0, _beam, size.x - 2.0 * _in() + 8.0, BEAM))
		_hang_board()
		if hero is GuernseyCrest:
			var s := hero.size.x
			Timber.patch(self, hero.position + Vector2(s, s) / 2.0 + Vector2(6.0, 10.0), Vector2(0.42, 0.56) * s, Color(0, 0, 0, 0.9))
			Timber.peg(self, mid, top, hero.position.y + 0.06 * s)
		draw_rect(Rect2(0.0, _bench + BENCH, size.x, size.y - _bench - BENCH), UiKit.BG.darkened(0.35))
		draw_rect(Rect2(0.0, _bench, size.x, BENCH), Timber.wood().lightened(0.1))
		draw_rect(Rect2(0.0, _bench, size.x, 2.0), Color(1, 1, 1, 0.16))
		Timber.fall(self, Rect2(0.0, _bench + BENCH, size.x, 14.0), 0.45)
		if brush.a > 0.0:
			Timber.tin(self, Vector2(size.x - _in() - POST - 22.0, _bench + 3.0), brush)

	## The name's board: its planks in its own paint, and the painted border.
	func _hang_board() -> void:
		if _bare:
			return
		var face := GameLogo.timber(self, _board, _wood, 2)
		GameLogo.border(self, face.grow(-4.0), _edge)


## One of the two lockers on the Forge's front page: the guernsey on its peg at the left, and beside
## it what is in it, the buttons level along the foot.
class Locker extends PanelContainer:
	## What it says, and its buttons.
	var words := UiKit.vbox(UiKit.GAP)
	var buttons := UiKit.hbox(UiKit.GAP)

	## The guernsey `crest` on a wall `wide` across, `clear` from the window's edge.
	func _init(crest: GuernseyCrest, wide: float, clear: float) -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Two lockers in a row are the same width, whatever is in them.
		custom_minimum_size.x = 1.0
		add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, 0, UiKit.RADIUS, Color.TRANSPARENT))
		var row := UiKit.hbox(0)
		add_child(row)
		row.add_child(Peg.new(crest, wide, clear))
		var pad := MarginContainer.new()
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for side in ["left", "right", "top", "bottom"]:
			pad.add_theme_constant_override("margin_" + side, UiKit.Space.PAD)
		row.add_child(pad)
		var v := UiKit.vbox(UiKit.Space.PAD)
		words.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(words)
		v.add_child(buttons)
		pad.add_child(v)


## A locker's wall: a rail across it and the guernsey on a peg under it.
class Peg extends Control:
	## The post at its right edge, and the rail's depth.
	const POST := 6.0
	const RAIL := 8.0
	## The guernsey, and how far the wall stands from the window's edge.
	var crest: GuernseyCrest
	var _clear := 0.0

	## The guernsey `what` on a wall `wide` across, `clear` from the window's edge.
	func _init(what: GuernseyCrest, wide: float, clear: float) -> void:
		_clear = clear
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size.x = wide
		crest = what
		add_child(crest)
		resized.connect(_lay)

	## The guernsey as big as the wall takes, a little above its middle. Its square is wider than the wall,
	## but never than the window.
	func _lay() -> void:
		var s := floorf(minf(minf((size.x - POST) * 0.88 / 0.64, size.x - POST + 2.0 * _clear), size.y * 0.72 / 0.91))
		crest.custom_minimum_size = Vector2.ZERO
		crest.size = Vector2(s, s)
		crest.position = Vector2(roundf((size.x - POST - s) / 2.0), roundf((size.y - RAIL - 12.0 - 0.91 * s) * 0.45 + RAIL + 12.0 - 0.045 * s))
		crest.queue_redraw()
		queue_redraw()

	func _draw() -> void:
		Timber.wall(self, Rect2(Vector2.ZERO, size))
		var s := crest.size.x
		var mid := crest.position + crest.size / 2.0
		Timber.patch(self, mid, Vector2(size.x * 0.75, s * 0.75), Color(1, 1, 1, 0.6))
		var rail := crest.position.y + 0.045 * s - 12.0 - RAIL
		Timber.rail(self, Rect2(0.0, rail, size.x, RAIL))
		Timber.patch(self, mid + Vector2(4.0, 7.0), Vector2(0.42, 0.55) * s, Color(0, 0, 0, 0.9))
		Timber.peg(self, mid.x, rail + RAIL, crest.position.y + 0.06 * s)
		Timber.post(self, Rect2(size.x - POST, 0.0, POST, size.y))


## A phone's bar over the bay: the Back arrow and the pages' tabs on the same timber.
class Rail extends MarginContainer:
	## Drawn again at each new width.
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	## The wall in the shade, over the lamp.
	func _draw() -> void:
		Timber.wall(self, Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))


## A colour to pick: a chip of paint. The one picked has a ring round it, clear of the paint, and a
## tick.
class Swatch extends Button:
	## The paint.
	var paint := Color.WHITE
	## True when it is the one picked.
	var on := false:
		set(v):
			on = v
			queue_redraw()

	## A chip of `ink`.
	func _init(ink: Color) -> void:
		paint = ink
		custom_minimum_size = Vector2(44, 44)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", UiKit.focus_ring())
		UiKit.feel(self, "tick")

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, size)
		if on:
			var ring := UiKit.style(Color.TRANSPARENT, 0, UiKit.RADIUS, UiKit.TEXT)
			ring.set_border_width_all(3)
			draw_style_box(ring, all)
			all = all.grow(-5.0)
		var chip := UiKit.style(paint, 0, 4, Color(UiKit.TEXT, 0.22))
		chip.set_border_width_all(1)
		draw_style_box(chip, all)
		if on:
			var mid := all.get_center()
			var ink := Color("14161a") if UiKit.contrast(Color("14161a"), paint) > UiKit.contrast(Color.WHITE, paint) else Color.WHITE
			draw_polyline(PackedVector2Array([mid + Vector2(-7, 0), mid + Vector2(-2, 5), mid + Vector2(7, -6)]), ink, 3.0, true)


## A guernsey on a card, as tall as it is told to stand. Its square's clear sides are left out, so a
## card is no wider than the guernsey on it.
class Hung extends Control:
	## The guernsey.
	var crest: GuernseyCrest

	## `what`, `tall` from its collar to its hem.
	func _init(what: GuernseyCrest, tall: float) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		crest = what
		crest.custom_minimum_size = Vector2.ZERO
		add_child(crest)
		resized.connect(_lay)
		stand(tall)

	## Makes it `tall`.
	func stand(tall: float) -> void:
		var s := tall / 0.91
		crest.size = Vector2(s, s)
		custom_minimum_size = Vector2(ceilf(0.66 * s), ceilf(tall))
		_lay()

	func _lay() -> void:
		var s := crest.size.x
		crest.position = Vector2((size.x - s) / 2.0, (size.y - 0.91 * s) / 2.0 - 0.045 * s)
		crest.queue_redraw()


## A card you pick from, outlined like every other choice (UiKit.paint_choice), as tall as what is
## in it.
class Card extends UiParts.RowButton:
	## Paints it picked or not; one that can't be picked now takes no tap and steps back.
	func paint(on: bool, can := true) -> void:
		UiKit.paint_choice(self, on, true)
		add_theme_stylebox_override("disabled", get_theme_stylebox("normal"))
		disabled = not can
		row.get_parent_control().modulate.a = 1.0 if can else 0.5

	## Lets a tap on anything in it reach the card itself. What goes `below` its row follows on from it,
	## `apart` px down, however much taller the card beside it makes this one.
	func hold(c: Control, below := false, apart := UiKit.Space.THIN) -> void:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for n in c.find_children("*", "Control", true, false):
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not below:
			row.add_child(c)
			return
		row.size_flags_vertical = Control.SIZE_FILL
		_lines.alignment = BoxContainer.ALIGNMENT_BEGIN
		_lines.add_theme_constant_override("separation", apart)
		under(c)


## A part of the guernsey and the colour it wears now: a bar of the paint, what the part is, and the
## colour's name.
class Part extends Card:
	## The bar of paint, what the part is, and the colour's name.
	var _bar := Panel.new()
	var _what := UiKit.lbl("", UiKit.SECONDARY)
	var _worn := UiKit.lbl("", UiKit.SECONDARY, UiKit.TEXT, true)

	## The part called `words`.
	func _init(words: String) -> void:
		super()
		least = 54.0
		row.add_theme_constant_override("separation", UiKit.GAP)
		inset(UiKit.Space.CLOSE, UiKit.Space.TIGHT, UiKit.Space.CLOSE)
		_bar.custom_minimum_size = Vector2(14, 0)
		hold(_bar)
		var v := UiKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_what.text = words
		v.add_child(_what)
		v.add_child(_worn)
		hold(v)
		paint(false)

	## Sets its words at `fs`.
	func letter(fs: int) -> void:
		for l in [_what, _worn]:
			UiKit.set_font_size(l, fs)

	## Dresses it in the colour called `colour`.
	func wear(colour: String, ink: Color) -> void:
		_worn.text = colour
		var chip := UiKit.style(ink, 0, 3, Color(UiKit.TEXT, 0.35))
		chip.set_border_width_all(1)
		_bar.add_theme_stylebox_override("panel", chip)


## A place to come from, with a guernsey in the colours its football wears; its name at `fs`.
static func place(words: String, hung: Hung, fs: int) -> Card:
	var b := Card.new()
	b.row.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	b.inset(UiKit.Space.CLOSE, UiKit.Space.TIGHT, UiKit.Space.THIN)
	b.hold(hung)
	var l := UiKit.lbl(words, fs)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.hold(l)
	return b


## A guernsey design: the guernsey in the club's colours, its name at `fs` under it.
static func design(words: String, hung: Hung, fs: int) -> Card:
	var b := Card.new()
	b.inset(UiKit.Space.TIGHT, UiKit.Space.TIGHT, UiKit.Space.TIGHT)
	hung.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.hold(hung)
	var l := UiKit.lbl(words, fs)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.hold(l, true, UiKit.Space.NEAT)
	return b


## A fact a line: what it is, then in bold what it says, every one of them starting at the same place.
## Each of `rows` is [the answer's node name, what it is, the answer], the answer a list of lines where
## there is more than one of the thing. `room` is how wide it all stands: a list with a line wider than
## its share of that goes under what it is, with the whole width. `big` sets it a size larger.
static func facts(rows: Array, room: float, big: bool) -> VBoxContainer:
	var fs := UiKit.BODY if big else UiKit.SECONDARY
	var says := UiKit.NAME if big else UiKit.BODY
	var across := 0.0
	for r in rows:
		across = maxf(across, UiKit.FONT.get_string_size(str(r[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x)
	across = ceilf(across) + 1.0
	var v := UiKit.vbox(UiKit.Space.ROOM if big else UiKit.Space.TIGHT)
	for r in rows:
		var lines: Array = r[2] if r[2] is Array else [r[2]]
		var broad := 0.0
		for words in lines:
			broad = maxf(broad, UiKit.BOLD.get_string_size(str(words), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(says)).x)
		var under: bool = r[2] is Array and broad > room - across - UiKit.Space.ROOM
		var what := UiKit.line(str(r[1]), fs, UiKit.MUTED)
		what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		what.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		what.custom_minimum_size = Vector2(across, ceilf(UiKit.BOLD.get_height(UiKit.px(says))))
		var said := UiKit.lbl("\n".join(PackedStringArray(lines)), says, UiKit.TEXT, true)
		said.name = str(r[0])
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row: BoxContainer = UiKit.vbox(0) if under else UiKit.hbox(UiKit.Space.ROOM)
		row.add_child(what)
		row.add_child(said)
		v.add_child(row)
	return v


## Lays `c` and all that is in it out at the width it has, at once, as the engine does over the next
## frames: how tall it needs to be can be read straight after.
static func lay_out(c: Control) -> void:
	# Twice: a line's height is only known once its width is.
	for i in 2:
		_sort(c)


## One pass of it, from `c` down.
static func _sort(c: Control) -> void:
	if not c.visible:
		return
	if c is Container:
		c.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for child in c.get_children():
		if child is Control:
			_sort(child)
	if c is Button and (c as Button).autowrap_mode != TextServer.AUTOWRAP_OFF:
		c.custom_minimum_size.y = maxf(c.custom_minimum_size.y, _words_h(c))
	if c is Label:
		c.update_minimum_size()
	if c is UiParts.RowButton:
		# Setting it measures the row again.
		(c as UiParts.RowButton).least = (c as UiParts.RowButton).least


## How tall a key stands for its words at the width it has: it only knows itself once it is drawn.
static func _words_h(b: Button) -> float:
	var box := b.get_theme_stylebox("normal").get_minimum_size()
	return ceilf(b.get_theme_font("font").get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - box.x,
			b.get_theme_font_size("font_size")).y + box.y)


## A yes to one side of a trait: the word on an outlined key, filled in the side's own ink and
## ticked when picked. One that can't be picked now takes no tap.
static func paint_side(b: Button, on: bool, ink: Color, can: bool) -> void:
	UiKit.paint_choice(b, on)
	var face := b.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	if on:
		face.bg_color = UiKit.BG.lerp(ink, 0.32)
		face.border_color = ink
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, face)
	b.disabled = not can
	b.add_theme_color_override("font_disabled_color", Color(UiKit.MUTED, 0.45))
