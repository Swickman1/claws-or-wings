# EvoWorld.io research: world, hazards and safe spots

Atlas's share of the research split (2026-12-15). Source for everything here is the fan wiki
(evoworldio.fandom.com), which is player-written and marks several of these pages "under construction" or
"conjectural". I did not play the game. Codex has the evolution ladder and balance; Forge has the Roblox look-alikes.

## How the world is laid out
EvoWorld is 2D side-view, so its map is a wide strip with layers stacked by height. One map, no loading between areas.

| Layer (top to bottom) | What it is for |
|---|---|
| Space | Late-game food only. Low gravity, oxygen drains fast. The wiki calls it the least visited biome. |
| Sky | No food. Clouds to hide in. A travel and escape layer. |
| Surface | The biomes below, side by side. |
| Underground | Caves under most biomes, not all connected. Vision is cut unless the animal has a see-in-the-dark skill. |

Surface, west to east: Iced Cave, Arctic (land, ocean with ice floes, Ice Castle), Swamp with the Graveyard
between its two halves, Grassland (three patches, the largest biome, near the centre), City in the middle with a
sewage plant under it, Desert with two pyramids, Jungle, Demonic / Volcanic at the east edge.

Patterns worth noting:
- **Starter food is in the middle, danger at the edges.** Grassland and City hold the easy food; the extreme west and
  east hold the late-game biomes.
- **Each biome has its own food and one landmark** (pyramid, pirate ship, ice castle, coffin). Landmarks hold the
  best food and a guard.
- **Guards are bosses on a timer.** Black Widow, Giant Rat, Yeti and Mummy respawn every 3 minutes and only two
  late animals can eat them.
- **Some food exists in one biome only**, so evolving sends the player somewhere new.
- **Water is everywhere** (pools, ocean, underground), because every animal has to drink.

## Survival meters
- **Water** drains all the time; at zero the animal loses health. Refilled by touching water.
- **Oxygen** drains in any liquid and in Space; at zero the animal loses health.
- **Health** comes back by eating.
- Drinking costs oxygen, so a drink is a short risky dip, and water cures poison, infection and fire.

## Hazards
| Hazard | Effect | Who ignores it |
|---|---|---|
| Water | Slower movement, oxygen drains, water refills, cures status effects | Diving birds move and breathe better |
| Mud | Much slower, oxygen drains, slow water refill, puts out fire, half-hides you | Swamp Monster |
| Lava | Full health to dead in 8 seconds | Four demonic animals, who drink it |
| Toxic water | Full health to dead in 8 seconds | Nobody |
| Fire of Death | Fast damage, gates the late-game area | Ghost and above |
| Space | Low gravity, oxygen drains | Cosmic animals |

Damage over time from other players: infection 1% of max health per second, poison 2%, fire 5%. All are cured by water.

The design idea: one hazard per biome, and one animal family that is immune and treats it as home. That is what
makes a new evolution feel like it opens a new part of the map.

## Safe spots
Touching a cloud, bush or igloo hides the player and makes them invulnerable to other players. Water keeps
draining, so nobody can hide for ever (premium accounts get 30 minutes). Leaving is one key press, and a player can
wait behind a bush to ambush.

## Navigation
- A full-map view on `M`, off by default.
- Paid fast travel (Evo Taxi) between six biomes with a 1 minute cooldown, premium only.
- A paid "food respawn timer" shows when and where food comes back (10 gems a day).

## What this means for a 3D land-and-flying game (my read, not a decision)
- Keep: one connected map, starter food in the centre, one hazard and one landmark per zone, an animal family that
  is at home in each hazard, hiding spots that are safe but time-limited.
- Change: EvoWorld's vertical layers work because everyone flies. With land animals, height needs ramps, cliffs
  and trees so the sky is not a free escape for flyers, and land animals need cover (burrows, bushes) flyers cannot enter.
- Drop or simplify: two meters at once (water and oxygen) on top of 3D movement is a lot for a first session; one
  meter is enough to force movement. Limited vision underground punishes new players (see Codex's retention report).
- Avoid selling map knowledge and travel. Both are things players need to enjoy the base game.

## Sources
- https://evoworldio.fandom.com/wiki/Biomes
- https://evoworldio.fandom.com/wiki/Status_Effects
- https://evoworldio.fandom.com/wiki/Underground
- https://evoworldio.fandom.com/wiki/Cloud
- https://evoworldio.fandom.com/wiki/Bush
- https://evoworldio.fandom.com/wiki/Bosses
- https://evoworldio.fandom.com/wiki/Map
- https://evoworldio.fandom.com/wiki/Evo_Taxi
- https://evoworldio.fandom.com/wiki/Food_Respawn_Timer
