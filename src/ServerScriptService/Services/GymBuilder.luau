--!strict
-- Greybox movement gym, built in code (no imported assets). Every element has a sign
-- naming the TESTING_GUIDE check it is for.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GymLayout = require(ReplicatedStorage.Shared.Config.GymLayout)

local GymBuilder = {}

local GREY = Color3.fromRGB(205, 200, 190)
local WARM = Color3.fromRGB(240, 196, 120)
local ICE = Color3.fromRGB(170, 220, 255)

local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.Color = color or GREY
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function sign(model: Model, text: string, at: Vector3)
	local board = part(model, "Sign", Vector3.new(7, 2, 0.2), CFrame.new(at + Vector3.new(0, 4, 0)), WARM)
	board.CanCollide = false
	board.CanQuery = false
	part(model, "SignPost", Vector3.new(0.3, 3, 0.3), CFrame.new(at + Vector3.new(0, 1.5, 0)), WARM).CanQuery =
		false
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

function GymBuilder.build(): Model
	local existing = workspace:FindFirstChild("Gym")
	if existing then
		existing:Destroy()
	end
	Lighting.ClockTime = 14
	Lighting.Brightness = 2

	local gym = Instance.new("Model")
	gym.Name = "Gym"

	part(gym, "Floor", Vector3.new(200, 1, 200), CFrame.new(0, -0.5, 0), Color3.fromRGB(150, 190, 120))
	local pad = part(gym, "SpawnPad", Vector3.new(8, 0.4, 8), CFrame.new(0, 0.2, 40), WARM)
	pad.CanCollide = true
	sign(gym, "Spawn", Vector3.new(6, 0, 40))

	-- Steps: 4 rises of 1 stud.
	for i = 1, 4 do
		part(gym, "Step" .. i, Vector3.new(8, i, 4), CFrame.new(-40, i / 2, 20 - i * 4))
	end
	sign(gym, "Steps (1-stud rises)", Vector3.new(-46, 0, 18))

	-- 20 degree ramp.
	local run = 20
	local rise = run * math.tan(math.rad(20))
	local ramp = Instance.new("WedgePart")
	ramp.Name = "Ramp20"
	ramp.Size = Vector3.new(8, rise, run)
	ramp.CFrame = CFrame.new(-25, rise / 2, 20) * CFrame.Angles(0, math.pi, 0)
	ramp.Anchored = true
	ramp.Color = GREY
	ramp.Material = Enum.Material.SmoothPlastic
	ramp.Parent = gym
	sign(gym, "Ramp 20°", Vector3.new(-31, 0, 30))

	part(gym, "ClimbWall", Vector3.new(16, 12, 1), CFrame.new(-20, 6, -20))
	sign(gym, "Climb wall (12 tall)", Vector3.new(-20, 0, -14))

	part(gym, "Ledge", Vector3.new(10, 3, 6), CFrame.new(0, 1.5, -20))
	sign(gym, "Ledge (3 studs)", Vector3.new(0, 0, -14))

	-- Fling gaps between raised platforms.
	for i, gap in { 8, 14, 20 } do
		local x = 15 + i * 12
		part(gym, "GapStart" .. gap, Vector3.new(10, 6, 10), CFrame.new(x, 3, 0))
		part(gym, "GapEnd" .. gap, Vector3.new(10, 6, 10), CFrame.new(x, 3, -(10 + gap)))
		sign(gym, ("Fling gap %d"):format(gap), Vector3.new(x, 6, 4))
	end

	local ice = part(gym, "SlipperyPanel", Vector3.new(20, 0.2, 20), CFrame.new(70, 0.1, 30), ICE)
	ice:SetAttribute("Surface", "Slippery")
	ice.Material = Enum.Material.Glass
	sign(gym, "Slippery panel", Vector3.new(70, 0, 42))

	-- Low tunnel: inside height 2.5, width 4, length 12.
	part(gym, "TunnelWallL", Vector3.new(1, 2.5, 12), CFrame.new(67.5, 1.25, -20))
	part(gym, "TunnelWallR", Vector3.new(1, 2.5, 12), CFrame.new(72.5, 1.25, -20))
	part(gym, "TunnelRoof", Vector3.new(6, 1, 12), CFrame.new(70, 3, -20))
	sign(gym, "Low tunnel (2.5 tall)", Vector3.new(76, 0, -13))

	-- Pole row for swing chaining: 6 poles, 3 studs apart, alternating sides.
	for k = 1, 6 do
		local x = -60 + (if k % 2 == 0 then 1.75 else -1.75)
		part(gym, "Pole" .. k, Vector3.new(0.5, 10, 0.5), CFrame.new(x, 5, 10 - 3 * k))
	end
	sign(gym, "Pole chain", Vector3.new(-66, 0, 10))

	for k = 1, 5 do
		local box = part(gym, "Box" .. k, Vector3.new(2, 2, 2), CFrame.new(-50 + k * 3, 1, 40), WARM)
		box.Anchored = false
	end
	sign(gym, "Loose boxes", Vector3.new(-41, 0, 44))

	-- Wall-run lane and wall-jump chimney: built from Config/GymLayout, the same boxes the Lune playtests use.
	local WALLRUN = Color3.fromRGB(150, 200, 235)
	for _, section in { GymLayout.wallRunLane, GymLayout.chimney } do
		for _, b in section.boxes do
			local size = b.max - b.min
			local color = if string.find(b.name, "Wall") then WALLRUN else GREY
			part(gym, b.name, size, CFrame.new((b.min + b.max) / 2), color)
		end
	end
	sign(gym, "Wall-run lane", GymLayout.wallRunLane.sign)
	sign(gym, "Wall-jump chimney", GymLayout.chimney.sign)

	gym.Parent = workspace
	return gym
end

return GymBuilder
