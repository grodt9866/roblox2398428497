--!strict
-- The Depot: a bright warehouse (greybox). Positions are map-local: X/Z centred on the map, Y up from the floor.
local Vec = if script then require(script.Parent.Parent.Parent.Util.Vec) else require("../../Util/Vec")

local spawns = {}
-- 4 shelf aisles × 4 spots, plus 8 around the loading dock and office
for row = 0, 3 do
	for col = 0, 3 do
		table.insert(spawns, Vec.new(-30 + col * 20, 2 + (col % 2) * 9, -10 + row * 14))
	end
end
for i = 0, 7 do
	table.insert(spawns, Vec.new(-60 + i * 16, 2, 48))
end

return {
	name = "The Depot",
	size = Vec.new(160, 40, 120),
	verticality = 0.4,
	lightPreset = "BrightDay",
	spawnSets = {
		-- around the hub, inside the Listener's safe radius: a caught player can't be grabbed again on arrival
		Salvage = { Vec.new(-71, 3, -26), Vec.new(-61, 3, -26), Vec.new(-71, 3, -34), Vec.new(-61, 3, -34) },
	},
	variants = {
		{
			id = "A",
			rooms = {
				{ kit = "Hall", origin = Vec.new(-60, 0, -45), rotY = 0 },
				{ kit = "Shelves", origin = Vec.new(0, 0, 10), rotY = 0 },
				{ kit = "Loading", origin = Vec.new(0, 0, 48), rotY = 0 },
				{ kit = "Office", origin = Vec.new(60, 0, -40), rotY = 0 },
			},
		},
		{
			id = "B",
			rooms = {
				{ kit = "Hall", origin = Vec.new(-60, 0, -45), rotY = 0 },
				{ kit = "Shelves", origin = Vec.new(0, 0, 10), rotY = 90 },
				{ kit = "Loading", origin = Vec.new(0, 0, 48), rotY = 0 },
				{ kit = "Office", origin = Vec.new(60, 0, -40), rotY = 180 },
			},
		},
	},
	salvage = {
		lootDensity = 0.5,
		lootSpawns = spawns,
		hopper = Vec.new(-50, 0, -30),
		hub = Vec.new(-66, 0, -30),
		extractRadius = 8,
		-- The Listener: starts in the far east, away from the hub; patrols the shelf aisles, the loading bay and
		-- the office side. Points inside geometry are skipped at runtime (no path).
		monsterSpawn = Vec.new(45, 0, 20),
		patrol = {
			Vec.new(-20, 0, -4),
			Vec.new(25, 0, -4),
			Vec.new(25, 0, 24),
			Vec.new(-20, 0, 24),
			Vec.new(0, 0, 40),
			Vec.new(45, 0, -20),
		},
		runSeconds = 600,
	},
}
