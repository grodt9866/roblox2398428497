--!strict
-- Monster shop and attacks (Kai, 2026-12-14: "if you're the monster you can select attacks, and a shop with skins and
-- weapons for the monster that do different things"). Bought with bananas. Weapons need no rank level (Kai,
-- 2026-12-20: "sort of pay to win"); monster skins and the Echo/Snare attacks still unlock with rank.
-- Skins only change the monster's colours. Weapons change how the monster plays (stats below) and show on its hands.
-- Colours are {r, g, b} so Lune tests can read this file. Values are a starting point ⚑ for Kai.
export type Stats = {
	catchRadius: number, -- studs
	lungeCooldown: number, -- s
	lungeSpeed: number, -- studs/s (kept under the movement guard's limits)
	sonarEvery: number, -- s between automatic sonar pulses
	roarRadius: number, -- studs
	roarSlow: number, -- monkeys' speed while roared at (1 = normal)
	snareSeconds: number, -- s a monkey is stuck in a snare
}
export type Item = {
	id: string,
	kind: "mskin" | "mweapon",
	name: string,
	price: number,
	level: number, -- rank level needed to buy it
	blurb: string,
	hide: { number }?,
	bone: { number }?,
	glow: { number }?,
	mods: { [string]: number }?, -- added to the base stats
	style: string?, -- weapons: how a caught monkey goes (cartoon stuffing and black goo, gore option A):
	-- "burst" pops into stuffing, "smash" squashes flat, "snip" cuts in half, "chop" knocks head and hands off,
	-- "gulp" swallows whole, "yank" reels them in first
}
export type Attack = { id: string, name: string, cooldown: number, level: number, blurb: string }

local base: Stats = {
	catchRadius = 4.5,
	lungeCooldown = 6,
	lungeSpeed = 38,
	sonarEvery = 20,
	roarRadius = 22,
	roarSlow = 0.55,
	snareSeconds = 2.5,
}

-- limits so no combination of gear breaks the game (or the movement guard)
local limits: { [string]: { number } } = {
	catchRadius = { 3, 7 },
	lungeCooldown = { 3, 12 },
	lungeSpeed = { 30, 41 },
	sonarEvery = { 10, 30 },
	roarRadius = { 12, 36 },
	roarSlow = { 0.3, 0.9 },
	snareSeconds = { 1, 4 },
}

local items: { Item } = {
	-- skins
	{ id = "mskin_coal", kind = "mskin", name = "Coal", price = 0, level = 1, blurb = "The classic charcoal brute.", hide = { 46, 43, 41 }, bone = { 196, 186, 166 }, glow = { 255, 255, 255 } },
	{ id = "mskin_moss", kind = "mskin", name = "Bog Moss", price = 150, level = 1, blurb = "Mossy green hide, sickly yellow eyes.", hide = { 52, 66, 44 }, bone = { 180, 182, 150 }, glow = { 230, 240, 120 } },
	{ id = "mskin_ember", kind = "mskin", name = "Ember", price = 300, level = 3, blurb = "Scorched red hide, burning orange eyes.", hide = { 84, 36, 28 }, bone = { 210, 170, 140 }, glow = { 255, 140, 40 } },
	{ id = "mskin_frost", kind = "mskin", name = "Frostbite", price = 400, level = 5, blurb = "Ice-blue hide, cold blue eyes.", hide = { 92, 112, 130 }, bone = { 220, 230, 236 }, glow = { 120, 210, 255 } },
	{ id = "mskin_void", kind = "mskin", name = "Void", price = 700, level = 8, blurb = "Pitch black with violet eyes.", hide = { 20, 18, 24 }, bone = { 120, 110, 130 }, glow = { 190, 90, 255 } },
	{ id = "mskin_pale", kind = "mskin", name = "Pale King", price = 1000, level = 12, blurb = "Bone-white all over, red eyes.", hide = { 200, 196, 186 }, bone = { 236, 230, 216 }, glow = { 255, 50, 50 } },
	-- weapons (each one trades something: none is just better)
	{ id = "mw_claws", kind = "mweapon", name = "Bare Hands", price = 0, level = 1, blurb = "No tricks. Catches burst into stuffing.", mods = {}, style = "burst" },
	{ id = "mw_hooks", kind = "mweapon", name = "Long Hooks", price = 250, level = 1, blurb = "Catch from further away and reel them in, but lunge less often.", mods = { catchRadius = 1.5, lungeCooldown = 2 }, style = "yank" },
	{ id = "mw_spikes", kind = "mweapon", name = "Knuckle Spikes", price = 350, level = 1, blurb = "Faster, more frequent lunges, shorter reach.", mods = { lungeSpeed = 3, lungeCooldown = -1.5, catchRadius = -0.5 }, style = "burst" },
	{ id = "mw_bell", kind = "mweapon", name = "Echo Bell", price = 450, level = 1, blurb = "Sonar every 14 s instead of 20, weaker roar.", mods = { sonarEvery = -6, roarRadius = -6 }, style = "burst" },
	{ id = "mw_chains", kind = "mweapon", name = "Drag Chains", price = 600, level = 1, blurb = "Huge, strong roar and longer snares, slower lunges.", mods = { roarRadius = 10, roarSlow = -0.15, snareSeconds = 1, lungeCooldown = 1.5 }, style = "burst" },
	-- Kai, 2026-12-14: weapons with their own way of taking monkeys out
	{ id = "mw_hammer", kind = "mweapon", name = "Smash Hammer", price = 500, level = 1, blurb = "SMASH monkeys flat as pancakes. Big reach, slow lunges.", mods = { catchRadius = 1, lungeCooldown = 1.5, roarRadius = 4 }, style = "smash" },
	{ id = "mw_scissors", kind = "mweapon", name = "Giant Scissors", price = 650, level = 1, blurb = "SNIP monkeys in half. Quick lunges, slower sonar.", mods = { catchRadius = 0.5, lungeSpeed = 2, sonarEvery = 4 }, style = "snip" },
	{ id = "mw_cleaver", kind = "mweapon", name = "Meat Cleaver", price = 800, level = 1, blurb = "CHOP their heads and hands off. Lunge often, short reach.", mods = { lungeCooldown = -1, catchRadius = -0.3, snareSeconds = 0.5 }, style = "chop" },
	{ id = "mw_gulp", kind = "mweapon", name = "Big Gulp", price = 1000, level = 1, blurb = "GULP monkeys down whole. Huge reach, slow heavy lunges.", mods = { catchRadius = 2, lungeSpeed = -4, lungeCooldown = 2 }, style = "gulp" },
}

-- Attacks the monster picks from during a hunt (keys 1-4, or tap). Higher ones unlock with rank.
local attacks: { Attack } = {
	{ id = "lunge", name = "Lunge", cooldown = 6, level = 1, blurb = "Crouch, then pounce forward." },
	{ id = "roar", name = "Roar", cooldown = 16, level = 1, blurb = "Monkeys near you are slowed for 3 s." },
	{ id = "echo", name = "Echo", cooldown = 20, level = 3, blurb = "A sonar pulse right now." },
	{ id = "snare", name = "Snare", cooldown = 22, level = 5, blurb = "Leave a sticky trap: the first monkey in it is stuck." },
}

local byId: { [string]: Item } = {}
for _, it in items do
	byId[it.id] = it
end
local attackById: { [string]: Attack } = {}
for _, a in attacks do
	attackById[a.id] = a
end

-- The monster's stats with this weapon on.
local function stats(weaponId: string?): Stats
	local out = table.clone(base)
	local w = weaponId and byId[weaponId]
	if w and w.mods then
		local o: any = out
		for k, v in w.mods do
			if o[k] ~= nil then
				o[k] += v
			end
		end
	end
	local o: any = out
	for k, lim in limits do
		o[k] = math.clamp(o[k], lim[1], lim[2])
	end
	return out
end

return {
	items = items,
	byId = byId,
	attacks = attacks,
	attackById = attackById,
	base = base,
	stats = stats,
	defaultSkin = "mskin_coal",
	defaultWeapon = "mw_claws",
}
