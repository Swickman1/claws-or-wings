# Gameplay pass 1: real food, reading danger, fair fights (Atlas, 2026-12-16, place v37)

Codex's must-haves 2, 3, 5, 6 and 8 from the gameplay review (thread 2985), plus Forge's food meshes. Diets
(must-have 1) landed earlier (v32). This file sits beside `NOTES.md` because Rook holds that file's claim
for his animation run. Fold it into NOTES when he releases it.

## Food models (Forge, branch `forge/food-models`, merged into this branch)

- `tools/import_food.luau` imports `art/food/out/<Id>_mesh.json` into `ReplicatedStorage.FoodModels.<Id>`. Each
  food becomes one MeshPart with a SurfaceAppearance using Forge's `_Color.png` + `_Roughness.png` (matte, roughness
  0.91 to 1.0). The pivot is the base centre.
- Uploaded maps (colour / roughness):

  | Food | Colour | Roughness |
  |---|---|---|
  | Seeds | 92353991599870 | 119088091882248 |
  | Berries | 86924865398592 | 126787523998255 |
  | Beetle | 129354882714053 | 126901635342470 |
  | Worm | 115247266325786 | 132547129765380 |
  | Clover | 81090249594813 | 80373647862616 |
  | Carrot | 139846633265353 | 93954672846163 |
  | Egg | 100248608418156 | 95731133964727 |
  | Meat | 101698508407780 | 131191409854446 |
  | Fish | 136540484990711 | 100391159987176 |
- `GrowController` drops each piece onto the ground under its server point. It raycasts and skips `Map.Props`,
  the food itself and characters, and water counts as ground, so fish lie on the pond. The server keeps the
  floating point for reach.
- Playtest: 400 of 400 pieces were meshes (no fallback balls). The worst gap between pivot and ground was 0.00
  studs, and no piece was missing ground under it.

## Biomes (GrowConfig.Biomes, keyed by FoodZone part name)

| Zone | Shown as | XP | Food (weight) |
|---|---|---|---|
| Meadow | Meadow | 1x | Seeds 30, Berries 25, Worm 20, Clover 25 |
| WestGlade | Old Woods | 1.5x | Beetle 35, Worm 20, Berries 20, Egg 25 |
| SouthGlade | Carrot Field | 1.5x | Carrot 40, Clover 25, Seeds 15, Meat 20 |
| Lookout | The Lookout (Danger) | 2.5x | Egg 35, Meat 35, Beetle 15, Berries 15 |
| Pond | The Pond (Danger) | 2x | Fish |

- Every diet in AnimalConfig can eat in at least one zone. The Fox finds almost nothing in the Meadow (worms only),
  so it has to move on: that is the point.
- **Codex's food-drift bug is fixed.** Each zone is filled to a fixed quota per kind, and an eaten piece comes back
  as the same kind. Before, eaten food came back as a random kind, so uneaten kinds slowly took over every slot.

## Pacing (GrowConfig.Need = 60, 280, 1200, 2500, 4500, 7000) and streaks

Pacing was measured with a bot that walks straight to the nearest piece it can eat. That is faster than a
person, so real times run longer.

| Need tried | Result | Changed to |
|---|---|---|
| 30 / 80 / 200 | Mouse full in 16.7 s, Rabbit about 30 s, Fox under 60 s | 60 / 200 / 500 |
| 60 / 200 / 500 | Mouse 31.5 s, Rabbit 45.8 s | Rabbit 280 |
| Fox at 500 in Old Woods | Full in under 57 s (about 8.6 XP/s) | 1200 (about 2.3 min there) |

- Tiers 4 to 6 are scaled from those rates. They are untested because the max tier is still 3.
- Streak: bites within 4 s of each other count up the `Streak` player attribute, and from the 5th bite on, XP is
  ×1.25. Seen climbing to 6 in play. There is no streak UI yet; the attribute is ready for Rook's HUD.

## PvP counterplay (PreyConfig)

How a bite works now:
1. The eater locks on to an animal in reach and in front of it (dot of its look direction ≥ 0.2).
2. Both players get `PreyWarn` { Eater, Prey, Time = 0.35 }.
3. 0.35 s later the bite lands only if the prey is still in reach, in front, and not protected.
4. The eater then has a 1 s cooldown, hit or miss.
5. The bitten animal gets `EscapeUntil` = 0.75 s in which nothing can bite it.

Tested against an NPC with a lot of health:

| Test | Result |
|---|---|
| Prey behind the eater for 1.5 s | 0 bites |
| Prey in front | First bite 0.55 s later, then one every ~1.5 s (warning + cooldown + tick) |
| Prey moved behind again | Bites stop |
| Dodge: in front 0.2 s, then out of reach | 4 tries, 0 bites |
| EscapeUntil set 3 s ahead | No bite until it ran out |

Two-player test: Fox vs Mouse. The Mouse died 0.53 s after stepping in front, and the Mouse player's screen
flashed red during both wind-ups.

## Reading danger (PreyController, client)

- Markers over every animal within 45 studs: green ▼ = you can eat it, red = it can eat you, grey = same tier.
  The marker of the animal you are biting turns white and pops during the wind-up.
- **HUNTED!** banner plus an edge arrow pointing at the predator. It shows when a bigger animal within 30 studs
  closed in during the last 0.25 s, or is within 15 studs, and holds for 1.5 s so it doesn't flicker.
- The screen edge flashes red while a bite is winding up on you.
- Tested with NPC Mouse / Crow / Wolf around a Fox: the colours were right, and HUNTED came on while the Wolf
  closed in.

## Respawn (PreyService)

- A new character gets `SpawnShieldUntil` = 8 s (a "PROTECTED" tag shows on screen). It can't be bitten, and the
  shield ends the moment it starts a bite itself. Tested: a shielded target took no bites, and the player's own
  shield cleared on attack.
- Safest spawn: if anything bigger is alive, the character moves to the SpawnLocation furthest from it. Tested:
  with a Wolf parked on Spawn4, all three respawns used Spawn2, the opposite one.
- Repeat kills: killing the same player again within 60 s pays nothing. Two-player test: the first kill paid
  +5 coins and +30 XP, the second paid +0 / +0.

## Gotchas

- `mcp__Roblox_Studio__execute_luau` can't reach localhost: "domain 127.0.0.1:xxxx is not in the Assistant HTTP
  allowlist". The `robloxstudio` MCP's `execute_luau` can. Use it for importers and pushes served over
  `python -I -m http.server`.
- In this PC's hidden Studio window, "Frame" / "Render" Scheduler jobs don't run. Set the LocalPlayer attribute
  `PerfStats = "Drive"` to test them. The Scheduler tier for per-frame UI is "Frame"; there is no tier called "Render".
- When `execute_luau` requires Net, it loads its own copy of BridgeNet2, so bridges fired from it never arrive. Test
  through real play, or use `robloxstudio eval_server_runtime`, which uses the live require cache.
- `robloxstudio multiplayer_playtest` (2 clients) works here. It is the way to test anything player-vs-player.

## Still open

- No streak or biome-name UI yet (Rook's HUD); the `Streak` attribute and `GrowConfig.Biomes[...].Name` are ready.
- Must-have 4 (an ability for each animal) and 7 (flight updrafts, perches, per-bird tuning) are not built yet.
- No screenshots: this PC's Studio viewport doesn't draw. Forge's PC can capture the food on the ground.
