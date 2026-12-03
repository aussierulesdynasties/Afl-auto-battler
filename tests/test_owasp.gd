extends RefCounted
## The OWASP Top 10 (2025) pass, no career played. Run through tests/run_owasp_tests.gd.
##
## A known bug comes in two: the _current test pins what the code does today,
## and its _intended twin is a strict expected-fail: it prints a SKIP line while
## the bug stands and fails, by finding id, once the fix lands (then delete the
## _current test and keep the _intended one as a plain check).

const Ran := preload("res://tests/functions_ran.gd")

var failures: Array[String] = []
var checks := 0

const SUITE_SEED := 2027
const FIXTURE := "res://tests/fixtures/career_v4_2026-11-26.save.gz"
const SAVE_AT := "user://owasp_career.save"
const SCRATCH := "user://owasp_scratch.bin"
const SETTINGS_AT := "user://owasp_settings.cfg"
const PACK_SLUG := "zzowasp"
const BUILD_FILE := "res://data/difficulty_dials.json"

const TEXT_SAMPLE := "Tom [b]Hawk[/b] [url=x]y[/url] [color=red]z ]end"
const ID_SAMPLE := "7]x[/url][u]y[/u][url=player:8"
const VALUE_SAMPLE := "Object(RefCounted,\"script\":null)"
const BIG_STEP := 64 * 1024 * 1024


func run() -> void:
	failures.clear()
	checks = 0
	GameDB.reload()
	GameState.replay_seed = SUITE_SEED
	# A02 Security misconfiguration
	_t("_test_shipped_presets_leave_out_docs_tools_tests")
	_t("_test_probe_preset_is_not_shipped")
	_t("_test_presets_hold_no_signing_secret")
	_t("_test_android_asks_only_for_vibrate")
	_t("_test_web_head_runs_no_dynamic_code")
	# A09 Logging and alerting
	_t("_test_problem_report_holds_no_device_paths")
	# A05 Injection (BBCode markup)
	_t("_test_name_link_text_stays_plain")
	_t("_test_name_ink_text_stays_plain")
	_t("_test_trait_link_text_stays_plain")
	_t("_test_club_link_name_stays_plain")
	_t("_test_club_page_text_stays_plain")
	_t("_test_link_target_markup_current")
	_t("_test_link_target_markup_intended")
	# A06 Insecure design
	_t("_test_forge_club_refuses_bad_specs")
	_t("_test_forge_player_refuses_bad_specs")
	# A08 Software and data integrity
	_t("_test_backup_with_object_is_refused")
	_t("_test_packed_backup_with_object_is_refused")
	_t("_test_settings_value_type_current")
	_t("_test_settings_value_type_intended")
	_t("_test_pack_download_refuses_failed_request")
	_t("_test_pack_download_refuses_wrong_size")
	_t("_test_pack_download_refuses_wrong_hash")
	_t("_test_cached_pack_loads_without_rehash")
	_t("_test_pack_never_replaces_build_file")
	# A10 Exceptional conditions
	_t("_test_good_backup_imports")
	_t("_test_backup_declared_size_current")
	_t("_test_backup_declared_size_intended")
	_t("_test_backup_trailing_bytes_current")
	_t("_test_backup_field_type_current")
	_t("_test_backup_field_type_intended")
	_tidy()
	print(Ran.line("OWASP", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## A strict expected-fail: `holds` is the intended behaviour. While it does not
## hold, a SKIP line; once it holds, a failure naming the finding.
func _xfail(fid: String, holds: bool, what: String) -> void:
	if holds:
		_check(false, "%s intended now passes: delete the characterization (%s)" % [fid, what])
	else:
		print("SKIP: %s expected-fail: %s" % [fid, what])
		_check(true, what)


func _tidy() -> void:
	CareerSave.delete(SAVE_AT)
	for p in [SCRATCH, SETTINGS_AT]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


# --- A02 ---------------------------------------------------------------------

func _presets() -> ConfigFile:
	var cfg := ConfigFile.new()
	_check(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg reads as a config file")
	return cfg


func _preset_sections(cfg: ConfigFile) -> Array:
	var out := []
	for s in cfg.get_sections():
		if s.begins_with("preset.") and not s.ends_with(".options"):
			out.append(s)
	return out


func _test_shipped_presets_leave_out_docs_tools_tests() -> void:
	var cfg := _presets()
	var shipped := 0
	for s in _preset_sections(cfg):
		if not bool(cfg.get_value(s, "runnable", false)):
			continue
		shipped += 1
		var filter := str(cfg.get_value(s, "exclude_filter", ""))
		for d in ["docs/*", "tools/*", "tests/*"]:
			_check(filter.contains(d), "Preset %s leaves %s out of the build" % [cfg.get_value(s, "name", s), d])
	_check(shipped >= 3, "The shipped presets were found (%d)" % shipped)


func _test_probe_preset_is_not_shipped() -> void:
	var cfg := _presets()
	var found := false
	for s in _preset_sections(cfg):
		if str(cfg.get_value(s, "name", "")) != "Android 3D probe":
			continue
		found = true
		_check(not bool(cfg.get_value(s, "runnable", true)), "The 3D probe preset is not a runnable (shipped) preset")
		# Pinned as it stands: the probe build carries tools/; it is never shipped.
		_check(not str(cfg.get_value(s, "exclude_filter", "")).contains("tools/*"),
				"The probe preset's filter is as pinned (tools/ kept for the probe)")
	_check(found, "The 3D probe preset is in export_presets.cfg")


func _test_presets_hold_no_signing_secret() -> void:
	var cfg := _presets()
	for s in cfg.get_sections():
		for k in cfg.get_section_keys(s):
			var low := str(k).to_lower()
			if low.contains("keystore") or low.contains("password") or low.contains("secret"):
				_check(str(cfg.get_value(s, k, "")) == "", "%s/%s is empty in the committed presets" % [s, k])
	var ignore := FileAccess.get_file_as_string("res://.gitignore")
	_check(ignore.split("\n").has("export_credentials.cfg") or ignore.contains("\nexport_credentials.cfg"),
			"export_credentials.cfg is git-ignored")


func _test_android_asks_only_for_vibrate() -> void:
	var cfg := _presets()
	var androids := 0
	for s in _preset_sections(cfg):
		if str(cfg.get_value(s, "platform", "")) != "Android":
			continue
		androids += 1
		var opts: String = s + ".options"
		var asked := []
		for k in cfg.get_section_keys(opts):
			if str(k).begins_with("permissions/") and cfg.get_value(opts, k) == true:
				asked.append(k)
		_check(asked == ["permissions/vibrate"], "%s asks only for vibrate (asks for %s)" % [cfg.get_value(s, "name", s), str(asked)])
	_check(androids >= 2, "The Android presets were found (%d)" % androids)


func _test_web_head_runs_no_dynamic_code() -> void:
	var cfg := _presets()
	var heads := 0
	for s in _preset_sections(cfg):
		var opts: String = s + ".options"
		if not cfg.has_section_key(opts, "html/head_include"):
			continue
		heads += 1
		var head := str(cfg.get_value(opts, "html/head_include"))
		for bad in ["eval(", "innerHTML", "document.write", "new Function", "<script src", "http://", "https://"]:
			_check(not head.contains(bad), "The Web page head has no %s" % bad)
	_check(heads >= 1, "The Web preset's page head was found")


# --- A09 ---------------------------------------------------------------------

func _test_problem_report_holds_no_device_paths() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var t := ProblemReport.text("hub")
	var user_dir := OS.get_user_data_dir()
	_check(t.contains("Seed: "), "The problem report was written for a career")
	_check(user_dir != "" and not t.contains(user_dir), "The problem report names no user data folder")
	_check(not t.contains(ProjectSettings.globalize_path("res://")), "The problem report names no project folder")
	for v in ["USERNAME", "USER", "USERPROFILE", "HOME", "APPDATA", "COMPUTERNAME"]:
		var val := OS.get_environment(v)
		if val.length() >= 3:
			_check(not t.contains(val), "The problem report carries no %s value" % v)
	GameState.reset()


# --- A05 ---------------------------------------------------------------------

## What a RichTextLabel shows for `bbcode`, parsed in the tree.
func _shown(bbcode: String) -> String:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	(Engine.get_main_loop() as SceneTree).root.add_child(r)
	r.text = bbcode
	var out := r.get_parsed_text()
	r.queue_free()
	return out


## The url targets a RichTextLabel finds in `bbcode`.
func _targets(bbcode: String) -> Array:
	var out := []
	var i := 0
	while true:
		i = bbcode.find("[url=", i)
		if i < 0:
			break
		var j := bbcode.find("]", i)
		out.append(bbcode.substr(i + 5, j - i - 5))
		i = j
	return out


func _test_name_link_text_stays_plain() -> void:
	var b := NameLink.markup(TEXT_SAMPLE, {"Tom": "1"})
	_check(_shown(b) == TEXT_SAMPLE, "A line with names shows its own brackets as text (shown: %s)" % _shown(b))
	_check(_targets(b) == ["player:1"], "A line with names links only the name")


func _test_name_ink_text_stays_plain() -> void:
	_check(_shown(NameInk._escape(TEXT_SAMPLE)) == TEXT_SAMPLE, "Inked text shows its own brackets as text")


func _test_trait_link_text_stays_plain() -> void:
	_check(_shown(TraitLink._escape(TEXT_SAMPLE)) == TEXT_SAMPLE, "Trait-linked text shows its own brackets as text")


func _test_club_link_name_stays_plain() -> void:
	var b := ClubLink.ink("GEE", TEXT_SAMPLE)
	_check(_shown(b) == TEXT_SAMPLE, "A club name shows its own brackets as text (shown: %s)" % _shown(b))
	_check(_targets(b) == ["club:GEE"], "A club name links only to its club")


func _test_club_page_text_stays_plain() -> void:
	_check(_shown(ClubPage._esc(TEXT_SAMPLE)) == TEXT_SAMPLE, "Club page text shows its own brackets as text")


func _test_link_target_markup_current() -> void:
	# F-062
	var b := NameLink.markup("Ann wins", {"Ann": ID_SAMPLE})
	_check(_shown(b) != "Ann wins", "F-062 current: an id with markup characters changes what the line shows")
	_check(_targets(b).size() > 1, "F-062 current: an id with markup characters adds link targets")


func _test_link_target_markup_intended() -> void:
	var b := NameLink.markup("Ann wins", {"Ann": ID_SAMPLE})
	_xfail("F-062", _shown(b) == "Ann wins" and _targets(b).size() == 1,
			"a player id never changes what a linked line shows")


# --- A06 ---------------------------------------------------------------------

func _test_forge_club_refuses_bad_specs() -> void:
	var base := {"name": "Owasp Town", "short": "Testers"}
	for code in ["", "a", "ab", "ABCDE", "A]", "A[B", "A B", "GEE", "BYE"]:
		var spec := base.duplicate()
		spec["code"] = code
		var why := ClubForge.club_problem(spec)
		_check(why.contains("abbreviation") or why.contains("goes by") or why.contains("taken"),
				"The Forge refuses the club code %s for its code (%s)" % [JSON.stringify(code), why])
	var long := base.duplicate()
	long["name"] = "N".repeat(ClubForge.NAME_MAX + 1)
	long["code"] = "ZQX"
	_check(ClubForge.club_problem(long).begins_with("Keep the name"), "The Forge refuses a club name past %d letters" % ClubForge.NAME_MAX)
	var nick := base.duplicate()
	nick["short"] = "S".repeat(ClubForge.SHORT_MAX + 1)
	nick["code"] = "ZQX"
	_check(ClubForge.club_problem(nick).begins_with("Keep the nickname"), "The Forge refuses a nickname past %d letters" % ClubForge.SHORT_MAX)


func _test_forge_player_refuses_bad_specs() -> void:
	var ok := {"role": "MID", "height_cm": 185, "first": "Sam", "last": "Owasp", "strengths": [], "weaknesses": []}
	_check(Prospects.custom_problem(ok) == "", "A plain Forge player passes (%s)" % Prospects.custom_problem(ok))
	var bad := [
		{"role": "COACH"}, {"role2": "MID"}, {"role2": "XX"}, {"height_cm": 120}, {"height_cm": 260},
		{"style": "nope"}, {"strengths": ["nope"]}, {"strengths": ["a", "b", "c"]}, {"first": " "}, {"last": ""},
	]
	for change in bad:
		var spec := ok.duplicate(true)
		spec.merge(change, true)
		_check(Prospects.custom_problem(spec) != "", "The Forge refuses a player with %s" % JSON.stringify(change))
	var traits: Array = Prospects.CUSTOM_TRAITS.keys()
	if not traits.is_empty():
		var both := ok.duplicate(true)
		both["strengths"] = [traits[0]]
		both["weaknesses"] = [traits[0]]
		_check(Prospects.custom_problem(both) != "", "The Forge refuses one trait as both strength and weakness")


# --- Backups -----------------------------------------------------------------

## The bytes a file would hold after store_var(v).
func _file_bytes(v: Variant, objects := false) -> PackedByteArray:
	var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
	f.store_var(v, objects)
	f.close()
	var out := FileAccess.get_file_as_bytes(SCRATCH)
	DirAccess.remove_absolute(SCRATCH)
	return out


## The frozen v4 save's raw file bytes.
func _fixture_bytes() -> PackedByteArray:
	var gz := FileAccess.get_file_as_bytes(FIXTURE)
	return gz.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)


## The frozen save as its envelope dictionary.
func _fixture_blob() -> Dictionary:
	var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
	f.store_buffer(_fixture_bytes())
	f.close()
	f = FileAccess.open(SCRATCH, FileAccess.READ)
	var v = f.get_var()
	f.close()
	DirAccess.remove_absolute(SCRATCH)
	return v if v is Dictionary else {}


## A good save at SAVE_AT, then its MD5 (the live save the next import must not touch).
func _live_save_md5() -> String:
	CareerSave.delete(SAVE_AT)
	_check(CareerSave.import_bytes(_fixture_bytes(), SAVE_AT) == "", "The frozen save imports as the live save")
	return FileAccess.get_md5(SAVE_AT)


func _test_good_backup_imports() -> void:
	var blob := _fixture_blob()
	_check(blob.has("state") and int(blob.get("version", 0)) == CareerSave.VERSION, "The frozen save is a v%d envelope" % CareerSave.VERSION)
	_check(not _live_save_md5().is_empty(), "A good backup imports and leaves a save")
	var repacked := CareerSave._packed(blob)
	CareerSave.delete(SAVE_AT)
	_check(CareerSave.import_bytes(_file_bytes(repacked), SAVE_AT) == "", "A good packed backup imports")
	CareerSave.delete(SAVE_AT)


func _test_backup_with_object_is_refused() -> void:
	var md5 := _live_save_md5()
	var hostile := {"version": CareerSave.VERSION, "meta": {}, "players": {}, "state": {"club": RefCounted.new()}}
	var why := CareerSave.import_bytes(_file_bytes(hostile, true), SAVE_AT)
	_check(why == "unreadable", "A backup carrying an engine object is refused (got %s)" % JSON.stringify(why))
	_check(FileAccess.get_md5(SAVE_AT) == md5, "A refused backup leaves the live save as it was")
	_check(not FileAccess.file_exists(SAVE_AT + ".import"), "A refused backup leaves no probe file")
	CareerSave.delete(SAVE_AT)


func _test_packed_backup_with_object_is_refused() -> void:
	var md5 := _live_save_md5()
	var inner := var_to_bytes_with_objects({"version": CareerSave.VERSION, "meta": {}, "players": {}, "state": {"club": RefCounted.new()}})
	var env := {"version": CareerSave.VERSION, "meta": {}, "size": inner.size(), "packed": inner.compress(FileAccess.COMPRESSION_ZSTD)}
	var why := CareerSave.import_bytes(_file_bytes(env), SAVE_AT)
	_check(why == "unreadable", "A packed backup carrying an engine object is refused (got %s)" % JSON.stringify(why))
	_check(FileAccess.get_md5(SAVE_AT) == md5, "A refused packed backup leaves the live save as it was")
	CareerSave.delete(SAVE_AT)


func _test_backup_declared_size_current() -> void:
	# F-054
	var env := CareerSave._packed(_fixture_blob())
	env["size"] = int(env["size"]) + BIG_STEP
	CareerSave.delete(SAVE_AT)
	_check(CareerSave.import_bytes(_file_bytes(env), SAVE_AT) == "",
			"F-054 current: a packed backup declaring far more than it holds still imports")
	CareerSave.delete(SAVE_AT)


func _test_backup_declared_size_intended() -> void:
	var env := CareerSave._packed(_fixture_blob())
	env["size"] = int(env["size"]) + BIG_STEP
	CareerSave.delete(SAVE_AT)
	var why := CareerSave.import_bytes(_file_bytes(env), SAVE_AT)
	_xfail("F-054", why != "", "a backup whose declared size is not what it unpacks to is refused")
	CareerSave.delete(SAVE_AT)


func _test_backup_trailing_bytes_current() -> void:
	# F-054
	var raw := _fixture_bytes()
	var tail := PackedByteArray()
	tail.resize(1024 * 1024)
	raw.append_array(tail)
	CareerSave.delete(SAVE_AT)
	_check(CareerSave.import_bytes(raw, SAVE_AT) == "", "F-054 current: a backup with extra bytes after the save still imports")
	CareerSave.delete(SAVE_AT)


## The frozen save with one state field of the wrong type, packed.
func _wrong_type_bytes() -> PackedByteArray:
	var blob := _fixture_blob()
	(blob["state"] as Dictionary)["custom_club"] = "text"
	return _file_bytes(CareerSave._packed(blob))


func _test_backup_field_type_current() -> void:
	# F-063
	CareerSave.delete(SAVE_AT)
	_check(CareerSave.import_bytes(_wrong_type_bytes(), SAVE_AT) == "",
			"F-063 current: a backup with a state field of the wrong type passes the import gate")
	CareerSave.delete(SAVE_AT)


func _test_backup_field_type_intended() -> void:
	CareerSave.delete(SAVE_AT)
	var why := CareerSave.import_bytes(_wrong_type_bytes(), SAVE_AT)
	_xfail("F-063", why != "", "a backup with a state field of the wrong type is refused at the gate")
	CareerSave.delete(SAVE_AT)


# --- Settings file -----------------------------------------------------------

## get_setting's answer for a [ui] key whose stored text is `value`.
func _setting_from(value: String) -> Variant:
	var f := FileAccess.open(SETTINGS_AT, FileAccess.WRITE)
	f.store_string("[ui]\n\nkey_a=%s\n" % value)
	f.close()
	var was: String = GameState.settings_path
	GameState.settings_path = SETTINGS_AT
	var v = GameState.get_setting("key_a", false)
	GameState.settings_path = was
	DirAccess.remove_absolute(SETTINGS_AT)
	return v


func _test_settings_value_type_current() -> void:
	_check(typeof(_setting_from("true")) == TYPE_BOOL, "A plain setting reads back as its value")
	# F-064
	_check(typeof(_setting_from(VALUE_SAMPLE)) == TYPE_OBJECT,
			"F-064 current: a settings value can come back as an engine object")


func _test_settings_value_type_intended() -> void:
	_xfail("F-064", typeof(_setting_from(VALUE_SAMPLE)) != TYPE_OBJECT,
			"a settings value never comes back as an engine object")


# --- Ground packs --------------------------------------------------------------

const PACK_GOOD := "AAAAAAAAAAAAAAAA"


func _sha(s: String) -> String:
	return s.sha256_text()


## Points GroundPacks at a one-pack manifest for PACK_SLUG; returns the old manifest.
func _fake_manifest(bytes: int, sha: String) -> Variant:
	var old = GroundPacks._manifest
	GroundPacks._manifest = {"packs": {PACK_SLUG: {"file": PACK_SLUG + ".pck", "bytes": bytes, "sha256": sha}}}
	DirAccess.make_dir_recursive_absolute(GroundPacks.DIR)
	return old


## Runs GroundPacks._done on a fresh downloader; returns [finished args, part path].
func _download(result: int, code: int, body: PackedByteArray) -> Array:
	var gp := GroundPacks.new()
	gp._http = HTTPRequest.new()
	gp._slug = PACK_SLUG
	gp._part = GroundPacks.DIR + PACK_SLUG + ".part"
	var got := []
	gp.finished.connect(func(slug, ok, why): got.append([slug, ok, why]))
	gp._done(result, code, PackedStringArray(), body)
	var part := GroundPacks.DIR + PACK_SLUG + ".part"
	gp.free()
	return [got, part]


func _refused(got: Array, part: String, what: String) -> void:
	_check(got.size() == 1 and not bool(got[0][1]), "%s: the download is refused" % what)
	_check(not FileAccess.file_exists(part), "%s: no partial file is left" % what)
	_check(not FileAccess.file_exists(GroundPacks.DIR + PACK_SLUG + ".pck"), "%s: nothing is moved into place" % what)
	_check(not GroundPacks._loaded.has(PACK_SLUG), "%s: nothing is loaded" % what)


func _test_pack_download_refuses_failed_request() -> void:
	var old = _fake_manifest(PACK_GOOD.length(), _sha(PACK_GOOD))
	var r := _download(HTTPRequest.RESULT_CANT_CONNECT, 0, PACK_GOOD.to_utf8_buffer())
	_refused(r[0], r[1], "A failed request")
	r = _download(HTTPRequest.RESULT_SUCCESS, 404, PACK_GOOD.to_utf8_buffer())
	_refused(r[0], r[1], "A server error")
	GroundPacks._manifest = old


func _test_pack_download_refuses_wrong_size() -> void:
	var old = _fake_manifest(PACK_GOOD.length(), _sha(PACK_GOOD))
	var r := _download(HTTPRequest.RESULT_SUCCESS, 200, PACK_GOOD.substr(1).to_utf8_buffer())
	_refused(r[0], r[1], "A short download")
	GroundPacks._manifest = old


func _test_pack_download_refuses_wrong_hash() -> void:
	var old = _fake_manifest(PACK_GOOD.length(), _sha(PACK_GOOD))
	var r := _download(HTTPRequest.RESULT_SUCCESS, 200, "B".repeat(PACK_GOOD.length()).to_utf8_buffer())
	_refused(r[0], r[1], "A download of the right size with the wrong hash")
	_check(r[0].size() == 1 and str(r[0][0][2]) == "The download came in damaged.", "A wrong hash says the download came in damaged")
	GroundPacks._manifest = old


## A pack for PACK_SLUG that also carries a file at BUILD_FILE, written into the packs folder.
func _write_pack() -> String:
	DirAccess.make_dir_recursive_absolute(GroundPacks.DIR)
	var src := "user://owasp_pack_src.txt"
	var f := FileAccess.open(src, FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	var path := GroundPacks.DIR + PACK_SLUG + ".pck"
	var pk := PCKPacker.new()
	pk.pck_start(path)
	pk.add_file(BUILD_FILE, src)
	pk.add_file(GroundModels.DIR + PACK_SLUG + "/" + PACK_SLUG + ".glb", src)
	pk.flush()
	DirAccess.remove_absolute(src)
	return path


func _test_cached_pack_loads_without_rehash() -> void:
	var before := FileAccess.get_file_as_string(BUILD_FILE)
	_check(before.length() > 2, "The build file is there before any pack")
	var old = _fake_manifest(1, _sha("not this pack"))
	var path := _write_pack()
	_check(FileAccess.get_sha256(path) != _sha("not this pack"), "The cached pack does not match its manifest entry")
	# Pinned as it stands: a pack already on the device is checked when it is
	# downloaded, not each time it loads.
	_check(GroundPacks.ready(PACK_SLUG), "A pack already on the device loads without its hash checked again")
	_check(GroundPacks._loaded.has(PACK_SLUG), "The cached pack is noted as loaded")
	GroundPacks._loaded.erase(PACK_SLUG)
	GroundPacks._manifest = old
	DirAccess.remove_absolute(path)


func _test_pack_never_replaces_build_file() -> void:
	var before := FileAccess.get_file_as_string(BUILD_FILE)
	var old = _fake_manifest(1, _sha("x"))
	var path := _write_pack()
	var mounted := GroundPacks._load(PACK_SLUG, path) or GroundModels.files(PACK_SLUG).size() > 0
	_check(mounted, "The test pack mounted")
	_check(FileAccess.get_file_as_string(BUILD_FILE) == before and before != "{}",
			"A ground pack never replaces a file the build already has")
	GroundPacks._loaded.erase(PACK_SLUG)
	GroundPacks._manifest = old
	DirAccess.remove_absolute(path)
