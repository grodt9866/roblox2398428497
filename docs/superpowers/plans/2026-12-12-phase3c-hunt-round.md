# Phase 3c: Hunt round (main game) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (native). Steps use `- [ ]`.

**Goal:** Every round, one player is picked as the monster (the scary monkey) and has 2 minutes to catch every
other monkey. Survivors win if anyone is still free at 0:00.

**Architecture:** Pure `HuntRound` state machine and `Sonar` in `Shared/Core` (Lune-tested). A server `HuntService`
runs the loop (replacing Salvage as the default loop; Salvage code stays for later). The monster player keeps the
normal monkey physics with monster tuning, wearing the Listener model as its visible body. Client `HuntHud` shows
role, timer, sonar pings and spectating.

**Spec:** Kai, 2026-12-12: "one person is chosen as the monster at the beginning of each round and has to kill all
the other monkeys before the 2 minute timer ends"; main game, others later; everyone knows who the monster is.
GAME_DESIGN_DOCUMENT §4.2 Hunt. Research: docs/research/DESIGN_RESEARCH_2026-12-12.md.

## Global Constraints
- Server authoritative: role pick, catches, timer, win. Every remote: type check, sender allowed, rate limit.
- Don't change the screen for monster warnings (Kai). No blindfold: the monster waits in a cage during the head start.
- Gore A: a caught monkey bursts into a short puff of stuffing; no lasting ichor.
- Original assets only. `--!strict`, dual-require for pure modules, TDD.

## Config: `Config/Hunt.luau`
minPlayers 2 · intermission 10 · headStart 15 · huntSeconds 120 · results 8 · catchRadius 4.5 ·
graceAfterRelease 1.0 · sonarEvery 20 · sonarWindow 3 · sonarJitter 6 · sonarShow 2.5 · lungeSpeed 45 ·
lungeWindup 0.5 · lungeTime 0.35 · lungeCooldown 6 · monster movement: runSpeed 23, walkSpeed 15, maxWallJumps 1,
mantleHeight 2.

## Review Focus
1. Monster leaves mid-round → survivors win at once (not stuck).
2. Last survivor leaves → monster wins.
3. Player joins mid-round → spectates until next round, never becomes a survivor mid-hunt.
4. Same player is not monster twice in a row when another player is available (fair rotation).
5. Catch during head start is impossible (monster caged; server also refuses).

---

### Task 1: HuntRound core
**Files:** Create `Config/Hunt.luau`, `Core/HuntRound.luau`, `tests/HuntRound.spec.luau`.
**Produces:** `HuntRound.new(cfg)`, `HuntRound.tick(r, now, players: {number}) -> Event?`,
`HuntRound.pickMonster(r, players, rng) -> number`, `HuntRound.catch(r, now, monsterId, victimId) -> boolean`,
`HuntRound.leave(r, id)`, `HuntRound.join(r, id)`. Phases: Waiting → Intermission → HeadStart → Hunt → Results.
`r.monster`, `r.alive: {[number]: true}`, `r.endsAt`, `r.winner: "Monster" | "Monkeys" | nil`.
- [ ] Failing tests: `waits_for_min_players`, `full_cycle_phases_in_order`, `picks_longest_waiting_monster`,
  `no_catch_during_headstart`, `catch_removes_survivor`, `all_caught_monster_wins_early`, `timer_monkeys_win`,
  `monster_leaves_monkeys_win`, `last_survivor_leaves_monster_wins`, `join_midround_spectates`.
- [ ] Implement; `lune run tests/run HuntRound` passes; commit.

### Task 2: Sonar core
**Files:** Create `Core/Sonar.luau`, `tests/Sonar.spec.luau`.
**Produces:** `Sonar.record(sn, id, now, moved: boolean, loud: number)`, `Sonar.pulse(sn, now, positions, rng, cfg)
-> {{id, pos}}`: only players who moved or made noise within `sonarWindow`, each jittered by up to `sonarJitter`.
- [ ] Failing tests: `still_player_hidden`, `mover_revealed_with_jitter_bound`, `old_noise_forgotten`. Implement; commit.

### Task 3: HuntService + monster body (Roblox side)
**Files:** Create `Services/HuntService.luau`; modify `Server.server.luau` (start Hunt instead of Salvage),
`Remotes.luau` (`HuntState`, `HuntRole`, `SonarPing`, `Lunge`), `CharacterService` (monster tuning + Listener body
following the monster's root; monkey rig hidden), `ListenerModel` (pose from a root; "lunge" pose).
- Spawns: survivors at Depot salvage spawns; monster in a cage at `monsterSpawn` during head start.
- Catch: server checks monster root to survivor root ≤ catchRadius each Heartbeat (Hunt phase, after grace) →
  `HuntRound.catch`, stuffing puff, victim becomes spectator.
- Lunge remote: monster only, cooldown checked on server, wind-up then dash (client applies, guard allows lunge speed).
- Sonar: every `sonarEvery` s, NoiseService + movement samples → `SonarPing` to the monster only.
- Verification: lint clean, builds. Not testable in Lune (needs Studio).

### Task 4: HuntHud + spectate (client)
**Files:** Create `Controllers/HuntHud.luau`; modify `Client.client.luau`; hide SalvageHud when Hunt is running.
- Role banner ("You are the MONSTER: catch everyone!" / "Survive 2:00!"), timer, survivors left, results banner.
- Monster: sonar pings as in-world markers; Lunge button (Q / gamepad X / touch button).
- Caught: "You were caught: spectating" label, left/right to cycle survivors (camera follow).

### Task 5: Docs, review, hand-off
- [ ] GDD §4.2 (main game, Kai's numbers), ROADMAP (3c), TESTING_GUIDE "Hunt round checklist" (Studio: Test →
  Players 2–3), DEVELOPMENT_LOG (decisions), CLAUDE.md status. `tools/check.sh`, `tools/build.sh`.
- [ ] One Audrey review; fix Important findings; push to a new branch `phase3c-hunt` (from `phase3b-listener`).
