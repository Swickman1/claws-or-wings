# art/dinos - the final transformations (T-Rex, Pteranodon)

The new modelling standard Chandler asked for (2026-12-16): smooth organic anatomy, matte PBR skin with real scale
detail, a proper skeleton with IK, and keyed clips. Everything is rebuilt from a script, so any change is one rerun.

## T-Rex (`TRex/`, Atlas)
    blender -b --factory-startup --python-exit-code 1 -P build_trex.py        # mesh + skin + rig + clips -> TRex.blend
    blender -b TRex.blend --python-exit-code 1 -P render_trex.py -- video Idle Walk Run Roar Bite
    blender -b TRex.blend --python-exit-code 1 -P render_trex.py -- sheet     # TRex_sheet.png (front, side, 3/4, top)
    blender -b TRex.blend --python-exit-code 1 -P export_trex.py              # export/TRex_game.fbx (19.3k tris)
    blender -b TRex.blend --python-exit-code 1 -P qa_check.py                 # foot slide, floor contact, loop seams
    blender -b --factory-startup -P contact.py -- Idle Walk Run Roar Bite     # qa/contact_<clip>.png from the MP4s

- Body: elliptic cross-section lofts (spine, skull, legs, toes, arms, fingers) plus muscle masses, joined and
  voxel-remeshed (3 cm) into one skin, then a concave-first "fillet" smooth so joins blend like sculpted forms.
  Lofts use parallel-transport frames (a fixed up vector twists the rings into hourglass knees where the leg turns vertical).
- Lower jaw is its own mesh on the Jaw bone (the mouth really opens); teeth, claws and eyes are separate rigid pieces.
- Skin: rest-pose vertex colours (countershading, back stripes, red-brown head, dark shins) + a pebbly scale dome
  bump on Generated coordinates scaled to metres (rest pose, so the texture never swims when the rig moves).
  Roughness 0.74-0.92, no metal; only the eyes are glossy.
- Rig `Rig`: 30 deform bones (Root, Hips, Spine1-2, Neck1-2, Head, Jaw, Tail1-6, Thigh/Shin/Meta/Toe R+L,
  Arm/Forearm/Hand R+L) + FootIK R/L and Pole R/L. 3-bone leg IK, toes copy the foot controller. Front +Y, up +Z,
  metres (12.7 m long, hips 3.5 m). Jaw is non-deforming for the auto weights (else skull verts stay behind when it opens).
- Clips (one Action each, keyed every frame): Idle 5 s loop, Walk 1.6 s stride at 2.4 m/s, Run 0.8 s at 7 m/s,
  Roar 4.5 s, Bite 3 s. Walk/Run really travel with planted feet: measured slide 0.2 / 1.3 cm per frame.
- Game copy: `export/TRex_game.fbx`, 19.3k tris, max 4 influences, all 5 clips baked, for the Roblox 3D importer.

## Pteranodon (`Pteranodon/`, Rook)
Same spec: see thread 3080.
