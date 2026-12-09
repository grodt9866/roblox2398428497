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
  head meshes welded to Root, and two **Hand** parts (small sphere colliders). Hand targets are
  sphere-swept *before* the hand moves (LocomotionCore step 2), and the parts follow with
  AlignPosition. Fast swings could still tunnel through thin geometry; the Phase 2 tests include a
  tunnelling case, and walls must be at least 0.5 studs thick.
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

**MovementGuard (server):** samples each Root **and each held item** at 10 Hz. It checks speed against a cap with leeway for
falls and flings, hand distance against reach, and teleport-sized deltas. It raycasts the path to catch wall clipping.
Violations add to a suspicion score. Small ones rubber-band, repeated ones reset the player.
⚑ **Server Authority** (`Workspace.AuthorityMode = Server`): per Audrey's check of the DevForum,
it has a "[Full Release]" post but needs StreamingEnabled, fixed simulation, the Input Action System
and next-generation replication, and it changes who simulates the character. Adopting it is an
**architecture fork**, not a small toggle. Phase 2 includes a *paper evaluation* plus a minimal
test place. The fork is decided before the locomotion netcode is finalised.

## 5. Networking rules
- All remotes are declared in `Net/Remotes.luau` with a validator per argument. The server drops calls
  that fail validation, and each player has a token-bucket rate limit per remote.
- Client → server is *intent* only: "grab item #id with left hand", "deposit", "use card at door #id",
  "my mic loudness = 0.4". The server decides the outcome.
- Server → client: state snapshots (round, timers as server timestamps), toasts, noise pings.
- High-frequency cosmetic data (eye targets, VR head tilt) goes through UnreliableRemoteEvent at 10 Hz.

## 6. Items and economy (anti-dupe)
- The server creates every item with a GUID and a value from `LootRules`. Values are set and checked
  on the server. Item state is `World | Held(holders) | Deposited`. `holders` is one player, or two
  for a co-carried Artifact (one per handle). Transitions happen only on the server.
- Physics owner of a held item = its first holder. A second holder on an Artifact's other handle is
  attached by a server-created constraint, so the item still has a single owner. Released items go
  back to the server after 2 s at rest.
- **Reach reference (used everywhere):** distance from the player's **shoulder** point (Root
  offset), max arm reach 2.2 studs. Server grab check: item surface within 2.2 + 1.0 leeway studs of
  the requesting player's shoulder, else rejected.
- Plausible path (server samples items every 0.1 s). Horizontal step ≤ (30 max fling + 5) × 0.1 =
  5.0 studs. Vertical drop step ≤ (fall speed + 5) × 0.1, where fall speed grows by gravity × dt
  and is capped at the terminal speed (100 studs/s). A held item stays within 2.2 + item radius +
  1 studs of a holder's shoulder. A thrown item follows a ballistic arc from its release point.
- **Recycler:** the server-side hopper zone checks touching items. It credits **only if** the item
  is `Held` by P (or released by P within 3 s), P's Root is within 12 studs of the hopper, and the
  item's last 2 s of samples pass the plausible-path rule. If all pass, the item is marked Deposited,
  destroyed, credited once (split equally between co-carriers) and logged. If not, the attempt is
  logged as suspicious and the item goes back to its last valid position. Credits go through
  `PlayerData:update(fn)`, never directly to DataStore.
- Edge cases (each gets a test): holder disconnects mid-carry (item drops and becomes server-owned;
  a co-carrier becomes the owner), two players grab the same handle (the first server-accepted grab
  wins), a second player grabs the free handle of an Artifact (allowed), hand-off between players
  (release then grab, with ownership moved by the server), item falls out of the map (respawns at its
  last valid position).

## 6b. Maps, variants and mutators
- `Shared/Config/Maps/<MapName>.luau`: MapConfig (shared variables plus per-mode blocks). It's pure data, validated
  on load by `Core/MapConfigSchema`.
- Maps are assembled from **room modules** (Workspace/Kits) by `MapBuilder` from a layout variant list, so
  variants don't duplicate geometry.
- `Core/RoundSetup` (pure): given a map, mode and seed, it picks the layout variant and mutators, then outputs the
  round's final variables. Unit-tested. Mutators are data that override variables (e.g. Turbo multiplies
  movement caps; MovementGuard reads the same effective caps, so it doesn't flag Turbo players).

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
Under 60k parts per map. Lights: at most ~25 shadow-casting lights per zone on PC/VR and ~8 on
the mobile tier (more lights are non-shadow or baked into textures, and practical lights in
far zones are disabled by distance). Mobile tier: no shadows on small lights, reduced fog and particles. at most 3 active
monsters per server, locomotion step under 0.3 ms on the client, no per-frame server loops besides
physics, remote traffic under 5 KB/s per player.
