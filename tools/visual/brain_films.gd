extends SceneTree
## On the measuring branch only, never merged: films the ball-ups of tools/visual/brain_films.txt, one a line
## (HOME|AWAY|GROUND|SEED|tag|watch, and with a trial its settings after one more |: TAPDEG=3 TAPWAYS=all), each with tools/brain/film_brain_centre.gd in a Godot of its own on this display, at 30
## pictures a second (real pace), its first picture held for 2.5 s and its last for 3.5 (frames/ then keeps the ten a second the world
## logs, frame_NNNN.png a tenth of a second each); then all of them one after another in all.mp4.
##   -- LINES --out DIR   (LINES: "all", or line numbers with commas; the Capture workflow adds --out)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := args[args.find("--out") + 1]
	DirAccess.make_dir_recursive_absolute(out)
	var bad := 0
	var n := 0
	var joined := ""
	for line in FileAccess.get_file_as_string("res://tools/visual/brain_films.txt").split("\n", false):
		n += 1
		if args[0] != "all" and not str(n) in args[0].split(","):
			continue
		var f: PackedStringArray = line.strip_edges().split("|")
		var name := "%02d_%s_%s_%s" % [n, f[0], f[1], f[3]]
		for key in ["TAPDEG", "TAPWAYS"]:
			OS.set_environment(key, "")
		if f.size() > 6:
			for kv in f[6].split(" ", false):
				OS.set_environment(kv.get_slice("=", 0), kv.get_slice("=", 1))
			name += "_deg" + OS.get_environment("TAPDEG")
		var to := out.path_join(name)
		var cmd := ["--path", ".", "--rendering-method", "gl_compatibility", "--script", "tools/brain/film_brain_centre.gd", "--",
				f[0], f[1], f[2], f[3], to, "smooth=3"]
		if f[4] != "":
			cmd.append("tag=" + f[4])
		if f[5] != "":
			cmd.append("watch=" + f[5])
		var said: Array = []
		var code := OS.execute(OS.get_executable_path(), cmd, said, true)
		var text := "".join(PackedStringArray(said))
		for l in text.split("\n"):
			if l.begins_with("FILM") or l.begins_with("PLAYED") or l.begins_with("ABOVE"):
				print(l)
		print("film ", name, " exit ", code)
		if code != 0:
			bad += 1
			print(text.right(3000))
			continue
		said = []
		code = OS.execute("ffmpeg", ["-loglevel", "error", "-y", "-framerate", "30", "-i", to.path_join("frames/frame_%04d.png"),
				"-vf", "scale=trunc(iw/2)*2:trunc(ih/2)*2,tpad=start_mode=clone:start_duration=2.5:stop_mode=clone:stop_duration=3.5", "-c:v", "libx264", "-crf", "16",
				"-pix_fmt", "yuv420p", to + ".mp4"], said, true)
		print("mp4 ", name, " exit ", code, " ", "".join(PackedStringArray(said)))
		bad += int(code != 0)
		joined += "file '%s.mp4'\n" % name
		# The check sheets go by a picture a tenth of a second: the first, and then each third.
		var frames := DirAccess.open(to.path_join("frames"))
		for png in frames.get_files():
			var at := int(png.trim_prefix("frame_").trim_suffix(".png"))
			if at % 3 != 0:
				frames.remove(png)
			elif at > 0:
				frames.rename(png, "frame_%04d.tmp" % (at / 3))
		for png in frames.get_files():
			if png.ends_with(".tmp"):
				frames.rename(png, png.trim_suffix(".tmp") + ".png")
	var list := FileAccess.open(out.path_join("list.txt"), FileAccess.WRITE)
	list.store_string(joined)
	list.close()
	var said2: Array = []
	var code2 := OS.execute("ffmpeg", ["-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", out.path_join("list.txt"),
			"-c", "copy", out.path_join("all.mp4")], said2, true)
	print("all.mp4 exit ", code2, " ", "".join(PackedStringArray(said2)))
	quit(mini(bad + int(code2 != 0), 1))
