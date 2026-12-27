extends RefCounted
## Leaves on the trees near the camera. A ground's crowns (GroundModels._crown_mesh) are heaps of clumps with leaves
## painted on: right from the stands and the air, but from 30 m they read as carved stone. Here each near crown also
## gets sprays of leaves, small cut-out cards set over its clumps and a few inside them; the crown behind shrinks a
## little and goes dark, the shade between the leaves (CROWN_SHADER's LEAFY lines). Once a tree is small in the picture its
## sprays fold up to nothing and the painted crown is back, so the change is never seen. Small is by how far it is and how far
## the camera has zoomed (NEAR): at the match's own 30 degrees the leaves go between 82 and 123 m. Leaves take the tree's colour.

const GONE := 140.0   # m from the camera: past this no leaves, however far it zooms
## The share of a tree's leaves that stand (CROWN_SHADER has the same line, so its crown darkens with them).
const NEAR := "(1.0 - smoothstep(22.0, 33.0, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD) / abs(PROJECTION_MATRIX[1][1]))) * (1.0 - smoothstep(110.0, 140.0, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD)))"
const CELL := 40.0   # m: the trees are drawn a cell at a time, only the cells near the camera
const REACH := 330.0   # m from the middle: no camera goes near a tree further out
const OUTER := 180   # sprays over a crown's clumps
const INNER := 44   # and half way in, dark: what a gap shows
const PX := 128   # a spray's picture; four of them make the sheet

const SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
uniform sampler2D spray : filter_linear_mipmap, repeat_disable;

void vertex() {
	float near = NEAR;
	VERTEX = mix(CUSTOM0.xyz, VERTEX, near);
}

void fragment() {
	vec4 t = texture(spray, UV);
	float lod = max(0.0, log2(max(length(dFdx(UV)), length(dFdy(UV))) * 256.0));
	float square = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW));   // 0 = the card seen edge on: only spikes
	if (t.a * (1.0 + 0.3 * lod) * smoothstep(0.12, 0.34, square) < 0.5) discard;   // small in the picture the leaves blur: keep as many
	ALBEDO = COLOR.rgb * t.rgb * 1.6;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;   // a crown is lit as one round mass, whichever way a card faces
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	BACKLIGHT = vec3(0.12, 0.14, 0.07);
}
"""
static var _mesh: ArrayMesh
static var _mat: ShaderMaterial


## The sprays of `trees` ([crown transform, colour] each) under `root`. `clumps`: the crown's own ([middle, radius] each).
static func add(root: Node3D, trees: Array, clumps: Array) -> void:
	var cells := {}
	for tree: Array in trees:
		var at: Vector3 = (tree[0] as Transform3D).origin
		if Vector2(at.x, at.z).length() < REACH:
			var key := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
			if not cells.has(key):
				cells[key] = []
			cells[key].append(tree)
	if cells.is_empty():
		return
	if _mesh == null:
		_mesh = _crown(clumps)
		_mat = ShaderMaterial.new()
		_mat.resource_name = "tree_sprays"
		_mat.shader = Shader.new()
		_mat.shader.code = SHADER.replace("NEAR", NEAR)
		_mat.set_shader_parameter("spray", _sheet())
	for key: Vector2i in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _mesh
		mm.instance_count = cells[key].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j, cells[key][j][0])
			mm.set_instance_color(j, cells[key][j][1])
		var mi := MultiMeshInstance3D.new()
		mi.name = "TreeSprays_%d_%d" % [key.x, key.y]
		mi.multimesh = mm
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = GONE + CELL * 0.75
		root.add_child(mi)


## One crown's sprays, radius about 1 round its middle. A card's middle rides in CUSTOM0, for it to fold up to.
static func _crown(clumps: Array) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var tint := PackedColorArray()
	var uv := PackedVector2Array()
	var mid := PackedFloat32Array()
	var idx := PackedInt32Array()
	var n := 0
	while n < OUTER + INNER:
		var inner := n >= OUTER
		var c: Array = clumps[rng.randi() % clumps.size()]
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var p: Vector3 = c[0] + d * float(c[1]) * (rng.randf_range(0.5, 0.75) if inner else rng.randf_range(0.9, 1.14))
		if not inner and clumps.any(func(o): return p.distance_to(o[0]) < float(o[1]) * 0.86):
			continue
		n += 1
		var face := (d + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.5).normalized()
		var side := face.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
		var up := face.cross(side)
		var half := 0.22 * rng.randf_range(0.75, 1.2)
		var soft := (d * 0.6 + p.normalized() * 0.55 + Vector3(0, 0.12, 0)).normalized()
		var light := lerpf(0.34, 1.12, smoothstep(0.45, 1.0, p.length())) * lerpf(0.42, 1.0, smoothstep(-0.65, 0.4, p.y)) \
				* lerpf(0.7, 1.12, 0.5 + 0.5 * d.y) * rng.randf_range(0.84, 1.16) * (0.5 if inner else 1.0)
		var cell := Vector2(rng.randi() % 2, rng.randi() % 2) * 0.5
		for k in 4:
			var q := Vector2([0, 1, 1, 0][k], [0, 0, 1, 1][k])
			v.append(p + side * half * (q.x * 2.0 - 1.0) + up * half * (q.y * 2.0 - 1.0))
			nrm.append(soft)
			tint.append(Color(light, light, light))
			uv.append(cell + q * 0.49 + Vector2(0.005, 0.005))
			mid.append_array([p.x, p.y, p.z])
		for k: int in [0, 1, 2, 0, 2, 3]:
			idx.append(4 * (n - 1) + k)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = tint
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_CUSTOM0] = mid
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh


## Four sprays of leaves: twigs from the middle, leaves in pairs along each, every leaf its own shade.
static func _sheet() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var img := Image.create(PX * 2, PX * 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.42, 0.44, 0.38, 0.0))
	for c in 4:
		var o := Vector2(c % 2, c / 2) * PX
		for j in 17:
			var a := j * 2.39996 + rng.randf() * 0.5
			var reach := PX * rng.randf_range(0.2, 0.4)
			var bend := rng.randf_range(-0.45, 0.45)
			for i in 8:
				var u := (i + 1) / 8.0
				var w := a + bend * u
				var q := Vector2(PX, PX) * 0.5 + Vector2.from_angle(w) * reach * u
				for g: float in [-1.0, 1.0]:
					var e := Vector2.from_angle(w + g * rng.randf_range(0.7, 1.2))
					_leaf(img, o, q, e, PX * rng.randf_range(0.07, 0.11), rng.randf_range(0.36, 0.86), rng.randf_range(-0.05, 0.07))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## One pointed leaf from `q` along `e`, `l` px long, one half of it lighter (its fold).
static func _leaf(img: Image, o: Vector2, q: Vector2, e: Vector2, l: float, shade: float, warm: float) -> void:
	var m := q + e * l * 0.5
	var r := int(l * 0.5) + 1
	for y in range(maxi(1, int(m.y) - r), mini(PX - 1, int(m.y) + r + 1)):
		for x in range(maxi(1, int(m.x) - r), mini(PX - 1, int(m.x) + r + 1)):
			var p := Vector2(x + 0.5, y + 0.5) - q
			var u := p.dot(e) / l
			var t := p.cross(e)
			if u > 0.0 and u < 1.0 and absf(t) < l * 0.24 * sin(PI * pow(u, 0.8)) + 0.35:
				var s := shade * (1.12 if t > 0.0 else 0.94)
				img.set_pixel(int(o.x) + x, int(o.y) + y, Color(s * (1.0 + warm), s, s * (0.92 - warm), 1.0))
