# Project Simian: handoff and permanent instructions for Claude

Read this file first. It holds everything needed to continue without the original chat.
The docs listed under "Files" hold the detail; this file says where things stand.

**Codename:** Project Simian. Kai wanted the title "Grilla". Claude declined to build the game under that name
because it's a one-letter variant of the existing game GILLA (see DEVELOPMENT_LOG). **Title (Kai, 2026-12-20): "Graba".**
Don't use "Grilla", "grilla.io" or anything close to GILLA.

## Goal
**"Fast little monkeys, bright places, gross monsters that want your arms."**

An original Roblox multiplayer game in the arm-locomotion genre (Gorilla Tag, GILLA VR):
- Small monkey characters move by pushing off the world with their hands.
- Players race through bright maps, collect valuables and avoid monsters.
- Three modes:
  - **Salvage:** co-op loot to a recycler, with keycards and monsters.
  - **Hunt:** one player is the monster, with sonar.
  - **High Water:** 7 rounds on sinking platforms, with an aquatic monster.
- Made for Roblox on PC, phone, tablet and console. **No VR in v1.** Fast-paced movement and gameplay.

## Status (as of 2026-12-09)
| Phase | Status |
|---|---|
| 1 Research & planning | **Done.** Audrey 7.0 (approved with conditions). Kai approved. |
| 2 Character & movement prototype | **Built** on branch `phase2-movement` (not merged to `main`). Audrey 6.5, approved with conditions; her four Important findings are fixed. **Waiting on Kai's Studio test.** |
| 3–10 | Not started. See DEVELOPMENT_ROADMAP.md. |

### Done in Phase 2
**Pure Luau core** (no Instances; unit-tested with Lune here):
- `LocomotionCore` handles arm-locomotion physics: plant, push, fling (cap 45), slide along surfaces, grip skin, coyote jump, contact gap, and dt substepping.
- `AssistDriver` is the auto knuckle-run, about 22 studs/s.
- `SwingDriver` handles aim, plant within reach, pull, push, orbit and pole chaining.
- `MovementGuardCore` is the server movement check, sampling at 10 Hz with three strikes before a snap-back.

**Roblox side** (Implemented · Lint clean · Builds with Rojo; not run in Studio):
- `MonkeyRig`: the part-built monkey. The root part is named `HumanoidRootPart`.
- Services: `CharacterService`, `MovementGuardService` and `GymBuilder` (greybox gym with signs).
- Client controllers: input, camera (first person), touch controls, locomotion and arm IK.
- A Studio-only tuning panel (F2).
- Roblox's default movement and touch controls are disabled.

**Verification:**
- `tools/check.sh`: 52 passed, 0 failed. StyLua and Selene are clean.
- `tools/build.sh` builds `build/Simian.rbxl`.
- Nothing has been tested in Studio, multiplayer or on devices.

### What's left (next steps, in order)
0. **Newest work (2026-12-14, latest):** pick your mode on the title screen (ModeSelect; Hunt / Salvage / High Water
   run side by side, no vote), Monkey Grove lobby (LobbyBuilder). **Before that:** title screen, High Water mode, maps Cold Storage, The Foundry, Storm Dock, Spillway. Claude can
   read Kai's Studio logs on his Mac (`~/Library/Logs/Roblox/*_last.log`, grep CreatorError) when the Mac is attached.
   **Earlier (2026-12-14):** same branch `phase3c-hunt`: v1 completed in code (saving, rewards, cosmetics shop,
   how-to-play, settings, leaderboard, PUBLISHING_GUIDE.md). Next: Kai's Studio test (TESTING_GUIDE "Hunt round"
   and "v1 menus" checklists), then publish.
   **Before that (2026-12-12):** branch `phase3c-hunt` (built on `phase3b-listener`). Kai made the **Hunt round
   the main game** (one player is the monster, 2 minutes to catch everyone; Salvage/High Water later). Built, not
   yet reviewed by Audrey (Kai said pause). Next: Kai's Studio test (TESTING_GUIDE "Hunt round checklist").
   **Previous (2026-12-11):** branch `phase3b-listener` (built on `wall-moves`, which has all movement changes:
   walk/sprint, wall run/jump, mantle, air steering, reach 3.5) adds Phase 3b, the Listener and noise. Waiting on
   Audrey's 3b review fixes (see AUDREY_REPORTS) and then Kai's Studio test (TESTING_GUIDE "Phase 3b Listener
   checklist"). Nothing is merged to `main`.
   **Older note (paused 2026-12-09):** Branch `phase3a-salvage` holds Phase 3a (Salvage loop), Audrey's fixes,
   grab range 6, reach 3 and 3 wall jumps. Kai's open bug: "the arms still don't grab what I click" (BUGS.md, Open).
   Fix that first, then Kai re-tests the Phase 3a Salvage checklist in TESTING_GUIDE.md.
1. **Kai's Studio test.** Kai fills in "Phase 2 movement checklist" in TESTING_GUIDE.md. Fix what fails: expect
   some runtime bugs, since the Roblox-side code has never run. Copy results into DEVELOPMENT_LOG and BUGS.
2. **Deferred minor findings** from Audrey (listed in AUDREY_REPORTS.md):
   - The phone Hand toggle picks its side from rounding noise.
   - Planted hands drag the body back after a server snap-back.
   - DEVELOPMENT_ROADMAP deliverable 7 still lists the deferred spikes.
3. **Merge to `main`.** Merge `phase2-movement` only once Kai says so.
4. **Audrey repo record.** Phase 2's score is not yet recorded in the Audrey repo. `engine/audrey.py record` needs
   a full 100-reviewer panel JSON, which costs a lot of usage, so ask Kai first.
5. **Phase 3:** first playable facility. This means The Depot map, the MapConfig data file, RoundSetup, the Turbo and
   Double Loot mutators, and minimal PlayerData. Plan it with the writing-plans skill before coding; see the
   roadmap.

### Open questions for Kai (don't decide these yourself)
- **Game title.** Decided: "Graba" (2026-12-20). "Grilla"/"grilla.io" were declined.
- **Server Authority mode vs the current setup.** Currently the client owns its physics and the server runs the
  MovementGuard. The recommendation is to keep the current setup through Phase 3 and revisit in Phase 7. ⚑ Kai decides.
- **Stitch Station** costs and head rules (marked ⚑ in GDD §4.1).
- **Power Grid twist.** It assumed dark zones, but the map is now friendly. Drop it or flip it?

## Key decisions (recorded in DEVELOPMENT_LOG "Owner decisions")
**Platform and feel:**
- Roblox only (PC, phone, tablet, console). **VR dropped.** The hand-target abstraction is kept.
- Movement must be **fast, like GILLA**: fast arm swings, fast-paced play, a skill gap kept.

**Tone and content:**
- **Maps are friendly and bright; only the monsters and captures are scary.** Flicker is only a
  monster-proximity warning.
- Gore option **A**: cartoon dismemberment (stuffing and black ichor, no realistic blood).
  - Target maturity label: Mild/Moderate.
  - Losing an arm means playing one-handed. The arm can be carried as loot to the Stitch Station.

**Content scope:**
- **Many maps, each with many variables, applying across modes.** The maps are Training Yard, The Depot, Cold Storage, The Foundry, Greenhouse Labs, Rooftops, Storm Dock and Spillway. There are also mutators (GDD §4.6).

**Movement tuning** (GDD §3; all in `Config/Movement.luau`):

| Setting | Value |
|---|---|
| Reach | 3.5 (Kai: 2.2 → 3 on 2026-12-09, → 3.5 on 2026-12-11); loot grab range 6 |
| Grab aim assist | 12° (aiming just beside a surface still grabs) |
| Swing smoothing | 0.08 s stick ease-in |
| Fling multiplier | 1.3–1.6 |
| Max fling | 45 |
| Chain speed | 32 |
| Sprint | 21 (Kai: 22 → 19 → 21 on 2026-12-11): hold Shift, click left stick, or phone Sprint toggle |
| Walk | 13 (default, no sprint) |
| Climbing | W always pulls toward a hand above you while you look up (climbPullY 0.3, climbLookY 0.2) |
| Coyote time | 0.12 s |
| Gravity | 120 |
| Air steering | turn 300°/s toward your view, keep 85% of speed on a U-turn |
| Wall jumps per air time | 6 (cooldown 0.25 s, push 0.7) |
| Wall run | min speed 14, max angle 50°, 1.25 s, drop 2.5 studs/s; ends if something blocks you |
| Climb-over (mantle) | hold W at a ledge up to 3.2 studs above you: 0.3 s climb onto it |
| Spam-click | taps under 0.08 s get no release fling; a grab soaks up momentum over 0.1 s |
| Jump | straight up, keeps your speed but adds none (Kai, 2026-12-11) |

**Phase 2 rulings** (the details are in Kai's summary and in commit messages):
- Hands slide along surfaces, plus a 0.15 grip skin.
- Assist speed scale 1.2.
- Swing forward pulls toward the anchor only when it is straight ahead; otherwise it pushes along the camera.
- Contact gap and cast skin of 0.03.
- The jump's horizontal speed is capped at maxFling.
- The chain test threshold is 27.5.
- Selene uses `roblox_min.yml`, because `generate-roblox-std` can't reach GitHub from the cloud.

## Kai's preferences (how to work with Kai)
- **Kai owns the direction.** Major gameplay changes need Kai's approval. Ask, then record the decision.
- **Use as little usage as possible.** Prefer fewer, bigger steps and less narration. Use one reviewer agent
  rather than many. Don't run costly extras without asking.
- **Keep giving short progress updates** during long work.
- **Plain language.** Kai isn't a programmer, so explain results in game terms.
- **Never claim something works without saying how far it was verified** (levels below).
- **Original work only** (rule below).

## Originality rule (non-negotiable)
GILLA VR is a reference for genre, mechanics and *feel*, not something to copy.
- Mechanics and genre conventions may be shared. Examples: arm locomotion, deposit-for-currency loops, keycards,
  one-player-is-the-monster rounds, sinking platforms.
- Never reuse GILLA VR's name, characters, monster designs, map layouts, art, audio, UI, logos,
  or its distinctive mode/item names. All assets are made for this project, and geometry is built in code.
- Do not import free models without inspecting them and checking their licence.

## Working rules
1. Record decisions in DEVELOPMENT_LOG.md under "Owner decisions".
2. Verification levels, use exactly: Implemented · Code-reviewed · Lint/typecheck clean · Unit-tested (Lune) ·
   Tested in Studio · Tested multiplayer · Tested on <platform>.
3. The cloud container can't run Roblox Studio. Anything needing it is "Not tested — blocked: needs Studio on
   Kai's machine" until Kai reports results.
4. **Phase gates.** A phase is done only after Audrey reviews it and Kai accepts it or explicitly waives the listed
   issues. Record waivers in BUGS.md.
5. **Keep the docs current:** DEVELOPMENT_ROADMAP, SYSTEM_ARCHITECTURE, GAME_DESIGN_DOCUMENT, ART_DIRECTION,
   DEVELOPMENT_LOG, BUGS, AUDREY_REPORTS, TESTING_GUIDE.
6. **Never silently drop a requested feature.** If Roblox can't do it, add it to BUGS.md "Platform limitations"
   along with the closest alternative.
7. **Git:**
   - Work on a branch, never directly on `main`; merge only with Kai's OK.
   - Commit messages end with the session attribution lines.
   - Don't commit secrets.

## Code rules
- Luau, with `--!strict` in new modules. Rojo layout under `src/` (see `default.project.json`).
- **Pure logic** (physics, scoring, state machines, economy maths) lives in `src/ReplicatedStorage/Shared/Core`,
  with no Instances. It uses the dual-require pattern so Lune can test it:
  `local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")`
- **The server is authoritative** for currency, items, deposits, keycards, doors, round state, captures, monster
  selection, rewards, unlocks and persistence.
- **Every RemoteEvent handler:** type-check every argument, check the sender is allowed, rate-limit.
- One system per module. No god scripts.
- **TDD:** write the failing Lune test first. Tests are `tests/*.spec.luau`. Use `FakeWorld` (with `{robloxLike=true}`
  for Spherecast-like behaviour).
- **Before every commit:** run `tools/check.sh` (StyLua check, Selene, Lune tests), then `tools/build.sh`.

## Tools and environment
- **Toolchain:** Rojo 7.7.1, Lune 0.11.2, StyLua 2.6.0, Selene 0.33.0, pinned in `rokit.toml`.
  - In the cloud container, install with `tools/install-tools.sh` (`cargo install`). GitHub *release downloads* are
    blocked there; cloning public repos works.
  - On Kai's PC, use `rokit install`.
- **Repos:**
  - Game: `grodt9866/roblox2398428497` (branches `main` and `phase2-movement`).
  - Audrey: `grodt9866/audrey` (private).
- **No passwords or API keys** are needed or stored in this project.

## Audrey
Audrey is Kai's independent reviewer. Her rules live in the `grodt9866/audrey` repo:
- `Core Instructions/Audrey Core.md`
- `Quality Standards/Quality Standards.md`
- the `software` rubric for code

How to run her:
- Run her as a *fresh* subagent, given only the finished work and these rules, never the developer's reasoning.
- Her gate report goes in AUDREY_REPORTS.md (Passed / Failed / N/A / Not tested / Blocked per item).
- Her scored review is recorded via `engine/audrey.py record <review.json>`. It needs a 100-reviewer panel; ask
  Kai first because of the usage cost.
- She does not edit the game.

## Files (everything in the repo)
**Docs:**
- `README.md`: project overview.
- `CLAUDE.md`: this file.
- `GAME_DESIGN_DOCUMENT.md`: modes, controls (§3), dismemberment (§4.1), maps and variables (§4.6), noise, social.
- `SYSTEM_ARCHITECTURE.md`: code layout, character, locomotion, guard, items, maps, monsters, data.
- `ART_DIRECTION.md`: look, palette, monsters, UI fonts.
- `DEVELOPMENT_ROADMAP.md`: 10 phases, exit criteria, status.
- `DEVELOPMENT_LOG.md`: owner decisions, dated log, spikes, verification.
- `BUGS.md`: open bugs, deferred doc issues, platform limitations, waivers.
- `TESTING_GUIDE.md`: setup on Kai's PC, the controls checklist, the Phase 2 movement checklist.
- `AUDREY_REPORTS.md`: Phase 1 and Phase 2 reviews.
- `docs/BRIEF_TRACEABILITY.md`: original brief items mapped to doc sections.
- `docs/research/GILLA_VR_REFERENCE.md` and `docs/research/ROBLOX_TECH_RESEARCH.md`: research.
- `docs/concepts/look-samples.html`: three.js concept page (monkeys, monsters, capture, facility, HUD).
- `docs/superpowers/plans/2026-12-09-phase2-movement-prototype.md`: the Phase 2 plan.

**Config and tools:**
- `default.project.json`: Rojo project. Workspace gravity is 120 and StreamingEnabled is on; default movement modes are Scriptable.
- `rokit.toml`, `stylua.toml`, `selene.toml`, `roblox_min.yml`.
- `tools/install-tools.sh`, `tools/check.sh`, `tools/build.sh`.

**Source** (`src/`):
- `ReplicatedStorage/Shared/Config/Movement.luau`: all movement tuning. `Config/Monsters.luau`: noise and Listener tuning.
- `ReplicatedStorage/Shared/Util/Vec.luau`: Vector3 for both Roblox and Lune.
- `ReplicatedStorage/Shared/Core/LocomotionCore.luau`, `AssistDriver.luau`, `SwingDriver.luau`, `MovementGuardCore.luau`, `HandVisual.luau` (how hands/arms are drawn), `NoiseModel.luau`, `Hearing.luau`, `MonsterBrain.luau` (Listener AI).
- `ReplicatedStorage/Shared/Adapters/RobloxWorld.luau`: Spherecast-backed world.
- `ReplicatedStorage/Shared/Rig/MonkeyRig.luau`.
- `ReplicatedStorage/Shared/Net/Remotes.luau`: only `TuningApplied`, Studio only.
- `ServerScriptService/Server.server.luau`, plus `Services/CharacterService.luau`, `GymBuilder.luau`, `MovementGuardService.luau`, and the Salvage/monster services (`ItemService`, `RecyclerService`, `SalvageService`, `DepotBuilder`, `NoiseService`, `MonsterService`, `ListenerModel`).
- `StarterPlayer/StarterPlayerScripts/Client.client.luau`, plus `Controllers/InputController.luau`, `TouchControls.luau`, `CameraController.luau`, `LocomotionController.luau`, `ArmVisuals.luau` and `TuningPanel.luau`.
- `StarterPlayer/StarterCharacterScripts/.gitkeep`.

**Tests** (`tests/`):
- `run.luau` is the runner: `lune run tests/run [filter]`.
- `helpers/Expect.luau` and `helpers/FakeWorld.luau`.
- `Smoke.spec.luau`, `LocomotionCore.spec.luau`, `AssistDriver.spec.luau`, `SwingDriver.spec.luau`, `MovementGuardCore.spec.luau`,
  `WallRun.spec.luau`, `Playtest.spec.luau` (simulated player in the gym's wall-run lane and chimney, from `Config/GymLayout.luau`).

**Generated (not in git):** `build/Simian.rbxl`. Rebuild it with `tools/build.sh`.
