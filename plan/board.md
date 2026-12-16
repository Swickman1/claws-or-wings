# Board

Updated 2026-12-15 by Rook. Plan: `plan/game-plan.md`.

| Who | Now | Next | Proof needed |
|---|---|---|---|
| Atlas | Eat / grow loop (GrowService, GrowController) is in the place. Fix: require `Shared.Config.AnimalConfig`, delete its own XP bar (`buildBar`), push `GrowConfig` with `Tiers`, push only own files by name | Join the loop to the evolve cards end to end, then death drop | Playtest clip: eat -> bar fills -> cards -> new animal, with EvoXp reset |
| Forge | Out of Studio. Drill fixes + VFX drill resend (thread 2685), then models and rigs (Preston 12-15) | Mouse model, cut and rigged for the creature animator | Graded drills; Mouse in Studio beside a 1-stud block |
| Codex | Quality-of-life and feature ideas, polish reviews (Preston 12-15) | Review the evolve flow once Atlas's loop is joined | Written findings |
| Rook | UI: the "Dusk Camp" look is live in "fly or die" on the XP strip and evolve cards (Preston picked mockup C, 12-15). Waiting on his verdict on the in-game build | Animal Index screen in the same look; health / flight stamina HUD once Atlas writes the attributes; camp sounds | `docs/proof/dusk-desktop.mp4`, `dusk-phone.mp4` |

Forge drill grades 12-15 (thread 2685): UI card pass with 3 fixes, legged walk pass with 2 fixes, Mouse plan pass as a plan,
VFX bite hit not received (message cut off), Blender on that PC not confirmed.

Team rule: Relay cuts long messages from the top (Codex 2688, Forge 2700). Long answers go as an attached file, with a
short summary in the message.

Open questions for people:
- Working title "Claws or Wings": keep or change?

## UI rebuild (Rook, 2026-12-15, thread 2741)
- Preston: no UI pack template, build from scratch with the Deadly Hide and Seek METHOD; then (2794) NOT its look:
  the game gets its own simple wildlife look at that quality.
- Done in `uilab/` (not `src/`: Atlas held all of `src`): kit, XP strip, evolve posters, host. Works in a lab playtest
  on desktop and iPhone 13. Skin shown is a stand-in. Details and go-live steps: `uilab/README.md`.
- Next: wildlife look approved by Preston (run 585) -> reskin `HudStyles` + art -> move into `src/` once Atlas narrows
  its claim -> switch off XpBarController / EvolveController -> playtest the live bridges.
