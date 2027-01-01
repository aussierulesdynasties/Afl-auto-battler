class_name Oval3DTowers
extends Node3D
## A ground's light towers at night (rule 2.82; row 202 2a): one floodlight from each of the
## model's own lamp banks (the MCG's six towers, wherever the model put them), their heads
## glowing against the sky, and the row of lights along the roof's edge that a night broadcast
## shows under every stand. Looks only (rule 1.29): nothing here reads or writes the match.
##
## Each bank lights the ground in two parts. Its beam (a light from the tower's direction, the
## same across the ground) throws the men's shadows, one away from each tower: the star of faint
## shadows a night game is known by. Its spill (a spotlight from the head itself) is brighter on
## the side of the ground nearer the tower, as under real towers, and throws no shadow. A phone
## draws a shadow map of the men for each beam that throws one, so the graphics level
## (Oval3DQuality "tower_shadows") says how many do; a tower without a shadowed beam lights by
## its spill alone. The beams light the field and the men; the stadium round them takes the spill
## alone (SURROUND_LAYER). Only the men, the umpires and the ball throw a tower's shadow: the
## stands have their roofs' own, and the whole stadium in every tower's shadow map would cost dearly.
## A roofed ground (rule 2.91) and a ground whose model has no lamps keep Oval3DTurf's own
## night light: `banks` is empty and the turf never turns this on.

## A lamp surface: its material's name in the ground model (each ground's builder named its own).
const LAMP_NAME := "^(t_)?(close_)?lamps?(_face|_lens)?$"
## Grounds whose tower heads carry another paint: the towers' mesh and that paint (the same paint is on other lamps there).
const TOWER_LAMPS := {"manuka": ["light_towers", "mk_lamp"], "adelaide": ["ao_towers", "ao_lamp"], "cazalys": ["towers", "clubw_glass"],
	"norwood": ["arena_tower", "lamp_glass"], "barossa": ["light_towers", "led"],
	"victoria_park": ["lamps", "vp_lamp"], "marrara": ["lamps", "mr_lamp"], "football_park": ["tower_lamps", "fp_lamp"]}
## Lit from their roofs (rule 2.91): no towers.
const ROOF_LIT := ["marvel", "optus", "accor"]
## Their lamp faces' material, and the size of one lamp group (m): each group glows at night like the MCG's roof lamps
## (photos: Marvel's curtain raiser, 1 July 2022, and Optus at night: a white blaze along the whole ring).
const RING_LAMPS := {"marvel": "lamp", "optus": "optus_lamp", "accor": "acc_lamp"}
const RING_GROUP := 3.0
## Lamps further apart round the ground than this start another bank.
const BANK_GAP := deg_to_rad(9.0)
## The towers' light: near white, as the MCG's LEDs read on TV.
const LAMP_COLOUR := Color(1.0, 0.99, 0.96)
## How fast a spill fades with distance (Godot's falloff exponent): 1/d^ATTEN. Real floodlights
## fall off with the square, but each is aimed so the far side gets its brightest beams; this
## keeps a gentle pool nearer each tower without dark patches between.
const ATTEN := 0.55
## The light the towers together put on the middle of the ground. Measured with
## tools/visual/capture_night3d.gd: open grass under the MCG's towers a little brighter and
## yellower than a fine day's (rule 2.81), as lit turf reads on a night broadcast.
## Cut to a third with the night's exposure opened 2.8 times (Oval3DTurf.TOWER_NIGHT_OPEN), 11 Dec 2026: the stands
## catch only the ambient spill, so at 1.5 the turf ran far too bright for them (turf to the MCG's top deck 3.06, 2.31
## before the day's turf gain, against 1.63 in the real night photos); now 1.67, the night turf near the day's.
const CENTRE_LIGHT := 0.48
## The share of all the towers' light carried by the shadow-throwing beams, shared among those
## that throw one (the rest is every tower's spill). Each shadow takes its beam's light out of
## the turf behind a man, so with the beams carrying most of the light each shadow reads, faintly,
## and where they all cross at his boots he stands in a dark pool, as on a night broadcast. The
## beams light only the field and the men, as real floodlights are aimed; the stadium takes the
## spill alone, so the share is the same at every graphics level and a stand is as bright on a
## phone as on a PC (Blacktown QA, 2026-11-26: under the beams a white roof facing a low tower
## blew out to pure white, and the MCG's stands read as bright as the grass).
const BEAM_SHARE := 0.7
## How far up the lights are before the beams take over from the spill (the sun has gone).
const BEAMS_FROM := 0.5
## How far from the camera a beam's shadows reach (m): the men in the broadcast picture.
const SHADOW_REACH := 90.0
## The glow round each head (m across).
const GLOW_SIZE := 34.0
## The glows are light added over the finished picture: drawn after the broadcast film (which
## redraws the screen and would paint over anything see-through drawn before it), like the club
## rings, and still hidden behind a stand or a roof in front of them.
const GLOW_PRIORITY := Material.RENDER_PRIORITY_MAX
## In rain each head's light spreads into a wide bright haze (the MCG rain photo, 1 Apr 2024, from high behind the
## western goals: a glow about 60 m across round each lit head, against 34 m of halo in dry air): the glow's size and
## its halo's strength while it rains (set_rain).
const RAIN_GLOW_GROW := 3.0
const RAIN_HALO := 0.6
## The roof-line lights (m across).
const DOT_SIZE := 1.6
## The least gap between two roof-line lights (m).
const DOT_EVERY := 3.0
## A roof floodlight's night glow, core and halo (m across), as in photo n1 (_roof_lights).
const HEAD_GLOW := 6.0

## The ground's slug (build).
var slug := ""
## Each bank's middle, in the oval's space.
var banks: Array[Vector3] = []      # each bank's middle, in the oval's space
## Each bank's spill light.
var spots: Array[SpotLight3D] = []  # each bank's spill
## Each bank's beam light.
var beams: Array[DirectionalLight3D] = []  # each bank's beam
## The light each bank puts on the middle of the ground.
var _light: Array[float] = []       # the light each bank puts on the middle of the ground
## A spill's energy for one unit of light on the middle.
var _spill_k: Array[float] = []     # a spill's energy for one unit of light on the middle
## A beam's energy for one unit.
var _beam_k: Array[float] = []      # a beam's energy for one unit
## The banks in the order they get a shadow, spread round.
var _order: Array[int] = []         # the banks in the order they get a shadow, spread round
## The glow round each bank's head.
var _glows: Array[MeshInstance3D] = []
## Every lamp face: [MeshInstance3D, surface, its lit material].
var _lamps: Array = []              # [MeshInstance3D, surface, lit material] of every lamp face
## Each lamp face's own material while the towers are off, by its place in _lamps: the stands' light that
## Oval3DTurf.light_stands gave it, or none. Switched off, a face had none put back, the model's plain material, so by
## day the lamp faces alone took the sky's whole bounce off the grass: the MCG's white heads read sage green (the
## director's f32, 16 Dec 2026).
var _lamp_day: Array = []
## The glows' material.
var _glow_mat: ShaderMaterial
## The roof-line lights, or null.
var _roofline: MultiMeshInstance3D
## How many towers throw the men's shadows (set_shadows), at most four.
var _shadows := 4
## How far the lights are up: 0 off, 1 a night game (set_level).
var level := 0.0
## Whether it is raining (set_rain): the heads' glow spreads.
var rain := false
## How strongly the rain's glow shows (set_rain): 1 against a dark sky, less against a day's bright cloud.
var rain_glow := 1.0


## Rain on or off: the heads' glow spreads into the falling water (RAIN_GLOW_GROW, RAIN_HALO), at strength glow.
func set_rain(on: bool, glow := 1.0) -> void:
	rain = on
	rain_glow = glow
	set_level(level)


## The towers for a ground model laid in `oval` (GroundModels.instantiate's root).
func build(p_slug: String, model: Node3D, oval: Node3D) -> void:
	slug = p_slug
	name = "Towers"
	if model == null:
		return
	if slug in ROOF_LIT:
		var groups := lamp_groups(model, oval, RING_LAMPS[slug])
		if not groups.is_empty():
			_roofline = _head_glow(groups)
			set_level(0.0)
		return
	keep_off_beams(model)
	var pts := _lamp_points(model, oval)
	banks = bank_middles(pts)
	if banks.is_empty():
		return
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = preload("res://scripts/ui/match/oval3d_glow.gdshader")
	_glow_mat.render_priority = GLOW_PRIORITY
	var target := Vector3.ZERO
	for b in banks:
		var s := SpotLight3D.new()
		s.light_color = LAMP_COLOUR
		s.position = b
		add_child(s)
		s.look_at(target, Vector3.UP)
		# Wide enough that its beam takes in the whole ground, the far pocket included.
		var widest := 0.0
		var far := 0.0
		for i in 32:
			var a := TAU * i / 32.0
			var p := Vector3(cos(a) * GroundModels.match_fence().x, 0.0, sin(a) * GroundModels.match_fence().y)
			widest = maxf(widest, rad_to_deg((p - b).angle_to(target - b)))
			far = maxf(far, b.distance_to(p))
		s.spot_angle = minf(widest + 6.0, 89.0)
		s.spot_angle_attenuation = 0.35
		s.spot_range = far + 40.0
		s.spot_attenuation = ATTEN
		s.shadow_enabled = false
		spots.append(s)
		var d := b.length()
		var cos_in := b.y / d
		_light.append(CENTRE_LIGHT / banks.size())
		_spill_k.append(1.0 / (cos_in * pow(d, -ATTEN)))
		var beam := DirectionalLight3D.new()
		beam.light_color = LAMP_COLOUR
		add_child(beam)
		beam.basis = Basis.looking_at(-b.normalized(), Vector3.UP)
		beam.shadow_enabled = true
		# Two bands: a single band drawn for several lights at once lost the men's shadows.
		beam.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		beam.directional_shadow_max_distance = SHADOW_REACH
		beam.shadow_normal_bias = 2.0
		beam.shadow_caster_mask = SHADOW_LAYER
		beam.light_cull_mask = 0xFFFFF & ~SURROUND_LAYER
		beam.visible = false
		_beam_k.append(1.0 / cos_in)
		beams.append(beam)
		var g := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(GLOW_SIZE, GLOW_SIZE)
		g.mesh = q
		g.material_override = _glow_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.position = b
		add_child(g)
		_glows.append(g)
	_order = spread_order(banks)
	_roofline = _roof_lights(model, oval)
	set_level(0.0)


## The banks in an order that spreads the first few round the ground: each next one the bank
## furthest (by bearing) from those already taken.
static func spread_order(p_banks: Array[Vector3]) -> Array[int]:
	var out: Array[int] = []
	if p_banks.is_empty():
		return out
	out.append(0)
	while out.size() < p_banks.size():
		var best := -1
		var best_gap := -1.0
		for i in p_banks.size():
			if i in out:
				continue
			var gap := INF
			for j in out:
				var a := atan2(p_banks[i].z, p_banks[i].x) - atan2(p_banks[j].z, p_banks[j].x)
				gap = minf(gap, absf(wrapf(a, -PI, PI)))
			if gap > best_gap:
				best_gap = gap
				best = i
		out.append(best)
	return out


## The visual layer the shadow-throwing men sit on (besides the camera's layer 1).
const SHADOW_LAYER := 1 << 19


## The visual layer of the ground's model: its stands, roofs and buildings and the land round it,
## in place of the camera's layer 1. The beams leave it out. They are directional, so they light
## every face turned to a tower at full strength wherever it is: a car park 200 m out as bright as
## the turf (Blacktown QA, 2026-11-24), a white roof facing a low tower blown out to white. A real
## floodlight is aimed at the field, and a night broadcast shows the stands dimmer than the grass
## and the land round a ground dim. The model takes only the towers' spill, which fades with
## distance and stops past the far fence. The turf, the boundary, the men and the crowd (built
## after this, as bright as the grass, rule 2.82) stay on layer 1.
const SURROUND_LAYER := 1 << 18


## Put a ground's model and everything under it on SURROUND_LAYER, so the beams leave it to the spill.
static func keep_off_beams(n: Node) -> void:
	if n is VisualInstance3D:
		n.layers = (n.layers & ~1) | SURROUND_LAYER
	for c in n.get_children():
		keep_off_beams(c)


## Put a node and everything under it on the towers' shadow layer.
static func throws_shadow(n: Node) -> void:
	if n is VisualInstance3D:
		n.layers |= SHADOW_LAYER
	for c in n.get_children():
		throws_shadow(c)


## How many towers throw the men's shadows (Oval3DQuality "tower_shadows"), at most four (the
## renderer draws four directional shadows at once). The renderer is the running one unless a test names it.
func set_shadows(n: int, method := RenderingServer.get_current_rendering_method()) -> void:
	_shadows = clampi(n, 0, 4)
	var cast := beams_cast_shadows(method)
	for b in beams:
		b.shadow_enabled = cast
	set_level(level)


## Whether the beams throw shadows on a renderer: not on the web build (Compatibility), which lit the field with every
## shadowed beam ~4.6x its unshadowed light (night play view 1.60x the phone's, the wide view 1.45x, measured 13 Dec
## 2026). Its beams still carry their share of the light, unshadowed (0.91x the phone's play view): without them the
## stands' concrete took the whole light through the spill lamps and went pale, and the crowd, lit by the beams, went black.
## A workaround for the engine: Compatibility draws a shadowed light in its own pass blended in sRGB, not linear, light
## (godotengine/godot issue 90259, kept by the engine as a trade-off); remove it if the engine changes that.
static func beams_cast_shadows(method: String) -> bool:
	return method != "gl_compatibility"


## How far the lights are up: 0 off, 1 a night game. The heads glow whenever they are on.
func set_level(k: float) -> void:
	level = clampf(k, 0.0, 1.0)
	var on := level > 0.001
	var total := 0.0
	for x in _light:
		total += x
	# The beams throw their shadows once the towers carry the light (a twilight game's sun still
	# throws its own, and the renderer draws only so many shadowed lights at once).
	var n := _shadows if level >= BEAMS_FROM else 0
	var share: float = BEAM_SHARE if n > 0 else 0.0
	for j in _order.size():
		var i: int = _order[j]
		var beam := j < n
		spots[i].visible = on
		spots[i].light_energy = total * (1.0 - share) / banks.size() * _spill_k[i] * level
		beams[i].visible = on and beam
		beams[i].light_energy = (total * share / n if beam else 0.0) * _beam_k[i] * level
	for g in _glows:
		g.visible = on
		(g.mesh as QuadMesh).size = Vector2.ONE * GLOW_SIZE * (RAIN_GLOW_GROW if rain else 1.0)
	if _glow_mat != null:
		# in rain the heads burn full and their light spreads wide in the falling water
		_glow_mat.set_shader_parameter("strength", rain_glow if rain else minf(1.0, level * 4.0))
		_glow_mat.set_shader_parameter("halo_amount", RAIN_HALO if rain else 0.45)
		_glow_mat.set_shader_parameter("cone", 1.0 if rain else 0.0)
	var nt := _night_share(level)
	if _roofline != null:
		_roofline.visible = on
		(_roofline.material_override as ShaderMaterial).set_shader_parameter("strength", lerpf(HEAD_GLOW_DAY, 1.0, nt))
	_lamp_day.resize(_lamps.size())
	for j in _lamps.size():
		var l: Array = _lamps[j]
		if l.size() > 3:   # a roof lamp face: the day's brightness with the towers on by day, the night share at night
			(l[2] as BaseMaterial3D).emission_energy_multiplier = lerpf(float(l[3]), float(l[4]), nt)
		var mi := l[0] as MeshInstance3D
		var cur := mi.get_surface_override_material(int(l[1]))
		if cur != l[2]:
			_lamp_day[j] = cur
			if cur is ShaderMaterial and (cur as ShaderMaterial).shader.resource_path.ends_with("/oval3d_stand.gdshader"):
				(cur as ShaderMaterial).set_shader_parameter("full_fix", true)   # the stands' grey at full strength (oval3d_stand)
		# a roof lamp face off: its own pale glass by day (l[5], f22); a tower head's: the light it had before (f32)
		mi.set_surface_override_material(int(l[1]), l[2] if on else (l[5] if l.size() > 5 else _lamp_day[j]))


## Every lamp vertex of the model, in the oval's space; the lamp surfaces kept to light up.
func _lamp_points(model: Node3D, oval: Node3D) -> PackedVector3Array:
	var re := RegEx.create_from_string(LAMP_NAME)
	var out := PackedVector3Array()
	var to_oval := oval.global_transform.affine_inverse()
	var own: Array = TOWER_LAMPS.get(slug, ["", ""])
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := to_oval * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(si)
			if m == null or not (re.search(m.resource_name.to_lower()) != null or (m.resource_name == own[1] and str(mi.name).begins_with(own[0]))):
				continue
			_lamps.append([mi, si, _lit(m)])
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v in verts:
				out.append(xf * v)
	return out


## A lamp face switched on: its own pattern (the rows of lamps the builder drew), glowing.
static func _lit(m: Material) -> Material:
	var lit := ShaderMaterial.new()
	lit.shader = preload("res://scripts/ui/match/oval3d_lamp.gdshader")
	if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture != null:
		lit.set_shader_parameter("pattern", (m as BaseMaterial3D).albedo_texture)
		lit.set_shader_parameter("has_pattern", true)
	return lit


## The lamp banks: lamps grouped by their bearing round the ground's middle, a gap of more than
## BANK_GAP starting a new bank. Each bank's middle is the mean of its lamps.
static func bank_middles(pts: PackedVector3Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if pts.is_empty():
		return out
	var by := []
	for p in pts:
		by.append([atan2(p.z, p.x), p])
	by.sort_custom(func(a, b): return a[0] < b[0])
	var groups := [[by[0]]]
	for i in range(1, by.size()):
		if by[i][0] - by[i - 1][0] > BANK_GAP:
			groups.append([])
		groups[-1].append(by[i])
	# The first and last groups meet across the back of the circle.
	if groups.size() > 1 and by[0][0] + TAU - by[-1][0] <= BANK_GAP:
		groups[0].append_array(groups.pop_back())
	for g in groups:
		var sum := Vector3.ZERO
		for e in g:
			sum += e[1]
		var mid: Vector3 = sum / g.size()
		# A stray lamp or two (a gate lamp low on a wall) is not a tower.
		if g.size() >= 8 and mid.y > 15.0:
			out.append(mid)
	return out


## The model's own roof floodlights (the MCG's, built under its roofs as in photo R2): material ROOF_LAMP.
const ROOF_LAMP := "roof_lamp"
## Their faces' glow while the towers are on, a share of the model's own (the day's, which matches R2): night photo n1's
## lamps saturate over ~123 px each at our lamp spacing (28 px from R2's camera); at full glow the game's faces saturated
## whole, 226 px each (13 Dec). Their size stays the day photo's; only the night brightness follows n1 (a proxy: the north
## stand's lamps, date unknown; there is no night photo of these). Measured in R2's night frame (wet, rain off; the lens
## glow) on the light's tree (169627d6, lit slats 13 Dec) at 0.004 / 0.006 / 0.008 / 0.010 / 0.013 / 0.016 / 0.02: 77 / 104
## / 126 / 139 / 150 / 158 / 165 px each, so 0.008. Refit on heads round 2 (13 Dec: 3 lenses, 2 slats at slat glow 0.1,
## so less of each face is lit): 0.006 / 0.008 / 0.010 -> 75 / 107 / 128 px each, so 0.010. The share depends on the night
## light on the faces, so fit it again when the deck night light lands.
const ROOF_LAMP_NIGHT := 0.010
## Their faces with the towers off (a fine day): this share of the model's own glow, pale glass. The model bakes them lit
## (R2 is an event with every head on), and the full glow showed by day as a row of white boxes over the Warne's top seats
## (the director's fly-around f22, 16 Dec, 43fdc94f 01:10); dark unlit glass (paint x 0.15) then drew them pure black
## under the roof: "you just turned the lights off" (his f22; 43fdc94f 07:50: pale glass panels, as the towers' by day).
const ROOF_LAMP_DAY := 0.05
## The slats between the faces' bands with the towers off: unlit, their paint times this (charcoal).
const ROOF_SLAT_OFF := 0.15
## How the roof lamps' glow is hidden (oval3d_glow_lens): its quads reach up through the roof just above the lamps, and
## the depth test cut them off there in a straight line no night photo shows (13 Dec). R2's night frame, grey 0.2 lamp
## spacings below that line -> on it: depth test 72 -> 20 (the cut); faded out before the surface behind, 72 -> 12 (still
## a cut); the lamp's whole glow while its middle is in sight, 75 -> 54, but the V truss in front vanished into it. So:
## the whole glow, hidden only by what stands over 1 m nearer than the lamp, faded in over 2 m: 72 -> 52, the V stays dark.
const HEAD_GLOW_FADE := 2.0
const HEAD_GLOW_NEAR := 1.0
## The roof lamps by day with the towers on (a wet day, a late afternoon): R2 is that case (overcast day, every head lit)
## and shows bright faces with at most a 4-8 px rim, where the night glow (fitted to n1) drew blobs 4-6 faces wide over
## them and the faces took the night share (13 Dec). The night look is reached as the towers go from a day's level
## (DAY_TOWER_LEVEL, the twilight level a wet day is lifted to) to a night game's 1.0, in a straight line.
const DAY_TOWER_LEVEL := 0.12
## The head glow's strength by day with the towers on (1.0 = the night's), fitted once to R2 on R2's camera with the towers
## on (8 Jun 15:16 wet, level 0.12; 13 Dec): 1.0 / 0.1 / 0.03 / 0 -> grey just outside the faces (1-4 px) 22 / 4.2 / 1.7 /
## -1.7 (R2 8.3) but the area round them lifted +140 / +53 / +25 / 0: the night glow is wide, so any of it washes far past
## R2's 4-8 px rim (R2's grey there is its underside, not glow). So none by day; R2's rim on its blown-out faces is the
## camera's own bloom, which this glow cannot draw.
const HEAD_GLOW_DAY := 0.0


## How far the roof lamps are into their night look: 0 at a day's tower level or under, 1 at a night game's.
static func _night_share(k: float) -> float:
	return clampf((k - DAY_TOWER_LEVEL) / (1.0 - DAY_TOWER_LEVEL), 0.0, 1.0)


## The lights along the roof's front edge: at each step round the ground, the roof's point
## nearest the ground's middle, a small bright light just under it. None where no roof is. A model that
## builds its roof floodlights (ROOF_LAMP) gets the light on each of them instead: the edge scan put the
## MCG's off its lamps, mid-deck and down on the Ponsford stand's face (R2 at night, 13 Dec).
func _roof_lights(model: Node3D, oval: Node3D) -> MultiMeshInstance3D:
	var heads := roof_heads(model, oval)
	if not heads.is_empty():
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):   # the faces, dimmed at night
			for si in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
				var m := mi.mesh.surface_get_material(si) as BaseMaterial3D
				# the slats between a face's bands are lit too (pale, R2 13 Dec), so they dim with it
				if m != null and m.resource_name.to_lower() in [ROOF_LAMP, ROOF_LAMP + "_slat"] and m.emission_enabled:
					var dim := m.duplicate() as BaseMaterial3D
					dim.emission_energy_multiplier = m.emission_energy_multiplier * ROOF_LAMP_NIGHT
					# with the towers off the faces are pale glass: a share of the model's own glow (ROOF_LAMP_DAY); the slats
					# between their bands are unlit, dark (at that share they took the grass's bounce and read green, f22)
					var off := m.duplicate() as BaseMaterial3D
					if m.resource_name.to_lower() == ROOF_LAMP:
						off.emission_energy_multiplier = m.emission_energy_multiplier * ROOF_LAMP_DAY
					else:
						off.emission_enabled = false
						off.albedo_color = Color(m.albedo_color * ROOF_SLAT_OFF, m.albedo_color.a)
					mi.set_surface_override_material(si, off)
					# + the day and night brightness: set_level slides between them by how dark it is (_night_share)
					_lamps.append([mi, si, dim, m.emission_energy_multiplier, dim.emission_energy_multiplier, off])
		# Fitted to night photo n1's radial curve round its far row's lamps (13 Dec): grey level by distance from the
		# nearest lamp, in lamp spacings, over 0-1.2 spacings (n1 247 at the middle, 198 at 0.5, 145 at 1.0). The game
		# side was modelled exactly: these quads add linear light after the film, drawn at the 3D view's half size, over
		# the picture under them (taken px by px from a night frame); rms 9 grey levels. The core (0.06 of the quad's
		# half width, 0.18 m) lies inside the lamp's lit face, which saturates on its own; the halo makes the ring.
		return _head_glow(heads)
	const BUCKETS := 720
	var best := []
	best.resize(BUCKETS)
	var to_oval := oval.global_transform.affine_inverse()
	var f: Vector2 = GroundModels.match_fence()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not str(mi.name).to_lower().begins_with("roof"):
			continue
		var xf := to_oval * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(si)
			var mn := m.resource_name.to_lower() if m != null else ""
			if not (mn.contains("soffit") or mn.contains("fascia")):
				continue
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v in verts:
				var p := xf * v
				if p.y < 15.0:
					continue
				var r := Vector2(p.x / f.x, p.z / f.y).length()
				var k := int(fposmod(atan2(p.z / f.y, p.x / f.x), TAU) / TAU * BUCKETS) % BUCKETS
				if best[k] == null or r < best[k][0] or (absf(r - best[k][0]) < 0.01 and p.y < best[k][1].y):
					best[k] = [r, p]
	var pts := PackedVector3Array()
	var last := Vector3(INF, INF, INF)
	for k in BUCKETS:
		if best[k] == null:
			continue
		var p: Vector3 = best[k][1]
		if p.distance_to(last) < DOT_EVERY:
			continue
		pts.append(p - Vector3(0.0, 1.2, 0.0) - Vector3(p.x, 0.0, p.z).normalized() * 1.5)
		last = p
	if pts.size() < 12:
		return null
	return _dots(pts)


## The roof lamps' night glow at each head (the fit is in _roof_lights).
func _head_glow(heads: PackedVector3Array) -> MultiMeshInstance3D:
	var glow := _dots(heads, HEAD_GLOW, 0.06, 0.428, 2.09)
	var mat := glow.material_override as ShaderMaterial
	# the web's renderer drew no lens glow at all (R2 night, 13 Dec), so the web keeps the depth-tested glow
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		mat.shader = preload("res://scripts/ui/match/oval3d_glow_lens.gdshader")
	mat.set_shader_parameter("fade_m", HEAD_GLOW_FADE)
	mat.set_shader_parameter("near_m", HEAD_GLOW_NEAR)
	return glow


## The middle of each group of lamps (`mat` faces within RING_GROUP), in the oval's space, a little toward the field.
static func lamp_groups(model: Node3D, oval: Node3D, mat: String) -> PackedVector3Array:
	var to_oval := oval.global_transform.affine_inverse()
	var sums := {}
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var xf := to_oval * mi.global_transform
		for si in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m := mi.mesh.surface_get_material(si)
			if m == null or m.resource_name.to_lower() != mat:
				continue
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var p := xf * v
				var k := Vector3i((p / RING_GROUP).floor())
				var e: Array = sums.get(k, [Vector3.ZERO, 0])
				sums[k] = [e[0] + p, e[1] + 1]
	var out := PackedVector3Array()
	for e: Array in sums.values():
		var p: Vector3 = e[0] / e[1]
		out.append(p - Vector3(p.x, 0.0, p.z).normalized() * 0.3)
	return out


## The middle of each roof floodlight a model builds (ROOF_LAMP faces), in the oval's space, a little toward the
## field so its light is not lost in the lamp's own face. Empty for a model without them.
static func roof_heads(model: Node3D, oval: Node3D) -> PackedVector3Array:
	var to_oval := oval.global_transform.affine_inverse()
	var mids: Array[Vector3] = []
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := to_oval * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(si)
			if m == null or m.resource_name.to_lower() != ROOF_LAMP:
				continue
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx == null or (idx as PackedInt32Array).is_empty():
				idx = PackedInt32Array(range(v.size()))
			for t in range(0, idx.size() - 2, 3):
				mids.append(xf * ((v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0))
	# A lamp's face is four bands of two triangles: their middles lie within 0.6 m of the first, the next lamp's 0.8 m
	# or more away (327 heads in the model), so they merge into the lamp's middle.
	var out := PackedVector3Array()
	var taken := {}
	for i in mids.size():
		if taken.has(i):
			continue
		var sum := mids[i]
		var n := 1
		for j in range(i + 1, mids.size()):
			if not taken.has(j) and mids[i].distance_to(mids[j]) < 0.7:
				taken[j] = true
				sum += mids[j]
				n += 1
		var p := sum / n
		out.append(p - Vector3(p.x, 0.0, p.z).normalized() * 0.3)
	return out


## A glow at each point, the roof lights' look.
func _dots(pts: PackedVector3Array, size := DOT_SIZE, core := 0.4, halo := 0.35, halo_power := 2.5) -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, pts[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "RoofLights"
	mmi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ui/match/oval3d_glow.gdshader")
	mat.render_priority = GLOW_PRIORITY
	mat.set_shader_parameter("halo_amount", halo)
	mat.set_shader_parameter("halo_power", halo_power)
	mat.set_shader_parameter("core", core)
	mat.set_shader_parameter("brightness", 2.4)
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi
