class_name BrainPlayer
extends RefCounted
## One man's mind (footballing-brain N3 step C3, TODO row 232): the job he has,
## why, and where it sends him. BrainWorld asks it every quarter second
## (think), with a view of where everyone and the ball are now and what has
## happened since he last thought. It decides nothing about who wins the ball.
##
## His jobs are his position's own duties at a centre ball-up (slots.json P1),
## and a job ends only when one of the ends on its own list in jobs.json has
## come (FR-6): nothing else that happens changes it. An end is either one he
## can tell now (SEEN) or waits for a later step (LATER); one that is neither is
## refused by name. A throw-up starts a new ball-up, and hands every man his
## position's duties afresh.
##
## Where each job sends him:
## - ruck: his contest moves him (BrainRuckContest). Once the ball has been hit,
##   or is past both rucks, his role says what he does (below). One with no ruck
##   role goes at it like a mid (a stand-in, gap S-ruck-next);
## - contest (the mids): at the throw he runs in to the 10 m circle's edge (a
##   stand-in: the laws let him in, no source says how far, gap S-mid-run-in), and
##   once the ball has been hit he goes at it: to where it will come down, and
##   when it is rolling to the first place on its way he can meet it. He reads it
##   exactly, as every man does until there is a real figure for how far off a
##   first guess is (gap N3-READ);
## - wing_join, wing_hold: he holds his place until the hit. The wing on the side
##   of the ground where the ball will come down goes at it, the other holds
##   where he is (WINGART, REPO-FR12);
## - man: goal side of his man, on the line to the middle of the goal he defends,
##   going with him as he runs (YC24, DIR-2026-12-11-MANFIRST), at the arm's reach
##   a back stands off him at the throw (DIR-2026-12-11-BACKS);
## - lead: where and when a forward with no role of his own leads is not sourced (gap
##   F11), so he holds his place and has no job;
## - press: once the other side has the ball, one man goes straight at the man
##   with it (ABC15): the one of his side who can get a hand on him soonest, with him going
##   on as he is going (a man coming at him from in front before one chasing from behind),
##   each man judging it afresh as he thinks, a stand-in, as no source says which man goes
##   (gap S-press-who); he runs at where the man will be when he gets there. Once that man no
##   longer has it his job is over, and he takes the one his position gives him with the ball
##   loose, or with the next man who has it;
## - once the ball is won, each other man of the side without it minds his opposite
##   (FR-5a), so the carrier's own man goes to him too. A man who is not a back stands
##   as a back does: a stand-in, no source says how he should (gap S-mind-stance).
##
## How he chooses (DIR-2026-12-22-THINK: "build functional sports sim ai that can think and make
## choices"; "no scripting, no dice rolls, a proper sports AI"). Where he has a choice he weighs
## every option he has by what it is likely to bring his side, in one currency: the points of
## the next score (field equity, OSH06: what having the ball at a place is worth, by how it was
## got, read off the paper's maps, data/brain/field_equity.csv), and takes the one worth most.
## An option's worth is the chance it comes off, times the ball got that way where it ends up,
## less the chance it goes wrong times what the other side gets (the two sides' equity sums to
## nothing; a ball-up is worth nothing to either). Nobody rolls dice for a choice: the same
## picture gives the same choice. Chance is only in how a thing comes off (the world's tackle,
## handball and kick), and in his one look, which can miss the open man (body.json miss_open,
## his rule). The chances an option comes off are the sourced ones the world plays by, and who
## gets to a place first goes by the two men's times, on a logistic spread (M-PC).
## His DNA tilts the weighing, never the picture: a holder tries his DNA's thing 12 times where
## a man without it tries 10 (DIR-2026-12-21-DNA-TRIES), so he makes 12 / 10 of an option that is
## his DNA's thing, a fifth more whichever way it lies, at every tier, locked or not
## (DIR-2026-12-17-DNA-SAME, FR-1, FR-2). It moves him only where two options are close: the
## game state comes first (FR-11).
##
## With the ball in his hands he has no job. His options (options): run on with it, whichever
## way from straight at goal to square across is worth most (_best_run), each worth the ball in
## his hands at each quarter second along it out to 4 s, times the chance nobody of theirs has
## tackled him by then; a handball to each
## team-mate it can reach; a kick to each team-mate in range, where he will be as it comes
## down; or a long kick straight at goal (on_ball.json worth). With one man on him he takes him
## on only when that is worth most ("a player wont try to take on the tackler just because they
## can, they will do it if they dont have a better option at that moment", DIR-2026-12-13-HOLDER).
## His one look each time he wins the ball, by his Vision and the Pressure of the man on him,
## can miss the men in the clear: then he weighs only what he saw, and the only kick he sees is
## the blaze straight at goal (DIR-2026-12-13-KICK).
## A Playmaker makes more of running on and of sending it forward on the move ("bursts away
## either by hand or foot or with run and carry"); a Contested Bull of the handball to his
## playmaker ("handball to the playmaker (daicos)", MIDROLES). With no room to run his run is
## worth little and he gets rid of it like anyone ("he too may scrub a kick or look for
## handball", DIR-2026-12-21-NOROOM).
## A man who is running he kicks it to where that man will be as it comes down, if he keeps his
## line (as a tap and a handball go), and how far off that is says whether he is in range: from
## 15 m, the shortest kick that can be marked, out to as far as he can kick (MatchSim.kick_range).
## A man with no live job stands where he is: his place in the team's shape is
## step D's.
##
## The three mids and the two rucks at the ball-up (_take_square), judged afresh at every think:
## - the first of his side to a loose ball goes for it, whatever his DNA ("all players must go
##   for ground balls sometimes", 21 Dec);
## - not first (_loose_ball), he goes in for it as well, puts his body in the way of the man
##   of theirs who would beat his team-mate to it (block, DIR-2026-12-13-BLOCKS), or runs to be
##   the option for the handball (support): whichever is worth most. Going in tilts for a
##   Contested Bull and a Mobile Ruck ("more likely to engage the contest, get the ground ball",
##   MIDROLES; "after the tap he will hunt the ball", DNA sheet), the block for a Two Way Runner
##   ("blocking at stoppages", DNA sheet). A man going in goes to the first place on the
##   ball's way he can get a hand to it, and gets there with it (_meet, DIR-2026-12-13-ONTHERUN);
## - their ball: the one of his side soonest to the man with it goes at him (press); the next
##   goes too when backing up the tackle is worth more than minding his man (_backs_up), which
##   tilts for a Two Way Runner ("supporting pressure"); the rest mind their men. A ruck without
##   Mobile Ruck minds the other ruck ("he looks to defend his opponent ruckman if the enemy win
##   the ball", 21 Dec); with it he plays as anyone would;
## - our ball: he runs to be an option (support);
## - with the throw up and the ball not yet hit, a mid goes to the circle's edge; the mid his
##   ruck means to tap it to gets moving the way with most room, so he takes the tap on the run
##   ("he shouldnt be standing flat footed waiting for anything", DIR-2026-12-13-ONTHERUN);
## - a Tagger set to tag a man (by hand: no coach sets one yet) stays on him the whole time, his
##   body between his man and the ball once it is near, goal side of him until then, "like
##   theyre attached by a cable" (tag; a locked Tagger too, FR-28); he goes at him when his man
##   has it, and goes for a loose ball only when he is the first of his side to it.
## While the ball is up a ruck says whom he means to tap it to (_taps_to,
## DIR-2026-12-13-TAPWHO): the mid not set to tag a tap is worth most to, the ball meant for
## him where he is times the chance he gets to where it comes down before the nearest of
## theirs; his playmaker's worth tilted up a fifth ("his playmaker"). His mids read it from him.
## Until somebody has had the ball nobody counts on a ruck to be first to it: he may still be
## in the air, or standing where he came down (_first_there).
##
## The forwards, the backs and the wings play their position (the jobs above) until the brain
## asks each DNA of them (spec phase 3), and any of them goes for a loose ball when he is the
## first of his side to it.
##
## He answers a happening (0.7 s of his old line, BrainMovement.react) only when
## it changes where he runs (DIR-2026-12-11-REACT): the hit, the ball landing
## and a gather, for a man going at the ball (unless he still meets it within an
## arm's reach of where he meant to) or given another job by it; a handball
## or a spill out of a tackle, for a man given another job by it; and his
## own job changing with nothing else new. A back re-reckoning a man who is
## running never does.
##
## One per man and per match, no statics: matches played side by side share
## nothing.

## The ends he can tell now.
const SEEN := ["hitout", "ball_past_reach", "ball_in_hand", "beaten_to_it", "team_has_ball", "team_wins_it",
		"ball_won_back", "ball_past_wrong_way", "carrier_disposes"]
## The ends that wait for a later step (marks, kicks, leads, spoils, the
## help behind a back), so never come yet.
const LATER := ["ball_marked", "cover_behind", "ball_turned_over", "ball_kicked",
		"ball_kicked_past", "beaten_to_lead", "turnover", "switch_to_him", "not_gaining", "man_lost", "ball_on_ground",
		"mark_held", "defender_wins_it", "team_well_behind"]
const PHASE := "P1"
## The three mids in the square.
const MIDS := ["C", "IL", "IR"]
## How finely he looks along a rolling ball's way for where to meet it, in s: a
## setting of the arithmetic, not football.
const LOOK_S := 0.025
## How many times over he works out where a running man meets a kick: another setting of the
## arithmetic.
const KICK_PASSES := 6
## The standard normal curve's share below a point, to within 1.5e-7 (Abramowitz and Stegun
## 7.1.26): settings of the arithmetic, not football.
const ERF_P := 0.3275911
const ERF_A := [0.254829592, -0.284496736, 1.421413741, -1.453152027, 1.061405429]

## His job now ("" for none) and why he has it, or why he has none.
var job := ""
var why := ""
## Why he cannot think (missing sourced numbers, an end nobody knows), [] when
## he can.
var problems: Array = []

var _me := -1
var _side := 1
## The man in the position opposite his.
var _opposite := -1
## Job -> "near", "far" or "", from his position's duties.
var _duties := {}
## Job -> the ids of its ends.
var _ends := {}
var _top := NAN
var _tau := NAN
var _reach := NAN
var _decel := NAN
## How far from the middle a man stands with his toes on the 10 m circle.
var _edge := NAN
## Where the ball will come down is the ball's own sum (BrainBall.landing).
var _ball: BrainBall = null
## What he has heard: the throw, the hit (or that nobody hit it).
var _thrown := false
var _hit := false
## When the ball was last thrown up (-1 before).
var _thrown_at := -1.0
## The men who have had their go at the man with the ball now and missed: the world gives none
## of them a second go at him (BrainWorld, "broken_tackle", DIR-2026-12-13-TACKLE), so none of
## them can tackle him again until the ball changes hands. Heard from the news, as each man
## hears it.
var _had_go: Dictionary = {}
## The man he is going at with the ball, -1 for none.
var _going_at := -1
## With the ball: how near an opponent crowds him and how near one takes a team-mate out of
## the clear, in m; how long he runs with it, [low, high] in s; his reaction, in s; the
## hardest he can handball, in m/s; and gravity.
var _crowd := NAN
var _clear := NAN
var _react := NAN
var _most := NAN
var _g := NAN
## When he gathered it, and when anybody last gathered it.
var _got_at := 0.0
var _any_got_at := 0.0
## True when his support run this think is the one he was already on (nothing new to react to).
var _kept_run := false
## Missing the open man (body.json miss_open): [low, high] of how often, the two Vision
## ratings those are for, high share first, and a usual presser; and his one look since he
## gathered it, as the draw it came out on (0 to 1; he misses when it is under his chance of
## missing), -1 before he has taken it, with the Pressure of the man on him when he took it;
## and whether, on it, he missed the men in the clear.
var _miss: Array = []
var _miss_vision: Array = []
var _usual := NAN
var _look := -1.0
var _look_pressure := NAN
var _blind := false
## The shortest kick that can be marked, and how far he can kick, in m.
var _mark_m := NAN
var _range := NAN
## His side's three mids, and the mids among them holding the Playmaker DNA and those not
## set to tag, as men; and every man's top speed and sprint curve.
var _mids: Array = []
var _feeds: Array = []
var _winners: Array = []
## Where he means to get a hand to the loose ball, and whether that is within an arm's reach of
## where he meant to when he last thought: then nothing has changed his run.
var _meets_at := Vector2.INF
var _same_run := false
## The two rucks, as men; and whether anybody has had the ball since the throw.
var _rucks: Array = []
var _had := false
var _tops: Array = []
var _taus: Array = []
## How high each man reaches standing, and he himself.
var _highs: Array = []
var _high := NAN
## How long between his thinks, and the fastest he picks a ball off the grass clean.
var _think_s := NAN
var _clean := NAN
## Half a man's width, how near the ball must be for a shepherd, how far off the ball a
## release man stands, and how far a handball can go, in m.
var _half := NAN
var _shepherd := NAN
var _release: Array = []
var _far_hand := NAN
## The way he is running for the handball or the tap, ZERO before he starts.
var _away := Vector2.ZERO
## The match's DNA table (BrainDNA), his player id, and the man he is set to tag and the Tagger
## set on him (-1 for none).
var _dna: BrainDNA = null
var _id := ""
var _his_man := -1
var _tagged_by := -1
## What the ball is worth where (BrainData.points), and the goals his side attacks and
## defends this think.
var _data: BrainData = null
var _attack := Vector2.ZERO
var _defend := Vector2.ZERO
## How a kick or handball comes off (on_ball.json worth, body.json): a kick kept to an open
## target, a long kick kept, and how far off line a kick goes (the usual spread, the Kicking
## it is for, how much more per point, and how much more with a usual presser on him, with
## that presser's Pressure); a handball that comes off for the
## usual Handballing, how much more per point, and the share of the rest that goes straight
## to the man on him; how much each further tackler counts; and how unsure a man's time to a
## place is, in s.
var _kick_open := NAN
var _long_keep := NAN
var _stray := NAN
var _stray_rating := NAN
var _stray_per_point := NAN
var _stray_pressed := NAN
var _usual_pressure := NAN
var _hb_good := NAN
var _hb_rating := NAN
var _hb_per_point := NAN
var _hb_fault := NAN
var _next_man := NAN
## A shot at goal: how far apart the goal posts stand, each behind post as far again beyond its
## goal post, and what a goal and a behind are worth.
var _post_gap := NAN
var _goal_points := NAN
var _behind_points := NAN
var _race_sd := NAN
## Whether he is putting his body in the way for the team-mate going for the ball (block), and
## the tackle reach, in m: how close a Tagger is to his man while he is on him.
var _blocking := false
var _tackle_m := NAN
## How far each man can kick, what the boot adds to a kick and how hard the air holds it back.
var _ranges: Array = []
var _boot: Array = []
var _kick_air := NAN
## What all 36 work out the same, kept so it is worked out once: who gets to the loose ball
## first at the time "t", by side (0 for both), and how long a kick is in the air.
var _shared := {}


## The 36 minds for `home` v `away` (FormationView.assign lists; the bench is
## skipped), in BrainWorld's man order, with the tags `tags` (tagger id -> his man's id, set
## by hand; BrainDNA refuses any other).
static func both_sides(data: BrainData, home: Array, away: Array, tags: Dictionary = {}) -> Array:
	var out: Array = []
	var opposite := opposites()
	var sheets := [{}, {}]
	for s in 2:
		for e in (home if s == 0 else away):
			if not bool((e as Dictionary).get("bench", false)):
				sheets[s][str((e["slot"] as Dictionary)["key"])] = e["player"]
	for s in 2:
		var by: Dictionary = sheets[s]
		for k in BrainRules.SLOT_KEYS.size():
			var slot := str(BrainRules.SLOT_KEYS[k])
			out.append(BrainPlayer.new(data, s * BrainRules.SLOT_KEYS.size() + k, slot, by.get(slot, {}),
					(1 - s) * BrainRules.SLOT_KEYS.size() + BrainRules.SLOT_KEYS.find(opposite[slot])))
	_give_dna(out, sheets, opposite, BrainDNA.of_match(home, away, tags))
	return out


## Tell each man the match's DNA table, whom he minds (a mid: minded), the man he is set to tag,
## who his side's mids and playmakers are, and how fast everyone is and how far he kicks.
static func _give_dna(minds: Array, sheets: Array, opposite: Dictionary, table: BrainDNA) -> void:
	var n := BrainRules.SLOT_KEYS.size()
	var tops: Array = minds.map(func(m): return m._top)
	var taus: Array = minds.map(func(m): return m._tau)
	var highs: Array = minds.map(func(m): return m._high)
	var ranges: Array = minds.map(func(m): return m._range)
	var shared := {"t": -1.0, "first": {}, "air": {}, "tap": {}}
	var ids: Array = []
	for s in 2:
		for k in n:
			ids.append(str((sheets[s].get(str(BrainRules.SLOT_KEYS[k]), {}) as Dictionary).get("id", "")))
	if is_nan(table.holder_share) or is_nan(table.other_share):
		for m in minds:
			(m as BrainPlayer).problems.append_array(table.problems)
	for s in 2:
		var minded := minded(sheets[s], sheets[1 - s], table, opposite)
		var of := func(slot: String) -> int: return s * n + BrainRules.SLOT_KEYS.find(slot)
		for k in n:
			var mind: BrainPlayer = minds[s * n + k]
			var slot := str(BrainRules.SLOT_KEYS[k])
			mind._dna = table
			mind._id = ids[s * n + k]
			if minded.has(slot):
				mind._opposite = (1 - s) * n + BrainRules.SLOT_KEYS.find(minded[slot])
			var his := str(table.tags.get(mind._id, ""))
			mind._his_man = ids.find(his) if his != "" else -1
			var by := table.tagger_of(mind._id)
			mind._tagged_by = ids.find(by) if by != "" else -1
			mind._mids = MIDS.map(of)
			mind._feeds = MIDS.filter(func(m): return table.holds(ids[of.call(m)], "Playmaker")).map(of)
			mind._winners = MIDS.filter(func(m): return not table.tags.has(ids[of.call(m)])).map(of)
			mind._rucks = [BrainRules.SLOT_KEYS.find("RUCK"), n + BrainRules.SLOT_KEYS.find("RUCK")]
			mind._tops = tops
			mind._taus = taus
			mind._highs = highs
			mind._ranges = ranges
			mind._shared = shared


## Whom each of one side's three mids minds, slot -> the other side's slot: a mid set to tag
## one of their mids minds him; one of theirs set to tag one of ours is minded back by him;
## the rest take who is left, the man in the position opposite first (`opposite`, slot ->
## slot). `mine` and `theirs` are slot -> player.
static func minded(mine: Dictionary, theirs: Dictionary, table: BrainDNA, opposite: Dictionary) -> Dictionary:
	var out := {}
	var id_of := func(sheet: Dictionary, slot: String) -> String: return str((sheet.get(slot, {}) as Dictionary).get("id", ""))
	for slot in MIDS:
		var his := str(table.tags.get(id_of.call(mine, slot), ""))
		for them in MIDS:
			if his != "" and id_of.call(theirs, them) == his:
				out[slot] = them
	for them in MIDS:
		var on := str(table.tags.get(id_of.call(theirs, them), ""))
		for slot in MIDS:
			if on != "" and id_of.call(mine, slot) == on and not out.has(slot) and not out.values().has(them):
				out[slot] = them
	for pass_opposite in [true, false]:
		for slot in MIDS:
			if out.has(slot):
				continue
			for his in ([opposite[slot]] if pass_opposite else MIDS):
				if not out.values().has(his):
					out[slot] = his
					break
	return out


## Position -> the position directly opposite it (FR-5a), from the game's own team
## sheet: a back and the forward he lines up on (BrainCentreSetup), and for the
## rest the man in the same line straight across: centre on centre, ruck on
## ruck, and each wing and on-baller on the other side's man on his side of the
## ground.
static func opposites() -> Dictionary:
	var out := {}
	var backs := BrainCentreSetup._mirror_pairs()
	for b in backs:
		out[b] = backs[b]
		out[backs[b]] = b
	var at := {}
	for slot in FormationView.SLOTS:
		if not out.has(str(slot["key"])):
			at[str(slot["key"])] = slot["at"]
	for a in at:
		var best_d := INF
		for b in at:
			var d: float = ((at[a] as Vector2) * Vector2(1.0, -1.0)).distance_to(at[b] as Vector2)
			if d < best_d:
				best_d = d
				out[a] = b
	return out


func _init(data: BrainData, me: int, slot: String, player: Dictionary, opposite: int) -> void:
	_me = me
	_side = 1 if me < BrainRules.SLOT_KEYS.size() else -1
	_opposite = opposite
	_id = str(player.get("id", ""))
	_dna = BrainDNA.new()
	var body := data.body_lines()
	var speed := BrainMovement.speed_of(player)
	_top = BrainRules.top_speed_in(body, speed)
	_tau = BrainRules.sprint_tau_in(body, speed)
	if is_nan(_top) or _top <= 0.0 or is_nan(_tau) or _tau <= 0.0:
		problems.append("mind %d: no sourced top speed for Speed %s" % [me, str(speed)])
	_reach = data.need("gather_reach")
	_decel = data.need("roll_decel_mps2")
	_edge = data.need("mid_nearest_m") + data.need("ruck_half_width_m")
	if is_nan(_reach) or is_nan(_decel) or is_nan(_edge):
		problems.append("mind %d: no sourced gather_reach, roll_decel_mps2, mid_nearest_m or ruck_half_width_m" % me)
	_crowd = data.need("pressure_radius_m")
	_clear = data.need("clear_of_m")
	_react = data.need("reaction_s")
	_most = data.need("handball_most_mps")
	_g = data.need("gravity_mps2")
	if is_nan(_crowd) or is_nan(_clear) or is_nan(_react) or is_nan(_most) or is_nan(_g):
		problems.append("mind %d: no sourced pressure_radius_m, clear_of_m, reaction_s, handball_most_mps or gravity_mps2" % me)
	_data = data
	_kick_open = data.need("kick_open_keep_share")
	_stray = data.need("kick_stray_deg")
	_stray_rating = data.need("kick_stray_rating")
	_stray_per_point = data.need("kick_stray_per_point")
	_stray_pressed = data.need("kick_stray_pressed")
	_usual_pressure = data.need("usual_pressure")
	_long_keep = data.need("long_kick_keep_share")
	_hb_good = data.need("handball_good_share")
	_hb_rating = data.need("handball_good_rating")
	_hb_per_point = data.need("handball_good_per_point")
	_hb_fault = data.need("handball_own_fault_share")
	_next_man = data.need("tackle_next_man_share")
	_race_sd = data.need("race_sd_s")
	if is_nan(_kick_open + _long_keep + _stray + _stray_rating + _stray_per_point + _stray_pressed + _usual_pressure \
			+ _hb_good + _hb_rating + _hb_per_point + _hb_fault \
			+ _next_man + _race_sd) or is_nan(data.points("loose", 80.0, 0.0)):
		problems.append("mind %d: no sourced worth of the ball, kick or handball keeping, tackle_next_man_share or race_sd_s" % me)
	_miss = data.need_range("miss_open_share")
	_miss_vision = data.need_range("miss_open_vision")
	_usual = data.need("usual_pressure")
	if _miss.is_empty() or _miss_vision.is_empty() or is_nan(_usual):
		problems.append("mind %d: no sourced miss_open_share, miss_open_vision or usual_pressure" % me)
	_mark_m = data.need("kick_mark_least_m")
	if is_nan(_mark_m):
		problems.append("mind %d: no sourced kick_mark_least_m" % me)
	_post_gap = data.need("goal_post_gap_m")
	_goal_points = data.need("goal_points")
	_behind_points = data.need("behind_points")
	if is_nan(_post_gap) or is_nan(_goal_points) or is_nan(_behind_points):
		problems.append("mind %d: no sourced goal_post_gap_m, goal_points or behind_points" % me)
	_range = MatchSim.kick_range(player)
	_boot = BrainBall.kick_boot(data)
	_kick_air = BrainBall.kick_air(data)
	if _boot.any(is_nan) or is_nan(_kick_air):
		problems.append("mind %d: no sourced kick_adds_short_mps, kick_adds_short_m, kick_adds_long_mps, kick_adds_long_m, kick_drag or air_density_kgm3" % me)
	_half = data.need("radius_m")
	_think_s = data.need("think_s")
	_clean = data.need("gather_speed_limit")
	_high = data.need("ruck_standing_reach_ratio") * float(player.get("height_cm", 0.0)) / 100.0
	if is_nan(_think_s) or is_nan(_clean) or is_nan(_high):
		problems.append("mind %d: no sourced think_s, gather_speed_limit or ruck_standing_reach_ratio" % me)
	_shepherd = data.need("shepherd_ball_within_m")
	_release = data.need_range("release_man_m")
	_far_hand = data.need("handball_most_at_m")
	_tackle_m = data.need("tackle_reach")
	if is_nan(_tackle_m):
		problems.append("mind %d: no sourced tackle_reach" % me)
	if is_nan(_half) or is_nan(_shepherd) or _release.is_empty() or is_nan(_far_hand):
		problems.append("mind %d: no sourced radius_m, shepherd_ball_within_m, release_man_m or handball_most_at_m" % me)
	_ball = BrainBall.new(data)
	problems.append_array(_ball.problems)
	var duties = ((data.rules["slots"] as Dictionary)[slot] as Dictionary)["phases"][PHASE].get("duty", [])
	for line in duties:
		if (line as Dictionary).has("job"):
			_duties[str(line["job"])] = str(line.get("side", ""))
	for name in data.rules["jobs"]:
		var ids: Array = []
		for e in (data.rules["jobs"][name] as Dictionary).get("ends", []):
			var id := str(e["id"])
			if SEEN.has(id) == LATER.has(id):
				problems.append("mind %d: the job %s ends at %s, which nobody can tell" % [me, name, id])
			ids.append(id)
		_ends[str(name)] = ids


## What he does now (BrainWorld's mind): his target, the speed that target
## itself moves at, his job and why, what he does with the ball if he has it, and the
## happening he answers.
func think(_i: int, view: BrainView, ground: BrainGround, dice) -> Dictionary:
	var here := view.pos_of(_me)
	if not problems.is_empty():
		return {"target": here, "job": "", "why": str(problems[0])}
	var was := job
	_attack = ground.goal_centre(_side)
	_defend = ground.goal_centre(-_side)
	# The latest thing he has not answered that could change where he runs.
	var at := -1.0
	# When the ball last left a man's hands.
	var out_at := -1.0
	for h in view.news:
		match str(h["kind"]):
			"throwup":
				_thrown = true
				_thrown_at = float(h["t"])
				_hit = false
				_had = false
				_look = -1.0
				_away = Vector2.ZERO
				job = ""
				why = "a new throw-up"
				at = float(h["t"])
			"hitout", "no_hitout":
				_hit = true
				at = float(h["t"])
			"landing", "gather":
				at = float(h["t"])
				_had = _had or h["kind"] == "gather"
				if h["kind"] == "gather":
					_any_got_at = at
					_had_go.clear()
				if h["kind"] == "gather" and int(h["i"]) == _me:
					_got_at = at
					_look = -1.0
			"handball", "spill":
				out_at = float(h["t"])
				_had_go.clear()
			"kick", "mark", "ball_up":
				_had_go.clear()
			"broken_tackle":
				_had_go[int(h["i"])] = true
	if _square():
		_take_square(view)
	else:
		if job != "":
			for id in _ends[job]:
				if _has_come(str(id), view, ground):
					why = "his %s is over: %s" % [job, str(id).replace("_", " ")]
					job = ""
					break
		if job != "" and job != "press" and _holding(view) == -_side and _is_nearest_to(view, view.ball_holder):
			job = "press"
			why = "their ball: he is nearest now, he goes at the man with it"
		if job != "contest" and _hit and _holding(view) == 0 and _gets_there_first(view, _side) == _me:
			job = "contest"
			why = "he is the first of his side to the loose ball: he goes for it"
		if job == "":
			_take_job(view, here)
	if job == "press" and was != "press":
		_going_at = view.ball_holder
	var out := {"target": here, "job": job, "why": why}
	match job:
		"contest" when _square() and _hit:
			_meet(view, here, out)
		"support":
			_support(view, ground, here, out)
			if _blocking:
				out["block"] = true
			else:
				_go_round(view, here, out)
		"tag":
			_tag(view, ground, out)
		"contest", "wing_join":
			out["target"] = _at_the_ball(view, here) if _hit else _to_the_circle(here)
		"man":
			var his := view.pos_of(_opposite)
			out["target"] = his + (ground.goal_centre(-_side) - his).normalized() * _reach
			out["going"] = view.vel_of(_opposite)
		"press":
			var him := _his_man if _his_man >= 0 and view.ball_holder == _his_man else view.ball_holder
			if him >= 0:
				# At where he will be when he gets to him, not where he is: cut him off.
				out["target"] = view.pos_of(him) + view.vel_of(him) * minf(_time_to_man(view, _me, him), 8.0)
				out["going"] = view.vel_of(him)
	if view.ball_mode == BrainBall.Mode.HELD and view.ball_holder == _me:
		_with_the_ball(view, ground, dice, out)
	if _duties.has("ruck") and _thrown and not _hit:
		out["tap"] = _taps_to(view, dice)
	if at >= 0.0 and job == was and job == "contest" and _square() and _same_run:
		pass
	elif at >= 0.0 and job == was and job == "support" and _kept_run:
		pass
	elif at >= 0.0 and (job != was or job == "contest" or job == "wing_join" or job == "support"):
		out["react_at"] = at
	elif (job != was or (job == "contest" and _square() and _hit and not _same_run)) and out_at >= 0.0 \
			and _holding(view) == 0:
		# The ball leaving a man's hands is news to him only when it changes his job or
		# where he meets it: not a far-off handball (DIR 5 Dec, FR-6).
		out["react_at"] = out_at
	elif job != was and was != "":
		out["react_at"] = view.t
	return out


## The match's DNA table (BrainWorld.make reads the tags from it).
func dna_table() -> BrainDNA:
	return _dna


## True for a man in the square at the ball-up: the three mids and the ruck.
func _square() -> bool:
	return _mids.has(_me) or _duties.has("ruck")


## True when he holds DNA `name`, locked or not.
func _holds(name: String) -> bool:
	return _dna != null and _dna.holds(_id, name)


## What an option worth `worth` is worth to him when it is the thing of any of the DNA `names`:
## a holder makes a fifth more of it (12 against 10, DIR-2026-12-21-DNA-TRIES), whichever way
## it lies, so a bad option is less bad to him and a good one better; anyone else takes it as
## it is (FR-1, FR-2).
func _tilted(worth: float, names: Array) -> float:
	var t := _dna.tilt(_id, names) if _dna != null else 1.0
	return worth + (t - 1.0) * absf(worth)


## What the ball got as `phase` at `at` is worth to his side, in points of the next score
## (OSH06): plus is good for his side.
func _ours(phase: String, at: Vector2) -> float:
	return _data.points(phase, at.distance_to(_attack), at.y)


## What the ball got as `phase` at `at` is worth to the other side, in the same points: plus is
## good for them (the two sum to nothing, OSH06).
func _theirs(phase: String, at: Vector2) -> float:
	return _data.points(phase, at.distance_to(_defend), at.y)


## The chance a man due at a place in `mine` s gets there before one due in `theirs` s: the
## gap over how unsure each time is, on a logistic curve (M-PC).
func _beats(mine: float, theirs: float) -> float:
	if is_inf(mine) and is_inf(theirs):
		return 0.5
	var gap := clampf(theirs - mine, -60.0, 60.0)
	return 1.0 / (1.0 + exp(-PI / sqrt(3.0) * gap / _race_sd))


## How long man `i` takes to get within `within` m of `at`, from where he is and how he is
## moving now, in s.
func _time_to(view: BrainView, i: int, at: Vector2, within := 0.0) -> float:
	var off := at - view.pos_of(i)
	var far := maxf(off.length() - within, 0.0)
	if far <= 0.0:
		return 0.0
	return _secs_to(i, far, maxf(view.vel_of(i).dot(off.normalized()), 0.0))


## The job a mid or a ruck has now (see the class notes), judged afresh each time he thinks.
func _take_square(view: BrainView) -> void:
	var held := _holding(view)
	var ruck := _duties.has("ruck")
	_blocking = false
	if view.ball_mode == BrainBall.Mode.HELD and view.ball_holder == _me:
		job = ""
		why = "he has it"
		return
	if _his_man >= 0 and not (ruck and not _hit):
		if held == -_side and view.ball_holder == _his_man:
			job = "press"
			why = "his man has it: he goes at him"
		elif held == 0 and _hit and _gets_there_first(view, _side) == _me:
			job = "contest"
			why = "he is the first of his side to it"
		else:
			job = "tag"
			why = "he stays on the man he is set to tag"
		return
	if held == -_side:
		if _is_nearest_to(view, view.ball_holder):
			job = "press"
			why = "their ball: he is nearest, he goes at the man with it"
		elif ruck and not _holds("Mobile Ruck"):
			job = "man"
			why = "their ball: he looks to defend his opponent ruckman"
		elif _is_next_nearest_to(view, view.ball_holder) and _backs_up(view):
			job = "press"
			why = "their ball: backing up the tackle is worth more than minding his man"
		else:
			job = "man"
			why = "their ball: he minds his man"
	elif held == _side:
		job = "support"
		why = "our ball: he runs to be an option"
	elif ruck and not _hit:
		job = "ruck"
		why = "his side's ruck"
	elif not _thrown:
		job = ""
		why = ""
	elif not _hit:
		if not ruck and _tapped_to() == _me:
			job = "support"
			why = "the ball is up and his ruck means to tap it to him: he gets moving, to take it on the run"
		else:
			job = "contest"
			why = "the ball is thrown up"
	elif _gets_there_first(view, _side) == _me:
		job = "contest"
		why = "he is the first of his side to it"
	else:
		var pick := _loose_ball(view)
		job = "support" if pick == "block" else pick
		_blocking = pick == "block"
		match pick:
			"contest":
				why = "a team-mate is nearer it: going in too is worth most"
			"block":
				why = "a team-mate goes for it: putting his body in the way for him is worth most"
			_:
				why = "a team-mate goes for it: being the option for the handball is worth most"


## Whether a man not first to the loose ball goes in too ("contest"), puts his body in the way
## of the opponent who would beat his team-mate to it ("block"), or runs to be the option for the
## handball ("support"): whichever is worth most to his side, as he sees it now.
## - going in: how much more likely his side is to win it with him in the race as well, times
##   what winning it rather than losing it is worth;
## - blocking: the chance he is in that man's way before him, times how much more likely his
##   team-mate then is to win it against the next man of theirs, times the same;
## - support: the chance his team-mate wins it, times what it adds to have it handballed to him
##   where he is rather than kept where it is won (won under pressure when one of theirs is on
##   the winner before he can get rid of it, else a loose ball get).
## Each race goes by the two men's times (_beats). His DNA tilts its own: going in a Contested
## Bull's and a Mobile Ruck's, the block a Two Way Runner's.
func _loose_ball(view: BrainView) -> String:
	var mate := _gets_there_first(view, _side)
	var times: Array = []
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side and (_had or not _rucks.has(i)):
			times.append([float(_gets_to(view, i)["t"]), i])
	times.sort()
	if mate < 0 or times.is_empty():
		return "contest"
	var met: Dictionary = _gets_to(view, mate)
	var at: Vector2 = met["at"]
	var t_mate := float(met["t"])
	var t_opp := float(times[0][0])
	var t_next := float(times[1][0]) if times.size() > 1 else INF
	var swing := _ours("loose", at) + _theirs("loose", at)
	var p0 := _beats(t_mate, t_opp)
	var in_too := (_beats(minf(t_mate, float(_gets_to(view, _me)["t"])), t_opp) - p0) * swing
	var opp: int = times[0][1]
	var cut := view.pos_of(opp).lerp(at, 0.5)
	var block := _beats(_time_to(view, _me, cut), _time_to(view, opp, cut)) * (_beats(t_mate, t_next) - p0) * swing
	var won := "hard" if t_opp - t_mate < _react else "loose"
	var outlet := p0 * maxf(_ours("directed", view.pos_of(_me)) - _ours(won, at), 0.0)
	var best := "support"
	var most := outlet
	in_too = _tilted(in_too, ["Contested Bull", "Mobile Ruck"])
	block = _tilted(block, ["Two Way Runner"])
	if in_too > most:
		best = "contest"
		most = in_too
	if block > most:
		best = "block"
	return best


## Whether, with the other side holding it and a team-mate already going at the man with it, he
## goes in to back up the tackle rather than mind his man: whichever leaves them worse off, as he
## weighs it. Caught, it is a ball-up, worth nothing to either side; got away, they have the best
## they can do then that is his to answer for: the man keeping it, taken under pressure where he
## is, or the ball got to his own man ("one man pressures the carrier; the rest cover space and
## the short kick", ABC15; the rest of theirs are their own minders' to cover). Got away, nobody
## near is left to tackle him (each has had his go), so he has the time to wait for his man: by
## hand if his man is nearer than a kick can be marked (from there he is a step from a
## handball's reach at most), else by foot within the kicking range of the man with it. Minding
## him, he is on him: a handball to him is taken under pressure, and a kick to him is kept only
## if his man also beats him in the air (his Contested marking against this man's One-on-one),
## as the man with it weighs it (options). Let go, a handball to him is a handball meant for him
## and a kick to him is kept as an open kick is (BRO19, _kick_keep). The
## first man at him holds him on his chance of getting to him before the ball can be got away
## (the man's reaction from the gather) and his Pressure against the man's Strength; the second
## the same way at half the count (body.json tackle_next_man_share, DIR-2026-12-13-TACKLE), and
## his backing up counts only when the first man's tackle does not hold. So:
## - backing up: (1 - the first holds him) x (1 - he holds him) x the best they can do with his
##   man let go;
## - minding his man: (1 - the first holds him) x the best they can do with his man minded.
## Where letting his man go costs nothing (his man the man with it, or beyond the kicking range
## of the man with it), he backs up. A Two Way Runner's DNA tilts the backing up ("supporting
## pressure"). A man who has had his go at him cannot tackle him again (_had_go): he is nobody's
## first man, and never backs up.
func _backs_up(view: BrainView) -> bool:
	if _had_go.has(_me):
		return false
	var carrier := view.ball_holder
	var at := view.pos_of(carrier)
	var strength := float(view.roster[carrier]["strength"])
	var left := maxf(_any_got_at + _react - view.t, 0.0)
	var first := -1
	var soonest := INF
	for i in view.roster.size():
		if i == _me or int(view.roster[i]["side"]) != _side or _had_go.has(i):
			continue
		var t := _time_to_man(view, i, carrier)
		if t < soonest:
			soonest = t
			first = i
	var h1 := 0.0
	var p1 := 0.0
	if first >= 0:
		p1 = float(view.roster[first]["pressure"])
		h1 = _beats(soonest, left) * p1 / (p1 + strength)
	var mine := float(view.roster[_me]["pressure"])
	var h2 := _beats(_time_to_man(view, _me, carrier), left) * _next_man * mine / (mine + strength)
	var minded := _theirs("hard", at)
	var free := minded
	if _opposite >= 0 and _opposite != carrier:
		var him := view.pos_of(_opposite)
		var far := at.distance_to(him)
		var reach: float = _ranges[carrier] if carrier < _ranges.size() else _range
		if far < _mark_m:
			minded = maxf(minded, _theirs("hard", him))
			free = maxf(free, _theirs("directed", him))
		elif far <= reach:
			var keep := _kick_keep(_kick_open, float(view.roster[carrier].get("kicking", _stray_rating)), p1)
			var air := float(view.roster[_opposite]["contested_marking"])
			var on_him := keep * air / (air + float(view.roster[_me]["one_on_one"]))
			minded = maxf(minded, on_him * _theirs("set", him) - (1.0 - on_him) * _ours("loose", him))
			free = maxf(free, keep * _theirs("set", him) - (1.0 - keep) * _ours("loose", him))
	var back := -(1.0 - h1) * (1.0 - h2) * free
	var mind := -(1.0 - h1) * minded
	return _tilted(back, ["Two Way Runner"]) > mind


## The men of side `side`'s opponents within `m` m of `from`: his own side's men when `side` is
## the other side.
func _theirs_within_of(view: BrainView, from: Vector2, m: float, side: int) -> Array:
	var out: Array = []
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != side and view.pos_of(i).distance_to(from) <= m:
			out.append(i)
	return out


## True when exactly one man of his side can get to man `k` sooner than he can (_ahead_of).
func _is_next_nearest_to(view: BrainView, k: int) -> bool:
	return _ahead_of(view, k) == 1


## How many men of his side can get a hand on man `k` sooner than he can, with `k` going on as he
## is going now (ties to the first listed): with `k` standing, those nearer him; with `k` on the
## run, the man coming at him from in front gets there before the one chasing from behind. At the
## man with the ball, only those who can still tackle him count (_had_go).
func _ahead_of(view: BrainView, k: int) -> int:
	var n := BrainRules.SLOT_KEYS.size()
	var first := 0 if _side == 1 else n
	# Going at the man with the ball, a man who has had his go at him is nobody's first or
	# second: he cannot tackle him again.
	var at_holder := view.ball_mode == BrainBall.Mode.HELD and k == view.ball_holder
	if at_holder and _had_go.has(_me):
		return 2 * n
	var mine := _time_to_man(view, _me, k)
	var sooner := 0
	for i in range(first, first + n):
		if i == _me or (at_holder and _had_go.has(i)):
			continue
		var his := _time_to_man(view, i, k)
		if his < mine or (his == mine and i < _me):
			sooner += 1
	return sooner


## How long man `i` takes to get a hand on man `k`, with `k` going on as he is going now: the
## first moment, out to 8 s, at which `i` can be where `k` is then, found by the quarter second
## and then halved down to a sixty-fourth inside it (a man going at him aims at where `k` will
## be then, so a whole quarter second would have him aim a quarter second's running ahead of a
## man beside him, and run there with him); past 8 s, by the gap at `i`'s top speed.
func _time_to_man(view: BrainView, i: int, k: int) -> float:
	var from := view.pos_of(i)
	var at := view.pos_of(k)
	var going := view.vel_of(k)
	var his := view.vel_of(i)
	for q in 33:
		var t := 0.25 * q
		if _can_be_at(i, his, at + going * t - from, t):
			if q == 0:
				return 0.0
			var lo := t - 0.25
			for n in 4:
				var mid := (lo + t) * 0.5
				if _can_be_at(i, his, at + going * mid - from, mid):
					t = mid
				else:
					lo = mid
			return t
	return 8.0 + (at + going * 8.0).distance_to(from) / float(_tops[i])


## Whether man `i`, going at `his`, can be within a hand of the place `off` from him in `t` s.
func _can_be_at(i: int, his: Vector2, off: Vector2, t: float) -> bool:
	return _covers_of(i, maxf(his.dot(off.normalized()), 0.0), t) + _reach >= off.length()


## The job his position gives him now, if any, with why.
func _take_job(view: BrainView, here: Vector2) -> void:
	var theirs := _holding(view)
	if theirs != 0:
		if theirs != _side:
			job = "press" if _is_nearest_to(view, view.ball_holder) else "man"
			why = "their ball: he is nearest, he goes at the man with it" if job == "press" \
					else "their ball: he minds his opposite"
		return
	if _duties.has("man"):
		job = "man"
		why = "at a ball-up a back minds his man"
	elif _duties.has("ruck"):
		job = "contest" if _hit else "ruck"
		why = "the ball is past him: he goes at it" if _hit else "his side's ruck"
	elif _duties.has("contest") and _thrown:
		job = "contest"
		why = "the ball is thrown up"
	elif _duties.has("wing_join") and _hit:
		var near := _comes_down(view).y * here.y > 0.0
		job = "wing_join" if near else "wing_hold"
		why = "the ball is coming down on his side" if near else "the ball is coming down on the other side"


## What he does with the ball, into `out` (see the class notes): every option he has, each
## worth what it is likely to bring his side in points of the next score, and he takes the one
## worth most. He runs on with it only if that is worth more than every way of giving it off
## (DIR-2026-12-13-HOLDER: "a player wont try to take on the tackler just because they can,
## they will do it if they dont have a better option at that moment"). His one look (body.json
## miss_open) can miss the men in the clear: then he weighs only what is left.
func _with_the_ball(view: BrainView, ground: BrainGround, dice, out: Dictionary) -> void:
	var here := view.pos_of(_me)
	var goal := ground.goal_centre(_side)
	var near := _theirs_within(view, here, _crowd)
	var on := _nearest_of(view, here, near)
	_blind = on >= 0 and _misses(view, on, dice, _vision_now(view))
	var ahead := on >= 0 and _misses(view, on, dice, _vision_now(view, true))
	var pressure := _pressure_of(view, on) if on >= 0 else 0.0
	var best := {"worth": -INF}
	var run := {"worth": -INF}
	for o in options(view, ground, pressure, _blind, ahead):
		if str(o["ball"]) == "run":
			run = o
		elif float(o["worth"]) > float(best["worth"]):
			best = o
	if float(run["worth"]) > float(best["worth"]):
		best = run
	for k in best:
		if k != "worth":
			out[k] = best[k]
	_forward_acts(view, here, goal, out)


## Every option he has with the ball now, each {ball, to, at or target, worth, why}: run on
## with it; handball to each team-mate it can reach; kick to each team-mate in range, where he
## will be as it comes down; or kick it long at goal. `pressure` is the Pressure of the man on
## him (0 for nobody within 3 m); `blind`, that his look missed the men in the clear, and
## `ahead`, that it missed them sending it forward (a Playmaker's Vision is higher then). A man
## who missed them does not see a kick to anybody: he can only blaze away
## (DIR-2026-12-13-KICK, "If he misses it, he blazes away as far as he can, straight at
## goal").
## - a handball comes off unless it goes straight to the man on him (body.json
##   handball_astray, by his Handballing and that man's Pressure); it is then worth the ball to
##   his team-mate where he is (taken under pressure when one of theirs is within 2 m of him,
##   else a handball meant for him), and if it goes astray, the ball to them where he is;
## - a kick to a team-mate is kept 70 in 100 to an open target (BRO19) by the usual kick, and
##   more or less as his kick flies tighter or wider than that (_kick_keep); to a man with one
##   of theirs on him, only if he also beats that man in the air (his Contested marking against
##   the other's One-on-one, the share of the two); kept, it is his mark there; lost, their
##   loose ball there;
## - a long kick at goal is kept 48 in 100 (OSH06) by the usual kick, the same way;
## - running on: the way worth most of those every 15 degrees from straight at goal out to
##   square across (_best_run); along it, for each quarter second out to 4 s from when he has
##   had his reaction since he gathered it, the chance he still has it there (each of theirs
##   who has not yet had his go gets one, his best chance of getting to him anywhere on the
##   way so far, and
##   tackles him as the tackle goes, his Pressure against this man's Strength), times the ball
##   in his hands there with whoever can be within 3 m of him by then on him; caught, it is a
##   ball-up, worth nothing to either side.
## The ball in a man's hands, his own run on or a team-mate's after a handball or a mark, is
## worth what he can then do with it, one step on (_held_worth).
## His DNA tilts its own: a Playmaker's running on and his sending it forward on the move ("bursts
## away either by hand or foot or with run and carry"), a Contested Bull's handball to his
## playmaker ("handball to the playmaker").
func options(view: BrainView, ground: BrainGround, pressure: float, blind: bool, ahead := false) -> Array:
	var here := view.pos_of(_me)
	var goal := ground.goal_centre(_side)
	_attack = goal
	_defend = ground.goal_centre(-_side)
	var moving := view.vel_of(_me) != Vector2.ZERO
	var out: Array = []
	var run := _best_run(view, ground, here, goal)
	out.append({"ball": "run", "target": here + (run["way"] as Vector2) * here.distance_to(goal),
			"worth": _tilted(float(run["worth"]), ["Playmaker"]),
			"why": "running on with it is worth most"})
	var astray := 0.0
	if pressure > 0.0:
		var hands := float(view.roster[_me].get("handballing", _hb_rating))
		astray = clampf((1.0 - (_hb_good + _hb_per_point * (hands - _hb_rating))) * _hb_fault * pressure / _usual_pressure, 0.0, 1.0)
	var kicks := float(view.roster[_me].get("kicking", _stray_rating))
	for i in view.roster.size():
		if i == _me or int(view.roster[i]["side"]) != _side:
			continue
		var at := view.pos_of(i)
		var clear := _theirs_within(view, at, _clear).is_empty()
		var missed := ahead if moving and at.distance_to(goal) < here.distance_to(goal) else blind
		if missed and clear:
			continue
		if BrainBall.handball_velocity(here, at, view.vel_of(i), 0.0, _most, _g) != Vector3.ZERO:
			var his := _nearest_of(view, at, _theirs_within(view, at, _crowd))
			var on_him := _pressure_of(view, his) if his >= 0 else 0.0
			var w := (1.0 - astray) * _held_worth(view, i, "directed" if clear else "hard", at, on_him) - astray * _theirs("loose", here)
			if _feeds.has(i):
				w = _tilted(w, ["Contested Bull"])
			if moving and at.distance_to(goal) < here.distance_to(goal):
				w = _tilted(w, ["Playmaker"])
			out.append({"ball": "handball", "to": i, "worth": w,
					"why": "a handball to him is worth most" if clear else "a handball to him, with a man on him, is worth most"})
		var takes := _will_be(view, here, i)
		if not _in_kicking_range(here, takes) or (ahead if moving and takes.distance_to(goal) < here.distance_to(goal) else blind):
			continue
		var open := _clear_there(view, here, takes)
		var keep := _kick_keep(_kick_open, kicks, pressure)
		if not open:
			var his := _nearest_of(view, takes, _theirs_within(view, takes, INF))
			var air := float(view.roster[i]["contested_marking"])
			keep *= air / (air + float(view.roster[his]["one_on_one"]))
		var kw := keep * _held_worth(view, i, "set", takes, 0.0) - (1.0 - keep) * _theirs("loose", takes)
		if moving and takes.distance_to(goal) < here.distance_to(goal):
			kw = _tilted(kw, ["Playmaker"])
		out.append({"ball": "kick", "to": i, "at": takes, "worth": kw,
				"why": "a kick to him is worth most" if open else "a kick to him, one on one, is worth most"})
	out.append({"ball": "kick", "to": -1, "at": here + (goal - here).limit_length(_range),
			"worth": _long_worth(here, _range, kicks, pressure),
			"why": "a shot at goal is worth most" if here.distance_to(goal) <= _range else "a long kick at goal is worth most"})
	return out


## What a long kick at goal from `from` is worth to his side, as far as `far` m, by a man of
## that Kicking with a man of that Pressure on him: with the goal in reach it is a shot
## (_shot_worth); short of it, kept, his side's loose ball where it comes down; lost, theirs
## there.
func _long_worth(from: Vector2, far: float, kicking: float, pressure: float) -> float:
	if from.distance_to(_attack) <= far:
		return _shot_worth(from, kicking, pressure)
	var long := from + (_attack - from).limit_length(far)
	var lk := _kick_keep(_long_keep, kicking, pressure)
	return lk * _ours("loose", long) - (1.0 - lk) * _theirs("loose", long)


## What the ball in man `i`'s hands at `at` is worth to his side, got as `phase`: the ball there
## as the table has it, or, when more, what a long kick at goal from there is worth with a man
## of Pressure `pressure` on him (0 for nobody within 3 m; a mark is a free kick at it). He
## looks one step on: the ball in a man's hands is worth what he can then do with it.
func _held_worth(view: BrainView, i: int, phase: String, at: Vector2, pressure: float) -> float:
	var far: float = _ranges[i] if i < _ranges.size() else _range
	var kicks := float(view.roster[i].get("kicking", _stray_rating))
	return maxf(_ours(phase, at), _long_worth(at, far, kicks, pressure))


## The share of his kicks kept where the usual kick, of the usual Kicking with nobody on him, is
## kept `usual` of the time: over how far off line his kick goes against how far the usual one
## does (body.json kick_strays, the world's own spread, DIR-2026-12-13-STRAY), as a target
## that is hit is hit in proportion to how tight the kick flies; never more than all of them.
func _kick_keep(usual: float, kicking: float, pressure: float) -> float:
	return minf(usual / _wide(kicking, pressure), 1.0)


## How many times as wide as the usual kick's (kick_stray_deg) the kick of a man of `kicking`
## with a man of `pressure` on him flies: the world's own spread (BrainWorld.kick_stray_deg).
func _wide(kicking: float, pressure: float) -> float:
	return exp(_stray_per_point * (_stray_rating - kicking)) * (1.0 + (_stray_pressed - 1.0) * pressure / _usual_pressure)


## What a shot at goal from `from` is worth to his side, by a man of that Kicking with a man of
## that Pressure on him (0 for nobody within 3 m). He aims at the middle of the goal and it goes
## off line by the world's own spread (_wide; body.json kick_strays, a spread worked out from
## how often set shots go through, REPO-SET-SHOTS): between the goal posts it is a goal, between
## a goal post and its behind post a behind (goal_post_gap_m), each the next score and worth its
## points (goal_points, behind_points); wide of both it is out on the full (out_on_the_full),
## their free kick where it crosses the line, taken here by the behind post on his side.
func _shot_worth(from: Vector2, kicking: float, pressure: float) -> float:
	var sd := deg_to_rad(_stray) * _wide(kicking, pressure)
	var goal := _between(from, _post_gap * 0.5, sd)
	var scored := _between(from, _post_gap * 1.5, sd)
	var out := _attack + Vector2(0.0, (1.0 if from.y >= _attack.y else -1.0) * _post_gap * 1.5)
	return goal * _goal_points + (scored - goal) * _behind_points - (1.0 - scored) * _theirs("set", out)


## The share of kicks from `from` aimed at the middle of the goal, off line by a normal spread of
## `sd` radians, that cross the goal line within `half` m either side of its middle.
func _between(from: Vector2, half: float, sd: float) -> float:
	var aim := _attack - from
	if aim.length() < 1.0e-6:
		aim = _attack - _defend   # on the goal line itself he kicks it straight through
	var a := aim.angle_to(_attack + Vector2(0.0, half) - from)
	var b := aim.angle_to(_attack - Vector2(0.0, half) - from)
	return _normal(maxf(a, b) / sd) - _normal(minf(a, b) / sd)


## The share of a standard normal spread below `z` (ERF_P, ERF_A).
func _normal(z: float) -> float:
	var x := absf(z) / sqrt(2.0)
	var t := 1.0 / (1.0 + ERF_P * x)
	var sum := 0.0
	for k in range(ERF_A.size() - 1, -1, -1):
		sum = sum * t + float(ERF_A[k])
	var erf := 1.0 - sum * t * exp(-x * x)
	return 0.5 * (1.0 + (erf if z >= 0.0 else -erf))


## Which way running on with it is worth most, and what (see options): {way, worth}. He weighs
## each way every 15 degrees from straight at goal out to square across; a way is worth the
## best of having it each quarter second out to 4 s along it, inside the ground.
## How soon each of theirs gets to a place is read off his own sprint curve from how fast he
## is going that way, as far as he has run by the time the man with it is there and how fast
## he is going then (one step of Newton's method on the curve: close where the race is close,
## and the race is all but settled where it is not).
func _best_run(view: BrainView, ground: BrainGround, here: Vector2, goal: Vector2) -> Dictionary:
	var mine := view.vel_of(_me).length()
	var strong := float(view.roster[_me]["strength"])
	# He can do nothing new with it until he has had his reaction since he gathered it.
	var wait := maxf(_got_at + _react - view.t, 0.0)
	# Those of theirs who have had their go at him cannot tackle him again (_had_go), but they
	# are still there to be on him: a kick strays by whoever is nearest (kick_strays).
	var theirs: Array = []
	var goes: Array = []
	for j in view.roster.size():
		if int(view.roster[j]["side"]) != _side:
			theirs.append(j)
			goes.append(not _had_go.has(j))
	# Each of theirs at each quarter second: how much of his sprint curve he has run off
	# (1 - e^(-T/tau)), the same whichever way he goes.
	var spent := PackedFloat64Array()
	spent.resize(16 * theirs.size())
	for q in 16:
		for n in theirs.size():
			spent[q * theirs.size() + n] = 1.0 - exp(-(wait + 0.25 * (q + 1)) / float(_taus[theirs[n]]))
	var straight := (goal - here).normalized()
	var best := {"way": straight, "worth": -INF}
	for k in 7:
		for turn in ([0.0] if k == 0 else [1.0, -1.0]):
			var way: Vector2 = straight.rotated(deg_to_rad(15.0 * k * turn))
			var worth := _run_on(view, ground, here, way, mine, strong, wait, theirs, goes, spent)
			if worth > float(best["worth"]):
				best = {"way": way, "worth": worth}
	if not is_finite(float(best["worth"])):
		best["worth"] = 0.0
	return best


## What running on with it `way` is worth (see options and _best_run).
func _run_on(view: BrainView, ground: BrainGround, here: Vector2, way: Vector2, mine: float, strong: float,
		wait: float, theirs: Array, goes: Array, spent: PackedFloat64Array) -> float:
	var best := -INF
	# Each man of theirs gets one go at him: the best chance he has had of getting to him
	# anywhere on the way so far.
	var first := PackedFloat64Array()
	first.resize(theirs.size())
	for q in 16:
		var t := 0.25 * (q + 1)
		var at := here + way * _covers(mine, t)
		if not ground.on_ground(at):
			break
		var still := 1.0
		var on_him := 0.0
		for n in theirs.size():
			var j: int = theirs[n]
			var off := at - view.pos_of(j)
			var gap := off.length()
			var top := float(_tops[j])
			var going := minf(maxf(view.vel_of(j).dot(off / gap), 0.0), top) if gap > 0.0 else top
			var e := spent[q * theirs.size() + n]
			var ran := top * (wait + t) - float(_taus[j]) * (top - going) * e
			if gap - _crowd <= ran:
				on_him = maxf(on_him, _pressure_of(view, j))
			if not goes[n]:
				continue
			var due := 0.0
			if gap > _tackle_m:
				due = maxf(wait + t + (gap - _tackle_m - ran) / (top - (top - going) * (1.0 - e)), 0.0)
			first[n] = maxf(first[n], _beats(due, wait + t))
			var p := float(view.roster[j]["pressure"])
			still *= 1.0 - first[n] * p / (p + strong)
		best = maxf(best, still * _held_worth(view, _me, "directed", at, on_him))
	return best


## A Playmaker who has it on the move and sends it forward (nearer the goal he kicks to than he
## is) does it in his DNA's own act: out["acts"] names it for the world (FR-3, AC-2).
func _forward_acts(view: BrainView, here: Vector2, goal: Vector2, out: Dictionary) -> void:
	if not _holds("Playmaker") or view.vel_of(_me) == Vector2.ZERO:
		return
	var to := int(out.get("to", -1))
	var where: Vector2 = out["at"] if out.get("at") is Vector2 else (view.pos_of(to) if to >= 0 else here)
	if str(out.get("ball", "")) in ["handball", "kick"] and where.distance_to(goal) < here.distance_to(goal):
		out["acts"] = ["Playmaker/forward"]


## Where man `i` will be as a kick to him from `here` comes down, if he keeps his line. The
## further off he is the longer it is in the air, so it is worked out a few times over.
func _will_be(view: BrainView, here: Vector2, i: int) -> Vector2:
	var at := view.pos_of(i)
	if view.vel_of(i) == Vector2.ZERO:
		return at
	for n in KICK_PASSES:
		var off := at - here
		at = view.pos_of(i) + view.vel_of(i) * _in_the_air(off.length(), view.vel_of(_me).dot(off.normalized()))
	return at


## How long a kick of `far` m is in the air from a man running at `along` m/s down its line, to
## the nearest metre and metre a second.
func _in_the_air(far: float, along: float) -> float:
	var key := Vector2i(maxi(roundi(far), 1), roundi(along))
	var known: Dictionary = _shared["air"]
	if not known.has(key):
		known[key] = BrainBall.kick_secs(float(key.x), float(key.y), BrainBall.kick_adds(float(key.x), _boot), _kick_air, _g)
	return known[key]


## True when no opponent gets within 2 m of `at` as a kick there from `here` comes down, each
## keeping his line.
func _clear_there(view: BrainView, here: Vector2, at: Vector2) -> bool:
	var off := at - here
	var secs := _in_the_air(off.length(), view.vel_of(_me).dot(off.normalized()))
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side and (view.pos_of(i) + view.vel_of(i) * secs).distance_to(at) <= _clear:
			return false
	return true


## True when a kick from `here` to `at` can be marked and is no further than he can kick.
func _in_kicking_range(here: Vector2, at: Vector2) -> bool:
	var d := here.distance_to(at)
	return d >= _mark_m and d <= _range


## The man of `men` nearest `from`, -1 for none (the first listed of two as near).
func _nearest_of(view: BrainView, from: Vector2, men: Array) -> int:
	var best := -1
	var best_d := INF
	for i in men:
		var d := view.pos_of(i).distance_to(from)
		if d < best_d:
			best = i
			best_d = d
	return best


## Whether he misses the men in the clear on his one look since he gathered it (body.json
## miss_open, DIR-2026-12-13-MISS): by his Vision `vision` and the Pressure of man `k`, the
## nearest of theirs within 3 m when he looked. The look is drawn once and stands, whoever comes
## at him after ("One look each time he wins the ball"); a Playmaker's higher Vision
## sending it forward on the move is the same look with more Vision. With no dice (a test's
## lone think) he sees.
func _misses(view: BrainView, k: int, dice, vision: float) -> bool:
	if _look < 0.0:
		_look = dice.randf() if dice != null else 1.0
		_look_pressure = _pressure_of(view, k)
	return _look < miss_chance(vision, _look_pressure)


## His Vision as it counts now: a Playmaker's higher while he has it on the move and looks to
## send it forward, `forward` (FR-3, FR-4: it changes what he finds, not how often he looks);
## less what his Tagger takes off while he is within a tackle of him (FR-20).
func _vision_now(view: BrainView, forward := false) -> float:
	var v := float(view.roster[_me]["vision"])
	if forward and view.vel_of(_me) != Vector2.ZERO:
		v += _dna.boost(_id, "vision", ["Playmaker/forward"])
	if _tagged_by >= 0 and view.pos_of(_tagged_by).distance_to(view.pos_of(_me)) <= _tackle_m:
		v -= _dna.takes_off(str(view.roster[_tagged_by]["id"]), "vision")
	return v


## Man `k`'s Pressure on him: a Tagger's higher while he is on the man he is set to tag
## (FR-19, AC-18).
func _pressure_of(view: BrainView, k: int) -> float:
	var p := float(view.roster[k]["pressure"])
	var kid := str(view.roster[k]["id"])
	if _dna != null and str(_dna.tags.get(kid, "")) == _id and view.pos_of(k).distance_to(view.pos_of(_me)) <= _tackle_m:
		p += _dna.boost(kid, "pressure", ["Tagger/on_his_man"])
	return p


## How often a man of `vision` misses the open man with one of `pressure` on him.
func miss_chance(vision: float, pressure: float) -> float:
	var along := (vision - float(_miss_vision[0])) / (float(_miss_vision[1]) - float(_miss_vision[0]))
	return minf(float(_miss[1]) * pow(float(_miss[0]) / float(_miss[1]), along) * pressure / _usual, 1.0)


## The other side's men within `m` metres of `from`.
func _theirs_within(view: BrainView, from: Vector2, m: float) -> Array:
	var out: Array = []
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side and view.pos_of(i).distance_to(from) <= m:
			out.append(i)
	return out


## His nearest team-mate in the clear whom a handball from `here` can reach, -1 for none;
## with a `goal`, only one nearer to it than he is; with `among`, only one of those men.
func _mate_in_the_clear(view: BrainView, here: Vector2, goal := Vector2.INF, among: Array = []) -> int:
	var best := -1
	var best_d := INF
	for i in view.roster.size():
		if (not among.is_empty() and not among.has(i)) or i == _me or int(view.roster[i]["side"]) != _side:
			continue
		var at := view.pos_of(i)
		var d := at.distance_to(here)
		if d >= best_d or (goal.is_finite() and at.distance_to(goal) >= here.distance_to(goal)):
			continue
		if not _theirs_within(view, at, _clear).is_empty() \
				or BrainBall.handball_velocity(here, at, view.vel_of(i), 0.0, _most, _g) == Vector3.ZERO:
			continue
		best = i
		best_d = d
	return best


## True when nobody on his side can get to man `k` sooner than he can (_ahead_of).
func _is_nearest_to(view: BrainView, k: int) -> bool:
	return _ahead_of(view, k) == 0


## The side holding the ball, 1 or -1, or 0 when nobody is.
func _holding(view: BrainView) -> int:
	if view.ball_mode != BrainBall.Mode.HELD:
		return 0
	return int(view.roster[view.ball_holder]["side"])


## True when the end `id` of a job has come. Those in LATER never do yet.
func _has_come(id: String, view: BrainView, ground: BrainGround) -> bool:
	var held := _holding(view)
	match id:
		"hitout", "ball_past_reach":
			return _hit
		"ball_in_hand":
			return held != 0
		"beaten_to_it":
			return held == -_side
		"team_has_ball", "team_wins_it", "ball_won_back":
			return held == _side
		"carrier_disposes":
			return view.ball_holder != _going_at
		"ball_past_wrong_way":
			var home := ground.goal_centre(-_side)
			return held == -_side and Vector2(view.ball_pos.x, view.ball_pos.y).distance_to(home) \
					< view.pos_of(_me).distance_to(home)
	return false


## In to the 10 m circle's edge, straight at the middle; where he is once there.
func _to_the_circle(here: Vector2) -> Vector2:
	return here.normalized() * _edge if here.length() > _edge else here


## Where the ball in the air will come down.
func _comes_down(view: BrainView) -> Vector2:
	var land := _ball.landing(view.ball_pos, view.ball_vel)
	var at: Vector3 = land.get("at", view.ball_pos)
	return Vector2(at.x, at.y)


## Where he goes to get the ball: in the air, where it will come down; rolling,
## the first place on its way he can be at as soon as it is, else where it stops.
func _at_the_ball(view: BrainView, here: Vector2) -> Vector2:
	if view.ball_mode != BrainBall.Mode.LOOSE:
		return _comes_down(view)
	var from := Vector2(view.ball_pos.x, view.ball_pos.y)
	var roll := Vector2(view.ball_vel.x, view.ball_vel.y)
	var pace := roll.length()
	if pace <= 0.0:
		return from
	var on := roll / pace
	var stops := pace / _decel
	var mine := view.vel_of(_me).length()
	var t := 0.0
	while t < stops:
		var at := from + on * (pace * t - 0.5 * _decel * t * t)
		if _covers(mine, t) >= here.distance_to(at):
			return at
		t += LOOK_S
	return from + on * pace * pace / (2.0 * _decel)


## How far he runs in `t` s from `speed` on his own sprint curve.
func _covers(speed: float, t: float) -> float:
	var left := 1.0 - minf(speed / _top, 1.0)
	return _top * t - _top * _tau * left * (1.0 - exp(-t / _tau))


## Where he goes to take the ball on the run, into `out`: at the first place on its way he can
## get a hand to it. Flat out when it takes him all his pace to be there; with time to spare,
## so that he and the ball are there together; and with it on the grass, no faster at the last
## than he can pick it up clean.
func _meet(view: BrainView, here: Vector2, out: Dictionary) -> void:
	var first := _gets_to(view, _me)
	var soon := float(first["t"])
	_same_run = (first["at"] as Vector2).distance_to(_meets_at) <= _reach
	_meets_at = first["at"]
	out["target"] = first["at"]
	if soon <= 0.0:
		return
	var way: Vector2 = (first["at"] as Vector2) - here
	var run := way / soon
	if _covers(view.vel_of(_me).length(), soon) + _reach - way.length() <= _top * LOOK_S:
		run = way.normalized() * _top
	if view.ball_mode == BrainBall.Mode.LOOSE and soon <= _think_s:
		var rolls := Vector2(view.ball_vel.x, view.ball_vel.y)
		run = rolls + (run - rolls).limit_length(_clean)
	out["target"] = here
	out["going"] = run


## The first place on the ball's way where man `i` can get a hand to it, and how long from
## now: {at, t}. In the air it must have come down to as high as he reaches; once it has come
## down he meets it where it lands, and rolling, along its roll or where it stops; and not before
## the world lets him take it (_held_off). `t` is INF when that is no sooner than `before`.
func _gets_to(view: BrainView, i: int, before := INF) -> Dictionary:
	var from := view.pos_of(i)
	var flies := view.ball_mode != BrainBall.Mode.LOOSE
	var ball := Vector2(view.ball_pos.x, view.ball_pos.y)
	var pace := Vector2(view.ball_vel.x, view.ball_vel.y)
	var over := float(_ball.landing(view.ball_pos, view.ball_vel).get("t", 0.0)) if flies else pace.length() / _decel
	var wait := _held_off(view, i)
	var t := wait
	while t < over:
		if t >= before:
			return {"at": from, "t": INF}
		var at := ball + (pace * t if flies else pace.normalized() * (pace.length() * t - 0.5 * _decel * t * t))
		var high := view.ball_pos.z + view.ball_vel.z * t - 0.5 * _g * t * t if flies else 0.0
		if high <= float(_highs[i]):
			var off := at - from
			if _covers_of(i, maxf(view.vel_of(i).dot(off.normalized()), 0.0), t) + _reach >= off.length():
				return {"at": at, "t": t}
		t += LOOK_S
	if wait >= before:
		return {"at": from, "t": INF}
	var ends := ball + (pace * over if flies else pace * 0.5 * over)
	var last := ends - from
	return {"at": ends, "t": maxf(maxf(over, wait), _secs_to(i, maxf(last.length() - _reach, 0.0), maxf(view.vel_of(i).dot(last.normalized()), 0.0)))}


## How long from now before the world lets man `i` take the ball (BrainWorld._take), as every
## man sees it leave the hands it was in: for a reaction (reaction_s) after it does, a handball
## is the man's it is meant for; nobody else of his side may take it then, nor the tackler whose
## man got it away, nor anybody but him when it has gone astray; one of the other side may only
## when he can too; and a spill is nobody's.
func _held_off(view: BrainView, i: int) -> float:
	var left := view.ball_out_t + _react - view.t
	if view.ball_out_t < 0.0 or left <= 0.0 or i == view.ball_meant_for:
		return 0.0
	var to := view.ball_meant_for
	if to < 0 or view.ball_astray or i == view.ball_let_go_by or int(view.roster[i]["side"]) == int(view.roster[to]["side"]):
		return left
	return minf(float(_gets_to(view, to)["t"]), left)


## What he does to help, into `out`:
## - blocking (a team-mate goes for the loose ball): his body in front of the opponent nearest
##   where it will be met;
## - before the hit, on the move (a Playmaker's chance): he holds off until the throw is coming
##   down, then starts his run the way that has most room, so his ruck can hit him on the move;
## - with the ball loose and a team-mate first to it, or once his side has it, he is off: the
##   way at goal that is open, so the handball meets him on the run;
## - with the other side first to it he holds off it, 4 to 6 m behind it where there is most
##   room; a wing as far as a handball goes, on his own side.
func _support(view: BrainView, ground: BrainGround, here: Vector2, out: Dictionary) -> void:
	_kept_run = false
	var goal := ground.goal_centre(_side)
	var ball := Vector2(view.ball_pos.x, view.ball_pos.y)
	if _blocking and _hit:
		var at := ball if _holding(view) != 0 else _at_the_ball(view, here)
		_in_front_of(view, ground, _nearest_of(view, at, _theirs_within(view, at, INF)), at, out)
		return
	if not _hit:
		if _away == Vector2.ZERO and view.ball_mode == BrainBall.Mode.UP and view.ball_vel.z <= 0.0:
			_away = _way_out(view, here, goal)["way"]
		if _away != Vector2.ZERO:
			out["target"] = here + _away * here.distance_to(goal)
		return
	if _holding(view) == _side or int(view.roster[_first_there(view, 0)]["side"]) == _side:
		# One run: he changes it only when somebody shuts it.
		_kept_run = _away != Vector2.ZERO and _room_on(view, here, _away) > 0.0
		if not _kept_run:
			_away = _way_out(view, here, goal)["way"]
		out["target"] = here + _away * here.distance_to(goal)
		return
	_away = Vector2.ZERO
	var from := _comes_down(view) if view.ball_mode != BrainBall.Mode.LOOSE else ball
	var off := _far_hand if not _mids.has(_me) else 0.5 * (float(_release[0]) + float(_release[1]))
	var back := Vector2(-float(_side), 0.0) if _mids.has(_me) else (here - from).normalized()
	out["target"] = _clear_place(view, here, from, back, off)


## Round a man in his way and not through him, into `out`: with somebody within 2 m of him ahead
## and nearer his line than two men can pass, he runs at that man's shoulder, on the side he is
## nearer already, and looks again next time he thinks (a stand-in, gap S-avoidance).
func _go_round(view: BrainView, here: Vector2, out: Dictionary) -> void:
	var to: Vector2 = out["target"]
	var on := (to - here).normalized()
	var left := here.distance_to(to)
	var nearest := _clear
	for i in view.roster.size():
		var off := view.pos_of(i) - here
		var ahead := off.dot(on)
		if i == _me or ahead <= 0.0 or ahead > minf(nearest, left) or absf(on.cross(off)) >= 2.0 * _half:
			continue
		nearest = ahead
		var shoulder := on.orthogonal() * (2.0 * _half if on.cross(off) > 0.0 else -2.0 * _half)
		out["target"] = here + (off + shoulder).normalized() * left
		out["going"] = Vector2.ZERO


## The place `off` m from `from`, anywhere from `way` out to square either side of it, that is
## in the clear and nearest him; with none, the one with most room.
func _clear_place(view: BrainView, here: Vector2, from: Vector2, way: Vector2, off: float) -> Vector2:
	var best := here
	var best_worth := -INF
	for k in range(-6, 7):
		var at := from + way.rotated(deg_to_rad(15.0 * k)) * off
		# In the clear is in the clear: then the nearest such place to him.
		var worth := minf(_room(view, at), _clear) - 0.01 * here.distance_to(at)
		if worth > best_worth:
			best_worth = worth
			best = at
	return best


## The man of `side`, or with 0 of everybody, who gets a hand to the loose ball first, not
## counting a ruck until somebody has had it since the throw.
func _gets_there_first(view: BrainView, side: int) -> int:
	if _shared["t"] != view.t:
		_shared["t"] = view.t
		(_shared["first"] as Dictionary).clear()
	var known: Dictionary = _shared["first"]
	if not known.has(side):
		var best := -1
		var best_t := INF
		for i in view.roster.size():
			if (side != 0 and int(view.roster[i]["side"]) != side) or (not _had and _rucks.has(i)):
				continue
			var t := float(_gets_to(view, i, best_t)["t"])
			if best < 0 or t < best_t:
				best = i
				best_t = t
		known[side] = best
	return known[side]


## A Tagger's place with his man, into `out` (see the class notes): between his man and the
## ball once it is near enough to shepherd; goal side of him, an arm's reach off, until then.
func _tag(view: BrainView, ground: BrainGround, out: Dictionary) -> void:
	_in_front_of(view, ground, _his_man, Vector2(view.ball_pos.x, view.ball_pos.y), out)


## In the way of man `him` as he goes for `at`, going with him, into `out`: shoulder to
## shoulder when the ball is near enough to him to shepherd, else goal side of him.
func _in_front_of(view: BrainView, ground: BrainGround, him: int, at: Vector2, out: Dictionary) -> void:
	var his := view.pos_of(him)
	var ball := Vector2(view.ball_pos.x, view.ball_pos.y)
	if _hit and ball.distance_to(his) <= _shepherd and at != his:
		out["target"] = his + (at - his).normalized() * minf(2.0 * _half, at.distance_to(his))
	else:
		out["target"] = his + (ground.goal_centre(-_side) - his).normalized() * _reach
	out["going"] = view.vel_of(him)


## Whom he means to tap it to, while the ball is up (DIR-2026-12-13-TAPWHO), -1 for his usual
## place, the level mid over his hitting shoulder. Of his mids not set to tag, the one a tap is
## worth most to: the ball meant for him where he is, times the chance he gets to where it comes
## down before the nearest of theirs (_beats); his playmaker's worth tilted a fifth up ("The
## ruck looks for his playmaker first"). He can miss it, as a man with the ball misses the open
## man, by his Vision and the Pressure of the ruck against him, one look a throw: then he taps it
## to his playmaker regardless ("a ruck with poor Vision hits it to the playmaker anyway"), or
## with none to his usual place. He makes up his mind once, as the ball goes up, and it stands
## until the hit, so his mids can go off it (_shared "tap": side -> [the throw's time, the mid]).
func _taps_to(view: BrainView, dice) -> int:
	if not _shared.has("tap"):
		_shared["tap"] = {}
	var held = (_shared["tap"] as Dictionary).get(_side)
	if held is Array and float(held[0]) == _thrown_at:
		return int(held[1])
	var down := _comes_down(view)
	var best := -1
	var most := -INF
	var feed := -1
	for m in _winners:
		var tilt := _dna.tilt(str(view.roster[m]["id"]), ["Playmaker"])
		if tilt > 1.0 and feed < 0:
			feed = m
		var theirs := INF
		for i in view.roster.size():
			if int(view.roster[i]["side"]) != _side and not _rucks.has(i):
				theirs = minf(theirs, _time_to(view, i, down, _reach))
		var w := _beats(_time_to(view, m, down, _reach), theirs) * _ours("directed", view.pos_of(m))
		w += (tilt - 1.0) * absf(w)
		if w > most:
			most = w
			best = m
	var look: float = dice.randf() if dice != null else 1.0
	if _opposite >= 0 and look < miss_chance(_vision_now(view), _pressure_of(view, _opposite)):
		best = feed
	(_shared["tap"] as Dictionary)[_side] = [_thrown_at, best]
	return best


## The mid his side's ruck means to tap this throw to (-1 before he has said).
func _tapped_to() -> int:
	var held = (_shared.get("tap", {}) as Dictionary).get(_side)
	return int(held[1]) if held is Array and float(held[0]) == _thrown_at else -1


## Whichever of `men` has most room, -1 for none.
func _most_room(view: BrainView, men: Array) -> int:
	var best := -1
	for m in men:
		if best < 0 or _room(view, view.pos_of(m)) > _room(view, view.pos_of(best)):
			best = m
	return best


## How far the nearest opponent is from `at`, in m.
func _room(view: BrainView, at: Vector2) -> float:
	var best := INF
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side:
			best = minf(best, view.pos_of(i).distance_to(at))
	return best


## His way out from `here`: {way, room}. He looks every 15 degrees, from straight at `goal` out
## to square across, and takes the first that is open (_room_on). With every way shut he takes
## the one with most room, and `room` is nothing or less.
func _way_out(view: BrainView, here: Vector2, goal: Vector2) -> Dictionary:
	var best := {"way": (goal - here).normalized(), "room": -INF}
	for k in 7:
		for turn in ([0.0] if k == 0 else [1.0, -1.0]):
			var way: Vector2 = (goal - here).normalized().rotated(deg_to_rad(15.0 * k * turn))
			var room := _room_on(view, here, way)
			if room > float(best["room"]):
				best = {"way": way, "room": room}
		if float(best["room"]) > 0.0:
			return best
	return best


## How far the nearest opponent would still be from getting an arm to him if he ran `way` from
## `here` for as long as it takes to react twice, each man at his own speed: nothing or less
## and somebody can shut it.
func _room_on(view: BrainView, here: Vector2, way: Vector2) -> float:
	var mine := view.vel_of(_me).length()
	var room := INF
	for q in range(1, 5):
		var t := 0.5 * _react * q
		var at := here + way * _covers(mine, t)
		for i in view.roster.size():
			if int(view.roster[i]["side"]) == _side:
				continue
			var off := at - view.pos_of(i)
			var his := maxf(view.vel_of(i).dot(off.normalized()), 0.0)
			room = minf(room, off.length() - _covers_of(i, his, t) - _reach)
	return room


## The man of `side`, or with 0 of everybody, who gets a hand to the loose ball first; not a
## ruck (but himself) until somebody has had it since the throw.
func _first_there(view: BrainView, side: int) -> int:
	var best := _me
	var best_t := float(_gets_to(view, _me)["t"])
	for i in view.roster.size():
		if i == _me or (side != 0 and int(view.roster[i]["side"]) != side) or (not _had and _rucks.has(i)):
			continue
		var t := float(_gets_to(view, i, best_t)["t"])
		if t < best_t:
			best = i
			best_t = t
	return best


## How long man `i` takes to run `far` m from `speed`, in s.
func _secs_to(i: int, far: float, speed: float) -> float:
	var lo := 0.0
	var hi := far / float(_tops[i]) + float(_taus[i])
	for n in 20:
		var mid := 0.5 * (lo + hi)
		if _covers_of(i, speed, mid) < far:
			lo = mid
		else:
			hi = mid
	return hi


## How far man `i` runs in `t` s from `speed` on his own sprint curve.
func _covers_of(i: int, speed: float, t: float) -> float:
	var left := 1.0 - minf(speed / float(_tops[i]), 1.0)
	return float(_tops[i]) * t - float(_tops[i]) * float(_taus[i]) * left * (1.0 - exp(-t / float(_taus[i])))

