--!strict
-- The Depot greybox (MapConfig Config/Maps/Depot), built in code from room kits. Bright and friendly:
-- warm floors, pale walls, big high windows. No imported assets.
local Decor = require(script.Parent.Decor)

local DepotBuilder = {}

local FLOOR = Color3.fromRGB(226, 214, 190)
local WALL = Color3.fromRGB(245, 238, 225)
local SHELF = Color3.fromRGB(120, 170, 210)
local CRATE = Color3.fromRGB(214, 160, 96)
local WINDOW = Color3.fromRGB(190, 230, 255)
local SIGN = Color3.fromRGB(240, 196, 120)
local STEEL = Color3.fromRGB(150, 160, 175)
local YELLOW = Color3.fromRGB(250, 200, 60)
local LAMP = Color3.fromRGB(255, 244, 214)
local WALL_H = 30 -- outer walls up to the roof (Kai, 2026-12-14: "the warehouse should have a roof and more walls")

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function sign(parent: Instance, text: string, at: Vector3)
	local board = part(parent, "Sign", Vector3.new(8, 2.5, 0.2), CFrame.new(at + Vector3.new(0, 5, 0)), SIGN)
	board.CanCollide = false
	board.CanQuery = false
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.PixelsPerStud = 40
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = text
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.TextColor3 = Color3.fromRGB(43, 29, 22)
		label.Parent = gui
		gui.Parent = board
	end
end

-- Room kits. `at` is the room's CFrame (origin + rotation); sizes in studs.
local KITS: { [string]: (Model, CFrame) -> () } = {}

KITS.Hall = function(m, at)
	-- open floor with a back wall and high windows
	part(m, "HallWall", Vector3.new(40, 16, 1), at * CFrame.new(0, 8, -15), WALL)
	for i = -1, 1 do
		local w = part(m, "Window", Vector3.new(9, 5, 0.3), at * CFrame.new(i * 12, 11, -14.4), WINDOW)
		w.Material = Enum.Material.Glass
		w.Transparency = 0.3
	end
end

KITS.Shelves = function(m, at)
	-- 4 rows of 12-tall climbable shelving, 14 apart, with gaps to swing through
	for row = 0, 3 do
		local z = -21 + row * 14
		for seg = -1, 1 do
			local x = seg * 14
			local base = at * CFrame.new(x, 0, z)
			for _, side in { -1, 1 } do
				part(m, "Upright", Vector3.new(0.6, 12, 0.6), base * CFrame.new(side * 5, 6, 0), SHELF)
			end
			for _, h in { 3.5, 7, 10.4 } do
				part(m, "Shelf", Vector3.new(10.6, 0.4, 2.4), base * CFrame.new(0, h - 0.2, 0), SHELF)
			end
		end
	end
end

KITS.Loading = function(m, at)
	part(m, "Dock", Vector3.new(40, 4, 10), at * CFrame.new(0, 2, 6), FLOOR)
	part(m, "Ramp", Vector3.new(14, 1, 10), at * CFrame.new(-26, 1.8, 6) * CFrame.Angles(0, 0, math.rad(-16)), FLOOR)
	for i = 0, 4 do
		local s = 3 + (i % 2)
		part(m, "Crate", Vector3.new(s, s, s), at * CFrame.new(-14 + i * 7, 4 + s / 2, 6), CRATE)
	end
end

KITS.Office = function(m, at)
	for _, w in {
		{ Vector3.new(16, 10, 1), CFrame.new(0, 5, -8) },
		{ Vector3.new(1, 10, 16), CFrame.new(-8, 5, 0) },
		{ Vector3.new(1, 10, 16), CFrame.new(8, 5, 0) },
		{ Vector3.new(5, 10, 1), CFrame.new(-5.5, 5, 8) }, -- door gap in the middle
		{ Vector3.new(5, 10, 1), CFrame.new(5.5, 5, 8) },
	} do
		part(m, "OfficeWall", w[1], at * w[2], WALL)
	end
	part(m, "Desk", Vector3.new(6, 3, 3), at * CFrame.new(0, 1.5, -4), CRATE)
end

-- The building itself (same for every layout): tall walls with a window strip, a roof with skylights and lamps,
-- inner walls with wide doorways, a mezzanine walkway with stairs, pillars, forklifts and pallet stacks.
-- Kept clear of every loot spawn, the hub, the hopper and the Listener's patrol points (Config/Maps/Depot).
local function building(m: Model, o: CFrame, size: any)
	local hx, hz = size.X / 2, size.Z / 2
	-- window strip high up on the long walls
	for _, z in { -hz + 0.6, hz - 0.6 } do
		for i = -3, 3 do
			local w = part(m, "HighWindow", Vector3.new(16, 5, 0.3), o * CFrame.new(i * 21, 22, z), WINDOW)
			w.Material = Enum.Material.Glass
			w.Transparency = 0.3
			w.CanCollide = false
		end
	end
	-- roof: steel beams, a solid roof with a row of skylights, hanging lamps
	local roofY = WALL_H + 0.5
	for x = -hx + 20, hx - 20, 20 do
		part(m, "RoofBeam", Vector3.new(1.5, 1.5, size.Z), o * CFrame.new(x, WALL_H - 1.5, 0), STEEL).Material = Enum.Material.Metal
	end
	part(m, "RoofN", Vector3.new(size.X, 1, hz - 8), o * CFrame.new(0, roofY, -(hz + 8) / 2), WALL)
	part(m, "RoofS", Vector3.new(size.X, 1, hz - 8), o * CFrame.new(0, roofY, (hz + 8) / 2), WALL)
	for x = -hx + 10, hx - 10, 20 do
		local sky = part(m, "Skylight", Vector3.new(19, 0.6, 16), o * CFrame.new(x, roofY, 0), WINDOW)
		sky.Material = Enum.Material.Glass
		sky.Transparency = 0.5
		sky.CastShadow = false
	end
	for x = -hx + 20, hx - 20, 40 do
		for _, z in { -hz / 2, hz / 2 } do
			local lamp = part(m, "Lamp", Vector3.new(6, 0.5, 2), o * CFrame.new(x, WALL_H - 4, z), LAMP)
			lamp.Material = Enum.Material.Neon
			lamp.CanCollide = false
			part(m, "LampCord", Vector3.new(0.2, 2.5, 0.2), o * CFrame.new(x, WALL_H - 2.6, z), STEEL).CanCollide = false
			local light = Instance.new("PointLight")
			light.Range = 45
			light.Brightness = 1.4
			light.Color = LAMP
			light.Parent = lamp
		end
	end
	-- inner walls with wide doorways: the hub side (west) and the office wing (east)
	part(m, "InnerWallW1", Vector3.new(1, 14, 12), o * CFrame.new(-38, 7, -54), WALL)
	part(m, "InnerWallW2", Vector3.new(1, 14, 14), o * CFrame.new(-38, 7, -17), WALL)
	part(m, "InnerWallE", Vector3.new(1, 14, 10), o * CFrame.new(48, 7, -55), WALL)
	for _, z in { -48, -24 } do -- a 24-wide doorway between the two west walls
		part(m, "DoorFrame", Vector3.new(1.6, 14, 1.6), o * CFrame.new(-38, 7, z), YELLOW)
	end
	-- support pillars
	for _, x in { -40, 0, 40 } do
		for _, z in { -20, 20 } do
			if not (x == -40 and z == -20) then
				part(m, "Pillar", Vector3.new(2, WALL_H, 2), o * CFrame.new(x, WALL_H / 2, z), STEEL).Material = Enum.Material.Metal
			end
		end
	end
	-- mezzanine walkway along the north wall, with stairs up at its east end
	part(m, "Mezzanine", Vector3.new(64, 1, 10), o * CFrame.new(1, 12, -54), STEEL).Material = Enum.Material.DiamondPlate
	for _, x in { -28, -8, 12, 30 } do
		part(m, "MezzPost", Vector3.new(1, 11.5, 1), o * CFrame.new(x, 5.75, -49.5), STEEL)
	end
	part(m, "MezzRail", Vector3.new(64, 0.4, 0.4), o * CFrame.new(1, 15, -49.2), YELLOW)
	for i, h in { 3, 6, 9, 12 } do
		part(m, "Stair", Vector3.new(4, h, 5), o * CFrame.new(50 - i * 4, h / 2, -45), STEEL).Material = Enum.Material.DiamondPlate
	end
	-- forklifts
	for _, f in { { 62, 20, 0 }, { -56, 8, 90 } } do
		local at = o * CFrame.new(f[1], 0, f[2]) * CFrame.Angles(0, math.rad(f[3]), 0)
		part(m, "ForkliftBody", Vector3.new(4, 3, 6), at * CFrame.new(0, 2, 0), YELLOW)
		part(m, "ForkliftCab", Vector3.new(4, 3, 3), at * CFrame.new(0, 5, 1), YELLOW).Transparency = 0.2
		part(m, "ForkliftMast", Vector3.new(3.6, 8, 0.6), at * CFrame.new(0, 4, -3.3), STEEL)
		for _, side in { -1, 1 } do
			part(m, "Fork", Vector3.new(0.5, 0.3, 4), at * CFrame.new(side * 1, 0.5, -5.5), STEEL)
		end
	end
	-- pallet and crate stacks to climb and hide behind
	for _, st in { { -60, 22, 3 }, { -70, 36, 2 }, { 62, 38, 3 }, { 70, -8, 2 }, { -26, -40, 2 }, { 20, -36, 3 } } do
		for k = 0, st[3] - 1 do
			local sz = 4.5 - k * 0.5
			part(m, "Crate", Vector3.new(sz, sz, sz), o * CFrame.new(st[1] + k * 0.4, k * 4.2 + sz / 2, st[2]), CRATE)
		end
		part(m, "Pallet", Vector3.new(5.5, 0.5, 5.5), o * CFrame.new(st[1], 0.25, st[2] + 0.01), Color3.fromRGB(190, 150, 100))
	end
end

-- Not decor-blocking: the shell (floor, outer walls, roof) and the overhead lamps.
local SHELL = {
	Floor = true,
	EdgeN = true,
	EdgeS = true,
	EdgeW = true,
	EdgeE = true,
	RoofN = true,
	RoofS = true,
	Skylight = true,
	RoofBeam = true,
	Lamp = true,
	LampCord = true,
}

-- More detail and light (Kai, 2026-12-20: "more detailed", "well lit"): trims, pipes, posters, vents, a walkway
-- line and props along the walls, a hazard square round the monster's cage, and a grid of hanging light panels
-- under the roof (plus three under the mezzanine) so no corner is dim. Decor never collides and keeps off the
-- hub, recycler, spawns, loot spots and the cage.
local function dress(m: Model, map: any, variantId: string, o: CFrame)
	local ctx = Decor.new(m, o, Decor.seedFor("depot" .. variantId))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and not SHELL[d.Name] and not (d.Parent and d.Parent.Name == "LootSpawns") then
			Decor.block(ctx, d, 0.3)
		end
	end
	local s = map.salvage
	for _, p in s.lootSpawns do
		Decor.keepClear(ctx, Vector3.new(p.X, 0, p.Z), 3)
	end
	for _, p in map.spawnSets.Salvage do
		Decor.keepClear(ctx, Vector3.new(p.X, p.Y, p.Z), 6)
	end
	Decor.keepClear(ctx, Vector3.new(s.hub.X, 0, s.hub.Z), s.extractRadius + 2)
	Decor.keepClear(ctx, Vector3.new(s.hopper.X, 0, s.hopper.Z), 6)
	local cage = Vector3.new(s.monsterSpawn.X, 0, s.monsterSpawn.Z)
	Decor.keepClear(ctx, cage, 9)

	-- lights first, so props never take their spots: 8 x 6 hanging panels between the roof beams, clear of the
	-- skylight strip, at 22 (Range 30 reaches the floor), and 3 small panels under the mezzanine
	local xs, zs = {}, { -46, -30, -16, 16, 30, 46 }
	for x = -map.size.X / 2 + 10, map.size.X / 2 - 10, 20 do
		table.insert(xs, x)
	end
	Decor.ceilingLights(ctx, 22, xs, zs, { brightness = 1.8, range = 30, hang = WALL_H - 22 })
	Decor.ceilingLights(ctx, 11.3, { -20, 1, 22 }, { -54 }, { brightness = 1.2, range = 16, force = true, size = 3 })

	Decor.dressWalls(ctx, Vector3.new(map.size.X, WALL_H, map.size.Z), Decor.theme("depot"))
	Decor.hazardRing(ctx, cage, 6.5)
end

function DepotBuilder.build(map: any, variantId: string, origin: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "Depot"
	local o = CFrame.new(origin)
	part(m, "Floor", Vector3.new(map.size.X, 1, map.size.Z), o * CFrame.new(0, -0.5, 0), FLOOR)
	local hx, hz, h = map.size.X / 2, map.size.Z / 2, WALL_H
	part(m, "EdgeN", Vector3.new(map.size.X, h, 1), o * CFrame.new(0, h / 2, -hz), WALL)
	part(m, "EdgeS", Vector3.new(map.size.X, h, 1), o * CFrame.new(0, h / 2, hz), WALL)
	part(m, "EdgeW", Vector3.new(1, h, map.size.Z), o * CFrame.new(-hx, h / 2, 0), WALL)
	part(m, "EdgeE", Vector3.new(1, h, map.size.Z), o * CFrame.new(hx, h / 2, 0), WALL)

	building(m, o, map.size)

	local variant = map.variants[1]
	for _, v in map.variants do
		if v.id == variantId then
			variant = v
		end
	end
	for _, room in variant.rooms do
		local kit = KITS[room.kit]
		if kit then
			kit(m, o * CFrame.new(room.origin) * CFrame.Angles(0, math.rad(room.rotY), 0))
		end
	end

	local s = map.salvage
	local hopper = part(m, "Hopper", Vector3.new(6, 4, 6), o * CFrame.new(s.hopper + Vector3.new(0, 2, 0)), WINDOW)
	hopper.Transparency = 0.6
	hopper.CanCollide = false
	hopper.CanQuery = false
	part(m, "HopperRim", Vector3.new(7, 0.6, 7), o * CFrame.new(s.hopper + Vector3.new(0, 0.3, 0)), SHELF)
	sign(m, "Recycler: drop loot here", o.Position + s.hopper + Vector3.new(0, 0, -4))

	local hub = part(
		m,
		"HubPad",
		Vector3.new(0.4, s.extractRadius * 2, s.extractRadius * 2),
		o * CFrame.new(s.hub + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(140, 220, 150)
	)
	hub.Shape = Enum.PartType.Cylinder
	sign(m, "Hub: stand here and vote to extract", o.Position + s.hub + Vector3.new(0, 0, -s.extractRadius - 1))

	local markers = Instance.new("Folder")
	markers.Name = "LootSpawns"
	markers.Parent = m
	for i, p in s.lootSpawns do
		local mk = part(markers, "Spawn" .. i, Vector3.new(0.5, 0.5, 0.5), o * CFrame.new(p), WALL)
		mk.Transparency = 1
		mk.CanCollide = false
		mk.CanQuery = false
		mk.CanTouch = false
	end

	dress(m, map, variantId, o)
	m.Parent = workspace
	return m
end

return DepotBuilder
