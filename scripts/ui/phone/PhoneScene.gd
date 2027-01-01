extends Control
## The coach's phone (TODO row 153): a lock screen when someone has texted, a home screen, Messages
## and one person's texts with the replies you can pick. What is said and what it does is
## PhoneTexts.gd; how it is drawn is PhoneKit.gd. Social and Photos are still to come.
## On a phone it is the whole screen; on a PC it is a handset in front of your club's backdrop.
## Reached from the top bar of the hub, the pre-season and the off-season (PhoneKit.entry). Back goes
## one screen back on the phone, then to the screen you came from.

const Kit := preload("res://scripts/ui/phone/PhoneKit.gd")
## The handset on a PC: its screen's width, the most it is tall, and the body round it.
const HANDSET := Vector2(410, 860)
const BODY := 11
## New texts shown on the lock screen.
const ON_LOCK := 3
## The most lines of a text shown there.
const NOTICE_LINES := 3
## Seconds he takes to type his answer.
const TYPING := 1.0

## The screen showing: lock, home, messages or chat.
var _page := "home"
## Whose texts are open.
var _who := ""
## The phone's screen.
var _glass: Control
## The wallpaper, drawn once for the visit.
var _wall: Texture2D
## True while he types his answer to you.
var _typing := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	_page = "lock" if PhoneTexts.unread(GameState) > 0 else "home"
	get_viewport().size_changed.connect(_build)
	_build()
	_draw_wall()


## One step back on the phone. False when it is time to put it away.
func handle_back() -> bool:
	match _page:
		"chat":
			_go("messages")
		"messages":
			_go("home")
		_:
			return false
	return true


func _go(page: String, who := "") -> void:
	_page = page
	_who = who
	_typing = false
	if page == "chat":
		PhoneTexts.opened(GameState, who)
	_build()


# ---------------------------------------------------------------------------
# The phone itself
# ---------------------------------------------------------------------------

func _build() -> void:
	if not is_inside_tree():
		return
	UiKit.clear(self)
	if ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self)):
		_handset()
	else:
		_glass = Control.new()
		_glass.name = "Glass"
		_glass.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_glass)
	var page := ColorRect.new()
	page.color = Kit.PAGE
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glass.add_child(page)
	match _page:
		"lock":
			_lock()
		"home":
			_home()
		"messages":
			_messages()
		"chat":
			_chat()


## A PC: the handset in the middle, and the game's own Back over it.
func _handset() -> void:
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	var v := UiKit.vbox(UiKit.Space.ROOM)
	margin.add_child(v)
	v.add_child(UiKit.top_bar("Phone", true, null, handle_back))
	var mid := CenterContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(mid)
	var tall := minf(HANDSET.y, UiKit.view_height(self) - 24.0 - 56.0 - 2.0 * BODY - 10.0)
	var body := Kit.box(Color("08080a"), 54, Vector4(BODY, BODY, BODY, BODY), Color("5c5a62"))
	mid.add_child(body)
	var glass := Panel.new()
	glass.name = "Glass"
	glass.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	glass.custom_minimum_size = Vector2(HANDSET.x, tall)
	glass.add_theme_stylebox_override("panel", Kit.shape(Kit.PAGE, 44))
	body.add_child(glass)
	_glass = glass


## How wide the phone's screen is.
func _wide() -> float:
	return HANDSET.x if ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self)) else UiKit.view_width(self)


## A screen's column, from the status line down. `over_wall`: it stands on the wallpaper.
func _column(over_wall := false) -> VBoxContainer:
	if over_wall:
		var art := TextureRect.new()
		art.name = "Wallpaper"
		art.texture = _wall
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		_glass.add_child(art)
		_shade(0.0, 0.34, 0.66, 0.0)
		_shade(0.6, 1.0, 0.0, 0.74)
	var hold := MarginContainer.new()
	hold.set_anchors_preset(Control.PRESET_FULL_RECT)
	var safe := ScreenLayout.safe_insets() if not _glass is Panel else Vector4.ZERO
	for side in [["left", safe.x], ["top", safe.y], ["right", safe.z], ["bottom", safe.w]]:
		hold.add_theme_constant_override("margin_" + str(side[0]), ceili(float(side[1])))
	_glass.add_child(hold)
	var v := UiKit.vbox(0)
	hold.add_child(v)
	var line := UiKit.hbox(UiKit.Space.CLOSE)
	line.add_child(Kit.words(_clock(), UiKit.FINE, Kit.INK, 600))
	line.add_child(Kit.icon("signal", 16, Kit.INK, 2.4))
	line.add_child(Kit.icon("wifi", 16, Kit.INK, 2.4))
	line.add_child(Kit.icon("battery", 22, Kit.INK, 1.9))
	v.add_child(_inset(line, UiKit.Space.GUTTER, UiKit.Space.ROOM, UiKit.Space.GUTTER, UiKit.Space.CLOSE))
	return v


## Darkens the wallpaper between two heights (shares of the screen), so words on it read.
func _shade(top: float, bottom: float, from: float, into: float) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.02, 0.06, from))
	g.set_color(1, Color(0.03, 0.02, 0.06, into))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.anchor_right = 1.0
	r.anchor_top = top
	r.anchor_bottom = bottom
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.add_child(r)


func _inset(c: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_right", right)
	m.add_theme_constant_override("margin_bottom", bottom)
	m.add_child(c)
	return m


func _push() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


## The bar at the foot: tap it for the home screen.
func _foot(v: VBoxContainer) -> void:
	var bar := Kit.box(Color(1, 1, 1, 0.85), 3)
	bar.custom_minimum_size = Vector2(128, 5)
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.custom_minimum_size.y = 30
	mid.add_child(bar)
	v.add_child(Kit.tappable(mid, 0, func(): _go("home"), "PhoneHomeBar"))


## Puts the phone away: the way out on a phone, where it fills the screen.
func _away(v: VBoxContainer) -> void:
	var l := Kit.words("Put the phone away", UiKit.BODY, Kit.INK, 600)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := Kit.box(Color(0.16, 0.14, 0.2, 0.8), 22, Vector4(16, 12, 16, 13))
	b.add_child(l)
	v.add_child(_inset(Kit.tappable(b, 22, func(): Router.back(), "PhoneAway"), UiKit.Space.COLUMN, UiKit.Space.ROOM, UiKit.Space.COLUMN, UiKit.Space.CLOSE))


## The time where the player is.
func _clock() -> String:
	var t := Time.get_time_dict_from_system()
	var h := int(t["hour"]) % 12
	return "%d:%02d" % [12 if h == 0 else h, int(t["minute"])]


## When it is in the career.
func _today() -> String:
	return "%s, %d" % [PhoneTexts._when(GameState), GameState.season_year]


# ---------------------------------------------------------------------------
# Lock and home
# ---------------------------------------------------------------------------

## The time, and who has texted. Tap a text to open it, or anywhere else for the home screen.
func _lock() -> void:
	var v := _column(true)
	var top := UiKit.vbox(0)
	for row in [[_today(), UiKit.NAME, 500], [_clock(), UiKit.HERO, 700]]:
		var l := Kit.words(str(row[0]), int(row[1]), Kit.INK, int(row[2]))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top.add_child(l)
	var clear := Kit.tappable(_inset(top, 0, UiKit.Space.SPREAD, 0, 0), 0, func(): _go("home"), "PhoneUnlock")
	clear.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(clear)
	var list := UiKit.vbox(UiKit.Space.PAD)
	var new := PhoneTexts.threads(GameState).filter(func(r): return bool(r[1]["new"]))
	var room := ON_LOCK if UiKit.view_height(self) >= 700.0 or _glass is Panel else ON_LOCK - 1
	for r in new.slice(0, room):
		list.add_child(_notice(str(r[0]), r[1]))
	if new.size() > room:
		var more := new.size() - room
		var l := Kit.words("%d more %s texted you" % [more, "person has" if more == 1 else "people have"], UiKit.FINE, Kit.INK, 500)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(l)
	v.add_child(_inset(list, UiKit.Space.PAD, 0, UiKit.Space.PAD, 0))
	_away(v)
	_foot(v)


## One text on the lock screen.
func _notice(who: String, t: Dictionary) -> Control:
	var c := Kit.box(Color(0.11, 0.1, 0.15, 0.9), 22, Vector4(13, 11, 15, 13))
	var h := UiKit.hbox(UiKit.Space.PAD)
	c.add_child(h)
	h.add_child(Kit.texts_app(42))
	var w := UiKit.vbox(1)
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(w)
	w.add_child(Kit.words(str(t["name"]), UiKit.BODY, Kit.INK, 700))
	var said := Kit.words(_latest(t), UiKit.SECONDARY, Color("ececf1"))
	said.max_lines_visible = NOTICE_LINES
	said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	w.add_child(said)
	return Kit.tappable(c, 22, func(): _go("chat", who), "PhoneNotice_" + who.replace(":", "_"))


## The last thing said in a thread.
func _latest(t: Dictionary) -> String:
	var msgs: Array = t["msgs"]
	return "" if msgs.is_empty() else ("You: " if bool(msgs[-1]["me"]) else "") + str(msgs[-1]["t"])


func _home() -> void:
	var v := _column(true)
	var top := UiKit.vbox(0)
	top.add_child(Kit.words(_clock(), UiKit.HERO, Kit.INK, 700))
	top.add_child(Kit.words(_today(), UiKit.NAME, Kit.INK, 500))
	v.add_child(_inset(top, UiKit.Space.SPREAD, UiKit.Space.GUTTER, UiKit.Space.SPREAD, 0))
	v.add_child(_push())
	var dock := Kit.box(Color(0.16, 0.14, 0.22, 0.78), 34, Vector4(8, 14, 8, 10))
	dock.add_child(_app_button())
	v.add_child(_inset(dock, UiKit.Space.LOOSE, 0, UiKit.Space.LOOSE, 0))
	_away(v)
	_foot(v)


## Messages on the home screen, with how many people have texted you.
func _app_button() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.custom_minimum_size = Vector2(74, 78)
	hold.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var i := Kit.texts_app(74)
	i.position = Vector2(0, 4)
	hold.add_child(i)
	var n := PhoneTexts.unread(GameState)
	if n > 0:
		var d := Kit.disc(Kit.BADGE, 26, Kit.words(str(n), UiKit.FINE, Kit.INK, 700, false))
		d.position = Vector2(57, -5)
		hold.add_child(d)
	v.add_child(hold)
	var l := Kit.words("Messages", UiKit.FINE, Kit.INK, 600)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return Kit.tappable(v, 24, func(): _go("messages"), "PhoneMessages")


# ---------------------------------------------------------------------------
# Messages
# ---------------------------------------------------------------------------

func _messages() -> void:
	var v := _column()
	v.add_child(_inset(Kit.words("Messages", UiKit.RATING, Kit.INK, 700), UiKit.Space.WIDE, UiKit.Space.CLOSE, UiKit.Space.WIDE, UiKit.Space.PAD))
	var rows := PhoneTexts.threads(GameState)
	if rows.is_empty():
		v.add_child(_inset(Kit.words("Nobody has texted you yet. Coaches, player managers and journalists will text you when they have something to say.",
				UiKit.BODY, Kit.QUIET), UiKit.Space.WIDE, 0, UiKit.Space.WIDE, 0))
		v.add_child(_push())
	else:
		var list := UiKit.vbox(0)
		for r in rows:
			list.add_child(_row(str(r[0]), r[1]))
		v.add_child(UiKit.scroll(list, Kit.PAGE))
	_foot(v)


## One person in the list: his picture, his name, who he is, when he wrote and what he said last.
func _row(who: String, t: Dictionary) -> Control:
	var new := bool(t["new"])
	var h := UiKit.hbox(UiKit.Space.PAD)
	h.add_child(Kit.picture(who, str(t["name"]), str(t.get("club", "")), 52.0))
	var w := UiKit.vbox(0)
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(w)
	var top := UiKit.hbox(UiKit.GAP)
	top.add_child(Kit.words(str(t["name"]), UiKit.BODY, Kit.INK, 700))
	var when := Kit.words(_stamp(t["msgs"][-1]), UiKit.FINE, Kit.LINK if new else Kit.QUIET, 500, false)
	when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(when)
	w.add_child(top)
	w.add_child(Kit.words(str(t["role"]), UiKit.FINE, Kit.QUIET))
	var said := UiKit.hbox(UiKit.GAP)
	said.add_child(Kit.words(_latest(t), UiKit.BODY, Kit.INK if new else Color("c4c4cc"), 600 if new else 400))
	if new:
		var dot := Kit.box(Kit.LINK, 5)
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		said.add_child(dot)
	w.add_child(said)
	return Kit.tappable(_inset(h, UiKit.Space.COLUMN, UiKit.Space.EASY, UiKit.Space.COLUMN, UiKit.Space.ROOM), 0,
			func(): _go("chat", who), "PhoneThread_" + who.replace(":", "_"))


## When a message was sent: this season's by its week alone.
func _stamp(m: Dictionary) -> String:
	return str(m["w"]) if int(m["y"]) == GameState.season_year else "%s %d" % [str(m["w"]), int(m["y"])]


## One person's texts, the newest at the foot, and what you can say back.
func _chat() -> void:
	var t := PhoneTexts.thread(GameState, _who)
	if t.is_empty():
		_go("messages")
		return
	var v := _column()
	var top := UiKit.hbox(UiKit.GAP)
	var arrow := CenterContainer.new()
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.custom_minimum_size = Vector2(44, 48)
	arrow.add_child(Kit.icon("back", 28, Kit.LINK, 2.4))
	var back := Kit.tappable(arrow, 12, func(): _go("messages"), "PhoneBack")
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(back)
	var pic := Kit.picture(_who, str(t["name"]), str(t.get("club", "")), 42.0)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(pic)
	var w := UiKit.vbox(0)
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.add_child(Kit.words(str(t["name"]), UiKit.BODY, Kit.INK, 700))
	w.add_child(Kit.words(str(t["role"]), UiKit.FINE, Kit.QUIET))
	top.add_child(w)
	v.add_child(_inset(top, UiKit.Space.CLOSE, UiKit.Space.SLIM, UiKit.Space.COLUMN, UiKit.Space.CLOSE))
	var rule := ColorRect.new()
	rule.color = Kit.RULE
	rule.custom_minimum_size.y = 1
	v.add_child(rule)
	var talk := UiKit.vbox(UiKit.Space.TIGHT)
	talk.size_flags_vertical = Control.SIZE_EXPAND_FILL
	talk.add_child(_push())
	_bubbles(talk, t)
	var sc := UiKit.scroll(_inset(talk, UiKit.Space.PAD, UiKit.Space.PAD, UiKit.Space.PAD, UiKit.Space.PAD), Kit.PAGE)
	(sc.get_child(0) as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	_to_the_end(sc)
	_answers(v)
	_foot(v)


## Every message, a stamp wherever the week changes, his picture beside the last of each run.
func _bubbles(talk: VBoxContainer, t: Dictionary) -> void:
	var msgs: Array = (t["msgs"] as Array).duplicate()
	if _typing:
		msgs[-1] = {"me": false, "t": "...", "y": msgs[-1]["y"], "w": msgs[-1]["w"]}
	var stamp := ""
	for i in range(msgs.size()):
		var m: Dictionary = msgs[i]
		var now := _stamp(m)
		if now != stamp:
			stamp = now
			var l := Kit.words(now, UiKit.FINE, Kit.QUIET, 500)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			talk.add_child(_inset(l, 0, UiKit.Space.PAD, 0, UiKit.Space.TIGHT))
		var next: Dictionary = msgs[i + 1] if i + 1 < msgs.size() else {}
		var last: bool = next.is_empty() or bool(next["me"]) != bool(m["me"]) or _stamp(next) != now
		var face: Control = Kit.picture(_who, str(t["name"]), str(t.get("club", "")), 30.0) if last and not bool(m["me"]) else null
		talk.add_child(Kit.bubble(str(m["t"]), bool(m["me"]), last, face, _wide()))


## Shows the newest message once the page knows its height.
func _to_the_end(sc: ScrollContainer) -> void:
	for i in 2:
		await get_tree().process_frame
		if not is_instance_valid(sc):
			return
	sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)


## The replies, one tap each. Nothing when there is nothing to answer.
func _answers(v: VBoxContainer) -> void:
	var says := PhoneTexts.replies(GameState, _who)
	if says.is_empty() or _typing:
		return
	var tray := Kit.box(Color("17171b"), 0, Vector4(14, 11, 14, 8))
	tray.name = "PhoneReplies"
	var k := UiKit.vbox(UiKit.GAP)
	tray.add_child(k)
	k.add_child(Kit.words("Choose a reply", UiKit.FINE, Kit.QUIET, 500))
	for i in range(says.size()):
		var b := Kit.box(Color(0, 0, 0, 0), 22, Vector4(16, 12, 16, 13), Kit.MINE.lightened(0.25))
		b.add_child(Kit.words(str(says[i]), UiKit.BODY, Kit.PICK, 500))
		k.add_child(Kit.tappable(b, 22, _say.bind(i), "PhoneReply%d" % i))
	v.add_child(tray)


## You send a reply; he types for a moment, then answers.
func _say(i: int) -> void:
	if not PhoneTexts.reply(GameState, _who, i):
		return
	GameState.autosave()
	_typing = UiKit.motion_on()
	_build()
	if _typing:
		var who := _who
		await get_tree().create_timer(TYPING).timeout
		if is_inside_tree() and _typing and _page == "chat" and _who == who:
			_typing = false
			_build()


# ---------------------------------------------------------------------------
# The wallpaper
# ---------------------------------------------------------------------------

## One of your players taking a speccy over this week's opposition: the match's own close-up
## (BroadcastVignette), drawn once off the screen and kept as a picture.
func _draw_wall() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mine: Array = (GameState.season.lists.get(GameState.my_club, []) as Array).duplicate()
	if mine.is_empty():
		return
	mine.sort_custom(func(a, b): return Rating.ovr(a) > Rating.ovr(b))
	var vp := SubViewport.new()
	vp.size = Vector2i(780, 1688)
	vp.size_2d_override = Vector2i(390, 844)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var scene := BroadcastVignette.new()
	vp.add_child(scene)
	scene.size = Vector2(390, 844)
	scene.setup("speccy_front", {"kind": "mark", "side": 0, "num": int(mine[0].get("num", 1)), "player_id": str(mine[0]["id"]),
			"club": GameState.my_club, "q": 4}, {}, {"home": GameState.my_club, "away": _against()})
	scene.set_process(false)
	scene._t = 1.6
	scene.modulate.a = 1.0
	scene.queue_redraw()
	for i in 4:
		await get_tree().process_frame
		if not is_instance_valid(vp):
			return
	var shot := vp.get_texture().get_image()
	vp.queue_free()
	if shot == null or shot.is_empty():
		return
	# The close-up's own black bars stay off the phone.
	shot = shot.get_region(Rect2i(0, 165, 695, 1440))
	shot.generate_mipmaps()
	_wall = ImageTexture.create_from_image(shot)
	for art in find_children("Wallpaper", "TextureRect", true, false):
		(art as TextureRect).texture = _wall


## The club in the picture with yours: the next one you play, or the first rival there is.
func _against() -> String:
	var season: Season = GameState.season
	if season.round_index < season.fixture.size():
		for m in season.fixture[season.round_index]:
			if GameState.my_club in [str(m["home"]), str(m["away"])]:
				return str(m["away"]) if str(m["home"]) == GameState.my_club else str(m["home"])
	for code in season.lists:
		if str(code) != GameState.my_club:
			return str(code)
	return ""
