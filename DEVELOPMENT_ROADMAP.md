# Development Roadmap — Project Simian

Gate for every phase: Audrey review → fixes → Kai accepts (or waives listed issues).
Verification levels as defined in CLAUDE.md.

| Phase | Status |
|---|---|
| 1 Research & planning | **In review**: docs drafted, Audrey review, awaiting Kai |
| 2 Character & movement prototype | Not started (needs Kai's approval of Phase 1) |
| 3 First playable facility (vertical slice + art milestone) | Not started |
| 4 Salvage expansion | Not started |
| 5 Hunt | Not started |
| 6 High Water | Not started |
| 7 Multiplayer & social | Not started |
| 8 Art & polish | Not started |
| 9 Progression & persistence | Not started |
| 10 Final QA | Not started |

## Phase 2: Character & movement prototype (detail)
Goal: Kai can play the movement on PC and in VR (and on a phone via a published private test
place) and decide whether it feels right **before any maps get built**.

Deliverables:
1. Tooling: Rojo project, StyLua, Selene, Lune test runner, `tools/build.sh` → `Simian.rbxl`.
2. `LocomotionCore` (pure) and Lune unit tests: push-off moves the body opposite to the hand, hands stop at walls
   (including a fast-swing tunnelling case), fling velocity is capped, a resting hand doesn't drift, climbing a vertical wall works.
3. Monkey rig v0, built from parts (no uploads needed): head with moving eyes, body, IK arms, hands.
4. Input adapters: VR, PC swing mode plus assisted run, gamepad, touch.
5. "Gym" greybox place: flat floor, steps, ramp, a climb wall, a 3-stud ledge, a gap to fling across,
   slippery panel, low tunnel, a few physics boxes to push/carry.
6. Basic multiplayer: other players' hands and arms visible and smooth. MovementGuard v0.
7. Spikes, written up in the dev log: (a) Humanoid-shell vs no-Humanoid, (b) Server Authority mode
   (paper evaluation + minimal test place → fork decision for Kai), (c) voice loudness readable from
   AudioAnalyzer (incl. the solo-test `AudioDeviceInput.Active` quirk).
8. Per-platform control schemes from GDD §3 (camera never shared with hands), VR comfort settings.
9. Tuning panel (dev-only key) to change reach, fling and friction live while playing.

Exit criteria: unit tests pass here. Kai has tested in Studio (solo and a 2-player local server),
**in VR (required: the game is VR-first; if Kai has no headset available, this must be recorded as
a waiver in BUGS.md)**, with PC, a gamepad, and one touch device (or the emulator, recorded as such), and says
the movement direction is right.

Not in Phase 2: meshes, monsters, loot economy, UI beyond the tuning panel and a controls hint.

Rough effort (Claude working time, excluding Kai's test turnaround): Phase 2 ≈ 2–4 sessions,
Phase 3 ≈ 4–6, each mode ≈ 3–5, polish and QA open-ended. These are estimates, not promises.

## Phases 3–10 (summary)
- **3**: Small facility (hub, 1 finished room, 3 halls), lighting, loot and carrying, recycler, the
  Listener, objective HUD, **minimal PlayerData with session locking** (Studio-only store) so the
  anti-dupe economy is tested with real saving from day one. **Art milestone**: first mesh monkey, one monster model, finished hall
  and room, example UI. Kai approves the look before scaling up.
- **4**: All Salvage zones, keycards and doors, Warden and Ceiling Thing, run objectives, XP.
- **5**: Hunt: fair monster queue, head start, sonar, lunge, capture, spectate, telemetry.
- **6**: High Water: sinking/moving platforms, the Drowner, 7-round scaling, results.
- **7**: Lobby polish, reserved-server matchmaking, parties, voice and voice-noise opt-in, reconnects.
- **8**: Mesh/animation/sound/VFX/UI polish pass across everything.
- **9**: Persistence hardening (migrations, load tests), cosmetics shop, unlocks, achievements, daily challenges, settings save.
- **10**: Full QA matrix on every platform, security review, performance pass, Audrey final review.
