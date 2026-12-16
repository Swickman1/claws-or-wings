# Craft guide: VFX, UI and animation for this game

Written 2026-12-15 by Rook for Atlas. It is the short form of Preston's RobloxKit notes
(`roblox-craft` skill: `examples/dhs/VFX.md`, `examples/dhs/UI.md`, `references/animation.md`,
`references/vfx.md`, `references/ui.md`). Where this guide and Preston disagree, Preston wins.

## Rules for all three

1. Config first. Every number (size, time, colour, sound id) lives in a module under
   `ReplicatedStorage/Shared/Config/`. Code reads it.
2. Server decides, clients draw. The server sends one small BridgeNet2 payload; each client plays the look.
3. Show ONE finished sample in the real game before making the full set.
4. Judge by look, in Studio, in motion, on the brightest area of the map. Record video; a still misses a burst.
5. "Done" is Preston's or Chandler's yes, not a passing check.

## VFX

**An effect is data.** One look = a list of layers in a config table. One client module (`Show`) plays any
list. No effect gets its own particle code.

**A hit is 8-20 timed layers, over in about 0.5 s:**

| Layer | Life (s) | Note |
|---|---|---|
| Impact pictures, dark then colour | 0.14-0.34 | growing size, stepped ZOffset back to front |
| Near-white core | 0.14-0.3 | front-most |
| Ground ring(s) | 0.4-0.6 | at the TRUE gameplay radius |
| Thin crescent | 0.4-0.5 | |
| Chips / debris | 0.2-0.42 | |
| Point light | 0.3-0.45 | Range 16-60, Brightness 3-12 |
| 2-3 sounds | | low boom + body + sharp top, 0.04-0.1 s apart |

**Look rules**
- One colour family per effect: a 5-step ramp (dark, deep, colour, light, near-white) plus white. No rainbow.
- LightEmission 1 on everything. One exception: smoke and cloud layers use LightEmission 0 with an
  alpha-cut picture, or overlapping puffs pile up to a white screen.
- Never a picture with a black background where it can show as a box.
- No sparkle or star-glint spam, and no ring-particle spam. Big shapes on time beat many small ones.
- Colour over life: white, pale gold, orange, red, dark red. White straight to red reads salmon.
- Physical things are 3D models, not flipbook pictures.
- The effect fires on the animation's contact frame (0.18-0.24 s after the start for a bite or strike).
- Every effect has sound, with levels matched.
- Nothing drawn past 260 studs.

**Pictures come from libraries, not drawn by us.** Hand-drawn flipbooks were rejected every time.
- The VFX Studio library (about 9,200 textures) needs a free licence form signed per game. It is NOT signed
  for this game. Do not use its ids here until Preston says it is.
- ZonitoVisuals (about 900) is bought by Preston and fine for games. Rook picks ids from it on Preston's PC
  and puts them in the game's `VfxSheets` config. The library files themselves are never shared or committed.

**For this game:** bite hit, eat pop, evolve burst, level-up ring, dragon fire, T-Rex roar, stomp shockwave.
The evolve burst is the hero effect: it is the reward the whole loop builds to.

## UI

**Process**
1. Mockup first, get a yes, then build. Never restyle live screens on a guess.
2. Build on the kit's UI pack (style + components). Never default Roblox fonts or raw rounded frames.
3. Every moving piece is a spring, not a tween: hover grows 1.04-1.05, press squashes to 0.93-0.96,
   entrances overshoot. Interruptible, never snaps.
4. Sound on every hover, click and buy.
5. Check at three sizes: desktop 1237x764, iPhone 844x390, iPad 4:3. Nothing under 15 px. No cut-off text.

**Layout**
- The middle of the screen stays empty during play. Top-left corner belongs to Roblox.
- Few words, large, white. Colour comes from the items (here: Land, Flying, Specialist; rarity).
- Art is bigger than its tile. A card is a poster, not a box with an icon in it.
- No circular cooldown timers, no confetti except on real-money buys, no "are you sure" pop-ups.
- Phone corners belong to the thumbstick and jump button.

**What failed before (do not rebuild):** near-black panels ("depressing"), bright gradient tiles with glyph
icons and outlined text ("cheap, tacky"), glossy realistic icons, stock icon packs, a screen that works but
looks like a template.

**For this game:** the evolve-choice cards (animal art larger than the card, three stat bars, ability, diet),
the XP bar, the Animal Index.

## Animation

Our animals are not R15 characters, so use the creature method, not the avatar clip pipeline.

**Procedural creature rig (approved: "literally perfect" on sea creatures, reused for dragons)**
- The model is cut into named parts in Blender (Head, Body1-n, Tail1-n, LegFL/FR/BL/BR, WingL1-n/WingR1-n)
  with pivot markers. One client animator poses all parts each frame and moves them with `BulkMoveTo`.
- A model attribute picks the mode:
  - **Legged walk:** four-beat order back-left 0, front-left .25, back-right .5, front-right .75; each foot
    planted 62% of the stride; body bobs twice per stride and rolls onto the planted side.
  - **Flyer:** wings are chained strips, each hinged at its inner edge, bend adds up toward the tip with a
    phase lag. Hover holds slow beats; forward speed raises the beat.
  - **Long body (snake, crocodile tail):** a chain of segments with a travelling wave.
- All motion numbers per species live in config.

**Traps that cost real time**
- Never put a changing speed inside `sin(t * speed)`. It jitters hard on every blend. Keep a phase per
  instance: `phase += dt * speed`, then `sin(phase)`. Blending amplitude is fine.
- Steer, don't snap: turn toward a wanted heading at a capped turn rate.
- Scale a model once from its rest size. Never re-measure a posed model.
- Tune by measuring (foot height over a stride, tail sweep in studs), not by eye, then confirm by video.
- Joints may be `AnimationConstraint`, not `Motor6D`. Do not assume Motor6D.

**Juice animations** (eat squash, grow pop, evolve flash) are short code-driven moves on Heartbeat, with
every time and size in config.

**If we ever animate avatars:** generated and mocap clips were rejected as messy, and so were Roblox's own
packs. Hand-posed clips are the route, shown as side-by-side video before wiring.

## How Rook reviews your work

- Video of the effect, screen or motion in the real place, plus one frozen strip or screenshot.
- The config module it reads from.
- For UI: the three screen sizes.
- A line on what you did not check.
