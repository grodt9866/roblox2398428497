# Roblox technical research (Phase 1)

Researched 2026-12-09 from search snippets of official docs and DevForum (create.roblox.com could
not be fetched directly from the cloud environment). **[unverified]** marks items to spot-check.

Tags: [search-verified] = found in an official-doc or DevForum snippet, 2026-12. [unverified] =
background knowledge or a conflicting source. Nothing here is Studio-verified yet. Every row gets
re-checked in Studio during Phase 2. Rows without a tag are search-verified.

## Summary table
| # | Feature | Verdict | Notes |
|---|---|---|---|
| 1 | Head and hand tracking | **Reproduce closely** | `VRService:GetUserCFrame(Head/LeftHand/RightHand)` and `UserCFrameChanged`. Drives any parts we like. |
| 2 | Arm locomotion | **Reproduce closely (custom code)** | No maintained Roblox module exists. We port the *algorithm* (Gorilla Locomotion, MIT) to Luau ourselves. |
| 3 | Roblox AvatarGestures (built-in VR IK) | **Don't use** | Many reported bugs, and it's designed for walking avatars. We drive our own rig. |
| 4 | Haptics | Reproduce | `HapticService:SetMotor(Gamepad1, VibrationMotor.LeftHand/RightHand, x)` on Quest. |
| 5 | Non-VR arm control | **Adapt** | No tracked hands, so mouse, gamepad and touch produce hand targets (see GDD §3). |
| 6 | Proximity voice | Reproduce where eligible | Age check required for all chat since Jan 2026. Many players won't have voice, so the game must work fully without it. |
| 7 | Monsters hearing voice | **Adapt** | `AudioAnalyzer.RmsLevel` on the player's `AudioDeviceInput` works **only on the client**. The client reports its *own* loudness, so the value is spoofable: a cheater can always report silence. That's why voice-as-noise carries **no reward** (GDD §5). Loudness only, never content. Opt-in setting. Reports of stuck-at-0 values exist, so needs an early test. |
| 8 | Speech content | **Not used** | A Speech-to-Text API exists, but we won't inspect what players say. |
| 9 | Cheat-resistant physics | Adapt + **early decision** | Default: client owns its character physics (responsive, exploitable) plus server sanity checks. **Server Authority** mode (`Workspace.AuthorityMode`, prediction/rollback) has a "[Full Release]" DevForum post (2026). Prerequisites per Audrey's search: StreamingEnabled, fixed simulation, Input Action System, next-gen replication. It warns about physics jitter. It is an architecture fork, evaluated in Phase 2. [search-verified, not Studio-verified] |
| 10 | Matchmaking and parties | Reproduce | `TeleportService:ReserveServer` plus `TeleportAsync` with the access code for groups. Players can't follow friends into reserved servers, so parties are teleported together. MemoryStoreService queues. **[unverified details]** |
| 11 | Persistence | Reproduce | DataStore `UpdateAsync` plus session locking (or the ProfileStore library). Limits are now per experience. |
| 12 | StreamingEnabled | Use, with care | On by default. Monsters and loot must not depend on far parts being streamed to the client. |
| 13 | Custom meshes and animations | Reproduce, **needs Kai's account** | Meshes and animations must be uploaded as assets owned by the game's owner (user or group). I can author files here. Uploading needs Studio or an Open Cloud API key. |

## Tooling verdict
- **Available here:** git, Node, Python, cargo. Rojo, Lune, StyLua and Selene are all **listed** in the
  crates.io index (checked 2026-12-09). Actually building them is the first Phase 2 step and is
  not yet verified. GitHub release downloads are blocked by the network policy.
- **Recommended:** Rojo 7.x (filesystem ↔ Studio), Lune (run pure-Luau unit tests here),
  StyLua (format), Selene (lint). Rokit pins versions on Kai's machine.
- **Not available here:** Roblox Studio (no Linux support), any headset, any second device.
- **Possible headless engine tests:** Open Cloud **Luau Execution API**
  (`LuauExecutionSessionTask`) runs Luau on a real Roblox server for a published
  place. It needs Kai's API key (universe/place scope). Announced as beta (2024); current status [unverified]. Optional, decide later.
- Test framework: plain Lune test runner for pure logic (no dependency needed). Jest-Lua only if we
  adopt the Luau Execution API.

## Biggest technical risks (ranked)
1. **Movement feel over the network.** Client-simulated arm physics must feel tight locally *and*
   look smooth to others. Mitigation: client ownership, other players' hands interpolated, early
   multi-client test.
2. **Non-VR controls being fun.** Mouse, touch and gamepad arm control is unproven design.
   Mitigation: prototype all three in Phase 2 before any map work. Kai plays it.
3. **Verification gap.** Studio, VR and multiplayer testing happen only on Kai's machine.
   Mitigation: TESTING_GUIDE checklists, pure-logic unit tests here, optional Luau Execution API.
4. **Asset pipeline.** Meshes and animations need uploading under Kai's account. Mitigation:
   part-built character for the prototype, mesh pass after the art direction is approved.
5. **Speed and fly exploits** with client-owned physics. Mitigation: server checks on velocity,
   reach and position deltas. Evaluate Server Authority.
6. **Voice-loudness API reliability** (client-only, stuck-at-0 reports). Mitigation: it's an
   optional layer on top of gameplay noise events.
7. **Physical carrying plus networked loot** (duplication, ownership hand-offs). Mitigation:
   server owns item identity and value. Clients only hold physics ownership while carrying.
