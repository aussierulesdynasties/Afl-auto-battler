class_name Oval3DTurf
extends Node
## The 3D oval's turf and light for the day (row 197): the weather and the time of day set
## the grass shader (oval3d_ground.gdshader), the sun or the tower lights, the ambient and the
## sky; and a wear map follows where play goes, thin grass on a dry day, mud in the wet.
## Looks only (rule 1.29): it reads the players' positions and never writes to the match.
## The colours come from VignetteWeather, the same ones the vignettes and the flat oval use,
## so a wet night looks like the same wet night in every view.

## The wear map: one texel about 1.5 m, covering the ground plane (Oval3D._ground).
const WEAR_W := 128
## The wear map's height in texels.
const WEAR_H := 102
## Per second a player stands on a texel: how much it thins, and how much it churns.
const THIN_RATE := 0.0035
## How much it churns.
const CHURN_RATE := 0.006
## Seconds between uploads of the wear map.
const UPLOAD_EVERY := 0.25    # s between texture uploads
## The blade tile, its normals and the patch noise (tools/oval3d/make_turf_textures.py).
const BLADES := preload("res://assets/oval3d/turf/blades.png")
## The blade tile's normals.
const BLADES_N := preload("res://assets/oval3d/turf/blades_n.png")
## The patch noise.
const PATCHES := preload("res://assets/oval3d/turf/patches.png")

## Each ground's cut and grass (row 202 2b; looks only). Curators cut a fresh pattern before
## every televised match, so no ground has one fixed cut; this is the cut each ground shows in
## the game, a first draft for the director's review. [pattern, band width m, grass]:
## pattern across (bands across the ground, the mower running wing to wing), along, checker
## (cut both ways), diagonal, diamonds (both diagonals); grass couch (the warm-climate grounds:
## a touch warmer and yellower) or rye (the southern grounds: a touch deeper and cooler;
## Adelaide Oval's surface is rye, InDaily 2025). A ground not listed takes DEFAULT_MOW.
const ACROSS := 0
## Bands along the ground.
const ALONG := 1
## Cut both ways.
const CHECKER := 2
## Bands on the diagonal.
const DIAGONAL := 3
## Both diagonals.
const DIAMONDS := 4
## The cut for a ground not in MOWING: across, 12 m bands, no grass tint.
const DEFAULT_MOW := [ACROSS, 12.0, ""]
## Each ground's [pattern, band width m, grass], by GroundModels slug.
const MOWING := {
	"mcg": [DIAMONDS, 6.7, "rye"], "marvel": [ACROSS, 10.0, "rye"], "optus": [CHECKER, 12.0, "couch"],
	"scg": [DIAGONAL, 10.0, "couch"], "gmhba": [ACROSS, 12.0, "rye"],
	"people_first": [DIAMONDS, 12.0, "couch"], "engie": [CHECKER, 12.0, "couch"],
	"bellerive": [ALONG, 12.0, "rye"], "manuka": [ACROSS, 12.0, "rye"], "norwood": [ACROSS, 10.0, "rye"],
	"waverley_park": [ACROSS, 14.0, "rye"], "windy_hill": [ACROSS, 10.0, "rye"],
	"moorabbin": [ACROSS, 10.0, "rye"], "ikon_park": [ACROSS, 12.0, "rye"], "whitten": [ALONG, 12.0, "rye"],
	"football_park": [ACROSS, 14.0, "rye"], "subiaco": [ACROSS, 12.0, "couch"], "waca": [ACROSS, 12.0, "couch"],
	"york_park": [CHECKER, 10.0, "rye"], "cazalys": [ACROSS, 10.0, "couch"],
	"north_hobart": [ACROSS, 10.0, "rye"], "bruce": [ACROSS, 12.0, "rye"],
	"riverway": [DIAGONAL, 12.0, "couch"], "barossa": [ACROSS, 10.0, "rye"], "sky": [ALONG, 12.0, "rye"],
	"jiangwan": [CHECKER, 12.0, "couch"], "hands": [ACROSS, 10.0, "couch"],
	"blacktown": [ACROSS, 12.0, "couch"], "summit": [ACROSS, 10.0, "rye"], "macpoint": [DIAMONDS, 12.0, "rye"],
	"adelaide": [CHECKER, 12.0, "rye"], "gabba": [ACROSS, 12.0, "couch"],
	"traeger": [ACROSS, 10.0, "couch"], "victoria_park": [ACROSS, 10.0, "rye"],
}
## How each grass shifts the day's turf colours (multiplied in, so weather and light still set them).
const GRASS_TINT := {
	"couch": Color(1.05, 1.0, 0.88),
	"rye": Color(0.96, 1.0, 1.04),
}

## The 3D match the turf is laid in.
var oval: Node3D
## The turf's material (oval3d_ground.gdshader).
var mat: ShaderMaterial
## The ground's slug (GroundModels); "" the game's own oval.
var ground := ""                # the ground's slug (GroundModels); "" the game's own oval
## The ground's grass tint (GRASS_TINT), white for none.
var _tint := Color(1, 1, 1)
## Whether apply has run.
var _applied := false
## The 3D view's environment.
var env: Environment
## The main light: the sun, or the towers or the roof's lamps.
var sun: DirectionalLight3D
## The second light: the towers' weaker set, the wet day's towers, or the roof's far lamps.
var fill: DirectionalLight3D
## The day's sun on a shut roof's top (_indoor): the roof's own lights leave GroundModels.ROOF_LAYER out, so without
## this its top read near black from above (the aerial orbit, PC renders of 28 Nov). oval3d_stand.gdshader adds it
## as top_light to the faces seen from above only, so the underside keeps the dark look of the 2019 roof-shut photo.
var _roof_top := Vector3.ZERO
## The weather of the look last set.
var weather := ""
## The time of day of the look last set (VignetteKickoff).
var slot := VignetteKickoff.DAY
## The wear map: thin grass in red, churn in green.
var _wear: Image
# The wear itself, in floats: a frame's scuff (about 0.00004) is far below one step of the
# 8-bit map (1/255) and would round away, so it builds up here and the map shows it.
## How thin each texel's grass is.
var _thin := PackedFloat32Array()
## How churned each texel is.
var _churn := PackedFloat32Array()
## The wear map as the shader reads it.
var _tex: ImageTexture
## The ground plane's half length and half width (m).
var _half := Vector2.ONE
## Each figure node's id to its last ground position.
var _last: Dictionary = {}    # node id -> last ground position
## Seconds since the wear map was last uploaded.
var _since := 0.0
## Standing blades round the ball (oval3d_blades.gdshader), drawn only when the camera is near.
const BLADE_COUNT := 36000
## Metres: the square of standing blades round the ball.
const BLADE_SPAN := 16.0      # m: the square of standing blades round the ball
## Metres: farther than this from the ball the camera can't see a blade.
const BLADE_NEAR := 32.0      # m: farther than this from the ball the camera can't see a blade
## The standing blades.
var blades: MultiMeshInstance3D
## Whether the graphics level keeps the blades (Oval3DQuality).
var blades_on := true          # the graphics level keeps them (Oval3DQuality)
## The blades' material.
var _bmat: ShaderMaterial
## The sky's cloud noise, made once (_cloud_noise).
var _clouds: NoiseTexture2D
## Whether the stands cast their shade across the ground (_stand_shade).
var _shade := false
## The exposure the last apply set.
var _exposure := 1.0
## The sky's shader.
const SKY_SHADER := preload("res://scripts/ui/match/oval3d_sky.gdshader")


## The turf and light for turf material p_mat in p_oval, with its environment and sun; half is the
## ground plane's half size. Makes the fill, tower and outdoor lights (hidden) and the wear map,
## seeded mid-season, and hands the shader its textures.
func _init(p_oval: Node3D, p_mat: ShaderMaterial, p_env: Environment, p_sun: DirectionalLight3D, half: Vector2) -> void:
	oval = p_oval
	mat = p_mat
	env = p_env
	sun = p_sun
	_half = half
	fill = DirectionalLight3D.new()
	fill.shadow_enabled = false
	fill.visible = false
	tower = DirectionalLight3D.new()
	tower.shadow_enabled = false
	tower.visible = false
	outdoor = DirectionalLight3D.new()
	outdoor.name = "Outdoor"
	outdoor.light_cull_mask = GroundModels.OUTSIDE_LAYER
	outdoor.visible = false
	_wear = Image.create(WEAR_W, WEAR_H, false, Image.FORMAT_RGBA8)
	_thin.resize(WEAR_W * WEAR_H)
	_churn.resize(WEAR_W * WEAR_H)
	_seed_wear()
	_tex = ImageTexture.create_from_image(_wear)
	mat.set_shader_parameter("wear_map", _tex)
	mat.set_shader_parameter("wear_half", _half)
	mat.set_shader_parameter("blades_tex", BLADES)
	mat.set_shader_parameter("blades_n", BLADES_N)
	mat.set_shader_parameter("patches_tex", PATCHES)


## Adds the three lights to the oval and makes the standing blades.
func _ready() -> void:
	oval.add_child(fill)
	oval.add_child(tower)
	oval.add_child(outdoor)
	_make_blades()


## One thin triangle a blade, 7 cm tall and a little over a centimetre wide at the base
## (wider than a real blade so it never thins below a pixel and shimmers), scattered at random.
func _make_blades() -> void:
	var tri := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.006, 0, 0), Vector3(0.006, 0, 0), Vector3(0.001, 0.07, 0)])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1)])
	tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = tri
	mm.instance_count = BLADE_COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = 1115
	for i in range(BLADE_COUNT):
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf_range(-0.5, 0.5) * BLADE_SPAN,
				rng.randf_range(-0.5, 0.5) * BLADE_SPAN, rng.randf(), 0.0))
	# Big enough a box that the square is never culled wherever it has wrapped to.
	mm.custom_aabb = AABB(Vector3(-100, -1, -80), Vector3(200, 2, 160))
	blades = MultiMeshInstance3D.new()
	blades.multimesh = mm
	blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bmat = ShaderMaterial.new()
	_bmat.shader = preload("res://scripts/ui/match/oval3d_blades.gdshader")
	_bmat.set_shader_parameter("span", BLADE_SPAN)
	_bmat.set_shader_parameter("half_size", Vector2(MatchMotion.HALF_LEN, MatchMotion.HALF_WID))
	blades.material_override = _bmat
	oval.add_child(blades)
	_copy_look()


## The standing blades take the turf's colours and weather; so does any other piece of turf
## (Oval3D's apron skirt round a ground model), whole.
func _copy_look() -> void:
	_fit_scales()
	for f in _followers:
		for u in mat.shader.get_shader_uniform_list():
			if not str(u["name"]) in ["fence_clip", "fen_n"]:
				f.set_shader_parameter(u["name"], mat.get_shader_parameter(u["name"]))
	if _bmat == null:
		return
	for k in ["grass_a", "grass_b", "wet", "hot", "wind", "wind_dir", "true_colour", "turf_gain", "turf_fit_k"]:
		_bmat.set_shader_parameter(k, mat.get_shader_parameter(k))


## The look's turf colour (turf_fit) with its brightness hold folded in, for the grass (turf_fit_k) and the apron
## (apron_fit_k): worked out here on the CPU, not on every turf pixel, the largest area of a phone's frame. It runs from
## _copy_look: when a look is applied, and once each in-game minute while _write blends one look into the next. The hold
## depends only on the grass's hue, which moves under 0.1% across the mown bands, below one step of an 8-bit colour
## (13 Dec 2026), so the mown bands' middle colour stands for every grass pixel.
func _fit_scales() -> void:
	var fit := _v3(_turf_param("turf_fit"))
	# the shader's defaults again where the renderer can't give them (a headless run has none)
	var tc := _num(_turf_param("true_colour"), 0.0)
	var srgb := tc > 0.5
	var warm := Vector3.ONE.lerp(_v3(_turf_param("turf_warm")), tc)
	var sat := _num(_turf_param("saturation"), 0.72)
	var mid := (_shader_colour(_turf_param("grass_a"), srgb) + _shader_colour(_turf_param("grass_b"), srgb)) * 0.5
	var grey := mid.dot(Vector3(0.3, 0.59, 0.11))
	mid = Vector3(grey, grey, grey).lerp(mid, sat) * warm
	var apron := _shader_colour(_turf_param("apron_col"), srgb) * warm
	mat.set_shader_parameter("turf_fit_k", fit * _fit_hold(mid, fit))
	mat.set_shader_parameter("apron_fit_k", fit * _fit_hold(apron, fit))


## A turf uniform as the shader sees it: the value set, or the shader's own default.
func _turf_param(n: StringName) -> Variant:
	var v: Variant = mat.get_shader_parameter(n)
	return v if v != null else RenderingServer.shader_get_parameter_default(mat.shader.get_rid(), n)


## A colour or vector uniform as a Vector3.
static func _v3(v: Variant) -> Vector3:
	if v is Color:
		return Vector3((v as Color).r, (v as Color).g, (v as Color).b)
	return v as Vector3 if v is Vector3 else Vector3.ONE


## A source_color uniform as oval3d_ground reads it: handed over linear, then to_srgb's 2.2 power when srgb.
static func _shader_colour(v: Variant, srgb: bool) -> Vector3:
	var c := _v3(v)
	var l := Color(c.x, c.y, c.z).srgb_to_linear()
	if not srgb:
		return Vector3(l.r, l.g, l.b)
	return Vector3(pow(maxf(l.r, 0.0), 1.0 / 2.2), pow(maxf(l.g, 0.0), 1.0 / 2.2), pow(maxf(l.b, 0.0), 1.0 / 2.2))


## How much a colour times fit must be scaled to keep the colour's own linear luminance (the 2.2 power the shader
## draws it at).
static func _fit_hold(c: Vector3, fit: Vector3) -> float:
	var f := c * fit
	var lc := 0.2126 * pow(maxf(c.x, 0.0), 2.2) + 0.7152 * pow(maxf(c.y, 0.0), 2.2) + 0.0722 * pow(maxf(c.z, 0.0), 2.2)
	var lf := 0.2126 * pow(maxf(f.x, 0.0), 2.2) + 0.7152 * pow(maxf(f.y, 0.0), 2.2) + 0.0722 * pow(maxf(f.z, 0.0), 2.2)
	return pow(lc / maxf(lf, 1e-6), 1.0 / 2.2)


## A traced ground's fence (GroundModels.match_fence_shape): the standing blades stop at it, not at the
## ellipse FENCE outside the field's half-extents.
func fence_shape(c: PackedFloat32Array) -> void:
	if _bmat == null:
		return
	_bmat.set_shader_parameter("fen", Oval3D._coefs(c))
	_bmat.set_shader_parameter("fen_n", c.size())


## The ground's own cut and grass (MOWING), from its GroundModels slug; "" the default.
func set_ground(slug: String) -> void:
	ground = slug
	var m: Array = MOWING.get(slug, DEFAULT_MOW)
	mat.set_shader_parameter("mow_pattern", int(m[0]))
	mat.set_shader_parameter("mow_width", float(m[1]))
	_tint = GRASS_TINT.get(m[2], Color(1, 1, 1))
	if _applied:
		apply(weather, slot)
	else:
		_copy_look()


## The other pieces of turf painted as the turf is (follow).
var _followers: Array[ShaderMaterial] = []


## Another piece of turf, painted as the turf is from now on.
func follow(m: ShaderMaterial) -> void:
	_followers.append(m)
	_copy_look()


## The day's look: weather "perfect", "wet", "windy" or "hot" (anything else is perfect);
## slot day, twilight or night (VignetteKickoff).
func apply(p_weather: String, p_slot: String) -> void:
	weather = p_weather
	slot = p_slot if p_slot in VignetteKickoff.SLOTS else VignetteKickoff.NIGHT
	_applied = true
	_outside_lit = false
	_roof_top = Vector3.ZERO
	# A rainy day shuts a roof that moves (director, 2026-11-30: "on a rainy day the marvel roof is always shut").
	if weather == VignetteWeather.WET and ground != "" and oval != null and GroundModels.ROOFS.has(ground):
		var gr := oval.find_child("Ground", true, false)
		if gr != null and not GroundModels.roof_shut(gr, ground):
			GroundModels.set_roof(gr, ground, true)
	var indoor := roof_on()
	# No rain falls under a shut roof (the condition still counts in the match; only its look stays outside).
	var wet := weather == VignetteWeather.WET and not indoor
	var hot := weather == VignetteWeather.HOT and not indoor
	# the turf under a shut roof is the fine day's whatever the weather outside: no rain on it, no sun to bleach it, no
	# wind (PC check pc8: the shut bowl's grass went dark in rain and pale and blotchy in heat under the same lamps)
	var turf_w := "" if indoor else weather
	var d := VignetteKickoff.daylight(slot)
	# Under a ground's own towers the grass is lit as brightly as by day (a broadcast's turf is the
	# same green at night), so it takes the day's colours; the old night light kept the darker set.
	# Under a shut roof the roof's lights do the same at any hour.
	var turf_slot := VignetteKickoff.DAY if (slot == VignetteKickoff.NIGHT and _towers() != null) or indoor else slot
	var g: Array = VignetteWeather.grass(turf_w, VignetteGround.GRASS, turf_slot)
	var apron := Color.BLACK
	if wet:
		# The flat views darken wet turf to show the wet; here the sheen shows it, so the
		# colour goes half as dark (fully, the lit ground reads near black).
		# The flat views' wet palette turns blue-grey under lights; soaked turf is the same
		# green, darker. So the dry colour, a shade darker and greyer (measured: without the grey, soaked turf under
		# lights goes neon once the sheen is kept to the puddles).
		var dry: Array = VignetteWeather.grass("", VignetteGround.GRASS, turf_slot)
		# By day and late the rain photo's muted olive (WET_TURF_HUE); under the night's warm balance that olive drew
		# yellow (174, 171, 98), so the night keeps the dry colour a shade greyer.
		var night := slot == VignetteKickoff.NIGHT
		var hue := Color.WHITE if night else WET_TURF_HUE
		var fit := 0.08 if night else WET_TURF_FIT
		var soak := func(c: Color) -> Color:
			var l := c.get_luminance()
			return c.lerp(Color(hue.r * l, hue.g * l, hue.b * l), fit) * 0.95
		g = dry.map(soak)
		# the grass past the boundary is soaked the same (it stood bright saturated green in the frame's corners)
		apron = soak.call(VignetteWeather.grass("", [VignetteGround.APRON], turf_slot)[0])
	mat.set_shader_parameter("grass_a", g[0] * _tint)
	mat.set_shader_parameter("grass_b", g[1] * _tint)
	if not wet:
		apron = VignetteWeather.grass(turf_w, [VignetteGround.APRON], turf_slot)[0]
	if ground in APRON_AS_TURF:
		apron = (g[0] as Color).lerp(g[1], 0.5)
	apron *= _tint
	# the shader takes a share of the field's colour toward grey and leaves the apron alone: greener past the line than
	# inside it (GMHBA 117, 193, 55 against 144, 202, 81). The MCG's look is approved as it stands.
	if ground in APRON_AS_TURF and ground != "mcg":
		var grey := apron.r * 0.3 + apron.g * 0.59 + apron.b * 0.11
		apron = Color(grey, grey, grey).lerp(apron, _num(_turf_param("saturation"), 0.72))
	mat.set_shader_parameter("apron_col", apron)
	var worn: Color = VignetteGround.WORN[1]
	mat.set_shader_parameter("worn_col", VignetteWeather.daylit(Color(worn.r, worn.g, worn.b), turf_slot))
	mat.set_shader_parameter("wet", 1.0 if wet else 0.0)
	# a wet day's grass brightens towards a glancing look (WET_TURF_MIRROR); not at night
	var mirror_on := wet and slot != VignetteKickoff.NIGHT
	mat.set_shader_parameter("wet_sky", WET_TURF_MIRROR["share"] if mirror_on else 0.0)
	mat.set_shader_parameter("wet_sky_pow", WET_TURF_MIRROR["pow"])
	mat.set_shader_parameter("wet_sky_max", WET_TURF_MIRROR["max"])
	mat.set_shader_parameter("wet_sky_dim", WET_TURF_MIRROR["dim"] if mirror_on else 1.0)
	mat.set_shader_parameter("hot", 1.0 if hot else 0.0)
	mat.set_shader_parameter("wind", VignetteWeather.wind(turf_w))
	mat.set_shader_parameter("wind_dir", Vector2(1.0, 0.25).normalized())
	# Under lights the stripes stand out more than in flat daylight.
	mat.set_shader_parameter("stripe_amount", lerpf(0.24, 0.16, d))
	var stripe_fit: float = (STRIPE_FIT.get(ground, {}) as Dictionary).get(slot, 1.0)
	mat.set_shader_parameter("stripe_contrast", WET_STRIPE_CONTRAST if wet else STRIPE_CONTRAST * stripe_fit)
	# a dry ground's own turf colour in this look (the wet look has its own, WET_TURF_HUE)
	var fit_v: Vector3 = (TURF_FIT.get(ground, {}) as Dictionary).get(slot, Vector3.ONE)
	mat.set_shader_parameter("turf_fit", Vector3.ONE if wet or indoor else fit_v)

	# A hot day's ground is still a watered AFL ground: the fine day's green with some dried
	# patches (the full straw look goes lime under the TV tone, rule 2.81; approved hot sky, 2.84).
	if hot:
		g = VignetteWeather.grass("", VignetteGround.GRASS, turf_slot)
		mat.set_shader_parameter("grass_a", g[0] * _tint)
		mat.set_shader_parameter("grass_b", g[1] * _tint)
		mat.set_shader_parameter("hot", 0.4)
	if indoor:
		# Under the shut roof's even light the cut shows faintly (the 2019 roof-shut photo; PC checks of rounds
		# 17b and 17c: the day's full stripes, then a fifth of them, read as wide dark bands from the wing).
		mat.set_shader_parameter("grass_b", (g[0] as Color).lerp(g[1], 0.2) * _tint)
		mat.set_shader_parameter("stripe_amount", INDOOR_STRIPES)
		mat.set_shader_parameter("stripe_contrast", 1.0)
	_copy_look()

	# Rule 2.81, the TV broadcast tone: AgX with a footy-TV grade (contrast up a tenth, colour up
	# a fifth), for every match.
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.2
	env.adjustment_color_correction = null
	sun.shadow_enabled = true
	sun.shadow_caster_mask = ALL_CASTERS
	sun.light_cull_mask = 0xFFFFF
	fill.light_cull_mask = 0xFFFFF
	# the clock's lamp light (_write) is off until the clock sets it: left on from an open roof's dusk, it lit the shut
	# bowl (PC check pc11)
	tower.visible = false
	tower.light_cull_mask = 0xFFFFF
	sun.light_angular_distance = 0.0
	# the day sun's shadow reaches the far stands, as the late game's does: at 160 m from the eye the far side's seats
	# and roofs lay outside it, so the sun lit them through their own roofs (photo 02's Ponsford stand sits wholly in its
	# roof's shade at 3.46 pm AEDT; the game drew its middle deck 84/101/111, in shade 71/90/102) (12 Dec 2026)
	sun.directional_shadow_max_distance = 320.0
	_stand_shade(false)
	sun.visible = true
	if slot == VignetteKickoff.NIGHT:
		_night(wet)
	else:
		fill.visible = false
		_sky_light(hot)
		if slot == VignetteKickoff.TWILIGHT:
			_late_game()
		# rain outside a shut roof still clouds the sky over the square (the roof keeps only the bowl dry)
		if weather == VignetteWeather.WET:
			_cloud_light()
	_set_towers(TOWERS_ON.get(slot, 0.0))
	# Lamps that ring the bowl light it: a shut roof's at any hour, and at night the same lamps on the rim of an open
	# roof (Marvel: its lights hang on the roof's inner edge, there are no towers), under the night sky.
	_lamps = indoor or (slot == VignetteKickoff.NIGHT and GroundModels.ROOFS.has(ground))
	var day_sun := _light(sun) if slot != VignetteKickoff.NIGHT else {}
	if indoor:
		_indoor()
	_outdoor(day_sun)
	_stadium_shadows()
	# The exposure, set by the brightness of open grass (rule 2.81): each look's grass near a fine
	# day's, as a broadcast camera opens up in poorer light.
	var exposure: float = EXPOSURE[VignetteKickoff.DAY if indoor else slot]
	if wet:
		# a wet night opens up for the turf under the towers; seen from outside a shut roof (the turf hidden) the night
		# in rain is the clear night's, a little darker (PC checks pc5-pc7: the square and the city drew brighter in rain)
		exposure *= WET_NIGHT_OUTSIDE if outside_view and slot == VignetteKickoff.NIGHT else EXPOSURE_WET[slot]
	# The broadcast colour's turf is lighter under the towers than by day; brought back to a
	# fine day's open grass, as the rule above asks.
	exposure *= lerpf(1.0, float(EXPOSURE_BROADCAST.get(slot, 1.0)), broadcast)
	if slot == VignetteKickoff.NIGHT and _towers() != null:
		exposure *= TOWER_NIGHT_OPEN
	env.tonemap_exposure = exposure
	_exposure = exposure
	mat.set_shader_parameter("true_colour", broadcast)
	mat.set_shader_parameter("turf_gain", turf_gain)
	_copy_look()
	_sky_view()
	_tone_to_film()
	_bake_w = [slot, slot, 0.0]
	_bake_s = 0.0 if slot == VignetteKickoff.NIGHT or weather == VignetteWeather.WET \
			else bake_strength(sun.light_energy, sun.light_color)
	_light_stands()
	_quality()
	_wet_world(wet)
	_haze()


## Drops in the air at each level (Oval3DQuality "rain"); the node drawing them while it rains.
var rain: Oval3DRain
## What oval_wet was last set to (1 wet kit, 0 dry): the renderer's own copy can't be read back
## at run time outside the editor (a headless run reads nothing).
var wet_kit := 0.0
## The city's glow shader, drawn over the horizon after dark.
const CITY_GLOW := preload("res://scripts/ui/match/oval3d_city_glow.gdshader")
## How much city lights a ground's night sky (1 in town): Barossa Park stands among the vineyards.
const CITY_GLOW_AT := {"barossa": 0.25}
## How much brighter the clear night's sky (its colour and the city's glow) is drawn: in-frame the turf stood 10.5 times
## the sky at the MCG from photo 07's spot (photo 05, sky clear of the towers' flare: 3.9) and 72 times at Optus from
## photo 3a's spot (3a: 24). At 2.3 they stand 4.2 and 22, the one sky between the two photos' cameras (2.8: 3.5 and
## 17; 11 Dec 2026). A wet night's lit cloud keeps its own.
const NIGHT_SKY_CLEAR := 2.3
## The clear night's sky colour in the match (VignetteGround.SKY's brightness): navy toward slate, between the night
## photos' skies (05 at the MCG a blue-grey, 3a at Optus a navy). At VignetteGround.SKY the night's warm white balance
## turned it a grey-mauve at both grounds (11 Dec 2026).
const NIGHT_SKY := Color(0.015, 0.0333, 0.0385)
## A ground's clear night sky fitted to its own night photo (the backdrop's glow_share, lift and sky_tint). In linear
## light against the turf the MCG's sky from photo 07's spot already stood at photo 05's (top 0.14, low 0.25 against 0.22,
## 0.26), but rose 1.8 times from the top of the frame to the roofline where 05 rises 1.2: less of the city's glow, and
## the light it took added evenly in 05's blue-grey. Optus's from photo 3a's spot stood 1.45 times 3a's against the turf
## and grey-brown low down (25, 35, 52 high, 41, 48, 59 low) where 3a is navy (14, 27, 45 and 24, 38, 64), with the same
## rise (11 Dec 2026). "gain": the MCG's sky drawn at photo 05's own level on screen (39, 45, 58), not at its ratio to
## the turf: the night turf is held near a fine day's (rules 2.112, 2.114), about four times 05's, and at 05's ratio the
## sky read as a dusk slate (80, 92, 117) over the stands (jury w7, 12 Dec 2026). So dark, the film's cool lows drew it
## navy (28, 40, 64); its tint brings back 05's blue-grey.
const NIGHT_SKY_FIT := {
	"mcg": {"glow": 0.3, "lift": Vector3(0.0055, 0.0064, 0.0104), "gain": 0.25, "tint": Vector3(1.42, 1.18, 0.89)},
	"optus": {"tint": Vector3(0.47, 0.68, 1.0)},
}
## The city's glow, a sphere drawn round the camera; made the first night it is needed.
var _glow: MeshInstance3D
## The last oval_night set (_windows): the wet film mirrors the city's glow by it.
var _night_k := -1.0   # the last oval_night set (_windows): the wet film mirrors the city's glow by it


## The city's windows after dark (the backdrop and far towers' oval_night): lit as the sun goes under, in full by
## the night look (PC checks pc8-pc12: the towers round the ground stood black at night, no window lit). With them the
## city's glow comes up over the horizon (oval3d_city_glow.gdshader; pc12: the night sky stood flat black).
func _windows(k: float) -> void:
	RenderingServer.global_shader_parameter_set("oval_night", k)
	if absf(k - _night_k) > 0.01:
		_night_k = k
		if env != null and not _stand_mats.is_empty():
			_glass_sky()
		if env != null and wet_kit > 0.5 and env.fog_enabled:
			_rain_haze(k)
	RenderingServer.global_shader_parameter_set("oval_city", float(CITY_GLOW_AT.get(ground, 1.0)))
	if _glow == null and k > 0.0 and oval != null:
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 24
		sphere.rings = 12
		var m := ShaderMaterial.new()
		m.shader = CITY_GLOW
		_glow = MeshInstance3D.new()
		_glow.name = "CityGlow"
		_glow.mesh = sphere
		_glow.material_override = m
		_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glow.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)   # drawn round the camera, wherever it is
		oval.add_child(_glow)
	if _glow != null and env != null:
		# while the sky is drawn it carries the glow itself (oval3d_sky.gdshader)
		_glow.visible = k > 0.0 and env.background_mode == Environment.BG_COLOR
		(_glow.material_override as ShaderMaterial).set_shader_parameter("backdrop", env.background_color)
		var fit: Dictionary = NIGHT_SKY_FIT.get(ground, {})
		(_glow.material_override as ShaderMaterial).set_shader_parameter("clear_gain",
				NIGHT_SKY_CLEAR * float(fit.get("gain", 1.0)))
		(_glow.material_override as ShaderMaterial).set_shader_parameter("glow_share", float(fit.get("glow", 1.0)))
		(_glow.material_override as ShaderMaterial).set_shader_parameter("lift", fit.get("lift", Vector3.ZERO))
		(_glow.material_override as ShaderMaterial).set_shader_parameter("sky_tint", fit.get("tint", Vector3.ONE))


## How lit the city's windows are with the sun alt degrees up: none from 10 up, all from 4 below.
static func windows_at(alt: float) -> float:
	return 1.0 - smoothstep(-4.0, 10.0, alt)   # pc13: none lit at the dusk game, when offices show


## A wet day beyond the turf and sky (rule 2.83): rain falls on screen and the far stands grey in
## it, the men's guernseys, hair and skin look wet (oval_wet, read by the player and head shaders),
## and by day the towers are on early, their light a second faint shadow and the glint in the wet
## turf. The graphics level sets how many drops fall (Oval3DQuality "rain").
func _wet_world(wet: bool) -> void:
	wet_kit = 1.0 if wet else 0.0
	RenderingServer.global_shader_parameter_set("oval_wet", wet_kit)
	_windows(1.0 if slot == VignetteKickoff.NIGHT else 0.0)
	Oval3DRain.haze(env, wet, maxf(_night_k, 0.0))
	_rain_haze(maxf(_night_k, 0.0))
	if _towers() != null:
		# the heads' haze shows against the dark cloud late and at night, hardly against a day's bright deck
		_towers().set_rain(wet, 1.0 - 0.7 * VignetteKickoff.daylight(slot))
	if not wet and oval.get("_far_view") == true:   # dry again: the surroundings' haze, not none
		oval.call("_backdrop_haze")
	var level := str(oval.get("quality")) if oval.get("quality") != null else ""
	var drops := int(Oval3DQuality.preset(level)["rain"])
	if rain != null and (not wet or rain.amount != drops):
		rain.queue_free()
		rain = null
	if wet and drops > 0 and rain == null:
		rain = Oval3DRain.new(oval, drops)
		oval.add_child(rain)
	if wet and slot != VignetteKickoff.NIGHT:
		fill.visible = true
		fill.rotation_degrees = Vector3(-58.0, 150.0, 0.0)
		fill.light_color = Color(0.98, 0.98, 0.98)
		fill.light_energy = WET_DAY_TOWERS
		# the towers and the roof's lamps are on under the rain's cloud, as at a late game (the Gabba's overcast photo,
		# 4.09 pm in rain: every head and the roof-edge lamps lit)
		_set_towers(maxf(_tower_level, float(TOWERS_ON[VignetteKickoff.TWILIGHT])))


## The air's own haze on a dry day (the York Park QA, 2026-11-22: far hills stayed as dark as
## near ones). Real air thins the far land toward the sky at the horizon. Here, on screen, a dark
## hill goes about a fifth of the way to the sky by 3 km, near half by 10 km and two thirds by
## 25 km (a clear winter's day; tools/visual/measure_day_tint3d.gd), and the ground itself (150 m
## across) about one part in a hundred. The haze is the seen sky's own horizon colour at its own
## brightness, so the far land meets the sky behind it, and it follows the sky as the clock moves
## it (warm at a late game, gone at night). A wet day keeps the rain's grey (Oval3DRain.haze).
## Cheap on a phone: one exponential per pixel.
const HAZE_DENSITY := 3.0e-5
## The rain's mist by day and late (_rain_haze): a grey veil lit by the cloud and the towers that adds light with
## distance. In the MCG rain photo (1 Apr 2024, from high behind the western goals) the far stands sit at 1.0 to 1.65
## times the mid turf and the far turf at 1.5, the near turf darker (0.6); the game drew the far stands at 0.3 to 0.9,
## deep navy, behind a mist of 0.025. Its thickness (of the depth haze's 40 to 280 m), its colour (a neutral grey: a
## warm one washed the stands beige) and its light, a level in the world like the turf's (not set for the exposure), so
## the veil keeps its share of the turf at any exposure. Thin enough that the far tiers, their seats and the lit strip
## under the roof still read through it, as in the photo.
const RAIN_DAY_HAZE := 0.6
const RAIN_HAZE_COLOUR := Color(1.0, 1.0, 1.0)
const RAIN_HAZE_TARGET := 0.26


## The dry day's haze: exponential fog at HAZE_DENSITY in the seen sky's horizon colour and
## brightness; none without a drawn sky, and the rain's grey left as it is on a wet day under an
## open sky.
## The rain's haze in daylight and late is the lit veil of the rain photo (RAIN_DAY_HAZE, RAIN_HAZE_COLOUR at
## RAIN_HAZE_TARGET on screen), going to the rain's dark grey (Oval3DRain.haze_colour) as night comes (share k): toward
## night its thickness and its light (thickness times brightness) each go to the night's.
func _rain_haze(k: float) -> void:
	if not env.fog_enabled:
		return
	var night := Oval3DRain.haze_colour(k)
	var sm: ShaderMaterial = env.sky.sky_material if env.sky != null and env.background_mode == Environment.BG_SKY else null
	if sm == null or k >= 1.0:
		env.fog_light_color = night
		env.fog_light_energy = 1.0
		env.fog_density = Oval3DRain.HAZE_DENSITY
		return
	var e := RAIN_HAZE_TARGET / RAIN_HAZE_COLOUR.get_luminance()
	var t := clampf(k, 0.0, 1.0)
	var dens := lerpf(RAIN_DAY_HAZE, Oval3DRain.HAZE_DENSITY, t)
	env.fog_density = dens
	env.fog_light_color = RAIN_HAZE_COLOUR.lerp(night, t)
	env.fog_light_energy = lerpf(RAIN_DAY_HAZE * e, Oval3DRain.HAZE_DENSITY, t) / dens


func _haze() -> void:
	if weather == VignetteWeather.WET and not roof_on():   # under a shut roof no rain's grey is drawn (apply's wet)
		return
	var sm: ShaderMaterial = env.sky.sky_material if env.sky != null else null
	if sm == null or env.background_mode != Environment.BG_SKY:
		env.fog_enabled = false
		return
	var hc = _sky_param(sm, "seen_horizon")
	if hc == null or (hc as Color).a == 0.0:
		hc = _sky_param(sm, "horizon")
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = HAZE_DENSITY
	env.fog_light_color = Color(hc as Color, 1.0)
	env.fog_light_energy = float(_sky_param(sm, "energy")) * float(_sky_param(sm, "view"))
	env.fog_sun_scatter = 0.0
	env.fog_aerial_perspective = 0.0
	env.fog_sky_affect = 0.0
	env.fog_height_density = 0.0


## The graphics level's cuts to this look (Oval3DQuality): the sun's shadow bands, whether a
## late game's plain stand shades the wing, the standing blades. High keeps the look as built.
func _quality() -> void:
	var level := str(oval.get("quality")) if oval.get("quality") != null else ""
	var p := Oval3DQuality.preset(level)
	Oval3DQuality.apply_sun(level, sun)
	if not bool(p["stand_shade"]):
		_stand_shade(false)
	blades_on = bool(p["blades"])


## The match film (Oval3D._film) applies the tone itself, after its own look, so the club rings
## drawn after it keep their exact club colour whatever the tone and exposure (rule 2.81). The
## environment hands the film its AgX, exposure and grade, and passes the picture through as it is.
var film: ShaderMaterial:
	set(v):
		film = v
		_tone_to_film()


## Hands the film the environment's AgX curve, exposure and grade, the camera's balance and the
## broadcast setting, then turns the environment's own tone and adjustment off, so the film
## applies them once.
func _tone_to_film() -> void:
	if film == null or env.tonemap_mode != Environment.TONE_MAPPER_AGX:
		return
	# Godot's own AgX curve settings (environment_storage.cpp, 4.7): white 2.0 on the Mobile renderer.
	var c: float = env.tonemap_agx_contrast
	const X := 0.18
	const WHITE := 2.0
	var toe := (1.0 / X - 1.0) * pow(X, c)
	var den := pow(X, c) + toe
	var slope := c * pow(X, c - 1.0) * toe / (den * den)
	var w := (WHITE - X) * (WHITE - X) / (1.0 - X) * slope
	film.set_shader_parameter("tone", true)
	film.set_shader_parameter("exposure", env.tonemap_exposure)
	film.set_shader_parameter("awp", Vector4(c, toe, slope, w))
	var adj := env.adjustment_enabled
	film.set_shader_parameter("grade", Vector3(env.adjustment_brightness if adj else 1.0,
			env.adjustment_contrast if adj else 1.0, env.adjustment_saturation if adj else 1.0))
	_balance()
	film.set_shader_parameter("broadcast", broadcast)
	_sky_tint()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.adjustment_enabled = false


## Sets that white balance (BALANCE) on the film.
## Under a shut roof the camera is balanced for the roof's lamps, the same at any hour: the day's balance, as every
## approved shut-roof check was drawn (apply at the day slot). Following the clock left it on the night's warm balance
## (red x1.23), which cast the bowl and the square outside peach (2026-11-30).
func _balance() -> void:
	if film != null:
		# E4: a wet overcast day already draws neutral grey cloud, sun and haze (_cloud_light); clear-day BALANCE cools it blue
		var wet_day := weather == VignetteWeather.WET and not roof_on() and slot != VignetteKickoff.NIGHT
		film.set_shader_parameter("balance", Vector3.ONE if wet_day else BALANCE.get(VignetteKickoff.DAY if roof_on() else slot, Vector3.ONE))


## The broadcast camera's white balance for each time of day (oval3d_film.gdshader): red, green
## and blue gains on the drawn light, found by tools/visual/capture_tv_colour.gd calibrate so a grey
## card lying on the open turf comes out grey. The sky light, the grass's bounce and the towers
## otherwise leave the whole picture blue-green (grass near (2, 49, 4), the card (21, 55, 57)).
const BALANCE := {"day": Vector3(0.948, 1.0, 1.052), "twilight": Vector3(0.95, 1.0, 1.06), "night": Vector3(1.229, 1.0, 0.931)}
## How bright the turf is drawn once its colour is read right (oval3d_ground.gdshader's
## true_colour): the grass's colour was turned to linear twice, which made it near black-green;
## read once it is several times lighter, and this brings open grass to a broadcast's brightness. 0.65 drew the sunlit
## turf too dark for its sky and stands; at 1.3, with the sun at 3.2, the shaded MCC sign stands 0.77 of the sunlit turf
## (photo 11: 0.79) and the sky 1.15 of it (photo 07: 1.08), from the photos' own spots (11 Dec 2026).
var turf_gain := 1.3
## 0 is rule 2.81's look as approved; 1 the broadcast colour: the turf's colour read right
## (turf_gain) and the camera's white balance (BALANCE). The director's pick, rule 2.114.
var broadcast := 1.0:
	set(v):
		broadcast = v
		if _applied:
			apply(weather, slot)


## How much of the sky's colour its light keeps in the broadcast colour (oval3d_sky.gdshader).
const SKY_LIGHT_TINT := 0.5


## How much of the sky's colour its light keeps: from 1 toward SKY_LIGHT_TINT as broadcast goes to 1.
func _sky_tint() -> void:
	if env != null and env.sky != null and env.sky.sky_material is ShaderMaterial:
		(env.sky.sky_material as ShaderMaterial).set_shader_parameter("light_tint", lerpf(1.0, SKY_LIGHT_TINT, broadcast))


## AgX exposure for each time of day, and the factor a wet day adds (measured with
## tools/visual/capture_turf3d.gd: open grass in each look against the fine day's).
## The late game's 2.81 was read off grass in the stands' shade on the far wing (at its 22 degree sun a stand shades
## about 25 m of it); in the open it blew the sunlit stands, and the squares outside, to white (Marvel, 2026-11-30, at
## mid afternoon and dusk). It now opens up as the day look does for the same sun (OPEN_UP "day" at 22 degrees).
const EXPOSURE := {"day": 1.0, "twilight": 1.5, "night": 1.91}
## The broadcast colour's factor on each look's exposure (night only).
const EXPOSURE_BROADCAST := {"night": 0.72}
## How much further a night under a ground's own towers opens up, with the towers' light cut to match
## (Oval3DTowers.CENTRE_LIGHT): the stands, lit only by the spill, come up to the turf as in the night photos. A roofed
## ground's lamps light its stands as well as its turf, so its night keeps EXPOSURE (Optus, photo 3a's spot: opened up,
## its turf ran to G 227 against the photo's 180).
const TOWER_NIGHT_OPEN := 2.8
## The towers' light on a wet day or twilight, lit early under the cloud (the night's are 1.6 and 0.5).
const WET_DAY_TOWERS := 0.35
## A wet night's exposure against a clear night's, for a camera outside a shut roof.
const WET_NIGHT_OUTSIDE := 1.35
## How far a wet day's picture falls as the sun behind the cloud sinks to SUN_LOW (from its height at about 1 pm).
const WET_LOW_SUN := 0.88
## The factor a wet day adds to each look's exposure.
## The PC check of 2026-11-30 found wet turf drawn paler and brighter than a fine day's (MCG, Adelaide: open grass 100,
## 126, 49 wet against 66, 95, 23 fine): soaked grass under cloud reads a little darker and as green, so the day looks
## open up less and the greying is lighter.
## Rain at dusk is the same cloud as rain by day with less light behind it: its look opens up by no more than a wet
## day's (PC check pc4, 2026-12-01: at 1.25 on twilight's 1.5 the wet dusk drew brighter than a wet early afternoon,
## frame mean 106 against 93).
## A wet day now keeps the day's exposure (11 Dec 2026, MCG from photo 07's spot: at 1.25 under the day's stronger sun the
## open grass ran to 91, 128, 53 against the overcast photos' 77, 108, 50 and 96, 105, 56); at 1.0 it is 79, 114, 44. The
## dusk keeps its share of it (0.9 of a wet day's, as before). A wet night keeps the night's exposure: at 1.84 its turf
## under the towers ran half as bright again as a clear night's (linear Y 0.59 against 0.38) and above a fine day's; soaked
## grass under the same towers is no brighter (11 Dec 2026, MCG from photo 07's spot: at 1.0 it is 0.38).
const EXPOSURE_WET := {"day": 1.0, "twilight": 0.6, "night": 1.0}
## Under cloud, the grass's bounce against the sky's own grass colour (_cloud_light): the turf's own throw-back, measured
## with grey cards (photo R2's spot, 13 Dec 2026).
## Held at the sky's own 1 since 16 Dec 2026: at 4.9 the bounce lit every face that sees the grass lime green (goal posts,
## light-tower heads, the city, the ground outside; the director's fly-around, 43fdc94f 00:56 "fix it so white is white").
const WET_GRASS_BOUNCE := 1.0
## By day the same (_sky_light, fine and hot): at 1 a grey card facing down over the open turf drew 0.051 of a flat one
## in the sun, against the 0.51 the turf itself reads as; at 7.8 it is the turf's own (grey cards at photo 01's light,
## 13 Dec 2026; the stands see it only where the grass is in view, grass_view).
## Held at the sky's own 1 since 16 Dec 2026, as on 13 Dec: at 7.8 every face that sees the grass read lime green (goal
## posts, light-tower heads, the city and the ground outside; the director's fly-around, 43fdc94f 00:56).
const DAY_GRASS_BOUNCE := 1.0
## The overcast you see on a wet day, on screen (_sky_view): near white, as a deck of cloud is in the photos, the turf
## under it about a fifth of its brightness (Gabba 3 Feb 2008 and Adelaide Oval 27 Nov 2008, Flickr CC BY-SA, turf to sky
## 0.19 and 0.16; the game 0.19 from photo 07's spot, where 0.5 drew a dark slate sky and 1.49).
## Late in rain the sky behind the towers is dark cloud, not a white deck: in the MCG rain photo (1 Apr 2024, from high
## behind the western goals, towers on) the cloud at the top of the frame is 0.75 times the mid turf and the lit rain over
## the far roof 1.6 times, where the game drew both at about 8. The day keeps its brighter deck; only the light differs.
## On screen, so set for each look's own exposure (EXPOSURE_WET). Under a full deck the cloud against the turf hardly
## changes with the sun's height, so the wet day holds the late photo's ratios too (at 2.2 the day's sky stood 4.9 to
## 5.9 times the turf, white, the towers and roofline lost in it).
## The day's deck is as bright from the top of the frame to the roofline: photo R2 (grey day, 2022) reads 248 to 250
## top to bottom and the 2019 overcast MCG photo (J. S. Barber, CC BY 2.0) 0.98 top over low, where the deck lit only
## low by the rim drew 0.71. The day's light reaches up the whole deck (WET_DAY_RIM_REACH; the rain at dusk keeps
## WET_SKY_PAINT's) and its target drops so the deck over the roofline keeps its brightness (0.099 linear from R2's spot,
## 13 Dec 2026); the deck's level against the stands was already past R2's floor (sky 6.7 times the beam face, the
## photo's sky at clip: at least 3.2), so only the slope changes. The seen sky is not in the light (the cubemap pass):
## the stands read the same before and after.
const WET_SKY_TARGET := {"day": 0.222, "twilight": 0.2}
const WET_DAY_RIM_REACH := 2.5
## The rain's cloud as seen (_cloud_light): dark textured grey (lit tops, darker bellies), blue-grey and darker upward
## (zenith; the photo's top of frame 106, 112, 121) and lit a neutral grey low down by the towers' light in the rain
## (rim, at rim_energy), so it rises about twice from the top of the frame to the roofline, as in the rain photo (at 1.0
## the roofline stood 2.0 times the turf against 1.59). The top of the frame is low cloud, lit mostly by that light on its
## underside, so how high it reaches up the cloud (cloud_rim_reach) sets the top: at the clear sky's 0.5 the top stood 0.5
## times the turf against the photo's 0.75, whatever the cloud's own paint (doubled, 0.55).
const WET_SKY_PAINT := {"lit": Color(0.21, 0.225, 0.267), "dark": Color(0.075, 0.087, 0.111),
		"zenith": Color(0.19, 0.2, 0.225), "rim": Color(0.8, 0.8, 0.79), "rim_energy": 0.85, "cloud_rim_reach": 0.58}


## How far a ground's own towers are up in each look (Oval3DTowers): full at night; at a late
## game they are already on, as at every twilight match, their heads lit and a little light on
## the ground under the low sun.
const TOWERS_ON := {"day": 0.0, "twilight": 0.12, "night": 1.0}
## How far up the ground's towers were last set.
var _tower_level := 0.0


## The ground's towers, when it has them (Oval3DTowers.banks); null otherwise.
func _towers() -> Oval3DTowers:
	var t = oval.get("towers")
	return t if t is Oval3DTowers and not (t as Oval3DTowers).banks.is_empty() else null


## Sets the ground's towers k of the way up (0 off, 1 a night game), when it has them.
func _set_towers(k: float) -> void:
	_tower_level = k
	var t = oval.get("towers")
	if t is Oval3DTowers:   # a ground lit from its roof has no towers, but its lamps glow (RING_LAMPS)
		(t as Oval3DTowers).set_level(k)


## The night's light from the ground's own towers (Oval3DTowers): they light the ground and throw
## the men's shadows, so the old night light is off.
func _tower_night(wet: bool) -> void:
	fill.visible = false
	fill.light_energy = 0.0
	sun.light_energy = 0.0
	sun.shadow_enabled = false
	sun.visible = false
	# The stands and the roof catch the spill from the towers and the stands' own lights.
	env.ambient_light_color = Color(0.42, 0.46, 0.5)
	env.ambient_light_energy = 0.3
	if wet:
		env.ambient_light_energy *= 1.1


## The night look: a flat backdrop, ambient from one colour, no sky reflections, the main lights
## from behind the far wing and a weaker set from the other side (sun and fill), a little dimmer
## and bluer when wet; the ground's own towers take over when it has them (_tower_night).
## Night: the towers, high and cool white from behind the far wing, a weaker set from the other
## side, under one dark sky colour (rule 2.80's sky light is the daylight).
func _night(wet: bool) -> void:
	env.sky = null
	env.background_mode = Environment.BG_COLOR
	var sky: Array = VignetteWeather.sky(weather, slot)
	env.background_color = sky[1] if sky.size() > 1 else NIGHT_SKY
	if wet:
		# rain cloud lit from below is a neutral grey, not the wet palette's brown (MCG from photo 07's spot, 11 Dec 2026)
		var l := env.background_color.get_luminance()
		env.background_color = Color(l, l, l * 1.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# The backdrop is one flat colour, not a sky: mirrored in the turf at a low angle it
	# lays a grey film over the grass. The wet sheen comes from the lights instead.
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var pitch: float = NIGHT_PITCH.get(ground, -58.0)
	sun.rotation_degrees = Vector3(pitch, 150.0, 0.0)
	sun.light_color = Color(0.97, 1.0, 0.97)
	sun.light_energy = 1.6
	fill.visible = true
	fill.rotation_degrees = Vector3(pitch, -30.0, 0.0)
	fill.light_color = Color(0.92, 0.95, 1.0)
	fill.light_energy = 0.5
	# pc14 (Marvel): the old green fill (0.4, 0.46, 0.4) leaned the facades green after dark (+3); pc16: a neutral one
	# (0.43, 0.43, 0.41) swung grey concrete and the shut roof mauve through the night's warm balance (hue ~300, sat
	# 0.18). Halfway between, and the rain's blue on the main light kept small (the wet paving read teal)
	env.ambient_light_color = Color(0.415, 0.445, 0.405)
	env.ambient_light_energy = 0.35
	# Lamps ring the bowl and light the grass from every side, so the stands and the roof throw no one hard shadow
	# across it: only the men, the umpires and the ball keep theirs (Optus at night from photo 3a's spot, 11 Dec 2026:
	# a jagged roof shadow lay over a third of the pitch, where the photo is evenly lit).
	sun.shadow_caster_mask = Oval3DTowers.SHADOW_LAYER
	if wet:
		sun.light_energy *= 0.85
		sun.light_color = sun.light_color.lerp(Color(0.93, 0.95, 1.0), 0.4)
		env.ambient_light_energy *= 1.1
	var tint: Vector3 = NIGHT_LIGHT.get(ground, Vector3.ONE)
	if tint != Vector3.ONE:
		sun.light_color = _tinted(sun.light_color, tint)
		fill.light_color = _tinted(fill.light_color, tint)
		env.ambient_light_color = _tinted(env.ambient_light_color, tint)
	if _towers() != null:
		_tower_night(wet)


## A light's colour times `t`, worked in linear light.
static func _tinted(c: Color, t: Vector3) -> Color:
	var l := c.srgb_to_linear()
	return Color(l.r * t.x, l.g * t.y, l.b * t.z).linear_to_srgb()


## The even fill's colour under the shut roof.
const INDOOR_AMBIENT := Color(0.93, 0.91, 0.87)
## The even fill's energy under the shut roof.
const INDOOR_AMBIENT_ENERGY := 0.65
## The share of the fill a face loses under the shut roof, turned straight down, half down, level, half up, up.
const INDOOR_SHADE := [0.8, 0.6, 0.3, 0.05, 0.0]
## The same for the roof itself (GroundModels.ROOF_LAYER), whose lamps hang under it: the 2019 roof-shut photo shows
## its underside dark charcoal and its trusses only a dim grey over the lit bowl, whichever way a face turns.
const INDOOR_ROOF_SHADE := [0.45, 0.7, 0.87, 0.85, 0.8]
## The share of the roof's colour taken toward grey under it shut: the photo's underside is a warm grey (median sRGB
## 78, 72, 58), where the olive soffit under the lamps' warm light went brown (PC checks: 39, 27, 6 in 17c, 58, 46, 33
## in 17d with its trusses at 121, 105, 97, twice the underside; the photo's truss lines reach about 113).
const INDOOR_ROOF_GREY := 0.85
## The roof's lamps' colour, on both lights.
const INDOOR_LIGHT := Color(1.0, 0.97, 0.92)
## The main lamps' energy.
const INDOOR_LIGHT_ENERGY := 0.7
## The roof's lamps on the far side, which light the near stands' seats from the front (no shadow).
const INDOOR_FILL_ENERGY := 0.45
## How much the mown stripes show under the shut roof (stripe_amount; 0.16-0.24 outdoors).
const INDOOR_STRIPES := 0.04
## The share of the cut's light/dark difference drawn under an open sky (the shader's stripe_contrast). Measured in linear
## light down a strip of turf, light band over dark: the photos read 1.06 (MCG 05, night), 1.07 and 1.08 (Optus 2a, shade
## and sun), where the full cut drew 1.26 to 1.28 (MCG day and night, Optus day) and 1.47 (Optus night) (11 Dec 2026).
## The shut roof's cut is fitted to its own photo and keeps the full share.
const STRIPE_CONTRAST := 0.27
## Soaked turf in heavy rain shows almost no cut (the MCG rain photo, 1 Apr 2024, Flickr CC BY-SA, from high behind the
## western goals: a muted mid green, the bands barely there).
const WET_STRIPE_CONTRAST := 0.1
## A dry ground's own share of STRIPE_CONTRAST in a look, fitted to its photo's cut: Optus at night drew 1.134 light over
## dark against photo 3a's 1.080, and 1.083 at 0.4. Optus by day is measured across the picture, not down one strip (a
## straight strip lines up with a straight cut but crosses a checker): the 90th over the 10th percentile of linear light,
## smoothed 0.6% and detrended over 6% of the width; photo 2a reads 1.132 in the stand's shade and 1.135 in the sun, the
## game 1.121 and 1.082 at 1.0, 1.138 and 1.129 at 2.5 (12 Dec 2026).
## The MCG's diamonds by day: photos 10 (2023) and 03 read 1.27 to 1.50 light over dark in the sun, the game 1.08 to 1.15
## at 1.0 (22 Dec 2026); at night photo 05's faint 1.06 stands.
const STRIPE_FIT := {"optus": {"day": 2.5, "twilight": 2.5, "night": 0.4}, "mcg": {"day": 2.5, "twilight": 2.5}}
## Grounds whose grass past the boundary is the field's own green (the MCG: photos 03, 10 and 11 show one colour from the
## line to the fence; the shared apron drew a darker ring there, 22 Dec 2026).
const APRON_AS_TURF := ["mcg", "victoria_park", "engie", "gmhba", "sky", "waca", "football_park", "subiaco", "waverley_park", "bruce",
	"jiangwan", "accor", "marrara"]
## A dry ground's turf colour in each look, fitted to its photos from their own spots (oval3d_ground.gdshader turf_fit:
## a multiplier on red, green and blue with the brightness kept; slots VignetteKickoff's). Turf medians, sRGB red/green
## and blue/green, game before -> photo: MCG day 0.71, 0.39 -> 0.86, 0.57 (photo R1, taken 35 min after sunset under the
## lights, so its colour only: sunlit photo 07, 11 am, reads 0.93, 0.56; Optus 2a's shade reads 0.88, 0.57); MCG night
## 0.78, 0.49 -> 0.73, 0.28 (photo 05; the game now 0.74, 0.29 at its ruled brightness, rule
## 2.114). Each frame from its photo's own spot (12 Dec 2026). The late look keeps the day's. Every ground's turf is
## the broadcast's (DAY_TURF_FIT, NIGHT_TURF_FIT, rule 2.114), its grass's own tint (GRASS_TINT) the one difference:
## no ground gets a colour fitted to its own photos, and cricket photos are never the turf spec (Optus 2a, Jan 2018,
## reads a yellow R/G 1.15 in the sun; the First Test 2022 a green 0.70; Optus's own fit to 2a drew the game yellow).
const DAY_TURF_FIT := Vector3(1.3, 1.0, 1.42)
## The night's, as DAY_TURF_FIT (photo 05).
const NIGHT_TURF_FIT := Vector3(0.92, 1.0, 0.57)
const TURF_FIT := {
	"mcg": {"day": DAY_TURF_FIT, "twilight": DAY_TURF_FIT, "night": NIGHT_TURF_FIT},
	"optus": {"day": DAY_TURF_FIT, "twilight": DAY_TURF_FIT, "night": NIGHT_TURF_FIT},
}
## Soaked turf's colour, as a multiple of each band's own brightness: the rain photo's muted olive (mid turf 115, 134, 65,
## where the game's wet turf drew 85, 127, 46 by day and 66, 93, 40 late, a third too green). WET_TURF_FIT is the share
## of the dry colour taken to it; the 0.95 keeps soaked grass a shade darker.
const WET_TURF_HUE := Color(0.88, 1.075, 0.606)
const WET_TURF_FIT := 0.8
## A wet day's turf from the rain photo's spot (wet_mcg_2024-04-01): near the camera 0.60 of the mid turf, the far side
## 1.53 (ours 0.93 and 1.24, the haze giving 0.22 of the far's; with no haze the turf drew flat, 0.95 and 1.02). The
## soaked grass brightens the flatter the eye meets its water, in its own green (oval3d_ground wet_sky): dim the grass
## seen straight down, share and pow the curve, max its ceiling. Fitted on both wet looks with the mid turf's
## brightness held (late: far 1.60; early afternoon: 1.44). The near turf meets the eye at nearly the mid turf's angle
## from this spot, so the angle takes it only to about 0.83.
const WET_TURF_MIRROR := {"share": 1.6, "pow": 2.0, "max": 5.0, "dim": 0.33}


## The shut roof's look: the day's sun kept for the roof's top, the sky's light read (the night's
## backdrop kept), the lamps from two sides 60 degrees up, the even fill, no sky reflections, the
## roof itself unlit by the lamps, and the towers off.
## Under a shut roof (GroundModels.ROOFS: Marvel, shut in every match) the ground is lit by the roof's own lights
## at any hour, not by the sky (the fault audit of 2026-11-28: the outdoor sky's blue lit the shut bowl and its grey
## seats read blue-grey). Neutral white light from the roof's lamps (about 5200 K) round the bowl, two lights from
## opposite sides 60 degrees up, and an even
## warm-neutral fill from the roof and the stands; no sky reflections (the roof hides the sky). The sky stays
## drawn behind, for anything seen outside. The stadium throws no shadow under it (GroundModels.set_roof); the men
## keep theirs.
func _indoor() -> void:
	if sun.visible and slot != VignetteKickoff.NIGHT:
		_roof_top = Vector3(sun.light_color.r, sun.light_color.g, sun.light_color.b) * sun.light_energy
	if env.sky == null:
		# the lamps' look reads the sky's light (_light_stands), but at night the dark backdrop stays behind the roof
		var bg_mode := env.background_mode
		var bg := env.background_color
		_sky_light(false)
		if slot == VignetteKickoff.NIGHT:
			env.background_mode = bg_mode
			env.background_color = bg
	fill.visible = true
	fill.rotation_degrees = Vector3(-60.0, -20.0, 0.0)
	fill.light_color = INDOOR_LIGHT
	fill.light_energy = INDOOR_FILL_ENERGY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = INDOOR_AMBIENT
	env.ambient_light_energy = INDOOR_AMBIENT_ENERGY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	sun.visible = true
	sun.rotation_degrees = Vector3(-60.0, 160.0, 0.0)
	sun.light_color = INDOOR_LIGHT
	sun.light_energy = INDOOR_LIGHT_ENERGY
	sun.shadow_enabled = true
	# the lamps hang under the roof: it takes none of their light (GroundModels.ROOF_LAYER)
	sun.light_cull_mask = 0xFFFFF & ~GroundModels.ROOF_LAYER
	fill.light_cull_mask = 0xFFFFF & ~GroundModels.ROOF_LAYER
	_set_towers(1.0)   # under a shut roof the lamps are on at any hour (photos of 1 July 2022 and 26 May 2024)


## Every layer throws the sun's shadow (the light's own default).
const ALL_CASTERS := 0xFFFFFFFF
## The street light's colour outside at night.
const STREET_LIGHT := Color(1.0, 0.95, 0.88)   # the square's white LED poles (2024-25 night photos read white)
## The street light's energy outside at night.
const STREET_ENERGY := 0.18
## The light outside a moving roof while lamps light the bowl.
var outdoor: DirectionalLight3D


## While lamps light the bowl (_lamps) they leave the outside and the roof's top; outside a moving
## roof, the day's sun (day_sun) or else the street light, white through the camera's balance.
## Outside a ground whose roof moves (GroundModels.OUTSIDE_LAYER) while lamps light the bowl (_lamps): the lamps
## leave it, and it keeps the day's own sun under a shut roof by day, or by night a street's dim warm light from
## overhead (the night's sky light and the bowl's spill do the rest). Otherwise the one sun lights both.
func _outdoor(day_sun: Dictionary) -> void:
	sun.light_cull_mask = (sun.light_cull_mask & ~GroundModels.OUTSIDE_LAYER) if _lamps else (sun.light_cull_mask | GroundModels.OUTSIDE_LAYER)
	fill.light_cull_mask = (fill.light_cull_mask & ~GroundModels.OUTSIDE_LAYER) if _lamps else (fill.light_cull_mask | GroundModels.OUTSIDE_LAYER)
	# the rim lamps of an open roof at night hang under its edge and shine down: the roof's top takes none of their
	# light (PC check pc4: it glowed cream-white over the dark city from the air)
	if _lamps:
		sun.light_cull_mask &= ~GroundModels.ROOF_LAYER
		fill.light_cull_mask &= ~GroundModels.ROOF_LAYER
	outdoor.visible = _lamps and oval != null and GroundModels.ROOFS.has(ground)
	if not outdoor.visible:
		return
	if not day_sun.is_empty():
		_set_light(outdoor, day_sun, 1.0)
		outdoor.shadow_enabled = true
	else:
		outdoor.rotation_degrees = Vector3(-70.0, 30.0, 0.0)
		# white as the photos read it through whichever balance the camera has (the night's warm one, roof open,
		# turned the square orange-brown, 2026-11-30)
		var bal: Vector3 = BALANCE.get(VignetteKickoff.DAY if roof_on() else slot, Vector3.ONE)
		var w: Vector3 = Vector3.ONE / bal   # neutral white through the camera (the day balance left the paving cyan, pc9)
		var c := Color(STREET_LIGHT.r * w.x, STREET_LIGHT.g * w.y, STREET_LIGHT.b * w.z)
		var m := maxf(c.r, maxf(c.g, c.b))
		outdoor.light_color = c / m
		outdoor.light_energy = STREET_ENERGY * m
		outdoor.shadow_enabled = false


## Under the shut roof, the look outside for the hour: its sky behind, and the outside's own light (_outdoor).
## The PC check of 2026-11-30 (archive marvel/lighting/pc2) traced the shut roof's tan square and black facade here:
## following the clock left `slot` and the stands' light on the night's look (built last), and this path never set them
## back, so outside took a quarter of the lamps' warm fill and no sky. The look's slot and the stands' light now follow
## the hour, and the outside's sun stands where the clock puts it (it stood at the look's own 52 degrees).
func _outside_look(now: Dictionary) -> void:
	var s := str(now.get("slot", slot))
	outdoor.visible = bool(now.get("out_on", false))
	if outdoor.visible:
		_set_light(outdoor, now["out"], 1.0)
		outdoor.shadow_enabled = bool(now.get("out_shadow", false))
		if s != VignetteKickoff.NIGHT and weather != VignetteWeather.WET and clock != null:
			outdoor.basis = clock.basis_at(hour, clampf(clock.sun_altitude(hour), SUN_LOW, SUN_HIGH))
	if (now["sky"] as Dictionary).is_empty() or int(now["env"]["background_mode"]) == Environment.BG_COLOR:
		env.background_mode = Environment.BG_COLOR
		env.background_color = now["env"]["background_color"]
	elif env.sky != null:
		env.background_mode = Environment.BG_SKY
		_set_sky(now["sky"])
	if outdoor.visible and s != VignetteKickoff.NIGHT and clock != null:
		_golden(clock.sun_altitude(hour), outdoor)
	if clock != null:
		_windows(windows_at(clock.sun_altitude(hour)))
	if s != slot or not _outside_lit:
		slot = s
		_outside_lit = true
		_light_stands()
	_balance()
	_glass_sky()


## Whether the outside's slot and stands' light have been set since the last apply.
var _outside_lit := false
## The look (slot and ambient source) the stands' light was last worked out for (_light_stands). Following the clock
## builds the night's look last, so under an open sky the stands kept the night's light by day: no grey correction,
## every face turned down took the grass's full green (Optus's roof steel, R-day r2, 11 Dec 2026).
var _stands_for: Array = []


## Lamps all round (_lamps): the stadium throws no shadow. Under the sun its shadows are back.
var _lamps := false


## Under a ground's roof: the stadium casts no shadow while lamps light the bowl, and does under the sun.
func _stadium_shadows() -> void:
	if ground == "" or oval == null or not GroundModels.ROOFS.has(ground):
		return
	var gr := oval.find_child("Ground", true, false)
	if gr != null:
		GroundModels.stadium_shadows(gr, not _lamps)


## Is the ground's roof shut (GroundModels.ROOFS)? Its look is then the roof's lights (_indoor).
func roof_on() -> bool:
	if ground == "" or oval == null or not GroundModels.ROOFS.has(ground) or outside_view:
		return false
	var gr := oval.find_child("Ground", true, false)
	return gr != null and GroundModels.roof_shut(gr, ground)


## The camera is outside a shut roof (the pre-game square, the helicopter): it sees the stadium under the real sky, so
## the look is the open sky's, with the stadium's own shadows on the square, and the shut roof stands in the sun. Inside
## it the roof's lamps light the bowl (_indoor); the two are never in one shot. The PC checks of 2026-11-30 (archive
## marvel/lighting/pc1-pc3) showed the indoor look leaking outside (a tan square, a dark facade, no stadium shadow)
## however the outside was relit, so the look now follows where the camera stands.
var outside_view := false
## The shut roof's bounds in the world, measured once.
var _roof_box := AABB()


## Whether the camera stands outside the shut roof (outside its box, or above it); when that
## changes, the look again (roof_changed).
func _check_view() -> void:
	if ground == "" or oval == null or not GroundModels.ROOFS.has(ground) or not _applied:
		return
	var cam: Camera3D = oval.get("camera")
	var gr := oval.find_child("Ground", true, false)
	if cam == null or gr == null:
		return
	if _roof_box.size == Vector3.ZERO:
		var first := true
		for n in gr.find_children(str(GroundModels.ROOFS[ground]["shut"]) + "*", "", true, false):
			for v: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false) + ([n] if n is VisualInstance3D else []):
				var b: AABB = v.global_transform * v.get_aabb()
				_roof_box = b if first else _roof_box.merge(b)
				first = false
		if first:
			return
	var p := cam.global_position
	var inside := p.x > _roof_box.position.x and p.x < _roof_box.end.x and p.z > _roof_box.position.z \
			and p.z < _roof_box.end.z and p.y < _roof_box.end.y
	var out := not inside and GroundModels.roof_shut(gr, ground)
	if out != outside_view:
		outside_view = out
		roof_changed()


## The roof was opened or shut (GroundModels.set_roof): the look again for the roof as it now is.
func roof_changed() -> void:
	if not _applied:
		return
	if clock != null:
		follow_clock(weather, clock)
	else:
		apply(weather, slot)


## The sun's turn for this look, `alt` degrees up (the look's own height, where its brightness
## was measured) at the compass bearing the real sun has over this ground at the look's bounce:
## the match's own clock when it follows one, else the ground's place mid-season. The sun is in
## the north at every Australian ground, so the north side of a stadium is the sunlit one
## (Oval3DSunClock.sun_basis; each ground's bearing in data/ground_places.json).
func _real_sun(alt: float) -> Basis:
	var c := clock if clock != null else Oval3DSunClock.for_match(_ground_name(), "", slot)
	var h := float(Oval3DSunClock.KICKOFF.get(slot, c.kickoff)) if clock != null else c.kickoff
	return c.basis_at(h, alt)


## The ground's name as the clock knows it: Oval3D's ground, or the name of the model it shows.
func _ground_name() -> String:
	var g := str(oval.get("ground")) if oval != null and oval.get("ground") != null else ""
	if g != "" or ground == "":
		return g
	for name in GroundModels.GROUNDS:
		if GroundModels.GROUNDS[name] == ground:
			return name
	return ""


## The colour of the sky's light on a fine day, apart from the sky you see (the York Park and SCG
## QA, 2026-11-22: shaded concrete read lavender). The seen sky's deep blue overhead, lighting a
## shaded wall, made its grey a strong blue (saturation 0.66 on screen after the broadcast tone,
## measured with tools/visual/measure_day_tint3d.gd on a real GPU); a TV camera balanced for the
## sun sees shade only a little cool. This light keeps shade cool (about 0.3) and sunlit grey
## near neutral, and leaves the turf's green as it was. Checked against Google Earth's nadir of
## Optus (2026-11-23): the truss shadow on the white roof, blue over red 1.13 here against 1.10
## (it was 1.37), and the shaded bronze cladding, 54 64 85 against 48 63 79 (it was 72 98 156).
## The zenith, which lights a roof, is the greyer; the horizon, which lights a wall, the bluer.
const DAY_LIGHT_ZENITH := Color(0.46, 0.49, 0.53)
## The fine day's sky light at the horizon.
const DAY_LIGHT_HORIZON := Color(0.72, 0.78, 0.86)
## The hot day's sky light overhead.
const HOT_LIGHT_ZENITH := Color(0.515, 0.55, 0.595)


## Rule 2.80, sky light: the sky lights the ground and the men (ambient and reflections from it),
## the grass bounces light up and the stands round the ground darken the sides. Rule 2.84: the
## sky you see for the weather. Values copied from the approved prototype (capture_look3d.gd).
func _sky_light(hot: bool) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = SKY_SHADER
	sm.set_shader_parameter("clouds_tex", _cloud_noise())
	var sky := Sky.new()
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	sm.set_shader_parameter("grass_energy", DAY_GRASS_BOUNCE)
	if hot:
		# The sun high and hard, the sky pale with glare, cloudless.
		sun.basis = _real_sun(68.0)
		sm.set_shader_parameter("energy", 1.2)
		sm.set_shader_parameter("zenith", HOT_LIGHT_ZENITH)
		sm.set_shader_parameter("horizon", Color(0.82, 0.86, 0.9))
		# The sun to its sky light as on a fine day (11 Dec 2026, MCG from photo 07's spot: at 4.5, 18% of the stands
		# blew to white; now 12%, a fine day's 10%, the turf a little brighter than a fine day's).
		sun.light_energy = 2.74
		sun.light_color = Color(1.0, 0.96, 0.88)
		_sky_look({"cover": 0.06, "sun_halo": 1.2, "target": 0.7, "seen_horizon": Color(0.66, 0.78, 0.92, 1.0),
				"seen_zenith": Color(0.2, 0.42, 0.82, 1.0), "sky_curve": 0.45})
	else:
		# A fine winter's day: blue, a few fair-weather clouds, the sun's glare round it.
		sun.basis = _real_sun(52.0)
		sm.set_shader_parameter("energy", 1.4)
		sun.light_energy = DAY_SUN_ENERGY
		sun.light_color = DAY_SUN_COLOUR
		# The seen sky as approved (rule 2.84); its light a paler, greyer blue (DAY_LIGHT_ZENITH).
		sm.set_shader_parameter("zenith", DAY_LIGHT_ZENITH)
		sm.set_shader_parameter("horizon", DAY_LIGHT_HORIZON)
		sm.set_shader_parameter("seen_zenith", Color(0.22, 0.43, 0.78, 1.0))
		sm.set_shader_parameter("seen_horizon", Color(0.68, 0.78, 0.88, 1.0))
		_sky_look({"cover": 0.32, "cloud_lit": Color(1.0, 1.0, 1.0), "cloud_dark": Color(0.62, 0.66, 0.74),
				"sun_halo": 0.35})


## Rule 2.80's late game ("C late games"): the sun 22 degrees up (about 4.30 pm in winter), so a
## stand's top, 24 m up and 34 m back from the fence, shades about 25 m of the wing below it; the
## clouds warm on the sun's side (the approved late-game sky, rule 2.84). The sun stands where it
## really does over the ground at a twilight bounce (_real_sun): low in the north-west in winter.
func _late_game() -> void:
	var sm: ShaderMaterial = env.sky.sky_material
	sun.light_energy = 3.35
	sun.basis = _real_sun(22.0)
	sun.light_color = Color(1.0, 0.9, 0.76)
	sun.directional_shadow_max_distance = 320.0
	_stand_shade(true)
	_sky_look({"cover": 0.4, "cloud_lit": Color(1.0, 0.93, 0.82), "cloud_dark": Color(0.56, 0.57, 0.64), "sun_halo": 0.55,
			"cloud_sun": 0.8, "target": 0.8})


## The light on a ground's model (director, 2026-11-21: roof undersides "grey, a faint green
## tint"). The sky's light map is the view from the centre square: below the horizon it is all
## sunlit grass, right for the men and the turf. A stand is not on the grass: a roof's underside, a
## tier's soffit or a canopy outside the ground faces seats, concrete and paving, yet took the full
## grass green. So the model's surfaces (oval3d_stand.gdshader) take the sky's light as if that
## grass were grey, keeping STAND_GREEN of its colour: faces turned up are lit as before, faces
## turned down go grey. At night the light is one colour already, so nothing changes. The men, the
## turf, the goalposts and the seats keep the sky's own light, and so does the land round a ground
## (GroundModels' surrounds, meta open_ground): it lies in the open under the sky like the turf.
const STAND_GREEN := 0.15    # how much of the grass's colour the stands' grey keeps
## The stands' shader (light_stands).
const STAND_SHADER := preload("res://scripts/ui/match/oval3d_stand.gdshader")
## Share of the sun a translucent roof membrane passes to its underside (a PTFE sheet passes about 10-15%;
## tuned by eye against the Gabba's 2019 photo sphere).
const MEMBRANE_THROUGH := 0.45
## A ground's night light, red, green and blue in linear light, at the same brightness (its luminance 1): photo 3a (Optus,
## 22 May 2026 night) has the bowl a neutral grey under the LED floodlights (median sRGB 113, 112, 103), where the night's
## warm film balance left the game's bowl rosy-brown (187, 169, 160) and its turf too red (11 Dec 2026).
const NIGHT_LIGHT := {"optus": Vector3(0.853, 1.048, 0.992)}
## How steeply a ground's night lights come down (the main set's and the weaker set's pitch; -58 elsewhere). Optus's
## lamps ring the roof's inner edge and light every side of the bowl alike; from behind the far wing at 58 degrees the
## near and middle rings faced them head-on and drew 0.64 to 0.98 of the turf against photo 3a's 0.36 to 0.53 (11 Dec 2026).
const NIGHT_PITCH := {"optus": -75.0}
## The seating bowl under a translucent roof (its seats, and the model's materials named in "mats") takes the light the
## lit membrane above it gives off, as a share of what lights the membrane: by day the sun through the fabric
## (`through`), after dark the floodlit bowl off its underside ("night", linear). Only higher than "from" m,
## the tier open to the membrane (Optus: the middle tier's seats end at 19.7 m, the upper tier's start at 20; the middle
## tier sits under the upper one, and lit as well it washed out pale pink). The engine lights
## a seat from the sky and the sun alone, so in the roof's shadow the upper tier read near black (Optus from photo 3a's
## spot by day, upper tier to sunlit turf 0.017; the 2021 and 2025 day photos from high up show every row, 0.15 to 0.30).
## "day" fitted from photo 2a's spot: sunlit turf is 3.16x the upper tier there; 1.5 gave 3.88x, 1.9 gives 3.13x, and
## the middle and lower tiers (below "from") don't move (12 Dec 2026).
## "night" fitted from photo 04's spot (25 Dec 2026): the top tier's empty seats are plain grey there and in photo 3a, 0.6 to
## 0.75 of the bottom tier's, and ours were 0.25 of them and blue; the light is bluish because the night's film is warm.
## "part": the share a thing takes that hangs out in the open (the speaker boxes, photos 1a and 2a; the letters, 1c).
const ROOF_FILL := {"optus": {"from": 19.85, "mats": ["seats", "terrace", "riser", "aisle", "aisle_step",
		"aisle_step_up", "optus_tread", "strut", "optus_strut", "portal_white", "portal_inside", "deck",
		"sign_teal", "gantry_lamp", "optus_pod"],
		"day": 1.9, "night": Vector3(1.157, 1.849, 2.2), "part": {"optus_pod": 0.38, "sign_teal": 0.43}}}
## How far a ground's lit membrane glows by each panel's tilt to the sun (the stand shader's through_tilt): 0 the same
## all over (the Gabba's sheet, tuned flat), 1 as the sun falls on the fabric's top. Under 1: the sky's light comes
## through too, from every way at once. Optus 0.3: photo 2a at full resolution shows each vault panel evenly lit across
## the bay; at 0.8 every barrel striped light and dark along its length (render v2, 11 Dec 2026).
const THROUGH_TILT := {"optus": 0.3}
## After dark the floodlit field lights a membrane's underside from below (linear, a face square to the bowl), from a
## point this far under the field's middle; with it the night leaves out the sun's glow through the fabric (the night's
## main light stands in for the towers, not a sun). Photo 3a (Optus, 22 May 2026 night): the underside a cool grey-white,
## each pillow lit by its tilt to the bowl (its median sRGB about 107, 109, 112). A ground not listed keeps the sun's glow at night.
## Optus's fabric paint was refitted to photo 2a's day underside (vault item, 11 Dec 2026: 184, 168, 136 to 136, 117, 96),
## so its night light moved by the inverse linear ratio and the night look stays as fitted (0.28, 0.465, 0.92 before).
## Again on 13 Dec (Build 2, the fabric's true colour from photo 2022: the bay texture's mean 135, 116, 95 to 132, 129,
## 115, linear x0.952, 1.255, 1.494): 0.545, 1.024, 1.936 before.
const UNDER_NIGHT := {"optus": Vector3(0.572, 0.816, 1.296)}
const UNDER_FROM := Vector3(0.0, -60.0, 0.0)
## The membrane's street side after dark (parts named membrane_lit_*_rim and _street): lamps on the top walkway shine
## straight up at it (photos 3c and 3d, Optus: a bright white ring over a black wall), this many times the bowl's light.
const RIM_NIGHT := 2.2
## The share of the night's fill an open roof's top keeps, in red, green and blue: measured to a neutral grey through
## the night's camera (lavapipe, 2026-12-01: the fill as it is read olive (50, 55, 43); this reads (50, 50, 50)).
const NIGHT_ROOF_TINT := Vector3(1.0, 0.95, 1.07)
## The stand shader's ambient for a face turned straight down, half down, level, half up and up.
const AMB_KEYS := ["amb_down", "amb_low", "amb_level", "amb_high", "amb_up"]
## Every stand material light_stands made.
var _stand_mats: Array[ShaderMaterial] = []
## How much open grass a face turned down sees through the ground's stands (tools/grounds/bake_grass_view.gd): the
## ground's grid {tex, at, size}, read when its stands are lit; empty for a ground without one, whose stands keep the
## sky's light as before.
var _grass_view := {}
static var _grass_views := {}   # slug -> grid, read once a run
## The seats under a translucent roof (ROOF_FILL), one material a colour.
var _roof_seats: Array[ShaderMaterial] = []
## The near seats' shader (GroundModels.SEAT_NEAR_SHADER), for the seats under a translucent roof.
const SEAT_SHADER := preload("res://scripts/ui/match/seat_near.gdshader")
## The wet square's mirror, at a ground with paving that mirrors (Oval3DMirror.PAVING).
var mirror: Oval3DMirror
## Where the city's office windows start (metres from the centre): inside it the landmark models hold the stadium's own
## front (Marvel's Stadium Square glass, tools/grounds/marvel/landmarks.py: its two glass sheets reach 159 m from the
## middle of the field, measured on the loaded model), which is no office.
const WINDOWS_FROM := {"marvel": 162.0}
## Glass, the open strip over it and the roof's fascia, drawn from outside only (their faces look out): from inside the
## bowl the sky shows through them under the roof, as through the real glass (Optus, photo 2a: sky under the roof's arches).
const ONE_SIDED := {"optus": {"glass": 1, "strip": 1, "ledge": 1, "fascia": 1, "sign_a": 1, "bronze": 1, "steel_out": 1, "white_out": 1, "optus_wingglass": 2},
	"marvel": {"in_dark_rim": 1}}
## Clear glass with open sky behind it, by ground and material: the share of that sky it lets through. Optus's
## balustrade on the upper tier's top edge (photo 2a: the strip, posts and all, reads 0.78-0.80 of the open sky under
## the arches beside it; drawn as plain glass it read navy 57/88/113, 0.52x the photo's 142/163/176, and left out it
## showed the bare sky, 1.39x). The share is in linear light: at 0.69 the strip read 0.90-0.96 of the game's own sky
## beside it on screen, so 0.85 less on screen, ~0.70 in linear: 0.47. The open wall beside each big screen is the same
## glass (photo 2a: sky and mullions through it), so it starts at the same share.
## Teal (25 Dec): the strip beside the open sky in 2a at full size, per channel in linear light, 0.69 / 0.80 / 0.80 of it.
const CLEAR_GLASS := {"optus": {"optus_bandglass": Vector3(0.48, 0.56, 0.56), "optus_wingglass": Vector3(0.48, 0.56, 0.56)}}


## Gives a ground model's surfaces the stands' light (called once the model is built). Surfaces the
## stand shader does not cover (see-through or glowing ones) keep their own.
func light_stands(model: Node) -> void:
	var seen := {}
	var backdrops := model.find_children("Backdrop", "", true, false)   # the background scene keeps its own paint
	# (fec7e660 15 Dec, Board 2 item 1, 43fdc94f 07:39) under the sky-light bake the alpha-cut rails and the faces lit by a
	# faint glow in place of light (GroundModels.FILL_LIT) read the bake too: 16% of photo 01's view kept the old light
	var bake_on := has_sky_bake(ground)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.has_meta("open_ground") or backdrops.any(func(b): return (b as Node).is_ancestor_of(mi)):
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as StandardMaterial3D
			if m == null:
				continue
			# (16 Dec, the director's fly-around f35) with or without the bake: left to the model's glow they drew black;
			# the MCC's glass, rooms, recesses and soffit have no glow in the model and take their lamps the same way
			var fill: bool = m.resource_name in GroundModels.FILL_LIT
			# an alpha-cut sheet that takes lamps (the Ponsford's balustrade, f13/f14) is lit as a stand without the bake
			# too: left to its own material it drew black in the shade under the roof
			var cut := (bake_on or fill) and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			if (m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and not cut) or (m.emission_enabled and not fill):
				continue
			# the roof (GroundModels.ROOF_LAYER) gets its own copy: under the shut roof it is shaded apart (_light_stands)
			var roof := mi.layers == GroundModels.ROOF_LAYER
			var outside := mi.has_meta("outside")   # outside a roof that moves (GroundModels.OUTSIDE_LAYER)
			var windows := outside and mi.has_meta("windows")   # an office block's glass (GroundModels.WINDOWED)
			# a sheet drawn twice, inside and out (GroundModels.SHELL "both"): 1 its inside face only, 2 its outside
			var faces := int((mi.get_meta("faces", {}) as Dictionary).get(m.resource_name, 0))
			if faces == 0:
				faces = int((ONE_SIDED.get(ground, {}) as Dictionary).get(m.resource_name, 0))
			var key: Array = [m, roof, outside, windows, faces]
			if not seen.has(key):
				var own := ShaderMaterial.new()
				if roof:
					own.set_meta("roof", true)
				if outside:
					own.set_meta("outside", true)
				own.shader = STAND_SHADER
				own.resource_name = m.resource_name    # its name still tells what it is (a screen's face)
				own.set_shader_parameter("faces", faces)
				own.set_shader_parameter("soffit", m.resource_name.to_lower().contains("soffit"))
				var rib: Array = (GroundModels.RIBS.get(ground, {}) as Dictionary).get(m.resource_name, [])
				if rib.size() == 3:   # a ribbed steel sheet (GroundModels.RIBS)
					own.set_shader_parameter("rib_pitch", rib[0])
					own.set_shader_parameter("rib_r", rib[1])
					own.set_shader_parameter("rib_shade", rib[2])
				own.set_shader_parameter("scissor", m.alpha_scissor_threshold if cut else 0.0)
				own.set_shader_parameter("albedo_tex", m.albedo_texture)
				own.set_shader_parameter("use_vcol", m.vertex_color_use_as_albedo)
				own.set_shader_parameter("albedo_col", m.albedo_color)
				own.set_shader_parameter("roughness_v", m.roughness)
				own.set_shader_parameter("metallic_v", m.metallic)
				own.set_shader_parameter("specular_v", m.metallic_specular)
				own.set_shader_parameter("uv_scale", m.uv1_scale)
				own.set_shader_parameter("uv_offset", m.uv1_offset)
				if m.ao_enabled and m.ao_texture != null:
					own.set_shader_parameter("use_ao", true)
					own.set_shader_parameter("ao_tex", m.ao_texture)
				_atlas(own, m)
				# glass: by its name, or a sheet of glass (tools/grounds/marvel/landmarks.py packs its glass at roughness
				# 0.35, the only look at that roughness; atlas_glb.py sheets by look)
				if "glass" in m.resource_name.to_lower() or (own.get_shader_parameter("atlas") == true
						and absf(m.roughness - 0.35) < 0.005):
					own.set_shader_parameter("glass", true)
					own.set_meta("glass", true)
					own.set_shader_parameter("clear", (CLEAR_GLASS.get(ground, {}) as Dictionary).get(m.resource_name, Vector3.ZERO))
				own.set_shader_parameter("night_tint", GroundModels.night_tint(m.resource_name))
				own.set_shader_parameter("lit_room", float(GroundModels.LIT_ROOMS.get(m.resource_name, 0.0)))
				own.set_shader_parameter("lamps", float(GroundModels.DAY_LAMPS.get(m.resource_name, 0.0)) if fill else 0.0)
				own.set_shader_parameter("day_window", float(GroundModels.DAY_WINDOWS.get(m.resource_name, 0.0)))
				if ground == "mcg":
					own.set_shader_parameter("field_glass", GroundModels.FIELD_GLASS.get(m.resource_name, Vector3.ZERO))
					own.set_shader_parameter("field_glass_lean", GroundModels.FIELD_GLASS_LEAN)
					own.set_shader_parameter("open_deck", float(GroundModels.OPEN_DECKS.get(m.resource_name, 0.0)))
				var glow: Color = GroundModels.NIGHT_GLOW.get(m.resource_name, Color.BLACK)
				own.set_shader_parameter("night_glow", Vector3(glow.r, glow.g, glow.b))
				own.set_shader_parameter("sign_glow", float(GroundModels.NIGHT_SIGNS.get(m.resource_name, 0.0)))
				own.set_shader_parameter("lit_windows", windows)
				own.set_shader_parameter("windows_from", float(WINDOWS_FROM.get(ground, 0.0)))
				own.set_shader_parameter("full_fix", m.resource_name in (GroundModels.FULL_FIX.get(ground, []) as Array))
				seen[key] = own
				_stand_mats.append(own)
			mi.set_surface_override_material(i, seen[key])
	_seats_as_stands(model)
	_grass_view = grass_view(ground)
	for m in _stand_mats:
		m.set_shader_parameter("use_grass_view", not _grass_view.is_empty())
		if not _grass_view.is_empty():
			m.set_shader_parameter("grass_view", _grass_view["tex"])
			m.set_shader_parameter("grass_view_at", _grass_view["at"])
			m.set_shader_parameter("grass_view_size", _grass_view["size"])
	# the Cycles sky-light bake (SKY_BAKE): its files for this look, the seats given their index in them
	_bake_model = model
	_bake_loaded = ""
	_bake_seats_done = false
	_bake_light()
	if mirror == null and Oval3DMirror.has(ground):
		mirror = Oval3DMirror.new(self)
		add_child(mirror)
	# the seats under a translucent roof (ROOF_FILL): drawn by the near seats' shader, which lights them as their own
	# material did and adds the membrane's light by height
	_roof_seats.clear()
	if ROOF_FILL.has(ground):
		var own := {}
		for mmi: MultiMeshInstance3D in model.find_children("*", "MultiMeshInstance3D", true, false):
			if not mmi.has_meta("seats"):
				continue
			var done := mmi.material_override as ShaderMaterial   # a model lit before keeps its seats' shader
			if done != null and done.shader == SEAT_SHADER:
				if not _roof_seats.has(done):
					_roof_seats.append(done)
				continue
			var sm := mmi.material_override as StandardMaterial3D
			if sm == null:
				continue
			if not own.has(sm):
				var nm := ShaderMaterial.new()
				nm.shader = SEAT_SHADER
				nm.set_shader_parameter("albedo", sm.albedo_color)
				nm.set_shader_parameter("fade_from", 1e6)   # no far rows here: every seat stays drawn
				nm.set_shader_parameter("fade_to", 2e6)
				nm.set_shader_parameter("roof_from", float(ROOF_FILL[ground]["from"]))
				own[sm] = nm
				_roof_seats.append(nm)
			mmi.material_override = own[sm]
	_light_stands()


## The seats (GroundModels._instances, one plain material a colour) lit as the stands they sit in: the stand shader's
## light (oval3d_seat_light.gdshaderinc), so the grass's bounce reaches them as it reaches the concrete beside them (amb_*: greyed where the stands are in
## view; grass_view under a slab). On their plain material they took the sky's whole light map, grass x the bounce
## below every face's horizon, with none of that: at photo 01's spot a grey card on the MCC's seats read green 1.55 of
## red, the white beams beside them 1.08 as in the photo, and the seats under the L2 and L3 slabs drew as much light
## as the open L4 (13 Dec 2026). A ground whose seats light a translucent roof keeps theirs (ROOF_FILL, seat_near).
const SEAT_LIT_SHADER := preload("res://scripts/ui/match/oval3d_seat.gdshader")
const SEAT_SHEET_SHADER := preload("res://scripts/ui/match/oval3d_seat_sheet.gdshader")
## Grounds whose seats are moulded in the shader (fec7e660 17 Dec, moulded seats): mould's strength (oval3d_seat_light), each
## seat shaded across its own shell with a soft plastic sheen (SEAT_SHEEN_ROUGH), as the MCC photos H3x and H8x.
const SEAT_MOULD := {"mcg": 1.0}
const SEAT_SHEEN_ROUGH := 0.45
## The tip-up seats' green (a seat colour with a folded pan, SEAT_COLOURS "seat_<ground>_pan_..."; green and mint):
## photo H3x's seats, median (93, 126, 109), over the renderer's light on the stands (concrete painted (150, 152, 152)
## renders (112, 121, 133) there): linear, luminance 1, each seat keeping its own brightness.
const SEAT_HUE := Vector3(0.68, 1.128, 0.662)
## The MCC's own seats (SEAT_COLOURS "..._mcc"; 18 Dec MCC rebuild, his "darker, richer green" on all four levels): a
## teal green, each level's from his stairs photo (its seat green against the MCC sign's white in the same frame, over
## what SEAT_HUE rendered there): L4, L3, L2; L1 (not in that photo) as L2. Linear, luminance 1.
const SEAT_HUE_MCC := {"green": Vector3(0.6057, 1.1481, 0.694), "green_l3": Vector3(0.3225, 1.2299, 0.717),
		"green_l2": Vector3(0.3295, 1.2138, 0.856), "green_l1": Vector3(0.3295, 1.2138, 0.856)}
## The folded pan's top in the tip-up seat's frame (leg_tmpl.bin's shell; the pan shares its backrest's transform).
const SEAT_PAN_TOP := 0.135


func _seats_as_stands(model: Node) -> void:
	if ROOF_FILL.has(ground):
		return
	var own := {}
	for mmi: MultiMeshInstance3D in model.find_children("*", "MultiMeshInstance3D", true, false):
		var sm := mmi.material_override as StandardMaterial3D
		if not mmi.has_meta("seats") or sm == null:
			continue
		if not own.has(sm):
			var m := ShaderMaterial.new()
			m.shader = SEAT_SHEET_SHADER if sm.cull_mode == BaseMaterial3D.CULL_DISABLED else SEAT_LIT_SHADER
			m.resource_name = "seats"
			m.set_shader_parameter("albedo_col", sm.albedo_color)
			m.set_shader_parameter("roughness_v", sm.roughness)
			m.set_shader_parameter("specular_v", sm.metallic_specular)
			if SEAT_MOULD.has(ground) and mmi.multimesh != null and mmi.multimesh.mesh != null:
				var bb := _shell_box(mmi.multimesh.mesh)
				m.set_shader_parameter("mould", SEAT_MOULD[ground])
				m.set_shader_parameter("seat_lo", bb.position)
				m.set_shader_parameter("seat_hi", bb.end)
				m.set_shader_parameter("roughness_v", SEAT_SHEEN_ROUGH)
				var nm := String(sm.resource_name)
				var pan := nm.replace("seat_%s_" % ground, "seat_%s_pan_" % ground)
				var is_pan := nm.begins_with("seat_%s_pan_" % ground)
				var tip := is_pan or (pan != nm and GroundModels.SEAT_COLOURS.has(pan))
				if tip and (nm.contains("green") or nm.contains("mint")):
					var hue := SEAT_HUE
					if nm.ends_with("_mcc"):
						var lv := nm.trim_suffix("_mcc").replace("seat_%s_pan_" % ground, "").replace("seat_%s_" % ground, "")
						hue = SEAT_HUE_MCC.get("green_l1" if lv.begins_with("green_l1") else lv, SEAT_HUE)
					m.set_shader_parameter("hue_to", hue)
					m.set_shader_parameter("hue_mix", 1.0)
				if tip and not is_pan:
					m.set_shader_parameter("crease_y", SEAT_PAN_TOP)
			m.set_shader_parameter("full_fix", sm.resource_name in (GroundModels.FULL_FIX.get(ground, []) as Array))
			own[sm] = m
			_stand_mats.append(m)
		mmi.material_override = own[sm]


## The moulded shell of a seat template (fec7e660 17 Dec, moulded seats): the box round its faces that face the seat's
## front or back (|n.z| > 0.85) and are small (under 0.01 m2, the shell's strips), so a folded pan's stand and side
## bracket fall outside it and shade as the dark gap; a seat with no such faces (a plain block) keeps its whole box.
static func _shell_box(mesh: Mesh) -> AABB:
	var f := mesh.get_faces()
	var box := AABB()
	var any := false
	for i in range(0, f.size() - 2, 3):
		var n := (f[i + 1] - f[i]).cross(f[i + 2] - f[i])
		if n.length() < 1e-9 or n.length() * 0.5 > 0.01 or absf(n.normalized().z) < 0.85:
			continue
		for j in 3:
			if any:
				box = box.expand(f[i + j])
			else:
				box = AABB(f[i + j], Vector3.ZERO)
				any = true
	return box if any else mesh.get_aabb()


## A sheet of many materials (tools/grounds/atlas_glb.py, its glTF extras "atlas"): the stand shader reads each
## tile's place and mean colour from it.
static func _atlas(own: ShaderMaterial, m: BaseMaterial3D) -> void:
	if not m.has_meta("extras"):
		return
	var ex = m.get_meta("extras")
	if not (ex is Dictionary) or not (ex as Dictionary).has("atlas"):
		return
	var at: Dictionary = ex["atlas"]
	var rects := PackedVector4Array()
	var avgs := PackedVector4Array()
	for r: Array in at.get("rects", []):
		rects.append(Vector4(r[0], r[1], r[2], r[3]))
	for c: Array in at.get("avg", []):
		avgs.append(Vector4(c[0], c[1], c[2], c[3]))
	rects.resize(128)
	avgs.resize(128)
	own.set_shader_parameter("atlas", true)
	own.set_shader_parameter("atlas_rect", rects)
	own.set_shader_parameter("atlas_avg", avgs)


## The sky-light grid file (fec7e660 15 Dec, bake step 4), one per sun: "SKL3", dims x y z (i32), at xyz, cell, max, W_G (f32),
## colour dims (i32), colour cell, colour lo, colour hi (f32); then two RGB8 volumes (+x -x up; down +z -z), slices up y, each x
## wide and z high; then the light's colour per facing, three RGBA8 volumes at the colour cell (+x -x, up down, +z -z: R/G, B/G a
## facing, a byte over lo-hi). "SKL4" (43fdc94f 05:30 + 10:30) adds the day sun's share of each facing's light at the colour
## cell, two RGB8 volumes (+x -x up; down +z -z), a byte = share x 255 (s0, s1; share true). {a, b, at, size, max, c0, c1, c2,
## c_size, c_range, share[, s0, s1]}; empty if unreadable.
static var _sky_lights := {}
static func sky_light(path: String) -> Dictionary:
	if _sky_lights.has(path):
		return _sky_lights[path]
	if not FileAccess.file_exists(path):
		return {}
	var raw := FileAccess.get_file_as_bytes(path)
	var magic := raw.slice(0, 4).get_string_from_ascii()
	if magic != "SKL3" and magic != "SKL4":
		return {}
	var n := Vector3i(raw.decode_s32(4), raw.decode_s32(8), raw.decode_s32(12))
	var at := Vector3(raw.decode_float(16), raw.decode_float(20), raw.decode_float(24))
	var cell := raw.decode_float(28)
	var mx := raw.decode_float(32)
	var cn := Vector3i(raw.decode_s32(40), raw.decode_s32(44), raw.decode_s32(48))
	var ccell := raw.decode_float(52)
	var out := {"at": at, "size": Vector3(n) * cell, "max": mx, "c_size": Vector3(cn) * ccell,
			"c_range": Vector2(raw.decode_float(56), raw.decode_float(60)), "bytes": raw.size()}
	var base := 64
	for k in 2:
		out["ab"[k]] = _volume(raw, base, n, Image.FORMAT_RGB8, 3)
		base += n.x * n.y * n.z * 3
	for k in 3:
		out["c%d" % k] = _volume(raw, base, cn, Image.FORMAT_RGBA8, 4)
		base += cn.x * cn.y * cn.z * 4
	out["share"] = magic == "SKL4" and raw.size() >= base + cn.x * cn.y * cn.z * 6
	if out["share"]:
		for k in 2:
			out["s%d" % k] = _volume(raw, base, cn, Image.FORMAT_RGB8, 3)
			base += cn.x * cn.y * cn.z * 3
	_sky_lights[path] = out
	return out


## A 3D texture from raw at base: n.y slices up y, each n.x wide and n.z high, px bytes a texel.
static func _volume(raw: PackedByteArray, base: int, n: Vector3i, fmt: Image.Format, px: int) -> ImageTexture3D:
	var slices: Array[Image] = []
	var one := n.x * n.z * px
	for iy in n.y:
		slices.append(Image.create_from_data(n.x, n.z, false, fmt, raw.slice(base + iy * one, base + (iy + 1) * one)))
	var tex := ImageTexture3D.new()
	tex.create(fmt, n.x, n.z, n.y, false, slices)
	return tex


## The seat-probe file (fec7e660 15 Dec, option A), one per sun: "SEA2", u32 n, then n bytes of JSON {files: [[name,
## count]...], max, front, seat_bytes 8, crowd_bytes 6, colour_range, crowd_tints {sky, sun}}; then 8 bytes a seat (front back
## up down right left, sqrt(v / max) x 255, and its light's colour R/G, B/G, a byte each over colour_range), the files' seats in
## that order; then 6 bytes a seat for the person sitting in it (front back up down side at the sitting spot, and the sun's
## share there: his colour = mix(sky tint, sun tint, share)). {seat, crowd: PackedByteArray, at: {seat origin in the model: its
## place}, max, front, tint_sky, tint_sun}; empty if unreadable. Legs share their seat's probe: their files hold the same places.
static var _seat_lights := {}
static func seat_light(path: String, slug: String) -> Dictionary:
	if _seat_lights.has(path):
		return _seat_lights[path]
	if not FileAccess.file_exists(path):
		return {}
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.slice(0, 4).get_string_from_ascii() != "SEA2":
		return {}
	var jl := raw.decode_u32(4)
	var j = JSON.parse_string(raw.slice(8, 8 + jl).get_string_from_utf8())
	if not (j is Dictionary):
		return {}
	var dir := GroundModels.DIR + slug + "/"
	var places := {}
	var total := 0
	for e: Array in j["files"]:
		var buf := FileAccess.get_file_as_bytes(dir + str(e[0])).to_float32_array()
		if buf.size() / 12 != int(e[1]):
			push_warning("SEA2: %s holds %d seats, the file says %d" % [e[0], buf.size() / 12, e[1]])
			return {}
		for i in range(0, buf.size() - 11, 12):
			places[Vector3(buf[i + 3], buf[i + 7], buf[i + 11])] = total + i / 12
		total += int(e[1])
	var at := 8 + jl
	if int(j.get("seat_bytes", 0)) != 8 or int(j.get("crowd_bytes", 0)) != 6:
		return {}
	var ts: Array = j["crowd_tints"]["sky"]
	var tu: Array = j["crowd_tints"]["sun"]
	var out := {"seat": raw.slice(at, at + total * 8), "crowd": raw.slice(at + total * 8, at + total * 14), "at": places,
			"max": float(j["max"]), "front": Vector3(j["front"][0], j["front"][1], j["front"][2]), "seats": total,
			"tint_sky": Vector3(ts[0], ts[1], ts[2]), "tint_sun": Vector3(tu[0], tu[1], tu[2]), "bytes": raw.size(), "sun": str(j.get("sun", ""))}
	_seat_lights[path] = out
	return out


## The Cycles sky-light bake (fec7e660 15 Dec 2026, row 202; 43fdc94f's rulings 14 Dec 20:30, 15 Dec 05:30, 06:27, 10:24 and
## 10:30): a ground's stands and seats lit by the light an open white face gets at each place from the sky and the day sun's
## bounce, worked out in Cycles on the ground's own model, in place of the renderer's sky light. Its files: each baked sun's
## grid (<slug>_skl3_<sun>_raw.bin, sky_light) and seat file (<slug>_sea2_<sun>.bin, seat_light), and the one sky-only seat
## file (<slug>_sea2_sky.bin). A morning bounce reads the morning sun's ("morning"), every other the mid-afternoon's
## ("afternoon"), and rain the mid-afternoon's at sun strength 0.
## Switched off for the MCG on 16 Dec 2026 (43fdc94f 00:56): in the director's fly-around its covered stands read far darker
## and murkier than on 13 Dec, and with the bake off they read as they did then. Its files stay; the MCG's entry was
## {"mcg": {"morning": "sunm", "afternoon": "sun"}}.
const SKY_BAKE := {}
## The fine day's sun (_sky_light), the one the bake's sun bounce was worked out under.
const DAY_SUN_ENERGY := 3.2
## Its colour.
const DAY_SUN_COLOUR := Color(1.0, 0.95, 0.86)
## The renderer's light on an open white face turned up, its suns off, in each look (slot, then weather; "" every weather
## without its own): the bake's 1 (an open face turned up) is drawn at this. Measured 15 Dec 11:00, the film tool's PROBE_WHITEQ
## with PROBE_NOFILM (scene-linear, before the film; the probe's 32 x 32 centre, the same at 4, 64 and 200 frames; bake/fr/b3/
## kq.sh): a windy sky lights as a fine one. A hot night is never drawn (look_weights). Night's and rain's wait on their one
## re-fit (43fdc94f 15 Dec 05:11).
const SKY_LIGHT_K := {
	"day": {"": Vector3(0.354736, 0.394775, 0.416748), "wet": Vector3(0.403076, 0.406982, 0.406982),
			"hot": Vector3(0.386719, 0.420654, 0.436686)},
	"twilight": {"": Vector3(0.382813, 0.390625, 0.382813), "wet": Vector3(0.403076, 0.406982, 0.406982),
			"hot": Vector3(0.394775, 0.400635, 0.396973)},
	"night": {"": Vector3(0.044189, 0.053650, 0.064209), "wet": Vector3(0.048615, 0.059021, 0.070618)},
}
## The look the clock draws now, for the bake's K: [from slot, to slot, how far] (look_weights).
var _bake_w: Array = [VignetteKickoff.DAY, VignetteKickoff.DAY, 0.0]
## The sun's strength now over the bake's, 0..1 (bake_strength): 0 at night and in rain.
var _bake_s := 1.0
## The files on the stands now (_bake_files' key) and whether the seats hold their index in them.
var _bake_loaded := ""
var _bake_seats_done := false
var _bake := {}
var _bake_model: Node   # the ground model (light_stands)


## The film tool's switches for the bake, handed in by the tool itself (keys skylight, seatlight, seatlight_sky, skylight_k,
## skylight_sun; each "" when absent, and the game's own bake when all are). The game never fills it: a runtime script reads
## no process environment (access matrix, 43fdc94f 16 Dec 00:33).
static var probe := {}


static func _probe(key: String) -> String:
	return str(probe.get(key, ""))


## Whether a ground ships the sky-light bake (or the film tool hands one in: probe skylight, "off" for none).
static func has_sky_bake(slug: String) -> bool:
	var env_on := _probe("skylight")
	if env_on != "":
		return env_on != "off"
	return SKY_BAKE.has(slug)


## A sun's light as the bake counts it: its energy times its colour's green, linear (the grid is the light's green), over
## the fine day's, which the bake was worked out under, 0..1 (43fdc94f 15 Dec 10:30: "sun strength clamped 0..1 of the
## bake's").
static func bake_strength(energy: float, colour: Color) -> float:
	var day := DAY_SUN_ENERGY * DAY_SUN_COLOUR.srgb_to_linear().g
	return clampf(energy * colour.srgb_to_linear().g / day, 0.0, 1.0)


## The bake's files for this ground and look: {grid, seat_day, seat_sky (paths), key}, or {} without a bake. The film tool's
## switches hand them in instead (probe skylight grid, seatlight day seat file, seatlight_sky the sky-only one, the day file
## when unset).
func _bake_files() -> Dictionary:
	if not has_sky_bake(ground):
		return {}
	var g := _probe("skylight")
	if g != "":
		var sd := _probe("seatlight")
		var ss := _probe("seatlight_sky")
		return {"grid": g, "seat_day": sd, "seat_sky": ss if ss != "" else sd, "key": g + "|" + sd + "|" + ss}
	var dir := GroundModels.DIR + ground + "/" + ground
	var h := clock.kickoff if clock != null else float(Oval3DSunClock.KICKOFF[VignetteKickoff.DAY])
	var pick: Dictionary = SKY_BAKE[ground]
	var s: String = pick["afternoon"] if weather == VignetteWeather.WET or h >= 12.0 else pick["morning"]
	return {"grid": dir + "_skl3_" + s + "_raw.bin", "seat_day": dir + "_sea2_" + s + ".bin", "seat_sky": dir + "_sea2_sky.bin",
			"key": s}


## The bake's K for the look drawn now: each look's measured K (SKY_LIGHT_K) mixed as the clock mixes the looks; the film
## tool's probe skylight_k "r,g,b" in its place.
func _bake_k() -> Vector3:
	var kk := _probe("skylight_k").split_floats(",", false)
	if kk.size() == 3:
		return Vector3(kk[0], kk[1], kk[2])
	var ka: Vector3 = _look_k(str(_bake_w[0]))
	return ka.lerp(_look_k(str(_bake_w[1])), float(_bake_w[2]))


## One look's K (SKY_LIGHT_K) in this weather.
func _look_k(s: String) -> Vector3:
	var row: Dictionary = SKY_LIGHT_K.get(s, SKY_LIGHT_K["day"])
	return row.get(weather, row[""])


## The bake's sun strength now: _bake_s, or the film tool's probe skylight_sun.
func _bake_sun() -> float:
	var s := _probe("skylight_sun")
	return clampf(float(s), 0.0, 1.0) if s != "" else _bake_s


## The bake on the stands, the seats and the crowd for the look drawn now: its files (loaded once a run), K and the sun's
## strength. Called whenever the look is drawn (_light_stands, every clock minute) and once the crowd is built (Oval3D).
func bake_light() -> void:
	_bake_light()


func _bake_light() -> void:
	var f := _bake_files()
	if f.is_empty() or _stand_mats.is_empty():
		return
	if str(f["key"]) != _bake_loaded:
		_bake_loaded = str(f["key"])
		_bake = {}
		var sl := sky_light(str(f["grid"]))
		var sd := seat_light(str(f["seat_day"]), ground) if str(f["seat_day"]) != "" else {}
		var ss := seat_light(str(f["seat_sky"]), ground) if str(f["seat_sky"]) != "" else {}
		if sd.is_empty() or ss.is_empty() or int(sd["seats"]) != int(ss["seats"]) or float(sd["max"]) != float(ss["max"]):
			sd = {}
			ss = {}
		_bake = {"grid": sl, "day": sd, "sky": ss}
		print("SKYBAKE ", f["key"], " grid ", sl.get("bytes", 0), " share ", sl.get("share", false), " seats ",
				sd.get("seats", 0), " (", f["seat_day"], " | ", f["seat_sky"], ")")
		for m in _stand_mats:
			m.set_shader_parameter("use_sky_light", not sl.is_empty())
			if not sl.is_empty():
				for k in ["a", "b", "at", "size", "max"]:
					m.set_shader_parameter("sky_light_" + k, sl[k])
				for k in 3:
					m.set_shader_parameter("sky_light_c%d" % k, sl["c%d" % k])
				m.set_shader_parameter("sky_light_c_size", sl["c_size"])
				m.set_shader_parameter("sky_light_c_range", sl["c_range"])
				m.set_shader_parameter("sky_light_has_share", sl["share"])
				if sl["share"]:
					m.set_shader_parameter("sky_light_s0", sl["s0"])
					m.set_shader_parameter("sky_light_s1", sl["s1"])
			m.set_shader_parameter("use_seat_light", not sd.is_empty())
			if not sd.is_empty():
				m.set_shader_parameter("seat_light_max", sd["max"])
				m.set_shader_parameter("seat_front", sd["front"])
				m.set_shader_parameter("seat_tex_day", seat_tex(sd))
				m.set_shader_parameter("seat_tex_sky", seat_tex(ss))
	if not _bake_seats_done and not (_bake["day"] as Dictionary).is_empty() and is_instance_valid(_bake_model):
		_bake_seats_done = true
		print("SEATLIGHT seats in file ", _bake["day"]["seats"], " instances given / without a probe ",
				_seat_probes(_bake_model, _bake["day"]))
	var kv := _bake_k()
	var s := _bake_sun()
	for m in _stand_mats:
		m.set_shader_parameter("sky_light_k", kv)
		m.set_shader_parameter("sky_light_sun", s)
		m.set_shader_parameter("seat_light_k", kv)
		m.set_shader_parameter("seat_light_sun", s)
	var cr = oval.get("crowd") if oval != null else null
	if cr != null and is_instance_valid(cr) and cr.has_method("bake_light"):
		cr.bake_light(_bake["day"], _bake["sky"], kv, s)


## The ground's bake seat file the seats' and their people's places are read from (seat_light: at, front; any of its files:
## they hold the same seats in the same order); {} without one.
static func bake_seats(slug: String) -> Dictionary:
	if not has_sky_bake(slug):
		return {}
	var p := _probe("seatlight")
	if p == "" and _probe("skylight") == "":
		p = GroundModels.DIR + slug + "/" + slug + "_sea2_sky.bin"
	return seat_light(p, slug) if p != "" else {}


## A seat file as the seat and crowd shaders read it (oval3d_seat_probe.gdshaderinc): SEAT_TEX_W texels a row, 4 a seat, its 8
## seat bytes, its person's 6 and 2 spare. Made once a file.
const SEAT_TEX_W := 1024
static func seat_tex(sd: Dictionary) -> ImageTexture:
	if sd.has("tex"):
		return sd["tex"]
	var n := int(sd["seats"])
	var rows := maxi(1, int(ceil(n * 4.0 / SEAT_TEX_W)))
	var out := PackedByteArray()
	out.resize(rows * SEAT_TEX_W * 4)
	var seat: PackedByteArray = sd["seat"]
	var crowd: PackedByteArray = sd["crowd"]
	for k in n:
		out.encode_u32(k * 16, seat.decode_u32(k * 8))
		out.encode_u32(k * 16 + 4, seat.decode_u32(k * 8 + 4))
		out.encode_u32(k * 16 + 8, crowd.decode_u32(k * 6))
		out.encode_u16(k * 16 + 12, crowd.decode_u16(k * 6 + 4))
	var tex := ImageTexture.create_from_image(Image.create_from_data(SEAT_TEX_W, rows, false, Image.FORMAT_RGBA8, out))
	sd["tex"] = tex
	return tex


## Each seat batch and its legs (GroundModels._instances: <file>_<sector>, meta "seats") rebuilt with instance numbers
## holding its seat's index in the bake's seat files (x; w 2: it has one), found by the seat's place. Returns [instances given a probe, instances with none].
func _seat_probes(model: Node, sd: Dictionary) -> Array:
	var places: Dictionary = sd["at"]
	var done := 0
	var miss := 0
	for mmi: MultiMeshInstance3D in model.find_children("*", "MultiMeshInstance3D", true, false):
		if not mmi.has_meta("seats"):
			continue
		var mm := mmi.multimesh
		var n := mm.instance_count
		var old := mm.buffer
		var stride := old.size() / maxi(n, 1)
		var nb := PackedFloat32Array()
		nb.resize(n * 16)
		for i in n:
			for c in 12:
				nb[i * 16 + c] = old[i * stride + c]
			var k = places.get(Vector3(old[i * stride + 3], old[i * stride + 7], old[i * stride + 11]), -1)
			if k < 0:
				miss += 1
				continue
			nb[i * 16 + 12] = float(k)
			nb[i * 16 + 13] = 0.0
			nb[i * 16 + 14] = 0.0
			nb[i * 16 + 15] = 2.0
			done += 1
		mm.instance_count = 0
		mm.use_custom_data = true
		mm.instance_count = n
		mm.buffer = nb
	return [done, miss]


## A ground's grass-view grid (tools/grounds/bake_grass_view.gd writes it): {tex: the share of open grass a face turned
## down sees, a byte a 2 m cell, at: its corner in the world, size: its size in metres}; empty without one.
## A grid baked for one model is wrong for any other: a test (tests/run_grass_view_tests.gd) fails on a grid whose model
## hash is not the model's now, and a debug run warns (the grid stays on: a stale grid is still nearer than none).
static func grass_view(slug: String) -> Dictionary:
	if _grass_views.has(slug):
		return _grass_views[slug]
	var out := {}
	var path := grass_view_path(slug)
	if slug != "" and FileAccess.file_exists(path):
		var g := read_grass_view(FileAccess.get_file_as_bytes(path))
		if g.has("cells"):
			var n: Vector3i = g["dims"]
			var cells: PackedByteArray = g["cells"]
			var slices: Array[Image] = []
			for iy in n.y:
				slices.append(Image.create_from_data(n.x, n.z, false, Image.FORMAT_R8,
						cells.slice(iy * n.z * n.x, (iy + 1) * n.z * n.x)))
			var tex := ImageTexture3D.new()
			tex.create(Image.FORMAT_R8, n.x, n.z, n.y, false, slices)
			out = {"tex": tex, "at": g["at"], "size": Vector3(n) * float(g["cell"])}
			if OS.is_debug_build():
				var now := grass_view_model_hash(slug)
				if now != "" and g["model"] != now:
					push_warning("grass view %s was baked for another model (%s, the model now %s): bake it again with "
							% [path, str(g["model"]).left(12) if g["model"] != "" else "no hash", now.left(12)]
							+ "tools/grounds/bake_grass_view.gd; the grid stays on")
		else:
			push_warning("grass view %s unreadable" % path)
	_grass_views[slug] = out
	return out


## Where a ground's grass-view grid lives.
static func grass_view_path(slug: String) -> String:
	return "res://assets/grounds/%s/%s_grass_view.bin" % [slug, slug]


## The four bytes a grid carrying its model's hash starts with ("GV2" and a nought); a grid without them is the first
## layout (13 Dec 2026), its cells straight after the header.
const GRASS_VIEW_MAGIC := [71, 86, 50, 0]


## A grid file read: {at, cell, dims, rays, cells, model (its model's hash as hex, "" in the first layout)}; empty when
## it can't be read. Layout: [GRASS_VIEW_MAGIC, the model hash's 32 bytes], then origin x, y, z and cell (float32), cells
## across x, up y and along z and the rays a cell (int32), then the cells (x fastest, then z, then y) packed with zstd.
static func read_grass_view(b: PackedByteArray) -> Dictionary:
	var model := ""
	var at := 0
	if b.size() >= 36 and Array(b.slice(0, 4)) == GRASS_VIEW_MAGIC:
		model = b.slice(4, 36).hex_encode()
		at = 36
	if b.size() < at + 32:
		return {}
	var f := b.slice(at, at + 16).to_float32_array()
	var n := b.slice(at + 16, at + 32).to_int32_array()
	var count := n[0] * n[1] * n[2]
	if count <= 0:
		return {}
	var cells := b.slice(at + 32).decompress(count, FileAccess.COMPRESSION_ZSTD)
	if cells.size() != count:
		return {}
	return {"at": Vector3(f[0], f[1], f[2]), "cell": f[3], "dims": Vector3i(n[0], n[1], n[2]), "rays": n[3], "cells": cells,
			"model": model}


## The hash of the model a ground's grid is baked from: SHA-256 over each of its folder's glb files (name and own SHA-256,
## in name order). "" when the folder has none (an exported game keeps only their imported copies).
static func grass_view_model_hash(slug: String) -> String:
	var dir := "res://assets/grounds/%s/" % slug
	var names: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "glb":
			names.append(f)
	if names.is_empty():
		return ""
	names.sort()
	var parts := PackedStringArray()
	for f in names:
		parts.append("%s %s" % [f, FileAccess.get_sha256(dir + f)])
	return "\n".join(parts).sha256_text()


## What the glass mirrors (oval3d_stand.gdshader `glass`): the sky as it is drawn now, or the night's dark.
func _glass_sky() -> void:
	var z := Color(0.02, 0.025, 0.04)
	var h := z
	var cloud := z
	var cover := 0.0
	var e := 1.0
	var curve := 0.7
	if env.sky != null and env.background_mode == Environment.BG_SKY and env.sky.sky_material is ShaderMaterial:
		var sm := env.sky.sky_material as ShaderMaterial
		var sz = _sky_param(sm, "seen_zenith")
		var sh = _sky_param(sm, "seen_horizon")
		var pz = _sky_param(sm, "zenith")
		var ph = _sky_param(sm, "horizon")
		var pc = _sky_param(sm, "cloud_lit")
		z = sz if sz is Color and (sz as Color).a > 0.0 else (pz if pz is Color else z)
		h = sh if sh is Color and (sh as Color).a > 0.0 else (ph if ph is Color else h)
		cloud = pc if pc is Color else h
		cover = _num(_sky_param(sm, "cover"), 0.0)
		e = _num(_sky_param(sm, "energy"), 1.0) * _num(_sky_param(sm, "view"), 1.0)
		curve = _num(_sky_param(sm, "sky_curve"), 0.7)
	elif env.background_mode == Environment.BG_COLOR:
		z = env.background_color
		h = env.background_color
		cloud = env.background_color
	# after dark the wet paving and the glass mirror the city's glow under the cloud, as the sky shows it
	# (oval3d_city_glow.gdshaderinc): pc14's wet night paving read teal, mirroring a navy zenith the sky no longer shows
	if _night_k > 0.0:
		var wet_k := 1.0 if weather == VignetteWeather.WET else 0.0
		var city := float(CITY_GLOW_AT.get(self.ground, 1.0)) * _night_k
		var low := Color(0.03, 0.03, 0.026).lerp(Color(0.045, 0.04, 0.029), wet_k) * city
		var high := Color(0.003, 0.004, 0.007).lerp(Color(0.016, 0.014, 0.0095), wet_k) * city
		h = Color(h.r + low.r, h.g + low.g, h.b + low.b)
		z = Color(z.r + high.r, z.g + high.g, z.b + high.b)
		cloud = Color(cloud.r + low.r, cloud.g + low.g, cloud.b + low.b)
	var ground := Color(h.r, h.g, h.b).lerp(Color(0.45, 0.44, 0.42), 0.6) * 0.45
	# rain on the surfaces out in it: outside a shut roof, or everywhere under an open sky (the sheen reads this same sky)
	var raining := weather == VignetteWeather.WET
	var shut := roof_on()
	for m in _stand_mats:
		# leaves shed the rain: no film of water on a hedge or a crown (it read as snow on the square's planters)
		var leafy := m.resource_name.to_lower().contains("leaf") or m.resource_name.to_lower().contains("pine")
		var w := 1.0 if raining and (not shut or m.has_meta("outside")) and not m.has_meta("roof") and not leafy else 0.0
		m.set_shader_parameter("wet", w)
		if not m.has_meta("glass") and w == 0.0:
			continue
		m.set_shader_parameter("refl_zenith", z)
		m.set_shader_parameter("refl_horizon", h)
		m.set_shader_parameter("refl_ground", ground)
		m.set_shader_parameter("refl_cloud", cloud)
		m.set_shader_parameter("refl_cover", cover)
		m.set_shader_parameter("refl_energy", e)
		m.set_shader_parameter("refl_curve", curve)
	if mirror != null:
		mirror.push()


## v as a float, or d when it is not a number.
static func _num(v: Variant, d: float) -> float:
	return float(v) if v is float or v is int else d


## Hands every stand material its ambient for each facing: under the open sky the grey sky light
## less the sky's own; under a shut roof the shade of the lamps' fill (the roof apart) and the
## sky's light outside; a neutral night grey on an open roof's top and the streets at night; and
## the sun a lit membrane lets through.
func _light_stands() -> void:
	_stands_for = [slot, env.ambient_light_source]
	_glass_sky()
	if _stand_mats.is_empty():
		return
	var amb: Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var occ: Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]   # the grass a face turned down cannot see (grass_view):
	# for its light straight down and half down, and level (for the light it mirrors)
	var roof_amb: Array = []
	var out_amb: Array = []
	if env.ambient_light_source == Environment.AMBIENT_SOURCE_SKY and env.sky != null:
		var sm: ShaderMaterial = env.sky.sky_material
		var e := env.ambient_light_energy * env.ambient_light_sky_contribution
		var grey := stand_light(sm, e, STAND_GREEN, true)
		var sky := stand_light(sm, e, 1.0, true)
		for k in amb.size():
			amb[k] = grey[k] - sky[k]
		if not _grass_view.is_empty():
			# A face that sees none of the grass ends at the stands' band in its place. The renderer lights by the sky at
			# its full energy: ambient_light_energy counts only when the sky's share is under 1 (Godot's Environment
			# docs), so this is worked out at the sky's share and takes off what the face gets now (sky and amb_*); at
			# `e` it cut 40% of the grass's light (the Warne soffit moved by nothing, 13 Dec 2026).
			var s := env.ambient_light_sky_contribution
			var under := stand_light(sm, s, STAND_GREEN, true, true)
			var now := stand_light(sm, s, 1.0, true)
			for k in occ.size():
				occ[k] = under[k] - now[k] - amb[k]
	elif roof_on():
		# Under the shut roof the even fill is the light the field and stands throw back: a face turned down (the
		# roof's underside, a tier's soffit) gets little of it, so the roof reads dark over the lit bowl (the 2019
		# roof-shut photo, Wikimedia Commons "Marvel Stadium during curtain raiser.jpg").
		var a := Vector3(INDOOR_AMBIENT.r, INDOOR_AMBIENT.g, INDOOR_AMBIENT.b) * env.ambient_light_energy
		roof_amb = amb.duplicate()
		for k in amb.size():
			amb[k] = -a * INDOOR_SHADE[k]
			roof_amb[k] = -a * INDOOR_ROOF_SHADE[k]
		# Outside, the roof shuts nothing out: the sky's own light there in place of the lamps' even fill (the day's
		# ambient, as the look under the open sky gives it).
		if env.sky != null and env.sky.sky_material is ShaderMaterial and slot != VignetteKickoff.NIGHT:
			var og := stand_light(env.sky.sky_material, DAY_AMBIENT, STAND_GREEN)
			for k in amb.size():
				out_amb.append(og[k] - a)
		elif slot == VignetteKickoff.NIGHT:
			for k in amb.size():
				out_amb.append(-a * 0.75)   # night outside: a quarter of the lamps' fill, the street lights do the rest
	var e_amb := env.ambient_light_energy * env.ambient_light_sky_contribution
	var night_roof: Array = amb.duplicate()
	var night_roof_top: Array = amb.duplicate()
	if env.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR:
		var c := env.ambient_light_color * env.ambient_light_energy
		var off := Vector3(c.r * NIGHT_ROOF_TINT.x, c.g * NIGHT_ROOF_TINT.y, c.b * NIGHT_ROOF_TINT.z) - Vector3(c.r, c.g, c.b)
		night_roof = [amb[0], amb[1], amb[2] + off, amb[3] + off, amb[4] + off]
		# E5: the roof itself gets no outdoor street light, so its night ambient must balance to neutral grey in linear
		# space through BALANCE["night"] (sRGB NIGHT_ROOF_TINT left the roof brown-maroon/mauve from the air at night)
		var lin := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
		var lum := lin.r * 0.2126 + lin.g * 0.7152 + lin.b * 0.0722
		var bal: Vector3 = BALANCE[VignetteKickoff.NIGHT]
		var roff := Vector3(lum / bal.x, lum / bal.y, lum / bal.z) - Vector3(lin.r, lin.g, lin.b)
		night_roof_top = [amb[0], amb[1], amb[2] + roff, amb[3] + roff, amb[4] + roff]
	for m in _stand_mats:
		var own_amb: Array = roof_amb if m.has_meta("roof") and not roof_amb.is_empty() else amb
		if m.has_meta("outside") and not out_amb.is_empty():
			own_amb = out_amb
		# an open roof's top at night, unlit by its rim lamps (_outdoor), and the streets outside: they face the night
		# sky, not the grass, so the night fill's green bounce comes off them, leaving a neutral dim grey (PC check pc4
		# found the roof cream-white, with the lamps off it read olive; pc8 found the square's paving teal in rain)
		if m.has_meta("roof") and roof_amb.is_empty() and _lamps and slot == VignetteKickoff.NIGHT:
			own_amb = night_roof_top
		elif m.has_meta("outside") and roof_amb.is_empty() and _lamps and slot == VignetteKickoff.NIGHT:
			own_amb = night_roof
		m.set_shader_parameter("grey_out", INDOOR_ROOF_GREY if m.has_meta("roof") and not roof_amb.is_empty() else 0.0)
		m.set_shader_parameter("top_light", _roof_top if m.has_meta("roof") and not roof_amb.is_empty() else Vector3.ZERO)
		for k in AMB_KEYS.size():
			m.set_shader_parameter(AMB_KEYS[k], own_amb[k])
		# only under the open sky's light: the shut roof's and the night's fills hold no grass
		# Not on the Compatibility renderer (web, phones without Vulkan): there EMISSION is not added in linear light
		# (a negative one brightens), so the grid's grass-removing term would lighten the covered faces it should darken.
		# Those keep the look they had before the grid.
		var occ_on := own_amb == amb and not _grass_view.is_empty() \
				and RenderingServer.get_current_rendering_method() != "gl_compatibility"
		# the whole grid off where it is off: its mirrored-light term would otherwise still darken a shut roof
		m.set_shader_parameter("use_grass_view", occ_on)
		m.set_shader_parameter("occ_down", occ[0] if occ_on else Vector3.ZERO)
		m.set_shader_parameter("occ_low", occ[1] if occ_on else Vector3.ZERO)
		m.set_shader_parameter("occ_level", occ[2] if occ_on else Vector3.ZERO)
		var sky_lit := env.ambient_light_source == Environment.AMBIENT_SOURCE_SKY
		m.set_shader_parameter("ref_scale", 1.0 / e_amb if e_amb > 0.001 and sky_lit else 0.0)
	_membrane_sun()
	_bake_light()


## A lit membrane (the Gabba's roof, from below) is not a grey underside: the sun comes through it, so it reads bright
## cream as the 2019 photo sphere shows. It keeps the grey correction (without it the grass's green bounce tinted the
## cream olive). Set on every look drawn: the sun moves with the clock.
func _membrane_sun() -> void:
	var sun_e := sun.light_energy if sun != null and sun.visible else 0.0
	var to_sun := sun.global_transform.basis.z.normalized() if sun != null and sun.is_inside_tree() else Vector3.UP
	for m in _stand_mats:
		if m.resource_name.begins_with("membrane_lit"):
			var night := slot == VignetteKickoff.NIGHT and UNDER_NIGHT.has(ground)
			m.set_shader_parameter("through", Vector3.ZERO if night else Vector3.ONE * MEMBRANE_THROUGH * sun_e)
			var street := m.resource_name.ends_with("_rim") or m.resource_name.ends_with("_street")
			m.set_shader_parameter("under_light", UNDER_NIGHT[ground] * (RIM_NIGHT if street else 1.0) if night else Vector3.ZERO)
			m.set_shader_parameter("under_from", Vector3(0.0, -9000.0, 0.0) if street else UNDER_FROM)
			m.set_shader_parameter("sun_to", to_sun)
			m.set_shader_parameter("through_tilt", float(THROUGH_TILT.get(ground, 0.0)))
	_roof_fill()


## The seating bowl under a translucent roof (ROOF_FILL), lit by the membrane above it. Set on every look drawn: the sun
## moves with the clock.
func _roof_fill() -> void:
	var sun_e := sun.light_energy if sun != null and sun.visible else 0.0
	if not ROOF_FILL.has(ground):
		return
	var fill_at: Dictionary = ROOF_FILL[ground]
	var lit := Vector3.ONE * MEMBRANE_THROUGH * sun_e * float(fill_at["day"])
	if slot == VignetteKickoff.NIGHT:
		lit = fill_at["night"]
	for m in _roof_seats:
		m.set_shader_parameter("roof_fill", lit)
	for m in _stand_mats:
		if (fill_at["mats"] as Array).has(m.resource_name):
			m.set_shader_parameter("roof_fill", lit * float((fill_at["part"] as Dictionary).get(m.resource_name, 1.0)))
			m.set_shader_parameter("roof_from", float(fill_at["from"]))


## The sky's light (its cosine-weighted mean, as the engine lights a face from the sky) for a face
## turned straight down, half down, level, half up and straight up, with the grass below the
## horizon keeping `green` of its colour (1 as it is). The sky as oval3d_sky.gdshader draws its light map.
## With `stands_under`, the stands' band (bowl) takes the grass's place below the horizon: what a face sees where the
## seats and concrete hide the grass (grass_view).
func stand_light(sm: ShaderMaterial, scale := 1.0, green := 1.0, linear := false, stands_under := false) -> Array:
	var zenith: Color = _sky_param(sm, "zenith")
	var horizon: Color = _sky_param(sm, "horizon")
	var bowl: Color = _sky_param(sm, "bowl")
	var grass: Color = _sky_param(sm, "grass")
	if linear:
		# as the renderer lights: the sky's colours are source_color, so the light map is worked out in linear light,
		# and the stand shader adds amb_* to linear light; a difference taken on the colours as written took out green
		# in the wrong proportion and turned soffits purple (the MCC, 11 Dec 2026)
		zenith = zenith.srgb_to_linear()
		horizon = horizon.srgb_to_linear()
		bowl = bowl.srgb_to_linear()
		grass = grass.srgb_to_linear()
	var bowl_top: float = _sky_param(sm, "bowl_top")
	var energy: float = _sky_param(sm, "energy")
	var g_energy: float = _num(_sky_param(sm, "grass_energy"), 1.0)
	var tint: float = _num(_sky_param(sm, "light_tint"), 1.0)
	var gl := grass.get_luminance()
	var grey := (Color(gl, gl, gl) * _bounce_tint(green, linear)).lerp(grass, green)
	var out := []
	for ny in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var n := Vector3(sqrt(1.0 - ny * ny), ny, 0.0)
		var sum := Color(0, 0, 0)
		var wsum := 0.0
		# Directions over the sphere on an even grid of height and bearing (area-even in height).
		for iy in 48:
			var y := -1.0 + (iy + 0.5) * 2.0 / 48.0
			var r := sqrt(1.0 - y * y)
			for ia in 48:
				var az := TAU * (ia + 0.5) / 48.0
				var d := Vector3(r * cos(az), y, r * sin(az))
				var w := d.dot(n)
				if w <= 0.0:
					continue
				var up := horizon.lerp(zenith, smoothstep(bowl_top, 0.75, y))
				var c := bowl.lerp(up, smoothstep(bowl_top - 0.02, bowl_top + 0.02, y))
				c = (bowl if stands_under else grey * g_energy).lerp(c, smoothstep(-0.02, 0.02, y))
				# the light map keeps light_tint of its colour (the broadcast colour, _sky_tint): without it the grey
				# correction took out green the light no longer held and turned soffits purple (the MCC, 11 Dec 2026)
				var cl := c.get_luminance()
				c = Color(cl, cl, cl).lerp(c, tint)
				sum += c * w
				wsum += w
		var e := sum / wsum * energy * scale
		out.append(Vector3(e.r, e.g, e.b))
	return out


## A stand sees more sunlit ground than the centre square's grass (seats, concourses, the far stands
## lit by the sun): this much brighter. Measured with tools/visual/measure_day_tint3d.gd at Optus: a shaded
## white wall from blue over red 1.16 to 1.12 and shaded concrete 1.18 to 1.12, shade 5% brighter.
const STAND_BOUNCE := 1.3
## The tint of the ground's light thrown up onto a stand: the sun's colour at unit brightness times
## STAND_BOUNCE; white for green 1 or no sun. The colour of the light the ground throws up onto a
## stand: sunlit ground, so the sun's colour at the grass's brightness, not a neutral grey (Marvel QA
## on the PC GPU, 2026-11-23: a white wall facing away from the sun read clearly blue, NAB's fins
## 96 112 142, where a real shaded white wall in daylight is near-neutral grey). Only the stands'
## grey bounce takes it (green < 1).
func _bounce_tint(green: float, linear := false) -> Color:
	if green >= 1.0 or sun == null or not sun.visible:
		return Color(1, 1, 1)
	var c := sun.light_color.srgb_to_linear() if linear else sun.light_color
	var l := c.get_luminance()
	return Color(c.r / l, c.g / l, c.b / l) * STAND_BOUNCE if l > 0.001 else Color(1, 1, 1)


## A sky shader setting, or the shader's own default when the look leaves it unset.
func _sky_param(sm: ShaderMaterial, key: String) -> Variant:
	var v: Variant = sm.get_shader_parameter(key)
	if v == null:
		v = RenderingServer.shader_get_parameter_default(sm.shader.get_rid(), key)
	if v == null:
		v = _code_default(sm.shader.code, key)
	return v


## A uniform's default as the shader's own code writes it. A renderer that does not compile
## shaders (a headless test run) knows no defaults, and the stands would read a sky of nothing.
static func _code_default(code: String, key: String) -> Variant:
	var re := RegEx.create_from_string(
			"uniform\\s+(float|vec4)\\s+" + key + "\\b[^=;]*=\\s*([^;]+);")
	var m := re.search(code)
	if m == null:
		return null
	var val := m.get_string(2).strip_edges()
	if m.get_string(1) == "float":
		return float(val)
	var nums := val.trim_prefix("vec4(").trim_suffix(")").split(",")
	if nums.size() != 4:
		return null
	return Color(float(nums[0]), float(nums[1]), float(nums[2]), float(nums[3]))


## A wet day (rule 2.83): the sky is cloud, grey light from all round, the sun only a soft
## brightness from above, so a man's shadow is a faint pool at his feet.
func _cloud_light() -> void:
	var sm: ShaderMaterial = env.sky.sky_material
	sm.set_shader_parameter("energy", 1.4)
	# a grey overcast, not a blue one: the day's camera balance already cools the picture (pc16: the wet early afternoon
	# from the air read a flat bluish slate, 61,73,83, sat 0.26)
	sm.set_shader_parameter("zenith", Color(0.565, 0.57, 0.575))
	sm.set_shader_parameter("horizon", Color(0.67, 0.67, 0.67))
	# E4: clear _sky_light's blue seen_zenith/seen_horizon so wet overcast sky reflections and haze stay neutral grey
	# The seen cloud darkens upward and glows low down where the towers light the rain (WET_SKY_PAINT); the light it
	# throws on the ground (zenith, horizon) stays the overcast's.
	sm.set_shader_parameter("seen_zenith", Color(WET_SKY_PAINT["zenith"], 1.0))
	sm.set_shader_parameter("seen_horizon", Color(0.67, 0.67, 0.67, 1.0))
	sm.set_shader_parameter("rim", WET_SKY_PAINT["rim"])
	sm.set_shader_parameter("rim_energy", WET_SKY_PAINT["rim_energy"])
	sm.set_shader_parameter("cloud_rim_reach", WET_SKY_PAINT["cloud_rim_reach"] if slot == VignetteKickoff.TWILIGHT else WET_DAY_RIM_REACH)
	# The light below the rim is what the ground and the stands throw back, so it is set from them, not fitted: grey
	# cards in photo R2's frame (sun off, rain off; 13 Dec 2026) read the turf as a 0.42 grey and the seats as about
	# 0.34 under this overcast, but a card facing down got 0.05 of a card lying flat, the bounce near a ninth of what
	# that turf throws back, so every underside, ledge and lower tier went near black (and blue, the film's cool lows).
	# The grass's bounce (WET_GRASS_BOUNCE) at 4.9 makes the card facing down 0.42 of the flat one, as the turf is; the bowl
	# (the stands below the rim) at 0.25 is the seats' 0.34 under their own light. The turf faces up and never sees
	# either, so the open grass's brightness (EXPOSURE_WET) is unchanged.
	sm.set_shader_parameter("bowl", Color(0.25, 0.25, 0.266))
	sm.set_shader_parameter("grass", Color(0.14, 0.2, 0.1))
	sm.set_shader_parameter("grass_energy", WET_GRASS_BOUNCE)
	sm.set_shader_parameter("glow_energy", 0.0)
	sm.set_shader_parameter("stars", 0.0)
	sun.light_energy = 0.45
	sun.light_color = Color(0.98, 0.98, 0.99)
	sun.light_angular_distance = 12.0
	sun.basis = Basis.looking_at(Vector3(0.2, -1.0, 0.35).normalized(), Vector3.UP)
	sun.directional_shadow_max_distance = 160.0
	_stand_shade(false)
	env.adjustment_color_correction = null
	_sky_look({"cover": 1.0, "cloud_size": 1.6, "cloud_lit": WET_SKY_PAINT["lit"], "cloud_dark": WET_SKY_PAINT["dark"],
			"cloud_sun": 0.15, "target": WET_SKY_TARGET.get(slot, WET_SKY_TARGET[VignetteKickoff.DAY])})


## Sets each of a look's sky settings; "target" is kept for _sky_view.
func _sky_look(p: Dictionary) -> void:
	var sm: ShaderMaterial = env.sky.sky_material
	for k in p:
		if k == "target":
			sm.set_meta("target", p[k])
		else:
			sm.set_shader_parameter(k, p[k])


## The seen sky set for the exposure: its horizon at the look's "target" brightness on screen (a
## sunset sky is far brighter than the grass the exposure is set for, and would blow out white).
## A look without a target keeps the sky's own brightness.
func _sky_view() -> void:
	if env.sky == null:
		return
	var sm: ShaderMaterial = env.sky.sky_material
	var hzv = sm.get_shader_parameter("seen_horizon")
	if hzv == null or hzv.a == 0.0:
		hzv = sm.get_shader_parameter("horizon")
	if hzv == null:
		hzv = RenderingServer.shader_get_parameter_default(SKY_SHADER.get_rid(), "horizon")
	if hzv == null:
		return # headless (tests): no renderer to give the shader's default
	var hz: Color = hzv
	if sm.has_meta("target"):
		var lum := 0.2126 * hz.r + 0.7152 * hz.g + 0.0722 * hz.b
		sm.set_shader_parameter("view", float(sm.get_meta("target"))
				/ (env.tonemap_exposure * float(sm.get_shader_parameter("energy")) * lum))
	# A ground with its surroundings hazes them into the horizon you see (Oval3D._backdrop_view); in rain the rain's veil.
	if env.fog_enabled and wet_kit > 0.5:
		_rain_haze(maxf(_night_k, 0.0))
	elif env.fog_enabled:
		env.fog_light_color = Color(hz.r, hz.g, hz.b)
		var v = sm.get_shader_parameter("view")
		env.fog_light_energy = float(sm.get_shader_parameter("energy")) * (float(v) if v != null else 1.0)


## The stands cast their shade across the ground (a late game, rule 2.80).
func _stand_shade(on: bool) -> void:
	_shade = on
	for c in oval.get_children():
		if c is MeshInstance3D and c.material_override is ShaderMaterial \
				and str(c.material_override.shader.resource_path).ends_with("oval3d_crowd.gdshader"):
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if on \
					else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Seamless cloud noise for the sky, made once.
func _cloud_noise() -> NoiseTexture2D:
	if _clouds != null:
		return _clouds
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_PERLIN
	fn.fractal_type = FastNoiseLite.FRACTAL_FBM
	fn.fractal_octaves = 5
	fn.frequency = 0.008
	fn.seed = 7
	_clouds = NoiseTexture2D.new()
	_clouds.width = 512
	_clouds.height = 512
	_clouds.seamless = true
	_clouds.generate_mipmaps = true
	_clouds.noise = fn
	return _clouds


## Each frame: the camera's side of a shut roof, the standing blades, and the wear under every
## visible player and umpire, the map uploaded at most every UPLOAD_EVERY s.
func _process(dt: float) -> void:
	_since += dt
	_check_view()
	_follow_blades()
	var moved := false
	for group in [oval.get("players"), oval.get("umpires")]:
		if group == null:
			continue
		for p in group:
			var node: Node3D = p["node"]
			if node == null or not node.visible:
				continue
			var at := Vector2(node.position.x, node.position.z)
			var id := node.get_instance_id()
			var was: Vector2 = _last.get(id, at)
			_last[id] = at
			# Standing still wears little; running and turning wear more.
			var speed := minf(at.distance_to(was) / maxf(dt, 1e-3), 9.0)
			if _scuff(at, dt * (0.35 + speed / 6.0)):
				moved = true
	if moved and _since >= UPLOAD_EVERY:
		_since = 0.0
		_tex.update(_wear)


## The standing blades follow the ball, flattened round every boot and the ball itself;
## hidden when the camera is too far off to see one.
func _follow_blades() -> void:
	if blades == null:
		return
	var ball: Node3D = oval.get("ball")
	var cam: Camera3D = oval.get("camera")
	if ball == null or cam == null:
		return
	var c := Vector2(ball.position.x, ball.position.z)
	var cam_local := oval.to_local(cam.global_position)
	blades.visible = blades_on and cam_local.distance_to(Vector3(c.x, 0.0, c.y)) < BLADE_NEAR
	if not blades.visible:
		return
	_bmat.set_shader_parameter("centre", c)
	var push := []
	for group in [oval.get("players"), oval.get("umpires")]:
		if group == null:
			continue
		for p in group:
			var node: Node3D = p["node"]
			if node != null and node.visible and push.size() < 47:
				var at := Vector2(node.position.x, node.position.z)
				if at.distance_to(c) < BLADE_SPAN:
					push.append(Vector3(at.x, at.y, 0.45))
	if ball.position.y < 0.4:
		push.append(Vector3(ball.position.x, ball.position.z, 0.25))
	var count := push.size()
	while push.size() < 48:
		push.append(Vector3(9999, 9999, 0))
	_bmat.set_shader_parameter("pushers", PackedVector3Array(push))
	_bmat.set_shader_parameter("pusher_count", count)


## Wear one spot by `amount` seconds of a player's boots. False off the map.
func _scuff(at: Vector2, amount: float) -> bool:
	var tx := (at.x / (2.0 * _half.x) + 0.5) * WEAR_W
	var ty := (at.y / (2.0 * _half.y) + 0.5) * WEAR_H
	var cx := int(tx)
	var cy := int(ty)
	if cx < 1 or cy < 1 or cx >= WEAR_W - 1 or cy >= WEAR_H - 1:
		return false
	for oy in [-1, 0, 1]:
		for ox in [-1, 0, 1]:
			var k := 1.0 if ox == 0 and oy == 0 else 0.35
			var i: int = (cy + oy) * WEAR_W + cx + ox
			_thin[i] = minf(_thin[i] + THIN_RATE * amount * k, 0.85)
			_churn[i] = minf(_churn[i] + CHURN_RATE * amount * k, 1.0)
			_wear.set_pixel(cx + ox, cy + oy, Color(_thin[i], _churn[i], 0.0, 1.0))
	return true


## A mid-season ground before the bounce: the centre circle and the goal squares worn
## from weeks of ball-ups and kick-ins, a lighter wear down the corridor.
func _seed_wear() -> void:
	for y in range(WEAR_H):
		for x in range(WEAR_W):
			var p := Vector2((float(x) + 0.5) / WEAR_W - 0.5, (float(y) + 0.5) / WEAR_H - 0.5) * 2.0 * _half
			var thin := 0.0
			var churn := 0.0
			# The centre circle: ruck contests every week.
			var r := p.length()
			thin = maxf(thin, 0.55 * (1.0 - smoothstep(4.0, 11.0, r)))
			churn = maxf(churn, 0.6 * (1.0 - smoothstep(1.5, 5.5, r)))
			# The goal squares and just out from them: kick-ins and packs.
			for s in [-1.0, 1.0]:
				var q := Vector2(p.x - s * (MatchMotion.GOAL_X - 6.0), p.y)
				var gd := Vector2(q.x / 1.6, q.y).length()
				thin = maxf(thin, 0.6 * (1.0 - smoothstep(3.0, 12.0, gd)))
				churn = maxf(churn, 0.6 * (1.0 - smoothstep(1.0, 5.0, gd)))
			# The corridor: a faint thinning straight down the middle.
			thin = maxf(thin, 0.18 * (1.0 - smoothstep(6.0, 18.0, absf(p.y))) * (1.0 - smoothstep(60.0, 80.0, absf(p.x))))
			_thin[y * WEAR_W + x] = thin
			_churn[y * WEAR_W + x] = churn
			_wear.set_pixel(x, y, Color(thin, churn, 0.0, 1.0))


# ---------------------------------------------------------------------------
## The match clock's light (plan 2a.4, one setting for the sky, light and turf): the approved
## looks of rules 2.80 to 2.84 stay as they are, and the real sun over the ground (Oval3DSunClock,
## Sky3D's astronomy) says which of them the ground is in and how high the sun stands. Between two
## looks the picture blends from one to the other: a day game in winter slides into the late
## game's low sun, a twilight game into the towers' light once the sun has set.

## The sun's height, in degrees, where each look holds and where the blends run.
const DAY_FROM := 20.0       # at or above: the day look
## Day to late game between DAY_FROM and this.
const LATE_FROM := 12.0      # day -> late game between the two
## The late game holds down to here.
const LATE_TO := 2.0         # the late game down to here
## Late game to night from LATE_TO down to this, civil dusk.
const NIGHT_FROM := -6.0     # late game -> night, done at civil dusk
## The sun is never drawn lower than this (a lower sun's shadows run off the ground) nor
## higher than this (the stands' rim and a phone's picture both read worse straight down).
const SUN_LOW := 4.0
## The highest the sun is drawn (degrees).
const SUN_HIGH := 70.0
## The ambient brightness the 3D view starts with (Oval3D._environment), the day looks' own.
const DAY_AMBIENT := 0.4

## The match's sun clock when the look follows one (follow_clock), else null.
var clock: Oval3DSunClock
## The second light while the towers come on as the sun goes (the night look uses `sun` for the
## main towers): it carries whichever of the two is weaker, without a shadow.
var tower: DirectionalLight3D
## The local hour last drawn (set_hour); -100 before any.
var hour := -100.0
## Each time of day's look as set up (_snap).
var _looks := {}
## The sky the blends draw (_set_sky).
var _live_sky: Sky
## Its material.
var _live_mat: ShaderMaterial

## The turf settings a look keeps and blends.
const TURF_KEYS := ["grass_a", "grass_b", "apron_col", "worn_col", "stripe_amount", "stripe_contrast", "hot",
		"wet_sky", "wet_sky_pow", "wet_sky_max", "wet_sky_dim", "turf_fit"]
## The environment settings a look keeps.
const ENV_KEYS := ["background_mode", "background_color", "ambient_light_source", "ambient_light_color",
		"ambient_light_energy", "ambient_light_sky_contribution", "reflected_light_source"]
## The sky colours _nightfall takes to the night's backdrop.
const SKY_COLOURS := ["zenith", "horizon", "seen_zenith", "seen_horizon", "cloud_lit", "cloud_dark",
		"bowl", "grass", "glow", "rim"]


## Follow the match's own sun from its kick-off: the weather's day, late-game and night looks are
## set up once, and set_hour blends between them.
func follow_clock(p_weather: String, p_clock: Oval3DSunClock) -> void:
	clock = p_clock
	_looks.clear()
	for s in VignetteKickoff.SLOTS:
		# (under a shut roof the night's look is built for a hot day too: the bowl keeps the look the last one built
		# leaves at every hour, and without it a hot day's bowl took the late game's, pale and yellow, PC check pc8)
		if s == VignetteKickoff.NIGHT and p_weather == VignetteWeather.HOT and not roof_on():
			continue
		if s != VignetteKickoff.NIGHT:
			env.ambient_light_energy = DAY_AMBIENT
		apply(p_weather, s)
		_looks[s] = _snap()
		_looks[s]["slot"] = s
	hour = -100.0
	set_hour(clock.kickoff)


## The look at a local hour on the ground's clock. A change under a minute is let go: the light
## moves slower than that, and the sky's light map is only redrawn when it moves.
func set_hour(h: float) -> void:
	if clock == null or absf(h - hour) < 1.0 / 60.0:
		return
	if roof_on():
		hour = h    # the roof's lights do not move with the sun (_indoor); outside, the hour's sky and light do
		var wr := look_weights(clock.sun_altitude(h), not _looks.has(VignetteKickoff.NIGHT))
		_outside_look(_looks[wr[0]] if float(wr[2]) < 0.5 else _looks[wr[1]])
		return
	hour = h
	var alt := clock.sun_altitude(h)
	var w := look_weights(alt, not _looks.has(VignetteKickoff.NIGHT))
	_write(_looks[w[0]], _looks[w[1]], float(w[2]), alt)


## Which looks the sun's height falls between, and how far from the first to the second:
## [from, to, t]. A hot day is never drawn at night.
static func look_weights(alt: float, no_night := false) -> Array:
	var D := VignetteKickoff.DAY
	var T := VignetteKickoff.TWILIGHT
	var N := VignetteKickoff.NIGHT
	if alt >= DAY_FROM:
		return [D, D, 0.0]
	if alt > LATE_FROM:
		return [D, T, smoothstep(DAY_FROM, LATE_FROM, alt)]
	if alt >= LATE_TO or no_night:
		return [T, T, 0.0]
	if alt > NIGHT_FROM:
		return [T, N, smoothstep(LATE_TO, NIGHT_FROM, alt)]
	return [N, N, 0.0]


## What one look sets, read back after apply().
func _snap() -> Dictionary:
	var s := {"turf": {}, "env": {}, "shade": _shade, "exposure": _exposure, "towers": _tower_level,
			"sun_on": sun.visible, "sun_shadow": sun.shadow_enabled, "caster": sun.shadow_caster_mask, "lamps": _lamps,
			"cull": sun.light_cull_mask,
			"out_on": outdoor.visible, "out": _light(outdoor), "out_shadow": outdoor.shadow_enabled,
			"sun": _light(sun), "fill": _light(fill), "fill_on": fill.visible}
	for k in TURF_KEYS:
		s["turf"][k] = mat.get_shader_parameter(k)
	for k in ENV_KEYS:
		s["env"][k] = env.get(k)
	s["sky"] = _sky_params() if env.sky != null else {}
	return s


## A light's turn, colour, energy, size and shadow reach.
func _light(l: DirectionalLight3D) -> Dictionary:
	return {"basis": l.basis, "color": l.light_color, "energy": l.light_energy,
			"size": l.light_angular_distance, "reach": l.directional_shadow_max_distance}


## Every uniform of the sky as it stands, the unset ones at the shader's default; the seen sky's
## colours filled in from the light's where the look leaves them to it.
func _sky_params() -> Dictionary:
	var sm: ShaderMaterial = env.sky.sky_material
	var out := {}
	for u in SKY_SHADER.get_shader_uniform_list():
		var k := str(u["name"])
		var v = sm.get_shader_parameter(k)
		if v == null:
			v = RenderingServer.shader_get_parameter_default(SKY_SHADER.get_rid(), k)
		if v != null:
			out[k] = v
	for pair in [["seen_zenith", "zenith"], ["seen_horizon", "horizon"]]:
		var seen = out.get(pair[0])
		if (seen == null or (seen is Color and seen.a == 0.0)) and out.get(pair[1]) is Color:
			out[pair[0]] = Color(out[pair[1]], 1.0)
	return out


## The sky going dark into the night look's flat backdrop: every colour to the backdrop's, the
## sun's halo and glow out, at the brightness the backdrop is drawn at.
static func _nightfall(p: Dictionary, bg: Color) -> Dictionary:
	var out := p.duplicate()
	for k in SKY_COLOURS:
		if out.has(k):
			out[k] = Color(bg, 1.0)
	for k in ["sun_halo", "glow_energy", "disc", "cloud_sun", "stars", "rim_energy"]:
		if out.has(k):
			out[k] = 0.0
	out["energy"] = 1.0
	out["view"] = 1.0
	return out


## a and b blended t of the way: numbers, colours and vectors mixed, anything else the nearer;
## when one is missing, the other.
static func _mix(a, b, t: float):
	if a == null:
		return b
	if b == null:
		return a
	if (a is float or a is int) and (b is float or b is int):
		return lerpf(float(a), float(b), t)
	if a is Color and b is Color:
		return a.lerp(b, t)
	if a is Vector2 and b is Vector2:
		return a.lerp(b, t)
	if a is Vector3 and b is Vector3:
		return a.lerp(b, t)
	return a if t < 0.5 else b


## Each key of a blended with b's t of the way (_mix); keys only in b kept as they are.
static func _mix_all(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = _mix(a[k], b.get(k), t)
	for k in b:
		if not out.has(k):
			out[k] = b[k]
	return out


## Draw the blend of look a into look b, t of the way, with the sun at alt degrees.
func _write(a: Dictionary, b: Dictionary, t: float, alt: float) -> void:
	var night_b := (b["sky"] as Dictionary).is_empty()
	if night_b and t >= 0.999:
		a = b
		t = 0.0
	var night := (a["sky"] as Dictionary).is_empty()
	var turf := _mix_all(a["turf"], b["turf"], t)
	for k in turf:
		mat.set_shader_parameter(k, turf[k])
	_copy_look()
	_stand_shade(a["shade"] if t < 0.5 else b["shade"])
	var exposure: float = lerpf(a["exposure"], b["exposure"], t)
	var now: Dictionary = a if t < 0.5 else b
	# The look being drawn is now's: the camera's white balance (BALANCE) and anything else keyed on the slot follow
	# it. It stayed at the last look follow_clock set up, the night's, so every day game took the night's warm
	# balance (red x1.23) and its pale faces burnt out orange-white (2026-11-30, Marvel's square at every hour).
	slot = str(now.get("slot", slot))
	_lamps = bool(now.get("lamps", false))
	_stadium_shadows()
	sun.light_cull_mask = int(now.get("cull", 0xFFFFF))
	fill.light_cull_mask = sun.light_cull_mask
	outdoor.visible = bool(now.get("out_on", false))
	if outdoor.visible:
		_set_light(outdoor, now["out"], 1.0)
		outdoor.shadow_enabled = bool(now.get("out_shadow", false))
	tower.visible = false
	sun.visible = true
	# The towers come on as the light goes in the afternoon, not as a morning sun climbs through the same height (the PC
	# check of 2026-11-30: the MCG's lights burning at a 9:30 start but off at 1:15)
	var lit := lerpf(float(a.get("towers", 0.0)), float(b.get("towers", 0.0)), t)
	if clock != null and hour < 12.0 and not night and not night_b:
		lit = 0.0
	_set_towers(lit)
	if night:
		# The night look itself (rule 2.82).
		for k in ENV_KEYS:
			env.set(k, a["env"][k])
		env.sky = null
		_set_light(sun, a["sun"], 1.0)
		_bake_s = 0.0
		sun.visible = a.get("sun_on", true)
		sun.shadow_enabled = a.get("sun_shadow", true)
		sun.shadow_caster_mask = a.get("caster", ALL_CASTERS)
		fill.visible = a["fill_on"]
		_set_light(fill, a["fill"], 1.0)
	else:
		for k in ENV_KEYS:
			env.set(k, a["env"][k])
		var sky_b: Dictionary = b["sky"] if not night_b else _nightfall(a["sky"], b["env"]["background_color"])
		_set_sky(_mix_all(a["sky"], sky_b, t))
		var day_sun := _sun_up(a["sun"], b["sun"] if not night_b else a["sun"], t if not night_b else 0.0, alt)
		# a roof's rim lamps come on for a twilight game as the sun goes down, lighting the bowl alone (PC check pc10: the
		# open bowl at dusk drew darker than at night)
		var gr := oval.find_child("Ground", true, false) if oval != null else null
		var rim := GroundModels.ROOFS.has(ground) and gr != null and not GroundModels.roof_shut(gr, ground) \
				and _looks.has(VignetteKickoff.NIGHT)
		var rim_t := TWILIGHT_LAMPS * (1.0 - smoothstep(2.0, GOLDEN_FROM, alt)) if rim else 0.0
		var bowl_only := 0xFFFFF & ~GroundModels.OUTSIDE_LAYER & ~GroundModels.ROOF_LAYER
		sun.shadow_caster_mask = ALL_CASTERS
		if not night_b:
			_set_light(sun, day_sun, 1.0)
			# the day sun throws its shadows again: the night look, built last (follow_clock), turns them off with the sun
			# (_tower_night), so every ground with towers drew its whole day without one (12 Dec 2026)
			sun.shadow_enabled = bool(a.get("sun_shadow", true))
			fill.visible = false
			tower.light_cull_mask = 0xFFFFF
			if rim_t > 0.0:
				var nl: Dictionary = _looks[VignetteKickoff.NIGHT]
				tower.visible = true
				tower.shadow_enabled = false
				_set_light(tower, nl["sun"], rim_t)
				tower.light_cull_mask = bowl_only
				fill.visible = true
				_set_light(fill, nl["fill"], rim_t)
				fill.light_cull_mask = bowl_only
		else:
			# The sun going and the towers coming on: the night's ambient light takes over from the
			# sky's, and the stronger of the sun and the main towers keeps the shadow.
			env.ambient_light_sky_contribution = lerpf(float(a["env"]["ambient_light_sky_contribution"]), 0.0, t)
			env.ambient_light_color = b["env"]["ambient_light_color"]
			env.ambient_light_energy = lerpf(float(a["env"]["ambient_light_energy"]), float(b["env"]["ambient_light_energy"]), t)
			var up := clampf((alt + 0.5) / 2.5, 0.0, 1.0) * (1.0 - t)
			var lamp_t := maxf(t, rim_t)
			if t < 0.5:
				_set_light(sun, day_sun, up)
				_set_light(tower, b["sun"], lamp_t)
			else:
				_set_light(sun, b["sun"], t)
				sun.shadow_caster_mask = b.get("caster", ALL_CASTERS)
				_set_light(tower, day_sun, up)
			sun.shadow_enabled = sun.light_energy > 0.01
			tower.shadow_enabled = false
			tower.visible = true
			fill.visible = true
			_set_light(fill, b["fill"], lamp_t)
			if rim:
				fill.light_cull_mask = bowl_only
			tower.light_cull_mask = bowl_only if rim and t < 0.5 else 0xFFFFF
		_golden(alt)
		# the bake's sun strength: the day sun as drawn (its golden hour, and as it goes down: the sun's light, then the
		# towers' copy of it)
		var carrier := tower if night_b and t >= 0.5 else sun
		_bake_s = bake_strength(carrier.light_energy, carrier.light_color)
	if not night:
		# Rule 2.81 holds as the sun moves: the camera opens up as a lower sun lights the open
		# grass less than the look's own sun did (and stops down for a higher one).
		if weather != VignetteWeather.WET:
			var real := clampf(alt, SUN_LOW, SUN_HIGH)
			var k := open_up(a["slot"], real)
			# Into the next look's own: the night's exposure as the towers take over.
			k = lerpf(k, 1.0 if night_b else open_up(b["slot"], real), t)
			exposure *= k
			# The seen sky keeps the brightness its look gave it (_sky_view).
			var view = _live_mat.get_shader_parameter("view")
			if view != null:
				_live_mat.set_shader_parameter("view", float(view) / k)
			# dusk is dusk: as the sun nears the horizon the picture falls, the camera no longer opening up all the way
			# (PC check pc8: the square at 4:35 drew as bright as at 1:15, frame mean 124.5 against 124.0)
			exposure *= lerpf(DUSK_DIM, 1.0, smoothstep(GOLDEN_LOW, GOLDEN_FROM, alt))
		else:
			# under the cloud the light still follows the sun's height: rain at a 3:15 start is a little darker than at
			# 1:15 (PC check pc6 found the two the same), the camera opening up for part of it
			exposure *= lerpf(WET_LOW_SUN, 1.0, smoothstep(SUN_LOW, 28.0, alt))
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.tonemap_exposure = exposure
	_tone_to_film()
	_haze()
	if weather == VignetteWeather.WET:
		_bake_s = 0.0   # in rain no sun gets through (43fdc94f 15 Dec 05:11)
	_bake_w = [str(a.get("slot", slot)), str(b.get("slot", slot)), t]
	if _stands_for != [slot, env.ambient_light_source]:
		_light_stands()   # the drawn look's own light on the stands (it calls _glass_sky and _bake_light)
	else:
		_glass_sky()
		_membrane_sun()
		_bake_light()
	_windows(windows_at(alt))


## The sun's height (degrees) under which the golden hour begins.
const GOLDEN_FROM := 14.0
## How far up a roof's rim lamps are as the sun reaches the horizon (they come up from GOLDEN_FROM degrees, and reach
## full as the night look takes over).
const TWILIGHT_LAMPS := 0.3
## How far the picture falls at GOLDEN_LOW against a sun at GOLDEN_FROM and over.
const DUSK_DIM := 0.62
## The sun's height (degrees) where the golden hour is full.
const GOLDEN_LOW := 1.0
## The colour the sun's light goes toward.
const GOLDEN_SUN := Color(1.0, 0.7, 0.45)
## The colour the horizon goes toward.
const GOLDEN_HORIZON := Color(0.98, 0.74, 0.52)
## The colour the lit clouds go toward.
const GOLDEN_CLOUD := Color(1.0, 0.78, 0.6)


## Warms light l (the sun by default) for the golden hour as alt drops under GOLDEN_FROM, and grows
## the drawn sky's sunset glow and warms its horizon and lit clouds; nothing in rain.
## The golden hour (the director, 2026-11-30: "morning, early afternoon, mid afternoon, dusk/twilight, night"; the PC
## check that day found dusk drawn as plain day). As the real sun drops under GOLDEN_FROM degrees its light goes warm
## and orange, a sunset's glow grows round it, the horizon warms and the clouds take the light from below. Under a
## full cloud deck (rain) there is no low sun to see.
func _golden(alt: float, l: DirectionalLight3D = null) -> void:
	if l == null:
		l = sun
	if weather == VignetteWeather.WET or alt < -900.0:
		return
	var g := clampf((GOLDEN_FROM - alt) / (GOLDEN_FROM - GOLDEN_LOW), 0.0, 1.0)
	g = g * g * (3.0 - 2.0 * g)
	if g <= 0.0:
		return
	l.light_color = l.light_color.lerp(GOLDEN_SUN, 0.85 * g)
	if _live_mat == null:
		return
	_live_mat.set_shader_parameter("glow_energy", 1.4 * g)
	for k in ["horizon", "seen_horizon"]:
		var c = _live_mat.get_shader_parameter(k)
		if c is Color and (k == "horizon" or (c as Color).a > 0.0):
			_live_mat.set_shader_parameter(k, Color((c as Color).lerp(GOLDEN_HORIZON, 0.6 * g), (c as Color).a))
	var cl = _live_mat.get_shader_parameter("cloud_lit")
	if cl is Color:
		_live_mat.set_shader_parameter("cloud_lit", (cl as Color).lerp(GOLDEN_CLOUD, 0.7 * g))


## The sun of a day look, at the real sun's height (kept between SUN_LOW and SUN_HIGH) and
## the look's own heading; a wet look keeps its soft sun overhead.
func _sun_up(a: Dictionary, b: Dictionary, t: float, alt: float) -> Dictionary:
	var s := _mix_all(a, b, t)
	var qa: Quaternion = (a["basis"] as Basis).get_rotation_quaternion()
	var qb: Quaternion = (b["basis"] as Basis).get_rotation_quaternion()
	var basis := Basis(qa.slerp(qb, t))
	if weather != VignetteWeather.WET and alt > -900.0 and clock != null:
		# The real sun: its height on the clock (kept between SUN_LOW and SUN_HIGH) and its
		# bearing over the ground.
		basis = clock.basis_at(hour, clampf(alt, SUN_LOW, SUN_HIGH))
	s["basis"] = basis
	return s


## The sun heights (degrees) the camera's opening up was measured at, with
## tools/visual/measure_open_up3d.gd (open grass on the far wing, lavapipe, 2026-11-20): 1.0 at
## the look's own sun (day 52 degrees, late game 22).
const OPEN_ALTS := [4.0, 6.0, 9.0, 13.0, 18.0, 25.0, 35.0, 45.0, 55.0, 65.0]
## The measured factor at each of OPEN_ALTS, for the day and late game looks.
const OPEN_UP := {
	"day": [2.49, 2.29, 2.07, 1.84, 1.63, 1.41, 1.22, 1.06, 0.98, 0.90],
	"twilight": [1.63, 1.50, 1.38, 1.22, 1.08, 0.96, 0.82, 0.72, 0.67, 0.63],
}
## The share of the way, in stops, the camera opens up (open_up).
const OPEN_SHARE := 0.4
## Capture tools may force the factor (forced_open >= 0), to measure the curve.
static var forced_open := -1.0


## The exposure factor for slot_name's look with the sun alt degrees up: OPEN_UP read between
## OPEN_ALTS, taken OPEN_SHARE of the way; 1 for a look not measured, forced_open when set.
## How far the camera opens up (the exposure's factor) as the sun moves from the look's own height,
## so the open grass stays at the look's brightness (rule 2.81).
static func open_up(slot_name: String, alt: float) -> float:
	if forced_open >= 0.0:
		return forced_open
	var ks: Array = OPEN_UP.get(slot_name, [])
	if ks.is_empty():
		return 1.0
	var a := clampf(alt, OPEN_ALTS[0], OPEN_ALTS[-1])
	var k: float = ks[-1]
	for i in range(OPEN_ALTS.size() - 1):
		if a <= OPEN_ALTS[i + 1]:
			var f := (a - float(OPEN_ALTS[i])) / (float(OPEN_ALTS[i + 1]) - float(OPEN_ALTS[i]))
			k = lerpf(ks[i], ks[i + 1], f)
			break
	# Opened up the whole way, a low sun's grass came back to noon's but every face turned to the sun (the stands, a
	# square's paving) went far past it and burnt out (director, 2026-11-30: "insanely bright", "hurts to look at").
	# A broadcast camera reads the whole picture, not the grass: it opens up OPEN_SHARE of the way (in stops), so the
	# grass reads a little darker under a low sun, as it is, and the sunlit faces hold.
	return pow(k, OPEN_SHARE)


## The sun's height of a light, in radians.
static func _sun_height(p: Dictionary) -> float:
	return asin(clampf((p["basis"] as Basis).z.y, -1.0, 1.0))


## Sets light l to look p's turn, colour, size and reach, its energy times k.
func _set_light(l: DirectionalLight3D, p: Dictionary, k: float) -> void:
	l.basis = p["basis"]
	l.light_color = p["color"]
	l.light_energy = float(p["energy"]) * k
	l.light_angular_distance = p["size"]
	l.directional_shadow_max_distance = p["reach"]


## Draws sky settings p on the live sky (made once) and puts it up.
func _set_sky(p: Dictionary) -> void:
	if _live_sky == null:
		_live_mat = ShaderMaterial.new()
		_live_mat.shader = SKY_SHADER
		_live_sky = Sky.new()
		_live_sky.sky_material = _live_mat
		_live_sky.radiance_size = Sky.RADIANCE_SIZE_64
	for k in p:
		_live_mat.set_shader_parameter(k, p[k])
	env.sky = _live_sky
