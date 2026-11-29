# Legacy old grounds: stand heights, ground by ground (2026-11-29)

One page for every Legacy ground this thread owns: what each stand's height is, where the number comes from, how
far to trust it, and how the game's model compares. Heights are metres above the turf unless a row says otherwise.
Per-ground detail and the scripts are in each ground's `README.md` and `measure/`.

Grounds are in order of Legacy matches (`data/legacy/fixtures.csv`). Summit Park and Macquarie Point have no
matches and are left out.

## How the heights were found

- **Google Earth 3D.** For stands that still stand, the status bar reads the mesh's height under the mouse. At a ground well above sea level (Canberra, 612 m) the camera's altitude must be set to the ground's height (`ALT=612 ge3d/run.sh ...`), or the view sits 100 m above the turf and reads only grass. Google Earth has no 3D buildings in Shanghai (Jiangwan). `ge3d/run.sh` reads it on rays every 10° round the ground, 56-148 m out every 2.5 m (1,368 points). `ge3d/compare.py` then puts the model's top surface beside it at the same spots. The mesh is today's ground, so a stand that has been rebuilt since the Legacy years gives the wrong height. Readings come in whole metres (±1 m). Trees and nearby buildings read too, so each row below names the stand.
- **Shadows in dated aerials.** For stands that are gone, a roof edge's height is the gap between the edge and its shadow on flat ground. That gap is measured along the sun's direction, less the image's lean. The sun's direction comes from a light tower's shadow. Its height above the horizon comes from the date and that direction. The image's lean comes from the tower's head against its base. Error is about 5-10%.
- **Published figures.** These are used where a record gives one, such as the WACA's 70 m towers and Subiaco's 65 m towers.

## Per ground

| Ground (Legacy matches, years) | What we have | Source | Model check |
| --- | --- | --- | --- |
| **Subiaco** (505, 1990-2017) | North roof front 16.3-19.7 m; east and north-east 18.0-18.7; north-west and west two-tier 17.1-18.2. **South stand roof, back edge, 15.9 m above the street behind** (15.0-17.3, new). Three-tier west stand: 19-25 m, noisy. Towers 65 m. | Shadows on the turf, 2008 and 2016. South: shadow on Roberts Road, 18 May 2008 (`subiaco/measure/sshadow.py`). Towers: heritage record. | By-eye draft: 17-19 m all round and 23 m at two spots. It agrees with the north, east and north-west within about 1 m. The south and west can't be checked yet. |
| **Football Park** (438, 1991-2013) | West roof front about 20.5-22.5 m (17.4 m above the seat row its shadow hits). North-east tower about 54 m. | Shadows, 31 Dec 2014, the only afternoon frame. | The model's frame is not yet tied to the measuring frame. The 28 Jun 2015 and 16 Aug 2016 winter frames show the Northern Stand's shadow on the turf, but they are soft. They need the tower's base pinned before a height can be read. |
| **Ikon Park** (242, 1990-2005) | Roof fronts: east 12 m, north 10-12, north-east 15-16, south-east 12-16, south-west 10-11. The 1997-2005 west stand is gone. | Google Earth 3D (stands that still stand) | Model: east 14 m (2 m higher than GE), north 8 m (2-4 m lower), north-west 15 m. |
| **Waverley Park** (240, 1990-1999) | Members' stand: roof front 22 m, roof top 34 m. Public stands and towers: none (demolished 2002). | Google Earth 3D (members' stand) | Model members' stand 39 m at the top, against GE's 34 m (5 m higher). Public stands 13-16 m: unchecked. |
| **Whitten Oval** (84, 1990-1997) | None. The 1990s stands are gone, and their shadows in 2000-2005 fall away from the turf. | Needs period photos | Model 13-15 m on its east and north-east stands: unchecked. |
| **WACA** (55, 1990-2000) | Towers 70 m (published). Today's ground (after the 2021-23 works): west stands 18-20 m at 88 m out, rising to 31-33 m at 136-143 m; north side 19-24 m at 113-118 m; east and south 3-16 m. | Published; Google Earth 3D (`waca/measure/ge3d/r.json`) | Model (1990s): north stand 27.8 m against today's 19-23 (5-9 m higher); west 17.7-21 m against 18-20 (matches). The ground was rebuilt in 2021-23, so only stands that survived are a fair check. |
| **Victoria Park** (45, 1990-1999) | North-west four-level social club building (Bob Rose) **18-21 m**, 82-89 m out. North stands' roof **8-9 m** at 70-78 m. West (Sherrin) stand roof **12-13 m** at 75-90 m. The east R.T. Rush stand was demolished in 2011 (no height). | Google Earth 3D, 23 Jan 2024 imagery (`victoria_park/measure/ge3d/r.json`) | No model yet |
| **Accor Stadium** (45, 2002-2022) | Roof inner edge 40-42 m on the sides, rising to 55-57 m at 137 m out. Ends 26-30 m at about 105-110 m out. | Google Earth 3D (the roof is unchanged since the 2003 reconfiguration) | **Model about 2 m higher over the side roof, and 3-4.5 m higher at the ends** (end roof 32 m against 27-28). |
| **Marrara** (32, 2004-2026) | West grandstand roof front 15-17 m at 75 m. Towers 43-44 m. | Google Earth 3D (done 2026-11-23) | — |
| **Moorabbin** (24, 1990-1992) | Today's roofs read 9-11 m, but the 1990-92 west stand was gone by 2010. | Google Earth 3D (today's) | Era model: unchecked |
| **Windy Hill** (15, 1990-1991) | North-west grandstand roof **13-14 m** at 85-96 m. Elsewhere low (1-9 m, mostly trees and sheds). | Google Earth 3D, 23 Jan 2026 imagery (`windy_hill/measure/ge3d/r.json`) | **North-west stand matches (12.4-13.5 m against 13-14).** The model has a 12 m stand on the west (bearings 170-190, 73-78 m out) that today's ground doesn't have. If it is the 1990-91 stand, it needs a photo to check. |
| **North Hobart** (4, 1991-1992) | North-east stand roof 16-17 m at 97-110 m. South roof 11-12 m. | Google Earth 3D | Model north-east 15 m, 2-3 m lower. The hillside behind the west makes GE's other readings useless there. |
| **Sky Stadium** (3, 2013-2015) | Roof inner edge 19.2-21.6 m, top 22.6-22.8 m. Towers about 50 m. | LINZ 1 m surface model (2013-14) | **Model roof still a flat 29 m all round: 6-8 m too high.** Found 24 Nov and not fixed yet. |
| **Jiangwan** (3, 2017-2019) | None: Google Earth has no 3D buildings in Shanghai here (every reading is the flat ground, -3 to +3 m). | Google Earth 3D (no mesh) | Model terraces 7-9 m, a 15 m stand at bearing 20, towers 42-44 m: unchecked, needs photos. |
| **Hands Oval** (2, 2025-2026) | **New grandstand roof, south-west corner, 14.6 m above the paving** (14.0-15.3). North-east light tower **41.6 m** (39.8-43.5). | Shadows, 30 Oct 2025 aerial (`hands/measure/shadow_2025.py`). GE 3D is the 2022 mesh, from before the rebuild. | **Model grandstand roof 9.5-10.5 m: about 4-5 m too low.** Model towers 35 m: about 7 m too low. |
| **Bruce Stadium** (1, 1995) | Today's Canberra Stadium: north-west grandstand roof 20-26 m at 91-121 m out (bearings 100-150); east 14-20 m at 105 m; elsewhere 4-16 m near the ground, with trees and outer buildings 20-29 m beyond 125 m. | Google Earth 3D, camera at the ground's height (`bruce/measure/ge3d/r.json`) | Model (1995): north-west 18 m, about 2-8 m lower than today's stand; 5-11 m elsewhere. The 1995 bowl had a running track and different stands, so this is not a fair check; 1995 needs photos. |
| **Riverway** (1, 2019) | Grandstand (west side, bearings 170-210) roof 12-14 m at 95-100 m out. Elsewhere 8-16 m: the trees round the ground. | Google Earth 3D (`riverway/measure/ge3d/r.json`) | **Model grandstand 13-16 m: 1-2.5 m higher.** |

## Still open

- **Demolished stands with no shadow on flat ground**: Subiaco's three-tier west stand, Football Park's east and the Northern Stand, the Whitten Oval stands, and Waverley's public stands. These need period photos. The cloud can't download them (Wikimedia Commons blocks it), so they wait for the PC.
- **Ground level against turf** for the shadow heights measured from a street or paving: within about 1 m at Hands, not measured at Subiaco.
