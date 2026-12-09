--!strict
-- Salvage loot tiers (GDD §4.1). Values are a starting point ⚑ for Kai.
-- weight: carry heaviness; radius: size in studs (reach is measured to the surface); hands: 2 = needs two hands or two players.
return {
	tiers = {
		Scrap = { value = 5, weight = 1, hands = 1, chance = 0.6, radius = 0.6 },
		Gold = { value = 20, weight = 2, hands = 1, chance = 0.28, radius = 0.6 },
		Gems = { value = 60, weight = 1, hands = 1, chance = 0.1, radius = 0.5 },
		Artifact = { value = 200, weight = 6, hands = 2, chance = 0.02, radius = 1.5 },
	},
	order = { "Scrap", "Gold", "Gems", "Artifact" }, -- fixed roll order (pairs order is not stable)
}
