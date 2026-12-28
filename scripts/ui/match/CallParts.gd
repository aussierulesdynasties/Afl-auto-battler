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
	"arrow-up": '<path d="m5 12 7-7 7 7"/><path d="M12 19V5"/>',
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
	"up": "trending-up", "down": "trending-down", "time": "hourglass", "above": "arrow-up", "none": "equal",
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
	[["midfield"], "men"], [["above"], "above"],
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
## its names in their clubs' ink ("Text") at size `fs`, and under it what it hangs on ("When").
static func effect(what: String, words: String, when: String, ink: Color, names: Dictionary, fs := UiKit.SECONDARY) -> HBoxContainer:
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
	v.add_child(sentence(words, names, fs))
	if when != "":
		var w := UiKit.lbl(when, UiKit.SECONDARY, UiKit.TEXT)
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
## left and what it costs on the right, or one over the other when not `beside` (or when a phone's
## text is too large for two columns: UiParts.one_column). `cols` names the two columns, the gain's
## first; their headings are "Mark", their lines set at `fs`. Without `marks` two columns say it once for a
## whole call (stake_heads). The whole reads as before through the box's "plain" meta.
static func fill_stakes(box: BoxContainer, cols: Array, gc: Array, names: Dictionary, beside := true,
		fs := UiKit.SECONDARY, marks := true) -> void:
	beside = beside and not UiParts.one_column()
	UiKit.clear(box)
	box.vertical = not beside
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", UiKit.Space.ROOM if beside else UiKit.GAP)
	box.set_meta("plain", "%s\n%s" % [GateOdds.gain(str(gc[0])), GateOdds.cost(str(gc[1]))])
	for side in [[cols[0], "Gain", gc[0]], [cols[1], "Consequence", gc[1]]]:
		if beside and box.get_child_count() > 0:
			var rule := ColorRect.new()
			rule.color = UiKit.LINE
			rule.custom_minimum_size = Vector2(1, 0)
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(rule)
		var ink := UiKit.stake_ink(str(side[1]))
		var col := UiKit.vbox(UiKit.Space.THIN)
		col.name = str(side[0])
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = 1.0
		box.add_child(col)
		if marks or not beside:
			var mark := UiKit.line(str(side[1]), fs, ink, true)
			mark.name = "Mark"
			col.add_child(mark)
		for e in effects(str(side[2])):
			col.add_child(effect(str(e[0]), str(e[1]), str(e[2]), ink, names, fs))


## A box for fill_stakes, named `node_name`, filled.
static func stakes(node_name: String, cols: Array, gc: Array, names: Dictionary, beside := true,
		fs := UiKit.SECONDARY, marks := true) -> BoxContainer:
	var box := BoxContainer.new()
	box.name = node_name
	fill_stakes(box, cols, gc, names, beside, fs, marks)
	return box


## The heads of a call's option cards, said once over them all: "Gain" and "Consequence" ("GainHead",
## "CostHead"), each where its column starts in the cards. Null where the two sides stand one under the
## other: there each card says it itself.
static func stake_heads() -> MarginContainer:
	if UiParts.one_column():
		return null
	var pad := MarginContainer.new()
	pad.name = "StakeHeads"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A card's own margins, and the gap its hairline stands in.
	pad.add_theme_constant_override("margin_left", UiKit.Space.ROOM)
	pad.add_theme_constant_override("margin_right", UiKit.Space.ROOM)
	var row := UiKit.hbox(UiKit.Space.ROOM * 2 + 1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	for side in [["GainHead", "Gain"], ["CostHead", "Consequence"]]:
		var l := UiKit.line(str(side[1]), UiKit.SECONDARY, UiKit.stake_ink(str(side[1])), true)
		l.name = str(side[0])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
	return pad


## How a kick at goal's 100% splits, for the bar of a set-shot choice: [a goal, short of a goal,
## nothing], from the figures GateOdds writes that choice's lines with. A ball kicked on to a mate only
## reaches him sometimes, and he only sometimes goals from there.
static func shot_shares(o: Dictionary) -> Array:
	match str(o.get("key", "")):
		"pass":
			var there := float(o.get("pass", 0.0))
			var goal := there * float(o.get("mate_goal", 0.0))
			return [goal, there - goal, 1.0 - there]
		"bomb":
			var g := float(o.get("show_goal", o.get("goal", 0.0)))
			var b := float(o.get("show_behind", o.get("behind", 0.0)))
			return [g, b, 1.0 - g - b]
	var g := float(o.get("goal", 0.0))
	var b := float(o.get("behind", 0.0))
	return [g, b, 1.0 - g - b]


## The three inks of a shot's bar: a goal, short of a goal, nothing.
static func shot_inks() -> Array:
	var gain := UiKit.stake_ink("Gain")
	return [gain, gain.lerp(UiKit.PANEL, 0.5), UiKit.stake_ink("Consequence")]


## A set-shot choice drawn: its 100% as one bar split by what can happen, each part as wide as its odds,
## and under it GateOdds' own words, each behind a square of its part's colour (MomentGain, MomentBehind,
## MomentCost). The whole reads as before through the box's "plain" meta.
static func odds(node_name: String, shares: Array, gc: Array) -> VBoxContainer:
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = node_name
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.set_meta("plain", "%s\n%s" % [GateOdds.gain(str(gc[0])), GateOdds.cost(str(gc[1]))])
	var inks := shot_inks()
	var bar := UiKit.hbox(UiKit.Space.SLIM)
	bar.name = "OddsBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(0, UiKit.px(UiKit.Space.PAD))
	for i in 3:
		if float(shares[i]) < 0.005:
			continue
		var part := ColorRect.new()
		part.color = inks[i]
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		part.size_flags_stretch_ratio = float(shares[i])
		bar.add_child(part)
	box.add_child(bar)
	# "72% goal, 19% behind" is two of the bar's parts, a square each; "50% it reaches him, then 64% goal"
	# is one line over both, its square in both inks.
	var says := []
	var gain := str(gc[0])
	var cut := gain.find(", ")
	if cut > 0 and gain.substr(cut + 2, 1).is_valid_int():
		says = [["MomentGain", gain.substr(0, cut), [0]], ["MomentBehind", gain.substr(cut + 2), [1]]]
	else:
		says = [["MomentGain", gain, [0, 1]]]
	says.append(["MomentCost", str(gc[1]), [2]])
	var words := HFlowContainer.new()
	words.name = "OddsWords"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	words.add_theme_constant_override("v_separation", UiKit.Space.THIN)
	for s in says:
		var one := UiKit.hbox(UiKit.Space.CLOSE)
		one.name = str(s[0])
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip := UiKit.hbox(0)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.custom_minimum_size = Vector2.ONE * float(UiKit.px(UiKit.Space.ROOM))
		for k: int in s[2]:
			var part := ColorRect.new()
			part.color = inks[k]
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
			part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			chip.add_child(part)
		var keep := UiKit.vbox(0)
		keep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var drop := Control.new()
		drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		drop.custom_minimum_size.y = roundf((UiKit.FONT.get_height(UiKit.px(UiKit.SECONDARY)) - chip.custom_minimum_size.y) / 2.0)
		keep.add_child(drop)
		keep.add_child(chip)
		one.add_child(keep)
		var t := sentence(str(s[1]), {}, UiKit.SECONDARY)
		# As wide as its words where they fit; a long line wraps inside its card.
		var whole := UiKit.BOLD.get_string_size(str(s[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x
		t.custom_minimum_size.x = minf(ceilf(whole) + 2.0, float(ODDS_WORDS_W))
		# One that may wrap takes what its row has left before it does.
		if whole > t.custom_minimum_size.x:
			one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.add_child(t)
		words.add_child(one)
	box.add_child(words)
	return box


## The least a set shot's words have before they wrap (px, at every text size: the cards grow no wider).
const ODDS_WORDS_W := 140


## An option that carries its own two sides: its name in bold ("Title") over them, the whole card the
## tap. paint_option marks the one picked. The caller names it.
static func option(title: String, sides: Control) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.least = 48.0
	b.inset(UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.Space.CLOSE)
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
## what it is set to now ("RowAnswer"), at full strength either way: he decides on it. A call set away
## from its default shows at a glance: icon and left edge in your club's ink and its answer in bold.
## `RowChanged` says it was changed at this break. `low` is the form that stands two to a row, the icon beside the label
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
	var _ink := UiKit.MUTED
	## The answer's words, and the size they stand at.
	var _said := ""
	var _answer_fs := 0

	## An answer of more letters than this is set at reading size, so it stays on its lines.
	const SHORT := 17
	## The tick that stands in place of the icon on a call changed at this break.
	const TICK := '<path d="M20 6 9 17l-5-5" />'

	## The call's pick now, the largest words on the tile; the players it names in their clubs' ink (`names`).
	func say(answer: String, names: Dictionary) -> void:
		_said = answer
		_size_answer()
		NameInk.set_line(_answer, answer, names)

	## The answer as large as it may be; a long one a size down where that keeps it on one line.
	func _size_answer() -> void:
		var fs := UiKit.NAME if _said.length() <= SHORT else UiKit.BODY
		var wide := func(at: int) -> float: return UiKit.BOLD.get_string_size(_said, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(at)).x + 2.0
		if _low and fs == UiKit.BODY and _answer.size.x > 1.0 and wide.call(fs) > _answer.size.x and wide.call(UiKit.SECONDARY) <= _answer.size.x:
			fs = UiKit.SECONDARY
		if fs == _answer_fs:
			return
		_answer_fs = fs
		for role in ["normal_font_size", "bold_font_size"]:
			UiKit.set_font_size(_answer, fs, role)

	## Ticks the call when its pick is not what it was when the break began.
	func mark(on: bool) -> void:
		if _changed.visible == on:
			return
		_changed.visible = on
		_set_pic(_ink)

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
		_label = UiKit.fit_line(PackedStringArray(what), UiKit.SECONDARY, UiKit.TEXT)
		_label.name = "RowLabel"
		_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_changed = UiKit.line("changed", UiKit.FINE, UiKit.label_ink(UiKit.SURFACE))
		_changed.name = "RowChanged"
		_changed.visible = false
		_answer = NameInk.rich(UiKit.NAME, UiKit.TEXT, true)
		_answer.name = "RowAnswer"
		_answer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_answer.resized.connect(_size_answer)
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
		var ink := UiKit.club_ink(club, UiKit.SURFACE if open else UiKit.PANEL_ALT) if club != "" else UiKit.TEXT
		# A call still where it starts is a quiet line on the page; one set away from it stands on our colour.
		var face := UiKit.SURFACE if open else (UiKit.tinted("card", ink) if away else UiKit.AUTO_COLOUR)
		dress(Color.TRANSPARENT, face,
				UiKit.GAP if _low else UiKit.Space.ROOM)
		# The words start at the same place with the edge and without it.
		inset(UiKit.Space.PAD if _low else UiKit.Space.LOOSE, UiKit.GAP if _low else UiKit.Space.ROOM,
				UiKit.Space.TIGHT if _low else UiKit.Space.CLOSE)
		_set_pic(ink if away else (UiKit.TEXT if open else UiKit.MUTED))

	func _set_pic(ink: Color) -> void:
		_ink = ink
		if _changed.visible:
			_pic.texture = StakeIcons.draw("call:tick", TICK, UiKit.px(int(_pic.get_meta("size"))), UiKit.TEXT, 3.0)
			return
		var shape := str(OF.get(str(_pic.get_meta("what")), OF["none"]))
		_pic.texture = StakeIcons.draw(shape if StakeIcons.LUCIDE.has(shape) else "call:" + shape,
				str(StakeIcons.LUCIDE.get(shape, SHAPES.get(shape, ""))), UiKit.px(int(_pic.get_meta("size"))), ink, 2.0)


## The calls' tiles in rows of one height, `columns` across, one left over across the whole width. Given
## more height than they need the rows grow into it, by `grow_most` at most, so a break fills its sheet
## instead of leaving a hole over its buttons.
class TileGrid extends Container:
	## The space between tiles.
	const GAP := 6.0
	## The most a row grows.
	var grow_most := 20.0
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

	## How tall every row is: as tall as the tallest tile.
	func _tall(rows: Array) -> float:
		var h := 0.0
		for r: Array in rows:
			for c: Control in r:
				h = maxf(h, c.get_combined_minimum_size().y)
		return h

	func _get_minimum_size() -> Vector2:
		var out := Vector2.ZERO
		var rows := _rows()
		for r: Array in rows:
			var w := 0.0
			for c: Control in r:
				w = maxf(w, c.get_combined_minimum_size().x)
			out.x = maxf(out.x, w * r.size() + GAP * (r.size() - 1))
		out.y = _tall(rows) * rows.size() + GAP * maxi(0, rows.size() - 1)
		return out

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var rows := _rows()
		if rows.is_empty():
			return
		var grow := clampf((size.y - get_combined_minimum_size().y) / float(rows.size()), 0.0, grow_most)
		var y := 0.0
		var h := _tall(rows) + grow
		for r: Array in rows:
			var w := (size.x - GAP * (r.size() - 1)) / float(r.size())
			for i in range(r.size()):
				fit_child_in_rect(r[i], Rect2((w + GAP) * i, y, w, h))
			y += h + GAP


## The game plan as a coach draws it on the board: the ground in white lines, our eighteen in our own
## colour, and what the plan's line says in arrows ("Go through the corridor."), nothing it does not
## say. It stands in the room left under the words of `over`, so it never pushes them, and draws
## nothing where there is too little.
class PlanBoard extends Control:
	## The least height worth drawing in, and the most the ground is wider than it is high.
	const LEAST := 100.0
	const WIDEST := 1.62
	## Our eighteen when every line is held, our goal at the left, back line first (-1 to 1 each way).
	const EVEN := [Vector2(-0.84, 0.0), Vector2(-0.67, -0.40), Vector2(-0.67, 0.40), Vector2(-0.42, -0.62),
			Vector2(-0.42, 0.0), Vector2(-0.42, 0.62), Vector2(0.0, -0.80), Vector2(0.0, 0.80), Vector2(-0.12, -0.27),
			Vector2(-0.12, 0.27), Vector2(0.13, -0.27), Vector2(0.13, 0.27), Vector2(0.42, -0.62), Vector2(0.42, 0.0),
			Vector2(0.42, 0.62), Vector2(0.67, -0.40), Vector2(0.67, 0.40), Vector2(0.84, 0.0)]
	## Where a plan takes them; a plan that is not here holds every line.
	const MEN := {
		"attacking": [Vector2(-0.84, 0.0), Vector2(-0.66, -0.34), Vector2(-0.66, 0.34), Vector2(-0.42, -0.40),
				Vector2(-0.50, 0.0), Vector2(-0.42, 0.40), Vector2(0.0, -0.62), Vector2(0.0, 0.62), Vector2(-0.16, -0.34),
				Vector2(-0.16, 0.34), Vector2(0.14, -0.34), Vector2(0.14, 0.34), Vector2(0.40, -0.40), Vector2(0.36, 0.0),
				Vector2(0.40, 0.40), Vector2(0.64, -0.34), Vector2(0.64, 0.34), Vector2(0.84, 0.0)],
		"defensive": [Vector2(-0.36, 0.0), Vector2(-0.14, -0.40), Vector2(-0.14, 0.40), Vector2(0.04, -0.74),
				Vector2(0.04, 0.0), Vector2(0.04, 0.74), Vector2(0.28, -0.74), Vector2(0.28, 0.74), Vector2(0.24, -0.38),
				Vector2(0.24, 0.38), Vector2(0.38, -0.16), Vector2(0.38, 0.16), Vector2(0.52, -0.56), Vector2(0.58, 0.0),
				Vector2(0.52, 0.56), Vector2(0.73, -0.36), Vector2(0.73, 0.36), Vector2(0.86, 0.0)],
		"contest": [Vector2(-0.80, 0.0), Vector2(-0.58, -0.36), Vector2(-0.58, 0.36), Vector2(-0.34, -0.46),
				Vector2(-0.30, 0.0), Vector2(-0.34, 0.46), Vector2(-0.10, -0.52), Vector2(-0.10, 0.52), Vector2(-0.15, -0.21),
				Vector2(-0.15, 0.21), Vector2(0.15, -0.21), Vector2(0.15, 0.21), Vector2(0.16, -0.52), Vector2(0.30, 0.0),
				Vector2(0.16, 0.52), Vector2(0.56, -0.36), Vector2(0.56, 0.36), Vector2(0.80, 0.0)],
	}
	## The plan's idea as arrows, each [from, to].
	const ARROWS := {
		"balanced": [[Vector2(-0.24, -0.52), Vector2(0.24, -0.52)], [Vector2(-0.24, 0.0), Vector2(0.24, 0.0)],
				[Vector2(-0.24, 0.52), Vector2(0.24, 0.52)]],
		"defensive": [[Vector2(0.10, -0.60), Vector2(0.42, -0.53)], [Vector2(0.11, 0.0), Vector2(0.48, 0.0)],
				[Vector2(0.10, 0.60), Vector2(0.42, 0.53)]],
		"contest": [[Vector2(-0.26, 0.0), Vector2(-0.07, 0.0)], [Vector2(0.26, 0.0), Vector2(0.07, 0.0)],
				[Vector2(0.02, -0.44), Vector2(0.0, -0.12)], [Vector2(0.02, 0.44), Vector2(0.0, 0.12)]],
		"controlled": [[Vector2(-0.80, -0.05), Vector2(-0.68, -0.33)], [Vector2(-0.63, -0.43), Vector2(-0.46, -0.60)],
				[Vector2(-0.38, -0.56), Vector2(-0.15, -0.32)], [Vector2(-0.10, -0.20), Vector2(0.10, 0.21)],
				[Vector2(0.17, 0.32), Vector2(0.38, 0.58)], [Vector2(0.47, 0.60), Vector2(0.63, 0.45)],
				[Vector2(0.70, 0.33), Vector2(0.81, 0.06)]],
	}

	## The plan drawn, the words it stands under, and our colour.
	var key := "balanced"
	var over: Control = null
	var ink := Color.WHITE
	## What _draw paints, in order: ["poly", points, colour], ["line", points, colour, width],
	## ["disc", at, radius, colour], ["word", at, text, size, colour, side (0 left, 1 right)].
	var _ops: Array = []
	var _was: Array = EVEN
	var _move := 1.0

	## Stands the board under `words`, our men in `ours`.
	func setup(words: Control, ours: Color) -> PlanBoard:
		name = "PlanBoard"
		over = words
		ink = ours
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.minimum_size_changed.connect(queue_redraw)
		resized.connect(queue_redraw)
		return self

	## Draws the plan `k`: our men walk from where they stood to where it wants them.
	func show_plan(k: String) -> void:
		k = MatchSim.plan_key(k)
		if k == key:
			return
		_was = _stand()
		key = k
		_move = 1.0
		if UiKit.motion_on() and is_visible_in_tree():
			_move = 0.0
			create_tween().tween_method(_walk, 0.0, 1.0, UiKit.Motion.DUR_BAR).set_trans(UiKit.Motion.TRANS_SETTLE) \
					.set_ease(UiKit.Motion.EASE_SETTLE)
		queue_redraw()

	func _walk(t: float) -> void:
		_move = t
		queue_redraw()

	## Where our eighteen stand now, part way between two plans while they walk.
	func _stand() -> Array:
		var to: Array = MEN.get(key, EVEN)
		var out: Array = []
		for i in to.size():
			out.append((_was[i] as Vector2).lerp(to[i], _move))
		return out

	## The room under the words, or no room at all.
	func room() -> Rect2:
		var top := 0.0
		if is_instance_valid(over):
			top = over.position.y + over.get_combined_minimum_size().y + UiKit.Space.LOOSE
		var r := Rect2(0.0, top, size.x, size.y - top - UiKit.GAP)
		return r if r.size.y >= LEAST else Rect2()

	func _draw() -> void:
		_ops = _marks(room())
		for o: Array in _ops:
			match str(o[0]):
				"poly": draw_colored_polygon(o[1], o[2])
				"line": draw_polyline(o[1], o[2], o[3], true)
				"disc": draw_circle(o[1], o[2], o[3], true, -1.0, true)
				"word":
					var w := UiKit.FONT.get_string_size(o[2], HORIZONTAL_ALIGNMENT_LEFT, -1, o[3]).x
					draw_string(UiKit.FONT, (o[1] as Vector2) - Vector2(w * int(o[5]), 0.0), o[2], HORIZONTAL_ALIGNMENT_LEFT, -1, o[3], o[4])

	## The whole drawing for the room `r`: the board, the ground, the plan's arrows, then the men.
	func _marks(r: Rect2) -> Array:
		if r.size.y <= 0.0:
			return []
		var out: Array = []
		var board := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		out.append(["poly", board, UiKit.INK])
		var half := (r.size - Vector2.ONE * 2.0 * UiKit.Space.PAD) * 0.5
		half.x = minf(half.x, half.y * WIDEST)
		var c := r.get_center()
		var at := func(u: Vector2) -> Vector2: return c + u * half
		var white := Color(UiKit.TEXT, 0.42)
		var edge := PackedVector2Array()
		for i in range(65):
			edge.append(c + Vector2(cos(TAU * i / 64.0), sin(TAU * i / 64.0)) * half)
		out.append(["poly", edge.slice(0, 64), Color(UiKit.TEXT, 0.045)])
		# A press locks the ball in their half: that half is lit.
		if key == "defensive":
			var lit := PackedVector2Array()
			for i in range(33):
				lit.append(c + Vector2(cos(-PI * 0.5 + PI * i / 32.0), sin(-PI * 0.5 + PI * i / 32.0)) * half)
			out.append(["poly", lit, Color(UiKit.HEAD, 0.13 * _move)])
		# Through the corridor: one broad way up the middle.
		if key == "attacking":
			var way := PackedVector2Array([at.call(Vector2(-0.60, -0.13)), at.call(Vector2(0.50, -0.13)), at.call(Vector2(0.50, -0.25)),
					at.call(Vector2(0.78, 0.0)), at.call(Vector2(0.50, 0.25)), at.call(Vector2(0.50, 0.13)), at.call(Vector2(-0.60, 0.13))])
			out.append(["poly", way, Color(UiKit.HEAD, 0.42 * _move)])
		out.append(["line", edge, white, 2.0])
		var sq := half.y * 0.36
		out.append(["line", PackedVector2Array([c + Vector2(-sq, -sq), c + Vector2(sq, -sq), c + Vector2(sq, sq), c + Vector2(-sq, sq),
				c + Vector2(-sq, -sq)]), white, 1.5])
		# The fifty-metre arcs and the goals at each end.
		for s: float in [-1.0, 1.0]:
			var arc := PackedVector2Array()
			for i in range(25):
				var a := lerpf(-1.05, 1.05, i / 24.0)
				var p: Vector2 = c + Vector2(s * half.x, 0.0) + Vector2(-s * cos(a), sin(a)) * half.x * 0.52
				var q: Vector2 = (p - c) / half
				if q.length_squared() < 1.0:
					arc.append(p)
			if arc.size() > 1:
				out.append(["line", arc, white, 1.5])
			for y: float in [-0.10, 0.10]:
				out.append(["disc", c + Vector2(s * half.x, y * half.y), 2.6, UiKit.TEXT])
		for a: Array in ARROWS.get(key, []):
			_arrow(out, at.call(a[0]), at.call(a[1]), Color(UiKit.HEAD, _move))
		if key == "contest":
			out.append(["disc", c, 5.0, Color(UiKit.HEAD, _move)])
		var big := clampf(half.y * 0.062, 5.0, 9.0)
		for u: Vector2 in _stand():
			out.append(["disc", at.call(u), big + 1.5, UiKit.INK])
			out.append(["disc", at.call(u), big, ink])
		# Which way we kick, in the board's lower corners.
		var fs := UiKit.px(UiKit.FINE)
		var base := r.end.y - UiKit.Space.EASY
		if half.x + UiKit.px(60) < r.size.x * 0.5 or half.y > UiKit.px(70):
			out.append(["word", Vector2(r.position.x + UiKit.Space.ROOM, base), "Our goal", fs, UiKit.TEXT, 0])
			out.append(["word", Vector2(r.end.x - UiKit.Space.ROOM, base), "Their goal", fs, UiKit.TEXT, 1])
		return out

	## One arrow, a line with its head, from `a` to `b`.
	func _arrow(out: Array, a: Vector2, b: Vector2, col: Color) -> void:
		var way := (b - a).normalized()
		var side := Vector2(-way.y, way.x)
		var head := 9.0
		out.append(["line", PackedVector2Array([a, b - way * head * 0.8]), col, 3.0])
		out.append(["poly", PackedVector2Array([b, b - way * head + side * head * 0.62, b - way * head - side * head * 0.62]), col])
