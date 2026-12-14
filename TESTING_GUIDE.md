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
| Climb wall: at the top, keep holding W | You climb over the edge and stand on top on your own (about 0.3 s); the hand lets go | | | |
| Jump at a waist-high crate while holding W | You climb onto it | | | |
| Spam-click both mouse buttons on a wall | No sudden speed bursts or launches; grabbing mid-air slows you smoothly, not a dead stop | | | |
| Walk with WASD, then hold Shift | Walking is noticeably slower; Shift gives the old fast run. Gamepad: click the left stick (stops when you let go of the stick). Phone: Sprint button toggles | | | |
| Walk around and watch your hands | Arms bent at the elbow (not stretched straight); each hand swings forward smoothly, no popping | | | |
| Grab the ground / floor with a hand | The hand sits still on the ground, no shaking | | | |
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
A run starts 20 s after you join (timer at the top). You spawn in **The Depot**. Look at loot until it has a yellow
outline, then **click** it (left click = left hand, right click = right hand; triggers on gamepad; Hand button on phone),
or press **Use** (E / X / Use
button), drop with **Drop** (tap Q / B / Drop button), throw by **holding** Drop. Recycle loot in the glass **Recycler**
box near the spawn. Vote to extract on the green **Hub** pad (V / Y / Vote button). Write OK, or what went wrong.

| Check | PC | Gamepad | Phone |
|---|---|---|---|
| Grab a small item with one hand, carry it, drop it | | | |
| Click outlined loot: that hand grabs it and is drawn holding it; that hand doesn't grab walls until you drop it | | | |
| Heavy purple Artifact: grab with both hands; with one hand you move slower | | | |
| Co-carry an Artifact with 2 players (one on each knob), recycle it: each gets half | | | |
| Throw an item into the Recycler from close by: bananas go up, toast shows | | | |
| Throw from far away (more than ~12 studs): it must be spat back out | | | |
| Knock an item off the map: it comes back where it was | | | |
| Everyone on the hub + everyone votes: the run ends early | | | |
| Turbo round (timer shows [Turbo]): everything faster, no snap-backs | | | |
| Double Loot round (timer shows [DoubleLoot]): about twice the loot | | | |

Mutators are random (0 or 1 per run); keep playing runs to see both.

## Air steering check
| Check | What should happen | PC | Gamepad | Phone |
|---|---|---|---|---|
| Run, jump, then turn the camera left or right while in the air | You curve toward where you look, keeping most of your speed | | | |
| Jump and look straight back | You swing round in about half a second and come back a bit slower | | | |
| Fling off a pole and look somewhere else | The fling bends toward your view | | | |

F2 settings: `airTurnRate` (how fast you can turn in the air) and `airTurnKeep` (how much speed a U-turn keeps).

## Wall run and wall jump checklist
Both are in the gym: the **Wall-run lane** (blue walls, raised decks with pits, north-east of spawn) and the
**Wall-jump chimney** (two blue walls, far south-west). No new buttons: the wall run starts by itself; Jump does
the wall jump (Space / A button / phone Jump).

| Check | What should happen | PC | Gamepad | Phone |
|---|---|---|---|---|
| Lane: run full speed down the start deck, turn ~25° toward a wall just before the edge, jump | You stick to the wall, run along it sinking slightly, then slide off after about 1¼ s (or land on the next deck) | | | |
| Lane: same, but jog slowly | No wall run: you bump the wall and drop into the pit | | | |
| Lane: run straight at a wall and jump into it | No wall run (head-on is just a bump) | | | |
| Lane: during a wall run, push the stick away from the wall | The run ends at once and you peel off | | | |
| Lane: during a wall run, press Jump | You kick up and across toward the other wall, keeping your speed; hit it at a slant and you wall run again | | | |
| Lane: after a wall run, hit the same wall again before landing | No second run on that wall (a different wall works; landing resets) | | | |
| During a wall run, look at your arms | The wall-side hand rides along the wall behind you | | | |
| Chimney: stand inside against a wall, look up and keep tapping Jump | You bounce wall to wall and reach the top in 4-5 bounces; steer over a wall to land on the top deck | | | |
| Mash Jump against one single wall (outside the chimney) | You can't climb it: a kick or two, then you fall | | | |
| Watch Output while doing all of the above | No `[MovementGuard]` snap-backs | | | |

If something feels off, press **F2**: the wall-run and wall-jump settings are at the bottom of the list (scroll).

## Phase 3b Listener checklist (branch `phase3b-listener`)
Start a Salvage run (wait at the Gym for the countdown). The Listener is the slug with brass horns, starting in
the far east of the Depot.
| Check | Expected | Result | Notes |
|---|---|---|---|
| Watch it before the run is Active (intro) | It sits still; no screen-edge warning | | |
| Walk (no Shift) past it about 12 studs away | It doesn't react; noise meter says "quiet" | | |
| Sprint (Shift) past it at the same distance | Horns turn to you, it chases; meter says "LOUD"; screen edges pulse purple | | |
| Keep sprinting away in the open | You slowly pull away (it's 16, you're 21) | | |
| Stop sprinting while chased, walk away | It catches up and grabs you: you freeze ~2 s, drop your loot, wake at the hub | | |
| Climb onto shelving while chased | It can't follow; it prowls the floor below you. Once you go quiet for ~8 s it goes back to patrolling (noise up there keeps it searching) | | |
| Stand in the hub circle with it next to you | You're never caught there | | |
| Drop/throw loot near it, or recycle something | It comes to investigate the sound | | |
| Jump off a high shelf and land near it | A hard landing is loud: it comes over | | |
| F2 (Studio): change listener.chaseSpeed / hearRange, press apply | The Listener changes speed/hearing right away | | |
| Two players: one sprints, one walks | It goes after the loud one | | |

## Hunt round checklist (branch `phase3c-hunt`, the main game)
Needs at least 2 players. In Studio: **Test** tab → set **Players** to 2 or 3 → **Start**. Each player gets its own
window. Write Pass / Fail plus a note.

| # | Check | Result |
|---|---|---|
| H1 | With 1 player the top says "Waiting for players"; with 2 a 10 s countdown starts | |
| H2 | One player is picked as the monster; everyone sees who it is; the monster spawns in a cage | |
| H3 | The monster looks like the scary monkey to the others (monkey face, horns on top, long arms, tail) | |
| H4 | Survivors start at the hub and have 15 s to run before the cage disappears | |
| H5 | The monster is a bit faster on the ground but can't wall-jump more than once | |
| H6 | Touching a monkey as the monster catches it: puff of stuffing, "X was caught!" | |
| H7 | A caught player sees "You were caught: watching ..." and E / Next switches who they watch | |
| H8 | Monster: F (or Y on a gamepad, or the Lunge button on a phone) crouches half a second, then pounces forward; cooldown 6 s | |
| H9 | Every 20 s the monster sees red columns where monkeys moved or made noise; a monkey who stands still doesn't show | |
| H10 | Survivors see "SONAR in 3... freeze!" before each pulse | |
| H11 | Catching everyone: "The monster wins!"; surviving 2:00: "The monkeys win!" | |
| H12 | After results everyone returns to the lobby, the next round starts, and a different player is the monster | |
| H13 | If the monster leaves mid-round, the monkeys win straight away | |
| H14 | The screen itself isn't changed (no shake or extra effects) | |

## v1 menus, shop and saving checklist
Turn on Game Settings → Security → "Enable Studio Access to API Services" first, or saving is off (you'll see a
message saying so).

| # | Check | Result |
|---|---|---|
| V1 | First time you join, "How to play" opens by itself; after closing it, it doesn't open again next visit | |
| V2 | After a round you get "+N bananas"; the Shop button and the leaderboard (Tab) show your bananas and wins | |
| V3 | Shop: buying a fur or hat with enough bananas puts it on you straight away; "Wear" swaps; a hat can be taken off | |
| V4 | Can't buy with too few bananas ("Not enough bananas") | |
| V5 | Settings: camera toggle and look speed work and are remembered next visit | |
| V6 | Stop and start again: bananas, wins and cosmetics are still there | |
| V7 | Menu buttons hide while you're the monster or a monkey in a round, and come back in the lobby | |

## Title screen, mode vote and High Water checklist (2026-12-14)
| # | Do this | Expected | Result |
|---|---|---|---|
| T1 | Press Play in Studio | Title screen over a slowly circling lobby; PLAY, Shop, How to play, Settings work | |
| T2 | Look around before picking | You're in Monkey Grove: big trees, bridges, treehouse, pond | |
| T3 | PLAY on Hunt (alone) | Banner "Hunt: waiting for players 1 / 2"; "Change mode" button brings the title back | |
| T4 | PLAY on High Water | After a 10 s countdown you land on Storm Dock or Spillway; water rises in round 1 | |
| T5 | Jump in the water | A pale light and bubbles, then the eel pulls you under; you watch the others | |
| T6 | Stand on a floating crate | It slowly sinks while you stand on it, floats back when you leave | |
| T7 | Pick Salvage | The Depot run; bananas for your Recycler share at the end | |
| T8 | 2 players (Test > Clients and Servers), both pick Hunt | Hunt on one of 5 arenas incl. Cold Storage / The Foundry | |
