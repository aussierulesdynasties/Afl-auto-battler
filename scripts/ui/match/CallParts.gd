extends RefCounted
## What a match day call is drawn with: a line icon for each call and for each thing a call
## moves; a call's two sides as short lines (GateOdds' own sentences, one effect a line, every
## figure kept); the tile a call has on the break; and the frame its tiles stand in. Loaded by
## its path (no class name), as the draft loads its paged rows.

## The icons a call needs that StakeIcons does not hold, 24-unit line shapes. "ball", "contest"
## and "through" are drawn for this game; the rest are Lucide 0.460.0's (ISC:
## assets/ui/icons/LICENSE-lucide.txt).
const SHAPES := {
	"target": '<circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="2"/>',
	"gauge": '<path d="m12 14 4-4"/><path d="M3.34 19a10 10 0 1 1 17.32 0"/>',
	"triangle-alert": '<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3"/><path d="M12 9v4"/><path d="M12 17h.01"/>',
	"arrow-right": '<path d="M5 12h14"/><path d="m12 5 7 7-7 7"/>',
	"shield": '<path d="M20 13c0 5-3.5 7.5-7.66 8.95a1 1 0 0 1-.67-.01C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.24-2.72a1.17 1.17 0 0 1 1.52 0C14.51 3.81 17 5 19 5a1 1 0 0 1 1 1z"/>',
	"megaphone": '<path d="m3 11 18-5v12L3 14v-3z"/><path d="M11.6 16.8a3 3 0 1 1-5.8-1.6"/>',
	"message-circle": '<path d="M7.9 20A9 9 0 1 0 4 16.1L2 22Z"/>',
	"shirt": '<path d="M20.38 3.46 16 2a4 4 0 0 1-8 0L3.62 3.46a2 2 0 0 0-1.34 2.23l.58 3.47a1 1 0 0 0 .99.84H6v10c0 1.1.9 2 2 2h8a2 2 0 0 0 2-2V10h2.15a1 1 0 0 0 .99-.84l.58-3.47a2 2 0 0 0-1.34-2.23z"/>',
	"equal": '<path d="M5 9h14"/><path d="M5 15h14"/>',
	"ball": '<g transform="rotate(-38 12 12)"><ellipse cx="12" cy="12" rx="10.4" ry="6.6"/><path d="M7.5 12h9"/><path d="M9.6 10.5v3"/><path d="M12 10.5v3"/><path d="M14.4 10.5v3"/></g>',
	"contest": '<path d="M2 12h7"/><path d="m6 8 4 4-4 4"/><path d="M22 12h-7"/><path d="m18 8-4 4 4 4"/>',
	"through": '<circle cx="12" cy="12" r="3.6"/><path d="M2 12h6.4"/><path d="M15.6 12H22"/><path d="m18.6 8.6 3.4 3.4-3.4 3.4"/>',
}

## What an icon stands for -> its shape: the calls first, then what a call moves.
const OF := {
	"plan": "clipboard-list", "pep": "megaphone", "tag": "link", "pt": "through", "def": "shield",
	"sit": "message-circle", "side": "shirt",
	"aim": "target", "pressure": "gauge", "error": "triangle-alert", "legs": "battery-low",
	"running": "footprints", "contest": "contest", "ground": "arrow-right", "ball": "ball",
	"back": "shield", "slow": "snail", "calm": "smile", "men": "users", "odds": "dices",
	"up": "trending-up", "down": "trending-down", "time": "hourglass", "none": "equal",
}

## The words that say what a line is about, first match first: [[words], icon].
const ABOUT := [
	[["% odds"], "odds"], [["the lift:"], "up"], [["below himself", "below themselves"], "down"],
	[["own ball"], "ball"], [["too slow"], "slow"], [["clanger", "turn over"], "error"],
	[["legs", "tank"], "legs"], [["further"], "running"], [["tempers"], "calm"],
	[["accurate", "shot", "goal", "behind,", "score"], "aim"], [["pressure"], "pressure"],
	[["fewer contests", "contest,", "centre bounce", "every contest", "at the contest"], "contest"],
	[["inside 50", "holds his man", "loose man", "nobody spare", "plays free", "exploit"], "back"],
	[["more ground", "less ground"], "ground"], [["touches", "ball", "first use"], "ball"],
	[["midfield"], "men"],
]

## Lines that only say when, or how far, the line before them holds: they go under it.
const HOLDS := ["(", "Nothing when", "For about", "To the ", "Never above", "Anyone else"]


## The icon for a call or for what it moves, `size` px of its role, in `ink`.
static func icon(what: String, size: int, ink: Color, stroke := UiParts.STAKE_STROKE) -> TextureRect:
	var t := TextureRect.new()
	t.name = "CallIcon"
	t.custom_minimum_size = Vector2.ONE * float(UiKit.px(size))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_icon(t, what, size, ink, stroke)
	return t


## Redraws an icon() as `what` in `ink`.
static func set_icon(t: TextureRect, what: String, size: int, ink: Color, stroke := UiParts.STAKE_STROKE) -> void:
	var shape := str(OF.get(what, OF["none"]))
	t.texture = StakeIcons.draw(shape if StakeIcons.LUCIDE.has(shape) else "call:" + shape,
			str(StakeIcons.LUCIDE.get(shape, SHAPES.get(shape, ""))), UiKit.px(size), ink, stroke)


## What a line of a call's two sides is about: the icon it gets.
static func about(line: String) -> String:
	var low := line.to_lower()
	for a in ABOUT:
		for w in a[0]:
			if low.contains(str(w)):
				return str(a[1])
	return "none"


## GateOdds' text for one side of a call as lines, [[icon, words, when], ...]: one effect a line,
## each starting with a capital, and what only limits the line before it as that line's "when".
static func effects(text: String) -> Array:
	var out: Array = []
	for raw in text.split("\n", false):
		var line := str(raw).strip_edges()
		var limits := false
		for h in HOLDS:
			limits = limits or line.begins_with(str(h))
		if limits and not out.is_empty():
			line = line.trim_prefix("(").trim_suffix(")") if line.begins_with("(") else line
			var said := str(out[-1][2])
			out[-1][2] = _capital(line) if said == "" else "%s. %s" % [said, _capital(line)]
			continue
		var when := ""
		if line.ends_with(")") and line.contains(" ("):
			when = _capital(line.get_slice(" (", 1).trim_suffix(")"))
			line = line.get_slice(" (", 0)
		out.append([about(line), _capital(line), when])
	return out


## `s` with a capital first letter.
static func _capital(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


## One line of a call's side: its icon in the side's ink, the sentence with its figures in bold and
## its names in their clubs' ink ("Text"), and under it what it hangs on ("When").
static func effect(what: String, words: String, when: String, ink: Color, names: Dictionary) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = "Effect"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := icon(what, UiParts.STAKE_ICON, ink)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(pic)
	var v := UiKit.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(sentence(words, names, UiKit.SECONDARY))
	if when != "":
		var w := UiKit.lbl(when, UiKit.FINE, UiKit.TEXT)
		w.name = "When"
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(w)
	return h


## A sentence with its figures in bold and its names in their clubs' ink, named "Text". A plain
## Label when it has neither.
static func sentence(words: String, names: Dictionary, fs: int) -> Control:
	var bb := NameInk.markup(words, names)
	var plain := bb == ""
	if plain:
		bb = words.replace("[", "[lb]")
	var strong := _figures(bb)
	var l: Control
	if plain and strong == bb:
		l = UiKit.lbl(words, fs, UiKit.TEXT)
	else:
		var r := NameInk.rich(fs, UiKit.TEXT)
		r.text = strong
		r.set_meta("plain", words)
		l = r
	l.name = "Text"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## BBCode with every figure outside a tag set in bold ("+3%", "1.9%", "29").
static func _figures(bb: String) -> String:
	if _fig == null:
		_fig = RegEx.create_from_string("(\\[[^\\]]*\\])|([+\\-]?\\d+(?:\\.\\d+)?%?)")
	var out := ""
	var at := 0
	for m: RegExMatch in _fig.search_all(bb):
		out += bb.substr(at, m.get_start() - at)
		var hit := m.get_string()
		out += hit if hit.begins_with("[") else "[b]%s[/b]" % hit
		at = m.get_end()
	return out + bb.substr(at)


static var _fig: RegEx = null


## Fills `box` with a call's two sides, [gain, cost] as GateOdds writes them: what it gains on the
## left and what it costs on the right, or one over the other when not `beside`. The columns are
## named `prefix` + "Gain" and "Cost", their headings "Mark". The whole reads as before through the
## box's "plain" meta.
static func fill_stakes(box: BoxContainer, prefix: String, gc: Array, names: Dictionary, beside := true) -> void:
	UiKit.clear(box)
	box.vertical = not beside
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", UiKit.Space.ROOM if beside else UiKit.GAP)
	box.set_meta("plain", "%s\n%s" % [GateOdds.gain(str(gc[0])), GateOdds.cost(str(gc[1]))])
	for side in [["Gain", "Gain", gc[0]], ["Cost", "Consequence", gc[1]]]:
		if beside and box.get_child_count() > 0:
			var rule := ColorRect.new()
			rule.color = UiKit.LINE
			rule.custom_minimum_size = Vector2(1, 0)
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(rule)
		var ink := UiKit.stake_ink(str(side[1]))
		var col := UiKit.vbox(UiKit.Space.THIN)
		col.name = prefix + str(side[0])
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = 1.0
		box.add_child(col)
		var mark := UiKit.line(str(side[1]), UiKit.SECONDARY, ink, true)
		mark.name = "Mark"
		col.add_child(mark)
		for e in effects(str(side[2])):
			col.add_child(effect(str(e[0]), str(e[1]), str(e[2]), ink, names))


## A box for fill_stakes, named `node_name`, filled.
static func stakes(node_name: String, prefix: String, gc: Array, names: Dictionary, beside := true) -> BoxContainer:
	var box := BoxContainer.new()
	box.name = node_name
	fill_stakes(box, prefix, gc, names, beside)
	return box


## An option that carries its own two sides: its name in bold ("Title") over them, the whole card the
## tap. paint_option marks the one picked.
static func option(node_name: String, title: String, sides: Control) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.name = node_name
	b.least = 48.0
	b.inset(UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.GAP)
	var t := UiKit.lbl(title, UiKit.BODY, UiKit.TEXT, true)
	t.name = "Title"
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.row.add_child(t)
	b.row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	(b.row.get_parent() as BoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
	if sides != null:
		b.under(sides)
	return b


## Marks an option picked or not, as every choice in the game is marked, its words at full strength
## either way: each is one he could take.
static func paint_option(b: Button, on: bool) -> void:
	UiKit.paint_choice(b, on, true)
	b.add_theme_color_override("font_color", UiKit.TEXT)


## One call on the break, the whole face of it the tap: its icon, what the call is ("RowLabel") and
## what it is set to now ("RowAnswer"). A call set away from its default shows at a glance: icon and
## left edge in your club's ink and its answer in bold; one left alone stays quiet. `RowChanged` says
## it was changed at this break. `low` is the form that stands two to a row, the icon beside the label
## only, so a long answer has the tile's whole width.
class Tile extends UiParts.RowButton:
	## The call ("plan", "tag"...), which is also its icon.
	var kind := ""
	var _low := false
	var _pic: TextureRect
	var _label: Label
	var _answer: RichTextLabel
	var _changed: Label
	var _go: Control
	var _look := []

	## Sets the tile up for the call `key`, labelled `what` (its forms, longest first), with its icon
	## unless `pic` is off.
	func setup(key: String, what: Array, low: bool, pic := true) -> Tile:
		kind = key
		_low = low
		name = "CallRow_" + key
		least = 52.0
		(row.get_parent() as BoxContainer).add_theme_constant_override("separation", UiKit.Space.HAIR)
		row.add_theme_constant_override("separation", UiKit.Space.CLOSE if low else UiKit.Space.PAD)
		_pic = new_icon(key, 18 if low else 26)
		_pic.visible = pic
		row.add_child(_pic)
		_label = UiKit.fit_line(PackedStringArray(what), UiKit.SECONDARY, UiKit.TEXT, true)
		_label.name = "RowLabel"
		_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_changed = UiKit.line("changed", UiKit.FINE, UiKit.label_ink())
		_changed.name = "RowChanged"
		_changed.visible = false
		_answer = NameInk.rich(UiKit.BODY, UiKit.TEXT)
		_answer.name = "RowAnswer"
		_answer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if low:
			row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(_label)
			row.add_child(_changed)
			under(_answer)
		else:
			var col := UiKit.vbox(0)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.alignment = BoxContainer.ALIGNMENT_CENTER
			var top := UiKit.hbox(UiKit.Space.CLOSE)
			top.add_child(_label)
			top.add_child(_changed)
			col.add_child(top)
			col.add_child(_answer)
			row.add_child(col)
			_go = UiKit.chevron()
			row.add_child(_go)
		for n in find_children("*", "Control", true, false):
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_meta("answer", _answer)
		set_meta("changed", _changed)
		UiKit.feel(self, "soft")
		paint(false)
		return self

	## The tile's icon, in the quiet ink until paint says otherwise.
	func new_icon(what: String, size: int) -> TextureRect:
		var t := TextureRect.new()
		t.name = "RowIcon"
		t.custom_minimum_size = Vector2.ONE * float(UiKit.px(size))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.set_meta("what", what)
		t.set_meta("size", size)
		return t

	## Its look: `away` from its default, and `open` when a PC shows its choices beside the list.
	func paint(away: bool, open := false) -> void:
		if _look == [away, open]:
			return
		_look = [away, open]
		var club := UiKit.my_club()
		var ink := UiKit.club_ink(club, UiKit.PANEL_ALT) if club != "" else UiKit.TEXT
		dress(ink if away else Color.TRANSPARENT, UiKit.SURFACE if open else UiKit.AUTO_COLOUR,
				UiKit.GAP if _low else UiKit.Space.ROOM)
		# The words start at the same place with the edge and without it.
		inset(UiKit.Space.PAD if _low else UiKit.Space.LOOSE, UiKit.GAP if _low else UiKit.Space.ROOM,
				UiKit.Space.CLOSE)
		_answer.add_theme_font_override("normal_font", UiKit.BOLD if away else UiKit.FONT)
		_answer.add_theme_color_override("default_color", UiKit.TEXT if away or open else UiKit.MUTED)
		_set_pic(ink if away else (UiKit.TEXT if open else UiKit.MUTED))

	func _set_pic(ink: Color) -> void:
		var shape := str(OF.get(str(_pic.get_meta("what")), OF["none"]))
		_pic.texture = StakeIcons.draw(shape if StakeIcons.LUCIDE.has(shape) else "call:" + shape,
				str(StakeIcons.LUCIDE.get(shape, SHAPES.get(shape, ""))), UiKit.px(int(_pic.get_meta("size"))), ink, 2.0)


## The calls' tiles in even rows, `columns` across, the last one alone across the whole width. Given
## more height than they need the rows grow into it, by GROW at most, so a break fills its sheet
## instead of leaving a hole over its buttons.
class TileGrid extends Container:
	## The space between tiles.
	const GAP := 6.0
	## The most a row grows.
	const GROW := 20.0
	## How many stand across.
	var columns := 2

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _rows() -> Array:
		var out: Array = []
		for c in get_children():
			if not (c is Control) or not (c as Control).visible or c.is_queued_for_deletion():
				continue
			if out.is_empty() or (out[-1] as Array).size() >= columns:
				out.append([])
			(out[-1] as Array).append(c)
		return out

	func _tall(r: Array) -> float:
		var h := 0.0
		for c: Control in r:
			h = maxf(h, c.get_combined_minimum_size().y)
		return h

	func _get_minimum_size() -> Vector2:
		var out := Vector2.ZERO
		var rows := _rows()
		for r: Array in rows:
			out.y += _tall(r)
			var w := 0.0
			for c: Control in r:
				w = maxf(w, c.get_combined_minimum_size().x)
			out.x = maxf(out.x, w * r.size() + GAP * (r.size() - 1))
		out.y += GAP * maxi(0, rows.size() - 1)
		return out

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var rows := _rows()
		if rows.is_empty():
			return
		var grow := clampf((size.y - get_combined_minimum_size().y) / float(rows.size()), 0.0, GROW)
		var y := 0.0
		for r: Array in rows:
			var h := _tall(r) + grow
			var w := (size.x - GAP * (r.size() - 1)) / float(r.size())
			for i in range(r.size()):
				fit_child_in_rect(r[i], Rect2((w + GAP) * i, y, w, h))
			y += h + GAP
