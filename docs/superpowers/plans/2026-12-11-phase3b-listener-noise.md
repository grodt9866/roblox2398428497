# Phase 3b: The Listener and the Noise System Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the first monster to Salvage runs on The Depot. The Listener is blind and hunts by sound, fed by a
server-side noise system, so that walking quietly vs sprinting loudly becomes a real choice.

**Architecture:** Pure, Lune-tested core:
- `NoiseModel` turns movement and events into loudness.
- `Hearing` turns loudness and distance into interest.
- `MonsterBrain` is the state machine.

Roblox-side services feed them:
- `NoiseService` samples players at 10 Hz and takes item and recycler events.
- `MonsterService` runs the brain every 0.2 s and moves an anchored greybox model along PathfindingService paths.

**Tech Stack:** Luau, Rojo, Lune tests with FakeWorld-free pure modules, PathfindingService.

**Spec:**
- GAME_DESIGN_DOCUMENT §4.1 (Listener), §5 (Noise), §1 pillar 2 ("Noise is danger").
- SYSTEM_ARCHITECTURE §7 (MonsterBrain FSM, 0.2 s perception, paths ≤ 2×/s).
- ART_DIRECTION (the Listener's look).
- DEVELOPMENT_ROADMAP Phase 3.

## Global Constraints
- The server is authoritative. Noise comes from server-side sampling and server events, and the client only displays it.
- Monsters are server-owned. Perception ticks every 0.2 s, and paths are recomputed at most 2× a second.
- Original assets only. The Listener is built from parts in code: a low slug body carrying a cluster of brass
  listening horns that swivel toward the noise. It is not ape-like and has no grin. There are no sounds, because
  uploads aren't possible from here; this goes in BUGS.md "Platform limitations".
- The map stays friendly and bright. The only scare cue is a screen-edge pulse when the Listener is near (GDD:
  "flicker is only a monster-proximity warning").
- All tuning numbers live in a new `Config/Monsters.luau`, with comments. The movement-related ones are also in F2.
- TDD: write the failing Lune test first. Run `tools/check.sh` and `tools/build.sh` before each commit.
  Commits carry the attribution lines.

## Decisions for Kai (⚑, defaults used until he says otherwise)
1. **What happens when you're caught (3b stand-in).** Dismemberment and the Stitch Station are Phase 4. In 3b,
   a caught player drops whatever they carry and is sent back to the hub spawn after a 2 s "grabbed" freeze.
2. **Speeds:** walk 13 / sprint 21 (existing); Listener patrol 8, chase 16.

   So you can outrun it only while sprinting, and sprinting is loud.
3. **Walking is almost silent** (loudness 0.1, heard only within ~5 studs). Sprinting is loud (0.6). A hard
   landing scales with impact speed, up to 1.0.

## Review Focus
1. **Player standing on top of shelves out of path reach.** The Listener must not jitter or path-spam. It
   searches below, then gives up (Search timeout), never "flies" up. Test: `unreachable_target_gives_up` (Task 3).
2. **Player leaves or respawns mid-chase.** The brain drops that target and doesn't capture a ghost.
   Test: `target_vanishes_back_to_search` (Task 3).
3. **Two noises at once.** The louder *heard* one wins (interest = loudness × range − distance), not the most
   recent one. Test: `loudest_interest_wins` (Task 2).
4. **Capture during Intro/Results or at the hub.** No captures outside Active, and none within the hub's safe
   radius. Test: `no_capture_in_safe_zone` (Task 3), plus a phase gate in MonsterService (Task 5).
5. **Server lag spike (dt 1 s).** The Listener must not teleport through walls. MonsterService clamps its step to
   speed × min(dt, 0.25) along the path. Code-reviewed (Task 5).

---

### Task 1: NoiseModel + Monsters config (pure)
**Files:**
- Create `Config/Monsters.luau`, `Core/NoiseModel.luau`.
- Test `tests/NoiseModel.spec.luau`.

**Interfaces:**
- Produces:
  - `NoiseModel.movement(prevVel: Vector3, vel: Vector3, grounded: boolean, cfg) -> number` (loudness 0..1, 0 = silent)
  - `NoiseModel.event(kind: "drop"|"throwLand"|"deposit", weight: number, cfg) -> number`
- Config fields:
  - noise: `walkLoud 0.1`, `sprintLoud 0.6`, `sprintAbove 16` (flat speed in studs/s), `landMinImpact 30`, `landFullImpact 80`
  - events: `dropLoud = {light 0.3, medium 0.5, heavy 0.8}`, `depositLoud 0.7`
  - Listener: `hearRange 60` (studs for loudness 1), `patrolSpeed 8`, `chaseSpeed 16`, `captureRadius 3.5`,
    `searchSeconds 8`, `chaseMemory 2.5`, `recoverSeconds 3`, `safeRadius 14`

- [ ] **Step 1: Tests:**
  - `standing_silent`: zero velocity → 0.
  - `walk_quiet`: flat speed 13 grounded → 0.1.
  - `sprint_loud`: 21 → 0.6.
  - `air_silent`: not grounded → 0.
  - `hard_landing`: prev vy −60 → vy 0, grounded → between 0.4 and 0.8.
  - `soft_landing`: prev vy −20 → 0.
  - `event_by_weight`: heavy drop > light drop.
- [ ] **Step 2: Run** `lune run tests/run noise`. Expected: FAIL (module missing).
- [ ] **Step 3: Implement.** Landing loudness = clamp((impact − landMin) / (landFull − landMin), 0, 1). Movement
  returns the max of the landing and the walk/sprint loudness.
- [ ] **Step 4: Pass. Step 5:** check, then commit "Phase 3b: NoiseModel".

### Task 2: Hearing (pure)
**Files:** Create `Core/Hearing.luau`. Test `tests/Hearing.spec.luau`.

**Interfaces:**
- Consumes: Monsters config.
- Produces:
  - `Hearing.interest(noise: {pos, loudness, userId?}, listenerPos: Vector3, cfg) -> number` (> 0 means heard),
    computed as `loudness * hearRange - distance`.
  - `Hearing.pick(noises, listenerPos, cfg) -> Noise?` (highest interest > 0).

- [ ] **Step 1: Tests:**
  - `walk_heard_only_close`: loudness 0.1 is heard at 4 studs, not at 8.
  - `sprint_heard_far`: 0.6 is heard at 30, not at 40.
  - `loudest_interest_wins`: a near sprint beats a far, louder deposit when its interest is higher, regardless of order.
  - `none_heard_nil`.
- [ ] **Steps 2–5:** fail, implement, pass, check, then commit "Phase 3b: Hearing".

### Task 3: MonsterBrain (pure FSM)
**Files:** Create `Core/MonsterBrain.luau`. Test `tests/MonsterBrain.spec.luau`.

**Interfaces:**
- Consumes: Hearing.
- Produces:
  - `MonsterBrain.new(patrol: {Vector3}) -> Brain`
  - `MonsterBrain.tick(b, now, pos, heard: Noise?, players: {[userId]: Vector3}, reachable: (Vector3) -> boolean, cfg) -> Order`

  An `Order` is `{ state, goal: Vector3?, speed: number, capture: userId?, lookAt: Vector3? }`.

**States and transitions:**
- Patrol (cycles points) → Investigate(noise pos), on hearing anything.
- Investigate → Chase(userId), if the noise had a userId and interest ≥ 0.5 × hearRange.
- Investigate → Search, on arrival.
- Chase: the goal is that player's live position while they keep being heard within `chaseMemory`. Otherwise
  Search at their last heard position.
- Search: wander ±8 studs around the spot for `searchSeconds`, then Patrol.
- Capture: within `captureRadius` of a chased or nearby player who isn't inside `safeRadius` of the hub (the
  hub position is passed in cfg at runtime). Capture leads to Recover for `recoverSeconds`, then Patrol.
- A goal where `reachable(goal)` is false counts as arrival.

- [ ] **Step 1: Tests:**
  - `patrols_when_quiet`
  - `noise_starts_investigate`
  - `close_loud_noise_chases`
  - `quiet_player_lost_to_search`
  - `search_times_out_to_patrol`
  - `capture_when_close_then_recover`
  - `no_capture_in_safe_zone`
  - `target_vanishes_back_to_search`
  - `unreachable_target_gives_up` (reachable always false → Search → Patrol, never stuck in Chase)
- [ ] **Steps 2–5:** fail, implement, pass, check, then commit "Phase 3b: MonsterBrain".

### Task 4: Stealth playtest (pure simulation)
**Files:** Test `tests/StealthPlaytest.spec.luau`. This uses AssistDriver, LocomotionCore and FakeWorld for
players, the NoiseModel → Hearing → MonsterBrain chain, and a straight-line mover at the ordered speed.

- [ ] **Tests:**
  - `walker_sneaks_past`: a walker passes 12 studs from a patrolling Listener and isn't chased.
  - `sprinter_gets_chased`: the same path sprinting triggers Chase.
  - `sprinter_outruns`: a sprinter running away in a straight line isn't captured within 10 s.
  - `walker_caught_once_chased`: a walker who is already being chased gets caught.
  - `climber_escapes`: a player on a 12-high box above the Listener is unreachable, so it searches, then patrols.
- [ ] check, then commit "Phase 3b: stealth playtest".

### Task 5: Roblox side (NoiseService, MonsterService, Listener model, HUD)
**Files:**
- Create `ServerScriptService/Services/NoiseService.luau`, `MonsterService.luau` and `ListenerModel.luau`.
- Modify `SalvageService.luau`, `ItemService.luau` (drop/throw-land hooks), `RecyclerService.luau` (deposit
  hook), `Config/Maps/Depot.luau` (`salvage.monsterSpawn`, `salvage.patrol` = 6 points through the halls),
  `Net/Remotes.luau` (+`MonsterNear`), `Server.server.luau`, `SalvageHud.luau` (noise meter + proximity edge
  pulse), `TuningPanel.luau` (patrolSpeed, chaseSpeed, hearRange).
- Docs: TESTING_GUIDE (Phase 3b checklist), BUGS (no audio), DEVELOPMENT_LOG, CLAUDE.md, ROADMAP.

**Interfaces:**
- `NoiseService.emit(pos, loudness, userId?)`. `NoiseService.drain() -> {Noise}` (noises since the last
  drain). A 10 Hz player sampler uses `NoiseModel.movement`.
- `MonsterService.start(origin, depotCfg, isActive: () -> boolean)` and `MonsterService.stop()`. On capture it calls
  `ItemService.dropAllFor(userId)`, freezes the player for 2 s, then `CharacterService.spawn(player)`.
- Path: `PathfindingService:CreatePath({AgentRadius=2, AgentHeight=3, AgentCanJump=false})`, recomputed ≤ 2×/s.
  `reachable(goal)` = path status Success. The model is anchored and moved by CFrame, with its step clamped to
  speed × min(dt, 0.25). Horns turn toward `order.lookAt`.
- Client: `MonsterNear(distance)` is sent ≤ 4×/s when within 40 studs. The HUD noise meter uses the shared
  NoiseModel on the local velocity (display only).

- [ ] Implement, run `tools/check.sh` and `tools/build.sh`, update the docs, then commit "Phase 3b: Listener in
  Salvage runs".
- [ ] One fresh Audrey reviewer on the branch (software rubric, one pass, no panel). Fix the Important findings
  and log the rest in BUGS.md.
