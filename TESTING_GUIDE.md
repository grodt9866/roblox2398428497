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
| Engine tests in the cloud (optional) | Open Cloud Luau Execution API (beta). Needs Kai's API key | Claude, if approved |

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

Per-phase checklists are added here as each phase is built.
