# Art Direction — Project Simian

Status: DRAFT v0.1. The look is approved by Kai at the Art Milestone (end of Phase 3).

## Mood
"Friendly facility, gross monsters" (Kai, 2026-12-09). Cute, chunky monkeys in a bright, clean, welcoming
industrial space. All the horror lives in the monsters: wet pallid skin, teeth, black ichor, and cartoon
dismemberment (stuffing and ichor, never realistic blood). See the sample page in docs/concepts/.

## Monkeys
- Proportions: head ~40% of height, short tucked body, long arms, oversized 3-finger mitt hands.
  Silhouette must read at 40 studs.
- Style: soft low-poly, flat-shaded with one gradient. No realistic fur.
  Matte SmoothPlastic or one shared fur texture.
- Face: big round eyes (white sclera and dark pupils that move), small muzzle, 4 mouth states
  (neutral, grin, "o", grimace).
- Default fur palette: warm brown `#7A4E2D`, muzzle `#E8C9A0`. 12 unlockable fur colours.

## Monsters (original)
| Monster | Silhouette | Signature |
|---|---|---|
| The Listener | A tall, gaunt, hairless monkey that knuckle-walks on arms too long for it, with a long curled tail. Monkey face: long muzzle, deep black eye sockets with pinprick pupils, gaping mouth of jagged teeth. Brass listening horns grow from the top of its head (Kai, 2026-12-12) | Gramophone crackle. Head and horns turn toward noise; pupils and horn throats glow red when it hunts |
| The Warden | Boxy security-robot torso on stilt legs, one lamp eye | Searchlight cone and a servo whine |
| The Ceiling Thing | Hairy bundle with long dangling arms | Dripping and creak before it drops |
| The Drowner (High Water dock) | Pale eel with a lure light | Bubbles and a lure glow rising before it strikes |
Rule: each monster is recognisable by shape alone *and* by sound alone.

## Environment
- Materials: Concrete, DiamondPlate, CorrodedMetal, painted metal with wear decals. Wet floors in
  low areas.
- Lighting: Future lighting tech. Bright, warm and steady by default, with light fog only for depth. Lights
  flicker only as a **monster-proximity warning** (a dimming wave toward the player), never as ambient spookiness.
- Wayfinding: zone stripes on walls using colour **plus** shape symbol (● L1, ▲ L2, ■ Security, ◆ Vault),
  big stencilled zone numbers, a lit recycler visible from the main hall.
- Clutter: pipes, cable trays, crates, shelving, broken lights, warning signs (our own designs).

## UI
- Chunky rounded panels, cream `#F3E9D2` on charcoal `#1E1E22`. Accent banana yellow `#FFD23F`,
  danger red `#E5484D`. Fonts: Fredoka One for headings, Builder Sans for body text (Gotham has been retired from Roblox).
- In VR, the HUD is wrist-mounted (look at your left wrist) instead of on the screen.
- Minimum touch target 56 px, scaled with UIScale and a user UI-scale setting.

## Sound
Every action has a sound, and every monster has a looping signature. Ambient beds per zone. Sounds are
original or properly licensed from the Roblox audio library. Important cues have subtitles.

## Asset rules
No unvetted free models. Every imported asset is logged in `assets/ASSET_LOG.md` (source, licence,
owner).

- 2026-12-14 (Kai: "more scary"): the monkey monster is 35% bigger, red glowing eyes light its face, wide fanged maw that gapes in a chase, hooked claws, mangy fur, scars, stuffing from a torn shoulder, twitchy head.


## Monkey monster (Kai's reference, 2026-12-14)
Charcoal-black, rough stone-like skin (Slate). Crawls low on enormous long arms with huge long-fingered hands. Small dark head between massive shoulders, pale bone face, deep sockets with glowing white eyes, a far-too-wide grin of flat teeth that gapes open in a chase. No horns. Built from parts in code.
