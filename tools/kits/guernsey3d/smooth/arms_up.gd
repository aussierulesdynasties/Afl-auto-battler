extends "res://tools/kits/guernsey3d/cut_res.gd"
## Arms up: the finished cuts out for arms_up.py and back in. It changes how the cloth follows the arm and the bare
## skin beside the armhole; the cloth's shape, pattern and colours are saved again as they are.
##   godot --headless --path . --script tools/kits/guernsey3d/smooth/arms_up.gd -- out DIR CODE[,CODE...]
##   python tools/kits/guernsey3d/smooth/arms_up.py DIR CODE[,CODE...]
##   godot --headless --path . --script tools/kits/guernsey3d/smooth/arms_up.gd -- in DIR CODE[,CODE...]
## Once a cut: a second time would ease it twice, so a done cut says so (meta "arms_up") and is refused.
const CLOTH := "ARD_guernsey"
const SKIN := "ARD_skin"
const DONE := "arms_up"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var base_root: Node = (load(BASE) as PackedScene).instantiate()
	var base := _biggest(base_root)
	var ok := true
	for code in str(args[2]).split(","):
		# its own copy: Oval3D.club_body renumbers the triangles of the one it loads
		var cut := ResourceLoader.load("%s/%s.res" % [OUT_DIR, code], "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
		if cut.has_meta(DONE):
			push_error("arms_up: %s is done already" % code)
			ok = false
			continue
		ok = (_out(base, cut, str(args[1]), code) if args[0] == "out" else _in(base, cut, str(args[1]), code)) and ok
	base_root.free()
	print("ARMS_UP done" if ok else "ARMS_UP failed")
	quit(0 if ok else 1)


## The cut's own cloth points, or -1.
func _cloth(cut: ArrayMesh) -> int:
	for c in range(cut.get_surface_count()):
		if cut.surface_get_name(c) == CLOTH:
			return c
	return -1


func _bytes(v) -> PackedByteArray:
	return v.to_byte_array()


## DIR/<CODE>.json says where each array stands in DIR/<CODE>.bin.
func _out(base: ArrayMesh, cut: ArrayMesh, dir: String, code: String) -> bool:
	var body: ArrayMesh = load("res://scripts/ui/match/Oval3D.gd").club_body(base, code)
	var f := FileAccess.open("%s/%s.bin" % [dir, code], FileAccess.WRITE)
	var at := {}
	var put := func(k: String, v) -> void:
		at[k] = [f.get_position(), v.size()]
		f.store_buffer(_bytes(v))
	var shared := base.surface_get_arrays(_surface(base, CLOTH))
	var own := cut.surface_get_arrays(_cloth(cut))
	for p in [["shared_", shared], ["own_", own]]:
		put.call(p[0] + "v", p[1][Mesh.ARRAY_VERTEX])
		put.call(p[0] + "b", p[1][Mesh.ARRAY_BONES])
		put.call(p[0] + "w", p[1][Mesh.ARRAY_WEIGHTS])
	put.call("cloth_i", cut.get_meta(CLOTH + "_index"))
	var was := base.surface_get_arrays(_surface(base, SKIN))
	put.call("was_v", was[Mesh.ARRAY_VERTEX])
	put.call("was_i", was[Mesh.ARRAY_INDEX])
	var s := _surface(body, SKIN)
	var a := body.surface_get_arrays(s)
	put.call("skin_i", a[Mesh.ARRAY_INDEX])
	put.call("skin_b", a[Mesh.ARRAY_BONES])
	put.call("skin_w", a[Mesh.ARRAY_WEIGHTS])
	var all := [a]
	all.append_array(body.surface_get_blend_shape_arrays(s))
	for k in range(all.size()):
		put.call("v%d" % k, all[k][Mesh.ARRAY_VERTEX])
		put.call("n%d" % k, all[k][Mesh.ARRAY_NORMAL])
		put.call("t%d" % k, all[k][Mesh.ARRAY_TANGENT])
	var hung := [own]
	hung.append_array(cut.surface_get_blend_shape_arrays(_cloth(cut)))
	for k in range(hung.size()):
		put.call("cv%d" % k, hung[k][Mesh.ARRAY_VERTEX])
		put.call("cn%d" % k, hung[k][Mesh.ARRAY_NORMAL])
		put.call("ct%d" % k, hung[k][Mesh.ARRAY_TANGENT])
	at["shapes"] = all.size()
	FileAccess.open("%s/%s.json" % [dir, code], FileAccess.WRITE).store_string(JSON.stringify(at))
	print("%s: %d cloth points, %d skin points, %d shapes" % [
			code, own[Mesh.ARRAY_VERTEX].size(), a[Mesh.ARRAY_VERTEX].size(), all.size()])
	return true


func _in(base: ArrayMesh, cut: ArrayMesh, dir: String, code: String) -> bool:
	var body: ArrayMesh = load("res://scripts/ui/match/Oval3D.gd").club_body(base, code)
	var at: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.new.json" % [dir, code]))
	var raw := FileAccess.get_file_as_bytes("%s/%s.new.bin" % [dir, code])
	var take := func(k: String) -> PackedByteArray:
		return raw.slice(int(at[k][0]), int(at[k][0]) + int(at[k][1]))
	var out := ArrayMesh.new()
	out.blend_shape_mode = cut.blend_shape_mode
	for b in range(cut.get_blend_shape_count()):
		out.add_blend_shape(cut.get_blend_shape_name(b))
	# the skin beside the armholes, in every build
	var s := _surface(body, SKIN)
	var a := body.surface_get_arrays(s)
	var shapes := body.surface_get_blend_shape_arrays(s)
	var place := PackedFloat32Array()
	if a[Mesh.ARRAY_CUSTOM3] != null:
		place = a[Mesh.ARRAY_CUSTOM3]
		a[Mesh.ARRAY_CUSTOM3] = null
	_lay(a, shapes, take, "")
	a[Mesh.ARRAY_BONES] = (take.call("skin_b") as PackedByteArray).to_int32_array()
	a[Mesh.ARRAY_WEIGHTS] = (take.call("skin_w") as PackedByteArray).to_float32_array()
	_store(out, body, base, SKIN, code, a, shapes, place)
	# the cloth: its hold on the bones, and the neck where it lay on the step
	var c := _cloth(cut)
	var ca := cut.surface_get_arrays(c)
	ca[Mesh.ARRAY_BONES] = (take.call("own_b") as PackedByteArray).to_int32_array()
	ca[Mesh.ARRAY_WEIGHTS] = (take.call("own_w") as PackedByteArray).to_float32_array()
	var hung := cut.surface_get_blend_shape_arrays(c)
	_lay(ca, hung, take, "c")
	out.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, ca, hung, {}, _custom_format(cut, c))
	out.surface_set_name(out.get_surface_count() - 1, CLOTH)
	for m in cut.get_meta_list():
		if not str(m).begins_with(SKIN):
			out.set_meta(m, cut.get_meta(m))
	out.set_meta(DONE, 1)
	var path := "%s/%s.res" % [OUT_DIR, code]
	var err := ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
	print("saved %s (%d)" % [path, err])
	return err == OK


## The points arms_up.py laid anew (its arrays named p + v, n, t and the build's number), at rest (a) and in every build.
func _lay(a: Array, shapes: Array, take: Callable, p: String) -> void:
	var rows := (take.call(p + "rows") as PackedByteArray).to_int32_array()
	for k in range(shapes.size() + 1):
		var to: Array = a if k == 0 else shapes[k - 1]
		var v: PackedVector3Array = to[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = to[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = to[Mesh.ARRAY_TANGENT]
		var nv := (take.call(p + "v%d" % k) as PackedByteArray).to_vector3_array()
		var nn := (take.call(p + "n%d" % k) as PackedByteArray).to_vector3_array()
		var nt := (take.call(p + "t%d" % k) as PackedByteArray).to_float32_array()
		for i in range(rows.size()):
			v[rows[i]] = nv[i]
			n[rows[i]] = nn[i]
			for j in range(4):
				t[rows[i] * 4 + j] = nt[i * 4 + j]
		to[Mesh.ARRAY_VERTEX] = v
		to[Mesh.ARRAY_NORMAL] = n
		to[Mesh.ARRAY_TANGENT] = t
