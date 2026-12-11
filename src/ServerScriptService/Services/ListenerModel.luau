--!strict
-- The Listener, built from parts (original design, ART_DIRECTION): a low, glossy slug body carrying a cluster
-- of old brass listening horns on a stalk. The horns swivel toward what it hears. Not ape-like, no face.
-- Greybox-level art; the real model comes with the Phase 3d art milestone.
local ListenerModel = {}

local SKIN = Color3.fromRGB(146, 160, 128)
local BELLY = Color3.fromRGB(196, 186, 150)
local BRASS = Color3.fromRGB(184, 141, 62)
local DARK = Color3.fromRGB(60, 44, 30)

export type Rig = { model: Model, horns: Model, stalkTop: Vector3 } -- stalkTop is relative to the model pivot

local function part(parent: Instance, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false -- hands and casts pass through it: it isn't something to climb
	p.CanTouch = false
	p.CastShadow = true
	p.Parent = parent
	return p
end

-- Built facing -Z with its pivot on the floor at `at`.
function ListenerModel.build(at: Vector3): Rig
	local folder = workspace:FindFirstChild("Monsters")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Monsters"
		folder.Parent = workspace
	end
	local m = Instance.new("Model")
	m.Name = "Listener"
	local base = CFrame.new(at)
	-- slug body: overlapping balls, tapering toward the tail (+Z)
	local segments = { { 0, 2.6 }, { 1.6, 2.4 }, { 3.0, 2.0 }, { 4.2, 1.5 }, { 5.1, 1.0 } }
	for i, s in segments do
		local d = s[2]
		part(m, "Body" .. i, Enum.PartType.Ball, Vector3.new(d, d, d), base * CFrame.new(0, d / 2 - 0.1, s[1]), SKIN)
	end
	part(m, "Belly", Enum.PartType.Block, Vector3.new(2.2, 0.3, 5.2), base * CFrame.new(0, 0.15, 2.2), BELLY)
	local stalkTop = Vector3.new(0, 4.2, 0.6)
	part(
		m,
		"Stalk",
		Enum.PartType.Cylinder,
		Vector3.new(2.2, 0.45, 0.45),
		base * CFrame.new(0, 3.1, 0.6) * CFrame.Angles(0, 0, math.rad(90)),
		DARK
	)
	-- horn cluster: brass pipes ending in flared bells, all pointing forward (-Z) from the stalk top
	local horns = Instance.new("Model")
	horns.Name = "Horns"
	local top = base * CFrame.new(stalkTop)
	part(horns, "Hub", Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), top, BRASS)
	local dirs = { { 0, 0.35, 1.2 }, { -0.7, -0.1, 1.0 }, { 0.7, -0.1, 1.0 }, { 0, -0.5, 0.9 } }
	for i, d in dirs do
		local tip = Vector3.new(d[1], d[2], -d[3]) * 1.3
		local mid = top * CFrame.new(tip / 2)
		local look = CFrame.lookAt(mid.Position, (top * CFrame.new(tip)).Position)
		local len = tip.Magnitude
		part(horns, "Pipe" .. i, Enum.PartType.Cylinder, Vector3.new(len, 0.22, 0.22), look * CFrame.Angles(0, math.rad(90), 0), BRASS)
		local bellAt = CFrame.lookAt((top * CFrame.new(tip)).Position, (top * CFrame.new(tip * 1.2)).Position)
		part(horns, "Bell" .. i, Enum.PartType.Cylinder, Vector3.new(0.35, 0.9, 0.9), bellAt * CFrame.Angles(0, math.rad(90), 0), BRASS)
		part(horns, "Throat" .. i, Enum.PartType.Cylinder, Vector3.new(0.37, 0.5, 0.5), bellAt * CFrame.Angles(0, math.rad(90), 0), DARK)
	end
	horns.PrimaryPart = horns:FindFirstChild("Hub") :: BasePart
	horns.Parent = m
	m.PrimaryPart = m:FindFirstChild("Body1") :: BasePart
	m.WorldPivot = base
	m.Parent = folder
	return { model = m, horns = horns, stalkTop = stalkTop }
end

-- Place the body (pivot on the floor, facing `facing`) and swivel the horns toward `lookAt` (if any).
function ListenerModel.pose(rig: Rig, at: Vector3, facing: Vector3, lookAt: Vector3?)
	local flat = Vector3.new(facing.X, 0, facing.Z)
	local body = if flat.Magnitude > 1e-3 then CFrame.lookAt(at, at + flat) else CFrame.new(at) * rig.model:GetPivot().Rotation
	rig.model:PivotTo(body)
	local top = body * CFrame.new(rig.stalkTop)
	local aim = if lookAt and (lookAt - top.Position).Magnitude > 0.5
		then CFrame.lookAt(top.Position, lookAt)
		else top
	rig.horns:PivotTo(aim)
end

return ListenerModel
