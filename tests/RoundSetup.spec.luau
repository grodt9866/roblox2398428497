local RoundSetup = require("../src/ReplicatedStorage/Shared/Core/RoundSetup")
local Depot = require("../src/ReplicatedStorage/Shared/Config/Maps/Depot")
local Expect = require("./helpers/Expect")

local function deepEqual(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

return function(t)
	t.test("same_seed_same_round", function()
		Expect.truthy(deepEqual(RoundSetup.build(Depot, "Salvage", 42), RoundSetup.build(Depot, "Salvage", 42)))
	end)

	t.test("turbo_scales_caps", function()
		local r = RoundSetup.build(Depot, "Salvage", 1, { "Turbo" })
		Expect.near(r.moveScale, 1.25, 1e-9)
		Expect.near(r.guardCaps.maxSpeed, 56.25, 1e-9)
	end)

	t.test("double_loot_doubles_count", function()
		local base = #RoundSetup.build(Depot, "Salvage", 7, {}).lootPlan
		local doubled = #RoundSetup.build(Depot, "Salvage", 7, { "DoubleLoot" }).lootPlan
		Expect.near(doubled, math.min(base * 2, #Depot.salvage.lootSpawns), 0)
	end)

	t.test("mutator_mode_filter", function()
		local r = RoundSetup.build(Depot, "Hunt", 3, { "DoubleLoot" })
		Expect.near(#r.mutators, 0, 0)
		Expect.near(r.lootScale, 1, 0)
	end)

	t.test("tier_distribution", function()
		local rng = RoundSetup.newRng(99)
		local scrap = 0
		for _ = 1, 2000 do
			if RoundSetup.rollTier(rng()) == "Scrap" then
				scrap += 1
			end
		end
		Expect.gte(scrap / 2000, 0.55)
		Expect.lte(scrap / 2000, 0.65)
	end)
end
