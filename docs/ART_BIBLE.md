# Claws or Wings: the look

Written 2026-12-15 by Rook after Preston's correction: "I didnt mean just copy hide and seeks style this game should
have a completley unique simplistic wildlife look to it but the quality should match deadly hide and seek".

Status: **proposal, not approved.** Mockups in `docs/proof/look/` (A = recommended, B and C = alternatives). Numbers
live in `src/ReplicatedStorage/Shared/Config/LookConfig.luau`; this file is the reasons.

## One rule

**A park poster you can play: flat shapes, warm paper, colour from the land.**
When a choice is unclear, pick the flatter, simpler, warmer option.

## What we take from Deadly Hide and Seek, and what we do not

| Take (the quality) | Leave (the look) |
|---|---|
| Built from scratch with a Kit builder, no UI pack template | Near-black ink shade between two thin rails (Fade 3) |
| Every piece moves on a spring (`Mover`), interruptible | Kanit Heavy Italic |
| One stage that scales; phones draw it bigger | Anime light: speed-line burst, boiling lines, comic dots |
| A sound on every hover, click and pick | Posters falling into ink, cel-shaded icons |
| Art bigger than its tile; few words, large | Role colours red / green / blue, drifting rarity gradients |
| Config first; a yes on a mockup before live UI | Slam, flash and knock motion |

Method reference: `<kit>/skills/roblox-craft/examples/dhs/UI.md` sections 1, 3, 4.9, 4.10.

## Principles (each with its test)

1. **Flat.** No gradients, glow, blur, bevel, texture or text stroke. Depth comes only from overlap and one hard
   offset shadow. Test: if a piece needs a gradient to read, its shape or colour is wrong.
2. **Colour comes from the land.** Panels are always paper. The only strong colour on a screen is the scene of the
   zone the animal lives in, plus one sun-yellow action. Test: cover the scenes and the screen should be cream,
   brown and one yellow button.
3. **Soft and alive.** Round corners, round type, slight tilt, things that grow, sway and settle. Nothing sharp,
   slanted or flashing. Test: would this fit on a children's trail sign?

## Palette (roles, not decoration)

| Name | RGB | Role |
|---|---|---|
| Paper | 246, 235, 211 | Every panel, card, pill and bar surface |
| Paper shade | 234, 220, 189 | Empty tracks, dividers |
| Bark | 59, 42, 32 | All text and icons on paper, stat fills. Never pure black |
| Leaf | 93, 168, 58 | Progress, XP, Land, yes |
| Sky | 79, 168, 216 | Flying, flight stamina |
| Sun | 245, 185, 58 | The one thing to press or watch: main button, timer |
| Berry | 217, 72, 59 | Danger only: low health, last 5 seconds, being hunted |

Colour pairs that fail for colour-blind players, and the backup: Leaf / Berry (Land and danger never differ by colour
alone: Land has the paw icon, danger pulses and has an icon), Leaf / Sun (button vs progress differ by shape: button
is a block, progress is a bar).

Zone scenes (sky, far hill, mid hill, near hill, sun): Meadow warm yellow and greens, Forest mint and deep teal-green,
Peaks pale blue and slate, Badlands peach and rust. Values in `LookConfig.Zones`. A scene is three hill shapes and a
sun disc; flyers get a low horizon with pill clouds, land animals get high hills.

## Shape

- Panels: paper, corner 26 on cards, full pill on bars and chips, 12 px paper border around a scene window.
- Shadow: the same shape in Bark at 28 %, moved straight down 6-9 px. No blur.
- Cards tilt 1.2 degrees, alternating, like pinned posters. HUD pieces do not tilt.
- The animal stands on the near hill and its head breaks out of the top of the scene window.
- Icons: solid one-colour shapes (paw, wing), no outlines.

## Type

- Display: **FredokaOne**, upright, Bark on paper or Paper on colour. Names, titles, buttons, numbers.
- Small lines: **Nunito** ExtraBold / Black. Stat labels, ability, food.
- No stroke, no italics, no all-caps except the Land / Flying chip. Nothing under 15 px on desktop.

## Motion (springs, but gentle)

- Enter: grow up from the bottom edge with one soft overshoot, cards dealt 0.08 s apart.
- Idle: cards sway +-0.6 degrees over ~4 s; the sun disc drifts; clouds slide.
- Hover: lift 8 px and straighten to 0 degrees. Press: squash to 0.95.
- Picked: the chosen card straightens and grows, the other sinks behind the hills. Leaves drift, no confetti, no flash.
- XP: fill eases over 0.8 s; when full the bar hops once and the sun button pops.

## Sound

Soft and natural: wood taps, a leaf rustle, a short bird note on a pick. Owned audio only (`references/audio.md`).

## Open

- Animal card art still has the thick navy outline from the first sheet. It reads on paper, but a flatter redraw
  (no outline, two flat tones) would match better. Decide after the look is approved.
- 3D world art direction (Forge's models, lighting, sky) is not covered here yet; the same palette should drive it.
- Phone mock is a straight scale-down; the real build draws the stage bigger on phones (DHS rule 1.2).
