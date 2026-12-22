# The 3D view's phone budget

_2026-11-21. Measured in the cloud on every ground the match view plays in, at each graphics level.
The phone run that settles the frame rate is still to come (below). This page is evidence; the
director sets the budget (rule 94: "the director sets the numbers once he has seen the phone")._

## How it was measured

`tools/perf/Oval3DPhone.tscn` builds the match view exactly as a match does (Oval3D with the ground's
model, the crowd on its seats, a fine day) and plays a seeded Fremantle v St Kilda match at 4x under
the broadcast camera (Oval3DBroadcast), at the phone's picture size (1080 x 1240). For each ground
and graphics level it records the triangles and draw calls each frame draws, the memory in use,
the time to build the scene and the renderer's own time.

- Triangles, draw calls and memory are the same on any device, so they carry straight over to a phone.
- The renderer times here come from a software GPU in the cloud, so only their ratios between grounds
  and levels mean anything. They are given relative to the plain stand on High.
- The same scene is the main scene of a separate measuring APK (export preset "Android 3D probe",
  package `...aussierulesdynasties.probe`, installs beside the game). On a phone it measures real
  frame times; see "What needs a phone" below.

Run it again with (in the cloud, prefix `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a`, or
Godot falls back to OpenGL and the numbers are not the Mobile renderer's):

    godot --path . --rendering-method mobile tools/perf/Oval3DPhone.tscn -- \
        levels=high,medium,low measure=1 size=1080x1240 out=rows.json [grounds=mcg,marvel] [shots=DIR] [aa=msaa2] quit

## What was too heavy, and what changed

| Problem | Before | Fix | After (High) |
|---|---|---|---|
| A ground's seats were one batch per colour: every seat in the ground drawn every frame, wherever the camera looked, and drawn again into each of the four shadow bands | MCG: 15.2 million triangles a frame | Seats drawn in 48 slices round the bowl (GroundModels.SEAT_SECTORS); the camera draws only the slices in view | MCG: 3.6 million |
| Marvel's seats are two meshes of a million triangles each; Moorabbin's Huggins Stand 550,000; People First two halves of 340,000. A mesh that big is always "near", so neither the view nor the detail levels ever cut it | Marvel: 11.9 million | Any model mesh over 200,000 triangles is cut into 32 pieces round the bowl when the ground loads (GroundModels.slice_big_meshes). Same triangles, same look; costs about 1.5 s more to load Marvel here | Marvel: 3.1 million |

## The graphics levels (Settings > Graphics)

High is the look as built and ruled, and stays the default. Medium and Low are for weaker phones.
Every level plays the same match; only the picture changes (scripts/ui/match/Oval3DQuality.gd).

| | High | Medium | Low |
|---|---|---|---|
| Sun shadow map | 4096, soft (best) | 2048, soft (cheapest) | 2048, soft (cheapest) |
| Shadow bands by distance | 4 | 4 | 2 |
| Each seat casts a shadow | yes | no | no |
| Supporters as 3D people | within 55 m (rule 2.92) | within 30 m | none: every supporter a card |
| Mesh detail threshold | 1 | 2 | 4 |
| Picture drawn at | full size | full size | three-quarter size, stretched |
| Grass blades round the ball | yes | yes | no |
| A late game's plain stand shades the wing | yes | yes | no |
| Light towers throwing the men's shadows at night | 4 | 2 | 1 |

Low keeps the soft shadow filter: the hard filter was tried first and lost the roof's shade on the
stands, so Marvel's seats showed bright under the roof. Low keeps the ground's own shadows for the
same reason (its roofs shade the stands and the wing).

## Every ground, every level

Triangles in thousands a frame (the mean over the measured frames, broadcast camera); draw calls a frame;
the renderer's time against the plain stand on High (software GPU, so ratios only); video memory in use
(textures, meshes and buffers, MB). "(stand)" is the plain stand a ground with no model plays in.

| Ground | Triangles (H / M / L) | Draw calls (H / M / L) | Renderer time (H / M / L) | Video MB (H / L) |
|---|---|---|---|---|
| optus | 3839 / 2985 / 1948 | 311 / 261 / 238 | 1.31 / 0.95 / 0.73 | 878 / 843 |
| mcg | 3593 / 2559 / 1880 | 237 / 219 / 206 | 1.36 / 1.02 / 0.76 | 821 / 785 |
| scg | 3446 / 2538 / 2181 | 216 / 201 / 209 | 1.37 / 1.04 / 0.85 | 887 / 853 |
| marvel | 2743 / 2729 / 2178 | 273 / 276 / 253 | (2026-11-22: modelled east offices and vents, landmark buildings, Southern Cross roof, harbour edge, rail gantries, the City of Melbourne massing for the skyline; landmarks +25k triangles and 10 draws, the massing +110k triangles and 2 draws; the roof's steel grid, lighting gantry, floodlights and six screens +31k triangles, no new draws) | 688 / 664 |
| gabba (2026-11-22, measured heights, overhanging upper tier, 37,286 seats; MCG 3332 / 3034 / 2426 on the same run) | 3018 / 2654 / 2101 | 343 / 300 / 301 | not measured against the stand | 687 / 653 |
| macpoint | 2859 / 1985 / 1683 | 386 / 371 / 376 | 1.15 / 0.96 / 0.72 | 783 / 750 |
| york_park | 2257 / 1795 / 1592 | 300 / 292 / 300 | 0.95 / 0.77 / 0.65 | 836 / 803 |
| moorabbin | 2227 / 2015 / 1793 | 239 / 235 / 243 | 0.98 / 0.83 / 0.68 | 794 / 762 |
| sky | 2173 / 1727 / 1487 | 353 / 339 / 343 | 1.00 / 0.77 / 0.59 | 785 / 752 |
| bruce | 2087 / 1423 / 1380 | 435 / 425 / 433 | 0.83 / 0.72 / 0.56 | 759 / 727 |
| cazalys | 1940 / 1771 / 1231 | 350 / 324 / 313 | 0.85 / 0.71 / 0.52 | 808 / 776 |
| (stand) | 1906 / 1696 / 1122 | 177 / 171 / 156 | 1.00 / 0.81 / 0.58 | 751 / 717 |
| ikon_park | 1771 / 1758 / 1464 | 186 / 188 / 195 | 0.75 / 0.73 / 0.56 | 793 / 762 |
| people_first | 1764 / 1752 / 1568 | 180 / 182 / 194 | 0.91 / 0.73 / 0.59 | 790 / 758 |
| football_park | 1585 / 1396 / 1280 | 233 / 233 / 241 | 0.83 / 0.70 / 0.53 | 814 / 782 |
| gmhba | 1548 / 1536 / 1328 | 132 / 134 / 141 | 0.88 / 0.70 / 0.58 | 840 / 809 |
| waverley_park | 1367 / 1355 / 1286 | 194 / 196 / 207 | 0.80 / 0.72 / 0.57 | 815 / 784 |
| blacktown | 1353 / 1230 / 1162 | 285 / 287 / 296 | 0.77 / 0.64 / 0.50 | 783 / 752 |
| jiangwan | 1260 / 1248 / 1160 | 264 / 266 / 274 | 0.73 / 0.64 / 0.53 | 750 / 719 |
| windy_hill | 1245 / 1233 / 1147 | 193 / 195 / 203 | 0.74 / 0.65 / 0.50 | 784 / 752 |
| bellerive | 1112 / 1100 / 1069 | 158 / 160 / 167 | 0.75 / 0.64 / 0.56 | 775 / 743 |
| hands | 1111 / 1090 / 1070 | 284 / 284 / 292 | 0.71 / 0.64 / 0.52 | 786 / 754 |
| engie | 1110 / 1098 / 1065 | 144 / 146 / 153 | 0.71 / 0.62 / 0.51 | 734 / 703 |
| whitten | 1108 / 1090 / 1068 | 209 / 211 / 219 | 0.71 / 0.61 / 0.48 | 1189 / 1157 |
| barossa | 1101 / 1079 / 1060 | 257 / 258 / 266 | 0.73 / 0.65 / 0.49 | 790 / 758 |
| norwood | 1097 / 1085 / 1059 | 184 / 186 / 198 | 0.70 / 0.59 / 0.49 | 751 / 720 |
| riverway | 1091 / 1078 / 1060 | 259 / 261 / 268 | 0.67 / 0.65 / 0.48 | 799 / 767 |
| summit | 1089 / 1077 / 1059 | 282 / 284 / 291 | 0.74 / 0.62 / 0.47 | 764 / 732 |
| waca | 1088 / 1075 / 1054 | 241 / 243 / 250 | 0.67 / 0.62 / 0.47 | 854 / 822 |
| subiaco | 1087 / 1075 / 1054 | 204 / 206 / 213 | 0.70 / 0.63 / 0.46 | 738 / 707 |
| north_hobart | 1063 / 1051 / 1042 | 246 / 248 / 259 | 0.69 / 0.61 / 0.51 | 805 / 773 |
| manuka | 1057 / 1045 / 1035 | 248 / 249 / 259 | 0.71 / 0.63 / 0.48 | 761 / 729 |

## A night game under the towers

At night a ground's own towers light it (scripts/ui/match/Oval3DTowers.gd, rule 2.82): a spotlight
from every tower (no shadow), and from the 4, 2 or 1 towers the level allows a light that throws
only the players', umpires' and ball's shadows (never the stadium's). The MCG, 1080 x 1240, a
measured 5 s at 4x, the same match by day and by night (`slot=night`, 2026-11-21, software GPU):

| MCG | Triangles (H / M / L) | Draw calls (H / M / L) | Renderer time, night against day (H / M / L) |
|---|---|---|---|
| Day | 3072 / 2436 / 1995 | 220 / 211 / 208 | |
| Night | 2465 / 1988 / 1513 | 158 / 159 / 158 | 1.37 / 1.08 / 0.98 |

Night draws less (the day sun draws the whole stadium into its shadow bands; the towers draw only
the men), but every pixel takes six more lights: High costs about a third more by night, Medium a
twelfth, Low the same. On a phone that struggles at night, Medium is the step down.

## What the numbers say

- The heaviest grounds on High draw 3 to 4 million triangles a frame (Optus, MCG, SCG, Marvel);
  most grounds about 1.1 to 2 million. Low saves most at the big grounds (Optus 3.8 to 1.9 million)
  and cuts the renderer's time by a third to a half everywhere: a quarter fewer pixels, no 3D
  people in the crowd. It keeps the ground's own shadows, so its triangles fall less than its time.
- The floor, about 1 million triangles at any ground and any level, was the 36 players and 7 umpires
  drawn and drawn again into the shadow map, not the ground. The players had no far detail levels at
  all (below), and now do.
- Draw calls stay under about 440 everywhere. Bruce Stadium (825 separate meshes in its model) and
  Macquarie Point are the most; merging Bruce's meshes would take it under 200.
- Memory was the bigger risk on a cheap phone, and is now compressed. The 3D view held about 750 MB
  of video memory before any ground loaded, most of it textures stored uncompressed: the guernsey
  atlas (assets/oval3d/kits_today.png, 8192 x 5120, about 210 MB with its mipmaps) and the Tripo head
  photos. Every ground's model kept its textures uncompressed too (embedded_image_handling=3, #1931);
  Whitten Oval's added about 440 MB. Now the atlas and heads are GPU-compressed (ASTC on a phone,
  high quality) and the grounds' textures are stored as Basis Universal. (2026-12-22: the atlas is gone. A match
  loads its two clubs' own guernsey pictures instead, 1024 x 512, about 2.8 MB each with mipmaps.) Measured on High:

  | | Before | After |
  |---|---|---|
  | Plain stand | 751 MB | 591 MB |
  | MCG | 821 MB | 661 MB |
  | Marvel | 865 MB | 640 MB |
  | Optus | 878 MB | 640 MB |
  | Whitten | 1,189 MB | 719 MB |

  The guernseys filmed close at chest height (capture_guernseys3d.gd: Collingwood, West Coast,
  Richmond, Hawthorn) differ by about 3 levels in 255 on average and look the same side by side; the
  grounds from the broadcast camera are indistinguishable. The table above was measured before the
  compression, so its video memory column is the old figure.

## The MetaHuman footballer (row 202 2d)

Matches now draw the MetaHuman body: about 79,500 triangles against the old body's 25,600. Measured
the same way at the plain stand and the three heaviest grounds, it added about 2.7 million triangles
a frame at every level, so Low barely helped (MCG Low 4.8 million).

The cause was older than the new body. The import makes each body's far detail levels, but every
player's body is rebuilt when a match loads (club_body, _skull, _kit_edges: guernsey cut, scalp,
kit edges), and a rebuilt mesh keeps only its full detail. So every player was drawn whole at any
distance and again in every shadow band, on any body. Oval3D._lodded now makes the levels again
from the rebuilt mesh, once per body (about 0.2 s), and the hair styles likewise (they are refitted
to the head at load). Same corners and the same look; each level is a shorter list of the same
triangles, picked by the graphics level's mesh detail threshold (1, 2, 4).

Triangles a frame (thousands) and the renderer's GPU time (cloud units, ratios only), Mobile
renderer, 1080 x 1240. "Now" is the MetaHuman with its levels and the edge smoothing below:

| | Old body | MetaHuman | Now | GPU: old / MetaHuman / now |
|---|---|---|---|---|
| Plain stand High | 1,986 | 4,688 | 1,230 | 479 / 1,310 / 495 |
| Plain stand Low | 1,360 | 4,024 | 509 | 231 / 656 / 224 |
| MCG High | 3,505 | 6,208 | 2,750 | 751 / 1,612 / 731 |
| MCG Medium | 2,682 | 5,397 | 1,894 | 362 / 844 / 361 |
| MCG Low | 2,153 | 4,817 | 1,302 | 268 / 749 / 264 |
| Marvel High | 3,210 | 5,912 | 2,454 | 1,528 / 2,324 / 1,472 |
| Marvel Low | 2,131 | 4,795 | 1,279 | 396 / 822 / 367 |
| Optus High | 3,768 | 6,471 | 3,013 | 920 / 1,720 / 859 |
| Optus Low | 2,175 | 4,840 | 1,324 | 338 / 737 / 295 |

Draw calls do not change (MCG 247 on High). Video memory does: the MetaHuman adds about 205 MB
(its rebuilt bodies, each club's cut with its 19 build shapes) and the detail levels about 70 MB
more, so MCG on High is 976 MB against the old body's 701. Still under the 1.5 GB line, but the
largest single item now; sharing one rebuilt body between more players is the lever if a phone
needs it. Players filmed close at four sizes on High and Low, with and without the levels, look the
same (no skin through the guernsey, no lost numbers or chevrons).

So with this body Low is near the 1 million line again at the big grounds, and under it at the plain
stand. The other grounds were not re-measured; they share the players, so expect the same saving.

## Edge smoothing (anti-aliasing)

Match 3D had none: a player's outline, a line or a goal post was a staircase. Each level now
smooths its edges by multisampling (Viewport.msaa_3d, Oval3DQuality "msaa"): High 4 samples,
Medium 2, Low none (its picture is drawn at three-quarter size and stretched, which softens edges
already).

- Multisampling, not FXAA. FXAA was tried: it smooths outlines but blurs the whole picture, and the
  guernsey numbers and the boards' names went soft with it. TAA is not available on the Mobile
  renderer.
- On a phone's tiled GPU (Mali, Adreno) the extra samples stay on the chip and are resolved there,
  which is why multisampling is the usual choice on phones. It is also what the hair's
  alpha-to-coverage cards need to draw soft strand ends; without it they cut off hard.
- Cost in the cloud: within the run-to-run noise at every level and ground (High with 4x is the
  table's "now" column). The cloud's software GPU is not a tiled GPU, so the phone run decides. On a
  PC the measuring tool takes `aa=none|msaa2|msaa4|fxaa` to cost each option against the level's own.

## How it looks on a phone (2026-11-22)

Captured at the oval's real size on a 1080 x 2400 phone (1012 x 1242, PitchView._fit_3d), not
blown up: tools/perf/Oval3DPhone.tscn now draws into a picture of that size, as the match does.
(Before this, its pictures and times came from a 1280 x 720 window although labelled 1080 x 1240.
Triangles and draw calls do not depend on it; the GPU ratios moved a little.)

- The softest thing in the picture is the film look's lens softening (rule 2.112): every pixel is
  55% a blurred copy of the picture. On players about 35 px tall it smears their outline and
  leaves a skin-coloured halo on the grass round each one. Without it the same frame is sharp
  (board in the project files: phone_look_board.png). It is the director's ruled look, so it is
  his to change.
- Low drew three-quarter size and stretched it bilinearly; it now stretches with FSR 1, which
  sharpens edges as it stretches, for about 1% more GPU time. Drawing Low at full size instead
  costs about 40% more (as much as Medium), so it stays three-quarter.
- Textures: the guernsey atlas, skin, heads, turf and crowd cards all have mipmaps; skin, heads and
  turf blades filter anisotropically. Nothing found drawn without mipmaps where it shrinks, apart
  from the guernsey number digits (filter_linear, row #1997's work).

## The budget (proposed, for the director)

Nothing here is settled until the director has seen the phone (rule 94). Working numbers, from
published guidance for low-end Android GPUs (Mali-G52 and Adreno 610 class):

- Low holds 30 frames a second on a low-end phone: under about 1 million triangles and 300 draw
  calls a frame, and the whole game under 1.5 GB of memory.
- Medium and High hold 60 frames a second on a mid-range or better phone (the 60 cap of rule 94).
- The open question O19 (match view worst 5% of frames under 33 ms) is the frame-time target.

Against that, Low is at or just over the triangle line at most grounds (1.0 to 1.2 million, the
players' floor) and up to 2.2 million at the eight heaviest; with the textures compressed every
ground's video memory is 590 to 720 MB. The phone run decides whether that is enough.

## What needs a phone

The cloud gives counts and memory, not frame times. To measure a real phone:

1. In the Godot editor on the PC: Project > Export > "Android 3D probe" > Export Project (debug),
   or `godot --headless --export-debug "Android 3D probe" builds/android/ard-3d-probe.apk`.
2. Install it beside the game (`adb install builds/android/ard-3d-probe.apk`), open "ARD 3D probe"
   and leave it: it walks every ground at High, Medium and Low (about 15 minutes), the table on
   screen. Screenshot it, or `adb pull` its user://oval3d_phone.txt.

That run gives each ground's real frame time and worst 5%, and says which level each phone needs.
