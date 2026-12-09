# Audrey Reports

Audrey is an independent reviewer run as a fresh subagent with Kai's rules (`grodt9866/audrey`).
She sees the finished work only, never the developer's reasoning or self-assessment.
Status per item: Passed · Failed · N/A · Not tested · Blocked (unavailable tools).

(Reports are appended below, newest last.)

---

## Phase 1 — review 1 (2026-12-09, commit ee21534)


**Score: 6.3 / 10** (writing rubric: purpose 7, clarity 7, accuracy 5, persuasion 6, polish 7; no caps). Confidence: medium.
**Decision: Approved with conditions.** Phase 2 must not start until the critical fix and the high-priority fixes below are done and Kai has accepted them or waived them in writing.

## What was reviewed
Commit `ee21534` of `/home/user/simian`: CLAUDE.md, GAME_DESIGN_DOCUMENT.md, SYSTEM_ARCHITECTURE.md, ART_DIRECTION.md, DEVELOPMENT_ROADMAP.md, DEVELOPMENT_LOG.md, BUGS.md, TESTING_GUIDE.md, AUDREY_REPORTS.md, docs/research/GILLA_VR_REFERENCE.md and docs/research/ROBLOX_TECH_RESEARCH.md. I read every file in full.

Method: I wrote a simulated 100-perspective panel (74 had a view, median 6, spread 1.1) and then ran 8 web searches to spot-check claims.

What I could not inspect:
- There is no code, so nothing has been run. This review covers the plan only.
- I could not watch GILLA VR footage.
- My searches did not turn up GILLA's own store page by name. One Meta listing snippet with "BE THE MONSTER" and "DON'T SPLASH" sections matches the plan's "2 min" and "45 s sonar" claims, so the core mode descriptions are partly corroborated. The developer name, the 17+ rating and the release date are unconfirmed.

## Phase 1 deliverables checklist
| Deliverable (from Kai's brief) | Status | Reason |
|---|---|---|
| Research findings, with observed facts separated from assumptions | **Failed** (fixable) | The GILLA doc splits observed from inferred well. The Roblox doc marks only one item `[unverified]`, and several of the facts it states plainly are stale or wrong (see P2). |
| Proposed architecture | Passed | SYSTEM_ARCHITECTURE covers the toolchain, layout, character, locomotion, networking, items, monsters, rounds, persistence and budgets. It has the exploit gap described in P4. |
| Recommended tools | Passed | Rojo, Lune, StyLua, Selene and Rokit, with a fair note on the Luau Execution API. That the tools can be built from crates.io is asserted, not shown. |
| Roadmap (ten phases, each gated) | Passed | Ten phases with an Audrey and Kai gate. Phases 3–10 are thin. Persistence is ordered after the economy (P7). There are no effort estimates. |
| Technical limitations, stated honestly | Passed with issues | BUGS.md "Platform limitations" and research rows are candid about voice, testing and assets. Some limitation analysis is wrong (P1, P2). |
| Biggest risks | Passed with issues | Seven technical risks are ranked, with mitigations. Product, audience, child-safety, VR-share and schedule risks are missing. |
| First-prototype plan | Passed | Phase 2 has concrete deliverables, a gym list, unit-test targets, spikes and exit criteria. "In VR if possible" undercuts "VR first" (P5). |
| Arm-driven physics locomotion as top priority | Passed | Movement is pillar 1, gets a shared LocomotionCore, and comes first in the roadmap. |
| VR first, adapted for PC, mobile, tablet and controller | **Failed** (fixable) | Non-VR camera control is undefined, the mobile touch scheme needs three simultaneous touches (P3), there is no tablet-specific layout, and VR comfort and safety are missing (P5). |
| Three modes as briefed | Passed | Salvage, Hunt (about 120 s, sonar) and High Water (7 rounds, aquatic monster) are all present. Their originality needs work (P6). |
| Proximity voice where Roblox allows | Passed | Age-check-for-chat claim verified (global since January 2026). Voice is optional. |
| Server-authoritative economy and anti-exploit | **Failed** (fixable) | The voice-bonus exploit (P1) and the loot-teleport deposit gap (P4) both need fixing. |
| Persistence | Passed (plan only) | DataStore with session locking, versioning and BindToClose. Scheduled too late (P7). |
| Nothing claimed as working unless verified | Passed with issues | There is a clear verification-level vocabulary and the docs say "Nothing below is implemented". Some wording still overclaims ("hands never pass through walls", "buildable from crates.io"). |
| Original work, no GILLA names or assets | Passed with issues | No GILLA names or assets are used, but the structural and design drift is notable (P6). |
| Built and run in Studio, VR or on devices | N/A | Phase 1 is a planning phase. |
| Engine-level verification of any claim | Blocked | No Studio or headset in the container, and the research could only use search snippets. |

## What works
- The movement-first plan: a pure, Lune-testable `LocomotionCore` with an injected world. The Phase 2 gym and unit-test targets are well chosen.
- Server-owned item identity and value, `World | Held | Deposited` state transitions, intent-only remotes with per-argument validators and token-bucket rate limits.
- Clear verification levels and the "Not tested — blocked" rule in CLAUDE.md. Decisions are flagged for Kai (⚑).
- Honest voice handling: loudness only, never content, client-only reading, optional, full play without voice. These facts were confirmed against the AudioAnalyzer docs and DevForum.
- GILLA research names what must not be reused, and turns GILLA's player complaints into design fixes (a fair monster queue, anti-cheat, reconnects).
- A distinctive art mood ("cozy creature, hostile place") and the rule that every monster is recognisable by shape alone and by sound alone.

## Problems found
| # | Priority | Where | Problem | Required fix |
|---|---|---|---|---|
| P1 | Critical | GDD §5; ROBLOX_TECH_RESEARCH row 7; BUGS.md | The opt-in "monsters can hear my voice" setting gives a **reward multiplier**, but loudness is client-reported. A cheater opts in, reports 0 and earns the bonus at no risk. This contradicts the research claim that spoofing has "the same effect as muting". | Remove the multiplier, or make it cosmetic and independent of reported loudness. Correct the exploit analysis so all three docs agree. |
| P2 | High | ROBLOX_TECH_RESEARCH rows 9–10 and tooling; ART_DIRECTION UI; GDD §7; SYSTEM_ARCHITECTURE §3, §10 | Stale or wrong platform facts: (a) Server Authority is called "unclear beta vs GA", but the DevForum has a "[Full Release]" post. It also requires StreamingEnabled, UseFixedSimulation, the Input Action System and NextGenerationReplication, so adopting it is an architecture fork, not a small spike. (b) Gotham has been removed from Roblox and now maps to Montserrat. (c) Parties "following friends into reserved servers" doesn't work that way; it needs `TeleportAsync` with reserved-server access codes. (d) A budget of "under 1.5k on-screen dynamic lights" is unrealistic, especially on mobile. (e) "Hands never pass through walls" overclaims what AlignPosition can do. (f) Luau Execution API "beta" status may be out of date. | Re-verify each claim and give it a source, date and verified/unverified tag. Update the Server Authority entry with its prerequisites and how it affects the client-owned Root design. Use Builder Sans or Montserrat. Fix the party flow. Set per-zone light budgets with a mobile tier. Soften "never" and add a tunnelling test. |
| P3 | High | GDD §3 platform table; ROADMAP Phase 2 item 4 | Non-VR camera control is never specified. Mouse movement drags the hands, but normally also turns the camera. The gamepad right stick does both. Mobile needs a thumb pad, a hand button and a drag at the same time. | Define hands, movement and camera inputs for each platform with no binding used twice. Add a workable two-thumb mobile layout and a tablet note. Add both to Phase 2 deliverables and the test checklist. |
| P4 | High | SYSTEM_ARCHITECTURE §4 MovementGuard, §6 Recycler | Held items are client-owned physics and the hopper credits any item touching it, so an exploiter can teleport loot straight into the recycler. MovementGuard checks only Root. | Credit a deposit only when the holder is within range of the hopper and the item's server-sampled path is plausible. Extend the guard to held items. List the disconnect-mid-carry and ownership hand-off cases. |
| P5 | High | GDD (new sections); ART_DIRECTION; ROADMAP Phase 2 exit | Missing or soft brief and platform items: VR comfort (vignette, snap/smooth turn, seated mode) and play-area safety; players per mode and server size (only Hunt has 6–10); target age band, content-maturity label and chat/report safety; colour-blind-safe keycards (red/green); a music plan; effort estimates. Phase 2 exit says VR "if possible" although the game is VR first. | Add a brief-traceability table (each brief item → section → covered/deferred/dropped) and fill the gaps. Make a VR run a hard Phase 2 exit criterion, or record Kai's waiver in BUGS.md. |
| P6 | High | GDD §4.2–4.3, §6; ART_DIRECTION Monsters | Drift toward GILLA. High Water reproduces "Don't Splash" almost beat for beat: a flooded hall, touching water summons an aquatic monster, 7 rounds, scaling speed. The sonar interval is 40 s against GILLA's 45 s. The Listener (long-armed, knuckle-crawling, hunts by sound) reads close to Grinner. There is also a walk-in shop and gold/gem loot. Kai asked for these mechanics, but there is little original twist on top of them. | Add an originality table per mode and monster: what is shared genre convention, plus at least one signature mechanic GILLA lacks. Redesign the Listener's silhouette away from an ape-like sound hunter. Vary High Water's setting and round structure. |
| P7 | Polish | ROADMAP Phases 3, 4 and 9 | Currency and XP arrive in Phases 3–4, but persistence only in Phase 9, so the economy gets tested without the save layer that the anti-dupe design relies on. | Move a minimal `PlayerData` with session locking into Phase 3, using the Studio-only store name. |
| P8 | Polish | GDD §3 tuning; CLAUDE.md "What this is"; research sources | "1.6 studs-scaled" has no defined unit. CLAUDE.md introduces the game as GILLA's genre rather than leading with its own hook. GILLA facts lean on unvetted fan sites (gillavr.co, .org, .com, .dev and several .wiki domains). | Define units, lead with an original one-line promise, and rank sources by reliability. |

## Remaining limitations (not failures of the plan)
- No Roblox Studio, headset or second device in the container. All feel, VR, multiplayer and device claims stay **Blocked** until Kai tests them.
- Research came from search snippets. Status words like beta, GA and deprecated change fast, and only a check in live Studio will settle them.
- GILLA VR's details are only partly corroborated. Kai should check them against gameplay footage.
- Voice-loudness reading has known stuck-at-0 reports, and in solo playtests `AudioDeviceInput.Active` may need to be set manually. Add this to TESTING_GUIDE.
- The 100-voice panel is simulated, not real players.

## Approval decision
**Approved with conditions.**
- Before Phase 2 starts: fix P1 (critical) and P2–P6 (high), then Kai accepts them or records waivers in BUGS.md.
- P7–P8 can be fixed during Phase 2.
- Copy this report into AUDREY_REPORTS.md when the fixes are reviewed. I did not edit the project.
