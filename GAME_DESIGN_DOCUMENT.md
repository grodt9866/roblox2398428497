# Game Design Document — Project Simian

Status: **DRAFT v0.1 (Phase 1). Awaiting Kai's approval.** Items marked ⚑ are open decisions.

## 1. Pillars
1. **Your arms are your legs.** Movement is physical, skill-based and fun on its own.
2. **Noise is danger.** Every loud action (running, landing hard, dropping loot, doors, and voice where
   allowed) can draw monsters. Quiet play is slower but safer.
3. **Greed vs. survival.** The best loot is deepest and heaviest. Carrying it back is the drama.
4. **Together is better.** Co-op carrying, callouts and rescues. Fully playable solo and without voice.
5. **Scary, not gory.** Tension from sound, light and anticipation. No blood or gore.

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

| Platform | How the hands are driven |
|---|---|
| VR | Real tracked hands (VRService LeftHand/RightHand) relative to the head. Grip = grab. |
| PC | **Swing mode:** hold LMB/RMB to "plant" the left/right hand where the cursor ray hits within reach, then move the mouse to drag yourself (pull and push). WASD gives an assisted knuckle-run (auto alternating hand plants), quieter and slower than skilled swinging. Space = two-hand push jump. E = grab or carry. |
| Gamepad | Triggers plant the hands, right stick drags. Left stick = assisted knuckle-run. A = push jump. |
| Mobile / tablet | Left thumb pad = assisted knuckle-run. Two large hand buttons (L/R) plant at screen-centre reach, then drag on screen to pull. Big jump button. Auto-climb when running into climbable ledges. |

Assisted knuckle-run uses the same hand-plant physics (the code plants the hands for you), so all
platforms share one simulation. It is deliberately ~25% slower than good manual swinging, so skill
still pays. ⚑ **Decision for Kai: keep this skill gap, or make all platforms equal speed?**

Tuning targets (initial): max arm reach 1.6 studs-scaled, fling multiplier 1.1–1.4, max fling 30
studs/s, run ≈ 14 studs/s, climb on any wall with a "grippable" surface, slippery tag on ice/metal.

## 4. Modes
Names below are working names, ours not GILLA's. ⚑ Kai may rename.

### 4.1 Salvage (co-op exploration) — primary mode
- Abandoned research/industrial facility: lobby → main hall → storage → labs → maintenance →
  security → underground → vault. Each zone has its own palette, sound bed and landmark.
- Loot tiers: Scrap (common, light), Gold (uncommon), Gems (rare), Artifacts (very rare, heavy, need
  two hands or two players). Values are set and checked on the server.
- Carry: grab with a hand. Heavy items need both hands, which slows you and makes your landings loud.
- **Recycler** at the hub: drop items into the hopper → server validates (exists, unclaimed, not yet
  deposited) → crusher animation and sound → team pool and per-player share → toast with a breakdown.
- Keycards: L1 (green), L2 (yellow), Security (blue), Vault (red). Placement is randomised among
  authored spawn points each run. Doors are server-validated, with light, sound and animation feedback.
- Run ends on extraction (team agrees at the hub) or a full team wipe. Captured players can be
  revived at the hub terminal for a cost. ⚑ Revive or no revive.
- Monsters (original designs, ART_DIRECTION.md):
  - **The Listener**: blind and noise-driven. Investigates noise events and searches the area.
  - **The Warden**: patrols set routes and has a vision cone. Loses interest in darkness.
  - **The Ceiling Thing**: ambush monster. Waits in vents and drops when a player passes under quietly.
    It telegraphs with dripping and creaking first.

### 4.2 Hunt (one player is the monster)
- 6–10 players. Monster chosen by a **fair rotation queue** (whoever waited longest; opt-out allowed).
- Round: 10 s map vote → 15 s survivor head start (monster blinded) → 120 s hunt (configurable).
- Monster: larger, faster on the ground, weaker climber, heavy footsteps survivors can hear.
  Abilities: **Sonar** every 40 s shows a fading pulse at each survivor's approximate position
  (±6 studs jitter, 2.5 s fade). Plus one short lunge with a cooldown.
- Capture = touch-grab plus a short non-graphic grab animation, then the player becomes a spectator
  (cycle between survivors or follow the monster camera).
- Win: monster wins if all are caught, survivors win if anyone is alive at 0:00. Server logs telemetry
  (win rates, time to first catch) for balance.

### 4.3 High Water (platform survival)
- Flooded turbine hall. Platforms sink, vanish, drift or rotate. The water hides **the Drowner**,
  an original eel-like monster (pale lure light, rising bubbles as the warning).
- Touch the water and the Drowner homes in. It takes 1.5 s to arrive (telegraphed, so a fast climb can
  escape it). Caught = eliminated (pulled under: splash plus fade, non-graphic).
- **7 rounds** with rising difficulty: sink speed ×1.15 per round, fewer safe platforms, moving
  platforms from round 3, Drowner arrival 1.5 s → 0.9 s, "surge" waves from round 5.
- End: survivors of round 7 win, with standings and rewards.

## 5. Noise system (shared)
Every noisy action raises a **NoiseEvent {position, loudness 0–1, source}** on the server:
running, hard landings (scaled by impact speed), dropped loot (by weight), doors, machinery, glass.
Monsters' hearing turns loudness and distance into an "interest" score.
⚑ **Voice as noise:** Roblox lets a client read its *own* mic loudness (AudioAnalyzer.RmsLevel on
AudioDeviceInput), never content. Proposal: an opt-in "Monsters can hear my voice" setting (bonus
reward multiplier for brave players). The client reports loudness ≤4×/s, and the server clamps,
rate-limits and turns it into NoiseEvents. Fully playable with it off. See
docs/research/ROBLOX_TECH_RESEARCH.md #7.

## 6. Economy & progression
- Currency: **Bananas** (⚑ name). Earned from deposits, mode wins, daily and weekly challenges.
- Level from XP. Cosmetic unlocks by level and in a walk-in shop. **No pay-to-win**: monetisation, if
  ever, is cosmetic-only (⚑ for later).
- Persistence: DataStore with session locking, versioned schema, retries, autosave every 60 s plus on
  leave and on BindToClose.

## 7. Social
Lobby hub (a playable space where you can practise movement). Mode portals with ready pads. Parties
via following friends into reserved servers (TeleportService). Roblox proximity voice where eligible.
Text chat fallback with quick-chat pings ("Here!", "Monster!", "Help carry").

## 8. Onboarding
A short skippable playable tutorial in the lobby: wake up in a crate → push out → climb a ledge →
fling across a gap → grab a banana crate → drop it in a training recycler → swipe a keycard → a
harmless cardboard "monster" shows how noise attracts it → portals. Replayable from the menu.
Contextual hints if the player is stuck for more than 20 s.

## 9. Out of scope for v1 (proposed)
Trading, user-generated maps, ranked play, paid currency.
