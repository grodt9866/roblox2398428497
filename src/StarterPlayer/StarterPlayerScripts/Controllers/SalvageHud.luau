--!strict
-- Salvage HUD: run timer, team banana pool and your share, deposit toasts, extract vote, carry indicator,
-- your noise meter and the Listener's screen-edge warning (Phase 3b).
-- Fredoka for headings, Builder Sans for text (ART_DIRECTION). Everything scales through UIScale;
-- the vote button is at least 72 px tall for thumbs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local NoiseModel = require(ReplicatedStorage.Shared.Core.NoiseModel)

local SalvageHud = {}

local INK = Color3.fromRGB(43, 29, 22)
local CREAM = Color3.fromRGB(255, 250, 240)
local BANANA = Color3.fromRGB(255, 214, 80)

local player = Players.LocalPlayer

local function label(parent: Instance, name: string, font: Enum.Font, size: UDim2, pos: UDim2): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Size = size
	l.Position = pos
	l.BackgroundColor3 = CREAM
	l.BackgroundTransparency = 0.15
	l.TextColor3 = INK
	l.Font = font
	l.TextScaled = true
	l.Text = ""
	Instance.new("UICorner", l).CornerRadius = UDim.new(0, 10)
	local pad = Instance.new("UIPadding", l)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	l.Parent = parent
	return l
end

local function fmtTime(s: number): string
	return ("%d:%02d"):format(s // 60, s % 60)
end

function SalvageHud.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SalvageHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function rescale()
		local cam = workspace.CurrentCamera
		local h = if cam then cam.ViewportSize.Y else 720
		scale.Scale = math.clamp(h / 720, 0.75, 1.5)
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	local timer = label(gui, "Timer", Enum.Font.FredokaOne, UDim2.fromOffset(200, 48), UDim2.new(0.5, -100, 0, 8))
	timer.Visible = false -- only shown while a Salvage run is going (the Hunt round has its own HUD)
	local bananas =
		label(gui, "Bananas", Enum.Font.BuilderSans, UDim2.fromOffset(260, 40), UDim2.new(0.5, -130, 0, 62))
	bananas.BackgroundColor3 = BANANA
	bananas.Visible = false
	local carry = label(gui, "Carry", Enum.Font.BuilderSans, UDim2.fromOffset(220, 34), UDim2.new(0.5, -110, 1, -120))
	carry.Visible = false

	local toasts = Instance.new("Frame")
	toasts.Name = "Toasts"
	toasts.BackgroundTransparency = 1
	toasts.Size = UDim2.fromOffset(360, 200)
	toasts.Position = UDim2.new(0, 12, 0, 110)
	local list = Instance.new("UIListLayout", toasts)
	list.Padding = UDim.new(0, 6)
	toasts.Parent = gui

	local vote = Instance.new("TextButton")
	vote.Name = "Vote"
	vote.Size = UDim2.fromOffset(240, 72)
	vote.Position = UDim2.new(0, 12, 1, -84)
	vote.BackgroundColor3 = Color3.fromRGB(140, 220, 150)
	vote.TextColor3 = INK
	vote.Font = Enum.Font.FredokaOne
	vote.TextScaled = true
	vote.Text = "Vote to extract (V) - stand on the hub"
	vote.Visible = false
	Instance.new("UICorner", vote).CornerRadius = UDim.new(0, 14)
	vote.Parent = gui
	local function sendVote()
		Remotes.get("VoteExtract"):FireServer()
	end
	vote.Activated:Connect(sendVote)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.ButtonY) then
			sendVote()
		end
	end)

	-- Noise meter (display only: the server measures the real noise).
	local meter = label(gui, "Noise", Enum.Font.BuilderSans, UDim2.fromOffset(220, 30), UDim2.new(0.5, -110, 1, -78))
	meter.Visible = false
	meter.ZIndex = 2 -- text above the bar
	meter.BackgroundTransparency = 0.6
	local fill = Instance.new("Frame") -- the bar sits behind the label (a sibling, so it can't cover the text)
	fill.Name = "NoiseFill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Color3.fromRGB(140, 220, 150)
	fill.BackgroundTransparency = 0.2
	fill.Position = meter.Position
	fill.Size = UDim2.fromOffset(0, 30)
	fill.ZIndex = 1
	fill.Visible = false
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 10)
	fill.Parent = gui

	-- Screen-edge warning when the Listener is near: the only scare cue in a bright map. Its own ScreenGui
	-- (no UIScale, ignores the top-bar inset) so the four edge bands always sit on the real screen edges.
	local warnGui = Instance.new("ScreenGui")
	warnGui.Name = "MonsterWarning"
	warnGui.ResetOnSpawn = false
	warnGui.IgnoreGuiInset = true
	warnGui.DisplayOrder = -1 -- under the HUD text
	local bands: { Frame } = {}
	for _, e in
		{
			{ UDim2.fromScale(1, 0.14), UDim2.fromScale(0, 0), 90 }, -- top: darkest at the edge, fading down
			{ UDim2.fromScale(1, 0.14), UDim2.fromScale(0, 0.86), -90 }, -- bottom
			{ UDim2.fromScale(0.1, 1), UDim2.fromScale(0, 0), 0 }, -- left
			{ UDim2.fromScale(0.1, 1), UDim2.fromScale(0.9, 0), 180 }, -- right
		}
	do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.fromRGB(70, 30, 90)
		f.Size, f.Position = e[1], e[2]
		f.BackgroundTransparency = 1
		local g = Instance.new("UIGradient")
		g.Rotation = e[3]
		g.Transparency = NumberSequence.new(0, 1) -- solid at the screen edge, clear toward the middle
		g.Parent = f
		f.Parent = warnGui
		table.insert(bands, f)
	end
	warnGui.Parent = player:WaitForChild("PlayerGui")
	local nearDist, nearAt = math.huge, -math.huge
	Remotes.get("MonsterNear").OnClientEvent:Connect(function(d: any)
		if typeof(d) == "number" then
			nearDist, nearAt = d, os.clock()
		end
	end)

	local activeRun = false
	local prevVel, nextNoise, shownLoud = Vector3.zero, 0, 0
	local down = RaycastParams.new()
	down.FilterType = Enum.RaycastFilterType.Exclude
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		-- edge pulse: stronger and faster the closer it is; fades if no update for 0.6 s
		local strength = if now - nearAt < 0.6 then math.clamp(1 - nearDist / Monsters.listener.nearWarning, 0, 1) else 0
		local pulse = 0.5 + 0.5 * math.sin(now * (4 + 8 * strength))
		local alpha = 1 - strength * (0.35 + 0.35 * pulse)
		for _, f in bands do
			f.BackgroundTransparency = alpha
		end

		meter.Visible = activeRun
		fill.Visible = activeRun
		local root = player.Character and player.Character.PrimaryPart
		if activeRun and root and now >= nextNoise then
			nextNoise = now + 0.1
			down.FilterDescendantsInstances = { player.Character :: Model }
			local touching = workspace:Raycast(root.Position, Vector3.new(0, -1.6, 0), down) ~= nil
			local vel = root.AssemblyLinearVelocity
			local loud = NoiseModel.movement(prevVel, vel, touching, Monsters.noise)
			prevVel = vel
			shownLoud = math.max(loud, shownLoud * 0.7)
			fill.Size = UDim2.fromOffset(220 * math.clamp(shownLoud, 0, 1), 30)
			fill.BackgroundColor3 = if shownLoud >= 0.5
				then Color3.fromRGB(240, 120, 90)
				elseif shownLoud > 0.15 then Color3.fromRGB(255, 205, 80)
				else Color3.fromRGB(140, 220, 150)
			meter.Text = if shownLoud >= 0.5 then "Noise: LOUD" elseif shownLoud > 0.15 then "Noise: some" else "Noise: quiet"
		end
	end)

	gui.Parent = player:WaitForChild("PlayerGui")

	-- run labels only during a Salvage game (toasts and the carry label stay)
	local function onMode()
		if player:GetAttribute("Mode") ~= "Salvage" then
			activeRun = false
			timer.Visible, bananas.Visible, vote.Visible, meter.Visible, fill.Visible = false, false, false, false, false
		end
	end
	player:GetAttributeChangedSignal("Mode"):Connect(onMode)

	Remotes.get("RunState").OnClientEvent:Connect(function(s: any)
		if typeof(s) ~= "table" then
			return
		end
		if player:GetAttribute("Mode") ~= "Salvage" then
			return
		end
		local phase, left = tostring(s.phase), tonumber(s.secondsLeft) or 0
		activeRun = phase == "Active"
		local muts = if typeof(s.mutators) == "table" and #s.mutators > 0
			then "  [" .. table.concat(s.mutators, ", ") .. "]"
			else ""
		timer.Visible = true
		if phase == "Waiting" then
			timer.Text = ("Waiting for players: %d / 2"):format(tonumber(s.players) or 0)
		elseif phase == "Lobby" then
			timer.Text = "Next run in " .. fmtTime(left)
		elseif phase == "Intro" then
			timer.Text = "Get ready! " .. fmtTime(left) .. muts
		elseif phase == "Active" then
			timer.Text = fmtTime(left) .. muts
		else
			timer.Text = "Run over!"
		end
		bananas.Visible = phase ~= "Lobby" and phase ~= "Waiting"
		bananas.Text = ("Team %d bananas - you %d"):format(tonumber(s.pool) or 0, tonumber(s.share) or 0)
		vote.Visible = phase == "Active"
		if phase == "Active" and (tonumber(s.votes) or 0) > 0 then
			vote.Text = ("Vote to extract (V): %d/%d"):format(tonumber(s.votes) or 0, tonumber(s.players) or 0)
		end
	end)

	Remotes.get("Toast").OnClientEvent:Connect(function(text: any)
		if typeof(text) ~= "string" then
			return
		end
		local t = label(toasts, "Toast", Enum.Font.BuilderSans, UDim2.fromOffset(360, 34), UDim2.new())
		t.Text = text
		task.delay(4, function()
			t:Destroy()
		end)
	end)

	local function updateCarry()
		local l, r = player:GetAttribute("HeldL"), player:GetAttribute("HeldR")
		carry.Visible = l ~= nil or r ~= nil
		local slow = player:GetAttribute("CarrySlow")
		carry.Text = (if l and r and l == r then "Carrying (both hands)" elseif l and r then "Carrying 2 items" else "Carrying")
			.. (if typeof(slow) == "number" and slow < 1 then " - heavy!" else "")
			.. "  (Q to drop, hold to throw)"
	end
	for _, a in { "HeldL", "HeldR", "CarrySlow" } do
		player:GetAttributeChangedSignal(a):Connect(updateCarry)
	end
end

return SalvageHud
