# Development Log

## Owner decisions
| Date | Decision | Source |
|---|---|---|
| 2026-12-09 | Build an original Roblox game in GILLA VR's genre. Movement and character first. Audrey reviews every phase. | Kai's master brief |
| 2026-12-09 | Map is friendly, not scary. Only monsters and captures are scary. | Kai, chat |
| 2026-12-12 | The Listener becomes a scary-looking monkey (original: gaunt, hairless, knuckle-walking, no face, brass horns with toothed throats where the face should be). Replaces "not ape-like". | Kai, chat |
| 2026-12-12 | Don't change the screen for monster warnings: keep it working like GILLA (existing edge warning left as is; no shake or extra effects). | Kai, chat |
| 2026-12-12 | **Main game = Hunt round** (like Among Us): each round one player is picked as the monster (the scary monkey) and has 2 minutes to catch every other monkey. Everyone knows who the monster is. Build it first; Salvage and High Water come later. | Kai, chat |
| 2026-12-14 | "Finish the game" / "we can make changes later": Claude finishes v1 of the Hunt game (saving, rewards, cosmetic shop for bananas, how-to-play, settings, leaderboard, publishing guide) without further questions. | Kai, chat |
| 2026-12-14 | "Skip all the testing, just make it and revise later": keep building without waiting for Studio tests (Claude still runs the automatic checks). | Kai, chat |
| 2026-12-14 | "Make the maps and game modes and the starting page": players now vote between Hunt (main), Salvage and High Water in the lobby; all 8 GDD maps exist; a title screen with PLAY. | Kai, chat |
| 2026-12-14 | "Make it so you can select the game mode before you even go into the game": no lobby vote; you pick Hunt, Salvage or High Water on the title screen and all three run side by side. | Kai, chat |
| 2026-12-14 | "Make the map just like a Gilla map": the grey test gym lobby is replaced by Monkey Grove, an original jungle-clearing lobby in that style (GILLA layouts and art are not copied: originality rule). | Kai, chat |
| 2026-12-09 | **Phase 1 approved.** | Kai, chat |
| 2026-12-09 | Made for Roblox (PC/phone/tablet/console), **not VR**. | Kai, chat |
| 2026-12-09 | Fast-paced movement and gameplay; arm swinging fast (skill gap kept, manual swing fastest). | Kai, chat |
| 2026-12-09 | A roster of many maps with variables that apply per mode (GDD §4.6). | Kai, chat |
| 2026-12-09 | Kai asked for the name "Grilla". Claude declined: it's a one-letter variant of GILLA. Codename stays. | Kai, chat |
| 2026-12-09 | Gore: option A, cartoon dismemberment (stuffing and ichor), target Mild/Moderate label. Realistic gore (Restricted, 18+) rejected. | Kai, chat |

## 2026-12-09: Phase 1 started
- Workspace was empty. Created repo `simian/` (local git; no GitHub remote yet ⚑).
- Tools found: git, Node 22, Python 3, cargo 1.97. No Rojo/Lune/StyLua/Selene. These are buildable
  from crates.io. GitHub release downloads are blocked by the network policy.
- Research done by two research subagents from search snippets (the target pages couldn't be fetched
  directly). See `docs/research/`.
- Key findings: arm locomotion is feasible as custom code. AvatarGestures is unsuitable. Voice
  *loudness* is readable client-side only. Server Authority mode is new with unclear status. Studio
  and VR testing need Kai's machine.
- Codename "Project Simian". Mode working names: Salvage, Hunt, High Water. GILLA-specific names
  are deliberately not used.
- Attached Kai's `grodt9866/audrey` repo so Audrey reviews follow Kai's real rules.

## 2026-12-09: Audrey Phase 1 review 1, 6.3/10, approved with conditions
Fixes applied (commit after ee21534):
- P1: removed the voice reward multiplier and aligned GDD, research and BUGS.
- P2: Server Authority reframed as an architecture fork. Gotham replaced with Builder Sans. Party flow fixed.
  Light budgets made realistic. "Never through walls" softened and a tunnelling test added. Claims tagged.
- P3: per-platform camera and input table with no shared bindings. Two-thumb phone layout and tablet notes.
- P4: deposits check holder proximity and the item's path. MovementGuard covers held items. Edge cases listed.
- P5: VR comfort and safety, players per mode, audience and maturity, colour-blind keycards, music plan,
  VR required at Phase 2 exit, effort estimates, docs/BRIEF_TRACEABILITY.md.
- P6: originality *proposals* for Kai (Power Grid, Echo Sonar plus decoys, storm dock / rising tide /
  hand-catch rescue, horn-slug Listener). These are marked ⚑ and are not decided.
- P7: minimal PlayerData moved into Phase 3. P8: units defined, original one-line pitch, source ranking.

## 2026-12-09: Audrey re-check, 6.8/10, approved with conditions. Fixes applied:
- P1: research row 7 now matches GDD/BUGS (no reward, because a client can always report silence).
- P4: deposit path step tied to the movement cap (3.5 studs per 0.1 s), held-item-within-reach check, server-side
  grab reach check, co-carry defined.
- P3: phone Hand is a toggle (camera stays free), contextual Use button on every platform, drop/throw,
  controls checklist added to TESTING_GUIDE.
- Contradictions: Hunt 4–10 everywhere. Power Grid logic corrected (light helps the Warden see you).
  Luau Execution status line made consistent.

## 2026-12-09: Audrey final check, 7.0/10, approved with conditions (nothing blocks Phase 2)
Cleanup applied after it: ARCH §6 rewritten (co-carry state model, one reach reference = shoulder,
server grab reach 3.2 studs, fall leeway, misplaced sentences restored). GDD "one job per context"
rule with Use priority, phone drop/throw. Gamepad added to the Phase 2 exit. Interact row in the controls
checklist. TESTING_GUIDE Luau status aligned. Remaining deferred polish (Audrey): source URLs and dates in
research rows 9/10, rescue window vs Drowner 0.9 s in High Water. These are in BUGS.md.

## 2026-12-09: Look samples (concept sketch, not game code)
- Repo moved to GitHub `grodt9866/roblox2398428497`.
- Kai asked to see samples. Built `docs/concepts/look-samples.html`: a three.js browser sketch of the monkeys
  (3 variants, IK arms, eyes that track the pointer), the 4 monsters, a facility hallway with the recycler, and
  a HUD mock-up with the phone layout. It is published as a private artifact.
- Verification: rendered in headless Chromium (SwiftShader) at 1280×760 and 390×844. No script errors.
  Not a Roblox render: the in-game look depends on our meshes and Roblox lighting.
- Self-noted weakness: the recycler doesn't read as a landmark from the hall entrance yet.

## 2026-12-09: Kai feedback on look samples
- Kai: change how the lights flicker, make the monsters scarier, "as much gore as allowed", and rename to "Grilla".
- Done in the sketch: lights now have steady/stutter/dying-with-sparks behaviours plus a far-to-near dimming
  wave ("something passed"). Scarier monsters: toothed maws (Listener), red eye and torn cables (Warden),
  upside-down face with a jaw and claws (Ceiling Thing), lamprey teeth (Drowner). No blood yet.
- Pending Kai decisions: (1) maturity label, which decides the gore ceiling and the audience (see GDD §6b);
  (2) name. "Grilla" was flagged as confusingly close to the existing game GILLA, so a rename is not applied yet.

## 2026-12-09: Kai chose cartoon dismemberment and a friendly map
- Sample page updated: bright, steady hallway (flicker is now only the monster-warning wave), ichor puddles and drips
  on monsters, torn-off stuffed arms in the Ceiling Thing's lair, and a new **Capture** scene (claw tears an arm off,
  stuffing burst, ichor splats, the monkey continues one-handed). Rendered in headless Chromium, no script errors.
- GDD updated: pillar 5 rewritten, dismemberment rules and Stitch Station (⚑ costs, head rules), §6b gore level and label.
  ART_DIRECTION mood and lighting rewritten.
- Flagged conflict: the Power Grid twist assumed dark zones. Kai to decide whether to drop or flip it.
- Name still pending ("Grilla" advised against as too close to GILLA).

## 2026-12-09: Phase 2 spike (a): Humanoid shell
- Chosen: each monkey is a part-built Model (MonkeyRig) with a sphere `HumanoidRootPart` as the physics body,
  welded cosmetic body/head, two separate hand assemblies driven by AlignPosition, and anchored arm segments that
  every client poses locally. A Humanoid is kept only as a shell (name tag, chat bubble, Died event, camera
  subject), with `RequiresNeck=false` and `BreakJointsOnDeath=false`. The client puts it in the Physics state.
- The root part is named `HumanoidRootPart` (not `Root` as in the plan) because Roblox only treats a part with
  that name as the Humanoid's root.
- **Kai must check in Studio:** name tag and chat bubble appear over the head; the camera follows; dying
  (e.g. reset) respawns after 3 s at the SpawnPad; nothing falls apart on spawn.
- Selene: `selene generate-roblox-std` cannot reach its API dump from the cloud container (TLS), so
  `roblox_min.yml` (Luau std + the Roblox globals we use) is checked in instead.

## 2026-12-09: Phase 2 spike (b): Server Authority (paper evaluation)
- What it is: `Workspace.AuthorityMode = Server`, where the server simulates physics and the client predicts and
  rolls back. Prerequisites (DevForum, search-verified only): StreamingEnabled, fixed-rate simulation, the Input
  Action System, and next-gen replication. The DevForum post warns about physics jitter.
- Fit with our design: LocomotionCore is already pure, deterministic per step, and driven by a small input
  snapshot (hand intents, jump, aim). That is the shape prediction/rollback needs. The cost is porting input to
  the Input Action System and running the core on the server for every player at a fixed rate.
- Recommendation: **ship Phase 2–3 on client-owned physics with the MovementGuard** (built, unit-tested). Revisit
  Server Authority in Phase 7 (hardening), when Hunt/High Water make cheating matter more, with a Studio
  prototype first. **⚑ Kai decides.**

## 2026-12-09: Phase 2 spike (c): voice loudness: deferred
- Voice-as-noise is not needed for movement, and Kai's priorities (fast movement, maps, no VR) moved it later.
  Deferred to the Salvage noise work (Phase 4).

## 2026-12-09: Phase 2 built (movement prototype)
- Pure Luau core: LocomotionCore (arm locomotion), AssistDriver (auto knuckle-run), SwingDriver (aim, plant,
  pull, push, swing), MovementGuardCore (server checks). Roblox side: MonkeyRig, CharacterService,
  MovementGuardService, GymBuilder, client controllers (input, camera, touch, locomotion, arm IK), Studio
  tuning panel (F2).
- Rulings made during the build are listed in the Phase 2 summary to Kai (hand slide and grip skin for climbing,
  assist speed compensation, swing forward-along-camera, root named HumanoidRootPart).
- **Verification:** `tools/check.sh` → StyLua clean, Selene 0 errors / 0 warnings, Lune `31 passed, 0 failed`.
  `tools/build.sh` → `build/Simian.rbxl` built (27,119 bytes). Levels: pure core = Unit-tested (Lune);
  Roblox-side code = Implemented · Lint clean · Builds with Rojo. **Not tested: needs Studio on Kai's machine**
  (feel, controls on each platform, multiplayer arms, guard false positives).

## 2026-12-09: Kai's first Studio test: runaway slide (fixed)
- Kai: tapping A sent the monkey backwards without stopping; fell off the gym and couldn't get back.
- Causes: (1) a fresh hand grab applied its floor penetration as a one-frame body snap, which went into the
  velocity history (~26 studs/s) and was flung on release; (2) no ground friction; (3) no respawn after a fall.
- Fixes: grabs remember their offset (`HandState.grab`) so only later hand motion moves the body; ground friction
  (`groundDecel` 90 below run speed, `groundDecelFast` 25 above); assisted-run releases don't fling (`noFling`);
  server respawns anyone below y = −40. New tests: `plant_injects_no_velocity`, `ground_friction_stops_slide`,
  `assist_stops_quickly`. `tools/check.sh` → 57 passed, 0 failed. Not yet re-tested in Studio.

## 2026-12-09: Kai's second Studio test: still sliding; ice slows; wants wall jumps
- Cause of sliding: Roblox can hold the body a hair above the floor, so the core never saw ground and never
  applied friction. Fix: a short downward ground probe (`groundProbe` 0.15); friction raised (150 / 60).
- Ice: now glides (`iceDecel` 4) and a hand push on ice keeps 60% (`slipperyFactor` 0.6, was 0.35).
- New: **wall jump** (Kai: "jump off of walls … just like Gilla"). Jump in the air within 0.4 studs of a wall
  kicks you up and away (`wallJumpSpeed` 30, cooldown 0.25 s); no free air jump without a wall.
- Tests added: `hovering_just_above_floor_still_has_friction`, `ice_floor_glides`, `wall_jump_kicks_off_wall`,
  `no_air_jump_without_wall`, `wall_jump_cooldown`. `tools/check.sh` → 67 passed. Not yet re-tested in Studio.

## 2026-12-09: Kai's third Studio test: no ice glide, no sprint jump, wall jump only from standing
- Sprint jump was impossible: running always has a hand planted and jump was ignored while planted. Now jump
  (with coyote time) lets go of everything and keeps your speed; hands can't re-grab for `jumpNoGrab` 0.15 s.
  This also enables run → jump into a wall → wall jump.
- Ice: hand pushes on ice now only nudge momentum (`iceGrip` 0.04 per step), so you build speed and slide.
- Tests: `sprint_jump`, `ice_run_glides`, `run_jump_into_wall_then_wall_jump`, `slippery_hand_builds_momentum`.
  `tools/check.sh` → 70 passed. Not yet re-tested in Studio.

## 2026-12-09: Audrey review of the movement fixes: 5.4/10; fixes 1 and 2 applied
- Fix 1 (critical): jumping out of a swing/climb dropped the fling (the sprint-jump change applied there too).
  Now a jump while (or right after) holding with swing control releases with the full fling plus a half jump,
  never worse than just letting go; running jumps are unchanged. Test: `jump_while_swinging_keeps_fling`.
- Fix 2: the wall-jump cooldown test passed even with no cooldown. Rewritten to check both ways (blocked with
  the cooldown, fires without it). Test: `wall_jump_cooldown`.
- **Kai decided (2026-12-09): option (a).** Kai first answered "b" (no same wall twice), then changed it to "a": up to
  `maxWallJumps = 3` wall jumps per air time, refilled by landing or grabbing with a hand. Tests: `wall_jumps_run_out`,
  `landing_resets_wall`. `tools/check.sh` → 76 passed; builds. Unit-tested (Lune); not tested in Studio.
- `tools/check.sh` → 72 passed. Not yet re-tested in Studio.

### 2026-12-09: Phase 3a built (Salvage loop), branch `phase3a-salvage`
- Kai chose Native execution for the Phase 3a plan.
- Pure core, Unit-tested (Lune): MapConfigSchema + Depot/Loot/Mutators data, RoundSetup, MovementScale, ItemCore
  (with `MovementGuardCore.stepOk` shared), RecyclerCore, PlayerDataStub, RunState, TokenBucket.
- Roblox side, Implemented · Lint clean · Builds (not tested in Studio): DepotBuilder, ItemService, RecyclerService,
  SalvageService, CarryController, SalvageHud, remotes GrabItem/ReleaseItem/VoteExtract/RunState/Toast.
- `tools/check.sh` → 111 passed, 0 failed; StyLua and Selene clean. `tools/build.sh` builds.
- Loot values (Scrap 5, Gold 20, Gems 60, Artifact 200) are placeholders ⚑ Kai.
- Rulings made while building are listed in the commit history and Kai's summary.


### 2026-12-09: Kai's first Salvage test (Studio)
Kai reported (Tested in Studio, PC):
- "basically impossible to pick anything up";
- arms "can't reach very far";
- "sometimes it just spins the item around";
- being moved to "a different map with some shelves".

Causes and fixes:
- Pickup range was 3.2 studs from the shoulder, which is almost at your feet, and there was no target feedback.
  The new `Movement.grabRange` is 6 (the server allows 7). The item you'd grab is now outlined, with an "E: grab" hint.
  This replaces the plan's 3.2 constraint at Kai's request.
- Held items were welded to the hand ball, which rolls. They are now welded to the upright body, in front on the
  holding side, or centred when held with both hands.
- The other map is The Depot: the run starts 20 s after joining. A "Salvage run starting!" toast now shows first.
- Not yet re-tested in Studio. `tools/check.sh` → 114 passed.
- **Kai decided (2026-12-09):** climbing/swinging arm reach raised from 2.2 to 3 studs (`Movement.reach`).
  `plant_out_of_reach_is_noop` now places its wall relative to reach. `tools/check.sh` → 114 passed. Not tested in Studio.

### 2026-12-11: Wall run + wall jump (branch `wall-moves`, from `phase3a-salvage`)
- **Kai asked** for a wall run and a wall jump (no ceiling swinging), all numbers in `Config/Movement.luau` and the F2
  panel, anti-cheat that never flags them, a test-gym lane and chimney, and automated playtests.
- **Ruling (supersedes Kai's 2026-12-09 "3 wall jumps" choice):** `maxWallJumps` 3 → 6, still refilled by landing or
  grabbing. Kai's new spec needs a chimney climbable in 4-5 bounces; 6 leaves one spare. The limit plus the 0.25 s
  cooldown is what stops endless climbing. ⚑ Kai can change it in F2.
- Tuning picked from simulation: `wallJumpPush` 0.9 → 0.7 (more up, less across, so chimney bounces gain ~2 studs);
  `wallRunMinSpeed` 20 (a running jump is ~33 studs/s, a slow-jog jump ~18).
- Wall jumps now keep your speed along the wall (so you can chain runs wall to wall), and one Jump press is one jump
  (a ground jump next to a wall no longer also kicks off it in the same frame — found by the chimney playtest).
- Anti-cheat: new "flying" rule in `MovementGuardCore` — with nothing within hand reach, you can't rise higher than
  your launch speed allows (v²/2g + 3 studs). Wall runs, wall jumps and climbing all happen next to surfaces.
- Gym sections are data (`Config/GymLayout.luau`), so the Roblox gym and the Lune playtests use the same geometry.
- Tests: `tests/WallRun.spec.luau` (physics), `tests/Playtest.spec.luau` (simulated player in the lane and chimney,
  every run also checked by the guard), guard flying tests. `tools/check.sh` → 167 passed; lint clean; builds.
- Verification: Unit-tested (Lune). Not tested in Studio.
- Click-to-grab (Kai: "fix the arms being able to grab and pick stuff up"): a fresh click on outlined loot grabs it with
  that hand instead of planting; a hand holding loot doesn't plant; the hand is drawn on its item. Pure decision in
  `Core/HandAction` (tests `click_on_loot_grabs_it`, `click_on_nothing_plants`, `full_hand_is_busy`).
  `tools/check.sh` → 170 passed; builds. Not tested in Studio.
- **Kai decided (2026-12-11):** running "a little too fast to control" → `assistRunSpeed` 22 → 19. Knock-on changes:
  `wallRunDrop` 4 → 2.5 (at the slower speed runs reached the next deck too low), lane middle deck moved 2 studs
  closer, and two older tests re-based on the run speed. A 15° skim no longer has to clear the first pit (25°+ does).
- Bug found by the slower-speed tests: after a wall jump the auto-run hand re-grabbed the same wall and cancelled the
  kick. Wall jumps now let go and block grabbing for `jumpNoGrab` (0.15 s), like ground jumps.
  `tools/check.sh` → 170 passed; builds. Not tested in Studio.
- **Kai asked (2026-12-11):** "when I jump and am in the air it needs to change direction to where I'm looking but keep
  some momentum". Added air steering in `LocomotionCore`: in the air (no hand planted, not wall running, not in the
  0.25 s after a wall kick) your flat velocity turns toward the camera at `airTurnRate` 300°/s, keeping speed except
  a loss of up to 15% for a full U-turn (`airTurnKeep` 0.85). Never adds speed, so the guard is unaffected.
  Tests `tests/AirSteer.spec.luau`; all playtests still pass (chimney, lane, one-wall spam). `tools/check.sh` → 174
  passed; builds. Not tested in Studio.


### 2026-12-11: Longer reach, easier grabbing and swinging (branch `wall-moves`)
Kai: "make the reach a little longer and make the grabbing and swinging easier to control".
- Reach 3 → 3.5 studs (owner decision).
- Grab aim assist (`plantAssist = 12`°): if the crosshair just misses a surface, the hand checks two rings of
  directions around the aim and grabs the nearest reachable hit. Still limited by reach.
- Swing smoothing (`swingEase = 0.08` s): the stick eases in while a hand is planted, so taps and direction
  changes don't jerk the body. Keeps easing between grabs, so pole chains keep full speed.
- F2 panel: `plantAssist`, `swingEase`, `swingPullDot` added; reach slider max now 5.
- Test bot change: the pole-chain bot now grabs the next pole at ~3.2 studs. At 3.5 reach, grabbing at the very
  edge pulled the bot sideways off the line and it stalled. Worth watching in Studio (BUGS.md).
- Verification: Unit-tested (Lune), 177 passed; lint clean; builds. Not tested in Studio.

### 2026-12-11: Jumping no longer adds speed (branch `wall-moves`)
Kai: "jumping shouldn't make you travel faster" (owner decision).
- A running or standing jump now goes straight up and keeps your current speed. Before, it also pushed you
  along your view (+~11 studs/s, so a 19 run became a ~31 jump). Air steering still turns you mid-air.
  The swing-release jump (letting go of a pole with Jump) keeps its fling, since that's the swing mechanic.
- Knock-on changes: `wallRunMinSpeed` 20 → 14 (the 20 was set while jumps added speed; a full run is 19);
  gym wall-run lane's first pit 22 → 14 studs (a plain jump covers ~8, so it still needs a wall run).
- Bug found by the playtest trace and fixed: a wall run into a ledge or block pinned you against it for up to
  half a second. Now the run ends ("blocked") as soon as something stops you.
- Test changes: playtest bot angles toward the wall 5 studs before the edge (was 3); a 15° skim may end
  "blocked" or not start at all. New tests: `jump_adds_no_speed`, `standing_jump_goes_straight_up`, `wall_run_blocked_ends`.
- Verification: Unit-tested (Lune), 183 passed; lint clean; builds. Not tested in Studio.

### 2026-12-11: A little faster, smoother climbing (branch `wall-moves`)
Kai: "make movement a little faster and make climbing less choppy and more smooth" (owner decision).
- Assist run 19 → 21 studs/s (22 was too fast, 19 a bit slow).
- Climbing cause found by simulating a hand-over-hand climb: with a hand planted above you on a wall, W only
  pulled toward it when its *flat* direction lined up with the camera (`swingPullDot` 0.9). On a wall that
  flat direction is tiny and noisy, so W often pushed you into the wall instead: the climber stalled until the
  next grab. Now a hand above you (`climbPullY` 0.3) that you look up at (`climbLookY` 0.2), or one nearly
  overhead, always pulls. The simulated climb went from stuck at 3 studs to a steady ~23 studs/s to the top.
- Removed the unused `climbSpeed` setting. F2: `climbPullY`, `climbLookY` added.
- New tests: `climb_wall_is_smooth_look0.6/0.3` (fail on the old code). Unit-tested (Lune), 185 passed; lint
  clean; builds. Not tested in Studio.

### 2026-12-11: Automatic climb-over and spam-click fixes (branch `wall-moves`)
Kai: "add an automatic climb over the top of walls and also make it when they spam click it's not so buggy".
- **Climb-over (mantle):** in the air or holding on, press toward a wall whose top is up to `mantleHeight` 3.2
  studs above you, with room to stand on top, and you climb onto it in `mantleTime` 0.3 s (up, then over).
  Hands let go and don't re-grab until the click is released. Works from the top of a climb and for jumping
  at a crate. Not for tiny lips (`mantleMinRise` 0.6) or with a ceiling in the way. Guard checked in tests.
- **Spam-click cause** (simulated rapid clicking on a wall): every grab stopped you dead in one frame, and
  every release gave the ×1.3–1.6 fling, so your speed jumped around several times a second.
  Fixes: a release after holding less than `flingMinHold` 0.08 s gets no fling; a fresh grab fades your old
  momentum over `grabEase` 0.1 s instead of stopping dead (the speed you ask for still applies at once).
- New tests: Mantle.spec (6 × 2 modes), `quick_tap_gives_no_fling`, `grab_mid_air_eases_momentum` (both fail
  on the old code). F2: mantleHeight, mantleTime, flingMinHold, grabEase.
- Verification: Unit-tested (Lune), 199 passed; lint clean; builds. Not tested in Studio.

### 2026-12-11: Hand look fixes (branch `wall-moves`)
Kai: "the hand looks a little weird when walking, also the hand glitches when grabbing the ground".
- Walking: drawn arms were 2 × 0.62 = 1.24 studs, but walking hands sit ~2.1 studs from the shoulder, so arms were
  always stretched straight; and at each stride the back hand jumped to the front in one frame. Now arm segments
  grow with the distance (always a slight elbow bend) and free hands glide to their target (~0.1 s); planted
  hands are still drawn exactly where they hold. New pure module `Core/HandVisual` (4 tests).
- Ground grab jitter: the hand balls were solid parts driven onto the ground by a rigid AlignPosition, so Roblox
  physics fought them. Hands are now non-colliding (visual only; grabbing uses casts, unchanged).
- Verification: Unit-tested (Lune) for the visual maths, 203 passed; lint clean; builds. Not tested in Studio:
  the look itself can only be judged in Studio.

### 2026-12-11: Walk and sprint (branch `wall-moves`)
Kai: "make it so there's a sprint and a walk; the sprint is the current speed and the walk is slower" (owner decision).
- Walk 13 studs/s by default (`walkSpeed`); sprint 21 (`assistRunSpeed`, unchanged).
- PC: hold Shift. Gamepad: click the left stick, sprint lasts until you let go of the stick. Phone/tablet: new
  72 px **Sprint** toggle button left of Hand (highlighted while on).
- Roblox's Shift-lock option turned off (`EnableMouseLockOption = false`) so Shift doesn't fight the camera.
- Side effect, intended: a wall run needs 14 studs/s, so walking jumps don't wall run; sprint jumps do.
- Turbo mutator scales walk speed too. New test `walk_is_slower_than_sprint`. Unit-tested (Lune), 204 passed;
  lint clean; builds. Input wiring not tested in Studio.

### 2026-12-11: Phase 3b built: the Listener and the noise system (branch `phase3b-listener`)
Kai: "go for it" on the plan `docs/superpowers/plans/2026-12-11-phase3b-listener-noise.md`, with the defaults:
- **Owner decision:** caught = drop your loot, 2 s freeze, back to the hub. This stands in for dismemberment until Phase 4.
- **Owner decision:** Listener patrol 8 / chase 16 (walk 13, sprint 21).
- **Owner decision:** walking is almost silent; sprinting and hard landings are loud.

Pure core (Lune-tested):
- `NoiseModel` (movement and event loudness).
- `Hearing` (interest = loudness × range − distance).
- `MonsterBrain` (Patrol/Investigate/Search/Chase/Recover, hub safe zone, gives up on unreachable targets).
- Stealth playtest sims (walker sneaks past, sprinter chased but outruns, walker caught, climber escapes).

Roblox side:
- `NoiseService` samples players at 10 Hz from server positions, so a client can't fake quiet.
- `MonsterService` runs PathfindingService paths, cached and recomputed ≤ 2/s per goal, ≤ 3 per think.
  The model is anchored and its step is clamped on lag.
- `ListenerModel` is the part-built slug with swivelling brass horns.
- Loot landing and recycler noise.
- HUD noise meter and purple screen-edge warning.
- F2 Listener tuning (Studio only, server-checked).
- Depot config gains `monsterSpawn` and a 6-point `patrol`, validated.

Rulings during the build (also in the SDD ledger):
- Drop noise uses the numeric loot weight.
- The chase threshold is relative to how far the noise carries; a sprinter 8 studs away is chased.
- Hand-running counts as touching the floor for noise.
- Contact captures in any state except Recover.

Verification: Unit-tested (Lune), 230 passed; lint clean; builds. **Not tested in Studio** (pathfinding, model
look, HUD and captures need Studio).

## 2026-12-12: No more flying up walls; scarier Listener
- **Bug (Kai):** "I can fly when I double jump". Holding into a wall and mashing Jump climbed it forever (55 studs in
  a test). The auto-run hands touched the wall in mid-air, and each touch refilled your jump and wall jumps.
  Fix: auto-run hand touches only refill jumps when there's floor under you. Swing-mode grabs still refill.
  New `tests/NoFly.spec.luau` (20 cases, failed before the fix).
- **Listener look (Kai):** "the monster isn't scary", "make it a scary looking monkey". It's now a tall,
  gaunt, hairless, knuckle-walking monkey with arms too long for it. It has no face: brass horns with toothed,
  glowing throats grow where the face should be. It freezes and twitches its horns when listening. It rears up and
  claws forward when chasing, with the throats glowing red. Visual only: speeds and rules are unchanged. The
  screen warning is unchanged (Kai: "don't change the screen").

Verification: Unit-tested (Lune), 253 passed; lint clean; builds. **Model and animation not tested in Studio.**
- Later the same day (Kai: "make the monster a monkey", "the face should be a monkey"): added round ears, a long tail and a monkey face (muzzle, black eye sockets with glowing pupils, a mouth of teeth whose jaw drops when chasing). The horns moved to the top of its head.

## 2026-12-12: Design research (5 agents) and Hunt-round plan
Summary in docs/research/DESIGN_RESEARCH_2026-12-12.md. Plan: docs/superpowers/plans/2026-12-12-phase3c-hunt-round.md.

## 2026-12-12: Phase 3c Hunt round built (branch `phase3c-hunt`)
- The game now runs Hunt rounds instead of Salvage (Salvage code kept for later).
- Pure `HuntRound` (phases, fair monster rotation, catches, leaving players) and `Sonar` (only movers/noisy
  monkeys show, jittered), with 17 new Lune tests.
- `HuntService` builds The Depot each round. The monster is caged during the head start and plays with the normal
  monkey physics under monster tuning, wearing the scary-monkey model. Catches happen on contact (4.5 studs) and
  leave a short stuffing puff. Sonar pings go to the monster only, and the lunge is server-confirmed.
- Client: `HuntHud` (banner, timer, role, lunge button, in-world sonar columns, spectating). The camera follows a
  survivor when you're caught. Lunge is F / gamepad Y (Q and X were already taken).
- Not done yet: Audrey review (Kai said pause after the build).

Verification: Unit-tested (Lune), 270 passed; lint clean; builds. **Not tested in Studio** (all of the Roblox side).

## 2026-12-14: v1 complete (code side): progress, shop, menus
- **Saving** (`PlayerDataService`): DataStore with retries, autosave every 2 min, save on leave and on shutdown.
  If loading fails, the visit isn't saved, so an outage can't wipe a real save. `PlayerDataCore` cleans every
  loaded record (tested against garbage and tampered saves).
- **Rewards** (`Rewards`): 5 bananas for playing. Survivors get +1 per 10 s lasted and +30 for surviving. The monster
  gets +10 per catch and +40 for catching everyone. Capped at 150 a round. Wins show on the Roblox leaderboard.
- **Shop** (`Config/Cosmetics`, `Shop`, `ShopService`): 8 furs and 6 hats built from parts, bought with bananas only
  (no Robux, no random boxes). A new look shows straight away in the lobby, or next round if you're mid-round.
- **Menus** (`MenuHud`): Shop, How to play (opens by itself the first time), Settings (camera behind you or first
  person, look speed). Hidden while you're playing a round. Mouse freed while a menu is open.
- `PUBLISHING_GUIDE.md` for Kai: publish steps, API Services for saving, maturity questionnaire.

Verification: Unit-tested (Lune), 279 passed; lint clean; builds. **Not tested in Studio** (saving, menus, shop,
hats, rewards: all Roblox side).

## 2026-12-14: Audrey 6/10 on Hunt v1; all 4 Important and 5 Minor findings fixed
See AUDREY_REPORTS. Unit-tested (Lune), 283 passed; lint clean; builds. Not tested in Studio.

## 2026-12-14: Arenas, monster opt-out, decoy noise
- Two new Hunt arenas built from blocks (`Config/Arenas`, `ArenaBuilder`): **Greenhouse Labs** (giant plant stalks
  with leaf platforms, hedges, planter beds, glass walls) and **Rooftops** (sunset roofs with gaps, chimneys, water
  towers, ramps up from the street). They rotate with The Depot and never repeat twice in a row. Layouts are
  checked by `ArenaSchema` (enough spawns, cage far from spawns, nothing inside blocks).
- **Can be the monster: YES/NO** in Settings (saved). Opted-out players are skipped unless everyone opted out.
- **Decoy:** monkeys press G (d-pad up, or the Decoy button on a phone) to throw a fake noise 14 studs ahead that
  shows on the monster's next sonar. 25 s cooldown, server-checked.
- No Audrey review this batch (Kai: skip testing).

Verification: Unit-tested (Lune), 288 passed; lint clean; builds. Not tested in Studio.

## 2026-12-14: Client crash fixed; title screen, mode vote, High Water, 4 more maps
- **Crash fix:** Kai's Studio log showed the player script failing to load (`ArmVisuals:45` ambiguous syntax), so
  nothing on the player's side ran. Fixed it and 8 similar lines. `tools/check.sh` now compiles every script with
  the real Luau compiler (`tools/parse_all.luau`). After the fix, Kai's next play session logged no game errors.
- **Title screen** (`TitleScreen`): game name (working title PROJECT SIMIAN), tagline, the three mode cards, PLAY,
  Shop, How to play, Settings, over a slow camera circle of the lobby. Only players who pressed PLAY ("Ready")
  vote and play; the others wait in the lobby.
- **Mode vote** (`ModeDirector`, `Core/ModeVote`, `LobbyHud`): 20 s lobby vote (30 s the first time) with keys 1/2/3,
  d-pad left/right or a tap. Most votes wins; ties random; no votes picks a mode other than the last one. Hunt
  needs 2 players. Hunt and Salvage now run one game when asked (`playOnce`); Salvage pays your Recycler share
  in bananas.
- **High Water** (`HighWaterService`, `Core/HighWaterRound`, `HighWaterHud`): 7 rounds, the tide rises each round,
  stay in the water too long (1.5 s, down to 0.9 s) and the Drowner (an original lure-eel) takes you; a lure light
  and bubbles warn first. Floating crates ride the tide and sink while you stand on them, pallets and logs drift
  (round 3+), crane hooks swing (round 4+), sluice gates rise and fall. Rewards: 5 + 3 per dry round + 30 for
  lasting all 7.
- **Maps:** Cold Storage (ice patches, frosted freezer you can't grip, racks, pipes) and The Foundry (catwalk
  ring, high bridges, furnace) join the Hunt rotation; Storm Dock and Spillway are the High Water maps. With
  The Depot, Greenhouse Labs, Rooftops and the lobby (Training Yard) that's all 8 GDD maps.
- No Audrey review (Kai: skip testing).

Verification: Unit-tested (Lune), 301 passed; lint clean; every script compiles; builds. Not tested in Studio.

## 2026-12-14: Pick your mode on the title screen; Monkey Grove lobby
- The vote is gone (`ModeDirector`, `ModeVote`, `LobbyHud` removed). Each title-screen card has its own PLAY
  (keys 1/2/3). `ModeSelect` stores your pick (player attribute `Mode`); Hunt, Salvage and High Water each loop
  on their own for the players who picked them, in their own area (Hunt x=300 z=0, Salvage z=-350, High Water
  z=+350). Salvage lets you join a run in progress. "Change mode" in the lobby menu brings the title back (not
  during a game).
- Shared pieces made per-mode: spawn rules (`CharacterService.modes[mode]`), noise queues (`NoiseService.drain(who)`),
  the Turbo speed (player attribute `MoveScale`), HUDs follow your own `Mode`.
- **Monkey Grove** (`LobbyBuilder`) replaces the grey test gym as the place you spawn: six giant trees with
  spiralling branch platforms, rope bridges between them, a treehouse, a pond with stepping stones and a log,
  monkey bars, mushrooms, banana crates, a rocky rim. The test gym code is kept but no longer built.

Verification: Unit-tested (Lune), 297 passed; lint clean; every script compiles; builds. Not tested in Studio.

## 2026-12-14: Leave after you're out; scarier monster
- Kai: "I can't select change game mode or new game once I die." Being caught (Hunt) or taken by the Drowner
  (High Water) now ends your part in the game (`InGame` cleared), and an **Out** panel shows with the mouse
  freed: **Next game** (back to the Grove, in your mode's next game; Enter) or **Change mode** (title screen; M).
  The lobby menu buttons come back too.
- Kai: "make the monster more scary." The monkey monster (`ListenerModel`, used by the Hunt monster and the
  Salvage Listener) is 35% bigger, with big glowing red eyes that light its face red, a wider maw with long
  fangs and ichor drool that hangs slack and gapes open in a chase, long hooked black claws, mangy fur clumps,
  scars, stuffing poking from a torn shoulder (gore option A), jerky head twitches and a heaving chest.

Verification: Unit-tested (Lune), 297 passed; lint clean; builds. Not tested in Studio.

## 2026-12-14: Gold made you fly; The Depot gets a roof and more structure
- Kai: "picking up gold makes me fly" (Studio log: MovementGuard "reset (flying)"). The carried item (welded next
  to you, non-solid) was still hit by the movement sphere casts, so you could stand on and climb your own loot.
  `RobloxWorld` now sets `RespectCanCollide`: movement only touches solid parts (carried loot, ropes, water,
  lamp glass are ignored).
- Kai: "the warehouse should have a roof and more walls and structures." `DepotBuilder` adds the building
  around every layout: 30-stud walls with a high window strip, a roof with beams, skylights and hanging lamps
  (PointLights, so it stays bright), inner walls with a 24-wide doorway on the hub side and a wall by the office
  wing, a mezzanine walkway along the north wall with stairs, support pillars, two forklifts, and pallet/crate
  stacks. Checked against every loot spawn, the hub, the hopper, the player spawns and the Listener's patrol
  points: no overlaps. Used by Salvage and the Hunt Depot arena.

Verification: Unit-tested (Lune), 297 passed; lint clean; builds. Not tested in Studio.


### 2026-12-14: monster matches Kai's reference picture
Kai sent a picture ("monster like this"): a charcoal-black rocky ape crawling on huge long arms, long-fingered hands, small head, pale bone face, glowing white eyes, huge flat-toothed grin. `ListenerModel` was rebuilt in code to match (horns removed; grin gapes when chasing). Used by the Hunt monster and the Salvage Listener. Verification: Unit-tested (Lune) 297 passed, lint clean, builds. Not tested — blocked: needs Studio on Kai's machine.

### 2026-12-14: monster attacks, monster shop, more monkey skins, XP and ranks
Kai: "if you're the monster you can select attacks and add a shop with skins and weapons for the monster that do different things. Also create a ranking system and experience", then "all skins for players".
- **Monster attack bar** (MonsterAttackHud): 1 Lunge, 2 Roar (monkeys nearby slowed 3 s), 3 Echo (sonar now), 4 Snare (sticky trap). Echo needs level 3, Snare level 5. Server-checked (MonsterAttack remote, Core/MonsterAttacks).
- **Monster shop** (Config/MonsterGear): 6 skins (colour sets) and 5 weapons, each a trade-off: Long Hooks (reach + / lunge slower), Knuckle Spikes (faster lunges / less reach), Echo Bell (sonar every 14 s / weaker roar), Drag Chains (big roar, longer snares / slower lunges). Weapons show on the monster.
- **12 new monkey skins**, later ones rank-locked.
- **XP and ranks** (Core/Progression): 20 XP per game + 2 per banana. Ranks Sprout, Climber, Swinger, Canopy, Treetop, Jungle Legend. Lobby XP bar, Level and Rank on the leaderboard, level-up message.
Verification: Unit-tested (Lune) 304 passed, lint clean, builds. Not tested — blocked: needs Studio on Kai's machine.

### 2026-12-14: party, friends and invites
Kai: "Add party friends and invite system". Party button (top right, whenever you're not in a game, title screen included): invite anyone in your server (Roblox friends listed first with a star), Join/No pop-up, up to 4 per party, leave party. The leader's mode pick takes the whole party. "Invite friends to the game" opens Roblox's own invite window (SocialService). Core/Party (pure), PartyService, PartyHud. Verification: Unit-tested (Lune) 308 passed, lint clean, builds. Not tested — blocked: needs Studio on Kai's machine (Roblox's invite window only works in a published game, not in Studio).

### 2026-12-14: shop tabs with previews, weapons with their own catches
Kai: two shop tabs (monkey / monster) with a sample image above each item, and more monster weapons with "different styles of dismemberment or attacking", e.g. a hammer that smashes, scissors that cut in half.
- Shop: Monkey and Monster tabs; every card has a live 3D preview (ViewportFrame) of the monkey or monster wearing it. ListenerModel moved to `ReplicatedStorage/Shared/Rig` so the client can draw previews.
- New weapons: Smash Hammer (squashes flat), Giant Scissors (snips in half), Meat Cleaver (head and hands pop off), Big Gulp (swallowed whole). Long Hooks now reel monkeys in. All cartoon: stuffing and black goo, gone in ~2 s (gore option A). `CatchEffects` on the server.
Verification: Unit-tested (Lune) 309 passed, lint clean, builds. Not tested — blocked: needs Studio on Kai's machine.

### 2026-12-14: better monkey skins, crazy tier, Robux banana packs
Kai: "make better monkey skins", "different colors and combos and some crazy ones for a lot of money, not these boring ones for a lot of money", "make it so you can buy coins with Robux".
- **Owner decision:** bananas can now be bought with Robux (this replaces the earlier "no Robux" note). Still no random boxes.
- Skins are built by `Rig/SkinBuilder`: patterns (stripes, spots, patches), materials (neon, glass, foil, snow, basalt, force field...), glowing eyes, effects (sparkles, fire, glow, smoke). 23 everyday skins (50–600 bananas: Panda, Bumble Bee, Watermelon, Candy Cane, Tiger, Zebra, Leopard...) and 10 CRAZY skins (3,000–25,000: Toxic Waste, Ghost, Electric, Disco (rainbow-cycling), Prism, Inferno, Cosmic, Glitch (flickering), Diamond, Golden God). Animated colours run on each client (`Controllers/SkinFx`).
- Shop tab "Get Bananas": 4 Robux packs (1,000 / 3,000 / 7,500 / 20,000 bananas for 99 / 249 / 499 / 999 R$). `StoreService` pays each purchase once and saves before confirming. **Needs Kai:** publish the game, create 4 Developer Products on the Creator Hub, and put their IDs in `Config/Store.luau` (buttons say "Coming soon" until then).
Verification: Unit-tested (Lune) 313 passed, lint clean, builds. Not tested — blocked: needs Studio on Kai's machine.

### 2026-12-14: monkey abilities, bots, 2 real players to start
Kai: "let the monkeys buy abilities that aren't super overpowered... expensive", "if the lobby isn't full, bots fill the empty spaces. Don't start the game until there's at least 2 real players", "I shouldn't be able to tell who's a bot".
- **Abilities** (Config/MonkeyAbilities, shop tab "Abilities", equip one, R / d-pad left in Hunt): Monkey Dash 2,500 (30% faster 3 s, cd 35), Banana Peel 3,000 (monster slips 1.5 s, cd 30), Smoke Bomb 4,000 (off sonar 6 s, cd 40), Camouflage 5,000 (nearly see-through 5 s, cd 45), Lucky Banana 8,000 (passive: wriggle free once per round). Level locks 2–8.
- **All modes need 2 real players** to start (Modes.minPlayers 2; Salvage and High Water show "Waiting for players").
- **Hunt bots** (HuntBots): fill the round up to 8 monkeys + the monster. Random skins/hats and player-style names, pathfinding, hide, freeze before sonar, flee the monster; catchable, slowed by roar/snare, show on sonar, spectatable. Never the monster, never paid. Limit: Roblox's own player list only shows real accounts. Salvage and High Water have no bots yet.
- Fix: very strong slow-downs (snare, peel) were ignored by the client (it only accepted 0.5–2); now 0.05–2. Speed boosts (Turbo, Dash) no longer raise the fling cap, so they can't trip the movement guard.
Verification: Unit-tested (Lune) 316 passed, lint clean, builds. Not tested — blocked: needs Studio on Kai's machine.

### 2026-12-20: Studio 2-player "crash" fixed
- Kai: "it just crashes my game". Logs: one crash was Studio auto-updating mid-test; no script errors otherwise.
- Cause found by review: bots used ids -1, -2..., the same as Studio's test players. The monster "caught itself",
  lost its body, and the round hung for 2 minutes. Bots now use ids -100001 and up.
- Also: bots no longer re-plan a path every frame when there's no way through (wait 1 s; the closed cage is no
  longer a bot target); camouflage no longer gets stuck see-through after a slow; duplicate line removed.
- Kai asked again to rename the game "Grilla". Claude again declined (one letter from the existing game GILLA);
  working title stays. Title still open.
- Verification: Lint/typecheck clean · Unit-tested (Lune) 316 passed. Not tested in Studio.

### 2026-12-20: Owner decision: game title "Graba"
- Kai: "do just graba". "grilla.io" was declined first (still one letter from GILLA). The title screen now says GRABA.
- The save store name (SimianPlayers_v1) and the code name stay, so nobody's progress is lost.
- Set the place name to "Graba" in Roblox when publishing (Game Settings / Creator Hub).

### 2026-12-20: Owner decision: cheaper banana packs
- Kai: "make bannas cost less robucks". Prices about halved: 1000 for 49 R$, 3000 for 129, 7500 for 249, 20000 for 499.

### 2026-12-20: Owner decision: "sort of pay to win"
- Kai: "the game should be sortof pay to win". Monkey abilities and monster weapons no longer need a rank level:
  bananas (earned, or bought with Robux packs) buy them straight away. Their strength is unchanged and capped
  (MonkeyAbilities tuning, MonsterGear limits), so skill still wins most rounds. Monster skins, crazy furs and the
  Echo/Snare attacks still unlock by rank. No random paid boxes (Roblox rules).

### 2026-12-20: Maps, lighting, arms, jump, monster grab + pull-apart (Kai's list)
- Lighting: new LightingSetup (bright day, light ambient, thin haze, no fog). The Depot (roofed) gets 48 hanging
  light panels plus 3 under the mezzanine; lobby lantern.
- Maps: new Decor kit (trims, pipes, vents, posters, crates, barrels, plants, bunting, billboards, buoys...) on every
  map, seeded so layouts repeat; decor is non-solid and non-queryable, kept clear of spawns, cage, recycler, loot
  spots and High Water moving parts.
- Arms stuck to things: a click grabs only within 0.3 s of the press (holding no longer grabs whatever you brush);
  hands ignore every player, bot monkey and monster body (refreshed each second) and invisible parts; a planted hand
  stretched past 2x reach lets go.
- Jump: a press up to 0.15 s before landing still jumps; Space / gamepad A is no longer swallowed by a menu button.
  Sprint: no clear bug found in code; waiting on Kai's description if it still feels wrong.
- Owner decision (Kai): the monster kills only by grabbing. Each click / trigger press sends MonsterGrab; for 0.35 s
  the server allows one catch of a monkey within catch reach and in front of the monster. Bumping no longer catches.
- Owner decision (Kai): catches pull the monkey apart: lifted in front of the monster, halves stretched apart with
  stuffing strands, then a rip and stuffing burst (bare hands and the burst-style weapons; hammer/scissors/cleaver/
  gulp/hooks keep their own finishers). Gore option A kept (stuffing and black goo, no blood).
- Pending: "make the monster look like the cover image": no cover image found; asked Kai to send it.
- Verification: Lint/typecheck clean · Unit-tested (Lune) 316 passed · builds. Not tested in Studio.
- Monster matched closer to Kai's cover image (same grinning charcoal ape): head sunk lower between bigger
  shoulders, thicker forearms, much bigger hands with four long fanned fingers and a thumb, wider grin (11 teeth a row),
  pale cheeks and a bigger jaw, arms splayed wider. Lint clean, 316 tests pass; not seen in Studio.
