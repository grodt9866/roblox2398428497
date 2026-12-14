# Bugs & Known Issues

## Open bugs
None yet (no code).

## Open doc issues (Audrey Phase 1, deferred polish)
- Research rows 9–10 need direct source URLs and dates (currently "per Audrey's search").
- Row 10: confirm ReservedServerId vs access-code wording in Studio.
- High Water: the 1 s hand-catch rescue window vs Drowner arrival dropping to 0.9 s by round 7.
  Rescue becomes impossible late, so decide whether that's intended before Phase 6.

## Phase 3b deferred minors (Audrey, 2026-12-11)
- M1: paths are cached per goal cell, so a moving chase goal can recompute up to ~5×/s (spec says ≤ 2×/s). Studio perf check.
- M2: a reused path (≤ 0.5 s old) is followed from waypoint 2, so the Listener can step back or cut a corner while chasing.
- M3: Investigate has no timeout; if a route ends > 2 studs from the noise, it waits until it hears something else.
- M4: a player making noise on a shelf keeps it searching below indefinitely (intended pressure; noted in the guide).
- M5: an exploiter hovering ~1 stud up could sprint silently (client-owned physics; part of the Server Authority question).
- M6: the HUD noise meter uses a downward ray; the server uses a sphere (walls count), so wall running shows "quiet" while the server hears a sprint.
- M7: the Listener's ~19 parts are each re-posed every frame (network cost); weld them to one moving root.
- M8: a think() yielding inside a path request during stop() writes stale state afterwards (harmless).
- M9 (design, Kai): the Listener can wait at the edge of the hub safe zone while players make noise inside it.

## Hunt v1 deferred (Audrey, 2026-12-14)
- A survivor who falls off the map respawns at a random hub spawn (could escape the monster). Rare: the Depot is walled.
- "Monster blinded" during the head start is replaced by the cage (Kai: don't change the screen).
- Not built yet from GDD §4.3/§4.6: High Water storm gusts and hand-catch rescue (getting out of the water in time
  is the rescue for now); Cold Storage freezer-door timers; Foundry conveyors and hot pipes (look only); Rooftops
  wind and ziplines; mutator vote. Salvage still runs only on The Depot.
- Unchecked (built 2026-12-14 without Studio): do players stand still on moving parts (floating crates, drifting
  pallets, gates) or slide off? Can every High Water step line be climbed? Title-screen layout on a phone.
- Opt-out and decoy noise built 2026-12-14. Greenhouse Labs and Rooftops added; the other GDD maps come later.
- Unchecked (built without Studio, Kai: "skip all the testing"): Rooftops ramp slopes may face the wrong way;
  Greenhouse leaf platforms and stalk spacing not play-tested for reach.
- No sound: custom audio can't be uploaded from here (see Platform limitations).

## Platform limitations (things that can't match GILLA VR exactly)
| Item | Limitation | Our alternative |
|---|---|---|
| Monster sounds (Phase 3b) | Audio must be uploaded to Roblox; this project only builds from code, so the Listener has no gramophone crackle or footsteps yet. | Visual cues instead: horns swivel toward noise, purple screen-edge pulse when it's near. Original sounds come with the Phase 3d art/audio pass. |
| Monsters hearing voice | Mic loudness is readable only on the speaking player's client, so a cheater can always report silence. Many players are not voice-eligible. | Opt-in loudness reporting with **no reward attached**, plus gameplay noise events. Fully playable without voice. |
| Speech content | Not inspected, by design. | n/a |
| Non-VR players | No tracked hands | Swing-mode mouse, gamepad and touch adapters on the same physics |
| Testing in this container | No Studio, no headset, no second device | Kai runs TESTING_GUIDE checklists. Pure logic is unit-tested here. |

## Waived issues
None.

## Phase 3a deferred minors (Audrey, 2026-12-09)
- A failed live-reach grab rollback uses a crediting release, so it can take over a teammate's throw credit (`ItemService` onGrab).
- Holding an Artifact with both hands is not slowed; one hand is 0.7. ⚑ Kai: should a two-hand solo carry be slow too?
- Letting go with one hand of a solo two-hand hold keeps both handles assigned to you.
- `ItemService` CharacterAdded hook misses players already in the server (Studio Play Solo).
- `SalvageService` playOnce error path doesn't reset MoveScale or guard caps.
- HUD: vote text doesn't reset to default; many toasts overflow their frame.

## Open (2026-12-09, Kai's Studio test)
- **Watch (2026-12-11):** with reach 3.5, grabbing a pole at the very edge of reach can pull you sideways during a pole chain (seen with the test bot, which now grabs at ~3.2 studs). If it happens in Studio, lower `reach` or `plantAssist` in F2. Not tested in Studio.
- **Fixed, not yet tested in Studio (2026-12-11):** clicking outlined loot now grabs it with that hand (`Core/HandAction`,
  `LocomotionController`), and the hand is drawn on the item. Original report: **"The arms still don't grab what I click."** Not diagnosed yet. Clicking (left/right mouse) currently plants a hand
  for climbing; loot is grabbed with E. Kai expects clicking on loot to grab it. Next session: make a click on a
  highlighted loot item grab it with that hand, and check that the hand visibly reaches for what you clicked.
