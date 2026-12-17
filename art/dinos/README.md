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

- v2 (semi-realistic rebuild, 2026-12-16, after Chandler rejected v1's look; built on Rook's `art/kit/lightkit.py`):
  - Sculpt: cross-section lofts + muscle masses (shoulder, quad, hamstring, calf, caudofemoralis, throat), voxel
    remeshed at 2.2 cm and fillet-smoothed. The skull and jaw use boxy flat-sided sections (`skull_prof`, `jaw_prof`),
    not ellipses. Head detail: brow overhang, postorbital and lacrimal bosses, a lid rim round each eye, rugose snout
    bumps, a slim lip line, two rows of dorsal scutes. Displacement adds throat / flank / knee folds, nostril and
    antorbital dents.
  - Skin mesh: an all-quad 5 cm voxel cage of the sculpt (Rook's all-quad rule), Smart-UV islands with seams, then
    Subsurf (render 2) + Shrinkwrap back onto the hidden sculpt. QuadriFlow was tried and dropped: it collapsed the
    mid-tail into a few long faces. Anything thinner than ~10 cm (fingers) is lost in the cage, so keep tubes thicker.
  - Paint: `lightkit.paint_map` (per-texel AO + tonal ramp) with a custom hook: countershading, broken dorsal saddles,
    rust head, dark eye mask, nostrils, dark shins, cellular-noise scales (finer on the head). A second pass bakes the
    scale height map, used as bump and roughness (0.62-0.86). Maps in `tex/`.
  - Eyes sit on the real skull surface (`skull_x`), turned 55 deg out, with an amber iris and a large pupil.
  - Renders: Poly Haven CC0 sky HDRI + scanned forest ground (`sh art/dinos/env/fetch_env.sh`), one low warm sun,
    50 mm lens, AgX. `TREX_CYCLES=1` switches stills to Cycles.
- v3 (2026-12-16, fitted to Chandler's reference painting: neck-to-head transition and proportions):
  - ONE trunk loft from tail tip to snout; sections blend from round (k=0) to the boxy skull (k=1) through the neck,
    so the neck becomes the head with no capped tube / collar. Sections lie in y-planes (`planar_y`): rings
    perpendicular to a steeply rising neck path overlapped on the inside of the bend and voxelised into a slit.
  - Proportions from the reference: a short (1.65 m), deep, blunt head held above the back on a short thick S-neck;
    deep barrel chest and sagging belly in front of the legs, underside rising sharply behind huge drumstick thighs;
    a slimmer tail; arms hanging below the front of the chest; bigger three-toed feet.
  - Head: temporal muscle mass rolling into the neck, flattened jowl over the back of the lower jaw, knobbly orange
    rugose brow bosses (displaced + painted), heavy upper lid, deep-set amber eye, nostril and antorbital dents.
  - Scales now come from the shader (3D Voronoi on rest-pose Generated coords): painted height maps showed every UV
    seam as a bump ridge. UV islands are re-unwrapped angle-based after Smart UV. Palette darker, as the reference.
- Rig `Rig`: 30 deform bones (Root, Hips, Spine1-2, Neck1-2, Head, Jaw, Tail1-6, Thigh/Shin/Meta/Toe R+L,
  Arm/Forearm/Hand R+L) + FootIK R/L and Pole R/L. 3-bone leg IK, toes copy the foot controller. Front +Y, up +Z,
  metres (12.7 m long, hips 3.5 m). Jaw is non-deforming for the auto weights (else skull verts stay behind when it opens).
- Clips (one Action each, keyed every frame): Idle 5 s loop, Walk 1.6 s stride at 2.4 m/s, Run 0.8 s at 7 m/s,
  Roar 4.5 s, Bite 3 s. Walk/Run really travel with planted feet: measured slide 0.2 / 1.3 cm per frame. The toe curl eases in
  (sin^2.5) so the claws never go below the ground at toe-off (v1 dipped 4-5 cm).
- Game copy: `export/TRex_game.fbx`, 19.3k tris, max 4 influences, all 5 clips baked, for the Roblox 3D importer.

## Pteranodon (`Pteranodon/`, Rook)
Same spec: see thread 3080.
