--!strict
-- Builds a Hunt arena (Config/Arenas) from blocks: floor, boundary walls, then the layout. Bright and friendly.
local Arenas = require(game:GetService("ReplicatedStorage").Shared.Config.Arenas)

local ArenaBuilder = {}

local MATERIALS = {
	Glass = Enum.Material.Glass,
	Grass = Enum.Material.Grass,
	Metal = Enum.Material.Metal,
	Wood = Enum.Material.WoodPlanks,
}
local SHAPES = { Block = Enum.PartType.Block, Wedge = Enum.PartType.Wedge, Cylinder = Enum.PartType.Cylinder }

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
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

function ArenaBuilder.build(id: string, origin: Vector3): Model
	local a = Arenas.byId[id]
	assert(a, "unknown arena " .. id)
	local m = Instance.new("Model")
	m.Name = "Arena_" .. id
	local o = CFrame.new(origin)
	local sx, sy, sz = a.size.X, a.size.Y, a.size.Z
	part(m, Vector3.new(sx, 1, sz), o * CFrame.new(0, -0.5, 0), rgb(a.floorColor))
	local wallMat = if a.wallMaterial then MATERIALS[a.wallMaterial] else nil
	for _, w in {
		{ Vector3.new(sx, sy, 1), Vector3.new(0, sy / 2, -sz / 2) },
		{ Vector3.new(sx, sy, 1), Vector3.new(0, sy / 2, sz / 2) },
		{ Vector3.new(1, sy, sz), Vector3.new(-sx / 2, sy / 2, 0) },
		{ Vector3.new(1, sy, sz), Vector3.new(sx / 2, sy / 2, 0) },
	} do
		local wall = part(m, w[1], o * CFrame.new(w[2]), rgb(a.wallColor), wallMat)
		if a.wallMaterial == "Glass" then
			wall.Transparency = 0.5
		end
	end
	for _, b in a.blocks do
		local shape = SHAPES[b.shape or "Block"] or Enum.PartType.Block
		local size = Vector3.new(b.size[1], b.size[2], b.size[3])
		local cf = o * CFrame.new(b.at[1], b.at[2], b.at[3]) * CFrame.Angles(0, math.rad(b.turn or 0), 0)
		local p: Part
		if shape == Enum.PartType.Cylinder then
			-- upright cylinder: Roblox cylinders run along X, so lay the X axis vertical
			p = part(m, Vector3.new(size.Y, size.X, size.Z), cf * CFrame.Angles(0, 0, math.rad(90)), rgb(b.color))
			p.Shape = Enum.PartType.Cylinder
		elseif shape == Enum.PartType.Wedge then
			local w = Instance.new("WedgePart")
			w.Anchored = true
			w.Size = size
			w.CFrame = cf
			w.Color = rgb(b.color)
			w.Material = Enum.Material.SmoothPlastic
			w.Parent = m
			continue
		else
			p = part(m, size, cf, rgb(b.color))
		end
		if b.material and MATERIALS[b.material] then
			p.Material = MATERIALS[b.material]
		end
		if b.alpha then
			p.Transparency = b.alpha
		end
	end
	m.Parent = workspace
	return m
end

return ArenaBuilder
