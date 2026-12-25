# How a Sherrin flies, bounces and rolls

Read on 24 December 2026 for the ball in the 3D match (`scripts/ui/match/BallPath.gd`). The director, that day: "ive
noticed the ball travelling quite unusually through the air, and rarely high enough, afl kicks can range from low, fast
bullets, to high, loopy floaters / ive notcied most of our kicks are these low fast ones / the ball also has a tendency
to come to a complete stop without rolling or bouncing which is unnatural".

## Real kicks, timed

Boot to hands, counted in frames off the videos named. Distances are read off the ground's lines, give or take 5 m.
Most are famous marks, so high kicks are over-represented: this shows the range, not how often each is kicked. The five
marked * are ordinary kicks that only happened to lead to a tackle or a tap-on; the game clock agrees with each. Of those,
the three long balls to a pack hung for about 3 s, and the one to a lead was a bullet.

| Kick | Metres | Seconds in the air |
|---|---|---|
| * St Kilda, tackled as he kicks, up to a pack at the 50, 2020 | 18 | 1.7 |
| Farmer, pass to a lead | 27 | 1.5 |
| Farmer, pass to a lead | 30 | 1.6 |
| * Bulldogs, running along the boundary, to a lead 25 m out, 2020 | 38 | 2.2 |
| Long kick to Hooker and Franklin, 2010 | 45 | 2.8 |
| Set shots | 45-50 | about 3 |
| * Hawthorn, from the centre circle to a pack just inside 50, 2026 | 45 | 3.0 |
| * St Kilda, from the boundary near 50 to the goal square, 2026 | 45 | 3.0 |
| * Port Adelaide, long ball inside 50, nobody touches it, 2020 | 40 | 3.05 |
| Hayes to Goddard, 2010 Grand Final | 42 | 3.2 |
| Gold Coast clearing kick | 45 | 3.3 |
| Kick to Dempsey's pack, 2014 | 38 | 3.4 |
| Kick to Walker's mark, 2011 | 57 | 3.5 |
| Kick to Pickett's mark | 45 | 3.6 |

From "HOW DID THEY DO THAT: Jaw-dropping AFL athletic moments" (YouTube HJGjahEYRuk), "Dees hit the front after genius
tap-on", "Smart tap-ons" (YouTube rwAmnH6BGn4), "Top 10 AFL Tackles of 2026" (YouTube nxNx_UAEmNE) and "Mark of the Year: Kozzy climbs the clouds".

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

**A high kick landing.** Two on film land untouched. The director on ours, 24 December: "the way it bounced upon landing was
wrong but the arc of the kick looked fine to me". Ours came down and hopped nearly on the spot.

| | Comes down at | Turning | Comes up at | Goes on at | Then turning |
|---|---|---|---|---|---|
| Port Adelaide, long ball, 2020 (Smart tap-ons, 0:30 to 0:35) | 13.4 m/s | hardly | 5.4 m/s, 1.5 m high | 7 to 8 m/s | forwards, 39 rad/s |
| Naitanui, goal that lands on the line, 2012 (HJGjahEYRuk, 14:09) | 11.9 m/s, 17.8 on | backwards, 26 rad/s | 7.1 m/s, 2.6 m high | 9.8 m/s | forwards, 33 rad/s |

So a hard landing keeps 0.40 and 0.60 of its speed down, by how it lies, and more than half its speed along. The turf test drops
a ball 2 m, so it lands at only 6.3 m/s and keeps 0.55 to 0.71 down. Used for a high kick, that share sent the same ball about 4 m up.
The grass also grips a hard landing harder: at the 0.30 of a skid Naitanui's ball would have kept most of its backspin; it
left tumbling forwards, which needs 0.46.

Port Adelaide's ball comes off that bounce tumbling: flat, upright, flat, upright in every picture for 17 pictures running, so it
turns 90 degrees in a twenty-fifth of a second, 39 rad/s. Ours, landing the same way within 10 degrees of upright, comes up at 4.8 to
6.3 m/s, goes on at 5.5 to 6.9 and turns at 39 to 49. The critic of the films took this quick tumble for a fault; it is what a
real one does. Over 81 lengths a high kick turns at 32 rad/s most often as it comes off its first bounce (7 to 58 for eight in ten);
the fastest of those are quicker than either real ball we have measured. Letting the ball squash as it lands was tried and hardly
changed it, so it was left out.

**A ball hopping along.** One smothered off the boot (pbgRwtRZdYs) goes along at 6.2 m/s and loses 0.4 at one touch and 2.5 at the
next: 2.1 m/s a second, and Akermanis's 3.4. Both were watched for a second at most. The league grubber the director's 6.3 comes from is a whole
kick, from 13.7 m/s to where it stops inside 15 m, and it hops as well. With 3.4 for a hop ours went on 25 m from there; with 6.3, 16 m. So a
hop costs 6.3 a second, as the director has it (9 December).

## The figures the ball goes by

| What | Figure | Source |
|---|---|---|
| Air on a kicked ball | drag 0.34, for its size across the middle | Alam et al. 2012 (`ALAM12`), averaged over its turn |
| Hardest and softest kick | 29.7 and 13.0 m/s | high-speed video study via scitepress.org/PublishedPapers/2019/80663 (director 2026-12-04, "Measured boot speed") |
| How far a man kicks it | 30 m and 0.35 m a point of Kicking | `MatchSim.kick_range` |
| End-over-end turning | 26.0 rad/s, 6.7 either side | 114 kicks at 30 m: Peacock, PhD, Victoria University, table 8.1 (vuir.vu.edu.au/37861) |
| How a drop punt leaves the boot | leaning 11.7 degrees either way along its line and 8.5 to a side; turning 5.0 rad/s to a side and 8.5 about the upright, either way (one standard deviation) | the same 114 kicks, table 8.1 |
| Bounce | by its tilt and turning as it lands, 0.6-1.0 m back from a 2 m drop | director 2026-12-09, Cross 2010 (`CROSS`) |
| Landing faster than that test | the share falls away, to 0.43 at 13.4 m/s and on past it | between Port Adelaide's ball and Naitanui's, above; no figure for a Sherrin on grass at that speed has been published |
| How hard the grass can hold back a ball that skids | 0.30 of its push up; more the faster it lands, 0.46 at 11.9 m/s down and past it | Cross 2010: at most 0.27 to 0.30, near 45 degrees; Naitanui's ball |
| Rolling, or hopping along | loses 6.3 m/s each second | director 2026-12-09 |
| Handball pace | 27 km/h to 5 m, 35 at 6.5 m, 37 at 10 m | director 2026-12-13, "Harder the further" |

The match view has no numbers of its own for any of these but the boot speeds: it plays the brain's ball (`BrainBall`).
Not measured anywhere we found: how fast a handball turns (drawn as a kick does), and how the fence gives a ball back
(it keeps what the turf gives back to a ball landing flat).

## How the bounce works now

The ball is a stiff oval that touches the grass at one point under its low end. The push up and the grip act there, so they
turn it as well as send it up, and its turning brings the next end down harder or takes it away. Cross's drops come out as he
measured them (0.30 to 0.42 of the speed down goes sideways from 20 to 45 degrees; his 0.33 to 0.44), and so does Akermanis's:

| Landing at 8.1 m/s, 0.85 m up | On film | Before | Now |
|---|---|---|---|
| Goes on at | 6.6 m/s | 5.2 m/s | 6.4 m/s |
| Then | hugs the grass, an end digs in, up to 0.6 m | each hop lower than the last | hugs the grass, then kicks up by how it lies |

Each touch costs it pace by how hard the grass pushes it up: 6.3 m/s for every 9.8 of push, so 6.3 a
second hopping as well as rolling (director, 9 December): a ball that nothing kicks is going as fast at the top of each hop as one
that rolled all the way. The first touch costs it for sending it up, not for stopping its fall. No touch leaves it with more than it
came with; the ball before this could go off faster than it landed with a quarter more in it. It still kicks off to the side as Cross's did, or a high ball would
end up hopping on the one spot. The touch it does not come up off takes only what its grip can, and it runs out along the
grass from there. Taken all at once as it landed, the same loss had 12 kicks in 82 land moving (one at 5.6 m/s) and lie
dead still a moment later, the very thing the director complained of.

| Going along the grass at | Stops, by 6.3 alone | Stops, in the game (middle of 36 ways of lying) |
|---|---|---|
| 6 m/s, rolling | 2.9 m on | 2.9 m on |
| 6 m/s, a tap landing | 2.9 m on | 3.0 m on |
| 13.7 m/s, the league grubber | 14.9 m on | 16.0 m on |

The grass that slows it turns it over. That pull is at the grass, under the ball's middle, so it turns the ball over its front
as well: a ball that comes down flat skids for about 0.2 s, then goes over its end and tumbles on. Up to 4.85 rad/s for each
m/s, as Akermanis's did (32 at 6.6). Let go as his was, ours comes off the grass at 21 to 31. Before this, the critic of the
films saw one slide 9 m like a puck, and hops at 5 m/s that hardly turned.

What a kick nobody touches does now (a drop punt landing on flat grass; the middle of 41 kicks within 2 m of each length, and in
brackets where eight in ten lie):

| Kick | In the air | Lands going on at | First hop | Runs on |
|---|---|---|---|---|
| Low, 20 m | 1.2 s | 11 m/s | 0.5 m (0.3 to 0.9) | 13 m (12 to 16) |
| Low, 30 m | 1.7 s | 10 m/s | 0.7 m (0.3 to 1.3) | 12 m (10 to 15) |
| Low, 40 m | 2.3 s | 8 m/s | 1.0 m (0.3 to 1.7) | 9 m (8 to 14) |
| High, 30 m | 2.6 s | 4 m/s (1 to 7) | 1.5 m (0.8 to 1.9) | 4 m (0 to 9) |
| High, 40 m | 3.1 s | 3 m/s (0 to 7) | 1.8 m (0.9 to 2.2) | 5 m (1 back to 9 on) |
| High, 46 m | 3.4 s | 4 m/s (0 to 7) | 1.9 m (0.8 to 2.3) | 6 m (1 back to 9 on) |

A high ball can still sit up, come straight back or run on, by how it lies as it lands: 17 of 81 come back. Before the fast landing was
counted high kicks hopped 3.6 m; before the harder grip they hopped nearly on the spot.

### To a side

Until 25 December every drop punt left the boot dead upright and turned dead straight, so it could only bounce on or back. The 114
real ones did not (above), and each of ours now leaves as one of them might (`BallPath.drop_punt`), the same kick always the
same way, and another way in another match. How crooked a kick is does not go by the man's Kicking: the study does not say how
it would. Marked kicks and set shots leave that way too: they come to the same spot at the same time and only turn a little
crooked on the way, the long axis up to 19 degrees out of the upright plane on the middle one of 40, 40 on one in ten.

Two parts of it are worked out, not measured. No kick is further out than 2.5 of those spreads: the study does not give its
furthest. And what a ball turns about its own length is cut to 0.57, because an oval turns that way more easily and `BrainBall` is
as hard to turn every way.

The play already has where the ball ends up, so a kick that will go 2.5 m to the left off the grass leaves the boot aimed that much
to the right. That goes once the brain plays the matches (row 233): there the ball ends where it ends.

A second hop can be higher than the first (33 of 240 kicks; 48 when they left dead straight): coming down on its end it swaps
turning and pace for height. No bounce of the 1,116 those kicks made left the ball with more than it came down with.

How far off its line one nobody touches ends up (80 kicks each, within 2 m of the length):

| Kick | Before | Now, the middle one | Eight in ten | The most |
|---|---|---|---|---|
| Low, 20 m | 0 m | 0.3 m | 0.1 to 0.7 m | 1.6 m |
| Low, 30 m | 0 m | 0.4 m | 0.1 to 1.8 m | 3.4 m |
| Low, 40 m | 0 m | 0.6 m | 0.1 to 2.3 m | 5.4 m |
| High, 30 m | 0 m | 0.9 m | 0.1 to 3.2 m | 6.0 m |
| High, 40 m | 0 m | 1.2 m | 0.2 to 3.2 m | 5.1 m |
| High, 46 m | 0 m | 1.3 m | 0.2 to 4.3 m | 7.6 m |

How far it runs on hardly changes. (Not measured on film: how far a real one goes to a side. The table's page has to be read as a
picture; the text taken from the file has its figures a row out.)

`BallPath.bounces(t)` gives every bounce still to come: when and where it leaves the grass, and when, where and how high the
top of that hop is.

## What the tests hold it to

How long must a ball that lands go on for? The first test said half a second for every kick, a number of ours that nothing
measured stood behind. It was wrong both ways. An 8 m dab lands going on at 2.8 m/s, and at the 6.3 m/s a second the grass takes
(director, 9 December) that is still after 0.45 s, so a right one failed. A scrub lands at 11 m/s or more, and half a second
let one through that stopped nearly dead. So each kick is now held to its own landing:

| It lands going on at | Must still be going after | And run on at least |
|---|---|---|
| 2.8 m/s (a dab of 8 m) | 0.45 s | 0.6 m |
| 3.9 m/s (a floater of 40 m) | 0.6 s | 1.2 m |
| 6.6 m/s (Akermanis's, on film) and anything faster | 1.05 s | 3.5 m |

That is pace / 6.3 and pace squared / 12.6, with nothing faster held to more than the one landing measured on film. Akermanis's
ball lost only 3.4 m/s a second, so a real one goes on longer than this, never shorter. Ours do: 2.0 s, 2.9 s and 2.1 s or more.

How soft must its stop be? A quarter of a second before it is still it may go no faster than 6.3 m/s a second takes off it in
that time, 1.6 m/s, after every kick and spill. The test used to let a ball land off its last hop and lie there, so it passed
the dead stop above.

## Into his hands

A mark that is not contested and tops out under 9 m is taken on the chest. The kick was still aimed over his head (2.4 m up), so in its
last three pictures it was pulled down a metre into his hands and went from 13 to 32 m/s; the old match view did the same. It is now
aimed at his chest (1.3 m) and only what his hands are out by is made up: it comes in at 15 to 18 m/s.

## At the fence

The ball comes back off the ring of signs, which stands a metre in front of the fence at every ground (`GroundModels.signs_r`,
the traced fence where there is one). Over their top (0.9 m) there is
a gap about a metre wide and then the fence, 1.1 m high at the SCG with the front row's floor 1.4 m up behind it. A ball in there
comes back off the fence and bounces about until it stops or is back over the signs. One higher than the front row's floor is the
crowd's: whoever it comes down to takes it on his chest or in front of him and it drops into his lap, down between his thighs as far
as a ball goes on each of the eight bodies (`Oval3DCrowd.LAPS`). The people are the ones drawn on the ground's own seats
(`GroundModels.who_sits`); at the SCG 116 of 120 shots end in a lap and 4 on a step between
the seats. It used to stop dead the moment it came down behind the signs, out of sight of everything but the close camera, and
then it went through the front row and the step under them (the critic of the films, 24 December), and then it hung over their laps
(the critic, 25 December).
The match does not leave for the kick-in until the shot has come down.

## A shot at goal

The director on a shot of ours that dropped on the line and stopped, 24 December: "the ball wouldnt land on the line like that, it
would well clear the line, if it stopped like that it would have bounced through". Real ones, measured against the 2.65 m padding on
the goal posts as they cross the line:

| Shot | Up as it crosses the line |
|---|---|
| Draper | 4.5 m |
| Melbourne v Brisbane | 5.0 m |
| Essendon v Bulldogs | 5.2 m |
| Harvey | 6 to 7 m |

All four go over the fence, set shots and shots on the run alike. So every shot of ours leaves at 38 degrees and comes down 7.5 m
past the line, or 2 m past the fence where that is within 8 m of the line (`BallPath.shot_past`). It used to come down 3 m past the
line, and then 7.5 m at every ground: our traced fences stand about 7 m back, so at 33 of the 35 grounds nearly every shot fell just
short of clearing the fence and rattled about unseen in the gap behind the signs. Of 60 shots from 22 to 47 m, up to 9 m wide, all
60 now go into the crowd at each of those 33. At the MCG 58, and at Marvel all 60, land on the grass, hop about 1.1 m (Marvel 1.8) and run for 3 s.

| Ours, from | Up as it crosses the line, fence near (SCG) | with room (MCG) | In the air to there |
|---|---|---|---|
| 15 m | 5.5 m | 4.8 m | 1.2 to 1.3 s |
| 25 m | 6.9 m | 5.8 m | 1.7 to 1.8 s |
| 35 m | 8.0 m | 6.7 m | 2.1 to 2.2 s |
| 45 m | 9.0 m | 7.5 m | 2.5 to 2.6 s |
| 50 m | 9.5 m | 7.9 m | 2.7 to 2.8 s |

Where the fence is near, the long ones cross the line 1 to 2.5 m higher than the four on film: a ball 5 m up there at this angle
comes down in front of a fence 7 m back. How far back the real fences in those four stand was not measured.

A man without the leg for it drops it short, and it bounces through: it must get 2 m past the line and cross within 0.8 m of
where it was aimed, or it is brought down a metre further on.

## Picked up

A man running at a loose ball had it once he was within 1.4 m, or within 3 m if he had been running for 1.5 s, and it flew to his
hands from there: 2.6 m on the film of a low kick. Now it goes its own way until it is an arm's length (0.7 m) from him, and comes
round him to his hands if it catches him from behind. He does not bend for a low one yet: that needs its own footage.

A ball that bounces off to a side showed two ways it still flew to him, both mended on 25 December. A man there early, standing
on its way, was taken for one who was stuck, and had it from 1.3 to 2.4 m off (5 kicks in 36). And a man running at one lying
still could start a filmed pull-up that ends 1.1 to 1.9 m wide of it (4 in 39): now he plays that only when it ends within his
reach. In 78 staged pick-ups since, he has it from 0.5 to 0.8 m. He may be there early and wait: the director, 25 December: "It's ok if
someone arrives early, it just means the kicker didn't kick it hard enough. It invites a defender to come and disrupt the mark".

## Filming it

How a ball lands turns on which end is down, and that on centimetres and hundredths of a second: the same kick stepped another way (without
the picture drawn, or without waiting for each frame) lands on another end and bounces another way. Pick the kick to film by running it as
`film_ball_flight.gd` does. Of 41 long high kicks run that way (24 December), 3.6 s in the air:

| | Middle | Half of them | "missed" (to 28.3, -4) |
|---|---|---|---|
| Lands going on at | 5.0 m/s | 3.1 to 5.8 | 3.8 |
| Turning then | 42 rad/s | 27 to 52 | 27 |
| First hop | 1.6 m | 1.1 to 2.2 | 2.1 |
| Second hop, going on at | 1.3 m, 1.3 m/s | 0.9 to 1.7, 0.6 to 1.6 | 1.4 m, 0.9 m/s |
| Third hop, going on at | 0.5 m, 0.8 m/s | 0.3 to 0.8, 0.3 to 1.4 | 0.5 m, 1.4 m/s |
| Runs on in all | 5.9 m | 4.2 to 7.1 | 6.7 |

The one filmed is the one with every figure in the middle half. By the third hop a high ball is out of pace, and it often bobs up nearly on
the spot, hardly turning (51 of 90 third hops in 132 kicks: under 0.8 m/s and 8 rad/s). The touch before it does that by itself: the end that comes
down in front digs in and turns what pace and turning it has left into height. Three rules that kept more of its pace or its turning were tried and
taken out: they left most of those hops as they were, and two of them sent a grubber 20 m on instead of 16. No real third hop has been measured.

The side view stands inside the fence: a kick at goal filmed from its usual distance was hidden behind a grandstand.
A shot at goal's close view stands beside the goals and behind their line (`--close 78.8,2.4,-15` at the SCG), or the padded posts hide where
the ball lands. The match's own camera has the ball in its picture all the way, a few dots across: ring it there or it can't be found.

At 30 pictures a second and the match's pace (1.65 times real) a ball turning at 26 rad/s goes round 82 degrees between pictures.
An oval is the same both ends, so every second picture looks alike and a tumbling ball seems to slide on its side. Film it at 60.

The old match view held a kick up until the next man could reach it, to three times its usual time. Staged with that man far away it
flew 41 m high, which no kick in the recorded match did (45 m kicks: 5.8 m typical, 17.5 m the most). A "before" film needs him near,
or a kick he has no part in: a shot at goal.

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

That last one is not what a low kick looks like. Of the film of it the director said: "the "low kick" is more of a grubber, a
shank" (25 December). It leaves the boot at 5 to 8 degrees and is on the grass after 7 to 16 m, and only a man with a tackler on
him and nobody free hits one. A low pass to a man leading leaves at 16 to 23 degrees (15 to 30 m) and gets to him on the full.

The match view plays these for a kick the match has already chosen (`MatchDirector._kick_goes`). Choosing the kick is the
brain's, and still to be built there.
