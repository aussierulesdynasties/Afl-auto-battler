extends SceneTree
## The test session's safety guard (intake:testing-setup). tools/run_tests.sh starts it once,
## before the first suite, with the same environment the suites get:
##   TEST_RUN_DATA=<this run's own data folder> godot --headless --path . --script tests/safety_guard.gd
## It reads the settings the suites will really run with and stops the run when any place a
## test could reach is not local or not this run's own:
##   - ground packs: GroundPacks.base_url(), the one download host in the game's code. It must
##     be "" (no res://ground_packs.json: a source checkout) or a loopback host, as the local
##     server tools/check_ground_packs.sh starts;
##   - storage: OS.get_user_data_dir(), where saves, settings and fetched packs go. It must lie
##     inside TEST_RUN_DATA, so a run never writes into the folder the game itself and every
##     other checkout use (F-059).
## Anything unknown, unset or unreadable stops the run: the guard fails closed.
## Prints "Safety guard: ok (...)" and quits 0, or one "Safety guard: STOP: <why>" line per
## problem and quits 1. tools/test_safety_guard.sh proves both ways.

const LOOPBACK := ["localhost", "127.0.0.1", "::1"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var stops: Array[String] = []
	var host := _ground_pack_host(stops)
	var data := _user_data(stops)
	if stops.is_empty():
		print("Safety guard: ok (ground packs: %s; user data: %s)" % [host, data])
		quit(0)
		return
	for why in stops:
		print("Safety guard: STOP: %s" % why)
	quit(1)


## The ground-pack download host: "none" when the build lists no packs; a STOP when it is not
## loopback.
func _ground_pack_host(stops: Array[String]) -> String:
	var gp = load("res://scripts/ui/match/GroundPacks.gd")
	if gp == null:
		stops.append("ground packs: scripts/ui/match/GroundPacks.gd did not load, so its host is unknown")
		return "unknown"
	var url: String = str(gp.base_url())
	if url == "":
		return "none"
	var host := url_host(url)
	if host == "":
		stops.append("ground packs: the download url %s is not http(s) with a host" % url)
	elif not is_loopback(host):
		stops.append("ground packs: the download host %s is not this machine (res://ground_packs.json url %s)" % [host, url])
	return host


## The user data folder; a STOP when it is not inside TEST_RUN_DATA.
func _user_data(stops: Array[String]) -> String:
	var data := norm_path(OS.get_user_data_dir())
	var root_dir := norm_path(OS.get_environment("TEST_RUN_DATA"))
	if root_dir == "":
		stops.append("user data: TEST_RUN_DATA is not set, so this run's own data folder is unknown (Godot would use %s)" % data)
	elif not data.begins_with(root_dir + "/"):
		stops.append("user data: %s is not inside this run's folder %s, so saves would land in a shared folder" % [data, root_dir])
	return data


## The host of an http(s) url, without port or brackets; "" for any other url.
static func url_host(url: String) -> String:
	var lower := url.strip_edges().to_lower()
	var rest := ""
	if lower.begins_with("http://"):
		rest = lower.substr(7)
	elif lower.begins_with("https://"):
		rest = lower.substr(8)
	else:
		return ""
	var host := rest.get_slice("/", 0)
	if host.contains("@"):
		host = host.get_slice("@", host.get_slice_count("@") - 1)
	if host.begins_with("["):
		return host.substr(1, host.find("]") - 1)
	return host.get_slice(":", 0)


## True for localhost, ::1 and any 127.x.x.x address.
static func is_loopback(host: String) -> bool:
	return host in LOOPBACK or host.begins_with("127.")


## Forward slashes, no trailing slash, lower case on Windows (its paths ignore case).
static func norm_path(p: String) -> String:
	var out := p.strip_edges().replace("\\", "/").trim_suffix("/")
	return out.to_lower() if OS.get_name() == "Windows" else out
