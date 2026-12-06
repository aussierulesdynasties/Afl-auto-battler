class_name NormSmithBeat
extends RefCounted
## The Norm Smith Medal on the dais (awards season spec 4.6): at the Grand
## Final siren its short beat plays first, then the premiership ceremony as
## before (its final frame still lists the medal as a fact). Both paths: the
## Grand Final you watch (MatchScene) and one simmed from the hub (HubScene).
## The beat is an AwardBeat on its own: the award's name stands in for its
## art until the art lands; his number is his goals that day if he kicked one
## (else his disposals), the line his stat line (Awards.norm_smith). Continue
## and Android Back leave it into the ceremony; a tap puts it at its final
## frame. Presentation only: the medal is the match's own, as stored.

## The siren's level, as the ceremony's.
const SIREN_DB := PremiershipCeremony.SIREN_DB


## The beat's data for Grand Final `res` in season `y`, or {} when the match
## has no medallist (not a Grand Final, or nobody played).
static func data(res: Dictionary, y: int) -> Dictionary:
	var ns := GameState.norm_smith_for(res)
	if ns.is_empty():
		return {}
	var club := str(ns.get("club", ""))
	var id := str(ns.get("id", ""))
	var st: Dictionary = (res.get("players", {}) as Dictionary).get(id, {})
	# His number: goals first if he kicked any, as his stat line reads.
	var goals := int(st.get("goals", 0.0))
	var disp := int(st.get("disposals", 0.0))
	var num := goals if goals > 0 else disp
	var unit := ("goal" if num == 1 else "goals") if goals > 0 else ("disposal" if num == 1 else "disposals")
	if num <= 0:
		num = -1
	var line := str(ns.get("line", ""))
	if line != "":
		line = line.substr(0, 1).to_upper() + line.substr(1) + "."
	var ours := club != "" and club == GameState.my_club
	if ours:
		line = "One of ours." if line == "" else line + " One of ours."
	return {"kind": "award", "award": "Norm Smith Medal", "art": "norm_smith", "club": club, "id": id,
			"name": str(ns.get("name", "")), "num": num, "post": "", "unit": unit if num >= 0 else "",
			"line": line, "ours": ours, "eyebrow": "%d Grand Final" % y, "solo": true}


## Opens the beat over `host` for Grand Final `res` and starts it, or returns
## null when it has no medallist. `siren`: the siren sounds as it opens (a
## Grand Final simmed from the hub has no match siren of its own).
static func open(host: Control, res: Dictionary, siren := false) -> AwardBeat:
	var d := data(res, GameState.season_year)
	if d.is_empty():
		return null
	var b := AwardBeat.make(d, GameState.season_year)
	b.name = "NormSmithBeat"
	host.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if siren and UiKit.motion_on():
		_siren(host)
	b.start()
	return b


## The siren, once, on the crowd's bus.
static func _siren(host: Control) -> void:
	var s := load(CrowdSound.DIR + "crowd_siren.wav") as AudioStream
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.name = "NormSmith_siren"
	p.bus = AudioLevels.bus(AudioLevels.CROWD)
	p.stream = s
	p.volume_db = SIREN_DB
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	Feel.moved.append("ns_siren")


## Leaves the beat for ceremony `cup`, which has just opened over it: the
## cup's page fades in on top of the beat, and the beat goes once that page is
## up (or the cup closes, if sooner), so what lies under them (the hub's
## season-complete card, the result) never shows between the two.
static func hand_over(b: AwardBeat, cup: Node) -> void:
	if b == null or not is_instance_valid(b):
		return
	b.name = "NormSmithBeat_out"
	var c := b.find_child("BeatContinue", true, false)
	if c != null:
		c.name = "BeatContinue_out"
	if not b.is_inside_tree():
		b.queue_free()
		return
	b.get_tree().create_timer(PremiershipCeremony.DUR_PAGE + 0.1).timeout.connect(b.queue_free)
	if cup != null and is_instance_valid(cup):
		cup.tree_exiting.connect(b.queue_free)
