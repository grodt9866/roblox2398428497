--!strict
-- Part-built monkey (proportions from docs/concepts/look-samples.html monkey()).
-- The root sphere is the physics body; body and head are welded to it; hands are separate
-- assemblies the client drives with AlignPosition; arm segments are anchored visuals that
-- every client poses locally (ArmVisuals).
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")

local Movement = require(script.Parent.Parent.Config.Movement)

local MonkeyRig = {}

local DARK = Color3.fromRGB(43, 29, 22)
local WHITE = Color3.fromRGB(250, 247, 240)
local ROOT_Y = Movement.bodyRadius -- sample monkey's feet are at y=0; our root centre sits bodyRadius up

local groupsReady = false
function MonkeyRig.setupCollisionGroups()
	if groupsReady then
		return
	end
	groupsReady = true
	if RunService:IsClient() then
		return -- the shop builds preview monkeys on the client; the groups are the server's job
	end
	PhysicsService:RegisterCollisionGroup("MonkeyBody")
	PhysicsService:RegisterCollisionGroup("Hands")
	PhysicsService:CollisionGroupSetCollidable("Hands", "MonkeyBody", false)
	PhysicsService:CollisionGroupSetCollidable("Hands", "Hands", false)
end

local function ball(name: string, diameter: Vector3 | number, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = if typeof(diameter) == "number" then Vector3.new(diameter, diameter, diameter) else diameter
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	return p
end

-- A decorative part welded to `to`, placed at `offset` (sample-monkey coordinates, feet at y=0).
local function attach(model: Model, to: BasePart, p: BasePart, offset: Vector3)
	p.CFrame = to.CFrame * CFrame.new(offset - Vector3.new(0, ROOT_Y, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = to
	weld.Part1 = p
	weld.Parent = p
	p.Parent = model
end

local function segment(name: string, radius: number, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder -- cylinder axis is X; ArmVisuals orients it
	p.Size = Vector3.new(0.62, radius * 2, radius * 2)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

function MonkeyRig.build(fur: Color3, face: Color3): Model
	MonkeyRig.setupCollisionGroups()
	local model = Instance.new("Model")
	model.Name = "Monkey"

	local root = ball("HumanoidRootPart", Movement.bodyRadius * 2, fur)
	root.Transparency = 1
	root.CanCollide = true
	root.CanQuery = false
	root.Massless = false
	root.CollisionGroup = "MonkeyBody"
	root.CFrame = CFrame.new(0, ROOT_Y, 0)
	root.Parent = model
	model.PrimaryPart = root

	attach(model, root, ball("Body", Vector3.new(1.1, 1.155, 0.99), fur), Vector3.new(0, 0.78, 0))
	attach(model, root, ball("Belly", Vector3.new(0.76, 0.72, 0.46), face), Vector3.new(0, 0.82, -0.24)) -- front is -Z

	local head = ball("Head", 1.24, fur)
	attach(model, root, head, Vector3.new(0, 1.62, 0))
	local function onHead(name: string, size: Vector3 | number, color: Color3, rel: Vector3)
		-- Sample faces +Z; Roblox characters face -Z, so mirror Z.
		attach(model, head, ball(name, size, color), Vector3.new(rel.X, rel.Y + ROOT_Y, -rel.Z))
	end
	onHead("Mask", Vector3.new(1.05, 0.8, 0.85), face, Vector3.new(0, 0.06, 0.2))
	onHead("Muzzle", Vector3.new(0.75, 0.51, 0.48), face, Vector3.new(0, -0.2, 0.46))
	local pupils = Instance.new("Folder")
	pupils.Name = "Pupils"
	pupils.Parent = model
	for _, s in { -1, 1 } do
		local side = if s < 0 then "L" else "R"
		onHead("Ear" .. side, Vector3.new(0.2, 0.4, 0.4), fur, Vector3.new(s * 0.6, 0.08, 0))
		onHead("Eye" .. side, Vector3.new(0.3, 0.3, 0.21), WHITE, Vector3.new(s * 0.2, 0.12, 0.5))
		local pupil = ball("Pupil" .. side, 0.14, DARK)
		attach(model, head, pupil, Vector3.new(s * 0.2, 0.12 + ROOT_Y, -0.61))
		pupil.Parent = pupils
	end

	for _, side in { "L", "R" } do
		local hand = ball("Hand" .. side, Movement.handRadius * 2, face)
		-- Visual only: grabbing is detected by casts in LocomotionCore. A solid hand pressed onto the
		-- ground made Roblox physics fight the hand drive, so the hand jittered when grabbing.
		hand.CanCollide = false
		hand.CanTouch = false
		hand.Massless = true
		hand.CollisionGroup = "Hands"
		local shoulder = if side == "L" then Movement.shoulderOffsetL else Movement.shoulderOffsetR
		hand.CFrame = root.CFrame * CFrame.new(shoulder + Vector3.new(0, -0.9, -0.3))
		local att = Instance.new("Attachment")
		att.Name = "Grip"
		att.Parent = hand
		local align = Instance.new("AlignPosition")
		align.Name = "Drive"
		align.Mode = Enum.PositionAlignmentMode.OneAttachment
		align.Attachment0 = att
		align.RigidityEnabled = true
		align.Position = hand.Position
		align.Parent = hand
		hand.Parent = model

		local arm = Instance.new("Folder")
		arm.Name = "Arm" .. side
		segment("Upper", 0.13, fur).Parent = arm
		segment("Lower", 0.11, fur).Parent = arm
		local elbow = ball("Elbow", 0.24, fur)
		elbow.Anchored = true
		elbow.Parent = arm
		arm.Parent = model
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.HipHeight = 0
	humanoid.Parent = model

	return model
end

return MonkeyRig
