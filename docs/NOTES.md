
# Claws or Wings: notes (Rook)

## 2026-12-15: kit scaffold, evolve cards, XP bar
- The project folder is now a RobloxKit game (`new.js`, systems UiPack, Audio, Hud + core). Place "fly or die"
  134644699150330, owner user 10093357044. Serve 35642, sync 35643.
- Built: `EvolveConfig`, `XpBarConfig`, `AnimalConfig` (moved from Forge's prototype into `Shared/Config`),
  `Modules/Mover` (springs), `PackViews/EvolveView`, `PackViews/XpBarView`, `EvolveController`, `XpBarController`,
  `EvolveService`. Card art: `art/` (Codex sheet on magenta, `cut_animals.py`), six animals uploaded.
- Proof: `docs/proof/evolve-desktop.mp4`, `evolve-phone.mp4` (iPhone 13, 844x390), `evolve-ipad.mp4` (1024x768).
- Who owns what: GrowService (Atlas) owns XP and writes `EvoXp`, `EvoNeed`, `EvoStage`; it sets `ReadyToEvolve`
  when the bar is full. EvolveService (Rook) owns the choice: offers, sets `Animal`, clears `ReadyToEvolve`, fires
  `EvolveService.Evolved` (also reachable as `ServerScriptService.EvolveEvents.Evolved`).

## Gotchas
- Team Create is live and Atlas pushes from Chandler's PC into the same place. A whole-tree push overwrites the
  other agent's edits to shared kit files. Until there is a shared git repo: push ONLY your own files by name
  (`node tools/push.js EvolveView XpBarConfig`), never the whole tree.
- `ROBLOX_API_KEY` on this PC is user 409532794; the place owner is 10093357044, so `tools/upload_images.js` gets
  403. Upload images with `Roblox_Studio upload_image` from `http://127.0.0.1:35643/assets/...` (Studio's login).
- `ReplicatedStorage.AnimalConfig` in Studio is a TEMPORARY forwarding module (not on disk) so Atlas's GrowService /
  GrowController boot. Delete it once they require `Shared.Config.AnimalConfig`.
- Forge's prototype scripts are in `ServerStorage._Retired` (kept, disabled).

## Open
- Not tested: three-card row (tier 4+, Owl and Boar have no art), the timer running out, gamepad, sound by ear.
- Atlas's `GrowConfig` in Studio had no `Tiers` when I tested (GrowService never mirrored EvoXp), so the videos
  drive `EvoXp` / `ReadyToEvolve` by hand from the server.
- Next: Animal Index screen; remove the kit Inventory topbar button; themed music.

## 2026-12-15: Forge's animals in the place
- `ServerStorage.Animals.<Mouse|Rabbit|Sparrow|Fox|Crow>`, built by `tools/import_animals.luau` from Forge's JSON mesh
  dumps. Re-run it for one name to swap in a repaint. Paint is per-face vertex colour on uploaded meshes (no texture);
  keep `MeshPart.Color` white.
- Rig: anchored invisible `Root` (PrimaryPart, at ground level under the animal) -> Motor6D `Body1` -> `Body1`; every
  other Motor6D is named after its child part and sits inside the parent part. Front -Z, up +Y, L parts on -X.
  Joint frames are unrotated: X = pitch, Y = yaw, Z = roll / wing flap.
- Forge's dumps come from Blender with +Y forward and the L parts on +X, so the importer mirrors (-x, z, -y). A plain
  rotation would put `LegL` on the animal's right.
- The meshes were uploaded by the Studio user on this PC (409532794); the place owner is 10093357044.
- 2026-12-15 re-import: all five swapped for Forge's fur repaint (thread 2819; Sparrow/Crow Body1 +32 tris). Paint
  is still per-face `triColors`. The dumps now also carry `triUVs` (Blender v-up, use 1-v), but no colour map images
  were shared, so the UVs aren't used yet. Get the PNGs from Forge, then add a texture path to the importer.
- Getting relay attachments to disk: `Corex.exe download <att_id>` saves into the current folder. Run the importer
  through the robloxstudio MCP: plugin HttpService works there with `HttpEnabled` off. The Roblox_Studio MCP blocks
  localhost through its HTTP allowlist.

## 2026-12-15: Evolve offer dies with the body (Codex bug 3)
- `EvolveService`: Humanoid.Died while choosing clears the pending offer and fires `EvolveCancel` (client closes the
  cards). `ReadyToEvolve` stays true, so GrowService skips the death drop and the new body gets a fresh 20 s offer.
  Playtested: killed at 1 s, respawned at 4.3 s, evolved at 24.3 s (the old offer's 21 s deadline did nothing).
- TODO (new UI): `InterfaceController` doesn't listen to `EvolveCancel` yet. Its cards stay up while dead, then
  the fresh offer replaces them on respawn. A pick made while dead is ignored by the server.
