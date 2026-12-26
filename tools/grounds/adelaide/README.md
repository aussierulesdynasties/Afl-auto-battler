# Adelaide Oval in the game (row 202 2b)

The model is the one merged in #1856 (`.claude/review/adelaide`: `.claude/review/adelaide/tools/gen.py` writes `model/*.ply`, the Blender
proofs paint it with the procedural shaders in `.claude/review/adelaide/tools/shade.py`; `.claude/review/`
is in the private archive repo, not here). Those shaders only exist in Blender, so the game
gets its own version:

1. `python3 tools/grounds/adelaide/paint.py`: each material kind's pattern (concrete panels, membrane seams, steel
   sheets, glass, brick, copper, stone, Hill seat rows ...) painted as a tiling grey detail texture in `tex/`
   (no photo pixels).
2. `blender -b --python tools/grounds/adelaide/export.py -- <out>`: every part split by kind (the PLY alpha holds
   it), the vertex colours (the colours read off the photos) kept, UVs in metres over each texture's tile, a grass
   floor under the field hole, written as `adelaide.glb`; the 56,606 instanced seats as `seat_tmpl.bin` and
   `seats_seat_ao_<colour>.bin`. Copy the output to `assets/grounds/adelaide/`.

The glb paints with its vertex colours, which Godot's glTF reader does not do on its own: `GroundModels.VERTEX_COLOURED`
turns it on. The fence fit in `GroundModels.FIT` was measured with `tools/grounds/fit_fence`.

## The polish pass (26 Dec 2026)

Everything the 2025-26 photos show differently is built on the finished glb, not in `gen.py`. `BASE` is the folder with the untouched files
of 25 Dec (`adelaide.glb`, `seats_seat_ao_*.bin`, `buildings*.bin`, `landmarks.glb`, `seat_tmpl.bin`); run again and again, always from it:

1. `python polish.py BASE OUT`: takes the stands' fronts, roofs, backs, the lower bowl, the north end and the south front out and builds them from the
   photos (`shapes.py` the shapes and stand lines, `scoreboard.py` the old scoreboard and the hill screen, `hotel.py` the East Gate, the hotel and the
   pylons, `pitch.json` and `river_roof.json` measured outlines). Writes `adelaide.glb` and the four seat files. The three video screens are painted
   with the material `scoreboard`, which is the name the game looks for to lay the live score over them; the advert panels are switched off (dark).
2. `python around.py BASE OUT`: the two ground maps repainted (aggregate, asphalt, courts, pool, lawns, from the satellite picture) and `terrain.bin`:
   the land levelled to the turf's height within 138 m of the middle and under the forecourts, the South Gate's plaza with its own fall
   (`PLAZA` in polish.py, solved from the bollards). Before that the land lay up to 2.8 m over or under the buildings on it.
3. `python trees.py BASE OUT`: the crowns north and east of the ground set one by one from the satellite picture (the fig rows behind the Hill were
   missing), the figs' tops from the 2026 photo; writes `trees.bin` and `trees_col.bin`, and `near_trees.json` for the next step. Needs `terrain.bin`.
4. `python city.py BASE OUT city_tones.json`: the buildings behind. Wall tones measured building by building in the 2024 photo from the air
   (`city_tones.json`), roofs in the satellite picture (`roof_tones.json`), written as linear light for the `building_tint` of GroundModels' SURROUNDS;
   wrong heights put right; the tall blocks past 700 m, the hospital's ward block, the Festival Centre, the tennis centre and the hall with the dark steps
   by the South Gate modelled into `landmarks.glb`, with the trees by the gates leaf by leaf (node `land_trees`, the Gabba's `near_trees.py`).
   The buildings nearer than 700 m get GroundModels' own window bands (`facades`). The 51 m block that stood round the modelled cathedral is gone.
5. `python far.py BASE OUT`: the far land's colours (`bg_far_terrain` in `adelaide_backdrop_part1.glb`): the plain's suburbs and the dark blue Mount Lofty
   Ranges, which filmed cream. GroundModels' BACKDROP_RANGE lets the camera see them (they start 8 km out). The material is
   `adl_ranges`: GroundModels' RANGES_SHADER draws it one-sided and lets it go dark at night, fading from 1.3 to 2.6 km.
6. `python suburbs.py OUT` (after far.py): the suburbs from 1.5 km to the foot of the ranges in the same file and material: the land at its real heights
   (Norwood's `land`), about 15,700 houses standing where the satellite has roofs, each its own size, turn and tone and fewer the farther away, 12,100 trees
   where it has crowns, thickest in the parklands to the east, and the six towers past the near ground. The satellite is read for places and tones only.
7. `python ../face_right.py OUT/adelaide.glb OUT/landmarks.glb OUT/adelaide_backdrop_part1.glb` last.

The white roofs: painted at 240 they burnt out to pure white in the sun and lost their ribs. CLOTH, RIVER and EDGE (`shapes.py`, `polish.py`), the
Festival Centre's shells, the tennis dome and the bridge (`city.py`) are set so a sunlit shell films at the photos' value (sweetlime_2024: west 221, east 226,
Riverbank 242 of 255). The east and Riverbank roofs are cloth, ribs front to back; the west shells are sheet metal, seams .32 m apart the long way
(measured on chappell_2026), kept faint: a hard line crawls in rings from across the ground. The tennis dome has the photo's eight ribs.
A shell's top and underside lie 12 cm apart and are each drawn from their own side only (`ao_skin`, `ao_sheet`: one-sided). Drawn from both, the pale underside came
through the top in white patches from the air. Any new roof skin goes through `Ground.skin`.
The shells are built inside `with G.roof():`, in meshes of their own (`ao_west_roof`, `ao_east_roof`, `ao_river_roof`) that GroundModels' FULL_DETAIL draws at full
detail at any distance: in the import's coarser far copies the steel net 0.2 m under the skin stood up through it as bright patches.

Copy OUT over `assets/grounds/adelaide/`. The seat rule must read 0 failing (`tools/grounds/seat_check.gd`).

Seats: every row is laid by its own length, half a metre a seat, aisle to aisle (measured in the photos: .505 to .52 at the Chappell and Smith
stands, .49 to .51 at the Riverbank); the last rows stand clear of the walls behind them and the V columns stand where `riverbank_2026` and
`west_stands_2023` have them, so nothing runs through a seat. `python tools/grounds/seat_clear.py adelaide` (dry) then finds no seat in a wall. It
still offers to take 48 out as "nobody round them": the pairs along the walls of the six wheelchair platforms, which are really there
(`riverbank_2026`), so do not run it with `--write` here.
