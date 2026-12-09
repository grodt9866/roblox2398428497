# Phase 3a: Salvage Loop on The Depot (greybox) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A playable greybox Salvage run on The Depot. Loot spawns from data; monkeys grab and carry it (one
hand, two hands, or co-carry an Artifact); the server validates every grab and deposit; the Recycler credits
bananas; the run ends on extraction.

**Architecture:** As in Phase 2, all rules live in pure Luau modules under `Shared/Core`, which Lune unit-tests:
map config, round setup, loot, item states, recycler checks and run state. Thin server services and client
controllers feed them real positions and apply their decisions. Every value lives in data
(`Config/Maps/Depot.luau`, `Config/Loot.luau`, `Config/Mutators.luau`).

**Tech Stack:** Luau, Rojo 7.7.1, Lune 0.11.2 (tests), StyLua, Selene. Same tools as Phase 2 (`tools/check.sh`, `tools/build.sh`).

**Spec:**
- `DEVELOPMENT_ROADMAP.md`, Phase 3.
- `GAME_DESIGN_DOCUMENT.md` §4.1 (Salvage), §4.6 (maps, variables, mutators), §5 (noise, deferred), §6.
- `SYSTEM_ARCHITECTURE.md` §5 (networking), §6 (items, anti-dupe), §6b (maps), §8 (rounds).

**Phase 3 split** (each part is its own plan; this is part a):
- **3a** is this plan: the Salvage loop.
- **3b** is the Listener monster plus the noise system.
- **3c** is PlayerData with DataStore session locking. In this plan, credits go through a `PlayerData.update(fn)` stand-in held in memory.
- **3d** is the art milestone: the first mesh monkey, one monster model, finished hall, example UI. Kai approves the look.

Keycards, doors, dismemberment, the Stitch Station and the other maps are Phase 4.

## Global Constraints
- Server authority for item identity, values, state, grabs, deposits, credits and run state (CLAUDE.md, ARCH §6).
- Client to server is intent only: `GrabItem(id, side)`, `ReleaseItem(side, throw)`, `VoteExtract()`. Every
  handler type-checks each argument, checks the sender, and is rate-limited with a token bucket. The limits are:
  grab 8/s, release 8/s, vote 2/s.
- Reach comes from the **shoulder**: 2.2 studs (`Movement.reach`). Server grab check is 2.2 + 1.0 leeway = 3.2 studs from
  the shoulder to the item surface.
- Plausible-path rule for items: sampled every 0.1 s, horizontal step ≤ (`Movement.maxFling` + 5) × 0.1 = 5.0 studs,
  with fall leeway up to the terminal speed of 100 studs/s. ARCH §6 says "30 max fling". That figure is stale:
  `maxFling` is 45, and the 5.0 figure already assumes it.
- Recycler credits **only if** all of these hold:
  - the item is `Held` by P, or was released by P within 3 s;
  - P's root is ≤ 12 studs from the hopper;
  - the item's last 2 s of samples pass the plausible-path rule.

  Each item is credited once, split equally between co-carriers.
- Loot tiers (GDD §4.1): Scrap (common, light), Gold (uncommon), Gems (rare), Artifacts (very rare, heavy,
  two handles, need two hands or two players).
- Mutators (GDD §4.6) in 3a: **Turbo** (+25% movement, and the guard caps scale too) and **Double Loot**.
- Original assets only. Everything is built in code, with no GILLA names or layouts. The map is bright and friendly.
- Verification wording: the pure core is Unit-tested (Lune). Roblox-side code is Implemented · Lint clean · Builds.
  Studio, multiplayer and device testing are Kai's.

## Review Focus
1. **Two players grab the same handle in the same frame.** Expected: the first server-accepted grab wins, and
   the second gets a rejection, not a duplicate. Covered by `same_handle_first_wins` in Task 4.
2. **Holder disconnects mid-carry.** Expected: the item drops and becomes server-owned, or the co-carrier becomes the
   owner. It never stays `Held` by a missing player. Covered by `holder_leaves` in Task 4.
3. **Item deposited twice.** This covers two touches in one frame and a second attempt after a credit.
   Expected: credited once. Covered by `deposit_once` in Task 5.
4. **Item thrown into the hopper by someone standing far away.** Expected: credited if the thrower released it
   within 3 s and was ≤ 12 studs away; otherwise rejected and returned. Covered by `throw_from_far_rejected` in Task 5.
5. **Item falls out of the map.** Expected: it respawns at its last valid position. Covered by `fell_out_respawns`
   in Task 4.

---

### Task 1: Map, loot and mutator data, plus validation

**Files:**
- Create: `src/ReplicatedStorage/Shared/Config/Maps/Depot.luau`
- Create: `src/ReplicatedStorage/Shared/Config/Loot.luau`
- Create: `src/ReplicatedStorage/Shared/Config/Mutators.luau`
- Create: `src/ReplicatedStorage/Shared/Core/MapConfigSchema.luau`
- Test: `tests/MapConfig.spec.luau`

**Interfaces:**
- Produces:
  - `MapConfig` holds:
    - `{ name, size: Vector3, verticality: number, lightPreset: string, spawnSets: {string: {Vector3}},`
      `variants: { {id: string, rooms: {RoomSpec}} }`;
    - `salvage = { lootDensity: number, lootSpawns: {Vector3}, hopper: Vector3,`
      `hub: Vector3, extractRadius: number, runSeconds: number } }`.
  - `RoomSpec = { kit: "Hall"|"Shelves"|"Loading"|"Office", origin: Vector3, rotY: number }`.
  - `Loot.tiers = { Scrap={value=5, weight=1, hands=1, chance=0.6}, Gold={value=20, weight=2, hands=1, chance=0.28},`
    `Gems={value=60, weight=1, hands=1, chance=0.1}, Artifact={value=200, weight=6, hands=2, chance=0.02} }`.
    The values are a starting point ⚑ for Kai.
  - `Mutators = { Turbo={modes={"Salvage","Hunt","HighWater"}, moveScale=1.25},`
    `DoubleLoot={modes={"Salvage"}, lootScale=2} }`.
  - `MapConfigSchema.validate(cfg): (boolean, string?)`. It checks the required fields and types, requires 2–3
    variants, and requires that every loot spawn lies inside `size`.
- The Depot has 2 variants (`"A"` and `"B"`, which reshuffle the shelf rows), 24 loot spawns, a hub and hopper near
  the spawn, and `runSeconds = 600`.

- [ ] **Step 1: Write the failing tests**
  - `depot_config_valid`: `validate(Depot)` returns `true`.
  - `missing_field_rejected`: a config without `salvage.hopper` returns `false` with a reason containing `"hopper"`.
  - `spawn_outside_rejected`: a loot spawn beyond `size` returns `false`.
  - `loot_chances_sum_to_one`: the tier chances sum to 1 ± 1e-9.
- [ ] **Step 2:** Run `lune run tests/run MapConfig`. Expected: FAIL (the modules are missing).
- [ ] **Step 3:** Implement the data files and `validate`.
- [ ] **Step 4:** The tests pass. **Step 5:** Run `tools/check.sh`, then commit "Phase 3a: map, loot and mutator data".

### Task 2: RoundSetup (pure)

**Files:**
- Create: `src/ReplicatedStorage/Shared/Core/RoundSetup.luau`
- Test: `tests/RoundSetup.spec.luau`

**Interfaces:**
- Consumes: MapConfig, Mutators, Movement (Task 1).
- Produces: `RoundSetup.build(map, mode: string, seed: number, mutatorIds: {string}?): Round`, where
  `Round = { variantId: string, mutators: {string}, moveScale: number, lootScale: number, guardCaps: {maxSpeed: number, terminal: number}, lootPlan: {{pos: Vector3, tier: string}} }`.
  - It is deterministic for the same seed and uses `Random.new(seed)`. Under Lune it uses a small LCG with the same
    contract (dual path, like `Vec`).
  - If `mutatorIds` is nil, it picks 0–1 random mutators valid for the mode.
  - `guardCaps.maxSpeed = Movement.maxFling * moveScale`.
  - The loot plan picks `round(#lootSpawns * lootDensity * lootScale)` spawns, capped at `#lootSpawns`. Each spawn's tier is
    rolled by chance.

- [ ] **Step 1: Write the failing tests**
  - `same_seed_same_round`: two builds with seed 42 are deep-equal.
  - `turbo_scales_caps`: with `{"Turbo"}`, `moveScale == 1.25` and `guardCaps.maxSpeed == 56.25`.
  - `double_loot_doubles_count`: the loot plan is twice the base size, capped at the spawn count.
  - `mutator_mode_filter`: a mode that the requested mutator doesn't list is dropped.
  - `tier_distribution`: over 2000 seeded rolls, Scrap lands in 0.55–0.65.
- [ ] **Steps 2–5:** Run the tests and watch them fail, implement, watch them pass, run check, then commit "Phase 3a: RoundSetup".

### Task 3: Turbo in movement and the guard

**Files:**
- Modify: `src/StarterPlayer/StarterPlayerScripts/Controllers/LocomotionController.luau`
- Modify: `src/ServerScriptService/Services/MovementGuardService.luau`
- Create: `src/ReplicatedStorage/Shared/Core/MovementScale.luau`
- Test: `tests/MovementScale.spec.luau`

**Interfaces:**
- Produces: `MovementScale.apply(base: Movement, scale: number): Movement`. It returns a copy where `assistRunSpeed`,
  `chainSpeed`, `maxFling`, `jumpSpeed` and `wallJumpSpeed` are multiplied by `scale`, and everything else is unchanged.
- The server publishes the round's `moveScale` as a Workspace attribute, `MoveScale`. The client applies it to its
  Movement copy; the guard uses `Round.guardCaps`.

- [ ] **Step 1: Failing tests**
  - `scale_copies_not_mutates`: the base is unchanged after `apply`.
  - `scale_1_identity`: `apply(Movement, 1)` gives equal values.
  - `turbo_values`: `apply(Movement, 1.25).maxFling == 56.25`.
- [ ] **Steps 2–5:** Fail, implement, pass, check, then commit "Phase 3a: Turbo movement scale".

### Task 4: ItemCore (pure item state, grabs, co-carry, path check)

**Files:**
- Create: `src/ReplicatedStorage/Shared/Core/ItemCore.luau`
- Test: `tests/ItemCore.spec.luau`

**Interfaces:**
- Produces:
  - `ItemCore.new(id: string, tier: string, pos: Vector3, loot): Item`, where
    `Item = { id, tier, value, hands, radius, state: "World"|"Held"|"Deposited", holders: {[string]: number}, owner: number?, lastValid: Vector3, samples: {{t: number, pos: Vector3}}, releasedBy: number?, releasedAt: number? }`.
    `holders` maps a handle (`"A"` or `"B"`) to a userId. Items with `hands = 1` have only handle `"A"`.
  - `ItemCore.tryGrab(item, userId, shoulder: Vector3, handle: "A"|"B", now): (boolean, string?)` rejects in these cases:
    - the item is Deposited;
    - the handle is already held;
    - the distance from the shoulder to the item surface is greater than 3.2;
    - the handle is `"B"` on a one-hand item.

    The first holder becomes `owner`.
  - `ItemCore.release(item, userId, now)`. When the last holder lets go, the state becomes World and
    `releasedBy`/`releasedAt` are set. When the owner lets go and a co-holder remains, ownership moves to the co-holder.
  - `ItemCore.playerLeft(item, userId, now)` works like `release`, without the thrower credit.
  - `ItemCore.sample(item, now, pos, caps): boolean`. It appends the sample (keeping 2 s), updates `lastValid` when the
    sample is plausible, and returns `false` on an implausible step (same rules as MovementGuardCore). Reuse its step
    check by extracting `MovementGuardCore.stepOk(dPos, dt, prevFall, caps)` as a shared function.
  - `ItemCore.pathOk(item, now): boolean`. It returns true if every consecutive pair in the last 2 s passes.
  - `ItemCore.fellOut(item, killY: number): Vector3?`. It returns `lastValid` if the position is below `killY`.
  - `ItemCore.carrySlow(item): number`. It is 1 for one-hand items, 0.7 for a two-hand item with a single holder, and 1 when
    the item is co-carried.

- [ ] **Step 1: Failing tests**
  - `grab_in_reach_ok`
  - `grab_out_of_reach_rejected`: 3.3 studs away gives `false, "reach"`.
  - `same_handle_first_wins`
  - `artifact_second_handle_coholds`: two holders, and `carrySlow == 1`.
  - `owner_release_passes_ownership`
  - `holder_leaves`: an item with a single holder becomes World. With a co-holder, the co-holder becomes the owner.
  - `teleport_sample_fails_path`: a 30-stud jump in one sample makes `pathOk` false.
  - `fell_out_respawns`: below `killY = -40`, it returns `lastValid`.
  - `deposited_cannot_be_grabbed`
- [ ] **Steps 2–5:** Fail, implement (including the `stepOk` extraction; the guard tests must stay green), pass,
  check, then commit "Phase 3a: ItemCore".

### Task 5: RecyclerCore (pure deposit decision) and the PlayerData stand-in

**Files:**
- Create: `src/ReplicatedStorage/Shared/Core/RecyclerCore.luau`
- Create: `src/ServerScriptService/Services/PlayerDataStub.luau`
- Test: `tests/RecyclerCore.spec.luau`

**Interfaces:**
- Consumes: ItemCore.
- Produces:
  - `RecyclerCore.decide(item, rootsByUser: {[number]: Vector3}, hopper: Vector3, now): Decision`, where
    `Decision = { ok: boolean, reason: string?, credits: {[number]: number}?, returnTo: Vector3? }`.

    Crediting rules:
    - The item must be Held, or released within 3 s by `releasedBy`.
    - Every crediting player's root must be ≤ 12 from the hopper.
    - `pathOk` must hold.
    - The value is split equally between the current holders, or goes entirely to `releasedBy`.
    - On success the item becomes `Deposited`.
    - On failure, `returnTo = item.lastValid`.
  - `PlayerDataStub.update(userId, fn: (data) -> ())`. The data shape is `{ bananas: number }`, kept in memory.
    `PlayerDataStub.get(userId)`. Part 3c swaps in the DataStore version with the same API.

- [ ] **Step 1: Failing tests**
  - `held_near_hopper_credits`
  - `co_carry_splits`: value 200 gives 100 each.
  - `deposit_once`: a second `decide` on the same item gives `ok = false, reason = "deposited"`.
  - `throw_from_far_rejected`: released 1 s ago by a player whose root is 20 studs away gives `false`, and `returnTo` is set.
  - `throw_in_time_credits`: released 2 s ago, root 8 studs away gives `true`.
  - `stale_release_rejected`: released 4 s ago gives `false`.
  - `bad_path_rejected`
- [ ] **Steps 2–5:** Fail, implement, pass, check, then commit "Phase 3a: RecyclerCore".

### Task 6: RunState (pure run flow)

**Files:**
- Create: `src/ReplicatedStorage/Shared/Core/RunState.luau`
- Test: `tests/RunState.spec.luau`

**Interfaces:**
- Produces: `RunState.new(runSeconds, now): Run` with `phase: "Intro"|"Active"|"Results"`, `endsAt`, `votes: {[number]: boolean}`,
  `pool: number` and `perPlayer: {[number]: number}`. Functions:
  - `RunState.tick(run, now, playersAtHub: {number}, allPlayers: {number})`:
    - Intro lasts 5 s, then becomes Active.
    - Active becomes Results when one of these happens: the timer runs out, or every player has voted and every player is at the hub. A vote counts only while that player is at the hub.
  - `RunState.vote(run, userId)`
  - `RunState.credit(run, credits)`

- [ ] **Step 1: Failing tests**
  - `intro_then_active`
  - `timer_ends_run`
  - `extract_needs_everyone_at_hub`
  - `vote_ignored_away_from_hub`
  - `credit_updates_pool_and_share`
- [ ] **Steps 2–5:** Fail, implement, pass, check, then commit "Phase 3a: RunState".

### Task 7: Depot greybox builder and SalvageService (Roblox side)

**Files:**
- Create: `src/ServerScriptService/Services/DepotBuilder.luau`
- Create: `src/ServerScriptService/Services/ItemService.luau`
- Create: `src/ServerScriptService/Services/RecyclerService.luau`
- Create: `src/ServerScriptService/Services/SalvageService.luau`
- Modify: `src/ReplicatedStorage/Shared/Net/Remotes.luau` (add `GrabItem`, `ReleaseItem`, `VoteExtract`, `RunState`, `Toast`)
- Modify: `src/ServerScriptService/Server.server.luau` (keep the Gym as the lobby, and build the Depot 300 studs away)

**Interfaces:**
- `DepotBuilder.build(map, variantId): Model` builds the room kits from code:
  - `Hall` is an open floor with high windows (bright).
  - `Shelves` are rows of 12-tall climbable shelving with gaps.
  - `Loading` is a dock with ramps and crates.
  - `Office` is a small room with a desk.

  It also builds a recycler hopper part (a server zone 6×4×6) and a hub pad, places a sign on each, and gives every
  loot spawn an invisible marker.
- `ItemService`:
  - spawns item parts from `Round.lootPlan` with a size and colour per tier (Scrap grey, Gold yellow, Gems cyan,
    Artifact purple and big with two handle knobs);
  - handles the `GrabItem` and `ReleaseItem` remotes;
  - attaches a held item to the hand with a server-created weld and sets network ownership to the owner;
  - samples items at 10 Hz;
  - respawns items that fall out of the map.
- `RecyclerService`: on a hopper touch, calls `RecyclerCore.decide`. On success it credits through
  `PlayerDataStub.update`, destroys the item, plays crusher feedback (a tween and a sound placeholder) and fires
  `Toast`. On failure it pivots the item back.
- `SalvageService` runs `RoundSetup` → build → `RunState` loop at 4 Hz, and broadcasts `RunState` snapshots.
- The client `Use` input (E / X / the Use button) fires `GrabItem` for the nearest item in reach under the
  crosshair, using the free hand or both hands for heavy items. `Drop` fires `ReleaseItem`; holding Drop throws.

- [ ] **Step 1:** Implement the services. Every remote handler checks argument types and the sender, and
  uses the rate limits from Global Constraints.
- [ ] **Step 2:** Run `tools/check.sh` and `tools/build.sh`. Expected: clean, and the build succeeds.
- [ ] **Step 3:** Commit "Phase 3a: Depot greybox, items, recycler, salvage loop".

### Task 8: HUD, docs and the Studio checklist

**Files:**
- Create: `src/StarterPlayer/StarterPlayerScripts/Controllers/SalvageHud.luau`
- Modify: `TESTING_GUIDE.md`, `DEVELOPMENT_LOG.md`, `DEVELOPMENT_ROADMAP.md`

- [ ] **Step 1:** Build the HUD. It shows the run timer, the team banana pool and your share, a toast for each deposit
  with a breakdown, "Vote to extract (at hub)", and a carry indicator. It uses Fredoka for headings and Builder Sans
  for text (ART_DIRECTION), keeps button touch targets ≥ 72 px on phone, and draws every element through UIScale.
- [ ] **Step 2:** Add a "Phase 3a Salvage checklist" to TESTING_GUIDE, with one row each for: grab with one hand,
  heavy two-hand item, co-carry with 2 players, throw into the hopper, deposit from far away (must fail), item
  falling off the map, extraction vote, Turbo round, and Double Loot round. Each row has PC, Gamepad and Phone columns.
- [ ] **Step 3:** Run `tools/check.sh` and `tools/build.sh`, and record the results in DEVELOPMENT_LOG. Set the roadmap to "3a built". Commit and push.
- [ ] **Step 4:** Run a fresh Audrey review (software rubric). Fix the Critical and Important findings with failing tests first.
