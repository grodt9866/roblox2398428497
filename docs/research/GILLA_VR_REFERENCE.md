# GILLA VR — reference research (Phase 1)

Researched 2026-12-09 from web-search snippets. Store and wiki pages could not be fetched
directly from the cloud environment (host not allowed), and many sources are fan wikis of unclear
authorship. Confidence: **medium** on confirmed items, **low** on inferred ones.
No gameplay video was watched; Kai should sanity-check against footage.

Source reliability: (1) Meta Store listing = developer's own text, highest. (2) Official site
(which of gilla.org / gillavr.com is official is **unconfirmed**). (3) Fan wikis (gillavr.co, .org,
.dev, *.wiki), unvetted, possibly AI-written SEO sites, lowest. Audrey's independent search
partly corroborated the 2-min Hunt timer, 45 s sonar and "Don't Splash"; the developer name, rating
and release date are unconfirmed.

## Identity
- **GILLA** by Play Gilla. Free-to-play multiplayer VR horror for Quest 2/3/3S/Pro, with IAP.
  Rated 17+ (violence, blood, gore). Early Access 10 Nov 2026 (v0.1.0). No PC/Steam version.
  Source: https://www.meta.com/experiences/gilla/1440338659156877/
- Not to be confused with *GILLA DELUXE* / *GILLA MODS* (other App Lab apps), or Gorilla Tag's
  own "Hunt" mode.

## Observed (cited)
| Topic | Finding | Source |
|---|---|---|
| Locomotion | Ape character, arm-only movement (push off floors and walls to run, climb and leap). No thumbstick. | Meta listing, gilla.org |
| Co-op "The Base" | Abandoned base. Collect gold bars and diamonds and carry them to a **recycler**. Smash windows and open hazard doors. A **keycard** opens the vault and deeper levels; its spawn location varies. | gillavr.co, gillavrgames.wiki |
| "Be the Monster" | Players vote on a map. One player is the monster and the others survive **2 min**. A **sonar ping every 45 s** shows all silhouettes through walls. Caught players spectate through the monster camera. | Meta listing, gillavrguides.wiki |
| "Don't Splash" | Flooded hall. Platforms sink after you stand on them. Touching water summons the aquatic monster (24 m/s at round 1, rising to 41 m/s by **round 7**). | gillavr.com, gillavrhub.wiki |
| Monsters | **Grinner**: a legless long-armed ape that hunts by sound and **voice**. **Mannequin**: lower levels. **Mako**: water. | gillavr.org, gillavrhub.wiki |
| Economy | Coins (persistent, also sold for real money), walk-in cosmetics shop, daily quests, levels, fur colour. | gillavr.dev, gillavrhub.wiki |
| Voice | Proximity 3D voice, and monsters hear it. | Meta listing |
| Complaints | Toxicity, voice and "offline" matchmaking bugs, low odds of being picked as monster (long waits), mod menus and cheating. | SideQuest reviews, wiki news, YouTube |

## Inferred / unverified
- A possible second currency ("bolts") that buys tools such as pickaxes and backpacks. Sources conflict.
- Extra maps (Backrooms, Plant, Caves) and monsters (Crush, Rot), per wikis only.
- Player proportions are likely a legless torso and head with long arms, with hands as the only contacts.
- Why it's fun: tension of carrying loot back to a deposit point, combined with Gorilla Tag movement.
  Voice is both a social tool and a danger. Short asymmetric rounds. Escalating survival rounds.

## Lessons for our design
1. **Noise is the core tension.** Monsters that react to loudness are the signature. See
   `ROBLOX_TECH_RESEARCH.md` for what Roblox allows here.
2. **Fix their complaints in our design:** fair monster rotation (a queue, not random), server
   authority against cheats, voice optional with full play without it, and solid reconnect handling.
3. **Originality.** Our modes, monsters, items and maps get our own names and designs.
   "Recycler", "keycard", "sonar" are generic terms and fine. "Don't Splash", "Grinner",
   "Mannequin", "Mako", "The Base" are theirs and are not used.
4. **Rating.** Roblox content maturity labels limit blood and gore for younger audiences. We
   stay non-graphic (already in the brief).

## Arm locomotion mechanics (Gorilla Locomotion, MIT, Another Axiom)
Each frame:
1. Target hand position = tracked controller position, clamped to max arm length from the head.
2. Sweep a sphere from the last hand position to the target. If it hits geometry, the hand stays at the contact point.
3. Move the body by the negative of the blocked hand displacement (both hands in contact: average).
4. Keep a short velocity history. On release, apply the averaged velocity. Above a threshold,
   multiply by a jump multiplier and cap at a max jump speed (the "fling").
5. Normal gravity. Some surfaces are slippery so the hand slides.

This is our reference algorithm. It is re-implemented in Luau, not copied.
