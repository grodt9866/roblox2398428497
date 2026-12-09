# Art Direction — Project Simian

Status: DRAFT v0.1. The look is approved by Kai at the Art Milestone (end of Phase 3).

## Mood
"Cozy creature, hostile place." Cute, chunky, readable monkeys in a cold, dark, neglected facility.
The contrast is the identity: warm fur and big eyes against teal-grey concrete and sodium lamps.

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
| The Listener | Low slug-like body carrying a cluster of brass listening horns. Not ape-like | Gramophone crackle. Horns swivel toward noise |
| The Warden | Boxy security-robot torso on stilt legs, one lamp eye | Searchlight cone and a servo whine |
| The Ceiling Thing | Hairy bundle with long dangling arms | Dripping and creak before it drops |
| The Drowner (High Water dock) | Pale eel with a lure light | Bubbles and a lure glow rising before it strikes |
Rule: each monster is recognisable by shape alone *and* by sound alone.

## Environment
- Materials: Concrete, DiamondPlate, CorrodedMetal, painted metal with wear decals. Wet floors in
  low areas.
- Lighting: Future lighting tech. Base ambient very dark. Pools of practical light (sodium orange in
  halls, cold fluorescent in labs, red emergency strips underground). Fog/Atmosphere density by zone.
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
