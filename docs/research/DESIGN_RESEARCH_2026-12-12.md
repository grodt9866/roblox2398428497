# Design research, 2026-12-12 (5 research agents, ~70 web searches)

Kai asked for research into top Roblox games, game design and player psychology, "while still keeping the original
game design idea". These are summaries; the agents could only read search extracts of create.roblox.com and
devforum.roblox.com (blocked from the cloud session), so re-check Roblox rules against the live docs before launch.
Confidence is noted as H/M/L.

## 1. Co-op horror on Roblox (DOORS, Pressure, Rainbow Friends, Evade, Piggy, Grace)
- Every monster announces itself (sound/light cue) and has a learnable counter (hide, freeze, step aside). H.
  [tvtropes](https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/DoorsRoblox), [dotesports](https://dotesports.com/roblox/news/all-monsters-in-pressure-and-how-to-avoid-them)
- Survival rounds are short (Evade ~3 min); co-op runs longer. M. [progameguides](https://progameguides.com/roblox/roblox-evade-beginners-guide-evade-tips-and-tricks/)
- New players quit when they don't realise they're a spectator; spectating needs a label and something to do. M.
  [devforum](https://devforum.roblox.com/t/why-do-people-drop-the-game-almost-instantly/3014411)
- Lag-caused "unfair" deaths are a top mobile complaint: use generous catch boxes and a short grace window. M-L.
- Revives sold for Robux and hidden big-spender shops push players away. M.

## 2. Movement games (Gorilla Tag, Evade, parkour games)
- Easy to start, hard to master; skill comes from practice, not upgrades. Named tricks spread the skill gap. M-H.
- Hidden forgiveness (coyote time, jump buffering, generous ledge grabs) makes controls feel fair. H.
  [GameSpot on Celeste](https://www.gamespot.com/articles/celeste-dev-explains-how-they-made-their-game-feel/1100-6474775/)
- Mobile: auto-run by default, one context button, keep buttons out of the thumbstick zone. M.
- Players hate: floaty jumps, unreliable ledge grabs, losing all speed on key release. M.
- Juice: slight FOV widen with speed, hand-slap effects, landing squash; screen shake only in short bursts. M.

## 3. Scary but fun for 9–16
- Anticipation beats jump scares; release tension then strike. H. [gamedeveloper](https://gamedeveloper.com/design/creating-horror-through-level-design-tension-jump-scares-and-chase-sequences)
- Monster must sense players fairly; players call it unfair when it "knows" things (Alien: Isolation). H.
  [gamedeveloper](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)
- Telegraph attacks (wind-up pose, ~0.6 s), never a surprise second hit. H.
- Fear enjoyment is an inverted U: moderate fear is enjoyed most. H. [APS](https://www.psychologicalscience.org/observer/playing-with-fear)
- Roblox labels: black ichor counts as unrealistic blood; keep it short-lived (no lasting decals). A stalking monster
  likely rates Mild-high/Moderate, so declare honestly in the Experience Questionnaire. M.

## 4. Player psychology, used ethically
- Competence, choice and friends predict enjoyment and return (self-determination theory). H.
  [Ryan, Rigby & Przybylski 2006](https://www.doi.org/10.1007/S11031-006-9051-8)
- Playing with friends is enjoyed more and linked to wellbeing. M.
- Don't: paid random boxes, countdown sales, streaks that reset, pay-to-win, shop pop-ups mid-play. Roblox requires
  odds and PolicyService for paid random items; FTC fined Epic for dark patterns. H.
  [Roblox paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items), [FTC/Epic](https://www.orrick.com/en/Insights/2023/02/6-Top-Takeaways-from-FTCs-Landmark-Epic-Games-Settlements)
- Do: cosmetics-only shop with fixed prices, rewards that build up and are never lost, gentle break prompts.

## 5. Growth on Roblox
- Recommendations rank by play-through rate, first-play bounce, play days and playtime per user (D1, D2–7, D8–28),
  and "intentional co-play" (joining friends). Since June 2026 long-term retention outweighs clicks. H.
  [Discovery docs](https://create.roblox.com/docs/production/promotion/discovery)
- Get new players to the fun in under 5 minutes. H.
- Regular weekly/biweekly updates and limited events (Grow a Garden, Dead Rails). M.

## What this means for Simian (keeping the original idea)
Ranked by value for effort. ✅ = in the Hunt-round plan now.
1. ✅ Short 2-minute rounds with a clear win/lose (Kai's call matches the research).
2. ✅ Caught monkeys become **clearly labelled spectators** who can watch other players.
3. ✅ Monster's sonar only shows players who moved or made noise (fair sensing); freezing hides you.
4. ✅ Telegraphed monster lunge (wind-up, then one committed dash, cooldown).
5. ✅ Generous catch range plus a short grace after the head start (lag fairness).
6. Later: "Play with friends" lobby button with party invites (co-play signal).
7. Later: 60-second swing tutorial path before the first round.
8. Later: cosmetics-only rewards earned through play; no paid random items, no reset streaks.
9. Later: weekly rotating mutators; thumbnails showing a mid-swing monkey and the monster.
