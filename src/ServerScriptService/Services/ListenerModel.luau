--!strict
-- The Listener, built from parts. Kai, 2026-12-12: "the monster isn't scary... make it a scary looking monkey".
-- Original design (ART_DIRECTION): a tall, gaunt, hairless monkey that knuckle-walks on arms far too long for it.
-- Monkey face (Kai): long muzzle, deep black eye sockets with pinprick pupils, a gaping mouth of jagged teeth.
-- A cluster of old brass listening horns grows out of the top of its head, throats lined with teeth; pupils and
-- throats glow red when it hunts. The whole head turns toward what it hears.
-- To chase it rears up on its hind legs and reaches forward with both arms.
-- Kai, 2026-12-14: "make the monster more scary": 35% bigger, big glowing red eyes that light its face, a wide
-- maw with long fangs that gapes open in a chase, long hooked claws, mangy fur clumps, scars and stuffing poking
-- from a torn shoulder (gore option A: cartoon), jerky head twitches and heavy breathing.
-- Greybox-level art; the real model comes with the Phase 3d art milestone.
local ListenerModel = {}

local SKIN = Color3.fromRGB(196, 186, 176) -- pallid, hairless
local MUZZLE = Color3.fromRGB(150, 128, 122) -- darker, leathery
local SHADE = Color3.fromRGB(120, 104, 100) -- knuckles, joints, ribs
local ICHOR = Color3.fromRGB(16, 14, 18)
local BRASS = Color3.fromRGB(150, 112, 50)
local TOOTH = Color3.fromRGB(232, 226, 200)
local GLOW_IDLE = Color3.fromRGB(150, 20, 24) -- the eyes always smoulder
local GLOW_HUNT = Color3.fromRGB(255, 40, 30)
local FUR = Color3.fromRGB(70, 62, 60) -- mangy clumps
local STUFFING = Color3.fromRGB(250, 244, 226)
local SCALE = 1.35 -- everything below is drawn at this size

-- Body-space joints (pivot on the floor, facing -Z)
local HIP = Vector3.new(0, 2.6, 1.6) * SCALE
local SHOULDER = Vector3.new(1.5, 4.6, -0.6) * SCALE
local HIP_JOINT = Vector3.new(0.9, 2.6, 1.8) * SCALE
local HEAD = Vector3.new(0, 5.0, -1.8) * SCALE

-- kind: "body" (rigid with the upper body), "hips" (rigid with the pelvis), "arm"/"leg" (swing about `joint`),
-- "horn" (posed with the head aim)
type Piece = { part: BasePart, base: CFrame, kind: string, side: number, joint: Vector3 }
export type Rig = { model: Model, pieces: { Piece }, throats: { BasePart }, lights: { PointLight }, eyeLight: PointLight? }

local function part(parent: Instance, name: string, shape: Enum.PartType, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size * SCALE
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
		local scaled = CFrame.new(base.Position * SCALE) * base.Rotation
		table.insert(pieces, { part = p, base = scaled, kind = kind, side = side or 0, joint = joint or Vector3.zero })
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
	for i = 0, 2 do
		local scar = part(m, "Scar", Enum.PartType.Block, Vector3.new(1.4, 0.08, 0.08), ICHOR)
		add(scar, CFrame.new(-0.3, 4.6 - i * 0.35, -1.95) * CFrame.Angles(0, 0, 0.5), "body")
	end
	for i = 0, 3 do
		add(part(m, "Stuffing", Enum.PartType.Ball, Vector3.one * (0.35 + i * 0.05), STUFFING), CFrame.new(-1.3 + i * 0.12, 5.4 + (i % 2) * 0.2, -0.9 + i * 0.1), "body")
	end
	for k = 0, 3 do
		add(part(m, "Fur", Enum.PartType.Ball, Vector3.new(1.0, 0.6, 1.1), FUR), CFrame.new((k % 2) * 0.6 - 0.3, 5.4 - k * 0.45, 0.2 + k * 0.6), "body")
	end

	-- a monkey head hanging low in front of the shoulders; it turns toward what it hears (posed with the aim)
	add(part(m, "Neck", Enum.PartType.Ball, Vector3.one * 1.1, SKIN), CFrame.new(0, 5.0, -1.4), "body")
	add(part(m, "Head", Enum.PartType.Ball, Vector3.one * 1.9, SKIN), CFrame.new(), "horn")
	add(part(m, "Brow", Enum.PartType.Block, Vector3.new(1.6, 0.35, 0.5), SHADE), CFrame.new(0, 0.38, -0.72) * CFrame.Angles(-0.2, 0, 0), "horn")
	add(part(m, "Muzzle", Enum.PartType.Ball, Vector3.one * 1.3, MUZZLE), CFrame.new(0, -0.4, -0.72), "horn")
	for _, side in { -1, 1 } do
		-- deep black eye sockets with tiny glowing pupils
		add(part(m, "Socket", Enum.PartType.Ball, Vector3.one * 0.55, ICHOR), CFrame.new(side * 0.4, 0.12, -0.72), "horn")
		local pupil = part(m, "Pupil", Enum.PartType.Ball, Vector3.one * 0.3, GLOW_IDLE)
		pupil.Material = Enum.Material.Neon
		add(pupil, CFrame.new(side * 0.4, 0.12, -0.92), "horn")
		table.insert(throats, pupil)
		add(part(m, "Nostril", Enum.PartType.Ball, Vector3.one * 0.14, ICHOR), CFrame.new(side * 0.14, -0.2, -1.33), "horn")
		-- big round monkey ears
		local ear = part(m, "Ear", Enum.PartType.Cylinder, Vector3.new(0.2, 1.1, 1.1), SKIN)
		add(ear, CFrame.new(side * 1.0, 0.3, 0.2) * CFrame.Angles(0, side * 0.3, 0), "horn")
		local inner = part(m, "EarInner", Enum.PartType.Cylinder, Vector3.new(0.22, 0.7, 0.7), SHADE)
		add(inner, CFrame.new(side * 1.02, 0.3, 0.2) * CFrame.Angles(0, side * 0.3, 0), "horn")
	end
	-- gaping mouth full of jagged teeth; the lower jaw drops open when it chases
	add(part(m, "Mouth", Enum.PartType.Block, Vector3.new(1.3, 0.55, 0.35), ICHOR), CFrame.new(0, -0.68, -1.2), "horn")
	for _, side in { -1, 1 } do
		-- long fangs, and black ichor drool hanging from the jaw
		local fang = part(m, "Fang", Enum.PartType.Wedge, Vector3.new(0.14, 0.6, 0.16), TOOTH)
		add(fang, CFrame.new(side * 0.5, -0.78, -1.36) * CFrame.Angles(math.rad(180), 0, 0), "horn")
		local drool = part(m, "Drool", Enum.PartType.Cylinder, Vector3.new(0.9 + side * 0.25, 0.08, 0.08), ICHOR)
		drool.Reflectance = 0.3
		add(drool, CFrame.new(side * 0.3, -1.5, -1.3) * SIDEWAYS, "jaw")
	end
	add(part(m, "Jaw", Enum.PartType.Block, Vector3.new(1.0, 0.22, 0.75), MUZZLE), CFrame.new(0, -0.98, -1.0), "jaw")
	for k = -4, 4 do
		local x = k * 0.13
		local up = part(m, "Tooth", Enum.PartType.Wedge, Vector3.new(0.1, 0.26, 0.12), TOOTH)
		add(up, CFrame.new(x, -0.55, -1.34) * CFrame.Angles(math.rad(180), 0, 0), "horn")
		local low = part(m, "Tooth", Enum.PartType.Wedge, Vector3.new(0.1, 0.22, 0.12), TOOTH)
		add(low, CFrame.new(x, -0.82, -1.34), "jaw")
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
			-- long hooked black claws
			local claw = part(m, "Claw", Enum.PartType.Wedge, Vector3.new(0.14, 0.3, 1.5), ICHOR)
			add(claw, CFrame.new(f * 0.3, -4.75, -1.0) * CFrame.Angles(math.rad(-12), 0, 0), "arm", side, j)
			local tip = part(m, "ClawTip", Enum.PartType.Wedge, Vector3.new(0.12, 0.5, 0.25), ICHOR)
			add(tip, CFrame.new(f * 0.3, -4.95, -1.75) * CFrame.Angles(math.rad(180), 0, 0), "arm", side, j)
		end
		-- mangy fur on the shoulders
		for k = 0, 2 do
			add(part(m, "Fur", Enum.PartType.Ball, Vector3.new(0.9, 0.7, 0.9), FUR), CFrame.new(side * 1.5 + side * k * 0.15, 4.9 - k * 0.35, -0.5 + k * 0.4), "body")
		end
	end
	-- short bent hind legs
	for _, side in { -1, 1 } do
		local j = Vector3.new(side * HIP_JOINT.X, HIP_JOINT.Y, HIP_JOINT.Z)
		add(part(m, "Thigh", Enum.PartType.Cylinder, Vector3.new(1.6, 0.6, 0.6), SKIN), CFrame.new(0, -0.8, 0) * SIDEWAYS, "leg", side, j)
		add(part(m, "Shin", Enum.PartType.Cylinder, Vector3.new(1.2, 0.45, 0.45), SKIN), CFrame.new(0, -1.9, 0.3) * SIDEWAYS, "leg", side, j)
		add(part(m, "Foot", Enum.PartType.Block, Vector3.new(0.7, 0.3, 1.2), SHADE), CFrame.new(0, -2.45, -0.1), "leg", side, j)
	end

	-- brass listening horns grow out of the top of its head, throats lined with teeth (posed with the aim)
	local crown = CFrame.new(0, 0.95, 0.25) * CFrame.Angles(0.6, 0, 0)
	local function addHorn(p: BasePart, cf: CFrame)
		add(p, crown * cf, "horn")
	end
	addHorn(part(m, "Hub", Enum.PartType.Ball, Vector3.one * 0.7, BRASS), CFrame.new())
	local dirs = { { 0, 0.45, 1.2 }, { -0.75, 0, 1.0 }, { 0.75, 0, 1.0 }, { 0, -0.5, 0.9 } }
	for i, d in dirs do
		local tip = Vector3.new(d[1], d[2], -d[3]) * 1.0
		local pipe = part(m, "Pipe" .. i, Enum.PartType.Cylinder, Vector3.new(tip.Magnitude, 0.22, 0.22), BRASS)
		addHorn(pipe, CFrame.lookAt(tip / 2, tip) * CFrame.Angles(0, math.rad(90), 0))
		local bellAt = CFrame.lookAt(tip, tip * 1.2)
		local bell = part(m, "Bell" .. i, Enum.PartType.Cylinder, Vector3.new(0.4, 0.9, 0.9), BRASS)
		bell.Material = Enum.Material.Metal
		addHorn(bell, bellAt * CFrame.Angles(0, math.rad(90), 0))
		local throat = part(m, "Throat" .. i, Enum.PartType.Cylinder, Vector3.new(0.42, 0.55, 0.55), GLOW_IDLE)
		throat.Material = Enum.Material.Neon
		addHorn(throat, bellAt * CFrame.Angles(0, math.rad(90), 0))
		table.insert(throats, throat)
		local light = Instance.new("PointLight")
		light.Color = GLOW_HUNT
		light.Range = 7
		light.Brightness = 0
		light.Parent = throat
		table.insert(lights, light)
		for t = 0, 5 do
			local a = t / 6 * math.pi * 2
			local tooth = part(m, "Tooth", Enum.PartType.Wedge, Vector3.new(0.08, 0.2, 0.12), TOOTH)
			addHorn(tooth, bellAt * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.36, -0.12) * CFrame.Angles(math.rad(180), 0, 0))
		end
	end

	-- a red glow from the eyes lights up its face
	local eyeLight = Instance.new("PointLight")
	eyeLight.Color = GLOW_HUNT
	eyeLight.Range = 9
	eyeLight.Brightness = 1.2
	eyeLight.Parent = throats[1]

	m.WorldPivot = CFrame.new(at)
	m.Parent = folder
	return { model = m, pieces = pieces, throats = throats, lights = lights, eyeLight = eyeLight }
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
	local bob = (math.abs(stride) * (if chase then 0.25 else 0.15) - (if sag then 0.5 else 0)) * SCALE
	local rear = if chase then 0.75 else 0 -- upper body pitches up about the hips
	local hips = body * CFrame.new(0, bob, 0)
	local upper = hips * CFrame.new(HIP) * CFrame.Angles(rear, 0, 0) * CFrame.new(-HIP)
	if sag then
		upper = hips * CFrame.new(HIP) * CFrame.Angles(-0.25, 0, 0) * CFrame.new(-HIP)
	end

	-- horns: aim at the sound; when listening, snap in small twitches (held for 0.15 s at a time)
	local face = upper * CFrame.new(HEAD)
	local aim = if lookAt and (lookAt - face.Position).Magnitude > 0.5
		then CFrame.lookAt(face.Position, lookAt)
		else face
	if listen then
		local step = math.floor(t / 0.15)
		aim *= CFrame.Angles(math.noise(step, 1.7) * 0.7, math.noise(step, 9.3) * 0.7, 0)
	elseif chase then
		aim *= CFrame.Angles(math.sin(t * 31) * 0.05, math.sin(t * 27) * 0.05, math.sin(t * 3) * 0.25) -- head cocked
	else
		-- every second or so the head jerks to a new angle and holds it: wrong, twitchy
		local step = math.floor(t / 1.1)
		local jerk = math.clamp((t % 1.1) / 0.06, 0, 1)
		aim *= CFrame.Angles(math.noise(step, 4.1) * 0.5 * jerk, math.noise(step, 7.7) * 0.6 * jerk, math.noise(step, 2.3) * 0.5 * jerk)
	end
	-- heavy breathing: the chest heaves
	local breathe = 1 + math.sin(t * (if chase then 9 else 2.2)) * 0.04

	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	for _, p in rig.pieces do
		local cf: CFrame
		if p.kind == "horn" then
			cf = aim * p.base
		elseif p.kind == "jaw" then
			-- the jaw hangs slack; in a chase it gapes and snaps
			local drop = if chase then 0.55 + 0.25 * math.sin(t * 20) else 0.12 + 0.05 * math.sin(t * 2.2)
			cf = aim * CFrame.new(0, -drop * SCALE, 0) * CFrame.Angles(drop * 0.4, 0, 0) * p.base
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
			cf = upper * CFrame.new(p.base.Position * breathe) * p.base.Rotation
		end
		table.insert(parts, p.part)
		table.insert(cframes, cf)
	end
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)

	local glow = if chase then 0.6 + 0.4 * math.sin(t * 14) elseif listen then 0.25 else 0
	for _, th in rig.throats do
		th.Color = GLOW_IDLE:Lerp(GLOW_HUNT, glow)
	end
	for _, l in rig.lights do
		l.Brightness = glow * 3
	end
	if rig.eyeLight then
		rig.eyeLight.Brightness = 1.2 + glow * 2
	end
end

return ListenerModel
