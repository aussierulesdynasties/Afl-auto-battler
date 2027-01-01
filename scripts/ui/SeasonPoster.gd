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
## A moment of a clip, as [clip, second]. Arms up; on the run; standing; spent.
const UP := [["overhead_mark_01", 0.38], ["overhead_mark_01", 0.54], ["ruck_jump_01", 0.71],
		["overhead_mark_01", 0.29], ["spoil_rance_01", 0.46], ["overhead_mark_01", 0.46]]
const RUN := [["jog", 0.17], ["run_with_ball_01", 1.83], ["jog", 0.46]]
const STAND := [["idle", 0.0], ["umpire_bounce_01", 0.79], ["idle", 0.0], ["umpire_bounce_01", 1.83]]
const SPENT := [["tackle_B_lfoot_tacklee", 2.46], ["umpire_bounce_01", 1.83], ["ground_ball_04", 0.63],
		["ground_ball_01", 0.79], ["dive_finals_01", 0.29]]
## How each way a season can end is drawn: how many men, in how many bunches, how far apart the men of a
## bunch stand (m), how much of the club's colour is left in the ground (0 to 1), and the sun: how high
## (degrees), where from (degrees clockwise from the top), how strong and what colour, and the sky's light.
const ENDS := {
	"flag": {"men": 23, "bunches": 1, "gap": 0.62, "colour": 1.0, "sun": [15.0, 34.0, 2.05, "ffdcb4"], "sky": ["c9a6dd", 0.44]},
	"runner_up": {"men": 18, "bunches": 3, "gap": 1.0, "colour": 0.8, "sun": [12.0, 320.0, 2.0, "ffd6bc"], "sky": ["aeb0d8", 0.44]},
	"late": {"men": 17, "bunches": 5, "gap": 1.25, "colour": 0.62, "sun": [16.0, 318.0, 1.6, "ffdcc0"], "sky": ["b4bcd4", 0.47]},
	"early": {"men": 15, "bunches": 7, "gap": 1.5, "colour": 0.48, "sun": [18.0, 318.0, 1.4, "f6e6d8"], "sky": ["b4c0d0", 0.5]},
	"missed": {"men": 13, "bunches": 9, "gap": 1.8, "colour": 0.3, "sun": [19.0, 318.0, 1.2, "e9ebf2"], "sky": ["b2becd", 0.53]},
	"last": {"men": 11, "bunches": 11, "gap": 1.4, "colour": 0.0, "sun": [19.0, 318.0, 1.05, "dfe9ff"], "sky": ["aebccd", 0.55]},
}
## How bright the whole picture is taken.
const EXPOSURE := 0.78
## How light a man's skin is drawn at most (its luminance): a low sun full on a fair arm came out flat white.
const SKIN_MOST := 0.115
## The ground of a season with nothing left in it.
const DRAINED := Color("a7acb0")
## The ground of a club in black and white.
const BLACK_WHITE := Color("4b555c")
## The hues that are too near gold for gold to stand on (OK HSL).
const WARM := [0.1, 0.31]

## The widest the painted words run (m), and the tallest they stand; where their foot is on the ground.
const WORDS_W := 17.2
## The same inside the premiers' gold edge.
const WORDS_IN_EDGE := 15.6
const WORDS_TALL := 8.4
const WORDS_FOOT := 5.25
## The middle of the one huddle, and how far up and down the ground the bunches stand otherwise (m, up the
## poster is minus).
const HUDDLE := Vector2(1.9, -4.6)
const FIELD := Rect2(-7.0, -10.9, 14.0, 17.4)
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


## The ground's colour: the club's own, washed by the light, drained toward grey as the season got worse.
static func ground_colour(club: String, share: float) -> Color:
	for own: Color in GameDB.club_colours(club):
		# Its first real colour: a black or a white is no ground.
		if own.ok_hsl_s > 0.2 and own.ok_hsl_l > 0.1 and own.ok_hsl_l < 0.93:
			return DRAINED.lerp(Color.from_ok_hsl(own.ok_hsl_h, minf(own.ok_hsl_s, 0.6), clampf(own.ok_hsl_l, 0.52, 0.64)), share)
	return DRAINED.lerp(BLACK_WHITE, share)


## The ground under the premiers' gold: the club's own, or dark for a club in gold or orange itself, whose
## word would not show: its black where it has one, else its own brown.
static func gold_ground(club: String) -> Color:
	var c := ground_colour(club, 1.0)
	if c.ok_hsl_h < WARM[0] or c.ok_hsl_h > WARM[1]:
		return c
	for own: Color in GameDB.club_colours(club).slice(0, 2):
		if own.get_luminance() < 0.3 and own.s < 0.2:
			return BLACK_WHITE
	return Color.from_ok_hsl(c.ok_hsl_h, c.ok_hsl_s, 0.36)


## The men on the page (kept when the season closed), else men of the club's own kind for an older page.
static func men(e: Dictionary, count: int) -> Array:
	var kept: Array = (e.get(SeasonPosters.KEY, {}) as Dictionary).get("men", [])
	var out := kept.slice(0, count)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("poster|%s|%d" % [str(e.get("club", "")), int(e.get("year", 0))])
	var styles := ["short_crop", "buzz", "mullet", "curly_short", "crew", "swept_back"]
	while out.size() < count:
		out.append({"num": rng.randi_range(1, 44), "skin": [0, 0, 1, 1, 1, 2, 3][rng.randi() % 7],
				"hair": rng.randi_range(0, 4), "hair_style": styles[rng.randi() % styles.size()]})
	return out


## Where each man stands and which way he faces: [[place, facing, one of UP, RUN, STAND, SPENT], ...].
## The same page always stands them the same.
static func stood(e: Dictionary) -> Array:
	var how: Dictionary = ENDS[ending(e)]
	var n := int(how["men"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("stood|%s|%d" % [str(e.get("club", "")), int(e.get("year", 0))])
	var out := []
	if int(how["bunches"]) == 1:
		for at in _bunch(rng, HUDDLE, n - 3, float(how["gap"]), 2.2):
			var to: Vector2 = HUDDLE - at
			out.append([at, atan2(to.x, to.y) + rng.randf_range(-0.5, 0.5), UP])
		for at in [Vector2(6.6, -8.2), Vector2(6.9, -1.3), Vector2(-3.4, -9.6)]:
			out.append([at, atan2(HUDDLE.x - at.x, HUDDLE.y - at.y), RUN])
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
			var spent := k == 1 or rng.randf() < 0.25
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
	var ground := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(90.0, 90.0)
	ground.mesh = flat
	var turf := ShaderMaterial.new()
	turf.shader = preload("res://scripts/ui/season_poster_turf.gdshader")
	turf.set_shader_parameter("grass", gold_ground(club) if ending(entry) == "flag" else ground_colour(club, float(how["colour"])))
	ground.material_override = turf
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	oval.add_child(ground)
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
func _paint(words: String) -> MeshInstance3D:
	var m := TextMesh.new()
	m.text = words
	m.font = PAINT
	m.font_size = 127
	m.pixel_size = 0.01
	m.depth = 0.0
	m.curve_step = 1.0
	m.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var bb := m.get_aabb()
	var k := minf((WORDS_IN_EDGE if ending(entry) == "flag" else WORDS_W) / bb.size.x, WORDS_TALL / bb.size.y)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.rotation.x = -PI / 2.0
	mi.scale = Vector3(k, k, 1.0)
	mi.position = Vector3(0.0, 0.012, WORDS_FOOT + bb.position.y * k)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lime := StandardMaterial3D.new()
	lime.albedo_color = Color("e6e0d8")
	lime.roughness = 1.0
	lime.metallic_specular = 0.0
	lime.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = lime
	if ending(entry) == "flag":
		# The premiers' word is gold leaf (director, 2027-01-02: "gilded, like a shiny footy card").
		mi.material_override = _foil(preload("res://scripts/ui/gold_paint.gdshader"))
	return mi


## The men, each in his guernsey, with his own number and hair, still at one moment of a match.
func _men(oval: Oval3D, scene: PackedScene, club: String) -> void:
	var places := stood(entry)
	var who := men(entry, places.size())
	var kit := oval._kit(GameDB.club_guernsey(club))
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
			if mi.has_meta("kit"):
				(mi as GeometryInstance3D).set_instance_shader_parameter("skin",
						_skin(int((who[i] as Dictionary).get("skin", 1))))
		var kinds: Array = places[i][2]
		var pose: Array = kinds[rng.randi() % kinds.size()]
		var ap: AnimationPlayer = p["anim"]
		if ap.has_animation(str(pose[0])):
			ap.play(str(pose[0]))
			ap.seek(minf(float(pose[1]), ap.current_animation_length - 0.01), true)
		_plant(p, places[i][0], float(places[i][1]))


## A skin tone (an Appearance.SKIN index) as the poster's sun needs it.
static func _skin(tone: int) -> Color:
	var c: Color = Appearance.SKIN[clampi(tone, 0, Appearance.SKIN.size() - 1)]
	return PlayerPreview.lit_skin(tone, clampf(SKIN_MOST / maxf(0.001, c.srgb_to_linear().get_luminance()), 0.1, 0.5))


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
	if ending(entry) == "flag":
		var edge := ColorRect.new()
		edge.size = SIZE
		edge.material = _foil(preload("res://scripts/ui/gold_edge.gdshader"))
		page.add_child(edge)
		top = 1272.0
		side = 88.0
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
