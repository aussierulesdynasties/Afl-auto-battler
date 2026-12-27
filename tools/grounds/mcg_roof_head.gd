extends SceneTree
## MCG only, run after tools/grounds/seat_check.gd (owner: the MCG stands; ground orchestrator ruling, 14 Dec 2026).
## What it adds to the shared seat rule (tools/grounds/seat_rule.gd): no MCG seat keeps a ROOF less than HEADROOM (2 m,
## the shared rule's own) above its tread. Why the shared rule cannot see it: the shared rule looks for a seat's floor
## from 0.25 m over the seat, so where a roof underside comes closer than that (the Warne Stand's top corner, 0.21 m) it
## takes the roof for the floor, finds nothing above, and keeps the seat. Here the tread is looked for from just over the
## seat (0.05 m) among every mesh but the roof's, and the headroom over it among the roof's meshes only. Changing the
## shared rule instead flags 179 seats on 6 other grounds, so it stays as it is.
## HOLD (mcg_roof_hold.txt, read by default): seats kept whatever the roof. The MCC bank's top row (bearing 341-15,
## 141 seats, roof 0.20-0.40 m over the tread) is held, ruled later: no photo or match camera sees that row, and whether
## the row or the roof is wrong is not settled.
## Order after a rebuilt MCG is copied in: seat_check.gd -- --write mcg, this -- --write, seat_check.gd -- --write mcg
## again until both take nothing out. Seats and their legs (legs_*.bin, matched by origin) leave together.
##   godot --headless --path . --script tools/grounds/mcg_roof_head.gd -- [--write] [--out=FILE] [--meshes=roof,...]
##         [--hold=FILE | --hold=]
## Without --write it only reports. --out lists each seat it would take out: "file idx x y z b bearing tread drop roof clear".
const HEADROOM := 2.0
const LOOK_DOWN := 6.0
const HOLD_FILE := "res://tools/grounds/mcg_roof_hold.txt"
var floor_tms := []
var roof_tms := []


func _ray(tms: Array, a: Vector3, b: Vector3):
	var best = null
	var bd := INF
	for t in tms:
		if not (t[3] as AABB).grow(0.05).intersects_segment(a, b):
			continue
		var h: Dictionary = (t[2] as TriangleMesh).intersect_segment(t[1] * a, t[1] * b)
		if h.is_empty():
			continue
		var p: Vector3 = t[0] * Vector3(h["position"])
		if a.distance_to(p) < bd:
			bd = a.distance_to(p)
			best = p
	return best


func _init():
	var args := OS.get_cmdline_user_args()
	var write := args.has("--write")
	var out_path := ""
	var roof_names := ["roof"]
	var hold_path := HOLD_FILE
	for a in args:
		if a.begins_with("--meshes="):
			roof_names = Array(a.trim_prefix("--meshes=").split(","))
		elif a.begins_with("--hold="):
			hold_path = a.trim_prefix("--hold=")
		elif a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
	# Held seats by origin in millimetres, "x y z" per line; lines starting with # are notes.
	var hold := {}
	if hold_path != "":
		for ln in FileAccess.get_file_as_string(hold_path).split("\n", false):
			if ln.begins_with("#"):
				continue
			var q := ln.split(" ", false)
			if q.size() == 3:
				hold[Vector3i(int(q[0]), int(q[1]), int(q[2]))] = true
	var dir := GroundModels.DIR + "mcg/"
	var model := Node3D.new()
	root.add_child(model)
	for path in GroundModels.files("mcg", dir):
		var m := GroundModels.load_glb(path)
		if m != null:
			model.add_child(m)
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var tm := mi.mesh.generate_triangle_mesh()
		if tm == null:
			continue
		# The model's own metres (the seat files' frame): compose the local transforms up to the model root.
		var xf := mi.transform
		var n: Node = mi.get_parent()
		while n != null and n != model:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var e := [xf, xf.affine_inverse(), tm, xf * mi.get_aabb()]
		if roof_names.has(String(mi.name)):
			roof_tms.append(e)
		else:
			floor_tms.append(e)
	if roof_tms.is_empty():
		push_error("mcg_roof_head: no roof mesh named %s in the MCG model" % [roof_names])
		quit(1)
		return
	var mid := Vector3.ZERO
	var pts := GroundModels.seat_points("mcg")
	for q in pts:
		mid += q
	mid = mid / maxf(1.0, pts.size())
	mid.y = 0.0
	var out: FileAccess = FileAccess.open(out_path, FileAccess.WRITE) if out_path != "" else null
	var gone := {}
	var total := 0
	var n_out := 0
	var n_held := 0
	for f in Array(DirAccess.get_files_at(dir)).filter(func(x): return x.begins_with("seats_") and x.ends_with(".bin")):
		var buf := FileAccess.get_file_as_bytes(dir + f).to_float32_array()
		var kept := PackedFloat32Array()
		for i in range(0, buf.size() - 11, 12):
			total += 1
			var t := Transform3D(Basis(Vector3(buf[i], buf[i + 4], buf[i + 8]), Vector3(buf[i + 1], buf[i + 5], buf[i + 9]),
				Vector3(buf[i + 2], buf[i + 6], buf[i + 10])), Vector3(buf[i + 3], buf[i + 7], buf[i + 11]))
			var p := t * mid
			var fl = _ray(floor_tms, p + Vector3(0, 0.05, 0), p - Vector3(0, LOOK_DOWN, 0))
			var base: float = p.y - 0.43 if fl == null else float(fl.y)
			var up = _ray(roof_tms, Vector3(p.x, base + 0.05, p.z), Vector3(p.x, base + HEADROOM + 0.05, p.z))
			var okey := Vector3i(roundi(buf[i + 3] * 1000.0), roundi(buf[i + 7] * 1000.0), roundi(buf[i + 11] * 1000.0))
			if up == null or float(up.y) - base >= HEADROOM:
				kept.append_array(buf.slice(i, i + 12))
				continue
			if hold.has(okey):
				n_held += 1
				kept.append_array(buf.slice(i, i + 12))
				continue
			n_out += 1
			gone[okey] = true
			if out != null:
				out.store_line("%s %d %.2f %.2f %.2f b %.2f tread %s roof %.2f" % [f, i / 12, p.x, p.y, p.z,
					fposmod(rad_to_deg(atan2(p.x, -p.z)), 360.0), "none" if fl == null else "%.2f" % (p.y - base), float(up.y) - base])
		if write and kept.size() != buf.size():
			var fh := FileAccess.open(ProjectSettings.globalize_path(dir + f), FileAccess.WRITE)
			fh.store_buffer(kept.to_byte_array())
			fh.close()
	if write and not gone.is_empty():
		for f in Array(DirAccess.get_files_at(dir)).filter(func(x): return x.begins_with("legs_") and x.ends_with(".bin")):
			var lb := FileAccess.get_file_as_bytes(dir + f).to_float32_array()
			var lk := PackedFloat32Array()
			for i in range(0, lb.size() - 11, 12):
				if not gone.has(Vector3i(roundi(lb[i + 3] * 1000.0), roundi(lb[i + 7] * 1000.0), roundi(lb[i + 11] * 1000.0))):
					lk.append_array(lb.slice(i, i + 12))
			if lk.size() != lb.size():
				var lh := FileAccess.open(ProjectSettings.globalize_path(dir + f), FileAccess.WRITE)
				lh.store_buffer(lk.to_byte_array())
				lh.close()
	if out != null:
		out.close()
	print("MCG ROOF HEADROOM: %d seats, %d with the roof under %.1f m over the tread%s, %d held (%s)" % [total, n_out,
		HEADROOM, " taken out" if write else "", n_held, hold_path])
	quit()
