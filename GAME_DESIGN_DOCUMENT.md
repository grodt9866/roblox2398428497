# Game Design Document — Project Simian

Status: **v0.2. Phase 1 approved by Kai 2026-12-09**, with these changes: Roblox-first (no VR in v1), fast-paced movement, map roster with variables. Items marked ⚑ are open decisions.

## 1. Pillars
1. **Your arms are your legs, and they're fast.** (Kai: fast-paced movement and gameplay.) Movement is
   physical, skill-based, quick, and fun on its own. Good swingers fly through maps.
2. **Noise is danger.** Every loud action (running, landing hard, dropping loot, doors, and voice where
   allowed) can draw monsters. Quiet play is slower but safer.
3. **Greed vs. survival.** The best loot is deepest and heaviest. Carrying it back is the drama.
4. **Together is better.** Co-op carrying, callouts and rescues. Fully playable solo and without voice.
5. **Friendly place, gross monsters.** (Kai, 2026-12-09.) The map is bright and welcoming, not scary.
   The scares come only from monsters and captures, which use **cartoon dismemberment**: stuffed monkeys
   lose limbs in bursts of stuffing and black ichor. No realistic blood or gore (see §6b).

## 2. Player character: the monkey
- Compact legless-looking torso (legs tucked and short), **oversized head (~40% of height)**, long
  arms (~1.3× body height span), big readable hands. Total height ~3 studs, about 60% of a default avatar.
- Expressive face: large eyes with pupils that track the nearest point of interest, and a few mouth shapes.
- Built from our own MeshParts (Blender → Roblox). See ART_DIRECTION.md.
- Customisation: fur colour, face, hat slot, back slot, hand slot. Cosmetic only.

## 3. Movement (top priority)
Re-implementation of the arm-locomotion algorithm described in `docs/research/GILLA_VR_REFERENCE.md`.
One shared **LocomotionCore** module does the physics for every platform. Platforms differ only in how they
produce the two **hand targets**.

Rule: **one job per input per context**, and the camera is never shared with hand control. The
contextual **Use** input picks the single most relevant target in this priority order: interact
(door, card reader, breaker under the crosshair or in reach) → pick up (item in reach) → nothing.
Dropping always has its own input, so Use never drops.

| Platform | Camera | Body / hands | Actions |
|---|---|---|---|
| PC | Mouse (first person, or a close third person in settings). | Hold **LMB/RMB** to plant the left/right hand on the surface under the crosshair (within reach). While planted, **W** pulls toward the hand, **S** pushes away, **A/D** swing sideways around it. Nothing planted: **WASD** = assisted knuckle-walk; hold **Shift** to sprint (gamepad: click the left stick). | **Space** = jump (planted: fling along camera direction). **E** = Use: picks up an item, or interacts with a door, card reader or breaker under the crosshair. **Q** = drop (hold to throw). |
| Gamepad | Right stick. | **LT/RT** plant hands at the aim point, then the left stick pulls/pushes/swings as above. Nothing planted: left stick = assisted run. | **A** jump/fling, **X** Use (pick up/interact, same as PC E), **B** drop (hold to throw). |
| Phone | Right thumb drags on empty screen (always, even while a hand is planted). | Left thumb joystick = assisted walk (**Sprint** toggle button = run), or pull/push/swing while a hand is planted. **Hand** button is a **toggle**: tap to plant the hand nearer to what you're looking at, tap again to let go. Because it's a toggle, the right thumb is free for the camera and the other buttons while planted. Running into a climbable ledge auto-climbs. | Right-side cluster: **Jump** (planted: fling), **Hand** (toggle), **Use** (contextual, shows its icon: door, card, breaker or pick up). **Drop** button appears while carrying; tap to drop, hold and release to throw along the camera direction. Two thumbs, never three touches. |
| Tablet | Same as phone. | Same, plus an option for separate L/R Hand toggles, because tablets have room for them. | Buttons 20% larger and spaced for bigger thumbs. |

**VR is out of scope for v1** (Kai, 2026-12-09: "made for Roblox, not VR"). Targets are PC, phone, tablet
and console/gamepad. LocomotionCore still takes abstract hand targets, so VR could be added later.

Assisted knuckle-run uses the same hand-plant physics (the code plants the hands for you), so all
platforms share one simulation. It is deliberately slower than good manual swinging, so skill pays.
Kai's call: arm swinging is **fast**. Manual swing-chaining is the fastest way to move.

Tuning targets (initial, fast-paced; 1 stud ≈ 0.28 m, monkey ≈ 3 studs tall): max arm reach 3.5 studs (Kai raised it from 2.2 to 3 on 2026-12-09 and to 3.5 on 2026-12-11; 12° grab aim assist; loot grab range 6)
from shoulder, fling multiplier 1.3–1.6, **max fling 45 studs/s**, chained swings sustain ~32 studs/s,
assisted run ≈ 21 studs/s (Roblox default walk is 16), quick wall-climb ≈ 14 studs/s, a short "coyote time"
(0.12 s) so jumps off edges feel forgiving, climb on any wall with a "grippable" surface, slippery tag on ice/metal.

## 4. Modes
Names below are working names, ours not GILLA's. ⚑ Kai may rename.
Pacing (Kai: fast-paced like GILLA): short rounds, quick restarts, and no long walks. Every map has fast routes for skilled swingers.

### 4.1 Salvage (co-op exploration) — primary mode
- Abandoned research/industrial facility: lobby → main hall → storage → labs → maintenance →
  security → underground → vault. Each zone has its own palette, sound bed and landmark.
- Loot tiers: Scrap (common, light), Gold (uncommon), Gems (rare), Artifacts (very rare, heavy, need
  two hands or two players). Values are set and checked on the server.
- Co-carry: an Artifact has two handles. The first grabber becomes its physics owner. A second player
  grabbing the other handle shares the load (both move at normal speed instead of slowed). The server
  checks each handle is within reach of that player's shoulder (same rule as ARCH §6). A deposit credits both carriers equally.
- Carry: grab with a hand. Heavy items need both hands, which slows you and makes your landings loud.
- **Recycler** at the hub: drop items into the hopper → server validates (exists, unclaimed, not yet
  deposited) → crusher animation and sound → team pool and per-player share → toast with a breakdown.
- Keycards: L1, L2, Security, Vault. Each has a **colour plus a shape plus a number** (green ● 1,
  yellow ▲ 2, blue ■ S, red ◆ V) so they stay readable for colour-blind players. Placement is randomised among
  authored spawn points each run. Doors are server-validated, with light, sound and animation feedback.
- **Dismemberment (Kai, 2026-12-09):** a monster capture tears off a limb instead of killing outright.
  - **Lose an arm:** you play one-handed (the missing hand can't plant or push), which really hurts with
    arm-driven movement. The torn arm drops where it happened and can be carried like loot.
  - **Stitch Station** at the hub: bring yourself, plus your arm if you have it, and it gets sewn back on.
    Without the arm it costs bananas. ⚑ Exact cost TBD.
  - **Lose both arms**, or get caught a second time while one-armed: head pops off, and you're out for the
    run (spectate). Teammates can carry your head to the Stitch Station to bring you back. ⚑ Kai to confirm.
- Run ends on extraction (team agrees at the hub) or a full team wipe.
- The old Power Grid idea became the **Blackout** mutator (§4.6), because the map is bright by default.
- Monsters (original designs, ART_DIRECTION.md):
  - **The Listener**: blind and noise-driven. A slug-like body carrying a cluster of old brass
    listening horns that swivel toward sounds (not an ape, and no grin). Slow but relentless.
    Investigates noise events and searches the area.
  - **The Warden**: patrols set routes and has a vision cone. Loses interest in darkness.
  - **The Ceiling Thing**: ambush monster. Waits in vents and drops when a player passes under quietly.
    It telegraphs with dripping and creaking first.

### 4.2 Hunt (one player is the monster) — **the main game** (Kai, 2026-12-12)
- Built in Phase 3c: 2+ players, 10 s intermission → 15 s head start (monster caged, everyone knows who it is) →
  120 s hunt → results. Monster: faster on the ground (23), 1 wall jump, sonar every 20 s, lunge (F) with a 0.5 s
  wind-up and 6 s cooldown. Survivors: decoy noise (G, 25 s cooldown). Players can opt out of being the monster.
  Arenas rotate: The Depot, Greenhouse Labs, Rooftops. Tuning in `Config/Hunt.luau`. Bullets below are the original design.
- 4–10 players (see §4.4). Monster chosen by a **fair rotation queue** (whoever waited longest; opt-out allowed).
- Round: 10 s map vote → 15 s survivor head start (monster blinded) → 120 s hunt (configurable).
- Monster: larger, faster on the ground, weaker climber, heavy footsteps survivors can hear.
  Abilities: ⚑ **Echo Sonar (proposal, our twist)**: every 30 s a pulse reveals the approximate
  position (±6 studs jitter, 2.5 s fade) of survivors who **moved or made noise in the last
  3 seconds**. Players who freeze in time stay hidden, so survivors hear a rising "charge" sound
  before each pulse and must decide whether to freeze or run. Plus one short lunge with a cooldown.
- Survivor twist: survivors can bang pipes or throw junk to create **decoy noise**, which shows up
  on the monster's sonar as a false ping.
- Capture = touch-grab plus a short non-graphic grab animation, then the player becomes a spectator
  (cycle between survivors or follow the monster camera).
- Win: monster wins if all are caught, survivors win if anyone is alive at 0:00. Server logs telemetry
  (win rates, time to first catch) for balance.

### 4.3 High Water (platform survival)
- ⚑ **Setting (proposal):** an outdoor **cargo dock in a storm**. Floating shipping crates, pallets
  and swinging crane hooks over black sea water, lit by lightning and a lighthouse beam. It is
  deliberately not an indoor flooded hall.
- Platforms: crates that sink under weight, pallets that drift, crane hooks you must swing from
  (uses the arm locomotion), cargo that tips if too many monkeys stand on one side.
- **Rising tide (our twist):** instead of only speeding up the monster, the **water level rises each
  round**, so low platforms vanish and the routes move upward onto cranes and stacks.
- **Hand-catch rescue (our twist):** a monkey that falls in can be **grabbed by a teammate's hand
  within 1 s** and pulled out before the monster arrives. Saving someone earns rescue points.
- The water hides **the Drowner**, an eel-like monster (pale lure light, rising bubbles as the
  warning). After a splash it takes 1.5 s to arrive. Caught = eliminated (pulled under, splash and
  fade, non-graphic), then spectate.
- **7 rounds** (as briefed): tide +1 level per round, fewer safe crates, moving pallets from
  round 3, swinging hooks from round 4, Drowner arrival 1.5 s → 0.9 s, storm gusts from round 5.
- End: survivors of round 7 win, with standings and rewards.

### 4.4 Players and servers
| Mode | Players | Notes |
|---|---|---|
| Salvage | 1–6 | Solo-playable. Loot values scale gently with team size. |
| Hunt | 4–10 | Needs at least 4 to start. Bots are not planned. |
| High Water | 2–12 | Solo practice is allowed but earns no rewards. |
Server size: 12. Matches run in reserved servers from Phase 7.

### 4.6 Maps and variables (Kai: "a bunch of maps with lots of variables that apply to different game modes")
Every map is a **MapConfig** data file: shared variables, plus a block per mode it supports. Each map is
built from modular room kits, so it has **2–3 layout variants**. Each round picks a variant and can add
**mutators**, so no two rounds play the same.

| Map | Look and feel | Modes | Signature variables |
|---|---|---|---|
| **Training Yard** | Sunny outdoor gym, the lobby | Tutorial, free play | Movement challenges, time-trial ghosts |
| **The Depot** | Bright warehouse with high shelving and forklifts | Salvage, Hunt | Shelf layouts shuffle; forklift lanes move |
| **Cold Storage** | Clean blue-white freezer plant | Salvage, Hunt | Ice floors are slippery; frosted walls are poor grip; freezer doors on timers |
| **The Foundry** | Tall orange factory with catwalks and conveyors | Salvage, Hunt | Very vertical; conveyors carry you and loot; hot pipes make you let go |
| **Greenhouse Labs** | Glass domes full of giant plants | Salvage, Hunt | Vines are climbable; tall plants hide you; sprinklers make surfaces slick |
| **Rooftops** | City rooftops at sunset | Hunt | Wide open gaps for big flings; wind gusts; ziplines |
| **Storm Dock** | Cargo dock in a storm | High Water | Rising tide, drifting crates, swinging crane hooks |
| **Spillway** | Dam with sluice gates | High Water | Gates open in patterns; currents push floating platforms |

**Shared variables (every map):** size, verticality, grip-surface mix (normal, slippery, poor grip, bouncy),
light preset, ambient sound, spawn sets, hiding-spot density, monster roster and patrol routes, hazard list.

**Per-mode variables:**
- **Salvage:** loot table and density, keycard spawn sets, vault location variant, monster count,
  extraction timer, Stitch Station location.
- **Hunt:** survivor and monster spawn sets, head-start length, round length, sonar interval, monster
  speed and lunge cooldown, decoy-object count.
- **High Water:** platform mix (sinking, drifting, rotating, hooks), tide rate per round, Drowner speed
  per round, gust frequency, rounds (7).

**Mutators** (0–2 per round, from a vote or random; each lists the modes it suits):
- **Blackout** (Salvage, Hunt): the monster cuts the power and zones go dark until players flip
  breakers back on. This replaces the old Power Grid idea and keeps the map friendly by default.
- **Turbo** (all): +25% movement speed for everyone.
- **Slip 'n' Slide** (all): most floors are slippery.
- **Low Gravity** (all): higher, longer flings.
- **Double Loot** (Salvage).
- **Frenzy** (Salvage, Hunt): one extra monster.
- **Glass Monkey** (all): the first capture takes your head, not an arm.
- **Fog Rolls In** (Salvage, Hunt): short sight range, so sonar and noise matter more.
- **Storm Surge** (High Water): double tide rate.

All values live in data, not code, so balance changes don't need code changes. Maps are ours: no GILLA
layouts or map names.

### 4.5 Originality table
| Element | Shared genre convention (OK) | Our signature (not in GILLA, as far as researched) |
|---|---|---|
| Movement | Arm locomotion | Fast non-VR control schemes for PC, phone and gamepad; crane-hook swinging; ziplines |
| Salvage | Loot → deposit machine, keycards, noise monsters | Cartoon dismemberment with the Stitch Station; co-carried artifacts; Blackout mutator |
| Hunt | One player is the monster, timer, sonar | Echo Sonar (only movers are revealed); decoy noise |
| High Water | Sinking platforms, water monster, 7 rounds | Storm dock setting, rising tide, hand-catch rescue |
| Monsters | Sound hunter, patroller, water monster | Horn-slug Listener, stilt-robot Warden, Ceiling Thing, lure-eel Drowner |

## 5. Noise system (shared)
Every noisy action raises a **NoiseEvent {position, loudness 0–1, source}** on the server:
running, hard landings (scaled by impact speed), dropped loot (by weight), doors, machinery, glass.
Monsters' hearing turns loudness and distance into an "interest" score.
⚑ **Voice as noise:** Roblox lets a client read its *own* mic loudness (AudioAnalyzer.RmsLevel on
AudioDeviceInput), never content. Proposal: an opt-in "Monsters can hear my voice" setting with
**no reward attached** (a client can always report silence, so any reward would be free to
farm). It's purely for atmosphere. The client reports loudness ≤4×/s, and the server clamps,
rate-limits and turns it into NoiseEvents. Fully playable with it off. See
docs/research/ROBLOX_TECH_RESEARCH.md #7.

## 6. Economy & progression
- Currency: **Bananas** (⚑ name). Earned from deposits, mode wins, daily and weekly challenges.
- Level from XP. Cosmetic unlocks by level and in a walk-in shop. **No pay-to-win**: monetisation, if
  ever, is cosmetic-only (⚑ for later).
- Persistence: DataStore with session locking, versioned schema, retries, autosave every 60 s plus on
  leave and on BindToClose.

## 6b. Audience and safety
- Target audience: **ages 13+**, played and enjoyed by younger players too.
- **Gore level (Kai chose option A, 2026-12-09): cartoon dismemberment.** Limbs and heads pop off stuffed toy
  monkeys with stuffing and black ichor. Monsters drip ichor, and lairs show torn-off stuffed limbs. Never realistic
  blood, flesh, organs or bone. Target label **Mild or Moderate**, decided by Roblox's Maturity & Compliance
  questionnaire at publish. Realistic dismemberment would force the **Restricted** label (ID-verified adults
  only), and was rejected for audience reasons. If the questionnaire returns a higher label than Moderate, tone
  down before publishing.
- Chat: only Roblox TextChatService (filtered) and Roblox voice (eligibility enforced by Roblox).
  No custom free-text input anywhere (pet names etc. use presets). Reporting goes through
  Roblox's standard report menu. Quick-chat pings cover players without chat.

## 6c. Music
Mostly silence and ambience, because the tension needs quiet. Music cues: lobby theme (warm, playful),
per-mode intro sting, low dynamic "danger" layer that fades in when a monster is in Investigate,
chase layer in Chase, round-result stings. Separate Music volume setting.

## 7. Social
Lobby hub (a playable space where you can practise movement). Mode portals with ready pads. Parties:
a party leader's group is teleported together with `TeleportService:TeleportAsync` using a
reserved-server access code. Friends can't "follow" into a reserved server on their own, so a
late friend joins through the lobby's "Join party" invite. Roblox proximity voice where eligible.
Text chat fallback with quick-chat pings ("Here!", "Monster!", "Help carry").

## 8. Onboarding
A short skippable playable tutorial in the lobby: wake up in a crate → push out → climb a ledge →
fling across a gap → grab a banana crate → drop it in a training recycler → swipe a keycard → a
harmless cardboard "monster" shows how noise attracts it → portals. Replayable from the menu.
Contextual hints if the player is stuck for more than 20 s.

## 9. Out of scope for v1 (proposed)
Trading, user-generated maps, ranked play, paid currency.
