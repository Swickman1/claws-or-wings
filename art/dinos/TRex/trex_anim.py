"""
trex_anim.py - the T-Rex clips, keyed every frame from pose maths (one Action per clip, on the Armature "Rig").

Clips: Idle (5 s loop), Walk (3 strides), Run (5 strides), Roar (4.5 s), Bite (3 s).
Walk and Run really travel (Root moves forward) with the feet planted in world space by IK, so nothing slides.
Rotations are authored in armature axes (pitch = about +X: a forward bone's tip goes up, a tail bone's tip goes down;
yaw = about +Z: toward the animal's left) and converted into each bone's rest frame.
"""
import bpy, math
from mathutils import Vector, Matrix, Quaternion

FPS = 30
D2R = math.pi / 180
FK = ["Hips", "Spine1", "Spine2", "Neck1", "Neck2", "Head", "Jaw"] + [f"Tail{i}" for i in range(1, 7)] + \
     [p + s for s in ("R", "L") for p in ("Arm", "Forearm", "Hand")]


def ease(a, b, t):
    u = min(max((t - a) / (b - a), 0.0), 1.0)
    return u * u * (3 - 2 * u)


def rot3(pitch=0.0, yaw=0.0, roll=0.0):
    return (Matrix.Rotation(yaw * D2R, 3, "Z") @ Matrix.Rotation(pitch * D2R, 3, "X") @ Matrix.Rotation(roll * D2R, 3, "Y"))


class Pose(dict):
    """bone -> [pitch, yaw, roll] (degrees), plus 'root_y', 'hips_loc', 'foot' = {sx: (Vector offset, pitch)}."""

    def add(self, bone, pitch=0.0, yaw=0.0, roll=0.0):
        a = self.setdefault(bone, [0.0, 0.0, 0.0])
        a[0] += pitch
        a[1] += yaw
        a[2] += roll


def apply(rig, pose, frame):
    pbs = rig.pose.bones
    for name in FK:
        pb = pbs[name]
        p, y, r = pose.get(name, (0, 0, 0))
        M = pb.bone.matrix_local.to_3x3()
        pb.rotation_quaternion = (M.inverted() @ rot3(p, y, r) @ M).to_quaternion()
        pb.keyframe_insert("rotation_quaternion", frame=frame)
    hl = pose.get("hips_loc", Vector())
    M = pbs["Hips"].bone.matrix_local.to_3x3()
    pbs["Hips"].location = M.inverted() @ hl
    pbs["Hips"].keyframe_insert("location", frame=frame)
    pbs["Root"].location = Vector((0, pose.get("root_y", 0.0), 0))
    pbs["Root"].keyframe_insert("location", frame=frame)
    for sx in ("R", "L"):
        off, pitch = pose.get("foot", {}).get(sx, (Vector(), 0.0))
        pb = pbs["FootIK" + sx]
        pb.location = off
        pb.rotation_quaternion = rot3(pitch).to_quaternion()
        pb.keyframe_insert("location", frame=frame)
        pb.keyframe_insert("rotation_quaternion", frame=frame)


# ------------------------------------------------------------------ clips
def gait_foot(t, speed, T, D, phase, lift, curl, c=0.1):
    """World offset of a foot (from its rest spot) for a planted-foot gait; returns (Vector, toe pitch)."""
    a = speed * D * T / 2
    ut = t / T + phase
    k = math.floor(ut)
    u = ut - k
    y_k = speed * (k - phase) * T + a + c
    if u < D:
        return Vector((0, y_k, 0)), 0.0
    w = (u - D) / (1 - D)
    e = w * w * (3 - 2 * w)
    y = y_k + speed * T * e
    z = lift * math.sin(math.pi * w) ** 1.3
    # the toe curl eases in slower than the lift, so the claws never dip into the ground at toe-off
    return Vector((0, y, z)), -curl * math.sin(math.pi * w) ** 2.5


def locomotion(t, speed, T, D, lift, curl, low, bob, run):
    P = Pose()
    cyc = 2 * math.pi * t / T
    m = cyc - math.pi * D  # 0 at the right foot's mid-stance
    P["root_y"] = speed * t
    hz = -low + (-bob if run else bob) * math.cos(2 * m)
    P["hips_loc"] = Vector((0.07 * math.cos(m) * (0.5 if run else 1), 0, hz))
    lean = -7 if run else -1.5
    P.add("Hips", lean + (1.5 if run else 0.8) * math.cos(2 * m + 0.6), 3.5 * math.cos(m), (2.5 if run else 2) * math.cos(m))
    P.add("Spine1", 0.8 * math.cos(2 * m + 1.0), -1.5 * math.cos(m))
    P.add("Spine2", 0.6 * math.cos(2 * m + 1.3), -1.2 * math.cos(m))
    # neck and head counter the body so the head rides level and steady
    P.add("Neck1", (4 if run else 1) - 1.6 * math.cos(2 * m + 1.4), -1.0 * math.cos(m))
    P.add("Neck2", (3 if run else 0.5) - 1.4 * math.cos(2 * m + 1.7), -0.8 * math.cos(m))
    P.add("Head", (6 if run else 1) - 1.2 * math.cos(2 * m + 2.0), -0.5 * math.cos(m), -(2 if run else 1.5) * math.cos(m))
    P.add("Jaw", -(6 + 3 * math.cos(2 * m)) if run else -2)
    for i in range(1, 7):
        P.add(f"Tail{i}", (-2.5 if run else 0) * (1 if i < 3 else 0.6) + 1.2 * math.cos(2 * m - 0.7 * i),
              -(3.5 if run else 4.5) * math.cos(m - 0.55 * i) * (0.6 + 0.12 * i))
    for sx, s in (("R", 1), ("L", -1)):
        P.add("Arm" + sx, (-25 if run else -8) + 6 * math.cos(m * s), 0, 0)
        P.add("Forearm" + sx, (30 if run else 12) + 5 * math.cos(m * s + 0.6))
        P.add("Hand" + sx, 10)
    P["foot"] = {"R": gait_foot(t, speed, T, D, 0.0, lift, curl), "L": gait_foot(t, speed, T, D, 0.5, lift, curl)}
    return P


def walk(t):
    return locomotion(t, speed=2.4, T=1.6, D=0.62, lift=0.55, curl=35, low=0.14, bob=0.06, run=False)


def run(t):
    return locomotion(t, speed=7.0, T=0.8, D=0.4, lift=0.95, curl=55, low=0.36, bob=0.13, run=True)


def idle(t):
    P = Pose()
    L = 5.0
    w = 2 * math.pi * t / L
    br = math.sin(2 * w)
    P["hips_loc"] = Vector((0.05 * math.sin(w), 0, -0.05 + 0.018 * br))
    P.add("Hips", 0.6 * br, 1.0 * math.sin(w), 1.2 * math.sin(w))
    P.add("Spine1", 0.8 * br)
    P.add("Spine2", 1.0 * br, -0.6 * math.sin(w))
    P.add("Neck1", 2.0 * math.sin(2 * w + 0.5) - 0.6 * br, 4 * math.sin(w) + 1.5 * math.sin(2 * w + 1))
    P.add("Neck2", 1.5 * math.sin(2 * w + 0.8), 4 * math.sin(w + 0.3) + 1.5 * math.sin(2 * w + 1.3))
    P.add("Head", 3.0 * math.sin(2 * w + 1.1) + 1.5 * math.sin(3 * w), 6 * math.sin(w + 0.6) + 2 * math.sin(3 * w + 2),
          3 * math.sin(w + 0.9))
    P.add("Jaw", -(3 + 4 * max(0.0, math.sin(2 * w - 0.5)) ** 2))
    for i in range(1, 7):
        P.add(f"Tail{i}", 1.6 * math.sin(2 * w - 0.45 * i), 4.0 * math.sin(w - 0.5 * i) * (0.5 + 0.15 * i))
    for sx, s in (("R", 1), ("L", -1)):
        P.add("Arm" + sx, -6 + 3 * math.sin(2 * w + s), 0, 0)
        P.add("Forearm" + sx, 12 + 4 * math.sin(2 * w + 0.5 + s))
        P.add("Hand" + sx, 8 + 6 * math.sin(3 * w + s))
    return P


def roar(t):
    P = Pose()
    inhale = ease(0.0, 0.9, t) * (1 - ease(0.9, 1.3, t))
    big = ease(0.9, 1.3, t) * (1 - ease(3.3, 4.3, t))
    settle = 1 - ease(3.3, 4.3, t)
    shake = math.sin(2 * math.pi * 6.5 * t) * ease(1.2, 1.5, t) * (1 - ease(2.9, 3.3, t))
    P["hips_loc"] = Vector((0, -0.15 * inhale + 0.35 * big, 0.06 * inhale - 0.22 * big))
    P.add("Hips", 4 * inhale - 3 * big)
    P.add("Spine1", 2 * inhale - 2 * big)
    P.add("Spine2", 4 * inhale - 3 * big, 0, 1.5 * shake)
    P.add("Neck1", 14 * inhale + 2 * big, 2 * shake)
    P.add("Neck2", 10 * inhale - 5 * big, 3 * shake)
    P.add("Head", 8 * inhale + 15 * big, 4 * shake, 5 * shake)
    P.add("Jaw", -(12 * inhale + (44 + 4 * math.sin(2 * math.pi * 9 * t)) * big))
    for i in range(1, 7):
        P.add(f"Tail{i}", -3 * inhale - 4 * big * (1 if i < 4 else 0.5), 2.5 * math.sin(2 * math.pi * 1.2 * t - 0.5 * i) * settle * ease(0.0, 0.6, t))
    for sx in ("R", "L"):
        P.add("Arm" + sx, -6 - 30 * big, 0, 0)
        P.add("Forearm" + sx, 12 + 35 * big)
        P.add("Hand" + sx, 8 + 25 * big)
    return P


def bite(t):
    P = Pose()
    wind = ease(0.0, 0.55, t) * (1 - ease(0.6, 0.8, t))
    lunge = ease(0.6, 0.8, t) * (1 - ease(1.7, 2.7, t))
    shake = math.sin(2 * math.pi * 4.0 * t) * ease(0.85, 1.0, t) * (1 - ease(1.5, 1.75, t))
    jaw = 36 * ease(0.05, 0.5, t) * (1 - ease(0.78, 0.86, t))
    P["hips_loc"] = Vector((0, -0.2 * wind + 0.6 * lunge, 0.03 * wind - 0.25 * lunge))
    P.add("Hips", 3 * wind - 9 * lunge, 0, 2 * shake)
    P.add("Spine1", 2 * wind - 4 * lunge)
    P.add("Spine2", 3 * wind - 5 * lunge, 2 * shake)
    P.add("Neck1", 12 * wind - 12 * lunge, 4 * shake)
    P.add("Neck2", 9 * wind - 8 * lunge, 6 * shake)
    P.add("Head", 6 * wind + 10 * lunge, 9 * shake, 10 * shake)
    P.add("Jaw", -jaw)
    for i in range(1, 7):
        P.add(f"Tail{i}", -2 * wind - 5 * lunge * (1 if i < 4 else 0.6), -6 * shake * (0.4 + 0.15 * i))
    for sx in ("R", "L"):
        P.add("Arm" + sx, -6 - 25 * lunge, 0, 0)
        P.add("Forearm" + sx, 12 + 25 * lunge)
        P.add("Hand" + sx, 8 + 15 * lunge)
    return P


CLIPS = [("Idle", idle, 150), ("Walk", walk, 144), ("Run", run, 120), ("Roar", roar, 135), ("Bite", bite, 90)]


def calibrate_pole(rig):
    """Pick the IK pole angle that leaves the rest pose where it was (knee error ~0)."""
    pbs = rig.pose.bones
    best = None
    for ang in (-180, -90, 0, 90):
        for sx in ("R", "L"):
            pbs["Meta" + sx].constraints["IK"].pole_angle = ang * D2R
        bpy.context.view_layer.update()
        err = sum((pbs["Shin" + sx].head - pbs["Shin" + sx].bone.head_local).length for sx in ("R", "L"))
        if best is None or err < best[1]:
            best = (ang, err)
    for sx in ("R", "L"):
        pbs["Meta" + sx].constraints["IK"].pole_angle = best[0] * D2R
    bpy.context.view_layer.update()
    print("POLE", best)


def make_all(rig):
    bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
    calibrate_pole(rig)
    rig.animation_data_create()
    for name, fn, frames in CLIPS:
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        rig.animation_data.action = act
        for f in range(frames + 1):
            apply(rig, fn(f / FPS), f + 1)
        act.frame_range = (1, frames + 1)
        print("CLIP", name, frames)
    rig.animation_data.action = bpy.data.actions["Idle"]
