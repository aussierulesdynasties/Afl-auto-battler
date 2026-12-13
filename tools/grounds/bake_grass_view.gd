extends SceneTree
## How much open grass a face turned down sees, through a ground's stands (row 202, 13 Dec 2026). The sky's light map
## puts sunlit grass below every face's horizon, so a slab's underside took the grass's whole bounce though the seats
## below it hide nearly all of it (the Warne slab's underside read 6x the photo against its beam). This bakes, on a grid
## over the ground model in world metres, the share of a down-facing face's light that comes from the turf it can see:
## cosine-weighted rays over the lower half, each counted when it reaches the turf (y = 0 inside the fence) without
## hitting the model. The stand shader (oval3d_stand.gdshader, grass_view) gives the rest of that light the stands' own.
## Only cells holding a face turned down (and their neighbours) are cast; every other cell is open (1).
##   godot --headless --path . --script tools/grounds/bake_grass_view.gd -- "Ground name" [cell metres] [rays]
## Writes assets/grounds/<slug>/<slug>_grass_view.bin (the model's hash, the grid's place and size, then a byte a cell), a
## ground file: publish it with tools/ground_assets.sh (docs/GROUND_ASSETS.md). Bake again whenever the model changes:
## tests/run_grass_view_tests.gd fails on a grid baked for another model.

const FENCE_MARGIN := 10.0   # the turf runs this far past the boundary line to the fence (metres)
const BOWL_RADIUS := 260.0   # faces further out than this from the centre spot are not the stands (metres)
const BOWL_TOP := 120.0      # nor faces higher than this


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var g := args[0] if args.size() > 0 else "MCG"
	var cell := float(args[1]) if args.size() > 1 else 2.0
	var nrays := int(args[2]) if args.size() > 2 else 32
	var slug := GroundModels.slug_for(g)
	var res := {"events": [], "venue": g, "home": "WCE", "away": "FRE", "label": "Round 12"}
	var d = load("res://scripts/ui/match/MatchDirector.gd").new()
	d.setup(res, res["events"])
	var oval = load("res://scripts/ui/match/Oval3D.gd").new()
	oval.ground = g
	root.add_child(oval)
	oval.build(d, "WCE", "FRE")
	oval.set_process(false)
	for i in 5:
		await process_frame
	var gnode: Node3D = oval.get_node_or_null("Ground")
	if gnode == null:
		push_error("no ground model for " + g)
		quit(1)
		return
	var t0 := Time.get_ticks_msec()
	# colliders for the model's meshes, and the cells that hold a face turned down
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var down_box: Array[AABB] = []
	var tris := 0
	var ndown := 0
	for mi in gnode.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		# the land round a ground lies outside the fence (Oval3DTurf.light_stands leaves it as it is too)
		if m.mesh == null or not m.is_visible_in_tree() or m.has_meta("open_ground"):
			continue
		var shape := m.mesh.create_trimesh_shape()
		if shape == null:
			continue
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		m.add_child(body)
		var xf := m.global_transform
		var f := shape.get_faces()
		tris += f.size() / 3
		for i in range(0, f.size(), 3):
			var a := xf * f[i]
			var b := xf * f[i + 1]
			var c := xf * f[i + 2]
			var tb := AABB(a, Vector3.ZERO).expand(b).expand(c)
			# only the bowl: horizon cards and far city meshes reach kilometres out and see no turf
			var mid := tb.get_center()
			if Vector2(mid.x, mid.z).length() > BOWL_RADIUS or mid.y > BOWL_TOP or mid.y < 0.05:
				continue
			var n := (b - a).cross(c - a)
			if n.length() < 1e-6:
				continue
			n = n.normalized()
			# a face can be drawn from either side, so one turned down either way round counts
			if absf(n.y) < 0.2:
				continue
			ndown += 1
			lo = lo.min(tb.position)
			hi = hi.max(tb.end)
			down_box.append(tb.grow(cell))
	lo = lo.floor() - Vector3.ONE * cell
	hi = hi.ceil() + Vector3.ONE * cell
	lo.y = maxf(lo.y, 0.0)
	var dims := Vector3i(((hi - lo) / cell).ceil()) + Vector3i.ONE
	print("model %s triangles %d, %d turned down or up in the bowl; box %s .. %s cells %s (%d), %.1f s" % [slug, tris,
			ndown, lo, hi, dims, dims.x * dims.y * dims.z, (Time.get_ticks_msec() - t0) / 1000.0])
	# every cell a face's box (grown by a cell) touches
	var want := PackedByteArray()
	want.resize(dims.x * dims.y * dims.z)
	for tb in down_box:
		var c0 := Vector3i(((tb.position - lo) / cell).floor()).max(Vector3i.ZERO)
		var c1 := Vector3i(((tb.end - lo) / cell).floor()).min(dims - Vector3i.ONE)
		for iy in range(c0.y, c1.y + 1):
			for iz in range(c0.z, c1.z + 1):
				var row := (iy * dims.z + iz) * dims.x
				for ix in range(c0.x, c1.x + 1):
					want[row + ix] = 1
	var todo := 0
	for b in want:
		todo += b
	for i in 3:
		await physics_frame
	var space := root.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.hit_back_faces = true
	q.hit_from_inside = true
	# cosine-weighted directions over the lower half, stratified (rings x bearings), turned a little per ring
	var dirs: Array[Vector3] = []
	var rings := maxi(int(round(sqrt(nrays / 2.0))), 1)
	var per := maxi(nrays / rings, 1)
	for ri in rings:
		for ai in per:
			var u := (ri + 0.5) / rings
			var r := sqrt(u)
			var az := TAU * (ai + 0.5 * (ri % 2)) / per
			dirs.append(Vector3(r * cos(az), -sqrt(1.0 - u), r * sin(az)))
	var hl := MatchMotion.HALF_LEN + FENCE_MARGIN
	var hw := MatchMotion.HALF_WID + FENCE_MARGIN
	var vals := PackedByteArray()
	vals.resize(dims.x * dims.y * dims.z)
	vals.fill(255)
	var done := 0
	var t1 := Time.get_ticks_msec()
	for iy in dims.y:
		for iz in dims.z:
			for ix in dims.x:
				var k := (iy * dims.z + iz) * dims.x + ix
				if want[k] == 0:
					continue
				var o := lo + (Vector3(ix, iy, iz) + Vector3.ONE * 0.5) * cell
				if o.y <= 0.05:
					continue
				var seen := 0
				for dv in dirs:
					var t := -(o.y - 0.1) / dv.y   # to just above the turf, clear of a model's own grass sheet
					var e := o + dv * t
					if pow(e.x / hl, 2) + pow(e.z / hw, 2) > 1.0:
						continue
					q.from = o
					q.to = e
					if space.intersect_ray(q).is_empty():
						seen += 1
				vals[k] = int(round(255.0 * seen / dirs.size()))
				done += 1
				if done % 5000 == 0:
					print("%d / %d cells, %.0f s" % [done, todo, (Time.get_ticks_msec() - t1) / 1000.0])
	print("cast %d cells x %d rays in %.1f s" % [done, dirs.size(), (Time.get_ticks_msec() - t1) / 1000.0])
	# the file (Oval3DTurf.read_grass_view reads it): GRASS_VIEW_MAGIC and the hash of the model it was baked from (a test
	# fails when the model changes and the grid is not baked again), origin x, y, z and cell (float32), cells across x, up y
	# and along z (int32), the rays a cell, then the cells (x fastest, then z, then y) packed with zstd
	var turf_script: Script = load("res://scripts/ui/match/Oval3DTurf.gd")
	var model_hash: String = turf_script.call("grass_view_model_hash", slug)
	var head := PackedByteArray(turf_script.get_script_constant_map()["GRASS_VIEW_MAGIC"])
	head.append_array(model_hash.hex_decode())
	head.append_array(PackedFloat32Array([lo.x, lo.y, lo.z, cell]).to_byte_array())
	head.append_array(PackedInt32Array([dims.x, dims.y, dims.z, dirs.size()]).to_byte_array())
	head.append_array(vals.compress(FileAccess.COMPRESSION_ZSTD))
	var path := "res://assets/grounds/%s/%s_grass_view.bin" % [slug, slug]
	var fa := FileAccess.open(path, FileAccess.WRITE)
	var err := FileAccess.get_open_error()
	if fa != null:
		fa.store_buffer(head)
		fa.close()
	var lows := 0
	for i in vals.size():
		if want[i] == 1 and vals[i] < 64:
			lows += 1
	print("saved %s err %d, %d bytes: %d cells cast, %d see under a quarter of the turf, model %s, total %.1f s" % [path,
			err, head.size(), done, lows, model_hash.left(12), (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0)
