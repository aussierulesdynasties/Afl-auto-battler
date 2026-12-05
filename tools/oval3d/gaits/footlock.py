"""Lock the planted feet of in-place loops in a retarget .blend (NLA strips per clip on the rig).

While a foot is down (its ball bone within DOWN of its lowest in the loop), its ball is held at the
contact point carried on at the loop's ground speed (median ball velocity while down), and lifted or
lowered so the foot's lowest point (its skin, toe or heel) is on the turf, never in it (director
2026-12-03, "IK lifts the foot": the knee bends, the hips keep the take's rise and fall; refined over
HEIGHT_PASSES, as the foot turns with the shin); the correction fades out over FADE frames after lift.
Done with an IK target on each calf (chain 2), baked to keys.

One-off moves (starts, stops, turns; retarget_bvh.py `:move`) travel along their own ground path,
read from IN.moves.json beside IN.blend: there a planted ball is held where it landed on the turf
while the man moves along the path (director 2026-12-04, "Foot-lock them"), not carried at a
loop's speed, and nothing wraps; a move's foot counts as down only while it is also under STILL m/s
over the turf (a stop's swinging foot passes low).

  python footlock.py -- IN.blend OUT.blend NAME [NAME ...]

The sprint and the Mobility gaits (assets/oval3d/sprint_clips.glb and mobility_clips.glb, kept
private: MoCap Online Mobility 27B Pro, no raw files, docs/EPIC_ASSETS.md) are rebuilt from the pack's
Root_Motion FBX (30 fps; Run_F_Loop is 17 frames a loop, Walk_F/Walk_B 36, Jog_F/Jog_B 24,
Stand_Relaxed_Idle 123), run from the folder holding them (a drive's colon breaks NAME=PATH:START:FRAMES):

  GAIT_FPS=60 python retarget_bvh.py -- sprint60.blend sprint=MOB1_Run_F_Loop.fbx:0:17:avg:joints
  python footlock.py -- sprint60.blend sprint60_lock.blend sprint
  python ../injury/bake_injury_glb.py -- sprint60_lock.blend assets/oval3d/sprint_clips.glb sprint

  python retarget_bvh.py -- mob.blend walk=MOB1_Walk_F_Loop.fbx:0:36:avg:joints backstep=MOB1_Walk_B_Loop.fbx:0:36:avg:joints
      backpedal=MOB1_Jog_B_Loop.fbx:0:24:avg:joints jog=MOB1_Jog_F_Loop.fbx:0:24:avg:joints idle=MOB1_Stand_Relaxed_Idle.fbx:0:123:avg:joints
  python footlock.py -- mob.blend mob_lock.blend walk backstep backpedal jog
  python ../injury/bake_injury_glb.py -- mob_lock.blend assets/oval3d/mobility_clips.glb walk backstep backpedal jog idle

  The one-off moves (assets/oval3d/moves_clips.glb + moves_clips.moves.json, private as above), one
  NAME=FBX:START:FRAMES:joints:move per line of moves_jobs.txt; BAKE_SLIDE=1 so each clip's keys line
  up one to one with its path:

  python retarget_bvh.py -- moves.blend $(cat moves_jobs.txt)
  python footlock.py -- moves.blend moves_lock.blend $(sed 's/=.*//' moves_jobs.txt)
  BAKE_SLIDE=1 python ../injury/bake_injury_glb.py -- moves_lock.blend assets/oval3d/moves_clips.glb $(sed 's/=.*//' moves_jobs.txt)
  cp moves.moves.json assets/oval3d/moves_clips.moves.json

  tools/epic_assets.sh publish "why" assets/oval3d/sprint_clips.glb assets/oval3d/mobility_clips.glb

(each run with a Python that has Blender's bpy module). It prints a LOCK line:
the clip's ground speed, the worst correction and the slip left.
"""
import sys, math
import bpy
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
src, out, names = argv[0], argv[1], argv[2:]
bpy.ops.wm.open_mainfile(filepath=src)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
sc = bpy.context.scene
DOWN = 0.045
FADE = 3
STILL = 0.5   # m/s over the turf: a move's foot faster than this is swinging, not planted
import json, os
_mj = os.path.splitext(src)[0] + ".moves.json"
MOVES = json.load(open(_mj)) if os.path.exists(_mj) else {}
HEIGHT_PASSES = 4
body = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
# the skin of each foot: vertices weighted mostly to its foot or ball bone
FOOT_SKIN = {}
for _s in "lr":
    gi = {body.vertex_groups[n].index for n in ("foot_" + _s, "ball_" + _s) if n in body.vertex_groups}
    FOOT_SKIN[_s] = [v.index for v in body.data.vertices if sum(g.weight for g in v.groups if g.group in gi) > 0.5]

def wpos(bone):
    return rig.matrix_world @ rig.pose.bones[bone].head

for name in names:
    act = bpy.data.actions[name]
    ad = rig.animation_data
    for tr in ad.nla_tracks:
        tr.mute = True
    ad.action = act
    f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
    frames = list(range(f0, f1 + 1))
    n = len(frames)
    ball = {s: [] for s in "lr"}
    ank = {s: [] for s in "lr"}
    for f in frames:
        sc.frame_set(f)
        for s in "lr":
            ball[s].append(wpos("ball_" + s).copy()); ank[s].append(wpos("foot_" + s).copy())
    move = MOVES.get(name)
    if move:
        # where he stands on the turf each frame: Blender (-right, -ahead), turned by his facing
        assert len(move["path"]) == n, (name, len(move["path"]), n)
        place = [(Vector((-q[1], -q[0], 0.0)), q[2]) for q in move["path"]]
        to_turf = lambda k, v: place[k][0] + Matrix.Rotation(place[k][1], 3, "Z") @ v
        from_turf = lambda k, v: Matrix.Rotation(-place[k][1], 3, "Z") @ (v - place[k][0])
    # contact per foot and the loop's ground speed (median ball velocity while down)
    lo = {s: min(p.z for p in ball[s]) for s in "lr"}
    down = {s: [ball[s][k].z < lo[s] + DOWN for k in range(n)] for s in "lr"}
    if move:
        # a move's foot is planted only when low AND nearly still on the turf (under STILL m/s): in a stop
        # the swinging foot passes within DOWN of the turf and must not be pinned (director 2026-12-04,
        # "Yes, low and still"; the loops keep the height test alone)
        tb = {s: [to_turf(k, ball[s][k]) for k in range(n)] for s in "lr"}
        def turf_speed(s, k):
            a, b = max(k - 1, 0), min(k + 1, n - 1)
            d = tb[s][b] - tb[s][a]
            return Vector((d.x, d.y)).length / max(1, b - a) * sc.render.fps
        down = {s: [down[s][k] and turf_speed(s, k) < STILL for k in range(n)] for s in "lr"}
    vs = []
    for s in "lr":
        for k in range(n):
            if down[s][k] and down[s][(k + 1) % n]:
                d = ball[s][(k + 1) % n] - ball[s][k]
                vs.append(Vector((d.x, d.y, 0)))
    if move or not vs:
        vel = Vector()
    else:
        vx = sorted(v.x for v in vs)[len(vs) // 2]; vy = sorted(v.y for v in vs)[len(vs) // 2]
        vel = Vector((vx, vy, 0))   # per frame
    # target corrections (horizontal) per foot per frame; loop wraps
    corr = {s: [Vector()] * n for s in "lr"}
    worst_before = 0.0
    for s in "lr":
        k = 0
        # start at a frame where foot is up so contact runs are whole (wrapping)
        start = 0 if move else next((k for k in range(n) if not down[s][k]), 0)
        order = [(start + j) % n for j in range(n)]
        run = None
        last = Vector()
        since = 99
        for k in order:
            if down[s][k]:
                if run is None:
                    run = (k, to_turf(k, ball[s][k]) if move else ball[s][k].copy())
                k0, p0 = run
                steps = (k - k0) % n
                want = from_turf(k, p0) if move else p0 + vel * steps
                d = want - ball[s][k]
                d.z = 0
                worst_before = max(worst_before, d.length)
                corr[s][k] = d
                last = d; since = 0
            else:
                run = None
                since += 1
                w = max(0.0, 1.0 - since / FADE)
                corr[s][k] = last * w
    # IK targets
    targets = {}
    for s in "lr":
        e = bpy.data.objects.new("lock_" + s, None)
        sc.collection.objects.link(e)
        pb = rig.pose.bones["calf_" + s]
        c = pb.constraints.new("IK")
        c.target = e
        c.chain_count = 2
        c.use_stretch = False
        targets[s] = (e, c)

    def key_targets():
        for s in "lr":
            e = targets[s][0]
            if e.animation_data:
                e.animation_data_clear()
            for i, f in enumerate(frames):
                e.location = ank[s][i] + corr[s][i]
                e.keyframe_insert("location", frame=f)

    def foot_low():
        low = {s: [] for s in "lr"}
        dg = bpy.context.evaluated_depsgraph_get()
        for f in frames:
            sc.frame_set(f)
            ev = body.evaluated_get(dg); m = ev.to_mesh()
            for s in "lr":
                low[s].append(min((ev.matrix_world @ m.vertices[i].co).z for i in FOOT_SKIN[s]))
            ev.to_mesh_clear()
        return low

    # height: while down, the foot's lowest point onto the turf (z 0); faded after lift as above
    for _ in range(HEIGHT_PASSES):
        key_targets()
        low = foot_low()
        for s in "lr":
            start = 0 if move else next((k for k in range(n) if not down[s][k]), 0)
            lastz, since = 0.0, 99
            for k in [(start + j) % n for j in range(n)]:
                if down[s][k]:
                    lastz = corr[s][k].z - low[s][k]; since = 0
                    corr[s][k] = Vector((corr[s][k].x, corr[s][k].y, lastz))
                else:
                    since += 1
                    corr[s][k] = Vector((corr[s][k].x, corr[s][k].y, lastz * max(0.0, 1.0 - since / FADE)))
    key_targets()
    low = foot_low()
    off = [abs(low[s][k]) for s in "lr" for k in range(n) if down[s][k]]
    sunk = min(min(low[s]) for s in "lr")
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="POSE")
    for b in rig.pose.bones:
        b.select = b.name in ("thigh_l", "calf_l", "thigh_r", "calf_r")
    bpy.ops.nla.bake(frame_start=f0, frame_end=f1, only_selected=True, visual_keying=True,
                     clear_constraints=True, use_current_action=True, bake_types={"POSE"})
    bpy.ops.object.mode_set(mode="OBJECT")
    for s in "lr":
        bpy.data.objects.remove(targets[s][0], do_unlink=True)
    # measure after
    ad.action = act
    worst_after = 0.0; med = []
    for s in "lr":
        bl = []
        for k, f in enumerate(frames):
            sc.frame_set(f); bl.append(to_turf(k, wpos("ball_" + s)) if move else wpos("ball_" + s).copy())
        for k in range(n - 1):
            if down[s][k] and down[s][k + 1]:
                d = (bl[k + 1] - bl[k]) - vel
                d.z = 0
                med.append(d.length)
    med.sort()
    print(f"LOCK {name}: frames {n}, ground speed {vel.length * sc.render.fps:.2f} m/s, worst fix {worst_before*100:.1f} cm, after: per-frame slip median {med[len(med)//2]*100:.2f} cm max {med[-1]*100:.2f} cm, planted foot's lowest point off the turf max {max(off)*100:.2f} cm, lowest foot point in the loop {sunk*100:+.2f} cm (before bake)")
    ad.action = None
    for tr in ad.nla_tracks:
        tr.mute = False
bpy.ops.wm.save_as_mainfile(filepath=out)
