# How a Sherrin flies, bounces and rolls

Read on 24 December 2026 for the ball in the 3D match (`scripts/ui/match/BallPath.gd`). The director, that day: "ive
noticed the ball travelling quite unusually through the air, and rarely high enough, afl kicks can range from low, fast
bullets, to high, loopy floaters / ive notcied most of our kicks are these low fast ones / the ball also has a tendency
to come to a complete stop without rolling or bouncing which is unnatural".

## Real kicks, timed

Boot to hands, counted in frames off the videos named. Distances are read off the ground's lines, give or take 5 m.
Most are famous marks, so high kicks are over-represented: this shows the range, not how often each is kicked. The two
marked * are ordinary kicks inside 50 that only happened to lead to a tackle; the game clock agrees with both.

| Kick | Metres | Seconds in the air |
|---|---|---|
| Farmer, pass to a lead | 27 | 1.5 |
| Farmer, pass to a lead | 30 | 1.6 |
| Long kick to Hooker and Franklin, 2010 | 45 | 2.8 |
| Set shots | 45-50 | about 3 |
| * Hawthorn, from the centre circle to a pack just inside 50, 2026 | 45 | 3.0 |
| * St Kilda, from the boundary near 50 to the goal square, 2026 | 45 | 3.0 |
| Hayes to Goddard, 2010 Grand Final | 42 | 3.2 |
| Gold Coast clearing kick | 45 | 3.3 |
| Kick to Dempsey's pack, 2014 | 38 | 3.4 |
| Kick to Walker's mark, 2011 | 57 | 3.5 |
| Kick to Pickett's mark | 45 | 3.6 |

From "HOW DID THEY DO THAT: Jaw-dropping AFL athletic moments" (YouTube HJGjahEYRuk), "Dees hit the front after genius
tap-on", "Top 10 AFL Tackles of 2026" (YouTube nxNx_UAEmNE) and "Mark of the Year: Kozzy climbs the clouds".

## What we had

One full match (seed 42, the last build with a match engine, 449 kicks). Every kick was the flattest its length allows.

| Length | Ours: seconds, height | Real |
|---|---|---|
| up to 30 m | 1.5 s, 4 m | 1.5-1.6 s |
| 35-45 m | 1.7 s, 4.9 m | 3.2-3.4 s to a pack |
| 45-55 m | 2.0 s, 6.0 m | 2.8-3.6 s |

Six of the 98 kicks past 35 m got 10 m up. All 449 ended dead still where they came down. Of 924 balls on the ground
the middle one rolled 0.0 m, 135 lay still for more than 0.3 s with nobody on them, and none bounced twice.

## A real ball on the ground

Akermanis, 2005 (same video, 50.40-51.64 s, 25 pictures a second), with the camera's pan taken out and the ball's own
length as the ruler, give or take 10%:

| | |
|---|---|
| Out of his hands | 0.85 m up, 8.1 m/s, turning backwards at 13 rad/s |
| Lands, about 30 degrees off flat | goes on at 6.6 m/s, now tumbling forwards at 32 rad/s |
| For the next half second | hugs the grass, end over end |
| Then its front end digs in | it kicks up at 3.4 m/s, its middle 0.6 m up where he takes it, turning at 17 rad/s |

So the first hop is not the highest: a tumbling ball turns its turning into height when an end comes down in front of it,
and skids when an end comes down behind. Cross says the same of a kicked ball that would normally come back up half a
metre: it can rise 2 m or more, or skid below 0.1 m, by how it lies as it lands.

## The figures the ball goes by

| What | Figure | Source |
|---|---|---|
| Air on a kicked ball | drag 0.34, for its size across the middle | Alam et al. 2012 (`ALAM12`), averaged over its turn |
| Hardest and softest kick | 29.7 and 13.0 m/s | high-speed video study via scitepress.org/PublishedPapers/2019/80663 (director 2026-12-04, "Measured boot speed") |
| How far a man kicks it | 30 m and 0.35 m a point of Kicking | `MatchSim.kick_range` |
| End-over-end turning | 26.0 rad/s, 6.7 either side | 114 kicks at 30 m: Peacock, PhD, Victoria University, table 8.1 (vuir.vu.edu.au/37861) |
| Bounce | by its tilt and turning as it lands, 0.6-1.0 m back from a 2 m drop | director 2026-12-09, Cross 2010 (`CROSS`) |
| How hard the grass can hold back a ball that skids | 0.30 of its push up | Cross 2010: at most 0.27 to 0.30, near 45 degrees |
| Rolling | loses 6.3 m/s each second | director 2026-12-09 |
| Handball pace | 27 km/h to 5 m, 35 at 6.5 m, 37 at 10 m | director 2026-12-13, "Harder the further" |

The match view has no numbers of its own for any of these but the boot speeds: it plays the brain's ball (`BrainBall`).
Not measured anywhere we found: how fast a handball turns (drawn as a kick does), and how the fence gives a ball back
(it keeps what the turf gives back to a ball landing flat).

## How the bounce works now

The ball is a stiff oval that touches the grass at one point under its low end. The push up and the grip act there, so they
turn it as well as send it up, and its turning brings the next end down harder or takes it away. Cross's drops come out as he
measured them (0.36 to 0.45 of the speed down goes sideways from 20 to 45 degrees; his 0.33 to 0.44), and so does Akermanis's:

| Landing at 8.1 m/s, 0.85 m up | On film | Before | Now |
|---|---|---|---|
| Goes on at | 6.6 m/s | 5.2 m/s | 6.4 m/s |
| Then | hugs the grass, an end digs in, up to 0.6 m | each hop lower than the last | hugs the grass, then kicks up by how it lies |

Each hop after the first costs it 6.3 m/s for every second of it, as rolling does (director, 9 December), off its turning by
the same share. It still kicks off to the side as Cross's did, or a high ball would end up hopping on the one spot.
On the film the ball lost about 3.4 m/s a second between its first bounce and the kick-up, so 6.3 may stop a ball short. One
ball is not enough to say.

What a kick nobody touches does now (a drop punt landing on flat grass; which way it bounces depends on how it lies):

| Kick | In the air | Lands going on at | Highest hop | Stops |
|---|---|---|---|---|
| Low, 20 m | 1.2 s | 11 m/s | 0.8 m | 12 m on |
| Low, 30 m | 1.7 s | 11 m/s | 0.5 m | 11 m on |
| Low, 40 m | 2.3 s | 9 m/s | 1.7 m | 10 m on |
| High, 30 m | 2.8 s | 3 m/s | 3.6 m | 7 m on |
| High, 40 m | 3.3 s | 3 m/s | 2.4 m | 3 m on |
| High, 46 m | 3.6 s | 8 m/s | 4.6 m | 16 m on |

`BallPath.bounces(t)` gives every bounce still to come: when and where it leaves the grass, and when, where and how high the
top of that hop is.

## How high, by the angle off the boot

| Metres | Low | 38 degrees | 45 degrees | 50 degrees |
|---|---|---|---|---|
| 30 | 1.4 s | 2.3 s | 2.6 s | 2.9 s |
| 40 | 2.0 s | 2.7 s | 3.1 s | 3.4 s |
| 45 | 2.4 s | 2.9 s | 3.3 s | 3.7 s |
| 50 | 3.1 s | 3.1 s | 3.6 s | 3.9 s |

So a floater leaves at 45 degrees, nothing is held up past 50, and a set shot leaves at 38 (47 m in 3.0 s).

## When a kick goes high or low

The director, 24 December 2026, in the question box:

- To a man leading: "Low and fast".
- A man 5 m in front of the kicker: "Weighs up both". He goes over the top when that beats the defender back to it, and
  to someone else when it does not.
- To a pack, or a long clearing kick: "depends on the kicker..", then "How good a kick". One with the leg for it drives it
  or floats it, whichever suits the talls; one who can only just get it there can only float it.
- Under pressure: "Depends on room". With room it is high and looping; with a tackler on top of him it is a low scrub
  along the ground.

The match view plays these for a kick the match has already chosen (`MatchDirector._kick_goes`). Choosing the kick is the
brain's, and still to be built there.
