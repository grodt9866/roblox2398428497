--!strict
-- Builds one round from a map config: variant, mutators, movement scale, guard caps and loot plan.
-- Deterministic per seed. Uses its own small generator in both Roblox and Lune so results match in tests.
local Shared = if script then script.Parent.Parent else nil
local Loot = if Shared then require(Shared.Config.Loot) else require("../Config/Loot")
local Mutators = if Shared then require(Shared.Config.Mutators) else require("../Config/Mutators")
local Movement = if Shared then require(Shared.Config.Movement) else require("../Config/Movement")

export type Round = {
	variantId: string,
	mutators: { string },
	moveScale: number,
	lootScale: number,
	guardCaps: { maxSpeed: number, terminal: number },
	lootPlan: { { pos: Vector3, tier: string } },
}

local TERMINAL = Movement.terminalFall
local MUTATOR_ORDER = { "Turbo", "DoubleLoot" } -- fixed order (pairs order is not stable)

local RoundSetup = {}

-- Returns a function giving numbers in [0, 1). Park–Miller generator.
function RoundSetup.newRng(seed: number): () -> number
	local state = (math.floor(seed) % 2147483646) + 1
	return function()
		state = (state * 48271) % 2147483647
		return (state - 1) / 2147483646
	end
end

function RoundSetup.rollTier(u: number): string
	local acc = 0
	for _, name in Loot.order do
		acc += Loot.tiers[name].chance
		if u < acc then
			return name
		end
	end
	return Loot.order[1]
end

local function allows(m: any, mode: string): boolean
	return table.find(m.modes, mode) ~= nil
end

function RoundSetup.build(map: any, mode: string, seed: number, mutatorIds: { string }?): Round
	local rng = RoundSetup.newRng(seed)
	local variant = map.variants[1 + math.floor(rng() * #map.variants)]

	local chosen: { string } = {}
	if mutatorIds then
		for _, id in mutatorIds do
			local m = (Mutators :: any)[id]
			if m and allows(m, mode) then
				table.insert(chosen, id)
			end
		end
	else
		local valid = {}
		for _, id in MUTATOR_ORDER do
			if allows((Mutators :: any)[id], mode) then
				table.insert(valid, id)
			end
		end
		local pick = math.floor(rng() * (#valid + 1)) -- 0 = no mutator
		if pick > 0 then
			table.insert(chosen, valid[pick])
		end
	end

	local moveScale, lootScale = 1, 1
	for _, id in chosen do
		local m = (Mutators :: any)[id]
		moveScale *= m.moveScale or 1
		lootScale *= m.lootScale or 1
	end

	local lootPlan = {}
	local s = map.salvage
	if s and mode == "Salvage" then
		local spawns = s.lootSpawns
		local n = math.min(#spawns, math.floor(#spawns * s.lootDensity * lootScale + 0.5))
		local idx = {}
		for i = 1, #spawns do
			idx[i] = i
		end
		for i = #idx, 2, -1 do -- shuffle
			local j = 1 + math.floor(rng() * i)
			idx[i], idx[j] = idx[j], idx[i]
		end
		for i = 1, n do
			table.insert(lootPlan, { pos = spawns[idx[i]], tier = RoundSetup.rollTier(rng()) })
		end
	end

	return {
		variantId = variant.id,
		mutators = chosen,
		moveScale = moveScale,
		lootScale = lootScale,
		guardCaps = { maxSpeed = Movement.maxFling * moveScale, terminal = TERMINAL },
		lootPlan = lootPlan,
	}
end

return RoundSetup
