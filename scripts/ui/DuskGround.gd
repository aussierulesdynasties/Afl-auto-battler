extends RefCounted
## The ground at dusk, seen from the goal square: trees past the fence, a painted board standing
## behind it between the two big goal posts, and the mown turf the page lies on. The backdrop of
## the main menu and of the first pages of a career, drawn in code. A page that wants it preloads
## this file and hangs it across its top, edge to edge:
##   const Dusk := preload("res://scripts/ui/DuskGround.gd")
##   page.add_child(Dusk.hang(150.0, UiKit.team_button(), "New career", "Which season do you start in?", back))


## The ground `height` tall (a phone's own inset at the top comes on top of that), its goal posts
## padded in `ink`, a club's colour. `sign` is what the board says, the game's name when it is "";
## `line` is painted on a hoarding on the fence, none when it is "" (`shorter` instead where it is too
## long for the room between the posts); `back`, when given, puts the Back arrow at the top left and is
## what it calls.
static func hang(height: float, ink: Color, sign := "", line := "", back := Callable(), shorter := "") -> Ground:
	return Ground.new().setup(height, ink, sign, line, back, shorter)


## The picture. It fits itself to the size it is given; a wide window sees more of the place: the
## light towers, a stand either side and the behind posts.
class Ground extends Control:
	## How far the posts' feet stand below the fence line.
	const FOOT := 9.0
	## The width from which the wider view is drawn.
	const WIDE := 700.0
	## The post paint, and the hoarding's paint and ink.
	const POST := Color("efeae0")
	const HOARDING := Color("e8dcc0")
	const HOARDING_INK := Color("231a10")

	## The board, and the hoarding on the fence (null without words).
	var board: GameLogo.Board
	var hoarding: Label
	## The paint on the posts' padding.
	var _paint := Color.WHITE
	## The window's own inset at the top (a phone's camera), kept clear of the board.
	var _inset := 0.0
	## True while it draws the wider view.
	var _wide := false
	## How far the goal posts stand from the middle.
	var _out := 0.0
	## The Back arrow at the top left (null without one).
	var _arrow: Control
	## What the hoarding may say, the longest first.
	var _lines := PackedStringArray()
	## The most the board is wide where the picture stands inside a page (`inside`); INF across a page's top.
	var _most := INF

	func setup(height: float, ink: Color, sign: String, line: String, back: Callable, shorter := "") -> Ground:
		name = "DuskGround"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_inset = ScreenLayout.safe_insets().y
		_paint = ink
		custom_minimum_size.y = height + _inset
		board = GameLogo.board(300.0, 160.0) if sign == "" else GameLogo.sign(sign, 300.0, 160.0)
		board.name = "Logo" if sign == "" else "Sign"
		add_child(board)
		if line != "":
			_lines = PackedStringArray([line] if shorter == "" else [line, shorter])
			hoarding = _paint_hoarding(line)
			add_child(hoarding)
		if back.is_valid():
			_arrow = UiKit.top_bar("", true, Control.new(), back)
			# The bar's own rule belongs under a title, and the board has that.
			var rule := _arrow.find_child("TopBarRule", true, false) as Control
			if rule != null:
				rule.hide()
			_arrow.position = Vector2(UiKit.Space.COLUMN + ScreenLayout.safe_insets().x, _inset + UiKit.Space.PAD)
			add_child(_arrow)
		resized.connect(_fit)
		return self

	## Stands the picture inside a page instead of across its top: its board no wider than `most` and
	## close over the fence, its sides and its top fading into the page.
	func inside(most: float) -> Ground:
		custom_minimum_size.y -= _inset
		_inset = 0.0
		_most = most
		return self

	## The hoarding with the page's line on it.
	func _paint_hoarding(line: String) -> Label:
		var l := UiKit.line(line, UiKit.BODY, HOARDING_INK, true)
		l.name = "Hoarding"
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var wood := UiKit.style(HOARDING, 0, 2, HOARDING.darkened(0.3))
		wood.set_border_width_all(0)
		wood.border_width_bottom = 3
		wood.content_margin_bottom = 3
		l.add_theme_stylebox_override("normal", wood)
		return l

	## Where the fence stands, from the top.
	func _fence() -> float:
		return size.y - FOOT

	## Hangs the board and the hoarding for the size the ground has now.
	func _fit() -> void:
		_wide = size.x >= WIDE
		var hor := _fence()
		var top := _inset + (UiKit.Space.PAD if _wide else UiKit.Space.ROOM)
		var room := hor - top - (46.0 if hor - _inset > 170.0 else 34.0)
		board.fit(minf(_most, size.x * 0.46 if _wide else size.x - (74.0 if _most == INF else 108.0)), room, 4 if _wide else 3)
		board.position = Vector2(roundf((size.x - board.size.x) / 2.0),
				roundf(top + maxf(0.0, room - board.size.y) * (0.45 if _most == INF else 0.85)))
		# The posts never stand across the Back arrow.
		var most := size.x / 2.0 - (_arrow.position.x + 45.0 if _arrow != null else 10.0)
		if hoarding != null:
			# Between the posts' padding: the longest line that fits there, with less paint round it where
			# that is what it takes.
			var between := 2.0 * (most - 10.0)
			for words in _lines:
				hoarding.text = words
				if hoarding.get_minimum_size().x + 14.0 <= between:
					break
			var need := hoarding.get_minimum_size()
			hoarding.size = Vector2(maxf(need.x + 14.0, minf(between, maxf(230.0 if _wide else 190.0, need.x + 32.0))), need.y)
			hoarding.position = Vector2(roundf((size.x - hoarding.size.x) / 2.0), roundf(hor + 5.0 - hoarding.size.y))
		# They stand clear of the board, and of a hoarding wider than it.
		_out = board.size.x / 2.0 + (24.0 if _wide else 14.0)
		if hoarding != null:
			_out = maxf(_out, hoarding.size.x / 2.0 + 14.0)
		_out = minf(_out, most)
		queue_redraw()

	func _draw() -> void:
		# The page may keep a lane at its right for the scroll bar: the picture runs under it.
		var w := maxf(size.x, UiKit.view_width(self)) if _most == INF else size.x
		var hor := _fence()
		var mid := size.x / 2.0
		var low := UiKit.BG.lerp(UiKit.SURFACE, 0.72)
		_fade(0.0, hor, w, UiKit.BG, low)
		# The last of the light, behind the trees.
		_fade(hor * 0.45, hor, w, Color("dc9a5e", 0.0), Color("dc9a5e", 0.2))
		if _wide:
			for side in [-1.0, 1.0]:
				_tower(mid + side * w * 0.42, 40.0 if hor > 240.0 else 28.0, hor - 6.0, 1.1 if hor > 240.0 else 0.85)
		_trees(w, hor)
		if _wide:
			_stand(mid - w * 0.40 + 36.0, w * 0.13, hor - 4.0)
			_stand(mid + w * 0.40 - 36.0 - w * 0.13, w * 0.13, hor - 4.0)
		mow(self, w, hor, hor + 3000.0)
		for share in [0.13, 0.87]:
			var x := board.position.x + board.size.x * float(share)
			draw_rect(Rect2(x - 4.0, board.position.y + board.size.y - 2.0, 8.0, hor - board.position.y - board.size.y + 2.0), UiKit.BG.darkened(0.6))
		_pickets(w, hor)
		for side in [-1.0, 1.0]:
			_post(mid + side * _out, -6.0, 6.4)
			if _wide:
				_post(mid + side * _out * 1.85, hor * 0.36, 5.4)
		if _most < INF:
			for x in [0.0, w]:
				var into := absf(float(x) - minf(56.0, w * 0.08))
				draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(into, 0), Vector2(into, hor + 3000.0), Vector2(x, hor + 3000.0)]),
						PackedColorArray([UiKit.BG, Color(UiKit.BG, 0.0), Color(UiKit.BG, 0.0), UiKit.BG]))
			_fade(0.0, minf(96.0, hor * 0.3), w, UiKit.BG, Color(UiKit.BG, 0.0))

	## A band of sky from `y` to `to`, `top` fading to `foot`.
	func _fade(y: float, to: float, w: float, top: Color, foot: Color) -> void:
		draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(w, y), Vector2(w, to), Vector2(0, to)]),
				PackedColorArray([top, top, foot, foot]))

	## Mown turf on `on` from `y` down to `to`: the page's colour in bands that widen as they come
	## toward you.
	static func mow(on: CanvasItem, w: float, y: float, to: float) -> void:
		on.draw_rect(Rect2(0.0, y, w, to - y), UiKit.BG.lerp(UiKit.PANEL, 0.22))
		var deep := 9.0
		var lit := true
		while y < to:
			if lit:
				on.draw_rect(Rect2(0.0, y, w, minf(deep, to - y)), UiKit.BG.lerp(UiKit.PANEL, 0.55))
			y += deep
			deep *= 1.42
			lit = not lit

	## The tree line past the fence.
	func _trees(w: float, hor: float) -> void:
		var line := PackedVector2Array([Vector2(0.0, hor)])
		var x := 0.0
		while x < w + 6.0:
			line.append(Vector2(minf(x, w), hor - 20.0 - 7.0 * sin(x * 0.021 + 1.2) - 4.0 * sin(x * 0.067) - 2.5 * sin(x * 0.19)))
			x += 6.0
		line.append(Vector2(w, hor))
		draw_colored_polygon(line, UiKit.BG.darkened(0.38))

	## A light tower with its lamps on.
	func _tower(x: float, top: float, foot: float, k: float) -> void:
		var ink := UiKit.BG.darkened(0.35)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 1.4 * k, top), Vector2(x + 1.4 * k, top),
				Vector2(x + 3.2 * k, foot), Vector2(x - 3.2 * k, foot)]), ink)
		var glow := 184.0 * k
		var box := Rect2(x - glow / 2.0, top - glow / 2.0, glow, glow)
		# Inside a page the glow stops at the picture's own edge, where the sky fades into the page.
		var seen := box.intersection(Rect2(Vector2.ZERO, size)) if _most < INF else box
		var pic := GameLogo.light()
		draw_texture_rect_region(pic, seen, Rect2((seen.position - box.position) / glow * pic.get_size(),
				seen.size / glow * pic.get_size()))
		draw_rect(Rect2(x - 17.0 * k, top - 8.5 * k, 34.0 * k, 17.0 * k), ink)
		for r in 2:
			for c in 4:
				draw_rect(Rect2(x - 14.0 * k + c * 7.4 * k, top - 5.9 * k + r * 6.8 * k, 5.6 * k, 5.0 * k), Color("fff3d6"))

	## A low stand under a pitched roof, its seats a row of dots.
	func _stand(x: float, w: float, foot: float) -> void:
		var ink := UiKit.BG.darkened(0.52)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6.0, foot - 40.0), Vector2(x + 2.0, foot - 52.0),
				Vector2(x + w - 2.0, foot - 52.0), Vector2(x + w + 6.0, foot - 40.0)]), ink)
		for i in 6:
			draw_rect(Rect2(x + i * (w - 3.0) / 5.0, foot - 40.0, 3.0, 40.0), ink)
		draw_rect(Rect2(x, foot - 22.0, w, 22.0), ink)
		for i in int(w / 9.0):
			draw_rect(Rect2(x + 4.0 + i * 9.0, foot - 25.0, 3.4, 4.0), ink.lerp(UiKit.SURFACE, 0.5))

	## The picket fence along the boundary, one shape for the whole run.
	func _pickets(w: float, hor: float) -> void:
		var cream := UiKit.HEAD.lerp(UiKit.BG, 0.42)
		var pts := PackedVector2Array()
		var order := PackedInt32Array()
		var x := -2.0
		while x < w:
			var n := pts.size()
			pts.append_array([Vector2(x + 1.0, hor - 8.0), Vector2(x + 3.0, hor - 11.0), Vector2(x + 5.0, hor - 8.0),
					Vector2(x + 5.0, hor + 2.0), Vector2(x + 1.0, hor + 2.0)])
			order.append_array([n, n + 1, n + 2, n, n + 2, n + 3, n, n + 3, n + 4])
			x += 7.2
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, pts, PackedColorArray([cream]))
		draw_rect(Rect2(0.0, hor - 5.0, w, 1.6), cream.lerp(UiKit.BG, 0.4))

	## A goal or behind post from `top` down to the turf, `thick` through, its foot padded.
	func _post(x: float, top: float, thick: float) -> void:
		var foot := size.y
		var wood := StyleBoxFlat.new()
		wood.bg_color = POST
		wood.set_corner_radius_all(int(thick / 2.0))
		draw_style_box(wood, Rect2(x - thick / 2.0, top, thick, foot - top))
		draw_rect(Rect2(x + thick * 0.12, top + thick, thick * 0.38, foot - top - thick), Color(0, 0, 0, 0.18))
		var pad := thick * 6.0
		var cover := StyleBoxFlat.new()
		cover.bg_color = _paint
		cover.set_corner_radius_all(2)
		draw_style_box(cover, Rect2(x - thick * 1.2, foot - pad, thick * 2.4, pad))
		draw_rect(Rect2(x - thick * 1.2, foot - pad * 0.72, thick * 2.4, pad * 0.2), Color(1, 1, 1, 0.88))
		draw_rect(Rect2(x + thick * 0.4, foot - pad, thick * 0.8, pad), Color(0, 0, 0, 0.16))
