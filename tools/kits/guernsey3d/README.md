# Guernsey copied from its photo, onto the 3D player

Director, 2026-11-18: "copy the real guernsey EXACTLY ... THE ENTIRE GUERNSEY ... only remove the sponsors".

Each club's guernsey is cut to its own photo's outline (hem, width, armholes, neck) and wears the
photo's design as a picture. Run from a work folder holding `ref/CODE_front.png`, `ref/CODE_back.png`
(the shop photos) and `orig_mh.glb` (the uncut body: `git show 24541c278:assets/oval3d/player_mh.glb`).

1. Trace the photo into a flat design, sponsors filled with the colour round them
   (palette = the cloth colours; boxes = x0,y0,x1,y1 of each sponsor or logo on the 2000 px photo):

       python trace.py ESS front "#271F25,#F4062F" "930,500,1070,610;690,590,920,730;1050,600,1330,700;1110,1430,1320,1580;840,200,1170,250" design_ESS_front.png
       python trace.py ESS back "#291F26,#F4082F" "790,320,1200,450;520,1585,610,1635" design_ESS_back.png

2. Cut the body's guernsey to that outline (smoothed below the chest, holes filled, the hem panel
   skinned to the shorts, front/back split on the guernsey's depth-middle as Oval3D._depth_middle):

       python recut5.py orig_mh.glb wrap5_ESS.glb ESS

3. Put the design into the atlas cell (outside the outline each pixel takes its nearest clean
   inside pixel, so no edge streaks): `python fillcell.py ESS 4 kits_today.png`
   Then `python refill.py kits_today.png kits_today.png ESS`: the 3D jumper reaches a few dots past the
   photo's outline, so outside the photo each row carries its edge colour straight out (sides, armholes),
   each column its top colour straight up (shoulders) and its hem colour down. Stripes then run on
   straight instead of splitting on a slant. It also holds three picture repairs (Collingwood's collar
   notch, the Bulldogs' back bands at the front's rows, West Coast's armhole sliver on the back).

4. Capture (`tools/visual/capture_guernseys3d.gd -- OUT ESS [rest|idle]`) and board it:
   `python board.py ESS OUT board_ESS.png` (photo | model | 50% overlay, front and back).

Done for all 18 clubs and Tasmania (cuts in assets/oval3d/cuts/<CODE>.res, loaded by
Oval3D.club_body for the MetaHuman body). Sydney and the Western Bulldogs have their own fixes in
club_fixes/syd_*.py and wbd_*.py. The match view draws the MetaHuman body (player_mh.glb) in every match, so every match shows
the cuts.

## Flat pattern (director 2026-11-19, "Yes, all clubs"; done for NTH and STK)

The guernsey is unfolded into a flat pattern (front half in the cell's left square, back half in its
right), and the photos are copied onto it once. Cloth turned more than 70 degrees from a photo's
camera takes the nearest face-on cloth's colour, so the shoulders and sides don't streak.

5. Unfold: `python unwrap.py CODE` -> unwrap_CODE.json (xatlas).
6. Cut with the pattern: `godot --headless --path . --script tools/kits/guernsey3d/cut_res.gd -- wrap5_CODE.glb CODE unwrap_CODE.json`.
   The cut is made from the MetaHuman body, so it is private: `tools/epic_assets.sh publish "why"`
   (or `... publish "why" assets/oval3d/cuts/CODE.res` for a new club), never `git add` ([EPIC_ASSETS.md](../../../docs/EPIC_ASSETS.md)).
7. Bake (PLANAR = an atlas where step 3 put the photos in CELL): `python bake_unwrap.py CODE CELL PLANAR kits_today.png`.
   It also writes texels_CODE.npz for club fixes that paint by place on the body.
8. St Kilda then: `python club_fixes/stk_panels_uw.py kits_today.png 14` and
   `python club_fixes/stk_neck_uw.py kits_today.png 14` (in that order).

## Clean edges, armholes and folds (work list row 218; every club, 2026-12-22)

The drawn pictures (steps 3, 7, 8) are `tools/kits/pictures/kits_today.png` and `kits_clash.png`. The game doesn't read
them: it reads one small picture a club, made from them by step 12. Work folder: `KIT_WORK`, holding `ref/` as above.
The scripts are in `smooth/`.

9. A new cut's armholes and neck, smoothed onto one clean line, with the cloth given a thickness and skin under its edge:
   `godot --headless --path . --script tools/kits/guernsey3d/smooth/dump_body.gd -- $KIT_WORK/dump BASE,CODE`,
   `python smooth/armhole.py CODE`, then `godot ... --script .../smooth/write_cut.gd -- $KIT_WORK/new CODE`.
   The skin carries on 17 cm under the cloth (UNDER) and the cloth has an inside for 24 cm (Oval3D.LINING): with less, the
   crowd shows through the back of the armhole when he puts his arms up for a mark. Film that pose after any change here.
   `armhole.py` also hangs the guernsey on the man (`fit.py`): the photos of step 6 are mostly of a guernsey lying flat, as wide at the
   waist as at the chest, and worn like that it made every player look fat (director, 2026-12-22). So every club's is in at the waist and
   falls straight from the chest, on every build, by the widths and depths at the top of `fit.py`. Move those and `Oval3D.SHORTS_LINE`
   together: the shorts must stay behind the guernsey. `run_guernseys_tests.gd` checks the waist and the belly.
   Run it on a cut fresh from step 6, never twice on the same one. Private, like step 6. Canberra (his own design, no shop
   photo) wears the Bulldogs' cut: copy WBD.res to CANB.res.
10. Take the painted collar and armhole bindings out of the pictures; the game draws them by distance from the cut edge:
    `python smooth/trims.py IN.png OUT.png data/kits_today.csv`.
11. The clubs whose designs are plain shapes, redrawn at the places measured off their photos:
    `python smooth/redraw.py PICTURE.png ORIGINAL.png data/kits_today.csv` (ORIGINAL: the picture before step 10, for the badges).
    The clash pictures the same, after the home ones (some wear the home design in other colours), from the clubs' flat drawings and
    photos: `python smooth/redraw_clash.py kits_clash.png ORIGINAL.png kits_today.png`. Its HALF and TURN say how the way round the
    body lies in the picture, measured off the finished cuts, so a stripe is straight on the cloth and its ends meet at the side.
    A club on a flat pattern (St Kilda, North) is laid on it through the cut itself: both scripts need `KIT_WORK` with
    `new/CODE.json` and `.bin` (step 9) and the shop photos in `ref/`. Fremantle's away side panels are traced from the photo
    (`tools/kits/marks/fre_side.png`). A collar that stops short of the front (Fremantle, Bulldogs away) is not painted: the
    csv's `collar_end` says where it ends and `collar_lip` gives a second colour inside it.
12. The game's pictures: `python tools/kits/guernsey3d/edges.py` -> `assets/oval3d/kits_today/CODE.png`, `kits_clash/CODE.png`
    (distances to the colour edges, up to four colours: the csv's `colours`). Keep them imported Lossless: graphics-card
    compression runs one colour's edge into the next and every edge goes ragged. A new club's picture goes in
    `tools/epic_guard_allow.txt`.
13. The folds, one set for every club (`assets/oval3d/kits_folds.png`), from a loose guernsey draped on the body in Blender:
    `dump_body.gd -- $KIT_WORK/dump WBD done`, then
    `blender -b -P smooth/folds_drape.py -- $KIT_WORK/dump WBD 0.035 12 0.02 8 0 a.npz` and `... WBD 0.02 16 0.015 8 6 b.npz`,
    then `python smooth/folds_bake.py assets/oval3d/kits_folds.png b.npz:0.8 a.npz:0.6`.
    No fold is steeper than STEEP, and the front low down is nearly flat: steeper creases read as smudges under the
    number and bunched at the groin at a run.
14. `python smooth/headskin.py SRC DST` painted the grey strap out of the head's skin maps (the brown streak on Geelong's
    shoulders). Only needed again if the head maps are ever exported again.
15. Arms up, after step 9 on every new cut: the armhole's edge even, the strap lying on the shoulder, and the bare shoulder, armpit and neck smooth beside it:
    `godot --headless --path . --script tools/kits/guernsey3d/smooth/arms_up.gd -- out DIR CODE,CODE`,
    `python tools/kits/guernsey3d/smooth/arms_up.py DIR CODE,CODE`, then the first line again with `in` for `out`.
    Once a cut, and it refuses a second time. It moves cloth only near the armholes and the neck (above 1.55 m), and never the
    pattern or the colours. Film a man with both arms up, close and at the match's cameras, front and back, after it. Lines that
    show at the match's cameras and never close up are not the cut's: they are the distance models (`Oval3D._levels`).
