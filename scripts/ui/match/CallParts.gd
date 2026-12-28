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


## One line of a call's side: the sentence with its figures in bold and its names in their clubs' ink ("Text")
## at size `fs`, and under it what it hangs on ("When").
static func effect(words: String, when: String, names: Dictionary, fs := UiKit.SECONDARY) -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.name = "Effect"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(sentence(words, names, fs))
	if when != "":
		var w := UiKit.lbl(when, UiKit.SECONDARY, UiKit.TEXT)
		w.name = "When"
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(w)
	return v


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
			col.add_child(effect(str(e[1]), str(e[2]), names, fs))


## A box for fill_stakes, named `node_name`, filled.
static func stakes(node_name: String, cols: Array, gc: Array, names: Dictionary, beside := true,
		fs := UiKit.SECONDARY, marks := true) -> BoxContainer:
	var box := BoxContainer.new()
	box.name = node_name
	fill_stakes(box, cols, gc, names, beside, fs, marks)
	return box


## The heads of a call's options, said once over them all: "Gain" and "Consequence" ("GainHead",
## "CostHead"), each where its column starts in them. Null where the two sides stand one under the
## other: there each card says it itself.
static func stake_heads() -> MarginContainer:
	if UiParts.one_column():
		return null
	var pad := MarginContainer.new()
	pad.name = "StakeHeads"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
## and under it GateOdds' own words in the bar's order (MomentGain, MomentBehind, MomentCost). The whole reads as before through the box's "plain" meta.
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
	# "72% goal, 19% behind" is two of the bar's parts; "50% it reaches him, then 64% goal" is one line for both.
	var says := []
	var gain := str(gc[0])
	var cut := gain.find(", ")
	if cut > 0 and gain.substr(cut + 2, 1).is_valid_int():
		says = [["MomentGain", gain.substr(0, cut)], ["MomentBehind", gain.substr(cut + 2)]]
	else:
		says = [["MomentGain", gain]]
	says.append(["MomentCost", str(gc[1])])
	var words := HFlowContainer.new()
	words.name = "OddsWords"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	words.add_theme_constant_override("v_separation", UiKit.Space.THIN)
	for s in says:
		var one := UiKit.hbox(UiKit.Space.CLOSE)
		one.name = str(s[0])
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


## An option that carries its own two sides: its name in bold ("Title") over them, a thin rule on top, the
## whole width the tap. paint_option marks the one picked. The caller names it.
static func option(title: String, sides: Control) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.least = 48.0
	b.inset(0, 0, UiKit.GAP)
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


## The tick beside the option that is picked.
const TICK := '<path d="M20 6 9 17l-5-5" />'


## Marks an option of a flat list picked or not ("picked"): a tick at its right end and its name in our ink.
## Every option's words stay at full strength: each is one he could take.
static func paint_option(b: Button, on: bool) -> void:
	Flat.bare(b)
	b.set_meta("picked", on)
	if not b.has_meta("ruled"):
		b.set_meta("ruled", true)
		b.draw.connect(func() -> void: b.draw_rect(Rect2(0, 0, b.size.x, 1), UiKit.LINE))
	var title := b.find_child("Title", true, false) as Label
	if title != null:
		title.add_theme_color_override("font_color", UiKit.label_ink() if on else UiKit.TEXT)
	var tick := b.find_child("OptionTick", true, false) as TextureRect
	if tick == null and on:
		tick = _tick()
		if b is UiParts.RowButton:
			(b as UiParts.RowButton).row.add_child(tick)
		else:
			b.add_child(tick)
			tick.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	if tick != null:
		tick.visible = on


## The tick itself, in our ink.
static func _tick() -> TextureRect:
	var t := TextureRect.new()
	t.name = "OptionTick"
	t.texture = StakeIcons.draw("call:tick", TICK, UiKit.px(UiKit.NAME), UiKit.label_ink(), 3.0)
	t.custom_minimum_size = Vector2.ONE * float(UiKit.px(UiKit.NAME))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Marks one of a few short choices (the five game plans) picked or not ("picked"), as the pages' tabs are
## marked: words over a thin line, the picked one's thick and in our ink.
static func paint_word(b: Button, on: bool) -> void:
	Flat.bare(b)
	b.set_meta("picked", on)
	var corner := b.get_node_or_null("ChoiceTick") as Control
	if corner != null:
		corner.visible = false
	if not b.has_meta("ruled"):
		b.set_meta("ruled", true)
		b.draw.connect(func() -> void: Flat.underline(b, bool(b.get_meta("picked"))))
	b.queue_redraw()


## How a flat button is drawn: no face of its own, a line along its foot.
class Flat:
	## A button with no face of its own: it lifts a little under a pointer and sinks under a finger.
	static func bare(b: Button) -> void:
		var clear := UiKit.style(Color.TRANSPARENT, 0, 0)
		clear.set_border_width_all(0)
		for state in ["normal", "disabled", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, clear)
		for state in [["hover", 0.05], ["pressed", 0.09], ["hover_pressed", 0.09]]:
			var lit := clear.duplicate() as StyleBoxFlat
			lit.bg_color = Color(UiKit.TEXT, float(state[1]))
			b.add_theme_stylebox_override(str(state[0]), lit)
		b.add_theme_stylebox_override("focus", UiKit.focus_ring())
		for ink in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(ink, UiKit.TEXT)

	## The line along the foot of a tab or a short choice, thick and in our ink under the one that is `on`.
	static func underline(b: Control, on: bool) -> void:
		var tall := 3.0 if on else 1.0
		b.draw_rect(Rect2(0, b.size.y - tall, b.size.x, tall), UiKit.label_ink() if on else UiKit.LINE)


## One call on the break as a line of a flat list, the whole line the tap: what the call is ("RowLabel") and
## close beside it what it is set to now ("RowAnswer"). `RowChanged` says it was changed at this break.
## The other forms put the answer under the label: STACKED two to a row where larger text leaves a line no
## room, TAB for the parts of one call, the open one underlined.
class Tile extends UiParts.RowButton:
	## The forms.
	enum Form { LINE, STACKED, TAB }
	## The call ("plan", "tag"...).
	var kind := ""
	var _form := Form.LINE
	var _label: Label
	var _answer: RichTextLabel
	var _changed: Label
	## The way in at the end of a line.
	var _go: Control
	## Whether every line has its way in, or only the one that is open.
	var _always := true
	var _open := false
	## The answer's words, and the size they stand at.
	var _said := ""
	var _answer_fs := 0

	## The call's pick now, the players it names in their clubs' ink (`names`).
	func say(answer: String, names: Dictionary) -> void:
		_said = answer
		_size_answer()
		NameInk.set_line(_answer, answer, names)

	## The answer at reading size, a size down where that keeps it on one line.
	func _size_answer() -> void:
		var wide := func(at: int) -> float: return UiKit.BOLD.get_string_size(_said, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(at)).x + 2.0
		var fs := UiKit.BODY
		if _answer.size.x > 1.0 and wide.call(fs) > _answer.size.x and wide.call(UiKit.SECONDARY) <= _answer.size.x:
			fs = UiKit.SECONDARY
		if fs == _answer_fs:
			return
		_answer_fs = fs
		for role in ["normal_font_size", "bold_font_size"]:
			UiKit.set_font_size(_answer, fs, role)

	## Says the call was changed when its pick is not what it was when the break began.
	func mark(on: bool) -> void:
		_changed.visible = on
		_show_way()

	## The width the label asks for, so a list's answers start level.
	func label_width() -> float:
		return ceilf(UiKit.FONT.get_string_size((_label as UiKit.FitLine).choices[0], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x) + 1.0

	## Whether the answer stands beside the label.
	func in_line() -> bool:
		return _form == Form.LINE

	## How wide the label stands now.
	func label_stands() -> float:
		return _label.custom_minimum_size.x

	## Stands the label `w` wide.
	func stand_label(w: float) -> void:
		_label.custom_minimum_size.x = w

	## Sets the line up for the call `key`, labelled `what` (its forms, longest first).
	func setup(key: String, what: Array, form := Form.LINE) -> Tile:
		kind = key
		_form = form
		name = "CallRow_" + key
		least = 44.0
		var line := form == Form.LINE
		(row.get_parent() as BoxContainer).add_theme_constant_override("separation", UiKit.Space.HAIR)
		row.add_theme_constant_override("separation", UiKit.Space.PAD if line else UiKit.Space.CLOSE)
		Flat.bare(self)
		inset(0, 0, UiKit.Space.THIN if line else UiKit.Space.TIGHT)
		_label = UiKit.fit_line(PackedStringArray(what), UiKit.BODY if line else UiKit.SECONDARY, UiKit.TEXT)
		_label.name = "RowLabel"
		_changed = UiKit.line("changed", UiKit.SECONDARY, UiKit.TEXT)
		_changed.name = "RowChanged"
		_changed.visible = false
		_answer = NameInk.rich(UiKit.BODY, UiKit.TEXT, true)
		_answer.name = "RowAnswer"
		_answer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_answer.resized.connect(_size_answer)
		row.add_child(_label)
		if line:
			for part: Control in [_label, _answer, _changed]:
				part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			# Its own width only, so the answer stands close beside it.
			_label.size_flags_horizontal = Control.SIZE_FILL
			stand_label(label_width())
			row.add_child(_answer)
			row.add_child(_changed)
			_go = UiKit.chevron()
			row.add_child(_go)
			row.sort_children.connect(_level_words)
		else:
			_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(_changed)
			under(_answer)
		for n in find_children("*", "Control", true, false):
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_meta("answer", _answer)
		set_meta("changed", _changed)
		UiKit.feel(self, "soft")
		return self

	## Stands the answer, and the word "changed", on the label's own baseline. An answer of two lines keeps the
	## middle of the row.
	func _level_words() -> void:
		var line := _label.position.y + _label.get_theme_font("font").get_ascent(_label.get_theme_font_size("font_size"))
		if _answer.get_line_count() < 2:
			var up := UiKit.BOLD.get_ascent(_answer.get_theme_font_size("bold_font_size"))
			_answer.position.y = roundf(line - up - _answer.get_line_offset(0))
		_changed.position.y = roundf(line - _changed.get_theme_font("font").get_ascent(_changed.get_theme_font_size("font_size")))

	## `open`: a PC shows its choices beside the list, or it is the tab in front.
	func paint(open := false) -> void:
		_open = open
		_show_way()
		queue_redraw()

	## Only the call that is open has its way in: a PC shows its choices beside it.
	func beside() -> void:
		_always = false
		_show_way()

	## The word "changed" stands where the way in does.
	func _show_way() -> void:
		if _go != null:
			_go.visible = not _changed.visible and (_always or _open)

	func _draw() -> void:
		if _form == Form.TAB:
			Flat.underline(self, _open)
			return
		draw_rect(Rect2(0, 0, size.x, 1), UiKit.LINE)
		if _open:
			Flat.underline(self, true)


## The calls in rows of one height, `columns` across, one left over across the whole width. Given
## more height than they need the rows grow into it, by `grow_most` at most, so a break fills its sheet
## instead of leaving a hole over its buttons.
class TileGrid extends Container:
	## The space between columns; the rows stand against each other, a thin rule between them.
	const GAP := float(UiKit.Space.PAD)
	## The most a row grows.
	var grow_most := 12.0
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
		out.y = _tall(rows) * rows.size()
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
			y += h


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

	## The whole drawing for the room `r`: the ground, the plan's arrows, then the men.
	func _marks(r: Rect2) -> Array:
		if r.size.y <= 0.0:
			return []
		var out: Array = []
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
