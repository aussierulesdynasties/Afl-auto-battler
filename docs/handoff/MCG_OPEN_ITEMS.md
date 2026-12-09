# The MCG: every open item (10 Dec 2026)

The MCG is the ground after Marvel (director, 29 Nov: "get marvel 100% complete", then the MCG, then Optus).
How it is checked and built: [MCG_STANDARD.md](../MCG_STANDARD.md). Ground order and state: [3D_1_0_RELEASE.md](../3D_1_0_RELEASE.md) section 1.

Sources for this list: the 1.0 plan's MCG row ("still to do"), the gates PR's "Not in this PR", and the two PC GPU
checks of the gates (private review archive `.claude/review/mcg/round1/pc_gates1/` and `pc_gates2/`, 1 Dec, before
that PR merged). The thread's own fault list (`mcg-complete/OPEN_ITEMS.md`) lives in the old project files and is not
reachable from this PC; anything only it holds is missing here.

Photos: archive `.claude/review/mcg/round1/refs/` (gates 1-7, stands, the 2025 precinct map; dates and sources in `notes.tsv`).

Every "PC check 2" fault below was seen before the gates PR merged; the first job is a fresh render of main from the
same cameras to see which still stand (column "Now").

## A. Not built yet (named in the gates PR, not faked)
| # | Item | Photo | Now |
|---|---|---|---|
| A1 | Bill Ponsford statue at Gate 1 | gate1_flickr_hibeach_2025-05-15 | not built (10 Dec render eye1) |
| A2 | Anthony Pryor sculpture, south plaza by Gate 6 | gate6_flickr_51548705N03_2025-07-23 (+ _b) | not built (10 Dec render south) |
| A3 | MCC crests on the gate bands | gate2 photos | not built |
| A4 | William Barak Bridge | none in refs yet | not built |
| A5 | Gate 6 signage ("Gate 6" sign at right) | gate6_flickr_cmdr_khan_2023-12-26 | still none (eye6) |

## B. Colours (judged on the PC's GPU against the photos)
| # | Item | PC check 2 (render) | Photo | Now |
|---|---|---|---|---|
| B1 | Great Southern (Shane Warne) Stand facade colour | not measured | stand_shanewarne photos | OPEN: reads cool blue-grey (103,122,142) in south.png, photos neutral grey (AGY); confirm with a closer camera |
| B2 | Roof colours (`roof_teal` edge strip not in any frame yet) | - | - | CHECKED 10 Dec: the strip exists on the north roofs only (mcg.json roof_teal_w) and shows from above (mcg_pc6 roofN, camera 0,70,-230 -> 0,40,-120); pc2's roof camera faced the south roof. Colour vs an aerial photo not checked |
| B3 | Seat colours (teal and green rows seen over the roof at gates 4-7) | - | Commons "MCG stands 2.jpg" (2015, empty seats) | FIX 10 Dec (look gate): see C13. Still open: that photo's bottom tier is blue; ours stays pale (the white seat set covers the lower and middle tiers) |
| B4 | South roof trusses: hue right, too bright and a little green | (32-52,85-116,120-147) | (26,62,90) | FIX 10 Dec (look gate): STEEL (0.05,0.22,0.34) -> (0.026,0.135,0.17). Painted-steel pixels (hue 180-225, sat > 0.4), hue/sat/value: 4 photos 203-207 / 0.57-0.71 / 0.34-0.46; main 208 / 0.68 / 0.55; fix 207 / 0.66 / 0.44. Board afl-review-archive .claude/review/mcg/pc11/b4_side.png |
| B5 | Paving: too dark, green-teal cast | (80,93,91) | (139,141,140) | OPEN, better: (98-101,106-109,101-104) |
| B6 | Light tower shafts: light grey, should be white | (157-174) | (236-250) | FIXED: (214-222,216-231,219-245); AGY: brightest tops clip past 245 in south.png, check before closing |
| B7 | Gate 4/5 stair towers: dark and cool; photo raw precast, neutral to warm | (90-99, B > R by 16) | (106-216) | OPEN: (89,98,106) at Gate 5 |
| B8 | Gate 1 sunshade frame and door band: blue-biased navy; photo steel dark grey, band dark green | (28-35,30-36,57-61) | (43,45,41) / (55,65,54) | OPEN: band (20,26,42), doors (33,35,58), frame (59-86,69-93,87-104) |
| B9 | Gate 2 doors bluer than the navy MCC band; photo timber-framed glass doors | (23,22,48) | (17,20,32) | OPEN: unchanged, (23,24,47) in eye2 (AGY) |
| B10 | Gate 3 galleries blue-grey; photo grey steel | (51-67,56-73,79-95) | grey steel | OPEN: still blue-navy in eye3 (GPT review 10 Dec) |

## C. Shapes and faces (PC check 1, unchanged in check 2)
| # | Item | Now |
|---|---|---|
| C1 | Blue glass grids at gates 4-6; Gate 6's real face is grey concrete with a glazed upper level | OPEN (eye4-6) |
| C2 | Thin white fins detached from the left glass wall at gates 4 and 5 | OPEN at Gate 5 (eye5, gate5); none seen at Gate 4 (AGY) |
| C3 | Rust-orange roof patch on the left building at gates 4/5 | not in the new frames; re-check with closer cameras |
| C4 | Gate 7: whole front a navy glass curtain; photo a concrete stair tower with glazed bands | OPEN (eye7) |
| C5 | Gate 4: windows flat dark bands | OPEN: still flat dark bands in mcg_pc2 eye4r.png |
| C6 | Gate 5 roundel not visible | OPEN: dark blue disc on the dark band blends in (AGY). Gates 4 and 6 are built with no roundel (gates.py booth_gate colour None): check photos whether they have one |
| C7 | Gate 3: red and green panels at the right edge; yellow lines in the paving | OPEN: both (eye3, gate3) |
| C8 | Lawn and banks south and at Gate 6: blurry stretched low-res texture | OPEN (eye2, eye4, south) |
| C9 | New: dark green grass banks at gates 5 and 6 have jagged, stepped edges | OPEN (eye5, eye6, gate5, gate6) |
| C10 | New: Gate 2's face is flat bands; the photo shows deep steel balconies and galleries over the entry | OPEN (eye2) |
| C11 | (new, mcg_pc2 eye4r) A flat dark-green slab hangs over the Gate 4 forecourt camera: a tree canopy seen from under it, flat underneath | OPEN |
| C12 | (new, mcg_pc2 eye7r) A dark wedge-shaped roof block over the stand at top left of the Gate 7 view: check against photos | FIX 10 Dec (look gate): it is the south-west scoreboard's back. Google Earth (outside Gate 7) shows a flat upright box with five aerials; mcg.json screens[1] drops rtb so the back stands upright at r 131.5. Only the screens mesh is patched into the shipped mcg.glb, and 12 old end-wall triangles at bearing 249.75 that the box now covers are removed. Board afl-review-archive .claude/review/mcg/pc12/ |
| C13 | (new, mcg_pc2 seats) Bowl seats read cream with a teal top tier; "SHANE WARNE STAND" fascia lettering faint: compare with photos (B3) | FIX 10 Dec (look gate): GroundModels.gd seat_mcg_white/grey/teal moved from cream and cyan to pale neutral grey-blue. seatsS render medians, main -> fix: middle tier (154,143,127) -> (136,147,147), lower (181,161,136) -> (169,174,169); photo tiers hue 196-206, saturation 0.04-0.07. Members' green and sage kept (ruling). Lettering not looked at |
| C14 | (new, GPT on mcg_pc3) Light towers read as kinked, segmented tubes with a thin flat blade for a head, not a straight mast with a lamp array; the brightest tops still clip white (B6). Their place, ground-to-head masts outside the stands, is right (GPT) | OPEN (southW, eye7u) |
| C15 | (new, GPT on mcg_pc3) Plain untextured grey apron along the stand bases, a raised jagged seam where it meets the road, and grass that ends in sharp triangular cuts | OPEN (southW, eye7u, eye5a) |
| C16 | (new, AGY on mcg_pc3) Light tower shafts thin and short: tools/grounds/mcg/model/mcg.json towers r_base 0.85, r_top 0.7, top 73 m (read). AGY gives the real towers as 4.2 m to 2.0 m wide and 85 m tall (not checked against a source yet) | OPEN |
| C17 | (new, AGY) Tower T6 stands 3.8 m inside the roof's outer edge, so its shaft goes through the roof; the other five stand 4.8-12.9 m outside (AGY's sums, not re-checked) | OPEN |
| C18 | (new, AGY) Yarra Park trees may stand too close to Gate 5's concourse: every spot further out is blocked (sheet5.jpg, 37-100% tree). Check the trees against the real concourse width before writing Gate 5's view off | OPEN |

## D. Finishing
| # | Item | Now |
|---|---|---|
| D1 | Fresh PC render of main | done 10 Dec 00:56 AEDT, main c403205d, assets 7ea2a46a; new cameras (farther than checks 1-2); D:/Temp/claude/mcg_pc1 (board_mcg_now.jpg); not yet in the review archive |
| D1b | Cameras to redo before the next render (GPT review 10 Dec): south stands on the rail yard with a light tower across the stand; eye2 a tree canopy covers the upper right; eye4 mostly blurry lawn; eye5 and gate5 a light-tower shaft cuts through the entry; eye7 the entry sits low behind the plaza edge (check whether the land clips it) | to do |
| D1c | More cameras (AGY, 10 Dec): eye4-7 cut off the top of the stand; eye5/eye6 half grass bank; no camera shows the roof edge strip (B2) or the bowl seats (B3) | rendered 10 Dec: D:/Temp/claude/mcg_pc2 (eye4r-eye7r aimed 14 m up, fov 70; southc, roof, seats); sheet.jpg. CLAUDE review: southc has a tower shaft in the middle of the stand, needs moving (D1b). GPT: roof tips still touch the top edge in eye4r and eye7r (pull back or widen); eye5r tower still covers the Don Bradman Gate sign and doors; pc3 (10 Dec, D:/Temp/claude/mcg_pc3/sheet.jpg): tower heads measured from the model's lamps (camera frame): (-114.4,-82.3) (5.9,-139.2) (126.2,-62.2) (119.5,73.0) (-3.6,131.3) (-122.1,50.4), 66 m up. New south view southW -70,1.7,180,-70,18,130,60 has its tower at the left edge, clear of the stand. eye4u/eye7u (aimed 20 m up) keep the roof tips in frame. Gate 5: its tower stands ~8 m from the gate, and Yarra Park's trees block every spot further out (sheet5.jpg), so eye5r stays as it was. |
| D5 | Pre-game shot: GroundModels.gd:394 PREGAME_VIEW mcg is still the aerial (56 m up), not a fan's-eye shot at a gate like Marvel's | open |
| D6 | Yarra Park from OpenStreetMap, and the empty horizon past 2 km (1.0 plan MCG row) | open |
| D7 | Dusk, night (six towers) and wet checks at the MCG; the 10 Dec render is fine day only | open |
| D2 | The standard's full view set (four reference angles, straight down, eight compass points, into the bowl from each end, Street View from the centre square) | to do |
| D3 | The MCG of each era for Legacy matches ([MCG_ERAS.md](../MCG_ERAS.md)): no era model built | open, later |
| D4 | Review pack and the director's fly-through | last |
