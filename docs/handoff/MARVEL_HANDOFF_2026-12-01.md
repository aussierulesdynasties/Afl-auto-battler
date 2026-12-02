# Marvel Stadium handoff (1 Dec 2026, updated 21:00 AEDT)

Latest: the person plans to archive the project ("get everything finished, dont start new tasks"). Final state is [MARVEL_OPEN_ITEMS.md](MARVEL_OPEN_ITEMS.md) section G. pc16 (archive .claude/review/marvel/lighting/pc16/, commit b8e516a) checked head 4e4f7838a; the last push (night fill halfway, neutral overcast, NewQuay quay wall, side-on cow, assets pin 9077d072) is not PC-checked: run pc17 first.

For the next Claude account picking up "Finish Marvel Stadium completely" cold. Read this, then
[MARVEL_OPEN_ITEMS.md](MARVEL_OPEN_ITEMS.md) in this folder (the to-do, sections A-G), and `LIGHTING_REVIEW.md`
in the project files folder `marvel-complete/` (not in this repo).

## 1. The person's orders and rules (in force)

- Order: "get marvel 100% complete, then MCG, then Optus." **MCG is PAUSED** (person, 1 Dec 01:27 AEDT) until every
  Marvel item, lighting included, is done.
- "Done" / "100%" means the open-items list is EMPTY, shown with real-photo side-by-sides. Never call Marvel done
  while any row is open, even "logged for later".
- 1 Dec 17:56 AEDT: "dont use it to fix already approved views / im tired of working on marvel / just get current
  todos fixed for marvel and then show me". So: **do not rework approved views** (Camera 1 pre-game shot, the
  Stadium Square sign, the gates already signed off). Fix only open rows. Then show the person before/after boards.
- Lighting must cover morning, early afternoon, mid afternoon, dusk/twilight, night x every weather x roof open
  and shut, and respect the architecture, light positions and roof. **Marvel's roof is always shut on a rainy day.**
- Find references yourself. Don't send the person to find photos (they called the instructions "meaningless word
  vomit" and then "ill leave it to you"). Street View at ground level is welcome: "use it more often"; 2019 imagery
  is "recent enough". Google Earth is cleared; never raise licence concerns.
- Show images at every step. Give times in Sydney time (AEDT). Short plain messages, no jargon, no bare PR numbers.
- Don't hold PC GPU work for League of Legends: the person says "keep working" and will say if it lags (they were
  annoyed on 1 Dec 19:55 when a check waited: "start / like i said").
- Repo rules: CLAUDE.md (merge every green PR, fix red at once, run touched suites before a push, one push per
  20 min, no rebase/force-push, ground models published with `tools/ground_assets.sh publish`, never `git add`;
  review imagery only in the private `aussierulesdynasties/afl-review-archive`).
- The skill `afl-3d-modelling-rules` is mandatory for 3D work.

## 2. Where the code is

- Branch `claude/project-thread-0cwdkd`, PR #2432 "Marvel: dusk windows, dark towers, navy wall by Gate 7, Gate 4
  walk, pink plaza, NewQuay marina" (squash auto-merge on; body has "Part of row 202."). The earlier `plan` check
  failure was only the missing row line, fixed 1 Dec 19:40 AEDT and re-run.
- Commits on it after the PR's first head (07930d9e7), pushed 1 Dec ~20:30 AEDT:
  - wet film mirrors the city glow; the roof's olive underside reads grey seen from above (soffit uniform);
  - rain haze colour follows the hour (`Oval3DRain.haze_colour`); night fill neutral (`Oval3DTurf._night`);
  - painted-window lighting only above 22 m (`oval3d_stand.gdshader`, the pc15 regression); coil hook lowered.
- Ground assets lock: pinned `aeeae775` (ard-asset-pipeline, branch ground-assets). If main's lock moved, merge main,
  run `tools/ground_assets.sh fetch`, rebuild if needed, `publish` again and commit the lock.
- Key files: `tools/grounds/marvel/landmarks.py` (square, navy face `navy_block_face`, pink plaza `pink_plaza`,
  marina `pontoons`), `gates.py`, `land.py` (`newquay_water`), `fit/deck_abut.json`;
  `scripts/ui/match/Oval3DTurf.gd` (all lighting), `oval3d_stand.gdshader`, `GroundModels.gd`, `Oval3DRain.gd`.
- Builds: `python3 tools/grounds/marvel/landmarks.py`; gates need Blender (`BLENDER=<blender> python3
  tools/grounds/marvel/gates.py`); then `godot --headless --path . --import`.

## 3. How to check renders

- Cloud (lavapipe, can't judge colour/foliage; ~5-9 min each, never two at once or memory runs out):
  `GROUND_LOOK_SIZE=960x540 GROUND_LOOK_LIGHTS="night/wet;early_afternoon/perfect/open" VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile --script tools/visual/ground_look.gd -- OUTDIR marvel cam1:62,10.6,168,22,22,118,60`
  (lights are `;`-separated; name:px,py,pz,tx,ty,tz,fov per camera). If there is no lavapipe ICD:
  `apt-get install -y mesa-vulkan-drivers`.
- PC (the judge for colour): the person's PC (Ryzen 7 9700X, RTX 4070 SUPER) via a Remote Control session. Work in a
  fresh clone under `D:\Temp\claude\...`, take the GPU lock `D:\Temp\claude\gpu_owner.txt`, `tools/epic_assets.sh
  fetch` + `tools/ground_assets.sh fetch`, import, run `ground_look.gd` with the full grid (5 times x perfect
  open/shut, wet, hot x cameras air, bowl, cam1, plus a city camera and the new spots), measure, push frames and a
  README to the archive under `.claude/review/marvel/lighting/pcNN/`, then delete the clone and clear the lock.
  NEVER touch `Documents\GitHub\Afl-auto-battler` (a 5 Nov copy with 170 unsaved edits) or tide-of-orcs.
- The to-do and references live in the project files folder `marvel-complete/` (OPEN_ITEMS.md copied here as MARVEL_OPEN_ITEMS.md, LIGHTING_REVIEW.md, refs/).
- Latest PC check: **pc15** (1 Dec 19:55-20:08 AEDT, head 07930d9e7): archive commit 07c5efd0, folder
  `.claude/review/marvel/lighting/pc15/` (48 grid frames, 3 city, 21 spots, pc14-vs-pc15 board, 11 zooms).
  Next check is pc16, on the pushed head, to verify the 22 m window fix, the hook, haze and night fill.

## 4. Open items with the exact next step (full table in MARVEL_OPEN_ITEMS.md)

1. **pc16** on the new head: confirm the cow/bench/tree no longer light at dusk/night (fault A), hook under the
   roof edge, wet air views, night facades not green.
2. **E3 wet night paving teal** (cloud 55,58,61): ruled out the rain haze, the night balance and the street light.
   Next: print the paving material's `refl_*` and `amb_*` at night/wet outside view; test the rain-drop material
   (`Oval3DRain`, RAIN_GREY x1.03/x1.08) and the wet film term in `oval3d_stand.gdshader` (`sky_w`).
3. **E4 wet air**: check whether the rain haze is even on for the outside/air view at Marvel (`_apply`'s first pass
   runs with the roof shut, `wet` false, so `Oval3DRain.haze(env, false)` may switch fog off). Find what lifts the
   wet night air view (pc9 grid board `lighting/15_pc_full_grid_air.jpg`).
4. **E1 wet mirror**: Mobile renderer has no SSR; a reflection probe showed nothing. Needs a cheap planar/mirror pass
   or faked reflections of the columns, glass and sign on wet paving.
5. **E2 dusk windows** read as dull beige panels (brightest luma 163 vs lit window 203): raise the dusk brightness
   (`sqrt(oval_night)` factor in TOWER_SHADER, backdrop shader and the stand shader) without bringing the patchwork back.
6. **E5**: cream/grey sawtooth along the band between roof and outer wall from the air at night; warm sliver behind
   the left scoreboard and faint teeth on the right band in the shut bowl; then compare shell and underside with photos.
7. **B6 cow plaza**: make the cow read as a black-and-white cow (bigger white patches), the plaza over water
   needs its edge wall; smooth the 1 m stair-step shoreline (terrain grid is 5 m; build a quay wall from the OSM line).
8. **B7/B8 NewQuay**: join the main walkway's land spur to the quay (5.5 m short); smooth the stair-step quay edge;
   identify the 217 white marks in the water (piles or boats) against the satellite. NewQuay is across the harbour,
   not next to the stadium (person, 1 Dec).
9. **B5**: square columns one colour in sun and shade, trees slightly yellow (judge on PC).
10. **D6**: sign glass is flat dark blue where the photo reflects sky and balconies; stepped slivers on the M's
    slanted returns at 12 degree zoom; 14 single-pixel specks on the fascia top edge (mobile renderer only).
11. **F1** Gate 4 south dark diagonal band and darker rounded slab; **F2** Gate 5 deck ring outlines (verify against
    refs/gate5); **F3** navy face lamp unlit at night (check the photo).
12. **D2** whole-ground PC colour check, then **before/after boards** for the person, then D5 (their sign-off).

## 5. The person's references (all in `refs/` in the project files folder `marvel-complete/`, not in this repo)

- `gate7_navy/sv2019_navy_face.png`, `sv2019_jun_gate7_spiral_mural.png`: the navy face west of Gate 7 (Gate 8's
  block L), coil hook top just under the roof edge.
- `gate5/person_1-4.png` (Nov 2025: no enclosure, so A1's "grilled drum" is closed as not there).
- `gate4/person_1-2.png`: the Corporate Entry block and the level walk to NAB.
- `pink_plaza/person_1-2.png` (2014): pink paving, "a weird looking cow upside down in a tree".
- `newquay/person_1-3.png`, `person_aerial.png`, `person_central_pier_2014.png`, `person_newquay_rd_2014.png`.
  Harbour Esplanade runs beside the stadium; NewQuay is the far side of the harbour.

## 6. After Marvel

MCG next (paused; its gates/plazas PR #2412 merged; thread "Finish MCG"), then Optus. One stadium at a time.
