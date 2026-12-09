# Testing Guide

## Where things get tested
| Level | Where | Who |
|---|---|---|
| Lint/format | cloud container (`stylua --check src tests`, `selene src`) | Claude |
| Unit tests (pure logic) | cloud container (`lune run tests/run`) | Claude |
| Studio solo playtest | Kai's PC: Studio → Play | Kai (Claude writes the checklist) |
| Local multiplayer | Studio → Test → Clients and Servers, 2–3 players | Kai |
| VR | Studio with a PC VR headset, or a published private place on Quest | Kai |
| Mobile/tablet/controller | Studio device emulator first, then a real device via the published private place | Kai |
| Live multiplayer | Private published place, friends | Kai + testers |
| Engine tests in the cloud (optional) | Open Cloud Luau Execution API (status unverified; announced as beta in 2024). Needs Kai's API key | Claude, if approved |

## First-time setup on Kai's PC (Phase 2)
1. Install Roblox Studio.
2. Install Rokit, then in the repo run `rokit install` (installs pinned Rojo, StyLua, Selene, Lune).
3. Install the Rojo Studio plugin (`rojo plugin install`).
4. `rojo serve`, then in Studio open a blank Baseplate and click Rojo → Connect. Or open the built
   `Simian.rbxl` directly.

## Reporting results
For every checklist, write Pass / Fail / Not tested per line, plus any notes. Claude copies them
into DEVELOPMENT_LOG.md and BUGS.md. A short screen recording is the best evidence for movement feel.

## Known testing quirks
- Voice loudness: in solo Studio playtests, `AudioDeviceInput.Active` may need to be set manually,
  and there are DevForum reports of `RmsLevel` stuck at 0. Test with a real voice-enabled account.

## Controls checklist (one row per platform: PC, Gamepad, Phone, Tablet. No VR in v1)
- [ ] Camera turns while a hand is planted
- [ ] Plant left / plant right (or Hand toggle) works on a wall, floor and ledge
- [ ] Pull, push and swing while planted
- [ ] Jump and fling while planted go in the expected direction
- [ ] Assisted run with nothing planted
- [ ] (Phase 3) Use picks up a box. Drop, and throw (hold), work.
- [ ] (Phase 3) Use interacts with a door/switch when one is targeted, in preference to picking up
- [ ] No action needs three simultaneous touches (phone/tablet)
- [ ] Buttons are reachable with thumbs and labels are readable (phone/tablet)

Per-phase checklists are added here as each phase is built.

## Phase 2 movement checklist
Open `build/Simian.rbxl` (or `rojo serve`) and press Play. You spawn on the yellow pad in the gym.
Mark each cell Pass / Fail / Not tested. Phone = a real phone or Studio's device emulator.

| Gym element (sign) | What to try | PC | Gamepad | Phone |
|---|---|---|---|---|
| Spawn | Monkey appears, camera is first person, name tag shows, nothing falls apart | | | |
| Steps (1-stud rises) | Assisted run up them; plant hands on the edges and push up | | | |
| Ramp 20° | Run up and down without sliding back or bouncing | | | |
| Climb wall (12 tall) | Plant high, pull down, alternate hands, reach the top | | | |
| Ledge (3 studs) | Grab the top edge and pull up onto it | | | |
| Fling gap 8 / 14 / 20 | Pull and release (or jump while planted) to clear each gap | | | |
| Slippery panel | Hands slide when pushing; still possible to cross | | | |
| Low tunnel (2.5 tall) | Fit through without getting stuck | | | |
| Pole chain | Grab pole to pole without touching the floor; feels fast | | | |
| Loose boxes | Bump them around; they don't launch you | | | |
| Jump | Space / A / Jump button; also right after running off an edge | | | |
| Camera | Turns freely while a hand is planted; never moves when only planting | | | |

| Multiplayer (Studio: Test → Clients and Servers, 2 players) | Result |
|---|---|
| Each player sees the other's arms move smoothly | |
| No rubber-banding for the moving player | |
| Movement guard: flinging at max speed and long falls never snap you back (watch Output for `[MovementGuard]`) | |

Tuning: in Studio press **F2**. Use −/+ to change reach, max fling, chain speed, run speed, jump and gravity.
The values are printed in Output; paste the line into your report and Claude updates `Config/Movement.luau`.

## Phase 3a Salvage checklist
A run starts 20 s after you join (timer at the top). You spawn in **The Depot**. Grab loot with **Use** (E / X / Use
button), drop with **Drop** (tap Q / B / Drop button), throw by **holding** Drop. Recycle loot in the glass **Recycler**
box near the spawn. Vote to extract on the green **Hub** pad (V / Y / Vote button). Write OK, or what went wrong.

| Check | PC | Gamepad | Phone |
|---|---|---|---|
| Grab a small item with one hand, carry it, drop it | | | |
| Heavy purple Artifact: grab with both hands; with one hand you move slower | | | |
| Co-carry an Artifact with 2 players (one on each knob), recycle it: each gets half | | | |
| Throw an item into the Recycler from close by: bananas go up, toast shows | | | |
| Throw from far away (more than ~12 studs): it must be spat back out | | | |
| Knock an item off the map: it comes back where it was | | | |
| Everyone on the hub + everyone votes: the run ends early | | | |
| Turbo round (timer shows [Turbo]): everything faster, no snap-backs | | | |
| Double Loot round (timer shows [DoubleLoot]): about twice the loot | | | |

Mutators are random (0 or 1 per run); keep playing runs to see both.
