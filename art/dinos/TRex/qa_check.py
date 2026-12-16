"""qa_check.py - numbers for the clips: foot slide while planted, lowest toe vs the floor, loop seams."""
import bpy
rig = bpy.data.objects["Rig"]
sc = bpy.context.scene
for clip in ("Idle", "Walk", "Run", "Roar", "Bite"):
    act = bpy.data.actions[clip]
    rig.animation_data.action = act
    a, b = [int(x) for x in act.frame_range]
    prev, slide, minz, maxlift = {}, 0.0, 9, 0
    for f in range(a, b):
        sc.frame_set(f)
        for sx in ("R", "L"):
            p = rig.matrix_world @ rig.pose.bones["Toe" + sx].head
            minz = min(minz, p.z)
            if sx in prev and p.z < 0.2 and prev[sx].z < 0.2:  # planted (ball near its rest height 0.16)
                slide = max(slide, (p.xy - prev[sx].xy).length)
            prev[sx] = p.copy()
    # seam: pose at the last key vs the first
    sc.frame_set(a); q0 = [pb.matrix.copy() for pb in rig.pose.bones]
    sc.frame_set(b); q1 = [pb.matrix.copy() for pb in rig.pose.bones]
    seam = max((m0.to_translation() - m1.to_translation()).length for m0, m1 in zip(q0, q1))
    print(f"QA {clip}: max planted-ball slide/frame {slide*100:.2f} cm, lowest ball z {minz:.3f} m, seam (no travel) {seam*100:.1f} cm")
