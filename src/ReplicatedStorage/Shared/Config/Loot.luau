--!strict
-- Salvage loot tiers (GDD §4.1). Values are a starting point ⚑ for Kai.
-- weight: carry heaviness; hands: 2 = needs two hands or two players.
return {
	tiers = {
		Scrap = { value = 5, weight = 1, hands = 1, chance = 0.6 },
		Gold = { value = 20, weight = 2, hands = 1, chance = 0.28 },
		Gems = { value = 60, weight = 1, hands = 1, chance = 0.1 },
		Artifact = { value = 200, weight = 6, hands = 2, chance = 0.02 },
	},
	order = { "Scrap", "Gold", "Gems", "Artifact" }, -- fixed roll order (pairs order is not stable)
}
