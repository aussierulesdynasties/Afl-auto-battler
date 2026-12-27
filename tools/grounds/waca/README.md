# WACA, Perth (AFL years 1990-2000): exterior model

Row 202 step 2b. Copied from the 1992 aerial photo `p92.png` (kept out of this public repo); camera matched in `cam92f.json`.

**Camera warning (28 Nov 2026):** `cam92f.json` is biased at the east end. Against the
Google Earth placement of the scoreboard it puts the board's edges 36-73 px off and
draws it about 30% narrower than the photo (86 px against 123 px or more). Do not use
this camera to position or size east-side structures (scoreboard, SE light tower); use
Google Earth 3D and the registered aerials. `towfit.py` flags any column match whose
photo width is more than 1.5x off the projected width.
Textures are hand-made by `tex.py` (no photo pixels). Stadium only: no field, no posts, no nets,
no sponsor boards, no lettering (director 2026-11-18). Own fence kept.

## The model in the game (26 Dec 2026): `polish.py`

`python polish.py ORIGINAL.glb OUTDIR [PART1.glb PART2.glb backdrop_trees.bin]` rebuilds the ground on a measured plan with stepped rows and real seats and writes
`waca.glb` and `seats_*.bin`. ORIGINAL.glb is the model `build.py` left (none of it is kept).

- Plan: three 1987 State Library aerials and the 1992 one solved together on the towers, wicket square, aisles and roof
  corners (about half a metre). The camera warning above is about `cam92f.json` only; that camera is not used here.
- The fence is the traced one (`fence.npy`), about 84 m by 67.5 m from the middle. The boundary drawn before was 102.8 m by
  71.4 m and ran under the stands.
- With the last three files (the surroundings as they were before) it also does the land round the ground as in the 1992
  aerial: asphalt car parks with their bay lines, the cars in their own bays and colours, the white rail, dry verges, the
  street trees, the map's lawn and dry-grass colours; four houses the photo does not have are taken out.
- `yard.npz` + `region.py`: the bitumen, the scoreboard's slab and the lawn between the stands and the streets, and the land cut to meet them.
- Scoreboard (27 Dec): the hand-worked board of 1990-2005 with its clock gable; the game's live score is its middle (`sbface`). The two boards beside it are blank.
- Behind the Lillee-Marsh Stand: the police headquarters and its street front, from the 1987 and 1992 aerials.

## The first model (18 Nov 2026)

- `waca.glb`: the textured model.
- Rebuild textures: `python tex.py tex`
- Rebuild model + photo-camera render (Blender 5.2, run from this folder):
  `WACA_TEX=1 blender -b -P build.py -- out/waca_tex.glb out/r92t.png`
- Close-ups: `blender -b -P turn.py -- OUTDIR 0`; 96-frame turntable: `-- OUTDIR 96`
- Boards (photo | render | 50% overlay, part boards): `python boards.py`
- Proofs: `.claude/review/waca_*`
