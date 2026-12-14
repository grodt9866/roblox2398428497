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
	slippery: boolean?, -- ice or frost: hands slide, you keep sliding (Surface = "Slippery")
	kind: string?, -- High Water moving parts: "float" (rides the tide, sinks under weight), "drift" (floats and
	-- drifts back and forth), "hook" (crane hook, swings from round 4), "gate" (sluice gate, moves up and down)
	amp: number?, -- drift/swing/gate distance in studs
	rope: number?, -- hooks: rope length drawn above it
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
	monsterSpawn: any, -- Vec, floor level under the cage (Hunt only)
	mode: string?, -- "Hunt" (default) or "HighWater"
}

-- A line of solid steps from the floor: n columns along (dx, dz), heights h0, h0 + dh, ... Water swallows the low
-- ones round by round, so the routes move upward.
local function steps(b: { Block }, x: number, z: number, dx: number, dz: number, n: number, h0: number, dh: number, w: number, color: { number })
	for i = 0, n - 1 do
		local h = h0 + i * dh
		local sx = if dx ~= 0 then math.abs(dx) else w
		local sz = if dz ~= 0 then math.abs(dz) else w
		table.insert(b, { size = { sx, h, sz }, at = { x + dx * i, h / 2, z + dz * i }, color = color, material = "Concrete" })
	end
end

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


-- Cold Storage: a clean blue-white freezer plant. Tall racks to climb, a frosted walk-in freezer you can't grip
-- (climb the crate steps instead), ice patches you slide across, overhead pipes to swing on.
local function coldStorage(): Arena
	local b: { Block } = {}
	local RACK, SHELF, FROST, ICE, CRATE, PIPE =
		{ 150, 170, 195 }, { 225, 235, 245 }, { 205, 232, 250 }, { 185, 230, 255 }, { 120, 170, 220 }, { 170, 180, 190 }
	for _, x in { -45, -20, 20, 45 } do
		for _, z in { -30, 0, 30 } do
			table.insert(b, { size = { 1, 16, 1 }, at = { x, 8, z }, color = RACK, material = "Metal" })
		end
		for _, y in { 5, 10, 15 } do
			table.insert(b, { size = { 5, 0.6, 61 }, at = { x, y, 0 }, color = SHELF, material = "Metal" })
		end
	end
	-- the walk-in freezer: frosted, so hands slide off; crate steps lead up to its roof
	table.insert(b, { size = { 18, 10, 18 }, at = { 0, 5, 0 }, color = FROST, slippery = true })
	for i, h in { 3, 6, 9 } do
		table.insert(b, { size = { 6, h, 5 }, at = { 0, h / 2, -26.5 + i * 5 }, color = CRATE, material = "Wood" })
	end
	-- ice patches: slide across them
	for _, p in { { -62, 0 }, { 62, -38 }, { 0, 40 }, { -10, -45 } } do
		table.insert(b, { size = { 24, 0.2, 14 }, at = { p[1], 0.1, p[2] }, color = ICE, slippery = true })
	end
	-- ice crate piles to hide behind
	for _, p in { { -60, -25, 6 }, { -60, 25, 6 }, { 62, 30, 6 }, { 66, 30, 12 }, { 32, -48, 6 }, { -32, 48, 6 } } do
		table.insert(b, { size = { 6, p[3], 6 }, at = { p[1], p[3] / 2, p[2] }, color = CRATE, material = "Wood" })
	end
	-- overhead pipes to swing along
	for _, x in { -32, 0, 32 } do
		table.insert(b, { size = { 1.5, 1.5, 110 }, at = { x, 19, 0 }, color = PIPE, material = "Metal" })
	end
	for _, z in { -42, 42 } do
		table.insert(b, { size = { 160, 1.5, 1.5 }, at = { 0, 21, z }, color = PIPE, material = "Metal" })
	end
	return {
		id = "coldstorage",
		name = "Cold Storage",
		size = Vec.new(170, 28, 120),
		floorColor = { 232, 240, 248 },
		wallColor = { 190, 215, 240 },
		blocks = b,
		spawns = { Vec.new(-75, 3, -50), Vec.new(-65, 3, -50), Vec.new(-75, 3, 50), Vec.new(-65, 3, 50) },
		monsterSpawn = Vec.new(75, 0, 0),
	}
end

-- The Foundry: a tall orange factory. Steps up to a catwalk ring, more steps up to high bridges past the big
-- furnace, crucibles and conveyor belts on the floor. Very vertical.
local function foundry(): Arena
	local b: { Block } = {}
	local WALK, POST, FURNACE, BELT, STEP, PIPE =
		{ 90, 90, 100 }, { 70, 70, 80 }, { 235, 125, 55 }, { 60, 60, 66 }, { 200, 160, 110 }, { 220, 90, 60 }
	-- catwalk ring at 12
	table.insert(b, { size = { 126, 1, 8 }, at = { 0, 12, -52 }, color = WALK, material = "Metal" })
	table.insert(b, { size = { 126, 1, 8 }, at = { 0, 12, 52 }, color = WALK, material = "Metal" })
	table.insert(b, { size = { 8, 1, 96 }, at = { -67, 12, 0 }, color = WALK, material = "Metal" })
	table.insert(b, { size = { 8, 1, 96 }, at = { 67, 12, 0 }, color = WALK, material = "Metal" })
	for _, x in { -60, -30, 0, 30, 60 } do
		for _, z in { -52, 52 } do
			table.insert(b, { size = { 1.5, 11.5, 1.5 }, at = { x, 5.75, z }, color = POST, material = "Metal" })
		end
	end
	-- the furnace and two high bridges past it at 24
	table.insert(b, { size = { 16, 30, 16 }, at = { 0, 15, 0 }, color = FURNACE, shape = "Cylinder", material = "Metal" })
	table.insert(b, { size = { 8, 1, 96 }, at = { -22, 24, 0 }, color = WALK, material = "Metal" })
	table.insert(b, { size = { 8, 1, 96 }, at = { 22, 24, 0 }, color = WALK, material = "Metal" })
	-- floor -> catwalk steps, and catwalk -> bridge steps (with a landing to each bridge)
	steps(b, -40, -20, -4, 0, 6, 2, 2, 6, STEP)
	steps(b, 40, 20, 4, 0, 6, 2, 2, 6, STEP)
	steps(b, 59, -30, -4, 0, 6, 14, 2, 6, STEP)
	steps(b, -59, 30, 4, 0, 6, 14, 2, 6, STEP)
	table.insert(b, { size = { 12, 1, 6 }, at = { 31.5, 24, -30 }, color = WALK, material = "Metal" })
	table.insert(b, { size = { 12, 1, 6 }, at = { -31.5, 24, 30 }, color = WALK, material = "Metal" })
	-- crucibles and belts on the floor
	for _, p in { { -35, -35 }, { 35, 35 }, { -20, 40 }, { 20, -40 } } do
		table.insert(b, { size = { 10, 8, 10 }, at = { p[1], 4, p[2] }, color = FURNACE, shape = "Cylinder", material = "Metal" })
	end
	table.insert(b, { size = { 40, 1.5, 5 }, at = { 0, 0.75, -28 }, color = BELT })
	table.insert(b, { size = { 40, 1.5, 5 }, at = { 0, 0.75, 28 }, color = BELT })
	-- hot pipes up the corners (look only)
	for _, p in { { -72, -57 }, { 72, -57 }, { -72, 57 }, { 72, 57 } } do
		table.insert(b, { size = { 2.5, 46, 2.5 }, at = { p[1], 23, p[2] }, color = PIPE, shape = "Cylinder", material = "Metal" })
	end
	return {
		id = "foundry",
		name = "The Foundry",
		size = Vec.new(150, 50, 120),
		floorColor = { 205, 185, 155 },
		wallColor = { 240, 170, 110 },
		blocks = b,
		spawns = { Vec.new(-55, 3, -38), Vec.new(-45, 3, -38), Vec.new(-55, 3, 38), Vec.new(-45, 3, 38) },
		monsterSpawn = Vec.new(55, 0, 0),
	}
end

-- Storm Dock (High Water): a cargo dock at dusk. Start on the pier; step lines climb to the crane base, the
-- container stack and the lighthouse ring. Floating crates ride the tide (and sink if you stand still), pallets
-- drift, and crane hooks swing between the crane and the far stack.
local function stormDock(): Arena
	local b: { Block } = {}
	local PIER, STEP, CRANE, CRATE, PALLET, HOOK, LIGHT =
		{ 170, 130, 90 }, { 190, 190, 200 }, { 250, 200, 60 }, { 220, 120, 70 }, { 200, 170, 120 }, { 90, 90, 100 }, { 245, 245, 235 }
	local BOXES = { { 220, 80, 70 }, { 70, 140, 210 }, { 90, 180, 110 }, { 240, 170, 60 } }
	table.insert(b, { size = { 40, 5, 20 }, at = { -60, 2.5, -50 }, color = PIER, material = "Wood" })
	-- pier -> crane base
	steps(b, -36, -50, 5, 0, 6, 7, 2.5, 6, STEP)
	table.insert(b, { size = { 16, 20, 16 }, at = { 0, 10, -50 }, color = CRANE, material = "Metal" })
	table.insert(b, { size = { 4, 16, 4 }, at = { 0, 28, -50 }, color = CRANE, material = "Metal" })
	table.insert(b, { size = { 72, 2, 3 }, at = { 34, 37, -50 }, color = CRANE, material = "Metal" })
	for i, x in { 16, 30, 44, 58 } do
		table.insert(b, { size = { 2.5, 2.5, 2.5 }, at = { x, 25 - (i % 2) * 2, -50 }, color = HOOK, material = "Metal", kind = "hook", amp = 5, rope = 10 + (i % 2) * 2 })
	end
	-- the far container stack (reached by the hooks, or its own steps)
	table.insert(b, { size = { 16, 22, 12 }, at = { 74, 11, -50 }, color = BOXES[1], material = "Metal" })
	steps(b, 74, 5, 0, -5, 7, 5, 2.5, 8, STEP)
	-- container yard
	for i, c in { { -10, 15 }, { 30, 20 }, { -45, 15 }, { 10, 45 } } do
		table.insert(b, { size = { 20, 10, 8 }, at = { c[1], 5, c[2] }, color = BOXES[i % #BOXES + 1], material = "Metal" })
	end
	table.insert(b, { size = { 12, 10, 8 }, at = { -6, 15, 15 }, color = BOXES[3], material = "Metal" })
	steps(b, -24, 22, 0, 0, 1, 12.5, 0, 6, STEP)
	steps(b, -18, 15, 0, 0, 1, 15, 0, 4, STEP)
	steps(b, -14, 15, 0, 0, 1, 17.5, 0, 4, STEP)
	-- the lighthouse and its ring, with a step line up from the yard
	table.insert(b, { size = { 10, 32, 10 }, at = { -75, 16, 52 }, color = LIGHT, shape = "Cylinder" })
	table.insert(b, { size = { 18, 1, 18 }, at = { -75, 22, 52 }, color = { 220, 70, 70 } })
	steps(b, -30, 40, -5, 0, 7, 6, 2.5, 6, STEP)
	-- floating crates and drifting pallets
	for _, p in { { -30, -22 }, { -15, -5 }, { 15, 0 }, { 45, -20 }, { -55, 0 }, { -60, 30 }, { 0, 32 }, { 40, 40 }, { 60, 10 }, { 60, -30 }, { -35, -35 }, { 25, -30 } } do
		table.insert(b, { size = { 6, 2, 6 }, at = { p[1], 1, p[2] }, color = CRATE, material = "Wood", kind = "float" })
	end
	for _, p in { { -20, 32 }, { 30, -10 }, { 55, 30 } } do
		table.insert(b, { size = { 8, 1, 8 }, at = { p[1], 0.5, p[2] }, color = PALLET, material = "Wood", kind = "drift", amp = 12 })
	end
	return {
		id = "stormdock",
		name = "Storm Dock",
		mode = "HighWater",
		size = Vec.new(180, 45, 140),
		floorColor = { 214, 200, 160 },
		wallColor = { 160, 190, 220 },
		wallMaterial = "Glass",
		blocks = b,
		spawns = { Vec.new(-74, 7, -54), Vec.new(-66, 7, -46), Vec.new(-58, 7, -54), Vec.new(-50, 7, -46) },
		monsterSpawn = Vec.new(0, 0, 0),
	}
end

-- Spillway (High Water): a sunny dam. Sluice gates rise and fall in a pattern between the gate towers, long
-- concrete step lines climb from the terraces, logs drift in the current, and the dam top is the last dry place.
local function spillway(): Arena
	local b: { Block } = {}
	local DAM, TOWER, GATE, STEP, LOG, CRATE =
		{ 215, 210, 200 }, { 190, 185, 175 }, { 230, 90, 70 }, { 200, 200, 195 }, { 150, 100, 60 }, { 220, 140, 80 }
	table.insert(b, { size = { 198, 27, 8 }, at = { 0, 13.5, -50 }, color = DAM, material = "Concrete" })
	for _, x in { -60, -20, 20, 60 } do
		table.insert(b, { size = { 10, 26, 8 }, at = { x, 13, -40 }, color = TOWER, material = "Concrete" })
	end
	for _, x in { -40, 0, 40 } do
		table.insert(b, { size = { 28, 2, 6 }, at = { x, 8, -40 }, color = GATE, material = "Metal", kind = "gate", amp = 14 })
	end
	-- the terraces you start on
	table.insert(b, { size = { 50, 5, 20 }, at = { -70, 2.5, 40 }, color = STEP, material = "Concrete" })
	table.insert(b, { size = { 30, 3, 20 }, at = { 80, 1.5, 40 }, color = STEP, material = "Concrete" })
	-- long step lines up to the towers
	steps(b, -60, 25, 0, -5, 12, 6, 1.8, 6, STEP)
	steps(b, 20, 30, 0, -5, 13, 4, 1.8, 6, STEP)
	steps(b, 80, 25, 0, -5, 12, 3.5, 2, 6, STEP)
	-- logs in the current, and crates bobbing on the reservoir
	for _, p in { { -20, 10 }, { 45, 0 }, { -45, -15 }, { 0, 35 } } do
		table.insert(b, { size = { 12, 1.5, 3 }, at = { p[1], 0.75, p[2] }, color = LOG, material = "Wood", kind = "drift", amp = 20 })
	end
	for _, p in { { -35, 15 }, { -5, 0 }, { 30, 15 }, { 55, -15 }, { -75, -10 }, { 5, -25 }, { 65, 20 }, { -15, 45 } } do
		table.insert(b, { size = { 6, 2, 6 }, at = { p[1], 1, p[2] }, color = CRATE, material = "Wood", kind = "float" })
	end
	return {
		id = "spillway",
		name = "Spillway",
		mode = "HighWater",
		size = Vec.new(200, 45, 110),
		floorColor = { 190, 200, 170 },
		wallColor = { 170, 210, 235 },
		wallMaterial = "Glass",
		blocks = b,
		spawns = { Vec.new(-85, 7, 45), Vec.new(-75, 7, 35), Vec.new(-65, 7, 45), Vec.new(-55, 7, 35) },
		monsterSpawn = Vec.new(0, 0, 0),
	}
end

local list = { greenhouse(), rooftops(), coldStorage(), foundry(), stormDock(), spillway() }
local byId: { [string]: Arena } = {}
for _, a in list do
	byId[a.id] = a
end

return { list = list, byId = byId }
