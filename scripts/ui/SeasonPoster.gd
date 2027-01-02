class_name SeasonPoster
extends Control
## A season you coached as a poster (director, 2027-01-01: he picked the look straight down on the
## players). Your men stand on a ground in the club's colour, late in the day, with the season's
## result painted on the turf. How close together they stand is how the year went: the premiers are
## one huddle, the last-placed side is scattered, every man alone. Nothing is drawn by hand for a
## club or a season: it is the match's own footballer (Oval3D), lit once and kept as a picture.
## Reads an almanac page (Almanac.season_entry); changes nothing.

## The poster's own size (px); it is drawn at this and shown at any other.
const SIZE := Vector2i(1080, 1620)
## The painted words' face, and the words' along the foot.
const PAINT := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const PLAIN := preload("res://assets/fonts/Barlow-SemiBold.ttf")
## A moment of a clip, as [clip, second, where ARMS puts his arms ("" leaves them)]. The premiers arm in arm for
## the song; on his feet, head down; done in: hands on knees, down on one knee or sat on the ground.
const SONG := [["idle", 0.0, "round"], ["idle", 5.0, "round"]]
const STAND := [["idle", 0.0, ""], ["tackle_B_lfoot_tacklee", 3.3, "down"], ["idle", 5.0, ""], ["tackle_L_lfoot_tacklee", 3.5, "down"],
		["tackle_B_lfoot_tackler", 3.8, "down"], ["tackle_R_lfoot_tackler", 4.2, "down"]]
const SPENT := [["tackle_L_rfoot_tackler", 4.0, "knees"], ["tackle_L_lfoot_tacklee", 2.9, "knees"], ["tackle_L_lfoot_tacklee", 2.5, "rest"],
		["ground_ball_01", 0.3, "knees"]]
## Which way an upper arm and a forearm go, out from his side, up and ahead of him: round the men beside him, at
## his sides, hands on his knees, or a forearm rested on the knee he has up.
const ARMS := {
	"round": [Vector3(0.93, -0.14, -0.2), Vector3(0.9, -0.1, 0.34)],
	"down": [Vector3(0.22, -0.97, 0.02), Vector3(0.02, -0.97, 0.2)],
	"knees": [Vector3(0.28, -0.92, 0.1), Vector3(-0.12, -0.95, 0.15)],
	"rest": [Vector3(0.16, -0.72, 0.62), Vector3(-0.25, -0.3, 0.88)],
}
## How each way a season can end is drawn: how many men, in how many bunches, how far apart the men of a
## bunch stand (m), how much of the club's colour is left in the ground (0 to 1), and the sun: how high
## (degrees), where from (degrees clockwise from the top), how strong and what colour, and the sky's light.
const ENDS := {
	"flag": {"men": 23, "bunches": 1, "gap": 0.95, "colour": 1.0, "sun": [46.0, 34.0, 1.15, "fff1de"], "sky": ["dfe2f0", 0.46]},
	"runner_up": {"men": 18, "bunches": 3, "gap": 1.3, "colour": 0.8, "sun": [12.0, 320.0, 2.5, "ffcfa0"], "sky": ["8f95d0", 0.42]},
	"late": {"men": 17, "bunches": 5, "gap": 1.55, "colour": 0.62, "sun": [15.0, 318.0, 2.2, "ffd9b0"], "sky": ["98a4cc", 0.44]},
	"early": {"men": 15, "bunches": 7, "gap": 1.8, "colour": 0.48, "sun": [17.0, 318.0, 1.9, "fff0dc"], "sky": ["a2b2cc", 0.48]},
	"missed": {"men": 13, "bunches": 9, "gap": 2.1, "colour": 0.3, "sun": [19.0, 318.0, 1.9, "f2f0ee"], "sky": ["a9b6c8", 0.62]},
	"last": {"men": 11, "bunches": 11, "gap": 1.9, "colour": 0.14, "sun": [18.0, 318.0, 1.7, "dfe6f4"], "sky": ["9fb0c4", 0.64]},
}
## How bright the whole picture is taken.
const EXPOSURE := 0.78
## How light a man's skin is drawn at most (its luminance): a low sun full on a fair arm came out flat white.
const SKIN_MOST := 0.088
## The ground of a season with nothing left in it.
const DRAINED := Color("85836f")
## The ground of a club in black and white.
const BLACK_WHITE := Color("4b555c")

## The widest the painted words run (m), and the tallest they stand; where their foot is on the ground.
const WORDS_W := 17.2
## Where the premiers' name plate starts (px down the poster), and how wide their word runs on it.
const PLATE_TOP := 1010.0
const WORD_ON_PLATE := 904.0
const WORDS_TALL := 8.4
const WORDS_FOOT := 5.25
## The middle of the premiers' ring and how wide it is (m), and how far up and down the ground the bunches
## stand otherwise (m, up the poster is minus).
const HUDDLE := Vector2(0.0, -0.35)
const RING := 3.6
const FIELD := Rect2(-7.0, -10.9, 14.0, 17.4)
## How much bigger than life the men stand against the words, and the premiers; how far round the huddle no
## paper lies (m).
const TALLER := 1.4
const PREMIERS_TALLER := 2.0
const CLEAR := 4.5
## The jumper under the premiers: the metres half a chest covers across the poster and down it, and where its
## shoulder is.
const CHEST := Vector2(8.7, 6.2)
const SHOULDER := -14.1
## How far off the grandstand stands toward the sun, and how near the middle its shadow comes (m).
const STAND_AT := 30.0
const STAND_EDGE := 10.5
## The render layer only the men are on.
const MEN_LAYER := 1 << 9
## The joints that can be the lowest of a man, whatever he is doing.
const GROUNDED := ["ball_l", "ball_r", "foot_l", "foot_r", "calf_l", "calf_r", "pelvis", "hand_l", "hand_r",
		"lowerarm_l", "lowerarm_r", "upperarm_l", "upperarm_r", "head"]
## A test's own: the posters' places are there without the footballers.
static var stand_in := false

## The page it is drawn from.
var entry := {}
## The picture once it is drawn.
var picture: Texture2D
var _view: SubViewport


## How the page's season ended, as a key of ENDS.
static func ending(e: Dictionary) -> String:
	if bool(e.get("flag", false)):
		return "flag"
	if str(e.get("runner_up", "")) != "" and str(e.get("runner_up", "")) == str(e.get("club", "")):
		return "runner_up"
	match str(e.get("finals_tag", "")).left(2):
		"PF", "SF":
			return "late"
		"QF", "EF", "WC":
			return "early"
	var place := int(e.get("ladder", 0))
	return "last" if place > 0 and place >= int(e.get("of", 99)) else "missed"


## The words painted on the ground.
static func painted(e: Dictionary) -> String:
	match ending(e):
		"flag":
			return "PREMIERS"
		"runner_up":
			return "RUNNERS-UP"
		"late", "early":
			return "FINALS"
		"last":
			return "LAST"
	return GameState.ordinal(int(e.get("ladder", 0))).to_upper()


## The lines at the foot: what was won and lost, how it ended, and who coached.
static func lines(e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if e.has("w"):
		var w := int(e["w"])
		var d := int(e.get("d", 0))
		var said := "We won %d game%s and lost %d" % [w, "" if w == 1 else "s", int(e.get("l", 0))]
		if d > 0:
			said = "We won %d game%s, lost %d and drew %d" % [w, "" if w == 1 else "s", int(e.get("l", 0)), d]
		# The ladder's games only: a finals side played more.
		out.append(said + ("." if str(e.get("finals_tag", "")) == "" else " before the finals."))
	var kept: Dictionary = e.get(SeasonPosters.KEY, {})
	var how := str(kept.get("how", SeasonPosters.how(e, {})))
	if how != "":
		out.append(how)
	var coach := str(kept.get("coach", ""))
	if coach != "":
		out.append("Coach: " + coach)
	return out


## The ground's colour: the club's own, drained toward grey as the season got worse. A club whose guernsey is
## that colour too has it deep, or in orange its black, so that its men show on it.
static func ground_colour(club: String, share: float) -> Color:
	for own: Color in GameDB.club_colours(club):
		# Its first real colour: a black or a white is no ground.
		if own.ok_hsl_s > 0.2 and own.ok_hsl_l > 0.1 and own.ok_hsl_l < 0.93:
			# A yellow any darker is a brown, and a brown any lighter an orange.
			var warm := own.ok_hsl_h > 0.08 and own.ok_hsl_h < 0.17
			var yellow := own.ok_hsl_h >= 0.17 and own.ok_hsl_h < 0.32
			var light := clampf(own.ok_hsl_l, 0.26 if warm else 0.32, 0.74 if yellow else 0.56)
			if own.ok_hsl_l > 0.25 and worn_in(club, own):
				if own.ok_hsl_h > 0.1 and own.ok_hsl_h < 0.17:
					return DRAINED.lerp(BLACK_WHITE, share)
				light = 0.25
				# A red this deep turns to rust unless it leans from orange.
				if own.ok_hsl_h > 0.05 and own.ok_hsl_h <= 0.1:
					own.ok_hsl_h = 0.05
			return DRAINED.lerp(Color.from_ok_hsl(own.ok_hsl_h, minf(own.ok_hsl_s, 0.82), light), share)
	return DRAINED.lerp(BLACK_WHITE, share)


## Whether the club's guernsey of today is mostly in a colour.
static func worn_in(club: String, colour: Color) -> bool:
	var g := GameDB.club_guernsey(club)
	var c: Color = (g.get("today", {}) as Dictionary).get("colours", [g["base"]])[0]
	return c.ok_hsl_s > 0.25 and absf(c.ok_hsl_h - colour.ok_hsl_h) < 0.05 and absf(c.ok_hsl_l - colour.ok_hsl_l) < 0.2


## A guernsey's material with its darkest colours lifted until they show what they are from this far up.
static func _bright(kit: ShaderMaterial, club: String) -> ShaderMaterial:
	var own: Color = GameDB.club_colours(club)[0]
	for key in ["kit_base", "kit_pattern", "kit_pattern2", "kit_pattern3", "kit_colours"]:
		var worn: Variant = kit.get_shader_parameter(key)
		if worn == null:
			continue
		var lifted := []
		for c: Color in worn:
			if c.a > 0.0 and c.ok_hsl_l < 0.36 and c.ok_hsl_s < 0.5 and own.ok_hsl_s > 0.5 and own.ok_hsl_l < 0.3 \
					and (c.ok_hsl_s < 0.2 or absf(c.ok_hsl_h - own.ok_hsl_h) < 0.1):
				# A photo's near black is the club's own navy or purple.
				c = Color.from_ok_hsl(own.ok_hsl_h, own.ok_hsl_s, 0.31, c.a)
			elif c.ok_hsl_s > 0.2 and c.ok_hsl_l < 0.3:
				c = Color.from_ok_hsl(c.ok_hsl_h, minf(1.0, c.ok_hsl_s * 1.3), 0.33, c.a)
			lifted.append(c)
		kit.set_shader_parameter(key, lifted)
	return kit


## A club colour as the premiers' ground wears it: the real one, no blacker than a shadow still shows on and
## no whiter than chalk.
static func full_colour(c: Color) -> Color:
	if c.ok_hsl_s < 0.15 or c.ok_hsl_l < 0.12:
		return Color.from_ok_hsl(c.ok_hsl_h, minf(c.ok_hsl_s, 0.3), clampf(c.ok_hsl_l, 0.25, 0.83))
	# A yellow goes to lemon under it: it starts nearer to gold.
	if c.ok_hsl_h > 0.2 and c.ok_hsl_h < 0.3:
		c.ok_hsl_h -= 0.02
		c.ok_hsl_l = minf(c.ok_hsl_l, 0.76)
	# An orange-red comes out of the poster's light orange: it starts nearer to a true red.
	if c.ok_hsl_h > 0.05 and c.ok_hsl_h < 0.1:
		c.ok_hsl_h = 0.062
		c.ok_hsl_l = minf(c.ok_hsl_l, 0.5)
	# A navy stays navy; any other dark colour needs more light to show what it is.
	var navy := c.ok_hsl_h > 0.6 and c.ok_hsl_h < 0.77
	return Color.from_ok_hsl(c.ok_hsl_h, minf(0.89, c.ok_hsl_s), clampf(c.ok_hsl_l, 0.2 if navy else 0.28, 0.86))


## Every colour of the club's jumper (SeasonPosterJumper), as the premiers' ground wears it.
static func full_colours(club: String) -> Array:
	var out := (SeasonPosterJumper.front(club)["inks"] as Array).map(full_colour)
	# A colour the men wear too is deeper on the ground under them than on them, so that they show on it.
	var c: Color = out[0]
	if c.ok_hsl_s > 0.4 and worn_in(club, c):
		out[0] = Color.from_ok_hsl(minf(c.ok_hsl_h, 0.06) if c.ok_hsl_h < 0.1 else c.ok_hsl_h, c.ok_hsl_s, c.ok_hsl_l * 0.72)
	return out


## The plate the premiers' name stands on: the darkest of the club's colours, dark enough for white words.
static func plate(club: String) -> Color:
	var best := Color.WHITE
	for c: Color in full_colours(club):
		if c.ok_hsl_l < best.ok_hsl_l:
			best = c
	return Color.from_ok_hsl(best.ok_hsl_h, best.ok_hsl_s, minf(best.ok_hsl_l, 0.27 if best.ok_hsl_s > 0.3 else 0.17))


## The men on the page (kept when the season closed), else men of the club's own kind for an older page.
static func men(e: Dictionary, count: int) -> Array:
	var kept: Array = (e.get(SeasonPosters.KEY, {}) as Dictionary).get("men", [])
	var out := kept.slice(0, count)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("poster|%s|%d" % [str(e.get("club", "")), int(e.get("year", 0))])
	var styles := ["short_crop", "buzz", "mullet", "curly_short", "crew", "swept_back"]
	var worn := out.map(func(m): return int((m as Dictionary).get("num", 0)))
	while out.size() < count:
		var num := rng.randi_range(1, 44)
		while worn.has(num):
			num = rng.randi_range(1, 44)
		worn.append(num)
		out.append({"num": num, "skin": [0, 0, 1, 1, 1, 2, 3][rng.randi() % 7],
				"hair": rng.randi_range(0, 4), "hair_style": styles[rng.randi() % styles.size()]})
	return out


## Where each man stands and which way he faces: [[place, facing, one of SONG, STAND, SPENT], ...].
## The same page always stands them the same.
static func stood(e: Dictionary) -> Array:
	var how: Dictionary = ENDS[ending(e)]
	var n := int(how["men"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("stood|%s|%d" % [str(e.get("club", "")), int(e.get("year", 0))])
	var out := []
	if int(how["bunches"]) == 1:
		# Arm in arm in a ring to sing the song.
		for i in n:
			var way := Vector2.from_angle(TAU * i / n)
			out.append([HUDDLE + way * (RING + rng.randf_range(-0.05, 0.05)), atan2(-way.x, -way.y) + rng.randf_range(-0.06, 0.06), SONG])
		return out
	# The bunches stand well apart from each other; the fewer there are, the more men in each.
	var mids := []
	var apart := sqrt(FIELD.get_area() / float(how["bunches"])) * 0.86
	var tries := 0
	while mids.size() < int(how["bunches"]):
		tries += 1
		if tries % 400 == 0:
			apart *= 0.94
		var q := Vector2(rng.randf_range(FIELD.position.x, FIELD.end.x), rng.randf_range(FIELD.position.y, FIELD.end.y))
		if mids.all(func(m): return (m as Vector2).distance_to(q) >= apart):
			mids.append(q)
	for i in mids.size():
		var k := n / mids.size() + (1 if i < n % mids.size() else 0)
		for at in _bunch(rng, mids[i], k, float(how["gap"]), float(how["gap"]) * (0.0 if k == 1 else 0.55 + 0.33 * sqrt(k))):
			var spent := rng.randf() < (0.6 if k == 1 else 0.25)
			var to: Vector2 = mids[i] - at
			out.append([at, rng.randf() * TAU if k == 1 else atan2(to.x, to.y) + rng.randf_range(-0.7, 0.7), SPENT if spent else STAND])
	return out


## `n` places round `mid`, no two closer than `gap`, as near to it as they fit from `wide` out.
static func _bunch(rng: RandomNumberGenerator, mid: Vector2, n: int, gap: float, wide: float) -> Array:
	var out := []
	var tries := 0
	while out.size() < n:
		tries += 1
		if tries % 300 == 0:
			wide += 0.2
		var q := mid + Vector2.from_angle(rng.randf() * TAU) * wide * sqrt(rng.randf())
		if out.all(func(o): return (o as Vector2).distance_to(q) >= gap):
			out.append(q)
	return out


## Whether this build has the footballers a poster stands on (one made without the 3D match has not).
static func can() -> bool:
	return stand_in or ResourceLoader.exists(Oval3D.player_glb)


## Draws the page's poster and keeps it: waits for the picture, then lets the whole scene go. With no
## screen to draw on (a test run) there is no picture.
func draw_page(e: Dictionary) -> void:
	entry = e
	if DisplayServer.get_name() == "headless":
		return
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.size = SIZE
	_view.msaa_3d = Viewport.MSAA_4X
	_view.positional_shadow_atlas_size = 0
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_stage()
	_words()
	# The game only draws a frame when something on it changed (low processor mode): ask for these.
	for i in 3:
		queue_redraw()
		await get_tree().process_frame
	queue_redraw()
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_view):
		return
	picture = ImageTexture.create_from_image(_view.get_texture().get_image())
	_view.queue_free()
	_view = null
	queue_redraw()


func _draw() -> void:
	if picture != null:
		draw_texture_rect(picture, Rect2(Vector2.ZERO, size), false)


## The ground, the light, the painted words, the men and the camera over them.
func _stage() -> void:
	var how: Dictionary = ENDS[ending(entry)]
	var club := str(entry.get("club", ""))
	var oval := Oval3D.new()
	_view.add_child(oval)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(str(how["sky"][0]))
	env.ambient_light_energy = float(how["sky"][1])
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = EXPOSURE
	var we := WorldEnvironment.new()
	we.environment = env
	oval.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-float(how["sun"][0]), 180.0 - float(how["sun"][1]), 0.0)
	sun.light_energy = float(how["sun"][2])
	sun.light_color = Color(str(how["sun"][3]))
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 64.0
	sun.shadow_bias = 0.02
	sun.shadow_normal_bias = 0.25
	sun.shadow_blur = 1.2
	oval.add_child(sun)
	# A light of the men's own, from the camera's side, so that their guernseys' colours show.
	var lift := DirectionalLight3D.new()
	lift.rotation_degrees = Vector3(-75.0, 0.0, 0.0)
	lift.light_energy = 0.7
	lift.light_cull_mask = MEN_LAYER
	oval.add_child(lift)
	var ground := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(90.0, 90.0)
	ground.mesh = flat
	var turf := ShaderMaterial.new()
	if ending(entry) == "flag":
		# The premiers stand on every colour they wear (director, 2027-01-02: "resplendent, with full team colours").
		var worn := full_colours(club)
		turf = _cloth(worn[0])
		for piece: Array in SeasonPosterJumper.front(club)["on"]:
			oval.add_child(_laid(piece[1], _cloth(worn[int(piece[0])]), 0.002 * (oval.get_child_count() + 1)))
		_paper(oval, worn)
	else:
		turf.shader = preload("res://scripts/ui/season_poster_turf.gdshader")
		turf.set_shader_parameter("grass", ground_colour(club, float(how["colour"])))
		_stand(oval, how["sun"])
	_grass(turf)
	ground.material_override = turf
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	oval.add_child(ground)
	if ending(entry) != "flag":
		oval.add_child(_paint(painted(entry)))
	var scene: PackedScene = load(Oval3D.player_glb) as PackedScene if ResourceLoader.exists(Oval3D.player_glb) else null
	if scene != null:
		_men(oval, scene, club)
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 22.95
	cam.near = 5.0
	cam.far = 80.0
	oval.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 44.0, 7.5), Vector3(0.0, 0.0, 0.9), Vector3.FORWARD)
	cam.current = true


## The result in white line paint, flat on the turf, as wide as the poster or as tall as WORDS_TALL lets it be.
func _paint(words: String) -> Node3D:
	var m := TextMesh.new()
	m.text = words
	m.font = PAINT
	m.font_size = 127
	m.pixel_size = 0.01
	m.depth = 0.0
	m.curve_step = 1.0
	m.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var bb := m.get_aabb()
	var k := minf(WORDS_W / bb.size.x, WORDS_TALL / bb.size.y)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.rotation.x = -PI / 2.0
	mi.scale = Vector3(k, k, 1.0)
	mi.position = Vector3(0.0, 0.012, WORDS_FOOT + bb.position.y * k)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lime := _foil(preload("res://scripts/ui/line_paint.gdshader"))
	_grass(lime)
	mi.material_override = lime
	return mi


## The match's turf for a material that shows it (poster_grass.gdshaderinc).
func _grass(m: ShaderMaterial) -> void:
	m.set_shader_parameter("blades_tex", Oval3DTurf.BLADES)
	m.set_shader_parameter("blades_n", Oval3DTurf.BLADES_N)
	m.set_shader_parameter("patches_tex", Oval3DTurf.PATCHES)


## The shadow of the grandstand, its flagpoles along the roof, across the corner the sun is in. Nothing of
## the stand itself is drawn. `sun` as in ENDS.
static func _stand(oval: Oval3D, sun: Array) -> void:
	var rise := tan(deg_to_rad(float(sun[0])))
	var whole := Node3D.new()
	whole.rotation.y = -deg_to_rad(float(sun[1]))
	oval.add_child(whole)
	var block := func(wide: float, top: float, across: float) -> void:
		var box := BoxMesh.new()
		box.size = Vector3(wide, top, 1.0 if wide > 1.0 else 0.12)
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.position = Vector3(across, top * 0.5, -STAND_AT)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.extra_cull_margin = 60.0
		whole.add_child(mi)
	var roof := (STAND_AT - STAND_EDGE) * rise
	block.call(60.0, roof, 0.0)
	for i in range(-4, 5):
		block.call(0.14, roof + 0.72, i * 4.6 + 1.3)
		var flag := BoxMesh.new()
		flag.size = Vector3(1.25, 0.2, 0.05)
		var f := MeshInstance3D.new()
		f.mesh = flag
		f.position = Vector3(i * 4.6 + 1.92, roof + 0.6, -STAND_AT)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		f.extra_cull_margin = 60.0
		whole.add_child(f)


## The turf in one colour of the jumper.
func _cloth(ink: Color) -> ShaderMaterial:
	var m := _foil(preload("res://scripts/ui/premiers_ground.gdshader"))
	m.set_shader_parameter("ink", ink)
	m.set_shader_parameter("huddle", HUDDLE)
	_grass(m)
	return m


## One shape of the jumper, flat on the turf at a height.
static func _laid(corners: PackedVector2Array, cloth: ShaderMaterial, high: float) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(corners):
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(corners[i].x * CHEST.x, high, SHOULDER + corners[i].y * CHEST.y))
	var mi := MeshInstance3D.new()
	mi.mesh = tool.commit()
	mi.material_override = cloth
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The paper in the air and on the ground round the premiers: torn bits in the club's colours and gold. The same page always throws it the same.
func _paper(oval: Oval3D, worn: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("paper|%s|%d" % [str(entry.get("club", "")), int(entry.get("year", 0))])
	var inks := worn.duplicate()
	inks.append_array([Color("ffd257"), Color("ffe9a8")])
	var bit := QuadMesh.new()
	bit.size = Vector2(0.2, 0.11)
	for ink: Color in inks:
		_throw(oval, rng, bit, ink, 420 / inks.size(), 0.0)
		_throw(oval, rng, bit, ink, 60 / inks.size(), 5.0)


func _throw(oval: Oval3D, rng: RandomNumberGenerator, mesh: Mesh, ink: Color, n: int, high: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		# Thickest round the huddle, and none over the men in it.
		var q := HUDDLE
		while q.distance_to(HUDDLE) < CLEAR:
			q = HUDDLE + Vector2.from_angle(rng.randf() * TAU) * (CLEAR + 12.0 * pow(rng.randf(), 1.5))
		var tip := 0.16 if high == 0.0 else 1.2
		var b := Basis.from_euler(Vector3(-PI / 2.0 + rng.randf_range(-tip, tip), rng.randf() * TAU, rng.randf_range(-tip, tip)))
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), Vector3(q.x, 0.05 + high * rng.randf(), q.y)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var paper := _foil(preload("res://scripts/ui/ticker_tape.gdshader"))
	paper.set_shader_parameter("ink", ink)
	mi.material_override = paper
	oval.add_child(mi)


## The men, each in his guernsey, with his own number and hair, still at one moment of a match.
func _men(oval: Oval3D, scene: PackedScene, club: String) -> void:
	var places := stood(entry)
	var who := men(entry, places.size())
	var kit := _bright(oval._kit(GameDB.club_guernsey(club)), club)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("pose|%s|%d" % [club, int(entry.get("year", 0))])
	for i in places.size():
		var p := oval._player(scene, kit, GameDB.club_colours(club), club)
		(p["ring"] as Node3D).visible = false
		oval._number(p, int((who[i] as Dictionary).get("num", -1)))
		oval.look(p, who[i])
		for mi in (p["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
			# A clip carries him off the spot his file stands on, and his mesh is still looked for there.
			(mi as GeometryInstance3D).extra_cull_margin = 30.0
			(mi as GeometryInstance3D).layers |= MEN_LAYER
			if mi.has_meta("kit"):
				(mi as GeometryInstance3D).set_instance_shader_parameter("skin",
						_skin(int((who[i] as Dictionary).get("skin", 1)), 0.7 if ending(entry) == "flag" else 1.0))
		var kinds: Array = places[i][2]
		var pose: Array = kinds[rng.randi() % kinds.size()]
		var ap: AnimationPlayer = p["anim"]
		if ap.has_animation(str(pose[0])):
			ap.play(str(pose[0]))
			ap.seek(minf(float(pose[1]), ap.current_animation_length - 0.01), true)
			ap.pause()
			_arms(p["skel"], str(pose[2]))
		(p["node"] as Node3D).scale = Vector3.ONE * (PREMIERS_TALLER if ending(entry) == "flag" else TALLER)
		_plant(p, places[i][0], float(places[i][1]))


## Puts both his arms where ARMS says, from the way his shoulders face.
static func _arms(skel: Skeleton3D, how: String) -> void:
	if how == "":
		return
	var at := func(bone: String) -> Vector3: return skel.get_bone_global_pose(skel.find_bone(bone)).origin
	var left: Vector3 = at.call("upperarm_l") - at.call("upperarm_r")
	left = Vector3(left.x, 0.0, left.z).normalized()
	var ahead := left.cross(Vector3.UP)
	for side in ["_l", "_r"]:
		var out := left if side == "_l" else -left
		for part in [["upperarm", "lowerarm", ARMS[how][0]], ["lowerarm", "hand", ARMS[how][1]]]:
			var bone := skel.find_bone(part[0] + side)
			var now := (at.call(part[1] + side) - at.call(part[0] + side) as Vector3).normalized()
			var to: Vector3 = (out * part[2].x + Vector3.UP * part[2].y + ahead * part[2].z).normalized()
			var pose := skel.get_bone_global_pose(bone)
			pose.basis = Basis(Quaternion(now, to)) * pose.basis
			skel.set_bone_global_pose(bone, pose)


## A skin tone (an Appearance.SKIN index) as the poster's sun needs it: a share of its light, less under a high one.
static func _skin(tone: int, share: float) -> Color:
	var c: Color = Appearance.SKIN[clampi(tone, 0, Appearance.SKIN.size() - 1)]
	return PlayerPreview.lit_skin(tone, clampf(share * SKIN_MOST / maxf(0.001, c.srgb_to_linear().get_luminance()), 0.1, 0.5))


## Stands him at a place, facing `turn`: his hips over it, and the lowest of him on the turf.
func _plant(p: Dictionary, at: Vector2, turn: float) -> void:
	var node: Node3D = p["node"]
	var skel: Skeleton3D = p["skel"]
	node.rotation.y = turn
	node.position = Vector3.ZERO
	var low := INF
	var rest := INF
	for bone in GROUNDED:
		var b := skel.find_bone(bone)
		if b >= 0:
			low = minf(low, (skel.global_transform * skel.get_bone_global_pose(b)).origin.y)
			rest = minf(rest, (skel.global_transform * skel.get_bone_global_rest(b)).origin.y)
	var hips: Vector3 = (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("pelvis"))).origin
	node.position = Vector3(at.x - hips.x, rest - low, at.y - hips.z)


## The club, the year, the season's lines and the coach, along the foot.
func _words() -> void:
	var page := Control.new()
	page.size = SIZE
	_view.add_child(page)
	var top := 1306.0
	var side := 54.0
	if ending(entry) != "flag":
		var light := ColorRect.new()
		light.size = SIZE
		light.material = _foil(preload("res://scripts/ui/poster_light.gdshader"))
		page.add_child(light)
	if ending(entry) == "flag":
		# The name plate: a gold rule over the club's darkest colour, and the word on it in the same gold
		# (director, 2027-01-02: "gilded, like a shiny footy card").
		for part in [[PLATE_TOP - 6.0, 6.0, Color("dba647")], [PLATE_TOP, SIZE.y - PLATE_TOP, plate(str(entry.get("club", "")))]]:
			var strip := ColorRect.new()
			strip.position = Vector2(0.0, part[0])
			strip.size = Vector2(SIZE.x, part[1])
			strip.color = part[2]
			page.add_child(strip)
		var edge := ColorRect.new()
		edge.size = SIZE
		edge.material = _foil(preload("res://scripts/ui/gold_edge.gdshader"))
		page.add_child(edge)
		side = (SIZE.x - WORD_ON_PLATE) / 2.0
		var px := int(floorf(200.0 * WORD_ON_PLATE / PAINT.get_string_size(painted(entry), HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x))
		_line(page, painted(entry), PAINT, px, Vector2(side - 10.0, PLATE_TOP + 6.0), false)
		(page.get_child(-1) as Label).material = _foil(preload("res://scripts/ui/gold_word.gdshader"))
		top = 1292.0
	_line(page, GameDB.club_name(str(entry.get("club", ""))), PAINT, 76, Vector2(side, top), false)
	_line(page, str(int(entry.get("year", 0))), PAINT, 76, Vector2(side, top), true)
	var y := top + 92.0
	for l in lines(entry):
		_line(page, l, PLAIN, 35, Vector2(side, y), false)
		y += 48.0


static func _foil(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	return m


## One line of words on the poster, from the left edge or to the right one, smaller where it would not fit.
func _line(page: Control, words: String, face: Font, px: int, at: Vector2, right: bool) -> void:
	var l := Label.new()
	l.text = words
	var room := SIZE.x - 2.0 * at.x
	while px > 12 and face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	# The poster's own pixels, not a screen's: it is a picture, shown at any size.
	l.label_settings = LabelSettings.new()
	l.label_settings.font = face
	l.label_settings.font_size = px
	l.position = at
	l.size = Vector2(room, px * 1.2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	page.add_child(l)
