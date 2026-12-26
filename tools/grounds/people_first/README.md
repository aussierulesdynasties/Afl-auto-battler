# People First Stadium (Carrara) to the MCG standard

Row 202 2b. The ground the director passed (#1853, #1860, #1889) rebuilt from its own source to the MCG standard
(docs/MCG_STANDARD.md): checked against Google Earth 3D from the same cameras, details modelled and never painted on,
and the ground set in its surroundings. Looks only: nothing here reads back into play.

**26 Dec 2026, on top of everything below:** where this and the tables below differ, this is the newer.

1. `python polish_land.py IN.webp near_land.webp`: `near_land.py`'s picture with the lawns, beds and paving by their outlines on the current
   aerial, and the asphalt in one tone. Goes to `assets/grounds/people_first` first, the next step reads it there.
2. `<np venv python> polish.py BASE_DIR OUT_DIR`: builds the bowl, the west stand, the roof and its trusses, the gates and the north end again from
   the photos (`polish_west.py`, `polish_trees.py`, numbers in `polish_geo.json`) and writes the seats. BASE_DIR holds the files as they
   were before the polish.
3. Copy OUT_DIR to `assets/grounds/people_first`, import, `bake_grass_view.gd`, `seat_clear.py` (dry only: 0 in a wall; the 38 it would take out as
   "nobody round them" are the 19 raised pairs below, so never `--write` here), then `seat_check.gd` (22,402 seats, none may fail) and
   `face_right.py --check` (none to turn).

The crowd fence is one line for the model and the match: `fence` in `polish_geo.json` and people_first's `fence` in
`data/ground_boundaries.json` are the same series, so change both together. It is the thin dark line behind the pale kerb on the
current aerial; under the west roof it comes from photos 00, 14 and 16 (good to about 0.5 m there). The boards stand 0.94 m inside it, just
behind the ring of club signs the game draws and where the ball stops; the first seats stand 0.92 m behind it, all rows following its bends.
It is galvanised pipe and grey chain-link on a low kerb, its top rail at 1.04 m, 0.02 m under the boards' top (photo 13 at full size looks straight down
on it), so from the field the boards hide it; a gate stands at the foot of the aisle at 210.7, the one those photos show. No crowd-fence rail, post or gate goes over the boards.
Between the boards and the fence the ground is dark and bare, not lawn (photo 13).
`tools/grounds/boundary/traced/people_first.json` holds the same line and how it was traced: `fit_boundary.py` writes it again to 0.0001 m.

Rows in the lower tier, by bay (degrees anticlockwise from east), counted on photos 13 and 14 at full size (AFLW final, 8 Nov 2026): 291-298 seven,
298-327 nine, 327-355 seven, 355-384 nine, 384-397 seven. Behind a seven-row bay the steps go on up to the walkway with raised pairs of
red seats on the walkway's edge (three or four a bay) in front of a low rail; behind a nine-row bay there is a higher barrier with blue end posts and no pairs. The other
bays are counted on the aerial. The photos also show a chair by itself at 329 and at 353: left out, no chair stands alone in the game.

The lower tier's aisles, road walls, races and team benches stand square to the rows, not on lines from the centre (`square` in `polish.py`; every
aisle on the aerial, and photo 14, which looks straight down its own aisle: half a degree off square). Their bearings are counted at the fence's
foot. Between 203.6 and 276.8 the front row's walk is 0.08 m over the turf and there is one riser more up to the floor behind (photo 14: walk
0.05 to 0.09 m, 0.229 m a row); everywhere else it starts at 0.38 m (photos 13 and 14, far side).
On every aisle of the lower tier each step and half step has a worn amber line 0.04 m wide, and a tread plate 0.19 m wide runs down the middle (photo 14 at full size).
The palette in `polish.py` is `PS` x `PS` colours: add one more than fits and it shows another part's colour.
Photos 13 and 14 were taken from seats 6.2 m behind the fence at 211 degrees: eye (-76.9, 2.76, 45.6), the same within 8 cm from either photo.

## Pipeline

    tools/grounds/people_first/src/build.sh /tmp/pf.glb          # Blender 5.2, or pip bpy 5.2.4 (no render)
    node tools/grounds/fit_fence/split.mjs /tmp/pf.glb assets/grounds/people_first/people_first   # two pieces under 45 MB
    python3 tools/grounds/people_first/surrounds.py                 # surrounds.webp, trees.bin, buildings.bin
    godot --headless --path . --import --quit                       # then `git checkout assets/grounds/mcg` (import rewrites its webps)

- `src/build.py` is the passed build (`.claude/review/peoplefirst/build/build5.py`, r35) plus r36. `build.sh` holds the
  options that reproduce the passed model vertex for vertex (`EVEN=1 NEARDZ=3 MEMB=0.27` were missing from the old README).
  Its hand-made textures stay in `.claude/review/peoplefirst/build/htex` (no photo pixels).
- `src/precinct.json`: 24 sheds, halls, marquees and portables round the ground, plan and roof colour read off the
  reference satellite (kept in the project files, never committed; surrounds.py reads it from PF_SAT), heights from Google Earth.
- `measure/roof_edge_fit.py` (r38, 2026-11-23): measures the roof's outer edge on the reference satellite and fits one
  construction to it: 38 ribs at the measured valleys (regular along the outline, valleys a median 1.1 m off the fit), a
  smooth valley-radius curve (median 0.24 m off), a lobe depth of 3.5-4.0 m (median 0.21 m off), lobes
  `r = V + depth*sin(pi*t)^1.35`, and a smooth inner line. Writes `src/ribfit.json`; `build.sh` reads it (`RIBFIT`).
  `measure/edge_check.py` scores an outline against the satellite's edges: r37 had 78% of the roof edge within 2 m
  (its scallops were 2 m deep against the real 4 m, on 40 even ribs against 38 real ones); r38 has 95% within 2 m,
  88% within 1 m. Board: project files `people-first-rebuild/r38_roof_outline_plan.jpg`.
- `qa/`: `ge_compare.py` and `ge_shoot.js` (copies of GMHBA's, with People First added), `views.json` (13 wide views)
  and `close.json` (12 close-ups). See the docstring for the four commands.

## r36 (2026-11-22): what Google Earth showed and what changed

| Google Earth | Before | Now |
| --- | --- | --- |
| Outer wall: near-black panels behind vertical ribs, all round behind the yellow columns | Royal-blue textured wall | Charcoal wall with modelled fins, 1.0 m apart, 0.5 m deep |
| Podium: copper-brown vertical blades in two tones over a dark wall | Painted multi-colour stripes | Modelled bronze fins, 0.7 m apart, 0.45 m out |
| Podium roof: pale grey folded tent, ridges from the corners | Flat white roof | Tent roof rising 4.5 m to the middle, dark parapet |
| Scoreboard: screen in a steel lattice 3 m deep, standing on the ground | Navy box on two white legs and posts | Screen on a lattice frame: posts, horizontals, crossed diagonals |
| Entry pods round the foot, a pair with drums at the south entry | None | 14 x 9 x 6.5 m pods with a recessed window band |
| Roof's navy band: glazed panels in white frames | One white bar per bay | Four bars per bay |
| Seats: brick red | Bright orange-red (242,92,74) | 206,66,58 |
| Precinct: bitumen ring, sheds and halls, the Nerang River lined with bush, the training ovals | Nothing round the model | OpenStreetMap map, river (relation stitched whole), 3,700 trees, 24 precinct buildings, street houses |

## Known gaps

- The Gold Coast skyline (Surfers Paradise) on the eastern horizon is not drawn.
- Google Earth's upper tier reads near-black under the roof; ours is lit brighter (the renderer's shade, not the seat colour).
- Street View has no photo sphere on the ground, so the inside is judged from Google Earth's bowl views.
- Close-up Google Earth views come out wider than ours from the same numbers; judge those by eye.
