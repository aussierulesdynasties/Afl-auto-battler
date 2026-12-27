extends "res://tools/kits/guernsey3d/cut_res.gd"
## Writes armhole.py's new cuts (INDIR/<CODE>.json and .bin) to assets/oval3d/cuts/<CODE>.res (private, never git add).
##   godot --headless --path . --script tools/kits/guernsey3d/smooth/write_cut.gd -- INDIR CODE[,CODE...]
func _initialize() -> void:
	_go.call_deferred()

func _arr(raw: PackedByteArray, at: Array, kind: String):
	var b := raw.slice(int(at[0]), int(at[0]) + int(at[1]))
	return b.to_int32_array() if kind == "i" else b.to_float32_array()

func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(f.size() / 3)
	for i in range(o.size()):
		o[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return o

func _v2(f: PackedFloat32Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	o.resize(f.size() / 2)
	for i in range(o.size()):
		o[i] = Vector2(f[i * 2], f[i * 2 + 1])
	return o

func _go() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var dir := str(args[0])
	var O = load("res://scripts/ui/match/Oval3D.gd")
	var base_root: Node = (load(BASE) as PackedScene).instantiate()
	var base := _biggest(base_root)
	for code in str(args[1]).split(","):
		var body: ArrayMesh = O.club_body(base, code)
		var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [dir, code]))
		var raw := FileAccess.get_file_as_bytes("%s/%s.bin" % [dir, code])
		var out := ArrayMesh.new()
		out.blend_shape_mode = body.blend_shape_mode
		for b in range(body.get_blend_shape_count()):
			out.add_blend_shape(body.get_blend_shape_name(b))
		var gs := _surface(body, "ARD_guernsey")
		var ks := _surface(body, "ARD_skin")
		var gsh := body.surface_get_blend_shape_arrays(gs)
		var ksh := body.surface_get_blend_shape_arrays(ks)
		# The cloth as fit.py hangs it, build by build (a normal of nothing: the cut's own).
		var fit_v := _v3(_arr(raw, head["fit"][0], "f"))
		var fit_n := _v3(_arr(raw, head["fit"][1], "f"))
		for b in range(gsh.size()):
			var nc := fit_v.size() / gsh.size()
			var was: PackedVector3Array = gsh[b][Mesh.ARRAY_NORMAL]
			for i in range(nc):
				if fit_n[b * nc + i] != Vector3.ZERO:
					was[i] = fit_n[b * nc + i]
			gsh[b][Mesh.ARRAY_VERTEX] = fit_v.slice(b * nc, (b + 1) * nc)
			gsh[b][Mesh.ARRAY_NORMAL] = was
		for sf in head["surfaces"]:
			var n := int(sf["n"])
			var ng := int(sf["ng"])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = _v3(_arr(raw, sf["v"], "f"))
			a[Mesh.ARRAY_NORMAL] = _v3(_arr(raw, sf["nrm"], "f"))
			a[Mesh.ARRAY_TANGENT] = _arr(raw, sf["tan"], "f")
			var cf: PackedFloat32Array = _arr(raw, sf["col"], "f")
			var col := PackedColorArray()
			col.resize(n)
			for i in range(n):
				col[i] = Color(cf[i * 4], cf[i * 4 + 1], cf[i * 4 + 2], cf[i * 4 + 3])
			a[Mesh.ARRAY_COLOR] = col
			a[Mesh.ARRAY_TEX_UV] = _v2(_arr(raw, sf["uv"], "f"))
			a[Mesh.ARRAY_TEX_UV2] = _v2(_arr(raw, sf["uv2"], "f"))
			a[Mesh.ARRAY_CUSTOM0] = _arr(raw, sf["c0"], "f")
			a[Mesh.ARRAY_BONES] = _arr(raw, sf["bones"], "i")
			a[Mesh.ARRAY_WEIGHTS] = _arr(raw, sf["w"], "f")
			a[Mesh.ARRAY_INDEX] = _arr(raw, sf["idx"], "i")
			var off := _v3(_arr(raw, sf["off"], "f"))
			var ptr: PackedInt32Array = _arr(raw, sf["ptr"], "i")
			var si: PackedInt32Array = _arr(raw, sf["si"], "i")
			var sw: PackedFloat32Array = _arr(raw, sf["sw"], "f")
			var shapes: Array[Array] = []
			for b in range(gsh.size()):
				var gb: Array = gsh[b]
				var kb: Array = ksh[b]
				var r := []
				r.resize(Mesh.ARRAY_MAX)
				var pv := PackedVector3Array()
				var pn := PackedVector3Array()
				var pt := PackedFloat32Array()
				pv.resize(n)
				pn.resize(n)
				pt.resize(n * 4)
				var gv: PackedVector3Array = gb[Mesh.ARRAY_VERTEX]
				var kv: PackedVector3Array = kb[Mesh.ARRAY_VERTEX]
				var gn: PackedVector3Array = gb[Mesh.ARRAY_NORMAL]
				var kn: PackedVector3Array = kb[Mesh.ARRAY_NORMAL]
				var gt: PackedFloat32Array = gb[Mesh.ARRAY_TANGENT]
				var kt: PackedFloat32Array = kb[Mesh.ARRAY_TANGENT]
				for i in range(n):
					var p := Vector3.ZERO
					var q := Vector3.ZERO
					var t := Vector3.ZERO
					var tw := 1.0
					for j in range(ptr[i], ptr[i + 1]):
						var s := si[j]
						var x := sw[j]
						if s < ng:
							p += gv[s] * x
							q += gn[s] * x
							t += Vector3(gt[s * 4], gt[s * 4 + 1], gt[s * 4 + 2]) * x
							tw = gt[s * 4 + 3]
						else:
							s -= ng
							p += kv[s] * x
							q += kn[s] * x
							t += Vector3(kt[s * 4], kt[s * 4 + 1], kt[s * 4 + 2]) * x
							tw = kt[s * 4 + 3]
					pv[i] = p + off[i]
					pn[i] = q.normalized()
					t = t.normalized()
					pt[i * 4] = t.x
					pt[i * 4 + 1] = t.y
					pt[i * 4 + 2] = t.z
					pt[i * 4 + 3] = tw
				r[Mesh.ARRAY_VERTEX] = pv
				r[Mesh.ARRAY_NORMAL] = pn
				r[Mesh.ARRAY_TANGENT] = pt
				shapes.append(r)
			var place := PackedFloat32Array()
			if sf.has("c3"):
				place = _arr(raw, sf["c3"], "f")
			_store(out, body, base, str(sf["name"]), code, a, shapes, place)
		var path := "%s/%s.res" % [OUT_DIR, code]
		print("wrote ", path, " ", ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS))
	print("CUTRES done")
	quit()
