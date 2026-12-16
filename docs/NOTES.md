# AnimalEvolve - notes

## State (2026-12-15)
- Game place: "fly or die", placeId 134644699150330 (Team Create; Rook edits it too).
- Eat / grow / death loop is in the place and playtested (Studio solo): Mouse -> Rabbit -> Fox, death drops
  Fox -> Rabbit (40/80) -> Mouse (15/30). Both picks were the 20 s timeout; clicking a card was NOT tested
  (Studio viewport was not rendering).
- My files: `GrowConfig`, `GrowMath`, `Services/GrowService`, `Controllers/GrowController`,
  `Workspace.FoodZones.Meadow` (invisible, tag `FoodZone`, 120x120 at spawn).
- Contract (changed by Rook 2026-12-15): GrowService owns XP (`EvoXp` / `EvoNeed`, `GrowConfig.Need`) and sets
  `ReadyToEvolve`; Rook's EvolveService offers the choice and fires `Evolved`. `givexp` calls `GrowService.Give`.
  Re-read Rook's scripts in the place before changing the loop: they move.
- Sound error fixed (`SoundController.PlayUi`, Rook's fix): XP gain and evolve sounds play with no errors.

## Careful when pushing
- Rook's modules are only in Studio, not in `src/`: `check.js` shows 3 broken require paths for that reason.
  Do NOT push all of `src/` (it would overwrite Studio-side edits to kit files); push named Grow* files or diff first.
- The MCP blocks Studio HttpService to 127.0.0.1, so the diff / pull snippet in `tools/PUSH.md` fails from
  Assistant tools; this session wrote script Source directly and checksummed it against disk.

## Open
1. Pick Crow / Sparrow by hand, and two players racing for one berry: not tested.
2. No animal bodies yet (scaled avatar); food is placeholder balls; no flight; players cannot eat each other.
3. Game needs its own playlist (`check.js` `kit-default-music`).
4. Git: no commit identity and no remote yet.

## Flight v1 (FlightConfig / FlightController, in place)
- Numbers from Codex's flight-spec.md (Sparrow 8 s, Crow 10 s). AnimalConfig.flightTime (4 / 7) disagrees and is unused.
- Plain client-side constraints, not the CCL / Server Authority setup the spec asks for; the server only refuses a midair bite.
- Not done: spec camera, perches, shift-lock off. Plain stamina bar and touch buttons, to be restyled with the new UI.
- Studio key simulation does not reach InputActions while minimized: test with InputAction:Fire.

## Animal models (in place)
- Rook imported Forge's five into ServerStorage.Animals.<Name> (Motor6D rig, invisible Root at ground level). Importer: Rook's import_animals.luau (not on this disk).
- AnimalBodyService puts the model on the character and hides the avatar; size = model's own size at the start of its tier, grows with the character. No animation; the hitbox and camera are still the avatar's.

## Animals eating each other (PreyService / PreyConfig, in place)
- Server-only: a higher tier bites any lower tier in reach every 0.6 s; flyers must be grounded; shielded/choosing players skipped.
- Health = AnimalConfig health x10, bite = bite x10 (so a Fox kills a Mouse in one bite). Kill pays half the victim tier's bar.
- Models tagged AnimalNpc with an Animal attribute count as prey (test dummies; later wild animals).
- TODO: bite feedback (sound, flash, damage number), maybe a bite button instead of auto-bite.

## Flight / land-to-eat hardening (2026-12-15)
- Ground checks (client FlightController and server GrowService) skip every character: landing on another animal is not landing.
- Flight hands AutoRotate back to the humanoid it took it from (no lookup through the attachment's parents).
- Up held while becoming a bird no longer launches on the first frame.
- Unknown Animal ids read as the start animal in GrowService / GrowController instead of erroring.
- Open from Codex's list: Space jumps below 30% stamina, client-side flight physics, HUD marker/arrow, speed-based camera, 4/7 vs 8/10 s flight times.
- Fixed Codex 1/4/5: birds can't jump (Space is flight only), stamina bar has a 30% relaunch mark, a ▼ at 25% or less and 16 px text, and the camera zooms 10-14 studs with flying speed (FlightConfig.Camera) and gives the player's zoom back on landing.
- Still open: flight runs on the player's own computer (not cheat-proof); 4/7 vs 8/10 s flight times wait on Preston.
- Codex test-pass fixes: one ground check for everything (Shared/Modules/Ground: skips characters and AnimalNpc, walkable only). Server eating/bite gap is FootGap + ServerGap (0.95 studs, was 2). Falling off a ledge drains stamina.
- FlightService (server): own stamina per bird from its own ground checks (attribute FlightStamina); empty for 0.5 s -> a bird can't climb more than 3 studs (PivotTo back down). A guard, not CCL server authority.
- Death cancelling a pending evolve: Rook's EvolveService, handed to Rook (thread 2819).

## Map layout (tools/map/build_map.luau, in place)
- Island ~800 studs across, sea level 0, invisible walls at +-470. Meadow centre (4 spawns, food), forest ring, West/South glades (food), northern ridge with Lookout plateau (food, perches), pond east (water y 4), sand shore.
- Workspace.Map: Spawns, Bounds, PropSlots (170 invisible markers, attribute Kind = Tree/Bush/Log/Stump/Rock/Perch/Reeds/Flowers; Perch tagged FlightPerch) for Forge's Blender props. Baseplate moved to ServerStorage._Retired.
- Lighting: ClockTime 16.4, warm Atmosphere, procedural Clouds, DoF off, GlobalShadows off (Preston taste). Sky is still the default one: needs our own sky art.
- Rerunning the script rebuilds terrain + Map (it clears terrain).

## Scenery props (tools/map/place_props.luau, in place v29)
- Forge's 14 props (Rook imported to ServerStorage.Props, one MeshPart each, pivot at base) fill all 170 slots in Workspace.Map.Props: Tree 87, Bush 29, Flowers 15, Rock 13, Log 12, Stump 8, Perch 4 (tagged FlightPerch), Reeds 2. Random variant + yaw (seed 11); Log keeps slot yaw.
- Forge's painted terrain: MaterialService CoW_* overrides (v27).
- NOT seen rendered yet (Studio viewport not drawing on AI_PC or Rook's PC): texture orientation unchecked.
- Rerun place_props.luau after re-importing props; it replaces Workspace.Map.Props. build_map.luau rerun rebuilds slots (then rerun props).
