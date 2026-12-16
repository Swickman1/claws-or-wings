# Game plan: Claws or Wings (working title)

Written 2026-12-15 by Rook. Decided on the 12-15 call: a 3D Roblox eat-and-evolve animal game, land and
flying animals mixed, and the player picks their next animal at each evolve (Preston, Chandler).

It is our own game in the eat-and-evolve genre: our own name, animal list, map and art. Nothing is copied
from EvoWorld.io's creatures, map or look.

## Core loop

One verb: **eat**.

```
EAT food and smaller animals (seconds)
  -> XP bar fills, your animal visibly grows a little with every bite
    -> bar full: EVOLVE, pick 1 of 2-3 animals
      -> bigger body, new ability, new food, new zone -> eat bigger things
```

First 60 seconds:
- 0 s: spawn straight into the meadow as a Mouse. No menu, no intro.
- ~5 s: glowing berries and bugs right in front of you. First bite.
- ~30 s: first evolve. The choice screen shows Rabbit or Sparrow.
- ~60 s: you are the new animal, and you can see bigger animals and the forest you cannot enter yet.

One server, one connected map, 24 players. Zones by tier: Meadow (tiers 1-2), Forest (3-4),
Peaks and sky (4-5), Badlands (6).

## Land and flying mix

Every evolve offers at least one land animal and one flying animal. Neither is the better pick; they
play differently.

| | Land | Flying |
|---|---|---|
| Health and bite | High | Low |
| Speed | Medium, short sprint | Fast |
| Escape | Bushes and burrows (small tiers), fight back | Go up |
| Food | Ground food, other animals | Sky food (bugs, nests, cliff ledges) plus ground food |
| Weak point | Cannot reach the sky | Must land to eat and to refill flight stamina |

Rules that keep it fair:
- **Flight stamina.** Flying drains a bar; it refills only on the ground or a perch. A flyer cannot stay
  out of reach forever.
- **Flyers eat on the ground.** Most XP is on the ground, so flyers must come down where land animals can
  reach them.
- **Land animals get a leap.** From tier 3 every land animal has a pounce that can hit a low flyer.
- **You are never locked in.** A land animal can pick a flyer at the next evolve and the other way round.

Flight controls and camera wait on Codex's flight check. The plan only needs: take off, steer, land,
stamina bar. It must play well on a phone.

## Evolve-choice rules

1. Filling the XP bar opens the choice screen at once, wherever you are.
2. Tiers 2-3 offer **2** animals (one land, one flying). Tiers 4-6 offer **3** (one land, one flying,
   one specialist).
3. Each card shows: animal, Land or Flying tag, three bars (health, bite, speed), its ability, what it eats.
4. You are shielded while choosing and for 5 seconds after. The choice has a 20 second timer; at zero you
   get the left card.
5. The choice is final for that life. To try the other animal, reach that tier again.
6. Every animal you have been is saved to your **Animal Index**. Filling the Index is the reason to climb
   again and pick differently.

### Launch roster: 6 tiers, 14 animals

| Tier | Land | Flying | Specialist |
|---|---|---|---|
| 1 | Mouse (everyone starts here) | | |
| 2 | Rabbit | Sparrow | |
| 3 | Fox | Crow | |
| 4 | Wolf | Owl | Boar |
| 5 | Bear | Eagle | Crocodile |
| 6 | Elephant | Dragon | T-Rex |

### What each evolve unlocks

Every evolve gives a bigger body, more health and bite, one new ability, new food and a new zone.

| Animal | Ability | New food | Opens |
|---|---|---|---|
| Mouse | Hide in burrows | Berries, seeds, bugs | Meadow |
| Rabbit | Sprint burst | Carrots, clover | Meadow burrow tunnels |
| Sparrow | Flight (short stamina) | Flying bugs, tree seeds | Treetops |
| Fox | Pounce (can hit low flyers) | Mice, eggs on the ground | Forest |
| Crow | Longer flight, steals dropped food | Nest eggs, scraps | Forest canopy |
| Wolf | Howl: shows prey nearby, bonus XP near friends | Rabbits, foxes, deer | Deep forest |
| Owl | Silent dive for bonus damage | Mice, rabbits, sparrows | Peaks |
| Boar | Charge that knocks back | Roots, mushrooms, foxes | Deep forest |
| Bear | Swipe hits several targets | Fish, honey, wolves | Peaks, rivers |
| Eagle | Grab and carry a smaller animal | Fish, foxes, crows | Sky ledges |
| Crocodile | Swims fast, ambush bite from water | Fish, anything drinking | Rivers and lake |
| Elephant | Stomp shockwave, most health in the game | Trees, melons | Badlands |
| Dragon | Fire breath, longest flight | Everything tier 4-5 | Badlands sky, volcano |
| T-Rex | Roar slows prey, biggest bite | Everything tier 4-5 | Badlands |

## Eating, fighting and dying

Built to avoid the top complaints in our EvoWorld research (camping, top animals farming new players,
losing a whole climb).

- You can eat animals **1 or 2 tiers below you**. Animals further below give no XP, so a Dragon has no
  reason to hunt Mice.
- Same tier: you fight, bite for bite. Higher tier: run or hide.
- Food you can eat glows. Animals that can eat you show a warning marker.
- **Death drops you one tier**, not to the start. You respawn as the animal you were at that tier with
  half its bar filled.
- Tier 1-2 animals can hide in burrows and bushes that bigger animals cannot enter. Spawns are spread
  across the Meadow, never one point.
- Reaching tier 6 puts your name on the server's Apex board. Time held at tier 6 is the leaderboard score.

## Coming back

- Day 1: Index half full, "you still have not been the Owl".
- Days 2-7: finish the Index; each animal has mastery levels (XP earned as that animal) that unlock its
  skins.
- Weekly: one new animal added to a tier's choices, so the choice screen keeps changing.

## Money

Cosmetic animal skins, extra Index-reward slots, an XP boost and a revive that saves your tier. No passes
that add damage or size. Details in the monetization research (thread 2559).

## First build (what proves the loop)

Tiers 1-3 only: Mouse, Rabbit, Sparrow, Fox, Crow, in the Meadow and a slice of Forest.
Done means: spawn, eat, evolve with a real choice, fly with stamina, get eaten and drop a tier, on a
phone-sized screen.

Cut from launch: trading, quests, codes, clans, rebirth, a second map, seasonal events.

## Build rules for the team

- One `AnimalConfig` module under `ReplicatedStorage/Shared/Config/` is the single source for every
  animal: tier, type, stats, ability, diet, zone, evolve options. The choice screen, growth and eating
  rules all read from it. No animal values anywhere else.
- Service / Controller / Config per system, BridgeNet2 for all server-client messages (project CLAUDE.md).

## Proof and risk

- Proof games (Roblox API, 2026-12-15): FERAL Animal Survival 13,947 playing, 85% likes; Eat to Evolve
  1,411 playing. The format is live but nobody on the chart combines land, flight and a choice per evolve.
  That makes the choice a bet, not a proven hit.
- Biggest risk: strong players ruining new players' first minutes. The eat-range rule, burrows and
  one-tier death are there for that; test them first.
- Second risk: 14 rigged animals is a lot of art. The first build uses 5.
