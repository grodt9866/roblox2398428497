# Audrey Reports

Audrey is an independent reviewer run as a fresh subagent with Kai's rules (`grodt9866/audrey`).
She sees the finished work only, never the developer's reasoning or self-assessment.
Status per item: Passed · Failed · N/A · Not tested · Blocked (unavailable tools).

(Reports are appended below, newest last. Phase 1 reports are recorded **pending Kai's acceptance** of the gate.)

---

## Phase 1 — review 1 (2026-12-09, commit ee21534)


**Score: 6.3 / 10** (writing rubric: purpose 7, clarity 7, accuracy 5, persuasion 6, polish 7; no caps). Confidence: medium.
**Decision: Approved with conditions.** Phase 2 must not start until the critical fix and the high-priority fixes below are done and Kai has accepted them or waived them in writing.

### What was reviewed
Commit `ee21534` of `/home/user/simian`: CLAUDE.md, GAME_DESIGN_DOCUMENT.md, SYSTEM_ARCHITECTURE.md, ART_DIRECTION.md, DEVELOPMENT_ROADMAP.md, DEVELOPMENT_LOG.md, BUGS.md, TESTING_GUIDE.md, AUDREY_REPORTS.md, docs/research/GILLA_VR_REFERENCE.md and docs/research/ROBLOX_TECH_RESEARCH.md. I read every file in full.

Method: I wrote a simulated 100-perspective panel (74 had a view, median 6, spread 1.1) and then ran 8 web searches to spot-check claims.

What I could not inspect:
- There is no code, so nothing has been run. This review covers the plan only.
- I could not watch GILLA VR footage.
- My searches did not turn up GILLA's own store page by name. One Meta listing snippet with "BE THE MONSTER" and "DON'T SPLASH" sections matches the plan's "2 min" and "45 s sonar" claims, so the core mode descriptions are partly corroborated. The developer name, the 17+ rating and the release date are unconfirmed.

### Phase 1 deliverables checklist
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

### What works
- The movement-first plan: a pure, Lune-testable `LocomotionCore` with an injected world. The Phase 2 gym and unit-test targets are well chosen.
- Server-owned item identity and value, `World | Held | Deposited` state transitions, intent-only remotes with per-argument validators and token-bucket rate limits.
- Clear verification levels and the "Not tested — blocked" rule in CLAUDE.md. Decisions are flagged for Kai (⚑).
- Honest voice handling: loudness only, never content, client-only reading, optional, full play without voice. These facts were confirmed against the AudioAnalyzer docs and DevForum.
- GILLA research names what must not be reused, and turns GILLA's player complaints into design fixes (a fair monster queue, anti-cheat, reconnects).
- A distinctive art mood ("cozy creature, hostile place") and the rule that every monster is recognisable by shape alone and by sound alone.

### Problems found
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

### Remaining limitations (not failures of the plan)
- No Roblox Studio, headset or second device in the container. All feel, VR, multiplayer and device claims stay **Blocked** until Kai tests them.
- Research came from search snippets. Status words like beta, GA and deprecated change fast, and only a check in live Studio will settle them.
- GILLA VR's details are only partly corroborated. Kai should check them against gameplay footage.
- Voice-loudness reading has known stuck-at-0 reports, and in solo playtests `AudioDeviceInput.Active` may need to be set manually. Add this to TESTING_GUIDE.
- The 100-voice panel is simulated, not real players.

### Approval decision
**Approved with conditions.**
- Before Phase 2 starts: fix P1 (critical) and P2–P6 (high), then Kai accepts them or records waivers in BUGS.md.
- P7–P8 can be fixed during Phase 2.
- Copy this report into AUDREY_REPORTS.md when the fixes are reviewed. I did not edit the project.

## Phase 1 — re-check (Audrey, commit 601becc)

Compared against my gate report for `ee21534` (6.3, approved with conditions). I read `git diff ee21534 601becc` in full, then GAME_DESIGN_DOCUMENT.md, SYSTEM_ARCHITECTURE.md, TESTING_GUIDE.md and docs/BRIEF_TRACEABILITY.md in full at 601becc, and grepped all docs for leftover contradictions. I ran 3 web searches: TeleportAsync and reserved servers, Builder Sans/Gotham, and content maturity labels.
Not inspected: Kai's master brief, so I could not check the traceability table's § numbers against the brief itself. No Studio, headset or devices are available, so nothing here is engine-verified.

### Per-problem table
| # | Status | Evidence | New problem introduced / remaining |
|---|---|---|---|
| P1 Voice multiplier exploit (critical) | **Partially fixed** | GDD §5 now says "no reward attached" and explains why. BUGS.md "Platform limitations" row agrees. | ROBLOX_TECH_RESEARCH row 7 was **not changed**. It still says spoofing has the "same effect as muting". My P1 fix asked all three docs to agree, and they still don't. |
| P2 Stale platform facts | **Partially fixed** | (a) Server Authority is reframed as an architecture fork with its prerequisites (research row 9, ARCH §4, Roadmap item 7b). (b) Builder Sans: correct, since Gotham is removed and maps to Montserrat ([Font enum](https://create.roblox.com/docs/reference/engine/enums/Font.md), [DevForum](https://devforum.roblox.com/t/introducing-builder-font-deprecating-gotham-and-arial/2868222)). (c) The party flow now uses TeleportAsync with the group. (d) Lights are budgeted per zone with a mobile tier (ARCH §10). (e) "Never" is softened and a tunnelling test added (ARCH §3, Roadmap item 2). | The fix asked for "source, date and tag" for each claim. Research rows now have tags but no source links. The Server Authority entry cites "per Audrey's check", which makes the reviewer the source instead of the DevForum post. The tooling line says "still **beta**" and "current status [unverified]" in the same sentence, and TESTING_GUIDE still says "(beta)". Current docs steer toward `TeleportOptions.ReservedServerId` and present the access code as the legacy route ([private-server guide](https://create.roblox.com/docs/projects/teleport-private-servers)), so the plan should note this. ARCH §10 has a broken sentence: "…particles. at most 3 active monsters". |
| P3 Per-platform controls | **Partially fixed** | GDD §3 has a new table with Camera, Body/hands and Actions columns and the rule "camera is never shared with hand control". On PC, the mouse controls the camera, LMB/RMB plant, and WASD is modal. That works. Gamepad works too: right stick camera, LT/RT plant, left stick modal. Tablet notes are present, and Roadmap item 8 was added. | **Phone is underspecified.** (1) Is Grab held or toggled? If it is held, the right thumb can't drag the camera or press Jump while planted, so fling-while-planted is impossible, which breaks the "two thumbs" claim. (2) Grab both plants a hand and (implicitly) carries items, and the phone has no drop/throw or interact button. (3) PC and gamepad have no interact binding for doors and keycards, though VR does (Trigger). (4) The fix asked for a per-platform controls checklist in TESTING_GUIDE, and none was added. (5) Gamepad is missing from the Phase 2 exit devices. |
| P4 Deposit teleport exploit | **Partially fixed** | ARCH §6 now checks for Held(by P) or a release within 3 s, P's Root within 12 studs, and a plausible 2-second path. MovementGuard samples held items (ARCH §4). The edge cases are listed with tests. | **The path check is too loose.** It allows "no jump over 20 studs between samples" at 10 Hz, which is 200 studs/s, against a max fling of 30 studs/s. An exploiter can stand legally at the hopper and tween a client-owned held item from anywhere at about 190 studs/s, and every check passes. Missing pieces: (a) per-sample step tied to the movement caps (about 4–5 studs plus a gravity allowance for falls); (b) the held item must stay within carry reach of the holder's hand at every sample; (c) grab requests must be reach-checked on the server; (d) GDD §4.5 now lists "co-carried artifacts", but the state model is single-holder `Held(by)` with one network owner, so co-carry ownership and credit split are undefined. Also, a legitimate throw from more than 12 studs away is rejected and the item is put back. This can be a deliberate choice, but it should be stated. |
| P5 Missing brief items | **Fixed** | GDD §3 covers VR comfort and safety. GDD §4.4 covers players and server size. GDD §6b covers 13+, Mild, and chat/report. Keycards use colour + shape + number in GDD §4.1 and ART_DIRECTION. GDD §6c is the music plan. Roadmap has effort estimates and a VR-required exit or BUGS.md waiver. docs/BRIEF_TRACEABILITY.md is new and honest (3.2 and 14 are marked Partial). | GDD §4.2 still says Hunt is "6–10 players", but §4.4 says "4–10". "Mild" is a reasonable guess, since Roblox defines Mild as "repeated mild fear". But monster grab captures could push it to Moderate ("horrifying elements"), so keep the ⚑ ([Roblox content maturity](https://create.roblox.com/docs/production/promotion/content-maturity)). In §4.4, the line "Server size: 12." sits directly under the table and will render as a table row in GFM. |
| P6 Originality drift | **Resolved pending Kai's ⚑ decision** | The Listener is now a horn-slug (ART_DIRECTION, GDD §4.1), and that solves the Grinner resemblance. The Power Grid gives Salvage a real darkness-vs-noise choice. Echo Sonar (only players who moved or made noise are revealed, with a charge-up sound and a freeze decision) plus decoy noise is a genuine twist. High Water becomes a storm dock with rising tide, crane-hook swinging and hand-catch rescue, which differs structurally from "Don't Splash". The originality table is in GDD §4.5. If Kai accepts them, these proposals solve P6. | **Logic contradiction:** the Power Grid says lighting a zone makes it "safer from the Warden". But the Warden hunts by vision cone and "loses interest in darkness", so light should make it *more* dangerous. Rescue window (1 s) vs Drowner arrival shrinking to 0.9 s: the rescue becomes impossible in late rounds unless that is intended, so state it. The shop and gold/gem loot are unchanged. That is acceptable, because the brief asks for loot. If Kai rejects the proposals, P6 reopens. |
| P7 Persistence too late | **Fixed** | Roadmap Phase 3 adds a minimal PlayerData with session locking on the Studio store. Phase 9 becomes hardening. | None. |
| P8 Units, pitch, sources | **Fixed** | Units are defined in GDD §3 (1 stud ≈ 0.28 m, reach 2.2 studs). CLAUDE.md now leads with an original one-liner. GILLA_VR_REFERENCE ranks its sources by reliability. | Minor: the pitch says "big dark facility", but the proposed High Water is an outdoor dock. |

### New issues found (summary)
1. **High:** The deposit path threshold (20 studs per 0.1 s) is about 7× the movement cap, so the P4 teleport exploit survives as a "fast tween" exploit. Item-to-hand reach checks and server reach checks on grabs are missing, and co-carry is undefined.
2. **High:** The phone scheme is ambiguous on hold vs toggle, has no drop or interact button, and gives Grab two jobs. Interact is unbound on PC and gamepad. The TESTING_GUIDE controls checklist is missing.
3. **Medium:** Cross-doc contradictions remain: research row 7 vs GDD §5 on voice; Hunt 6–10 vs 4–10; Power Grid vs Warden's darkness behaviour; "still beta" vs "[unverified]".
4. **Polish:** There are no source URLs or dates on research rows, and "per Audrey's check" is used as a citation. ARCH §10 has a sentence fragment. GDD §4.4 has a table-rendering bug. The rescue window vs 0.9 s arrival needs stating. The legacy access code vs ReservedServerId should be noted.

### Updated score: **6.8 / 10** (up from 6.3; plain mean; no caps)
| Category | Score | Reason |
|---|---|---|
| Purpose | 8 | Every brief item is now mapped (BRIEF_TRACEABILITY) with honest Partial marks. VR-first is enforced at the Phase 2 exit, and audience and safety are covered. |
| Clarity | 7 | The control table and originality table are clear and well structured. The phone controls, the co-carry model and the Power Grid/Warden logic are unclear or contradictory. |
| Accuracy | 6 | Builder Sans, Server Authority prerequisites, the party teleport, light budgets and units are now right. Research row 7 is still wrong, the deposit threshold doesn't achieve its stated purpose, the Luau API line contradicts itself, and source citations are still missing. |
| Persuasion | 7 | The originality proposals (Echo Sonar, Power Grid, rising tide, hand-catch rescue) give the game its own identity and a strong pitch. They are still pending Kai's decision. |
| Polish | 6 | The changes were applied quickly and it shows: a sentence fragment in ARCH §10, a table row bug, a stale "6–10", "(beta)" left in TESTING_GUIDE, and very long unwrapped lines. |

### Updated decision: **Approved with conditions**
Before Phase 2 code starts, fix the following (small doc edits; no re-review needed beyond a quick diff check):
1. **P1 residual:** rewrite ROBLOX_TECH_RESEARCH row 7 to match GDD §5 and BUGS.md (spoofing = always silent; therefore no reward).
2. **P4:** tie the per-sample item step to the movement caps plus fall leeway; require held items to stay within carry reach of the holder's hand; reach-check grabs on the server; define co-carry ownership and credit, or drop "co-carried" from §4.5.
3. **P3:** specify phone Grab as hold or toggle, plus how fling-while-planted works; add carry/drop/interact on phone and interact on PC and gamepad, each with one job; add a per-platform controls checklist to TESTING_GUIDE; include gamepad in the Phase 2 exit or say why not.
4. **Consistency:** Hunt players 4–10 everywhere; correct the Power Grid/Warden logic; resolve the Luau Execution "beta" wording in both files.

**P6:** counts as resolved pending Kai's ⚑ decisions. If he rejects the proposals, P6 reopens as High.
**Polish (fix during Phase 2):** add source URLs and dates to research rows, replacing "per Audrey's check"; note ReservedServerId vs access code; fix the ARCH §10 fragment and the §4.4 table; state the rescue window vs the 0.9 s arrival.
Copy both reports into AUDREY_REPORTS.md once Kai accepts. I did not edit the project.

Sources: [Teleport private servers](https://create.roblox.com/docs/projects/teleport-private-servers) · [TeleportOptions](https://create.roblox.com/docs/reference/engine/classes/TeleportOptions.md) · [Font enum](https://create.roblox.com/docs/reference/engine/enums/Font.md) · [Builder font announcement](https://devforum.roblox.com/t/introducing-builder-font-deprecating-gotham-and-arial/2868222) · [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity) · [Maturity labels help](https://en.help.roblox.com/hc/articles/8862768451604)

## Phase 1 — final check (Audrey, commit 5823af9)

Quick look, no web searches. I read `git diff 601becc 5823af9` in full. I also read the surrounding sections at 5823af9: GDD §1, §3, §4.1, §4.2 and §4.5, ARCH §5–6, the Roadmap Phase 2 exit, and TESTING_GUIDE. I grepped all docs for leftover contradictions.
Not inspected: Kai's brief. There is no Studio or device, so nothing here is engine-verified. The fall-speed point relies on Roblox's default gravity (196.2 studs/s²), which I know but did not re-check this session.

### Per-condition verdicts
| # | Condition | Verdict | Evidence |
|---|---|---|---|
| 1 | P1: research row 7 | **Fixed** | Row 7 now says "a cheater can always report silence. That's why voice-as-noise carries **no reward** (GDD §5)." The research doc, GDD §5 and BUGS.md now agree. |
| 2 | P4: path step, reach, server grab reach, co-carry | **Partially fixed** | **Done:** the per-sample step is tied to the cap (30 + 5) × 0.1 = 3.5 studs, so the 190 studs/s tween is closed. Throws follow a ballistic arc. Held items must stay within reach + radius + 1 of the holder at every sample. Grabs are reach-checked on the server (ARCH §6). Co-carry is defined in GDD §4.1: two handles, first grabber owns the physics, equal credit. **Still open:** (a) there is no gravity/fall leeway, which I asked for. A player falling while carrying passes 35 studs/s after about 0.18 s, so a legitimate drop into the hub will be rejected and the item reset. (b) ARCH was not updated for co-carry. The state is still single `Held(by)`, the deposit still requires `Held(by P)`, and the edge case "two players grab the same item (the first server-accepted grab wins)" contradicts the GDD's second-handle grab. (c) The reference point differs between docs. ARCH measures reach from the **Root**, GDD §3 defines reach as 2.2 studs **from the shoulder**, and GDD co-carry checks against "that player's **hand**". The server grab reach also has no number. |
| 3 | P3: phone hold vs toggle, drop/interact everywhere, checklist | **Partially fixed (mostly)** | **Done:** the phone Hand button is a toggle, and the right thumb stays free for camera and Jump, so fling while planted works. Use and Drop exist on PC (E/Q), gamepad (X/B) and VR (Grip/Trigger). Phone has a contextual Use button. TESTING_GUIDE has a 9-item controls checklist covering all 5 platforms. **Still open:** (a) phone **throw** is undefined, yet the checklist requires "Drop, and throw (hold), work" on every platform. (b) Phone Use does pick up, drop and door/card/breaker, and PC E / gamepad X do pick up plus interact. That conflicts with the GDD's own rule "each input has one job" and with my "each with one job" condition. Either reword the rule to "one job per context" and state a priority (held item near a door: drop or open?), or split the jobs. (c) The gamepad is still missing from the Phase 2 exit, which lists "PC and one touch device", and there is no reason given. (d) The checklist has no row for interact (door, card, breaker). |
| 4 | Contradictions: Hunt count, Power Grid/Warden, Luau status | **Partially fixed (2 of 3)** | **Hunt:** fixed. GDD §4.2 now says "4–10 players (see §4.4)", and no "6–10" remains. **Power Grid:** fixed. Light now "lets the Warden's searchlight-eye see further", which matches "Loses interest in darkness" and the ART_DIRECTION searchlight. **Luau:** the research file is fixed, but **TESTING_GUIDE line 13 still says "Luau Execution API (beta)"**. I asked for both files. DEVELOPMENT_LOG claims "status line made consistent", which overstates the fix. |

### New problems introduced by this commit
1. **ARCH §6 sentence moved into the wrong bullet.** The deposit outcome ("If all pass, the item is marked Deposited, destroyed, credited once… goes back to its last valid position") now ends the *Grab* bullet. Read literally, a passed grab check destroys the item. Move it back to the end of the Recycler bullet.
2. **The GDD co-carry bullet absorbed a stray sentence.** "Values are set and checked on the server." was cut from the loot-tiers bullet and now ends the co-carry bullet.
3. **Co-carry and ARCH disagree** (see 2b): one owner and a first-grab-wins rule, against two handles and equal credit.
4. **The contextual Use button contradicts the one-job rule** (see 3b).
5. **AUDREY_REPORTS.md** now holds my re-check. I said to copy the reports "once Kai accepts", and nothing in the diff records his acceptance. The pasted "## Per-problem table" etc. headings are at H2 level, so they read as top-level sections of the file. Demote them under the report heading.

### Final Phase 1 gate: **Approved with conditions**
Phase 2 is movement only. The Roadmap says "Not in Phase 2: … loot economy", so the P4 leftovers don't block it. The remaining items are small doc edits.
- **Before Phase 2 item 8 (controls) is coded:** define phone throw. Resolve Use vs the one-job rule (reword it to "one job per context" with a stated priority). Put gamepad in the Phase 2 exit or say why not. Add an interact row to the checklist. Change "(beta)" in TESTING_GUIDE to match the research file.
- **Before any item/deposit code (Phase 3–4):** update the ARCH state model and edge cases for co-carry (two holders, per-handle ownership or server-driven second handle, credit to both). Add fall leeway to the per-sample step (gravity × dt plus a terminal-speed cap). Use one reach reference (shoulder or hand), and give the server grab reach a number. Put the misplaced "If all pass…" sentence back.
- **Now (30 seconds):** fix the two misplaced sentences. They are polish, but they change the meaning of the docs.
- **Still deferred polish:** research source URLs and dates (row 9 still says "per Audrey's search"), ReservedServerId vs access code (row 10 unchanged), the ARCH §10 fragment, the §4.4 table row, and rescue window vs 0.9 s.
- **P6** stays resolved only if Kai accepts the ⚑ proposals.
No further Audrey re-review is needed for these. A quick diff check at the start of Phase 3 is enough.

### Updated score: **7.0 / 10** (up from 6.8; plain mean; no caps)
| Category | Score | Reason |
|---|---|---|
| Purpose | 8 | Unchanged. Every brief item is mapped and VR-first is enforced at the exit. |
| Clarity | 7 | The phone toggle, the Use/Drop bindings and the Power Grid logic are now clear. Two misplaced sentences in the ARCH and GDD hurt the meaning, and contextual Use bends the stated one-job rule. |
| Accuracy | 7 | Row 7, the deposit tween hole, the Hunt count and the Warden logic are fixed. Open: no fall leeway (false rejections), co-carry vs the ARCH state model, Root vs shoulder vs hand reach, and "(beta)" left in TESTING_GUIDE. |
| Persuasion | 7 | Unchanged. The originality proposals are still strong and pending Kai. |
| Polish | 6 | Cut-and-paste errors, the log claims a consistency it doesn't have, the report headings are at the wrong level, and the lines are still very long. |

I did not edit the project.

## Phase 2 review (movement prototype, branch `phase2-movement`), 2026-12-09: 6.5/10, approved with conditions
| Gate item | Status |
|---|---|
| Unit tests pass here | Passed (31/31 at review; 52/52 after fixes) |
| Kai Studio solo test | Not tested (blocked: needs Studio) |
| 2-player local server (arms visible, no guard false positives) | Not tested (blocked) |
| PC / gamepad / touch controls | Not tested (blocked) |
| VR | N/A (dropped by Kai) |
| Kai approves movement direction | Not tested (blocked) |
| Spikes | Partial: (a) and (b) written up, (b) paper only; (c) deferred |

Summary: the pure Luau core is clean, well structured and honestly labelled. Four Important issues, all fixed
after the review: (1) aiming at an out-of-reach surface froze stick movement; (2) a coyote jump after a max-speed
release reached ~56 studs/s and would trip the server guard; (3) the test world didn't mimic Spherecast ignoring
parts it starts inside, and contacts had no gap (the whole core suite now also runs in a Roblox-like test world);
(4) Roblox's default touch controls weren't disabled. Minor, deferred: phone Hand-toggle side choice, planted
hands dragging the body after a snap-back, roadmap still listing deferred spike work. The gate stays open until
Kai's Studio, 2-player, gamepad and touch tests.

## Phase 3a: Salvage loop (2026-12-09), branch `phase3a-salvage`
**Score 6.0/10. Gate: pass with conditions once the 4 Important findings are fixed.** Software rubric, one pass,
no panel. Review Focus: same-handle grab, holder disconnect, double deposit and far throw passed. Fell-out failed (I2).
| # | Finding | Status |
|---|---|---|
| I1 | Running throws rejected by the path check | Fixed: `ItemCore.throwVelocity` caps the throw (`throw_while_running_credits`) |
| I2 | Item falling off the map respawned in the void forever | Fixed: only held/resting spots are remembered (`falling_item_keeps_last_resting_spot`) |
| I3 | Co-carry not physical; co-holder could walk off and still get paid | Fixed (leash): holders too far from the item are dropped at 10 Hz (`coholder_walks_away_dropped`). A physical second-hand constraint is deferred to Studio tuning. |
| I4 | Loot paid out during Intro and Results | Fixed: grabs only while Active; hopper off and loot cleared at Results |
Minor findings deferred (BUGS.md). Not tested: Studio, multiplayer, devices.

## Phase 3b: the Listener and noise (2026-12-11), branch `phase3b-listener`
**Score 6.5/10. Verdict: fix I1-I5 before Kai's Studio test.** Software rubric, one pass, no panel. The pure core
is clean and tested; the Roblox side has never run.
| # | Finding | Status |
|---|---|---|
| I1 | Escaping onto shelving froze the Listener (search points were up on the shelf, unreachable) | Fixed: searches and investigations happen at its own floor height (`brain_searches_at_floor_height_below_shelf`) |
| I2 | A chased player who respawned was tracked across the map | Fixed: a jump > 20 studs in one tick drops the target (`brain_respawned_target_not_tracked`) |
| I3 | Spawn pads were outside the hub safe zone (caught again on respawn) | Fixed: pads moved around the hub (`salvage_spawns_inside_hub_safe_zone`) |
| I4 | Screen-edge warning drawn off-screen / wrong size under UIScale | Fixed (code only): own ScreenGui, no UIScale, four gradient edge bands. Needs Studio to confirm |
| I5 | Path agent height 3 vs a ~4.7-tall model: could route under shelf boards | Fixed (config): AgentHeight 5. Needs Studio to confirm |
Gate: unit tests pass; Studio, multiplayer and devices: Not tested (blocked). Rulings judged sound. Minors M1-M9
deferred (BUGS.md).


## Phase 3c Hunt round + v1 progression (2026-12-14): 6/10, then fixes
Reviewed commits 646667b..3a80c3c (one reviewer, no panel, per Kai's minimal-usage rule). Note from Audrey: Quality
Standards.md has no software rubric; judged against CLAUDE.md code rules.

| Gate | Result |
|---|---|
| Lune tests | Passed (279 → 283 after fixes) |
| Lint, build | Passed |
| Remote validation | Passed |
| Server authority | Partly → fixed (catch plausibility) |
| Round edge cases | Failed → fixed |
| Saving safety | Failed → fixed |
| Originality/content | Passed |
| Roblox runtime | Not tested (needs Studio) |

| # | Finding | Status |
|---|---|---|
| I1 | No session lock; saves overwrite blindly (server-hop data loss) | Fixed: `_lock` per save (PlayerDataCore.lockState, tested), load waits up to ~30 s for another server, saves refuse to overwrite a held lock, released on leave |
| I2 | Monster leaving pays survivors a win (farmable with an alt) | Fixed: rounds record why they ended (tested); no win when the hunt never started or the other side left; survival time capped at 2:00 and reset each round |
| I3 | Reset button teleports a cornered survivor to safety | Fixed: Reset button disabled; a survivor who dies mid-round is out (`HuntRound.eliminate`, tested) |
| I4 | Teleporting cheat monster catches from anywhere | Fixed: catches only while the monster's position is believable (≤ 60 studs/s from its last position) |
| M5 | Autosave could drop a change made mid-save | Fixed: change counter + deep copy |
| M6 | Handler error re-runs payouts/map build every tick | Fixed: phase recorded before handlers |
| M7 | Rewards lost if data still loading | Fixed: changes queued until load |
| M8 | Monster invisible during results | Fixed: respawned as a monkey, roles reset |
| M9 | Stale sonar samples across rounds/respawns | Fixed |
| M10 | GDD gaps: monster opt-out, decoy noise, blindfold | Deferred (BUGS.md); blindfold replaced by the cage (Kai: don't change the screen) |
