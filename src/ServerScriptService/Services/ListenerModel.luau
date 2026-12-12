--!strict
-- The Listener, built from parts. Kai, 2026-12-12: "the monster isn't scary... make it a scary looking monkey".
-- Original design (ART_DIRECTION): a tall, gaunt, hairless monkey that knuckle-walks on arms far too long for it.
-- It has no face: where a face should be, a cluster of old brass listening horns grows out of a smooth head.
-- Each horn's throat is lined with pale teeth and glows red when it hunts. The horns swivel toward what it hears.
-- To chase it rears up on its hind legs and reaches forward with both arms.
-- Greybox-level art; the real model comes with the Phase 3d art milestone.
local ListenerModel = {}

local SKIN = Color3.fromRGB(196, 186, 176) -- pallid, hairless
local SHADE = Color3.fromRGB(120, 104, 100) -- knuckles, joints, ribs
local ICHOR = Color3.fromRGB(16, 14, 18)
local BRASS = Color3.fromRGB(150, 112, 50)
local TOOTH = Color3.fromRGB(232, 226, 200)
local GLOW_IDLE = Color3.fromRGB(90, 20, 24)
local GLOW_HUNT = Color3.fromRGB(255, 40, 30)

-- Body-space joints (pivot on the floor, facing -Z)
local HIP = Vector3.new(0, 2.6, 1.6)
local SHOULDER = Vector3.new(1.5, 4.6, -0.6)
local HIP_JOINT = Vector3.new(0.9, 2.6, 1.8)
local FACE = Vector3.new(0, 5.0, -2.3)

-- kind: "body" (rigid with the upper body), "hips" (rigid with the pelvis), "arm"/"leg" (swing about `joint`),
-- "horn" (posed with the head aim)
type Piece = { part: BasePart, base: CFrame, kind: string, side: number, joint: Vector3 }
export type Rig = { model: Model, pieces: { Piece }, throats: { BasePart }, lights: { PointLight } }

local function part(parent: Instance, name: string, shape: Enum.PartType, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false -- hands and casts pass through it: it isn't something to climb
	p.CanTouch = false
	p.CastShadow = true
	p.Parent = parent
	return p
end

local SIDEWAYS = CFrame.Angles(0, 0, math.rad(90)) -- turns a cylinder's X axis to point down Y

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
	local pieces: { Piece } = {}
	local throats: { BasePart } = {}
	local lights: { PointLight } = {}
	local function add(p: BasePart, base: CFrame, kind: string, side: number?, joint: Vector3?)
		p.Reflectance = if p.Color == SKIN then 0.08 else p.Reflectance -- a faint wet sheen
		table.insert(pieces, { part = p, base = base, kind = kind, side = side or 0, joint = joint or Vector3.zero })
	end

	-- hunched torso: big chest, narrow waist, pelvis; ribs and spine knobs show through the skin
	add(part(m, "Chest", Enum.PartType.Ball, Vector3.one * 3.2, SKIN), CFrame.new(0, 4.3, -0.4), "body")
	add(part(m, "Waist", Enum.PartType.Ball, Vector3.one * 2.0, SKIN), CFrame.new(0, 3.6, 0.9), "body")
	add(part(m, "Pelvis", Enum.PartType.Ball, Vector3.one * 2.2, SKIN), CFrame.new(0, 2.7, 1.7), "hips")
	for i = 0, 3 do
		add(part(m, "Spine", Enum.PartType.Ball, Vector3.one * 0.55, SHADE), CFrame.new(0, 5.85 - i * 0.45, -0.6 + i * 0.75), "body")
	end
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			local rib = part(m, "Rib", Enum.PartType.Block, Vector3.new(0.12, 0.14, 1.9), SHADE)
			add(rib, CFrame.new(side * 1.5, 4.6 - i * 0.5, -0.3) * CFrame.Angles(0, 0, side * 0.25), "body")
		end
	end
	add(part(m, "Ichor", Enum.PartType.Ball, Vector3.new(1.1, 0.4, 1.4), ICHOR), CFrame.new(0.5, 5.7, 0.1), "body")

	-- smooth, faceless head hanging low in front of the shoulders
	add(part(m, "Neck", Enum.PartType.Ball, Vector3.one * 1.1, SKIN), CFrame.new(0, 5.0, -1.4), "body")
	add(part(m, "Head", Enum.PartType.Ball, Vector3.one * 1.9, SKIN), CFrame.new(0, 5.0, -1.8), "body")
	-- big round monkey ears so it reads as a monkey at a glance
	for _, side in { -1, 1 } do
		local ear = part(m, "Ear", Enum.PartType.Cylinder, Vector3.new(0.2, 1.1, 1.1), SKIN)
		add(ear, CFrame.new(side * 1.0, 5.3, -1.6) * CFrame.Angles(0, side * 0.3, 0), "body")
		local inner = part(m, "EarInner", Enum.PartType.Cylinder, Vector3.new(0.22, 0.7, 0.7), SHADE)
		add(inner, CFrame.new(side * 1.02, 5.3, -1.6) * CFrame.Angles(0, side * 0.3, 0), "body")
	end
	-- long thin tail curling up and over from the pelvis
	for i = 1, 7 do
		local a = i / 7 * math.pi * 1.1
		local r = 2.4
		local seg = part(m, "Tail", Enum.PartType.Ball, Vector3.one * (0.5 - i * 0.03), SKIN)
		add(seg, CFrame.new(0, 2.6 + math.sin(a) * r, 2.6 + (1 - math.cos(a)) * r * 0.6), "hips")
	end

	-- arms far too long: they reach the floor from high shoulders, with big knuckled hands
	for _, side in { -1, 1 } do
		local j = Vector3.new(side * SHOULDER.X, SHOULDER.Y, SHOULDER.Z)
		add(part(m, "UpperArm", Enum.PartType.Cylinder, Vector3.new(2.5, 0.6, 0.6), SKIN), CFrame.new(0, -1.25, 0) * SIDEWAYS, "arm", side, j)
		add(part(m, "Elbow", Enum.PartType.Ball, Vector3.one * 0.7, SHADE), CFrame.new(0, -2.5, 0), "arm", side, j)
		add(part(m, "Forearm", Enum.PartType.Cylinder, Vector3.new(1.9, 0.5, 0.5), SKIN), CFrame.new(0, -3.45, 0) * SIDEWAYS, "arm", side, j)
		add(part(m, "Hand", Enum.PartType.Block, Vector3.new(0.9, 0.5, 1.1), SHADE), CFrame.new(0, -4.5, -0.1), "arm", side, j)
		for f = -1, 1 do
			local finger = part(m, "Finger", Enum.PartType.Cylinder, Vector3.new(0.9, 0.18, 0.18), ICHOR)
			add(finger, CFrame.new(f * 0.28, -4.75, -0.7) * CFrame.Angles(0, math.rad(90), 0), "arm", side, j)
		end
	end
	-- short bent hind legs
	for _, side in { -1, 1 } do
		local j = Vector3.new(side * HIP_JOINT.X, HIP_JOINT.Y, HIP_JOINT.Z)
		add(part(m, "Thigh", Enum.PartType.Cylinder, Vector3.new(1.6, 0.6, 0.6), SKIN), CFrame.new(0, -0.8, 0) * SIDEWAYS, "leg", side, j)
		add(part(m, "Shin", Enum.PartType.Cylinder, Vector3.new(1.2, 0.45, 0.45), SKIN), CFrame.new(0, -1.9, 0.3) * SIDEWAYS, "leg", side, j)
		add(part(m, "Foot", Enum.PartType.Block, Vector3.new(0.7, 0.3, 1.2), SHADE), CFrame.new(0, -2.45, -0.1), "leg", side, j)
	end

	-- the "face": brass horns grow out where the face should be, throats lined with teeth (posed with the aim)
	add(part(m, "Hub", Enum.PartType.Ball, Vector3.one * 0.9, BRASS), CFrame.new(), "horn")
	local dirs = { { 0, 0.45, 1.2 }, { -0.75, 0, 1.0 }, { 0.75, 0, 1.0 }, { 0, -0.5, 0.9 } }
	for i, d in dirs do
		local tip = Vector3.new(d[1], d[2], -d[3]) * 1.5
		local pipe = part(m, "Pipe" .. i, Enum.PartType.Cylinder, Vector3.new(tip.Magnitude, 0.3, 0.3), BRASS)
		add(pipe, CFrame.lookAt(tip / 2, tip) * CFrame.Angles(0, math.rad(90), 0), "horn")
		local bellAt = CFrame.lookAt(tip, tip * 1.2)
		local bell = part(m, "Bell" .. i, Enum.PartType.Cylinder, Vector3.new(0.5, 1.3, 1.3), BRASS)
		bell.Material = Enum.Material.Metal
		add(bell, bellAt * CFrame.Angles(0, math.rad(90), 0), "horn")
		local throat = part(m, "Throat" .. i, Enum.PartType.Cylinder, Vector3.new(0.52, 0.8, 0.8), GLOW_IDLE)
		throat.Material = Enum.Material.Neon
		add(throat, bellAt * CFrame.Angles(0, math.rad(90), 0), "horn")
		table.insert(throats, throat)
		local light = Instance.new("PointLight")
		light.Color = GLOW_HUNT
		light.Range = 7
		light.Brightness = 0
		light.Parent = throat
		table.insert(lights, light)
		for t = 0, 5 do
			local a = t / 6 * math.pi * 2
			local tooth = part(m, "Tooth", Enum.PartType.Wedge, Vector3.new(0.12, 0.3, 0.18), TOOTH)
			add(tooth, bellAt * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.52, -0.18) * CFrame.Angles(math.rad(180), 0, 0), "horn")
		end
	end

	m.WorldPivot = CFrame.new(at)
	m.Parent = folder
	return { model = m, pieces = pieces, throats = throats, lights = lights }
end

-- Place the body (pivot on the floor, facing `facing`), animate it for its state (`state` is the brain's state
-- name; `t` is time in seconds), and swivel the horns toward `lookAt` (if any).
-- Patrol: slow knuckle-walk. Investigate/Search: freezes, horns twitch. Chase: rears up on its hind legs, arms
-- reaching and clawing, throats glow red. Recover: slumps.
function ListenerModel.pose(rig: Rig, at: Vector3, facing: Vector3, lookAt: Vector3?, state: string?, t: number)
	local flat = Vector3.new(facing.X, 0, facing.Z)
	local body = if flat.Magnitude > 1e-3 then CFrame.lookAt(at, at + flat) else CFrame.new(at) * rig.model:GetPivot().Rotation
	rig.model.WorldPivot = body
	local chase = state == "Chase"
	local listen = state == "Investigate" or state == "Search"
	local sag = state == "Recover"
	local rate = if chase then 14 elseif listen then 0 else 5
	local stride = math.sin(t * rate)
	local bob = math.abs(stride) * (if chase then 0.25 else 0.15) - (if sag then 0.5 else 0)
	local rear = if chase then 0.75 else 0 -- upper body pitches up about the hips
	local hips = body * CFrame.new(0, bob, 0)
	local upper = hips * CFrame.new(HIP) * CFrame.Angles(rear, 0, 0) * CFrame.new(-HIP)
	if sag then
		upper = hips * CFrame.new(HIP) * CFrame.Angles(-0.25, 0, 0) * CFrame.new(-HIP)
	end

	-- horns: aim at the sound; when listening, snap in small twitches (held for 0.15 s at a time)
	local face = upper * CFrame.new(FACE)
	local aim = if lookAt and (lookAt - face.Position).Magnitude > 0.5
		then CFrame.lookAt(face.Position, lookAt)
		else face
	if listen then
		local step = math.floor(t / 0.15)
		aim *= CFrame.Angles(math.noise(step, 1.7) * 0.7, math.noise(step, 9.3) * 0.7, 0)
	elseif chase then
		aim *= CFrame.Angles(math.sin(t * 31) * 0.05, math.sin(t * 27) * 0.05, 0)
	end

	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	for _, p in rig.pieces do
		local cf: CFrame
		if p.kind == "horn" then
			cf = aim * p.base
		elseif p.kind == "arm" then
			-- knuckle-walk: arms swing in turn; chasing, they reach forward and claw (and undo the body's rear-up)
			local swing = if chase
				then 1.3 - rear + math.sin(t * 16 + p.side) * 0.5
				else stride * p.side * 0.45
			cf = upper * CFrame.new(p.joint) * CFrame.Angles(swing, 0, p.side * 0.12) * p.base
		elseif p.kind == "leg" then
			local swing = -stride * p.side * (if chase then 0.7 else 0.35)
			cf = hips * CFrame.new(p.joint) * CFrame.Angles(swing, 0, 0) * p.base
		elseif p.kind == "hips" then
			cf = hips * p.base
		else
			cf = upper * p.base
		end
		table.insert(parts, p.part)
		table.insert(cframes, cf)
	end
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)

	local glow = if chase then 0.6 + 0.4 * math.sin(t * 14) elseif listen then 0.25 else 0
	for i, th in rig.throats do
		th.Color = GLOW_IDLE:Lerp(GLOW_HUNT, glow)
		rig.lights[i].Brightness = glow * 3
	end
end

return ListenerModel
