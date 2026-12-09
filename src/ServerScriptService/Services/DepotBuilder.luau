--!strict
-- The Depot greybox (MapConfig Config/Maps/Depot), built in code from room kits. Bright and friendly:
-- warm floors, pale walls, big high windows. No imported assets.
local DepotBuilder = {}

local FLOOR = Color3.fromRGB(226, 214, 190)
local WALL = Color3.fromRGB(245, 238, 225)
local SHELF = Color3.fromRGB(120, 170, 210)
local CRATE = Color3.fromRGB(214, 160, 96)
local WINDOW = Color3.fromRGB(190, 230, 255)
local SIGN = Color3.fromRGB(240, 196, 120)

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

function DepotBuilder.build(map: any, variantId: string, origin: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "Depot"
	local o = CFrame.new(origin)
	part(m, "Floor", Vector3.new(map.size.X, 1, map.size.Z), o * CFrame.new(0, -0.5, 0), FLOOR)
	local hx, hz, h = map.size.X / 2, map.size.Z / 2, 8
	part(m, "EdgeN", Vector3.new(map.size.X, h, 1), o * CFrame.new(0, h / 2, -hz), WALL)
	part(m, "EdgeS", Vector3.new(map.size.X, h, 1), o * CFrame.new(0, h / 2, hz), WALL)
	part(m, "EdgeW", Vector3.new(1, h, map.size.Z), o * CFrame.new(-hx, h / 2, 0), WALL)
	part(m, "EdgeE", Vector3.new(1, h, map.size.Z), o * CFrame.new(hx, h / 2, 0), WALL)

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

	m.Parent = workspace
	return m
end

return DepotBuilder
