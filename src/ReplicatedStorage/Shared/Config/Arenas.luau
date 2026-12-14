--!strict
-- Hunt arenas built from simple blocks (geometry in code, original layouts). The Depot keeps its own builder; these
-- rotate with it. Coordinates are relative to the arena origin, floor at y=0. Block: size, centre, colour, optional
-- shape ("Block" | "Wedge" | "Cylinder" upright), material ("Glass" | "Grass" | "Metal" | "Wood"), see-through.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")

export type Block = {
	size: { number },
	at: { number },
	color: { number },
	shape: string?,
	material: string?,
	alpha: number?,
	turn: number?, -- degrees around Y
}
export type Arena = {
	id: string,
	name: string,
	size: any, -- Vec (x, wall height, z)
	floorColor: { number },
	wallColor: { number },
	wallMaterial: string?,
	blocks: { Block },
	spawns: { any }, -- Vec
	monsterSpawn: any, -- Vec, floor level under the cage
}

-- Greenhouse Labs: a bright glasshouse full of giant plants. Tall stalks to swing on, leaf platforms to climb,
-- hedge rows to hide behind, planter beds to vault.
local function greenhouse(): Arena
	local b: { Block } = {}
	local LEAF, STALK, HEDGE, BED, SOIL =
		{ 110, 200, 90 }, { 70, 150, 70 }, { 60, 140, 80 }, { 200, 150, 100 }, { 120, 84, 60 }
	-- giant plants: a stalk with leaf platforms at two heights
	local plants = { { -50, -35 }, { -20, 30 }, { 10, -30 }, { 40, 20 }, { -55, 25 }, { 55, -40 }, { 0, 5 } }
	for i, p in plants do
		local h = 20 + (i % 3) * 4
		table.insert(b, { size = { 2, h, 2 }, at = { p[1], h / 2, p[2] }, color = STALK, shape = "Cylinder" })
		table.insert(b, { size = { 9, 0.8, 9 }, at = { p[1] + 3, 8, p[2] }, color = LEAF, material = "Grass", turn = i * 25 })
		table.insert(b, { size = { 8, 0.8, 8 }, at = { p[1] - 3, 14, p[2] + 1 }, color = LEAF, material = "Grass", turn = i * 40 })
	end
	-- hedge rows to hide behind
	for _, h in { { -30, 0, 0 }, { 25, 45, 90 }, { 25, -10, 90 }, { -10, -45, 0 }, { 60, 0, 0 } } do
		table.insert(b, { size = { 18, 6, 2.5 }, at = { h[1], 3, h[2] }, color = HEDGE, material = "Grass", turn = h[3] })
	end
	-- planter beds to vault over
	for _, p in { { -40, 50 }, { 0, 50 }, { 40, 50 }, { -40, -52 }, { 20, -52 } } do
		table.insert(b, { size = { 12, 3, 5 }, at = { p[1], 1.5, p[2] }, color = BED, material = "Wood" })
		table.insert(b, { size = { 11, 0.4, 4 }, at = { p[1], 3.1, p[2] }, color = SOIL })
	end
	-- a central potting-bench tower with steps
	table.insert(b, { size = { 10, 6, 10 }, at = { -10, 3, -5 }, color = BED, material = "Wood" })
	table.insert(b, { size = { 6, 6, 6 }, at = { -10, 9, -5 }, color = BED, material = "Wood" })
	table.insert(b, { size = { 4, 3, 8 }, at = { -17, 1.5, -5 }, color = BED, material = "Wood" })
	return {
		id = "greenhouse",
		name = "Greenhouse Labs",
		size = Vec.new(160, 26, 130),
		floorColor = { 228, 236, 220 },
		wallColor = { 200, 235, 255 },
		wallMaterial = "Glass",
		blocks = b,
		spawns = { Vec.new(-68, 3, -55), Vec.new(-60, 3, -55), Vec.new(-68, 3, -46), Vec.new(-60, 3, -46) },
		monsterSpawn = Vec.new(65, 0, 50),
	}
end

-- Rooftops: sunset city roofs. Gaps to fling across, chimneys and water towers to climb, ramps back up from the
-- street so a fall isn't the end.
local function rooftops(): Arena
	local b: { Block } = {}
	local ROOFS = { { 240, 140, 110 }, { 250, 190, 120 }, { 180, 160, 200 }, { 150, 190, 220 }, { 240, 170, 150 } }
	local TRIM, TANK, RAMP = { 90, 80, 90 }, { 170, 120, 80 }, { 200, 190, 170 }
	-- a 4 x 3 grid of buildings with 8-stud alleys
	local i = 0
	for gx = -3, 3, 2 do
		for gz = -1, 1 do
			i += 1
			local h = 10 + (i * 7) % 9
			local x, z = gx * 20, gz * 36
			table.insert(b, { size = { 32, h, 28 }, at = { x, h / 2, z }, color = ROOFS[i % #ROOFS + 1] })
			table.insert(b, { size = { 32.4, 0.6, 28.4 }, at = { x, h + 0.3, z }, color = TRIM })
			if i % 2 == 0 then
				table.insert(b, { size = { 3, 5, 3 }, at = { x + 9, h + 2.5, z - 7 }, color = TRIM }) -- chimney
			else
				table.insert(b, { size = { 6, 6, 6 }, at = { x - 8, h + 5, z + 6 }, color = TANK, shape = "Cylinder" }) -- tank
				table.insert(b, { size = { 1, 3, 1 }, at = { x - 8, h + 1.5, z + 6 }, color = TRIM })
			end
		end
	end
	-- ramps up from the street at both ends
	for _, r in { { -88, -36, 90 }, { -88, 36, 90 }, { 88, 0, -90 } } do
		table.insert(b, { size = { 10, 10, 24 }, at = { r[1], 5, r[2] }, color = RAMP, shape = "Wedge", turn = r[3] })
	end
	return {
		id = "rooftops",
		name = "Rooftops",
		size = Vec.new(200, 40, 130),
		floorColor = { 120, 120, 135 },
		wallColor = { 255, 200, 160 },
		blocks = b,
		spawns = { Vec.new(-90, 3, -55), Vec.new(-80, 3, -55), Vec.new(-90, 3, 55), Vec.new(-80, 3, 55) },
		monsterSpawn = Vec.new(92, 0, 55),
	}
end

local list = { greenhouse(), rooftops() }
local byId: { [string]: Arena } = {}
for _, a in list do
	byId[a.id] = a
end

return { list = list, byId = byId }
