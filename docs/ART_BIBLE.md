# Claws or Wings: the look ("Dusk Camp")

Status: **in the game.** Preston picked mockup C on 2026-12-15 ("we like C but maybe spice it up a bit more make it
even higher quality in game suprise me!"). Built into the live XP strip and evolve cards the same day; proof in
`docs/proof/dusk-*`. The earlier proposals (A "park poster", B "paper cut") are in `docs/proof/look/` for the record.

Numbers: `Shared/Config/LookConfig.luau` (palette, skies, type, shape, living sky) and `InterfaceConfig.luau`
(sizes, timing). Drawing: `Shared/Interface/HudStyles.luau`. Art: `art/ui/make.py` (drawn by code, white, tinted).

## One rule

**Evening at camp: night-blue panels, a dusk sky behind them, one warm light to press.**
When a choice is unclear, pick the calmer shape and the warmer light.

## What we take from Deadly Hide and Seek, and what we do not

Take the method: own builder kit, a spring on every moving piece, one scaled stage, config first, a sound on every
hover, click and pick, art bigger than its tile. Leave its look: ink rails, Kanit italic, anime light, comic dots,
slam and flash motion. (Method: `<kit>/skills/roblox-craft/examples/dhs/UI.md`.)

## Principles (each with its test)

1. **Flat shapes, lit by one warm light.** Panels are flat night blue on a hard offset shadow. The only soft light
   is warm: lantern glow behind the animal, fireflies, the moon. Test: cover the glows and it is still readable.
2. **The sky tells you who you are.** Every animal looks out of a window onto its own dusk: Land = a low sun over
   high hills, Flying = a moon and clouds over a low horizon, Specialist = ember red. Test: you can tell Land from
   Flying with the chip covered.
3. **One Sun-yellow thing.** Sun is only what you press or watch (the button, stat fills, the clock moon). XP is
   Leaf. Berry is danger only.
4. **The night is alive, the panels are calm.** Stars twinkle, fireflies roam, clouds drift, cards rock on their
   pins. Nothing flashes, slams or shakes.

## Palette (roles)

| Name | RGB | Role |
|---|---|---|
| Night / NightLow | 34, 44, 62 / 26, 34, 50 | Every panel, card and pill (a little darker toward the bottom) |
| Deep | 12, 16, 26 | Hard shadows, words on a bright chip |
| Slate | 58, 73, 98 | Empty tracks |
| Paper | 246, 235, 211 | All words on night |
| Sun / SunLit / SunShade | 245, 185, 58 | The thing to press or watch; lit under the pointer; its hard shadow |
| Bark | 59, 42, 32 | Words on Sun |
| Leaf / LeafLit | 104, 184, 66 | XP, Land, a stat that got better |
| Sky | 88, 176, 226 | Flying |
| Ember | 255, 146, 72 | Specialist |
| Berry | 232, 86, 70 | Danger only: the last 5 seconds, a stat that got worse |
| Moon, Firefly | 255, 244, 214 / 255, 232, 128 | Moon and stars; fireflies |

Colour-blind backup: Land and Flying differ by icon (paw, wing) and by their sky; better and worse stats carry + and -.

## Shape, type, motion

- Cards: corner 28, hard shadow 11 px down, resting 1 degree off straight (alternating), rocking 0.5 degrees.
  Pills for bars, chips and the clock. A window (corner 18) onto the dusk; the animal's head breaks out of it.
- Type: **FredokaOne** for names, titles, buttons and numbers; **Nunito ExtraBold** for labels. No italics, no
  strokes (one exception: the floating "+N" over the 3D world).
- Enter: dusk falls, the moon and hills rise, cards are dealt up from behind the tree line.
- Hover: the card straightens and lifts, its lantern warms, the button brightens, a Sun outline appears.
- Clock: a moon the night eats as the time runs out; red and ticking for the last 5 seconds.
- Pick: lantern light blooms behind the card, a shooting star crosses, paw prints (land) or feathers (flyers) are
  thrown with fireflies, the other cards sink behind the trees. No white flash, no confetti.
- XP strip: a night pill; the animal looks out of a round dusk window; Leaf bar with a lit tip; every gain throws
  fireflies and floats "+N"; a full bar says "Evolve!" in Sun and hops once.

## Open

- Animal card art still has the navy outline from the first sheet; it sits well on the dusk windows. Owl, Boar and
  tiers 5-6 have no art (their windows are empty).
- The 3D world (lighting, sky, Forge's models) should follow the same dusk palette; not started.
- Sounds are the earlier picks (chime, bloop, power-up). Camp sounds (wood taps, a cricket, an owl note) not sourced.
