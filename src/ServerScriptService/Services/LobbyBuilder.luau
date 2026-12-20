--!strict
-- Monkey Grove: the lobby you spawn into. A bright jungle clearing ringed by chunky rocks: giant climbable trees
-- with branch platforms, a treehouse, rope bridges between the trees, a pond with stepping stones, monkey bars,
-- mushrooms and banana crates. An original layout, built from parts in code (ART_DIRECTION: friendly and bright).
local Decor = require(script.Parent.Decor)

local LobbyBuilder = {}

local GRASS = Color3.fromRGB(118, 196, 92)
local PATH = Color3.fromRGB(214, 186, 132)
local BARK = Color3.fromRGB(122, 82, 52)
local WOOD = Color3.fromRGB(196, 146, 92)
local ROCK = Color3.fromRGB(150, 150, 160)
local WATER = Color3.fromRGB(90, 180, 230)
local LEAVES = { Color3.fromRGB(70, 160, 70), Color3.fromRGB(95, 185, 80), Color3.fromRGB(60, 140, 80) }
local CAP = Color3.fromRGB(235, 80, 70)
local CREAM = Color3.fromRGB(255, 245, 225)
local BANANA = Color3.fromRGB(255, 214, 80)
local ROPE = Color3.fromRGB(150, 120, 80)

local RADIUS = 95 -- the clearing; rocks and an invisible wall ring it

-- a small deterministic shuffle so the grove looks hand-placed but is the same every time
local seed = 7
local function rand(): number
	seed = (seed * 16807) % 2147483647
	return seed / 2147483647
end

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- upright cylinder (Roblox cylinders run along X): height h, diameter d, standing on y = base
local function column(parent: Instance, name: string, at: Vector3, h: number, d: number, color: Color3, material: Enum.Material?): Part
	local p = part(parent, name, Vector3.new(h, d, d), CFrame.new(at + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(parent: Instance, name: string, at: Vector3, d: number, color: Color3, material: Enum.Material?): Part
	local p = part(parent, name, Vector3.one * d, CFrame.new(at), color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

-- a giant tree: trunk, branch platforms spiralling up (climb the trunk with your hands, hop platform to platform),
-- and a chunky canopy
local function tree(parent: Instance, name: string, at: Vector3, h: number): { Vector3 }
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	column(m, "Trunk", at, h, 7, BARK, Enum.Material.Wood)
	-- roots
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		part(m, "Root", Vector3.new(6, 2.4, 2.4), CFrame.lookAt(at + dir * 4 + Vector3.new(0, 0.8, 0), at + dir * 8) * CFrame.Angles(0, math.rad(90), math.rad(-15)), BARK, Enum.Material.Wood)
	end
	local platforms = {}
	local levels = { 8, 14, 20, 26 }
	for i, y in levels do
		local a = i * 1.9 + at.X * 0.01
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local centre = at + dir * 5.5 + Vector3.new(0, y, 0)
		local plank = part(m, "Branch", Vector3.new(1, 7, 7), CFrame.new(centre) * CFrame.Angles(0, 0, math.rad(90)), WOOD, Enum.Material.WoodPlanks)
		plank.Shape = Enum.PartType.Cylinder
		part(m, "Limb", Vector3.new(5, 1.2, 1.2), CFrame.lookAt(at + dir * 2.5 + Vector3.new(0, y - 0.8, 0), centre - Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, math.rad(90), 0), BARK, Enum.Material.Wood)
		table.insert(platforms, centre)
	end
	for i = 1, 5 do
		local a = i * 1.25
		local off = Vector3.new(math.cos(a) * 7, (i % 2) * 3, math.sin(a) * 7)
		ball(m, "Leaves", at + Vector3.new(0, h + 2, 0) + off, 14 + (i % 3) * 3, LEAVES[i % #LEAVES + 1], Enum.Material.Grass)
	end
	ball(m, "Leaves", at + Vector3.new(0, h + 6, 0), 16, LEAVES[2], Enum.Material.Grass)
	return platforms
end

-- a plank bridge with rope rails between two points
local function bridge(parent: Instance, a: Vector3, b: Vector3)
	local m = Instance.new("Model")
	m.Name = "RopeBridge"
	m.Parent = parent
	local len = (b - a).Magnitude
	local n = math.floor(len / 1.6)
	for i = 0, n do
		local t = i / n
		local sag = math.sin(t * math.pi) * 1.2
		local p = a:Lerp(b, t) - Vector3.new(0, sag, 0)
		part(m, "Plank", Vector3.new(4, 0.4, 1.2), CFrame.lookAt(p, p + (b - a)), WOOD, Enum.Material.WoodPlanks)
	end
	for _, side in { -2, 2 } do
		local flat = (b - a) * Vector3.new(1, 0, 1)
		local right = if flat.Magnitude > 0 then flat.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
		local p1, p2 = a + right * side + Vector3.new(0, 2, 0), b + right * side + Vector3.new(0, 2, 0)
		local rail = part(m, "Rope", Vector3.new(0.3, 0.3, len), CFrame.lookAt((p1 + p2) / 2, p2), ROPE)
		rail.CanCollide = false
	end
end

local function mushroom(parent: Instance, at: Vector3, size: number)
	column(parent, "MushroomStem", at, size * 1.2, size * 0.6, CREAM)
	local cap = ball(parent, "MushroomCap", at + Vector3.new(0, size * 1.2, 0), size * 1.6, CAP)
	cap.Size = Vector3.new(size * 1.8, size * 0.9, size * 1.8)
	for i = 1, 4 do
		local a = i * 1.6
		ball(parent, "Spot", cap.Position + Vector3.new(math.cos(a) * size * 0.6, size * 0.3, math.sin(a) * size * 0.6), size * 0.3, CREAM)
	end
end

-- Not decor-blocking: flat ground pieces and the invisible rim wall.
local FLAT = { Ground = true, Path = true, PathInner = true, Pond = true, RimWall = true, Stone = true }

-- More detail (Kai, 2026-12-20): a welcome sign, benches by the path, flower patches, bushes round the rim,
-- bunting between the giant trees and a lantern in the treehouse. All non-collidable and off every climbable.
local function dress(grove: Model, treehouse: Vector3)
	local ctx = Decor.new(grove, CFrame.new(), Decor.seedFor("grove"))
	for _, d in grove:GetDescendants() do
		if d:IsA("BasePart") and not FLAT[d.Name] then
			Decor.block(ctx, d, 0.5)
		end
	end
	Decor.keepClear(ctx, Vector3.zero, 11) -- the spawn stump
	local theme: Decor.Theme = {
		trim = Color3.fromRGB(150, 105, 65),
		accents = { CAP, BANANA, Color3.fromRGB(90, 170, 230), Color3.fromRGB(170, 130, 240), CREAM },
		props = { "bush" },
	}
	Decor.signpost(ctx, CFrame.new(0, 0, 14), "Welcome to Monkey Grove!", BANANA, 12)
	-- benches beside the path ring, facing the middle
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		local at = Vector3.new(math.cos(a) * 33, 0, math.sin(a) * 33)
		Decor.place(ctx, "bench", at, math.atan2(at.X, at.Z), theme)
	end
	-- flower patches across the clearing, bushes in front of the rim rocks
	for _ = 1, 40 do
		local a = ctx.rng:NextNumber(0, math.pi * 2)
		local r = ctx.rng:NextNumber(34, 84)
		Decor.place(ctx, "flowers", Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), a, theme)
	end
	for i = 1, 26 do
		local a = i / 26 * math.pi * 2 + ctx.rng:NextNumber(-0.08, 0.08)
		Decor.place(ctx, "bush", Vector3.new(math.cos(a) * 86, 0, math.sin(a) * 86), a, theme)
	end
	-- bunting between neighbouring trees, under the rope bridges
	local trees = {}
	for _, d in grove:GetChildren() do
		if d:IsA("Model") and string.sub(d.Name, 1, 4) == "Tree" then
			local trunk = d:FindFirstChild("Trunk")
			if trunk and trunk:IsA("BasePart") then
				table.insert(trees, { name = d.Name, at = trunk.CFrame.Position * Vector3.new(1, 0, 1) })
			end
		end
	end
	table.sort(trees, function(x, y)
		return x.name < y.name
	end)
	for i = 1, #trees do
		local a, b = trees[i].at, trees[i % #trees + 1].at
		local dir = (b - a).Unit
		Decor.bunting(ctx, a + dir * 4 + Vector3.new(0, 11.5, 0), b - dir * 4 + Vector3.new(0, 11.5, 0), theme.accents, 1.5)
	end
	-- a lantern under the treehouse roof (its only roofed spot)
	local lantern = Instance.new("Part")
	lantern.Name = "TreehouseLantern"
	lantern.Anchored, lantern.CanCollide, lantern.CanQuery, lantern.CanTouch = true, false, false, false
	lantern.CastShadow = false
	lantern.Size = Vector3.new(1, 1.2, 1)
	lantern.CFrame = CFrame.new(treehouse + Vector3.new(0, 4.2, 0))
	lantern.Color = Color3.fromRGB(255, 230, 170)
	lantern.Material = Enum.Material.Neon
	lantern.Parent = ctx.folder
	local glow = Instance.new("PointLight")
	glow.Brightness = 1.2
	glow.Range = 16
	glow.Shadows = false
	glow.Color = lantern.Color
	glow.Parent = lantern
end

function LobbyBuilder.build(): Model
	local grove = Instance.new("Model")
	grove.Name = "MonkeyGrove"

	-- ground: a grass disc, a dirt path ring and the spawn stump in the middle
	local ground = part(grove, "Ground", Vector3.new(2, RADIUS * 2 + 20, RADIUS * 2 + 20), CFrame.new(0, -1, 0) * CFrame.Angles(0, 0, math.rad(90)), GRASS, Enum.Material.Grass)
	ground.Shape = Enum.PartType.Cylinder
	local ring = part(grove, "Path", Vector3.new(0.2, 60, 60), CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), PATH, Enum.Material.Ground)
	ring.Shape = Enum.PartType.Cylinder
	local inner = part(grove, "PathInner", Vector3.new(0.25, 44, 44), CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.rad(90)), GRASS, Enum.Material.Grass)
	inner.Shape = Enum.PartType.Cylinder
	column(grove, "SpawnStump", Vector3.new(0, 0, 0), 1.6, 18, BARK, Enum.Material.Wood)
	-- CharacterService spawns players on top of the part named SpawnPad
	part(grove, "SpawnPad", Vector3.new(10, 0.4, 10), CFrame.new(0, 1.8, 0), WOOD, Enum.Material.WoodPlanks)

	-- giant trees, with rope bridges between neighbours' platforms
	local spots = {
		{ "TreeA", Vector3.new(42, 0, 28), 34 },
		{ "TreeB", Vector3.new(66, 0, -18), 30 },
		{ "TreeC", Vector3.new(28, 0, -56), 36 },
		{ "TreeD", Vector3.new(-32, 0, -52), 32 },
		{ "TreeE", Vector3.new(-62, 0, -6), 38 },
		{ "TreeF", Vector3.new(-40, 0, 46), 33 },
	}
	local levels: { { Vector3 } } = {}
	for _, s in spots do
		table.insert(levels, tree(grove, s[1] :: string, s[2] :: Vector3, s[3] :: number))
	end
	for i = 1, #levels do
		local a, b = levels[i], levels[i % #levels + 1]
		bridge(grove, a[3], b[3]) -- the 20-stud platforms
	end

	-- the treehouse on tree E: floor, low walls, a peaked roof, and a ladder of steps up the side
	local th = Vector3.new(-62, 20, -6)
	local house = Instance.new("Model")
	house.Name = "Treehouse"
	house.Parent = grove
	part(house, "Floor", Vector3.new(16, 1, 16), CFrame.new(th), WOOD, Enum.Material.WoodPlanks)
	for _, w in { { 0, -7.5, 16, 1 }, { 0, 7.5, 16, 1 }, { -7.5, 0, 1, 16 } } do
		part(house, "Wall", Vector3.new(w[3], 4, w[4]), CFrame.new(th + Vector3.new(w[1], 2.5, w[2])), WOOD, Enum.Material.WoodPlanks)
	end
	for _, side in { -1, 1 } do
		local roof = Instance.new("WedgePart")
		roof.Anchored = true
		roof.Size = Vector3.new(17, 5, 8.5)
		roof.CFrame = CFrame.new(th + Vector3.new(0, 7.5, side * 4.25)) * CFrame.Angles(0, if side > 0 then math.pi else 0, 0)
		roof.Color = CAP
		roof.Parent = house
	end
	for i = 1, 9 do
		part(house, "Step", Vector3.new(3, 0.6, 3), CFrame.new(th + Vector3.new(10 + (i % 2) * 2.5, -20 + i * 2.2, -6 + i * 0.4)), WOOD, Enum.Material.WoodPlanks)
	end

	-- pond with stepping stones, and a log over it
	local pond = part(grove, "Pond", Vector3.new(0.3, 30, 30), CFrame.new(20, 0.08, 62) * CFrame.Angles(0, 0, math.rad(90)), WATER, Enum.Material.Glass)
	pond.Shape = Enum.PartType.Cylinder
	pond.Transparency = 0.2
	for i = 0, 5 do
		ball(grove, "Stone", Vector3.new(8 + i * 5, 0.3, 56 + (i % 2) * 5), 3.2, ROCK, Enum.Material.Slate)
	end
	local log = part(grove, "Log", Vector3.new(22, 2.5, 2.5), CFrame.new(20, 1.3, 70) * CFrame.Angles(0, math.rad(20), 0), BARK, Enum.Material.Wood)
	log.Shape = Enum.PartType.Cylinder

	-- monkey bars to swing along
	local barsAt = Vector3.new(0, 0, -30)
	for _, x in { -9, 9 } do
		part(grove, "BarPost", Vector3.new(1, 10, 1), CFrame.new(barsAt + Vector3.new(x, 5, -3)), BANANA)
		part(grove, "BarPost", Vector3.new(1, 10, 1), CFrame.new(barsAt + Vector3.new(x, 5, 3)), BANANA)
	end
	for i = -8, 8, 2 do
		local bar = part(grove, "Bar", Vector3.new(6, 0.5, 0.5), CFrame.new(barsAt + Vector3.new(i, 10, 0)) * CFrame.Angles(0, math.rad(90), 0), CREAM)
		bar.Shape = Enum.PartType.Cylinder
	end

	-- mushrooms, banana crates and boulders scattered around the path
	for i = 1, 14 do
		local a = i / 14 * math.pi * 2 + rand() * 0.3
		local r = 34 + rand() * 40
		local at = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local kind = i % 3
		if kind == 0 then
			mushroom(grove, at, 1.5 + rand() * 2)
		elseif kind == 1 then
			local crate = part(grove, "BananaCrate", Vector3.new(4, 3, 4), CFrame.new(at + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, rand() * 3, 0), WOOD, Enum.Material.WoodPlanks)
			ball(grove, "Bananas", crate.Position + Vector3.new(0, 1.8, 0), 2.4, BANANA)
		else
			ball(grove, "Boulder", at + Vector3.new(0, 1, 0), 4 + rand() * 4, ROCK, Enum.Material.Slate)
		end
	end

	-- the rim: chunky rocks and an invisible wall so nobody wanders off the world
	for i = 1, 28 do
		local a = i / 28 * math.pi * 2
		local h = 12 + rand() * 12
		part(grove, "RimRock", Vector3.new(14 + rand() * 6, h, 10), CFrame.new(math.cos(a) * (RADIUS + 3), h / 2 - 1, math.sin(a) * (RADIUS + 3)) * CFrame.Angles(0, -a + rand() * 0.4, rand() * 0.2), ROCK, Enum.Material.Slate)
	end
	for i = 1, 24 do
		local a = i / 24 * math.pi * 2
		local wall = part(grove, "RimWall", Vector3.new(28, 80, 2), CFrame.new(math.cos(a) * (RADIUS + 9), 40, math.sin(a) * (RADIUS + 9)) * CFrame.Angles(0, -a + math.pi / 2, 0), ROCK)
		wall.Transparency = 1
	end

	dress(grove, th)
	grove.Parent = workspace
	return grove
end

return LobbyBuilder
