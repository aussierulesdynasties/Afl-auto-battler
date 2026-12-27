# The 3D view 1.0 release

_Started 2026-11-22 by the thread "Plan and track the 3D 1.0 release". Kept current as 3D work lands;
the project page "3D 1.0 Release Plan" (https://claude.ai/artifact/TMwVqWbwzX9xdTgrass7jv) shows the same list._

## The bar

The director, 2026-11-22: "i dont want to push 3D to itch until we have everything: grounds,
animations, players, presentation (camera angles etc)". No partial release, and no stand-ins
(project rule: "never a shortcut, never a placeholder, never 'good enough'").

An item is **passed** only when all of these hold:

1. It is on main.
2. Its owner has checked it against the real thing (Google Earth, real photos, real footage, real
   recordings) and fixed what it found (rule: art is checked before the director sees it).
3. It runs on a phone at Low, Medium and High inside the budget below.
4. The director has looked at it and passed it. For a ground that is his fly-through in the ground
   inspector, his fault list fixed, and his approval.
   Before he sees a finished ground it also passes an independent review and a Gemini audit with an
   audit pack (director, 2026-11-28).

Nothing below is passed yet. On 2026-11-22 no ground has his approval (the Stadium DONE List holds
no reviews), and the MetaHuman footballer is not yet in a match on main.

Review packs and the director's reviews (via Gemini) live in GitHub issues titled `[Review] <topic>` (from 28 Nov: #2341 faces, #2342 speccy, #2343 Optus shade, #2344 ratings, #2345 Marvel, #2346 Legacy grounds, #2347 backdrop, #2348 event cards, #2349 running); the latest `## Director Review` comment on each is the ruling.

**Google Earth is cleared and in use** for checking grounds against the real thing (director, 29 Nov 09:11Z, logged in DECISIONS.md).

How this page relates to the others: [3D_VIEW_PLAN.md](3D_VIEW_PLAN.md) stays the plan and its
rulings; this page is the release checklist built from it; `docs/TODO.md` rows 197, 198, 201, 202,
203 and 207 hold execution detail.

## What changed around 3D since 23 Nov

- **Where ground models live.** Main's history was rewritten on 26 Nov (#2199) and the ground models moved to the private
  asset repo `gabebartolo-spec/ard-asset-pipeline`, pinned by `tools/ground_assets.lock`. A ground's work counts only once
  its models are published there and the lock is pinned on main: merged code alone does not change what a match shows.
  The lock has changed twice since (#2199; #2232 for the Legacy era surroundings). Bellerive round 7 (#2272) and Norwood's
  Google Earth fixes (#2274) are published; Marvel rounds 13 to 16 (#2276, #2283, #2289, #2293, #2297) are published.
- **CI.** The merge queue and the PC runners are gone: every check runs on GitHub's runners. There is no open-PR cap, and
  every green PR is merged straight away (CLAUDE.md, the director, 27 Nov).
- **The game around the match.** The director's own work since 23 Nov: the 18-attribute player rating rebuild (#2239,
  #2240, #2242), the relationship overhaul (#2226, #2233, #2234, #2259), UI batches 1 to 5 with light mode
  removed (dark only), and match engine fixes (#2210, #2211, #2225). None of it changes a 3D row's state, but the
  rating rebuild changes the numbers the 3D match plays from (see the risks below).

## Open risks

- **The movement and shape figures predate the rating rebuild.** The feet-planted figure (skating 59% of steps to 11%,
  #2009) and the team-shape harness (#1977) were measured before the sim moved onto 18 attributes on 27 Nov. They need
  measuring again before anything leans on them.
- **Team strength may be badly spread.** One test season after the rating rebuild had Fremantle going 23-0. That is one
  hint, not a measurement; it affects what the 3D match shows week to week. Balance is the director's call: it gets
  reported with numbers from the balance harness, not retuned here.

## Scope

- **All 37 grounds** (the director, 2026-11-22, on the decision card: "Yes, all 37 grounds"). Every
  ground a match can be played at, career or Legacy mode, is finished to the standard before 1.0.
  13 of them a 2026 career plays at (the 11 club homes and the two Gather Round grounds); the other
  24 only Legacy mode reaches. The career 13 go first because a new player meets them first.
- **The itch builds carry no 3D (from build 1.0.22, now numbered 0.1.35, 2026-11-27).** The three itch presets carry the `no_3d` feature and none of the 3D files, so the bar above holds on itch (docs/ITCH_BUILDS.md, "No 3D on itch until 3D 1.0"). The rest of this point describes a build with 3D (the `Android with 3D` preset). **Android and Windows carry 3D; the web build has the players but not the grounds.** Since #2060 (2026-11-25) every build carries the ground models and the 3D players. The phone app is one offline APK of 913 MB holding every stadium (the director: "Keep it offline, one big APK", with a 4 GB ceiling; "later we will try to get it smaller"). Real stadiums in a browser would need 2.1-2.3 GB of memory and a host other than itch (200 MB per file), so the web build plays 3D on the flat oval. Detail: [ITCH_BUILDS.md](ITCH_BUILDS.md).
- Off the match (awards night, media room, farewell, warm-up scenes from the asset plan): not in
  1.0 (my call). The vignettes stay as they are; the banner run-through is the one pre-match 3D
  scene in it.

## 1. Grounds

Each ground: model to the [MCG standard](MCG_STANDARD.md) (modelled detail, no painted-on
geometry, real seat colours, seat rule), real surroundings copied from Google Earth (no generic
OSM blocks), turf cut, live screen, crowd seated on its seats, night towers from its own lamps,
the machine pre-inspection clean, then his fly-through.

Order (director, 2026-11-27): one ground at a time, Marvel, MCG, Optus, GMHBA, Gabba, Adelaide,
People First, Engie, Macquarie Point, SCG, Manuka. Marvel is current. At each ground the real gates
are built first, then the fan's-eye pre-game shot at a real gate (2026-11-28). Rulings and their
status: the project decision log.

Threads for grounds not yet at their turn were closed on 28 Nov; each one's open items are saved in project files
(mcg/OPEN_ITEMS.md, grounds/adelaide/HOLD_2026-11-28.md, gabba-faults-2026-11-27/DEFECTS.md, bellerive-rebuild/r8-defects.md,
orbit/<ground>/DEFECTS.md, orbit/SURROUNDINGS_OPEN_ITEMS_2026-11-28.md) and are picked up when that ground's turn comes.

### The 13 a 2026 career plays at

| Ground | State 2026-11-22 | PR | Owner |
|---|---|---|---|
| MCG | Now the ground being finished (from 30 Nov, after Marvel): first pass merged and published, in matches (#2412, 1 Dec): all 7 gates with their real names, canopies, pillars and roundels, ticket booths at Gates 4 to 7, and paved plazas on the real land that close the sky gap under the Great Southern Stand, south-east terraces and steps, south roof trusses teal from photos; still to do: Ponsford statue, Pryor sculpture, MCC crests, William Barak Bridge, the Great Southern Stand's colour, the rest of the roof colours, the bottom seat tier (blue in the photos, still pale), the PC check and the review pack. Merged 9 Dec: the south roof trusses' steel toned down to match the photos (#2632), the seats pale grey-blue like the real empty seats with the Members' green rows kept, and the south-west scoreboard's back standing upright as in Google Earth (#2635). Merged 14 Dec: the Warne Stand roof's underside, lamp gantry and front edge to the director's photo (#2671); the Ponsford and Olympic stands' seats, the Warne Stand's navy front and the seats under the roofs (#2663); the big screen's clock line as on the real MCG screen (#2715). Merged 18 Dec with his look approval ("Put the finished MCC into the game", #2719): the MCC rebuilt again to his own written description (four bays, level 2 glass doors, level 4 stairs to his chosen sketch, darker teal seats), plus the roofs, stands, his fly-around fixes and the light builder's code. The MCC (north-west stand) rebuilt from the director's photo and approved by him (11 Dec, "render is looking amazing... its 99% finished", #2652): levels, drums with working stairs, two-tone seat tiers, glass storeys, lounges lit at night, the L1 walkway; about 1,300 seats that broke the seat rule taken out (two back rows wait for the roof edge to be raised). Rebuilt to the standard (#1987 merged); the last 405 seats under the tiers removed (#2027, merged); Yarra Park from OSM; horizon past 2 km empty. 24 Dec: the director flew through it ("excellent work its looking great just clean up what i noted"); his five spots finished beside real photos and merged with his look approval (#2804, "Yes, land it"): the Shane Warne Stand as rebuilt since Dec 2025, the end walls beside both big screens, the gates, and real surroundings from the air (Melbourne Park, AAMI Park, Richmond, Jolimont, Yarra Park's trees) | #2027 #2804 | Make the MCG look like the real MCG (closed); seats: Fix the shared seat generator |
| Marvel Stadium | On main through #2072 (2026-11-25): true bearing, instanced seats, shut roof, Docklands; rounds 13 to 17f published and in matches (#2276, #2283, #2289, #2293, #2297, #2299, #2303, #2313, 2026-11-27/28): the director's three faults fixed, the south podium, raised plaza and Bourke Street footbridge, Gate 9 and the harbour side from his photos, real trees, the street wall; its horizon from real council building heights (#2307), published in matches with the far land and one water colour across the harbour (#2309, #2312); round 18 approved by the director and merged, models published and in matches (#2355, 29 Nov, review #2345): Stadium Square rebuilt from 2024 photos and the towers, the director's walk-in MARVEL STADIUM board restored, and the shut roof no longer near black from above; round 19 approved by the director, merged and published (#2369, 29 Nov): Gates 1, 4, 5, 6, 8 and 9 and the South-West Steps rebuilt from 2025 photos, Street View and Google Earth, end screens and the removed Central Pier checked as modelled; the finishing pass (29 Nov, review #2345): the NAB flicker checked gone frame by frame, the textures packed onto shared sheets (about 300 meshes to 75), the MARVEL seat lettering red matched to photos, the shut roof's trusses lit from above, the after-lap aerial film side by side with 27 Nov; approved and merged with the director's picks (#2388, 29 Nov): matches on the real 159.5 x 128.8 m field (was 168.9 x 139.9 m; results unchanged), the pre-game shot from Stadium Square under the MARVEL STADIUM sign (his Camera 1), the 7 m hole south of the deck filled, and the walk-in board removed for good ("he never asked for it there"); a reviewed set of backdrop fixes (lighter far horizon, roads, harbour join, far trees) passed its final PC check, was approved and merged (#2329, 28 Nov). The circle where the two ground maps meet is fixed at Marvel, MCG, Adelaide and Geelong, with Marvel's 1 to 1.6 km ring (Melbourne Star, Crown, buildings, bridges) rebuilt; approved and merged (#2359, 29 Nov, review #2347); round 17c to 17f adds the shut-roof light, tiered pines, Harbour Esplanade, the street wall, Bolte Bridge and the real gates (#2296, #2313); the Gate 7 bolt sculpture is built (#2317) but not yet published. Director, 29 Nov: "get marvel 100% complete", then the MCG, then Optus. Still open at Marvel (OPEN_ITEMS.md, D6): close-in sign faults (edge dashes, a dark underside, letter-edge specks) and the facade glazing; the director chose to fix them first, then start the MCG (29 Nov); the fix is built (the dashes came from the game squashing the model's corner points; the letters rebuilt from the logo's outlines; the glass frames measured off the real photo) and approved and merged (#2400, 30 Nov): import compression turned off for the sign and gates models, so no hairline gaps. Also open: supporters for the pre-game shot (nobody stands outside the ground yet); the navy face west of Gate 7 built from the director's 2019 street shots, with dusk windows, Gate 4's deck to NAB's glass, the pink plaza and the NewQuay marina, merged (#2432, 1 Dec) and the whole-ground PC colour check (roof rail seam, seats under the roof). Harbour plazas as in the Nov 2025 aerial merged and published (#2601, 7 Dec): the cow and its tree on the south plaza with its paving, lawn, ferry shed and jetties, water under it, and the north plaza's own paving. Wet paving and Stadium Square glass reflections built at the director's ask (8 Dec, "build the reflection pass") approved by him ("Looks right, merge") and merged (#2603, 8 Dec); the sign's stepped letter edges closed 9 Dec: smooth in the game on High and Medium, only the check tool drew them without smoothing (it now smooths as High); lighting fixes merged 9 Dec with his look approved ("yep looks good test away", #2631): windows glow more at dusk, wet days read as grey overcast instead of blue, and the roof trusses no longer light up cream at night) | #2011 (landed in #2072) #2216 | Make Marvel Stadium look real |
| Adelaide Oval | On main through #2072: arches with ivy, the main entrance rebuilt, his 11 faults fixed. Held until its turn (sixth): real gates, pre-game view and orbit audit, fault list, one fix pass, review (28 Nov) | #2010 #2015 (landed in #2072) | Fix Adelaide Oval's saved faults |
| Optus Stadium | Roof, bronze facade, surrounds on main (#1993); the bowl's shape still has to match Google Earth. Its 23 Nov roof-shade colour numbers were withdrawn on 28 Nov (they measured truss steel, not shade). Being rebuilt to the MCC standard from photos: stands, roof by day and roof at night up for the director's look (open PR #2655, 11 Dec) | #1993 | Make Optus Stadium look real |
| SCG | On main through #2072 (WIP): roofs rebuilt on Google Earth measurements, Moore Park, Allianz. Thread closed | #2017 (landed in #2072) | Make the SCG look real (closed) |
| The Gabba | On main through #2072: modelled steel and roof, real seat colours, Woolloongabba. Thread closed | #2020 (landed in #2072) | Make the Gabba look real (closed) |
| GMHBA Stadium | On main (#2016, 2026-11-25): Selwood Stand roof, solar roof, north and east walls, seats no longer black, Kardinia Park. Thread closed | #2016 | Make GMHBA Stadium look real (closed) |
| People First Stadium | On main (#2019, WIP): finned walls, bronze podium, scoreboard lattice, Carrara; work continues | #2019 | Make People First Stadium look real |
| ENGIE Stadium | On main (#2037, 2026-11-24): outline fitted to Google Earth, Olympic Park surroundings. Thread closed | #2037 | Make Engie Stadium look real (closed) |
| Bellerive Oval | On main through #2072: facades, 3D seats, Hobart backdrop; round 7 published and in matches (#2218, #2272, 2026-11-27: one pass over the PC round 6 defect list, roofs, concourse, east bank, nets, houses); PC colour rounds continue | #2018 (landed in #2072) #2218 | Make Bellerive Oval look real |
| Manuka Oval | On main (#2035, 2026-11-25): stands, seats, scoreboard, towers, the town and Canberra to 30 km. Thread closed | #2035 | Make Manuka Oval look real (closed) |
| Norwood Oval | On main: rebuild through #2072, then the north and south frontages modelled house by house on the measured land and towers to the published 34 m (#2145), its real boundary line (#2148), and ground cover, trees, school, church and windows against Google Earth (#2214, published by #2274 on 2026-11-27) | #2042 #2145 #2214 | Make Norwood Oval look real |
| Barossa Park | On main (#2041): own land, gums, far ranges, second oval. Thread closed | #2041 | Make Barossa Park look real (closed) |

### The 24 Legacy-mode grounds

On main: York Park (through #2072, thread closed), Mars Stadium (#2036, in matches), Cazaly's Stadium (#2034, ready for his review), Traeger Park (through #2072), Blacktown (#2048, the audit pass #2084 and the PC-check fixes #2150; work continues). Each has its own "Make ... look real" thread.
The MCG of each era for Legacy matches: research and measurements on main (#2052, docs/MCG_ERAS.md); no era model is built yet and none is wired to a season. Thread closed 28 Nov; open items saved for the MCG's turn.

**Owner since 2026-11-23: "Build Legacy mode's old grounds"** for the other 19: Waverley Park, Windy Hill, Moorabbin Oval, Ikon Park, Whitten Oval, Football Park, Subiaco Oval, WACA, North Hobart Oval, Bruce Stadium, Riverway Stadium, Sky Stadium, Jiangwan Stadium, Hands Oval, Summit Park, Macquarie Point Stadium, Accor Stadium, Marrara Oval and Victoria Park. Measurements for all 19 on main (#2217, 2026-11-27), including Subiaco's roofs from solved photos and shadows; Macquarie Point has no stadium in the 2026 imagery. The surroundings of Moorabbin, Windy Hill, Ikon Park, Whitten Oval, North Hobart and the WACA are in their era from Google Earth's 2000-2005 frames, with towers built since dropped (#2232, WIP). The WACA's 1990s scoreboard is moved to where the aerials show it, behind the east terrace and facing west, with the south-east tower beside it (director's choice, 28 Nov); approved by the director and merged, model published and in matches (#2333, 28 Nov, review #2346). The Hands Oval and Summit Park boundary fences moved onto the real grass edge; approved, merged and in matches (#2356, 29 Nov). A stand heights page for the Legacy grounds is merged (#2373, 29 Nov). It finds Sky Stadium's roof 6-8 m too high, Hands Oval's grandstand 4-5 m and its towers about 7 m too low, Accor 2-4.5 m too high, North Hobart's north-east stand 2-3 m too low and Riverway's grandstand 1-2.5 m too high; the three worst are now fixed, merged and in matches (#2385, 29 Nov): Sky Stadium's roof on the laser survey with its masts and corporate boxes, Hands Oval's grandstand and towers, and Riverway's grandstand; Accor and North Hobart are not yet changed. No other ground model rebuilt yet.

### Across every ground

| Item | State | Owner |
|---|---|---|
| Real surroundings per ground | On main as WIP, not shippable (#2023, 2026-11-26): every match ground draws its surroundings from OSM and Overture on the measured land; houses are boxes with roofs and about half the building heights are still guesses. Grounds whose own thread copies Google Earth (Gabba, Bellerive, Norwood and the rebuilt ones) draw their own. Never shown to the director as finished | Build real surroundings for each ground; each ground's thread |
| Crowd on every ground's seats | Seated on any ground with seat files; 19 grounds had none (pre-inspection, 2026-11-21) | Each ground's thread (seat rule) |
| Live big screens | Built (#1947); 11 grounds have no screen face in their model | Each ground's thread |
| Night lights from each ground's own towers | On main (#1996, 2026-11-25): night towers and the real sun over every ground; the beams now light the field and the players, with spill on the stadium and the land round it (#2146, 2026-11-26). The Optus shade colour it was tuned toward was withdrawn on 28 Nov; the director accepted the re-measure with no retune of the lighting (#2343); shadows about 1.5 times too light are logged for Optus's turn. Light for every time of day and weather merged (#2412, 1 Dec, Marvel first, every ground): five times of day, the sun follows the clock (golden at dusk, towers on as the light goes), rain wets the paving, Marvel's shut roof lit by its own lamps and rain always shuts it; night follow-ups merged (#2418, #2421, 1 Dec): lit office windows from dusk, the city's glow, Marvel's rim lamps kept off its outer walls, the shut bowl steady at every hour, the rain sky grey-brown | Light matches like the real grounds |
| Turf cut and colour | Per-ground mowing and broadcast colour (#2014) on main | Make the turf colour look like TV |

## 2. Players

| Item | State 2026-11-22 | PR | Owner |
|---|---|---|---|
| MetaHuman body in every match | On main (2026-11-23) | #1976 | Improve the players' on-field look |
| Builds by height and weight | Ruled (2.97, 2.98); on main with #1976 | #1976 | as above |
| Far detail levels and edge smoothing for players | On main (#2054): MCG High 7.1 to 2.4 M triangles, Low 6.2 to 1.6 M; video memory about 1.03-1.11 GB | #2054 | Keep stadiums smooth on phones |
| Faces: every one of the 762 real players from his portrait, automatically | Route changed 28 Nov (director: "we have moved on to facebuilder", decision log): heads built with KeenTools FaceBuilder from each player's photos. First trial is Marcus Bontempelli: head and hair (build g34) posted for review on #2341, 28 Nov; the director says one player is taking too long ("not a feasible workflow for 800+ players"), so on 29 Nov he chose a hair style library: 10 to 15 base styles built once, each player gets the closest with his own colour (plan for Gemini on #2341). Proof test 29 Nov on Will Darcy and Harvey Langford: the whole local chain runs with no hand steps, about 2 minutes a player, and the faces carry into Godot well; but the strand hair is 1.4 to 2.6 million triangles (55-99 MB), far too heavy for a phone, and reads greyer in Godot, so it is not ready for the 800-player batch (#2341). Later on 29 Nov: home-made hair cards and a photo shell both failed; the plan now recommends Epic's MetaHuman card grooms fitted per head, with a lit hair material, plus a cheek fix that pins the head's outline in the side views (8.3 mm out on Langford); two heads to be judged by the director before any batch. The batch of 175 heads is stopped, and the director has handed the faces proof on the PC to Gemini (29 Nov 17:12Z). The MetaHuman Darcy route is stopped (round 6 recorded, #2341). Not in a match yet; how 44 different heads load in a match and what they cost on a phone is not designed | | Build player heads in FaceBuilder |
| Hair for real players | Custom per player, shaped in Blender to the photos; Epic's grooms kept where a style matches (director, 28 Nov). Changed 29 Nov to a style library of 10 to 15 base cuts, closest cut per player, colour from his photo; four scalp shapes made | | Build player heads in FaceBuilder |
| Club Forge hair (20 cuts) | Refitted to MetaHuman, trimmed to 20; on main | #1976 | as #1976 |
| Guernseys, all 18 clubs and clash, on the MetaHuman body | On main (#2038, 2026-11-24). Thread closed. Both kit atlases now import at half size, 4096 x 2560 (#2165): the four compressed files go from about 224 MB to 56 MB, and at the ruck close-up the guernseys look the same. Collars cleaned (#2431, 1 Dec): no pale triangles at the neck, rounded shoulder corners, checked on all 20 clubs. The director's guernsey faults (1 Dec) are row 218 with a four-step plan: picture repaints merged (#2435: Collingwood fleck, Bulldogs back band, West Coast sliver, edge fill); the rest merged at the director's ask and row 218 closed (#2767, 22 Dec): edge-distance pictures so stripes and logos stay sharp, every club's body re-cut along one smooth armhole and neck line, even collar and armhole bindings, soft folds, an inside seen up a raised arm, the shoulder strap and upper-arm line gone, and Fremantle's and St Kilda's 2026 away designs redrawn from photos. Guernseys brought in at the waist so players no longer look fat (#2769, 22 Dec); with the arms up, armholes, necks and shoulder straps now stay smooth (#2782, 23 Dec) | #2038 #2165 | Check club guernseys on MetaHuman players (closed) |
| Boots and beards on the 3D player | Director 7 Dec: "Boots now, beards wait": boots go on the 3D player now; beards wait with the heads. Nothing built yet (docs/TODO.md 6.Q4) | | **Nobody yet** |
| Umpires: field, boundary, goal | Field umpire look passed (2.75); boundary and goal umpires on main | #2043 | Add boundary and goal umpires and trainers |
| Trainers and runners (injuries, breaks) | On main | #2043 | Add boundary and goal umpires and trainers |

## 3. Animations

| Item | State 2026-11-22 | Owner |
|---|---|---|
| Pipeline: licence-checked motion sources, retarget onto MetaHuman, contact pass, play in a match | Started 2026-11-22 (groundwork allowed: "lay some groundwork at minimum") | Make player animations look like real AFL |
| Licence of the clips we already ship (GASP, Mixamo crowd, his Rokoko captures) | Being read source by source in the same thread. Must be settled before anything ships | Make player animations look like real AFL |
| Getting around: walk, jog, run, sprint, backpedal, side-step, starts, stops, turns | Run, carry, stand from mocap; feet planted (#2009). Walk, backpedal (slow and quick) and side-step (step and run, each way) from the Mobility 27B Pro pack (23 Dec; 100STYLE before), picked by pace and by which way he moves against the ball: about a fifth of match time, which was a slow-motion jog (27 Nov). Sprint merged and in matches (#2337, 3 Dec: fitted, less foot sliding on three matches, checks green; posture approved with a true off-the-ball chaser, match tests with the new top speeds posted, #2349; a reference take waits on the director exporting it from Rokoko Studio), and a slow jog between walk and run. The 30 Mobility Pro starts, stops and turns are baked with feet planted and used in play (#2535, 5 Dec; clips pinned in the private assets repo); a move ends when the play shifts his target by more than 1 m, he goes down or he reaches the ball | Make player animations look like real AFL |
| The ball: kicks, set shot routine, handball, ground balls, marks, pack marks, smother, spoil, kick-in | Partly covered (asset plan: 123 clips); set shot routine and kick-in missing (pack mark added 26 Dec, #2827) (a diving smother added 25 Dec, #2821); kick, handball and mark clips open (#2040). Two clips from the director's Rokoko mocap merged at his ask (#2764, 21 Dec): a short drop punt for standing kicks under 25 m and a standing handball; and a set shot snap from either pocket, by his kicking foot, read off his footage (22 Dec); not yet seen in a match (no match plays until the brain does). A drop punt on the run from film of a real kick, both feet, merged with the director's look approval (#2774, 22 Dec: "Yes, merge it"); every kick, handball and mark now meets the ball on time. A kick straight after a mark now starts on time (#2775, 22 Dec). A set shot snap from the pocket, off either foot, with a goal replay that shows the run-up, merged (#2779, 22 Dec); the set shot routine itself is still to come. Merged 23 Dec, each clip approved by the director: seven clips (lead mark, don't argue, Pickett's speccy, jogging handball, chase-down, ruck contest, mark and drop punt; #2783), the pack's own walk and run loops with no hitch at the join and no knee snap backing off, the mark-turn-handball, and a second chase-down (#2785). Only the chase-down and the mark-turn-handball play in matches yet; the rest wait for the animation picker. Also merged 23 Dec: running with the ball in both hands (#2772), men near each other keeping their own movement with the ball staying in a touched man's hands (#2786), and Isaac Heeney's speccy over a man's shoulder, approved "Yes, put it in" (#2788; waits for the animation picker). 24 Dec: the sling (#2791), swing (#2792) and drag (#2793) tackles, both men, on every player, all approved "All three" (wait for the animation picker). Two men in the air, one tapping the ball on, on every player (#2800, 24 Dec). Letting a tapped ball bounce then taking it (#2799) was closed unmerged. A kick or handball on the run no longer throws his body (#2806, 24 Dec). In the 3D match the ball now flies, bounces and rolls like a real one (#2807, 25 Dec). A kick nobody marks now bounces off to one side, and every drop punt turns a little crooked in the air (#2815, 25 Dec). Jeremy Howe's 2012 Mark of the Year, knee on a man's shoulder, is on every player (#2814, 25 Dec; waits for the animation picker). Four pick-ups off footage are on every player: one-hand scoop, running on to it, a fumble regathered, and a tap-on overhead (#2818, 25 Dec). Four more off footage on every player: a diving smother, Eddie Betts' 2015 goal, waiting at a contest, and watching a high ball in (#2821, 25 Dec). The older kick and injury clips now play as filmed, with no dropped movement keys (#2823, 26 Dec). A ruck contest at a ball-up, won off the fingertips, is on every player (#2826, 26 Dec). Farmer's four-man pack mark is on every player (#2827, 26 Dec). Open: every clip file loading (#2773) | Make player animations look like real AFL |
| Contests: tackles, bumps, ruck, stoppage jostle, getting up | Tackles (12), ruck jump, get-ups; ruck contest clips and real body collisions in the match (#2535, 5 Dec); no stoppage set-up or pressure clips. Playing the tackles from the players' own decisions was tried and stopped by the director on 5 Dec ("just stop"): the men are not yet chased or run down before a tackle, so any next step goes to him first (row 198). 2026-12-23: the don't argue, palm to chest, both men, made off real footage (director: "Looks right" to its film): `fend_off_01`, on every player; nothing in a match plays it yet, and the defender has no landing | Make player animations look like real AFL |
| Speccies (high marks) | Parked by the director (28 Nov, #2342): Kozzy v5 and the Heeney clip both stopped; a survey of motion-capture tools and their tests is recorded there, with where every file lives. The match view's Tripo head lookup is removed (director: "we arent going to use those heads. remove the function and move on", #2381, 29 Nov). 2026-12-06: a new two-man speccy test was made from an AI video read with GEM-X and put on the MetaHuman player; the director liked the film ("looks great, good job"). Not in the game; files and how to film it: [3D_INVENTORY.md](3D_INVENTORY.md), Animation. 2026-12-23: Kysaiah Pickett's speccy made off the real footage (director: "i want this speccy by kozzy", then "Looks right" to its film): `speccy_back`, both men, on every player | One clip in the game's files; nothing in a match plays it yet |
| Umpire signals (free, 50, play on, goal and behind flags), throw-in throw | None: only the bounce clip exists | Make player animations look like real AFL (test clips) |
| Injuries: down, trainers, helped off | On main as WIP (#2227, 2026-11-27): concussion goes down face first, a knee writhes, knee and ankle helped off between two trainers; interchanges jog off and run on; the free's umpire stands off the mark. Not yet checked by him | Make player animations look like real AFL (test clips) |
| After a goal: celebration, dejection | A few gestures only | **Nobody yet** (follows the pipeline) |
| Interchange jog off and run on; free's umpire off the mark; far tackles run in | On main (#2025, WIP) | Make free kicks and tackles read like TV (closed) |
| The team plays real football (row 201: shape per phase, coach's calls visible) | Harness built; gaps 6-8 fixed (#1977); the director's "numbers and your watch" check not done. A footballing brain for every player is specced and planned (#2551, 5 Dec; director: "i want a spatial sim"): rows 230-233 build it in four steps, starting with what each position does in each phase, then measuring it against real AFL, then the centre ball-up, then every match. Step 1 merged (#2611, 8 Dec): what each player does by position and phase is written down with a source on every line, and a loader refuses anything unsourced; nothing moves on the field yet. Step 2 merged (#2613, 8 Dec): the balance harness can now read where every player stood and mark their behaviour against real AFL (time on the ball, pressure, team shape, top speeds), each figure sourced; nothing to measure until the brain plays. Step 3, the centre ball-up: its numbers sheet merged (#2617, #2619, 9 Dec): every number from the throw to the first clearance kick, each with its source, including the director's answers of 9 Dec. First code merged (#2623, 9 Dec): the ground, the ball's flight, bounce and roll, one player's running and the legal setup of all 36 men (200 of 200 seeded setups legal at Norwood; the MCG and Bellerive wait for their boundaries to be traced). The director's 11 Dec answers built (#2641, #2644, #2646): the MCG on its published 160 x 141 m (400 of 400 setups legal at the MCG and Marvel), high half-forwards on the flanks, real ball-up timings, each new player's own hand (about 1 in 10 left-handed), backs an arm's reach goal side of their man, the 0.7 s reaction counted from what happened, bodies moving in 1/40 s steps. Step B merged (#2648, 10 Dec): the match world that holds all 36 men and the ball and runs in 1/40 s steps, what each man can see, a position log the behaviour probe reads back, and a picture from above in the game's own discs. Step C1 merged (#2662, 11 Dec): the two rucks contest the umpire's throw: the throw's flight, each ruck's run-in, jump and reach (height plus his Ruck rating), the first hand to the falling ball wins the tap, a dead heat or a miss sends it loose, no dice. The centre ball-up rebuilt around each player's DNA merged (#2798, 24 Dec; director: "Build it"), taking over the held draft #2666: every man at the ball-up chooses for himself by his DNA; nothing changes in a season until every match runs on the brain. A tap now finds the mid by the ruck's skill (#2802, 24 Dec). The ball now bounces off the end that lands and never gains by it (#2805, 24 Dec). Step 4 (row 233, every match) to come. The old dice engine was removed at the director's order (#2640, 10 Dec: "remove the dice from the game now"): no match can be played, so the 3D view shows no match, until the brain plays every match | Fix football proof gap list (review ready) |

## 4. Presentation

| Item | State 2026-11-22 | PR | Owner |
|---|---|---|---|
| Main camera like AFL TV (zoom by crowding, lead on the ball) | On main | #1995 | Match the main camera to AFL TV |
| Set shots from behind, ruck close-ups, wide shot, after a mark stays on the main camera | On main (2.93-2.113) | | done, waits on his look |
| Close cut on tackles that stop play | On main (#1985) | | done, waits on his look |
| Goal replay that shows the kick, TV sting | Sting (#2007) and the replay that shows the kick on main | #2022 | Add TV-style goal replays |
| Score bug | On main (2.107) | | |
| Goal kicker's stat card | On main | #1990 | Add TV-style match graphics |
| Journalists' posts on the broadcast (row 207) | Not started: when, who and what not yet asked | | **Nobody** (needs his rulings) |
| Banner run-through before the first bounce | On main (#2004, 2026-11-25); banner words are milestones only | #2004 | Build the 3D banner run-through (closed) |
| Crowd: winter clothes, cheer squads, reactions, size by real attendance | Attendance on main (#1992, WIP) | #1986 (draft) #1992 | Bring the MCG crowd up to standard; Size crowds by real attendance (closed) |
| Crowd and real AFL siren | On main; he approved the sound | #2012 | Get a real AFL siren and crowd sound |
| Sun moves with the match clock | On main (#1996) | #1996 | Light matches like the real grounds |
| Night matches | On main (#1996), every ground's own towers | #1996 | Light matches like the real grounds |
| Wet matches | On main (#2003) | | |
| Turf and picture in broadcast colour | On main | #2014 | Make the turf colour look like TV |
| Graphics levels in Settings | On main (#1953) | | |
| Pre-game shot per ground | The banner scene opens on a per-ground shot (#2285). The first 11 high drone-style angles were rejected (28 Nov): each ground's real gates are built first, then a fan's-eye shot at a real gate with supporters in view. Marvel's gates are all built and published (#2369, 29 Nov); the director picked the Stadium Square view under the MARVEL STADIUM sign (29 Nov); the square's paving gap was filled and an unreal second sign board removed first. The game has no supporters outside the ground yet (the crowd bodies only sit or cheer) | |
| Aerial orbit round each ground | A steady helicopter circle that never passes through anything; Marvel first (#2288). "Before" laps of all 11 grounds filmed with a fault list each (27 Nov, checked by eye only); each ground is filmed again with a side-by-side once its fixes land (the orbit thread closed on 28 Nov; each ground's own thread now owns its after lap) | Make Marvel Stadium look real |
| Week's hero art in the hub, orbit while the match loads | Director's vision, 1 Dec 2026 ([3D_VIEW_PLAN.md](3D_VIEW_PLAN.md), "The week's hero art and the match-load orbit"): each ground's pre-game camera is the hub's hero art all week; Play match hands the screen to the stadium, the camera pulls out and orbits while the match loads. Not built: the hub shows the match poster and no 3D; the orbit runs only in the inspector and the filming tool | **Nobody** (not assigned) |

## Release gates (across all four)

| Gate | State 2026-11-22 | Owner |
|---|---|---|
| Real phone frame times at Low, Medium and High | Not measured on a phone. Unblocked 2026-11-25: since #2060 the "Android 3D probe" carries the grounds and players, so it can be installed and read | **He** (install the probe and read its numbers) |
| Video memory | MCG on High 980 MB on main today (MetaHuman players). Rule of thumb for a mid phone: keep under 1.5 GB | Each item's owner, this thread watches |
| Ground and player models in the builds | On main (#2060, 2026-11-25): Android, Windows and the probe carry every ground and the players; web carries the players only. Per-ground download packs are built and tested but not used | Ship grounds and players in phone builds (closed) |
| itch builds carry no 3D until 1.0 | Build 1.0.22, now numbered 0.1.35 (#2295, 2026-11-27): the itch Android, Windows and web presets leave out every ground model and 3D player, and the 3D setting can't turn on; a separate "Android with 3D" preset keeps 3D for phone testing | Builds |
| Download size of a 3D build | The APK is 913 MB with every stadium; the director chose one offline APK with a 4 GB ceiling (a 2.6 GB test APK installed). "Later we will try to get it smaller" The 913 MB was measured before the surroundings (#2023) landed; not re-measured since | Ship grounds and players in phone builds (closed); making it smaller is later work |
| Licences of everything that ships | MetaHuman is decided: comply only. Where ground data may come from is now one rule in [MCG_STANDARD.md](MCG_STANDARD.md) ("Where shipped data may come from"): fidelity first, copying from Google Earth is fine, no raw imagery committed or baked into a shipped texture. The MetaHuman files left the public repo (#2062). The review boards and reference imagery (.claude/review and the photos under tools/grounds, 4.6 GB) moved to a private archive repo (#2192, 2026-11-26), so the current files no longer hold the third-party captures. Still open: motion clips (above); the credits screen (the list itself is docs/CREDITS_3D.md) | Ground threads (their data); this thread (the rule, the credits list); **nobody** for the rest |
| Third-party images already in git history (Google Earth captures, Esri tiles, photos under .claude/review and tools/grounds; about 2.6 GB of review images in all) | Out of the current files since #2192 (2026-11-26: moved to the private archive aussierulesdynasties/afl-review-archive). Main's history was rewritten on 26 Nov (#2199) to drop the old ground models; whether the review images left history with it is not checked. They stay in history until a rewrite, which is a later item; the MetaHuman files left the public repo for a private one fetched at build time (#2062, 2026-11-25) | Move MetaHuman files out of the public repo; later item |
| Tests and the nightly ground shots green on main | Every main push run green since 27 Nov 07:54 UTC (CI on GitHub's runners only; a CI health check runs in the repo every 2 h). The nightly long suites on 28 Nov (run 46196543763, on 1397b46) failed in 5 groups: Back button, contracts, Legacy players, match game and match visual (2 of 1,666 checks, both about player motion). The WACA arena check passed. Tracked in #1840. All 7 failing checks fixed and merged (#2367, 29 Nov, approved on #2368): all 22 long suites green on the proving run, with match playback given 130 minutes instead of 90. Tonight's nightly on main is the first full check | The CI health check; every thread fixes its own red |
| His look on every item | Not started for grounds (fly-through) | He |

## Measured (2026-11-23, MetaHuman players on main)

Cloud measure on main at ff8e359 (Godot 4.7.2 Mobile renderer on a software GPU, 1080 x 1240,
`tools/perf/Oval3DPhone.tscn`, Fremantle v St Kilda at 4x under the broadcast camera). Triangles,
draw calls and memory carry over to a phone; renderer time is a cloud ratio only. Raw numbers:
`/mnt/project-files/3d-release/phone_cost_main_2026-11-23.json` (project files).

| Ground | Level | Triangles (thousands) | Draw calls | Video MB | Memory MB |
|---|---|---|---|---|---|
| MCG | High | 7,140 | 325 | 980 | 285 |
| MCG | Medium | 6,852 | 316 | 956 | 286 |
| MCG | Low | 6,182 | 308 | 945 | 260 |
| Marvel | High | 6,883 | 237 | 925 | 231 |
| Marvel | Medium | 6,227 | 229 | 901 | 231 |
| Marvel | Low | 5,906 | 231 | 893 | 231 |
| Optus | High | 7,668 | 362 | 924 | 278 |
| Optus | Medium | 7,102 | 323 | 900 | 278 |
| Optus | Low | 5,946 | 295 | 889 | 254 |
| People First | High | 6,034 | 238 | 893 | 232 |
| People First | Medium | 6,028 | 240 | 869 | 232 |
| People First | Low | 5,730 | 247 | 862 | 232 |
| Adelaide Oval | High | 8,116 | 304 | 907 | 271 |
| Adelaide Oval | Medium | 7,142 | 293 | 883 | 271 |
| Adelaide Oval | Low | 6,489 | 293 | 873 | 250 |
| The Gabba | High | 6,653 | 412 | 889 | 267 |
| The Gabba | Medium | 6,408 | 363 | 865 | 267 |
| The Gabba | Low | 5,843 | 347 | 856 | 248 |

What this says: the MetaHuman players (#1976) doubled the frame. The MCG on High went from 3.3 to 7.1
million triangles and from 678 to 980 MB of video memory, and Low now saves only about a seventh
(6.2 million on the MCG), because the players' far detail levels did not come with #1976. They are in
#2054 (edge smoothing and player detail levels, measured on the MetaHuman at MCG High 6.2 to 2.75
million). Until #2054 lands, every ground is 5.7-8.1 million triangles at every level and close to
900-980 MB of video memory. The 22 Nov table (old body) was 2.1-4.4 million and 580-680 MB.

#2054 measured against this main (MCG, same tool): High 7.14 to 2.41 million triangles, Medium 6.85 to
2.20, Low 6.18 to 1.63. Renderer time drops about 41-43% on Medium and Low but rises 13% on High,
because 4x edge smoothing is costly on the software GPU (a phone's tiled GPU should do it cheaply; only
the phone run settles it). Video memory rises 90-130 MB (to 1,032-1,111 MB) for the far detail levels
and the smoothing buffers.

## Change log

- 2026-11-22: first version, built from the plan, the open PRs, the threads and project memory.
- 2026-11-22: the director chose all 37 grounds for 1.0.
- 2026-11-22: the data-source rule for grounds written into MCG_STANDARD.md and sent to every ground thread; softened the same day (fidelity first; only raw imagery in the repo or textures is out).
- 2026-11-22 evening: stat card (#1990), goal replay (#2022), siren and crowd (#2012) and broadcast colour (#2014) and the MCG seat fix (#2027) on main; MetaHuman players (#1976) and the match crew (#2043) on main, phone cost re-measured (players' detail levels still missing, #2054); every export preset found to leave out the ground and player models (#2058); owners and PRs for ENGIE, Manuka, Norwood, Barossa, Mars, guernseys, umpires and trainers, kick clips and night lights.
- 2026-11-23: Optus Stadium rebuild on main (#1993); Blacktown stages 1-3 on main (#2048).
- 2026-11-24: player detail levels and edge smoothing (#2054), the TV main camera (#1995), the MCG of each era (first part, #2052) and the shared Google Earth compare tool (#2047) on main.
- 2026-11-26: catch-up after a two-day pause. On main since 24 Nov: builds carry the grounds and players (#2060), lighting at every ground (#1996), banner run-through (#2004), real land round every ground (#2072, which also carried the Marvel, Adelaide, SCG, Gabba, Bellerive, York Park, Norwood and Traeger branches: their PRs closed as landed), Cazaly's (#2034), Manuka (#2035), GMHBA (#2016), People First (#2019), ENGIE (#2037), Mars (#2036), Blacktown audit (#2084), guernseys (#2038), match crew round two (#2068), move clips (#2040), interchanges (#2025), crowd attendance (#1992), the 3D bug bash (#2067), MetaHuman files out of the public repo (#2062).
- 2026-11-26 morning: the night-tower beams (#2146) and Blacktown's PC-check fixes (#2150) on main.
- 2026-11-26 midday: the surroundings of every match ground (#2023, WIP, not shippable), Norwood's frontages (#2145), and Manuka, People First and Norwood on their real boundary lines (#2148) on main.
- 2026-11-26 afternoon: guernsey atlases at half size (#2165, about 168 MB less) and a faster first 3D player build (#2155) on main.
- 2026-11-26 evening: review boards and reference imagery moved out of the public repo to a private archive (#2192).
- 2026-11-26 night: the ground models moved to a private asset repo fetched by a pinned lock (#2199; main's history was rewritten for it). The builds and tests fetch them; the packaging result (#2060) stands.
- 2026-11-27: lighter launch (#2211): the 3D ground now compiles at the first 3D match rather than at start-up, ground shaders load when needed, and the web build fetches one texture pack for its graphics family. The web sky add-on was fixed (#2222). No row changes state.
- 2026-11-27 early: the momentum line over the 3D picture is thinner and dimmer, as the director asked (#2219). No row changes state.
- 2026-11-27 morning: the 3D match stages a rushed behind as the defender running it back and knocking it over with the presser chasing, and a free kick with the man on the mark on the spot and the taker kicking over him (#2225). A rebound's gatherer comes in at his gather's pace (#2251). No row changes state.
- 2026-11-27 midday: the code for Marvel round 13 (#2216), Bellerive round 7 (#2218) and Norwood's Google Earth gaps (#2214) merged (a ground counts only once its models are published and pinned in tools/ground_assets.lock; these three were being published at 13:00 UTC), measurements for the 19 Legacy grounds (#2217), era surroundings for six Legacy grounds (#2232, WIP) and in-match injuries (#2227, WIP) on main. Every loose-ball pick-up comes in at pick-up pace (#2254).
- 2026-12-01 07:00: the director's vision recorded: the pre-game camera is the week's hero art in the hub, and the aerial orbit plays while the match loads (3D_VIEW_PLAN.md). Docs only; nothing built.
- 2026-12-26 12:05: Farmer's four-man pack mark (#2827).
- 2026-12-26 09:05: ruck contest at a ball-up off the fingertips (#2826).
- 2026-12-26 06:05: older kick and injury clips play as filmed (#2823).
- 2026-12-26 00:05: diving smother, Eddie Betts' 2015 goal, waiting at a contest, watching a high ball in (#2821).
- 2026-12-25 21:05: four pick-ups off footage on every player (#2818).
- 2026-12-25 15:05: unmarked kicks bounce off to a side (#2815); Jeremy Howe's speccy (#2814).
- 2026-12-25 03:05: the 3D ball flies, bounces and rolls like a real one (#2807).
- 2026-12-24 18:05: kicks on the run no longer throw the body (#2806); brain ball bounces off the end that lands (#2805).
- 2026-12-24 15:05: MCG fly-through fixes merged with the director's approval (#2804); tap-on in the air (#2800); tap finds the mid (#2802); #2799 closed.
- 2026-12-24 12:05: brain centre ball-up by DNA merged (#2798), replacing held #2666.
- 2026-12-24 09:05: swing tackle (#2792), drag tackle (#2793).
- 2026-12-24 06:05: sling tackle (#2791).
- 2026-12-23 18:05: ball in both hands (#2772), men keep their own movement (#2786), Heeney speccy (#2788).
- 2026-12-23 15:05: seven approved clips (#2783), walk and run loops, mark-turn-handball and second chase-down (#2785), guernseys smooth with the arms up (#2782).
- 2026-12-23 00:05: set shot snap from the pocket, either foot, and a goal replay with the run-up merged (#2779).
- 2026-12-22 18:05: a kick straight after a mark starts on time (#2775).
- 2026-12-22 15:05: guernseys in at the waist (#2769); drop punt on the run, both feet, approved and merged (#2774); four more match animation fixes open (#2771-#2773, #2775).
- 2026-12-22 12:05: guernsey faults finished and merged (#2767): sharp edges, clean collars and armholes, 2026 away designs; waist fit open (#2769).
- 2026-12-21 15:05: short drop punt and standing handball from the director's mocap merged (#2764).
- 2026-12-18 15:05: MCG model with the MCC rebuilt to the director's description merged with his approval (#2719).
- 2026-12-17 05:05: MCG Warne roof, Ponsford and Olympic seats, Warne front navy and the big screen clock merged (#2671, #2663, #2715); MCG model roofs, screens and stands up for look (#2719).
- 2026-12-12 21:05: web build night matches no longer draw a black screen (the city glow had covered the stadium since 1 Dec, #2695); the phone cost tool runs with no match (#2694).
- 2026-12-11 15:05: centre ball-up step C1, the rucks' contest for the throw, merged (#2662).
- 2026-12-11 09:05: the MCG's MCC stand rebuilt and approved by the director (#2652); ground capture tools work with no match (#2653); Optus stands and roof up for his look (#2655).
- 2026-12-10 21:05: centre ball-up step B merged: the match world, each man's view, the position log and the picture from above (#2648).
- 2026-12-10 18:05: centre ball-up setup now legal at the MCG and Marvel on their published sizes, with the director's 11 Dec answers built (#2641, #2644, #2646).
- 2026-12-10 15:05: the old dice match engine removed at the director's order (#2640): no match, and so no 3D match, can be played until the footballing brain plays every match (row 233).
- 2026-12-09 21:05: MCG roof truss colour, seat colours and the scoreboard back merged (#2632, #2635).
- 2026-12-09 18:05: Marvel lighting fixes merged with the director's look approval: dusk windows, grey wet-day sky, darker roof at night (#2631).
- 2026-12-09 12:05: centre ball-up first code merged: ground, ball and the legal 36-man setup (#2623); Marvel reflections approved by the director and the sign's letter edges closed (#2603, #2624).
- 2026-12-09 06:05: footballing brain step 3, the centre ball-up numbers sheet, merged (#2617, #2619).
- 2026-12-08 21:05: footballing brain step 2 merged: measuring player behaviour against real AFL (#2613).
- 2026-12-08 18:05: footballing brain step 1 merged: the football written down with a source on every line (#2611).
- 2026-12-07 21:05: Marvel wet paving and glass reflections merged (#2603); his look not yet recorded.
- 2026-12-07 18:05: Marvel harbour plazas merged (#2601); wet paving and glass reflections wait for the director's look (#2603).
- 2026-12-07 09:05: the director's call on boots and beards recorded: boots now, beards wait with the heads (#2593).
- 2026-12-05 15:05: the footballing brain spec and its four to-do rows (230-233) merged (#2551).
- 2026-12-05 12:05: tackles driven by the players' own decisions stopped by the director; next step goes to him first (row 198).
- 2026-12-05 06:05: the Mobility Pro starts, stops and turns, the ruck contest clips and body collisions merged and in matches (#2535).
- 2026-12-03 18:05: the off-the-ball sprint merged and in matches (#2337).
- 2026-12-01 12:05: Marvel's navy wall, dusk windows, Gate 4 deck, pink plaza and NewQuay marina merged (#2432); guernsey faults row 218 opened, first repaints merged (#2435, #2436); the director's priority for the next account is one ball (the 3D ball and the replay ball the same), handoff written (#2437), not started; build 0.1.38 keeps the no-3D itch presets.
- 2026-12-01 09:05: collars cleaned on every club (#2431); MPFB dropped from the records, the 3D players are MetaHuman (#2425); Marvel's last surroundings items in review (#2432).
- 2026-12-01 06:05: night lighting follow-ups merged (#2418, #2421): office windows, city glow, shut bowl steady, rain sky.
- 2026-12-01 03:05: MCG gates and plazas merged and in matches, with light for every time of day and weather at every ground (#2412).
- 2026-11-30 15:05: MCG gates and plazas first pass up for the director's review (#2412).
- 2026-11-30 12:05: Marvel sign and glass leftovers merged (#2400); the MCG is now being finished (gates and plazas first pass on the PC); builds renumbered (#2409): 1.0.23 is now 0.1.36, next is 0.1.37, itch builds still carry no 3D.
- 2026-11-30 03:05: Marvel sign and glass leftovers posted for sign-off (#2400); build 1.0.23 (ratings fix) keeps the no-3D itch presets.
- 2026-11-30 00:05: Marvel leftovers being fixed before the MCG (director's choice); fix built, in tests.
- 2026-11-29 21:05: Marvel finish merged (#2388): real field size, Camera 1 pre-game shot, 306 meshes to 75; ground-map join and Marvel 1-1.6 km ring merged (#2359); Sky seats and roof underside, Riverway roof (#2389, #2392); Marvel leftovers or MCG next is with the director.
- 2026-11-29 18:05: Sky, Hands and Riverway stands fixed and in matches (#2385); ground-map join and Marvel 1-1.6 km backdrop posted for sign-off (#2347); Marvel pre-game shot candidates posted (#2345); faces: MetaHuman card grooms recommended, Gemini takes over the faces proof on the PC.
- 2026-11-29 15:05: Marvel round 19 (all gates, South-West Steps, La Trobe tower) approved, merged and in matches (#2369); Marvel's 1-1.6 km backdrop rebuilt, sign-off next; Tripo head lookup removed (#2381).
- 2026-11-29 12:25: Google Earth cleared by the director; open question removed.
- 2026-11-29 12:05: nightly fixes merged (#2367), all 22 long suites green on the proving run; Marvel round 19 review pack posted, models held for sign-off; Legacy stand heights page merged (#2373), no models changed.
- 2026-11-29 09:05: Google data licence question raised for the director (#2346); Marvel round 19 (Gates 1, 4, 5, 9) in draft PR #2369, field-size choice with the director; nightly fixes in PR #2367, long suites green on the branch; faces proof test runs end to end but strand hair too heavy for a phone.
- 2026-11-29 06:05: Marvel round 18 approved, merged and in matches (#2355); director: Marvel 100% next, then MCG, then Optus; Hands and Summit fences merged (#2356); hair moved to a 10-15 style library; nightly failures fixed, PR to come.
- 2026-11-29 03:05: Nightly long suites read: 5 groups red (#1840), WACA arena check passed.
- 2026-11-28 21:05: Marvel round 18 final candidate posted for sign-off (#2355); ground-map join in PR #2359; Bontempelli's head and hair posted for review; PC work paused at the director's request (machine under load).
- 2026-11-28 18:05: faces moved to KeenTools FaceBuilder (Bontempelli first); speccies parked; Marvel backdrop fixes merged (#2329), round 18 in #2355 awaiting sign-off; ground-map circle fix in progress at four grounds; Hands Oval and Summit Park fences in #2356, held for sign-off.
- 2026-11-28 15:05: WACA scoreboard and SE tower merged and in matches (#2333); Marvel backdrop fixes approved to merge (#2329); Heeney speccy Stage 2 plan approved; sprint posture approved; faces round 6 rebuilt, FaceBuilder trial on Bontempelli.
- 2026-11-28 12:05: review packs moved to `[Review]` issues (#2341-#2349); the double grade fixed (#2334); sprint green, waiting on its film (#2337); Optus re-measure accepted with no lighting retune; Kozzy parked, Heeney clip next; Marvel's shut roof found near black from above on main, fix in round 18d; faces round 6.
- 2026-11-28 09:40: Marvel round 18 still in its fix pass (walk-in board restored), test-run ask after review; WACA scoreboard and SE tower moved (#2333, in review); faces colour readings redone after the double grade (#2334); Optus shade numbers withdrawn; MCG eras not built; closed ground threads' open items saved.
- 2026-11-28 09:05: the Mixamo injury clips and crowd bodies moved to the private assets repo (#2321), and a crowd script error that followed is being fixed; sprint in review; Marvel backdrop fixes in draft (#2329); orbit after-laps pass to each ground's thread.
- 2026-11-28 08:00: the bar adds the independent review and Gemini audit; the ground order and gates-first rule recorded; pre-game shot row corrected (high angles rejected).
- 2026-11-28 07:30: "before" orbit laps and fault lists for all 11 grounds recorded; Marvel open items listed (Gate 6, west roof sign, navy face west of Gate 7).
- 2026-11-28 morning: Marvel round 17c to 17f published with the real gates (#2296, #2313); Gate 7 bolt sculpture built, awaiting publish (#2317).
- 2026-11-28 early: Marvel's backdrop and far horizon published and in matches, harbour one colour across the join (#2309, #2312).
- 2026-11-27 night: Marvel rounds 16b and 17 published (#2299, #2303) and its horizon (#2307); open shelters no longer solid blocks in backdrops (#2286); a fault scan runs per ground before the director's review (#2281); men off the ball walk, backpedal and side-step (#2304).
- 2026-11-27 evening: Marvel rounds 14 to 16 published (#2283, #2289, #2293, #2297); pre-game shot per ground (#2285) and the aerial orbit (#2288); itch builds carry no 3D (#2295, build 1.0.22).
- 2026-11-27 afternoon: full catch-up. New sections on what changed around 3D since 23 Nov (ground models published and pinned, CI on GitHub only, the director's rating rebuild, relationship overhaul and UI batches) and the open risks (movement figures predate the rating rebuild; a 23-0 test season). Bellerive round 7's publish is #2272.
