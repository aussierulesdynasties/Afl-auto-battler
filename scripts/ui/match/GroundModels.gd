class_name GroundModels
extends RefCounted
## Every ground's 3D model in the match view (row 202 2b): which model a ground plays in, and how
## it is laid on the match's ground so its boundary fence meets the one the match is played inside.
## The match view (Oval3D) and the stadium fly-through both build a ground through instantiate().
##
## A model lives in assets/grounds/<slug>/: <slug>.glb, or <slug>_part1.glb, _part2.glb ... when it
## is split under GitHub's 50 MB, plus optionally its seats drawn as one seat many times
## (MultiMesh): seat_tmpl.bin (or seat_tmpl_<colour>.bin for that colour) is the seat as float32
## triangles, seats_<colour>.bin a row-major 3x4 transform per seat, in the model's own metres.
## Seat legs drawn the same way (leg_tmpl.bin, legs_<colour>.bin) are part of the stand: nobody sits on them.

## Where every ground's model folder lives.
const DIR := "res://assets/grounds/"
## How far the fence stands outside the boundary line (Oval3D.FENCE).
const FENCE := 6.0
## How far in front of the fence the ring of fence signs stands (m), at every ground (Oval3DScreens).
const SIGNS_IN := 1.0
## A model mesh bigger than SLICE_OVER triangles is cut into SLICES pieces round the bowl (slice_big_meshes).
const SLICE_OVER := 200000
## How many pieces a big mesh is cut into round the bowl.
const SLICES := 32
## Grounds whose model is cut at a smaller size, and into how many pieces: [triangles over, pieces].
## The Gabba's 130,000-triangle bowl, drawn whole, cost more triangles than its 12 pieces cost draw
## calls (each piece is culled by the camera and by every shadow band on its own).
const SLICE_AT := {"gabba": [60000, 12]}
## A ground's seats are drawn in this many slices round the bowl, so only those in view are drawn.
const SEAT_SECTORS := 48
## The model sits this far under the match's turf, so its own grass never fights the turf for a pixel.
const UNDER_TURF := 0.1

## The ground (GameDB.ground_key) -> its model's folder.
const GROUNDS := {
	"MCG": "mcg", "Marvel Stadium": "marvel", "Optus Stadium": "optus", "SCG": "scg",
	"GMHBA Stadium": "gmhba", "People First Stadium": "people_first", "Engie Stadium": "engie",
	"Bellerive Oval": "bellerive", "Manuka Oval": "manuka", "Norwood Oval": "norwood",
	"Waverley Park": "waverley_park", "Windy Hill": "windy_hill", "Moorabbin Oval": "moorabbin",
	"Ikon Park": "ikon_park", "Whitten Oval": "whitten", "Football Park": "football_park",
	"Subiaco Oval": "subiaco", "WACA": "waca", "York Park": "york_park",
	"Cazaly's Stadium": "cazalys", "North Hobart Oval": "north_hobart", "Bruce Stadium": "bruce",
	"Riverway Stadium": "riverway", "Barossa Park": "barossa", "Sky Stadium": "sky",
	"Jiangwan Stadium": "jiangwan", "Hands Oval": "hands",
	"Blacktown International Sportspark": "blacktown", "Summit Park": "summit",
	"Macquarie Point Stadium": "macpoint", "Adelaide Oval": "adelaide", "The Gabba": "gabba",
	"Traeger Park": "traeger", "Victoria Park": "victoria_park", "Marrara Oval": "marrara",
	"Mars Stadium": "mars", "Accor Stadium": "accor",
}

## Each model's boundary fence, measured off the model (tools/grounds/fit_fence.py: an ellipse
## fitted to where a level line 0.5 m above the arena floor first meets the model, looking out
## from the middle): [centre x, centre z, arena floor y, long axis in degrees from +x towards +z,
## half length, half width], in the model's own metres. The MCG's floor is the 4.2 m its loader
## was built on (#1843); its drain line sits a metre lower. Bellerive and Windy Hill were refitted to
## the fence the game draws (tools/visual/preinspect_grounds.gd, 2026-11-21): the first fits left a
## stand up to 20 m inside Bellerive's boundary and Windy Hill's turned 6 degrees off. GMHBA's is the
## largest ellipse its front-row seats all stand outside (2026-11-22, the seat rule): the first fit ran
## through the Reg Hickey Stand's first three rows and the first row elsewhere.
const FIT := {
	"mcg": [0.53, 0.39, -4.2, -3.3, 87.19, 73.39],
	"accor": [-0.4, 1.85, -5.1, -80.0, 84.4, 64.4],   # the oval lay-out: the largest ellipse every front row stands outside (tools/grounds/accor/polish.py), the pitch 5.1 m under the street
	"marvel": [-0.02, -0.03, 5.4, 70.6, 90.45, 75.93],
	"optus": [-27.32, 5.16, 0.0, -11.07, 88.91, 69.92],   # bowl front ring from Google Earth (tools/grounds/optus/survey)
	"scg": [0.34, 6.68, 0.05, 85.8, 84.43, 72.25],
	"gmhba": [-7.57, 12.33, 0.02, -69.24, 91.38, 63.22],   # 26 Dec 2026: the largest ellipse every front seat stands outside (tools/grounds/gmhba/polish.py)
	"people_first": [-0.72, 0.04, 0.02, -72.6, 85.68, 71.12],   # the largest ellipse every front seat stands outside, as GMHBA's; the ground is laid on its traced boundary
	# ENGIE: refitted to the fence as it stands today (tools/grounds/engie/polish.py): a 158 x 125 m field (the real one is
	# 164 x 128, its line 3 to 5 m off the fence in places where the game keeps 6 m).
	"engie": [-2.14, -6.41, 0.0, -44.8, 85.1, 68.3],   # 26 Dec 2026: the largest ellipse every front seat stands outside, as GMHBA's; its middle and axis are within 2 m and 1 degree of the 2024 photo's field
	"bellerive": [0.31, -0.64, -0.02, 68.7, 86.9, 66.77],
	# Manuka: rebuilt 2026-11-22 round the OSM pitch outline (tools/grounds/manuka/model); an ellipse fitted to that fence.
	"manuka": [4.68, 5.03, 0.0, -80.0, 85.94, 72.31],
	# Norwood: the rebuilt model (tools/grounds/norwood/model), origin the centre circle. Laid on the
	# painted boundary traced on Google Earth's top-down mosaic (2026-11-22): goal line to goal line
	# 163.9 m, 107.8 m across the flanks (published 165 x 110). The real boundary is squarer than any
	# ellipse and its flanks sit 2.5 m east of the goals' line, so this is the seat-safe ellipse with the
	# smallest worst miss: goals and centre square 2.4 m east of the real ones, flanks within 0.6 m
	# between the 50 m arcs, pockets 5-12 m inside the real line.
	"norwood": [2.4, 0.2, 0.0, 88.5, 87.93, 60.25],
	"marrara": [-0.94, 1.71, 0.0, 89.97, 90.97, 72.54],   # its fence off the satellite picture and photos 07 and 18 (tools/grounds/marrara/parts.py)
	"victoria_park": [18.4, 17.4, 0.0, 7.5, 86.5, 69.4],   # its fence off the satellite picture (tools/grounds/victoria_park/parts.py)
	"waverley_park": [-1.08, 5.64, 0.0, -34.6, 92.9, 71.99],
	"windy_hill": [6.01, -11.01, 0.05, 1.4, 78.42, 67.69],
	"moorabbin": [0.88, -2.15, 0.0, -57.5, 86.73, 69.48],
	"ikon_park": [44.35, -22.32, 0.0, 10.1, 84.68, 73.85],
	"whitten": [146.34, -76.06, 0.0, -82.1, 96.9, 72.28],
	"football_park": [0.0, 0.0, 0.0, 90.0, 88.5, 72.5],
	# Subiaco Oval: rebuilt from the 2014 aerial and the photos of about 2000 (tools/grounds/subiaco/polish.py); the old model stood turned half round and 7 m south.
	"subiaco": [-3.2, -16.97, 0.0, 0.49, 95.46, 65.58],
	# The WACA: the largest ellipse inside its fence, traced off the 1987 and 1992 aerials (tools/grounds/waca/polish.py); the old one was 34 m too long.
	"waca": [9.58, 4.54, 0.0, 1.66, 84.4, 67.5],
	"york_park": [-2.24, 0.38, 0.0, -64.6, 86.89, 70.56],
	"cazalys": [-1.21, 3.69, -0.01, 61.13, 87.49, 75.22],
	"north_hobart": [-6.71, 0.91, 0.0, -43.8, 81.59, 60.47],
	# Bruce (26 Dec, tools/grounds/bruce/polish.py): the inside of the fence measured on the 1990 vertical and two photos of 18 April 1990
	"bruce": [21.06, -39.45, 0.4, -56.81, 99.85, 63.22],
	"riverway": [-0.41, 1.12, 0.0, -89.9, 86.05, 72.72],
	# Traeger Park's fence is no full ring (none along the stand), so this is fitted to its turf
	# edge traced off Google Earth (tools/grounds/traeger/measure/outline_model.json), which the
	# fence follows (fix_r15.py), not by fit_fence.py.
	"traeger": [4.17, -8.65, -0.05, -91.82, 91.8, 73.94],
	# Barossa Park: the fence ellipse fitted to the grass edge traced on the 2026 mosaic (rms 0.31 m,
	# tools/grounds/barossa/plan.py FENCE).
	"barossa": [0.163, 0.467, 0.0, 72.716, 86.139, 65.766],
	# The other first drafts (#1930) are built round their fence: centre at the origin, floor 0.
	# Jiangwan: the 2017-2019 AFL oval, its fence placed from the match photos (tools/grounds/jiangwan/polish.py).
	"sky": [0.67, -0.22, -0.05, -78.8, 83.35, 64.92],
	"jiangwan": [0.3, -3.7, 0.0, 62.0, 87.0, 67.4],
	# Hands Oval and Summit Park: rebuilt round fences refitted to the grass edge traced on the 2026
	# mosaic (tools/grounds/legacy/<slug>/measure/fence_line_enu.json). Hands: the largest ellipse inside
	# its egg-shaped fence (fence_fourier on the measured grass edge), so the boundary never crosses the
	# fence; the gap is 0-5.2 m, median 2.1 m.
	"hands": [-1.04, 0.76, -0.05, -58.6, 92.68, 71.45],
	# Blacktown: the ellipse closest to its traced fence curve (tools/grounds/blacktown, 2026-11-22).
	"blacktown": [-4.86, -2.37, 0.0, 78.5, 85.15, 74.82],
	# Summit Park (see Hands above): fit_fence's ellipse through the built fence, which is near an ellipse (0.29 m rms).
	"summit": [-2.47, 1.71, -0.05, -73.9, 86.5, 72.17],
	"macpoint": [0.0, 0.0, 0.0, 35.0, 85.0, 72.0],
	# Adelaide Oval's model (#1856) exported for the game by tools/grounds/adelaide/export.py, and the
	# Gabba's model (tools/grounds/gabba), measured the same way.
	"adelaide": [-0.4, 1.37, 0.0, -102.0, 91.36, 65.7],
	"gabba": [2.47, 3.47, 0.0, 175.0, 86.88, 73.71],
	# Mars Stadium (tools/grounds/mars): its fence is one smooth curve fitted to Google Earth's straight-down
	# trace (qa/fit.py, 0.22 m rms), 169.4 x 139.0 m; this ellipse fits it to 0.45 m rms.
	"mars": [-5.4, 5.43, 0.0, -58.1, 84.07, 69.23],
}

## The surrounds' models that are office blocks (their glass lights some windows at night).
const WINDOWED := ["landmarks", "far_buildings"]

## The land round a model that ends at its own street (in the model's metres): the ring from
## `inner` (under the model's paving) out past the horizon, at `y` just under its street, so the
## stadium does not stand on an island in an empty world. The MCG stands in Yarra Park: `map` is
## its ground painted from OpenStreetMap (tools/grounds/mcg/surrounds.py), `span` m a side round the
## model's middle, and `trees` the park's trees from the same map (x, z, height, canopy, shade).
## Barossa Park stands in its own land (tools/grounds/barossa/land.py): `land` is a model of the
## ground round it out to 1 km on its true heights (Lyndoch, the vineyards' rows, the houses), and
## its trees carry their own height (`trees_y`: x, y, z, height, canopy, shade) and draw as the
## ground's own gum trees (`gums`, tools/grounds/barossa/trees.py). `far_land` is the country on to
## 16 km (the Barossa Range on the skyline, tools/grounds/barossa/far.py), and `far` how far the match
## camera sees to show it.
const SURROUNDS := {
	# York Park: Invermay and the Inveresk precinct, the North Esk and the Tamar's east bank
	# (tools/grounds/york_park/surrounds.py), laid on the model's origin (the OSM pitch's centroid). It starts
	# past the fence everywhere, under the model's concourse.
	"york_park": {"y": -0.04, "inner": 92.0, "outer": 1024.0, "colour": Color(0.52, 0.51, 0.36),
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "buildings": "buildings.bin",
			# Invermay in Google Earth: white and cream weatherboard, red and brown brick, grey render,
			# pale showroom cladding.
			# (linear, and dark enough for the sun not to burn them out; each roof's own tone is in roofs.bin: tools/grounds/roof_tones.py)
			"walls": [Color(0.412, 0.401, 0.350), Color(0.199, 0.085, 0.055), Color(0.331, 0.294, 0.213), Color(0.159, 0.153, 0.135),
					Color(0.457, 0.457, 0.434), Color(0.228, 0.124, 0.077), Color(0.294, 0.312, 0.312)],
			# Its roofs from above: red and terracotta, charcoal, grey and white Colorbond, teal.
			"roof_colours": "roofs.bin",
			"roofs": [Color(0.66, 0.3, 0.24), Color(0.36, 0.36, 0.38), Color(0.62, 0.62, 0.6), Color(0.8, 0.8, 0.78),
					Color(0.34, 0.5, 0.5), Color(0.56, 0.3, 0.24), Color(0.46, 0.48, 0.5), Color(0.72, 0.4, 0.3)]},
	# Bellerive: its streets and houses, Bellerive Beach, Kangaroo Bay and the Derwent
	# (tools/grounds/bellerive/surrounds.py), laid on the model's origin (the OSM pitch's centre). It starts under the
	# apron (88 m, past the fence everywhere): under the turf it z-fought from a blimp's height (grey bars).
	"bellerive": {"y": -0.04, "inner": 88.0, "outer": 1024.0, "colour": Color(0.5, 0.5, 0.34),
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "tree_colours": "trees_col.bin", "buildings": "buildings.bin",
			# The land lies on the real ground (terrain.bin) and starts where the model's own paths, lawns and hill end (tools/grounds/bellerive/polish.py, 26 Dec 2026).
			"follow_land": true,
			"inner_by_angle": [
					100.7, 100.6, 100.4, 100.4, 100.3, 100.3, 100.3, 100.3, 100.4, 100.5, 100.6, 100.8, 101.0, 101.2, 101.3, 101.6, 101.8, 102.1, 102.4, 102.6, 102.6, 102.7, 102.8, 102.9,
					102.9, 104.0, 106.2, 107.4, 108.7, 109.7, 110.2, 110.6, 110.3, 110.0, 108.5, 104.8, 104.1, 103.8, 101.7, 101.0, 101.3, 101.6, 102.0, 102.3, 102.6, 102.9, 103.2, 103.4,
					103.7, 104.0, 104.2, 104.5, 104.7, 104.9, 105.2, 105.3, 105.5, 105.7, 105.9, 106.0, 106.1, 106.2, 106.3, 106.4, 106.5, 106.5, 106.6, 106.6, 106.6, 106.6, 106.6, 106.5,
					106.5, 106.4, 106.3, 106.2, 106.1, 106.0, 105.8, 105.6, 105.5, 105.3, 105.1, 104.9, 104.6, 104.4, 104.1, 103.9, 103.6, 103.3, 103.0, 102.7, 102.4, 102.1, 101.8, 101.5,
					101.1, 100.8, 100.4, 100.1, 99.7, 99.4, 101.3, 102.6, 103.9, 105.4, 106.8, 107.2, 107.2, 107.3, 107.4, 107.5, 107.8, 108.1, 108.4, 108.8, 109.2, 109.6, 110.0, 110.4,
					110.6, 110.6, 110.7, 110.7, 110.8, 110.9, 111.2, 111.7, 111.9, 112.1, 112.4, 112.7, 112.9, 113.2, 113.5, 113.8, 113.9, 113.9, 113.9, 113.9, 114.0, 114.1, 114.2, 114.4,
					114.5, 114.7, 114.3, 113.3, 112.3, 111.4, 109.9, 108.4, 107.1, 105.8, 104.5, 120.6, 122.4, 124.4, 126.4, 128.6, 132.3, 136.3, 140.4, 143.7, 144.3, 143.8, 142.2, 133.7,
					132.5, 131.3, 133.3, 134.2, 135.2, 134.1, 133.1, 132.1, 131.1, 130.2, 129.1, 128.0, 127.1, 126.1, 125.2, 124.4, 123.6, 122.9, 122.2, 121.6, 121.0, 120.4, 119.9, 119.4,
					119.0, 118.6, 118.2, 117.9, 117.6, 117.4, 117.2, 117.0, 116.9, 116.8, 116.7, 116.7, 108.8, 108.0, 107.2, 106.5, 105.9, 105.3, 105.6, 106.2, 106.8, 107.4, 108.1, 108.8,
					110.8, 113.8, 116.3, 116.3, 116.4, 116.5, 116.7, 130.0, 130.9, 131.9, 132.9, 134.0, 135.1, 136.3, 137.3, 137.9, 138.7, 139.4, 140.3, 141.1, 138.4, 132.3, 132.2, 132.2,
					132.2, 132.3, 132.3, 131.0, 129.1, 127.4, 125.7, 124.3, 123.1, 121.8, 120.3, 119.0, 117.7, 115.0, 112.1, 109.9, 109.4, 109.3, 109.2, 104.9, 103.7, 102.6, 101.5, 100.4,
					99.4, 98.5, 97.6, 96.7, 95.9, 95.2, 94.4, 93.8, 93.2, 92.6, 92.1, 91.6, 91.2, 90.7, 90.3, 90.0, 90.6, 91.3, 90.8, 90.4, 90.0, 89.6, 89.3, 89.0,
					88.7, 88.5, 88.2, 88.0, 87.9, 87.7, 87.6, 87.5, 87.5, 87.4, 87.4, 87.5, 89.1, 89.5, 89.5, 89.6, 89.8, 90.0, 90.1, 90.4, 90.6, 90.9, 91.4, 91.9,
					92.5, 93.1, 93.7, 94.4, 95.1, 95.8, 96.6, 97.4, 98.3, 99.2, 100.2, 101.2, 102.1, 103.1, 104.2, 105.3, 106.4, 107.7, 109.0, 110.3, 111.7, 113.1, 114.6, 114.0,
					113.4, 112.7, 112.2, 111.5, 110.9, 110.3, 109.7, 109.1, 108.6, 108.1, 107.6, 107.1, 106.7, 106.2, 105.6, 105.1, 104.6, 104.1, 103.6, 103.0, 102.4, 101.9, 101.4, 100.9],
			# The ground close round it at 0.375 m a pixel, 768 m a side (surrounds_near.webp): at 1 m a pixel
			# the yards and verges read as mush in close views (PC check r5).
			"near_map": "surrounds_near.webp", "near_span": 768.0,
			# Bellerive in Google Earth: white and cream weatherboard, red and brown brick, grey render.
			"walls": [Color(0.86, 0.85, 0.8), Color(0.62, 0.42, 0.34), Color(0.78, 0.74, 0.64), Color(0.56, 0.55, 0.52),
					Color(0.9, 0.9, 0.88), Color(0.66, 0.5, 0.4), Color(0.72, 0.76, 0.78)],
			# Each roof's own colour from above (Google Earth, tools/grounds/bellerive/houses_ge.py), linear.
			"roof_colours": "roofs.bin",
			# The houses traced off Google Earth: each one's wall colour, windows, parapet and solar panels
			# (tools/grounds/bellerive/houses_traced.py; PC check r6: the townhouses were blank white boxes).
			"house_detail": "house_detail.bin",
			# Its gums' crowns hang deep (Google Earth fac_200, out_SE): see _add_trees.
			"deep_crowns": true,
			# Its trees fill Google Earth's canopy (13,000 crowns): the far blocks draw a ball a crown (_add_trees).
			"tree_lod": true,
			# Its roofs from above: Colorbond teal and green, terracotta, charcoal, grey, white and blue.
			"roofs": [Color(0.32, 0.52, 0.5), Color(0.66, 0.34, 0.26), Color(0.36, 0.36, 0.38), Color(0.6, 0.6, 0.58),
					Color(0.4, 0.56, 0.44), Color(0.82, 0.82, 0.8), Color(0.44, 0.52, 0.62), Color(0.56, 0.3, 0.24)]},
	# Cazaly's: Westcourt and Parramatta Park, Mulgrave Road, Moody Creek (tools/grounds/cazalys/surr/surrounds.py),
	# laid on the model's origin (the OSM pitch's centroid); the ranges and the sea are its backdrop (surr/backdrop.py).
	"cazalys": {"y": -0.04, "inner": 95.0, "outer": 1024.0, "colour": Color(0.41, 0.47, 0.28),
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin",
			"tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "buildings": "buildings.bin",
			# Westcourt in Google Earth: white and cream weatherboard Queenslanders, pastel and grey render, some brick.
			# (linear, and dark enough for the sun not to burn them out; each roof's own tone is in roofs.bin: tools/grounds/roof_tones.py)
			"walls": [Color(0.457, 0.457, 0.412), Color(0.412, 0.370, 0.260), Color(0.294, 0.350, 0.331), Color(0.457, 0.457, 0.412),
					Color(0.199, 0.094, 0.058), Color(0.260, 0.260, 0.244), Color(0.370, 0.331, 0.228)],
			# Its iron roofs from above: zincalume, off-white and grey Colorbond, a few green, red and blue.
			"roof_colours": "roofs.bin",
			"roofs": [Color(0.6, 0.6, 0.58), Color(0.72, 0.72, 0.69), Color(0.42, 0.43, 0.44), Color(0.6, 0.6, 0.58),
					Color(0.32, 0.42, 0.35), Color(0.52, 0.27, 0.22), Color(0.72, 0.72, 0.69), Color(0.36, 0.42, 0.52)]},
	# GMHBA: Kardinia Park and Geelong's streets and houses (tools/grounds/gmhba/surrounds.py); the map is
	# laid on the model's origin, the stadium's own footprint painted plain under the model.
	"gmhba": {"y": -0.04, "inner": 60.0, "outer": 1024.0, "fence_margin": 4.0, "colour": Color(0.48, 0.49, 0.33),
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "tree_kind": "gum", "buildings": "buildings.bin", "building_colours": "buildings_col.bin",
			# Geelong's walls in Google Earth: red and brown brick, cream render, grey block, weatherboard.
			"walls": [Color(0.62, 0.42, 0.34), Color(0.74, 0.7, 0.62), Color(0.55, 0.53, 0.5), Color(0.68, 0.5, 0.4),
					Color(0.8, 0.78, 0.72), Color(0.6, 0.6, 0.6), Color(0.52, 0.36, 0.3)]},
	# People First: the Carrara precinct, the Nerang River, its bush and the streets round it
	# (tools/grounds/people_first/surrounds.py); the map laid on the model's origin. Drawn only while the
	# ground has no background scene: the scene covers the same land from 98 m out, in more detail.
	"people_first": {"fallback": true, "y": -0.04, "inner": 60.0, "colour": Color(0.41, 0.49, 0.3),
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "buildings": "buildings.bin",
			# Carrara's walls in Google Earth: cream and white render, pale brick, grey sheds.
			"walls": [Color(0.82, 0.8, 0.74), Color(0.72, 0.62, 0.52), Color(0.6, 0.6, 0.58), Color(0.88, 0.86, 0.82),
					Color(0.66, 0.5, 0.42), Color(0.74, 0.72, 0.68)]},
	# Norwood: Kent Town and Norwood's streets, villas, cottages and townhouses (tools/grounds/norwood/surrounds.py),
	# Marrara (TIO Stadium), Darwin, as in the photos of September 2025 (tools/grounds/marrara).
	"marrara": {"y": -0.04, "inner": 60.0, "outer": 1024.0, "colour": Color(0.33, 0.31, 0.24), "follow_land": true,
			# The ground's own banks, paving and square end here, a value a degree (outside.py inner()).
			"inner_by_angle": [
				73.39, 73.42, 73.46, 73.5, 73.54, 73.6, 73.66, 73.74, 73.82, 73.92, 74.02, 74.14, 74.26, 74.4, 74.55, 74.7, 74.86, 75.03, 75.2, 75.37,
				75.55, 75.74, 75.94, 76.15, 76.37, 76.59, 76.82, 77.06, 77.3, 77.55, 77.8, 78.06, 78.33, 78.61, 78.9, 79.2, 79.5, 79.83, 80.16, 80.5,
				80.86, 81.22, 81.59, 81.97, 82.36, 82.75, 83.15, 83.54, 83.94, 84.34, 84.75, 85.15, 85.55, 85.95, 86.35, 86.75, 87.13, 87.52, 87.89, 88.25,
				88.61, 88.95, 89.28, 89.59, 89.89, 90.18, 90.45, 90.72, 90.96, 91.2, 91.42, 91.62, 91.82, 92, 92.17, 92.33, 92.47, 92.61, 92.73, 92.85,
				92.96, 93.06, 93.15, 93.24, 93.32, 93.39, 93.46, 93.53, 93.59, 93.64, 93.7, 93.74, 93.78, 93.82, 93.84, 93.86, 93.87, 93.87, 93.85, 93.83,
				93.79, 93.73, 93.67, 93.58, 93.48, 93.36, 93.22, 93.06, 92.87, 92.66, 92.43, 92.18, 91.93, 91.7, 91.49, 91.31, 91.14, 90.95, 90.73, 90.46,
				90.16, 89.83, 89.47, 89.11, 88.75, 89.39, 90.78, 90.27, 89.78, 89.29, 88.82, 88.35, 87.9, 87.45, 87.02, 86.6, 86.19, 85.78, 85.4, 85.02,
				84.65, 84.3, 83.96, 83.64, 83.33, 83.03, 82.74, 82.47, 82.22, 81.97, 81.73, 81.5, 81.28, 81.06, 80.84, 80.63, 80.42, 80.22, 80.02, 79.83,
				79.64, 79.46, 79.29, 79.12, 78.97, 78.82, 78.68, 78.55, 78.43, 78.32, 78.22, 78.12, 78.04, 77.96, 77.89, 77.83, 77.78, 77.74, 77.71, 77.68,
				77.67, 77.66, 77.66, 77.67, 77.69, 77.72, 77.76, 77.81, 77.86, 77.92, 78, 78.08, 78.17, 78.27, 78.37, 78.49, 78.61, 78.75, 78.89, 79.03,
				79.19, 79.35, 79.52, 79.69, 79.86, 80.04, 80.22, 80.41, 80.6, 80.8, 81, 81.22, 81.45, 81.68, 81.94, 82.2, 82.48, 82.78, 83.08, 83.4,
				83.73, 84.08, 84.43, 84.8, 85.18, 85.57, 85.97, 86.38, 86.8, 87.23, 87.67, 88.12, 88.58, 89.05, 88.14, 85.92, 85.97, 86.25, 86.54, 86.82,
				87.1, 87.36, 87.61, 87.85, 88.08, 88.29, 88.49, 88.67, 88.84, 89, 89.15, 89.28, 89.41, 89.52, 89.62, 89.71, 89.79, 89.86, 89.92, 89.97,
				90.02, 90.07, 90.11, 90.15, 90.19, 90.22, 90.25, 90.28, 90.3, 90.31, 90.32, 90.32, 90.31, 90.3, 90.27, 90.24, 90.2, 90.15, 90.1, 90.02,
				89.94, 89.85, 89.74, 89.62, 89.48, 89.33, 89.17, 88.99, 88.8, 88.6, 88.4, 88.2, 88, 87.78, 87.56, 87.33, 87.08, 86.83, 86.56, 86.28,
				85.99, 85.7, 85.41, 85.11, 84.8, 84.47, 84.12, 83.75, 83.37, 82.98, 82.6, 82.22, 81.85, 81.49, 81.14, 80.8, 80.47, 80.14, 79.83, 79.52,
				79.23, 78.94, 78.67, 78.41, 78.16, 77.91, 77.67, 77.44, 77.2, 76.98, 76.75, 76.53, 76.31, 76.1, 75.89, 75.69, 75.5, 75.32, 75.15, 74.98,
				74.83, 74.67, 74.53, 74.38, 74.25, 74.12, 74, 73.89, 73.78, 73.68, 73.6, 73.52, 73.46, 73.4, 73.36, 73.34, 73.32, 73.32, 73.33, 73.35],
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true,
			# The indoor stadium, the clubs' halls, sheds and the houses of Marrara and Anula: cream and white sheeting, pale render, block, grey (linear).
			"buildings": "buildings.bin", "walls": [Color(0.55, 0.52, 0.44), Color(0.62, 0.62, 0.6), Color(0.4, 0.38, 0.33), Color(0.33, 0.33, 0.32),
					Color(0.47, 0.41, 0.31), Color(0.27, 0.29, 0.3)],
			"roof_colours": "roofs.bin"},
	# Waverley Park as it stood in the 1990s (tools/grounds/waverley_park/surrounds.py): its grass car park, not the estate built on it since.
	"waverley_park": {"y": -0.04, "inner": 60.0, "outer": 1024.0, "colour": Color(0.1, 0.12, 0.05), "follow_land": true,
			# The bowl's own ring of ground ends here, a value a degree.
			"inner_by_angle": [
				156.9, 156.6, 156.3, 156.1, 155.8, 155.5, 155.2, 154.9, 154.6, 154.4, 154.1, 153.9, 153.7, 153.5, 153.3, 153, 152.8, 152.5, 152.3, 152,
				151.8, 151.6, 151.4, 151.2, 151, 150.8, 150.5, 150.3, 150.1, 149.9, 149.7, 149.6, 149.5, 149.4, 149.3, 149.2, 149.1, 148.9, 148.8, 148.6,
				148.5, 148.4, 148.3, 148.3, 148.3, 148.3, 148.4, 148.4, 148.4, 148.4, 148.3, 148.3, 148.2, 148.2, 148.2, 148.3, 148.3, 148.4, 148.4, 148.5,
				148.5, 148.6, 148.6, 148.7, 148.8, 149, 149.1, 149.3, 149.4, 149.5, 149.7, 149.8, 149.9, 150.1, 150.3, 150.5, 150.8, 151.1, 151.3, 151.6,
				151.9, 152.1, 152.4, 152.7, 153, 153.3, 153.7, 154, 154.4, 154.7, 155.1, 155.5, 156, 156.4, 156.9, 157.3, 157.7, 158.1, 158.5, 158.9,
				159.3, 159.7, 160.1, 160.6, 161.1, 161.5, 161.9, 162.4, 162.8, 163.1, 163.5, 164, 164.4, 164.8, 165.2, 165.6, 165.9, 166.2, 166.5, 166.7,
				166.9, 167.1, 167.2, 167.4, 167.6, 167.7, 167.9, 168.1, 168.2, 168.3, 168.3, 168.4, 168.4, 168.5, 168.6, 168.6, 168.7, 168.6, 168.6, 168.6,
				168.5, 168.4, 168.3, 168.1, 168, 168, 167.9, 167.9, 167.8, 167.7, 167.6, 167.5, 167.4, 167.2, 167, 166.8, 166.6, 166.4, 166.2, 166,
				165.8, 165.5, 165.3, 165.1, 164.8, 164.5, 164.2, 163.9, 163.5, 163.1, 162.7, 162.3, 161.9, 161.5, 161.1, 160.7, 160.3, 159.9, 159.4, 158.9,
				158.4, 157.9, 157.3, 156.8, 156.3, 155.8, 155.2, 154.7, 154.2, 153.7, 153.2, 152.7, 152.3, 151.8, 151.3, 150.8, 150.3, 149.8, 149.4, 149,
				148.5, 148.1, 147.7, 147.2, 146.8, 146.3, 145.9, 145.6, 145.2, 144.9, 144.6, 144.2, 143.9, 143.5, 143.2, 142.9, 142.7, 142.5, 142.3, 142.1,
				141.8, 141.6, 141.4, 141.2, 141, 140.8, 140.7, 140.6, 140.5, 140.4, 140.4, 140.3, 140.2, 140.2, 140.1, 140.1, 140.1, 140.2, 140.2, 140.2,
				140.2, 140.2, 140.2, 140.2, 140.2, 140.2, 140.3, 140.3, 140.4, 140.4, 140.5, 140.5, 140.6, 140.7, 140.9, 141, 141.2, 141.3, 141.5, 141.7,
				141.9, 142.1, 142.4, 142.6, 142.8, 143, 143.3, 143.5, 143.8, 144.1, 144.4, 144.7, 145, 145.3, 145.6, 145.9, 146.3, 146.7, 147.1, 147.5,
				147.8, 148.2, 148.6, 148.9, 149.3, 149.7, 150.1, 150.5, 150.9, 151.3, 151.7, 152, 152.4, 152.7, 153.1, 153.4, 153.8, 154.2, 154.5, 154.9,
				155.1, 155.5, 155.7, 156, 156.3, 156.6, 156.9, 157.1, 157.4, 157.6, 157.8, 158, 158.1, 158.3, 158.4, 158.6, 158.8, 159.1, 159.3, 159.5,
				159.7, 160, 160.2, 160.4, 160.6, 160.7, 160.9, 161, 161.2, 161.2, 161.3, 161.4, 161.4, 161.4, 161.4, 161.4, 161.3, 161.3, 161.2, 161.1,
				160.9, 160.8, 160.6, 160.5, 160.3, 160.1, 160, 159.7, 159.5, 159.3, 159, 158.7, 158.5, 158.2, 158.1, 157.9, 157.7, 157.5, 157.3, 157.1],
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "gum_trees": "gums.bin", "gum_colours": "gums_col.bin",
			"models": ["waverley_park_land.glb"], "buildings": "buildings.bin",
			# Mulgrave's brick veneers of the 1970s and the factories to the west: orange, brown and cream brick, render, pale sheeting (linear).
			"walls": [Color(0.27, 0.12, 0.07), Color(0.42, 0.36, 0.27), Color(0.17, 0.085, 0.055), Color(0.36, 0.2, 0.12), Color(0.45, 0.43, 0.39), Color(0.31, 0.24, 0.17)],
			"roof_colours": "roofs.bin"},
	# Victoria Park as it stands since the 2010-11 rebuild (tools/grounds/victoria_park).
	"victoria_park": {"y": -0.04, "inner": 60.0, "outer": 1024.0, "colour": Color(0.33, 0.33, 0.31), "follow_land": true,
			# The ground's own paving, lawns and gravel end here, a value a degree (outside.py inner()).
			"inner_by_angle": [
				103.6, 104.3, 105.1, 105.8, 106.5, 107.2, 107.8, 108.3, 108.8, 109.3, 109.8, 110.2, 110.6, 111, 111.4, 111.7, 112, 112.2, 112.4, 112.6,
				112.8, 113, 113.3, 113.5, 113.7, 113.8, 113.9, 114, 114.1, 114.1, 114, 113.9, 113.7, 113.5, 113.4, 113.5, 113.7, 113.5, 112.9, 112,
				111.2, 110.3, 109.4, 110, 111, 110.9, 110.7, 110.6, 110.4, 110.2, 110, 109.7, 109.5, 109.3, 109.1, 108.8, 108.6, 108.3, 107.9, 107.5,
				107.1, 106.7, 106.3, 105.9, 105.6, 105.2, 104.8, 104.4, 104.1, 103.7, 103.4, 103, 102.7, 102.3, 102, 101.6, 101.2, 100.9, 100.6, 100.2,
				99.9, 99.6, 99.3, 99, 98.7, 98.4, 98.1, 97.8, 97.5, 97.3, 97, 96.8, 96.5, 96.3, 96.1, 95.9, 95.7, 95.5, 95.3, 95.1,
				94.9, 94.7, 94.6, 94.4, 94.2, 94.1, 94, 93.8, 93.7, 93.5, 93.4, 93.2, 93.1, 92.9, 92.8, 92.6, 92.5, 92.3, 92.2, 92,
				91.9, 91.8, 91.6, 91.4, 91.3, 91.1, 91, 90.8, 90.6, 90.5, 90.3, 90.1, 89.9, 89.7, 89.5, 89.3, 89.1, 88.9, 88.7, 88.4,
				88.2, 88, 87.8, 87.6, 87.3, 87.1, 86.9, 86.6, 86.4, 86.1, 85.9, 85.7, 85.4, 85.2, 85, 83.7, 83.2, 82.9, 82.7, 81.6,
				79.3, 79, 78.8, 78.5, 78.2, 78, 77.7, 77.4, 77.2, 76.9, 76.6, 76.3, 76, 75.7, 75.4, 75.1, 74.8, 74.5, 74.2, 73.9,
				73.6, 73.3, 73, 72.7, 72.4, 72.1, 71.8, 71.5, 71.2, 70.9, 70.6, 70.3, 70, 69.8, 69.5, 69.2, 68.9, 68.6, 68.3, 68,
				67.8, 67.5, 67.2, 66.9, 66.7, 66.4, 66.2, 66, 66.2, 66.4, 66.5, 66.6, 66.4, 66.2, 66, 65.8, 65.6, 65.5, 65.3, 65.1,
				64.9, 64.8, 64.6, 64.5, 64.4, 64.3, 64.2, 64, 63.9, 63.8, 63.7, 63.6, 63.5, 63.4, 63.3, 63.2, 63, 62.9, 62.8, 62.7,
				62.6, 62.6, 62.5, 62.4, 62.4, 62.3, 62.2, 62.2, 62.2, 62.1, 62.1, 62.1, 62.1, 62.1, 62.1, 62.1, 62.1, 62.1, 62.1, 62.1,
				62.1, 62.1, 62.1, 62.1, 62.1, 62, 62, 62, 62.1, 62.1, 62.2, 62.2, 62.3, 62.4, 62.4, 62.5, 62.6, 62.7, 62.7, 62.8,
				62.8, 62.9, 63, 63.1, 63.2, 63.3, 63.4, 63.5, 63.7, 63.9, 64.1, 64.3, 64.6, 64.8, 65.1, 65.3, 65.6, 65.9, 66.2, 66.5,
				66.8, 67.1, 67.5, 67.8, 68.2, 68.5, 68.9, 69.3, 69.8, 70.2, 70.8, 71.3, 71.9, 72.6, 73.2, 73.9, 74.5, 75.2, 76, 76.7,
				77.5, 78.3, 78, 76.4, 74.8, 75.1, 76.1, 77, 78, 78.9, 79.8, 80.7, 81.6, 82.5, 83.4, 84.1, 84.8, 85.5, 86.3, 87,
				87.7, 88.4, 89.2, 89.9, 90.8, 91.7, 92.5, 93.4, 94.2, 95.1, 95.9, 96.7, 97.5, 98.2, 99, 99.8, 100.6, 101.3, 102.1, 102.8],
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "gum_trees": "gums.bin", "gum_colours": "gums_col.bin",
			"bark": Color(0.22, 0.19, 0.16), "gum_bark": [Color(0.24, 0.21, 0.18), 0.62], "buildings": "buildings.bin", "facades": 330.0,
			# Abbotsford and Collingwood: painted render, red and brown brick, weatherboard, bluestone (linear; each roof's own colour is in roofs.bin).
			"walls": [Color(0.42, 0.39, 0.33), Color(0.19, 0.078, 0.05), Color(0.33, 0.32, 0.3), Color(0.26, 0.13, 0.08), Color(0.5, 0.49, 0.46),
					Color(0.14, 0.065, 0.045), Color(0.3, 0.27, 0.22), Color(0.11, 0.115, 0.12)],
			"roof_colours": "roofs.bin"},
	# laid on the model's origin (the centre circle). The houses that face the ground are in the model itself.
	"norwood": {"y": -0.04, "inner": 60.0, "outer": 1024.0, "colour": Color(0.5, 0.49, 0.38),
			# The venue's own edge (the back of its walk) every 3.75 degrees (tools/grounds/norwood/model/arena.py).
			"inner_by_angle": [
				67.2, 68.0, 69.1, 70.6, 72.2, 74.0, 75.9, 77.9, 80.3, 82.8, 85.3, 87.7, 89.0, 91.2, 93.5, 95.5,
				97.4, 98.2, 98.9, 99.9, 100.3, 100.5, 100.6, 100.5, 100.1, 99.6, 98.9, 98.1, 97.0, 95.8, 94.4, 92.2,
				89.7, 87.1, 84.4, 81.6, 78.9, 77.3, 77.2, 74.4, 71.3, 68.7, 66.6, 65.1, 64.0, 63.3, 62.9, 62.7,
				62.8, 63.2, 63.8, 64.7, 66.0, 68.1, 70.8, 73.9, 77.7, 82.2, 86.2, 86.6, 87.6, 90.1, 92.4, 95.4,
				97.1, 98.1, 98.9, 99.6, 100.0, 100.2, 100.3, 100.2, 100.1, 99.2, 98.2, 97.1, 95.9, 94.5, 93.9, 92.3,
				90.6, 89.1, 87.4, 85.6, 83.6, 81.5, 79.3, 77.1, 74.9, 72.9, 71.1, 69.6, 68.3, 67.4, 66.9, 66.8],
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "gum_trees": "gums.bin", "gum_colours": "gums_col.bin",
			"bark": Color(0.47, 0.41, 0.35),
			# the drives, car parks, footpaths, lawns and kerbs round it, each with its own edge (tools/grounds/norwood/polish.py)
			"models": ["norwood_land.glb"], "open_parts": ["land"],
			"buildings": "buildings.bin",
			# Norwood in Google Earth: bluestone and sandstone villa fronts, red brick, cream render, white townhouses.
			# (linear, as the vertex colours are read; each roof's own colour is in roofs.bin)
			"walls": [Color(0.105, 0.110, 0.115), Color(0.336, 0.248, 0.137), Color(0.202, 0.077, 0.048), Color(0.395, 0.355, 0.264),
					Color(0.460, 0.460, 0.438), Color(0.264, 0.162, 0.095), Color(0.162, 0.061, 0.041)],
			"roof_colours": "roofs.bin",
			# Its roofs from above: galvanised and Colorbond grey, charcoal, terracotta, red iron, pale zinc.
			"roofs": [Color(0.6, 0.6, 0.58), Color(0.36, 0.37, 0.39), Color(0.66, 0.36, 0.28), Color(0.56, 0.26, 0.22),
					Color(0.74, 0.74, 0.72), Color(0.46, 0.48, 0.47), Color(0.42, 0.5, 0.44), Color(0.82, 0.82, 0.8)]},
	# Mars: Ballarat North painted from OSM (tools/grounds/mars/surrounds/data.py), the canopy model's trees; its
	# houses, the workshops' chimney and the land out to the ranges are mars_part2.glb (build_bpy.py).
	"mars": {"y": -0.06, "inner": 95.0, "outer": 1900.0, "colour": Color(0.48, 0.5, 0.34),
			"map": "surrounds.webp", "span": 3840.0, "trees": "trees.bin", "tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true},
	# ENGIE: the showground, Olympic Boulevard and its plazas, the Brickpit and the parklands to Haslams Creek
	# painted from OpenStreetMap with every mapped tree (tools/grounds/engie/surrounds/surrounds.py); its
	# buildings are modelled in engie_part2.glb (surrounds/landmarks.py), so none are stood up here. It starts
	# under the stands (85 m), the stadium's paved site drawn over it by the model.
	"engie": {"y": 4.85, "inner": 85.0, "colour": Color(0.43, 0.46, 0.33),
			# the street stands 4.9 m over the grass (26 Dec, tools/grounds/engie/polish.py): the land starts outside the stands
			"inner_by_angle": [
				100.8, 99.2, 98.0, 97.0, 96.0, 95.2, 94.5, 94.0, 93.8, 93.5, 93.2, 93.0, 92.8, 92.5, 92.2, 92.0,
				92.0, 92.0, 92.2, 92.8, 93.2, 94.2, 95.0, 96.2, 97.2, 98.5, 99.8, 101.5, 103.5, 105.5, 108.0, 110.5,
				112.8, 115.0, 117.0, 118.2, 119.2, 119.8, 119.8, 119.2, 118.2, 117.0, 115.2, 113.5, 111.8, 110.2, 108.8, 107.8,
				107.0, 106.5, 106.0, 105.2, 104.8, 104.2, 103.8, 103.5, 103.5, 104.0, 104.5, 104.8, 105.0, 105.2, 105.8, 106.0,
				106.5, 106.8, 107.2, 107.8, 108.2, 108.8, 109.2, 109.8, 110.5, 98.5, 99.5, 101.0, 102.2, 103.5, 104.8, 105.5,
				106.0, 106.5, 106.5, 106.2, 105.8, 105.0, 104.2, 102.8, 101.5, 99.8, 97.5, 95.8, 107.0, 105.5, 104.0, 102.2,],
			"map": "surrounds.webp", "span": 2048.0, "outer": 1024.0,   # past it Accor's own backdrop, moved here (tools/grounds/engie/backdrop.py)
			 "trees": "trees.bin", "tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true},
	"barossa": {"y": 0.0, "inner": 180.0, "land": "barossa_land.glb", "trees": "trees.bin", "trees_y": true,
			"tree_colours": "trees_col.bin", "tree_kind": "gum", "deep_crowns": true, "tree_lod": true,
			"gums": "barossa_gums.glb", "far_land": "barossa_far.glb", "far": 16000.0},
	"mcg": {"y": -0.03, "inner": 140.0, "colour": Color(0.45, 0.55, 0.27),
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "buildings": "buildings.bin",
			# (24 Dec, tools/grounds/mcg/suburb.py) the council's own trees by kind, each its colour; Richmond's and Jolimont's
			# houses with their roofs; town.glb the flats and offices; precinct.glb (precinct.py) Melbourne Park's arenas,
			# AAMI Park and the KGM centre
			"tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "building_colours": "buildings_col.bin",
			# gates.glb (tools/grounds/mcg/gates.py): the seven public gates, built to the 2022-26 photos
			# rail.glb (tools/grounds/mcg/rail.py): the railway beside the south-west plaza, its tracks, masts and
			# tunnel cuttings in 3D
			"building_tint": Color.WHITE,
			"models": ["gates.glb", "rail.glb", "precinct.glb", "town.glb"],
			"open_parts": ["gate_paving", "gate_grass_bank", "gate_step", "rail_ballast", "rail_sleeper"],
			# The ring lies on the real land: gates.glb's plazas follow it too, from the walls out (the model's own
			# flat plaza, hidden in BACKDROP_HIDES, was 1.2-2 m under the real concourse and 5 m over the land south-west)
			"follow_land": true,
			"outer": 1024.0},   # the background scene takes over from 1,024 m (reduce.py inner=1024)
	# Marvel Stadium in Docklands: Victoria Harbour, the Southern Cross rail yards, the streets and towers
	# round it from OpenStreetMap (tools/grounds/marvel/surrounds.py), and the Bolte Bridge's towers and
	# deck in 3D (tools/grounds/marvel/bridges.py).
	"marvel": {"y": -0.03, "inner": 120.0, "colour": Color(0.42, 0.43, 0.43),
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin", "tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "buildings": "buildings.bin",
			# gates.glb (tools/grounds/marvel/gates.py): the real gates, built to the 2019-26 photos
			# No `tint`: its 0.84 is in the map (surrounds.py MAP_GAIN), so the land is drawn as the backdrop's is (#2347)
			# bridges_far.glb: the bridges and viaducts from the ring out to 1,650 m (tools/grounds/marvel/far_bridges.py, #2347)
			# star.glb: the Melbourne Star wheel, built to photos and aerials (tools/grounds/marvel/star.py, #2347)
			# far_buildings.glb: the background's misshapen buildings 1 to 1.65 km out, redrawn from their mapped outlines
			# (tools/grounds/marvel/far_buildings.py, #2347)
			"models": ["bridges.glb", "bridges_far.glb", "far_buildings.glb", "star.glb", "landmarks.glb", "gates.glb"],
			"building_tint": Color.WHITE, "building_style": "towers",
			# Round 12: the real land (terrain.bin, tools/grounds/marvel/land.py) right up to `inner`. The model's own
			# pad follows the same land, from 0.9 m under the old street by the harbour to 4.4 m over it on the east.
			"follow_land": true,
			# Round 13b: the backdrop (#2072, marvel_backdrop_part*.glb) is cut back to past 1024 m
			# (tools/grounds/backdrop/cut_inner.py), as reduce.py's `inner` does for the MCG: inside it this ring,
			# the measured landmarks and the OpenStreetMap buildings are the ground's own; the two drew everything twice.
			"outer": 1024.0},
	# Adelaide Oval in the North Adelaide parklands: the River Torrens and Torrens Lake, Pennington and
	# Creswell Gardens, the CBD's towers to the south (tools/grounds/adelaide/surrounds.py), and in 3D
	# the Adelaide Oval footbridge, the river's other bridges and St Peter's Cathedral
	# (tools/grounds/adelaide/landmarks.py). The map starts under the stands (inner 105 m): the model's
	# own ground stops there, and inside it the match's turf and the model's floor take over.
	"adelaide": {"y": -0.03, "inner": 105.0, "outer": 1024.0, "colour": Color(0.45, 0.55, 0.27),
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin",
			"tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "buildings": "buildings.bin",
			"models": ["landmarks.glb"], "building_colours": "buildings_col.bin", "facades": 700.0,
			# The roofs film at the satellite picture's colours (city.py writes them for this tint); the trees by the gates (node land_trees) lie in the open.
			"building_tint": Color(0.627, 0.627, 0.627), "open_parts": ["land"],
			# The precinct and the parkland next to the stands at 4 pixels a metre (the far map's 1 m smeared
			# the concourse and paths seen from the stands: director's fault 11).
			"map_near": "surrounds_near.webp", "span_near": 512.0},
	# The Gabba in Woolloongabba: Vulture, Stanley and Main Streets, the Cross River Rail works, the East
	# Brisbane houses and yards, Kangaroo Point and the river, the CBD's towers to the north-west
	# (tools/grounds/gabba/surrounds.py).
	"gabba": {"y": -0.03, "inner": 100.0, "colour": Color(0.45, 0.55, 0.27),
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin",
			"tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true, "buildings": "buildings.bin",
			"building_colours": "buildings_col.bin", "map_near": "surrounds_near.webp", "span_near": 512.0,
			"building_tint": Color(0.627, 0.627, 0.627),   # roofs film at the aerial photo's colours (around.py)
			# Vulture and Stanley Streets: road, kerbs, footpaths, lines (tools/grounds/gabba/land.py)
			"models": ["gabba_land.glb"], "open_parts": ["land"], "facades": 600.0},
	# The SCG in Moore Park: the park's dry grass and avenues of figs, Tramway Oval, the Entertainment
	# Quarter, Paddington's streets and Allianz Stadium's concourse from OpenStreetMap
	# (tools/grounds/scg/surrounds.py), and Allianz Stadium itself in 3D (tools/grounds/scg/allianz.py). Painted for the same match light as Optus's map.
	# inner 100: the stands' backs reach in to 100-110 m from the middle; at 120 the sky showed through
	# a gap between them and the land, a pale blue ring round the ground from above.
	# outer: the land runs on under the city's towers (scg_backdrop.glb stands them where they are, 2 to 4 km north-west)
	"scg": {"y": -0.03, "inner": 100.0, "outer": 7000.0, "colour": Color(0.55, 0.56, 0.48),
			# Every building has modelled facades: those within 350 m in full (PARTS "Facades"), the rest
			# with recessed window ribbons in city.glb (tools/grounds/scg/facades.py; buildings.bin is its source).
			"map": "surrounds.webp", "span": 2048.0, "trees": "trees.bin",
			"tree_colours": "trees_col.bin", "tree_lod": true, "deep_crowns": true,
			# The land rises 5-11 m east of the turf (Google Earth's own heights, tools/grounds/scg/relief.py);
			# the buildings, bridges and Allianz Stadium are stood on it by their tools, the trees here.
			"relief": "relief.bin",
			# tint: in the sun the land films at about twice its paint; with this it has the aerial's own tones (26 Dec 2026)
			"models": ["allianz.glb", "city.glb"], "tint": Color(0.5, 0.49, 0.5)},
}

## Parts of a model drawn again from a build tool's own mesh (per vertex x, y, z, normal, colour;
## float32, the model's metres), the model's own nodes named in `hide` left out. The MCG's roof
## trusses are deep pale lattices from Google Earth, not the model's single blue beams
## (tools/grounds/mcg/trusses.py), and its outside walls get a slab edge at every floor
## (tools/grounds/mcg/ledges.py).
const PARTS := {
	"mcg": [{"mesh": "trusses.bin", "hide": ["trusses"], "name": "Trusses"},
			{"mesh": "ledges.bin", "name": "SlabEdges"},
			# (G4R) the chairs' rail and posts, a row at a time (tools: seat_rails.py), one file a 45 deg slice of the bowl
			{"mesh": "seat_rails_0.bin", "name": "SeatRails0"},
			{"mesh": "seat_rails_1.bin", "name": "SeatRails1"},
			{"mesh": "seat_rails_2.bin", "name": "SeatRails2"},
			{"mesh": "seat_rails_3.bin", "name": "SeatRails3"},
			{"mesh": "seat_rails_4.bin", "name": "SeatRails4"},
			{"mesh": "seat_rails_5.bin", "name": "SeatRails5"},
			{"mesh": "seat_rails_6.bin", "name": "SeatRails6"},
			{"mesh": "seat_rails_7.bin", "name": "SeatRails7"}],
	# The SCG's neighbours: the buildings nearest the ground with real facades, the old Showground hall, the curved
	# studio block with its clock tower and the red-tiled house (tools/grounds/scg/facades.py, land.py). The stands
	# themselves are all in scg_part2.glb now (tools/grounds/scg/polish.py).
	"scg": [{"mesh": "facades.bin", "name": "Facades"},
			# Moore Park's footbridges over Anzac Parade (tools/grounds/scg/bridges.py).
			{"mesh": "bridges.bin", "name": "Bridges"}],
}

## Faces and seats whose grass green the stand light takes out at the sky's own energy (oval3d_stand / seat full_fix),
## by material name or seat colour: at the ambient energy only 40% of it went. The director's fly-around f26 (16 Dec
## 2026): the Olympic tier front's pale band read olive (79,100,69, the same paint grey in f05) and the white seats
## above it green on their tops (82,105,83); with this 100,100,89 and 98,105,99. Every pale seat in the ground (the
## Ponsford and Olympic tiers, the Warne's grey end bays and its light blue deck, both files of it so its two halves match).
const FULL_FIX := {
	"mcg": ["tier_fascia", "seat_mcg_po_l2", "seat_mcg_po_l3", "seat_mcg_sw_l2b", "seat_mcg_sw_l2br", "seat_mcg_sw_l3r",
			"seat_mcg_sw_l1r", "seat_mcg_ol_l1"],
}

## Per-ground corrections to a model's materials, by material name, checked against Google Earth
## (MCG, 2026-11-21): the MCG's roof sheeting is matte grey from above. Built glossy and part metal,
## it mirrored the blue sky and read white-blue where the real roof reads warm grey; the tints bring
## its sunlit tops to Google Earth's colours (north 189,188,181, east 148,150,145).
const MATERIAL_FIX := {
	"waverley_park": {"wv_grass": {"metallic_specular": 0.0}, "wv_asph": {"metallic_specular": 0.0}, "wv_dirt": {"metallic_specular": 0.0}, "wv_pink": {"metallic_specular": 0.0},
		"wv_roof": {"roughness": 0.95, "metallic_specular": 0.1}, "wv_roofw": {"roughness": 0.95, "metallic_specular": 0.1}, "wv_roofm": {"roughness": 0.95, "metallic_specular": 0.1}},      # weathered sheet and bare ground: no grazing shine
	# Accor Stadium (26 Dec): the sheets seen from below let the sky through (7 April 2023 and stands_059: panes about 150, 160, 172); lit by the grass alone they filmed 75, 94, 86.
	"accor": {"acc_soffit": {"albedo_color": Color(1.80, 1.81, 1.99), "metallic_specular": 0.0}, "acc_face": {"metallic_specular": 0.0}, "acc_rib": {"metallic_specular": 0.0}, "acc_sign": {"metallic_specular": 0.0}},
	# Bruce (27 Dec): the roof's weathered sheet is seen edge on from the field, dark brown grey in the photos (80, 86, 94); a grazing shine made it pale (154, 149, 143).
	"bruce": {"roof": {"metallic_specular": 0.0, "roughness": 1.0}, "roofseam": {"metallic_specular": 0.0, "roughness": 1.0}, "roofdark": {"metallic_specular": 0.0}},
	# Marrara (26 Dec): the black steel along the stand roof's edge shone pale against the sky; dull and dark in photos 10, 11, 16 and 21 (September 2025).
	"marrara": {"mr_steel": {"metallic_specular": 0.0, "roughness": 1.0}, "mr_bracket": {"metallic_specular": 0.0, "roughness": 1.0}, "mr_black": {"metallic_specular": 0.0, "roughness": 1.0}},
	# Barossa Park (26 Dec): what faces down over the forecourt is lit by the lawn alone and filmed grey-green (88, 103, 86); the builder's photos show the
	# roof's lining cream white (205, 189, 164) over pale concrete. The lift hut's glass see-through and drawn after the film, as People First's below.
	"barossa": {
		"bz_soffit": {"albedo_color": Color(2.52, 2.43, 2.19), "metallic_specular": 0.0}, "bz_ceil": {"albedo_color": Color(1.67, 1.54, 1.30), "metallic_specular": 0.0},
		"bz_zinc_u": {"albedo_color": Color(1.80, 1.70, 1.48), "metallic_specular": 0.0}, "bz_purlin": {"metallic_specular": 0.0},
		"bz_inner": {"albedo_color": Color(0.98, 0.85, 0.75)}, "bz_door": {"albedo_color": Color(0.88, 0.78, 0.70)}, "bz_fascia": {"albedo_color": Color(1.05, 0.94, 0.87)},
		"bz_clear": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX},
	},
	# The Gabba (26 Dec): the dark mesh over gates 7 and 9, see-through and drawn after the film, as People First's below.
	"gabba": {"gb_mesh": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX, "metallic_specular": 0.0}},
	# People First Stadium (26 Dec): the chain-link fence, the gates' mesh and the clear panels behind the top row, see-through and
	# drawn after the film (it repaints the screen as it was before any see-through surface, so drawn before it they vanished).
	"people_first": {
		"pf_mesh": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX, "metallic_specular": 0.0},
		"pf_wire": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX, "metallic_specular": 0.0},
		"pf_screen": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX, "metallic_specular": 0.0},
	},
	# North Hobart (26 Dec): matte ground, steps and old painted iron. Seen towards the sun their sheen turned the asphalt bank cream and
	# the red roofs white; the 1992 aerial and the 2023 photo show dark asphalt and red roofs.
	"north_hobart": {
		"nh_asph": {"metallic_specular": 0.0}, "nh_hard": {"metallic_specular": 0.0}, "nh_soft": {"metallic_specular": 0.0}, "nh_plain": {"metallic_specular": 0.0}, "tread": {"metallic_specular": 0.0},
		"tread_nt": {"metallic_specular": 0.0}, "tread_se": {"metallic_specular": 0.0}, "concrete": {"metallic_specular": 0.0}, "concrete_se": {"metallic_specular": 0.0},
		"nh_iron": {"roughness": 0.95, "metallic_specular": 0.1}, "nh_tile": {"roughness": 0.95, "metallic_specular": 0.1},
		"roof_gor": {"roughness": 0.95, "metallic_specular": 0.1}, "roof_iron": {"metallic": 0.0, "roughness": 0.95, "metallic_specular": 0.1},
	},
	# Bellerive: the roof's underside and the stands' soffits read purple once the grass's green is taken
	# out of their light (the stand shader); Google Earth shows them a neutral dark grey. Roof sheeting matte.
	"bellerive": {
		"roof_soffit": {"albedo_color": Color(1.06, 0.98, 0.9)},
		"bel_roof_white": {"metallic": 0.0, "roughness": 0.9},
		# The practice nets' veil is matte: glossy, it mirrored the sky and the roof net read as a sheet
		# of blue from above.
		"mesh": {"roughness": 1.0, "metallic_specular": 0.0},
		# The grass hill, beds and practice turf are matte: seen low from the stand their sheen turned the lawn olive-brown. The hill is as light as the oval (24 April 2022 photo).
		"grass_bank": {"metallic_specular": 0.0, "albedo_color": Color(1.41, 1.31, 1.75)}, "scrub": {"metallic_specular": 0.0}, "turf_dark": {"metallic_specular": 0.0}, "mulch": {"metallic_specular": 0.0},
	},
	# GMHBA (Google Earth 3D, 2026-11-22): the treads under the roofs were painted dark ("_d") and then shaded
	# again by the real roof, so they read near-black where the real rows read mid grey; the shade is the
	# renderer's job, so they take the sunlit tones back. Roof sheeting matte, as at the MCG.
	"gmhba": {
		"bowl_clear": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX, "metallic_specular": 0.0},   # the glass along the deck's front (26 Dec)
		# Solar panels: near-black in Google Earth, not a sky mirror.
		"solar": {"roughness": 0.85},
		"tread_d": {"albedo_color": Color(1.9, 1.9, 1.9)},
		"aisle_d": {"albedo_color": Color(1.6, 1.6, 1.6)},
		"tread": {"albedo_color": Color(1.15, 1.15, 1.12)},
		"roof": {"metallic": 0.0, "roughness": 0.9},
		"roofg": {"metallic": 0.0, "roughness": 0.9},
		"membrane_lit_gm": {"albedo_color": Color(0.55, 0.55, 0.53)},   # the folded roofs from below: the pale front fabric and the grey sheet behind it, between the day photo of October 2019 and the night photo (27 Dec)
		"zinc_under": {"albedo_color": Color(2.05, 2.0, 2.0)},
	},
	"mcg": {
		# (16 Dec, aisle steps, 43fdc94f 08:4x: F02/F05/F06/F25 aisles read as flat lavender ramps) the aisles' own paints:
		# treads plain concrete grey at their own luminance (their lavender tint out; a warm tint fitted on photo R2 drew
		# red-brown in the sun, F19/F10), risers 0.45 of their tread's so each step edge reads (R2: edges 0.63 of treads,
		# sRGB). Not tread_dark/sw_tread (the rows' concrete too) nor mcc_white (the MCC's fascias and walls)
		"aisle_light": {"albedo_color": Color(1.012, 0.995, 1.012), "metallic_specular": 0.0},
		"aisle_dark": {"albedo_color": Color(1.049, 0.996, 0.920), "metallic_specular": 0.0},
		"tread_light": {"albedo_color": Color(1.002, 0.997, 1.023), "metallic_specular": 0.0},
		"tread_light_riser": {"albedo_color": Color(0.829, 0.814, 0.829), "metallic_specular": 0.0},
		"roof_white": {"metallic": 0.0, "roughness": 0.9, "albedo_color": Color(0.84, 0.84, 0.8)},
		"roof_grey": {"metallic": 0.0, "roughness": 0.9, "albedo_color": Color(0.72, 0.72, 0.684)},
		"roof_teal": {"albedo_color": Color(0.72, 0.86, 0.8)},
		# The north roof all the way round, the MCC's roof top too (Google Earth 2026): one pale band, a warm pale sheet
		# (Earth 196, 198, 192 ponsford, 206, 205, 200 olympic) and a near-white mint inner band (191, 205, 199 and
		# 189, 202, 197), fitted per channel on the whole band in both views (three fits); matte, so the sky's blue does not tint it at
		# a low angle (r2: a dark blue-teal band, 108, 148, 157, over a grey-blue sheet). The walkways along the masts: the
		# sheet's own colour, a shade darker.
		"roof_north": {"metallic": 0.0, "roughness": 1.0, "metallic_specular": 0.2, "albedo_color": Color(0.733, 0.738, 0.773)},
		"roof_mint": {"metallic": 0.0, "roughness": 1.0, "metallic_specular": 0.2, "albedo_color": Color(0.835, 0.792, 0.819)},
		"roof_walk": {"metallic": 0.0, "roughness": 1.0, "metallic_specular": 0.2, "albedo_color": Color(0.642, 0.646, 0.677)},
		# the north's clear band seen from below: clear sheeting, so the sky and the steel above show through it, dimmed by
		# the sheet's colour (a multiply over what is behind: its transmission); its top (roof_mint) is drawn from above
		# only (FRONT_ONLY) and still casts its shadow
		"roof_soffit_c": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "blend_mode": BaseMaterial3D.BLEND_MODE_MUL,
				"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "disable_fog": true, "albedo_color": Color(1.0, 1.0, 1.0)},
		# The roof's underside sheets (roof_soffit_n, roof_soffit_s0..s3, mb.py ALIAS: main's roof_soffit paint and texture) and
		# its north steel (roof_rafter_n: main's steel_dark) take no fix here. Fitted on R2 (night): held at main's
		# values until the P02 day-photo fit (43fdc94f 13 Dec 20:32). The end trusses and the hung box (roof_end, roof_pa) are
		# main's steel_dark too (mb.py ALIAS), untinted; the guy strut and the cabinet (roof_strut, roof_cab) are main's
		# steel_galv, its paint below copied by name.
		# (24 Dec) The Shane Warne side's front sheets (s0, s1, then s2, s3 further in) by day: the sunlit bowl lights them
		# (photo of December 2025: 118, 120, 121 at the front edge), more than this light gives them (44, 56, 68). Raised to
		# the photo by day only (night_tint takes it back). For the present light: with more light under the roofs, take off.
		"roof_soffit_s0": {"albedo_color": Color(1.80, 1.72, 1.62)}, "roof_soffit_s1": {"albedo_color": Color(1.80, 1.72, 1.62)},
		"roof_soffit_s2": {"albedo_color": Color(1.35, 1.31, 1.26)}, "roof_soffit_s3": {"albedo_color": Color(1.35, 1.31, 1.26)},
		# (22 Dec) the south roof's trusses are near-black blue steel in the sun too (photos 06, 07); ours caught it as pale wedges.
		"roof_rafter": {"metallic": 0.0, "roughness": 0.9, "metallic_specular": 0.0, "albedo_color": Color(0.55, 0.58, 0.62)},
		"roof_strut": {"metallic": 0.0, "roughness": 0.55, "albedo_color": Color(0.9, 0.9, 0.88)},
		"roof_cab": {"metallic": 0.0, "roughness": 0.55, "albedo_color": Color(0.9, 0.9, 0.88)},
		# The north stands' masts and ties: pale painted tubes in Google Earth, not dark galvanised.
		"steel_galv": {"metallic": 0.0, "roughness": 0.55, "albedo_color": Color(0.9, 0.9, 0.88)},
		# PC GPU check against the 2022-26 photos (2026-11-30): the six light towers are painted white, they rendered
		# grey; the stair towers are raw grey precast (Gates 4, 5, 7), they rendered near white.
		# (b2, 13 Dec) paints <= 1: was 1.8 (linear, on the white tile's 238 = 0.855 -> 1.54, above white); the tile is
		# the paint. Refit after the light.
		# (22 Dec) Under the present light the sunlit outside drew flat white (255) on every pale paint: roof, towers,
		# walls, steel. Filmed at 1.0, 0.75, 0.55 and 0.40 of each paint, these are the strengths that land on the 2019
		# aerial and Google Earth: the towers' white about 225, the roof sheet about 200, no wall over about 232. The
		# north roof's three sheets above were taken down the same way (x 0.66 and 0.68), the grey roofs x 0.9.
		"paint_white": {"albedo_color": Color(0.68, 0.68, 0.68)},
		"roof_fascia": {"albedo_color": Color(0.68, 0.68, 0.68)},
		"steel_white": {"albedo_color": Color(0.72, 0.72, 0.72)},
		"tower_steel": {"albedo_color": Color(0.72, 0.72, 0.72)},
		"tower_num": {"albedo_color": Color(0.72, 0.72, 0.72)},
		"backclad": {"albedo_color": Color(0.72, 0.72, 0.72)},
		"skylight": {"albedo_color": Color(0.72, 0.72, 0.72)},
		"mast_grey": {"albedo_color": Color(0.9, 0.9, 0.9)},
		"deck_roof": {"albedo_color": Color(0.78, 0.78, 0.78)},
		"conc_light": {"albedo_color": Color(0.85, 0.85, 0.85)},
		"pon_fascia": {"albedo_color": Color(0.75, 0.75, 0.75)},
		"fac_gate": {"albedo_color": Color(0.7, 0.7, 0.7)},
		"fac_gate2": {"albedo_color": Color(0.7, 0.7, 0.7)},
		"fac_neblock": {"albedo_color": Color(0.62, 0.62, 0.62)},
		"fac_plant": {"albedo_color": Color(0.66, 0.66, 0.66)},
		"fac_endpale": {"albedo_color": Color(0.66, 0.66, 0.66)},
		"fac_swpale": {"albedo_color": Color(0.72, 0.72, 0.72)},
		"fac_nwblock": {"albedo_color": Color(0.7, 0.7, 0.7)},
		"fac_posterblk": {"albedo_color": Color(0.7, 0.7, 0.7)},
		"fac_east": {"albedo_color": Color(0.7, 0.7, 0.7)},
		"fac_mural": {"albedo_color": Color(0.7, 0.7, 0.7)},
		"fac_box": {"albedo_color": Color(0.8, 0.8, 0.8)},
		"fac_stair": {"albedo_color": Color(0.92, 0.88, 0.82)},
		# The MCC's walls under its slabs, matched to photo 01 from its own spot (fence camera, step 1), each measured on
		# its own pixels: glass about (69, 75, 76), the concourse's ceiling (45, 44, 45), the soffits of L3 and the lounge
		# (62, 65, 58), the dark recess behind the L4 drums (42, 43, 47), the concourse's back (55, 53, 51). Little light
		# reaches them, and no grazing reflection (specular 0: at those angles it mirrored the grass and turned them
		# cyan), so each is scaled per channel until it lands on the photo. Faces that look down and faces that look out
		# take different light, so each kind has its own (one fit for both turned the upright ones maroon).
		# (Board 2 item 3, 43fdc94f 15 Dec 07:39) the glass bays refit under the sky-light bake, photo 01 at exposure 6.60,
		# per channel on their own pixels, the film's own response per channel from two rounds (fr/glass_fit_r2.json);
		# were 1.383, 1.458, 1.66 and 1.87, 2.13, 3.24 (fitted on the old light). The lounge keeps the old fit (Board 2 later).
		# (16 Dec, 43fdc94f 09:2x) builder 3's rooms behind the lower glass, tinted like box_glass so their warm blocks stop
		# reading as random rectangles in f17: band 28, 18, 10 -> 11, 16, 25 (box_glass 36, 49, 61), blocks 78, 63, 47 -> 44, 56, 76
		# (17 Dec A7, fec7e660) refit close up at his A5/A7 cameras on photo 01: it drew navy there
		"mcc_glaze": {"albedo_color": Color(1.308, 1.519, 1.603), "metallic_specular": 0.0},
		"mcc_lounge": {"albedo_color": Color(1.383, 1.458, 1.66), "metallic_specular": 0.0},
		# the glazed bay right of the centre pier (build.py MCC glaze_b): photo 01 / t15-t16 there, about (1.35, 1.45, 1.95) times the rest
		# (17 Dec A7, fec7e660) refit close up at his A5/A7 cameras on photo 01: it drew bright blue there
		"mcc_glaze_b": {"albedo_color": Color(2.826, 3.092, 3.528), "metallic_specular": 0.0},
		"mcc_dark": {"albedo_color": Color(2.40, 1.56, 1.60), "metallic_specular": 0.0},
		# (16 Dec, f26) lit by the concourse ceiling's lamps (DAY_LAMPS), so its paint too: 2.74, 2.06, 1.97 read maroon
		# (17 Dec A7, fec7e660) refit close up at his A5/A7 cameras on photo 01: it drew maroon there
		"mcc_soffit": {"albedo_color": Color(3.656, 4.000, 3.705), "metallic_specular": 0.0},
		"mcc_recess": {"albedo_color": Color(1.16, 1.04, 0.68), "metallic_specular": 0.0},
		# The Shane Warne Stand from photo 07's own spot: its recesses (18, 48, 17) and the roof's underside over it
		# (28, 39, 34), both near black; the bowl's tier wall and soffit rendered them (109, 119, 130) and (201, 193, 207)
		# (p2, exposure 1, sun-balance light) the recess x photo/game in linear light: (18, 78, 28) to (18, 48, 17); the
		# soffit to photo 07's dark neutral grey (24, 26, 25) by the turf ratio (r2: 04's brown read orange)
		# (r3) all by the turf ratio: the upper recess 07's dark green (11, 37, 11), the lower one under L2a and L3's
		# landings 07's blue-black (10, 20, 25); the blue block's treads navy under L3's clear blue (30, 85, 120), darker
		# under L2a's (20, 37, 90); the ledges below sunlit light grey (165, 172, 142). (r4) Row by row: L3's fascia 07's
		# cool grey in shade (122, 149, 149; it was sage), the board row over L2b its mixed boards' blue-grey (75, 101, 120)
		# (e3) the recesses, the glazed wall under L2b's ledge and its ribbon board: photo R2's true colours, painted in
		# paint5.py, no lift (07's dark green was r3's lift, 0.46, 0.86, 0.08 / 0.37, 0.58, 0.36: a light cast, not paint)
		"sw_recess": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"sw_recess_lo": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"sw_recess_glz": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"sw_ribbon": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		# (b2, 13 Dec) paints <= 1, each channel clamped at 1.0 (was sw_soffit 1.9, 1.76, 1.55; sw_tread and its riser
		# 0.45, 1.3, 2.0). Refit after the light.
		"sw_soffit": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		# (C, 43fdc94f 13 Dec 21:50) the box level's downlights and the Warne's three round lamps (build.py box_lamps,
		# lamp_globes) unlit: R2 is a night photo; their tiles are main's paint_white (paint5.py), no fix here.
		# The Warne's treads untinted: main's tread_dark paints in the tiles (paint5.py RECOLOUR), no lift
		"sw_tread": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"sw_tread_riser": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"sw_tread2": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"sw_tread2_riser": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		# (e1) L3's beam and the SW end's box storey, (e2) the slab's underside over the box: their true colours in the
		# paint (photo R2), no lift
		"sw_fascia3": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"sw_box": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"sw_conc": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		# (C 21:50) untinted: main's conc_grey in the tiles (paint5.py RECOLOUR)
		"sw_board": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"sw_fascia": {"albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		# (t62i) x photo / t62h at (850, 540): (36, 37, 41) vs (40, 46, 54), blue (Baggins: neutral grey)
		"mcc_rback": {"albedo_color": Color(1.30, 0.94, 0.74), "metallic_specular": 0.0},
		"mcc_rback2": {"albedo_color": Color(2.12, 1.74, 1.63), "metallic_specular": 0.0},
		"mcc_hplate": {"metallic_specular": 0.0},
		# (16 Dec, the director's fly-around f35: the concourse under the L2 slab drew black) refit per channel on photo 01's
		# own camera with their lamps on and no sky-light bake: under the lamps alone the old paints (2.03, 2.10, 1.75 and
		# 2.40, 1.56, 1.60, warmed against the bake's blue light) read orange and maroon; now the back 42, 44, 44 on the
		# photo's 44, 43, 44 and the ceiling 42, 38, 40 on 43, 39, 37 (fr/f21/lamp01.py, ceil01.py's boxes and ID mask)
		# (17 Dec A7, fec7e660) refit close up at his A5/A7 cameras on photo 01: it drew brown there
		"mcc_conc": {"albedo_color": Color(2.060, 2.650, 3.420), "metallic_specular": 0.0},
		# (17 Dec A5, fec7e660) refit from under it (his A5 camera): 1.914, 1.777, 1.701 drew (37, 29, 16), brown,
		# where photo 01 has (43, 39, 37); now (43, 38, 38)
		"mcc_ceil": {"albedo_color": Color(2.03, 2.05, 2.25), "metallic_specular": 0.0},
		# (17 Dec A7, fec7e660) refit close up at his A5/A7 cameras on photo 01: it drew brown there
		"mcc_pier": {"albedo_color": Color(1.740, 1.780, 2.050), "metallic_specular": 0.0},
		# (17 Dec A7, fec7e660) refit close up at his A5/A7 cameras on photo 01: it drew brown there
		"mcc_grey": {"albedo_color": Color(2.263, 2.539, 3.018), "metallic_specular": 0.0},
		"mcc_rpier": {"metallic_specular": 0.0},
		"mcc_gpier": {"metallic_specular": 0.0},
		# The MCC's pale concrete: the afternoon light turns its whites cyan, (217, 230, 230) on the white band where
		# photo 01 has (228-235, 237-243, 244-249) (x 570-1500, y 380-520), and the paint cannot lean further blue (its
		# blue is at 255), so the white takes the rest here; the end wall rendered (169, 180, 191) against (178, 190, 199)
		# at x 0-175, y 640-800. No sheen: it was worth 3 levels (t60s).
		# (43fdc94f 15 Dec 07:45) drawn at 0.80, real white paint (it drew 0.95, brighter than any paint, and clipped at photo
		# 01's exposure under the sky-light bake): 1.06, 1.035, 1.065 x 0.80 / 0.95
		"mcc_white": {"albedo_color": Color(0.893, 0.872, 0.897), "metallic_specular": 0.0},
		# (m6, the director 18 Dec: "just make it look nice and believable") the MCC face's own white (mccbay.py FACE_W:
		# its fascias, walls, stair housings, the band under the sign's rail, the stand's end wall), a clean white in the
		# stand's shade: mcc_white drew (111, 119, 133) there in m5b's front and stairs views, and the film climbs about
		# 90-115 levels a stop there (m6: 1.47, 1.34, 1.17 on this tile drew 194, 183, 167; 3.17, 2.74, 2.26 clipped to
		# 255 and glowed), so each channel is set to land near (190, 190, 190). Its doorways' silver frames (about 150,
		# 155, 160) and steel kick plates and push bars (about 175, 178, 180) on the same tile; their plain glass
		# (mccbay.py: the mcc_rglass tile, opaque, glass's sheen) to glass.png's own colour (46, 56, 68).
		# (m6c) m6b drew the white (182, 185, 190) and the doors' glass (6, 13, 31) beside the wall's (13, 28, 46) in the
		# stairs view: the white a touch warmer, the doors' glass 1.4x
		"mcc_white_f": {"albedo_color": Color(1.51, 1.45, 1.40), "metallic_specular": 0.0},
		"mcc_door_frame": {"albedo_color": Color(1.12, 1.11, 1.11), "metallic_specular": 0.0},
		"mcc_door_bar": {"albedo_color": Color(1.31, 1.30, 1.29), "metallic_specular": 0.0},
		"mcc_door_glass": {"albedo_color": Color(0.248, 0.276, 0.315)},
		"mcc_l1wall": {"albedo_color": Color(1.06, 1.035, 1.065), "metallic_specular": 0.0},
		"mcc_drum": {"metallic_specular": 0.0},
		"mcc_slab": {"metallic_specular": 0.0},
		"mcc_step": {"albedo_color": Color(1.012, 1.007, 0.910), "metallic_specular": 0.0},
		"mcc_step_r": {"albedo_color": Color(0.980, 0.980, 0.879), "metallic_specular": 0.0},
		"mcc_step_m": {"albedo_color": Color(0.987, 1.013, 0.926), "metallic_specular": 0.0},
		"mcc_slab_d": {"metallic_specular": 0.0},
		"mcc_box_s": {"metallic_specular": 0.0},
		"mcc_box_t": {"metallic_specular": 0.0},
		"mcc_cheek": {"albedo_color": Color(1.05, 1.055, 1.04), "metallic_specular": 0.0},
		"mcc_cheek_d": {"metallic_specular": 0.0},
		"mcc_wall": {"metallic_specular": 0.0},
		"mcc_box": {"metallic_specular": 0.0},
		"mcc_tread": {"albedo_color": Color(1.007, 0.997, 1.012), "metallic_specular": 0.0},
		"mcc_tread_riser": {"albedo_color": Color(0.803, 0.789, 0.803), "metallic_specular": 0.0},
		# (17 Dec G5 nose, fec7e660) the pale line on each MCC row's front edge and the aisle steps' grip strip: the
		# treads' own finish, no sheen
		"mcc_tread_nose": {"metallic_specular": 0.0},
		"mcc_grip": {"metallic_specular": 0.0},
		"mcc_cage": {"metallic_specular": 0.0},
		"mcc_void": {"metallic_specular": 0.0},
		# (16 Dec lv4c, orchestrator 03:00) faces no light reaches. The MCC end's void wall behind its stair (build.py
		# MCC_VOID_F, f17): 7, 8, 16 from the director's f17 camera where photo 01 has 61, 65, 72; a lift of 3.0 read
		# 79, 91, 108 (the measured run), so this. The Ponsford doorways' tunnel end (vom_end): R2 and his cameras see it
		# through the opening, a lit tan wall in R2 (117, 90, 66); the light never reaches it (a 4x lift showed nothing),
		# so it glows its own tan.
		"mcc_void_f": {"albedo_color": Color(2.57, 2.44, 2.30), "metallic_specular": 0.0},
		"vom_end": {"emission_enabled": true, "emission": Color(0.38, 0.30, 0.23), "emission_energy_multiplier": 1.0,
				"metallic_specular": 0.0},
		# (A1x, 7c4ea100 17 Dec) the exit sign over the A1 glass doors: lit, so drawn at its own paint whatever the light
		"exit_sign": {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "albedo_color": Color(1.0, 1.0, 1.0), "metallic_specular": 0.0},
		"mcc_hoop": {"metallic_specular": 0.0},
		# (t62e) t62d's lifts read the ceiling teal and the cheek's foot red: each scaled to the photo's colour there
		"mcc_void_c": {"albedo_color": Color(3.15, 2.0, 1.76), "metallic_specular": 0.0},
		"mcc_void_e": {"albedo_color": Color(1.69, 1.46, 1.51), "metallic_specular": 0.0},
		"mcc_soffit_e": {"albedo_color": Color(2.98, 2.45, 2.25), "metallic_specular": 0.0},
		# The cage and drum glass, blended and drawn after the film (render priority MAX; the film is MAX - 1). The film
		# redraws the screen as it was copied before any see-through surface, so a blended pane drawn before it vanished
		# (t21), and dithered in the opaque pass it read as TV static (t62h, Baggins and both Sonnets). Lit as the rest, so
		# it dims at night with the stand; the film's grade and grain are not on it.
		"mcc_mesh_l": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX, "metallic_specular": 0.0},  # (F18E)
		"mcc_mesh": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX,
				"metallic_specular": 0.0},
		# L3's front rail glass, the same way (t62i); a faint tint, no lift (t62l: t62k's lift read as a milky veil)
		"mcc_rglass": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX,
				"metallic_specular": 0.0},
		# The big screens' side walls (screen set-back, 15 Dec): clear glass the score reads through (photo 07)
		"scr_cheek": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX,
				"metallic_specular": 0.0},
		"mcc_slab_l": {"metallic_specular": 0.0},
		"mcc_cagegl": {"metallic_specular": 0.0},
		"mcc_l4sof": {"albedo_color": Color(2.52, 1.99, 2.29), "metallic_specular": 0.0},
		# L3's left end (t62e): the glazed box, the stair's angled wall, the corridor, the lounge's pier, door and wall
		"mcc_bx_w": {"metallic_specular": 0.0},
		"mcc_bx_e": {"metallic_specular": 0.0},
		"mcc_bx_fr": {"metallic_specular": 0.0},
		"mcc_col_w": {"albedo_color": Color(0.69, 0.74, 0.79), "metallic_specular": 0.0},  # (F17 lamps)
		"mcc_bx_up": {"metallic_specular": 0.0},
		"mcc_swedge": {"metallic_specular": 0.0},
		"mcc_bx_ct": {"metallic_specular": 0.0},
		"mcc_bx_sof": {"albedo_color": Color(1.0, 1.19, 1.30), "metallic_specular": 0.0},  # (F17 lamps)
		"mcc_bx_tan": {"albedo_color": Color(1.02, 1.17, 1.39), "metallic_specular": 0.0},  # (F17 lamps)
		"mcc_bx_in": {"metallic_specular": 0.0},
		"mcc_bx_c": {"metallic_specular": 0.0},
		"mcc_bx_b": {"albedo_color": Color(1.0, 1.05, 0.95), "metallic_specular": 0.0},  # (F17 lamps)
		"mcc_bx_gl": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX,
				"metallic_specular": 0.0},
		# (own F10, ORCH 19:25) the NE gap's boxes clear again as F10's pass (mcc_bx_gl's alpha 90: texture 150 x 0.6),
		# its Olympic-side grid back (build.py) so the glass still reads from the bank's top rows (F09)
		"ne_gl": {"transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "render_priority": Material.RENDER_PRIORITY_MAX,
				"metallic_specular": 0.0},  # (own F09, r52) its texture's alpha alone (220): photo 10's pale panes
		"mcc_slot": {"metallic_specular": 0.0},
		"mcc_rail_k": {"metallic_specular": 0.0},
		"mcc_riser_d": {"metallic_specular": 0.0},
		"mcc_cwall_d": {"albedo_color": Color(1.15, 1.33, 1.60), "metallic_specular": 0.0},  # (F17 lamps)
		"mcc_hstep": {"metallic_specular": 0.0},
		"mcc_swall": {"metallic_specular": 0.0},
		"mcc_cwall": {"metallic_specular": 0.0},
		"mcc_lpier": {"albedo_color": Color(1.11, 1.25, 1.30), "metallic_specular": 0.0},  # (F17 lamps)
		"mcc_door": {"albedo_color": Color(0.81, 0.98, 1.33), "metallic_specular": 0.0},  # (F17 lamps)
		"mcc_lwall": {"albedo_color": Color(1.09, 1.33, 1.57), "metallic_specular": 0.0},  # (F17 lamps)
		# the lounge's soffit over the box, in shade: mcc_soffit_e's lift times photo / render (77, 85, 98) / (142, 126, 132),
		# then (t62g) / (66, 85, 105)
		"mcc_soffit_b": {"albedo_color": Color(1.88, 1.64, 1.58), "metallic_specular": 0.0},
	},
	# Optus (2026-11-21, against Google Earth): the white PTFE roof is matte; built at roughness 0.6 it
	# took the sky's blue from every angle. The bronze fins (tools/grounds/optus/bronze.py) carry the slate
	# and warm streaks they show from the air; with no sky to mirror (the stand shader lights them), a
	# metal only turned them black in shade (2026-11-22), so they stay nearly matte.
	"optus": {
		"roof": {"metallic": 0.0, "roughness": 0.95, "albedo_color": Color(0.97, 0.96, 0.93)},
		# the north suites' glass back walls by ratio to the slab fronts (photo 2a, day: glass/slab 0.064 linear; the
		# recess paint gave 0.151; trials 0.42/0.48 sit on the render's dark floor, 0.6 gave 1.11x). Refit after the
		# light (fec7e660).
		"optus_suite": {"albedo_color": Color(0.947, 0.914, 0.586)},
		# the same glass by day: the suite rooms photo 04 shows lit after dark, and the club's back
		"optus_suitelamp": {"albedo_color": Color(0.831, 0.7, 0.598)},
		"optus_clubback": {"albedo_color": Color(1.05, 1.06, 0.825)},
		# the north tunnel mouth's inside (photo 04: a dark warm room, L 0.047, B/G 0.60): the concrete darkened and warmed;
		# its floor dark (0.12 in 04; the concrete read 0.58)
		"optus_tunroom": {"albedo_color": Color(0.5, 0.48, 0.38)},
		"optus_tunfloor": {"albedo_color": Color(0.2, 0.19, 0.15)},
		"optus_tunsign": {"albedo_color": Color(0.6, 0.18, 0.12)},
		# Photo 2a (solved camera): the rim heads are dark bodies with bright faces. Body paint fitted to the photo's
		# head/sky in the left third, the one third it moves (faces unchanged).
		"optus_lamp_case": {"albedo_color": Color(0.31, 0.31, 0.32)},
		# Photo 2a's rim beam in-frame (far rim x 200-770) is 0.65 of the gantry slate's solid girder in the same camera
		# (linear 0.08-0.09 v 0.11-0.17): the beam and the truss members on its gantry texture.
		"optus_beam": {"albedo_color": Color(1.47, 1.45, 1.35)},
		# (25 Dec) every part of the roof seen from the seats, each times photo 2a over the game from the photo's own spot, per
		# channel in linear light, under today's light: warm cream fabric (157, 142, 119), its arms and boxes the same family.
		"membrane_lit_under": {"albedo_color": Color(0.932, 0.902, 0.859)},
		"membrane_lit_truss": {"albedo_color": Color(1.03, 0.999, 0.985)}, "membrane_lit_slot": {"albedo_color": Color(0.486, 0.507, 0.496)},
		"membrane_lit_box": {"albedo_color": Color(1.29, 1.19, 0.957)}, "membrane_lit_panel": {"albedo_color": Color(0.687, 0.666, 0.565)},
		"membrane_lit_lattice": {"albedo_color": Color(0.752, 0.695, 0.552)},
		"optus_gantry": {"albedo_color": Color(2.61, 2.45, 2)}, "optus_lilac": {"albedo_color": Color(2.8, 2.5, 1.9)},
		"optus_lamp": {"albedo_color": Color(1.15, 1.18, 1.3)}, "optus_flange": {"albedo_color": Color(0.42, 0.41, 0.45)},
		"optus_pod": {"albedo_color": Color(0.7, 0.7, 0.75)}, "catwalk": {"albedo_color": Color(1.1, 1.02, 0.922)},
		# and in the bowl: the dark walls under and beside the screens, the rooms behind the middle tier, the aisles' half steps
		"screen_void": {"albedo_color": Color(2.72, 2.44, 2.45)}, "screen_pier": {"albedo_color": Color(1.55, 1.52, 1.56)},
		"optus_recess": {"albedo_color": Color(1.4, 1.4, 1.22)},
		"aisle_step": {"albedo_color": Color(0.48, 0.41, 0.339)}, "aisle_step_mid": {"albedo_color": Color(0.444, 0.436, 0.402)},
		"membrane_lit_rimtube": {"albedo_color": Color(0.955, 1.06, 1.19)}, "optus_strut": {"albedo_color": Color(0.537, 0.537, 0.496)}, "deck": {"albedo_color": Color(0.584, 0.618, 0.618)},
		"portal_white": {"albedo_color": Color(0.256, 0.239, 0.232)}, "aisle_step_up": {"albedo_color": Color(0.216, 0.202, 0.184)}, "optus_tread": {"albedo_color": Color(0.881, 0.906, 0.906)},
		"ribbon": {"albedo_color": Color(1, 0.906, 0.931)}, "white": {"albedo_color": Color(0.735, 0.735, 0.767)}, "bronze": {"metallic": 0.1, "roughness": 0.5},
		"sign_a": {"metallic": 0.1, "roughness": 0.5},
		# The glass storeys read blue-teal grey from outside in daylight (bronze.py glass), not sky blue.
		"glass": {"metallic": 0.1, "roughness": 0.3, "albedo_color": Color(0.95, 0.71, 0.61)},
		# its bars thin grey-green from the street (the west front, 25 Dec), the glazed storey under the bronze as dark as the podium there
		"steel_out": {"albedo_color": Color(0.54, 0.6, 0.57)}, "storey": {"albedo_color": Color(0.6, 0.6, 0.58)},
	},
	# SCG (2026-11-22, against Google Earth): the roofs are matte pale grey, not glossy white that takes
	# the sky's blue; the heritage stands' roofs a pale weathered sage, not bright green; the glass
	# blue-grey behind pale mullions, not deep blue.
	"scg": {
		# warm white: Google Earth's (238, 235, 222); the match light's sky had turned (0.84, 0.83, 0.8) pale blue
		"roof": {"metallic": 0.0, "roughness": 0.95, "albedo_color": Color(0.88, 0.85, 0.77)},
		"fascia": {"metallic": 0.0, "roughness": 0.9},
		"hroof": {"metallic": 0.0, "roughness": 0.85, "albedo_color": Color(2.0, 1.2, 1.75)},
		"hgreen": {"albedo_color": Color(2.0, 1.2, 1.75)},
		"glasst": {"metallic": 0.0, "roughness": 0.6, "albedo_color": Color(1.45, 0.88, 0.58)},
		"glass": {"metallic": 0.0, "roughness": 0.6, "albedo_color": Color(0.95, 0.88, 0.8)},
		"glassd": {"metallic": 0.0, "roughness": 0.6, "albedo_color": Color(1.0, 0.93, 0.85)},
		"glassroof": {"metallic": 0.0, "roughness": 0.4},
		# The concourse paving round the stands: Google Earth's warm grey concrete (155, 148, 138), as the
		# map paints the forecourts beyond it (tools/grounds/scg/surrounds.py CONCOURSE), not near-white.
		"conc": {"metallic": 0.0, "roughness": 1.0, "albedo_color": Color(0.6, 0.56, 0.5)},
		"podium": {"metallic": 0.0, "roughness": 1.0, "albedo_color": Color(0.62, 0.58, 0.52)},
		# painted iron, matte: with the sun ahead of the camera its sheen filmed the pavilions' green roofs white (every photo: green)
		"h_roof": {"roughness": 1.0, "metallic_specular": 0.05}, "h_sheet": {"roughness": 1.0, "metallic_specular": 0.05},
		"h_dgreen": {"roughness": 1.0, "metallic_specular": 0.05}, "h_dome": {"roughness": 0.95, "metallic_specular": 0.1},
		"h_gut": {"roughness": 1.0, "metallic_specular": 0.05}, "h_corb": {"roughness": 1.0, "metallic_specular": 0.05},
		"h_pale": {"roughness": 1.0, "metallic_specular": 0.05}, "h_red": {"roughness": 1.0, "metallic_specular": 0.05},
		"s_white": {"roughness": 0.95, "metallic_specular": 0.1}, "s_roof": {"roughness": 0.95, "metallic_specular": 0.1},
		"s_panel": {"roughness": 0.95, "metallic_specular": 0.1}, "w_slab": {"roughness": 0.95, "metallic_specular": 0.1},
		"w_sheet": {"roughness": 0.95, "metallic_specular": 0.1}, "s_roofl": {"roughness": 0.95, "metallic_specular": 0.1},
		"s_roofd": {"roughness": 0.95, "metallic_specular": 0.1}, "s_clear": {"roughness": 0.95, "metallic_specular": 0.1},
	},
}

## Ribbed steel sheet under a roof, by ground and material: [pitch m, at radius m, shade peak to peak], drawn by the stand
## shader (oval3d_stand.gdshader rib_*). MCG, the Warne side's underside (roof_soffit_s0..s3), photo R2 (2022, 13 Dec):
## ribs front to back every 150 mm (period 7.3 px at 48.7 px/m, r 101-108; 149-151 mm in three bands). The shade (8-9% in
## R2) is a brightness read: fitted on R2 (night), held at 0 until the P02 day-photo fit (43fdc94f 13 Dec 20:32).
const RIBS := {"mcg": {"roof_soffit_s0": [0.15, 105.0, 0.0], "roof_soffit_s1": [0.15, 105.0, 0.0],
		"roof_soffit_s2": [0.15, 105.0, 0.0], "roof_soffit_s3": [0.15, 105.0, 0.0]}}

## Windows to the outside behind a stand's food bars, seen from the ground (the stand shader's day_window: their own paint times
## this by day, nothing after dark). The Shane Warne Stand's read as white as the sky in the photo of December 2025.
## scr_day: the glass beside the two screens, a dark pane that the day behind it turns white (photos 03, 10, 2026), dark again
## seen from the air (photo 25): under 0, only from level with it or from below.
const DAY_WINDOWS := {
		# Marrara (26 Dec, photos 04, 10, 16, 18 and 21 of September 2025): the stand's underside, its black steel, the block walls and the
		# Long Centre's front stand in shade in every photo, brown-black and warm grey; the blue sky light alone drew them navy.
		"mr_under": 0.45, "mr_black": 1.0, "mr_steel": 0.7, "mr_bracket": 0.8, "mr_deckedge": 0.6, "mr_blockdark": 0.6, "mr_dark": 0.6, "mr_slab": 0.35, "mr_planter": 0.4,
		"mr_clad": 0.2, "mr_lcpane": 0.4, "mr_panel": 0.3, "mr_terr": 0.25, "mr_white": 0.12, "mr_col": 0.25, "mr_block": 0.3, "mr_blockgrey": 0.25, "mr_weather": 0.25, "mr_louvre": 0.3,
		"mr_cream": 0.15, "mr_cream2": 0.25, "mr_sheetgrey": 0.3, "mr_brownframe": 0.35, "mr_timber": 0.4, "mr_navy": 0.3, "mr_screen2": 0.6, "mr_conc": 0.12, "mr_step": 0.12,
		"mr_fascia": 0.28, "mr_ceil": 0.15, "mr_cwall": 0.2, "mr_ply": 0.2, "mr_navylo": 0.3, "mr_gfront": 0.6, "mr_s_name": 0.28, "mr_s_tiostad": 0.3,
		"sw_day": 1.0, "scr_day": -14.0}
## Glass that leans out over the field and mirrors the mown grass by day wherever the mirrored line of sight lands on it (the
## stand shader's field_glass, the grass in linear light). The Shane Warne Stand's boxes over and under its light blue deck: green
## in every photo from the stands across (2013, December 2025), dark in the one from the boundary (2026).
const FIELD_GLASS := {"sw_recess_glz": Vector3(0.060, 0.120, 0.042)}
## How far that glass leans out (radians): the boxes under the height z (metres over the field), the ones over it. The only leans
## at which the photos hold together: grass right across the 2013 one, all but the left end of the December 2025 one, past the fence from the 2026 one.
const FIELD_GLASS_LEAN := Vector3(0.044, 0.074, 15.0)
## Open steel decks (bars, mesh) seen from under: the daylight between the bars, as a share of their own paint (the stand
## shader's open_deck). Photo 23 (2023) reads 112, 122, 132 under the members' gate's shelves.
const OPEN_DECKS := {"gate_louvre": 0.65, "gate_grating": 0.65}
## The MCC's rooms behind the glass, lit after dark (the stand shader's lit_room: their own paint, warm, times this).
## mcc_glaze_b's paint is about 1.46 x mcc_glaze's (MATERIAL_FIX), so its share is smaller for the same light.
## (t65c) 0.42 of t65b's: there the night glass clipped to white over 27-36% of L2 and red over 63-82% (both Sonnets).
## The screens' stair towers (twr_front, scr_glass) are not here: dark at night as photo 1 (a match night, the screen
## sides black), not lit as R2 (an event evening). Orchestrator ruling, 15 Dec 08:36.
const LIT_ROOMS := {"mcc_glaze": 0.25, "mcc_glaze_b": 0.17, "mcc_lounge": 0.35}
## Faces lit by a faint glow in the model where they had no light of their own (the MCC's concourse and its ceiling,
## emission 0.10 in mcg.glb): under the sky-light bake they read the bake instead, glow off (Oval3DTurf.light_stands;
## Board 2 item 1, 43fdc94f 15 Dec 07:39). With or without the bake they take the stand shader and their lamps: left to
## the model's glow they drew black (the director's fly-around f35, 16 Dec). The MCC's glass, the rooms behind it, its
## recesses and the soffit over them (no glow in the model) drew pure black by day too, voids in f01, f16-f18, f26, f35:
## they take the same lamps (43fdc94f 16 Dec 07:50, no refit). So do the Ponsford's back walkway and its balustrade,
## black bands under the roof in f13, f14, f21 (item 4, 43fdc94f 16 Dec 08:30).
## And the Warne's roof trusses and gantry steel (roof_rafter): their downward faces drew 0, 0, 0 in f22 (no fill reaches
## them), so the near truss read as jagged black shards (43fdc94f 16 Dec 08:5x).
const FILL_LIT := ["mcc_conc", "mcc_ceil", "mcc_glaze", "mcc_lounge", "mcc_recess", "mcc_rback", "mcc_soffit",
		"walk_dark", "tier_balus_po", "roof_rafter", "mcc_bx_tan", "mcc_col_w", "mcc_cwall_d", "mcc_bx_b", "mcc_bx_sof", "mcc_lpier", "mcc_door", "mcc_lwall"]
## Those faces' own lamps, on by day as in photo 01 (lit shop fronts, a warm dark ceiling): the stand shader's lamps,
## their paint, warm, times this, the same in every look and never scaled by the sun; after dark the larger of this and
## the lit rooms', never the sum. Fit on photo 01 at its exposure 6.60 (43fdc94f 15 Dec 07:52, Board 2 item 2).
## (16 Dec) refit with no sky-light bake, the lamps now nearly all their light: 0.081 and 0.022 read the back 18, 18, 18
## and the ceiling 6, 6, 13 on photo 01's 44, 43, 44 and 43, 39, 37; with the paints above now 42, 44, 44 and 42, 38, 40
## The glass, the recesses, the rooms and the soffit reuse those two: the walls the concourse back's, the soffit and the
## glass (a dark band) the ceiling's.
## (item 4) The Ponsford's walkway and balustrade (both paints dark, 28, 32, 37 and 21, 23, 24): fit to photo R2, its walk
## wall 9% of its seats' light (linear), so 26 on F14's own seats: 1.4 reads 21-34 with no window clipping to white
## (2.0 clipped 0.3% of f13/f14), 1.0 read 15-18.
## roof_rafter 0.3: f22's truss box black 17% -> 0.6%, its undersides 21-45, below the roof sheeting over them (45-50),
## as steel in shade reads; 0.12 left 5% black.
const DAY_LAMPS := {"mcc_conc": 0.547, "mcc_ceil": 0.238, "mcc_lounge": 0.547, "mcc_recess": 0.547, "mcc_rback": 0.547,
		"mcc_soffit": 0.238, "mcc_glaze": 0.238, "walk_dark": 1.4, "tier_balus_po": 1.4, "roof_rafter": 0.3, "mcc_bx_tan": 0.547, "mcc_col_w": 0.547, "mcc_cwall_d": 0.547, "mcc_bx_b": 0.55, "mcc_bx_sof": 0.6, "mcc_lpier": 0.547, "mcc_door": 0.547, "mcc_lwall": 0.547}

## A material's own light after dark, linear (the stand shader's night_glow, times oval_night): none by day. Optus
## (photo 3a, night): the floodlight heads round the roof's inner edge a near-continuous white ring, the LED strips on
## the inner rim and along the trusses lilac, the speaker pods as pale as photo 04 has them, and a warm cream strip under the rim
## beam where the lamps light it.
const NIGHT_GLOW := {
		# Football Park (tools/grounds/football_park/polish.py): the lamps of the four light towers, dark by day.
		"fp_lamp": Color(6.0, 6.0, 6.2),
		# ENGIE: the small lights in the roofs over the back rows (photos of 2018 and March 2024).
		"engie_down": Color(3.4, 2.9, 2.0), "sail_cream": Color(0.16, 0.1, 0.022), "post_lamp": Color(3.6, 3.2, 2.5),   # the entrance: its two sails lit from below, the plaza's lamp posts
		# GMHBA (26 Dec, the night photo of 2024 and the entrance at dusk): the rooms behind the entrance glass.
		"nw_glass": Color(0.028, 0.025, 0.017), "nw_glass_top": Color(0.085, 0.057, 0.018), "nw_slat": Color(0.05, 0.025, 0.01), "membrane_lit_nw": Color(0.165, 0.112, 0.034),
		# and its roofs from below, lit by the lamps of the ground itself: the white fabric, the grey sheets behind it.
		"membrane_lit_gm": Color(0.112, 0.118, 0.12), "zinc_under": Color(0.002, 0.002, 0.002),
		# Bruce Stadium (tools/grounds/bruce/polish.py): the lamps of the four light towers, dark by day.
		"br_flood": Color(6.0, 6.0, 6.2),
		# Accor Stadium (26 Dec, the 2025 grand final at night): the lamps under the roof edge and on the arches.
		"acc_lamp": Color(6.0, 6.0, 6.2),
		# Adelaide Oval (26 Dec, the April 2025 match photos at dusk): the lamps of the light towers and under the roofs, the LED ribbons and screens
		"ao_lamp": Color(6.0, 6.0, 6.2), "ao_led": Color(0.03, 0.06, 0.3),
		# Manuka Oval (26 Dec, the 2026 photo from behind with the lights on): the lamps of the light towers, dark by day
		"mk_lamp": Color(6.0, 6.0, 6.2),
		# People First Stadium (26 Dec, two night photos of 2026): the floodlights along the roof front, the west stand's blue light bands
		"pf_lamp": Color(6.0, 6.0, 6.2), "pf_ledw": Color(0.02, 0.12, 0.26),
		"optus_lamp": Color(6.0, 6.0, 6.2), "optus_lilac": Color(0.45, 0.18, 1.1),
		"membrane_lit_lilac": Color(0.45, 0.18, 1.1),
		"optus_pod": Color(0.29, 0.36, 0.39), "optus_led": Color(0.35, 0.6, 5.0), "optus_rimlight": Color(1.3, 1.2, 0.95), "optus_suite": Color(0.048, 0.046, 0.032),
		"optus_suitelamp": Color(0.15, 0.125, 0.075), "optus_clubback": Color(0.016, 0.024, 0.013),
		"optus_tunroom": Color(0.03, 0.032, 0.018), "optus_glassbox": Color(0.09, 0.075, 0.045),
		"optus_tunsign": Color(0.26, 0.09, 0.05), "optus_tunlamp": Color(0.1, 0.08, 0.035),
		"optus_blocklamp": Color(0.7, 0.6, 0.3), "optus_glazed": Color(0.02, 0.023, 0.02), "gantry_lamp": Color(6.0, 6.0, 6.2), "sign_teal": Color(0.0, 0.41, 0.46),
		# (26 Dec, photos 3c and 3d) the light strips on the planks; the rooms behind the street glass
		"optus_strip": Color(2.6, 1.1, 0.3), "storey": Color(0.3, 0.215, 0.1), "pav_glass": Color(0.24, 0.18, 0.09),
		"hall_far": Color(0.26, 0.19, 0.095), "hall_stair": Color(0.32, 0.25, 0.14), "hall_edge": Color(0.36, 0.28, 0.16),
		# Marvel (26 Dec): the terrace's strings of lamps, the lounge windows and the street front's glass
		"outer_bulb": Color(3.0, 2.1, 1.0), "outer_black": Color(0.05, 0.044, 0.03), "fcglass": Color(0.1, 0.115, 0.1),
		# The Gabba (26 Dec, photos lv10 and tg_v): the gate boxes lit through their ribs, the halls and shops behind them
		"gb_box_y": Color(0.5, 0.33, 0.04), "gb_box_y2": Color(0.2, 0.13, 0.015), "gb_box_t": Color(0.012, 0.15, 0.27), "gb_box_t2": Color(0.004, 0.05, 0.1),
		"gb_box_p": Color(0.1, 0.11, 0.24), "gb_box_p2": Color(0.02, 0.018, 0.07), "gb_foyer": Color(0.15, 0.135, 0.105), "gb_shopglass": Color(0.14, 0.11, 0.06)}
## Letters lit from inside after dark, painted on the same picture as the wall behind them: how strongly the picture's bright parts
## (the letters) glow (oval3d_stand's sign_glow). Optus's name signs, white and yellow on the dark bronze (photo 3d).
const NIGHT_SIGNS := {"roof_board": 1.4, "entry_sign": 0.5, "gm_led": 0.7, "gm_entry": 0.8, "gm_roofword": 0.6, "gm_roofsign": 0.6, "acc_sign": 0.6, "pf_led": 0.7, "pf_sign2": 0.6, "sign_a": 1.5, "sign_marvel": 1.2, "sign_stadium": 1.2, "sign_marvel_e": 1.2, "sign_stadium_e": 1.2, "outer_grid": 1.6, "gb_lit": 1.5}
## The MCC's concrete is painted warm against the day's blue sky light; under the night lamps that warmth showed as
## pink-lilac fascias and plum undersides (t65 night: piers, drums and the L4 fascia went x0.79 red, x0.68 green,
## x0.70 blue from day to night). At night each gets this back: that measured cast taken out, and a paint warmed by
## its own colour in MATERIAL_FIX (red over green by 1.15 or more: the soffits, ceilings, voids) taken back to grey.
const NIGHT_GREY := Vector3(0.91, 1.06, 1.03)
## Bellerive's pale concrete, render and white steel burnt out to plain white in the day's sun (Sept 2022 photos 04 and 05: sunlit
## concrete 208 207 207 and 213 207 190). Paints whose names begin so carry this share of their colour in the model
## (tools/grounds/bellerive/polish.py, the same numbers) and get it back under the night lights.
const BEL_DAY := {"acc_soffit": Vector3(3.86, 3.94, 4.92), "bel_": Vector3(0.475, 0.525, 0.63), "belh_": Vector3(0.69, 0.725, 0.79), "belw_": Vector3(0.26, 0.295, 0.37),
	# Barossa Park (26 Dec): linings and ceilings raised for the day in MATERIAL_FIX, taken back under the lamps (measured in both films)
	"bz_soffit": Vector3(2.85, 3.26, 4.05), "bz_zinc_u": Vector3(4.1, 4.1, 4.0), "bz_ceil": Vector3(2.81, 2.74, 2.6),
	"bz_inner": Vector3(1.11, 0.93, 1.05), "bz_door": Vector3(1.11, 0.93, 1.05), "bz_fascia": Vector3(1.05, 0.92, 1.02)}
static func night_tint(mat: String) -> Vector3:
	for pale: String in BEL_DAY:
		if mat.begins_with(pale):
			return Vector3.ONE / (BEL_DAY[pale] as Vector3)
	var fix: Dictionary = MATERIAL_FIX["mcg"].get(mat, {})
	if mat.begins_with("roof_soffit_s") and fix.has("albedo_color"):   # raised for the day only: its own paint at night
		var day := (fix["albedo_color"] as Color).srgb_to_linear()
		return Vector3(1.0 / day.r, 1.0 / day.g, 1.0 / day.b)
	if not mat.begins_with("mcc_") or LIT_ROOMS.has(mat):
		return Vector3.ONE
	var c: Color = fix.get("albedo_color", Color.WHITE)
	if c.r < 1.15 * c.g:
		return NIGHT_GREY
	var lum := 0.3 * c.r + 0.59 * c.g + 0.11 * c.b
	return NIGHT_GREY * Vector3(lum / c.r, lum / c.g, lum / c.b)

## The pre-game scene's opening shot at each ground, set by the director in the ground inspector (C copies
## it): [x, y, z, facing, looking] exactly as the inspector prints them, in the ground's own metres (x along
## the ground, y up from the turf, z across it; facing in degrees clockwise from looking up the ground to -z,
## looking in degrees above level). Through-the-banner (Oval3DBanner) opens on it. Looks only.
## 2026-11-27: Adelaide "x 163.4 y 30.0 z -91.8, facing 245 deg, looking -8 deg";
## MCG "x 208.2 y 56.3 z 83.9, facing 305 deg, looking -13 deg".
const PREGAME_VIEW := {
	"adelaide": [163.4, 30.0, -91.8, 245.0, -8.0],
	"mcg": [208.2, 56.3, 83.9, 305.0, -13.0],
	# Stadium Square under the MARVEL STADIUM sign, at a fan's eye height (director's pick, 29 Nov 2026: Camera 1)
	"marvel": [179.1, 5.1, -2.7, 250.7, 10.1],
}


## True when ground slug has a set pre-match camera view.
static func has_pregame_view(slug: String) -> bool:
	return PREGAME_VIEW.has(slug)


## The pre-game camera at `slug` in the ground's frame (the Oval3D's, before it turns for the ends),
## built as the inspector builds its camera from the same numbers. IDENTITY when the ground has none.
static func pregame_view(slug: String) -> Transform3D:
	if not PREGAME_VIEW.has(slug):
		return Transform3D.IDENTITY
	var v: Array = PREGAME_VIEW[slug]
	return view_transform(float(v[0]), float(v[1]), float(v[2]), float(v[3]), float(v[4]))


## A camera at (x, y, z) facing `facing` degrees and looking `looking` degrees up, the inspector's way.
static func view_transform(x: float, y: float, z: float, facing: float, looking: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(looking), -deg_to_rad(facing), 0.0)), Vector3(x, y, z))


## Grounds with a roof that opens: the model's node for the roof shut over the field and the node for
## it slid back, of which instantiate() shows one. Marvel Stadium plays AFL with its roof shut (as the
## match scenes draw it, data/grounds.json "roof": "closed"); the fly-through can open it (set_roof).
## Shut, the stadium casts no sun shadow: under it the ground is lit by the roof's own lights. Looks only.
const ROOFS := {"marvel": {"shut": "roofshut", "open": "roofopen",
		"under": ["roofshut", "roofopen", "slab", "end", "truss", "nocast"]}}
## The render layer of a roofed ground's roof (ROOFS "under": its plates, fixed slabs, end roofs and trusses) and
## nothing else. Under the shut roof its lights (Oval3DTurf._indoor) leave this layer out: the roof's lamps hang
## under it and shine down, so the roof's underside and trusses take only the light thrown back from the bowl
## (PC check of round 17b: lit by the key light through the roof they read tan with bright white trusses, where
## the 2019 roof-shut photo shows a dark charcoal underside with only the lamp banks bright).
const ROOF_LAYER := 1 << 17
## The visual layer of what stands outside a ground whose roof moves (ROOFS): its gates, the buildings, bridges and
## land round it, its background scene. The lamps that light the bowl (a shut roof's, an open roof's rim lamps at
## night) leave it out, and it keeps the day's sun, or a street's dim light at night (Oval3DTurf._outdoor).
const OUTSIDE_LAYER := 1 << 16

## Models that carry their colours on the vertices (glTF COLOR_0) under a tiling detail texture.
## Godot's glTF reader keeps the colours but does not paint with them, so the loader turns that on.
const VERTEX_COLOURED := ["adelaide"]

## Grounds whose seats throw no shadows (see _instances).
const SEATS_NO_SHADOW := ["bellerive"]
## The far seats' shader. A shader here is a path, loaded where a ground first uses it: as a preload it loaded
## at every launch, because the main menu's flat oval names this class (bug bash M-12).
const SEAT_FAR_SHADER := "res://scripts/ui/match/seat_far.gdshader"
## The near seats' shader, for a ground in SEAT_FAR.
const SEAT_NEAR_SHADER := "res://scripts/ui/match/seat_near.gdshader"
## The surrounds' ground shader.
const SURROUNDS_SHADER := "res://scripts/ui/match/surrounds_ground.gdshader"
## The land's close-up grain (land_detail.gdshader), at the grounds it was looked at on (26 Dec 2026).
const LAND_SHADER := "res://scripts/ui/match/land_detail.gdshader"
const LAND_GRAIN := "res://assets/oval3d/turf/land_detail.png"
const DETAILED_LAND := ["marvel", "optus", "gabba", "scg", "adelaide", "people_first", "manuka", "york_park", "bellerive", "north_hobart", "macpoint",
		"ikon_park", "whitten", "windy_hill", "moorabbin", "norwood", "barossa", "summit", "hands", "riverway", "cazalys", "traeger", "mars", "blacktown", "victoria_park",
		"engie", "gmhba", "sky", "waca", "football_park", "subiaco", "waverley_park", "bruce", "jiangwan", "accor", "marrara"]
## The land close round a ground traced sharp (<slug>/near_land.webp, tools/grounds/near_land.py): how wide (m) the ground's own land map is;
## the traced one is NEAR_LAND_SPAN m wide and both are centred on the model's origin. A traced one of another width: map width * 640 / that width (bruce: 3000 m, traced 800 m wide, 2400).
const NEAR_LAND := {"optus": 3000.0, "marvel": 2048.0, "scg": 2048.0, "people_first": 3000.0, "york_park": 2048.0, "riverway": 3000.0, "summit": 3000.0,
	"blacktown": 3000.0, "cazalys": 2048.0, "macpoint": 3000.0, "victoria_park": 2048.0, "engie": 2048.0, "gmhba": 2048.0, "sky": 3000.0, "jiangwan": 3000.0, "accor": 3000.0, "marrara": 2048.0, "waverley_park": 2048.0, "bruce": 2400.0}
const NEAR_LAND_SPAN := 640.0
## Grounds whose seats turn into far rows (_seat_far_mesh) between SEAT_FAR_FROM and SEAT_FAR_TO m.
const SEAT_FAR := ["bellerive"]
## Where (m) the seats start turning into far rows.
const SEAT_FAR_FROM := 40.0
## Where (m) only the far rows are left.
const SEAT_FAR_TO := 70.0
## (G3FAR) Grounds whose chairs are drawn in full only near the camera (builder 2 17 Dec; the MCG's moulded chairs
## are 198 triangles each, 14 million round the ground): a slice of chairs whose middle is over this many metres
## from the camera draws its far template instead (far_<template>.bin beside the template: the same chair in the
## same place, a quarter of the triangles). 55 m is where the crowd's 3D people give way to cards (Oval3DCrowd.MIX_D).
const SEAT_NEAR_TO := {"mcg": 55.0}

## Each seat colour as the model paints it (the mean of its seat texture; sRGB).
const SEAT_COLOURS := {
	# Football Park (tools/grounds/football_park/polish.py): bare aluminium benches, the front rows old timber (1997 aerial, the empty bays).
	"seat_fp_silver": Color8(152, 153, 157), "seat_fp_timber": Color8(134, 121, 102), "seat_fp_post": Color8(80, 77, 75),
	# Waverley Park (tools/grounds/waverley_park/polish.py): painted timber benches, a colour to a block (1996 aerial).
	"seat_wv_blue": Color8(74, 88, 134), "seat_wv_dkgreen": Color8(42, 68, 50), "seat_wv_dusk": Color8(136, 102, 98), "seat_wv_green": Color8(54, 118, 82),
	"seat_wv_maroon": Color8(112, 50, 56), "seat_wv_navy": Color8(34, 38, 60), "seat_wv_red": Color8(176, 42, 48), "seat_wv_rose": Color8(186, 86, 84),
	"seat_wv_rust": Color8(140, 78, 66), "seat_wv_sage": Color8(122, 142, 116), "seat_wv_timber": Color8(116, 102, 90), "seat_wv_white": Color8(176, 170, 166),
	"seat_wv_yellow": Color8(206, 156, 62), "seat_wv_post": Color8(88, 82, 78),
	# Bruce Stadium (tools/grounds/bruce/polish.py): one orange-brown everywhere (two photos of 18 April 1990).
	"seat_br_orange": Color8(190, 104, 42),
	# Subiaco Oval (tools/grounds/subiaco/polish.py): the dark green seats of all its stands (level photo from the south seats).
	"seat_subi_green": Color8(36, 74, 72),
	# Accor Stadium (tools/grounds/accor/polish.py): slate blue and aqua in waves, the club seats black (006, stands_050, stands_059, 7 April 2023); its seat brackets.
	"seat_acc_slate": Color8(136, 160, 198), "seat_acc_aqua": Color8(126, 184, 200), "seat_acc_club": Color8(52, 58, 66), "acc_leg": Color8(120, 124, 128),
	# The WACA (tools/grounds/waca/polish.py): brown and clay terraces, green, cream and old green rows, the Inverarity's orange and blue, the Prindiville's grey-brown and maroon, the Lillee-Marsh's green and navy, bare timber benches (1987 State Library photos, 1992 aerial).
	"seat_wa_brown": Color8(122, 66, 50), "seat_wa_clay": Color8(172, 98, 72), "seat_wa_tan": Color8(194, 174, 152), "seat_wa_green": Color8(46, 112, 66), "seat_wa_old": Color8(84, 138, 100),
	"seat_wa_orange": Color8(204, 138, 54), "seat_wa_blue": Color8(62, 88, 168), "seat_wa_dark": Color8(112, 104, 98), "seat_wa_maroon": Color8(82, 50, 50),
	"seat_wa_lgreen": Color8(34, 136, 84), "seat_wa_navy": Color8(44, 52, 68), "seat_wa_bench": Color8(96, 82, 70),
	# People First Stadium (tools/grounds/people_first/polish.py): red, pale grey and slate, by rows as in the 2026 photos from the field.
	"seat_pf_red": Color8(178, 29, 37), "seat_pf_grey": Color8(138, 141, 142), "seat_pf_slate": Color8(80, 84, 90),
	# Windy Hill (tools/grounds/windy_hill/polish.py): dark slatted benches under the roofs, weathered timber in the open (Essendon Historical Society and The Holy Boot photos).
	"seat_wh_bench_dark": Color8(62, 60, 58), "seat_wh_bench_pale": Color8(112, 108, 100),
	# Moorabbin Oval (tools/grounds/moorabbin/polish.py): blue seats before the Huggins Stand, green and bare timber benches (austadiums photos).
	"seat_mb_blue": Color8(64, 96, 150), "seat_mb_green": Color8(58, 96, 74), "seat_mb_bench_green": Color8(54, 94, 68), "seat_mb_bench_timber": Color8(134, 124, 110),
	# Ikon Park (tools/grounds/ikon_park/polish.py): Legends blocks blue and pale by turns, Heroes and Pratt red, blue, yellow and grey, painted timber benches (photos 2017-2025).
	"seat_ip_navy": Color8(66, 80, 108), "seat_ip_pale": Color8(114, 126, 112), "seat_ip_red": Color8(168, 52, 46), "seat_ip_blue": Color8(62, 104, 156),
	"seat_ip_tan": Color8(196, 172, 122), "seat_ip_yellow": Color8(222, 204, 48), "seat_ip_grey": Color8(136, 130, 124), "seat_ip_bench_red": Color8(196, 40, 40), "seat_ip_bench_green": Color8(58, 92, 72),
	"seat_ip_bench_timber": Color8(118, 112, 102), "seat_ip_bench_maroon": Color8(112, 48, 48), "seat_ip_bench_yellow": Color8(216, 204, 60),
	# Summit Park: the lime tip-up seats of the clubroom stand (photos of 9 January 2026).
	"seat_summit_lime": Color(0.463, 0.537, 0.204),
	# Traeger Park: the grandstand's navy tip-up seats, the three front rows faded pale by the sun with some slate ones between (October 2025 photos).
	"seat_tr_pale": Color8(196, 200, 206), "seat_tr_slate": Color8(112, 124, 146), "seat_tr_navy": Color8(44, 54, 80),
	# Mars Stadium (seat_blue and seat_greyblue there keep the values already here).
	"seat_cream": Color(0.785, 0.747, 0.655), "seat_white": Color(0.815, 0.830, 0.845),
	"seat_navyblue": Color(0.157, 0.235, 0.502), "seat_charcoal": Color(0.141, 0.165, 0.227),
	"seat_slategrey": Color8(56, 59, 66), "seat_lightgrey": Color(0.698, 0.714, 0.737),
	# Accor: aqua lower bowl (seat_teal there keeps the value already here).
	"seat_aqua": Color(0.527, 0.719, 0.757),
	# Bellerive (tools/grounds/bellerive/polish.py): sky and royal blue low down, grey-green over them in the Ponting Stand and warm grey in the David Boon Stand (May 2024
	# and April 2022 photos); the members' pale blue and the media centre's dark seats; the hill's grey-white rows; cream and teal in the North East Stand.
	"seat_bel_blue": Color8(54, 145, 203), "seat_bel_royal": Color8(34, 64, 175), "seat_bel_green": Color8(135, 153, 148), "seat_bel_warm": Color8(163, 158, 151),
	"seat_bel_pale": Color8(150, 168, 186), "seat_bel_dark": Color8(58, 62, 70), "seat_bel_white": Color8(206, 196, 184), "seat_bel_cream": Color8(222, 200, 180), "seat_bel_teal": Color8(110, 146, 146),
	# Manuka, measured in the photo from the Bradman side with the media centre in it (26 Dec 2026): pale blue-green front rows with a dark green back
	# row, the mixed stands' five colours, the Hill Stands' red, the Bradman's pale slate blue-grey.
	"seat_mk_sky": Color8(118, 150, 164), "seat_mk_teal": Color8(16, 64, 62), "seat_mk_blue": Color8(28, 36, 70),
	"seat_mk_grey": Color8(134, 156, 164), "seat_mk_red": Color8(168, 34, 38), "seat_mk_orange": Color8(222, 102, 40),
	"seat_mk_navy": Color8(142, 149, 157),
	# GMHBA, from photo p12: blue and white shells in pairs (tools/grounds/gmhba/post/post.py).
	"seat_gmhba_blue": Color8(82, 84, 104), "seat_gmhba_kj": Color8(28, 74, 124), "seat_gmhba_white": Color8(172, 176, 180),
	# The Ponsford and Olympic stands (bearings 235-305 and 16-69) by tier, l1 lower to l3 top, one pink-grey seat in
	# both: (e4) photo R2's (2022, overcast) sRGB medians of each tier's seat patches, as e1 read the Warne's right
	# block, the true colour with no lift: lower (159, 152, 154), top (160, 151, 147). The middle tier sits under L3's
	# overhang (its patches read 114, 105, 98: shade and warm downlights, the light's), so it takes the open tiers'
	# mean. Olympic R1 (dusk) reads the same hue (lower 210, 206, 210). Was (0.675, 0.655, 0.637), (0.70, 0.657,
	# 0.601), (0.624, 0.586, 0.533): a fit with the light in it.
	# (C, 43fdc94f 13 Dec 21:50) R2 is a night photo, so its medians are not seat-colour evidence: each tier main's
	# colour for that tier (main: seat_mcg_navy lower, seat_mcg_white middle, seat_mcg_teal top)
	# (director 14 Dec, via 43fdc94f 02:12) Ponsford lower tier "Grey, 2022 photo": (159, 152, 154), its seats only.
	# Olympic's lower tier was in the same file; its own (seats_seat_mcg_ol_l1.bin, b 10-70) was navy with no photo of it:
	# photo 03 and the December 2025 one show it the pale grey of the two tiers over it, right on under the screen.
	"seat_mcg_po_l1": Color(159.0 / 255.0, 152.0 / 255.0, 154.0 / 255.0), "seat_mcg_ol_l1": Color(0.80, 0.82, 0.84),
	"seat_mcg_po_l2": Color(0.86, 0.90, 0.97),
	"seat_mcg_po_l3": Color(0.80, 0.82, 0.84),
	# The Shane Warne Stand (bearings 69-239): all 42,000 of its seats were replaced in 2025, finished that December
	# (sportsvenuebusiness.com 17 Dec 2025, aceseating.com.au), so every photo before that shows the old teal, tan and
	# mauve ones. By the new photos (four of December 2025 in sun and shade, one of 8-9 September 2026): navy in the middle
	# fourteen bays of the top and lower decks and pale blue-grey in the seven bays at each end (the "r" files hold both
	# ends: model bearings under 108.15 and over 194 on the top deck, under the aisle at 107 and over 193.6 on the lower),
	# the narrow deck under the top one bright light blue and the one under that navy, both from end to end. Each paint is
	# the one that shows the straight-on photo's colours in the sun under the present light (film sRGB, paints filmed at 1,
	# 0.9, 0.8 and 0.7: grey 187, 193, 210 on the photo's 192, 193, 206; navy 84, 128, 196 on 99, 132, 184; light blue 155,
	# 193, 222 on 174, 193, 220). Fitted again when the light changes.
	"seat_mcg_sw_l3": Color(0.05, 0.19, 0.41), "seat_mcg_sw_l3r": Color(0.385, 0.41, 0.51),
	"seat_mcg_sw_l2b": Color(0.335, 0.53, 0.84), "seat_mcg_sw_l2br": Color(0.335, 0.53, 0.84),
	"seat_mcg_sw_l2a": Color(0.05, 0.19, 0.41), "seat_mcg_sw_l2ar": Color(0.05, 0.19, 0.41),
	"seat_mcg_sw_l1": Color(0.05, 0.19, 0.41), "seat_mcg_sw_l1r": Color(0.385, 0.41, 0.51),
	# Marvel Stadium by level and side (tools/grounds/marvel/inside.py): each block against the white MARVEL seats of the same
	# picture (Wikimedia Commons "Marvel Stadium during curtain raiser", 1 July 2022): the lower level warm grey; the middle
	# pale blue-grey on the city side and the ends (mid), dark on the members' half (mdk); the top cream on the wings (upc),
	# blue-grey at the ends (up). One grey all round until 25 Dec 2026.
	"seat_marvel_lo": Color8(161, 160, 154), "seat_marvel_mid": Color8(111, 123, 128), "seat_marvel_mdk": Color8(80, 78, 80),
	"seat_marvel_up": Color8(110, 119, 124), "seat_marvel_upc": Color8(143, 135, 126),
	# The MARVEL letters' red (outside audit 2026-11-28, "bright scarlet"): measured against the grey seats beside them,
	# roof shut, photos read red 1.2-1.4x the grey with green and blue at about half, saturation 0.65; 196,28,36 rendered
	# 2.05x and 0.30 (PC check 29 Nov, archive round19/seat_red). This red renders as the photos read.
	"seat_marvel_mred": Color8(190, 60, 57), "seat_marvel_mwhite": Color8(250, 248, 243),
	# The MCC (north-west; each tier to its own aisle: lower 286.7-8.2, middle 287.0-7.7, top 288.9-8.0), one teal-green
	# seat in the director's photo of the MCC tiers under the MELBOURNE CRICKET CLUB sign (10 Dec). By level, each fitted to photo 01's seat-coloured pixels (people masked out, step1/seatfit.py): the
	# light differs level to level (L1 in the sun, L2 and L3 under the slab above, L4 open), and the photo's seats read
	# pale teal, not green: L4 152,189,182, L3 99,135,144, L2 113,151,165, L1 164,205,218 (t17 one-green renders
	# 116,146,139 / 127,158,150 / 162,191,183 / 68,118,127). "green" is L4 (and any green past the MCC).
	# (t64) each scaled by photo 01 over the t63d render, the medians at L4 x 300-900 y 40-200, L3 x 1500-2400 y 730-840
	# (game 640-740), L2 x 300-1400 y 1250-1400 (game 1150-1300), L1 x 2400-2700 y 1850-1940: L4 149,178,171 against
	# 137,166,159; L3 73,103,104 against 73,82,83 (no green); L2 103,138,148 against 81,116,128; L1 205,227,242 against
	# 158,182,185 (photo 01's L1 is pale ice-mint, the game's was grey).
	# (t64b) L3 and L2 again on seat-only boxes (the t64 boxes above took in glass): L3 x 1200-1390 y 860-950 and
	# x 800-900 y 900-960, photo 93,136,141 against t64's 103,162,169; L2 x 1100-1300 y 1300-1400 and x 2000-2300
	# y 1250-1350, photo 118,160,172 against 146,183,190
	# (t64c) The game's sun never reaches L1 or L4 (traced, step1/sunray.py: the roof and the slab above take it), so
	# each is fitted to photo 01's seats in shade, not its sunlit patches: L4 x 1300-1600 y 20-120, photo 117,158,148
	# against t64b's 161,190,178; L1 low left, photo 142,175,189 against 195,217,226 (photo 01's low right is in sun).
	# L1 is graded by the light that reaches each seat, as the mobile renderer has no ambient occlusion: traced from
	# the model alone (step1/skyvis2.py, aosplit.py), the rear rows under the L2 slab (l1r, 0.34 of the front rows'
	# light) and the middle rows (l1m, 0.75); blue_l1 is photo 01's scattered blue seats (90,123,178, about 3%).
	# (t64c) L2 and L3 two-tone, as photo 01 reads them up close: each row a dark green band over pale mint (the
	# backrests' tops over the folded pans in front of them), where one teal read flat. Backrest the photo's darkest
	# fifth, pan its lightest, people-free patches (step1/patch.py): L3 x 620-760 y 905-985 53,94,87 / 135,182,184;
	# L2 x 1417-1457 y 1305-1333 87,129,135 / 167,212,220 (the backrest a little lighter, a person's shade in that fifth)
	# (t65) L1's middle and rear rows the photo's dark green, binned by that light (step1/l1bin.py): B 0.25-0.5 photo
	# about 45,66,60 where t64c read 56,82,96; a fourth group l1t (B 0.50-0.55) for the row the front rows' paint lit to
	# 143,175,192 against the photo's 108,130,142. L3's backrest lifted to the photo's 75,115,110 (t64c 57,108,109).
	# blue_l1 40% less saturated, about 1.5% of L1, mostly on the right as in photo 01 (aosplit.py).
	# (t65b) the groups row by row (aosplit.py: the light averaged along each row), l1m and l1r by photo over t65 at their
	# own seats (step1/l1grp.py): l1m 45,71,63 where t65 read 57,77,91 (blue-slate), l1r 41,48,46 where it read 40,51,49.
	# (t65c) l1m's rows by frame band (step1/l1rows.py, y 1680-1740): t65b rendered them grass green 73,122,85 where the
	# photo's are teal 47-56,76-88,69-81, so x0.68, 0.66, 0.88. l1r's top rows navy-slate 58,74,88 where the photo's are
	# 43,66,61 (Sonnet, x 1700 y 1680): x0.85, 0.97, 0.76 (half way to the full ratio: the walkway regroups those rows)
	# (t66b) the front block by three boxes across it (step1/box3.py): left 142,181,190 against 145,179,195, centre
	# 154,199,209 against 155,189,205, so green +3% (l1, l1t); the right's 204,229,244 is photo 01's sunlit patch, left
	# to the light. Behind the walkway l1m and l1r by photo over t66 at their rows: the photo's dark green 45,66,60.
	# (15 Dec, under the sky-light bake) L4 backrest and pan x1.70 linear so L4 / L2 is photo 01's 1.186 (game 1.195; was 0.866:
	# fitted under the old flat light, the bake gives L4 0.74 of L2's light; fr/b3/fit/fit01.py)
	"seat_mcg_green": Color(0.591, 0.764, 0.737), "seat_mcg_green_l3": Color(0.233, 0.333, 0.293),
	"seat_mcg_green_l2": Color(0.317, 0.460, 0.487), "seat_mcg_green_l1": Color(0.579, 0.697, 0.748),
	# (16 Dec, F03) l1m and l1r refitted under today's light (no sky-light bake): drawn with the photo's shaded pixel as their
	# paint they read 0,8,4 to 15,28,31, black, beside lit concrete (the shade counted twice). Fitted at photo 01's camera
	# so each group's ratio to the walkway wall below it is the photo's (wall 145,157,183; render 119,133,155): l1m
	# 43,68,61, l1r 41,55,49, and the pans, which fill the rows nearest the walkway in that view, 61,99,93 (render was
	# 18,28,31 / 18,24,31 / 6,20,28; fr/f03). l1r's pan keeps l1r over l1m.
	# (16 Dec, ORCH F03 olive band) their shade the photo's teal-green, not olive: photo 01's shaded rows R/G 0.65, B/G 0.85-1.0
	# (40,62,53 / 68,106,107); his F03 read l1m 27,48,31, l1r 24,34,21 (B/G 0.65, olive against l1t's teal 44,71,78).
	# Linear R and B moved so each renders G x0.65 / x0.9 at its own brightness (l1m 31,48,43; l1r 22,34,31); the pans alike
	"seat_mcg_green_l1m": Color(0.348, 0.393, 0.391), "seat_mcg_green_l1r": Color(0.271, 0.309, 0.306),
	"seat_mcg_green_l1t": Color(0.437, 0.518, 0.553),
	"seat_mcg_blue_l1": Color(0.392, 0.450, 0.582),
	# The MCC's five-row bank above the MELBOURNE CRICKET CLUB plate: paler mint than the tiers below. Photo 01 reads it
	# 1.4x the L2 seats (183,217,216 against 115,153,165) where the game, one green throughout, read it alike (115,154,153).
	# Bluer since t60g: it rendered yellow there (159,186,178 / 182,199,183 at x 450-520 y 690-740 / x 520-560
	# y 610-650, photo 155,190,196 / 162,197,197).
	# (G4 rebuilt, 15 Dec) under the sky-light bake photo 01 reads this bank 0.64 of game paint x exact Cycles light, front and back rows
	# alike (0.64 / 0.59), so paint, not the L4 overhang: linear R x0.52, G x0.67, B x0.66 (fr/g4_l3paint.py); was 0.67, 0.755, 0.765,
	# its pan 0.437, 0.49, 0.495 by the same factors.
	"seat_mcg_mint": Color(0.496, 0.629, 0.634),
	# The MCC's seats are tip-up, folded when empty (seat_tmpl_seat_mcg_*.bin the backrest; leg_tmpl.bin the folded
	# pan and its stem, legs_seat_mcg_pan_*.bin): the pan's underside about 0.65 of its backrest in photo 14.
	# (t64) each scaled with its tier's backrest
	"seat_mcg_pan_green": Color(0.383, 0.500, 0.488), "seat_mcg_pan_mint": Color(0.319, 0.405, 0.407),
	"seat_mcg_pan_green_l1": Color(0.377, 0.451, 0.489), "seat_mcg_pan_green_l2": Color(0.516, 0.661, 0.690),
	"seat_mcg_pan_green_l1m": Color(0.419, 0.534, 0.543), "seat_mcg_pan_green_l1r": Color(0.353, 0.424, 0.410),
	"seat_mcg_pan_green_l1t": Color(0.285, 0.335, 0.361),
	"seat_mcg_pan_blue_l1": Color(0.235, 0.270, 0.349),
	"seat_mcg_pan_green_l3": Color(0.435, 0.587, 0.594),
	# (18 Dec, MCC rebuild m4; ORCH: his "darker richer green" on all four levels of the MCC's bays, the edge at its sides
	# right) each level's green x photo A's MCC / neighbour ratio at that level (L4 0.92-0.94, L3 0.98, L2 0.93-0.95, L1 0.92-0.93)
	# (m4g, ORCH: still pale mint; sample his stairs photo) their hue is the shader's (Oval3DTurf SEAT_HUE_MCC, his
	# photo's teal); this paint sets only their brightness: his stairs photo's seat green against the MCC sign's white in
	# the same frame, each level (L1, not in that photo, as L2)
	"seat_mcg_green_mcc": Color(0.4246, 0.6449, 0.6397), "seat_mcg_pan_green_mcc": Color(0.2712, 0.4205, 0.4224),
	"seat_mcg_mint_mcc": Color(0.4576, 0.5823, 0.5934), "seat_mcg_pan_mint_mcc": Color(0.2943, 0.3749, 0.3810),
	"seat_mcg_green_l3_mcc": Color(0.0281, 0.1627, 0.1505), "seat_mcg_pan_green_l3_mcc": Color(0.0843, 0.3048, 0.3276),
	"seat_mcg_green_l2_mcc": Color(0.0890, 0.3474, 0.4621), "seat_mcg_pan_green_l2_mcc": Color(0.1652, 0.5036, 0.6546),
	"seat_mcg_green_l1_mcc": Color(0.1899, 0.5165, 0.6909), "seat_mcg_pan_green_l1_mcc": Color(0.1124, 0.3308, 0.4517),
	"seat_mcg_green_l1m_mcc": Color(0.1013, 0.2870, 0.3612), "seat_mcg_pan_green_l1m_mcc": Color(0.1286, 0.3935, 0.5015),
	"seat_mcg_green_l1r_mcc": Color(0.0717, 0.2236, 0.2826), "seat_mcg_pan_green_l1r_mcc": Color(0.1032, 0.3104, 0.3787),
	"seat_mcg_green_l1t_mcc": Color(0.1355, 0.3814, 0.5108), "seat_mcg_pan_green_l1t_mcc": Color(0.0771, 0.2432, 0.3333),
	"seat_green": Color(0.314, 0.549, 0.455), "seat_teal": Color(0.384, 0.620, 0.541),
	"seat_blue": Color(0.2, 0.318, 0.467), "seat_paleblue": Color(0.482, 0.612, 0.714),
	"seat_mint": Color(0.502, 0.706, 0.655), "seat_dkgreen": Color(0.039, 0.243, 0.125),
	"seat_greyblue": Color(0.361, 0.471, 0.525),
	"s_blue": Color(0.10, 0.47, 0.80), "s_orange": Color(0.87, 0.60, 0.17),
	"s_grey": Color(0.80, 0.82, 0.82), "s_maroon": Color(0.34, 0.12, 0.13),
	"s_gold": Color(0.87, 0.60, 0.17), "s_teal": Color(0.46, 0.55, 0.55),
	# Optus, fitted to photo 2a's empty seats from the photo's own spot. Middle tier: each seat grey-blue or tan
	# (optus build.py), peach-tan overall. Upper tier under the roof: pale sand seats with the odd dark one
	# (optus/seat_classes.py: the real bays' dark-seat motif, read seat by seat from a held-out photo). The dark seats
	# warm brown as 2a's: there they render 0.56/0.56/0.57 of the pale seats per channel (sRGB, same box), and drew
	# 0.59/0.64/0.71 (neutral grey), so the dark paint's channels times 0.949/0.875/0.803 (photo over game).
	# The lower tier is grey-blue with tan chairs among it, thickening to the back rows (2a read at 7,360 px, and the
	# empty ground of 3 Oct 2026: optus/finish.py). The grey fitted per channel, in linear light, to 2a's
	# shaded lower seats (58/62/72; the old grey-blue drew 58/74/94, too blue under a sky that is itself less blue than
	# the photo's, so paint, not light). PROVISIONAL until the sky item: refit then, as the balustrade's clear share.
	# Upper and lower refit 13 Dec: empty seats (crowd 1,500) at 2a's spot against 2a, same box per tier, per
	# channel in linear light, each game read first divided by a true neutral card (linear 0.2591) set in that box
	# under the same light, so only paint is fitted (the cards: upper 0.95 of lower, both a little yellow, B/G 0.85,
	# which is the light's); the frame's exposure from the lower tier. The upper seats drew neutral grey (Lab a/b
	# about 1) where 2a's are warm sand (+5/+10); the lower seats mauve (a +6.9 against +3.8, B over G).
	# Refit 25 Dec 2026 to today's match light, the same photo and spot (the light has moved since: the upper seats drew
	# orange-brown, the middle cream-white, the lower brown): each times photo over game, per channel in linear light, the
	# mean of two sunny and two shaded boxes a tier.
	# (the lower tier's grey chairs are lilac beside its tan ones: red over blue 1.10 against 1.28 in the sun of 2a)
	"seat_lo_grey": Color(0.553, 0.54, 0.572), "seat_lo_tan": Color(0.59, 0.515, 0.47),
	"seat_mid_blue": Color(0.63, 0.61, 0.6), "seat_mid_tan": Color(0.63, 0.57, 0.51),
	"seat_up_pale": Color(0.273, 0.237, 0.2), "seat_up_dark": Color(0.214, 0.181, 0.141),
	# ENGIE Stadium: red tip-up seats on black shells with the odd orange one under the roofs, orange with
	# some red at the open north-east end (a photo sphere in the stands, Jan 2019).
	"seat_engie_red": Color8(168, 30, 38), "seat_engie_orange": Color8(214, 92, 30),
	"seat_engie_pale": Color8(178, 94, 98), "seat_engie_faded": Color8(186, 58, 62), "seat_engie_slate": Color8(150, 158, 172),   # the front rows' and the south side's faded red, the Suttor's and Members' grey back rows (R18 2026)
	"seat_engie_shell": Color8(34, 34, 36),
	# York Park's teal-green plastic (york_park/model/paint.py), the SCG's two seat colours
	# (their glb material colours, linear -> sRGB).
	"seat_plastic": Color(0.34, 0.46, 0.455),
	# Barossa Park: the bright blue seats of Gather Round's temporary stands (the 2026 match photo).
	"seat_barossa_blue": Color(0.12, 0.29, 0.62),
	# The SCG's teal: lighter and greener than its glb material, as the seats read in Google Earth
	# and photos of the ground in daylight (2026-11-22).
	"seat_scg_teal": Color(0.25, 0.55, 0.55), "seat_scg_maroon": Color(0.443, 0.125, 0.163), "seat_scg_black": Color(0.06, 0.065, 0.07),
	# The seven first drafts (#1930; Summit has no seats).
	# Mars Stadium: the two 2026 stands, dark navy with mid grey above the two mountains of their pattern (photo of the finished ground, October 2026).
	"seat_mars_navy": Color8(22, 38, 64),   # the grey is seat_slategrey, a colour only this ground has
	# Hands Oval: the 2023 grandstand's mixed warm grey, grey and dark green seats, the orange stools along its terrace (photos of the finished stand).
	"seat_hands": Color8(196, 186, 182), "seat_hands_grey": Color8(128, 124, 124), "seat_hands_green": Color8(52, 108, 98), "seat_hands_orange": Color8(214, 132, 40),
	"seat_jw_navy": Color8(58, 68, 96),
	"seat_sky_gold": Color(0.775, 0.640, 0.270), "seat_sky_grey": Color(0.266, 0.281, 0.304),
	"seat_bt": Color(0.29, 0.345, 0.39), "seat_mp": Color(0.219, 0.25, 0.296),
	# Adelaide Oval's stand colours, as its model paints them (tools/grounds/adelaide/export.py).
	"seat_ao_navy": Color8(35, 55, 77), "seat_ao_charcoal": Color8(70, 70, 75),
	"seat_ao_slate": Color8(150, 178, 182), "seat_ao_sage": Color8(114, 142, 132),
	"seat_ao_red": Color8(150, 38, 44), "seat_ao_orange": Color8(150, 62, 56),
	# The Gabba's seats, dealt at random in the photos of 2017-2024 (tools/grounds/gabba/polish.py): muted teal near half, gold under a third,
	# maroon the rest; no white ones.
	"seat_gabba_gold": Color8(222, 158, 38), "seat_gabba_maroon": Color8(112, 30, 46),
	"seat_gabba_teal": Color8(88, 128, 134),
	"gabba_steel": Color(0.45, 0.46, 0.47),
	# Norwood (AFLW 2025 photos 01 and 23): the Sir Edwin Smith Stand's green and blue plastic and its
	# timber benches; the Western Stand's teal with its red blocks (Google Earth).
	"seat_nw_green": Color8(46, 112, 74), "seat_nw_blue": Color8(38, 72, 138), "seat_nw_timber": Color8(150, 84, 50),
	"seat_nw_teal": Color8(70, 124, 134), "seat_nw_red": Color8(70, 124, 134),   # Norwood's stand is all teal (photos 01, 02, 23)
	# Marrara (tools/grounds/marrara, photos of September 2025): the stand's sun-faded blue, orange and purple shells on galvanised legs.
	"seat_mr_blue": Color8(112, 172, 208), "seat_mr_orange": Color8(232, 104, 58), "seat_mr_purple": Color8(144, 82, 124), "mr_strap": Color8(98, 103, 106),
	# Victoria Park (tools/grounds/victoria_park, photos of 2026): the terraces' weathered planks, the Ryder Stand's varnished timber,
	# its old rows, the black plastic seats and their galvanised straps.
	"seat_vp_terrace": Color8(122, 108, 90), "seat_vp_timber": Color8(158, 124, 72), "seat_vp_old": Color8(104, 88, 70),
	"seat_vp_black": Color8(40, 41, 44), "vp_strap": Color8(150, 153, 155),
}


## The model folder a match at `ground` plays in, "" when the ground has no model yet.
static func slug_for(ground: String) -> String:
	if GROUNDS.has(ground):
		return str(GROUNDS[ground])
	# GameDB through the tree, so tools that load this before the autoloads still compile.
	var tree := Engine.get_main_loop() as SceneTree
	var db: Node = tree.root.get_node_or_null("GameDB") if tree != null else null
	return str(GROUNDS.get(db.ground_key(ground), "")) if db != null else ""


## The ground's name for a model folder ("MCG" for mcg), as a screen writes it.
static func ground_name(slug: String) -> String:
	for g: String in GROUNDS:
		if str(GROUNDS[g]) == slug:
			return g
	return slug


## The match's boundary fence now: half its length and width (the playing surface plus FENCE).
static func match_fence() -> Vector2:
	return Vector2(MatchMotion.HALF_LEN + FENCE, MatchMotion.HALF_WID + FENCE)


## The playing surface of the model `slug`, half its length and width: its own fence (FIT)
## less FENCE, so the model is laid at its own size with nothing stretched. Vector2.ZERO when
## the model has no measured fence.
static func field(slug: String) -> Vector2:
	if not FIT.has(slug):
		return Vector2.ZERO
	var f: Array = FIT[slug]
	return Vector2(float(f[4]) - FENCE, float(f[5]) - FENCE)


static var _published := {}   # data/grounds.json's grounds, read once (not VignetteGround: no autoloads here)


## The playing surface a match at `ground` is played on, half its length and width: its model's
## (field) where it has one, else its published size (data/grounds.json, as the vignettes draw
## it), else Vector2.ZERO, the standard oval (MatchMotion.use_field).
static func field_for(ground: String) -> Vector2:
	if ground == "":
		return Vector2.ZERO
	var slug := slug_for(ground)
	if slug != "" and FIT.has(slug):
		return field(slug)
	if _published.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/grounds.json"))
		_published = (parsed as Dictionary).get("grounds", {}) if parsed is Dictionary else {"": {}}
	var own: Dictionary = _published.get(ground, {})
	if not (own.has("length") and own.has("width")):
		return Vector2.ZERO
	return Vector2(float(own["length"]), float(own["width"])) * 0.5


static var _traced := {}   # data/ground_boundaries.json's grounds, read once


## The traced boundary of the model `slug` (data/ground_boundaries.json, tools/grounds/boundary/fit_boundary.py):
## "frame" [x, z, degrees] the goals' midpoint and the line through them in the model's metres, "goal_x" half
## the distance between the goal lines, "boundary" the line's Fourier radius about that midpoint, "fence" the
## fence's where it was traced too. {} where the ground's boundary has not been traced yet (it plays on the
## ellipse its FIT row gives).
static func shape_for(slug: String) -> Dictionary:
	if _traced.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground_boundaries.json"))
		_traced = (parsed as Dictionary).get("grounds", {}) if parsed is Dictionary else {}
		if _traced.is_empty():
			_traced = {"": {}}
	return _traced.get(slug, {})


## Play the match at `ground` on its own field (MatchMotion.use_field), and on its traced boundary line and goals
## where it has them (MatchMotion.use_shape). Every match, the fly-through and the tests set the ground up here.
static func play_at(ground: String) -> void:
	play_on(slug_for(ground) if ground != "" else "", field_for(ground))


## ...the same by the model's folder, `half` the field size to fall back on.
static func play_on(slug: String, half: Vector2) -> void:
	MatchMotion.use_field(half)
	var sh := shape_for(slug) if slug != "" else {}
	if not sh.is_empty():
		MatchMotion.use_shape(PackedFloat32Array(sh["boundary"]), float(sh["goal_x"]))
	_fence_on = match_fence_shape(slug)
	empty_seats()


static var _fence_on := PackedFloat32Array()   # match_fence_shape of the ground the match is on


## How far from the middle of the ground the match is on its fence signs stand, at angle `t` from the +x goal: what a
## ball that runs to the fence meets.
static func signs_r(t: float) -> float:
	if MatchMotion.shaped() and not _fence_on.is_empty():
		return MatchMotion.series_r(_fence_on, t) - SIGNS_IN
	var f := match_fence() - Vector2(SIGNS_IN, SIGNS_IN)
	return 1.0 / sqrt(pow(cos(t) / f.x, 2.0) + pow(sin(t) / f.y, 2.0))


## Who sits in the first rows of the ground the match is on (Oval3DCrowd): each one where his hips are over the step he
## has his feet on, facing +Z, and his lap where a ball would lie, by the square metre he is in. For a ball that comes
## down among them (BallPath).
const FIRST_ROWS := 6.0   # m up: no kick comes down in the rows over this
static var _seated := {}


static func empty_seats() -> void:
	_seated.clear()


static func seat_him(at: Transform3D, lap: Vector3) -> void:
	if at.origin.y > FIRST_ROWS:
		return
	var sq := Vector2i(floori(at.origin.x), floori(at.origin.z))
	if not _seated.has(sq):
		_seated[sq] = []
	_seated[sq].append([at, lap])


## The one of them nearest `p` on the field and within `reach` m of it, [where he sits, his lap]; empty when nobody is.
static func who_sits(p: Vector2, reach: float) -> Array:
	var him := []
	var near := reach
	for i in range(floori(p.x - reach), floori(p.x + reach) + 1):
		for j in range(floori(p.y - reach), floori(p.y + reach) + 1):
			for one: Array in _seated.get(Vector2i(i, j), []):
				var at: Vector3 = (one[0] as Transform3D).origin
				var off := Vector2(at.x, at.z).distance_to(p)
				if off < near:
					near = off
					him = one
	return him


## The fence (grass edge) of the ground the match is on, as a Fourier radius in the match's frame, where it was
## traced; else the boundary line FENCE further out (or empty on an untraced ground: the ellipse match_fence()).
static func match_fence_shape(slug: String) -> PackedFloat32Array:
	if not MatchMotion.shaped():
		return PackedFloat32Array()
	var sh := shape_for(slug)
	if sh.has("fence"):
		return PackedFloat32Array(sh["fence"])
	var f := MatchMotion.SHAPE.duplicate()
	f[0] += FENCE
	return f


## Every ground that has a model, by its name.
static func grounds() -> Array:
	return GROUNDS.keys()


## How the model is laid on the match ground: its fence centre to the middle, its arena floor just
## under the turf, its long axis along the ground (x), and scaled so its fence meets the match's
## fence (stretch(): none when the match is on the model's own field, as it always is in play).
static func fit_transform(slug: String) -> Transform3D:
	if not FIT.has(slug):
		return Transform3D.IDENTITY
	var f: Array = FIT[slug]
	var s := stretch(slug)
	var turn := float(f[3])
	var centre := Vector3(float(f[0]), float(f[2]), float(f[1]))
	# A traced ground is laid on its real goals: their midpoint to the middle, the line through them along x,
	# and nothing stretched (the match plays on that very line, MatchMotion.use_shape).
	var sh := shape_for(slug)
	if not sh.is_empty():
		var fr: Array = sh["frame"]
		centre = Vector3(float(fr[0]), float(f[2]), float(fr[1]))
		turn = float(fr[2])
		s = Vector2.ONE
	var basis := Basis.from_scale(Vector3(s.x, 1.0, s.y)) * Basis(Vector3.UP, deg_to_rad(turn))
	return Transform3D(basis, -(basis * centre) - Vector3(0.0, UNDER_TURF, 0.0))


## How much the model is stretched along (x) and across (y) the ground to meet the match's fence:
## none (1, 1) when the match is played on the model's own field (MatchMotion.use_field(field())),
## as every match and the fly-through are.
static func stretch(slug: String) -> Vector2:
	var fence := match_fence()
	var f: Array = FIT.get(slug, [0, 0, 0, 0, fence.x, fence.y])
	return Vector2(fence.x / float(f[4]), fence.y / float(f[5]))


## The model's glb files: <slug>.glb, or its pieces <slug>_part1.glb, _part2.glb ...
static func files(slug: String, base := "") -> PackedStringArray:
	var dir := base if base != "" else DIR + slug + "/"
	var out := PackedStringArray()
	if ResourceLoader.exists(dir + slug + ".glb") or FileAccess.file_exists(dir + slug + ".glb"):
		out.append(dir + slug + ".glb")
		return out
	var k := 1
	while true:
		var p := dir + "%s_part%d.glb" % [slug, k]
		if not (ResourceLoader.exists(p) or FileAccess.file_exists(p)):
			break
		out.append(p)
		k += 1
	return out


## A glb as a scene: an imported res:// path loads normally; any other path (a .gdignored
## folder, an absolute file) is read straight off disk.
static func load_glb(path: String) -> Node3D:
	if ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(path), state) != OK:
		push_error("GroundModels: cannot read %s" % path)
		return null
	return doc.generate_scene(state) as Node3D


## The ground `slug` built and laid on the match ground (fit_transform): its model and its seats.
## `base` reads the model from another folder (the fly-through's review folders); "" is
## assets/grounds/<slug>/. No crowd: the seats are empty (director, 2026-11-19).
static func instantiate(slug: String, base := "") -> Node3D:
	var dir := base if base != "" else DIR + slug + "/"
	var root := Node3D.new()
	root.name = "Ground"
	root.transform = fit_transform(slug)
	for path in files(slug, dir):
		var model := load_glb(path)
		if model != null:
			if slug in VERTEX_COLOURED:
				_paint_vertex_colours(model)
			if MATERIAL_FIX.has(slug):
				_fix_materials(model, MATERIAL_FIX[slug])
			if FRONT_ONLY.has(slug):
				_front_only(model, FRONT_ONLY[slug])
			if NO_SHADOW.has(slug):
				_front_only(model, NO_SHADOW[slug], 4)
			if SCREEN_BEZEL.has(slug):
				model.set_meta("screen_bezel", SCREEN_BEZEL[slug])
			_plain_alpha(model)
			if OPEN_GROUND.has(slug):
				_open_ground(model, OPEN_GROUND[slug])
			for part: Dictionary in PARTS.get(slug, []):
				_add_part(model, dir, part)
			# A mesh named nocast_* (Marvel's truss webs, 0.32 m members) casts no shadow: under a texel of the
			# sun's shadow map, its shadows broke into blue-white speckle across the roof (PC check 2026-11-23)
			for mi in model.find_children("nocast*", "GeometryInstance3D", true, false):
				(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if FULL_DETAIL.has(slug):
				for mi in model.find_children(FULL_DETAIL[slug], "GeometryInstance3D", true, false):
					(mi as GeometryInstance3D).lod_bias = 128.0
			root.add_child(model)
	slice_big_meshes(root, SLICE_AT.get(slug, [SLICE_OVER, SLICES]))
	var fit: Array = FIT.get(slug, [0.0, 0.0])
	_add_seats(root, dir, Vector2(float(fit[0]), float(fit[1])))
	_split_shell(root, slug)
	var inside := root.get_child_count()
	if ROOFS.has(slug):
		for pre: String in ROOFS[slug].get("under", []):
			for n in root.find_children(pre + "*", "VisualInstance3D", true, false):
				(n as VisualInstance3D).layers = ROOF_LAYER
		set_roof(root, slug, true)
	# A "fallback" ring stands in only until the ground's background scene (#2023) is in the game.
	if SURROUNDS.has(slug) and not (SURROUNDS[slug].get("fallback", false)
			and not files(slug + "_backdrop", dir).is_empty()):
		_add_surrounds(root, SURROUNDS[slug], dir, FIT.get(slug, []),
				GroundTerrain.load_for(dir, FIT.get(slug, [])))
	if not slug in SEE_THROUGH_HELD:
		_after_film(root)
	var bd := backdrop(slug, dir)
	if bd != null:
		root.add_child(bd)
		for n: String in BACKDROP_HIDES.get(slug, []):   # the model's own ground, where the scene's takes over
			for mi in root.find_children(n + "*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).visible = false
	if ROOFS.has(slug):
		var kids := root.get_children()
		for i in range(inside, kids.size()):
			_mark_outside(kids[i])
	return root


## `n` and everything under it stand outside the bowl (OUTSIDE_LAYER).
static func _mark_outside(n: Node) -> void:
	n.set_meta("outside", true)
	if n is VisualInstance3D:
		n.layers = (n.layers & ~1) | OUTSIDE_LAYER
	for c in n.get_children():
		_mark_outside(c)


## A ring of parkland round the model (SURROUNDS): grass with a broad mottle, unlit by
## nothing it would not be lit by (it takes the sun, the sky and the stands' shade). With the
## ground's real land (`land`, tools/grounds/terrain) the ring follows it, a dense ring every
## LAND_STEP m, and its trees and buildings stand on it; it never rises above the model's street
## at `inner`, banking up to the real land over LAND_BANK m. A ground with its own land model
## (SURROUNDS `land`) draws that instead.
static func _add_surrounds(root: Node3D, s: Dictionary, dir := "", fit: Array = [],
		land: GroundTerrain = null) -> void:
	if s.has("land"):
		_add_land(root, s, dir)
		return
	var inner: float = s["inner"]
	# "fence_margin": the ring starts that far past the field's fence instead of on a circle, so it never
	# lies under the turf (from high up the two fought in bars) yet still reaches under the model's apron
	# where the street comes close (GMHBA's Moorabool Street side).
	var margin: float = s.get("fence_margin", -1.0)
	var outer: float = s.get("outer", 2500.0)
	# Where the ground's background scene takes over (`outer` given): the map's square corners reach past
	# the ring, so its trees and buildings stop on the same circle, never drawn twice with the scene's.
	var reach: float = outer if s.has("outer") else INF
	var y: float = s["y"]
	var by_angle: Array = s.get("inner_by_angle", [])
	var n := 96 if by_angle.is_empty() else by_angle.size()
	if land != null:
		n = 360
	var map: Texture2D = null
	if s.has("map") and ResourceLoader.exists(dir + str(s["map"])):
		map = load(dir + str(s["map"]))
	var span: float = s.get("span", 2048.0)
	# `map_near`: the land next to the stands painted finer (`span_near` m a side), drawn out to just inside its
	# edge; the far map's ring starts where it stops, on the same vertices, so the two meet without a seam.
	var near: Texture2D = null
	if map != null and s.has("map_near") and ResourceLoader.exists(dir + str(s["map_near"])):
		near = load(dir + str(s["map_near"]))
	var span_near: float = s.get("span_near", 512.0)
	var r_near := span_near / 2.0 - 2.0
	# `relief`: the land's own rise and fall (relief_at), on rings close enough to follow it.
	var relief := PackedFloat32Array()
	if s.has("relief") and FileAccess.file_exists(dir + str(s["relief"])):
		relief = FileAccess.get_file_as_bytes(dir + str(s["relief"])).to_float32_array()
	if not relief.is_empty():
		n = RELIEF_SIDES
	# Where the land starts along `d`, the `i`th of the n directions round.
	var start := func(i: int, d: Vector3) -> float:
		var first := inner
		if margin >= 0.0 and fit.size() >= 6:
			first = _past_fence(d, fit, margin)
		# A venue that is not round ends where its own ground ends: inner_by_angle gives that edge (m) every
		# 360/n degrees from +x toward +z; the land starts half a metre inside it, under the model's ground.
		if by_angle.is_empty():
			return first
		# The ring may have more directions than the list (360 on the real land): read the edge between
		# its entries by angle, never by index, or a 96-entry list wrapped 3.75 times round in spikes.
		var t := float(i) * by_angle.size() / n
		var k := int(t)
		return lerpf(float(by_angle[k % by_angle.size()]), float(by_angle[(k + 1) % by_angle.size()]), t - k) - 0.5
	var radii := func(i: int, d: Vector3) -> Array:
		var r0: float = start.call(i, d)
		var rs: Array = RINGS.map(func(f): return f if f > 0.0 else r0) + [outer]
		if not relief.is_empty():
			rs = []
			var r := r0
			while r < RELIEF_REACH:
				rs.append(r)
				r += RELIEF_RING if r < 600.0 else RELIEF_RING * 2.0
			rs.append_array([RELIEF_REACH, outer])
		if land != null:
			# The same rings on every spoke, each `off` past where that spoke starts: _ring_mesh joins
			# ring k of one spoke to ring k of the next, so a spoke with more rings than its neighbour
			# (the venue's edge varies 63-100 m round Norwood) tore the ring into spikes over the turf.
			rs = []
			var off := 0.0
			while inner + off < outer - 100.0:
				rs.append(r0 + off)
				var q := inner + off
				off += LAND_STEP if q < inner + 300.0 else (LAND_STEP * 3.0 if q < inner + 900.0 else LAND_STEP * 10.0)
			rs.append(outer)
			if s.has("outer"):
				rs.append(outer + RING_SKIRT[0])   # tucked under the background scene's edge (_ring_mesh)
		if near != null:
			rs = [r_near] + rs.filter(func(r): return r > r_near + 1.0)
		return rs
	var follow: bool = s.get("follow_land", false)
	var mesh := _ring_mesh(radii, n, y, span if map != null else -60.0, relief, land, inner, follow,
			outer if s.has("outer") else INF)
	if map != null:
		var mm := StandardMaterial3D.new()
		mm.resource_name = "surrounds"
		mm.albedo_texture = map
		# The sun's shadow map reaches 160 m from the camera; past it, on the Mobile renderer, the
		# land read as if in shade (blue-grey). Its trees' shade is painted into the map instead.
		mm.disable_receive_shadows = true
		mm.texture_repeat = false
		mm.roughness = 1.0
		# No specular sheen, as the backdrop's own near ground (_backdrop_materials): the two meet at `outer`, and a
		# sheen on one side only drew the join as a ring from above (#2347).
		mm.metallic_specular = 0.0
		# `tint` brings the painted map to Google Earth's colours under the match light.
		mm.albedo_color = s.get("tint", Color.WHITE)
		var mat: Material = mm
		if s.has("near_map") and ResourceLoader.exists(dir + str(s["near_map"])):
			var sm := ShaderMaterial.new()
			sm.shader = load(SURROUNDS_SHADER)
			sm.resource_name = "surrounds"
			sm.set_shader_parameter("far_map", map)
			sm.set_shader_parameter("near_map", load(dir + str(s["near_map"])))
			sm.set_shader_parameter("span", span)
			sm.set_shader_parameter("near_span", float(s.get("near_span", 768.0)))
			mat = sm
		elif dir.get_base_dir().get_file() in DETAILED_LAND:
			mat = _detailed_land(map, mm.albedo_color, "surrounds", dir.get_base_dir().get_file())
		var g := MeshInstance3D.new()
		g.name = "Surrounds"
		g.mesh = mesh
		g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.set_meta("open_ground", true)
		root.add_child(g)
		if near != null:
			var nm := mm.duplicate() as StandardMaterial3D
			nm.resource_name = "surrounds_near"
			nm.albedo_texture = near
			var gn := MeshInstance3D.new()
			gn.name = "SurroundsNear"
			# On real land (Adelaide) the near ring takes the land's own rings too: with only its two edges it was a straight
			# ramp 150 m long, up to 2.8 m over or under the land its trees and buildings stand on (26 Dec 2026).
			var steps := 1 if land == null else maxi(1, int((r_near - inner) / LAND_STEP))
			gn.mesh = _ring_mesh(func(i, d): return range(steps + 1).map(func(q): return lerpf(start.call(i, d), r_near, float(q) / steps)),
					n, y, span_near, relief, land, inner, follow)
			gn.material_override = nm
			gn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gn.set_meta("open_ground", true)
			root.add_child(gn)
		if s.has("trees") and FileAccess.file_exists(dir + str(s["trees"])):
			# `tree_colours`: each tree's own leaf colour (linear RGB floats, the list's order)
			var tree_rgb := PackedFloat32Array()
			if s.has("tree_colours") and FileAccess.file_exists(dir + str(s["tree_colours"])):
				tree_rgb = FileAccess.get_file_as_bytes(dir + str(s["tree_colours"])).to_float32_array()
			_add_trees(root, FileAccess.get_file_as_bytes(dir + str(s["trees"])).to_float32_array(), y, 5,
					str(s.get("tree_kind", "")), bool(s.get("deep_crowns", false)), bool(s.get("tree_lod", false)),
					relief, land, reach, tree_rgb, not slug_of(dir) in PAINTED_CROWNS)
			if s.has("bark"):   # its photos' own trunk colour (Norwood)
				for trunks: MultiMeshInstance3D in root.find_children("Trunks_*", "MultiMeshInstance3D", false, false):
					(trunks.material_override as StandardMaterial3D).albedo_color = s["bark"]
		# `gum_trees`: a second list drawn as eucalypts (grey-green, pale limbs) among the ground's other trees
		# (Norwood: the crowns the imagery shows grey-green and broad, tools/grounds/norwood/surrounds.py).
		if s.has("gum_trees") and FileAccess.file_exists(dir + str(s["gum_trees"])):
			var gum_rgb := PackedFloat32Array()
			if s.has("gum_colours") and FileAccess.file_exists(dir + str(s["gum_colours"])):
				gum_rgb = FileAccess.get_file_as_bytes(dir + str(s["gum_colours"])).to_float32_array()
			_add_trees(root, FileAccess.get_file_as_bytes(dir + str(s["gum_trees"])).to_float32_array(), y, 5,
					"gum", true, bool(s.get("tree_lod", false)), relief, land, reach, gum_rgb, not slug_of(dir) in PAINTED_CROWNS,
					s.get("gum_bark", []))
		if s.has("buildings") and FileAccess.file_exists(dir + str(s["buildings"])):
			# `building_colours`: each building's wall and roof colour (6 bytes, the map's order), from
			# OpenStreetMap's building:colour and roof:colour where mapped (Adelaide).
			var bcol := PackedByteArray()
			if s.has("building_colours") and FileAccess.file_exists(dir + str(s["building_colours"])):
				bcol = FileAccess.get_file_as_bytes(dir + str(s["building_colours"]))
			var rgb := PackedFloat32Array()
			if s.has("roof_colours") and FileAccess.file_exists(dir + str(s["roof_colours"])):
				rgb = FileAccess.get_file_as_bytes(dir + str(s["roof_colours"])).to_float32_array()
			var detail := {}
			if s.has("house_detail") and FileAccess.file_exists(dir + str(s["house_detail"])):
				var d := FileAccess.get_file_as_bytes(dir + str(s["house_detail"])).to_float32_array()
				for k in range(0, d.size() - 4, 5):
					detail[int(d[k])] = [Color(d[k + 1], d[k + 2], d[k + 3]), int(d[k + 4])]
			_add_buildings(root, FileAccess.get_file_as_bytes(dir + str(s["buildings"])).to_float32_array(), y,
					s.get("walls", []), s.get("roofs", []), rgb, s.get("building_tint", s.get("tint", Color.WHITE)),
					bcol, float(s.get("facades", 0.0)),
					str(s.get("building_style", "")), land, reach, detail)
		for m in s.get("models", []):
			var extra := load_glb(dir + str(m))
			if extra != null:
				extra.name = str(m).get_basename()
				for gi in extra.find_children("*", "GeometryInstance3D", true, false):
					(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_matte_foliage(extra)
				_painted(extra)
				_sign_depth(extra)
				# `open_parts`: a model's ground (the MCG's plazas, banks and steps in gates.glb) lies in the open and
				# takes the sky's own light, as the ring does; on the stand shader the paving read 40 levels dark.
				_open_ground(extra, s.get("open_parts", []))
				# the city's office blocks light some windows at night (Oval3DTurf lit_windows); a gate, bridge or
				# wheel has no offices behind its glass
				if extra.name in WINDOWED:
					for gi in extra.find_children("*", "GeometryInstance3D", true, false):
						gi.set_meta("windows", true)
				root.add_child(extra)
		return
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.seed = 7
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	var grad := Gradient.new()
	var c: Color = s["colour"]
	grad.set_color(0, c.darkened(0.18))
	grad.set_color(1, c.lightened(0.1))
	tex.color_ramp = grad
	var mat := StandardMaterial3D.new()
	mat.resource_name = "surrounds"
	mat.albedo_texture = tex
	mat.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "Surrounds"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## Past `outer` the ring goes on this far (m) and this much lower (m), under the background scene's edge: the scene's
## ground was cut on the same circle in straight steps, and from the aerial orbit the sky showed through the slivers
## between (Marvel's harbour, 2026-11-27).
const RING_SKIRT := [4.0, 0.6]


## A flat ring at height `y`, `n` steps round: `radii.call(i, d)` gives its radii (m from the model's middle)
## along `d`, the `i`th direction, the same number each way. UVs: a painted
## map `span` m a side centred on the middle (clamped at its edge), or for a negative span a texture
## tiling every -span m. With `relief` the ring follows the land's rise and fall (relief_at); with
## `land` it follows the real land, banked up to it from `y` at `inner` (or on it throughout, `follow`).
## Past `skirt_from` it drops RING_SKIRT[1] m. With `land` its normals are worked out from the faces.
static func _ring_mesh(radii: Callable, n: int, y: float, span: float,
		relief := PackedFloat32Array(), land: GroundTerrain = null, inner := 0.0, follow := false,
		skirt_from := INF) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	var per := 0
	for i in n + 1:
		var a := TAU * i / n
		var d := Vector3(cos(a), 0.0, sin(a))
		var rs: Array = radii.call(i, d)
		per = rs.size()
		for r: float in rs:
			var p := d * r + Vector3(0.0, y, 0.0)
			var up := Vector3.UP
			if not relief.is_empty():
				p.y += relief_at(relief, p.x, p.z)
				var gx := relief_at(relief, p.x + 2.0, p.z) - relief_at(relief, p.x - 2.0, p.z)
				var gz := relief_at(relief, p.x, p.z + 2.0) - relief_at(relief, p.x, p.z - 2.0)
				up = Vector3(-gx, 4.0, -gz).normalized()
			if land != null:
				var real := land.height(p.x, p.z) - 0.03
				var w := smoothstep(inner, inner + LAND_BANK, r)
				p.y = real if follow else lerpf(minf(real, y), real, w)
				if r > skirt_from:
					p.y -= RING_SKIRT[1]
			v.append(p)
			uv.append(Vector2(p.x, p.z) / span + Vector2(0.5, 0.5) if span > 0.0 else Vector2(p.x, p.z) / -span)
			nrm.append(up)
	for i in n:
		for k in per - 1:
			var a0 := i * per + k
			var b0 := (i + 1) * per + k
			idx.append_array([a0, a0 + 1, b0, a0 + 1, b0 + 1, b0])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	if land != null:
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.generate_normals()
		mesh = st.commit()
	else:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## How far from the model's middle, along `d`, the field's fence (FIT: centre x, z, floor, long axis deg,
## half length, half width) lies, plus `margin`.
static func _past_fence(d: Vector3, fit: Array, margin: float) -> float:
	var a := deg_to_rad(float(fit[3]))
	var hl: float = float(fit[4]) + margin
	var hw: float = float(fit[5]) + margin
	var r := 0.0
	while r < 400.0:
		var x := d.x * r - float(fit[0])
		var z := d.z * r - float(fit[1])
		var rx := x * cos(a) + z * sin(a)
		var rz := -x * sin(a) + z * cos(a)
		if (rx / hl) * (rx / hl) + (rz / hw) * (rz / hw) > 1.0:
			return r
		r += 0.25
	return r
## A ground's own land model (SURROUNDS `land`): drawn like the painted map, taking no sun shadow
## (past the shadow map's reach the Mobile renderer would draw it in shade) and casting none.
static func _add_land(root: Node3D, s: Dictionary, dir: String) -> void:
	for key in ["land", "far_land"]:
		if s.has(key):
			_add_land_model(root, dir + str(s[key]), "Land" if key == "land" else "FarLand")
	if not s.has("trees") or not FileAccess.file_exists(dir + str(s["trees"])):
		return
	var buf := FileAccess.get_file_as_bytes(dir + str(s["trees"])).to_float32_array()
	# `tree_colours`: the leafy crowns every other ground has, each tree its own colour (Barossa Park)
	if s.has("tree_colours") and FileAccess.file_exists(dir + str(s["tree_colours"])):
		_add_trees(root, buf, float(s["y"]), 6 if s.get("trees_y", false) else 5, str(s.get("tree_kind", "")),
				bool(s.get("deep_crowns", false)), bool(s.get("tree_lod", false)), PackedFloat32Array(), null, INF,
				FileAccess.get_file_as_bytes(dir + str(s["tree_colours"])).to_float32_array(), not slug_of(dir) in PAINTED_CROWNS)
		return
	var gums := load_glb(dir + str(s["gums"])) if s.has("gums") else null
	if gums == null:
		_add_trees(root, buf, float(s["y"]), 6 if s.get("trees_y", false) else 5)
		return
	_paint_vertex_colours(gums)
	# like the land, the trees take no shadow: past the sun's shadow range they would read as in shade
	for mi: MeshInstance3D in gums.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m != null:
				m.disable_receive_shadows = true
	_add_gums(root, buf, gums)
	gums.free()


## One model of the land (its colours in its vertices), casting and taking no shadow.
static func _add_land_model(root: Node3D, path: String, node_name: String) -> void:
	var land := load_glb(path)
	if land != null:
		land.name = node_name
		_paint_vertex_colours(land)
		for mi: MeshInstance3D in land.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("open_ground", true)
			if mi.mesh == null:
				continue
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i) as StandardMaterial3D
				if m != null:
					var own := m.duplicate() as StandardMaterial3D
					own.disable_receive_shadows = true
					mi.set_surface_override_material(i, own)
		root.add_child(land)


## How far the match camera sees at the ground `slug`: 900 m, or further where the ground's land
## carries its far country (SURROUNDS `far`, as at Barossa Park, whose ranges stand 3 to 10 km off).
static func view_far(slug: String) -> float:
	return float(SURROUNDS.get(slug, {}).get("far", 900.0))


## Trees nearer the camera than this draw as a whole gum (trunk, limbs and leaf clumps), further ones as the
## gum's coarse crown.
const GUM_NEAR := 450.0


## The land's trees from the ground's own gum models (`gums`: nodes gum<k>_leaf, gum<k>_wood and gum<k>_far, each
## at 1 m tall and 1 m crown radius), one batch a variant a block, each tree its own height, crown, turn and shade.
## Records are x, ground y, z, height, crown radius, shade (model metres).
static func _add_gums(root: Node3D, buf: PackedFloat32Array, gums: Node3D) -> void:
	var meshes := {}
	for mi: MeshInstance3D in gums.find_children("gum*", "MeshInstance3D", true, false):
		meshes[str(mi.name)] = mi.mesh
	var kinds := 0
	while meshes.has("gum%d_leaf" % kinds):
		kinds += 1
	if kinds == 0:
		return
	var blocks := {}
	for i in range(0, buf.size() - 5, 6):
		var key := Vector3i(floori(buf[i] / TREE_BLOCK), floori(buf[i + 2] / TREE_BLOCK),
				int(fposmod(buf[i + 5] * 7919.0, 1.0) * kinds) % kinds)
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(i)
	for key: Vector3i in blocks:
		var ids: Array = blocks[key]
		var parts := [["gum%d_leaf" % key.z, true, 0.0, GUM_NEAR], ["gum%d_wood" % key.z, false, 0.0, GUM_NEAR],
				["gum%d_far" % key.z, true, GUM_NEAR, 0.0]]
		for part: Array in parts:
			if not meshes.has(part[0]):
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = meshes[part[0]]
			mm.instance_count = ids.size()
			for j in ids.size():
				var i: int = ids[j]
				var h: float = buf[i + 3]
				var r: float = buf[i + 4]
				var shade: float = buf[i + 5]
				var turn := Basis(Vector3.UP, fposmod(shade * 113.7, 1.0) * TAU)
				mm.set_instance_transform(j, Transform3D(turn.scaled(Vector3(r, h, r)), Vector3(buf[i], buf[i + 1], buf[i + 2])))
				# grey-green blue gum to the darker river red gum, tree to tree
				var c := Color(0.92, 0.96, 0.93).lerp(Color(1.06, 1.04, 0.9), shade) * (0.85 + 0.3 * fposmod(shade * 7.3, 1.0))
				mm.set_instance_color(j, c if part[1] else Color.WHITE)
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%d_%d" % [part[0], key.x, key.y]
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_begin = part[2]
			mi.visibility_range_end = part[3]
			mi.visibility_range_begin_margin = 20.0 if part[2] > 0.0 else 0.0
			mi.visibility_range_end_margin = 20.0 if part[3] > 0.0 else 0.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			root.add_child(mi)


## The ring's radii, m from the model's middle (0 is `inner`): close rings keep the painted map's
## roads straight where it is seen, the last runs out past the horizon.
const RINGS := [0.0, 250.0, 400.0, 600.0, 850.0, 1100.0]
## On real land: a ring every LAND_STEP m for the first 300 m (the data's own 5 m), 15 m to 900 m
## and 50 m past it; the ring banks from the model's street up to the real land over LAND_BANK m.
const LAND_STEP := 5.0
## How far (m) a ring on real land banks from the model's street up to the land.
const LAND_BANK := 20.0


## Land with `relief`: RELIEF_SIDES spokes and a ring every RELIEF_RING m (twice that past 600 m) out to
## RELIEF_REACH, so the ground follows the land's rise and fall to within its grid (about 15 m at 600 m).
const RELIEF_SIDES := 256
## The gap (m) between rings on land with relief (twice this past 600 m).
const RELIEF_RING := 10.0
## How far out (m) the rings follow the relief.
const RELIEF_REACH := 1100.0


## The land's height over the model's floor at x, z (model metres) from a relief buffer: its side n and
## span m, then n x n heights row by row from the north-west corner (z rows, x columns), bilinear between
## them, the edge's height past it. Written by each ground's relief.py (tools/grounds/scg/relief.py).
static func relief_at(rel: PackedFloat32Array, x: float, z: float) -> float:
	var n := int(rel[0])
	var span := rel[1]
	var fx := clampf((x / span + 0.5) * (n - 1), 0.0, n - 1.001)
	var fz := clampf((z / span + 0.5) * (n - 1), 0.0, n - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var a := rel[2 + iz * n + ix]
	var b := rel[2 + iz * n + ix + 1]
	var c := rel[2 + (iz + 1) * n + ix]
	var d := rel[2 + (iz + 1) * n + ix + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)
## Trees are drawn in square blocks this many metres a side, so the camera draws only those in view.
const TREE_BLOCK := 250.0
## Past this many metres from a tree block's middle a ground with "tree_lod" draws its crowns plain (_canopy_far_mesh).
const TREE_NEAR := 320.0
## Past this many metres a leafy crown is one small ball of 15 triangles or so: it is a few pixels wide there, and a
## town's trees are mostly that far off (Mars Stadium: 7,100 of its 10,200; Barossa Park has 19,200).
const TREE_PLAIN := 800.0
## Grounds whose goal-end camera looks up a bare hill past TREE_PLAIN: its long lens shows those single trees large, so they keep
## the fuller crown and a trunk (Summit Park: 1,200 trees).
const LONG_LENS_TREES := ["summit"]
## Leaves on the trees near the camera, everywhere but the MCG (he passed its park as it is) and the grounds not looked at yet.
const LeafSprays := preload("res://scripts/ui/match/LeafSprays.gd")
const PAINTED_CROWNS := ["mcg"]


## The ground a folder of ground files is (".../norwood/" -> "norwood").
static func slug_of(dir: String) -> String:
	return dir.trim_suffix("/").get_file()


## Every tree of the map (x, z, height, canopy radius, shade; model metres) as a trunk and a rounded
## canopy, one batch a block of the park. Unlit by their own shadows (the map paints their shade).
## deep: a broad tree's crown hangs down to a few metres off the ground (eucalypts seen from the side in
## Google Earth: one deep mass, not a ball on a bare trunk); it stays as wide as measured.
static func _add_trees(root: Node3D, buf: PackedFloat32Array, y: float, stride := 5, kind := "", deep := false,
		lod := false, relief := PackedFloat32Array(), land: GroundTerrain = null, reach := INF,
		rgb := PackedFloat32Array(), sprays := false, stem := [], long_lens := false) -> void:
	var gum := kind == "gum"
	var own := rgb.size() >= buf.size() / stride * 3 and not rgb.is_empty()   # each tree its own colour (`tree_colours`)
	var canopy := _crown_mesh(1) if own else (_gum_canopy_mesh() if gum else _canopy_mesh())
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.022
	trunk.bottom_radius = 0.035
	trunk.height = 1.0
	trunk.radial_segments = 8
	trunk.rings = 0
	trunk.cap_top = false
	trunk.cap_bottom = false
	var leaf := StandardMaterial3D.new()
	leaf.resource_name = "tree_leaf"
	leaf.vertex_color_use_as_albedo = true
	# A gum's colours are on its vertices (olive leaves, pale limbs); the instance colour shades it.
	leaf.albedo_color = Color(1, 1, 1) if gum else Color(0.27, 0.34, 0.19)
	leaf.vertex_color_is_srgb = gum
	leaf.roughness = 1.0
	_leaf_look(leaf)
	leaf.disable_receive_shadows = true
	var near_leaf: Material = _crown_material(true, sprays) if own else leaf
	var crowns := []   # [transform, colour] of each, for its leaf sprays
	var far_leaf: Material = _crown_material(false) if own else leaf
	var bark := StandardMaterial3D.new()
	bark.resource_name = "tree_bark"
	# River red gum and sugar gum bark in Google Earth's Kardinia Park: pale grey, not brown.
	bark.albedo_color = Color(0.6, 0.57, 0.52) if gum else Color(0.33, 0.29, 0.24)
	bark.roughness = 1.0
	bark.metallic_specular = 0.0
	bark.disable_receive_shadows = true
	if not stem.is_empty():   # SURROUNDS "gum_bark": [the trunks' colour, how thick against the usual]
		bark.albedo_color = stem[0]
		trunk.top_radius *= float(stem[1])
		trunk.bottom_radius *= float(stem[1])
	var blocks := {}
	# Each tree's x, z (and its own ground height when stride is 6) begin its record.
	var zo := 2 if stride == 6 else 1
	var o := 1 if stride == 6 else 0
	for i in range(0, buf.size() - stride + 1, stride):
		if Vector2(buf[i], buf[i + zo]).length() > reach:
			continue
		var key := Vector2i(floori(buf[i] / TREE_BLOCK), floori(buf[i + zo] / TREE_BLOCK))
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(i)
	# One far crown mesh shared by every block.
	var far_mesh: ArrayMesh = (_crown_mesh(0) if own else _canopy_far_mesh()) if lod else null
	var plain_mesh: ArrayMesh = _crown_mesh(-1) if lod and own and not long_lens else null
	for key: Vector2i in blocks:
		var ids: Array = blocks[key]
		var leaves := MultiMesh.new()
		leaves.transform_format = MultiMesh.TRANSFORM_3D
		leaves.use_colors = true
		leaves.mesh = canopy
		leaves.instance_count = ids.size()
		var stems := MultiMesh.new()
		stems.transform_format = MultiMesh.TRANSFORM_3D
		stems.mesh = trunk
		stems.instance_count = ids.size()
		# A ground whose trees fill Google Earth's canopy crown by crown (Bellerive: 13,000) draws a block
		# whose middle is past TREE_NEAR m in one ball a crown and no trunks, about a sixth of the triangles.
		# Each far crown is set with its near one: a MultiMesh's buffer reads back empty without a GPU
		# (headless tests), so it is never copied.
		var far: MultiMesh = null
		if lod:
			far = MultiMesh.new()
			far.transform_format = MultiMesh.TRANSFORM_3D
			far.use_colors = true
			far.mesh = far_mesh
			far.instance_count = ids.size()
		var plain: MultiMesh = null
		if plain_mesh != null:
			plain = MultiMesh.new()
			plain.transform_format = MultiMesh.TRANSFORM_3D
			plain.use_colors = true
			plain.mesh = plain_mesh
			plain.instance_count = ids.size()
		for j in ids.size():
			var i: int = ids[j]
			var h: float = buf[i + 2 + o]
			var r: float = buf[i + 3 + o]
			var ground_y := y if land == null else land.height(buf[i], buf[i + zo]) - 0.1
			var at := Vector3(buf[i], buf[i + 1] if stride == 6 else ground_y, buf[i + zo])
			if not relief.is_empty():
				at.y += relief_at(relief, at.x, at.z)
			var turn := Basis(Vector3.UP, buf[i + 4 + o] * TAU)
			var crown := h - r * (0.75 if gum else 1.1)
			var squash := 0.7 if gum else 0.85
			var shade: float = buf[i + 4 + o]
			var leaf_xf := Transform3D()
			var leaf_rgb := Color.WHITE
			if shade >= 2.0:
				# A pine or cypress (shade 2 and up, from a ground's measured canopy heights): one tall dark
				# column from low on the trunk to the top, not a ball on a stick.
				shade -= 2.0
				var half := h * 0.42
				crown = h - half * 0.95
				leaf_xf = Transform3D(turn.scaled(Vector3(r, half, r)), at + Vector3(0, crown, 0))
				leaf_rgb = Color(0.62, 0.72, 0.62) * (0.85 + 0.3 * fposmod(shade * 7.3, 1.0))
			else:
				var half := r * squash
				# A tree listed more than four times as tall as its crown is wide (Harbour Esplanade's
				# slim street trees, Google Earth ge_ferry_b) gets a narrow upright crown.
				if h > r * 4.0:
					half = h * 0.34
					crown = h - half
				if deep:
					half = maxf(half, 0.5 * (h - clampf(0.25 * h, 2.0, 4.0)))
					crown = h - half
				leaf_xf = Transform3D(turn.scaled(Vector3(r, half, r)), at + Vector3(0, crown, 0))
				# Eucalypt grey-green to elm green, a little lighter or darker tree to tree.
				leaf_rgb = Color(0.92, 0.95, 0.9).lerp(Color(1.1, 1.08, 0.95), shade) * (0.85 + 0.3 * fposmod(shade * 7.3, 1.0))
			if own:
				var k := i / stride * 3
				leaf_rgb = Color(rgb[k], rgb[k + 1], rgb[k + 2])
			leaves.set_instance_transform(j, leaf_xf)
			leaves.set_instance_color(j, leaf_rgb)
			if own and sprays:
				crowns.append([leaf_xf, leaf_rgb])
			if far != null:
				far.set_instance_transform(j, leaf_xf)
				far.set_instance_color(j, leaf_rgb)
			if plain != null:
				plain.set_instance_transform(j, leaf_xf)
				plain.set_instance_color(j, leaf_rgb)
			stems.set_instance_transform(j, Transform3D(Basis().scaled(Vector3(h, crown, h)), at + Vector3(0, crown * 0.5, 0)))
		var sets := [[leaves, near_leaf, "Trees", 0.0, 0.0], [stems, bark, "Trunks", 0.0, 0.0]]
		if lod:
			sets = [[leaves, near_leaf, "Trees", 0.0, TREE_NEAR], [stems, bark, "Trunks", 0.0, TREE_NEAR],
					[far, far_leaf, "TreesFar", TREE_NEAR, TREE_PLAIN if plain != null else 0.0]]
			if long_lens:
				sets.append([stems, bark, "TrunksFar", TREE_PLAIN, 0.0])
			if plain != null:
				sets.append([plain, far_leaf, "TreesPlain", TREE_PLAIN, 0.0])
		for tree_set: Array in sets:
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%d_%d" % [tree_set[2], key.x, key.y]
			mi.multimesh = tree_set[0]
			mi.material_override = tree_set[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_begin = tree_set[3]
			mi.visibility_range_end = tree_set[4]
			root.add_child(mi)
	if not crowns.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 9   # _crown_mesh's own, for the same clumps
		LeafSprays.add(root, crowns, _crown_clumps(10, rng))


## The map's buildings round the ground (point count, height, then the footprint's x, z): plain
## walls in a pale render or brick and a flat roof each, as one mesh. Seen past the stands and
## from a fly-through, they set the MCG in its city rather than on a plain. `style` "towers" draws a
## city of glass and concrete instead (Docklands, _add_towers). With `land` each stands on the real land.
## `facade_r` (SURROUNDS "facades", m from the model's middle): buildings that near are modelled
## closer (_facade): a block of flats or offices gets its floors, every window a real recess with
## its sill, head and reveals (no windows painted on), and a house its hipped roof. They are a mesh
## of their own ("facade_detail"); Low swaps in their plain walls ("facade_plain", Oval3DQuality).
static func _add_buildings(root: Node3D, buf: PackedFloat32Array, y0: float, walls: Array = [],
		roofs: Array = [], roof_rgb := PackedFloat32Array(), tint := Color.WHITE,
		colours := PackedByteArray(), facade_r := 0.0, style := "", land: GroundTerrain = null, reach := INF,
		detail := {}) -> void:
	if style == "towers":
		_add_towers(root, buf, y0, tint, style, land)
		return
	var far := _geo()
	var near := _geo()
	var near_plain := _geo()
	# Houses (a negative height: GMHBA's, Bellerive's) are drawn into these, then join the far mesh.
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var towers := style == "towers"
	const WALLS := [Color(0.86, 0.84, 0.8), Color(0.78, 0.76, 0.72), Color(0.72, 0.6, 0.5), Color(0.9, 0.88, 0.84),
			Color(0.66, 0.66, 0.66)]
	# Google Earth's Docklands: blue-grey and green-grey glass, pale and mid concrete, a little brick.
	# Round 12 self-check (obl_s): with more of the towers glass, the darkest glass read navy where Google Earth's north
	# towers are mid grey; the palette's floor raised.
	const GLASS := [Color8(84, 100, 114), Color8(76, 92, 106), Color8(96, 110, 120), Color8(70, 84, 98),
			Color8(104, 116, 126), Color8(80, 96, 100)]
	# Marvel round 12 (own audit of the round 11 PC renders): the concrete towers read near-white with punched
	# windows from every side (ext_180, obl_s, obl_se, obl_e), where Google Earth's read mid grey-blue: darker
	# concrete, and more of the towers glass.
	const CONCRETE := [Color8(150, 152, 150), Color8(132, 134, 134), Color8(160, 158, 150), Color8(128, 118, 108),
			Color8(142, 148, 152), Color8(116, 120, 122)]
	var i := 0
	var b := 0
	while i + 1 < buf.size():
		# A record is n, height, then n points; or, for a stacked part of a building (Marvel: the City
		# of Melbourne's massing), -n, top, base, building id, then n points. One building's parts
		# share a look.
		var n := int(buf[i])
		var h: float = buf[i + 1]
		var head := 2
		if n < 0:   # a stacked part: only the towers draw its base (_add_towers)
			n = -n
			head = 4
		# A negative height is a house: walls to the eaves at -h, then a hipped roof (GMHBA's Geelong).
		# At -100 and below it is a gable-roofed house with its eaves at -h - 100 (Bellerive's, read off
		# Google Earth: tools/grounds/bellerive/houses_ge.py).
		var gable := h <= -100.0
		if gable:
			h += 100.0
		var hipped := h < 0.0
		h = absf(h)
		var foot := PackedVector2Array()
		for k in n:
			foot.append(Vector2(buf[i + head + k * 2], buf[i + head + 1 + k * 2]))
		i += head + n * 2
		b += 1
		if reach < INF:   # past the ring's end the background scene draws the town (b is kept: colours stay in step)
			var c := Vector2.ZERO
			for q in foot:
				c += q
			if (c / maxf(foot.size(), 1)).length() > reach:
				continue
		# On real land the ground floor sits at the lowest land under it (dug in on the high side).
		var y := y0 if land == null else land.base(foot) - 0.1
		var wall: Color = walls[b % walls.size()] if not walls.is_empty() else WALLS[b % WALLS.size()]
		var roof := wall.darkened(0.18)
		if hipped:
			var hr: Array = roofs if not roofs.is_empty() else HOUSE_ROOFS
			roof = hr[(b * 7) % hr.size()]
		# A ground that lists each roof's own colour from above (SURROUNDS "roof_colours", linear RGB).
		if roof_rgb.size() >= b * 3:
			roof = Color(roof_rgb[b * 3 - 3], roof_rgb[b * 3 - 2], roof_rgb[b * 3 - 1])
		if colours.size() >= b * 6:
			var o := (b - 1) * 6
			wall = Color8(colours[o], colours[o + 1], colours[o + 2])
			roof = Color8(colours[o + 3], colours[o + 4], colours[o + 5])
		# A house traced by eye (SURROUNDS "house_detail"): its own wall colour and HOUSE_* detail flags.
		var flags := HOUSE_WINDOWS if hipped else 0
		if detail.has(b):
			wall = detail[b][0]
			flags = int(detail[b][1])
		if hipped or detail.has(b):
			# Walls face out whichever way round the footprint was drawn.
			var ccw := 0.0
			for k in n:
				ccw += foot[k].cross(foot[(k + 1) % n])
			for k in n:
				var a := foot[k]
				var c := foot[(k + 1) % n]
				var out := Vector3(c.y - a.y, 0.0, a.x - c.x).normalized() * (1.0 if ccw > 0.0 else -1.0)
				var shade := wall * (0.92 + 0.08 * absf(out.x))
				_front(v, nrm, col, Vector3(a.x, y, a.y), Vector3(c.x, y, c.y), Vector3(c.x, y + h, c.y), out, shade)
				_front(v, nrm, col, Vector3(a.x, y, a.y), Vector3(c.x, y + h, c.y), Vector3(a.x, y + h, a.y), out, shade)
				if flags & HOUSE_WINDOWS and foot[k].length() < HOUSE_DETAIL_R:
					_house_windows(a, c, y, out, v, nrm, col)
					if h > 5.0:                        # a two-storey house: the upper floor's windows too
						_house_windows(a, c, y + h - 3.0, out, v, nrm, col)
				if flags & HOUSE_PARAPET and not hipped:   # a flat roof's parapet, 0.5 m above it
					_front(v, nrm, col, Vector3(a.x, y + h, a.y), Vector3(c.x, y + h, c.y), Vector3(c.x, y + h + 0.5, c.y), out, shade)
					_front(v, nrm, col, Vector3(a.x, y + h, a.y), Vector3(c.x, y + h + 0.5, c.y), Vector3(a.x, y + h + 0.5, a.y), out, shade)
			if not hipped:                             # a traced flat-roofed house: its roof and panels
				var tri := Geometry2D.triangulate_polygon(foot)
				for k in range(0, tri.size() - 2, 3):
					_front(v, nrm, col, Vector3(foot[tri[k]].x, y + h, foot[tri[k]].y),
							Vector3(foot[tri[k + 1]].x, y + h, foot[tri[k + 1]].y),
							Vector3(foot[tri[k + 2]].x, y + h, foot[tri[k + 2]].y), Vector3.UP, roof)
				if flags & HOUSE_SOLAR:
					_solar_panels(foot, y + h, 0, v, nrm, col)
				continue
			# The roof oversails the walls by HOUSE_EAVE (a boxed eave, its soffit seen from the street).
			var cen := Vector2.ZERO
			for p in foot:
				cen += p
			cen /= foot.size()
			var eave := PackedVector2Array()
			for p in foot:
				var dd := (p - cen).length()
				eave.append(cen + (p - cen) * ((dd + HOUSE_EAVE) / maxf(dd, 0.01)))
			for k in n:
				var a := foot[k]
				var c := foot[(k + 1) % n]
				var ea := eave[k]
				var ec := eave[(k + 1) % n]
				var sof := wall.lightened(0.15) * 0.8
				sof.a = 1.0
				_front(v, nrm, col, Vector3(a.x, y + h, a.y), Vector3(ec.x, y + h, ec.y), Vector3(c.x, y + h, c.y), Vector3.DOWN, sof)
				_front(v, nrm, col, Vector3(a.x, y + h, a.y), Vector3(ea.x, y + h, ea.y), Vector3(ec.x, y + h, ec.y), Vector3.DOWN, sof)
			if gable:
				_gable_roof(eave, y + h, roof, wall, v, nrm, col)
			else:
				_hip_roof(eave, y + h, roof, v, nrm, col)
			if flags & HOUSE_SOLAR:
				_solar_panels(eave, y + h, 2 if gable else 1, v, nrm, col)
			if b % 3 == 0 and not detail.has(b):   # a brick chimney on one house in three (a traced one has none in GE)
				var ch := cen + (foot[0] - cen) * 0.45
				# drawn as linear light: on a ground whose houses carry their own colours it is a real dark brick
				var brick := Color(0.55, 0.32, 0.26) if colours.is_empty() else Color(0.26, 0.085, 0.055)
				_box(Vector3(ch.x, y + h, ch.y), Vector2(0.55, 0.75), 3.6, brick, v, nrm, col)
			continue
		var mid := Vector2.ZERO
		for p in foot:
			mid += p / float(n)
		if facade_r > 0.0 and mid.length() < facade_r:
			_plain_building(near_plain, foot, y, h, wall, roof)
			_facade(near, foot, y, h, wall, roof)
		else:
			_plain_building(far, foot, y, h, wall, roof)
	far["v"].append_array(v)
	far["n"].append_array(nrm)
	far["c"].append_array(col)
	_add_geo(root, far, "Buildings", tint, "")
	_add_geo(root, near, "BuildingsNear", tint, "facade_detail")
	_add_geo(root, near_plain, "BuildingsNearPlain", tint, "facade_plain").visible = false


## An empty set of triangles to build in: vertices, normals and colours.
static func _geo() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray()}


## One triangle, wound to face along `nrm` as _front does.
static func _tri(g: Dictionary, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3, col: Color) -> void:
	if (c - a).cross(b - a).dot(nrm) < 0.0:
		var t := b
		b = c
		c = t
	for p: Vector3 in [a, b, c]:
		g["v"].append(p)
		g["n"].append(nrm)
		g["c"].append(col)


## Adds the four-sided face a, b, c, d to g as two triangles facing nrm, in colour col.
static func _quad(g: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3, col: Color) -> void:
	_tri(g, a, b, c, nrm, col)
	_tri(g, a, c, d, nrm, col)


## Which way is out from each wall, whichever way round the footprint was drawn.
static func _outward(foot: PackedVector2Array) -> float:
	var ccw := 0.0
	for k in foot.size():
		ccw += foot[k].cross(foot[(k + 1) % foot.size()])
	return 1.0 if ccw > 0.0 else -1.0


## Adds a plain block to g: walls round foot from y up h metres (shaded a little by which way they face) and a flat
## roof on top.
static func _plain_building(g: Dictionary, foot: PackedVector2Array, y: float, h: float, wall: Color,
		roof: Color) -> void:
	var n := foot.size()
	var sgn := _outward(foot)
	for k in n:
		var a := foot[k]
		var c := foot[(k + 1) % n]
		var out := Vector3(c.y - a.y, 0.0, a.x - c.x).normalized() * sgn
		_quad(g, Vector3(a.x, y, a.y), Vector3(c.x, y, c.y), Vector3(c.x, y + h, c.y), Vector3(a.x, y + h, a.y),
				out, wall * (0.92 + 0.08 * absf(out.x)))
	var tri := Geometry2D.triangulate_polygon(foot)
	for k in range(0, tri.size(), 3):
		_tri(g, Vector3(foot[tri[k]].x, y + h, foot[tri[k]].y), Vector3(foot[tri[k + 1]].x, y + h, foot[tri[k + 1]].y),
				Vector3(foot[tri[k + 2]].x, y + h, foot[tri[k + 2]].y), Vector3.UP, roof)


## A storey's height (m).
const FLOOR_H := 3.3      # a storey
## The wall (m) under each window band.
const SILL := 1.0         # wall below each window band
## How deep (m) the glass sits behind the wall.
const RECESS := 0.35      # how deep the glass sits behind the wall
## The wall (m) kept at each end of a window band.
const PIER := 0.9         # wall kept at each end of a wall's window band
## The windows' glass colour.
const GLASS := Color(0.2, 0.24, 0.29)
## The window frames' colour.
const MULLION := Color(0.3, 0.31, 0.33)


## One building near the ground, modelled: a house (low, small, near enough a rectangle) gets a
## hipped roof over its walls; anything of three storeys or more gets its floors and recessed
## window bands; a lower shop or works building its glazed street floor; a shed under 3.5 m stays plain.
static func _facade(g: Dictionary, foot: PackedVector2Array, y: float, h: float, wall: Color, roof: Color) -> void:
	var n := foot.size()
	var area := _area(foot)
	if h <= 9.0 and area < 400.0:
		var rect := _min_rect(foot)
		if not rect.is_empty() and area / float(rect["area"]) > 0.8:
			var short: float = minf(rect["w"], rect["l"])
			var ridge := clampf(short * 0.28, 1.2, 3.2)
			var eave := maxf(h - ridge, 2.8)
			_plain_walls(g, foot, y, eave, wall)
			_rect_hip_roof(g, rect, y + eave, y + eave + ridge, roof)
			return
	if h < 3.5:
		_plain_building(g, foot, y, h, wall, roof)
		return
	# A low shop or works building (under three storeys, not a house): its street floor glazed, recessed like the
	# flats' bands, the wall above plain to the roof.
	var shop := h < 9.0
	var floors := 1 if shop else maxi(int(round(h / FLOOR_H)), 1)
	var fh := h / float(floors)
	var sgn := _outward(foot)
	var shade_in := wall.darkened(0.3)
	for k in n:
		var a := foot[k]
		var c := foot[(k + 1) % n]
		var el := a.distance_to(c)
		var out := Vector3(c.y - a.y, 0.0, a.x - c.x).normalized() * sgn
		var col := wall * (0.92 + 0.08 * absf(out.x))
		var A := Vector3(a.x, 0.0, a.y)
		var C := Vector3(c.x, 0.0, c.y)
		if el < 2.0 * PIER + 1.5:
			_quad(g, A + Vector3.UP * y, C + Vector3.UP * y, C + Vector3.UP * (y + h), A + Vector3.UP * (y + h), out, col)
			continue
		var L := A.lerp(C, PIER / el)
		var R := C.lerp(A, PIER / el)
		var dn := -out * RECESS
		for f in floors:
			var z0 := y + f * fh
			var zs := z0 + (0.5 if shop else SILL)
			var zh := (y + minf(2.9, h - 0.8)) if shop else z0 + fh - (0.35 if f == floors - 1 else 0.0)
			var z1 := z0 + fh
			var up := Vector3.UP
			# the wall: below the band, the two piers, and above the band on the top floor
			_quad(g, A + up * z0, C + up * z0, C + up * zs, A + up * zs, out, col)
			_quad(g, A + up * zs, L + up * zs, L + up * zh, A + up * zh, out, col)
			_quad(g, R + up * zs, C + up * zs, C + up * zh, R + up * zh, out, col)
			if zh < z1:
				_quad(g, A + up * zh, C + up * zh, C + up * z1, A + up * z1, out, col)
			# the glass, set back, and the recess's four sides
			_quad(g, L + dn + up * zs, R + dn + up * zs, R + dn + up * zh, L + dn + up * zh, out, GLASS)
			_quad(g, L + up * zs, R + up * zs, R + dn + up * zs, L + dn + up * zs, Vector3.UP, col)
			_quad(g, L + up * zh, R + up * zh, R + dn + up * zh, L + dn + up * zh, Vector3.DOWN, shade_in)
			var side := (C - A).normalized()
			_quad(g, L + up * zs, L + dn + up * zs, L + dn + up * zh, L + up * zh, side, shade_in)
			_quad(g, R + up * zs, R + dn + up * zs, R + dn + up * zh, R + up * zh, -side, shade_in)
			# mullions standing 0.14 m off the glass: every 1.6 m on a shopfront, every 2.4 m on a window band
			var span := L.distance_to(R)
			var nm := int(span / (1.6 if shop else 2.4))
			for m in range(1, nm + 1):
				var mc := L.lerp(R, float(m) / float(nm + 1))
				var w := side * 0.05
				var mf := dn * 0.6
				_quad(g, mc - w + mf + up * zs, mc + w + mf + up * zs, mc + w + mf + up * zh, mc - w + mf + up * zh, out, MULLION)
				_quad(g, mc - w + dn + up * zs, mc - w + mf + up * zs, mc - w + mf + up * zh, mc - w + dn + up * zh, -side, MULLION)
				_quad(g, mc + w + mf + up * zs, mc + w + dn + up * zs, mc + w + dn + up * zh, mc + w + mf + up * zh, side, MULLION)
	var tri := Geometry2D.triangulate_polygon(foot)
	for k in range(0, tri.size(), 3):
		_tri(g, Vector3(foot[tri[k]].x, y + h, foot[tri[k]].y), Vector3(foot[tri[k + 1]].x, y + h, foot[tri[k + 1]].y),
				Vector3(foot[tri[k + 2]].x, y + h, foot[tri[k + 2]].y), Vector3.UP, roof)


## Adds only the walls of a plain block to g, as _plain_building does.
static func _plain_walls(g: Dictionary, foot: PackedVector2Array, y: float, h: float, wall: Color) -> void:
	var sgn := _outward(foot)
	for k in foot.size():
		var a := foot[k]
		var c := foot[(k + 1) % foot.size()]
		var out := Vector3(c.y - a.y, 0.0, a.x - c.x).normalized() * sgn
		_quad(g, Vector3(a.x, y, a.y), Vector3(c.x, y, c.y), Vector3(c.x, y + h, c.y), Vector3(a.x, y + h, a.y),
				out, wall * (0.92 + 0.08 * absf(out.x)))


## The footprint's area, square metres.
static func _area(foot: PackedVector2Array) -> float:
	var s := 0.0
	for k in foot.size():
		s += foot[k].cross(foot[(k + 1) % foot.size()])
	return absf(s) * 0.5


## The smallest rectangle round the footprint lined up with one of its walls: its middle, long
## axis (unit), half length and half width; empty if the footprint is degenerate.
static func _min_rect(foot: PackedVector2Array) -> Dictionary:
	var best := {}
	for k in foot.size():
		var e := foot[(k + 1) % foot.size()] - foot[k]
		if e.length() < 0.5:
			continue
		var u := e.normalized()
		var v := Vector2(-u.y, u.x)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p in foot:
			var q := Vector2(p.dot(u), p.dot(v))
			lo = lo.min(q)
			hi = hi.max(q)
		var a := (hi.x - lo.x) * (hi.y - lo.y)
		if best.is_empty() or a < float(best["area"]):
			var m := (lo + hi) * 0.5
			best = {"area": a, "mid": u * m.x + v * m.y, "u": u, "v": v, "l": hi.x - lo.x, "w": hi.y - lo.y}
	if not best.is_empty() and float(best["area"]) < 1.0:
		return {}
	return best


## A hipped roof over the rectangle, 0.4 m of eave all round: a ridge along the long side, four
## slopes (two trapezoids, two triangles).
static func _rect_hip_roof(g: Dictionary, rect: Dictionary, z_eave: float, z_ridge: float, col: Color) -> void:
	var u: Vector2 = rect["u"]
	var v: Vector2 = rect["v"]
	var hl: float = rect["l"] * 0.5 + 0.4
	var hw: float = rect["w"] * 0.5 + 0.4
	if hw > hl:
		var t := u
		u = v
		v = -t
		var th := hl
		hl = hw
		hw = th
	var m: Vector2 = rect["mid"]
	var r := maxf(hl - hw, 0.0)
	var c00 := m - u * hl - v * hw
	var c10 := m + u * hl - v * hw
	var c11 := m + u * hl + v * hw
	var c01 := m - u * hl + v * hw
	var p0 := m - u * r
	var p1 := m + u * r
	var E := func(p: Vector2) -> Vector3: return Vector3(p.x, z_eave, p.y)
	var Rg := func(p: Vector2) -> Vector3: return Vector3(p.x, z_ridge, p.y)
	var dz := z_ridge - z_eave
	var nside := func(d: Vector2) -> Vector3: return Vector3(d.x * dz, hw, d.y * dz).normalized()
	_quad(g, E.call(c00), E.call(c10), Rg.call(p1), Rg.call(p0), nside.call(-v), col * 0.92)
	_quad(g, E.call(c11), E.call(c01), Rg.call(p0), Rg.call(p1), nside.call(v), col)
	_tri(g, E.call(c10), E.call(c11), Rg.call(p1), nside.call(u), col * 0.96)
	_tri(g, E.call(c01), E.call(c00), Rg.call(p0), nside.call(-u), col * 0.96)


## Adds g's triangles to root as one mesh named name, in vertex colours tinted by tint, unshadowed and lit as the
## open ground, with meta set when given. An empty g gives an empty node, not added.
static func _add_geo(root: Node3D, g: Dictionary, name: String, tint: Color, meta: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	if (g["v"] as PackedVector3Array).is_empty():
		return mi
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = g["v"]
	arr[Mesh.ARRAY_NORMAL] = g["n"]
	arr[Mesh.ARRAY_COLOR] = g["c"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "city"
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = tint
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	mat.disable_receive_shadows = true
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("open_ground", true)
	if meta != "":
		mi.set_meta(meta, true)
	root.add_child(mi)
	return mi


## One triangle wound so its front face looks along `n` (Godot draws clockwise faces as the front).
## The town's mesh is drawn from both sides, and a back face is lit with its normal turned round:
## roofs wound the other way were lit from under the ground (the grass's green bounce), walls from
## inside (sky blue only).
static func _front(v: PackedVector3Array, nrm: PackedVector3Array, col: PackedColorArray, a: Vector3, b: Vector3,
		c: Vector3, n: Vector3, colour: Color) -> void:
	if (c - a).cross(b - a).dot(n) < 0.0:
		var t := b
		b = c
		c = t
	v.append_array([a, b, c])
	nrm.append_array([n, n, n])
	col.append_array([colour, colour, colour])


## House detail (GMHBA's and Bellerive's suburbs): eaves past the walls everywhere, and within
## HOUSE_DETAIL_R of the ground windows stood on the walls as frames with a dark pane, modelled, so the
## houses read as houses from the stands' upper rows and the blimp. Past that a window is under a pixel.
const HOUSE_EAVE := 0.45
## How far (m) from the ground houses get their windows modelled.
const HOUSE_DETAIL_R := 450.0
## house_detail.bin flags (tools/grounds/bellerive/houses_traced.py).
const HOUSE_WINDOWS := 1
## The flag for a flat roof's parapet.
const HOUSE_PARAPET := 2
## The flag for solar panels on the roof.
const HOUSE_SOLAR := 4


## Windows along one house wall from a to c (outward normal `out`): 1.0 m wide, 1.3 m tall on a 0.9 m
## sill, every 3.4 m or so, each a white frame standing 6 cm off the wall round a dark glass pane.
static func _house_windows(a: Vector2, c: Vector2, y: float, out: Vector3, v: PackedVector3Array,
		nrm: PackedVector3Array, col: PackedColorArray) -> void:
	var L := (c - a).length()
	if L < 2.6:
		return
	var n := maxi(1, int(L / 3.4))
	var dir := (c - a) / L
	var o2 := Vector2(out.x, out.z)
	var frame := Color(0.92, 0.92, 0.9)
	var glass := Color(0.16, 0.19, 0.22)
	for k in n:
		var m := a + dir * (L * (k + 0.5) / n)
		var P := func(u: float, z: float, d: float) -> Vector3:
			var q: Vector2 = m + dir * u + o2 * d
			return Vector3(q.x, y + z, q.y)
		var hw := 0.5
		var z0 := 0.9
		var z1 := 2.2
		var t := 0.09
		_front(v, nrm, col, P.call(-hw, z0, 0.03), P.call(hw, z0, 0.03), P.call(hw, z1, 0.03), out, glass)
		_front(v, nrm, col, P.call(-hw, z0, 0.03), P.call(hw, z1, 0.03), P.call(-hw, z1, 0.03), out, glass)
		# The frame: four bars, each a front face and its outer edge, 6 cm proud.
		for bar: Array in [[-hw - t, hw + t, z0 - t, z0], [-hw - t, hw + t, z1, z1 + t], [-hw - t, -hw, z0, z1], [hw, hw + t, z0, z1]]:
			var u0: float = bar[0]
			var u1: float = bar[1]
			var b0: float = bar[2]
			var b1: float = bar[3]
			_front(v, nrm, col, P.call(u0, b0, 0.06), P.call(u1, b0, 0.06), P.call(u1, b1, 0.06), out, frame)
			_front(v, nrm, col, P.call(u0, b0, 0.06), P.call(u1, b1, 0.06), P.call(u0, b1, 0.06), out, frame)
		var sill_up := Vector3.UP
		_front(v, nrm, col, P.call(-hw - t, z0 - t, 0.0), P.call(hw + t, z0 - t, 0.0), P.call(hw + t, z0 - t, 0.08), sill_up, frame)
		_front(v, nrm, col, P.call(-hw - t, z0 - t, 0.0), P.call(hw + t, z0 - t, 0.08), P.call(-hw - t, z0 - t, 0.08), sill_up, frame)


## A box standing at `base` (centre of its foot), `size` x and z, `h` tall: four walls and a top.
static func _box(base: Vector3, size: Vector2, h: float, colour: Color, v: PackedVector3Array,
		nrm: PackedVector3Array, col: PackedColorArray) -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var c := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	for k in 4:
		var p0: Vector3 = base + c[k]
		var p1: Vector3 = base + c[(k + 1) % 4]
		var mid := (p0 + p1) * 0.5 - base
		var n := Vector3(mid.x, 0, mid.z).normalized()
		var sh := colour * (0.9 + 0.1 * absf(n.x))
		sh.a = 1.0
		_front(v, nrm, col, p0, p1, p1 + Vector3.UP * h, n, sh)
		_front(v, nrm, col, p0, p1 + Vector3.UP * h, p0 + Vector3.UP * h, n, sh)
	var t := Vector3.UP * h
	_front(v, nrm, col, base + c[0] + t, base + c[1] + t, base + c[2] + t, Vector3.UP, colour.darkened(0.3))
	_front(v, nrm, col, base + c[0] + t, base + c[2] + t, base + c[3] + t, Vector3.UP, colour.darkened(0.3))


## Geelong's house roofs from above in Google Earth: terracotta tile, charcoal and grey Colorbond, pale zinc.
const HOUSE_ROOFS := [Color(0.62, 0.36, 0.28), Color(0.34, 0.34, 0.35), Color(0.55, 0.55, 0.54),
		Color(0.7, 0.42, 0.32), Color(0.45, 0.46, 0.47), Color(0.74, 0.74, 0.72), Color(0.52, 0.3, 0.25)]


## A hipped roof over a house's footprint: each eave rises to a ridge along the footprint's long axis,
## 0.45 of the house's narrow half-width high (about a 24 degree pitch). Faces lit by their slope.
## A gable roof over `foot` (the eave line): the ridge runs the house's whole length along its longest
## wall, each long side slopes up to it, and each end is a vertical triangle of wall (the gable) under it.
## An edge that climbs to one point of the ridge is an end; any other edge is a slope.
static func _gable_roof(foot: PackedVector2Array, eave: float, roof: Color, wall: Color, v: PackedVector3Array,
		nrm: PackedVector3Array, col: PackedColorArray) -> void:
	var c := Vector2.ZERO
	for p in foot:
		c += p
	c /= foot.size()
	var ax := Vector2.RIGHT
	var best := 0.0
	for k in foot.size():
		var e := foot[(k + 1) % foot.size()] - foot[k]
		if e.length() > best:
			best = e.length()
			ax = e.normalized()
	var across := Vector2(-ax.y, ax.x)
	var lo_a := INF
	var hi_a := -INF
	var lo_b := INF
	var hi_b := -INF
	for p in foot:
		var q := p - c
		lo_a = minf(lo_a, q.dot(ax))
		hi_a = maxf(hi_a, q.dot(ax))
		lo_b = minf(lo_b, q.dot(across))
		hi_b = maxf(hi_b, q.dot(across))
	var half_w := (hi_b - lo_b) * 0.5
	var mid := c + across * (lo_b + hi_b) * 0.5
	var rise := minf(half_w * 0.45, 3.0)
	var top := eave + rise
	for k in foot.size():
		var a := foot[k]
		var b := foot[(k + 1) % foot.size()]
		var ra := mid + ax * clampf((a - mid).dot(ax), lo_a, hi_a)
		var rb := mid + ax * clampf((b - mid).dot(ax), lo_a, hi_a)
		var pa := Vector3(a.x, eave, a.y)
		var pb := Vector3(b.x, eave, b.y)
		if (ra - rb).length() < 0.3:
			# the gable end: a wall triangle up to the ridge, facing out
			var r := (ra + rb) * 0.5
			var o := Vector3(b.y - a.y, 0.0, a.x - b.x).normalized()
			if o.dot(Vector3(a.x - c.x, 0.0, a.y - c.y)) < 0.0:
				o = -o
			var sh := wall * (0.92 + 0.08 * absf(o.x))
			sh.a = 1.0
			_front(v, nrm, col, pa, pb, Vector3(r.x, top, r.y), o, sh)
			continue
		var qa := Vector3(ra.x, top, ra.y)
		var qb := Vector3(rb.x, top, rb.y)
		for t: Array in [[pa, pb, qb], [pa, qb, qa]]:
			var nn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
			if nn.y < 0.0:
				nn = -nn
			var lit := roof * (0.78 + 0.22 * clampf(nn.dot(Vector3(0.3, 0.9, -0.3).normalized()), 0.0, 1.0) / 0.95)
			lit.a = 1.0
			_front(v, nrm, col, t[0], t[1], t[2], nn, lit)


## A rack of solar panels (1.0 x 1.7 m modules, 5 cm apart) on a roof: on a flat roof (`foot` its outline at
## height `top`) across its middle, a metre in from its edges; on a pitched one (`foot` the eave outline at `top`,
## the eaves, as _hip_roof and _gable_roof pitch it) on the long slope facing most north (model -z), the sun's side
## in Tasmania, between a fifth and four fifths of the way up. `pitch`: 0 flat, 1 hipped, 2 gabled (its slope runs
## the roof's whole length, so the rack does too, on both slopes as Google Earth shows Bellerive's no. 27).
static func _solar_panels(foot: PackedVector2Array, top: float, pitch: int, v: PackedVector3Array,
		nrm: PackedVector3Array, col: PackedColorArray) -> void:
	var c := Vector2.ZERO
	for p in foot:
		c += p
	c /= foot.size()
	var ax := Vector2.RIGHT
	var best := 0.0
	for k in foot.size():
		var e := foot[(k + 1) % foot.size()] - foot[k]
		if e.length() > best:
			best = e.length()
			ax = e.normalized()
	var across := Vector2(-ax.y, ax.x)
	var lo_a := INF
	var hi_a := -INF
	var lo_b := INF
	var hi_b := -INF
	for p in foot:
		lo_a = minf(lo_a, (p - c).dot(ax))
		hi_a = maxf(hi_a, (p - c).dot(ax))
		lo_b = minf(lo_b, (p - c).dot(across))
		hi_b = maxf(hi_b, (p - c).dot(across))
	var half_w := (hi_b - lo_b) * 0.5
	var mid := c + across * (lo_b + hi_b) * 0.5
	var amid := (lo_a + hi_a) * 0.5
	var rise := minf(half_w * 0.45, 3.0)
	var pitched := pitch > 0
	var side := 1.0 if across.dot(Vector2(0.0, -1.0)) >= 0.0 else -1.0
	var a0 := lo_a + 1.0
	var a1 := hi_a - 1.0
	var d0 := -half_w + 1.0
	var d1 := half_w - 1.0
	if pitched:
		var ridge_half := maxf(0.0, (hi_a - lo_a) * 0.5 - half_w)
		a0 = amid - ridge_half - half_w * 0.35 if pitch == 1 else lo_a + 0.6
		a1 = amid + ridge_half + half_w * 0.35 if pitch == 1 else hi_a - 0.6
		d0 = half_w * (0.2 if pitch == 1 else 0.1)
		d1 = half_w * (0.8 if pitch == 1 else 0.9)
	if pitch == 2:
		_solar_panels(foot, top, 3, v, nrm, col)            # the other slope (3: gabled, the far side)
	if pitch == 3:
		side = -side
		pitch = 2
	var P := func(u: float, d: float) -> Vector3:
		var q: Vector2 = mid + ax * u + across * d * (side if pitched else 1.0)
		var z := top + 0.06
		if pitched:
			z = top + rise * (1.0 - d / half_w) + 0.08
		return Vector3(q.x, z, q.y)
	var panel := Color(0.035, 0.05, 0.09)
	var nu := int(floor((a1 - a0 + 0.05) / 1.05))
	var nd := int(floor((d1 - d0 + 0.05) / 1.75))
	if nu < 1 or nd < 1:
		return
	var u_start := (a0 + a1) * 0.5 - nu * 1.05 * 0.5
	var d_start := (d0 + d1) * 0.5 - nd * 1.75 * 0.5
	for i in nu:
		for j in nd:
			var u0 := u_start + i * 1.05
			var dd0 := d_start + j * 1.75
			var p00: Vector3 = P.call(u0, dd0)
			var p10: Vector3 = P.call(u0 + 1.0, dd0)
			var p11: Vector3 = P.call(u0 + 1.0, dd0 + 1.7)
			var p01: Vector3 = P.call(u0, dd0 + 1.7)
			var n := (p10 - p00).cross(p01 - p00).normalized()
			if n.y < 0.0:
				n = -n
			_front(v, nrm, col, p00, p10, p11, n, panel)
			_front(v, nrm, col, p00, p11, p01, n, panel)


## Adds a hipped roof over foot at the eave's height: its ridge along the footprint's longest edge, every edge
## sloping up to it.
static func _hip_roof(foot: PackedVector2Array, eave: float, roof: Color, v: PackedVector3Array,
		nrm: PackedVector3Array, col: PackedColorArray) -> void:
	var c := Vector2.ZERO
	for p in foot:
		c += p
	c /= foot.size()
	# Long axis from the longest edge.
	var ax := Vector2.RIGHT
	var best := 0.0
	for k in foot.size():
		var e := foot[(k + 1) % foot.size()] - foot[k]
		if e.length() > best:
			best = e.length()
			ax = e.normalized()
	var across := Vector2(-ax.y, ax.x)
	var lo_a := INF
	var hi_a := -INF
	var lo_b := INF
	var hi_b := -INF
	for p in foot:
		var q := p - c
		lo_a = minf(lo_a, q.dot(ax))
		hi_a = maxf(hi_a, q.dot(ax))
		lo_b = minf(lo_b, q.dot(across))
		hi_b = maxf(hi_b, q.dot(across))
	var half_w := (hi_b - lo_b) * 0.5
	var mid := c + across * (lo_b + hi_b) * 0.5
	var rise := minf(half_w * 0.45, 3.0)
	var ridge_half := maxf(0.0, (hi_a - lo_a) * 0.5 - half_w)
	var amid := (lo_a + hi_a) * 0.5
	var r0 := mid + ax * (amid - ridge_half)
	var r1 := mid + ax * (amid + ridge_half)
	for k in foot.size():
		var a := foot[k]
		var b := foot[(k + 1) % foot.size()]
		# Each eave edge climbs to the nearer end of the ridge (a hip at the ends, a slope along the sides).
		var ra := r0 if (a - r0).length() <= (a - r1).length() else r1
		var rb := r0 if (b - r0).length() <= (b - r1).length() else r1
		var pa := Vector3(a.x, eave, a.y)
		var pb := Vector3(b.x, eave, b.y)
		var qa := Vector3(ra.x, eave + rise, ra.y)
		var qb := Vector3(rb.x, eave + rise, rb.y)
		var tris := [[pa, pb, qb]]
		if ra != rb:
			tris.append([pa, qb, qa])
		for t: Array in tris:
			var nn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
			if nn.y < 0.0:
				nn = -nn
			var lit := roof * (0.78 + 0.22 * clampf(nn.dot(Vector3(0.3, 0.9, -0.3).normalized()), 0.0, 1.0) / 0.95)
			lit.a = 1.0
			_front(v, nrm, col, t[0], t[1], t[2], nn, lit)


## Stacked parts with an id from here up are open structures (a canopy and its stalks, tools/grounds/marvel/surrounds.py
## OPEN_ID0): Marvel's is MPavilion 2015, whose petals are white translucent fibreglass on white stalks (the architects'
## and Dezeen's photographs, 2015), drawn off-white so it is not read as a lit sheet.
const OPEN_STRUCTURE_ID := 90000
## The open structures' off-white.
const OPEN_STRUCTURE_COLOUR := Color8(226, 228, 224)


## Docklands' towers (SURROUNDS "building_style": "towers"): glass curtain walls with a mullion every
## 1.5 m and a slab at every floor, or concrete with rows of windows, from TOWER_SHADER.
static func _add_towers(root: Node3D, buf: PackedFloat32Array, y0: float, tint := Color.WHITE, style := "",
		land: GroundTerrain = null) -> void:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var towers := style == "towers"
	const WALLS := [Color(0.86, 0.84, 0.8), Color(0.78, 0.76, 0.72), Color(0.72, 0.6, 0.5), Color(0.9, 0.88, 0.84),
			Color(0.66, 0.66, 0.66)]
	# Google Earth's Docklands: blue-grey and green-grey glass, pale and mid concrete, a little brick.
	# Round 12 self-check (obl_s): with more of the towers glass, the darkest glass read navy where Google Earth's north
	# towers are mid grey; the palette's floor raised.
	const TOWER_GLASS := [Color8(84, 100, 114), Color8(76, 92, 106), Color8(96, 110, 120), Color8(70, 84, 98),
			Color8(104, 116, 126), Color8(80, 96, 100)]
	# Marvel round 12 (own audit of the round 11 PC renders): the concrete towers read near-white with punched
	# windows from every side (ext_180, obl_s, obl_se, obl_e), where Google Earth's read mid grey-blue: darker
	# concrete, and more of the towers glass.
	# Round 13 (PC check of round 12: the massing read tan and beige, Google Earth grey-blue glass): no warm concrete.
	const TOWER_CONCRETE := [Color8(146, 150, 152), Color8(130, 134, 138), Color8(150, 154, 156), Color8(122, 128, 134),
			Color8(140, 146, 152), Color8(116, 120, 126)]
	var i := 0
	var b := 0
	while i + 1 < buf.size():
		# A record is n, height, then n points; or, for a stacked part of a building (Marvel: the City
		# of Melbourne's massing), -n, top, base, building id, then n points. One building's parts
		# share a look.
		var n := int(buf[i])
		var h: float = buf[i + 1]
		var z0 := 0.0
		var head := 2
		var id := -1
		if n < 0:
			n = -n
			z0 = buf[i + 2]
			id = int(buf[i + 3])
			head = 4
		var foot := PackedVector2Array()
		for k in n:
			foot.append(Vector2(buf[i + head + k * 2], buf[i + head + 1 + k * 2]))
		i += head + n * 2
		b += 1
		# On real land the ground floor sits at the lowest land under it (dug in on the high side).
		var y := y0 if land == null else land.base(foot) - 0.1
		var wall: Color = WALLS[b % WALLS.size()]
		var roof := wall.darkened(0.18)
		if towers and id >= OPEN_STRUCTURE_ID:
			# An open structure's roof and posts (tools/grounds/osm_structures.py): plain, no windows or curtain wall.
			wall = OPEN_STRUCTURE_COLOUR
			wall.a = 0.0
			roof = OPEN_STRUCTURE_COLOUR
		elif towers:
			# The same building gets the same look every match: its pick hangs on its own corner.
			var pick := absi(int(foot[0].x * 7.0) * 31 + int(foot[0].y * 3.0) * 17 + b) if id < 0 else id * 7919 % 100003
			var glassy := (pick % 100) < ((85 if h > 30.0 else 40) if id < 0 else 80)
			wall = TOWER_GLASS[pick % TOWER_GLASS.size()] if glassy else TOWER_CONCRETE[pick % TOWER_CONCRETE.size()]
			wall.a = 1.0 if glassy else 0.5
			roof = Color8(128, 128, 124) if glassy else wall.darkened(0.25)  # Google Earth's grey roofs (top view)
		# Walls face out whichever way round the footprint was drawn.
		var ccw := 0.0
		for k in n:
			ccw += foot[k].cross(foot[(k + 1) % n])
		var run := 0.0
		for k in n:
			var a := foot[k]
			var c := foot[(k + 1) % n]
			var out := Vector3(c.y - a.y, 0.0, a.x - c.x).normalized() * (1.0 if ccw > 0.0 else -1.0)
			var shade := wall * (0.92 + 0.08 * absf(out.x))
			shade.a = wall.a
			var side := a.distance_to(c)
			for q: Array in [[Vector3(a.x, y + z0, a.y), Vector2(run, z0)], [Vector3(c.x, y + z0, c.y), Vector2(run + side, z0)],
					[Vector3(c.x, y + h, c.y), Vector2(run + side, h)], [Vector3(a.x, y + z0, a.y), Vector2(run, z0)],
					[Vector3(c.x, y + h, c.y), Vector2(run + side, h)], [Vector3(a.x, y + h, a.y), Vector2(run, h)]]:
				v.append(q[0])
				nrm.append(out)
				col.append(shade)
				uv.append(q[1])
			run += side
		var tri := Geometry2D.triangulate_polygon(foot)
		for k in tri:
			v.append(Vector3(foot[k].x, y + h, foot[k].y))
			nrm.append(Vector3.UP)
			col.append(Color(roof, 0.0))
			uv.append(Vector2(0.0, -1.0))
	if v.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	if towers:
		arr[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat: Material
	if towers:
		var sm := ShaderMaterial.new()
		sm.shader = _tower_shader()
		sm.set_shader_parameter("tint", tint)
		mat = sm
	else:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.albedo_color = tint
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.95
		m.disable_receive_shadows = true
		mat = m
	mat.resource_name = "city"
	var mi := MeshInstance3D.new()
	mi.name = "Buildings"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("open_ground", true)
	root.add_child(mi)


static var _tower_sh: Shader
static var _horizon_sh: Shader


## The horizon's land: its Sentinel-2 texture (land_a, land_b) or its vertex colours (land_c, linear), lit per vertex.
static func _horizon_land_shader() -> Shader:
	if _horizon_sh == null:
		_horizon_sh = Shader.new()
		_horizon_sh.code = """
shader_type spatial;
render_mode vertex_lighting, shadows_disabled, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool has_tex = false;
void fragment() {
	ALBEDO = has_tex ? texture(tex, UV).rgb : COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""
	return _horizon_sh

## The towers' walls: UV is (metres round the footprint, metres up), COLOR.a picks the wall (1 glass
## curtain wall, 0.5 concrete with windows, 0 a roof). Past a few hundred metres the pattern fades to
## its own average colour, so it never shimmers.
static func _tower_shader() -> Shader:
	if _tower_sh == null:
		_tower_sh = Shader.new()
		_tower_sh.code = TOWER_SHADER
	return _tower_sh


## The towers' shader code (see _tower_shader).
const TOWER_SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
// After dark (Oval3DTurf sets it, 0 by day .. 1 at night): a share of the windows lit, warm and cool white.
global uniform float oval_night;
const float WINDOW_GLOW = 0.55;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// dusk (pc14): a few offices on, each fully lit and most of them warm; by night 38%, warm and cool white.
// E2: dusk_gain boosts lit offices at twilight (0 < oval_night < 1) so they pop against the sky instead of
// reading dull beige, while remaining exactly 1.0 by day (0) and at full night (1).
vec3 lit_window(vec2 c) {
	float on = step(1.0 - 0.38 * min(oval_night * 1.6, 1.0), hash(c + vec2(3.1, 7.7)));
	float dusk_gain = 1.0 + 4.0 * oval_night * (1.0 - oval_night);
	return on * sqrt(oval_night) * dusk_gain * mix(vec3(1.0, 0.78, 0.5), vec3(0.86, 0.9, 1.0), step(mix(1.0, 0.55, oval_night * oval_night), hash(c + vec2(1.7, 0.3))));
}

// The far city after dark (the MCG's horizon, 24 Dec 2026): past where single windows show, a few lit in blocks two or three
// pixels wide on dark towers. 0 as it was: every far wall one even glow, which stood as flat beige blocks on the night sky.
uniform float far_lights = 0.0;

vec3 far_windows(vec2 cell, vec2 w, float share) {
	vec2 c = floor(cell / exp2(ceil(log2(max(w * 1.5, vec2(1.0)))))) + vec2(0.5);
	vec3 light = mix(vec3(1.0, 0.72, 0.42), vec3(0.8, 0.88, 1.0), step(0.62, hash(c + vec2(1.7, 0.3))));
	return (step(1.0 - share, hash(c + vec2(5.3, 1.9))) * light * (0.12 + 0.3 * hash(c + vec2(8.1, 2.2))) + vec3(0.004, 0.005, 0.007)) * oval_night;
}

varying vec3 wpos;

// Melbourne's inner suburbs from the air (photo 25, Google Earth January 2026): grey and pale sheet, slate, terracotta
// tile, brown tile; walls render, brick and weatherboard
vec3 roof_tone(float h) {
	return h < 0.34 ? vec3(0.11, 0.117, 0.124) : h < 0.6 ? vec3(0.036, 0.039, 0.046) : h < 0.74 ? vec3(0.079, 0.032, 0.022)
			: h < 0.86 ? vec3(0.053, 0.042, 0.033) : vec3(0.24, 0.247, 0.247);
}

vec3 wall_tone(float h) {
	h = fract(h * 7.31);
	return h < 0.35 ? vec3(0.15, 0.139, 0.117) : h < 0.65 ? vec3(0.066, 0.033, 0.024) : h < 0.85 ? vec3(0.086, 0.084, 0.079)
			: vec3(0.21, 0.204, 0.194);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The palette is written as sRGB colours (Color8); vertex colours reach the shader unconverted, so
	// without this the walls and roofs rendered far paler than the colours picked (2026-11-22: roofs
	// (92, 94, 96) rendered near white from above, against Google Earth's mid grey).
	vec3 c = COLOR.rgb;
	vec3 lin = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
	vec3 base = lin * tint.rgb;
	float style = COLOR.a;
	if (style > 0.06 && style < 0.25) {
		// a far row of houses drawn as one block (horizon.py HOUSE_ROWS): each house its own roof and wall again, the
		// block's colour only making the row lighter or darker (0.5 linear: as it is)
		bool up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y > 0.5;
		vec2 at = up ? wpos.xz : vec2(UV.x, 0.0);
		vec2 lot = up ? (hash(floor(at / 90.0)) < 0.5 ? vec2(8.0, 17.0) : vec2(17.0, 8.0)) : vec2(8.0, 1.0);
		vec2 cell = at / lot;
		vec2 w = fwidth(cell);
		float fade = clamp(1.5 - max(w.x, w.y) * 1.6, 0.0, 1.0);
		float h = hash(floor(cell) + 0.5);
		vec3 house = up ? roof_tone(h) : wall_tone(h);
		vec2 f = fract(cell);
		if (up) {
			house *= (lot.x < lot.y ? f.x : f.y) < 0.5 ? 0.84 : 1.16;   // the ridge: one side of a pitched roof to the sun
		}
		ALBEDO = 2.0 * base * mix(up ? vec3(0.145, 0.135, 0.135) : vec3(0.18, 0.15, 0.13), house, fade);
		ROUGHNESS = 0.95;
	} else if (style < 0.25) {
		ALBEDO = base;
		ROUGHNESS = 0.95;
	} else if (style > 0.75) {
		vec2 cell = vec2(UV.x / 1.5, UV.y / 3.4);
		vec2 f = fract(cell);
		vec2 w = fwidth(cell);
		float fade = clamp(1.6 - max(w.x, w.y) * 2.5, 0.0, 1.0);
		float h = hash(floor(cell));
		float frame = max(step(f.x, 0.07), step(f.y, 0.17));
		vec3 glass = base * (0.82 + 0.3 * h);
		vec3 detail = mix(glass, base * 1.45 + vec3(0.04), frame);
		vec3 avg = base * 1.08;
		ALBEDO = mix(avg, detail, fade);
		// Faded out, a curtain wall still shines like the glass it mostly is (0.3 glass, 0.8 frames, by share): at 0.9
		// the far city's glass towers lost the sky in them and read as near-black slabs (the horizon's orbit, 2026-11-27).
		ROUGHNESS = mix(0.42, mix(0.3, 0.8, frame), fade);
		SPECULAR = 0.6;
		if (oval_night > 0.0) {
			float wall = 1.0 - smoothstep(0.3, 0.7, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));   // walls, not roofs
			EMISSION = mix((far_lights > 0.0 ? far_windows(cell, w, 0.24) : vec3(0.09, 0.08, 0.06) * oval_night), lit_window(floor(cell)) * (1.0 - frame), fade) * WINDOW_GLOW * wall;
		}
	} else {
		vec2 cell = vec2(UV.x / 3.0, UV.y / 3.4);
		vec2 f = fract(cell);
		vec2 w = fwidth(cell);
		float fade = clamp(1.6 - max(w.x, w.y) * 2.5, 0.0, 1.0);
		float h = hash(floor(cell));
		float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.3, f.y) * step(f.y, 0.86);
		vec3 pane = vec3(0.05, 0.07, 0.09) * (0.7 + 0.6 * h);
		vec3 detail = mix(base, pane, win);
		vec3 avg = mix(base, vec3(0.06, 0.08, 0.1), 0.36);
		ALBEDO = mix(avg, detail, fade);
		ROUGHNESS = 0.9;
		if (oval_night > 0.0) {
			float wall = 1.0 - smoothstep(0.3, 0.7, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));   // walls, not roofs
			EMISSION = mix((far_lights > 0.0 ? far_windows(cell, w, 0.16) : vec3(0.05, 0.045, 0.035) * oval_night), lit_window(floor(cell)) * win * 0.55, fade) * WINDOW_GLOW * wall;
		}
	}
}
"""


## A canopy of about radius 1: two lumpy lobes, one high and one off to the side, so a park of them
## reads as gums and elms rather than balls on sticks.
## A far crown: one plain ball, 6 sides and 3 rings, flat underneath like _canopy_mesh's lobes.
static func _canopy_far_mesh() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 0.9
	sphere.height = 1.8
	sphere.radial_segments = 6
	sphere.rings = 3
	var arr := sphere.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		v[k] = Vector3(v[k].x, maxf(v[k].y, -0.45), v[k].z)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## A leafy crown's shader (_crown_mesh): each tree's own colour, broken into clumps of leaves by a small noise picture (red:
## how light a clump is; green, blue: which way its leaves face), a clump the same size on a big tree and a small one. Near
## crowns also end in leaves, not in a smooth line (the EDGE lines, left out of the far crowns' own shader). Where leaf sprays
## stand over the crown (LeafSprays.gd) it is the shade behind them (the LEAFY lines).
const CROWN_SHADER := """
shader_type spatial;
render_mode shadows_disabled, specular_disabled;
uniform sampler2D leaves : filter_linear_mipmap, repeat_enable;
const float TILE = 7.0;   // metres a repeat of the picture covers

uniform float leafy = 1.0;   // LEAFY

void vertex() {
	UV = UV * length(MODEL_MATRIX[0].xyz) / TILE + MODEL_MATRIX[3].xz * 0.37;
	float near = leafy * NEAR;   // LEAFY
	VERTEX *= 1.0 - 0.13 * near;   // LEAFY
	COLOR.rgb *= 1.0 - 0.45 * near;   // LEAFY
}

void fragment() {
	vec3 t = texture(leaves, UV).rgb;
	vec3 b = texture(leaves, UV * 0.33).rgb;   // the big clumps, which still show from the air
	vec3 s = vec3(0.5);   // the leaves themselves, seen from the path; from the air they even out
	s = texture(leaves, UV * 4.3).rgb;   // EDGE
	if (s.r * 0.7 + t.r * 0.5 < 0.7 - 2.0 * dot(NORMAL, VIEW)) discard;   // EDGE
	if (s.r < 0.2 && t.r < 0.5) discard;   // EDGE
	ALBEDO = COLOR.rgb * (0.3 + 1.4 * t.r) * (0.4 + 1.2 * b.r) * (0.4 + 1.2 * s.r);
	NORMAL = normalize(NORMAL + vec3(t.gb - 0.5, 0.0) * 1.2 + vec3(b.gb - 0.5, 0.0) * 1.2 + vec3(s.gb - 0.5, 0.0) * 1.4);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	BACKLIGHT = vec3(0.12, 0.14, 0.07);
}
"""
static var _crown_mats := {}


static func _crown_material(near: bool, leafy := false) -> ShaderMaterial:
	var want := int(near) + int(near and leafy)   # 0 far, 1 near, 2 near with leaf sprays over it
	if _crown_mats.has(want):
		return _crown_mats[want]
	const N := 128
	var clump := FastNoiseLite.new()
	clump.noise_type = FastNoiseLite.TYPE_CELLULAR
	clump.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	clump.frequency = 0.055
	clump.seed = 11
	var fine := FastNoiseLite.new()
	fine.frequency = 0.16
	fine.seed = 5
	var face := FastNoiseLite.new()
	face.frequency = 0.1
	face.seed = 23
	var face2 := face.duplicate() as FastNoiseLite
	face2.seed = 61
	var a := clump.get_seamless_image(N, N).get_data()
	var b := fine.get_seamless_image(N, N).get_data()
	var c := face.get_seamless_image(N, N).get_data()
	var d := face2.get_seamless_image(N, N).get_data()
	var rgb := PackedByteArray()
	rgb.resize(N * N * 3)
	for k in N * N:
		rgb[3 * k] = clampi(int(0.7 * (255 - a[k]) + 0.6 * b[k]) - 45, 0, 255)
		rgb[3 * k + 1] = c[k]
		rgb[3 * k + 2] = d[k]
	var img := Image.create_from_data(N, N, false, Image.FORMAT_RGB8, rgb)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	for kind in 3:
		var sh := Shader.new()
		var code := PackedStringArray()
		for line in CROWN_SHADER.split("\n"):
			if (kind > 0 or not line.ends_with("// EDGE")) and (kind > 1 or not line.ends_with("// LEAFY")):
				code.append(line)
		sh.code = "\n".join(code).replace("NEAR", LeafSprays.NEAR)
		var m := ShaderMaterial.new()
		m.resource_name = "tree_crown"
		m.shader = sh
		m.set_shader_parameter("leaves", tex)
		_crown_mats[kind] = m
	return _crown_mats[want]


## Leaf sprays on the near trees (LeafSprays.gd) or, on Low (Oval3DQuality), the painted crowns alone.
static func leaf_sprays(root: Node, on: bool) -> void:
	for g: Node3D in root.find_children("TreeSprays_*", "Node3D", true, false):
		g.visible = on
	if _crown_mats.has(2):
		(_crown_mats[2] as ShaderMaterial).set_shader_parameter("leafy", float(on))


## A crown's leaf clumps, [middle, radius] each: a big one in the middle, `count` round it.
static func _crown_clumps(count: int, rng: RandomNumberGenerator) -> Array:
	var clumps: Array = [[Vector3(0, -0.02, 0), 0.6]]
	for k in count:
		var h := 0.93 - 1.38 * k / (count - 1.0)
		var a := k * 2.39996
		var out := sqrt(maxf(0.0, 1.0 - h * h))
		clumps.append([Vector3(cos(a) * out, h, sin(a) * out) * rng.randf_range(0.5, 0.68), rng.randf_range(0.34, 0.47)])
	return clumps


## A crown for a ground that gives each tree its own colour (`tree_colours`): a heap of uneven leaf clumps, radius about 1,
## not a ball. The gaps between the clumps and its underside are darker on the vertices, so it reads as leaves from the air.
## `steps`: how often a clump's faces are cut in four (1 near; 0 far, and there with fewer clumps and no underside; -1 one
## plain ball past TREE_PLAIN, as wide and as light as the far crown it takes over from).
static func _crown_mesh(steps: int) -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var ball: Array[Vector3] = []
	for p: Vector3 in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		ball.append(p.normalized())
	var f: Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
			3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for s in steps:
		var mid := {}
		var g: Array = []
		for k in range(0, f.size(), 3):
			var m: Array = []
			for e in 3:
				var a: int = f[k + e]
				var b: int = f[k + (e + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not mid.has(key):
					mid[key] = ball.size()
					ball.append((ball[a] + ball[b]).normalized())
				m.append(mid[key])
			g.append_array([f[k], m[0], m[2], f[k + 1], m[1], m[0], f[k + 2], m[2], m[1], m[0], m[1], m[2]])
		f = g
	# the clumps, set round the middle on a spiral, no two the same size or as far out
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var count := 10 if steps > 0 else 6
	var clumps := _crown_clumps(count, rng) if steps >= 0 else [[Vector3(0, 0.1, 0), 0.83]]   # far off, one ball the size of them all
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var at := {}
	var vert := PackedVector3Array()
	var norm := PackedVector3Array()
	var tint := PackedColorArray()
	var uv := PackedVector2Array()
	var faces := PackedInt32Array()
	for c in clumps.size():
		var mid: Vector3 = clumps[c][0]
		var pos: Array[Vector3] = []
		var hid: Array[bool] = []
		for d in ball:
			var p := mid + d * float(clumps[c][1]) * rng.randf_range(0.84, 1.18)
			var inside := false
			for o in clumps.size():
				inside = inside or (o != c and p.distance_to(clumps[o][0]) < float(clumps[o][1]) * 0.84)
			pos.append(p)
			hid.append(inside)
		for k in range(0, f.size(), 3):
			var a: int = f[k]
			var b: int = f[k + 1]
			var e: int = f[k + 2]
			if hid[a] and hid[b] and hid[e]:
				continue
			var n := (pos[b] - pos[a]).cross(pos[e] - pos[a])
			if n.dot(ball[a]) < 0.0:
				n = -n
				var w := b
				b = e
				e = w
			# far crowns go without what only looks at the ground
			if steps <= 0 and n.normalized().y < -0.55:
				continue
			# each face takes the leaves' picture from the side it faces most (UV, in crown radii: CROWN_SHADER)
			var side := n.abs().max_axis_index()
			for i: int in [a, e, b]:
				var key := Vector3i(c, i, side)
				if not at.has(key):
					at[key] = vert.size()
					var q := pos[i]
					vert.append(q)
					norm.append((ball[i] * 0.7 + q.normalized() * 0.3).normalized())
					var light := lerpf(0.34, 1.16, smoothstep(0.5, 1.0, q.length())) * lerpf(0.42, 1.0, smoothstep(-0.65, 0.4, q.y)) * (0.84 if steps < 0 else 1.0)
					tint.append(Color(light, light, light))
					uv.append(Vector2(q.y, q.z) if side == 0 else (Vector2(q.x, q.z) if side == 1 else Vector2(q.x, q.y)))
				faces.append(at[key])
	arr[Mesh.ARRAY_VERTEX] = vert
	arr[Mesh.ARRAY_NORMAL] = norm
	arr[Mesh.ARRAY_COLOR] = tint
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## A canopy of about radius 1: two lumpy lobes, one high and one off to the side, so a park of them
## reads as gums and elms rather than balls on sticks.
## A eucalypt's crown, radius about 1 round its middle: open clumps of leaves on pale limbs, gaps between
## them (Google Earth's Kardinia Park gums are open and uneven, not one round ball). Colours on the vertices.
static func _gum_canopy_mesh() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 6
	sphere.rings = 3
	var src := sphere.get_mesh_arrays()
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var leaf := Color(0.3, 0.35, 0.22)
	var limb := Color(0.55, 0.52, 0.47)
	# Clumps: position in the crown and radius. Spread wide and flat-topped, as a gum is.
	var clumps := [[Vector3(0.0, 0.35, 0.05), 0.42], [Vector3(0.55, 0.15, 0.25), 0.38], [Vector3(-0.5, 0.2, -0.3), 0.4],
			[Vector3(0.2, -0.05, -0.62), 0.33], [Vector3(-0.3, -0.1, 0.6), 0.34], [Vector3(0.7, -0.2, -0.35), 0.28],
			[Vector3(-0.72, -0.25, 0.2), 0.3], [Vector3(0.15, 0.6, -0.25), 0.3]]
	for c: Array in clumps:
		var at: Vector3 = c[0]
		var r: float = c[1]
		var base := v.size()
		for k in (src[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			var p: Vector3 = src[Mesh.ARRAY_VERTEX][k]
			var bump := 1.0 + 0.25 * sin(p.x * 6.3 + p.y * 4.1 + at.z * 7.0) * cos(p.z * 5.2 - p.y * 3.3 + at.x * 5.0)
			v.append(at + Vector3(p.x, p.y * 0.75, p.z) * r * bump)
			nrm.append(src[Mesh.ARRAY_NORMAL][k])
			# The clump's underside a little darker.
			col.append(leaf * (0.8 + 0.2 * clampf(p.y + 0.5, 0.0, 1.0)))
		for k in (src[Mesh.ARRAY_INDEX] as PackedInt32Array):
			idx.append(base + k)
		# A limb from the top of the trunk (the crown's base, 0.75 below its middle) out to the clump.
		var a := Vector3(0.0, -0.75, 0.0)
		var b := at - Vector3(0.0, r * 0.4, 0.0)
		var ax := (b - a).normalized()
		var u := ax.cross(Vector3.FORWARD if absf(ax.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var w := ax.cross(u)
		var lb := v.size()
		for e in 4:
			var t := TAU * e / 4.0
			var off := (u * cos(t) + w * sin(t))
			v.append(a + off * 0.035)
			v.append(b + off * 0.02)
			nrm.append(off)
			nrm.append(off)
			col.append(limb)
			col.append(limb)
		for e in 4:
			var e2 := (e + 1) % 4
			idx.append_array([lb + e * 2, lb + e2 * 2, lb + e * 2 + 1, lb + e2 * 2, lb + e2 * 2 + 1, lb + e * 2 + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## A tree's canopy: three lumpy lobes of a sphere, unit size.
static func _canopy_mesh() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 7
	sphere.rings = 4
	var src := sphere.get_mesh_arrays()
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	for lobe: Array in [[Vector3(0.0, 0.1, 0.0), 0.82], [Vector3(0.42, -0.12, 0.2), 0.62], [Vector3(-0.38, -0.05, -0.28), 0.58]]:
		var at: Vector3 = lobe[0]
		var r: float = lobe[1]
		var base := v.size()
		for k in (src[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			var p: Vector3 = src[Mesh.ARRAY_VERTEX][k]
			var bump := 1.0 + 0.18 * sin(p.x * 5.1 + p.y * 3.7 + at.x * 9.0) * cos(p.z * 4.3 - p.y * 2.9)
			v.append(at + Vector3(p.x, maxf(p.y, -0.5), p.z) * r * bump)
			nrm.append(src[Mesh.ARRAY_NORMAL][k])
		for k in (src[Mesh.ARRAY_INDEX] as PackedInt32Array):
			idx.append(base + k)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## A model mesh of more than SLICE_OVER triangles (Marvel's seats, a million each; Moorabbin's
## Huggins Stand; People First's two halves) is cut into SLICES pieces by bearing round its own
## middle, the same triangles and materials, so the camera draws only the pieces in its view
## instead of the whole bowl every frame. The picture is unchanged.
static func slice_big_meshes(root: Node, at := [SLICE_OVER, SLICES]) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin != null:
			continue
		var tris := 0
		for si in range(mi.mesh.get_surface_count()):
			tris += mi.mesh.surface_get_array_index_len(si) / 3
		if tris <= int(at[0]):
			continue
		var pieces := _slices(mi.mesh, mi, int(at[1]))
		var parent := mi.get_parent()
		for k in range(pieces.size()):
			var piece := MeshInstance3D.new()
			piece.name = "%s_slice%d" % [mi.name, k]
			piece.mesh = pieces[k]
			piece.transform = mi.transform
			piece.material_override = mi.material_override
			piece.cast_shadow = mi.cast_shadow
			if mi.has_meta("faces"):   # its one-sided and shadowless sheets (FRONT_ONLY, NO_SHADOW) stay so
				piece.set_meta("faces", mi.get_meta("faces"))
			parent.add_child(piece)
		parent.remove_child(mi)
		mi.queue_free()


## A roofed ground's outer walls, in a mesh of their own that stands outside the bowl (OUTSIDE_LAYER): the rim lamps
## of an open roof hang under its edge and shine into the bowl, so they light none of the facade round the concourses,
## which takes the street's light as the gates and the buildings do (PC check pc12: Marvel's whole outer shell lit
## cream-white at night from the air, as bright as the bowl). `mesh`: the model's mesh holding them; a face is the
## shell's when it stands more than `from` metres from the middle of the field and looks outward, when it stands behind
## and below the back row of seats (SHELL_BEHIND metres behind it, by bearing: under the stands), or when it looks up
## from beyond the edge of the fixed roof (`roof`, its outline by bearing): the concourse decks and podium roofs. Marvel's outer walls are
## two-sided with their normals turned in (an in-game check of 1 Dec: hiding the split-off faces left them standing), so
## their way can't be read: `walls` names the materials found only on the outer walls (none within 98 m of the middle,
## counted on the loaded model), and all their faces go to the shell. Not `upperwall`, `bowlband` or `bowlglass`: they
## are the bands and glass inside the bowl between the top tier and the roof (facing the field, seen from the stands
## camera), which took the outside's sun under the shut roof and lost the rim lamps (PC check pc13), nor what stands
## behind the back row but above it, which caught the same bands. Those two are single sheets seen from both sides (the
## glass and its band face the field from inside and the street from outside: pc13 and the cloud check after it), so
## they are drawn twice (`both`): lit by the lamps from inside the bowl and by the street from outside.
const SHELL := {"marvel": {"mesh": "merged", "from": 95.0, "roof": "slab_roof",
		"walls": ["white", "base", "bluepanel", "podiumpanel", "slate", "curtain",
				"fcglass", "shopglass", "officeglass", "paleglass", "lobbydark", "tank", "gutter",
				"outer_slate", "outer_mint", "outer_conc", "outer_mesh", "outer_ledge", "outer_vent", "outer_frame", "outer_void", "outer_tent",
				"outer_dark", "outer_rail", "outer_bulb", "outer_grid", "outer_green", "walls_sheet1", "walls_sheet2", "walls_sheet3", "walls_sheet4", "walls_sheet5", "walls_sheet6"],
		"both": ["bowlband", "bowlglass", "upperwall", "outer_pale", "outer_black"],
		"roof_mats": ["deck", "endroof"]}}
## How far a face must look outward to count as the shell's.
const SHELL_OUTWARD := 0.35
## How many bearings the roof's reach and the back rows are kept by.
const SHELL_BINS := 72
## How far (m) behind the back row of seats a face must stand to be under the stands.
const SHELL_BEHIND := 3.0


## Moves the outer shell's faces (by SHELL's rules for ground slug) out of the model's mesh into a mesh of their
## own outside the bowl. Does nothing for a ground not in SHELL.
static func _split_shell(root: Node3D, slug: String) -> void:
	if not SHELL.has(slug):
		return
	var from := float(SHELL[slug]["from"])
	# the fixed roof's reach by bearing (0 where it has none: there only outward faces count)
	var reach := PackedFloat32Array()
	reach.resize(SHELL_BINS)
	reach.fill(1e9)
	for rm: MeshInstance3D in root.find_children(str(SHELL[slug].get("roof", "")) + "*", "MeshInstance3D", true, false):
		if rm.mesh == null:
			continue
		var rx := root.transform * _to_root(root, rm)
		for si in range(rm.mesh.get_surface_count()):
			for v: Vector3 in rm.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var w := rx * v
				var b := int(fposmod(atan2(w.z, w.x), TAU) / TAU * SHELL_BINS) % SHELL_BINS
				var d := Vector2(w.x, w.z).length()
				reach[b] = d if reach[b] > 1e8 else maxf(reach[b], d)
	# the back row of seats by bearing, and its height (the seats' instances, _add_seats)
	var rows := PackedFloat32Array()
	rows.resize(SHELL_BINS)
	rows.fill(1e9)
	var rows_y := PackedFloat32Array()
	rows_y.resize(SHELL_BINS)
	for mm: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		if mm.multimesh == null:
			continue
		var mx := root.transform * _to_root(root, mm)
		for i in range(mm.multimesh.instance_count):
			var w := mx * mm.multimesh.get_instance_transform(i).origin
			var b := int(fposmod(atan2(w.z, w.x), TAU) / TAU * SHELL_BINS) % SHELL_BINS
			var d := Vector2(w.x, w.z).length()
			if rows[b] > 1e8 or d > rows[b]:
				rows[b] = d
				rows_y[b] = w.y
	for mi: MeshInstance3D in root.find_children(str(SHELL[slug]["mesh"]) + "*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.has_meta("outside"):
			continue
		var xf := root.transform * _to_root(root, mi)   # the field's frame (fit_transform)
		var walls := PackedByteArray()
		var mnames := PackedStringArray()
		walls.resize(mi.mesh.get_surface_count())
		mnames.resize(mi.mesh.get_surface_count())
		var roof_mats: Array = SHELL[slug].get("roof_mats", [])
		for si in range(walls.size()):
			var sm := mi.get_active_material(si)
			mnames[si] = sm.resource_name if sm != null else ""
			walls[si] = 0
			if mnames[si] in SHELL[slug].get("walls", []):
				walls[si] = 1
			elif mnames[si] in SHELL[slug].get("both", []):
				walls[si] = 2
			elif mnames[si] in roof_mats:
				walls[si] = 3
		var side := func(arr: Array, t: int, si: int) -> int:
			if walls[si] == 1:
				return 1
			if walls[si] == 2:
				return 2
			if walls[si] == 3:
				return 3
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns = arr[Mesh.ARRAY_NORMAL]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var c: Vector3 = xf * ((vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0)
			# E5: roof super-trusses (teal above 44 m) and the outer fascia baked into merged belong on
			# ROOF_LAYER so rim lamps do not blast them bright cream at night.
			if mnames[si] == "teal" and c.y >= 44.0:
				return 3
			var r := Vector2(c.x, c.z)
			if mnames[si] == "fascia" and r.length() >= 86.0:
				return 3
			var n: Vector3
			if ns != null and (ns as PackedVector3Array).size() == vs.size():
				n = ns[ix[t]] + ns[ix[t + 1]] + ns[ix[t + 2]]
			else:
				n = (vs[ix[t + 2]] - vs[ix[t]]).cross(vs[ix[t + 1]] - vs[ix[t]])
			n = (xf.basis * n).normalized()
			if r.length() < from:
				return 0
			var b := int(fposmod(atan2(c.z, c.x), TAU) / TAU * SHELL_BINS) % SHELL_BINS
			if r.length() > rows[b] + SHELL_BEHIND and c.y < rows_y[b] - 1.0:
				return 1   # behind and below the back row: under the stands, out of the bowl
			if n.dot(Vector3(r.x, 0.0, r.y).normalized()) > SHELL_OUTWARD:
				return 1
			return 1 if absf(n.y) > 0.5 and r.length() > reach[b] + 2.0 else 0   # either way: some decks face down in the model
		var pieces := _slices(mi.mesh, mi, 4, side)
		if (pieces[1] as ArrayMesh).get_surface_count() == 0 and (pieces[3] as ArrayMesh).get_surface_count() == 0:
			continue
		# a band seen from both sides goes in both: the bowl's copy drawn only from inside, the shell's from outside
		var faces := {}
		var two: ArrayMesh = pieces[2]
		for si in range(two.get_surface_count()):
			for k in [0, 1]:
				var am: ArrayMesh = pieces[k]
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, two.surface_get_arrays(si))
				am.surface_set_material(am.get_surface_count() - 1, two.surface_get_material(si))
			if two.surface_get_material(si) != null:
				faces[two.surface_get_material(si).resource_name] = true
		if (pieces[1] as ArrayMesh).get_surface_count() > 0:
			var shell := MeshInstance3D.new()
			shell.name = str(mi.name) + "_shell"
			shell.mesh = pieces[1]
			shell.transform = mi.transform
			shell.material_override = mi.material_override
			shell.cast_shadow = mi.cast_shadow
			shell.set_meta("outside", true)
			shell.set_meta("faces", faces.keys().reduce(func(d: Dictionary, n) -> Dictionary: d[n] = 2; return d, {}))
			mi.set_meta("faces", faces.keys().reduce(func(d: Dictionary, n) -> Dictionary: d[n] = 1; return d, {}))
			shell.layers = (shell.layers & ~1) | OUTSIDE_LAYER
			mi.get_parent().add_child(shell)
		if (pieces[3] as ArrayMesh).get_surface_count() > 0:
			var roof_mi := MeshInstance3D.new()
			roof_mi.name = str(mi.name) + "_roof"
			roof_mi.mesh = pieces[3]
			roof_mi.transform = mi.transform
			roof_mi.material_override = mi.material_override
			roof_mi.cast_shadow = mi.cast_shadow
			roof_mi.layers = ROOF_LAYER
			mi.get_parent().add_child(roof_mi)
		mi.mesh = pieces[0]
		for i in range(mi.get_surface_override_material_count()):
			mi.set_surface_override_material(i, null)   # each piece's surfaces carry their own (_slices)


## `n`'s transform from `root` (the two not yet in a tree).
static func _to_root(root: Node, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != root:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


## The mesh's triangles sorted into SLICES meshes by the bearing of each triangle's first corner
## from the middle of the mesh's box; each piece keeps only the corners it uses. With `src_mi`, each
## surface keeps that instance's override (MATERIAL_FIX), not only the mesh's own material. With `bin`
## (surface arrays, the triangle's first index, the surface -> piece), the pieces are its, empty ones kept in their places.
static func _slices(mesh: Mesh, src_mi: MeshInstance3D = null, count := SLICES, bin := Callable()) -> Array:
	var mid := mesh.get_aabb().get_center()
	var meshes := []
	for k in range(count):
		meshes.append(ArrayMesh.new())
	for si in range(mesh.get_surface_count()):
		var arr := mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx.resize(verts.size())
			for i in range(verts.size()):
				idx[i] = i
		var per := []
		for k in range(count):
			per.append(PackedInt32Array())
		arr[Mesh.ARRAY_INDEX] = idx
		for t in range(0, idx.size() - 2, 3):
			var v := verts[idx[t]]
			var k := int(bin.call(arr, t, si)) if bin.is_valid() else \
					int(fposmod(atan2(v.z - mid.z, v.x - mid.x), TAU) / TAU * count) % count
			per[k].append(idx[t])
			per[k].append(idx[t + 1])
			per[k].append(idx[t + 2])
		var remap := PackedInt32Array()
		remap.resize(verts.size())
		var mat := src_mi.get_active_material(si) if src_mi != null else mesh.surface_get_material(si)
		for k in range(count):
			var tri: PackedInt32Array = per[k]
			if tri.is_empty():
				continue
			remap.fill(-1)
			var used := PackedInt32Array()
			for j in range(tri.size()):
				var o := tri[j]
				if remap[o] < 0:
					remap[o] = used.size()
					used.append(o)
				tri[j] = remap[o]
			var out := []
			out.resize(Mesh.ARRAY_MAX)
			for a in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
				if arr[a] != null and arr[a].size() == verts.size():
					out[a] = _pick(arr[a], used)
			if arr[Mesh.ARRAY_TANGENT] != null and arr[Mesh.ARRAY_TANGENT].size() == verts.size() * 4:
				var tan: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
				var nt := PackedFloat32Array()
				nt.resize(used.size() * 4)
				for j in range(used.size()):
					for c in range(4):
						nt[j * 4 + c] = tan[used[j] * 4 + c]
				out[Mesh.ARRAY_TANGENT] = nt
			out[Mesh.ARRAY_INDEX] = tri
			var am: ArrayMesh = meshes[k]
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
			am.surface_set_material(am.get_surface_count() - 1, mat)
	if bin.is_valid():
		return meshes
	return meshes.filter(func(m: ArrayMesh) -> bool: return m.get_surface_count() > 0)


## The entries of a per-corner array at the corners `used`, in that order.
static func _pick(src, used: PackedInt32Array):
	var dst = src.duplicate()
	dst.resize(used.size())
	for j in range(used.size()):
		dst[j] = src[used[j]]
	return dst


## Shows ground `slug`'s roof shut or open (ROOFS) on `root`, a ground instantiate() built.
static func set_roof(root: Node, slug: String, shut: bool) -> void:
	var r: Dictionary = ROOFS.get(slug, {})
	if r.is_empty():
		return
	for n in root.find_children(str(r["shut"]) + "*", "", true, false):
		if n is Node3D:
			n.visible = shut
	for n in root.find_children(str(r["open"]) + "*", "", true, false):
		if n is Node3D:
			n.visible = not shut
	# Under the shut roof no sun reaches the ground: the roof's lights light it evenly, so nothing of
	# the stadium throws a sun shadow on the field or the stands. Open, its shadows come back.
	stadium_shadows(root, not shut)


## Does the stadium on `root` throw shadows? Off under lamps that ring the bowl (a shut roof's, or an open roof's rim
## lamps at night): lit from every side, no stand or roof shades the field. On, as built, under the sun.
static func stadium_shadows(root: Node, on: bool) -> void:
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.has_meta("outside"):
			continue
		if not g.has_meta("roof_cast"):
			g.set_meta("roof_cast", g.cast_shadow)
		g.cast_shadow = g.get_meta("roof_cast") if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Is ground `slug`'s roof shut on `root`?
static func roof_shut(root: Node, slug: String) -> bool:
	var r: Dictionary = ROOFS.get(slug, {})
	if r.is_empty():
		return false
	for n in root.find_children(str(r["shut"]) + "*", "", true, false):
		if n is Node3D:
			return n.visible
	return false


## How far a camera sees when the ground has its surroundings (backdrop()): the city skyline and
## the hills. Without them the match view stops at 900 m.
const BACKDROP_FAR := 7000.0
## Grounds whose CBD skyline stands further off than that see further (Whitten Oval and Windy Hill: the
## city towers 7 to 8.5 km away; North Hobart and Macquarie Point: kunanyi / Mount Wellington, its
## summit 7 km off and its slopes beyond), the haze ending where it does elsewhere.
const BACKDROP_FAR_AT := {"whitten": 9000.0, "windy_hill": 9500.0, "north_hobart": 14000.0, "macpoint": 14000.0}
## Grounds whose backdrop runs further, [camera far, haze end] in m.
const BACKDROP_RANGE := {
		# Football Park: the Mount Lofty Ranges stand blue over the south-east stand, 17 to 27 km out (2008 photo from the north-west stand).
		"football_park": [32000.0, 60000.0],
		# Adelaide Oval: the Mount Lofty Ranges stand blue over the eastern stand 8 to 16 km out (afl04_2025); at 7 km they were cut off.
		"adelaide": [20000.0, 60000.0],
		# Manuka: the Brindabellas stand on Canberra's western skyline 25 km out, Black Mountain's tower 5.4 km.
		"manuka": [32000.0, 70000.0],
		# Bellerive reaches kunanyi / Mount Wellington, 11 km across the Derwent, which a Hobart crowd sees clearly.
		"bellerive": [20000.0, 60000.0],
		# North Hobart: the same mountain 7 km off, clear and blue-grey behind the stands in every photo; the standard haze hid it.
		"north_hobart": [14000.0, 60000.0],
		# Cazaly's reaches the ranges behind Cairns and the sea, which the crowd sees clearly, blue with the distance.
		"cazalys": [56000.0, 150000.0],
		"norwood": [23000.0, 60000.0],
		# Riverway: Mount Stuart, 6 km off, stands dark and clear behind the south-east boundary in every photo.
		"riverway": [14000.0, 60000.0],
		# York Park reaches the hills round Launceston out to Mount Barrow.
		"york_park": [26000.0, 70000.0],
		# Traeger Park's runs to the MacDonnell Ranges' ridges 20 km east and west in clear desert air.
		"traeger": [24000.0, 90000.0]}


## A ground with a horizon (<slug>_horizon.glb, tools/grounds/backdrop/horizon): the real land, the bay and the far
## city run out to 64 km, so the camera sees to HORIZON_RANGE[0] and the haze thickens like real air (fast near, slow
## far: depth curve HORIZON_RANGE[2]) until it has taken everything at HORIZON_RANGE[1]. Past that the land is the
## horizon's own colour, so its edge never shows. Near the ground the haze is what it was (a third at 3 km).
const HORIZON_RANGE := [66000.0, 60000.0, 0.4]
## The depth haze's curve without a horizon.
const BACKDROP_HAZE_CURVE := 0.8


## How far (m) the camera sees at ground slug: HORIZON_RANGE's with a horizon, otherwise the ground's own or
## BACKDROP_FAR.
static func backdrop_far(slug: String, base := "") -> float:
	if has_horizon(slug, base):
		return HORIZON_RANGE[0]
	return float(BACKDROP_RANGE[slug][0]) if BACKDROP_RANGE.has(slug) else float(BACKDROP_FAR_AT.get(slug, BACKDROP_FAR))


## Where (m) the haze has taken everything at ground slug: HORIZON_RANGE's with a horizon, otherwise the ground's
## own or default_to.
static func backdrop_haze(slug: String, default_to: float, base := "") -> float:
	if has_horizon(slug, base):
		return HORIZON_RANGE[1]
	return float(BACKDROP_RANGE[slug][1]) if BACKDROP_RANGE.has(slug) else default_to


## The depth haze's curve at ground slug.
static func backdrop_haze_curve(slug: String, base := "") -> float:
	return HORIZON_RANGE[2] if has_horizon(slug, base) else BACKDROP_HAZE_CURVE


## The path of ground slug's horizon model.
static func horizon_path(slug: String, base := "") -> String:
	return (base if base != "" else DIR + slug + "/") + slug + "_horizon.glb"


## True when ground slug has a horizon model.
static func has_horizon(slug: String, base := "") -> bool:
	var p := horizon_path(slug, base)
	return ResourceLoader.exists(p) or FileAccess.file_exists(p)


## The ground's surroundings past its own street (row 202 2b, the background scenes): the park,
## the streets, the houses, the trees and the skyline, built in Blender round the stadium model in
## the model's own metres (.claude/review/<ground>_bg) and cut down for a phone by
## tools/grounds/backdrop/reduce.py into <slug>_backdrop.glb (or _backdrop_part1.glb ...). Laid
## with the model (it is the model's child), so it fits wherever the model fits. Looks only: it
## casts no shadow into the stadium and nothing in play reads it. null when the ground has none.
static func backdrop(slug: String, base := "") -> Node3D:
	var dir := base if base != "" else DIR + slug + "/"
	var paths := files(slug + "_backdrop", dir)
	var horizon := has_horizon(slug, base)
	if paths.is_empty() and not horizon:
		return null
	if horizon:
		paths.append(horizon_path(slug, base))
	var root := Node3D.new()
	root.name = "Backdrop"
	for path in paths:
		var model := load_glb(path)
		if model == null:
			continue
		if horizon:
			# the scene's own far land (one flat olive colour, clipped at 7 km) gives way to the horizon's
			for n: String in HORIZON_REPLACES:
				for old in model.find_children(n + "*", "", true, false):
					old.get_parent().remove_child(old)
					old.free()
		for gi in model.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_materials(model, dir + slug + "_plain.webp", 1.0 if slug == "mcg" else 0.0, slug in DETAILED_LAND)
		root.add_child(model)
	# the scene's near trees as places (tools/grounds/leafy_trees.py lift): drawn with the leafy crowns, not as baked balls
	if FileAccess.file_exists(dir + "backdrop_trees.bin"):
		_add_trees(root, FileAccess.get_file_as_bytes(dir + "backdrop_trees.bin").to_float32_array(), 0.0, 6, "", true, true,
				PackedFloat32Array(), null, INF, FileAccess.get_file_as_bytes(dir + "backdrop_trees_col.bin").to_float32_array(),
				not slug_of(dir) in PAINTED_CROWNS, [], slug_of(dir) in LONG_LENS_TREES)
	return root


## A model's own far ground, hidden when its backdrop is drawn (the two would fight for a pixel):
## Adelaide's model carries a 6 km grass plane; the ground kit's first drafts (#1930) a 240 m concourse disc;
## the WACA, Bruce and North Hobart a flat plate round the stands (tools/grounds/backdrop/scene: run1.sh SKIP).
const BACKDROP_HIDES := {"adelaide": ["ao_ground"], "barossa": ["concourse"], "sky": ["concourse"],
	"jiangwan": ["concourse"], "hands": ["concourse"], "blacktown": ["concourse_far"], "summit": ["concourse"],
	"macpoint": ["concourse"], "waca": ["land", "road", "brick"], "bruce": ["g_ground"], "north_hobart": ["ground"],
	"traeger": ["ground_dirt"], "mcg": ["plaza"]}

## The backdrop's parts a horizon draws instead (tools/grounds/backdrop/horizon): the Blender scene's far terrain.
const HORIZON_REPLACES := ["bg_far_terrain"]

## Paths, loaded where used (see SEAT_FAR_SHADER).
const BACKDROP_SHADER := "res://scripts/ui/match/oval3d_backdrop.gdshader"
## The backdrop's leaves' shader.
const BACKDROP_LEAF_SHADER := "res://scripts/ui/match/oval3d_backdrop_leaf.gdshader"
## The backdrop's terrain shader.
const TERRAIN_SHADER := "res://scripts/ui/match/oval3d_terrain.gdshader"


## Hills inside a backdrop's painted near land that go dark after sunset, from this many metres up: the lights of the ground do not
## reach them. Riverway: the spur of Mount Stuart, a kilometre off (tools/grounds/riverway/mount.py).
const DARK_HILLS := {"riverway": 12.0}


## The painted map `map` with the land's close-up grain (LAND_SHADER).
static func _detailed_land(map: Texture2D, tint: Color, called: String, slug := "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(LAND_SHADER)
	m.resource_name = called
	m.set_shader_parameter("map", map)
	m.set_shader_parameter("grain", load(LAND_GRAIN))
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter("hills_from", float(DARK_HILLS.get(slug, 0.0)))
	if NEAR_LAND.has(slug) and ResourceLoader.exists(DIR + slug + "/near_land.webp"):
		m.set_shader_parameter("near_map", load(DIR + slug + "/near_land.webp"))
		m.set_shader_parameter("near_scale", float(NEAR_LAND[slug]) / NEAR_LAND_SPAN)
	return m


## Adelaide's far land (material adl_ranges): its vertex colours under the day's light. The ground's lights do not reach
## 8 km, so after dark it goes dark with the sky; the suburbs' trees and houses nearer than 2.6 km fade out to it. One-sided: the back of a far slope drew a black line along each ridge.
const RANGES_SHADER := """
shader_type spatial;
render_mode cull_back, shadows_disabled;
global uniform float oval_night;
uniform float dark_near = 1300.0;   // m from the middle: where the night starts to take the land
uniform float dark_far = 2600.0;    // m: where it has it all
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float dark = mix(0.3, 0.97, smoothstep(dark_near, dark_far, length(at.xz)));
	ALBEDO = COLOR.rgb * (1.0 - dark * clamp(oval_night, 0.0, 1.0));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"""


## The scene's materials as Blender drew them: the trees and everything else tinted by their
## vertex colours; the walls and roofs (facade_*, roof_*) through oval3d_backdrop.gdshader, which
## leaves their glass and frames untinted; one-sided cut-out leaf cards through
## oval3d_backdrop_leaf.gdshader. Materials are shared, so each is made once.
static func _backdrop_materials(model: Node, plain := "", far_lights := 0.0, detailed := false) -> void:
	var made := {}
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		# A land mesh with its light already in its vertex colours (Cazaly's ranges, hill-shaded as
		# Google Earth shows them): drawn as coloured, so the sky's blue fill does not turn the
		# rainforest navy.
		if String(mi.name).begins_with("terrain_shaded"):
			if not made.has("terrain_shaded"):
				var tm := ShaderMaterial.new()
				tm.shader = load(TERRAIN_SHADER)
				if plain != "" and ResourceLoader.exists(plain):
					tm.set_shader_parameter("plain", load(plain))
					tm.set_shader_parameter("has_plain", true)
				made["terrain_shaded"] = tm
			(mi as MeshInstance3D).material_override = made["terrain_shaded"]
			continue
		# Land, suburbs and far trees lie in the open like the turf: marked open_ground, so
		# Oval3DTurf.light_stands leaves them off the stand shader (whose green-less sky light turned
		# York Park's far hilltops purple). Buildings (facade_*, roof_*, nb_*) stay on it.
		var open := true
		for i in mesh.get_surface_count():
			var m0 := mesh.surface_get_material(i)
			var n0 := m0.resource_name if m0 != null else ""
			if n0.begins_with("facade_") or n0.begins_with("roof_") or n0.begins_with("nb_"):
				open = false
		if open:
			mi.set_meta("open_ground", true)
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null:
				continue
			var key := mat.resource_name
			if detailed and key in ["ground", "town_ground"] and mat.albedo_texture != null:
				if not made.has(key):
					made[key] = _detailed_land(mat.albedo_texture, mat.albedo_color, key, plain.get_base_dir().get_file() if key == "ground" else "")
				(mi as MeshInstance3D).set_surface_override_material(i, made[key])
			elif mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and mat.cull_mode == BaseMaterial3D.CULL_BACK \
					and not key.begins_with("tree_"):
				# one-sided leaf cards (Traeger's gums): through oval3d_backdrop_leaf.gdshader, as the
				# standard material's alpha scissor drew them black
				if not made.has(key):
					var lm := ShaderMaterial.new()
					lm.shader = load(BACKDROP_LEAF_SHADER)
					lm.set_shader_parameter("tex", mat.albedo_texture)
					made[key] = lm
				(mi as MeshInstance3D).set_surface_override_material(i, made[key])
			elif key.begins_with("horizon_land") or key == "horizon_trees":
				# the horizon's land (tools/grounds/backdrop/horizon): lit at its corners, 47 m to 2 km apart (a light
				# worked out per pixel over that much of the screen cost a phone's GPU about a third more, for a shade
				# no one can tell from this), and never shadowed (per corner, the towers' shadows smeared over km)
				if not made.has(key):
					var hm := ShaderMaterial.new()
					hm.shader = _horizon_land_shader()
					hm.set_shader_parameter("tex", mat.albedo_texture)
					hm.set_shader_parameter("has_tex", mat.albedo_texture != null)
					made[key] = hm
				(mi as MeshInstance3D).set_surface_override_material(i, made[key])
			elif key == "city_towers":
				# the horizon's far city (tools/grounds/backdrop/horizon): the ring's own towers' look, its vertex
				# colours written as _add_towers writes them (sRGB, alpha the wall: 1 glass, 0.5 windows, 0 plain)
				if not made.has(key):
					var tm := ShaderMaterial.new()
					tm.shader = _tower_shader()
					tm.set_shader_parameter("tint", Color.WHITE)
					tm.set_shader_parameter("far_lights", far_lights)
					made[key] = tm
				(mi as MeshInstance3D).set_surface_override_material(i, made[key])
			elif key == "adl_ranges":   # Adelaide's plain and the Mount Lofty Ranges
				if not made.has(key):
					var rm := ShaderMaterial.new()
					rm.shader = Shader.new()
					rm.shader.code = RANGES_SHADER
					if DARK_HILLS.has(plain.get_base_dir().get_file()):
						rm.set_shader_parameter("dark_near", 200.0)
						rm.set_shader_parameter("dark_far", 1200.0)
					made[key] = rm
				(mi as MeshInstance3D).set_surface_override_material(i, made[key])
			elif key.begins_with("facade_") or key.begins_with("roof_"):
				if not made.has(key):
					var sm := ShaderMaterial.new()
					sm.shader = load(BACKDROP_SHADER)
					sm.set_shader_parameter("tex", mat.albedo_texture)
					made[key] = sm
				(mi as MeshInstance3D).set_surface_override_material(i, made[key])
			else:
				# Tinted only where the mesh carries colours: a modelled part (York Park's neighbours)
				# has none, and the tint would read whatever the missing array left behind.
				mat.vertex_color_use_as_albedo = (mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR) != 0
				if key.begins_with("headstone"):   # each stone is one face, seen from both sides
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				mat.disable_receive_shadows = true   # past the shadow map's reach it reads blue-grey
				if mat.roughness >= 0.7:
					# matte ground (grass, paving, roads, roofs of far blocks): seen at a low angle its sky
					# reflection painted whole suburbs water-blue, so it reflects next to nothing
					mat.metallic_specular = 0.0
					mat.roughness = 1.0
				if key.begins_with("tree_") and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
					# leaf cards (Cazaly's palms and figs): their vertex colours were written for Blender's
					# light and draw near-black here, so the pale leaf texture takes a plain foliage green
					mat.vertex_color_use_as_albedo = false
					mat.albedo_color = Color(0.5, 0.6, 0.4)


## True when ground slug has backdrop files.
static func has_backdrop(slug: String, base := "") -> bool:
	return not files(slug + "_backdrop", base if base != "" else DIR + slug + "/").is_empty()


## Every seat in the model's own metres (seats_*.bin), for the crowd to sit on (Oval3DCrowd).
static func seat_transforms(slug: String, base := "") -> Array:
	var dir := base if base != "" else DIR + slug + "/"
	var seats := []
	if not DirAccess.dir_exists_absolute(dir):
		return seats
	for f in DirAccess.get_files_at(dir):
		if not (f.begins_with("seats_") and f.ends_with(".bin")):
			continue
		var buf := FileAccess.get_file_as_bytes(dir + f).to_float32_array()
		for i in range(0, buf.size() - 11, 12):
			seats.append(Transform3D(Basis(Vector3(buf[i], buf[i + 4], buf[i + 8]),
					Vector3(buf[i + 1], buf[i + 5], buf[i + 9]), Vector3(buf[i + 2], buf[i + 6], buf[i + 10])),
					Vector3(buf[i + 3], buf[i + 7], buf[i + 11])))
	return seats


## The seat's points (seat_tmpl.bin, else the first seat_tmpl_<colour>.bin): where a supporter sits.
static func seat_points(slug: String, base := "") -> PackedVector3Array:
	var dir := base if base != "" else DIR + slug + "/"
	var path := dir + "seat_tmpl.bin"
	if not FileAccess.file_exists(path):
		path = ""
		for f in DirAccess.get_files_at(dir):
			if f.begins_with("seat_tmpl_") and f.ends_with(".bin"):
				path = dir + f
				break
	var pts := PackedVector3Array()
	if path == "":
		return pts
	var tmpl := FileAccess.get_file_as_bytes(path).to_float32_array()
	for i in range(0, tmpl.size() - 2, 3):
		pts.append(Vector3(tmpl[i], tmpl[i + 1], tmpl[i + 2]))
	return pts


## A seat (or leg) mesh from the float32 triangles in the file at path.
static func _seat_mesh(path: String) -> Mesh:
	var tmpl := FileAccess.get_file_as_bytes(path).to_float32_array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tmpl.size() - 8, 9):
		var a := Vector3(tmpl[i], tmpl[i + 1], tmpl[i + 2])
		var b := Vector3(tmpl[i + 3], tmpl[i + 4], tmpl[i + 5])
		var c := Vector3(tmpl[i + 6], tmpl[i + 7], tmpl[i + 8])
		# (G3FAR) three equal points are a marker for whoever reads the file's points (seat_points: the crowd's
		# sitting spot, the seat check's test spot). It has no area and draws nothing, so it is left out of the mesh
		# (the MCG's shared chair carries 62: 3 million triangles round the ground sent to draw nothing).
		if a == b and b == c:
			continue
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
	st.generate_normals()
	return st.commit()


## True when a seat mesh is an open sheet rather than a closed solid: a closed one's faces,
## weighted by area, point every way and cancel out; a sheet's mostly point one way.
static func _is_sheet(seat: Mesh) -> bool:
	var f := seat.get_faces()
	var sum := Vector3.ZERO
	var area := 0.0
	for i in range(0, f.size() - 2, 3):
		var n := (f[i + 1] - f[i]).cross(f[i + 2] - f[i])
		sum += n
		area += n.length()
	return area > 0.0 and sum.length() > 0.3 * area


## Adds the folder's seats to root: each colour's seats drawn as its template many times (its own template when
## there is one; far rows too at a SEAT_FAR ground), then the legs the same way.
static func _add_seats(root: Node3D, dir: String, mid: Vector2) -> void:
	var shared: Mesh = null
	if FileAccess.file_exists(dir + "seat_tmpl.bin"):
		shared = _seat_mesh(dir + "seat_tmpl.bin")
	for f in DirAccess.get_files_at(dir):
		if not (f.begins_with("seats_") and f.ends_with(".bin")):
			continue
		var colour := f.get_basename().trim_prefix("seats_")
		var seat := shared
		if FileAccess.file_exists(dir + "seat_tmpl_%s.bin" % colour):
			seat = _seat_mesh(dir + "seat_tmpl_%s.bin" % colour)
		if seat == null:
			continue
		var own_tmpl := "seat_tmpl_%s.bin" % colour
		_instances(root, seat, dir + f, colour, mid, null,
				_far_seat(dir, own_tmpl if FileAccess.file_exists(dir + own_tmpl) else "seat_tmpl.bin"))
		if SEAT_FAR.has(dir.get_base_dir().get_file()):
			_instances(root, _seat_far_mesh(), dir + f, colour, mid, _seat_far_material(colour))
	if FileAccess.file_exists(dir + "leg_tmpl.bin"):
		var leg := _seat_mesh(dir + "leg_tmpl.bin")
		var leg_far := _far_seat(dir, "leg_tmpl.bin")
		for f in DirAccess.get_files_at(dir):
			if f.begins_with("legs_") and f.ends_with(".bin"):
				_instances(root, leg, dir + f, f.get_basename().trim_prefix("legs_"), mid, null, leg_far)


## The far template of a seat (or leg) template at a SEAT_NEAR_TO ground (far_<template>.bin), or null: the
## template is then drawn at every distance.
static func _far_seat(dir: String, tmpl: String) -> Mesh:
	if not SEAT_NEAR_TO.has(dir.get_base_dir().get_file()) or not FileAccess.file_exists(dir + "far_" + tmpl):
		return null
	return _seat_mesh(dir + "far_" + tmpl)


## Batches of `mesh` at every transform in the .bin at `path`, flat in SEAT_COLOURS[colour], added
## to `root`: one batch a slice of the bowl (SEAT_SECTORS round it, by bearing from `mid`), so the
## camera draws only the slices in its view, not every seat in the ground. With `lod` (SEAT_NEAR_TO) each slice has a
## second batch of the same seats in that mesh, drawn in the first one's place past SEAT_NEAR_TO m.
static func _instances(root: Node3D, mesh: Mesh, path: String, colour: String, mid: Vector2,
		far: Material = null, lod: Mesh = null) -> void:
	var buf := FileAccess.get_file_as_bytes(path).to_float32_array()
	var ground := path.get_base_dir().get_file()
	var mat: Material = far
	if mat == null:
		var sm := StandardMaterial3D.new()
		sm.resource_name = colour   # its seat colour's name (FULL_FIX)
		sm.albedo_color = SEAT_COLOURS.get(colour, Color.GRAY)
		# A seat drawn as one open sheet (the ground kit's moulded shell, wound the other way to
		# Godot's front face) is seen from both sides; a closed seat keeps back faces culled.
		if _is_sheet(mesh):
			sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat = sm
		if SEAT_FAR.has(ground):
			# the shells give way to the far rows (_seat_far_material) seat by seat (seat_near.gdshader)
			var nm := ShaderMaterial.new()
			nm.shader = load(SEAT_NEAR_SHADER)
			nm.set_shader_parameter("albedo", sm.albedo_color)
			nm.set_shader_parameter("fade_from", SEAT_FAR_FROM)
			nm.set_shader_parameter("fade_to", SEAT_FAR_TO)
			mat = nm
	var per := []
	for i in range(SEAT_SECTORS):
		per.append(PackedFloat32Array())
	for i in range(0, buf.size() - 11, 12):
		var th := fposmod(atan2(buf[i + 11] - mid.y, buf[i + 3] - mid.x), TAU)
		var k := int(th / TAU * SEAT_SECTORS) % SEAT_SECTORS
		per[k].append_array(buf.slice(i, i + 12))
	for k in range(SEAT_SECTORS):
		if per[k].is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = per[k].size() / 12
		mm.buffer = per[k]
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d" % [path.get_file().get_basename(), k]
		mi.multimesh = mm
		mi.material_override = mat
		if far != null:
			mi.name += "_far"
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			continue
		mi.set_meta("seats", true)
		# Grounds whose rows read striped when every seat throws its own shadow on the tread behind it
		# (a dark band a row, aliased into moire from the broadcast camera): their seats cast none.
		if SEATS_NO_SHADOW.has(ground):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if lod != null:
			# the slice's far chairs: the same seats, material and shadows; one of the two batches is drawn, by distance
			var to: float = SEAT_NEAR_TO[ground]
			mi.visibility_range_end = to
			var mm_far := MultiMesh.new()
			mm_far.transform_format = MultiMesh.TRANSFORM_3D
			mm_far.mesh = lod
			mm_far.instance_count = mm.instance_count
			mm_far.buffer = per[k]
			var mi_far := MultiMeshInstance3D.new()
			mi_far.name = "far_" + str(mi.name)   # not a "seats_" name: a count of seats by name counts each once
			mi_far.multimesh = mm_far
			mi_far.material_override = mat
			mi_far.visibility_range_begin = to
			mi_far.set_meta("seats", true)
			mi_far.set_meta("seats_lod", true)
			mi_far.cast_shadow = mi.cast_shadow
			root.add_child(mi_far)


## The far rows: past SEAT_FAR_FROM m a seat shell is under a few pixels and its 6 cm gaps and its rows
## alias into speckle and moire (PC seat checks, Bellerive 2026-11-23). There each seat is one quad the
## full 0.52 m width (on a 0.5 m pitch, so a row's quads meet edge to edge), from the top of its back
## to the front of its tread (a 0.9 m row rising 0.4 m), painted as the shell looks from the field:
## back and pan, the gaps either side, a strip of tread and the riser's shadow line under it. The
## texture's mipmaps average the gaps and the row lines away as the seat shrinks, as a photo of a
## stand does; seat_far.gdshader lights it as the shell's back and pan would be lit, so the far rows
## take the near shells' tone. Same transforms as the shells.
static func _seat_far_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.26
	var q := [Vector3(-w, 0.87, -0.05), Vector3(w, 0.87, -0.05), Vector3(w, 0.0, 0.6), Vector3(-w, 0.0, 0.6)]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	st.set_normal(Vector3(0.0, 0.325, 0.49).normalized())   # the back's and the pan's normals, mixed as lit
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uv[i])
		st.add_vertex(q[i])
	return st.commit()


## The far rows' material for a seat colour: a small painted tile of the seat, the gap between seats and the
## row's edge, faded in between SEAT_FAR_FROM and SEAT_FAR_TO.
static func _seat_far_material(colour: String) -> ShaderMaterial:
	var c: Color = SEAT_COLOURS.get(colour, Color.GRAY)
	var tread := Color8(198, 200, 198)       # the stepped rows' concrete (tools/grounds/bellerive/model/paint.py)
	var gap := tread.darkened(0.35)          # between two seats: the concrete behind, in their shade
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in range(64):
		for x in range(64):
			var u := (x + 0.5) / 64.0
			var v := (y + 0.5) / 64.0
			var p := c
			if v > 0.9:
				p = tread.darkened(0.7)      # the riser's shadow line: the row's edge, bold enough to
			elif v > 0.8:                    # stay a line in the far mips (PC check r5: a flat sheet)
				p = tread.darkened(0.45)
			elif u < 0.06 or u > 0.94:
				p = gap
			img.set_pixel(x, y, p)
	img.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = load(SEAT_FAR_SHADER)
	mat.set_shader_parameter("tex", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("fade_from", SEAT_FAR_FROM)
	mat.set_shader_parameter("fade_to", SEAT_FAR_TO)
	return mat


## One PARTS entry: its mesh added to the model, the nodes it replaces taken out.
static func _add_part(model: Node, dir: String, part: Dictionary) -> void:
	if not FileAccess.file_exists(dir + str(part["mesh"])):
		return
	for n: String in part.get("hide", []):
		var old := model.find_child(n, true, false)
		if old != null:
			old.get_parent().remove_child(old)
			old.queue_free()
	var buf := FileAccess.get_file_as_bytes(dir + str(part["mesh"])).to_float32_array()
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	# Godot fronts a triangle wound clockwise; the tools write them either way, with the normal.
	for t in range(0, buf.size() - 26, 27):
		var p := [Vector3(buf[t], buf[t + 1], buf[t + 2]), Vector3(buf[t + 9], buf[t + 10], buf[t + 11]),
				Vector3(buf[t + 18], buf[t + 19], buf[t + 20])]
		var n := Vector3(buf[t + 3], buf[t + 4], buf[t + 5])
		var order := [0, 1, 2] if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) < 0.0 else [0, 2, 1]
		for k: int in order:
			var i: int = t + k * 9
			v.append(p[k])
			nrm.append(Vector3(buf[i + 3], buf[i + 4], buf[i + 5]))
			col.append(Color(buf[i + 6], buf[i + 7], buf[i + 8]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "steel_truss"
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.6
	mat.metallic = 0.2
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = str(part.get("name", "Part"))
	mi.mesh = mesh
	model.add_child(mi)


## Glass and other see-through materials drawn with plain alpha. The glTF importer gives a blended
## material a depth pre-pass, and the mobile renderer draws such a surface black where it stands in
## shade (Manuka's glass balustrades under the stand roofs, 2026-11-22).
static func _plain_alpha(model: Node) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for i in (mesh.get_surface_count() if mesh != null else 0):
			var mat := mesh.surface_get_material(i) as BaseMaterial3D
			if mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


## Grounds whose see-through parts wait for a look before _after_film draws them (Macquarie Point: its roof's skin).
const SEE_THROUGH_HELD := ["macpoint"]


## A ground's see-through parts (glass, wire mesh, pickets) drawn after the film. The film (Oval3D's full-screen pass,
## priority MAX - 1) redraws the screen as it was copied before any see-through surface, so a blended part drawn before it
## vanished: Optus's glass band, Traeger's rails, Cazaly's fence and name signs (26 Dec 2026; the MCC's panes first, t21).
static func _after_film(root: Node3D) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var mat := mi.get_active_material(i) as BaseMaterial3D
			if mat != null and mat.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS]:
				mat.render_priority = Material.RENDER_PRIORITY_MAX


## Paving and practice wickets a model lays on the land outside the bowl, by mesh name: lit like the
## land round them (the surrounds), not like a stand. Under a stand's light and its shade they read a
## saturated blue beside sunlit grass (Bellerive's practice nets, 2026-11-22).
const OPEN_GROUND := {"bellerive": ["land_"]}


## Marks the model's meshes named in names as open ground: no shadows cast or taken, and fully rough.
static func _open_ground(model: Node, names: Array) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not names.any(func(n: String) -> bool: return str(mi.name).begins_with(n)):
			continue
		mi.set_meta("open_ground", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m != null:
				var own := m.duplicate() as BaseMaterial3D
				own.disable_receive_shadows = true
				own.roughness = 1.0
				mi.set_surface_override_material(i, own)


## Leaves are matte and let a little sun through from behind (Marvel, the person 2026-11-27:
## "the trees look too reflective, i dont like how theyre lit"): no sky sheen on their tops,
## and a crown against the sun glows a little green instead of going flat dark, as real
## foliage does.
static func _leaf_look(m: BaseMaterial3D) -> void:
	m.roughness = 1.0
	m.metallic = 0.0
	m.metallic_specular = 0.0
	m.backlight_enabled = true
	m.backlight = Color(0.16, 0.2, 0.08)


## A landmark model's leaf materials (tools/grounds/marvel/landmarks.py FOLIAGE) take the leaf look.
static func _matte_foliage(model: Node) -> void:
	var done := {}
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m == null or not (m.resource_name.ends_with("_leaf") or m.resource_name.begins_with("pine_")):
				continue
			if not done.has(m):
				var own := m.duplicate() as BaseMaterial3D
				if own.resource_name.ends_with("_leaf"):
					_leaf_look(own)
				else:
					own.roughness = 1.0
					own.metallic_specular = 0.0
				done[m] = own
			mi.set_surface_override_material(i, done[m])


## The MCG's neighbours (tools/grounds/mcg/precinct.py, suburb.py) carry their paint on their corners; a glb does not say
## so, and unsaid they drew white.
static func _painted(model: Node) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count() if mi.mesh != null else 0:
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m != null and (m.resource_name.begins_with("precinct_") or m.resource_name in ["town_paint", "town_glass", "town_far"]):
				m.vertex_color_use_as_albedo = true


## A landmark model's signs (tools/grounds/marvel/landmarks.py, materials lm_sign_*) always write their depth. Marvel's
## 2024 STADIUM letters stand 1 m out from the glass fins, yet from Stadium Square's south-east corner the software
## renderer (lavapipe, round 18f) drew the fins behind them across the letters, whatever the letters' material; with
## their depth written the fins stay behind. The PC's GPU drew them right either way.
static func _sign_depth(model: Node) -> void:
	var done := {}
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m == null or not m.resource_name.begins_with("lm_sign_"):
				continue
			if not done.has(m):
				var own := m.duplicate() as BaseMaterial3D
				own.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
				done[m] = own
			mi.set_surface_override_material(i, done[m])


## Sheets drawn from their front (normal) side only, by material: the stand shader (Oval3DTurf.light_stands) is
## double-sided, so these are marked in each mesh's "faces" meta (3: front face only, its shadow from both). The MCG's
## clear band: its top (roof_mint, every normal up) seen from above as before, nothing from below, where the sky shows
## through the clear sheet's underside (roof_soffit_c, see MATERIAL_FIX).
## (22 Dec) nth_glass: the glazed strip under the north roof's edge, for the outside only (north_wall.py).
## (27 Dec) acc_soffit: the bright underside 0.26 m below Accor's roof sheet, from below only (from high up it came through the sheet in white hatching).
const FRONT_ONLY := {"mcg": ["roof_mint", "nth_glass"], "accor": ["acc_soffit"]}
## Steel that throws no sun shadow (faces 4): the MCG's white steel standing 56-61 m up behind the roof's front edge
## (ray cast from the match camera, 30 May 15:15) cut the sun passing over that edge into a few big diagonal bars across
## open sun. The real shadow (Commons "2024 Essendon v Hawthorn", 16 Mar 2024 16:19) is a deep solid one with a fine
## grid along its sunward edge, so solid-only is the closer of the two (43fdc94f 15 Dec 12:05; the grid is later).
const NO_SHADOW := {"mcg": ["steel_white", "mast_grey"]}
## Meshes kept at full detail however far the camera is: Adelaide Oval's white shells carry a net of steel tubes 0.2 m under
## a thin skin, and in the engine's coarser far copies (the import's LODs) that steel stood up through the skin as bright patches.
const FULL_DETAIL := {"adelaide": "ao_*_roof*"}
## The dark bezel drawn round a big screen's lit picture, a share of its width (Oval3DScreens._Face.BEZEL where a ground
## sets none). 0 at the MCG: its LED face is built to R2's lit area (25.24 m) inside the housing's own dark frame, so a
## bezel drawn inside it as well made the lit picture small (R2: 979 v the photo's 1037 px across, ~10% short in height;
## 07 alike) (43fdc94f 15 Dec 19:29 #2).
const SCREEN_BEZEL := {"mcg": 0.0}


static func _front_only(model: Node, names: Array, mode := 3) -> void:   # mode 4: NO_SHADOW
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var faces: Dictionary = mi.get_meta("faces", {})
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m != null and m.resource_name in names:
				faces[m.resource_name] = mode
		if not faces.is_empty():
			mi.set_meta("faces", faces)

## A multiply (BLEND_MODE_MUL) material's colour for the renderer in use. Cause: the Mobile renderer stores the picture
## at half its light (its luminance multiplier, 0.5, so a 10-bit target has headroom) and a surface's own output is
## halved with it, so a multiply there scales what is behind by half its colour: the MCG's clear band read 0.29 of the
## sky on Mobile and 0.58 on Forward+ in the same frame (film hidden), for a sheet of 0.546. Doubled in linear light on
## Mobile; Forward+ and Compatibility (web) store full light and are unchanged. Another rendering method warns, so a
## renderer change is seen rather than silently drawing the band at half or double.
static func mul_colour(c: Color) -> Color:
	match RenderingServer.get_current_rendering_method():
		"forward_plus", "gl_compatibility", "dummy":
			return c
		"mobile":
			var l := c.srgb_to_linear()
			return Color(l.r * 2.0, l.g * 2.0, l.b * 2.0, l.a).linear_to_srgb()
	push_warning("mul_colour: rendering method %s not measured; multiply colour left as is" % RenderingServer.get_current_rendering_method())
	return c


## MATERIAL_FIX: each named material on `model` gets its own copy with the listed values.
static func _fix_materials(model: Node, fixes: Dictionary) -> void:
	var done := {}
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as StandardMaterial3D
			if m == null or not fixes.has(m.resource_name):
				continue
			if not done.has(m):
				var own := m.duplicate() as StandardMaterial3D
				var f: Dictionary = fixes[m.resource_name]
				for k: String in f:
					own.set(k, f[k])
				if own.blend_mode == BaseMaterial3D.BLEND_MODE_MUL:
					own.albedo_color = mul_colour(own.albedo_color)
				done[m] = own
			mi.set_surface_override_material(i, done[m])


## Every material on `model` paints with its vertex colours (linear, as glTF stores them).
static func _paint_vertex_colours(model: Node) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as BaseMaterial3D
			if mat != null:
				mat.vertex_color_use_as_albedo = true
