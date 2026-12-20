--!strict
-- The monkey monster, built from parts (used by the Hunt monster and the Salvage Listener).
-- Kai, 2026-12-14, from his reference picture ("monster like this"): a hulking charcoal-black ape that crawls low
-- on enormous long arms, huge long-fingered hands splayed on the floor, a small head slung between massive
-- shoulders, a pale bone-coloured face with glowing white eyes and a huge, too-wide grin of flat teeth that
-- gapes open when it chases. Rough stone-like skin. No horns. Original build in code (no imported assets).
-- To chase it lunges forward on its arms; the grin opens and the eyes flare.
local ListenerModel = {}

local HIDE = Color3.fromRGB(46, 43, 41) -- charcoal-black, rough
local HIDE_DARK = Color3.fromRGB(32, 30, 29)
local BONE = Color3.fromRGB(196, 186, 166) -- the face
local BONE_DARK = Color3.fromRGB(150, 140, 122)
local HOLLOW = Color3.fromRGB(12, 11, 12) -- eye sockets, mouth
local TOOTH = Color3.fromRGB(236, 230, 212)
local GLOW_HUNT = Color3.fromRGB(255, 255, 255)
local SCALE = 1.35
-- this build's colours (a monster skin from Config/MonsterGear can change them)
local hide, hideDark, bone, boneDark = HIDE, HIDE_DARK, BONE, BONE_DARK
local METAL = Color3.fromRGB(120, 118, 122)
local BRASS = Color3.fromRGB(176, 136, 60)
local WOOD = Color3.fromRGB(110, 74, 44)
local RED = Color3.fromRGB(200, 40, 40)
local DROOL = Color3.fromRGB(150, 230, 120)
export type Look = { hide: { number }?, bone: { number }?, glow: { number }?, weapon: string? } -- everything below is drawn at this size

-- Body-space joints (pivot on the floor, facing -Z)
local HIP = Vector3.new(0, 2.6, 1.8) * SCALE
local SHOULDER = Vector3.new(2.1, 5.3, -0.7) * SCALE
local HIP_JOINT = Vector3.new(1.1, 2.6, 2.0) * SCALE
local HEAD = Vector3.new(0, 5.05, -2.15) * SCALE -- sunk low between the shoulders (Kai's cover image)

-- kind: "body" (rigid with the upper body), "hips" (rigid with the pelvis), "arm"/"leg" (swing about `joint`),
-- "horn" (the head: posed with the head aim), "jaw" (the chin and lower teeth: drop open in a chase)
type Piece = { part: BasePart, base: CFrame, kind: string, side: number, joint: Vector3 }
export type Rig = { model: Model, pieces: { Piece }, throats: { BasePart }, lights: { PointLight }, eyeLight: PointLight?, glowIdle: Color3, glowHunt: Color3 }

local function part(parent: Instance, name: string, shape: Enum.PartType, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size * SCALE
	p.Color = color
	p.Material = if color == hide or color == hideDark then Enum.Material.Slate
		elseif color == METAL then Enum.Material.Metal
		else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false -- hands and casts pass through it: it isn't something to climb
	p.CanTouch = false
	p.CastShadow = true
	p.Parent = parent
	return p
end

local SIDEWAYS = CFrame.Angles(0, 0, math.rad(90)) -- turns a cylinder's X axis to point down Y
local FORWARD = CFrame.Angles(0, math.rad(90), 0) -- turns a cylinder's X axis to point along Z

-- Built facing -Z with its pivot on the floor at `at`. `parent` defaults to workspace.Monsters (the shop puts a
-- preview in a ViewportFrame instead).
function ListenerModel.build(at: Vector3, look: Look?, parent: Instance?): Rig
	local folder = parent or workspace:FindFirstChild("Monsters")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Monsters"
		folder.Parent = workspace
	end
	local function rgb(c: { number }?, fallback: Color3): Color3
		return if c then Color3.fromRGB(c[1], c[2], c[3]) else fallback
	end
	hide = rgb(look and look.hide, HIDE)
	hideDark = hide:Lerp(Color3.new(0, 0, 0), 0.3)
	bone = rgb(look and look.bone, BONE)
	boneDark = bone:Lerp(Color3.new(0, 0, 0), 0.25)
	local glowHunt = rgb(look and look.glow, GLOW_HUNT)
	local glowIdle = glowHunt:Lerp(Color3.new(0.4, 0.4, 0.4), 0.2)
	local weapon = look and look.weapon
	local m = Instance.new("Model")
	m.Name = "Listener"
	local pieces: { Piece } = {}
	local throats: { BasePart } = {}
	local function add(p: BasePart, base: CFrame, kind: string, side: number?, joint: Vector3?)
		local scaled = CFrame.new(base.Position * SCALE) * base.Rotation
		table.insert(pieces, { part = p, base = scaled, kind = kind, side = side or 0, joint = joint or Vector3.zero })
	end
	local B = Enum.PartType.Ball
	local K = Enum.PartType.Block
	local C = Enum.PartType.Cylinder

	-- the hulk: a huge hump of shoulders and back, deep chest, belly, pelvis tucked under behind
	add(part(m, "Hump", B, Vector3.new(4.6, 3.6, 4.0), hide), CFrame.new(0, 5.2, 0.2), "body")
	add(part(m, "Chest", B, Vector3.new(3.8, 3.0, 3.0), hide), CFrame.new(0, 4.4, -0.9), "body")
	add(part(m, "Belly", B, Vector3.new(2.8, 2.4, 2.8), hideDark), CFrame.new(0, 3.4, 1.1), "body")
	add(part(m, "Pelvis", B, Vector3.new(2.6, 2.2, 2.4), hide), CFrame.new(0, 2.7, 2.0), "hips")
	for _, side in { -1, 1 } do
		add(part(m, "Deltoid", B, Vector3.one * 2.4, hide), CFrame.new(side * 2.1, 5.6, -0.6), "body")
		add(part(m, "Trap", B, Vector3.new(1.9, 1.5, 2.2), hide), CFrame.new(side * 1.1, 6.5, -0.4), "body")
	end

	-- the head: small, dark skull; pale bone face; deep sockets with glowing white eyes; a huge grin
	add(part(m, "Skull", B, Vector3.new(1.9, 1.7, 1.9), hide), CFrame.new(0, 0.25, 0.2), "horn")
	add(part(m, "Brow", K, Vector3.new(1.8, 0.4, 0.6), hideDark), CFrame.new(0, 0.5, -0.62) * CFrame.Angles(-0.15, 0, 0), "horn")
	add(part(m, "Face", B, Vector3.new(1.95, 1.7, 0.9), bone), CFrame.new(0, -0.2, -0.72), "horn")
	-- pale cheeks the grin stretches up into
	for _, side in { -1, 1 } do
		add(part(m, "Cheek", B, Vector3.new(0.7, 0.8, 0.6), bone), CFrame.new(side * 0.78, -0.45, -0.88), "horn")
	end
	local eyes: { BasePart } = {}
	for _, side in { -1, 1 } do
		add(part(m, "Socket", B, Vector3.new(0.55, 0.45, 0.4), HOLLOW), CFrame.new(side * 0.4, 0.17, -1.06), "horn")
		local pupil = part(m, "Eye", B, Vector3.one * 0.2, glowIdle)
		pupil.Material = Enum.Material.Neon
		add(pupil, CFrame.new(side * 0.4, 0.17, -1.2), "horn")
		table.insert(throats, pupil)
		table.insert(eyes, pupil)
		add(part(m, "Nostril", B, Vector3.one * 0.13, HOLLOW), CFrame.new(side * 0.1, -0.12, -1.22), "horn")
	end
	add(part(m, "Nose", B, Vector3.new(0.5, 0.28, 0.3), boneDark), CFrame.new(0, -0.07, -1.16), "horn")
	-- the grin: far too wide, corners pulled up, rows of big flat teeth
	add(part(m, "Mouth", K, Vector3.new(1.8, 0.55, 0.3), HOLLOW), CFrame.new(0, -0.6, -1.1), "horn")
	for _, side in { -1, 1 } do
		add(part(m, "GrinCorner", K, Vector3.new(0.45, 0.35, 0.3), HOLLOW), CFrame.new(side * 0.85, -0.42, -0.95) * CFrame.Angles(0, -side * 0.5, side * 0.6), "horn")
	end
	for k = -5, 5 do
		local u = k / 5
		local x = u * 0.8
		local z = -1.22 + 0.3 * u * u
		local up = part(m, "Tooth", K, Vector3.new(0.15, 0.27, 0.1), TOOTH)
		add(up, CFrame.new(x, -0.45 + 0.12 * u * u, z) * CFrame.Angles(0, -u * 0.6, 0), "horn")
		local low = part(m, "Tooth", K, Vector3.new(0.15, 0.25, 0.1), TOOTH)
		add(low, CFrame.new(x, -0.72 + 0.12 * u * u, z + 0.02) * CFrame.Angles(0, -u * 0.6, 0), "jaw")
	end
	add(part(m, "Chin", B, Vector3.new(1.85, 0.6, 0.8), bone), CFrame.new(0, -0.95, -0.9), "jaw")

	-- enormous long arms down to huge hands with long fingers splayed on the floor
	for _, side in { -1, 1 } do
		local j = Vector3.new(side * SHOULDER.X, SHOULDER.Y, SHOULDER.Z)
		add(part(m, "UpperArm", C, Vector3.new(2.9, 1.35, 1.35), hide), CFrame.new(0, -1.45, 0) * SIDEWAYS, "arm", side, j)
		add(part(m, "Elbow", B, Vector3.one * 1.3, hide), CFrame.new(0, -2.9, 0), "arm", side, j)
		-- forearms thicker than the upper arms, like the cover image
		add(part(m, "Forearm", C, Vector3.new(2.3, 1.55, 1.55), hide), CFrame.new(0, -4.0, -0.05) * SIDEWAYS, "arm", side, j)
		add(part(m, "Wrist", B, Vector3.one * 1.35, hide), CFrame.new(0, -4.8, -0.15), "arm", side, j)
		add(part(m, "Hand", K, Vector3.new(2.0, 0.65, 1.8), hideDark), CFrame.new(0, -5.05, -0.3), "arm", side, j)
		-- four long fingers fanned out on the floor
		for f = -1.5, 1.5 do
			local fan = f * 0.16
			local finger = part(m, "Finger", C, Vector3.new(2.0, 0.36, 0.36), hideDark)
			add(finger, CFrame.new(f * 0.46, -5.2, -1.65) * CFrame.Angles(0, -fan, 0) * CFrame.Angles(math.rad(-12), 0, 0) * FORWARD, "arm", side, j)
			add(part(m, "Knuckle", B, Vector3.one * 0.44, hide), CFrame.new(f * 0.46, -4.98, -1.0), "arm", side, j)
			add(part(m, "Fingertip", B, Vector3.one * 0.38, hideDark), CFrame.new(f * 0.46 + math.sin(fan), -5.38, -1.65 - math.cos(fan)), "arm", side, j)
		end
		local thumb = part(m, "Thumb", C, Vector3.new(1.3, 0.38, 0.38), hideDark)
		add(thumb, CFrame.new(-side * 1.05, -5.2, -0.7) * CFrame.Angles(0, side * 0.7, 0) * FORWARD, "arm", side, j)
	end
	-- weapons (Config/MonsterGear) show on the monster
	for _, side in { -1, 1 } do
		local j = Vector3.new(side * SHOULDER.X, SHOULDER.Y, SHOULDER.Z)
		if weapon == "mw_hooks" then
			for f = -1.5, 1.5 do
				local hook = part(m, "Hook", C, Vector3.new(1.3, 0.16, 0.16), bone)
				add(hook, CFrame.new(f * 0.36, -5.45, -2.6) * CFrame.Angles(math.rad(-35), 0, 0) * FORWARD, "arm", side, j)
			end
		elseif weapon == "mw_spikes" then
			for f = -1.5, 1.5 do
				add(part(m, "Spike", C, Vector3.new(0.7, 0.2, 0.2), METAL), CFrame.new(f * 0.36, -4.55, -0.9) * SIDEWAYS, "arm", side, j)
			end
		elseif weapon == "mw_chains" then
			for k = 0, 2 do
				add(part(m, "Shackle", C, Vector3.new(0.25, 1.45, 1.45), METAL), CFrame.new(0, -3.5 - k * 0.45, -0.05) * SIDEWAYS, "arm", side, j)
			end
			for k = 1, 4 do
				add(part(m, "Link", B, Vector3.one * 0.32, METAL), CFrame.new(side * 0.7, -4.0 - k * 0.3, 0.3 + k * 0.25), "arm", side, j)
			end
		end
	end
	-- the big weapons are held in the right hand, pointing forward
	local right = Vector3.new(SHOULDER.X, SHOULDER.Y, SHOULDER.Z)
	if weapon == "mw_hammer" then
		add(part(m, "HammerHandle", C, Vector3.new(3.4, 0.32, 0.32), WOOD), CFrame.new(0, -5.0, -1.9) * FORWARD, "arm", 1, right)
		add(part(m, "HammerHead", K, Vector3.new(1.4, 1.3, 1.9), METAL), CFrame.new(0, -5.0, -3.7), "arm", 1, right)
	elseif weapon == "mw_scissors" then
		for _, s in { -1, 1 } do
			add(part(m, "Blade", K, Vector3.new(0.14, 0.3, 3.6), METAL), CFrame.new(s * 0.22, -5.0, -2.5) * CFrame.Angles(0, s * 0.12, 0), "arm", 1, right)
			add(part(m, "Grip", C, Vector3.new(0.18, 0.8, 0.8), RED), CFrame.new(s * 0.45, -5.0, -0.5) * SIDEWAYS, "arm", 1, right)
		end
	elseif weapon == "mw_cleaver" then
		add(part(m, "CleaverHandle", C, Vector3.new(1.1, 0.28, 0.28), WOOD), CFrame.new(0, -5.0, -0.9) * FORWARD, "arm", 1, right)
		add(part(m, "CleaverBlade", K, Vector3.new(0.12, 1.5, 2.4), METAL), CFrame.new(0, -4.55, -2.5), "arm", 1, right)
	elseif weapon == "mw_gulp" then
		add(part(m, "Gut", B, Vector3.new(3.6, 3.0, 3.4), hideDark), CFrame.new(0, 2.7, 0.6), "body")
		for k = -1, 1 do
			local drool = part(m, "Drool", C, Vector3.new(0.7, 0.1, 0.1), DROOL)
			drool.Material = Enum.Material.Neon
			add(drool, CFrame.new(k * 0.4, -1.3, -1.05) * SIDEWAYS, "jaw")
		end
	end
	if weapon == "mw_bell" then
		add(part(m, "BellRope", C, Vector3.new(0.9, 0.12, 0.12), hideDark), CFrame.new(0, 3.6, -2.0) * SIDEWAYS, "body")
		add(part(m, "Bell", B, Vector3.new(0.9, 1.0, 0.9), BRASS), CFrame.new(0, 2.9, -2.0), "body")
	end

	-- short crouched hind legs tucked under the body
	for _, side in { -1, 1 } do
		local j = Vector3.new(side * HIP_JOINT.X, HIP_JOINT.Y, HIP_JOINT.Z)
		add(part(m, "Thigh", C, Vector3.new(1.7, 1.15, 1.15), hide), CFrame.new(0, -0.8, -0.2) * SIDEWAYS, "leg", side, j)
		add(part(m, "Shin", C, Vector3.new(1.3, 0.9, 0.9), hide), CFrame.new(0, -1.9, 0.3) * SIDEWAYS, "leg", side, j)
		add(part(m, "Foot", K, Vector3.new(1.1, 0.4, 1.6), hideDark), CFrame.new(0, -2.45, -0.2), "leg", side, j)
	end

	-- the eyes light up the face
	local eyeLight = Instance.new("PointLight")
	eyeLight.Color = glowHunt
	eyeLight.Range = 10
	eyeLight.Brightness = 1
	eyeLight.Parent = eyes[1]

	m.WorldPivot = CFrame.new(at)
	m.Parent = folder
	return { model = m, pieces = pieces, throats = throats, lights = {}, eyeLight = eyeLight, glowIdle = glowIdle, glowHunt = glowHunt }
end

-- Place the body (pivot on the floor, facing `facing`), animate it for its state (`state` is the brain's state
-- name; `t` is time in seconds), and turn the head toward `lookAt` (if any).
-- Patrol: slow knuckle-walk. Investigate/Search: freezes, head twitches. Chase: lunges forward on its arms, the
-- grin gapes open, the eyes flare. Recover: slumps.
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
	local rear = if chase then 0.35 else 0 -- upper body pitches up about the hips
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
			-- the grin stays shut; in a chase it gapes open and snaps
			local drop = if chase then 0.45 + 0.2 * math.sin(t * 20) else 0
			cf = aim * CFrame.new(0, -drop * SCALE, 0) * CFrame.Angles(drop * 0.4, 0, 0) * p.base
		elseif p.kind == "arm" then
			-- knuckle-walk: arms swing in turn; chasing, they reach forward and claw (and undo the body's rear-up)
			local swing = if chase
				then 1.3 - rear + math.sin(t * 16 + p.side) * 0.5
				else stride * p.side * 0.45
			cf = upper * CFrame.new(p.joint) * CFrame.Angles(swing, 0, p.side * 0.3) * p.base -- arms splayed wide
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
		th.Color = rig.glowIdle:Lerp(rig.glowHunt, glow)
	end
	for _, l in rig.lights do
		l.Brightness = glow * 3
	end
	if rig.eyeLight then
		rig.eyeLight.Brightness = 1.2 + glow * 2
	end
end

return ListenerModel
