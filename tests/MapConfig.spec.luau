local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Schema = require("../src/ReplicatedStorage/Shared/Core/MapConfigSchema")
local Depot = require("../src/ReplicatedStorage/Shared/Config/Maps/Depot")
local Loot = require("../src/ReplicatedStorage/Shared/Config/Loot")
local Expect = require("./helpers/Expect")

local function copyDepot()
	local c = table.clone(Depot)
	c.salvage = table.clone(Depot.salvage)
	c.salvage.lootSpawns = table.clone(Depot.salvage.lootSpawns)
	return c
end

return function(t)
	t.test("depot_config_valid", function()
		local ok, why = Schema.validate(Depot)
		Expect.truthy(ok, why)
		Expect.truthy(#Depot.salvage.lootSpawns == 24, "24 loot spawns")
		Expect.truthy(#Depot.variants == 2, "2 variants")
	end)

	t.test("missing_field_rejected", function()
		local c = copyDepot()
		c.salvage.hopper = nil
		local ok, why = Schema.validate(c)
		Expect.truthy(not ok, "should fail")
		Expect.truthy(why and string.find(why, "hopper", 1, true), "reason names hopper: " .. tostring(why))
	end)

	t.test("monster_patrol_outside_rejected", function()
		local c = copyDepot()
		c.salvage.patrol = { Depot.salvage.patrol[1], Vec.new(999, 0, 0) }
		local ok, why = Schema.validate(c)
		Expect.truthy(not ok and why == "salvage.patrol[2] outside map", tostring(why))
		local c2 = copyDepot()
		c2.salvage.monsterSpawn = nil
		Expect.truthy(not Schema.validate(c2), "monster spawn required")
	end)

	t.test("salvage_spawns_inside_hub_safe_zone", function()
		-- you (re)spawn where the Listener can't grab you
		local Monsters = require("../src/ReplicatedStorage/Shared/Config/Monsters")
		for _, p in Depot.spawnSets.Salvage do
			local d = Vec.new(p.X, 0, p.Z) - Vec.new(Depot.salvage.hub.X, 0, Depot.salvage.hub.Z)
			Expect.lte(d.Magnitude, Monsters.listener.safeRadius - 2)
		end
	end)

	t.test("spawn_outside_rejected", function()
		local c = copyDepot()
		table.insert(c.salvage.lootSpawns, Vec.new(c.size.X, 5, 0))
		Expect.truthy(not Schema.validate(c), "outside spawn rejected")
	end)

	t.test("loot_chances_sum_to_one", function()
		local sum = 0
		for _, tier in Loot.tiers do
			sum += tier.chance
		end
		Expect.near(sum, 1, 1e-9)
	end)
end
