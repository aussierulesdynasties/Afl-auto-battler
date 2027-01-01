# Marvel Stadium: every open item (29 Nov 2026, updated 1 Dec 21:00 AEDT; project being archived by the person)

Handoff for the next account: MARVEL_HANDOFF_2026-12-01.md (removed 31 Dec 2026; in git history) in this folder.

Not in this repo: LIGHTING_REVIEW.md, refs/, gate_refs/, fit/piles_from_sat.py and the boards named below live in the project files folder `marvel-complete/`; review frames (pcNN, archive round19/...) live in the private review archive.

Sources: 3D 1.0 release plan (Marvel row), round 18 NOTES "Still open", the outside audit (audits/stadium_fault_audit_2026-11-28.md), DECISIONS.md, the Stadium DONE List (no faults written there yet), Marvel memory notes. Round 18 is merged and published (main f17bb2730).

## A. Gates (built from current photos and the official 2025 gate map)
| # | Item | State |
|---|---|---|
| A1 | Gate 5 (east, Wurundjeri Way / City Edge, changed in the 2024 works) | built in cloud (round 19): boxes on 7.3 m columns, gate box flat panels, blue band + GATE 5 panels, column 5s, stone terrace + planters, drum by the gate, downlights, curved podium, hall curtain glass, dark entry, 41 traced deck rings, dark banner poles, dark asphalt path along the east deck edge (f3107, Esri 2025); south box (eastD) fins as the north box, and under both boxes dark shopfronts between stone piers (AIA 2025 f3107/f3108); the column 5 only on the column nearest the gate. Not placed: the grilled drum enclosure under eastD (the two photos disagree on where it stands). Waiting: deck colour (PC check), PC check, review |
| A2 | Gate 1 and Gate 2/3 (south-west, Bourke St end; changed in the 2024 works) | Gate 2/3 done round 18. Gate 1 done round 19 (AIA 2025 f3104): red GATE 1 panel, columns 1 / Guest Services / Ticket Box, pale clad west end, ticket box, deck at plaza level with three vent drums, silver columns, and the canted silver soffit band (65ed6d5bb). Left as is: the MARVEL STADIUM sign on the glass (round 18). PC checked (pc_check2/3) |
| A3 | Gate 4 (south-east) | built in cloud (round 19): slate Gate 4 sign on the deck, navy service wall down to the walk. Open: the level between the deck edge and NAB; Walk of Legends plaques left out. Waiting: PC check, review |
| A4 | Gate 6 (north-east) | built round 19 (#2369 261875735, 65649fdbe): navy blocks, two louvre screens, door bay, steel canopy on tie rods over the doors, pale fin screen, timber doorway, three deck drums. Shape and heights from Google Earth Jan 2026 points read on the PC (gate_refs/gate6/g6_points.md); the real frontage stands 5-8 m outside the old model wall. Doors copy Gate 7's current doors with a 'Gate 6' sign band (the person, 29 Nov: 'simply copy the others'). PC colour checked (pc_check3/4: navy 45,56,85 vs the photo's 40,54,84) |
| A5 | Gate 8 (north-west, Harbour Esplanade) | built round 19 the same way (g8_points.md): block L, Seven tower with its red 7 moved onto the measured face (old fin 5-8 m too far back removed), glazed block with canopy, skylight block, louvre block, block S, two deck drums. Doors copy Gate 7's with a 'Gate 8' sign band; the 2019 purple porch is gone. PC colour checked |
| A6 | Gate 9 (south-west, Medallion Club): built from 2019 Street View; current look unverified | reclad pale per Street View Nov 2025; South-West Steps built from Google Earth Jan 2026 points (two flights, one landing, white walls, grey treads, dark rails; 914d7edc4), the old stand-in ramp removed. Left plain: the player-image wall panels (not invented). PC colour checked (walls 195,194,188) |
| A7 | Gate 7 (north) and its sculptures | done (#2313, #2317) |

## B. Faces and surroundings
| # | Item | State |
|---|---|---|
| B1 | Navy face west of Gate 7 (2019 showed a mural) | BUILT 1 Dec from the person's 2019 Street View (refs/gate7_navy/; person: "2019 is recent enough"): foot band, glazed door, slot window, downpipe, dark lamp, green wall coil. PC pc15: all present. Coil hook poked over the roof edge: lowered 0.7 m (pushed 1 Dec, not yet PC-checked) |
| B2 | La Trobe tower: real top steps up along the building | done (0d1ec1866): 11.5 m podium, roof to 64 m with its south end a floor lower, plant screen, from Google Earth 2026 |
| B3 | Rail yard: track bends at junctions | checked from above against the 2025 satellite (board 4_rail_yard.jpg): the round 18c smoothing holds, no sharp kinks left. Track colour reads a little pink beside the satellite's brown: goes in the PC colour check |
| B4 | Central Pier Shed 14 (standing March 2025, state now unverified) | closed: Development Victoria (Dec 2025) says the whole pier is removed; the satellite agrees and our model has no pier or sheds (board 3_central_pier.jpg). Pile rows DONE 30 Nov (0d2367035): all four fields placed pile by pile from the Esri z19 satellite (fit/piles_from_sat.py), board 11_harbour_pile_fields.jpg |
| B6 | Pink-paved plaza on the water (person: "a weird looking cow upside down in a tree", refs/pink_plaza/) | BUILT 1 Dec: pink paving, lawn mound, bare tree with upside-down cow, planters, benches. pc15 OPEN: the cow reads as a black block (needs its white patches to read), the plaza sits mostly over water, its shoreline is a 1 m stair-step zigzag |
| B7 | NewQuay marina (across the harbour, NOT next to the stadium; refs/newquay/) | BUILT 1 Dec: OSM pontoons (ways 111589995, 111589993). pc15 OPEN: the main walkway's land-side spur and hut stop ~5.5 m short of the quay (the SW spur reaches); 217 white marks in rows in the water (piles or boats, not verified). Boats not placed |
| B8 | NewQuay quay edge 10-15 m out over the water | water line moved to OSM 1 Dec (land.py newquay, 533 cells). pc15 OPEN: the edge is a stair-step along its whole length (5 m terrain grid): needs a smooth quay wall following the OSM line |
| B5 | Stadium Square planters: bright leaf tops missing; columns one colour for sun and shade; trees slightly yellow | leaf colour speckle fixed (65ed6d5bb); PC check 3 reads the leaves 27,41,24. Columns and trees unchanged |

## C. Outside audit items
| # | Item | State |
|---|---|---|
| C1 | Sky light and sky gaps under the shut roof | PC render 29 Nov: no sky gaps seen. The underside renders the grey the director set on 21 Nov (85,90,82); 2024-25 match photos read it near-black with pale steel members, noted for the review |
| C2 | Green seam along the shut roof rail, seen from above | re-check on PC |
| C3 | NAB facade pattern flickers at middle distance | closed 29 Nov: the after-lap film checked frame by frame over the NAB stretch (frames 530-560), no flicker; the audit image was an old build |
| C4 | Bourke St footbridge barrier texture smeared | already flat pale bridge glass (audit used an old build); render r_c4b_fb |
| C5 | MARVEL seat lettering too bright a red | fixed 29 Nov: PC samples (archive round19/seat_red, edb98736) put the photos' red at 1.2-1.4x the grey seats with green and blue about half; ours rendered 2.05x and 0.30. seat_marvel_mred 196,28,36 -> 134,48,47. PC re-check pending |
| C6 | End screens: are the small upper ones real? | yes: the 2025 panorama shows the big end screens and the small corner boards with the name board on top, as modelled. Board gate5/2_gate5_shopfronts_screens.jpg. No change |
| C7 | 260 separate meshes (target under 80); includes the director's question on merging the sq_* materials | fixed 29 Nov: tools/grounds/atlas_glb.py packs small textures onto shared sheets (sq_* included); 306 surfaces -> 75 (landmarks 8, gates 11, bowl 53, bridges 3). Phone test draws 380 -> 311 High, 346 -> 277 Low; 13 in-game views match before/after. Found on the way: the east deck's dark bands z-fought the concrete (fixed, 2 cm proud) |
| C8 | Field size reading 168.9 x 139.9 vs real 160 x 129 | done 29 Nov (person: "Use the real size"): matches at Marvel play on the real 159.5 x 128.8 m line, model unscaled (data/ground_boundaries.json, published-size entry). The match result engine never read the size, so results are unchanged |
| C9 | Rejected with evidence: timber pergola / screen on the Harbour Esplanade side (Stadium Square is on Bourke St, no pergola in 2024 photos) | closed |

## D. Finishing
| # | Item | State |
|---|---|---|
| D1 | Seats that see the sky | fixed in round 18 (0 on scan); confirm on PC |
| D2 | Colour check of the whole ground on the PC GPU | after the fixes |
| D3 | Aerial orbit after-lap, side by side with the 27 Nov before-lap | done 29 Nov: orbit/marvel/marvel_orbit_side_by_side_2026-11-29.mp4; the first take showed the shut roof's trusses near-black from above, fixed (stand shader: a shut roof seen from above is lit as outdoors) |
| D4 | Pre-game fan's-eye shot at a real gate, with supporters | Camera 1 picked 29 Nov (Stadium Square under the sign), set in PREGAME_VIEW. Fixed first: the 7 m hole in the square's paving filled to the real building line; the unreal second sign board removed for good. No supporters outside the ground exist yet; not a plan build item |
| D5 | Your review and approval on the Stadium DONE List | yours |
| D6 | Stadium Square sign and facade, after the PC checks (29 Nov, archive round19/pc_final3) | Sign rebuilt to the photo: deep red box, solid raised MARVEL letters filling it, solid STADIUM letters; red against white 0.67 as the photo, frame 114,40,38 vs 115,45,39. Still open: a row of fine dashes along the box's bottom lip and along the fascia/glass join above it (background through a seam, cause not found after two tries; seen only in a 12 degree zoom); the box's underside reads maroon; pale specks on the letters' right edges at close zoom; the real facade's silver framed glazing with wide mullions and silver-grey STADIUM letters vs our thin poles and white letters |

| D6 update | 30 Nov, PR #2400 (PC checks 4-6, archive round19/pc_final4-6) | DONE: lip and fascia-seam dashes (cause: Godot's 16-bit vertex compression on km-wide atlas surfaces; compression off for landmarks and gates), underside 103,33,31, red ratio 0.68/0.26/0.25 vs photo 0.67/0.28/0.26, frames 2.8 m / 0.13 m, STADIUM rail and grey returns, the dark bar across the glass (podium roof edge poking through the leaning glass), straight lines across the glass removed. LEFT: the glass is flat dark blue where the photo's reflects the sky and the curved balconies inside (needs a reflection treatment, not a texture tweak); grey returns on the M's slanted strokes read as short stepped slivers at a 12 degree zoom (real 3D returns, aliased); 14 single-pixel dark specks on the fascia's top edge on the mobile renderer only |

## E. Lighting (added 1 Dec; full detail in LIGHTING_REVIEW.md "Still open", in the project files folder `marvel-complete/`, not in this repo)
| # | Item | State |
|---|------|-------|
| E1 | Wet paving: true mirror reflections of columns, glass and signs | Built 8 Dec (person: "build the reflection pass"): `Oval3DMirror` draws the square a second time, half size, from under the paving, softened upright; on only in rain with the camera outside (never during play: Marvel's roof is shut in rain). PC cost at 1280x720: outside view 2.5 ms, mirror 2.2 ms more. Approved 8 Dec ("Looks right, merge"); no phone measurement yet |
| E2 | Night: city glow in the sky, lit windows in the towers | pc15 (1 Dec 20:06 AEDT): dusk windows fewer and warmer (14.8% of cells, was 29.9%), no patchwork; both dark towers now lit by the floor. OPEN: dusk windows read as dull beige panels (brightest luma 163 vs a lit window's 203). REGRESSION found by pc15 and fixed 1 Dec (not yet PC-checked): dark street-level props (the cow, bench sides, cam1's foreground tree) lit up as windows; painted-window lighting now only above 22 m |
| E3 | Wet night paving reads teal; facade leans green at night | Green: night fill made neutral 1 Dec (cloud: facade G-R 4.1 -> ~0). Teal paving: OPEN, cloud still reads 55,58,61; ruled out: rain haze (off at the outside view), night balance (it warms), street light (neutral after balance). Next suspects: the wet film's refl_* colours and the rain-drop material (Oval3DRain RAIN_GREY x1.08 blue). Judge on PC |
| E4 | Air view on a wet night is a flat lifted grey; wet day air view is bluish | Rain haze colour now follows the hour (Oval3DRain.haze_colour: neutral grey by day, dim warm grey at night), pushed 1 Dec. NOT verified: at Marvel the rain haze may not be on at all in the outside/air view (cam1 render unchanged), so the lifted grey may come from elsewhere. Needs pc16 air wet frames |
| E5 | Night lit shell (air) and shut roof underside (inside): compare with photos | Shell off the rim lamps (#2418, #2421). pc14: shell street-grey, shut bowl one value at every hour again (61.7-62.1), open bowl lamp-lit. Open: a cream/grey sawtooth along the band between roof and outer wall from the air at night (~750 px); small warm sliver behind the left scoreboard and faint teeth on the right band in the shut bowl; then the photo compare of shell and underside |

## F. New from PC check pc15 (1 Dec, archive .claude/review/marvel/lighting/pc15/)
| # | Item | State |
|---|------|-------|
| F1 | Gate 4 south: a dark diagonal band across the deck at every hour (not a sun shadow; gap or material unknown); a darker rounded slab at the right edge | Open |
| F2 | Gate 5 deck paving in sun 166,160,149 (warm light grey); ~20 white ring outlines on it (not verified as real) | Compare with refs/gate5/person_1-4.png; colour likely fine |
| F3 | Navy face lamp gives no light at night | Open (check the photo: it may be off) |

## G. Final state, 1 Dec 21:00 AEDT (pc16 + last push)
- Verified on PC (pc16): street props no longer lit as windows at night; coil hook under the roof edge; wet night paving no longer teal (57,60,63, hue 211); facade green lean gone; wet night air no longer a lifted grey wash.
- Pushed, NOT PC-checked: night fill set halfway (0.415,0.445,0.405) to fix pc16's new mauve cast on grey/roof at night; rain-day overcast light made neutral grey (wet early afternoon air read bluish 61,73,83); NewQuay quay wall + paved strip on the OSM line (cloud: walkway joined, stair-steps gone); cow rebuilt larger, white with black blotches, side-on, in the fork; grey log benches.
- Still open: E1 wet mirror, E2 dull beige dusk windows, E5 night sawtooth/slivers, B5 columns/trees, D6 sign glass/M slivers/specks, F1 Gate 4 south band, F2 Gate 5 rings, F3 navy lamp, plus a PC check (pc17) of the pushed fixes.

## H. State, 8 Dec 2026 (PC check pc17; archive .claude/review/marvel/lighting/pc17/)
Closed with a PC render beside the real aerial or photo (boards in pc17/show/):
- B6 cow plaza: the cow and its tree were on the wrong plaza. Now two plazas as in the Nov 2025 aerial: the south one (pink and tan paving, dark diagonal bands, the cow on a square lawn, the ferry shed, two jetties with sloping gangways, an edge wall down to the water) and the north one (pink paving, grey square). The harbour bed under the south plaza was land; lowered to water (`land.py southwharf`), and the pale stepped fringe and painted footpath on the water are painted out (`surrounds.py southwharf`). Left out, not verifiable from the ground: lamp posts, the painted yellow 18/08, tents.
- B7/B8 NewQuay: walkway joined to the quay, quay edge straight. The white marks are real mooring piles (aerial). Boats are not modelled.
- F2 Gate 5 deck rings: real (aerial shows the white rings on the east deck). No change.
- F3 navy face lamp: dark in the daytime photo; no night photo found, so it stays unlit. No change.
Still open (shown to the person 8 Dec with pictures):
- F1 Gate 4 south: the dark band is a real deck band (charcoal bands across the walk); the "darker rounded slab" could not be checked, the aerial is in shadow there.
- E1 wet mirror and D6 sign glass: reflection pass built 8 Dec on the person's "build the reflection pass" (`scripts/ui/match/Oval3DMirror.gd`) and approved by him ("Looks right, merge", 8 Dec, merged).
- D6 M slivers and fascia specks: CLOSED 9 Dec (person: "Yes, both"). The stepped grey slivers on the M's slanted sides came from the check tool drawing with no edge smoothing; the game smooths them on High (4x) and Medium (2x), Low keeps every edge in the game slightly stepped. The 14 fascia-edge specks did not appear (0) in a 9 Dec render. No model change; the check tool (`tools/visual/ground_look.gd`) now smooths as High. Board: archive `.claude/review/marvel/d6_2026-12-09/D6_board.png`.
- E2 dusk windows (towers read beige at twilight), E5 night roof from the air (brown-maroon with cream patches), E3/E4 wet views: all in the shared lighting code, where a change risks the approved views.
- B5 square columns/trees, D2 whole-ground colour check, D5 sign-off.
