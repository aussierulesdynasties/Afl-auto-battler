class_name BrainWorld
extends RefCounted
## One brain match's world (footballing-brain N3 step B, TODO row 232): the 36
## men, the one ball and the clock on one ground, run in steps of 1/40 s
## (body.json move_step_s, DIR-2026-12-11-STEP). One per match, no statics.
##
## Built from the legal centre setup (BrainCentreSetup.place, then its own check
## problems_of) or not at all: a world that cannot be played whole holds no men
## and says why (data that did not read clean, a setup refused or faulted, a man
## left out, a man with no Speed, Contested ball, Pressure, Strength, Handballing, Vision,
## Kicking, Contested marking or One-on-one rating or no known hand, a ball that cannot move, the wrong minds). Never half-built.
##
## The men are numbered home 0-17 then away 18-35, each side in the team
## screen's slot order (BrainRules.SLOT_KEYS); home is side 1 and kicks to +x.
## Each man is {side, slot, player, id, name, number, club, hand, move}, move
## his BrainMovement.
##
## A world made with ball_up starts with a centre ball-up (step C1,
## BrainRuckContest): the umpire's throw drawn from the world's dice once the
## setup has drawn, before any mind; the clock starts as the first ruck starts
## his run, which each times himself (BrainRuckContest) and which from the back
## of the circle comes before the ball leaves the umpire's hand; everyone else
## stands where the setup put him until it does. From then on the contest
## moves the two rucks, not their own BrainMovement, until the hit is settled
## and both are back on the ground: "throwup" happens as the ball leaves the
## hand, then "hitout" by the winner, or "no_hitout" (for the minds only)
## when neither ruck wins it.
##
## The hit (step C2). The umpire holds the ball point up (body.json
## throw_hold). The winner taps it onto the run of the mid his mind has named ("tap"): where that mid
## will be as it comes down, going on as he is when the hit is known (at most a step after the
## touch), and down before anybody can answer the hit (reaction_s) when he can. With none named he
## taps it to his level mid (the mid level with him on his own hand's side, BrainCentreSetup), where
## that man stands. BrainTap works out his palm and push
## from the ball where it was at his touch, its velocity then and his own body's
## then (BrainRuckContest.body_at_touch), and the ball leaves from there at the
## velocity and turning the hit gives it, then flies on to now. Where it comes
## down, and who gets there first, is the physics': no line says how far a tap
## goes. With no winner the throw flies on as thrown, and anyone may take it.
## Until then nobody but the two rucks touches the throw.
##
## Who takes the ball: each step, once it has moved, every man whose hands
## reach it (BrainBall.can_take; nobody while the contest is still to say who
## hit it, and the rucks not while the contest holds them). It is looked at
## once a step, so a ball passing a man faster than an arm a step (40 m/s at
## 1/40 s) can go by between looks; a tap never does, a kick will need the
## step's path.
## His hands reach from the grass to ruck_standing_reach_ratio times his
## height: the ruck's ratio (TOPEND15) stands in for every man until a line
## gives other men's (gap G7-standing-reach). When more than one can in the
## same step (a fortieth of a second), each man's chance is his Contested ball
## rating's share of theirs, from the world's dice (body.json shared_ball,
## DIR-2026-12-13-PACK): where each stands, his side and who is listed first count
## for nothing. His words are about two or three men; four or more share it the same
## way as a stand-in. Each such take is counted in pack_gathers. A man there by himself
## takes it, no dice. It never spills: spills come with the tackle. He holds it
## ("gather", by him) where it was, and has it at his hip, an arm below his shoulder
## standing, by the time a tackler can have a go at him (a stand-in, gap S-carry-height).
## He takes it no sooner than his mind means to (`grabs_at`: "players will time their grab when the ball has kicked up into
## an easier grabbing position", DIR-2026-12-25-LOOSE).
##
## Or he knocks it on ("tap ons"; `knock`, body.json knock_on, DIR-2026-12-25-KNOCKON): a man whose hand gets to it, however
## fast it goes by (BrainBall.can_touch), sends it on to where the team-mate he names will be, or to the place he wants it
## for himself, with the least push that gets it there (knock_vel). His palm is behind it (BrainTap.knock): where it
## can not send it there he takes it if he can. His hand meets it off its middle, by his Handballing, and his arm's speed
## varies, as at a tap; from there it is the ball's. "knock_on", by him, for the minds only. As with a handball, nobody but
## the man it is meant for is ready for it until he has had his 0.7 s; he himself can not have it again until it is out of
## his reach, or down, or has stopped.
##
## What the man with it does (on_ball.json choices, DIR-2026-12-13-HOLDER) is his own
## mind's to say, and the world does it once he has had his 0.7 s to react to gathering it
## and while nobody has caught him: he runs, handballs to the team-mate he names, as fast as
## a caught man's handball, or kicks. The 0.7 s nobody but the man it is meant for is
## ready for a handball, and the hand an opponent can get in on it, are the same as out of
## a tackle (the builder's reading: his words were about the tackle). Now and then a
## handball goes straight to the nearest opponent within 3 m, who has it (body.json
## handball_astray, DIR-2026-12-13-ASTRAY); the luck of it is drawn as it leaves his hands.
## A kick ends play in this world (`over`) unless it plays on past one (`past_kick`, _mark: who marks it, or the spoil):
## where he aims it is his mind's to say, and
## it strays to one side or the other by his Kicking and the Pressure of the nearest opponent
## within 3 m (body.json kick_strays, DIR-2026-12-13-STRAY). Both are kept (`kicked`). It
## leaves his boot with his run and what the boot adds, and the air holds it back (body.json
## kick_flies). How long it takes off the boot waits (gap S-first-kick). When a tackler is due his
## go in the same step as he is due to kick or handball it, he gets it away first by his Contested
## ball's share of his Contested ball and the nearest such tackler's Pressure (body.json
## tackle_or_away, DIR-2026-12-13-FIRST); else they have their go at him first. A man who means to
## run always has to beat the tackle.
##
## Running with it he has to bounce it ("people have to bounce every so often, check the
## rules, bouncing slows their run and invites pressure", DIR-2026-12-22-REAL-RULES; Law
## 18.13(c), body.json bounce_every_m): it has to touch the grass at least once every 15 m he
## runs, however he runs them, counted from where he got it or it last touched the grass
## (_ran). His mind says when (`bounce`), and as that step ends, if nobody has caught him, he
## lets it go (BrainBall.let_go, body.json run_bounce) to come back up to his hands where he
## will be by then, running on as he is (BrainMovement.ahead) at no more than bounce_top_share
## of his top speed. It is his the whole time (Laws, Part B: "in the act of bouncing the
## football"), so everyone plays him as the man with it, but until it is back in his hands he
## can neither kick nor handball it. Told as it touches the grass ("run_bounce", by him, for the
## minds only). Back up within his reach, no faster than he can take it clean, he has it again;
## shoved off his line, or turned from it, he has lost it ("spill"), and it is anybody's as out of a
## tackle. One who runs further than that without bouncing it gives away a free kick, to the
## nearest of theirs (a stand-in, gap S-run-too-far).
##
## The tackle (body.json tackle_goes, DIR-2026-12-13-TACKLE): once the other side
## has had its 0.7 s to react to the gather (reaction_s), every one of them within
## a metre of the man with the ball (tackle_reach, middle to middle) has one go at
## him, the nearest first (a stand-in, gap S-tackle-order), and a man who gets
## there later has his as he arrives.
## His chance is his Pressure's share of his Pressure and the holder's Strength,
## from the world's dice; each further man on the same holder counts
## tackle_next_man_share of what the man before him did. The first go that works
## catches him ("tackle", by the tackler): neither of them goes anywhere of his own, whatever
## their minds want, until the ball leaves his hands. They go on together at the pace they had
## between them as it landed, each man's counted by his share of their two Strengths, for the stronger
## gives less when two bodies meet (BrainBodies, DIR-2026-12-21-STRENGTH), and pull up as quickly as a man does
## (BrainMovement.pull_up, DIR-2026-12-22-TURN): run down from behind, two or three metres; met
## head on, hardly at all. Men running into them still shove them. One that does
## not is a "broken_tackle" (for the minds only) and that man has no second go at him. Of the free
## kicks for a tackle only holding the ball is played (below).
##
## What a caught man does with it (body.json caught_goes, DIR-2026-12-13-CAUGHT),
## 0.7 s after he is caught (a stand-in, gap S-caught-when). First the handball: his
## chance is his Handballing's share of his Handballing and the tackler's Pressure,
## and it goes to the nearest team-mate ("handball", by him): BrainBall flies it to
## where that man will be if he keeps his line, as fast as a man's hand moves when he
## aims, or faster when he is too far for that, up to flat out. With nobody near enough
## for that he has no handball. If he has not got it away he hangs on: his Contested
## ball's share of his Contested ball and the tackler's Pressure. Held, it is a ball-up
## ("ball_up", by him, for films and tests): play is over in this world (`over`), which steps no more.
## But one who had had his chance to get rid of it before he was caught, and does not get it away
## now, held or knocked loose, is holding the ball (Law 18.6.2, body.json holding_the_ball): a free
## kick to the tackler (Law 18.1.1(d)), and play is over in this world. He had his chance if he ran
## on with it once he had had his 0.7 s, or broke an earlier tackle. Caught with it out of his hands
## in a running bounce, he cannot get it away at all: the free kick is paid at once. It is taken
## where he or the ball is, whichever is worse for his side (Law 18.1.2). "free" names the man it is
## paid to, and `freed` says who gave it away and why.
## With no chance yet and no hold on it, it spills ("spill", by him, for the minds only): it squirts
## out of his hands away from the tackler, any way but back through him (body.json spill_pace_mps),
## on top of the pace the two of them still have together, and
## the fall and the bounces are the ball's own. However it came out, nobody can put his
## hands on it until he has had his 0.7 s to react, but the man a handball is meant
## for, who is waiting for it (DIR-2026-12-13-LOOSE). An opponent who can reach that
## handball as it gets to him may get a hand in: his Contested ball counts
## handball_reach_in_share of itself beside the waiting man's. The tackler, his arms
## full, and the waiting man's own side leave it alone.
##
## Bodies are solid (BrainBodies, DIR-2026-12-13-SOLID): two men stop at shoulder
## width, each giving way equally, and a man running past slides around. While
## the contest moves the two rucks (they meet chest to chest by its own rule) a
## man who runs into one gives all the way, as nothing yet says how a mid knocks a
## ruck in the air. A man goes round one he can see in his way, unless his eyes are on a
## loose ball (BrainPlayer._go_round).
##
## With the ball, a mind may give back {ball, to, at, bounce} as well: what he does with it, "run",
## "handball" (to man `to`, one of his own) or "kick" (at the place `at`, to man `to`, one of
## his own, or -1 for nobody), and running, whether he bounces it now. It stands until he thinks
## again. With the ball loose, what his hands do when it gets to him: {knock: {to, at}}, or {grabs_at}, the time he means to
## take it. They stand until he thinks again or the ball is off somewhere new.
##
## His job: a mind may give back {job, why} with his target. The world keeps
## it, hands the log each change, and lets him answer a change as news; it never
## decides anything by it.
##
## Each step, in this order:
## 1. thinks: every man due thinks, in man order, each from his own BrainView of
##    the world as it stood at the start of the step. He thinks every quarter
##    second (body.json think_s, M-FM), 10 whole steps, each man at the same
##    moment as the man in his position on the other side, so neither side hears
##    of anything first: the man in slot k of each side first at the first step
##    at or after k x 0.25 / 18 s. His view's news is what has happened (happen) since his
##    last think. His mind gives back {target}, and react_at when the new target
##    answers one of those happenings: its time. Then he reacts, carrying his
##    line until 0.7 s after that happening (BrainMovement.react,
##    DIR-2026-12-11-REACT); else he just heads for it (set_target), which never
##    starts or stretches a carry, so a man re-reckoning a moving target never
##    stops because something happened elsewhere. A target that itself moves (the
##    place beside a man he is minding) comes with its velocity, `going`, and how
##    that is changing, `changing` in m/s2; one that stands still, with how `near` it
##    will do and the most he may be going there, his `pace` (0 and 0: he stops on it).
## 2. every man moves one step: the rucks in a ball-up by its contest, which
##    also settles the two of them meeting chest to chest, and nobody else
##    before the throw; then any two men inside one another are parted;
## 3. the ball: a held ball goes with its holder, up or down to his hip, any
##    other ball, and one out of his hands in a running bounce, moves by itself (BrainBall.step);
## 4. the clock moves on a step; the throw leaves the hand, and the hit is told
##    (and the tap made), at the step they fall on; "landing" (for the minds
##    only) when the ball met the grass in the step ("run_bounce" in a running bounce, which is
##    then back in his hands once it has risen); a man who has run too far is penalised; then
##    a man whose hands reach the free ball takes it; then the tacklers have their goes at the
##    man with it, or the man caught with it does what he can, or the man nobody has caught
##    does what he has made up his mind to, a bounce among it; every 0.1 s the log, if there is one, is handed a frame of the
##    world as it now stands.
##
## One set of dice per world: the setup draws first, then the throw and how each
## ruck jumps and times his hand at it (a ball-up only, BrainRuckContest), then
## the minds in man order, the tap's three draws (where the winner meets the ball, two, and his arm speed), the same three
## for each knock on, one
## draw each time two or more men share a ball, and one for each go at a tackle and
## each try at a handball and at hanging on, how hard the handball is hit, and which way
## and how hard a spill squirts out, as they come. The ball's bounces draw nothing. The
## world hands its log things and never reads it back, so a run with a log, with none, or with one that keeps
## nothing plays the same to the bit.
##
## A mind is any object with think(i, view, ground, dice) -> {target: Vector2,
## going: Vector2, changing: Vector2, near: float, pace: float, react_at: float, job: String,
## why: String, ball: String, to: int, bounce: bool, tap: int, knock: Dictionary, grabs_at: float} (all but the target
## optional). `tap` is a ruck's
## alone, before the hit: the one of his mids he means to tap it to, or -1. A mind that gives back
## no finite target, going or changing, no sense in near or pace, a react_at that is not the time
## of something new to him, something to do with the ball in his hands that cannot be done, or a knock on to
## nobody of his or nowhere, stops the world, with the problem named.

const MEN := 36
const A_SIDE := 18
## The two rucks: the RUCK slot of each side (BrainRules.SLOT_KEYS).
const HOME_RUCK := 11
const AWAY_RUCK := A_SIDE + 11
## How many times a ruck re-reckons where the man he taps it to will be: a setting of the
## arithmetic, not football.
const LEAD_PASSES := 4
## What a man can do with the ball in his hands.
const PLAYS := ["run", "handball", "kick"]

var data: BrainData
var ground: BrainGround
## 36 men in the order above; [] when the world was not built.
var men: Array = []
var ball: BrainBall
## Steps run, the step's length in seconds, and steps between one man's thinks
## and between logged frames.
var steps := 0
var step_s := NAN
var think_every := 0
var log_every := 0
var dice_seed := 0
var label := ""
## Why the world was not built or has stopped, [] while it runs.
var problems: Array = []
## Everything that has happened: read-only {t, kind, i}, oldest first.
var happenings: Array = []
## The ball-up's two rucks while it holds them, else null.
var ruck_contest: BrainRuckContest = null
## What keeps two men out of the same place.
var bodies: BrainBodies
## The step at which the ball-up's throw leaves the hand, -1 with none.
var throw_step := -1
## Takes where more than one man could have taken the ball and their Contested
## ball ratings shared it out.
var pack_gathers := 0
## The man who has caught the man with the ball, -1 while nobody has; and who has
## had a go at him, in order.
var caught_by := -1
var gone_at: Array = []
## Why play is over in this world, "" while it goes on: "ball-up" once a caught man
## is held with it, "kick" once the man with it kicks it, "free" once a free kick is paid; with past_kick, no longer at a
## kick but "mark" once one is marked, and "out" once the ball is over the line (throw-ins, kick-ins and scores are row 233's).
var over := ""
## The kick once made: {by, from, to (the man it is for, -1 for nobody), at (the place he
## aims at), off (how far to the left of it it goes, in radians), goes (where that takes it)}.
var kicked := {}
## Whether play goes on past a kick. Without it a kick ends it here, as the centre ball-up is measured (row 232); with it
## the kick comes down to whoever is under it (_mark), and play goes on until one is marked or the ball goes out.
var past_kick := false
## The kicks two sides have been under together, oldest first: {t, kick (who kicked it), men (those in the contest, the
## man in front first), chance (his of holding it), held (who marked it, -1 for nobody), by (who spoiled it, -1)}.
var contests: Array = []
## The mark once taken: {by, from (who kicked it), to (the man it was for), at (where), contested}.
var marked := {}
## The free kick once paid: {to, by (who gave it away), why ("holding the ball" or "running too
## far"), at (where it is taken)}.
var freed := {}
## The 0.7 s reaction in steps.
var react_steps := 0
## The ball-up's tap once made, for tests and films: {t (s after the release),
## from, aim, aimed, n, planned, arm, body, in, vel, spin}; {} before it.
var last_tap: Dictionary = {}

var _dice: RandomNumberGenerator
var _minds: Array = []
## Each man's BrainMovement, in the men's order.
var _moves: Array = []
## Handed begin, frame, event and job only; never read.
var _log = null
var _roster: Array = []
## Whom each side's ruck means to tap it to (home, away), -1 until his mind names a man.
var _tap_to := PackedInt32Array([-1, -1])
## Each man's first think step, and how many happenings he had seen at his last.
var _first := PackedInt32Array()
var _heard := PackedInt32Array()
var _hit_told := false
## Each man's highest reach, standing, in m.
var _reach_top := PackedFloat64Array()
## How high each man carries the ball, in m, and how high the holder took it.
var _hip := PackedFloat64Array()
var _took_at := 0.0
## Each man's Contested ball, Pressure, Strength and Handballing ratings.
var _contested := PackedFloat64Array()
var _pressure := PackedFloat64Array()
var _strength := PackedFloat64Array()
var _handballing := PackedFloat64Array()
var _kicking := PackedFloat64Array()
## The man the tacklers are going at (-1 for none), and the step he had the ball by.
var _holder := -1
var _held_from := 0
## How near a tackler must be, in m, and how much each further man counts beside
## the one before him.
var _tackle_m := NAN
var _next_man := NAN
## The step by which the man with the ball had had his chance to get rid of it (see the class notes), -1 before.
var _had_chance_at := -1
## How far he has run since he got it or it last touched the grass, in m; whether his mind wants
## it bounced now; the man who has it out of his hands in a bounce, -1 for none; and when it will be
## back in them.
var _ran := 0.0
var _plan_bounce := false
var _bouncer := -1
var _back_t := -1.0
## How far a man may run without bouncing it, in m; the most of his top speed he runs at while it is
## out of his hands; and how far off flat he strikes it, in degrees.
var _bounce_every := NAN
var _bounce_top := NAN
var _bounce_tilt := NAN
## The step he was caught by, and the pace the two of them have together.
var _caught_from := 0
var _caught_pace := Vector2.ZERO
## What the man with the ball has made up his mind to do with it ("" for nothing yet), whose
## mind that was, the man he means it for, and the place he kicks it at.
var _plan := ""
var _plan_by := -1
var _plan_to := -1
var _plan_at := Vector2.INF
## The step the ball last left a man's hands by, -1 once somebody has it, and
## the man it was meant for (-1 for nobody).
var _out_from := -1
var _meant_for := -1
## What each man means to do with his hands when the ball gets to him, as his mind last gave it: {to, at} to knock it on
## ({} to take it), and the time he means to take it at, no sooner; the man who has just knocked it on, -1 for none, until it
## is out of his reach, or down, or has stopped, and how often the ball had landed when he did; and how far off its middle a
## man hits it (body.json knock_on_off_cm).
var _knocks: Array = []
var _grabs_at := PackedFloat64Array()
var _off_hand := -1
var _off_landings := 0
var _knock_off := NAN
var _knock_per_point := NAN
var _hand: BrainTap = null
## The man who had caught him, whose arms are round him; how much an opponent reaching
## in on a handball counts beside the man it is meant for; and how fast a spill squirts
## out, [low, high] in m/s.
var _let_go_by := -1
var _reach_in := NAN
var _spill_pace: Array = []
## How fast a handball leaves the hand, in m/s, and how far off the man is for each, in m:
## [low, high] up to `_aimed_to`, `_handball_firm` at `_firm_at`, and flat out at `_most_at`.
var _handball_aimed: Array = []
var _aimed_to := NAN
var _handball_firm := NAN
var _firm_at := NAN
var _handball_most := NAN
var _most_at := NAN
var _g := NAN
## A handball straight to the tackler (body.json handball_astray): whether the one in the
## air is; how near he must be, in m; how many of a man's handballs come off at one rating
## and how many more a point above it; how many of the rest are his own doing; and a usual
## presser.
var _astray := false
var _near_m := NAN
var _hb_good := NAN
var _hb_rating := NAN
var _hb_per_point := NAN
var _hb_fault := NAN
var _usual_pressure := NAN
## How far a kick strays (body.json kick_strays): in degrees for a man of `_stray_rating`,
## how much narrower for each point above it, and how many times as far with a usual presser.
var _stray := NAN
## A mark (body.json mark_goes): how near the ball a man has to be to be in the contest, how much an opponent's One-on-one
## counts beside the man's own Contested marking, how far a kick has to go to be marked, in m, and how hard it comes off
## the hands when nobody holds it, as one spread in m/s.
var _contest_m := NAN
var _stop_counts := NAN
var _mark_m := NAN
var _spoil_pace := NAN
## Each man's Contested marking and One-on-one ratings.
var _in_the_air := PackedFloat64Array()
var _one_on_one := PackedFloat64Array()
var _stray_rating := NAN
var _stray_per_point := NAN
var _stray_pressed := NAN
## How a kick flies (body.json kick_flies): what the boot adds (BrainBall.kick_boot), and how
## hard the air holds the ball back (BrainBall.kick_air).
var _boot: Array = []
var _kick_air := NAN
## Each man's job as his mind last gave it ("" for none).
var _jobs := PackedStringArray()
## The ball-up's tap (a ball-up only).
var _tapper: BrainTap = null
## The match's DNA table (BrainDNA), each man's player id, the man set to tag each man and the
## man each man is set to tag (-1 for none), the acts of the man with the ball's plan, and
## whether each man is putting his body in the way for a team-mate (his mind's "block").
var _table: BrainDNA = null
var _ids := PackedStringArray()
var _tagged_by := PackedInt32Array()
var _tags := PackedInt32Array()
var _plan_acts: Array = []
var _blocks := PackedByteArray()
## Whether the man who caught the ball's holder came in in support (his Pressure counts so).
var _caught_in_support := false


## The world for `home` v `away` (FormationView.assign lists) on `on`, its dice
## seeded with `with_seed`, man i decided by `minds[i]`, frames handed to
## `to_log` or to nobody; with `ball_up`, play starts with a centre ball-up. The
## match's DNA table is the minds' own (BrainPlayer.both_sides: the tags set there
## hold here too), or with minds that keep none one with no tags.
static func make(brain_data: BrainData, on: BrainGround, home: Array, away: Array, with_seed: int,
		minds: Array, to_log = null, ball_up := false) -> BrainWorld:
	var dice := RandomNumberGenerator.new()
	dice.seed = with_seed
	var table := table_of(minds, home, away)
	var placed := BrainCentreSetup.place(on, brain_data, home, away, dice, table)
	return BrainWorld.new(brain_data, on, placed, dice, minds, to_log, ball_up, table)


## The DNA table the minds `minds` keep (dna_table()), else one for `home` v `away` with no tags.
static func table_of(minds: Array, home: Array, away: Array) -> BrainDNA:
	if not minds.is_empty() and minds[0] is Object and (minds[0] as Object).has_method("dna_table"):
		var t = minds[0].dna_table()
		if t is BrainDNA:
			return t
	return BrainDNA.of_match(home, away)


## The world from a setup already placed (`placed`, BrainCentreSetup.place's
## result) with the dice that placed it; make() is the usual way in.
func _init(brain_data: BrainData, on: BrainGround, placed: Dictionary, dice: RandomNumberGenerator, minds: Array,
		to_log = null, ball_up := false, table: BrainDNA = null) -> void:
	data = brain_data
	ground = on
	_dice = dice
	dice_seed = int(dice.seed)
	if not data.ok():
		problems.append("world: the brain's data did not read clean: %s" % str(data.errors))
		return
	if not (placed.get("problems", []) as Array).is_empty():
		problems.append_array(placed["problems"])
		return
	var left_out: Array = placed.get("left_out", [])
	if not left_out.is_empty():
		problems.append("world: the setup left out %s; a world plays all 36" % str(left_out))
		return
	var faults := BrainCentreSetup.problems_of(ground, data, placed.get("men", []), left_out)
	if not faults.is_empty():
		for f in faults:
			problems.append("world: the setup breaks the centre bounce rules: %s" % str(f))
		return
	_timing()
	_check_minds(minds)
	if table == null:
		var lists := [[], []]
		for m in placed.get("men", []):
			lists[0 if int(m["side"]) == 1 else 1].append(m)
		table = BrainDNA.of_match(lists[0], lists[1])
	if is_nan(table.holder_share) or is_nan(table.other_share):
		problems.append_array(table.problems)
	_table = table
	var built := _men_of(placed.get("men", []))
	var b := BrainBall.new(data)
	problems.append_array(b.problems)
	var solid := BrainBodies.new(data)
	problems.append_array(solid.problems)
	if not problems.is_empty():
		return
	men = built
	ball = b
	bodies = solid
	_moves = men.map(func(m): return m["move"])
	_tag_men()
	if ball_up:
		_centre_ball_up()
		if not problems.is_empty():
			men = []
			ball = null
			return
	_minds = minds.duplicate()
	_log = to_log
	_heard.resize(MEN)
	_heard.fill(0)
	_blocks.resize(MEN)
	_blocks.fill(0)
	_knocks.resize(MEN)
	_grabs_at.resize(MEN)
	_new_ball()
	_jobs.resize(MEN)
	_first.resize(MEN)
	for k in MEN:
		_first[k] = ceili(float((k % A_SIDE) * think_every) / float(A_SIDE))
	var roster: Array = []
	for m in men:
		var r := {"id": m["id"], "side": m["side"], "slot": m["slot"], "number": m["number"], "name": m["name"],
				"club": m["club"], "hand": m["hand"], "speed": m["speed"], "strength": _strength[roster.size()],
				"pressure": _pressure[roster.size()], "vision": m["vision"],
				"handballing": _handballing[roster.size()], "kicking": _kicking[roster.size()],
				"contested_marking": m["contested_marking"], "one_on_one": m["one_on_one"], "reading_play": m["reading_play"],
				"contested_ball": _contested[roster.size()]}
		r.make_read_only()
		roster.append(r)
	roster.make_read_only()
	_roster = roster
	label = "%s v %s, %s, seed %d" % [men[0]["club"], men[A_SIDE]["club"], ground.name, dice_seed]
	if _log != null:
		_log.begin(ground, label, dice_seed, _roster)
		_hand_frame()


## True when the world was built whole and has not stopped.
func ok() -> bool:
	return problems.is_empty() and men.size() == MEN


## Man `k`'s job as his mind last gave it, "" for none.
func job_of(k: int) -> String:
	return _jobs[k] if k >= 0 and k < _jobs.size() else ""


## True while man `k` has the ball and is held in a tackle.
func is_caught(k: int) -> bool:
	return k >= 0 and caught_by >= 0 and k == _holder and ball.mode == BrainBall.Mode.HELD and ball.holder == k


## True while man `k` is held in a tackle with the ball, or is the man holding him.
func in_tackle(k: int) -> bool:
	return (k == _holder or k == caught_by) and is_caught(_holder)


## The clock, in seconds.
func now() -> float:
	return float(steps) * step_s


## The world as it stands now, as man `k`'s mind would see it at a think now
## (with no man, no news).
func view(k := -1) -> BrainView:
	if not ok():
		return null
	return _view_of(_places(), _speeds(), _news(k))


## Something happened now (`kind`, by man `who` or nobody): it is news to every
## man at his next think (see the class notes). A position-log event word
## (BrainLog.EVENTS) goes to the log too; anything else (a landing, a touch,
## no_hitout) is for the minds only. A gather, kick, handball, mark or free always names its
## man: one that does not, or names no man of the world, stops the world.
func happen(kind: String, who := -1) -> void:
	if not ok():
		return
	if who < -1 or who >= MEN:
		problems.append("world: a %s at %.3f s by man %d, who is not in the match" % [kind, now(), who])
		return
	if who < 0 and BrainLog.NAMED.has(kind):
		problems.append("world: a %s at %.3f s names no man" % [kind, now()])
		return
	var h := {"t": now(), "kind": kind, "i": who}
	h.make_read_only()
	happenings.append(h)
	if _log != null and BrainLog.EVENTS.has(kind):
		_log.event(now(), kind, who)


## Run one step (see the class notes for the order).
func step() -> void:
	if not ok() or over != "":
		return
	var due: Array = []
	for k in MEN:
		if steps >= _first[k] and (steps - _first[k]) % think_every == 0:
			due.append(k)
	if not due.is_empty():
		# One picture of now for the step, and each man his own copy of it: a
		# packed array handed on in GDScript is shared, not copied, so without
		# duplicate() what one mind wrote to its view the next man would read.
		var places := _places()
		var speeds := _speeds()
		for k in due:
			if not _think(k, _view_of(places.duplicate(), speeds.duplicate(), _news(k))):
				return
	var standing := throw_step >= 0 and steps < throw_step
	if _bouncer >= 0 and not (ball.bouncing and ball.holder == _bouncer):
		(men[_bouncer]["move"] as BrainMovement).of_top = 1.0
		_bouncer = -1
	var began := _places()
	for i in MEN:
		if ruck_contest != null and (i == HOME_RUCK or i == AWAY_RUCK):
			continue
		if in_tackle(i):
			(men[i]["move"] as BrainMovement).pull_up(step_s)
		elif not standing:
			(men[i]["move"] as BrainMovement).step(step_s)
	if ruck_contest != null:
		ruck_contest.step()
		_place_rucks()
	bodies.part(_moves, began, step_s, [HOME_RUCK, AWAY_RUCK] if ruck_contest != null else [], _strengths())
	if is_caught(_holder):
		# Shoved, they pick up no pace: they pull up as one.
		_go_together(_caught_pace.move_toward(Vector2.ZERO, (men[_holder]["move"] as BrainMovement).brake * step_s))
	var landed := ball.landings
	if ball.mode == BrainBall.Mode.HELD and ball.holder == _holder and caught_by < 0:
		_ran += began[_holder].distance_to(_pos(_holder))
	if ball.mode == BrainBall.Mode.HELD and not ball.bouncing:
		var at: Vector2 = (men[ball.holder]["move"] as BrainMovement).pos
		var up := clampf(float(steps + 1 - _held_from) / float(react_steps), 0.0, 1.0) if ball.holder == _holder else 0.0
		ball.carry(Vector3(at.x, at.y, lerpf(_took_at, _hip[ball.holder], up) if up > 0.0 else ball.pos.z))
	else:
		ball.step(step_s)
	steps += 1
	if steps == throw_step:
		ball.launch(ruck_contest.release_at, ruck_contest.release_vel, true)
		happen("throwup")
	if ruck_contest != null:
		_tell_hit()
	if not ball.problems.is_empty():
		problems.append_array(ball.problems)
	if not ok():
		return
	if ball.landings != landed:
		if ball.bouncing:
			_ran = 0.0
			happen("run_bounce", ball.holder)
		else:
			happen("landing")
	if ball.is_back():
		_ends_bounce()
	if past_kick and over == "" and ball.mode != BrainBall.Mode.HELD and (ball.landings != landed or ball.pos.z <= 0.0) \
			and not ground.on_ground(Vector2(ball.pos.x, ball.pos.y)):
		ball.set_dead(ball.pos)
		over = "out"
		happen("out")
		return
	if over == "" and ball.mode == BrainBall.Mode.HELD and ball.holder == _holder and _ran > _bounce_every:
		_free_kick(_nearest_of_theirs(_holder, INF), _holder, "running too far")
	_take()
	_tackle()
	_get_rid()
	_play_it()
	_bounce_it()
	if _log != null and steps % log_every == 0:
		_hand_frame()


## The centre ball-up from where the setup put the men (see the class notes):
## the world stops, with the problem named, when its rucks cannot contest
## (no known height, weight or Ruck rating: no line gives a default).
func _centre_ball_up() -> void:
	var who: Array = []
	for i in [HOME_RUCK, AWAY_RUCK]:
		var m: Dictionary = men[i]
		var mv: BrainMovement = m["move"]
		var p: Dictionary = m["player"]
		var attr = p.get("attr", null)
		who.append({"out_m": absf(mv.pos.x), "top": mv.top, "tau": mv.tau, "height_cm": p.get("height_cm", null),
				"ruck": _ruck_of(i, attr),
				"weight_kg": p.get("weight_kg", null), "hand": m["hand"], "side": m["side"],
				"leap_m": data.leap_of(p), "arm_m": data.arms_of(p)})
	var c := BrainRuckContest.new(data, step_s, who[0], who[1])
	if not c.ok():
		problems.append_array(c.problems)
		return
	var tapper := BrainTap.new(data)
	if not tapper.ok():
		problems.append_array(tapper.problems)
		return
	_tapper = tapper
	last_tap = {}
	_tap_to = PackedInt32Array([-1, -1])
	c.throw_up(_dice)
	ruck_contest = c
	throw_step = steps + c.release_step
	_hit_told = false
	ball.set_dead(c.release_at)
	ball.point(BrainBall.STRAIGHT_UP)
	_place_rucks()


## Ruck `i`'s Ruck rating as it counts at the hitout: his own, higher by a Tap Ruck's boost
## (FR-3, AC-1: Brodie Grundy's 81 counts 91); null when he has none.
func _ruck_of(i: int, attr) -> Variant:
	var r = (attr as Dictionary).get("ruck", null) if attr is Dictionary else null
	if not (r is int or r is float):
		return r
	return float(r) + _table.boost(_ids[i], "ruck", ["Tap Ruck/hitout"])


## The rucks where the contest has them; handed back to their own movement
## once it is done. Each stands as far out as the setup put him until he starts
## his run, but half a shoulder off the line through the goals, so his hitting
## shoulder is on it.
func _place_rucks() -> void:
	for k in 2:
		var mv: BrainMovement = men[HOME_RUCK if k == 0 else AWAY_RUCK]["move"]
		mv.pos = ruck_contest.place(k)
		mv.set_velocity(ruck_contest.velocity(k))


## Tell the hit at the step it is settled; let the rucks go once both are down.
func _tell_hit() -> void:
	if not _hit_told and ruck_contest.result != "":
		_hit_told = true
		match ruck_contest.result:
			"home":
				_tap(0)
				happen("hitout", HOME_RUCK)
			"away":
				_tap(1)
				happen("hitout", AWAY_RUCK)
			_:
				ball.open_to_all()
				happen("no_hitout")
	if ruck_contest.done():
		ruck_contest = null


## Side `k`'s ruck taps it (0 home, 1 away; see the class notes): from where
## the throw was at his touch, onto the run of the mid he has named, or to his level mid
## where he is now; then flown on to now.
func _tap(k: int) -> void:
	var rc := ruck_contest
	var t := rc.touch(k)
	var at := rc.ball_at(t)
	var v_in := rc.ball_vel_at(t)
	var body := rc.body_at_touch(k)
	var ruck: int = HOME_RUCK if k == 0 else AWAY_RUCK
	var mid := _tap_to[k]
	var him: BrainMovement = men[mid if mid >= 0
			else k * A_SIDE + BrainRules.SLOT_KEYS.find("IL" if str(men[ruck]["hand"]) == "L" else "IR")]["move"]
	var aim := him.pos
	var by := react_steps * step_s
	if mid >= 0:
		for n in LEAD_PASSES:
			var p := _tapper.plan(at, v_in, body, aim, by)
			if p.is_empty():
				break
			var out: Vector3 = _tapper.hit(v_in, p["n"], (p["n"] as Vector3) * float(p["arm"]) + body)["vel"]
			aim = him.pos + him.ahead(ceili(maxf(_tapper.lands_in(at, out) - (rc.now_s() - t), 0.0) / step_s), step_s)
	var made := _tapper.tap(at, v_in, body, aim, _tapper.strays(_ruck_of(ruck, men[ruck]["player"]["attr"])), _dice, by)
	if made.is_empty():
		problems.append("world: the tap at %.3f s has nowhere to go (his man is under the ball)" % now())
		return
	ball.launch(at, made["vel"], false, made["spin"])
	last_tap = {"t": t, "from": at, "aim": aim, "aimed": made["aimed"], "n": made["n"], "planned": made["planned"], "arm": made["arm"],
			"body": body, "in": v_in, "vel": made["vel"], "spin": made["spin"]}
	last_tap.make_read_only()
	ball.step(rc.now_s() - t)


## A free ball goes to a man whose hands reach it (see the class notes).
func _take() -> void:
	if ball.mode != BrainBall.Mode.FLIGHT and ball.mode != BrainBall.Mode.LOOSE:
		return
	if ruck_contest != null and ruck_contest.result == "":
		return
	if kick_is_up() and Vector2(ball.pos.x, ball.pos.y).distance_to(kicked["from"]) >= _mark_m:
		if steps - _out_from >= react_steps:
			_mark()
		return
	if _off_hand >= 0 and (ball.landings > _off_landings or ball.vel == Vector3.ZERO \
			or not ball.can_touch((men[_off_hand]["move"] as BrainMovement).pos, _reach_top[_off_hand])):
		_off_hand = -1
	# Just out of a man's hands, only the man a handball or a knock on is meant for is ready for it.
	var early := _out_from >= 0 and steps - _out_from < react_steps
	if early:
		if _meant_for < 0 or _meant_for == _off_hand:
			return
		var his: BrainMovement = men[_meant_for]["move"]
		if not ball.can_take(his.pos, his.vel, _reach_top[_meant_for]):
			return
	var there := PackedInt32Array()
	var counts := PackedFloat64Array()
	var ratings := 0.0
	for i in MEN:
		if ruck_contest != null and (i == HOME_RUCK or i == AWAY_RUCK):
			continue
		if early and i != _meant_for and (_astray or (i < A_SIDE) == (_meant_for < A_SIDE) or i == _let_go_by):
			continue
		var mv: BrainMovement = men[i]["move"]
		if i == _off_hand:
			continue
		if ball.can_touch(mv.pos, _reach_top[i]) if not (_knocks[i] as Dictionary).is_empty() \
				else (now() > _grabs_at[i] - 0.5 * step_s and ball.can_take(mv.pos, mv.vel, _reach_top[i])):
			there.append(i)
			counts.append(_contested_now(i) * (_reach_in if early and i != _meant_for else 1.0))
			ratings += counts[counts.size() - 1]
	if there.is_empty():
		return
	var who := there[there.size() - 1]
	if there.size() > 1:
		pack_gathers += 1
		var roll := _dice.randf() * ratings
		for n in there.size():
			roll -= counts[n]
			if roll < 0.0:
				who = there[n]
				break
	var mover: BrainMovement = men[who]["move"]
	if not (_knocks[who] as Dictionary).is_empty() and (_knock_on(who, _knocks[who])
			or not ball.can_take(mover.pos, mover.vel, _reach_top[who])):
		return
	_has_it(who)
	happen("gather", who)


## The free ball is in man `who`'s hands.
func _has_it(who: int) -> void:
	var by := _pos(who)
	_new_ball()
	ball.hold(who, Vector3(by.x, by.y, ball.pos.z))
	(men[who]["move"] as BrainMovement).got_it()
	_holder = -1   # a new gather is a new tackle, even by the man who just lost it
	_out_from = -1
	_astray = false
	_plan = ""
	_plan_acts = []
	_plan_bounce = false


## True while a kick is in the air and has met neither a hand nor the grass.
func kick_is_up() -> bool:
	return past_kick and ball.mode == BrainBall.Mode.FLIGHT and ball.air > 0.0 and not ball.has_bounced


## The kick in the air has come down to where somebody can take it (body.json mark_goes). Everybody within contest_within_m
## of it is in the contest (SPEN19), the man who can take it first in front. With nobody of theirs in it he marks it. With
## one he goes to mark it, and his chance is his Contested marking against his and mark_stop_counts times what everyone of
## theirs in it has to stop him (_stops): a man behind is there to spoil it ("the spoil is the default when the forward
## has the front position", WAFB14), whichever side kicked it. When he does not hold it, it comes off the hands
## (spoil_pace_mps) away from the man who got to it, one of theirs.
func _mark() -> void:
	var at := Vector2(ball.pos.x, ball.pos.y)
	var near: Array = []
	var can := false
	for i in MEN:
		if (ruck_contest != null and (i == HOME_RUCK or i == AWAY_RUCK)) or not _goes_up(i):
			continue
		var off := _pos(i).distance_to(at)
		var hands := ball.can_take(_pos(i), (men[i]["move"] as BrainMovement).vel, _reach_top[i])
		can = can or hands
		if hands or off <= _contest_m:
			near.append([0 if hands else 1, off, i])
	if not can:
		return
	near.sort()
	var who: Array = near.map(func(n): return int(n[2]))
	var first: int = who[0]
	var kicker := int(kicked["by"])
	var theirs: Array = who.filter(func(i): return (i < A_SIDE) != (first < A_SIDE))
	var held := first
	if not theirs.is_empty():
		var chance := mark_chance(first, who)
		var by := -1
		if _dice.randf() >= chance:
			held = -1
			by = _spoiler(theirs, who)
		contests.append({"t": now(), "kick": kicker, "men": who, "chance": chance, "held": held, "by": by})
	if held >= 0:
		marked = {"by": held, "from": kicker, "to": int(kicked["to"]), "at": _pos(held), "contested": not theirs.is_empty()}
		_has_it(held)
		over = "mark"
		happen("mark", held)
		return
	var by := int(contests.back()["by"])
	var off := Vector2(_dice.randfn(0.0, _spoil_pace), _dice.randfn(0.0, _spoil_pace))
	if off.dot(at - _pos(by)) < 0.0:
		off = -off
	ball.launch(ball.pos, Vector3(off.x, off.y, 0.0))
	_new_ball()
	_out_from = steps
	_meant_for = -1
	_let_go_by = -1
	happen("spoil", by)


## Whether man `i` goes up for a kick he is under: not one waiting at the foot of the pack or running to be an option.
func _goes_up(i: int) -> bool:
	return not _jobs[i] in ["crumb", "support"]


## The chance man `i` of the contest `who` holds the mark he goes for (body.json mark_goes).
func mark_chance(i: int, who: Array) -> float:
	var theirs: Array = who.filter(func(j): return (j < A_SIDE) != (i < A_SIDE))
	var mine := _now(i, _in_the_air[i], "contested_marking", ["Brick Wall/one_on_one"] if theirs.size() == 1 else [])
	var against := 0.0
	for j: int in theirs:
		against += _stops(j, who)
	return mine / (mine + _stop_counts * against)


## What man `j` has to stop a man of the other side marking it in the contest `who`: his One-on-one; of the side that kicked
## it, his own Contested marking, for it is his mark he is fighting for. A Brick Wall's are higher with one man against him.
func _stops(j: int, who: Array) -> float:
	var acts: Array = ["Brick Wall/one_on_one"] if who.filter(func(i): return (i < A_SIDE) != (j < A_SIDE)).size() == 1 else []
	if (j < A_SIDE) == (int(kicked["by"]) < A_SIDE):
		return _now(j, _in_the_air[j], "contested_marking", acts)
	return _now(j, _one_on_one[j], "one_on_one", acts)


## Which of `them`, one side of the contest `who`, gets his hand to a ball nobody holds: each by what he has to stop one (_stops).
func _spoiler(them: Array, who: Array) -> int:
	var all := 0.0
	for j: int in them:
		all += _stops(j, who)
	var roll := _dice.randf() * all
	for j: int in them:
		roll -= _stops(j, who)
		if roll < 0.0:
			return j
	return int(them.back())


## Man `who` knocks the free ball on instead of taking it (see the class notes): `how` is what his mind wants, {to, at}. A
## team-mate he means it for is moving: he puts it where that man's run has him by then (as _tap). False when he can not hit
## it there from where he has got to: he takes it as he would have.
func _knock_on(who: int, how: Dictionary) -> bool:
	var him: BrainMovement = men[who]["move"]
	var to := int(how["to"])
	var rolls := ball.mode == BrainBall.Mode.LOOSE
	var aim: Vector2 = how["at"]
	var behind := Vector2(ball.pos.x, ball.pos.y) - him.pos
	var plan := {}
	if to != who:
		# From where he meant it to go: a man running at the ball can be met this side of it or past it, and he means one of them.
		var mate: BrainMovement = men[to]["move"]
		for n in LEAD_PASSES:
			aim = mate.pos + mate.ahead(ceili(ball.knock_secs(ball.pos, aim, rolls) / step_s), step_s)
		plan = _hand.knock(ball.vel, ball.knock_vel(ball.pos, aim, rolls), behind)
	if plan.is_empty():
		# That would be back past him: he sends it where he meant to all along.
		aim = how["at"]
		plan = _hand.knock(ball.vel, ball.knock_vel(ball.pos, aim, rolls), behind)
	if plan.is_empty():
		return false
	var hands := _now(who, _handballing[who], "handballing", [])
	var made := _hand.knocks(ball.vel, plan, knock_off_cm(hands) / 100.0, _dice)
	var out: Vector3 = made["vel"]
	if rolls and out.z <= 0.0:
		ball.roll(Vector2(ball.pos.x, ball.pos.y), Vector2(out.x, out.y))
		ball.turned_over()
	else:
		ball.launch(ball.pos, out, false, made["spin"])
	_new_ball()
	_out_from = steps
	_meant_for = to
	_astray = false
	_let_go_by = -1
	_off_hand = who
	_off_landings = ball.landings
	happen("knock_on", who)
	return true


## The ball is off somewhere new: what each man meant to do with his hands when it got to him is over.
func _new_ball() -> void:
	_off_hand = -1
	for i in MEN:
		_knocks[i] = {}
		_grabs_at[i] = 0.0


## How far off the ball's middle the hand of a man of `handballing` meets it as he knocks it on, as one spread in cm
## (body.json knock_on_off_cm).
func knock_off_cm(handballing: float) -> float:
	return maxf(_knock_off - _knock_per_point * (handballing - _hb_rating), 0.0)


## The other side goes at the man with the ball (see the class notes).
func _tackle() -> void:
	if ball.mode != BrainBall.Mode.HELD or ball.holder != _holder:
		_holder = ball.holder if ball.mode == BrainBall.Mode.HELD else -1
		_held_from = steps
		_took_at = ball.pos.z
		caught_by = -1
		_caught_in_support = false
		gone_at = []
		_had_chance_at = -1
		_ran = 0.0
	if _holder < 0 or caught_by >= 0 or steps - _held_from < react_steps:
		return
	var him: BrainMovement = men[_holder]["move"]
	var there: Array = []
	for i in MEN:
		if (i < A_SIDE) == (_holder < A_SIDE) or gone_at.has(i):
			continue
		if ruck_contest != null and (i == HOME_RUCK or i == AWAY_RUCK):
			continue
		var off := (men[i]["move"] as BrainMovement).pos.distance_to(him.pos)
		if off <= _tackle_m:
			there.append([off, i])
	there.sort()
	if not there.is_empty() and _is_due_to_play():
		var holds := _now(_holder, _contested[_holder], "contested_ball", [])
		if _dice.randf() < holds / (holds + _pressure_now(there[0][1], false)):
			_play_it()
			return
	for t in there:
		var i: int = t[1]
		var support: bool = not gone_at.is_empty() or t != there[0]
		var on := _pressure_now(i, support)
		var chance := pow(_next_man, gone_at.size()) * on / (on + _strength[_holder])
		gone_at.append(i)
		if _dice.randf() < chance:
			caught_by = i
			_caught_in_support = support
			_caught_from = steps
			_go_together(((men[i]["move"] as BrainMovement).vel).lerp(him.vel, _strength[_holder] / (_strength[_holder] + _strength[i])))
			happen("tackle", i)
			if ball.bouncing:
				_free_kick(i, _holder, "holding the ball")
			return
		if _had_chance_at < 0:
			_had_chance_at = steps
		happen("broken_tackle", i)


## The man caught with it and the man who has him go at `pace`, no faster than the slower of them runs
## (see the class notes).
func _go_together(pace: Vector2) -> void:
	var him: BrainMovement = men[_holder]["move"]
	var on_him: BrainMovement = men[caught_by]["move"]
	_caught_pace = pace.limit_length(minf(him.top, on_him.top))
	him.tied(_caught_pace)
	on_him.tied(_caught_pace)


## The caught man gets rid of it, is penalised for holding it, is held with it, or spills it (see
## the class notes).
func _get_rid() -> void:
	if not is_caught(_holder) or steps - _caught_from < react_steps:
		return
	var him := _holder
	_let_go_by = caught_by
	# The tackler's Pressure as it counts now, in support or not as when he caught him.
	var against := _pressure_now(caught_by, _caught_in_support)
	var hands := _now(him, _handballing[him], "handballing", [])
	if _dice.randf() < hands / (hands + against) and _handball(him):
		return
	if _had_chance_at >= 0 and _caught_from > _had_chance_at:
		_free_kick(caught_by, him, "holding the ball")
		return
	var holds := _now(him, _contested[him], "contested_ball", [])
	if _dice.randf() < holds / (holds + against):
		ball.set_dead(ball.pos)
		over = "ball-up"
		happen("ball_up", him)
		return
	var off: Vector2 = (men[him]["move"] as BrainMovement).pos - (men[caught_by]["move"] as BrainMovement).pos
	var way := off.normalized().rotated(_dice.randf_range(-0.5 * PI, 0.5 * PI))
	var run := _caught_pace + way * _dice.randf_range(float(_spill_pace[0]), float(_spill_pace[1]))
	ball.launch(ball.pos, Vector3(run.x, run.y, 0.0))
	_new_ball()
	_out_from = steps
	_meant_for = -1
	happen("spill", him)


## The man with the ball whom nobody has caught does what he has made up his mind to (see
## the class notes). One who runs just runs: his target is where his mind sends him.
func _play_it() -> void:
	if not _is_due_to_play():
		return
	if _plan == "kick":
		var from: Vector2 = (men[_holder]["move"] as BrainMovement).pos
		var on_him := _nearest_of_theirs(_holder)
		var kicks := _now(_holder, _kicking[_holder], "kicking", _plan_acts)
		var off := _dice.randfn(0.0, deg_to_rad(kick_stray_deg(kicks, _pressure_now(on_him, false) if on_him >= 0 else 0.0)))
		kicked = {"by": _holder, "from": from, "to": _plan_to, "at": _plan_at, "off": off,
				"goes": from + (_plan_at - from).rotated(off)}
		var out := BrainBall.kick_velocity(ball.pos, kicked["goes"], (men[_holder]["move"] as BrainMovement).vel,
				kick_adds(_plan_at.distance_to(from)), _kick_air, _g)
		if out == Vector3.ZERO:
			problems.append("world: man %d kicks it to no real place, %s, at %.3f s" % [_holder, str(_plan_at), now()])
			return
		ball.launch_kick(ball.pos, out, _kick_air)
		if past_kick:
			_new_ball()
			_out_from = steps
			_meant_for = -1
			_let_go_by = -1
			_astray = false
		else:
			over = "kick"
		happen("kick", _holder)
	else:
		var theirs := _nearest_of_theirs(_holder)
		var hands := _now(_holder, _handballing[_holder], "handballing", _plan_acts)
		_astray = theirs >= 0 and _dice.randf() < astray_chance(hands, _pressure_now(theirs, false)) \
				and _handball_to(_holder, theirs)
		if not _astray:
			_handball_to(_holder, _plan_to)
		_let_go_by = -1


## The man with the ball lets it go in a running bounce when his mind wants one (see the class
## notes). One standing still has no use for one.
func _bounce_it() -> void:
	if not _plan_bounce or not _is_free_to_play():
		return
	_plan_bounce = false
	var him: BrainMovement = men[_holder]["move"]
	var secs := ball.bounce_secs(ball.pos.z, _bounce_tilt)
	him.of_top = _bounce_top
	_bouncer = _holder
	ball.let_go(him.ahead(ceili((secs.x + secs.y) / step_s), step_s), _bounce_tilt)
	_back_t = now() + secs.x + secs.y


## A running bounce is back up as high as it left his hands: he takes it, or he has lost it (see
## the class notes).
func _ends_bounce() -> void:
	var him: BrainMovement = men[ball.holder]["move"]
	if ball.can_take(him.pos, him.vel, _reach_top[ball.holder]):
		ball.hold(ball.holder, Vector3(him.pos.x, him.pos.y, ball.pos.z))
		return
	happen("spill", ball.holder)
	ball.lost()
	_out_from = steps
	_meant_for = -1
	_let_go_by = -1


## A free kick to man `to` against man `by` (see the class notes): play is over in this world.
func _free_kick(to: int, by: int, for_what: String) -> void:
	var goal := ground.goal_centre(int(men[to]["side"]))
	var at := Vector2(ball.pos.x, ball.pos.y)
	if _pos(by).distance_to(goal) < at.distance_to(goal):
		at = _pos(by)
	freed = {"to": to, "by": by, "why": for_what, "at": at}
	over = "free"
	ball.set_dead(ball.pos)
	happen("free", to)


## True when the man with the ball can do something with it this step, if no tackler stops him: it is
## in his hands, nobody has caught him, he has had his 0.7 s, and he has thought since he got it.
func _is_free_to_play() -> bool:
	return over == "" and ball.mode == BrainBall.Mode.HELD and not ball.bouncing and ball.holder == _holder \
			and caught_by < 0 and _plan_by == _holder and steps - _held_from >= react_steps


## True when the man with the ball kicks or handballs it this step, if no tackler stops him: he is
## free to, and he means to and can.
func _is_due_to_play() -> bool:
	if not _is_free_to_play():
		return false
	return _plan == "kick" or (_plan == "handball" and _can_reach(_plan_to))


## How much pace the boot adds to the ball in a kick of `far` m (body.json kick_flies).
func kick_adds(far: float) -> float:
	return BrainBall.kick_adds(far, _boot)


## How far off line a man of `kicking` kicks with one of `pressure` on him (0 for nobody), in
## degrees, one standard deviation to either side (body.json kick_strays).
func kick_stray_deg(kicking: float, pressure: float) -> float:
	return _stray * exp(_stray_per_point * (_stray_rating - kicking)) * (1.0 + (_stray_pressed - 1.0) * pressure / _usual_pressure)


## How often a man of `handballing` whom nobody has caught handballs it straight to one of
## `pressure` (body.json handball_astray).
func astray_chance(handballing: float, pressure: float) -> float:
	var good := _hb_good + _hb_per_point * (handballing - _hb_rating)
	return clampf((1.0 - good) * _hb_fault * pressure / _usual_pressure, 0.0, 1.0)


## The opponent nearest to man `him` and within `within` m of him (pressure_radius_m), -1 for none.
func _nearest_of_theirs(him: int, within := _near_m) -> int:
	var near := INF
	var who := -1
	for i in range(A_SIDE, MEN) if him < A_SIDE else range(A_SIDE):
		if ruck_contest != null and (i == HOME_RUCK or i == AWAY_RUCK):
			continue
		var off := (men[i]["move"] as BrainMovement).pos.distance_to((men[him]["move"] as BrainMovement).pos)
		if off <= within and off < near:
			near = off
			who = i
	return who


## True when the hardest handball from where the ball is gets to man `who`.
func _can_reach(who: int) -> bool:
	if ruck_contest != null and (who == HOME_RUCK or who == AWAY_RUCK):
		return false
	var mate: BrainMovement = men[who]["move"]
	return BrainBall.handball_velocity(Vector2(ball.pos.x, ball.pos.y), mate.pos, mate.vel, 0.0, _handball_most, _g) != Vector3.ZERO


## Man `him`, caught, handballs to his nearest team-mate (see the class notes); false, and
## the ball still in his hands, when nobody is near enough to reach.
func _handball(him: int) -> bool:
	var from := Vector2(ball.pos.x, ball.pos.y)
	var near := INF
	var who := -1
	for i in MEN:
		if i == him or (i < A_SIDE) != (him < A_SIDE):
			continue
		if ruck_contest != null and (i == HOME_RUCK or i == AWAY_RUCK):
			continue
		var off := (men[i]["move"] as BrainMovement).pos.distance_to(from)
		if off < near:
			near = off
			who = i
	return _handball_to(him, who)


## How fast a handball to a man `far` m off leaves the hand, in m/s, when his short ones
## leave at `short` (body.json handball_aimed_mps): harder the further, climbing steadily
## from one measured distance to the next.
func handball_pace(far: float, short: float) -> float:
	if far <= _aimed_to:
		return short
	if far <= _firm_at:
		return lerpf(short, _handball_firm, (far - _aimed_to) / (_firm_at - _aimed_to))
	return lerpf(_handball_firm, _handball_most, minf((far - _firm_at) / (_most_at - _firm_at), 1.0))


## Man `him` handballs to man `who`; false, and the ball still in his hands, when he is too
## far off or the ball-up still has him.
func _handball_to(him: int, who: int) -> bool:
	if ruck_contest != null and (who == HOME_RUCK or who == AWAY_RUCK):
		return false
	var mate: BrainMovement = men[who]["move"]
	var aimed := handball_pace(Vector2(ball.pos.x, ball.pos.y).distance_to(mate.pos),
			_dice.randf_range(float(_handball_aimed[0]), float(_handball_aimed[1])))
	var out := BrainBall.handball_velocity(Vector2(ball.pos.x, ball.pos.y), mate.pos, mate.vel, aimed, _handball_most, _g)
	if out == Vector3.ZERO:
		return false
	ball.launch(ball.pos, out)
	_new_ball()
	_out_from = steps
	_meant_for = who
	happen("handball", him)
	return true


## Man `k` thinks from `seen`; false (and the world stops) when his mind gives
## back no finite target, or answers something that is not new to him.
func _think(k: int, seen: BrainView) -> bool:
	var intent = _minds[k].think(k, seen, ground, _dice)
	if not (intent is Dictionary) or not ((intent as Dictionary).get("target") is Vector2) \
			or not (intent["target"] as Vector2).is_finite():
		problems.append("world: man %d's mind gave back no finite target at %.3f s: %s" % [k, now(), str(intent)])
		return false
	var mv: BrainMovement = men[k]["move"]
	var to: Vector2 = intent["target"]
	var with = (intent as Dictionary).get("going", Vector2.ZERO)
	var change = (intent as Dictionary).get("changing", Vector2.ZERO)
	if not (with is Vector2) or not (with as Vector2).is_finite() \
			or not (change is Vector2) or not (change as Vector2).is_finite():
		problems.append("world: man %d's mind gave back a target going nowhere finite at %.3f s: %s, changing %s" % [
				k, now(), str(with), str(change)])
		return false
	var near := float((intent as Dictionary).get("near", 0.0))
	var pace := float((intent as Dictionary).get("pace", 0.0))
	if not (near >= 0.0 and is_finite(near) and pace >= 0.0):
		problems.append("world: man %d's mind wants to be %.2f m from his target going %.2f m/s at %.3f s" % [k, near, pace, now()])
		return false
	if ball.mode == BrainBall.Mode.HELD and ball.holder == k:
		var plan := str((intent as Dictionary).get("ball", ""))
		var mate := int((intent as Dictionary).get("to", -1))
		var at_place = (intent as Dictionary).get("at")
		var his_own := mate >= 0 and mate < MEN and mate != k and (mate < A_SIDE) == (k < A_SIDE)
		var can := plan == "" or PLAYS.has(plan)
		if plan == "handball":
			can = his_own
		elif plan == "kick":
			can = (his_own or mate == -1) and at_place is Vector2 and (at_place as Vector2).is_finite()
		if not can:
			problems.append("world: man %d's mind wants to do with the ball what cannot be done at %.3f s: %s to %d, at %s" % [
					k, now(), plan, mate, str(at_place)])
			return false
		var runs := plan in ["", "run"]
		if runs and k == _holder and _had_chance_at < 0 and caught_by < 0 and steps - _held_from >= react_steps:
			_had_chance_at = steps
		_plan_bounce = runs and bool((intent as Dictionary).get("bounce", false))
		_plan = plan
		_plan_by = k
		_plan_to = mate
		_plan_at = at_place if plan == "kick" else Vector2.INF
		var acts = (intent as Dictionary).get("acts", [])
		_plan_acts = (acts as Array).filter(func(a): return BrainRules.dna_acts(str(a).get_slice("/", 0)).has(str(a))) \
				if acts is Array else []
	if (intent as Dictionary).has("tap") and ruck_contest != null and (k == HOME_RUCK or k == AWAY_RUCK):
		var mid := int(intent["tap"])
		if mid < -1 or mid >= MEN or mid == k or (mid >= 0 and (mid < A_SIDE) != (k < A_SIDE)):
			problems.append("world: man %d means to tap it to man %d, who is not one of his, at %.3f s" % [k, mid, now()])
			return false
		_tap_to[0 if k == HOME_RUCK else 1] = mid
	_blocks[k] = 1 if bool((intent as Dictionary).get("block", false)) else 0
	var knock = (intent as Dictionary).get("knock", {})
	if not (knock is Dictionary) or not ((knock as Dictionary).is_empty() or (int(knock.get("to", -1)) >= 0 and int(knock["to"]) < MEN \
			and (int(knock["to"]) < A_SIDE) == (k < A_SIDE) and knock.get("at") is Vector2 and (knock["at"] as Vector2).is_finite())):
		problems.append("world: man %d's mind wants to knock the ball on to nobody of his or nowhere at %.3f s: %s" % [k, now(), str(knock)])
		return false
	# A ruck still in his contest has no hands for it yet: he makes up his mind afresh once he is down.
	_knocks[k] = {} if ruck_contest != null and (k == HOME_RUCK or k == AWAY_RUCK) else knock
	_grabs_at[k] = float((intent as Dictionary).get("grabs_at", 0.0))
	var changed: bool = (intent as Dictionary).has("job") and str(intent["job"]) != _jobs[k]
	if changed:
		_jobs[k] = str(intent["job"])
		if _log != null:
			_log.job(now(), k, _jobs[k], str((intent as Dictionary).get("why", "")))
	if (intent as Dictionary).has("react_at"):
		var at = intent["react_at"]
		# His own job changing is new to him as it happens (DIR-2026-12-11-REACT).
		if not _is_news_at(k, at) and not (changed and typeof(at) == TYPE_FLOAT and float(at) == now()):
			problems.append("world: man %d's mind answers a happening at %s s, which is not new to him at %.3f s" % [
					k, str(at), now()])
			return false
		mv.react(to, now() - float(at), with, change, near, pace)
	else:
		mv.set_target(to, with, change, near, pace)
	_heard[k] = happenings.size()
	return true


## True when `at` is the time of something that happened since man `k` last
## thought.
func _is_news_at(k: int, at) -> bool:
	if typeof(at) != TYPE_FLOAT and typeof(at) != TYPE_INT:
		return false
	for n in range(_heard[k], happenings.size()):
		if float(happenings[n]["t"]) == float(at):
			return true
	return false


## What has happened since man `k` last thought, read-only (nothing for no man).
func _news(k: int) -> Array:
	var out: Array = happenings.slice(_heard[k]) if k >= 0 and k < MEN else []
	out.make_read_only()
	return out


func _view_of(places: PackedVector2Array, speeds: PackedVector2Array, new_to_him: Array) -> BrainView:
	var seen := BrainView.new(now(), steps, _roster, places, speeds, ball.pos, ball.vel, ball.mode, ball.holder,
			new_to_him)
	seen.ball_bounced = ball.has_bounced
	if kick_is_up():
		seen.kick_by = int(kicked["by"])
		seen.kick_to = int(kicked["to"])
		seen.kick_air = ball.air
	if _out_from >= 0:
		seen.ball_out_t = float(_out_from) * step_s
		seen.ball_meant_for = _meant_for
		seen.ball_astray = _astray
		seen.ball_let_go_by = _let_go_by
		seen.ball_off_hand = _off_hand
	if ball.mode == BrainBall.Mode.HELD and ball.holder == _holder:
		seen.ball_ran = _ran
		seen.ball_back_t = _back_t if ball.bouncing else -1.0
	return seen


func _places() -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(MEN)
	for i in MEN:
		out[i] = (men[i]["move"] as BrainMovement).pos
	return out


func _speeds() -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(MEN)
	for i in MEN:
		out[i] = (men[i]["move"] as BrainMovement).vel
	return out


func _hand_frame() -> void:
	_log.frame(now(), _places(), ball.pos, ball.mode, ball.holder)


## The step, and the think and log frame as whole numbers of steps; a problem
## for any that is missing or not whole.
func _timing() -> void:
	step_s = data.need("move_step_s")
	var think_s := data.need("think_s")
	if is_nan(step_s) or step_s <= 0.0 or is_nan(think_s):
		problems.append("world: no sourced move_step_s or think_s")
		return
	think_every = _whole(think_s, "a think (think_s)")
	log_every = _whole(1.0 / float(BrainLog.HZ), "a logged frame (0.1 s)")
	var reaction := data.need("reaction_s")
	_tackle_m = data.need("tackle_reach")
	_next_man = data.need("tackle_next_man_share")
	if is_nan(reaction) or is_nan(_tackle_m) or is_nan(_next_man):
		problems.append("world: no sourced reaction_s, tackle_reach or tackle_next_man_share")
		return
	_g = data.need("gravity_mps2")
	_handball_aimed = data.need_range("handball_aimed_mps")
	_aimed_to = data.need("handball_aimed_to_m")
	_handball_firm = data.need("handball_firm_mps")
	_firm_at = data.need("handball_firm_at_m")
	_handball_most = data.need("handball_most_mps")
	_most_at = data.need("handball_most_at_m")
	if not (_aimed_to < _firm_at and _firm_at < _most_at and _handball_firm <= _handball_most):
		problems.append("world: no sourced handball_aimed_to_m, handball_firm_at_m and handball_most_at_m, each further than the last, or handball_firm_mps is over handball_most_mps")
		return
	_reach_in = data.need("handball_reach_in_share")
	_spill_pace = data.need_range("spill_pace_mps")
	if is_nan(_g) or _handball_aimed.is_empty() or is_nan(_handball_most) or is_nan(_reach_in) or _spill_pace.is_empty():
		problems.append("world: no sourced gravity_mps2, handball_aimed_mps, handball_most_mps, handball_reach_in_share or spill_pace_mps")
		return
	_near_m = data.need("pressure_radius_m")
	_hb_good = data.need("handball_good_share")
	_hb_rating = data.need("handball_good_rating")
	_hb_per_point = data.need("handball_good_per_point")
	_hb_fault = data.need("handball_own_fault_share")
	_usual_pressure = data.need("usual_pressure")
	if is_nan(_near_m + _hb_good + _hb_rating + _hb_per_point + _hb_fault + _usual_pressure):
		problems.append("world: no sourced pressure_radius_m, handball_good_share, handball_good_rating, handball_good_per_point, "
				+ "handball_own_fault_share or usual_pressure")
		return
	_knock_off = data.need("knock_on_off_cm")
	_knock_per_point = data.need("knock_on_off_per_rating_cm")
	_hand = BrainTap.new(data)
	if is_nan(_knock_off + _knock_per_point) or not _hand.ok():
		problems.append("world: no sourced knock_on_off_cm or knock_on_off_per_rating_cm: %s" % str(_hand.problems))
		return
	_stray = data.need("kick_stray_deg")
	_stray_rating = data.need("kick_stray_rating")
	_stray_per_point = data.need("kick_stray_per_point")
	_stray_pressed = data.need("kick_stray_pressed")
	if is_nan(_stray + _stray_rating + _stray_per_point + _stray_pressed):
		problems.append("world: no sourced kick_stray_deg, kick_stray_rating, kick_stray_per_point or kick_stray_pressed")
		return
	_boot = BrainBall.kick_boot(data)
	_kick_air = BrainBall.kick_air(data)
	if _boot.any(is_nan) or is_nan(_kick_air):
		problems.append("world: no sourced kick_adds_short_mps, kick_adds_short_m, kick_adds_long_mps, kick_adds_long_m, kick_drag or air_density_kgm3")
		return
	_contest_m = data.need("contest_within_m")
	_stop_counts = data.need("mark_stop_counts")
	_mark_m = data.need("kick_mark_least_m")
	_spoil_pace = data.need("spoil_pace_mps")
	if is_nan(_contest_m + _stop_counts + _mark_m + _spoil_pace):
		problems.append("world: no sourced contest_within_m, mark_stop_counts, kick_mark_least_m or spoil_pace_mps")
		return
	_bounce_every = data.need("bounce_every_m")
	_bounce_top = data.need("bounce_top_share")
	_bounce_tilt = data.need("bounce_tilt_deg")
	if is_nan(_bounce_every + _bounce_top + _bounce_tilt):
		problems.append("world: no sourced bounce_every_m, bounce_top_share or bounce_tilt_deg")
		return
	react_steps = _whole(reaction, "a reaction (reaction_s)")


func _whole(seconds: float, what: String) -> int:
	var n := roundi(seconds / step_s)
	if n < 1 or not is_equal_approx(float(n) * step_s, seconds):
		problems.append("world: %s is not a whole number of %s s steps" % [what, str(step_s)])
		return 0
	return n


func _check_minds(minds: Array) -> void:
	if minds.size() != MEN:
		problems.append("world: it needs 36 minds, one a man; it was given %d" % minds.size())
		return
	for k in MEN:
		var mind = minds[k]
		if not (mind is Object) or mind == null or not (mind as Object).has_method("think"):
			problems.append("world: man %d's mind cannot think" % k)


## The placed men in the world's order, each with his body and his reach; []
## with problems named when any man cannot be played.
func _men_of(placed_men: Array) -> Array:
	var ratio := data.need("ruck_standing_reach_ratio")
	var arm := data.need("gather_reach")
	if is_nan(ratio) or ratio <= 0.0 or is_nan(arm) or arm <= 0.0:
		problems.append("world: no sourced ruck_standing_reach_ratio or gather_reach, so nobody's reach is known")
		return []
	_reach_top.clear()
	_hip.clear()
	_handballing.clear()
	_kicking.clear()
	_contested.clear()
	_in_the_air.clear()
	_one_on_one.clear()
	_pressure.clear()
	_strength.clear()
	_ids.clear()
	var by := {}
	for m in placed_men:
		by["%d:%s" % [int(m["side"]), str(m["slot"])]] = m
	var out: Array = []
	for side in [1, -1]:
		for slot in BrainRules.SLOT_KEYS:
			var key := "%d:%s" % [side, slot]
			if not by.has(key):
				problems.append("world: side %d has no %s" % [side, slot])
				continue
			var m: Dictionary = by[key]
			var p: Dictionary = m["player"]
			var who := "%s (side %d %s)" % [str(p.get("name", "?")), side, slot]
			var speed := BrainMovement.speed_of(p)
			if is_nan(speed):
				problems.append("world: %s has no Speed rating" % who)
				continue
			var contested := _rating_of(p, "contested_ball")
			var pressure := _rating_of(p, "pressure")
			var strength := _rating_of(p, "strength")
			var handballing := _rating_of(p, "handballing")
			var vision := _rating_of(p, "vision")
			var kicking := _rating_of(p, "kicking")
			var in_the_air := _rating_of(p, "contested_marking")
			var one_on_one := _rating_of(p, "one_on_one")
			var reads := _rating_of(p, "reading_play")
			var lacks := ""
			for r in [["Contested ball", contested], ["Pressure", pressure], ["Strength", strength], ["Handballing", handballing],
					["Vision", vision], ["Kicking", kicking], ["Contested marking", in_the_air],
					["One-on-one", one_on_one], ["Reading the play", reads]]:
				if lacks == "" and is_nan(r[1]):
					lacks = r[0]
			if lacks != "":
				problems.append("world: %s has no %s rating above nothing" % [who, lacks])
				continue
			var hand := data.hand_of(p)
			if hand == "":
				problems.append("world: %s has no known hand: %s" % [who, data.hand_unknown_why(p)])
				continue
			var tall = p.get("height_cm", null)
			if not (tall is int or tall is float) or is_nan(float(tall)) or float(tall) <= 0.0:
				problems.append("world: %s has no known height_cm, so his reach is not known" % who)
				continue
			if ratio * float(tall) / 100.0 <= 2.0 * arm:
				problems.append("world: %s at %s cm reaches no higher than two arms, %.2f m, so he cannot carry the ball" % [
						who, str(tall), 2.0 * arm])
				continue
			var mv := BrainMovement.new(speed, data, m["at"])
			if not mv.problems.is_empty():
				problems.append_array(mv.problems)
				continue
			out.append({"side": side, "slot": slot, "player": p, "id": str(p.get("id", "")),
					"name": str(p.get("name", "")), "number": int(p.get("num", -1)), "club": str(p.get("club", "")),
					"hand": hand, "speed": speed, "vision": vision, "contested_marking": in_the_air,
					"one_on_one": one_on_one, "reading_play": reads, "move": mv})
			_reach_top.append(ratio * float(tall) / 100.0)
			_hip.append(ratio * float(tall) / 100.0 - 2.0 * arm)
			_handballing.append(handballing)
			_kicking.append(kicking)
			_contested.append(contested)
			_in_the_air.append(in_the_air)
			_one_on_one.append(one_on_one)
			_pressure.append(pressure)
			_strength.append(strength)
			_ids.append(str(p.get("id", "")))
	return out


## Who is set to tag whom, by man number, from the table's tags (player ids).
func _tag_men() -> void:
	_tagged_by.resize(MEN)
	_tagged_by.fill(-1)
	_tags.resize(MEN)
	_tags.fill(-1)
	for t in _table.tags:
		var i := _ids.find(str(t))
		var j := _ids.find(str(_table.tags[t]))
		if i >= 0 and j >= 0:
			_tags[i] = j
			_tagged_by[j] = i


## Man `i`'s rating `key` as it counts now (docs/DNA.md, his rulings 17-21 Dec): his own,
## `base`, higher by the biggest boost of his DNA's acts `acts` happening now (the bigger
## only, FR-8; a locked one adds nothing), lower by what the Tagger set on him takes off
## while he is within a tackle of him (FR-20, AC-17). Ratings run 1 to 99, and a boost may
## take one past 99 (FR-9); what a Tagger takes off leaves no rating under 1.
func _now(i: int, base: float, key: String, acts: Array) -> float:
	var r := base + _table.boost(_ids[i], key, acts)
	var t := _tagged_by[i]
	if t >= 0 and _pos(t).distance_to(_pos(i)) <= _tackle_m:
		r = maxf(1.0, r - _table.takes_off(_ids[t], key))
	return r


## Man `i`'s Pressure as it counts on the man with the ball now: a Tagger's higher on the man
## he is set to tag (FR-19, AC-18), a Two Way Runner's when he goes at him `in_support` of a
## team-mate nearer him or already at him ("tackles, chases or corrals in support").
func _pressure_now(i: int, in_support: bool) -> float:
	var acts: Array = []
	if in_support:
		acts.append("Two Way Runner/support_pressure")
	if _tags[i] >= 0 and _tags[i] == _holder:
		acts.append("Tagger/on_his_man")
	return _now(i, _pressure[i], "pressure", acts)


## Man `i`'s Contested ball as it counts when the ball comes to him: a Contested Bull's and a
## Mobile Ruck's higher while he is going in for it (his job "contest": "When he goes in for
## it at a stoppage or on the ground", "When he goes after the ball after the tap").
func _contested_now(i: int) -> float:
	var acts: Array = ["Contested Bull/in_tight", "Mobile Ruck/hunt"] if _jobs[i] == "contest" else []
	return _now(i, _contested[i], "contested_ball", acts)


## Every man's Strength as it counts in a meeting this step (BrainBodies): a Two Way Runner's
## higher while he puts his body in the way for a team-mate ("blocking at stoppages").
func _strengths() -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(MEN)
	for i in MEN:
		out[i] = _strength[i] + (_table.boost(_ids[i], "strength", ["Two Way Runner/stoppage_block"]) if _blocks[i] == 1 else 0.0)
	return out


## Where man `i` stands now.
func _pos(i: int) -> Vector2:
	return (men[i]["move"] as BrainMovement).pos


## His rating `key` (attr.<key>), or NAN when he has no number above nothing:
## ratings run 1 to 99, and no data/brain line gives a default.
static func _rating_of(player: Dictionary, key: String) -> float:
	var attr = player.get("attr", null)
	var r = (attr as Dictionary).get(key, null) if attr is Dictionary else null
	if not (r is int or r is float) or not is_finite(float(r)) or not (float(r) > 0.0):
		return NAN
	return float(r)
