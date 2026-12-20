--!strict
-- Abilities the monkeys buy with bananas (Kai, 2026-12-14: "not super overpowered, but give them an advantage...
-- they should be expensive"). You equip one; it works in Hunt while you're a monkey. Press R (gamepad d-pad left,
-- or the touch button). Long cooldowns keep them helpful, not game-winning. Values are a starting point ⚑ for Kai.
export type Ability = {
	id: string,
	kind: "ability",
	name: string,
	price: number,
	level: number,
	cooldown: number, -- s; 0 = passive (Lucky Banana)
	icon: string,
	blurb: string,
}

local list: { Ability } = {
	{ id = "ab_dash", kind = "ability", name = "Monkey Dash", price = 2500, level = 1, cooldown = 35, icon = "💨", blurb = "Run 30% faster for 3 s." },
	{ id = "ab_peel", kind = "ability", name = "Banana Peel", price = 3000, level = 1, cooldown = 30, icon = "🍌", blurb = "Drop a peel. The monster slips on it and is stuck for 1.5 s." },
	{ id = "ab_smoke", kind = "ability", name = "Smoke Bomb", price = 4000, level = 1, cooldown = 40, icon = "💨", blurb = "Vanish from the monster's sonar for 6 s." },
	{ id = "ab_camo", kind = "ability", name = "Camouflage", price = 5000, level = 1, cooldown = 45, icon = "👻", blurb = "Turn almost see-through for 5 s." },
	{ id = "ab_life", kind = "ability", name = "Lucky Banana", price = 8000, level = 1, cooldown = 0, icon = "🍀", blurb = "Once per round, wriggle free when caught (no button)." },
}

local tuning = {
	dashScale = 1.3,
	dashSeconds = 3,
	peelStun = 1.5,
	peelLife = 40,
	smokeSeconds = 6,
	camoSeconds = 5,
	camoSee = 0.85,
	luckyGrace = 2, -- s you can't be caught again after wriggling free
}

local byId: { [string]: Ability } = {}
for _, a in list do
	byId[a.id] = a
end

return { list = list, byId = byId, tuning = tuning }
