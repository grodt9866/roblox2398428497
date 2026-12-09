# Development Log

## Owner decisions
| Date | Decision | Source |
|---|---|---|
| 2026-12-09 | Build an original Roblox game in GILLA VR's genre. Movement and character first. Audrey reviews every phase. | Kai's master brief |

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
