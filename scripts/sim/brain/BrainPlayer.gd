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
## - ruck: his contest moves him (BrainRuckContest). Once the ball has been hit he plays as anyone would
##   (below; DIR-2026-12-21-RUCK);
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
## - lead: where and when a forward leads is not sourced (gap F11), so he holds his place and has no job;
## - press: once the other side has the ball, one man goes straight at the man
##   with it (ABC15): of those who would, the one of his side who can get a hand on him soonest,
##   with him going on as he is going, each man judging it afresh as he thinks, a stand-in, as no
##   source says which man goes (gap S-press-who). One who is not on his way to him yet has his reaction to
##   spend first (_turns_to), so nobody takes over from a man on his way unless he is sooner even so. Anyone
##   already on him, behind him or on his way would; a man in front of him with a man of his own to mind only
##   when he is very likely to stop him, and he is not about to get rid of it (_would_go: "he would only attack
##   Neale if he could realistically stop him with a high likelihood", DIR-2026-12-22-INTERCEPT). The man whose
##   own man has it goes at him whoever is sooner, until he has had his go: minding a man with the ball is going at him, the builder's own
##   reading. Once the man with it is close enough to kick the
##   goal himself the nearest of those in front goes at him as well when that is better than
##   leaving him alone (_leaves_his_man, DIR-2026-12-23-IN-RANGE). He runs flat out, across with the man
##   and at him with the pace that leaves (BrainMovement._at_place, DIR-2026-12-22-RUN-WITH). His job is
##   over once that man no longer has it, and he takes the one his position gives him with the ball
##   loose, or with the next man who has it; and once a team-mate can get to him sooner, unless
##   backing that man up is worth more than minding his own (_presses): the rest cover;
## - intercept: once the other side has the ball, one man at most plays off his own man to cut off the
##   kick he reads ("if Howes is a good interceptor he will attempt to read where Neale is intending
##   to pass and try to intercept it / if hes not a good interceptor he will just try to sure up
##   Morris", DIR-2026-12-22-INTERCEPT): the kick worth most to the man with it, long at goal
##   or to a man, by the same sum he makes himself (_read). Only a good interceptor goes, a man with
##   the Interceptor DNA or one who reads the play better than the league's middle back (body.json
##   good_interceptor_rating), and only when it is worth more than minding his man: how often he
##   reads it right, by his Reading the play, gets there in time and beats the man it is to, against
##   what his man left free costs when he is wrong; never when the man with it would then sooner
##   give it to his man (_bet). When the kick is to his own man he stays on him;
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
## nothing; a ball-up is worth nothing to either, a free kick what a free kick there is). Nobody
## rolls dice for a choice: the same picture gives the same choice. Chance is only in how a thing
## comes off (the world's tackle, handball and kick), and in his one look, which can miss the open
## man (body.json miss_open, his rule). The chances an option comes off are the sourced ones the
## world plays by, and who gets to a place first goes by the two men's times, on a logistic spread
## (M-PC).
## His DNA tilts the weighing, never the picture: a holder tries his DNA's thing 12 times where
## a man without it tries 10 (DIR-2026-12-21-DNA-TRIES), so he makes more of an option that is his
## DNA's thing, whichever way it lies, by that thing's own pull, measured to come out 12 for 10
## (DIR-2026-12-22-DNA-PULL), at every tier, locked or not
## (DIR-2026-12-17-DNA-SAME, FR-1, FR-2). However big the pull, a thing that would bring his side nothing
## stays worth nothing and a loss stays a loss (_tilted, LEAST_CHANCE): the game state comes first (FR-11).
##
## With the ball in his hands he has no job. His options (options): run on with it, whichever
## way from straight at goal to square across is worth most (_best_run), each worth the ball in
## his hands at each quarter second along it out to 4 s, times the chance nobody of theirs has
## tackled him by then, less the free kicks for holding the ball it costs him; a handball to each
## team-mate it can reach; a kick to each team-mate in range, where he will be as it comes
## down; or a long kick straight at goal (on_ball.json worth). With one man on him he takes him
## on only when that is worth most ("a player wont try to take on the tackler just because they
## can, they will do it if they dont have a better option at that moment", DIR-2026-12-13-HOLDER).
## His one look each time he wins the ball, by his Vision and the Pressure of the man on him,
## can miss the men in the clear: then he weighs only what he saw, and the only kick he sees is
## the blaze straight at goal (DIR-2026-12-13-KICK).
## Running on, he bounces it when the Laws ask him to (Law 18.13(c), DIR-2026-12-22-REAL-RULES:
## "people have to bounce every so often"), as late as they and his next look round let him; or now,
## when a man would otherwise get to him with it out of his hands and that is worth more. Until it is
## back in his hands he runs on where he was going.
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
## - one of theirs is to have it before any of his side: he goes at that man when it is his own man, or
##   when he is on his way at him already (_his_to_go_at, the builder's own);
## - not first (_loose_ball), he goes in for it as well, puts his body in the way of the man
##   of theirs who would beat his team-mate to it (block, DIR-2026-12-13-BLOCKS), runs to be
##   the option for the handball (support), or goes to his own man for when theirs win it (man):
##   whichever is worth most. Going in tilts for a Contested Bull and a Mobile Ruck ("more likely to
##   engage the contest, get the ground ball", MIDROLES; "after the tap he will hunt the ball", DNA
##   sheet), the block for a Two Way Runner ("blocking at stoppages", DNA sheet). A man going in goes
##   to the first place on the ball's way he can get a hand to it, and gets there with it (_meet,
##   DIR-2026-12-13-ONTHERUN), or, when one of theirs is to have it before him, at that man ("one man
##   pressures the carrier", ABC15; _beaten_by, the builder's own);
## - at the ball, he times his grab ("players will time their grab when the ball has kicked up into an easier grabbing
##   position", DIR-2026-12-25-LOOSE). He sees where the ball goes (_path): in the air just as it will, off the grass as
##   balls usually come up (BrainBall.usual_hop), for nobody can tell which end of an oval ball lands. With time to spare he
##   waits for the top of its hop, but only while that costs his side none of its chance (LEAST_CHANCE, the builder's own).
##   How it does come up is the ball's: no line says how often he drops one;
## - or he knocks it on instead of taking it, a tap on (_knocks_on, DIR-2026-12-25-KNOCKON: "knowing that if they posess it
##   then they're likely to be tackled immediately, if they slap the ball forward they give themselves a chance to either get
##   some distance from their man and collect the ball safely, or tap it forward to a teammate who can take it and go"). He
##   weighs what taking it brings, caught as soon as their men can be on him (_caught), against knocking it to each
##   team-mate he sees, onto that man's run, and into the space round him for himself: who gets to it first from there
##   (_chasers), and what they have with the men about, over where his hand may send it (KNOCK_SPOTS, by his Handballing). With
##   nobody near enough to beat him to it or tackle him he just takes it. His one look, by his Vision, can miss the men in the
##   clear, as when he has it: once for each time it is loose somewhere new (FRESH);
## - their ball: the one of his side soonest to the man with it, of those who would, goes at him
##   (press); the next soonest goes too when backing up the tackle is worth more than minding his
##   man (_backs_up), which tilts for a Two Way Runner ("supporting pressure"); the rest mind their
##   men, or play off them to cut off the kick (intercept). A ruck without Mobile Ruck minds the
##   other ruck ("he looks to defend his opponent ruckman if the enemy win the ball", 21 Dec); with
##   it he plays as anyone would;
## - our ball: he runs to be an option (support);
## - with the throw up and the ball not yet hit, a mid goes to the circle's edge; the mid his ruck means to
##   tap it to stands off until the throw starts down, then runs the way his ruck called, takes the tap
##   on the run and keeps running ("Daicos should be reading the tap and collecting it on the run, breaking
##   out into space if possible ... he shouldnt be standing flat footed waiting for anything",
##   DIR-2026-12-13-ONTHERUN; _on_way);
## - a Tagger set to tag a man (by hand: no coach sets one yet) stays on him the whole time, his
##   body between his man and the ball once it is near, goal side of him until then, "like
##   theyre attached by a cable" (tag; a locked Tagger too, FR-28); he goes at him when his man
##   has it, and goes for a loose ball only when he is to have it before any of theirs.
## Before the ball goes up a ruck says whom he means to tap it to, and he looks again while it is up (_taps_to,
## "He reads who's free", DIR-2026-12-13-TAPWHO): the mid not set to tag a tap is worth most to, of those it
## gets to with nobody else's hands on its way (one of theirs tight on him goes with him, _tight_on); his
## playmaker's worth pulled up (Playmaker/gets the tap, "The ruck looks for his playmaker first"). His mids know it
## from him ("75-80% of taps go to the planned" place, TW-CB).
## Until somebody has had the ball nobody counts on a ruck to be first to it: he may still be
## in the air, or standing where he came down (_gets_there_first).
##
## The forwards, the backs and the wings play their position (the jobs above) until the brain
## asks each DNA of them (spec phase 3), and any of them goes for a loose ball when he is the
## first of his side to it. One DNA of theirs is asked already: an Interceptor makes more of
## leaving his man for the kick he reads ("quick to react to an opponents forward entry"). What
## his tier adds waits for the intercept itself: a ball-up ends at the kick.
##
## He answers a happening (0.7 s of his old line, BrainMovement.react) only when
## it changes where he runs (DIR-2026-12-11-REACT): the hit, the ball landing
## and a gather, for a man going at the ball (unless he still meets it within an
## arm's reach of where he meant to), one off his man to cut off a kick, who has another man's to
## read, one going at the man with it, who has another man to go at, or one given another job by it; a handball
## or a spill out of a tackle, for a man given another job by it; and his
## own job changing with nothing else new. A back re-reckoning a man who is
## running never does; nor does one already going at a man who takes the ball and still going
## at him, nor a tagger with the man he is set to tag: that man taking the ball, or giving it off,
## leaves their run as it was.
##
## One per man and per match, no statics: matches played side by side share
## nothing.

## The ends he can tell now.
const SEEN := ["hitout", "ball_past_reach", "ball_in_hand", "beaten_to_it", "team_has_ball", "team_wins_it",
		"ball_won_back", "ball_past_wrong_way", "carrier_disposes", "another_sooner", "man_first", "ball_marked", "mark_held",
		"ball_on_ground", "defender_wins_it"]
## The ends that wait for a later step (leads, the help behind a back, the
## kick gone past him), so never come yet.
const LATER := ["cover_behind", "ball_turned_over", "ball_kicked",
		"ball_kicked_past", "beaten_to_lead", "turnover", "switch_to_him", "not_gaining", "man_lost",
		"team_well_behind"]
const PHASE := "P1"
## The three mids in the square.
const MIDS := ["C", "IL", "IR"]
## How finely he looks along a rolling ball's way for where to meet it, in s: a
## setting of the arithmetic, not football.
const LOOK_S := 0.025
## How many quarter seconds on he weighs running with it, out to 4 s: the same.
const RUN_LOOKS := 16
## How many times over he works out where a running man meets a kick: another setting of the
## arithmetic.
const KICK_PASSES := 6
## The least chance he counts at all, of getting somewhere first or of changing who does: the same.
const LEAST_CHANCE := 0.01
## What puts a free ball somewhere new, so that a man looks up afresh for whom to knock it on to.
const FRESH := ["throwup", "hitout", "no_hitout", "gather", "handball", "spill", "knock_on"]
## How far on he follows the ball's way, in looks of LOOK_S (10 s, longer than any ball is loose), and how finely he looks
## round for room to knock it on into: the ways, and how many places along each, out to as far as a handball goes. The same.
const PATH_LOOKS := 400
const KNOCK_WAYS_DEG := 30.0
const KNOCK_CUTS := 4
## How many times on its way down, or along the grass, he looks whether a man is there.
const KNOCK_LOOKS := 3
## Where his hand can meet the ball, across it and up or down it, in spreads of how far off its middle he is.
const KNOCK_SPOTS: Array[Vector2] = [Vector2.ZERO, Vector2(1.7320508, 0.0), Vector2(-1.7320508, 0.0), Vector2(0.0, 1.7320508), Vector2(0.0, -1.7320508)]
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
## How many throws he has heard.
var _throws := 0
## The men who have had their go at the man with the ball now and missed: the world gives none
## of them a second go at him (BrainWorld, "broken_tackle", DIR-2026-12-13-TACKLE), so none of
## them can tackle him again until the ball changes hands. Heard from the news, as each man
## hears it.
var _had_go: Dictionary = {}
## The man he is going at with the ball, -1 for none.
var _going_at := -1
## The man of theirs this think sends him at, who has the ball or will have it (_go_at), -1 for none: his side
## sees it (_shared "on", man -> the man he goes at, or is set to tag and goes with; "off", when he can be running at him).
var _after := -1
## The man he is running with (-1 for none), how that man was going when he last looked at him,
## and when that was.
var _with := -1
var _with_vel := Vector2.ZERO
var _with_t := -1.0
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
## ratings those are for, high share first (against a usual presser); and his one look since he
## gathered it, as the draw it came out on (0 to 1; he misses when it is under his chance of
## missing), -1 before he has taken it, with the Pressure of the man on him when he took it;
## and whether, on it, he missed the men in the clear.
var _miss: Array = []
var _miss_vision: Array = []
var _look := -1.0
var _look_pressure := NAN
## The same one look, for whom to knock a loose ball on to: once for each time it is loose somewhere new (FRESH).
var _eye := -1.0
var _eye_pressure := NAN
## The world's dice, for that look alone; how far off its middle he hits a ball he knocks on (body.json knock_on_off_cm),
## in m, and half the ball's width.
var _dice = null
var _knock_wild := NAN
## Where he means to knock the ball on to; until when he carries the line he is on, and when the last thing he has not
## answered happened (-1 for nothing), as he thinks.
var _knock_at := Vector2.INF
var _stuck_t := -INF
var _news_t := -1.0
## His hand on the ball (BrainTap.knock).
var _hand: BrainTap = null
var _ball_wide := NAN
## A running bounce (body.json run_bounce): how far a man may run without one, in m, the share of his
## top speed he has while it is out of his hands, and how far off flat he strikes it, in degrees; the
## world's step, in s; the most a free kick anywhere can be worth to the side it goes against, in
## points; and where he was running when he last asked for one.
var _bounce_every := NAN
var _bounce_top := NAN
var _bounce_tilt := NAN
var _step_s := NAN
var _free_least := NAN
var _bounce_to := Vector2.INF
## Whether, on the last run weighed (_run_on), one of theirs would first get to him with it out of his hands.
var _met_out := false
var _blind := false
## The shortest kick that can be marked, and how far he can kick, in m.
var _mark_m := NAN
var _range := NAN
## How many times over an opponent's One-on-one counts against a man's Contested marking (body.json mark_stop_counts).
var _stop_counts := NAN
## His side's three mids, and the mids among them holding the Playmaker DNA and those not
## set to tag, as men; and every man's top speed and sprint curve.
var _mids: Array = []
var _feeds: Array = []
var _winners: Array = []
## Where he means to get a hand to the loose ball, or which man of theirs he goes at instead (-1 for none),
## and whether that is within an arm's reach of where he meant to when he last thought, or the same man: then
## nothing has changed his run.
var _meets_at := Vector2.INF
var _meets_him := -1
var _same_run := false
## True when he is off on his run (_away), flat out, and was so when he last thought.
var _on_way := false
## The two rucks, as men; and whether anybody has had the ball since the throw.
var _rucks: Array = []
var _had := false
var _tops: Array = []
var _taus: Array = []
## How high each man reaches standing, and he himself; and how high a ruck's hand is as he hits it, in
## the middle of what rucks get of a good leap (body.json ruck_jump_running_m, ruck_leap_share).
var _highs: Array = []
var _high := NAN
var _hit_high := NAN
## Where the umpire lets go of the throw, and how high he throws it as a rule (body.json throw_release_m,
## throw_top_ratio): every man knows about how long it is in the air.
var _throw_from := NAN
var _throw_top := NAN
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
## True when that run is back at the ball, to be near enough to it for a handball again (_way_out).
var _comes_back := false
## How long the best run looked at last (_run_on) goes on for, in s from now.
var _best_for := 0.0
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
var _ground: BrainGround = null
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
var _reach_in := NAN
## The turn every man makes (DIR-2026-12-22-TURN): the most sideways push in a bend and the
## hardest he brakes, in m/s2 (BrainMovement.turn_plan).
var _bend := NAN
var _brake := NAN
## Whether he is putting his body in the way for the team-mate going for the ball (block) and where he stands to do
## it, and the tackle reach, in m: how close a Tagger is to his man while he is on him.
var _blocking := false
var _stands_at := Vector2.ZERO
var _tackle_m := NAN
## How far each man can kick, what the boot adds to a kick and how hard the air holds it back.
var _ranges: Array = []
var _boot: Array = []
var _kick_air := NAN
## What all 36 work out the same, kept so it is worked out once: who gets to the loose ball
## first at the time "t", by side (0 for both), and how long a kick is in the air; and what a side sees of its
## own men: who is going at whom ("on"), and from when ("off").
var _shared := {}
## Whom each of the 36 minds (opposites, minded), as every man knows it.
var _whom: Array = []
## Reading a pass (body.json read_pass): [low, high] of how often a man is right, and the two Reading
## the play ratings those are for; and the Reading the play a man with no Interceptor DNA has to
## better to be a good interceptor.
var _read_share: Array = []
var _read_rating: Array = []
var _good_reads := NAN
## How soon he has to have a hand on the man with it, once he has started, to be as sure of him as
## sure_to_stop asks, and how late he can be to a place and still be first there LEAST_CHANCE of the
## time, in s.
var _sure_by := NAN
var _late := NAN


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
	var tall := 0.0
	for sheet in sheets:
		tall += float((sheet.get("RUCK", {}) as Dictionary).get("height_cm", 0.0)) / 200.0
	var shared := {"t": -1.0, "first": {}, "air": {}, "tap": {}, "goes": {}, "read": {}, "out": {}, "on": {}, "off": {}}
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
			mind._throw_top = mind._data.need("throw_top_ratio") * tall
			mind._ranges = ranges
			mind._shared = shared
	var whom: Array = minds.map(func(m): return m._opposite)
	for m in minds:
		(m as BrainPlayer)._whom = whom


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


## One of theirs, as the man with the ball weighs running on with it (_run_on): where he is, his
## speed and way, his top speed and sprint curve, how far he could run by each quarter second, how
## long before he starts at him, his Pressure in a tackle and on him, whether he still has his go,
## the most he has had to spare getting to him anywhere on the way so far (less than none: the least
## he has been late by), his chance of being there by it, and of holding him then for a free kick.
class Chaser extends RefCounted:
	var at := Vector2.ZERO
	var s := 0.0
	var head := Vector2.RIGHT
	var top := 0.0
	var tau := 0.0
	var runs := PackedFloat64Array()
	var waits := 0.0
	var tackles := 0.0
	var presses := 0.0
	var goes := true
	var early := -INF
	var chance := 0.0
	var pays := 0.0


## The running bounces a man's run takes, as he and the men after him reckon them, a quarter second
## at a time (body.json bounce_every_m, run_bounce). His next is as late as the Laws let it be, unless
## he takes it sooner, and he can do nothing with the ball while it is out. Any after that only slow
## him: he has the whole way from one to the next to pick his time.
class Bounces extends RefCounted:
	var every := 0.0
	## How long the ball falls and how long it then rises (BrainBall.bounce_secs), and how much
	## slower he is the while, in m/s.
	var secs := Vector2.ZERO
	var slower := 0.0
	## How far he has run since he got it or it last touched the grass, in m; whether his next bounce
	## has begun, and when he lets it go and has it back in his hands, in s from now; how much of this
	## quarter second he still has it when he has to let it go in it (-1 when he does not); and how far
	## his bounces have put him back, in m.
	var ran := 0.0
	var begun := false
	var goes := 0.0
	var back := 0.0
	var till := -1.0
	var lost := 0.0

	## On to `t` s from now, a quarter second and `m` metres since the last look: the share of it the
	## ball is out of his hands. `now`: he lets it go as it starts, however far he has run.
	func on(t: float, m: float, now := false) -> float:
		var from := t - 0.25
		till = -1.0
		if back <= from and (now or ran + m * (1.0 + secs.x / 0.25) > every):
			var share := 0.0 if now else maxf((every - ran) / m - secs.x / 0.25, 0.0)
			if not begun:
				goes = from + 0.25 * share
				back = goes + secs.x + secs.y
				till = -1.0 if now else share
			begun = true
			lost += slower * (secs.x + secs.y)
			ran = -m * (share + secs.x / 0.25)
		ran += m
		return clampf((minf(back, t) - maxf(goes, from)) / 0.25, 0.0, 1.0)


## The ball to one man, or long at goal, as every man on the ground reckons it (_kick_to, _long_kick,
## _to_his_man): whom it is to (-1 for nobody), where it comes down, how long it is on its way, whether
## nobody will be on him there, and what it is worth to the side of the man with it as he weighs
## it. Then what the men who might cut it off reckon with (_bet): the share of them kept with
## nobody else there, what it is worth to that side kept and to the other side lost, the share each of
## the others takes off it (man -> share), and how much later it can go than now, when he is
## out of range yet.
class Kick extends RefCounted:
	var to := -1
	var at := Vector2.ZERO
	var secs := 0.0
	var open := true
	var worth := 0.0
	var keep := 1.0
	var kept := 0.0
	var lost := 0.0
	var on := {}
	var by_hand := false
	var later := 0.0

	## What it is worth to the side of the man with it when man `i` of the others stops `share` of it.
	func with(i: int, share: float) -> float:
		var stays := keep * (1.0 - share)
		for m in on:
			if m != i:
				stays *= 1.0 - float(on[m])
		return stays * (kept + lost) - lost


## Where a loose ball goes from now, as every man on the ground sees it going, a look (LOOK_S) at a time: where it is, how it
## is going, and whether it has met the grass by then (so has to be taken clean). It ends where the ball stops.
class Path extends RefCounted:
	var at := PackedVector3Array()
	var vel := PackedVector3Array()
	var hops := PackedByteArray()

	func flat(n: int) -> Vector2:
		return Vector2(at[n].x, at[n].y)


## A knock on he is weighing: where the ball is and how it is going as he gets a hand to it (`ball`, `comes`) in `gone` s, which
## way he is reaching for it, whether it is rolling along the grass, where he means it to go (`aim`) and how long he still
## carries the line he is on (`stuck`); then how it leaves his hand (`out`), whether it stays on the grass (`slides`), where
## it comes down, or stops, and when, and how it usually comes up from there (`hop`).
class Knock extends RefCounted:
	var ball := Vector3.ZERO
	var comes := Vector3.ZERO
	var gone := 0.0
	var reaching := Vector2.ZERO
	var rolls := false
	var aim := Vector2.ZERO
	var stuck := 0.0
	var out := Vector3.ZERO
	var slides := false
	var at := Vector2.ZERO
	var lands := 0.0
	var hop := Vector3.ZERO

	func from() -> Vector2:
		return Vector2(ball.x, ball.y)

	## Where it is in `t` s, on its way to `at` and, bouncing, on from there.
	func along(t: float) -> Vector2:
		if t > lands:
			return at + Vector2(hop.x, hop.y) * (t - lands)
		var share := (t - gone) / maxf(lands - gone, 0.000001)
		return from().lerp(at, share * (2.0 - share) if slides else share)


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
	_reach_in = data.need("handball_reach_in_share")
	_bend = data.need("bend_push_mps2")
	_brake = data.need("braking_limit")
	if is_nan(_bend) or is_nan(_brake):
		problems.append("mind %d: no sourced bend_push_mps2 or braking_limit" % me)
	if is_nan(_kick_open + _long_keep + _stray + _stray_rating + _stray_per_point + _stray_pressed + _usual_pressure \
			+ _hb_good + _hb_rating + _hb_per_point + _hb_fault \
			+ _next_man + _race_sd + _reach_in) or is_nan(data.points("loose", 80.0, 0.0)):
		problems.append("mind %d: no sourced worth of the ball, kick or handball keeping, tackle_next_man_share, race_sd_s or handball_reach_in_share" % me)
	_miss = data.need_range("miss_open_share")
	_miss_vision = data.need_range("miss_open_vision")
	if _miss.is_empty() or _miss_vision.is_empty() or is_nan(_usual_pressure):
		problems.append("mind %d: no sourced miss_open_share, miss_open_vision or usual_pressure" % me)
	_read_share = data.need_range("read_pass_share")
	_read_rating = data.need_range("read_pass_rating")
	_good_reads = data.need("good_interceptor_rating")
	var sure := data.need("sure_to_stop")
	if _read_share.is_empty() or _read_rating.is_empty() or is_nan(_good_reads) or not (sure > 0.0 and sure < 1.0):
		problems.append("mind %d: no sourced read_pass_share, read_pass_rating, good_interceptor_rating or sure_to_stop" % me)
	var spread := _race_sd * sqrt(3.0) / PI
	_sure_by = _react - spread * log(sure / (1.0 - sure))
	_late = spread * log(1.0 / LEAST_CHANCE - 1.0)
	_mark_m = data.need("kick_mark_least_m")
	if is_nan(_mark_m):
		problems.append("mind %d: no sourced kick_mark_least_m" % me)
	_stop_counts = data.need("mark_stop_counts")
	if is_nan(_stop_counts):
		problems.append("mind %d: no sourced mark_stop_counts" % me)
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
	var share := data.need_range("ruck_leap_share")
	if not share.is_empty():
		_hit_high = _high + data.need("ruck_jump_running_m") * 0.5 * (float(share[0]) + float(share[1]))
	if is_nan(_hit_high):
		problems.append("mind %d: no sourced ruck_jump_running_m or ruck_leap_share" % me)
	_throw_from = data.need("throw_release_m")
	if is_nan(_throw_from) or is_nan(data.need("throw_top_ratio")):
		problems.append("mind %d: no sourced throw_release_m or throw_top_ratio" % me)
	_hand = BrainTap.new(data)
	_ball_wide = data.need("ball_short_semi_m")
	var attr = player.get("attr", {})
	_knock_wild = maxf(data.need("knock_on_off_cm") - data.need("knock_on_off_per_rating_cm")
			* (float((attr as Dictionary).get("handballing", _hb_rating)) - _hb_rating), 0.0) / 100.0
	if is_nan(_ball_wide) or is_nan(_knock_wild):
		problems.append("mind %d: no sourced ball_short_semi_m, knock_on_off_cm or knock_on_off_per_rating_cm" % me)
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
	_bounce_every = data.need("bounce_every_m")
	_bounce_top = data.need("bounce_top_share")
	_bounce_tilt = data.need("bounce_tilt_deg")
	_step_s = data.need("move_step_s")
	_free_least = maxf(-data.least("set"), 0.0)
	if is_nan(_bounce_every + _bounce_top + _bounce_tilt + _step_s + _free_least):
		problems.append("mind %d: no sourced bounce_every_m, bounce_top_share, bounce_tilt_deg or move_step_s" % me)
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


## What he does now (BrainWorld's mind): his target, the speed that target itself moves at and
## how that is changing, how near it he has to get and the most he may be going there (near and
## pace, BrainMovement), his job and why, what he does with the ball if he has it, and the
## happening he answers.
func think(_i: int, view: BrainView, ground: BrainGround, dice) -> Dictionary:
	var here := view.pos_of(_me)
	_dice = dice
	if not problems.is_empty():
		return {"target": here, "job": "", "why": str(problems[0])}
	var was := job
	var on_way := _on_way
	_on_way = false
	_after = -1
	_ground = ground
	_attack = ground.goal_centre(_side)
	_defend = ground.goal_centre(-_side)
	# The latest thing he has not answered that could change where he runs.
	var at := -1.0
	# When the ball last left a man's hands.
	var out_at := -1.0
	for h in view.news:
		if str(h["kind"]) in FRESH:
			_eye = -1.0
		match str(h["kind"]):
			"throwup":
				_thrown = true
				_throws += 1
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
			"handball", "spill", "spoil":
				out_at = float(h["t"])
				_had_go.clear()
			"knock_on":
				# The man who knocked it on knows where it is going, when it goes where he meant it to.
				if int(h["i"]) != _me or _knocked_to(view).distance_to(_knock_at) > _reach:
					out_at = float(h["t"])
				_had_go.clear()
			"kick":
				# A good interceptor who read this one is off with it already.
				if view.kick_by >= 0 and not (job == "intercept" and int((_shared["read"] as Dictionary).get("to", -2)) == view.kick_to):
					out_at = float(h["t"])
				_had_go.clear()
			"mark", "ball_up":
				_had_go.clear()
			"broken_tackle":
				_had_go[int(h["i"])] = true
	_stuck_t = float((_shared["off"] as Dictionary).get(_me, -INF))
	_news_t = at
	if view.kick_by >= 0 and _takes_kick(view):
		pass
	elif _square():
		_take_square(view)
	else:
		if job != "":
			for id in _ends[job]:
				if _has_come(str(id), view, ground):
					why = "his %s is over: %s" % [job, str(id).replace("_", " ")]
					job = ""
					break
		if job != "" and job != "press" and _holding(view) == -_side:
			var go := _goes_at_him(view)
			if go != "":
				job = "press"
				why = go
		if job != "contest" and _hit and view.kick_by < 0 and _holding(view) == 0 and _gets_there_first(view, _side) == _me:
			job = "contest"
			why = "he is the first of his side to the loose ball: he goes for it"
		if job == "":
			_take_job(view, here)
	if (job == "man" or job == "intercept") and _holding(view) == -_side and int(_read(view)["who"]) == _me:
		job = "intercept"
		why = "their ball: he reads the kick and plays off his man to cut it off"
	# Somebody else has it than when he last thought: another man to go at, or whose kick to read.
	var new_man := (job == "intercept" or job == "press") and _going_at != view.ball_holder
	if job == "intercept" or job == "press":
		_going_at = view.ball_holder
	# With nowhere to be he pulls up.
	var out := {"target": here + view.vel_of(_me) * view.vel_of(_me).length() / (2.0 * _brake), "job": job, "why": why}
	match job:
		"contest", "wing_join", "spoil":
			if view.kick_by >= 0:
				_go_up(view, here, out)
			elif not _hit:
				out["target"] = _to_the_circle(here)
			elif on_way and _runs_onto(view, here):
				_run_out(here, out)
			else:
				_meet(view, here, out)
		"crumb":
			_crumb(view, here, out)
		"support":
			_support(view, ground, here, out)
			if _blocking:
				out["block"] = true
		"tag":
			_tag(view, ground, out)
		"man":
			var his := view.pos_of(_opposite)
			out["target"] = his + (ground.goal_centre(-_side) - his).normalized() * _reach
			_go_with(view, _opposite, out)
		"intercept":
			var read := _read(view)
			out["going"] = read["going"]
			out["target"] = (read["place"] as Vector2) + (read["going"] as Vector2) * (view.t - float(read["t"]))
		"press":
			var him := _his_man if _his_man >= 0 and view.ball_holder == _his_man else view.ball_holder
			if him >= 0:
				_go_at(view, him, out)
	if view.ball_mode == BrainBall.Mode.HELD and view.ball_holder == _me:
		_with_the_ball(view, ground, dice, out, on_way)
	elif job in ["man", "tag", "press", "intercept", "contest", "wing_join", "spoil", "crumb"] or (job == "support" and not _blocking):
		_go_round(view, here, out, job in ["contest", "wing_join", "spoil"])
	# The man of theirs he goes at, or goes with as the one he is set to tag: the same as a think ago is no change to
	# his run. One he was only minding, now to go at, is.
	var on_him := _after if _after >= 0 else (_his_man if _with_t == view.t and _with == _his_man else -1)
	var same_man := on_him >= 0 and _on_his_way(_me, on_him)
	(_shared["on"] as Dictionary)[_me] = on_him
	if _duties.has("ruck") and not _hit and (_thrown or view.ball_mode == BrainBall.Mode.DEAD):
		out["tap"] = _taps_to(view, ground, dice)
	# Whoever goes at the loose ball, a wing or a back as much as a mid.
	var at_ball := _hit and job in ["contest", "wing_join", "spoil"]
	# Going at it under another name is the same run: only what "changes where he is going" is new to him (reaction_s).
	var new_job := job != was and not (at_ball and _same_run and was in ["contest", "wing_join", "spoil"])
	if same_man or (_on_way and (job == "contest" or view.ball_holder == _me)):
		pass
	elif at >= 0.0 and not new_job and at_ball and _same_run:
		pass
	elif at >= 0.0 and job == was and job == "support" and _kept_run:
		pass
	elif at >= 0.0 and (job != was or job == "contest" or job == "wing_join" or job == "support" or new_man):
		out["react_at"] = at
	elif (new_job or (at_ball and not _same_run)) and out_at >= 0.0 \
			and _holding(view) == 0:
		# The ball leaving a man's hands is news to him only when it changes his job or
		# where he meets it: not a far-off handball (DIR 5 Dec, FR-6).
		out["react_at"] = out_at
	elif new_job and was != "":
		out["react_at"] = view.t
	if not same_man:
		# Standing still he has no line to carry: he is off at once (BrainMovement.react).
		(_shared["off"] as Dictionary)[_me] = float(out["react_at"]) + _react if out.has("react_at") and not _stands(view, _me) \
				else view.t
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


## What an option worth `worth` is worth to him when it is any of the DNA `things` ("Dna/thing"):
## a holder makes that thing's pull of it (BrainDNA.pull, measured so he does it 12 times for
## every 10, DIR-2026-12-22-DNA-PULL), whichever way it lies, so a bad option is less bad to him
## and a good one better; anyone else takes it as it is (FR-1, FR-2).
func _pulled(worth: float, things: Array) -> float:
	return _tilted(worth, _dna.pull(_id, things) if _dna != null else 1.0)


## `worth` with a pull of `t` on it: a good thing is `t` times as good, a bad one less bad by the same share
## of it and at best worth nothing. However big the pull, a loss is never a gain.
static func _tilted(worth: float, t: float) -> float:
	return worth * t if worth > 0.0 else worth * maxf(2.0 - t, 0.0)


## `worth` as he makes it with his DNA when a shot at goal worth `shot` is on (-INF when it is not): with one
## on, only what it is worth past that is tilted, and nothing when it is worth no more.
func _pulled_past(shot: float, worth: float, things: Array) -> float:
	if shot == -INF:
		return _pulled(worth, things)
	return worth if worth <= shot else shot + _pulled(worth - shot, things)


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


## When two men of a side go for one ball, when the first of them gets there, as his side sees it:
## neither man's time is sure (the spread of every race, race_sd_s), so two men in get there sooner
## than the nearer alone (DIR-2026-12-22-SECOND-MAN). _beats is the race two men's times give when
## each is off by a Gumbel spread of scale s = race_sd_s * sqrt(3) / pi; the first of two such men
## comes at -s * ln(e^(-a/s) + e^(-b/s)).
func _together(a: float, b: float) -> float:
	if is_inf(a) or is_inf(b):
		return minf(a, b)
	var s := _race_sd * sqrt(3.0) / PI
	return minf(a, b) - s * log(1.0 + exp(-absf(a - b) / s))


## How long man `i`, going `his`, takes to get within `within` m of the place `off` from him,
## going no more than `pace` there, counting his turn (BrainMovement.turn_plan,
## DIR-2026-12-22-TURN: "Each man counts his turn when he judges how long he takes to get
## somewhere"), in s.
func _secs_turn(i: int, his: Vector2, off: Vector2, within: float, pace := INF) -> float:
	var s := his.length()
	var top := float(_tops[i])
	var tau := float(_taus[i])
	var plan := BrainMovement.turn_plan(s, his / s if s > 0.0 else Vector2.RIGHT, off, within, top, tau, _bend, _brake)
	return plan[0] + BrainMovement.slows(plan[5], plan[0] - plan[2], pace, top, tau, _brake)


## Whether man `i`, going `his`, can be within `within` m of the place `off` from him in `t` s,
## going no more than `pace` there, counting his turn. Not if he could not even turning at once
## on the pace he has.
func _can_reach(i: int, his: Vector2, off: Vector2, within: float, t: float, pace := INF) -> bool:
	var s := his.length()
	if _covers_of(i, s, t) + within < off.length():
		return false
	return BrainMovement.can_reach(s, his / s if s > 0.0 else Vector2.RIGHT, off, within, t, float(_tops[i]),
			float(_taus[i]), _bend, _brake, pace)


## Where he is `t` s after he sets off `way` (a unit vector) from `here`, going `his` then, by `plan`
## (BrainMovement.turn_plan to a place far along it, _run_plan): round his turn while he is still
## turning, then on along his sprint curve.
func _run_at(here: Vector2, his: Vector2, way: Vector2, plan: PackedFloat64Array, t: float, top := _top, tau := _tau) -> Vector2:
	if t < plan[2]:
		var s := his.length()
		return here + BrainMovement.turning_at(s, his / s if s > 0.0 else way, plan, t, _bend, _brake)
	return here + Vector2(plan[3], plan[4]) + way * BrainMovement.covers_on(plan[5], t - plan[2], top, tau)


## Man `k`'s turn to set off `way` (a unit vector), going as he is now (BrainMovement.turn_plan, to the
## place his run is at, _run_far).
func _run_plan(view: BrainView, way: Vector2, k := _me) -> PackedFloat64Array:
	var his := view.vel_of(k)
	var s := his.length()
	var top := float(_tops[k])
	return BrainMovement.turn_plan(s, his / s if s > 0.0 else way, way * _run_far(view.pos_of(k), top, _attack), 0.0,
			top, float(_taus[k]), _bend, _brake)


## How far along his way the place is that a run at `goal` from `here` is at: as far as he could
## run in 4 s, or as far as the goal if that is nearer. A man turns the way that gets him to his
## place soonest, so the place he judges a run by and the one he runs at are the same.
static func _run_far(here: Vector2, top: float, goal: Vector2) -> float:
	return minf(top * 4.0, here.distance_to(goal))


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
		elif held == 0 and _hit and _gets_there_first(view, _side) == _me \
				and _beaten_by(view, float(_gets_to(view, _me)["t"])) < 0:
			job = "contest"
			why = "he is the first to it"
		else:
			job = "tag"
			why = "he stays on the man he is set to tag"
		return
	if held == -_side:
		var go := _presses(view)
		if go != "":
			job = "press"
			why = go
		elif ruck and not _holds("Mobile Ruck"):
			job = "man"
			why = "their ball: he looks to defend his opponent ruckman"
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
	elif _his_to_go_at(view):
		job = "contest"
		why = "one of theirs will have it: he goes at him"
	else:
		var pick := _loose_ball(view)
		job = "support" if pick == "block" else pick
		_blocking = pick == "block"
		match pick:
			"man":
				why = "they are first to it: minding his man is worth most"
			"contest":
				why = "a team-mate is nearer it: going in too is worth most"
			"block":
				why = "a team-mate goes for it: putting his body in the way for him is worth most"
			_:
				why = "a team-mate goes for it: being the option for the handball is worth most"


## Whether a man not first to the loose ball goes in too ("contest"), puts his body in the way
## of the opponent who would beat his team-mate to it ("block"), runs to be the option for the
## handball ("support"), or goes to his own man ("man"): whichever is worth most to his side, as he sees it now.
## - going in: how much more likely his side is to win it with him in the race as well (two men in
##   get there sooner than either alone, _together), times what winning it rather than losing it is worth;
## - blocking: the chance he is standing in that man's way before him, times what his team-mate's chance of winning
##   it, and of winning it in the clear, is worth with that man held up as long as a body in his way holds him
##   (_ways_to_block), over what it is worth with nobody in his way;
## - support: the chance his team-mate wins it, times what it adds to have it handballed to him
##   where he is rather than kept where it is won;
## - his own man: the chance theirs win it, times how much more it is worth to them with that man let go than with him
##   minded (_let_go), as it will be once one of them has it.
## It is won under pressure when one of theirs is on the winner before he can get rid of it, else in the clear (a
## loose ball get). Each race goes by the two men's times (_beats). Going in or blocking counts for nothing when it
## makes next to no difference to how it is won (LEAST_CHANCE), so nobody sets off for a ball he is 30 m from.
## His DNA tilts its own: going in a Contested Bull's and a Mobile Ruck's, the block a Two Way Runner's.
func _loose_ball(view: BrainView) -> String:
	var mate := _gets_there_first(view, _side)
	# The first of theirs to it, and when the next gets there.
	var opp := _gets_there_first(view, -_side)
	if mate < 0 or opp < 0:
		return "contest"
	var t_next := INF
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side and i != opp and (_had or not _rucks.has(i)):
			t_next = minf(t_next, float(_gets_to(view, i, t_next)["t"]))
	var theirs: Dictionary = _gets_to(view, opp)
	var t_opp := minf(float(theirs["t"]), t_next)
	var met: Dictionary = _gets_to(view, mate)
	var at: Vector2 = met["at"]
	var t_mate := float(met["t"])
	var won := _ours("hard" if t_opp - t_mate < _react else "loose", at)
	var lost := _theirs("loose", at)
	var p0 := _beats(t_mate, t_opp)
	var adds := _beats(_together(t_mate, float(_gets_to(view, _me)["t"])), t_opp) - p0
	var in_too := adds * (won + lost) if adds >= LEAST_CHANCE else 0.0
	var block := 0.0
	for way in _ways_to_block(view, opp, theirs, t_next):
		var t := minf(float(way["t"]), t_next)
		var p := _beats(t_mate, t)
		var clear := t_opp - t_mate < _react and t - t_mate >= _react
		var worth := float(way["chance"]) * (p * (_ours("loose", at) if clear else won) - p0 * won + (p - p0) * lost)
		if float(way["chance"]) * (p if clear else p - p0) >= LEAST_CHANCE and worth > block:
			block = worth
			_stands_at = way["at"]
	var outlet := p0 * maxf(_ours("directed", view.pos_of(_me)) - won, 0.0)
	var best := "support"
	var most := outlet
	in_too = _pulled(in_too, ["Contested Bull/goes in", "Mobile Ruck/goes in"])
	block = _pulled(block, ["Two Way Runner/blocks"])
	if in_too > most:
		best = "contest"
		most = in_too
	if block > most:
		best = "block"
		most = block
	if _opposite >= 0 and _opposite != opp:
		var let_go := _let_go(view, opp, theirs["at"], float(view.roster[mate]["pressure"]))
		if (1.0 - p0) * (let_go.y - let_go.x) > most:
			best = "man"
	return best


## The places where he could put himself in the way of man `him` as that man goes for the loose ball (`theirs`, what
## _gets_to says of him), each {at, chance, t}: where, how likely he is to be standing there before him, and how long
## from now that man gets the ball if he is, INF when not before `before`. They lie on that man's own way to it once he
## has turned for it (turn_plan): from where this man is level with, no nearer him than the two of them can stand, to
## where he would reach it over this man's shoulder; and only where the ball is near enough to shepherd (within 5 m of
## him, Law 18.3.4) from when the two of them meet to when it would be taken. In his way
## already he has nobody to beat there: he stands his ground, wherever he has been shoved to.
func _ways_to_block(view: BrainView, him: int, theirs: Dictionary, before: float) -> Array[Dictionary]:
	var ways: Array[Dictionary] = []
	var his := view.vel_of(him)
	var s := his.length()
	var off: Vector2 = (theirs["at"] as Vector2) - view.pos_of(him)
	var top := float(_tops[him])
	var tau := float(_taus[him])
	var head := his / s if s > 0.0 else off.normalized()
	var plan := BrainMovement.turn_plan(s, head, off, _reach, top, tau, _bend, _brake)
	var turned := Vector2(plan[3], plan[4])
	var line := (off - turned).normalized()
	var far := (off - turned).length() - _reach
	if plan[1] < 0.0:
		# Straight on: the line he is on takes him within reach of it.
		var wide := head.cross(off)
		line = head
		far = head.dot(off) - sqrt(maxf(_reach * _reach - wide * wide, 0.0))
	if far <= 0.0:
		return ways
	var here := view.pos_of(_me) - view.pos_of(him) - turned
	var apart := 2.0 * _half
	var from := clampf(here.dot(line), minf(maxf(apart, far + _reach - _shepherd), far + apart), far + apart)
	# What he gives of the pace they meet at (BrainBodies).
	var mine := float(view.roster[_me]["strength"])
	var gives := mine / (mine + float(view.roster[him]["strength"]))
	for k in 5:
		var place := lerpf(from, far + apart, 0.2 * k)
		var on := BrainMovement.secs_on(plan[5], place - apart, top, tau)
		var t := minf(plan[2] + on, float(theirs["t"]))
		if _ball_in(view, t).distance_to(view.pos_of(him) + turned + line * place) > _shepherd:
			continue
		var to := line * place - here
		var in_it := to.length() <= _half
		var chance := 1.0 if in_it else _beats(_secs_turn(_me, view.vel_of(_me), to, _half, 0.0), t)
		if chance < LEAST_CHANCE:
			continue
		var pace := top - (top - minf(plan[5], top)) * exp(-on / tau)
		var with := clampf(view.vel_of(_me).dot(line), 0.0, pace) if in_it else 0.0
		ways.append({"at": view.pos_of(him) + turned + line * place, "chance": chance,
				"t": t + _pushes_on(him, with + (pace - with) * (1.0 - gives), far + apart - place, gives, before - t)})
	return ways


## Where over the ground the ball will be `t` s from now as every man reckons it (_gets_to): on its way through the air
## to where it comes down, or along its roll to where it stops.
func _ball_in(view: BrainView, t: float) -> Vector2:
	var ball := Vector2(view.ball_pos.x, view.ball_pos.y)
	var goes := Vector2(view.ball_vel.x, view.ball_vel.y)
	if view.ball_mode != BrainBall.Mode.LOOSE:
		return ball + goes * minf(t, float(_ball.landing(view.ball_pos, view.ball_vel).get("t", 0.0)))
	var on := minf(t, goes.length() / _decel)
	return ball + goes.normalized() * (goes.length() * on - 0.5 * _decel * on * on)


## How long man `him` takes to get `far` m further with this man standing his ground in front of him, from the `s` m/s
## the two of them go at once they have met: as bodies part (BrainBodies, DIR-2026-12-21-STRENGTH), he keeps all but
## the share he `gives` of what his sprint curve adds, and loses that share of what this man brakes. INF when that
## stops him first, or it takes him `before` s, or as long as a run is looked ahead (RUN_LOOKS).
func _pushes_on(him: int, s: float, far: float, gives: float, before: float) -> float:
	var t := 0.0
	while far > 0.0:
		s += ((1.0 - gives) * (float(_tops[him]) - s) / float(_taus[him]) - gives * _brake) * LOOK_S
		t += LOOK_S
		if s <= 0.0 or t >= minf(before, 0.25 * RUN_LOOKS):
			return INF
		far -= s * LOOK_S
	return t


## Whether, with the other side holding it and a team-mate already going at the man with it, he
## goes in to back up the tackle rather than mind his man: when what his going brings is worth more than
## what leaving his man costs. Caught, it is a ball-up, worth nothing to either side, or, when he still
## cannot get rid of it, this man's free kick for holding the ball; got away, they have the best
## they can do then that is his to answer for: the man keeping it, taken under pressure where he
## is, or the ball got to his own man ("one man pressures the carrier; the rest cover space and
## the short kick", ABC15; the rest of theirs are their own minders' to cover). Got away, nobody
## near is left to tackle him (each has had his go), so he has the time to wait for his man: by
## hand if his man is nearer than a kick can be marked (from there he is a step from a
## handball's reach at most), else by foot within the kicking range of the man with it. Minding
## him, he is on him: a handball to him is taken under pressure, and a kick to him is kept only
## if his man also beats him in the air (his Contested marking against this man's One-on-one),
## as the man with it weighs it (options). Let go, a handball to him is a handball meant for him
## and a kick to him is kept as an open kick is (BRO19, _kick_keep). Whichever he does, the first man's
## tackle holds or it does not, so only what comes after it fails is weighed: the man has it still as the first man
## has his go, and has then had his chance to get rid of it. That go comes as the first man gets to him, no sooner
## than anyone may lay a hand on him (reaction_s from the gather), and the ball is gone by the time a man with it has
## run as far ahead as he looks (RUN_LOOKS) if nobody has got to him by then. So he holds the man on his chance of
## being there with the first man, and on his Pressure against the man's Strength at half the count
## (body.json tackle_next_man_share, DIR-2026-12-13-TACKLE). So:
## - going brings him: he holds him x (the free kick he may win + the best they could have done with his man
##   let go);
## - and costs him: the best they can do with his man let go, less the best they can with him minded (_let_go).
## A Two Way Runner's DNA makes more of what his going brings ("supporting pressure"), and of nothing else:
## one who cannot get there in time does as anyone would, and none goes in to stop a man so deep in his
## own end that his side is better off held. Nobody sets off with next to no chance of getting there with
## him (LEAST_CHANCE), however little he leaves behind: a man long seconds behind the first is not backing
## up a tackle. Asked only of the second soonest of those who would go at him (_goers).
func _backs_up(view: BrainView) -> bool:
	var carrier := view.ball_holder
	var at := view.pos_of(carrier)
	var strength := float(view.roster[carrier]["strength"])
	var goers := _goers(view)
	var there := _beats(float(goers[3]), maxf(_any_got_at + _react - view.t, minf(float(goers[1]), 0.25 * RUN_LOOKS)))
	if there < LEAST_CHANCE:
		return false
	var first := float(view.roster[int(goers[0])]["pressure"])
	var mine := float(view.roster[_me]["pressure"])
	var holds := there * _next_man * mine / (mine + strength)
	var let_go := _let_go(view, carrier, at, first)
	var wins := mine / (mine + float(view.roster[carrier].get("handballing", _hb_rating))) * _ours("set", at)
	return _pulled(holds * (wins + let_go.y), ["Two Way Runner/backs up"]) > let_go.y - let_go.x


## The best the other side can do, in points, once man `carrier` has it at `at` with one of `first` Pressure on him:
## (with this man's own man minded, with that man let go). The same when his man is `carrier` himself, or beyond the
## carrier's kicking range.
func _let_go(view: BrainView, carrier: int, at: Vector2, first: float) -> Vector2:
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
			var keep := _kick_keep(_kick_open, float(view.roster[carrier].get("kicking", _stray_rating)), first)
			var air := float(view.roster[_opposite]["contested_marking"])
			var on_him := keep * air / (air + float(view.roster[_me]["one_on_one"]))
			minded = maxf(minded, on_him * _theirs("set", him) - (1.0 - on_him) * _ours("loose", him))
			free = maxf(free, keep * _theirs("set", him) - (1.0 - keep) * _ours("loose", him))
	return Vector2(minded, free)


## The men of side `side`'s opponents within `m` m of `from`: his own side's men when `side` is
## the other side.
func _theirs_within_of(view: BrainView, from: Vector2, m: float, side: int) -> Array:
	var out: Array = []
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != side and view.pos_of(i).distance_to(from) <= m:
			out.append(i)
	return out


## The two of his side who can get a hand on the man with the ball soonest, of those who would go at
## him (_would_go) and have not yet had their go (_had_go), and how soon, and the man who leaves his own
## to go at him as well (_leaves_his_man): [first, s, second, s, out], -1 for nobody; ties to the
## first listed. One not on his way to him yet has his reaction to spend first (_turns_to), so nobody takes over
## from a man on his way unless he will be there sooner even so. Every one of them works it out the same, so it
## is worked out once (_shared).
func _goers(view: BrainView) -> Array:
	var known: Dictionary = _shared["goes"]
	var k := view.ball_holder
	if float(known.get("t", -1.0)) == view.t and int(known.get("k", -1)) == k:
		return known["two"]
	var n := BrainRules.SLOT_KEYS.size()
	var from := 0 if _side == 1 else n
	var two := [-1, INF, -1, INF]
	var stay: Array = []
	for i in range(from, from + n):
		if _had_go.has(i):
			continue
		if not _would_go(view, i, k):
			stay.append(i)
			continue
		var wait := _turns_to(view, i, k)
		var t := wait + _time_to_man(view, i, k, float(two[3]) - wait, wait)
		if t < float(two[1]):
			two = [i, t, two[0], two[1]]
		elif t < float(two[3]):
			two[2] = i
			two[3] = t
	two.append(_leaves_his_man(view, k, int(two[0]), stay))
	_shared["goes"] = {"t": view.t, "k": k, "two": two}
	return two


## Whether man `i` of his side would go at man `k`, who has the ball: always when `k` is his own man,
## when he is on him already (pressure_radius_m) or on his way to him (_on_his_way), or when he is behind him, for
## somebody always chases; in front of him, with a man of his own to mind, only when he is very likely to stop him
## (DIR-2026-12-22-INTERCEPT, "only ... if he could realistically stop him with a high likelihood"):
## from when he can be off (_turns_to), with `k` going on as he is going, he has a hand on him before `k`
## can answer it, sure_to_stop of the time (_sure_by), and he reads him as still running with it by then (_runs_for),
## for a man who has got rid of it cannot be stopped. A man set to tag another stays on that one.
func _would_go(view: BrainView, i: int, k: int) -> bool:
	if _dna.tags.has(str(view.roster[i]["id"])):
		return str(_dna.tags[str(view.roster[i]["id"])]) == str(view.roster[k]["id"])
	var his := view.pos_of(i)
	var at := view.pos_of(k)
	if int(_whom[i]) == k or _on_his_way(i, k) or his.distance_to(at) <= _crowd \
			or his.distance_to(_defend) >= at.distance_to(_defend):
		return true
	var wait := _turns_to(view, i, k)
	var t := _time_to_man(view, i, k, _sure_by, wait)
	return t <= _sure_by and _runs_for(view, k) >= wait + t


## How long man `k`, who has the ball, means to run on with it, in s: to where the run is worth most to him, by the
## sums he makes himself (_worth_to_him) with all of theirs to get past, 0 when all he can do with it as it is is worth
## more. What one of the other side reads him to be about to do, as he reads his kick (_read). Worked out once for
## all of them (_shared).
func _runs_for(view: BrainView, k: int) -> float:
	var known: Dictionary = _shared.get("runs", {})
	if float(known.get("t", -1.0)) == view.t and int(known.get("k", -1)) == k:
		return known["for"]
	_change_ends()
	var now := _now_worth(view, k)
	var on := _worth_to_him(view, k, now, null)
	_change_ends()
	var secs := _best_for if on > now else 0.0
	_shared["runs"] = {"t": view.t, "k": k, "for": secs}
	return secs


## Whether man `i` of his side was going at man `k`, or with him as the one he is set to tag, the last time he
## thought.
func _on_his_way(i: int, k: int) -> bool:
	return int((_shared["on"] as Dictionary).get(i, -1)) == k


## How long before man `i` can be running at man `k`, who has the ball: no time standing still; on his way to him
## (_on_his_way), what is left of his reaction to what sent him there; else, one only minding him too, until he has
## answered the gather, or, later than that, his job changing now (reaction_s, DIR-2026-12-11-REACT).
func _turns_to(view: BrainView, i: int, k: int) -> float:
	if _stands(view, i):
		return 0.0
	if _on_his_way(i, k):
		return maxf(float((_shared["off"] as Dictionary).get(i, view.t)) - view.t, 0.0)
	var since := view.t - _any_got_at
	return _react - since if since < _think_s - 0.5 * _step_s else _react


## Whether man `i` is standing still, or no faster than one step of his body gets him going, so that he is off at
## once wherever he is to go next (BrainMovement.react).
func _stands(view: BrainView, i: int) -> bool:
	return view.vel_of(i).length() <= float(_tops[i]) * (1.0 - exp(-_step_s / float(_taus[i])))


## Who of `stay`, those of his side who would not go at man `k` (_would_go), leaves his own man to go at him
## all the same, now that `k` is close enough to kick the goal himself; -1 for nobody
## (DIR-2026-12-23-IN-RANGE: "the back weighs it up and leaves his man if that's better than leaving
## Daicos alone"). Worked out as often as a man thinks (think_s), once for all of them (_shared); one
## who has gone is off his man, and goes on until he has had his go or `k` is past him.
## Either way `k` does what is worth most to him (_worth_to_him): with only `first` after him, the soonest
## of those who go at him anyway, of running on and of what he can do with it as it is, a shot or the ball to
## any man of his as they stand; with a man coming at him as well, once that man has answered it, of the
## same and the ball to that man's own man, left alone. The soonest to him for whom that leaves
## the other side less goes, of those who can get to him in as long as a run of his is looked at. One
## set to tag, or a ruck who defends the other ruck, stays (_bound).
func _leaves_his_man(view: BrainView, k: int, first: int, stay: Array) -> int:
	var known: Dictionary = _shared["out"]
	if int(known.get("k", -1)) == k and float(known["t"]) >= _any_got_at:
		var who := int(known["who"])
		if who >= 0 and not _had_go.has(who) and view.pos_of(who).distance_to(_defend) < view.pos_of(k).distance_to(_defend):
			return who
		if view.t - float(known["t"]) < _think_s - 0.5 * _step_s:
			return -1
	var got := {"t": view.t, "k": k, "who": -1}
	_shared["out"] = got
	if view.pos_of(k).distance_to(_defend) > float(_ranges[k]):
		return -1
	var sooner: Array = []
	var by := 0.25 * RUN_LOOKS
	for i in stay:
		var t := _time_to_man(view, i, k, by) if not _bound(view, i) else INF
		if t < by:
			sooner.append([t, i])
	if sooner.is_empty():
		return -1
	sooner.sort()
	_change_ends()
	var pressure := _pressure_at(view, k)
	var now := _now_worth(view, k)
	var comes := {first: 0.0} if first >= 0 else {}
	var alone := _worth_to_him(view, k, now, comes)
	for s in sooner:
		var i := int(s[1])
		var with_him := comes.duplicate()
		with_him[i] = _react
		var left := _to_his_man(view, k, int(_whom[i]), pressure, {i: null}).worth
		if _worth_to_him(view, k, maxf(now, left), with_him, alone) < alone:
			got["who"] = i
			break
	_change_ends()
	return got["who"]


## The best man `k` of theirs, who has the ball, can do with it as it is: a long kick or a shot, or the ball to any man
## of his as they stand. In his goals (_change_ends).
func _now_worth(view: BrainView, k: int) -> float:
	var pressure := _pressure_at(view, k)
	var now := _long_worth(view.pos_of(k), _ranges[k], float(view.roster[k].get("kicking", _stray_rating)), pressure)
	for j in view.roster.size():
		if j != k and int(view.roster[j]["side"]) != _side:
			now = maxf(now, _to_his_man(view, k, j, pressure, {}).worth)
	return now


## Weigh it in the other side's goals, or back in his own side's: what a thing is worth to the man of theirs
## with the ball.
func _change_ends() -> void:
	var mine := _attack
	_attack = _defend
	_defend = mine


## The Pressure on man `k` now, who has the ball: the nearest man of the other side's within
## pressure_radius_m, 0 for nobody.
func _pressure_at(view: BrainView, k: int) -> float:
	var at := view.pos_of(k)
	var near := _nearest_of(view, at, _theirs_within_of(view, at, _crowd, int(view.roster[k]["side"])))
	return _pressure_of(view, near, k) if near >= 0 else 0.0


## How long man `i` takes to get a hand on man `k`, starting `wait` s from now, with both going on as
## they are until then, and `k` after it too: the first moment, out to 8 s, at which `i` can be
## where `k` is then, found by the quarter second and then halved down to a sixty-fourth inside it (a
## man going at him aims at where `k` will be then, so a whole quarter second would have him aim a
## quarter second's running ahead of a man beside him, and run there with him); past 8 s, by the gap
## at `i`'s top speed. INF when that is later than `before`.
func _time_to_man(view: BrainView, i: int, k: int, before := INF, wait := 0.0) -> float:
	var his := view.vel_of(i)
	var s := his.length()
	var goes := view.vel_of(k)
	var from := view.pos_of(k) + goes * wait - view.pos_of(i) - his * wait
	var closes := 0.25 * (float(_tops[i]) + goes.length())
	var q := 0
	while q < 33:
		var t := 0.25 * q
		if t - 0.25 >= before:
			return INF
		var off := from + goes * t
		var short := off.length() - _reach - _covers_of(i, s, t)
		if short > 0.0:
			# Not even running straight at it, nor until the two of them can have closed what is left.
			q += maxi(int(short / closes), 1)
			continue
		if _can_be_at(i, his, off, t):
			if q == 0:
				return 0.0
			var lo := t - 0.25
			for n in 4:
				var mid := (lo + t) * 0.5
				if _can_be_at(i, his, from + goes * mid, mid):
					t = mid
				else:
					lo = mid
			return t
		q += 1
	return 8.0 + (from + goes * 8.0).length() / float(_tops[i])


## Whether man `i`, going at `his`, can be within a hand of the place `off` from him in `t` s.
func _can_be_at(i: int, his: Vector2, off: Vector2, t: float) -> bool:
	return _can_reach(i, his, off, _reach, t)


## The job a back's, a wing's or a forward's position gives him now, if any, with why.
func _take_job(view: BrainView, here: Vector2) -> void:
	var theirs := _holding(view)
	if theirs != 0:
		if theirs != _side:
			why = _goes_at_him(view)
			job = "press" if why != "" else "man"
			if why == "":
				why = "their ball: he minds his opposite"
		return
	if _duties.has("man"):
		job = "man"
		why = "at a ball-up a back minds his man"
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
func _with_the_ball(view: BrainView, ground: BrainGround, dice, out: Dictionary, on_way := false) -> void:
	var here := view.pos_of(_me)
	var goal := ground.goal_centre(_side)
	if view.ball_back_t >= 0.0:
		out["ball"] = "run"
		out["target"] = _bounce_to if _bounce_to.is_finite() \
				else here + view.vel_of(_me).normalized() * _run_far(here, _top, goal)
		out["why"] = "he is bouncing it: he runs on to where it comes back up to him"
		return
	var near := _theirs_within(view, here, _crowd)
	var on := _nearest_of(view, here, near)
	_blind = on >= 0 and _misses(view, on, dice, _vision_now(view))
	var ahead := on >= 0 and _misses(view, on, dice, _vision_now(view, true))
	var pressure := _pressure_of(view, on) if on >= 0 else 0.0
	var best := {"worth": -INF}
	var run := {"worth": -INF}
	for o in options(view, ground, pressure, _blind, ahead, on_way):
		if str(o["ball"]) == "run":
			run = o
		elif float(o["worth"]) > float(best["worth"]):
			best = o
	if float(run["worth"]) > float(best["worth"]):
		best = run
	_on_way = best.get("on", false)
	for k in best:
		if k != "worth" and k != "on":
			out[k] = best[k]
	_bounce_to = best["target"] if best.get("bounce", false) else Vector2.INF
	_forward_acts(view, here, goal, out)


## Every option he has with the ball now, each {ball, to, at or target, worth, why}: run on
## with it (and bounce it now or not, bounce); handball to each team-mate it can reach; kick to
## each team-mate in range, where he will be as it comes down; or kick it long at goal. `pressure`
## is the Pressure of the man on him (0 for nobody within 3 m); `blind`, that his look missed the
## men in the clear, and `ahead`, that it missed them sending it forward (a Playmaker's Vision is
## higher then), `on_way`, that he took it off on a run (_away) and has kept to it since: that way he runs on
## with nothing to answer, `on`. A man who missed them does not see a kick to anybody: he can only blaze away
## (DIR-2026-12-13-KICK, "If he misses it, he blazes away as far as he can, straight at goal").
## - a handball comes off unless it goes straight to the man on him (body.json
##   handball_astray, by his Handballing and that man's Pressure); it is then worth the ball to
##   his team-mate where he is (taken under pressure when one of theirs is within 2 m of him,
##   else a handball meant for him), and if it goes astray, the ball to them where he is;
## - a kick to a team-mate (_kick_to) is kept 70 in 100 to an open target (BRO19) by the usual kick,
##   and more or less as his kick flies tighter or wider than that (_kick_keep); to a man with one
##   of theirs on him, only if he also marks it over that man (his Contested marking against
##   mark_stop_counts times the other's One-on-one, as the world has it, BrainWorld.mark_chance); kept, it is his mark
##   there; lost to an open man, their loose ball there; not marked with a man on him, on the ground between them (_spilt);
## - a long kick at goal is kept 48 in 100 (OSH06) by the usual kick, the same way;
## - running on: the way worth most of those every 15 degrees from straight at goal out to
##   square across (_best_run); along it, for each quarter second out to 4 s from when he has
##   had his reaction since he gathered it, the chance he still has it there (each of theirs
##   who has not yet had his go gets one, his best chance of getting to him anywhere on the
##   way so far, and tackles him as the tackle goes, his Pressure against this man's Strength), times the ball
##   in his hands there with whoever can be within 3 m of him by then on him. Caught, it is a
##   ball-up, worth nothing to either side; but having run on with it he has had his chance to get
##   rid of it, so when he cannot get a handball away then (his Handballing against that man's
##   Pressure), or has it out of his hands in a bounce, it is their free kick where he is (body.json
##   holding_the_ball).
## The ball in a man's hands, his own run on or a team-mate's after a handball or a mark, is
## worth what he can then do with it, one step on (_held_worth).
## His DNA tilts its own: a Playmaker's running on and his sending it forward on the move ("bursts
## away either by hand or foot or with run and carry"), a Contested Bull's handball to his
## playmaker ("handball to the playmaker"). A Playmaker thinks "about how they can generate a score":
## with the goal in range his DNA makes more only of what is better than his own shot, and by how
## much it is (_pulled_past), so it never has him run about in front of an open goal.
func options(view: BrainView, ground: BrainGround, pressure: float, blind: bool, ahead := false, on_way := false) -> Array:
	var here := view.pos_of(_me)
	var goal := ground.goal_centre(_side)
	_attack = goal
	_defend = ground.goal_centre(-_side)
	var moving := view.vel_of(_me) != Vector2.ZERO
	var out: Array = []
	var kicks := float(view.roster[_me].get("kicking", _stray_rating))
	var long := _long_worth(here, _range, kicks, pressure)
	var shot := long if here.distance_to(goal) <= _range else -INF
	var run := _best_run(view, ground, here, goal, on_way)
	out.append({"ball": "run", "target": here + (run["way"] as Vector2) * _run_far(here, _top, goal),
			"bounce": run["bounce"], "on": run["on"], "worth": _pulled_past(shot, float(run["worth"]), ["Playmaker/runs on"]),
			"why": "running on with it is worth most"})
	var astray := 0.0
	if pressure > 0.0:
		var hands := float(view.roster[_me].get("handballing", _hb_rating))
		astray = clampf((1.0 - (_hb_good + _hb_per_point * (hands - _hb_rating))) * _hb_fault * pressure / _usual_pressure, 0.0, 1.0)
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
			var gets := _hands_on(view, i, at)
			var w := (1.0 - astray) * (gets * _held_worth(view, i, "directed" if clear else "hard", at, on_him) - (1.0 - gets) * _theirs("loose", at)) \
					- astray * _theirs("loose", here)
			if _feeds.has(i):
				w = _pulled(w, ["Contested Bull/feeds his playmaker"])
			if moving and at.distance_to(goal) < here.distance_to(goal):
				w = _pulled_past(shot, w, ["Playmaker/forward on the move"])
			out.append({"ball": "handball", "to": i, "worth": w,
					"why": "a handball to him is worth most" if clear else "a handball to him, with a man on him, is worth most"})
		var kick := _kick_to(view, _me, i, pressure)
		if kick == null:
			continue
		var on_goal := moving and kick.at.distance_to(goal) < here.distance_to(goal)
		if ahead if on_goal else blind:
			continue
		var kw := kick.worth
		if on_goal:
			kw = _pulled_past(shot, kw, ["Playmaker/forward on the move"])
		out.append({"ball": "kick", "to": i, "at": kick.at, "worth": kw,
				"why": "a kick to him is worth most" if kick.open else "a kick to him, one on one, is worth most"})
	out.append({"ball": "kick", "to": -1, "at": here + (goal - here).limit_length(_range), "worth": long,
			"why": "a shot at goal is worth most" if here.distance_to(goal) <= _range else "a long kick at goal is worth most"})
	return out


## The share of handballs to man `i` at `at` that he takes rather than the man of theirs on him:
## the world's own rule (BrainWorld._take) as he sees it. With nobody of theirs within clear_of_m
## of him it is all his; else the nearest of them reaches in beside him, his Contested ball counted
## at handball_reach_in_share against the receiver's (DIR-2026-12-22-HANDBALLS).
func _hands_on(view: BrainView, i: int, at: Vector2) -> float:
	var his := _nearest_of(view, at, _theirs_within(view, at, _clear))
	if his < 0:
		return 1.0
	var mine := float(view.roster[i].get("contested_ball", 0.0))
	var theirs := _reach_in * float(view.roster[his].get("contested_ball", 0.0))
	return mine / (mine + theirs) if mine + theirs > 0.0 else 1.0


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


## Which way running on with it is worth most, what, and whether he bounces it now (see options):
## {way, worth, bounce, on}. He weighs each way every 15 degrees from straight at goal out to square
## across; a way is worth the best of having it each quarter second out to 4 s along it, inside the
## ground. Until he has had his reaction since he gathered it he carries his line, and sets off from where
## that brings him; a man who took it off on his run (`on_way`) can also run on the way he is going, flat
## out all the while (`on`): having it changes nothing of that run (DIR-2026-12-11-REACT). He bounces it now
## when his next look round would be too late for it to touch the grass within bounce_every_m. He leaves it as
## late as that ("bouncing slows their run and invites pressure", DIR-2026-12-22-REAL-RULES) unless one of
## theirs would then get to him with it out of his hands: then he bounces it now when that is worth more to
## him than doing it any later.
## He turns to each way as he would (_run_plan), and how soon each of theirs gets to a place is
## his time there counting his own turn (_secs_turn, DIR-2026-12-22-TURN).
func _best_run(view: BrainView, ground: BrainGround, here: Vector2, goal: Vector2, on_way := false) -> Dictionary:
	var strong := float(view.roster[_me]["strength"])
	# He can do nothing new with it until he has had his reaction since he gathered it.
	var wait := maxf(_got_at + _react - view.t, 0.0)
	var theirs := _chasers(view, wait)
	var hardest := theirs.duplicate()
	hardest.sort_custom(func(a: Chaser, b: Chaser) -> bool: return a.presses > b.presses)
	var falls := _bounces(view, _me).secs.x
	var must := wait <= 0.0 and view.ball_ran + BrainMovement.covers_on(view.vel_of(_me).length(),
			_think_s + _step_s + falls, _top, _tau) > _bounce_every
	var from := here + view.vel_of(_me) * wait
	var ways := _ways(from, goal)
	var best := {"way": ways[0], "worth": -INF, "bounce": must, "on": false}
	if on_way and wait > 0.0:
		best["way"] = _away
		best["on"] = true
		best["worth"] = _run_on(view, ground, here, _away, strong, wait, theirs, hardest, -INF, -1, _me, wait)
	var met := false
	for way in ways:
		_met_out = false
		var worth := _run_on(view, ground, from, way, strong, wait, theirs, hardest, float(best["worth"]), 0 if must else -1)
		if worth > float(best["worth"]):
			best["way"] = way
			best["worth"] = worth
			best["on"] = false
			met = _met_out
	if not is_finite(float(best["worth"])):
		best["worth"] = 0.0
	elif met and not must and wait <= 0.0 and _run_on(view, ground, here, best["way"], strong, wait, theirs, hardest,
			float(best["worth"]), 0) > float(best["worth"]):
		# Sooner than he has to is better: then as late as that is worth the most, now or in a while.
		for q in range(RUN_LOOKS - 1, -1, -1):
			if q > 0 and view.ball_ran + BrainMovement.covers_on(view.vel_of(_me).length(), 0.25 * (q + 1) + falls,
					_top, _tau) > _bounce_every:
				continue
			var worth := _run_on(view, ground, here, best["way"], strong, wait, theirs, hardest, float(best["worth"]), q)
			if worth > float(best["worth"]):
				best["worth"] = worth
				best["bounce"] = q == 0
	return best


## What the ball in man `k`'s hands is worth to his side, by the sums he makes himself (options), with
## only the men `comes` of the other side after him (man -> how long before he starts, in s; null for all of
## them): the most of running on with it (_run_on) and of `now`, the best he can do with it as it is, if he still has it when he can first
## do anything new with it. No further than `enough`: once it is worth that, nothing more is looked at. In
## the goals of the man with the ball (_change_ends).
func _worth_to_him(view: BrainView, k: int, now: float, comes: Variant, enough := INF) -> float:
	var here := view.pos_of(k)
	var strong := float(view.roster[k]["strength"])
	var wait := maxf(_any_got_at + _react - view.t, 0.0)
	var theirs := _chasers(view, wait, k, comes)
	var still := 1.0
	if wait > 0.0:
		for c in theirs:
			if c.goes:
				var due := BrainMovement.turn_plan(c.s, c.head, here + view.vel_of(k) * wait - c.at, _tackle_m,
						c.top, c.tau, _bend, _brake)[0]
				still *= 1.0 - _beats(due, wait - c.waits) * c.tackles / (c.tackles + strong)
	var best := still * now
	var hardest := theirs.duplicate()
	hardest.sort_custom(func(a: Chaser, b: Chaser) -> bool: return a.presses > b.presses)
	var from := here + view.vel_of(k) * wait
	for way in _ways(from, _attack):
		if best >= enough:
			break
		best = maxf(best, _run_on(view, _ground, from, way, strong, wait, theirs, hardest, best, -1, k))
	return best


## The ways he looks at to run with it from `here`: every 15 degrees, from straight at `goal` out to square
## across, the straightest first.
func _ways(here: Vector2, goal: Vector2) -> PackedVector2Array:
	var straight := (goal - here).normalized()
	var out := PackedVector2Array([straight])
	for q in range(1, 7):
		for turn in [1.0, -1.0]:
			out.append(straight.rotated(deg_to_rad(15.0 * q * turn)))
	return out


## Each of theirs as man `k`, who has the ball, weighs running on with it, once he can do something new
## with it in `wait` s: every man of theirs, or only those in `comes` (_worth_to_him).
## One who has had his go at him cannot tackle him again (_had_go), but he is still there to be on
## him: a kick strays by whoever is nearest (kick_strays).
func _chasers(view: BrainView, wait: float, k := _me, comes: Variant = null) -> Array[Chaser]:
	var theirs: Array[Chaser] = []
	for j in view.roster.size():
		if int(view.roster[j]["side"]) != int(view.roster[k]["side"]) and (comes == null or comes.has(j)):
			var c := Chaser.new()
			if comes != null:
				c.waits = float(comes[j])
			var his := view.vel_of(j)
			c.at = view.pos_of(j) + his * c.waits
			c.s = his.length()
			c.head = his / c.s if c.s > 0.0 else Vector2.RIGHT
			c.top = float(_tops[j])
			c.tau = float(_taus[j])
			c.tackles = float(view.roster[j]["pressure"])
			c.presses = _pressure_of(view, j, k)
			c.goes = not _had_go.has(j)
			for q in RUN_LOOKS:
				c.runs.append(BrainMovement.covers_on(c.s, maxf(wait + 0.25 * (q + 1) - c.waits, 0.0), c.top, c.tau))
			theirs.append(c)
	return theirs


## The bounces a run by man `k`, who has the ball, takes from now on.
func _bounces(view: BrainView, k: int) -> Bounces:
	var b := Bounces.new()
	b.every = _bounce_every
	b.secs = _ball.bounce_secs(float(_highs[k]) - 2.0 * _reach, _bounce_tilt)
	b.slower = (1.0 - _bounce_top) * float(_tops[k])
	b.ran = view.ball_ran
	if view.ball_back_t >= 0.0:
		b.begun = true
		b.back = view.ball_back_t - view.t
		if b.back > b.secs.y:
			# It has yet to touch the grass, and he has this far to run by then.
			b.ran = -view.vel_of(k).length() * (b.back - b.secs.y)
	return b


## What running on with it `way` from `here` in `wait` s is worth to man `k`, who has it (see options and
## _best_run), when that is more than `least`, the best way so far, bouncing it `bounce` quarter seconds from
## then (-1: as late as he can). `hardest` is `theirs`, the most Pressure on him first; `off`, how long he has
## been off on it by then.
func _run_on(view: BrainView, ground: BrainGround, here: Vector2, way: Vector2, strong: float,
		wait: float, theirs: Array[Chaser], hardest: Array[Chaser], least: float, bounce := -1, k := _me, off := 0.0) -> float:
	var best := -INF
	var plan := _run_plan(view, way, k)
	var now := view.vel_of(k)
	var hands := float(view.roster[k].get("handballing", _hb_rating))
	var bounces := _bounces(view, k)
	var last := here if off <= 0.0 else _run_at(here, now, way, plan, off, float(_tops[k]), float(_taus[k]))
	bounces.ran += view.pos_of(k).distance_to(last)
	# The chance he still has it, what the free kicks for holding the ball have cost him so far, and
	# the chance none was paid.
	var still := 1.0
	var cost := 0.0
	var clean := 1.0
	for c in theirs:
		c.early = -INF
		c.chance = 0.0
		c.pays = 0.0
	for q in RUN_LOOKS:
		var t := 0.25 * (q + 1)
		var at := _run_at(here, now, way, plan, off + t, float(_tops[k]), float(_taus[k]))
		if not ground.on_ground(at):
			break
		var out := bounces.on(t, at.distance_to(last), q == bounce)
		var held := last.lerp(at, bounces.till) if bounces.till >= 0.0 else at - way * bounces.lost
		last = at
		at -= way * bounces.lost
		var by := wait + t
		var had := still
		var paid := cost
		still = 1.0
		var unpaid := 1.0
		for c in theirs:
			if not c.goes:
				continue
			# Each of them gets one go at him: the best chance he has had anywhere on the way so far.
			# Not here, if even running straight at it he would be later than that.
			var to := at - c.at
			var far := to.length() - _tackle_m
			var has := by - c.waits
			if (has - c.early) * c.top >= far and BrainMovement.covers_on(c.s, has - c.early, c.top, c.tau) >= far:
				var due := BrainMovement.turn_plan(c.s, c.head, to, _tackle_m, c.top, c.tau, _bend, _brake,
						has - c.early)[0]
				if has - due > c.early:
					if out > 0.0 and c.early < 0.0 and has >= due:
						_met_out = true
					c.early = has - due
					var was := c.chance
					c.chance = _beats(due, has)
					# In his first quarter second of running with it he has not had his chance yet.
					if q > 0 or wait <= 0.0:
						c.pays += (c.chance - was) * c.tackles / (c.tackles + strong) \
								* lerpf(c.tackles / (c.tackles + hands), 1.0, out)
			still *= 1.0 - c.chance * c.tackles / (c.tackles + strong)
			unpaid *= 1.0 - c.pays
		cost += (clean - unpaid) * _theirs("set", at)
		clean = unpaid
		# When he has to let it go in this quarter second, only as far through it as he still has it.
		var part := bounces.till if bounces.till >= 0.0 else 1.0
		had = lerpf(had, still, part)
		paid = lerpf(paid, cost, part)
		# With nobody on him it is worth the most it can be there; who is on him only matters then.
		var worth := had * _held_worth(view, k, "directed", held, 0.0) - paid
		# He can only do something with it with it in his hands: up to when he has to let it go, and once
		# he has it back. The last look is just where he stops looking.
		if worth > maxf(best, least) and (bounces.back <= t or bounces.till >= 0.0 or q == RUN_LOOKS - 1):
			for c in hardest:
				var to := held - c.at
				if c.runs[q] + _crowd >= to.length() \
						and BrainMovement.can_reach(c.s, c.head, to, _crowd, maxf(by - c.waits, 0.0), c.top, c.tau, _bend, _brake):
					worth = had * _held_worth(view, k, "directed", held, c.presses) - paid
					break
			if worth > maxf(best, least):
				_best_for = by
			best = maxf(best, worth)
		# The chance he still has it only falls from here, and a free kick never costs them more than
		# _free_least: further on nothing can beat it.
		if still * _goal_points - cost + clean * _free_least <= maxf(best, least):
			break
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


## The kick man `k` has to his side's man `j`, with a man of `pressure` on him, as he and every other
## man on the ground weighs it (options), in his own goals (_attack, _defend); null when it is too
## short to mark or out of his range. Nobody is on that man when none of the other side gets within
## clear_of_m of where he will be as it comes down, each keeping his line; `moved` puts some
## of them elsewhere (man -> [place, velocity], or null for out of it).
func _kick_to(view: BrainView, k: int, j: int, pressure: float, moved := {}) -> Kick:
	var from := view.pos_of(k)
	var way := view.vel_of(k)
	var at := _will_be(view, from, j, way)
	var far := at.distance_to(from)
	var reach: float = _ranges[k] if k < _ranges.size() else _range
	if far < _mark_m or far > reach:
		return null
	var kick := Kick.new()
	kick.to = j
	kick.at = at
	kick.secs = _in_the_air(far, way.dot((at - from).normalized()))
	kick.keep = _kick_keep(_kick_open, float(view.roster[k].get("kicking", _stray_rating)), pressure)
	kick.kept = _held_worth(view, j, "set", at, 0.0)
	kick.lost = _theirs("loose", at)
	var his := _on_him(view, kick, moved)
	var share := kick.keep
	if not kick.open:
		var air := float(view.roster[j]["contested_marking"])
		share *= air / (air + _stop_counts * float(view.roster[his]["one_on_one"]))
		kick.lost = _spilt(at)
	kick.worth = share * kick.kept - (1.0 - share) * kick.lost
	return kick


## What a kick two sides are under is worth to the other side when nobody marks it: it is on the ground there, his side's as
## often as a long kick to a contest is kept (long_kick_keep_share).
func _spilt(at: Vector2) -> float:
	return (1.0 - _long_keep) * _theirs("loose", at) - _long_keep * _ours("loose", at)


## The man of the other side nearest where `kick` comes down, the one on the man it is to; and whether
## none of them gets within clear_of_m of there by then keeping his line (`kick.open`). `moved` as in
## _kick_to.
func _on_him(view: BrainView, kick: Kick, moved: Dictionary) -> int:
	var side := int(view.roster[kick.to]["side"])
	var his := -1
	var nearest := INF
	for i in view.roster.size():
		if int(view.roster[i]["side"]) == side:
			continue
		var stands := view.pos_of(i)
		var goes := view.vel_of(i)
		if moved.has(i):
			if moved[i] == null:
				continue
			stands = moved[i][0]
			goes = moved[i][1]
		if (stands + goes * kick.secs).distance_to(kick.at) <= _clear:
			kick.open = false
		var d := stands.distance_to(kick.at)
		if d < nearest:
			his = i
			nearest = d
	return his


## The long kick man `k` has straight at goal (_long_worth), with a man of `pressure` on him, in his own
## goals; null when the goal is in his range: that is a shot, and nobody can cut it off.
func _long_kick(view: BrainView, k: int, pressure: float) -> Kick:
	var from := view.pos_of(k)
	var reach: float = _ranges[k] if k < _ranges.size() else _range
	if from.distance_to(_attack) <= reach:
		return null
	var kicks := float(view.roster[k].get("kicking", _stray_rating))
	var way := (_attack - from).normalized()
	var kick := Kick.new()
	kick.at = from + way * reach
	kick.secs = _in_the_air(reach, view.vel_of(k).dot(way))
	kick.worth = _long_worth(from, reach, kicks, pressure)
	kick.keep = _kick_keep(_long_keep, kicks, pressure)
	kick.kept = _ours("loose", kick.at)
	kick.lost = _theirs("loose", kick.at)
	return kick


## The ball from man `k` to his side's man `j`, wherever he is, for the man minding him to weigh: the
## kick (_kick_to); by hand when he is nearer than a kick can be marked, worth the ball to him there,
## under pressure with one of the others on him; or, out of range, the longest kick he has, once he has
## run far enough to make it.
func _to_his_man(view: BrainView, k: int, j: int, pressure: float, moved: Dictionary) -> Kick:
	var kick := _kick_to(view, k, j, pressure, moved)
	if kick != null:
		return kick
	var from := view.pos_of(k)
	var way := view.vel_of(k)
	kick = Kick.new()
	kick.to = j
	kick.at = view.pos_of(j)
	var far := kick.at.distance_to(from)
	if far < _mark_m:
		kick.by_hand = true
		kick.secs = far / _most
		kick.kept = _held_worth(view, j, "directed", kick.at, 0.0)
		kick.lost = -_ours("hard", kick.at)
		_on_him(view, kick, moved)
		kick.worth = kick.kept if kick.open else -kick.lost
		return kick
	var reach: float = _ranges[k] if k < _ranges.size() else _range
	kick.later = maxf(far - reach, 0.0) / float(_tops[k])
	kick.secs = _in_the_air(reach, way.dot((kick.at - from) / far))
	kick.keep = _kick_keep(_kick_open, float(view.roster[k].get("kicking", _stray_rating)), pressure)
	kick.kept = _held_worth(view, j, "set", kick.at, 0.0)
	kick.lost = _theirs("loose", kick.at)
	kick.worth = -INF
	return kick


## The chance man `i`, at `from` and going `his`, is within clear_of_m of `at` as a ball just kicked
## comes down there in `secs` s, in the contest for it (SPEN19): sure when his line takes him there;
## else he sees it go, answers it as he answers anything (reaction_s) and races it.
func _under(i: int, from: Vector2, his: Vector2, at: Vector2, secs: float) -> float:
	if (from + his * secs).distance_to(at) <= _clear:
		return 1.0
	var off := at - from - his * _react
	if _covers_of(i, his.length(), secs - _react + _late) + _clear < off.length():
		return 0.0
	return _beats(_react + _secs_turn(i, his, off, _clear), secs)


## The share man `i`, under `kick` as it comes down, stops the other side keeping: he has to beat the man
## it is to, his One-on-one against that man's Contested marking; by hand, all of it (he is on
## him as he takes it); a kick to nobody, each of theirs who can be under it too.
func _stops(view: BrainView, i: int, kick: Kick) -> float:
	if kick.by_hand:
		return 1.0
	var his := _stop_counts * float(view.roster[i]["one_on_one"])
	if kick.to >= 0:
		return his / (his + float(view.roster[kick.to]["contested_marking"]))
	var share := 1.0
	for j in view.roster.size():
		if int(view.roster[j]["side"]) != int(view.roster[i]["side"]):
			var air := float(view.roster[j]["contested_marking"])
			share *= 1.0 - _under(j, view.pos_of(j), view.vel_of(j), kick.at, kick.secs) * air / (air + his)
	return share


## Fill in the share each man of the other side who can be under `kick`, to a man, takes off it
## (`kick.on`), `moved` as in _kick_to.
func _covered(view: BrainView, kick: Kick, moved: Dictionary) -> void:
	var side := int(view.roster[kick.to]["side"])
	for i in view.roster.size():
		if int(view.roster[i]["side"]) == side:
			continue
		var there := _under(i, moved[i][0] if moved.has(i) else view.pos_of(i),
				moved[i][1] if moved.has(i) else view.vel_of(i), kick.at, kick.secs)
		if there > 0.0:
			kick.on[i] = there * _stops(view, i, kick)


## Where man `i` stands minding his own man: goal side of him, at arm's reach. In the goals of the man
## with the ball (_read).
func _beside(view: BrainView, i: int) -> Vector2:
	var his := view.pos_of(int(_whom[i]))
	return his + (_attack - his).normalized() * _reach


## Where man `i` will be as a kick to him from `here` by a man going `way` comes down, if he keeps
## his line. The further off he is the longer it is in the air, so it is worked out a few times over.
func _will_be(view: BrainView, here: Vector2, i: int, way: Vector2) -> Vector2:
	var at := view.pos_of(i)
	if view.vel_of(i) == Vector2.ZERO:
		return at
	for n in KICK_PASSES:
		var off := at - here
		at = view.pos_of(i) + view.vel_of(i) * _in_the_air(off.length(), way.dot(off.normalized()))
	return at


## How long a kick of `far` m is in the air from a man running at `along` m/s down its line, to
## the nearest metre and metre a second.
func _in_the_air(far: float, along: float) -> float:
	var key := Vector2i(maxi(roundi(far), 1), roundi(along))
	var known: Dictionary = _shared["air"]
	if not known.has(key):
		known[key] = BrainBall.kick_secs(float(key.x), float(key.y), BrainBall.kick_adds(float(key.x), _boot), _kick_air, _g)
	return known[key]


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
## miss_open, DIR-2026-12-13-MISSED): by his Vision `vision` and the Pressure of man `k`, the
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


## Man `k`'s Pressure on him, or on man `on`: a Tagger's higher while he is on the man he is set to
## tag (FR-19, AC-18).
func _pressure_of(view: BrainView, k: int, on := -1) -> float:
	var him := _me if on < 0 else on
	var p := float(view.roster[k]["pressure"])
	var kid := str(view.roster[k]["id"])
	if _dna != null and str(_dna.tags.get(kid, "")) == (_id if on < 0 else str(view.roster[on]["id"])) \
			and view.pos_of(k).distance_to(view.pos_of(him)) <= _tackle_m:
		p += _dna.boost(kid, "pressure", ["Tagger/on_his_man"])
	return p


## How often a man of `vision` misses the open man with one of `pressure` on him.
func miss_chance(vision: float, pressure: float) -> float:
	var along := (vision - float(_miss_vision[0])) / (float(_miss_vision[1]) - float(_miss_vision[0]))
	return minf(float(_miss[1]) * pow(float(_miss[0]) / float(_miss[1]), along) * pressure / _usual_pressure, 1.0)


## The other side's men within `m` metres of `from`.
func _theirs_within(view: BrainView, from: Vector2, m: float) -> Array:
	var out: Array = []
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side and view.pos_of(i).distance_to(from) <= m:
			out.append(i)
	return out


## Why he goes at the man with the ball, "" when he does not: of those of his side who would, he can
## get to him soonest, or he leaves his own man to (_goers), or it is his own man, whom he would be minding
## anyway, until he has had his go at him.
func _goes_at_him(view: BrainView) -> String:
	var goers := _goers(view)
	if int(goers[0]) == _me:
		return "their ball: he is nearest, he goes at the man with it"
	if int(goers[4]) == _me:
		return "their ball: the man with it can kick the goal, he leaves his own man to go at him"
	if _opposite == view.ball_holder and not _had_go.has(_me) and _would_go(view, _me, _opposite):
		return "their ball: his own man has it, he goes at him"
	return ""


## The same for a man in the square, and for one already going at him, who is there to back the first man
## up as well: also when he is the second soonest and that is worth more than minding his own man
## (_backs_up; a ruck who defends the other ruck never does).
func _presses(view: BrainView) -> String:
	var go := _goes_at_him(view)
	if go == "" and int(_goers(view)[2]) == _me and not (_duties.has("ruck") and not _holds("Mobile Ruck")) and _backs_up(view):
		return "their ball: backing up the tackle is worth more than minding his man"
	return go


## The kick his side reads the man with the ball to be after, and which of them, if any, plays off his
## own man to cut it off (DIR-2026-12-22-INTERCEPT): {who, to, place, going}, `who` -1 when nobody
## does. Worked out once for all of them (_shared) as often as a man thinks (think_s); `place`, where
## he goes, was there at "t" and moves at `going`.
## They read the kick worth most to him of those he can make now, to a man (_kick_to) or long at goal
## (_long_kick), by the sum he makes himself; a man already playing off counts as on his own
## man, so that his going does not change what they read. Nobody cuts off a shot.
## Of the men free to go (not one going at the man with it, nor that man's own man, nor a man set
## to tag, nor a ruck who defends the other ruck, nor the man the kick is to's own) the one it gains
## his side the most by goes (_bet), one extra man and no more; the one already going for that kick
## goes on with it while it still pays.
func _read(view: BrainView) -> Dictionary:
	var known: Dictionary = _shared["read"]
	var k := view.ball_holder
	var same := int(known.get("k", -1)) == k and float(known.get("t", -1.0)) >= _any_got_at
	if same and view.t - float(known["t"]) < _think_s - 0.5 * _step_s:
		return known
	var was := int(known["who"]) if same else -1
	var got := {"t": view.t, "k": k, "who": -1, "to": -1, "place": Vector2.INF, "going": Vector2.ZERO}
	_shared["read"] = got
	var goers := _goers(view)
	_change_ends()
	var side := int(view.roster[k]["side"])
	var pressure := _pressure_at(view, k)
	var moved := {was: [_beside(view, was), view.vel_of(int(_whom[was]))]} if was >= 0 else {}
	var n := BrainRules.SLOT_KEYS.size()
	var them := 0 if side == 1 else n
	var read := _long_kick(view, k, pressure)
	var shot := read == null
	var most := _long_worth(view.pos_of(k), _ranges[k], float(view.roster[k].get("kicking", _stray_rating)), pressure)
	for j in range(them, them + n):
		var kick := _kick_to(view, k, j, pressure, moved) if j != k else null
		if kick != null and kick.worth > most:
			most = kick.worth
			read = kick
			shot = false
	if not shot:
		got["to"] = read.to
		if read.to >= 0:
			_covered(view, read, moved)
		var stays := was if int(known.get("to", -2)) == read.to else -1
		var gains := 0.0
		for i in range(n - them, 2 * n - them):
			var his := int(_whom[i])
			if his == k or his == read.to or i == int(goers[0]) or i == int(goers[4]) or _bound(view, i):
				continue
			var bet := _bet(view, i, read, pressure, moved)
			if bet.x <= 0.0 or (i != stays and bet.x <= gains):
				continue
			gains = INF if i == stays else bet.x
			got["who"] = i
			got["place"] = _beside(view, i).lerp(read.at, bet.y)
			got["going"] = view.vel_of(his).lerp(view.vel_of(read.to if read.to >= 0 else k), bet.y)
	_change_ends()
	return got


## Whether man `i` keeps to his own man whatever he reads: one set to tag, or a ruck who defends the
## other ruck (one without Mobile Ruck).
func _bound(view: BrainView, i: int) -> bool:
	var id := str(view.roster[i]["id"])
	return _dna.tags.has(id) or (_rucks.has(i) and not _dna.holds(id, "Mobile Ruck"))


## What playing off his own man to cut off the kick his side reads gains man `i`'s side, in points,
## and how far to go: (gain, the share of the way from beside his man to where it comes down); (0, 0)
## when he stays. In the goals of the man with the ball (_read).
## Only a good interceptor goes ("if hes not a good interceptor he will just try to sure up Morris"):
## a man with the Interceptor DNA, a locked Bronze too ("a locked bronze still does these behaviours",
## DIR-2026-12-17-DNA-LOCKED), or one who reads the play better than _good_reads.
## He is right as often as his Reading the play has him (_reads_right). Right, he is off with the
## kick and races it from where he stands (_beats); wrong, it goes to his own man, he has gone the wrong
## way for as long as he takes to answer it, and he pulls up and comes back. Staying, he is on
## his man either way, and gets to a kick to another man only as any man does who sees it go. He
## goes on off his man, a quarter of the way at a time, while each step is worth more than the last.
## Nobody goes when the man with it would then sooner give it to his man, left alone.
## An Interceptor makes more of what his going brings, the kick he is right about cut off, and of nothing
## else ("Interceptor/reads the pass"): what it costs when it goes to his own man counts in full, so he does not
## leave him for a kick he can do little about. He does so alike at every tier: the boost on his Reading the play is how
## well it comes off and never how often he goes, so it is not in here (DIR-2026-12-17-DNA-SAME, FR-4).
func _bet(view: BrainView, i: int, read: Kick, pressure: float, moved: Dictionary) -> Vector2:
	var id := str(view.roster[i]["id"])
	var reads := float(view.roster[i]["reading_play"])
	if reads <= _good_reads and not _dna.holds(id, "Interceptor"):
		return Vector2.ZERO
	var top := float(_tops[i])
	var tau := float(_taus[i])
	var from := _beside(view, i)
	var far := from.distance_to(read.at)
	# Nothing in it for him: even from the first step off his man he is too late for the kick.
	if BrainMovement.covers_on(0.0, read.secs + _late, top, tau) + _clear < 0.75 * far:
		return Vector2.ZERO
	var right := _reads_right(reads)
	var tilt := _dna.pull(id, ["Interceptor/reads the pass"])
	var k := view.ball_holder
	var his := int(_whom[i])
	var gone_off := moved.duplicate()
	gone_off[i] = null
	if _to_his_man(view, k, his, pressure, gone_off).worth > read.worth:
		return Vector2.ZERO
	var own := _to_his_man(view, k, his, pressure, moved)
	if not own.by_hand:
		_covered(view, own, moved)
	var takes := _stops(view, i, read)
	var minds := _stops(view, i, own)
	# What they have of it with him staying: the kick he reads, and one to his own man.
	var stayed := read.with(i, takes * _beats(_react + BrainMovement.secs_on(0.0, far - _clear, top, tau), read.secs))
	var minded := own.with(i, minds)
	var way := (read.at - from).normalized()
	# How far he runs the wrong way before he answers, how fast he is going then, and how far he
	# takes to pull up.
	var gone := BrainMovement.covers_on(0.0, _react, top, tau)
	var pace := top * (1.0 - exp(-_react / tau))
	var stops := pace * pace / (2.0 * _brake)
	var best := 0.0
	var share := 0.0
	for step in 5:
		var to_go := far * (1.0 - 0.25 * step)
		var there := _beats(BrainMovement.secs_on(0.0, to_go - _clear, top, tau), read.secs)
		var turned := from + way * minf(far - to_go + gone + stops, far)
		var back := _react + (pace / _brake if to_go > gone else 0.0) \
				+ BrainMovement.secs_on(0.0, turned.distance_to(own.at) - _clear, top, tau)
		var brings := right * (stayed - read.with(i, takes * there))
		var costs := (1.0 - right) * (own.with(i, minds * _beats(back, own.secs + own.later)) - minded)
		var go := _tilted(brings, tilt) - costs
		if go <= best:
			if step > 0:
				break
			continue
		best = go
		share = 0.25 * step
	return Vector2(best, share) if share > 0.0 else Vector2.ZERO


## How often a man whose Reading the play is `reads` is right about whom a kick is meant for
## (body.json read_pass).
func _reads_right(reads: float) -> float:
	var along := (reads - float(_read_rating[0])) / (float(_read_rating[1]) - float(_read_rating[0]))
	var wrong := 1.0 - float(_read_share[0])
	return 1.0 - minf(wrong * pow((1.0 - float(_read_share[1])) / wrong, along), 1.0)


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
		"ball_marked", "mark_held":
			return held != 0
		"ball_on_ground":
			# While a kick is in the air he is there to spoil (_takes_kick); off the hands or down, it is anybody's.
			return view.kick_by < 0
		"defender_wins_it":
			return held == -_side
		"another_sooner":
			return held == -_side and _presses(view) == ""
		"man_first":
			return held == -_side and int(_read(view)["who"]) != _me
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
	var land := _ball.landing(view.ball_pos, view.ball_vel, view.kick_air)
	var at: Vector3 = land.get("at", view.ball_pos)
	return Vector2(at.x, at.y)


## At man `him` where he is, on the run, into `out`: he need not pull up when he gets there.
func _go_at(view: BrainView, him: int, out: Dictionary) -> void:
	_after = him
	out["target"] = view.pos_of(him)
	out["going"] = view.vel_of(him)
	out["near"] = _reach
	out["pace"] = INF


## Where he goes to take the ball on the run, into `out`: at the first place on its way he can
## get a hand to it, going no faster there than he can pick it up clean. By his soonest way when
## it takes him all his pace to be there; with time to spare, so that he and the ball are there
## together. When one of theirs is to have it before him (_beaten_by), he goes at that man instead, as at any
## man with it: he sees him getting there, so that man having it is nothing new to him.
func _meet(view: BrainView, here: Vector2, out: Dictionary) -> void:
	var first := _gets_to(view, _me)
	var knock := _knocks_on(view, first)
	if not knock.is_empty():
		_meets_him = -1
		_same_run = (knock["from"] as Vector2).distance_to(_meets_at) <= _reach
		_meets_at = knock["from"]
		_knock_at = knock["at"]
		out["knock"] = knock
		out["target"] = knock["from"]
		out["near"] = _reach
		out["pace"] = INF
		out["why"] = knock["why"]
		return
	var soon := float(first["t"])
	var him := _beaten_by(view, soon)
	if him < 0:
		first = _kicked_up(view, first)
		if float(first["t"]) > soon:
			out["grabs_at"] = view.t + float(first["t"])
			soon = float(first["t"])
	var pace := float(first["pace"])
	if him >= 0:
		_same_run = him == _meets_him
		_meets_him = him
		_meets_at = Vector2.INF
		_go_at(view, him, out)
		return
	_meets_him = -1
	_same_run = (first["at"] as Vector2).distance_to(_meets_at) <= _reach
	_meets_at = first["at"]
	_get_there_with_it(view, here, first["at"], soon, _reach, pace, out)


## At the place `at` as the ball is there in `soon` s, within `near` m of it and going no faster than `pace`, into `out`: by his
## soonest way when it takes him all his pace, else so that he and the ball are there together.
func _get_there_with_it(view: BrainView, here: Vector2, at: Vector2, soon: float, near: float, pace: float, out: Dictionary) -> void:
	out["target"] = at
	out["near"] = near
	out["pace"] = pace
	var way := at - here
	if soon <= LOOK_S or not _can_reach(_me, view.vel_of(_me), way, maxf(near, LOOK_S), soon - LOOK_S, pace):
		return
	# There with it, not through it: he runs with the place that gets there as the ball does.
	out["target"] = here
	out["going"] = way / soon
	if is_finite(pace):
		out["going"] = (way / soon).limit_length(sqrt(pace * pace + 2.0 * _brake * maxf(way.length() - near, 0.0)))
	out["near"] = 0.0
	out["pace"] = 0.0


## A kick is in the air: what he does about it, true when it is one of these (job, why). Judged afresh each time he
## thinks, for as long as it is up:
## - he goes up for it ("contest", to mark it; "spoil", when one of theirs is in front of him and his side did not kick it,
##   "the spoil is the default when the forward has the front position", WAFB14): the man it is for, "he would move to where
##   the ball is going to land" (DIR-2026-12-13-MARKER); the first of his side to it; a man whose own man is one of those,
##   when he can be there with him; an Interceptor or a good reader of the play of the side that did not kick it, when he
##   can be there as well ("impacting another marking contest either for an intercept mark or spoil"), and a Gorilla of
##   either side ("crashes the packs and brings the ball to ground", both his DNA sheet);
## - "crumb": of the side that kicked it, a forward who can be at the foot of the pack by the time it is there, and the mids,
##   who follow it ("reads the crumbs well", DNA sheet; most marking contests spill, GF21).
## Everyone else does what he was doing: a back his man. How soon each of them reads where it is coming down is the same
## for everybody, a reaction (gap N3-READ: how much his Reading the play counts is not ruled).
func _takes_kick(view: BrainView) -> bool:
	var ours := int(view.roster[view.kick_by]["side"]) == _side
	var spot := _under_it(view)
	var front := int(spot["who"])
	var mine := _gets_there_first(view, _side)
	var theirs := _gets_there_first(view, -_side)
	var tagged := _his_man >= 0
	var goes := ""
	if _me == view.kick_to:
		goes = "the kick is to him"
	elif _me == mine and not (tagged and theirs != _his_man and front != _me):
		goes = "he is the first of his side to the kick"
	elif _in_it(view, spot):
		var his := _his_man if tagged else _opposite
		if his == view.kick_to or his == theirs:
			goes = "the kick is to his man" if his == view.kick_to else "his man is under the kick"
		elif tagged:
			pass
		elif not ours and (_holds("Interceptor") or (float(view.roster[_me]["reading_play"]) > _good_reads and _duties.has("man"))):
			goes = "he reads the kick and makes it two on one"
		elif _holds("Gorilla"):
			goes = "he crashes the pack"
	if goes != "" and _me != view.kick_by:
		job = "contest" if ours or int(view.roster[front]["side"]) == _side else "spoil"
		why = goes
		return true
	if ours and not tagged and (_mids.has(_me) or (_forward() and _reaches(view, _foot(view, spot), float(spot["t"]) + _react))):
		job = "crumb"
		why = "a team-mate is under the kick: he goes to the foot of the pack"
		return true
	return false


## Whether his place is in the forward line: no duty of a back's, a wing's, a mid's or a ruck's.
func _forward() -> bool:
	return not (_duties.has("man") or _duties.has("wing_join") or _square())


## Who can take the kick in the air first, where and how long from now: {who, at, t, along}, `along` the way it is going over
## the grass there. Worked out once for all 36.
func _under_it(view: BrainView) -> Dictionary:
	var known: Dictionary = _shared.get("under", {})
	if float(known.get("at_t", -1.0)) == view.t:
		return known
	var who := _gets_there_first(view, 0)
	var got := _gets_to(view, who)
	var path := _path(view)
	var goes := path.vel[mini(roundi(float(got["t"]) / LOOK_S), path.vel.size() - 1)]
	known = {"at_t": view.t, "who": who, "at": got["at"], "t": got["t"], "along": Vector2(goes.x, goes.y).normalized()}
	_shared["under"] = known
	return known


## Whether he can be in the contest for it (contest_within_m, SPEN19) when it gets there.
func _in_it(view: BrainView, spot: Dictionary) -> bool:
	return _reaches(view, spot["at"], float(spot["t"]))


## Whether he can be within contest_within_m of `at` in `t` s, once he has answered the kick.
func _reaches(view: BrainView, at: Vector2, t: float) -> bool:
	var his := view.vel_of(_me)
	var waits := maxf(_stuck_t - view.t, 0.0)
	return _can_reach(_me, his, at - view.pos_of(_me) - his * waits, _clear, t - waits)


## Where he goes for a kick in the air, into `out`: to take it where he can first get to it, or, with another man in front
## of him, to where that man takes it, to be there with him and it.
func _go_up(view: BrainView, here: Vector2, out: Dictionary) -> void:
	var spot := _under_it(view)
	_same_run = (spot["at"] as Vector2).distance_to(_meets_at) <= _reach
	_meets_at = spot["at"]
	_meets_him = -1
	_get_there_with_it(view, here, spot["at"], float(spot["t"]), _reach, INF, out)


## The foot of the pack for him: as near as he can stand to it and be no part of it (contest_within_m and an arm's reach, a
## stand-in: how far off it is no source says, gap F11), in front of it, where the ball came from, or at the side he comes from.
func _foot(view: BrainView, spot: Dictionary) -> Vector2:
	var off := view.pos_of(_me) - (spot["at"] as Vector2)
	var front: Vector2 = -(spot["along"] as Vector2)
	var best := front
	for way in [front.orthogonal(), -front.orthogonal()]:
		if off.dot(way) > off.dot(best):
			best = way
	return (spot["at"] as Vector2) + best * (_clear + _reach)


## To the foot of the pack as the ball gets there, into `out`.
func _crumb(view: BrainView, here: Vector2, out: Dictionary) -> void:
	var spot := _under_it(view) if view.kick_by >= 0 else {}
	if not spot.is_empty():
		_get_there_with_it(view, here, _foot(view, spot), float(spot["t"]), 0.0, INF, out)


## Where the loose ball comes down, or stops, going as it is.
func _knocked_to(view: BrainView) -> Vector2:
	if view.ball_mode != BrainBall.Mode.LOOSE:
		return _comes_down(view)
	var on := Vector2(view.ball_vel.x, view.ball_vel.y)
	return Vector2(view.ball_pos.x, view.ball_pos.y) + on * on.length() / (2.0 * _decel)


## The man of theirs who is to have the loose ball before he can get a hand to it himself in `soon` s: the first
## of theirs to it, sooner than him and than anybody on his side. -1 for nobody.
func _beaten_by(view: BrainView, soon: float) -> int:
	var him := _gets_there_first(view, -_side)
	if him < 0:
		return -1
	var t := float(_gets_to(view, him, soon)["t"])
	var mate := _gets_there_first(view, _side)
	if t >= soon or (mate >= 0 and mate != _me and float(_gets_to(view, mate, t + LOOK_S)["t"]) <= t):
		return -1
	return him


## Whether one of theirs is to have the loose ball before any of his side and he is one to go at him, whoever else does:
## he is his own man, or he is on his way at him already. As it will be once that man has it (_presses, _turns_to), so
## that man taking it is nothing new to him.
func _his_to_go_at(view: BrainView) -> bool:
	var him := _beaten_by(view, float(_gets_to(view, _me)["t"]))
	return him >= 0 and (him == _opposite or _on_his_way(_me, him))


## Off he goes on his run (_away), flat out, into `out`.
func _run_out(here: Vector2, out: Dictionary) -> void:
	_on_way = true
	out["target"] = here + _away * _run_far(here, _top, _attack)


## Whether a ball in the air comes into his hands as he runs on the way he is going (_away), flat out: within
## an arm's reach of him and no higher than he can take it. It has changed nothing of his run then, so he runs
## on and takes it as he goes (DIR-2026-12-13-ONTHERUN), with nothing to answer (DIR-2026-12-11-REACT).
func _runs_onto(view: BrainView, here: Vector2) -> bool:
	if view.ball_mode != BrainBall.Mode.FLIGHT or view.ball_bounced:
		return false
	var plan := _run_plan(view, _away)
	var now := view.vel_of(_me)
	var goes := Vector2(view.ball_vel.x, view.ball_vel.y)
	var off := Vector2(view.ball_pos.x, view.ball_pos.y) - here
	for q in int(float(_ball.landing(view.ball_pos, view.ball_vel).get("t", 0.0)) / LOOK_S) + 1:
		var t := LOOK_S * q
		if view.ball_pos.z + view.ball_vel.z * t - 0.5 * _g * t * t <= float(_highs[_me]) \
				and (off + goes * t).distance_to(_run_at(Vector2.ZERO, now, _away, plan, t)) <= _reach:
			return true
	return false


## Where the ball goes from now (Path): through the air as it flies, then hop by hop as a ball usually comes off the
## grass (BrainBall.usual_hop), for nobody can tell which way an oval ball will kick until it has; then along the
## grass until it stops. Each bounce shows him the ball's real way again. Worked out once for all 36 (_shared).
func _path(view: BrainView) -> Path:
	var key := [view.ball_pos, view.ball_vel, view.ball_mode, view.ball_bounced]
	if _shared.get("path_of") == key:
		return _shared["path"]
	var out := Path.new()
	var p := view.ball_pos
	var v := view.ball_vel
	var rolling := view.ball_mode == BrainBall.Mode.LOOSE
	var hopped := rolling or view.ball_bounced
	for n in PATH_LOOKS:
		out.at.append(p)
		out.vel.append(v)
		out.hops.append(1 if hopped else 0)
		var left := LOOK_S
		while left > 0.0 and not rolling and view.kick_air > 0.0 and not hopped:
			var on := BrainBall.kick_on(p, v, view.kick_air, _g, left)
			p = on[0]
			v = on[1]
			left -= float(on[2])
			if left > 0.0 or p.z <= 0.0:
				v = _ball.usual_hop(v, false)
				hopped = true
				rolling = v.z <= 0.0
		while left > 0.0 and not rolling:
			var lands: Dictionary = _ball.landing(p, v)
			var t := minf(float(lands.get("t", left)), left)
			if t < left:
				v = _ball.usual_hop(Vector3(v.x, v.y, v.z - _g * t), hopped)
				p = lands["at"]
				hopped = true
				rolling = v.z <= 0.0
			else:
				p += v * t + Vector3(0.0, 0.0, -0.5 * _g * t * t)
				v.z -= _g * t
			left -= t
		if rolling:
			var pace := Vector2(v.x, v.y).length()
			if pace <= 0.0:
				break
			var t := minf(left, pace / _decel)
			p += v * (t - 0.5 * _decel * t * t / pace)
			v *= 1.0 - _decel * t / pace if t < pace / _decel else 0.0
	_shared["path_of"] = key
	_shared["path"] = out
	return out


## The first place on the ball's way (_path) where man `i` can take it, how long from now, and the most he
## can be going there to take it: {at, t, pace}. In the air it must have come down to as high as he reaches; once it
## has met the grass, only where he can take it clean (_clean_pace), and where it stops at the last; and not
## before the world lets him take it (_held_off), nor, when he has just knocked it on, before it is out of his reach or down.
## With `touch`, the first place he can get a hand to it at all, however fast it goes by. `t` is INF when that is no
## sooner than `before`.
func _gets_to(view: BrainView, i: int, before := INF, touch := false) -> Dictionary:
	var from := view.pos_of(i)
	var path := _path(view)
	var his := view.vel_of(i)
	var s := his.length()
	var closes := LOOK_S * (float(_tops[i]) + Vector2(view.ball_vel.x, view.ball_vel.y).length())
	var last := path.at.size() - 1
	var wait := _held_off(view, i)
	var n := ceili(wait / LOOK_S - 1.0e-4)
	if i == view.ball_off_hand:
		while n < last and (path.hops[n] == 0 or view.ball_mode == BrainBall.Mode.LOOSE) and path.flat(n).distance_to(from + his * (LOOK_S * n)) <= _reach:
			n += 1
	while n < last:
		var t := LOOK_S * n
		if t >= before:
			return {"at": from, "t": INF, "pace": 0.0}
		var off := path.flat(n) - from
		var short := off.length() - _reach - _covers_of(i, s, t)
		if short > 0.0:
			# Not even running straight at it, nor until the two of them can have closed what is left.
			n += maxi(int(short / closes), 1)
			continue
		if path.at[n].z <= float(_highs[i]):
			var pace := INF
			if path.hops[n] == 1 and not touch:
				# He gets there somewhere between this look and the next: a pace that is clean at both. (A rolling ball
				# slows quicker than he can: a shade too quick as he reaches it, he would run on past it.)
				for look in [n, n + 1]:
					var goes := path.vel[look]
					pace = minf(pace, _clean_pace(off, Vector2(goes.x, goes.y), goes.z))
			if pace >= 0.0 and _can_reach(i, his, off, _reach, t, pace):
				return {"at": path.flat(n), "t": t, "pace": pace}
		n += 1
	var over := maxf(LOOK_S * last, wait)
	if over >= before:
		return {"at": from, "t": INF, "pace": 0.0}
	return {"at": path.flat(last), "t": maxf(over, _secs_turn(i, his, path.flat(last) - from, _reach, _clean)), "pace": _clean}


## When he takes a ball he could first get his hands to at `first`: "it is difficult to pickup a moving football so
## players will time their grab when the ball has kicked up into an easier grabbing position"
## (DIR-2026-12-25-LOOSE). When it is coming up off the grass, or about to, he takes it at the top of that hop, higher
## and hanging there for him, so long as waiting that long costs his side no chance of having it first (LEAST_CHANCE).
func _kicked_up(view: BrainView, first: Dictionary) -> Dictionary:
	var path := _path(view)
	var last := path.at.size() - 1
	var from := roundi(float(first["t"]) / LOOK_S)
	if from >= last or path.hops[from] == 0:
		return first
	var top := from
	while top < last - 1 and not (path.vel[top].z > 0.0 and path.vel[top + 1].z <= 0.0):
		if path.vel[top].z == 0.0:
			return first   # it only rolls from here
		top += 1
	if top >= last - 1 or path.at[top].z <= path.at[from].z:
		return first
	var off := path.flat(top) - view.pos_of(_me)
	var pace := INF
	for look in [top, top + 1]:
		var goes := path.vel[look]
		pace = minf(pace, _clean_pace(off, Vector2(goes.x, goes.y), goes.z))
	var t := LOOK_S * top
	if pace < 0.0 or not _can_reach(_me, view.vel_of(_me), off, _reach, t, pace):
		return first
	var opp := _gets_there_first(view, -_side)
	var theirs := INF if opp < 0 else float(_gets_to(view, opp)["t"])
	if _beats(float(first["t"]), theirs) - _beats(t, theirs) >= LEAST_CHANCE:
		return first
	return {"at": path.flat(top), "t": t, "pace": pace}


## Whether he knocks the loose ball on when he gets to it, instead of taking it: {} to take it, else {to, at, from, why}, whom
## for (himself for the space he runs on into) and where, and where he gets a hand to it. "knowing that if they posess it
## then they're likely to be tackled immediately, if they slap the ball forward they give themselves a chance to either
## get some distance from their man and collect the ball safely, or tap it forward to a teammate who can take it and go"
## (DIR-2026-12-25-LOOSE). He weighs it as he weighs everything, once he is a reaction from it:
## - taking it at `first`: the chance he has it before any of theirs, times what it is worth in his hands there with them
##   as close as they are (_worth_got);
## - knocking it on, from the first moment he can get a hand to it, however hot it is: to each team-mate, onto his run, or
##   for himself, each way he can go every 30 degrees out to square across his run and as far as a handball goes; only
##   where his hand can send it from there (BrainTap.knock). Everyone but him has to answer it. What it is worth is the
##   chance the man it is for has it before any of theirs (_first_there), over how far off the middle he hits it, times
##   what it is worth in that man's hands there, less what it is worth to them if not.
## With a man of theirs on him his one look, by his Vision, can miss the team-mates in the clear (body.json miss_open).
func _knocks_on(view: BrainView, first: Dictionary) -> Dictionary:
	var touch := _gets_to(view, _me, INF, true)
	var gone := float(touch["t"])
	if gone > _react or _ground == null:
		return {}
	var opp := _gets_there_first(view, -_side)
	if not _had and _rucks.has(_me):
		# The ball has come down between the two rucks: theirs stands as near it as he does.
		opp = _first_of(view, range(view.roster.size()).filter(func(i): return int(view.roster[i]["side"]) != _side))
	if opp < 0:
		return {}
	var now := {}
	var comes := {}
	for j in view.roster.size():
		if int(view.roster[j]["side"]) != _side:
			now[j] = 0.0
			comes[j] = gone + _react
	var them := float(_gets_to(view, opp)["t"])
	if _beats(float(first["t"]), them) > 1.0 - LEAST_CHANCE \
			and _caught(view, _me, first["at"], float(first["t"]), _chasers(view, float(first["t"]) + _react, _me, now)).x > 1.0 - LEAST_CHANCE:
		return {}   # nobody to beat him to it, nor to tackle him once he has it
	var path := _path(view)
	var look := mini(roundi(gone / LOOK_S), path.at.size() - 1)
	var k := Knock.new()
	k.ball = path.at[look]
	k.comes = path.vel[look]
	k.gone = gone
	k.rolls = path.hops[look] == 1 and k.ball.z <= 0.0
	k.reaching = k.from() - view.pos_of(_me)
	k.stuck = _stuck_t - view.t
	if _news_t >= 0.0 and (touch["at"] as Vector2).distance_to(_meets_at) > _reach:
		k.stuck = maxf(k.stuck, _news_t + _react - view.t)
	var near := _nearest_of(view, view.pos_of(_me), _theirs_within(view, view.pos_of(_me), _crowd))
	var missed := false
	if near >= 0:
		if _eye < 0.0:
			_eye = _dice.randf() if _dice != null else 1.0
			_eye_pressure = _pressure_of(view, near)
		missed = _eye < miss_chance(_vision_now(view), _eye_pressure)
	# The best place to knock it to for each team-mate and for himself, going by where it is meant to go.
	var tries := {}
	for i in view.roster.size():
		if i == _me or int(view.roster[i]["side"]) != _side or (not _had and _rucks.has(i)) \
				or (missed and _theirs_within(view, view.pos_of(i), _clear).is_empty()):
			continue
		var at := view.pos_of(i) + view.vel_of(i) * gone
		for n in KICK_PASSES:
			at = view.pos_of(i) + view.vel_of(i) * (gone + _ball.knock_secs(k.ball, at, k.rolls))
		_tries(view, tries, i, at, k)
	var on := view.vel_of(_me).normalized() if view.vel_of(_me) != Vector2.ZERO else k.reaching.normalized()
	for way in range(-3, 4):
		for cut in range(1, KNOCK_CUTS + 1):
			_tries(view, tries, _me, k.from() + on.rotated(deg_to_rad(KNOCK_WAYS_DEG * way)) * _far_hand * cut / KNOCK_CUTS, k)
	if tries.is_empty():
		return {}
	var takes := _beats(float(first["t"]), them)
	var hold := _worth_got(view, _me, first["at"], float(first["t"]), now)
	var sure := _beats(gone, them)
	var lost := (1.0 - sure) * _theirs("loose", k.from())
	var best := {}
	# What it has to be worth, once he has a hand to it, to beat taking it.
	var most := (takes * hold - (1.0 - takes) * _theirs("loose", first["at"]) + lost) / maxf(sure, LEAST_CHANCE)
	for i in tries:
		var at: Vector2 = tries[i]["at"]
		var how: Dictionary = tries[i]["how"]
		k.aim = at
		# Off the ball's middle by his own spread: five places his hand can meet it stand for all of them, the middle, either
		# side, over and under it (Gauss's rule).
		var p := 0.0
		var gone_to_them := 0.0
		var due := INF
		for spot in KNOCK_SPOTS:
			_sent(k, how, spot * _knock_wild / _ball_wide)
			var share := (2.0 if spot == Vector2.ZERO else 1.0) / 6.0
			var his := _first_there(view, i, k)
			p += share * his
			gone_to_them += share * (1.0 - his) * _theirs("loose", k.at)
			if spot == Vector2.ZERO:
				due = _there_in(view, i, k)
		if p < LEAST_CHANCE:
			continue
		var least := (most + gone_to_them) / p
		var got := _worth_got(view, i, at, due, comes, least)
		var worth := p * got - gone_to_them
		if got > least and worth > most:
			most = worth
			best = {"to": i, "at": at, "from": touch["at"], "why": "the ball is loose: knocking it on for himself, clear of his man, is worth most" if i == _me
					else "the ball is loose: knocking it on to a team-mate is worth most"}
	return best


## Put knocking it on for man `i` to `at` into `tries` (man -> {at, how, worth}) when it is on the ground, out of the reach
## of the man who hits it, no harder than a handball, a push his hand can give it, and better for him than what is there,
## by the chance he is there first and what the ball is worth at that place alone.
func _tries(view: BrainView, tries: Dictionary, i: int, at: Vector2, k: Knock) -> void:
	if at.distance_to(k.from()) <= _reach or not _ground.on_ground(at):
		return
	var out := _ball.knock_vel(k.ball, at, k.rolls)
	if out.length() > _most:
		return
	var how := _hand.knock(k.comes, out, k.reaching)
	if how.is_empty():
		return
	k.aim = at
	_sent(k, how, Vector2.ZERO)
	var p := _first_there(view, i, k)
	var worth := p * _ours("loose", at) - (1.0 - p) * _theirs("loose", at)
	if not tries.has(i) or worth > float(tries[i]["worth"]):
		tries[i] = {"at": at, "how": how, "worth": worth}


## Where the ball goes when his hand meets it `off` its middle (a share of its half-width) with the push `how`, into `k`.
func _sent(k: Knock, how: Dictionary, off: Vector2) -> void:
	k.out = _hand.hit(k.comes, _hand.off_middle(how["n"], off), how["n"] * float(how["palm"]))["vel"]
	k.slides = k.rolls and k.out.z <= 0.0
	k.hop = Vector3.ZERO
	var on := Vector2(k.out.x, k.out.y)
	if k.slides:
		k.lands = k.gone + on.length() / _decel
		k.at = k.from() + on * 0.5 * (k.lands - k.gone)
		return
	k.lands = k.gone + _hand.lands_in(k.ball, k.out)
	k.at = k.from() + on * (k.lands - k.gone)
	k.hop = _ball.usual_hop(Vector3(on.x, on.y, k.out.z - _g * (k.lands - k.gone)), false)


## The chance man `i` of his side has the ball knocked on (`k`) before any of theirs.
func _first_there(view: BrainView, i: int, k: Knock) -> float:
	if not _ground.on_ground(k.at):
		return 0.0
	var them := INF
	for j in view.roster.size():
		if int(view.roster[j]["side"]) == _side or (not _had and _rucks.has(j) and not _rucks.has(_me)):
			continue
		them = minf(them, _there_in(view, j, k, them))
	return _beats(_there_in(view, i, k), them)


## When the ball he knocks on (`k`), running at `his`, is out of his own reach, so that he can go after it
## (BrainWorld._take): as it lands at the latest.
func _off_him(k: Knock, his: Vector2) -> float:
	var off := k.reaching.limit_length(_reach)
	var goes := Vector2(k.out.x, k.out.y) - his
	var a := goes.length_squared()
	if a <= 0.0:
		return k.lands
	var b := off.dot(goes)
	return minf(k.gone + (-b + sqrt(maxf(b * b - a * (off.length_squared() - _reach * _reach), 0.0))) / a, k.lands)


## When man `i` has his hands to the ball knocked on (`k`), or INF when that is no sooner than `before`: out of the air as it
## comes down to him or as it lands, or as it dies along the grass, when the way he is going has him there, or when he has
## answered it (reaction_s) and run there by then. The man who knocks it on has nothing to answer when it goes where he
## meant it to, once he is free of the line he is on. When it comes down with
## nobody there it bounces: he has it at the top of the hop it usually takes, or as that comes down, or goes on after it.
func _there_in(view: BrainView, i: int, k: Knock, before := INF) -> float:
	var here := view.pos_of(i)
	var his := view.vel_of(i)
	var top := float(_tops[i])
	# Standing still he has no line to carry: he is off at once (BrainMovement.react).
	var hears := k.gone + (0.0 if _stands(view, i) else _react)
	var starts := here + his * hears
	if i == _me:
		if k.at.distance_to(k.aim) <= _reach:
			hears = maxf(k.gone, k.stuck)
		starts = k.from() - k.reaching.limit_length(_reach) + his * (hears - k.gone)
	var from := k.gone
	if not k.slides:
		var up := k.out.z * k.out.z + 2.0 * _g * (k.ball.z - float(_highs[i]))
		from += maxf((k.out.z + sqrt(up)) / _g, 0.0) if up > 0.0 else 0.0
	from = clampf(maxf(from, maxf(_off_him(k, his), hears) if i == _me else k.gone + _react), k.gone, k.lands)
	var hop := k.hop.z / _g if not k.slides else 0.0
	for q in KNOCK_LOOKS + (3 if hop > 0.0 else 1):
		if q == 0 and i == _me:
			continue   # it is only just out of his reach
		var t := lerpf(from, k.lands, float(q) / KNOCK_LOOKS) if q <= KNOCK_LOOKS else k.lands + hop * (q - KNOCK_LOOKS)
		if t >= before:
			return INF
		var at := k.along(t)
		if i != _me and (here + his * t).distance_to(at) <= _reach:
			return t
		var off := at - starts
		if off.length() - _reach <= top * (t - hears) and hears + _secs_turn(i, his, off, _reach) <= t:
			return t
	var over := k.lands + 2.0 * hop
	var last := k.along(over)
	if maxf(over, hears + (last.distance_to(starts) - _reach) / top) >= before:
		return INF
	return maxf(over, hears + _secs_turn(i, his, last - starts, _reach))


## What the ball is worth to his side in the hands of his side's man `k`, who takes it at `at` in `due` s with the men `comes`
## of theirs after him (man -> how long before he starts): the better of what he can do with it the moment he can do
## anything (reaction_s), a handball in the clear or the ball in his hands (_held_worth), if he has not been tackled by
## then, or caught, the handball he may still get away; and running on with it (_run_on), as the man with the ball weighs it.
## `least` when it is worth no more than that.
func _worth_got(view: BrainView, k: int, at: Vector2, due: float, comes: Dictionary, least := -INF) -> float:
	var strong := float(view.roster[k]["strength"])
	var wait := due + _react
	var from := at + view.vel_of(k) * _react
	var theirs := _chasers(view, wait, k, comes)
	var caught := _caught(view, k, at, due, theirs)
	var still := caught.x
	var away := caught.y
	var now := _held_worth(view, k, "loose", at, 0.0)
	var close := 0.0
	var nearest := INF
	for i in view.roster.size():
		if i == k or int(view.roster[i]["side"]) != _side or view.pos_of(i).distance_to(at) > _far_hand:
			continue
		var clear := _theirs_within(view, view.pos_of(i), _clear).is_empty()
		var worth := _ours("directed" if clear else "hard", view.pos_of(i))
		if clear:
			now = maxf(now, worth)
		if view.pos_of(i).distance_to(at) < nearest:
			nearest = view.pos_of(i).distance_to(at)
			close = worth
	var best := maxf(still * now + (away - still) * maxf(close, 0.0), least)
	var hardest := theirs.duplicate()
	hardest.sort_custom(func(a: Chaser, b: Chaser) -> bool: return a.presses > b.presses)
	for way in _ways(from, _attack):
		best = maxf(best, _run_on(view, _ground, from, way, strong, wait, theirs, hardest, best, -1, k))
	return best


## The chance man `k`, who takes the ball at `at` in `due` s, has not been caught by `theirs` by the time he can do anything
## with it (reaction_s), and the chance he has not or, caught, still gets a handball away (BrainWorld._tackle).
func _caught(view: BrainView, k: int, at: Vector2, due: float, theirs: Array[Chaser]) -> Vector2:
	var strong := float(view.roster[k]["strength"])
	var hands := float(view.roster[k].get("handballing", _hb_rating))
	var from := at + view.vel_of(k) * _react
	var out := Vector2.ONE
	for c in theirs:
		# Not him, if flat out in a straight line he would still be late.
		if (c.at.distance_to(from) - _tackle_m) / c.top > due + _react - c.waits + 4.0 * _race_sd:
			continue
		var t := BrainMovement.turn_plan(c.s, c.head, from - c.at, _tackle_m, c.top, c.tau, _bend, _brake)[0]
		var held := _beats(t, due + _react - c.waits) * c.tackles / (c.tackles + strong)
		out *= Vector2(1.0 - held, 1.0 - held * c.tackles / (hands + c.tackles))
	return out


## The most a man coming `way` at a ball on the grass or off a bounce, going `roll` along the
## ground and `up`, can be going as he gets a hand to it to take it clean: the two of them closing
## at no more than gather_speed_limit. -1 when no pace of his will do: the ball coming at him, or
## going across him, faster than that.
func _clean_pace(way: Vector2, roll: Vector2, up: float) -> float:
	var along := roll.dot(way.normalized())
	var spare := _clean * _clean - up * up - (roll.length_squared() - along * along)
	return along + sqrt(spare) if spare >= 0.0 and along + sqrt(spare) >= 0.0 else -1.0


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
## - blocking (a team-mate goes for the loose ball): he stands in the way of the first of theirs to it
##   (_ways_to_block);
## - before the hit, the man his ruck means to tap it to: he stands off until the throw starts down, then
##   runs the way his ruck called, or with none called (his ruck missed the look) an open way the tap can
##   get to him on (_way_for_it), so that it meets him on the move;
## - with the ball loose and a team-mate first to it, or once his side has it, he is off: the
##   way at goal that is open, so the handball meets him on the run, a mid or a ruck never further
##   from the ball than a handball goes;
## - with the other side first to it he holds off it, 4 to 6 m behind it where there is most
##   room; a wing or a ruck as far as a handball goes, on his own side.
func _support(view: BrainView, ground: BrainGround, here: Vector2, out: Dictionary) -> void:
	_kept_run = false
	var goal := ground.goal_centre(_side)
	var ball := Vector2(view.ball_pos.x, view.ball_pos.y)
	if _blocking:
		out["target"] = _stands_at
		return
	if not _hit:
		if _away == Vector2.ZERO and view.ball_mode == BrainBall.Mode.UP and _up_in(view) <= 0.5 * _think_s:
			_away = _called().get("way", Vector2.ZERO)
			if _away == Vector2.ZERO:
				_away = _way_for_it(view, ground)
		if _away != Vector2.ZERO:
			_run_out(here, out)
		return
	if _holding(view) == _side or int(view.roster[_gets_there_first(view, 0)]["side"]) == _side:
		# One run: he changes it only when somebody shuts it, or it would take him off the ground, too far from the
		# ball to be handballed it (_in_a_handball) or on top of a team-mate (_is_taken). Coming back for it he looks
		# for a new one each time.
		# With every way off the ground he pulls up (think's own target), and looks again next time;
		# already over the line, he runs straight back on, at the middle of the ground.
		if not ground.on_ground(here):
			_away = Vector2.ZERO
			out["target"] = Vector2.ZERO
			return
		_kept_run = _away != Vector2.ZERO and not _comes_back and _room_on(view, ground, here, _away) > 0.0 \
				and _in_a_handball(view, here, _away) and not _is_taken(view, here, _away, true)
		if not _kept_run:
			var open := _way_out(view, ground, here, goal)
			_comes_back = open.get("back", false)
			_away = open["way"] if float(open["room"]) > -INF else Vector2.ZERO
		if _away != Vector2.ZERO:
			_run_out(here, out)
		return
	_away = Vector2.ZERO
	var from := _comes_down(view) if view.ball_mode != BrainBall.Mode.LOOSE else ball
	var off := _far_hand if not _mids.has(_me) else 0.5 * (float(_release[0]) + float(_release[1]))
	var back := Vector2(-float(_side), 0.0) if _mids.has(_me) else (here - from).normalized()
	out["target"] = _clear_place(view, ground, here, from, back, off)


## Round a man in his way and not through him, into `out`: he looks as far ahead as he gets in two thinks and the
## time it takes him to step a body's width aside (bend_push_mps2), and when he and somebody ahead of him, each going
## on as he is, would come closer than two men can pass, he goes past that man's near shoulder: of the two ways that
## clear him by no more than their two bodies, the one that turns him least, square across at the most, for a way that
## takes him further from where he is going is no way there. With that man crossing too fast for him to get past on
## either side he keeps going, and if they meet they meet (BrainBodies). He looks again next time he thinks (a
## stand-in, gap S-avoidance: no source says how wide a man goes). The man he is going at (_after) is not in his way,
## nor is anybody beyond the place he runs for. A man going for a loose ball has his eyes `on_ball`: he meets whoever
## gets in his way, which is how a block holds him up, and goes round him only from there, once he is a step from
## touching him.
func _go_round(view: BrainView, here: Vector2, out: Dictionary, on_ball: bool) -> void:
	var to: Vector2 = (out["target"] as Vector2) - here
	var goes: Vector2 = out.get("going", Vector2.ZERO)
	var soon := 2.0 * _think_s + sqrt(4.0 * _half / _bend)
	# Where his run has him by then: at his place and on with it, or on the way that gets him there soonest.
	var run := to + goes * soon
	if run.length() > _top * soon:
		var line := to.normalized()
		var across := (goes - line * goes.dot(line)).limit_length(_top)
		run = (across + line * sqrt(maxf(_top * _top - across.length_squared(), 0.0))) * soon
	var on := run.normalized()
	var s := maxf(view.vel_of(_me).dot(on), 0.0)
	var way := Vector2.ZERO
	for i in view.roster.size():
		var off := view.pos_of(i) - here
		var his := view.vel_of(i)
		if i == _me or i == _after or off.dot(on) <= 0.0 \
				or off.length() > 2.0 * _half + (_top * _step_s if on_ball else (_top + his.length()) * soon):
			continue
		# How they come together, he at the pace he has on the way there.
		var pace := s
		var t := 0.0
		for n in 2:
			var far := (off + his * t).dot(on)
			if far <= 0.0:
				break
			t = BrainMovement.secs_on(s, far, _top, float(_taus[_me]))
			pace = far / t
		var closes := on * pace - his
		t = off.dot(closes) / maxf(closes.length_squared(), 1e-9)
		if t <= 0.0 or t >= soon or pace * t > run.length() or absf(closes.cross(off)) >= 2.0 * _half * closes.length():
			continue
		soon = t
		way = Vector2.ZERO
		var wide := asin(minf(2.0 * _half / off.length(), 1.0))
		var least := 0.5 * PI + 1e-3   # square across, and what 32-bit places can be out by
		for turn in [wide, -wide]:
			var past := off.normalized().rotated(turn)
			var along := his.dot(past)
			var left := along * along + pace * pace - his.length_squared()
			if left < 0.0:
				continue
			var by := his + past * (sqrt(left) - along)
			if absf(on.angle_to(by)) < least:
				least = absf(on.angle_to(by))
				way = by.normalized()
	if way != Vector2.ZERO:
		out["target"] = here + way * to.length()
		out["going"] = way * goes.length()
		out.erase("changing")


## The place on the ground `off` m from `from`, anywhere from `way` out to square either side of
## it, that is in the clear and nearest him; with none, the one with most room.
func _clear_place(view: BrainView, ground: BrainGround, here: Vector2, from: Vector2, way: Vector2, off: float) -> Vector2:
	var best := here
	var best_worth := -INF
	for k in range(-6, 7):
		var at := from + way.rotated(deg_to_rad(15.0 * k)) * off
		if not ground.on_ground(at):
			continue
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
		known[side] = _first_of(view, range(view.roster.size()).filter(func(i): return (side == 0 or int(view.roster[i]["side"]) == side) \
				and (_had or not _rucks.has(i))))
	return known[side]


## The first of `men` to the loose ball, -1 with nobody to pick from. It is there to be taken when and where the
## soonest of them can get a hand to it. When others can be at that same place by then too, the ball making
## them wait for it, it is the one who is there soonest: not the tallest, nor whoever comes first on the list.
func _first_of(view: BrainView, men: Array) -> int:
	var best := -1
	var got := {"t": INF}
	for i in men:
		var his := _gets_to(view, i, float(got["t"]))
		if best < 0 or float(his["t"]) < float(got["t"]):
			best = i
			got = his
	var by := float(got["t"])
	if is_inf(by):
		return best
	var soonest := INF
	for i in men:
		var off: Vector2 = (got["at"] as Vector2) - view.pos_of(i)
		if off.length() - _reach > float(_tops[i]) * by or _held_off(view, i) > by:
			continue
		var run := _secs_turn(i, view.vel_of(i), off, _reach, float(got["pace"]))
		if run <= by and run < soonest:
			best = i
			soonest = run
	return best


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
	_go_with(view, him, out)


## He runs with man `him`, into `out`: how that man is going, and how his run has changed since he
## last looked at him, a think ago (nothing to go on the first time he looks).
func _go_with(view: BrainView, him: int, out: Dictionary) -> void:
	var his := view.vel_of(him)
	var since := view.t - _with_t
	out["going"] = his
	if him == _with and since > 0.0 and since < 1.5 * _think_s:
		out["changing"] = (his - _with_vel) / since
	_with = him
	_with_vel = his
	_with_t = view.t


## Whom he taps it to (DIR-2026-12-13-TAPWHO), -1 for his usual place, the level mid over his hitting shoulder.
## His tap is down before anybody can answer the hit (BrainTap), so where the men are going already says who gets
## it. He calls one of his mids not set to tag, and the way that man runs for it, so that he takes it on the run
## (DIR-2026-12-13-ONTHERUN): the call worth most of those that find their man (_finds), the ball meant for him where he
## gets it, or got under pressure with one of theirs on him there; his playmaker's worth pulled up
## (Playmaker/gets the tap, "The ruck looks for his playmaker first"). He makes it with everybody standing for the
## throw, so that his mids know it as the ball goes up (_shared "tap", side -> {n: which throw, man, way, off, missed}), and
## looks again each time he thinks until he hits it: he keeps to it while it still finds his man, and goes to
## another when it does not, though a man already going in has that new job to answer first (`off`: when he will have).
## He can miss all that, as a man with the ball misses the open man, by his Vision (a Tap Ruck's higher at the
## hitout, AC-1) and the Pressure of the ruck against him, one look a throw: then he taps it to his playmaker
## regardless ("a ruck with poor Vision hits it to the playmaker anyway"), or with none to his usual place.
func _taps_to(view: BrainView, ground: BrainGround, dice) -> int:
	var hit := _hit_in(view)
	var at_hit := PackedVector2Array()
	var by_then := PackedVector2Array()
	for i in view.roster.size():
		at_hit.append(_going_in(view, i, hit))
		by_then.append(_going_in(view, i, hit + _react))
	var call := _called()
	if not call.is_empty() and (call["missed"] or (int(call["man"]) >= 0 \
			and _finds(view, int(call["man"]), call["way"], hit, at_hit, by_then))):
		return int(call["man"])
	var made := {"n": _this_throw(), "man": -1, "way": Vector2.ZERO, "off": -1.0, "missed": false}
	if call.is_empty():
		var look: float = dice.randf() if dice != null else 1.0
		var sees := _vision_now(view) + _dna.boost(_id, "vision", ["Tap Ruck/hitout"])
		made["missed"] = _opposite >= 0 and look < miss_chance(sees, _pressure_of(view, _opposite))
	var most := -INF
	for m in _winners:
		var plays := _dna.holds(str(view.roster[m]["id"]), "Playmaker")
		if made["missed"]:
			if plays and int(made["man"]) < 0:
				made["man"] = m
			continue
		var run := _run_for_it(view, ground, m, hit, at_hit, by_then)
		if run.is_empty():
			continue
		var w := _tilted(_ours("directed" if run["clear"] else "hard", run["at"]),
				_dna.pull(str(view.roster[m]["id"]), ["Playmaker/gets the tap"]))
		if w > most:
			most = w
			made["man"] = m
			made["way"] = run["way"]
			made["off"] = view.t + _waits(view, m) if _moves(view, m) else -1.0
	(_shared.get_or_add("tap", {}) as Dictionary)[_side] = made
	return int(made["man"])


## How man `m` runs for a tap to him: {way, at, clear}, the first way from straight at goal out to square
## across that is open (_room_on) and on which it finds him (_finds), or with none open the one with most room;
## where he gets it; and whether nobody of theirs is within clear_of_m of him there. {} when it would not
## find him on any.
func _run_for_it(view: BrainView, ground: BrainGround, m: int, hit: float, at_hit: PackedVector2Array,
		by_then: PackedVector2Array) -> Dictionary:
	var best := {}
	var most := -INF
	for way in _ways(view.pos_of(m), _attack):
		if not _finds(view, m, way, hit, at_hit, by_then):
			continue
		var room := _room_on(view, ground, view.pos_of(m), way, m)
		if room > most:
			most = room
			best = {"way": way}
		if room > 0.0:
			break
	if not best.is_empty():
		var at := _on_the_run(view, m, best["way"], hit + _react)
		best["at"] = at
		best["clear"] = range(view.roster.size()).all(func(i): return int(view.roster[i]["side"]) == _side \
				or (by_then[i].distance_to(at) > _clear and not _tight_on(view, i, m)))
	return best


## The way he runs for a tap his ruck means for him without having looked: of those a tap no harder than a
## handball gets to him on (_tap_pace), the first open one, as _run_for_it picks, or the one with most room;
## with him too far off on every one of them, the one that takes the softest tap.
func _way_for_it(view: BrainView, ground: BrainGround) -> Vector2:
	var here := view.pos_of(_me)
	var hit := _hit_in(view)
	var best := Vector2.ZERO
	var most := -INF
	var softest := Vector2.ZERO
	var least := INF
	for way in _ways(here, _attack):
		var pace := _tap_pace(view, _me, way, hit)
		if pace < least:
			least = pace
			softest = way
		if pace > _most:
			continue
		var room := _room_on(view, ground, here, way)
		if room > most:
			most = room
			best = way
		if room > 0.0:
			break
	return best if best != Vector2.ZERO else softest


## Whether a tap to man `m`, running `way` for it, is in his hands before anybody else gets one to it: hit
## in `hit` s from where the throw is then, as high as a ruck's hand gets (_hit_high), and down where he will be
## a reaction (reaction_s) after, with everybody else going on as he is, `at_hit` where each of them is then and
## `by_then` as it comes down, but for one of theirs tight on that man, who goes with him (_tight_on). Never one
## that has to leave his hand harder than a handball (_tap_pace).
func _finds(view: BrainView, m: int, way: Vector2, hit: float, at_hit: PackedVector2Array, by_then: PackedVector2Array) -> bool:
	if _tap_pace(view, m, way, hit) > _most:
		return false
	var from := _hit_from(view, hit)
	var at := _on_the_run(view, m, way, hit + _react)
	var flies := (at - from) / _react
	var runs := (at - _on_the_run(view, m, way, hit + _react - LOOK_S)) / LOOK_S
	var his := _a_hand_on(from - (at - runs * _react), flies - runs, float(_highs[m]))
	for i in view.roster.size():
		if i == m or _rucks.has(i):
			continue
		var then := at_hit[i]
		var goes := by_then[i]
		if _tight_on(view, i, m):
			var off := view.pos_of(i) - view.pos_of(m)
			then = _on_the_run(view, m, way, hit) + off
			goes = at + off
		if _a_hand_on(from - then, flies - (goes - then) / _react, float(_highs[i])) <= his:
			return false
	return his < INF


## Whether man `i` of theirs is tight on man `m`: near enough to tackle him now and, both going on as they are, a
## reaction from now. Then he goes where that man goes ("With a man tight on him he goes to another mid instead").
func _tight_on(view: BrainView, i: int, m: int) -> bool:
	var off := view.pos_of(i) - view.pos_of(m)
	return int(view.roster[i]["side"]) != _side and off.length() <= _tackle_m \
			and (off + (view.vel_of(i) - view.vel_of(m)) * _react).length() <= _tackle_m


## How fast a tap hit in `hit` s has to leave the ruck's hand to come down a reaction later where man `m`,
## running `way` for it, will be by then, in m/s.
func _tap_pace(view: BrainView, m: int, way: Vector2, hit: float) -> float:
	var over := (_on_the_run(view, m, way, hit + _react) - _hit_from(view, hit)) / _react
	return Vector2(over.length(), 0.5 * _g * _react - _hit_high / _react).length()


## Where over the ground the throw is in `hit` s.
func _hit_from(view: BrainView, hit: float) -> Vector2:
	return Vector2(view.ball_pos.x, view.ball_pos.y) + Vector2(view.ball_vel.x, view.ball_vel.y) * hit


## How long after the hit a man who reaches `high` first has a hand to a tap that is `off` him then and closing at
## `closes` over the ground, and lands a reaction after it: it is within an arm's reach of him, and down to as
## high as he reaches. INF when it never is.
func _a_hand_on(off: Vector2, closes: Vector2, high: float) -> float:
	var up := 0.5 * _g * _react - _hit_high / _react
	var low := (up + sqrt(maxf(up * up + 2.0 * _g * (_hit_high - high), 0.0))) / _g
	var a := closes.length_squared()
	var b := off.dot(closes)
	var c := off.length_squared() - _reach * _reach
	if a == 0.0:
		return low if c <= 0.0 and low <= _react else INF
	var d := b * b - a * c
	if d < 0.0:
		return INF
	var t := maxf((-b - sqrt(d)) / a, low)
	return t if t <= minf((-b + sqrt(d)) / a, _react) else INF


## How long until the throw is as high as it goes, in s: nothing once it is coming down, and with the ball still in
## the umpire's hands as long as it goes up for as a rule, from when he lets it go.
func _up_in(view: BrainView) -> float:
	if view.ball_mode != BrainBall.Mode.UP:
		return sqrt(2.0 * maxf(_throw_top - _throw_from, 0.0) / _g)
	return maxf(view.ball_vel.z, 0.0) / _g


## How long until the throw has come down to where a ruck hits it, in s.
func _hit_in(view: BrainView) -> float:
	if view.ball_mode != BrainBall.Mode.UP:
		return _up_in(view) + sqrt(2.0 * maxf(_throw_top - _hit_high, 0.0) / _g)
	var up := view.ball_vel.z
	return maxf((up + sqrt(maxf(up * up + 2.0 * _g * (view.ball_pos.z - _hit_high), 0.0))) / _g, 0.0)


## Whether man `m` is on the move.
func _moves(view: BrainView, m: int) -> bool:
	return view.vel_of(m).length() > float(_tops[m]) * _step_s / float(_taus[m])


## How long before man `m` is off on his run for the tap, in s. Standing, he goes as the throw starts to come down.
## On the move he has the call to answer first, reaction_s after he hears it (half a think, as often as not), and
## called already he is off once he has.
func _waits(view: BrainView, m: int) -> float:
	if not _moves(view, m):
		return _up_in(view)
	var call := _called()
	if int(call.get("man", -1)) == m:
		return maxf(float(call["off"]) - view.t, 0.0)
	return maxf(_up_in(view), _react + 0.5 * _think_s)


## Where man `m` will be in `secs` s running `way` for the tap, going on as he is until he is off (_waits).
func _on_the_run(view: BrainView, m: int, way: Vector2, secs: float) -> Vector2:
	var waits := minf(_waits(view, m), secs)
	var his := view.vel_of(m)
	return _run_at(view.pos_of(m) + his * waits, his, way, _run_plan(view, way, m), secs - waits, float(_tops[m]), float(_taus[m]))


## Where man `i` will be in `secs` s with nothing new to him: a mid with the throw up, unless he is off another
## way, in to the circle's edge (_to_the_circle); anybody else on as he is going.
func _going_in(view: BrainView, i: int, secs: float) -> Vector2:
	var here := view.pos_of(i)
	var his := view.vel_of(i)
	var n := BrainRules.SLOT_KEYS.size()
	if MIDS.has(str(BrainRules.SLOT_KEYS[i % n])):
		var to := _to_the_circle(here) - here
		if his == Vector2.ZERO or (to != Vector2.ZERO and absf(his.angle_to(to)) < deg_to_rad(15.0)):
			return here + to.limit_length(_covers_of(i, his.length(), secs))
	return here + his * secs


## Which throw a call is for: this one until he hears it hit, then the next.
func _this_throw() -> int:
	return _throws if _thrown and not _hit else _throws + 1


## The call his side's ruck has made for this throw (_taps_to), {} before he has.
func _called() -> Dictionary:
	var call: Dictionary = (_shared.get("tap", {}) as Dictionary).get(_side, {})
	return call if int(call.get("n", 0)) == _this_throw() else {}


## The mid his side's ruck means to tap this throw to (-1 before he has said).
func _tapped_to() -> int:
	return int(_called().get("man", -1))


## How far the nearest opponent is from `at`, in m.
func _room(view: BrainView, at: Vector2) -> float:
	var best := INF
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side:
			best = minf(best, view.pos_of(i).distance_to(at))
	return best


## His way out from `here`: {way, room}. He looks every 15 degrees, from straight at `goal` out
## to square across, and takes the first that is open (_room_on). With every way shut he takes
## the one with most room, and `room` is nothing or less; -INF when they all leave the ground. A mid or a
## ruck runs "with his mids to create an option" (DIR-2026-12-17-DNA-SHEET-MIDS): a way that takes him too far
## from the ball to be handballed it is no way for him (_in_a_handball), and when they all do he runs back at the ball.
## Two men in the one place are one option (DIR-2026-12-13-MIDROLES, no "bees to the honey pot"): he goes on top of a
## team-mate (_is_taken) only when that way is open and no other is, and coming back he turns off him the least he can,
## to the side he is going already.
func _way_out(view: BrainView, ground: BrainGround, here: Vector2, goal: Vector2) -> Dictionary:
	var best := {"way": (goal - here).normalized(), "room": -INF}
	var beside := best
	for k in 7:
		for turn in ([0.0] if k == 0 else [1.0, -1.0]):
			var way: Vector2 = (goal - here).normalized().rotated(deg_to_rad(15.0 * k * turn))
			if not _in_a_handball(view, here, way):
				continue
			var room := _room_on(view, ground, here, way)
			if room == -INF:
				continue
			if not _is_taken(view, here, way):
				if room > float(best["room"]):
					best = {"way": way, "room": room}
			elif room > float(beside["room"]) and float(beside["room"]) <= 0.0:
				beside = {"way": way, "room": room}
		if float(best["room"]) > 0.0:
			return best
	if float(beside["room"]) > 0.0 or float(best["room"]) > -INF:
		return beside if float(beside["room"]) > 0.0 else best
	var at_it := (_ball_then(view, 2.0 * _react) - here).normalized()
	var his_side := 1.0 if at_it.cross(view.vel_of(_me)) >= 0.0 else -1.0
	for k in 7:
		for turn in ([0.0] if k == 0 else [his_side, -his_side]):
			var back := at_it.rotated(deg_to_rad(15.0 * k * turn))
			if back != Vector2.ZERO and not _is_taken(view, here, back, true):
				return {"way": back, "room": _room_on(view, ground, here, back), "back": true}
	return beside if at_it == Vector2.ZERO else {"way": at_it, "room": _room_on(view, ground, here, at_it), "back": true}


## Whether running `way` from `here` for as long as it takes to react twice (as _room_on looks) has him on top of a
## team-mate, that man flat out the way he is going: so near him that the man's own opponent, an arm's reach off him, is
## too close for him to be in the clear (clear_of_m). A run he is `on`, or a run back at the ball, he gives up only to a
## man nearer the ball: of two going back at it together, one goes straight.
func _is_taken(view: BrainView, here: Vector2, way: Vector2, on := false) -> bool:
	var t := 2.0 * _react
	var at := _run_at(here, view.vel_of(_me), way, _run_plan(view, way), t)
	var ball := Vector2(view.ball_pos.x, view.ball_pos.y)
	for i in view.roster.size():
		var from := view.pos_of(i)
		if i == _me or int(view.roster[i]["side"]) != _side or (on and from.distance_to(ball) >= here.distance_to(ball)):
			continue
		var his := view.vel_of(i)
		var then := from
		if his != Vector2.ZERO:
			then = _run_at(from, his, his.normalized(), _run_plan(view, his.normalized(), i), t, float(_tops[i]), float(_taus[i]))
		if then.distance_to(at) < _reach + _clear:
			return true
	return false


## Whether he would be near enough to the ball to be handballed it (handball_most_at_m), had he run `way` from
## `here` for as long as it takes to react twice (as _room_on looks), with the ball going on as it is.
func _in_a_handball(view: BrainView, here: Vector2, way: Vector2) -> bool:
	var t := 2.0 * _react
	return _run_at(here, view.vel_of(_me), way, _run_plan(view, way), t).distance_to(_ball_then(view, t)) <= _far_hand


## Where the ball is `t` s from now as it goes now: with the man who has it, where it comes down, or where it lies.
func _ball_then(view: BrainView, t: float) -> Vector2:
	if view.ball_mode == BrainBall.Mode.HELD and view.ball_holder >= 0:
		return view.pos_of(view.ball_holder) + view.vel_of(view.ball_holder) * t
	return _comes_down(view) if view.ball_mode == BrainBall.Mode.FLIGHT else Vector2(view.ball_pos.x, view.ball_pos.y)


## How far the nearest opponent would still be from getting an arm to him, or to man `k` of his side, if he
## ran `way` from `here` for as long as it takes to react twice, each man at his own speed: nothing or less
## and somebody can shut it. A way that takes him off the ground in that time, or before he is
## through his turn (a swing at pace carries him wide), is no way at all: -INF.
func _room_on(view: BrainView, ground: BrainGround, here: Vector2, way: Vector2, k := _me) -> float:
	var plan := _run_plan(view, way, k)
	var now := view.vel_of(k)
	var room := INF
	for q in range(1, maxi(4, ceili(plan[2] / (0.5 * _react))) + 1):
		var t := 0.5 * _react * q
		var at := _run_at(here, now, way, plan, t, float(_tops[k]), float(_taus[k]))
		if not ground.on_ground(at):
			return -INF
		if q > 4:
			continue
		for i in view.roster.size():
			if int(view.roster[i]["side"]) == _side:
				continue
			var his := view.vel_of(i)
			var s := his.length()
			room = minf(room, BrainMovement.short_of(s, his / s if s > 0.0 else Vector2.RIGHT, at - view.pos_of(i),
					_reach, t, float(_tops[i]), float(_taus[i]), _bend, _brake))
	return room


## How far man `i` runs in `t` s from `speed` on his own sprint curve.
func _covers_of(i: int, speed: float, t: float) -> float:
	var left := 1.0 - minf(speed / float(_tops[i]), 1.0)
	return float(_tops[i]) * t - float(_tops[i]) * float(_taus[i]) * left * (1.0 - exp(-t / float(_taus[i])))

