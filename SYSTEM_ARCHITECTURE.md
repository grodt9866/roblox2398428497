# System Architecture — Project Simian

Status: DRAFT v0.1 (Phase 1). Nothing below is implemented yet.

## 1. Toolchain and workflow
```
 this repo (git)  ──rojo build──►  Simian.rbxl  ──open in Studio (Kai)──► playtest / publish
      │                          └─rojo serve + Studio plugin (live sync on Kai's machine)
      ├─ stylua --check, selene      (run here, before every commit)
      └─ lune run tests             (pure-logic unit tests, run here)
```
Tools are pinned in `rokit.toml` for Kai's machine. In the cloud container they are built with
`cargo install`. Meshes, animations and sounds are authored outside Roblox and uploaded by Kai
(Studio or Open Cloud). Their asset IDs live in `src/ReplicatedStorage/Shared/Config/Assets.luau`.

## 2. Repository layout
```
src/
  ReplicatedStorage/Shared/
    Config/          tuning tables (Movement, Loot, Monsters, Modes, Assets)
    Core/            PURE logic, no Instances (Lune-testable):
                     LocomotionCore, NoiseModel, LootRules, RoundStateMachine,
                     MonsterBrain (FSM), EconomyMath, DataSchema(+migrations)
    Net/             Remotes definition + argument validators + rate limiter
    Util/            Signal, Maid/Trove-style cleanup, Spring
  ServerScriptService/
    Server.server.luau       bootstrap: loads services in order
    Services/        PlayerData, Character(spawn rig), MovementGuard, Noise, Items,
                     Recycler, Doors/Keycards, Economy, Matchmaking, Telemetry
    Monsters/        MonsterService + per-monster controllers (Listener, Warden, Ceiling, Drowner)
    Modes/           ModeService + Salvage, Hunt, HighWater
  StarterPlayer/StarterPlayerScripts/
    Client.client.luau       bootstrap
    Controllers/     Input(VR|PC|Gamepad|Touch → HandIntent), Locomotion, CameraRig,
                     ArmVisuals(remote players' arms), Carry, Audio, VoiceLoudness, UI
  StarterGui/        ScreenGui shells (built in code with a tiny component helper)
  Workspace/         greybox maps as .rbxm/.model.json during prototyping
tests/               *.spec.luau run by tests/run.luau under Lune
tools/               build/test scripts
assets/              source .blend/.fbx/.wav (large binaries via Git LFS, ⚑ later)
```
Each service/controller is a ModuleScript with `init()`/`start()`. Bootstraps call all `init`s,
then all `start`s. No service yields in `init`.

## 3. Character
- `Player.Character` = our Monkey model: invisible **Root** (sphere collider), visible body and
  head meshes welded to Root, and two **Hand** parts (small sphere colliders, physics-driven
  toward hand targets with AlignPosition, so they never pass through walls).
- A Humanoid is kept only as a compatibility shell (name tag, voice/chat attachment, character
  events), held in the Physics state so it does no walking. ⚑ Verified in the Phase 2 spike. The fallback is a
  no-Humanoid character with a custom name tag.
- Arm meshes are drawn from shoulder to hand by a 2-bone IK on the client, for local and remote players alike.

## 4. Locomotion
`LocomotionCore.step(state, input, world, dt) -> state` is pure. `world` is an injected
interface (`sphereCast(from, to, radius) -> hit?`). In-game it wraps `workspace:Spherecast`. In tests it
wraps a fake world of boxes and planes.
1. Clamp each hand target to arm reach from the shoulder.
2. Sweep each hand from its last position to the target. On contact, the hand sticks (or slides by the surface friction tag).
3. Body displacement = −average(blocked hand displacement) of contacting hands.
4. Velocity history (last ~6 frames) gives the release velocity, then the fling multiplier and cap.
5. Gravity and air control are handled by physics on Root (LinearVelocity while pushing, free-fall otherwise).

Runs on the client in `RunService.PreSimulation`. The client has network ownership of its Root and
Hands, so other players see them through normal physics replication.

**MovementGuard (server):** samples each Root at 10 Hz. It checks speed against a cap with leeway for
falls and flings, hand distance against reach, and teleport-sized deltas. It raycasts the path to catch wall clipping.
Violations add to a suspicion score. Small ones rubber-band, repeated ones reset the player.
⚑ Phase 2 spike compares this with `Workspace.AuthorityMode = Server`.

## 5. Networking rules
- All remotes are declared in `Net/Remotes.luau` with a validator per argument. The server drops calls
  that fail validation, and each player has a token-bucket rate limit per remote.
- Client → server is *intent* only: "grab item #id with left hand", "deposit", "use card at door #id",
  "my mic loudness = 0.4". The server decides the outcome.
- Server → client: state snapshots (round, timers as server timestamps), toasts, noise pings.
- High-frequency cosmetic data (eye targets, VR head tilt) goes through UnreliableRemoteEvent at 10 Hz.

## 6. Items and economy (anti-dupe)
- The server creates every item with a GUID and a value from `LootRules`. Item state is
  `World | Held(by) | Deposited`, and transitions happen only on the server.
- The physics owner of a held item is set to its holder, and released items go back to the server after 2 s at rest.
- Recycler: the server-side hopper zone checks touching items. If the state is not Deposited, it marks Deposited,
  destroys the item, credits once and logs. The credit goes through `PlayerData:update(fn)`, never
  directly to DataStore.

## 7. Monsters
`MonsterBrain` (pure FSM): Idle → Patrol → Investigate(noise) → Search → Chase → Capture → Recover.
The server-side controller feeds it perception (NoiseEvents, vision cones by raycast, player
positions) and executes moves with PathfindingService (paths cached, recomputed at most 2×/s).
Monsters are server-owned. There is one perception tick per 0.2 s, not per frame.

## 8. Modes and rounds
`ModeService` runs one `RoundStateMachine` per match: Lobby → Vote → Intro → Active → Results.
Timers are server timestamps, and clients render the countdowns. Hunt monster pick: longest-waiting
queue. A match runs on its own reserved server via TeleportService (from Phase 7). Until then, all
modes run in one place for easier testing.

## 9. Persistence
DataStore `PlayerData_v1`, one key per user. Session lock {jobId, time} via UpdateAsync. Autosave
60 s, on leave, on BindToClose. Schema version plus migrations in `DataSchema`. Studio uses a
separate store name so tests never touch live data.

## 10. Performance budgets (initial)
Under 60k parts per map, under 1.5k on-screen dynamic lights (aim far lower), at most 3 active
monsters per server, locomotion step under 0.3 ms on the client, no per-frame server loops besides
physics, remote traffic under 5 KB/s per player.
