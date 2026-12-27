extends SceneTree
## Writes each club's body (Oval3D.club_body) as raw arrays for the scripts here: OUTDIR/<CODE>_cut.json and .bin.
##   godot --headless --path . --script tools/kits/guernsey3d/smooth/dump_body.gd -- OUTDIR CODE[,CODE...] [done]
## CODE BASE: the uncut body. done: also the finished mesh (_done), with the game's own edges on it.
func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := str(args[0])
	DirAccess.make_dir_recursive_absolute(out)
	var O = load("res://scripts/ui/match/Oval3D.gd")
	var model: Node = (load("res://assets/oval3d/player_mh.glb") as PackedScene).instantiate()
	var big: MeshInstance3D = null
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if big == null or (mi as MeshInstance3D).mesh.get_surface_count() > big.mesh.get_surface_count():
			big = mi
	var skel: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var bones := []
	for b in range(skel.get_bone_count()):
		var r := skel.get_bone_global_rest(b)
		bones.append([skel.get_bone_name(b), skel.get_bone_parent(b), r.origin.x, r.origin.y, r.origin.z])
	var binds := []
	for i in range(big.skin.get_bind_count()):
		binds.append(big.skin.get_bind_name(i) if big.skin.get_bind_name(i) != "" else skel.get_bone_name(big.skin.get_bind_bone(i)))
	for club in str(args[1]).split(","):
		var stages := {"cut": O.club_body(big.mesh, "" if club == "BASE" else club)}
		if args.size() > 2:
			stages["done"] = O._kit_edges(O._skull(stages["cut"]))
		for st in stages:
			var am: ArrayMesh = stages[st]
			var meta := {"bones": bones, "binds": binds, "surfaces": [], "shapes": []}
			for b in range(am.get_blend_shape_count()):
				meta["shapes"].append(str(am.get_blend_shape_name(b)))
			var f := FileAccess.open("%s/%s_%s.bin" % [out, club, st], FileAccess.WRITE)
			for s in range(am.get_surface_count()):
				var a := am.surface_get_arrays(s)
				var chans := []
				for t in range(Mesh.ARRAY_MAX):
					if a[t] == null:
						continue
					var by: PackedByteArray = a[t].to_byte_array()
					chans.append([t, f.get_position(), by.size()])
					f.store_buffer(by)
				var bs := am.surface_get_blend_shape_arrays(s)
				var sh := []
				for b in bs:
					var by: PackedByteArray = b[Mesh.ARRAY_VERTEX].to_byte_array()
					sh.append([f.get_position(), by.size()])
					f.store_buffer(by)
				meta["surfaces"].append({"name": O._surface_name(am, s), "n": (a[0] as PackedVector3Array).size(), "chans": chans, "shapes": sh, "format": am.surface_get_format(s)})
			f.close()
			var j := FileAccess.open("%s/%s_%s.json" % [out, club, st], FileAccess.WRITE)
			j.store_string(JSON.stringify(meta))
			j.close()
	print("DUMP done")
	quit()
