"""contact.py - 8 frames out of each rendered MP4, as one 4x2 sheet per clip (qa/contact_<clip>.png): checks the real video."""
import bpy, os, sys, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
for clip in sys.argv[sys.argv.index("--") + 1:]:
    path = os.path.join(HERE, "video", f"TRex_{clip}.mp4")
    sc = bpy.data.scenes.new("C_" + clip)
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    se = sc.sequence_editor_create()
    strips = se.strips if hasattr(se, "strips") else se.sequences
    st = strips.new_movie("m", path, 1, 1)
    n = st.frame_final_duration
    sc.render.image_settings.file_format = "PNG"
    tiles = []
    for i in range(8):
        f = 1 + int(i * (n - 1) / 7)
        sc.frame_current = f
        fp = os.path.join(HERE, "qa", f"_c{i}.png")
        sc.render.filepath = fp
        bpy.context.window.scene = sc if bpy.context.window else None
        with bpy.context.temp_override(scene=sc):
            bpy.ops.render.render(write_still=True, scene=sc.name)
        im = bpy.data.images.load(fp, check_existing=False)
        tiles.append(np.array(im.pixels[:]).reshape(720, 1280, 4)[::2, ::2])
    rows = [np.concatenate(tiles[4:], 1), np.concatenate(tiles[:4], 1)]
    g = np.concatenate(rows, 0)
    out = bpy.data.images.new("o", g.shape[1], g.shape[0], alpha=True)
    out.pixels = g.ravel()
    out.filepath_raw = os.path.join(HERE, "qa", f"contact_{clip}.png")
    out.file_format = "PNG"
    out.save()
    print("CONTACT", clip, n, "frames")
