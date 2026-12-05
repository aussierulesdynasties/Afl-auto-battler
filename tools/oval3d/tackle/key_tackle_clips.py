"""A tackle pair keyed by hand from real tackle 4 (director 2026-12-05, "Copy real tackle 4").

    blender -b --python key_tackle_clips.py -- BODY.glb OUT.glb [PREVIEW_DIR]

BODY is assets/oval3d/player_average.glb (MakeHuman CC0): its skeleton and its idle. The match
draws player_mh.glb, whose 53 bones have the same names and rest turns, so the turns carry over
(Oval3D loads them turns-only, with the hips, as it does the crew's clips). OUT gets the skeleton and two clips, no mesh: tk4_tackler and tk4_tacklee,
keyed together in one space (the take's own: the tacklee starts with his hips over the origin,
both men running toward -Y, Blender's forward, glTF +Z). Godot points their tracks at each
player's skeleton by bone name, as it does the crew's clips. PREVIEW_DIR, when given, gets
renders of the pair at every frame from the game's angle, his side and in front, on a grass
plane, the tackler navy and the tacklee red.

The reference: tackle 4 of the tackle study, Fremantle #21 tackled in the 2026 Grand Final's last
quarter (25 fps broadcast, frame by frame; the times below are seconds from the hit):

  -0.16..0     the tackler runs in low, both arms reaching, about 1 m behind and a little to the
               tacklee's left; the tacklee crouched over the ball, knees nearly on the turf,
               trunk pitched about 50 degrees, hands gathering it low in front.
  0..+0.08     the hit: the tackler's chest to his back, arms round his chest; the tackler's
               front (left) foot planted, his back leg stretched far behind; the ball comes up
               to the tacklee's chest.
  +0.16..+0.24 the tackler's back knee on the turf, arms locked, trunk over the man's back; the
               tacklee on his knees, ball at his chest.
  +0.24..+0.40 the ball pops up out of his hands (the engine: SPILL_AFTER 0.4 s).
  +0.40..+0.64 the tacklee driven forward and down onto his front, arms out ahead to break the
               fall; the tackler stays over his back, his back leg trailing.
  +0.80..+1.5  settled: the tacklee flat on his front, head up; the tackler on both knees over
               his hips and back, hands on him, shins on the turf.
  +1.5..+1.7   the tacklee reaches forward along the turf.
  +1.84        the tackler starts to rise.
  +2.64        the tacklee pushes up; the tackler on hands and knees.
  +2.8..+3.3   the tacklee on hands and feet, hips high; the tackler crouched on his hands.
  +3.44        both rising.  +3.6  both standing.

Travel, contact to +1.0 s (metric grid): the tacklee's hips about 1.2 m, the tackler's about
1.9 m, along the tackler's run. Nobody leaves the ground: every frame is set so the lowest point
of each body touches the turf (the grounding pass), and the script prints how far each body's
lowest point and each planted part is from the turf at every key.

Poses are set by segment directions in the man's own heading frame (forward, his right, up),
hands and feet by two-bone reach where they must land on a point (the tackler's hands on the
tacklee's chest). The helpers are key_crew_clips.py's (same skeleton, same conventions: the
body faces -Y, his right is -X, Z up).
"""

import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
BODY, OUT = args[0], args[1]
PREVIEW = args[2] if len(args) > 2 else ""
FPS = 30
CONTACT = 0.24      # clip seconds at the hit
LENGTH = 3.9

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS


def _import():
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=BODY)
    new = [o for o in bpy.data.objects if o not in before]
    a = next(o for o in new if o.type == "ARMATURE")
    meshes = [o for o in new if o.type == "MESH" and o.find_armature() == a and len(o.data.vertices) > 1000]
    for o in new:
        if o.type == "MESH" and o not in meshes:
            o.hide_render = True
            o.hide_viewport = True
    return a, meshes


ARM_T, MESH_T = _import()
ARM_V, MESH_V = _import()
BODIES = {"tackler": (ARM_T, MESH_T), "tacklee": (ARM_V, MESH_V)}

# The idle's first frame, read once: setting it later never moves the scene's clock (the
# tackler's hands are placed on the tacklee as he is at that key, so the clock must stay there).
_idle = bpy.data.actions["idle"]
ARM_T.animation_data_create()
ARM_T.animation_data.action = _idle
scene.frame_set(int(_idle.frame_range[0]))
IDLE = {pb.name: (pb.location.copy(), pb.rotation_quaternion.copy()) for pb in ARM_T.pose.bones}
for a in (ARM_T, ARM_V):
    a.animation_data_create()
    a.animation_data.action = None
    for pb in a.pose.bones:
        pb.rotation_mode = "QUATERNION"

# The helpers work on one body at a time: use() points them at it.
arm = ARM_T
pose = arm.pose.bones
bones = arm.data.bones


def use(a):
    global arm, pose, bones
    arm, pose, bones = a, a.pose.bones, a.data.bones


UP = Vector((0, 0, 1))


def update():
    bpy.context.view_layer.update()


def set_idle(t=0.0):
    """Every bone as the idle's first frame has it."""
    for pb in pose:
        pb.location, pb.rotation_quaternion = IDLE[pb.name]
    update()


def heading(H):
    return Matrix.Rotation(math.radians(H), 3, "Z")


def hd(H, f, r, u):
    """A direction in a man's heading frame (forward, his right, up), in armature space."""
    return (heading(H) @ Vector((-r, -f, u))).normalized()


def orient(name, rot):
    """Bone `name` turned by rot (armature space) from its rest, at its head."""
    pb = pose[name]
    m = rot @ bones[name].matrix_local.to_3x3()
    pb.matrix = Matrix.Translation(pb.head.copy()) @ m.to_4x4()
    update()


def aim(name, d, H=0.0, twist=0.0):
    """Bone `name` along d: its rest turned to his heading, then the least turn to d."""
    pb = pose[name]
    rest = heading(H) @ bones[name].matrix_local.to_3x3()
    d = Vector(d).normalized()
    m = rest.col[1].normalized().rotation_difference(d).to_matrix() @ rest
    if twist:
        m = Matrix.Rotation(math.radians(twist), 3, d) @ m
    pb.matrix = Matrix.Translation(pb.head.copy()) @ m.to_4x4()
    update()


def two_bone(root, mid, end, target, pole, H):
    """Bones root and mid from root's head to target (their lengths), bent toward pole."""
    a = (bones[root].tail_local - bones[root].head_local).length
    b = (bones[mid].tail_local - bones[mid].head_local).length
    s = pose[root].head.copy()
    d = Vector(target) - s
    L = min(d.length, (a + b) * 0.9995)
    d.normalize()
    ang = math.acos(max(-1.0, min(1.0, (a * a + L * L - b * b) / (2 * a * L))))
    p = Vector(pole).normalized()
    p = p - d * p.dot(d)
    if p.length < 1e-6:
        p = UP - d * UP.dot(d)
    p.normalize()
    joint = s + (d * math.cos(ang) + p * math.sin(ang)) * a
    aim(root, joint - s, H)
    aim(mid, s + d * L - pose[mid].head, H)


def lean(H, fwd, side=0.0):
    """Tipped fwd degrees forward and side degrees toward his left, in his heading."""
    return heading(H) @ Matrix.Rotation(math.radians(fwd), 3, "X") @ Matrix.Rotation(math.radians(side), 3, "Y")


def _set(s, at_z):
    """One pose from its spec s, the hips at height at_z."""
    set_idle(0.0)
    H = s.get("H", 0.0)
    x, y = s["at"]
    pb = pose["pelvis"]
    rot = lean(H, s.get("pitch", 0.0), s.get("roll", 0.0))
    pb.matrix = Matrix.Translation(Vector((x, y, at_z))) @ (rot @ bones["pelvis"].matrix_local.to_3x3()).to_4x4()
    update()
    p0, p1 = s.get("pitch", 0.0), s.get("chest", s.get("pitch", 0.0))
    r0, r1 = s.get("roll", 0.0), s.get("side", s.get("roll", 0.0))
    tw = s.get("twist", 0.0)
    for k, b in enumerate(("spine_01", "spine_02", "spine_03")):
        w = (k + 1) / 3.0
        orient(b, heading(tw * w) @ lean(H, p0 + (p1 - p0) * w, r0 + (r1 - r0) * w))
    hp = s.get("headp", p1 * 0.6)
    orient("neck_01", heading(tw) @ lean(H, (p1 + hp) * 0.5, r1 * 0.5))
    orient("head", heading(tw + s.get("look", 0.0)) @ lean(H, hp))
    for side in ("l", "r"):
        g = s["legs"][side]
        if g[0] == "d":
            aim("thigh_" + side, hd(H, *g[1]), H)
            aim("calf_" + side, hd(H, *g[2]), H)
        else:
            two_bone("thigh_" + side, "calf_" + side, None, g[1], hd(H, *g[2]), H)
        aim("foot_" + side, hd(H, *g[-2]), H)
        aim("ball_" + side, hd(H, *g[-1]), H)
    for side in ("l", "r"):
        g = s["arms"].get(side)
        if g is None:
            continue
        HA = H + tw
        if g[0] == "d":
            aim("upperarm_" + side, hd(HA, *g[1]), HA)
            aim("lowerarm_" + side, hd(HA, *g[2]), HA)
        else:
            tgt = g[1]() if callable(g[1]) else g[1]
            two_bone("upperarm_" + side, "lowerarm_" + side, None, tgt, hd(HA, *g[2]), HA)
        aim("hand_" + side, hd(HA, *g[3]), HA)


# Each body's vertices for each bone (weight over a half), for the contact numbers.
GROUPS = {}


def _groups(who):
    if who in GROUPS:
        return GROUPS[who]
    out = {}
    for o in BODIES[who][1]:
        names = {vg.index: vg.name for vg in o.vertex_groups}
        idx = {}
        for v in o.data.vertices:
            for g in v.groups:
                if g.weight > 0.5:
                    idx.setdefault(names[g.group], []).append(v.index)
        out[o.name] = {k: np.array(v) for k, v in idx.items()}
    GROUPS[who] = out
    return out


def verts(who):
    """The body's skinned vertices in world space now, per mesh."""
    dg = bpy.context.evaluated_depsgraph_get()
    out = {}
    for o in BODIES[who][1]:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        co = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        mw = np.array(o.matrix_world)
        co = co @ mw[:3, :3].T + mw[:3, 3]
        out[o.name] = co
        e.to_mesh_clear()
    return out


def low(who, group=None):
    vs = verts(who)
    if group is None:
        return min(float(c[:, 2].min()) for c in vs.values())
    gs = _groups(who)
    best = 9.0
    for name, c in vs.items():
        if group in gs[name]:
            best = min(best, float(c[gs[name][group], 2].min()))
    return best


def put(who, s):
    """Sets pose s on body who with its lowest point on the turf."""
    use(BODIES[who][0])
    z = s.get("z", 1.0)
    for _ in range(4):
        _set(s, z)
        m = low(who)
        if abs(m) < 0.002:
            break
        z -= m
    return z


# The tacklee's chest, where the tackler's arms close round it: a point in front of the middle of
# his upper back bone (spine_03), out from his chest by `out` m, and `across` m to his left (+)
# or right (-).
def _frame(bone):
    """The tacklee's bone `bone`: its head, its direction, out of his chest, and to his left
    (worked out from where he faces, -Y, not from the bone's own axes)."""
    pb = ARM_V.pose.bones[bone]
    m = ARM_V.matrix_world @ pb.matrix
    a = m.to_translation()
    y = m.to_3x3().col[1].normalized()
    fwd = Vector((0, -1, 0))
    out = (fwd - y * fwd.dot(y)).normalized()
    left = y.cross(out).normalized()
    if left.x < 0:
        left = -left
    return pb, a, y, out, left


def chest(across, out=0.2, up=0.45, bone="spine_03"):
    """A point in front of the tacklee's chest: up his upper back bone, out from it by `out` m,
    and `across` m to his left (+) or right (-)."""
    def f():
        pb, a, y, o, x = _frame(bone)
        return a + y * (pb.length * up) + o * out + x * across
    return f


def back_at(along, out=0.14, across=0.0, bone="spine_03"):
    """A point on the tacklee's back: along his bone `bone`, out from his back by `out` m."""
    def f():
        pb, a, y, o, x = _frame(bone)
        return a + y * (pb.length * along) - o * out + x * across
    return f


def turf(x, y, z=0.05):
    return Vector((x, y, z))


def on_knee(side, H=0.0, fwd=0.04, up=0.09):
    """Just above the posed man's own knee (his legs are set before his arms): a hand resting on it."""
    def f():
        return pose["calf_" + side].head + heading(H) @ Vector((0.0, -fwd, up))
    return f


def hands_on_knees(H=0.0):
    return {"l": ("ik", on_knee("l", H), (-0.4, -1, 0), (0.6, 0, -1)),
            "r": ("ik", on_knee("r", H), (-0.4, 1, 0), (0.6, 0, -1))}


# Legs and arms in (forward, his right, up) directions.
STAND_L = ("d", (0.0, 0.03, -1), (0.0, 0.03, -1), (0.9, 0, -0.45), (1, 0, 0.0))
STAND_R = ("d", (0.0, -0.03, -1), (0.0, -0.03, -1), (0.9, 0, -0.45), (1, 0, 0.0))
SHIN_DOWN = ((-1, 0, 0.02), (-0.35, 0, -1), (-1, 0, 0.0))     # calf flat behind, foot on its toes
ARM_HANG_L = ("d", (0.05, -0.15, -1), (0.25, -0.05, -1), (0.2, 0, -1))
ARM_HANG_R = ("d", (0.05, 0.15, -1), (0.25, 0.05, -1), (0.2, 0, -1))


# ---------------------------------------------------------------- the tacklee
def V(t, at, pitch, chest_, legs, arms, headp=None, z=0.6, roll=0.0, side=0.0, twist=0.0):
    s = {"at": at, "pitch": pitch, "chest": chest_, "legs": legs, "arms": arms, "z": z,
         "roll": roll, "side": side, "twist": twist}
    if headp is not None:
        s["headp"] = headp
    return (t, s)


# The ball in his hands, low in front then at his chest: both hands either side of it.
def ball_hands(c, H=0.0):
    return {"r": ("ik", c + heading(H) @ Vector((-0.11, 0.02, 0.0)), (0.2, 1.0, -0.6), (0.6, -0.2, 0.3)),
            "l": ("ik", c + heading(H) @ Vector((0.11, 0.02, 0.0)), (0.2, -1.0, -0.6), (0.6, 0.2, 0.3))}


GATHER_LEGS = {"l": ("d", (0.85, -0.12, -0.5), (-0.15, -0.05, -1), (0.9, 0, -0.45), (1, 0, 0.05)),
               "r": ("d", (0.25, 0.08, -1), (-1, 0, 0.12), (-0.4, 0, -1), (-1, 0, 0.0))}
KNEEL = {"l": ("d", (0.25, -0.12, -1), *SHIN_DOWN), "r": ("d", (0.25, 0.12, -1), *SHIN_DOWN)}
PRONE_LEGS = {"l": ("d", (-1, -0.06, -0.05), (-1, -0.04, -0.02), (-0.3, 0, -1), (-1, 0, -0.1)),
              "r": ("d", (-1, 0.06, -0.05), (-1, 0.04, -0.02), (-0.3, 0, -1), (-1, 0, -0.1))}

TACKLEE = [
    # Crouched over the ball, knees nearly down, trunk at 50, hands low in front.
    V(0.00, (0.0, 0.0), 35, 50, GATHER_LEGS, ball_hands(Vector((0.0, -0.55, 0.42))), headp=30),
    V(0.24, (0.0, -0.05), 35, 48, GATHER_LEGS, ball_hands(Vector((0.0, -0.55, 0.55))), headp=28),
    # On his knees, the ball at his chest.
    V(0.40, (0.0, -0.15), 15, 35, KNEEL, ball_hands(Vector((0.0, -0.45, 0.95))), headp=15),
    V(0.48, (0.0, -0.22), 20, 40, KNEEL, ball_hands(Vector((0.0, -0.52, 0.95))), headp=20),
    # Driven forward: the ball gone up out of his hands, arms going out ahead.
    V(0.64, (0.0, -0.45), 45, 62, KNEEL,
      {"r": ("d", (0.8, 0.2, -0.2), (0.9, 0.05, -0.3), (1, 0, -0.3)),
       "l": ("d", (0.8, -0.2, -0.2), (0.9, -0.05, -0.3), (1, 0, -0.3))}, headp=40),
    # Real 220.88-221.36: pressed low on his knees under the tackler, arms going out ahead.
    V(0.96, (0.0, -0.62), 58, 70, KNEEL,
      {"r": ("d", (0.8, 0.25, -0.45), (0.85, 0.05, -0.5), (1, 0, -0.4)),
       "l": ("d", (0.8, -0.25, -0.45), (0.85, -0.05, -0.5), (1, 0, -0.4))}, headp=48),
    # Arms out to break the fall, the hands at the turf.
    V(1.30, (0.0, -0.9), 70, 82,
      {"l": ("d", (0.0, -0.12, -1), (-1, -0.05, 0.25), (-0.3, 0, -1), (-1, 0, 0.0)),
       "r": ("d", (0.0, 0.12, -1), (-1, 0.05, 0.25), (-0.3, 0, -1), (-1, 0, 0.0))},
      {"r": ("d", (0.75, 0.3, -0.6), (0.5, 0.0, -0.85), (0.6, 0, -0.8)),
       "l": ("d", (0.75, -0.3, -0.6), (0.5, 0.0, -0.85), (0.6, 0, -0.8))}, headp=55),
    # Flat on his front, head up, forearms on the turf ahead.
    V(1.60, (0.0, -1.1), 88, 90, PRONE_LEGS,
      {"r": ("d", (0.7, 0.45, -0.55), (0.75, -0.4, -0.05), (0.9, -0.3, 0)),
       "l": ("d", (0.7, -0.45, -0.55), (0.75, 0.4, -0.05), (0.9, 0.3, 0))}, headp=62, z=0.15),
    V(1.72, (0.0, -1.22), 88, 90, PRONE_LEGS,
      {"r": ("d", (0.7, 0.45, -0.55), (0.75, -0.4, -0.05), (0.9, -0.3, 0)),
       "l": ("d", (0.7, -0.45, -0.55), (0.75, 0.4, -0.05), (0.9, 0.3, 0))}, headp=62, z=0.15),
    V(1.84, (0.0, -1.22), 88, 90, PRONE_LEGS,
      {"r": ("d", (0.7, 0.45, -0.55), (0.75, -0.4, -0.05), (0.9, -0.3, 0)),
       "l": ("d", (0.7, -0.45, -0.55), (0.75, 0.4, -0.05), (0.9, 0.3, 0))}, headp=62, z=0.15),
    # His right arm reaches forward along the turf.
    V(2.02, (0.0, -1.22), 88, 90, PRONE_LEGS,
      {"r": ("d", (1, 0.1, -0.2), (1, 0.0, -0.1), (1, 0, -0.1)),
       "l": ("d", (0.7, -0.45, -0.55), (0.75, 0.4, -0.05), (0.9, 0.3, 0))}, headp=62, z=0.15),
    V(2.40, (0.0, -1.22), 88, 90, PRONE_LEGS,
      {"r": ("d", (1, 0.1, -0.2), (1, 0.0, -0.1), (1, 0, -0.1)),
       "l": ("d", (0.7, -0.45, -0.55), (0.75, 0.4, -0.05), (0.9, 0.3, 0))}, headp=62, z=0.15),
    # Hands under the shoulders, then the push-up (arms straight, legs still down).
    V(2.64, (0.0, -1.22), 86, 88, PRONE_LEGS,
      {"r": ("d", (0.0, 0.25, -1), (0.0, 0.1, -1), (1, 0, -0.2)),
       "l": ("d", (0.0, -0.25, -1), (0.0, -0.1, -1), (1, 0, -0.2))}, headp=70, z=0.3),
    # Knees drawn up under him: on all fours, palms flat.
    V(2.88, (0.0, -1.2), 88, 92,
      {"l": ("d", (-0.1, -0.1, -1), *SHIN_DOWN), "r": ("d", (-0.1, 0.1, -1), *SHIN_DOWN)},
      {"l": ("ik", turf(0.2, -1.72, 0.07), (-1, -0.3, 0), (1, 0, -0.15)),
       "r": ("ik", turf(-0.2, -1.72, 0.07), (-1, 0.3, 0), (1, 0, -0.15))}, headp=75, z=0.6),
    V(3.12, (0.0, -1.15), 118, 128,
      {"l": ("d", (0.1, -0.1, -1), (-0.05, -0.05, -1), (0.9, 0, -0.45), (1, 0, 0)),
       "r": ("d", (0.1, 0.1, -1), (-0.05, 0.05, -1), (0.9, 0, -0.45), (1, 0, 0))},
      {"l": ("ik", turf(0.2, -1.72, 0.07), (-1, -0.3, 0), (1, 0, -0.15)),
       "r": ("ik", turf(-0.2, -1.72, 0.07), (-1, 0.3, 0), (1, 0, -0.15))}, headp=100, z=0.85),
    # Pushing up off his knees.
    V(3.36, (0.0, -1.12), 80, 88,
      {"l": ("d", (0.4, -0.1, -1), (-0.25, -0.05, -1), (0.9, 0, -0.45), (1, 0, 0)),
       "r": ("d", (0.4, 0.1, -1), (-0.25, 0.05, -1), (0.9, 0, -0.45), (1, 0, 0))},
      hands_on_knees(), headp=65, z=0.85),
    # Rising, then standing.
    V(3.60, (0.0, -1.1), 25, 30,
      {"l": ("d", (0.45, -0.05, -1), (-0.35, -0.03, -1), (0.9, 0, -0.45), (1, 0, 0)),
       "r": ("d", (0.45, 0.05, -1), (-0.35, 0.03, -1), (0.9, 0, -0.45), (1, 0, 0))},
      {"l": ARM_HANG_L, "r": ARM_HANG_R}, headp=15, z=0.85),
    V(3.84, (0.0, -1.1), 0, 2, {"l": STAND_L, "r": STAND_R}, {}, headp=0, z=1.0),
]


# ---------------------------------------------------------------- the tackler
def T(t, at, pitch, chest_, legs, arms, H=0.0, headp=None, z=0.8, roll=0.0, side=0.0, twist=0.0):
    s = {"at": at, "pitch": pitch, "chest": chest_, "legs": legs, "arms": arms, "z": z, "H": H,
         "roll": roll, "side": side, "twist": twist}
    if headp is not None:
        s["headp"] = headp
    return (t, s)


# Arms round him from behind: the hands on the front of his chest either side of the breastbone,
# the elbows out round his sides.
# Real tackle 4 comes from straight behind: both arms round his sides, the hands meeting on his chest.
WRAP = {"r": ("ik", chest(-0.10, 0.28), (0.0, 1.0, 0.1), (0.4, -1, 0)),
        "l": ("ik", chest(0.10, 0.28), (0.0, -1.0, 0.1), (0.4, 1, 0))}
# Once he pitches forward the chest is out of reach: the arms slide down round his waist.
WRAP_LOW = {"r": ("ik", chest(-0.08, 0.32, 0.9, bone="spine_01"), (0.0, 1.0, 0.1), (0.4, -1, 0)),
            "l": ("ik", chest(0.08, 0.32, 0.9, bone="spine_01"), (0.0, -1.0, 0.1), (0.4, 1, 0))}
# Letting the wrap go as he lands: the hands slide out round his sides before they come onto his back.
WRAP_OPEN = {"r": ("ik", chest(-0.26, 0.02, 0.5, bone="spine_02"), (0.0, 1.0, 0.3), (0.4, -1, -0.3)),
             "l": ("ik", chest(0.26, 0.02, 0.5, bone="spine_02"), (0.0, -1.0, 0.3), (0.4, 1, -0.3))}
# Reaching in: the hands arrive wide before they lock.
WRAP_IN = {"r": ("ik", chest(-0.14, 0.36), (0.0, 1.0, 0.1), (0.4, -1, 0)),
           "l": ("ik", chest(0.14, 0.36), (0.0, -1.0, 0.1), (0.4, 1, 0))}
# Kneeling at his left: the right hand across on the middle of his back, the left on his left hip.
HANDS_BACK = {"r": ("ik", back_at(0.5, 0.27, -0.04), (0.3, 1.0, -0.5), (1, 0, -0.2)),
              "l": ("ik", back_at(0.6, 0.26, 0.10, bone="spine_01"), (0.0, -1.0, -0.5), (1, 0, -0.2))}
KNEEL_BOTH = {"l": ("d", (0.15, -0.1, -1), *SHIN_DOWN), "r": ("d", (0.15, 0.04, -1), *SHIN_DOWN)}
CROUCH_LEGS = {"l": ("d", (0.8, -0.15, -0.6), (-0.35, -0.03, -1), (0.9, 0, -0.45), (1, 0, 0)),
               "r": ("d", (0.8, 0.15, -0.6), (-0.35, 0.03, -1), (0.9, 0, -0.45), (1, 0, 0))}
HANDS_DOWN = {"r": ("d", (0.15, 0.15, -1), (0.05, 0.05, -1), (1, 0, -0.3)),
              "l": ("d", (0.15, -0.15, -1), (0.05, -0.05, -1), (1, 0, -0.3))}

# Tackle 4: he comes from behind and to the man's LEFT; his front knee goes down beside the man's
# knees, and once the man is down he kneels beside his hips, leaning over his back.
TACKLER = [
    # Running in low, arms reaching for him; his right foot down, the left swinging through.
    T(0.00, (0.45, 1.0), 30, 38,
      {"r": ("d", (-0.15, -0.05, -1), (-0.35, 0, -1), (0.9, 0, -0.45), (1, 0, 0)),
       "l": ("d", (0.75, 0.05, -0.65), (-0.6, 0, -1), (0.6, 0, -1), (1, 0, -0.2))},
      {"r": ("d", (0.9, 0.15, -0.3), (1, 0.1, -0.1), (1, 0, -0.1)),
       "l": ("d", (0.9, -0.15, -0.3), (1, -0.1, -0.1), (1, 0, -0.1))}, H=-15, headp=20),
    # The hit (real 220.16-220.24): right behind him, chest along his back, arms round his chest;
    # the left foot planted out to his left, the right leg stretched far back.
    T(0.24, (0.04, 0.42), 40, 48,
      {"l": ("d", (0.45, -0.3, -0.85), (-0.35, -0.05, -1), (0.9, 0, -0.45), (1, 0, 0)),
       "r": ("d", (-0.55, -0.05, -0.85), (-1, 0, -0.3), (-0.3, 0, -1), (-1, 0, 0))},
      WRAP_IN, H=-5, headp=45),
    # Real 220.32-220.40: his front knee down under his hips beside the man's knees, hips as high
    # as the man's, the back leg bent behind with the shin low along the turf.
    T(0.40, (0.02, 0.38), 40, 46,
      {"l": ("d", (0.15, -0.25, -1), *SHIN_DOWN),
       "r": ("d", (-0.5, -0.05, -0.85), (-1, 0, -0.12), (-0.3, 0, -1), (-1, 0, 0))},
      WRAP, H=-5, headp=45),
    T(0.48, (0.02, 0.30), 42, 48,
      {"l": ("d", (0.15, -0.25, -1), *SHIN_DOWN),
       "r": ("d", (-0.6, -0.05, -0.8), (-1, 0, -0.2), (-0.3, 0, -1), (-1, 0, 0))},
      WRAP, H=-5, headp=45),
    # Real 220.48-220.64: driving him forward and down, the back leg pushing long behind.
    T(0.64, (0.06, 0.08), 45, 52,
      {"l": ("d", (0.15, -0.3, -1), *SHIN_DOWN),
       "r": ("d", (-0.6, -0.1, -0.75), (-1, 0, -0.3), (-0.3, 0, -1), (-1, 0, 0))},
      WRAP_LOW, H=-5, headp=50),
    T(0.76, (0.18, -0.16), 40, 48,
      {"l": ("d", (0.12, -0.25, -1), *SHIN_DOWN),
       "r": ("d", (-0.48, -0.18, -0.82), (-1, -0.05, -0.14), (-0.33, 0, -1), (-1, 0, 0))},
      WRAP_OPEN, H=-15, headp=45),
    # Real 220.80: up over him as he goes flat, front knee down at his left, trunk near upright.
    T(0.88, (0.26, -0.24), 48, 56,
      {"l": ("d", (0.1, -0.2, -1), *SHIN_DOWN),
       "r": ("d", (-0.35, -0.25, -0.9), (-1, -0.1, 0.02), (-0.35, 0, -1), (-1, 0, 0))},
      WRAP_LOW, H=-15, headp=45),
    # Real 220.88-221.36: on both knees at his left hip, chest down on his back, arms still round him.
    T(1.20, (0.33, -0.50), 55, 62, KNEEL_BOTH, WRAP_LOW, H=-20, side=-10, headp=42),
    # Real 221.52-222.00: the man flat; still on both knees over his hips, hands on his back.
    T(1.60, (0.39, -0.78), 55, 62, KNEEL_BOTH, HANDS_BACK, H=-22, side=-12, headp=40),
    T(2.00, (0.41, -0.84), 50, 58, KNEEL_BOTH, HANDS_BACK, H=-22, side=-12, headp=35),
    # Real 222.24-222.48: still low, on his knees beside the man as his left foot comes
    # through; he never stands before going to hands and knees.
    T(2.24, (0.58, -0.90), 55, 62,
      {"l": ("d", (0.9, -0.25, -0.3), (-0.1, -0.1, -1), (0.9, 0, -0.45), (1, 0, 0)),
       "r": ("d", (0.1, 0.2, -1), *SHIN_DOWN)},
      HANDS_BACK, H=-20, headp=40),
    # Off him, on hands and knees at his left.
    T(2.64, (0.82, -0.70), 75, 80,
      {"l": ("d", (0.0, -0.1, -1), *SHIN_DOWN), "r": ("d", (0.0, 0.1, -1), *SHIN_DOWN)},
      HANDS_DOWN, H=10, headp=60, z=0.6),
    # Crouched on his hands.
    T(3.04, (0.85, -0.70), 65, 75, CROUCH_LEGS, hands_on_knees(10), H=10, headp=55, z=0.55),
    T(3.30, (0.86, -0.70), 55, 65, CROUCH_LEGS, hands_on_knees(10), H=10, headp=45, z=0.55),
    # Rising, then standing.
    T(3.54, (0.88, -0.70), 20, 28,
      {"l": ("d", (0.45, -0.05, -1), (-0.35, -0.03, -1), (0.9, 0, -0.45), (1, 0, 0)),
       "r": ("d", (0.45, 0.05, -1), (-0.35, 0.03, -1), (0.9, 0, -0.45), (1, 0, 0))},
      {"l": ARM_HANG_L, "r": ARM_HANG_R}, H=10, headp=12, z=0.85),
    T(3.84, (0.88, -0.70), 0, 2, {"l": STAND_L, "r": STAND_R}, {}, H=10, headp=0, z=1.0),
]

# Which parts are meant to be on the turf at each key (printed with how far they are from it).
ON_TURF = {
    "tacklee": {0.00: ["ball_l", "calf_r"], 0.40: ["calf_l", "calf_r"], 1.60: ["spine_03", "thigh_l"],
                2.88: ["hand_l", "hand_r"], 3.04: ["hand_l", "ball_l"], 3.84: ["ball_l", "ball_r"]},
    "tackler": {0.00: ["ball_r"], 0.24: ["ball_l", "ball_r"], 0.40: ["ball_l", "calf_r"],
                1.20: ["calf_l", "calf_r"], 2.64: ["hand_l", "calf_l"], 3.04: ["hand_l", "ball_l"],
                3.84: ["ball_l", "ball_r"]},
}

# ---------------------------------------------------------------- keying
LAST_Q = {}
acts = {}


def key_now(who, act, t):
    a = BODIES[who][0]
    use(a)
    a.animation_data.action = act
    f = 1 + t * FPS
    for pb in pose:
        q = pb.rotation_quaternion.copy()
        last = LAST_Q.get((who, pb.name))
        if last is not None and q.dot(last) < 0.0:
            q.negate()
            pb.rotation_quaternion = q
        LAST_Q[(who, pb.name)] = q.copy()
        pb.keyframe_insert("rotation_quaternion", frame=f, group=pb.name)
        if pb.name in ("pelvis", "Root"):
            pb.keyframe_insert("location", frame=f, group=pb.name)


def key_all(who, keys):
    a = BODIES[who][0]
    act = bpy.data.actions.new("tk4_" + who)
    act.use_fake_user = True
    a.animation_data_create()
    acts[who] = act
    for t, s in keys:
        if who == "tackler":
            # The tacklee as he is at t, for the hands that go on him.
            ARM_V.animation_data.action = acts["tacklee"]
            scene.frame_set(int(math.floor(1 + t * FPS)), subframe=(1 + t * FPS) % 1.0)
        a.animation_data.action = None
        put(who, s)
        msg = ["low %+.3f" % low(who)]
        for g in ON_TURF[who].get(t, []):
            msg.append("%s %+.3f" % (g, low(who, g)))
        pel = a.pose.bones["pelvis"].head
        print("KEY %-7s %.2f hips (%.2f %.2f %.2f)  %s" % (who, t, pel.x, pel.y, pel.z, "  ".join(msg)))
        key_now(who, act, t)
        if who == "tackler":
            ARM_V.animation_data.action = acts["tacklee"]
        a.animation_data.action = act


key_all("tacklee", TACKLEE)
key_all("tackler", TACKLER)
ARM_T.animation_data.action = acts["tackler"]
ARM_V.animation_data.action = acts["tacklee"]
LAST = int(round(LENGTH * FPS)) + 1

# The grounding pass: every frame, each body's lowest point on the turf (the in-betweens of two
# grounded keys can dip or lift a few cm); the hips keyed at every frame.
for who in ("tacklee", "tackler"):
    a = BODIES[who][0]
    use(a)
    fixes = []
    for fr in range(1, LAST + 1):
        scene.frame_set(fr)
        m = low(who)
        pb = pose["pelvis"]
        pb.matrix = Matrix.Translation(Vector((0, 0, -m))) @ pb.matrix
        update()
        pb.keyframe_insert("location", frame=fr, group="pelvis")
        fixes.append(m)
    print("GROUND %s: in-betweens off the turf by %+.3f..%+.3f m before the pass" % (who, min(fixes), max(fixes)))

# The checks: each body's lowest point every frame (after the pass), the hips' travel, and how
# many of the two bodies' faces cross each other.
dg = bpy.context.evaluated_depsgraph_get()


def tree(who):
    dg = bpy.context.evaluated_depsgraph_get()
    vs, ps = [], []
    off = 0
    for o in BODIES[who][1]:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        mw = o.matrix_world
        vs += [mw @ v.co for v in me.vertices]
        ps += [[off + i for i in p.vertices] for p in me.polygons]
        off += len(me.vertices)
        e.to_mesh_clear()
    POLY0[who] = [p[0] for p in ps]
    return BVHTree.FromPolygons(vs, ps)


POLY0 = {}


# Each vertex's main bone, for naming where one body is inside the other.
MAIN = {}


def _main(who):
    if who in MAIN:
        return MAIN[who]
    out = []
    for o in BODIES[who][1]:
        names = {vg.index: vg.name for vg in o.vertex_groups}
        out += [names[max(v.groups, key=lambda g: g.weight).group] if len(v.groups) else "-" for v in o.data.vertices]
    MAIN[who] = out
    return out


RAYS = [Vector(v) for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]


def _in_skin(tb, p):
    votes = 0
    for r in RAYS:
        h = tb.ray_cast(p + r * 1e-4, r, 3.0)
        if h[0] is not None and h[1].dot(r) > 0.0:
            votes += 1
    return votes >= 4


def inside(a, b):
    """How deep body a's vertices are inside body b: the deepest, and the deepest per bone of a
    (over 2 cm), from the nearest face of b and its outward normal."""
    tb = tree(b)
    va = np.concatenate(list(verts(a).values()))
    names = _main(a)
    other = _main(b)
    worst = {}
    deep = 0.0
    for i in range(0, len(va), 3):
        p = Vector(va[i])
        hit = tb.find_nearest(p, 0.25)
        if hit[0] is None:
            continue
        d = (p - hit[0]).dot(hit[1])
        # The nearest face's normal alone misleads beside thin parts (a point beside a foot can be
        # nearest an edge whose face looks the other way), so a point counts as inside only when
        # most of six rays from it meet the inside of b's skin first.
        if d < -0.02 and not _in_skin(tb, p):
            d = 0.0
        if d < 0.0:
            deep = max(deep, -d)
            if -d > 0.02:
                k = names[i] + ">" + other[POLY0[b][hit[2]]]
                if -d > worst.get(k, 0.0) and os.environ.get("TK_WHERE"):
                    WHERE[k] = (tuple(round(c, 2) for c in p), tuple(round(c, 2) for c in hit[0]),
                                tuple(round(c, 2) for c in hit[1]))
                worst[k] = max(worst.get(k, 0.0), -d)
    top = sorted(worst.items(), key=lambda kv: -kv[1])[:5]
    if os.environ.get("TK_WHERE"):
        for k, _v in top[:3]:
            print("   WHERE %s vert %s face %s normal %s" % ((k,) + WHERE[k]))
    return deep, " ".join("%s %.2f" % kv for kv in top)


WHERE = {}


for fr in range(1, LAST + 1, 3):
    scene.frame_set(fr)
    pt = ARM_T.pose.bones["pelvis"].head
    pv = ARM_V.pose.bones["pelvis"].head
    d1, w1 = inside("tackler", "tacklee")
    d2, w2 = inside("tacklee", "tackler")
    print("FRAME %3d t %.2f  tackler hips (%.2f %.2f %.2f)  tacklee hips (%.2f %.2f %.2f)  tackler in him %.2f [%s]  him in tackler %.2f [%s]" % (
        fr, (fr - 1) / FPS, pt.x, pt.y, pt.z, pv.x, pv.y, pv.z, d1, w1, d2, w2))
    if os.environ.get("TK_BONES"):
        for nm, arm in (("tackler", ARM_T), ("tacklee", ARM_V)):
            s = []
            for b in ("calf_l", "foot_l", "ball_l", "calf_r", "foot_r", "hand_l", "hand_r"):
                p = arm.matrix_world @ arm.pose.bones[b].head
                s.append("%s(%.2f %.2f %.2f)" % (b, p.x, p.y, p.z))
            print("   BONES %s %s" % (nm, " ".join(s)))

if PREVIEW:
    os.makedirs(PREVIEW, exist_ok=True)
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "OBJECT"
    scene.render.resolution_x, scene.render.resolution_y = 480, 360
    for who, col in (("tackler", (0.10, 0.16, 0.55, 1)), ("tacklee", (0.75, 0.12, 0.10, 1))):
        for o in BODIES[who][1]:
            o.color = col
    bpy.ops.mesh.primitive_plane_add(size=40, location=(0, -1, 0))
    g = bpy.context.active_object
    g.color = (0.25, 0.5, 0.2, 1)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 35
    scene.collection.objects.link(cam)
    scene.camera = cam
    views = {"game": Vector((-2.6, 2.0, 2.6)), "side": Vector((-3.4, 0.0, 0.6)),
             "front": Vector((0.6, -3.4, 0.6)), "top": Vector((0.0, 0.01, 3.2)),
             "back": Vector((0.3, 3.0, 0.9)),
             # The broadcast angle of real tackle 4: behind and to the man's right, low, long lens.
             "bcast": Vector((-4.8, 2.2, 1.9))}
    only = os.environ.get("TK_VIEWS", "game,side,front").split(",")
    step = int(os.environ.get("TK_STEP", "1"))
    frames = [int(x) for x in os.environ["TK_FRAMES"].split(",")] if os.environ.get("TK_FRAMES") else range(1, LAST + 1, step)
    for fr in frames:
        scene.frame_set(fr)
        mid = (ARM_T.pose.bones["pelvis"].head + ARM_V.pose.bones["pelvis"].head) * 0.5
        mid.z = 0.6
        for v in only:
            cam.data.lens = 50 if v == "bcast" else 35
            cam.location = mid + views[v]
            cam.rotation_euler = (mid - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(PREVIEW, "%s_%03d.png" % (v, fr))
            bpy.ops.render.render(write_still=True)

# Out: one skeleton and the two clips, no mesh.
ARM_T.animation_data.action = None
ARM_V.animation_data.action = None
for o in list(bpy.data.objects):
    if o != ARM_T:
        bpy.data.objects.remove(o)
for a in list(bpy.data.actions):
    if a not in acts.values():
        bpy.data.actions.remove(a)
# Both clips play on the one skeleton: each action's slot is pointed at it (the tacklee's was
# keyed on the second body).
for a in acts.values():
    ARM_T.animation_data.action = a
    if hasattr(ARM_T.animation_data, "action_slot") and len(getattr(a, "slots", [])):
        ARM_T.animation_data.action_slot = a.slots[0]
ARM_T.animation_data.action = None
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animation_mode="ACTIONS",
                          export_force_sampling=True, export_frame_step=1)
print("WROTE", OUT)

# Read back: both clips are in the file, at their length.
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=OUT)
for a in bpy.data.actions:
    print("READBACK", a.name, "frames %.0f-%.0f" % tuple(a.frame_range))
