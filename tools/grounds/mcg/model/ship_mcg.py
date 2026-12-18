# The MCG model as the game ships it (assets/grounds/mcg/mcg.glb): build.py's model without the seats mesh (the game
# draws the seats from seat_tmpl.bin / seats_*.bin), every texture at most 512 px on its long side (the MCC's long
# strips: at most a 512 square's area, the concourse's back wall 720's), WebP in the GLB.
# blender -b --python tools/grounds/mcg/model/ship_mcg.py -- out_dir
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
import build
build.build_all()
argv = sys.argv[sys.argv.index('--') + 1:]; out = argv[0]; os.makedirs(out, exist_ok=True)
for ob in [o for o in bpy.data.objects if o.name == 'seats']:
    bpy.data.objects.remove(ob, do_unlink=True)
for im in bpy.data.images:
    w, h = im.size
    cap = 720 if im.name.startswith(('mcc_conc', 'mcc_lounge', 'mcc_glaze')) else 512  # (w3 glass) the glass's room too  # the concourse wall's 48 px a metre, as painted: its badge,
    # exit sign and door frames are a few texels (at 512's area they drew at 35, blurred)
    strip = im.name.startswith(('mcc_', 'sign_', 'sw_board', 'oly_suite', 'box_slab'))  # (16 Dec F16) the slab's signs: 3600 x 64 ships whole  # (16 Dec F05) the board row's and the
    # suites' marks too (sw_board 1971 x 99 shipped at 512 x 26, a board 11 texels tall). (16 Dec F01) the long name signs too: sign_mcc's
    # 4792 x 184 shipped at 512 x 20 (a letter 20 texels), his "the MELBOURNE CRICKET CLUB text is blurry"
    if strip and w * h > cap * cap:  # the MCC's long strips (its concourse's 60 m back wall, the
        # glass's 12 m bays): the same memory as a square, spent along the strip (512 wide left a 0.5 m shopfront
        # 4 texels, a blur, t11)
        k = (cap * cap / (w * h)) ** 0.5; im.scale(max(1, round(w * k)), max(1, round(h * k)))
    elif not strip and max(w, h) > 512:
        k = 512.0 / max(w, h); im.scale(max(1, round(w * k)), max(1, round(h * k)))
bpy.ops.export_scene.gltf(filepath=os.path.join(out, 'mcg.glb'), export_format='GLB', export_image_format='WEBP', export_image_quality=100,  # (17 Dec A5, fec7e660) 100 = lossless WebP: 75 blotched every flat painted tile
                          use_selection=False, export_cameras=False, export_lights=False)
print('shipped', os.path.join(out, 'mcg.glb'))
