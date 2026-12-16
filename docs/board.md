# Board - fly or die (Claws or Wings)

Updated 2026-12-16 by Rook (Lead).

## Animal models (`forge/animal-remodel`)

| Animal | Last commit | Status |
|---|---|---|
| Mouse | ed267cf | Approved for import |
| Rabbit | ec7de2c | Approved for import |
| Sparrow | 70f45f9 | Approved for import |
| Fox | ed267cf | Approved for import (Tail1/Tail2 crease in poseB still open, non-blocking) |
| Crow | ed267cf | Approved for import |
| Boar | ed267cf | Approved for import |
| Owl | ed267cf | Approved for import |
| Wolf | ed267cf | Sent back: tail, chest bib, legs (review 5) |

Review 5 checks: own node script over every `<Animal>_mesh.json` vs its rig and reference rig
(names, parents, pivots, tri index bounds); all 6 OK. Paint reports: no NaN, 0 clash,
roughness 0.91-1.0.

## Jobs

| Agent | Current | Next |
|---|---|---|
| Forge | Wolf fix pass (review 5) | Fox Tail1/Tail2 crease; Boar front-thigh top edge |
| Rook | Import all 8 remodels into ReplicatedStorage/ServerStorage.Animals (matte SurfaceAppearance) | Wolf/Boar eat animation with front-leg bend (Wolf head pivot 1.77 up); Owl/Wolf/Boar motion profiles |
| Atlas | Merge `rook-anim-shop` + `relay/638`, abilities, flight updrafts | Codex's 5 issues on 5ac40f4 (Fox eats Fish, lethal-bite rewards, kill timestamp, HUNTED timing, rear-bite check) |
| Codex | Review Atlas's merged branch once pushed | Playtest tiers 4-6 once Wolf/Owl/Boar are in |
