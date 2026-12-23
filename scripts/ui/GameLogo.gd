class_name GameLogo
extends RefCounted
## The game's name as the ground's painted sign: two lines of signwriting on a timber
## board with a painted border, lit by lamps along its top edge. This is the one place
## the name is drawn: the title screen (Main) and the load screens (LoadFlair) both hang
## the board from here, so new lettering (TODO row V9) changes this file and no other. A page
## that opens a career hangs the same board with its own words on it (`sign`).

## The name, a line each.
const LINES := ["Aussie Rules", "Dynasties"]
## The first line's paint, and the border's.
const CREAM := Color("f2dfb3")
## The second line's paint.
const RED := Color("ea5a41")
## The light the lamps throw.
const LAMPLIGHT := Color("ffdf9e")
## A capital's height in the painted face, as a share of the type's size.
const CAP := 0.68
## How far a tail hangs under the line, the same way.
const TAIL := 0.2
## The clear strip between the two lines, the same way.
const LEAD := 0.13
## The room over the board its lamps take.
const LAMP_ROOM := 14.0
## The clear wood either side of the letters, border included.
const SIDE := 24.0
## The clear wood over and under them.
const UP := 18.0

## The lamps' pool of light, made once.
static var _pool_tex: GradientTexture2D


## The board with the name on it, as big as it goes in `w` by `h` (its lamps
## included), with `lamps` lights over it.
static func board(w: float, h: float, lamps := 3) -> Board:
	return Board.new().fit(w, h, lamps)


## The same board with one line of other words on it, in the name's cream.
static func sign(words: String, w: float, h: float, lamps := 3) -> Board:
	var b := Board.new()
	b.lines = [words]
	return b.fit(w, h, lamps)


## The size a board `w` wide comes to, its lamps included.
static func size_at(w: float) -> Vector2:
	return measure(w, INF)["size"]


## The biggest board that goes in `w` by `h` with `lines` on it: its `size` and each line's type
## size (`type`). Every line is painted to one width, so the shorter word is the bigger, as a
## signwriter fills his board.
static func measure(w: float, h: float, lines: Array = LINES) -> Dictionary:
	var first := wide(str(lines[0]), 100) / 100.0
	var shares := lines.map(func(l): return first / (wide(str(l), 100) / 100.0))
	var tall := (lines.size() - 1) * LEAD + TAIL * float(shares[-1])
	for share in shares:
		tall += CAP * float(share)
	var z := minf((w - 2.0 * SIDE) / first, (h - LAMP_ROOM - 2.0 * UP) / tall)
	return {"type": shares.map(func(share): return maxi(12, floori(z * float(share)))),
			"size": Vector2(ceilf(z * first + 2.0 * SIDE), ceilf(LAMP_ROOM + z * tall + 2.0 * UP))}


## How wide `words` are in the painted face at size `fs`.
static func wide(words: String, fs: int) -> float:
	return UiKit.DISPLAY.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


## A soft round light: `LAMPLIGHT` in the middle, nothing at the rim.
static func light() -> GradientTexture2D:
	if _pool_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(LAMPLIGHT, 0.42), Color(LAMPLIGHT, 0.2), Color(LAMPLIGHT, 0.0)])
		_pool_tex = GradientTexture2D.new()
		_pool_tex.gradient = g
		_pool_tex.fill = GradientTexture2D.FILL_RADIAL
		_pool_tex.fill_from = Vector2(0.5, 0.5)
		_pool_tex.fill_to = Vector2(1.0, 0.5)
		_pool_tex.width = 256
		_pool_tex.height = 256
	return _pool_tex


## The board's own wood, before any paint.
static func wood() -> Color:
	return UiKit.BG.darkened(0.05).lerp(Color("2b2a26"), 0.34)


## A timber board over `all`, its planks in `paint`, with its shade on what it hangs from: `least`
## planks or more. Returns its face, inside the dark edge.
static func timber(on: CanvasItem, all: Rect2, paint: Color, least := 3) -> Rect2:
	_box(on, Rect2(all.position + Vector2(3, 5), all.size), Color(0, 0, 0, 0.4))
	_box(on, all, paint.darkened(0.4))
	var face := all.grow(-3.0)
	_box(on, face, paint)
	# The planks: a dark joint between each and the next a breath lighter.
	var planks := maxi(least, int(face.size.y / 24.0))
	var deep := face.size.y / planks
	for i in planks:
		var y := face.position.y + deep * i
		if i % 2 == 1:
			on.draw_rect(Rect2(face.position.x, y, face.size.x, deep), Color(1, 1, 1, 0.022))
		if i > 0:
			on.draw_rect(Rect2(face.position.x, roundf(y), face.size.x, 1.0), Color(0, 0, 0, 0.35))
	return face


## A box with a board's own small corners.
static func _box(on: CanvasItem, r: Rect2, ink: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = ink
	sb.set_corner_radius_all(3)
	on.draw_style_box(sb, r)


## A board's painted border: one line round it, its corners cut.
static func border(on: CanvasItem, r: Rect2, ink: Color) -> void:
	var c := 5.0
	on.draw_polyline(PackedVector2Array([Vector2(r.position.x + c, r.position.y), Vector2(r.end.x - c, r.position.y),
			Vector2(r.end.x, r.position.y + c), Vector2(r.end.x, r.end.y - c), Vector2(r.end.x - c, r.end.y),
			Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.end.y - c),
			Vector2(r.position.x, r.position.y + c), Vector2(r.position.x + c, r.position.y)]), ink, 1.5, true)


## The painted board. Drawn once; never takes a tap.
class Board extends Control:
	## What is painted on it, a line each: the first in cream, the next in red.
	var lines: Array = LINES
	## How many lamps stand over it.
	var _lamps := 3
	## The type size of each line.
	var _sizes: Array = [48, 60]

	## Sizes the board and its letters for `w` by `h`, and repaints it.
	func fit(w: float, h: float, lamps: int) -> Board:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lamps = lamps
		var got := GameLogo.measure(w, h, lines)
		_sizes = got["type"]
		custom_minimum_size = got["size"]
		size = got["size"]
		queue_redraw()
		return self

	func _draw() -> void:
		var all := Rect2(0.0, LAMP_ROOM, size.x, size.y - LAMP_ROOM)
		var face := GameLogo.timber(self, all, GameLogo.wood())
		for i in _lamps:
			_pool(face, _lamp_x(i), face.size.x / _lamps * 0.95, face.size.y * 0.98)
		GameLogo.border(self, face.grow(-6.0), Color(CREAM, 0.85))
		_letters(all)
		for i in _lamps:
			_lamp(_lamp_x(i), all.position.y)

	## Lamp `i`'s place along the board.
	func _lamp_x(i: int) -> float:
		return size.x * (i + 0.5) / _lamps

	## A lamp's light on the board: the lower half of a round pool, kept on the wood.
	func _pool(face: Rect2, x: float, across: float, down: float) -> void:
		var left := maxf(x - across, face.position.x)
		var right := minf(x + across, face.end.x)
		var tex := GameLogo.light()
		var k := float(tex.get_width()) / (2.0 * across)
		draw_texture_rect_region(tex, Rect2(left, face.position.y, right - left, down),
				Rect2((left - x + across) * k, tex.get_height() / 2.0, (right - left) * k, tex.get_height() / 2.0))

	## The words, each line in its own paint over its own shade.
	func _letters(all: Rect2) -> void:
		var down: float = LEAD * _sizes[0] * (lines.size() - 1) + TAIL * _sizes[-1]
		for fs in _sizes:
			down += CAP * fs
		var y := all.position.y + (all.size.y - down) / 2.0
		var fall := Vector2(0.026, 0.045) * float(_sizes[0])
		for i in lines.size():
			y += CAP * _sizes[i] + (LEAD * _sizes[0] if i > 0 else 0.0)
			var at := Vector2((size.x - GameLogo.wide(str(lines[i]), _sizes[i])) / 2.0, y)
			draw_string(UiKit.DISPLAY, at + fall, str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, _sizes[i], Color(0, 0, 0, 0.75))
			draw_string(UiKit.DISPLAY, at, str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, _sizes[i], CREAM if i == 0 else RED)

	## A signwriter's lamp: a bent arm off the top edge and a shade with the bulb under it.
	func _lamp(x: float, y: float) -> void:
		var ink := UiKit.KEY.darkened(0.1)
		draw_arc(Vector2(x - 6.0, y - 5.0), 6.5, PI, TAU, 14, ink, 2.2, true)
		draw_rect(Rect2(x - 13.6, y - 5.0, 2.2, 6.0), ink)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2.5, y - 6.5), Vector2(x + 3.5, y - 6.5),
				Vector2(x + 8.5, y + 2.0), Vector2(x - 7.5, y + 2.0)]), ink)
		draw_rect(Rect2(x - 5.0, y + 1.4, 11.0, 2.2), Color("fff1cc"))
