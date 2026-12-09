# Phase 2 — Character & Fast Arm-Locomotion Prototype Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a playable Roblox place (`Simian.rbxl`) with a part-built monkey that moves by fast arm locomotion on PC, gamepad and phone, in a greybox gym, with other players' arms visible and basic server movement checks.

**Architecture:** All movement physics lives in pure Luau modules under `src/ReplicatedStorage/Shared/Core` with no Roblox Instances. They are unit-tested here with Lune, using a fake world. Thin Roblox adapters (client controllers, server services) feed them real input and real `workspace:Spherecast`, and apply the results to the character. The client owns its character physics; the server samples and checks it.

**Tech Stack:** Luau, Rojo 7.x (`rojo build`), Lune (tests), StyLua, Selene, built with `cargo install` in the container. Rokit pins versions for Kai's machine.

**Spec:** `DEVELOPMENT_ROADMAP.md` (Phase 2 section), `GAME_DESIGN_DOCUMENT.md` §1–3, `SYSTEM_ARCHITECTURE.md` §2–5, `ART_DIRECTION.md` (Monkeys), `TESTING_GUIDE.md` (controls checklist). Visual reference for the rig: `docs/concepts/look-samples.html` (`monkey()` and `solveArm()`).

## Global Constraints

- Platforms: PC, gamepad, phone and tablet. **No VR** (Kai, 2026-12-09).
- Movement tuning (GDD §3): reach 2.2 studs from the shoulder; fling multiplier 1.3–1.6; **max fling 45 studs/s**; chained swings sustain ~32 studs/s; assisted run ≈ 22 studs/s; wall climb ≈ 14 studs/s; coyote time 0.12 s. All of these live in `Config/Movement.luau`, never hard-coded.
- One job per input per context. The camera is never driven by hand control (GDD §3 table).
- Server checks (ARCH §4, §6): sample at 10 Hz. Horizontal step ≤ (45 + 5) × 0.1 = 5.0 studs per sample. Vertical drop gets fall leeway with terminal speed 100 studs/s.
- Core modules: `--!strict`, no Instance access, and they require only other Core/Util modules, through the dual-require pattern in Task 1.
- Format with StyLua and lint with Selene before every commit (CLAUDE.md). Commit messages end with the two attribution lines in CLAUDE/session settings.
- Verification wording (CLAUDE.md): Roblox-side code can be at most "Implemented · Code-reviewed · Lint clean · Builds with rojo". Studio, multiplayer and device testing are Kai's.
- No GILLA names or assets. All geometry is created in code.

## Review Focus

1. **Huge or zero `dt`** (hitches, paused tab): the expectation is no NaN, no tunnelling, no launch. Covered by `dt_robustness` in Task 2.
2. **Fast swing through a thin wall** (0.5 studs) in one frame: the hand must stop at the wall. Covered by `fast_swing_does_not_tunnel` in Task 2.
3. **Both hands released mid-air, then planted on a ceiling or overhang**: no upward "climb into" the ceiling, and the body must not end up inside geometry. Covered by `ceiling_contact_no_penetration` in Task 2.
4. **Player leaves or respawns while the server is sampling**: the guard must not error or keep stale samples. Covered by `reset_clears_history` in Task 5.
5. **Phone player planting a hand on nothing** (aim ray misses): Hand toggle does nothing and shows no stuck state. Covered by `plant_on_miss_is_noop` in Task 4.

---

### Task 1: Toolchain, project skeleton, test runner

**Files:**
- Create: `default.project.json`, `rokit.toml`, `stylua.toml`, `selene.toml`, `tools/install-tools.sh`, `tools/check.sh`, `tools/build.sh`, `tests/run.luau`, `tests/helpers/Expect.luau`, `src/ReplicatedStorage/Shared/Util/Vec.luau`, `src/ReplicatedStorage/Shared/Config/Movement.luau`, `tests/Smoke.spec.luau`, `.gitignore`

**Interfaces:**
- Produces:
  - `Vec` (returns the `Vector3` constructor table: Roblox global, or `require("@lune/roblox").Vector3` under Lune).
  - `Movement` config table with fields `reach=2.2, shoulderOffset=Vector3(±0.5,1.1,0)` (relative to the root), `handRadius=0.2, bodyRadius=0.9, flingMin=1.3, flingMax=1.6, flingThreshold=6, maxFling=45, chainSpeed=32, assistRunSpeed=22, climbSpeed=14, coyoteTime=0.12, jumpSpeed=26, gravity=Vector3(0,-120,0), historyFrames=6, maxStepDt=1/60, slipperyFactor=0.35`.
  - Test API: each `*.spec.luau` returns `function(t)`. `t.test(name, fn)` registers a test. `Expect.near(a: number, b: number, eps: number)`, `Expect.vecNear(a: Vector3, b: Vector3, eps)`, `Expect.truthy(x, msg)`, `Expect.lte(a, b)`, `Expect.gte(a, b)`. Each throws with a readable message.
  - **Dual-require pattern**, used by every Core module:
    ```lua
    local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")
    ```

- [ ] **Step 1:** Run `tools/install-tools.sh`: `cargo install --locked rojo lune stylua selene`. It is idempotent and skips any tool already on PATH. Record the versions it installs in `rokit.toml` (`rojo-rbx/rojo`, `lune-org/lune`, `JohnnyMorganz/StyLua`, `Kampfkarren/selene`). Expected: all four `--version` commands print.
- [ ] **Step 2:** `default.project.json` maps `src/ReplicatedStorage`, `src/ServerScriptService`, `src/StarterPlayer/StarterPlayerScripts` and `src/StarterPlayer/StarterCharacterScripts` to their services (ARCH §2). Workspace uses `StreamingEnabled: true` and `Gravity: 120`.
- [ ] **Step 3:** `selene.toml` uses `std = "roblox"` (run `selene generate-roblox-std`). If generation fails offline, fall back to `std = "luau+roblox_min"` with a checked-in `roblox_min.yml` that declares the globals we use (`game`, `workspace`, `script`, `Vector3`, `CFrame`, `Instance`, `Enum`, `task`, `Color3`, `UDim2`, `RaycastParams`, `TweenInfo`). Record which one was used in DEVELOPMENT_LOG.
- [ ] **Step 4:** Write `tests/run.luau`. It walks `tests/` for `*.spec.luau`, runs each test inside `pcall`, prints `PASS name` / `FAIL name: msg`, then a summary `N passed, M failed`, and exits with code 1 on any failure. Write `tests/Smoke.spec.luau`, asserting that `Vec.new(1,2,3).Y == 2` and `Movement.maxFling == 45`.
- [ ] **Step 5:** Run `lune run tests/run`. Expected: `2 passed, 0 failed`.
- [ ] **Step 6:** Write `tools/check.sh` (`stylua --check src tests && selene src tests && lune run tests/run`) and `tools/build.sh` (`rojo build default.project.json -o build/Simian.rbxl`). Add `build/` to `.gitignore`. Run both. Expected: exit 0, and `build/Simian.rbxl` exists.
- [ ] **Step 7:** Commit: "Phase 2: toolchain, Rojo project, Lune test runner".

### Task 2: LocomotionCore (pure arm-locomotion physics)

**Files:**
- Create: `src/ReplicatedStorage/Shared/Core/LocomotionCore.luau`, `tests/helpers/FakeWorld.luau`, `tests/LocomotionCore.spec.luau`

**Interfaces:**
- Consumes: `Vec`, `Movement` (Task 1).
- Produces (all exported types):
  ```lua
  export type Hit = { position: Vector3, normal: Vector3, slippery: boolean } -- position = sphere CENTER at contact
  export type World = { sphereCast: (from: Vector3, to: Vector3, radius: number) -> Hit? }
  export type HandIntent = { offset: Vector3, grip: boolean } -- desired hand position relative to the root, world axes
  export type Input = { left: HandIntent, right: HandIntent, jump: boolean, aim: Vector3 } -- aim = unit camera look
  export type HandState = { pos: Vector3, planted: boolean }
  export type State = { root: Vector3, vel: Vector3, left: HandState, right: HandState, history: {Vector3}, coyote: number, wasPlanted: boolean }
  LocomotionCore.new(root: Vector3): State
  LocomotionCore.step(s: State, input: Input, world: World, dt: number, cfg: typeof(Movement)): State
  ```
- FakeWorld: `FakeWorld.new(boxes: {{min: Vector3, max: Vector3, slippery: boolean?}}): World`. sphereCast marches from→to in steps of `radius/2`, returns the last non-overlapping centre and the face normal of the first overlap, or nil.

- [ ] **Step 1: Write failing tests** in `tests/LocomotionCore.spec.luau`, each building a FakeWorld floor `{min=(-50,-1,-50), max=(50,0,50)}` unless stated:
  - `push_down_lifts_body`: hand planted on the floor; the next step moves the offset down 0.5. Expect `root.Y` up by 0.5 ± 0.02.
  - `push_back_moves_forward`: planted hand offset moves −Z by 0.4. Expect `root.Z` up by 0.4 ± 0.02.
  - `two_hands_average`: left pushes 0.4, right pushes 0.2 (same axis). Expect displacement 0.3 ± 0.02.
  - `resting_hand_no_drift`: planted, offset constant, 120 steps at 1/60. Expect root within 0.01 of the start.
  - `hand_stops_at_wall`: wall box x∈[2,2.5]. Target offset puts the hand at x=3. Expect `hand.pos.X ≤ 2 - handRadius + 0.05`.
  - `fast_swing_does_not_tunnel`: same wall, hand moves from x=1 to x=6 in one step. Expect hand X ≤ 2.
  - `fling_on_release_capped`: plant, then pull 3 studs per step for 6 steps, then release. Expect `vel.Magnitude ≤ 45 + 1e-3` and `vel.Magnitude ≥ 20`.
  - `small_release_no_fling`: displacement below `flingThreshold`. Expect the released speed equal to the history average with no multiplier (± 0.5).
  - `wall_climb`: vertical wall at z∈[1,1.5]. Alternate hands planting high and pulling down 0.4 per step for 3 s. Expect the average climb rate ≥ 10 studs/s.
  - `slippery_hand_slides`: slippery floor. A push of 0.4 yields displacement ≈ 0.4 × 0.35 ± 0.03.
  - `gravity_when_free`: no contacts, 1 s. Expect `root.Y` drops > 40 and the body stops on the floor (root.Y ≥ bodyRadius − 0.05).
  - `coyote_jump`: walk off a ledge, jump at +0.1 s. Expect `vel.Y ≈ jumpSpeed`. At +0.2 s, jump has no effect.
  - `dt_robustness`: `dt=0` changes nothing and produces no NaN. `dt=0.5` is internally substepped at `maxStepDt`, with no tunnelling through a 0.5 wall.
  - `ceiling_contact_no_penetration`: ceiling box at y∈[4,5]. Planting a hand on it and pulling up must not put `root.Y + bodyRadius` above 4.
- [ ] **Step 2:** Run `lune run tests/run`. Expected: these tests FAIL (the module is missing).
- [ ] **Step 3:** Implement `LocomotionCore.step`. Algorithm (from GILLA_VR_REFERENCE.md "Arm locomotion mechanics", adapted):
  - Substep `dt` into `ceil(dt/maxStepDt)` pieces.
  - For each hand, desired = `root + shoulder + clamp(offset - shoulder, reach)`.
  - If the hand was planted last step and still grips, the body moves by `planted.pos − desired`. Slippery contacts scale this by `slipperyFactor` and slide the anchor by the remainder.
  - Otherwise, sweep the hand from `hand.pos` to `desired` with `world.sphereCast(.., handRadius)`. On a hit with grip held, the hand becomes planted at `hit.position`.
  - Average the body corrections over planted hands. Move root with a body sweep (`bodyRadius`) so it can't enter geometry.
  - Push the root position into `history` (keep `historyFrames`). While any hand is planted, `vel` = history velocity and gravity is off.
  - On the transition from planted to none: if `|vel| > flingThreshold`, multiply by lerp(flingMin, flingMax, clamp((|vel|−6)/26, 0, 1)), then cap at `maxFling`.
  - Free: `vel += gravity*dt`, sweep the root, and zero the velocity component into the hit normal.
  - Track coyote: reset to `coyoteTime` while grounded or planted, and count down otherwise. `jump` with coyote > 0 sets `vel` += `aim`-biased upward `jumpSpeed` (`(Vector3(0,1,0) + aim*0.5).Unit * jumpSpeed`).
- [ ] **Step 4:** Run `lune run tests/run`. Expected: all PASS.
- [ ] **Step 5:** Run `tools/check.sh` and commit: "Phase 2: LocomotionCore with unit tests".

### Task 3: AssistDriver (auto knuckle-run, same physics)

**Files:**
- Create: `src/ReplicatedStorage/Shared/Core/AssistDriver.luau`, `tests/AssistDriver.spec.luau`

**Interfaces:**
- Consumes: LocomotionCore types, Movement.
- Produces: `AssistDriver.new(): AssistState`; `AssistDriver.intents(a: AssistState, s: LocomotionCore.State, move: Vector3, dt: number, cfg): (HandIntent, HandIntent)`. `move` is a world-space horizontal vector with magnitude 0..1.

- [ ] **Step 1: Failing tests:**
  - `assist_run_speed`: flat floor, `move=(0,0,-1)`, simulate 3 s through LocomotionCore. Average horizontal speed over the last 2 s is in [19, 25].
  - `assist_idle_still`: with `move=0`, the root moves < 0.05 over 2 s.
  - `assist_turns`: move switches to +X at t=1.5. At t=3 the velocity's X component is > 0.8 × speed.
  - `assist_slower_than_chain`: assist speed is < `cfg.chainSpeed`.
- [ ] **Step 2:** Run the tests and confirm they fail.
- [ ] **Step 3:** Implement. The hands alternate a plant-and-sweep cycle at a cadence derived from `assistRunSpeed`. The planted hand's offset slides backward along `-move` at `assistRunSpeed`. The free hand swings forward to `shoulder + move*1.6`, then grips at the ground. Tune constants only inside `Movement.assist*` fields.
- [ ] **Step 4:** Tests pass. **Step 5:** check and commit: "Phase 2: AssistDriver".

### Task 4: SwingDriver (PC / gamepad / phone planted-hand control)

**Files:**
- Create: `src/ReplicatedStorage/Shared/Core/SwingDriver.luau`, `tests/SwingDriver.spec.luau`

**Interfaces:**
- Consumes: LocomotionCore types, Movement, World.
- Produces:
  - `SwingDriver.new(): SwingState` (per hand: `{active: boolean, anchor: Vector3?}`).
  - `SwingDriver.plant(sw: SwingState, side: "L"|"R", s: State, aimFrom: Vector3, aimDir: Vector3, world: World, cfg): boolean`. It casts a sphere of radius `handRadius` from `aimFrom` along `aimDir*(reach+1.5)` and returns false on a miss.
  - `SwingDriver.release(sw, side)`.
  - `SwingDriver.intents(sw, s, stick: Vector3 {X=strafe,Y=0,Z=forward}, camLook: Vector3, dt, cfg): (HandIntent, HandIntent)`. W/forward pulls the root toward the anchor at `chainSpeed`, S pushes away, and A/D swing tangentially. A hand that isn't active returns a resting offset of `shoulder + (0,-0.9,0.3)` with `grip=false`.

- [ ] **Step 1: Failing tests:**
  - `plant_on_miss_is_noop`: aiming at empty space returns false and the state is unchanged.
  - `pull_toward_anchor`: anchor on a wall 2 studs ahead, stick forward 0.5 s. The distance to the anchor drops by ≥ 1.2.
  - `push_away`: stick back. The distance grows.
  - `swing_release_fling`: plant on a pole, swing sideways 0.4 s, release. Speed ≥ 30 and ≤ 45.
  - `chain_sustains_speed`: alternate L/R plants on a row of poles 3 studs apart for 4 s. Average speed ≥ 28.
- [ ] **Steps 2–5:** run to fail, implement, pass, check, commit: "Phase 2: SwingDriver".

### Task 5: MovementGuardCore (pure server checks)

**Files:**
- Create: `src/ReplicatedStorage/Shared/Core/MovementGuardCore.luau`, `tests/MovementGuardCore.spec.luau`

**Interfaces:**
- Produces:
  - `MovementGuardCore.new(): Guard`.
  - `MovementGuardCore.sample(g: Guard, t: number, pos: Vector3, caps: {maxSpeed: number, terminal: number}): Verdict`, where `Verdict = {ok: boolean, reason: string?, suspicion: number, resetTo: Vector3?}`.
  - `MovementGuardCore.reset(g: Guard, pos: Vector3)`.
  - Rules:
    - Horizontal step ≤ `(maxSpeed+5)*Δt`.
    - Downward step ≤ `(min(prevFall + 120*Δt, terminal)+5)*Δt`.
    - Upward step ≤ `(maxSpeed+5)*Δt`.
    - Each violation adds 1 to suspicion, and suspicion decays 0.2/s.
    - `suspicion ≥ 3` sets `resetTo` = the last good position.

- [ ] **Step 1: Failing tests:**
  - `legit_max_fling_ok`: 45 studs/s for 2 s gives no violation.
  - `teleport_flagged`: a 30-stud jump in one sample returns `ok=false`, and a third violation within 1 s sets `resetTo`.
  - `long_fall_ok`: free fall from 200 studs is never flagged.
  - `suspicion_decays`: one violation, then 10 s legit, gives suspicion 0.
  - `reset_clears_history`: after `reset`, a far position is accepted as the new baseline.
  - `turbo_caps_respected`: with `maxSpeed=56.25` (Turbo ×1.25), 55 studs/s is ok.
- [ ] **Steps 2–5:** fail, implement, pass, check, commit: "Phase 2: MovementGuardCore".

### Task 6: Monkey rig v0 and character spawn (Roblox side)

**Files:**
- Create: `src/ServerScriptService/Services/CharacterService.luau`, `src/ReplicatedStorage/Shared/Rig/MonkeyRig.luau`, `src/ServerScriptService/Server.server.luau`

**Interfaces:**
- Produces:
  - `MonkeyRig.build(fur: Color3, face: Color3): Model`, with children `Root` (invisible sphere, `bodyRadius`), `Body`, `Head` (a `Pupils` folder holding `PupilL`/`PupilR`), `HandL`, `HandR` (spheres with `handRadius` colliders), `ArmL`/`ArmR` folders (`Upper`, `Lower`, `Elbow`), and a `Humanoid` in `Physics` state with `RequiresNeck=false`. `PrimaryPart = Root`.
  - Proportions are taken from `look-samples.html` `monkey()`: head r=0.62 at y=1.62, body 0.55×1.05, and so on.
  - `CharacterService.init()` sets `Players.CharacterAutoLoads=false`, spawns `MonkeyRig` at the gym spawn point, sets `player.Character`, and calls `Root:SetNetworkOwner(player)` plus the same for both hands.

- [ ] **Step 1:** Implement. Hands are unanchored, `Massless=true`, collision group `Hands`. Body/Head are welded to Root, `CanCollide=false`.
- [ ] **Step 2:** Run `tools/check.sh` and `tools/build.sh`. Expected: lint clean, and the build succeeds.
- [ ] **Step 3:** Add a "Spike (a): Humanoid shell" entry to DEVELOPMENT_LOG: what was chosen, and what Kai must check in Studio (name tag, chat bubble, respawn). Commit: "Phase 2: monkey rig v0 and character spawn".

### Task 7: Client movement controllers

**Files:**
- Create: `src/StarterPlayer/StarterPlayerScripts/Client.client.luau`, `.../Controllers/InputController.luau`, `.../Controllers/LocomotionController.luau`, `.../Controllers/CameraController.luau`, `.../Controllers/ArmVisuals.luau`, `.../Controllers/TouchControls.luau`, `src/ReplicatedStorage/Shared/Adapters/RobloxWorld.luau`

**Interfaces:**
- Consumes: LocomotionCore, AssistDriver, SwingDriver, Movement, MonkeyRig part names.
- Produces:
  - `RobloxWorld.new(ignore: {Instance}): World`. It wraps `workspace:Spherecast(from, radius, to-from, params)`; the returned `Hit.position` = `from + dir.Unit * result.Distance` (the sphere centre), `slippery = result.Instance:GetAttribute("Surface") == "Slippery"`.
  - `InputController` emits a frame snapshot: `{move: Vector3, stick: Vector3, plantL: boolean, plantR: boolean, jump: boolean, use: boolean, drop: boolean, throwHeld: boolean}`, using bindings exactly as in the GDD §3 table for PC, gamepad and touch (`TouchControls` builds the joystick plus the Jump/Hand-toggle/Use/Drop buttons, 72 px minimum, scaled by UIScale).
  - `LocomotionController` runs in `RunService.PreSimulation`: input → Swing/Assist intents → `LocomotionCore.step` → sets `Root.AssemblyLinearVelocity` toward the stepped root (via `(newRoot - Root.Position)/dt`) and `AlignPosition` targets for the hands.
  - `CameraController`: mouse / right stick / touch drag, first person by default, with a close-third-person setting.
  - `ArmVisuals`: two-bone IK (port `solveArm`, segment length 0.62) for every character's arms, local and remote, each RenderStepped.

- [ ] **Step 1:** Implement the controllers. Bindings must not share an input with the camera (Global Constraints).
- [ ] **Step 2:** Run `tools/check.sh` and `tools/build.sh`. Expected: clean and building.
- [ ] **Step 3:** Commit: "Phase 2: client movement controllers (PC, gamepad, touch)".

### Task 8: Server MovementGuard service, Gym map, Tuning panel

**Files:**
- Create: `src/ServerScriptService/Services/MovementGuardService.luau`, `src/ServerScriptService/Services/GymBuilder.luau`, `src/StarterPlayer/StarterPlayerScripts/Controllers/TuningPanel.luau`, `src/ReplicatedStorage/Shared/Net/Remotes.luau`

**Interfaces:**
- Consumes: MovementGuardCore, CharacterService, Movement.
- Produces:
  - `MovementGuardService` samples every player's Root every 0.1 s with `MovementGuardCore`. On `resetTo` it pivots the character there. On CharacterRemoving and PlayerRemoving it calls `reset` and drops the guard.
  - `GymBuilder.build(): Model` builds from code (Part sizes in studs):
    - floor 200×1×200;
    - steps 4 × 1-stud rises;
    - a 20° ramp;
    - a 12-tall climb wall;
    - a 3-stud ledge;
    - fling gaps of 8, 14 and 20 studs;
    - a slippery panel 20×20 (`Surface="Slippery"`, light blue);
    - a low tunnel 2.5 tall;
    - a pole row (6 poles, 3 apart) for swing-chaining;
    - 5 unanchored boxes;
    - a spawn pad.
  - Every element has a sign label (SurfaceGui text) naming its test.
  - `TuningPanel` exists only when `RunService:IsStudio()`. F2 toggles sliders that live-edit `reach`, `maxFling`, `flingMax`, `chainSpeed`, `assistRunSpeed`, `jumpSpeed` and `gravity.Y` on the client copy of `Movement`, and prints the values to Output so Kai can paste them back.
  - `Remotes`: no remotes are needed in Phase 2 except `TuningApplied` (Studio only), which is validated with type checks and a rate limit of 2/s.

- [ ] **Step 1:** Implement all three. **Step 2:** check and build. **Step 3:** Commit: "Phase 2: gym, movement guard service, tuning panel".

### Task 9: Spikes write-up, testing checklist, deliverable build

**Files:**
- Modify: `DEVELOPMENT_LOG.md`, `TESTING_GUIDE.md`, `BUGS.md`, `DEVELOPMENT_ROADMAP.md`

- [ ] **Step 1:** In the DEVELOPMENT_LOG, write spike (b): the Server Authority paper evaluation. Its prerequisites (StreamingEnabled, fixed simulation, Input Action System, next-gen replication) and how they fit LocomotionCore's client-side step. Give a recommendation and mark it "⚑ Kai decides". Write spike (c), voice loudness, as **deferred**: voice-as-noise isn't needed for movement, and Kai's priorities changed.
- [ ] **Step 2:** Add a "Phase 2 movement checklist" to TESTING_GUIDE:
  - one row per gym element × platform (PC, gamepad, phone or emulator);
  - a 2-player local-server row for arm visibility and smoothness;
  - a guard row (no false resets when flinging at max speed);
  - plus the existing controls checklist.
- [ ] **Step 3:** Run `tools/check.sh` and `tools/build.sh`. Copy the test summary line and the build size into DEVELOPMENT_LOG under "Verification".
- [ ] **Step 4:** Update the Roadmap Phase 2 status to "Built — awaiting Audrey + Kai's Studio test". Commit and push.
- [ ] **Step 5:** Run an Audrey review (fresh subagent, Kai's rules, `software` rubric), then fix and re-check as in Phase 1. Append to AUDREY_REPORTS.md.
