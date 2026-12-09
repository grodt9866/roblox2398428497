# Project Simian — permanent instructions for Claude

Codename only. Kai wants the title "Grilla". Claude declined to build the game under that name because it's a
one-letter variant of the existing game GILLA (see DEVELOPMENT_LOG). The title is still open.

## What this is
**"Fast little monkeys, bright places, gross monsters that want your arms."** An original Roblox multiplayer
game in the arm-locomotion genre (Gorilla Tag, GILLA VR): small monkey characters that move by pushing off the world with
their hands, racing through bright maps, collecting valuables, and avoiding monsters, with three
modes (Salvage, Hunt, High Water). Made for Roblox on PC, phone, tablet and console. **No VR in v1** (Kai). Fast-paced movement and gameplay.

## Originality rule (non-negotiable)
GILLA VR is a reference for genre, mechanics and *feel*, not something to copy.
- Mechanics and genre conventions may be shared (arm locomotion, deposit-for-currency loops,
  keycards, one-player-is-the-monster rounds, sinking platforms).
- Never reuse GILLA VR's name, characters, monster designs, map layouts, art, audio, UI, logos,
  or its distinctive mode/item names. All assets are made for this project.
- Do not import free models without inspecting them and checking their licence.

## Working rules
1. Kai owns the direction. Major gameplay changes need Kai's approval; record decisions in
   DEVELOPMENT_LOG.md under "Owner decisions".
2. Never claim something works without saying *how far* it was verified, using exactly these
   levels: Implemented · Code-reviewed · Lint/typecheck clean · Unit-tested (Lune) ·
   Tested in Studio · Tested multiplayer · Tested in VR · Tested on <platform>.
3. This cloud container cannot run Roblox Studio or a headset. Anything needing them is
   "Not tested — blocked: needs Studio/VR on Kai's machine" until Kai reports results.
4. Phase gates: a phase is not done until Audrey (independent reviewer, see below) has reviewed
   it and Kai has accepted it or explicitly waived listed issues (record waivers in BUGS.md).
5. Keep docs current: DEVELOPMENT_ROADMAP, SYSTEM_ARCHITECTURE, GAME_DESIGN_DOCUMENT,
   ART_DIRECTION, DEVELOPMENT_LOG, BUGS, AUDREY_REPORTS, TESTING_GUIDE.
6. Never silently drop a requested feature. If it can't be done on Roblox, say so in BUGS.md
   ("Platform limitations") and propose the closest alternative.

## Code rules
- Luau, `--!strict` in new modules where practical. Rojo project layout under `src/`.
- Server is authoritative for: currency, items, deposits, keycards, doors, round state,
  captures, monster selection, rewards, unlocks, persistence.
- Every RemoteEvent handler: type-check every argument, check the sender is allowed, rate-limit.
- Pure game logic (scoring, round state machines, AI state machines, economy maths) lives in
  modules with no Roblox-instance dependencies so Lune can unit-test it in this container.
- One system per module. No god scripts.
- Format with StyLua, lint with Selene, before any commit.

## Audrey
Audrey is Kai's independent reviewer (rules in the `grodt9866/audrey` repo: `Core Instructions/
Audrey Core.md`, `Quality Standards/Quality Standards.md`). Run her as a *fresh* subagent given
only the finished work and these rules, never the developer's reasoning or self-assessment.
Her game-specific gate report goes in AUDREY_REPORTS.md (Passed / Failed / N/A / Not tested /
Blocked per item); her scored review is recorded in the audrey repo via `engine/audrey.py record`.
She does not edit the game.
