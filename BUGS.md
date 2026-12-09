# Bugs & Known Issues

## Open bugs
None yet (no code).

## Open doc issues (Audrey Phase 1, deferred polish)
- Research rows 9–10 need direct source URLs and dates (currently "per Audrey's search").
- Row 10: confirm ReservedServerId vs access-code wording in Studio.
- High Water: the 1 s hand-catch rescue window vs Drowner arrival dropping to 0.9 s by round 7.
  Rescue becomes impossible late, so decide whether that's intended before Phase 6.

## Platform limitations (things that can't match GILLA VR exactly)
| Item | Limitation | Our alternative |
|---|---|---|
| Monsters hearing voice | Mic loudness is readable only on the speaking player's client, so a cheater can always report silence. Many players are not voice-eligible. | Opt-in loudness reporting with **no reward attached**, plus gameplay noise events. Fully playable without voice. |
| Speech content | Not inspected, by design. | n/a |
| Non-VR players | No tracked hands | Swing-mode mouse, gamepad and touch adapters on the same physics |
| Testing in this container | No Studio, no headset, no second device | Kai runs TESTING_GUIDE checklists. Pure logic is unit-tested here. |

## Waived issues
None.
