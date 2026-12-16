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

# Gameplay pass 2: abilities and better flight (Atlas, 2026-12-16, place v39)

Branch `relay/634-in-fly-or-die-merge-rook-s-fork-branch-r` merges Rook's `rook-anim-shop` (Swickman1 fork, 70524d3:
animations and the Camp Shop screen) with pass 1 above (`relay/638-…`, 5ac40f4). Both merges were clean and check.js
passes. Before the push, Studio matched the merge on 247 of 248 existing scripts. The exception is `SoundController`,
which is different in Studio and not in git (someone edited it in Studio only); I left it alone for its owner.

## Abilities (Codex must-have 4): AbilityConfig, AbilityService, AbilityController, Interface/Ability

How to use one: press Q (X on a gamepad) or tap the round button. On touch it sits left of the jump / Up-Down pad;
on desktop it sits bottom right with a "Q" chip.

How it works:
- The client moves its own character at once.
- The server keeps the real cooldown (`AbilityReadyAt`) and handles what other players feel.
- A new animal starts with its ability ready.
- During the cooldown, the Sun colour fills the button back up from the bottom with the seconds left in the middle.
  The button pops when it is ready again.

| Animal | Ability | Cooldown | What it does | Solo playtest |
|---|---|---|---|---|
| Mouse | Scurry | 7 s | WalkSpeed ×1.8 for 1.6 s | 8 → 14.4 → back to 8; a press during the cooldown did nothing; server cooldown 6.4 s left after 0.6 s |
| Rabbit | Dash | 6 s | 75 studs/s along the look direction for 0.28 s | moved 27.7 studs forward in 0.5 s |
| Sparrow | Burst Climb | 8 s | climbs 40 studs/s for 0.7 s, launches from the ground, +25 stamina (server too: `FlightService.Refund`) | flying from the ground, rose 26.9 studs in 0.8 s, no stamina spent |
| Fox | Pounce | 8 s | a leap; for 1.2 s the next bite lands at once, ignores facing, reach ×1.5, off the ground too | prey 9 studs to the side: 0 bites in 1.5 s, then one instant bite on the pounce; `PounceUntil` cleared |
| Crow | Food Call | 10 s | gold ✦ over the 12 nearest pieces it can eat within 90 studs, for 6 s | 12 marked, 0 left after 6.4 s |

Tier 4 to 6 animals have no ability yet, and no button shows for them (checked with the Owl).

## Flight (Codex must-have 7): FlightConfig, FlightController, FlightService, Ground

- **Gliding drains half.** With no Up held (drifting or diving), stamina drains at `Glide` 0.5 of `Drain`. The
  server drains fully only while the bird is actually rising (its velocity Y > 1), so it never spends less than
  the client. Test: Sparrow gliding drained 6.25/s on the client and 6.45/s on the server, against 12.5 flapping.
- **Perches refill twice as fast.** A bird standing on anything tagged `FlightPerch` (8 Perch props) refills at
  `Perch` ×2, and `FlightController.State.Perched` shows it. Test on the client: 50.2/s on a perch, 25.1/s on the ground.
  Test on the server: 49.2/s and 24.6/s.
- **Ridge updrafts.** 7 invisible 60×140×60 columns tagged `Updraft` (`tools/map/updrafts.luau`): six along the
  northern ridge's south face and one on the Lookout's south cliff. Rising feathers (the game's own feather art)
  show where they are. Inside one, a bird rises an extra `Lift` 16 studs/s and spends no stamina, and the server
  doesn't drain or cap it.
  - Test: a Sparrow gliding in climbed about 13 studs/s with nothing pressed, and lost stamina only in the 0.5 s
    outside the column.
  - The first columns were 34 studs wide, and a gliding bird crossed one in 1.7 s, so they were widened to 60.
- **Each bird has its own tuning.** New Sink / GlideSpeed values per bird:
  - Sparrow turns faster (240).
  - Owl: slow and floaty.
  - Eagle: fast with wide turns.
  - Dragon: heavy and climbs hard.
  - Test: Owl gliding drained 3.50/s, sank 1.60/s and flew forward at 15.0 studs/s, exactly its row.

## Testing gotchas

- Use the `robloxstudio` MCP's `eval_client_runtime` / `eval_server_runtime`. They run inside the live game with
  its loaded modules, so `require(...AbilityController).Use()` presses the real ability. `AbilityController.Use` is
  public for this.
- If you take stamina away only on the client in a test, the server's own count stays near 100, so its refill
  looks slow. Lower it with `FlightService.Refund(player, -70)` on the server too.

## Still open

- No ability for tiers 4 to 6 yet (Wolf, Owl and Boar are coming from Forge).
- The Up / Down / ability buttons have not been tried with a real finger. The UI is built on the GameUI pack style,
  but there is no phone screenshot from this PC (its viewport doesn't draw).

# Codex review fixes (Atlas, 2026-12-16, place v42)

1. **The Fox eats fish** (`AnimalConfig.Diets.Fox` adds "Fish"; the menu text says "Mice, eggs, fish"). The pond's
   2x XP had no tier-3 eater. Tested: at the pond the Fox ate 2 fish and got +140 XP and +10 coins (35 x 2 each).
2. **Only the killing bite pays** (`PreyService.bite`). The old `Humanoid.Died` + `lastBite` payout is gone. Tested: a
   bite takes a 200-hp mouse to 130, then something else kills it: +0 for the Fox. A bite that kills pays (+5 coins,
   +30 XP for a Mouse).
3. **Every kill of the same player restarts the RepeatKill clock, paid or not** (`PreyService.pays`). Tested in a
   2-player game with RepeatKill set to 20: kills at 0, 15 and 30 s paid nothing, and 52 s paid. The old clock
   only restarted on paid kills, so it would have paid at 30.
4. **HUNTED shows at once within Hunted / 2 (15 studs)**, and from 15 to 30 studs it still needs the hunter to be
   closing in. The 1.5 s hold now also runs past 30 studs (`PreyController.update`). Tested with a 2-player game and
   a solo NPC Wolf. When the hunter appeared at 12 studs, the warning showed on the first frame. After it jumped to
   40 studs, the warning held 1.5 s and then hid. A hunter closing from 29 studs turned the warning on at 27.
5. **The front-only check runs at any distance above 0** (`inFront`: below 1e-3 studs counts as on top; it was
   1 stud before). Tested: prey 0.5 studs behind gets no bite in 2.5 s, and prey 0.5 studs in front gets bitten.

Gotcha: the new `bite()` function and the wind-up local in `land()` first shared a name, and every bite errored
with "attempt to call a table value". That local is now `windup`.
