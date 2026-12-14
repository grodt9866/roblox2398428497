--!strict
-- High Water banner (round, time, monkeys still dry) from the server's ModeState, and spectating once the
-- Drowner gets you (E / Right / d-pad right / the Next button watches someone else).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local CameraController = require(script.Parent.CameraController)

local HighWaterHud = {}

local INK = Color3.fromRGB(43, 29, 22)
local CREAM = Color3.fromRGB(255, 250, 240)
local SEA = Color3.fromRGB(110, 190, 240)

local function label(parent: Instance, font: Enum.Font, size: UDim2, pos: UDim2): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.BackgroundColor3 = CREAM
	l.BackgroundTransparency = 0.15
	l.TextColor3 = INK
	l.Font = font
	l.TextScaled = true
	Instance.new("UICorner", l).CornerRadius = UDim.new(0, 10)
	l.Parent = parent
	return l
end

function HighWaterHud.init()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "HighWaterHud"
	gui.ResetOnSpawn = false
	gui.Enabled = false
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
	local banner = label(gui, Enum.Font.FredokaOne, UDim2.fromOffset(460, 40), UDim2.new(0.5, 0, 0, 8))
	local info = label(gui, Enum.Font.BuilderSans, UDim2.fromOffset(400, 30), UDim2.new(0.5, 0, 0, 54))
	local spectate = label(gui, Enum.Font.BuilderSans, UDim2.fromOffset(420, 32), UDim2.new(0.5, 0, 1, -90))
	spectate.Visible = false
	local nextButton = Instance.new("TextButton")
	nextButton.Size = UDim2.fromOffset(120, 48)
	nextButton.Position = UDim2.new(0.5, 230, 1, -98)
	nextButton.BackgroundColor3 = CREAM
	nextButton.Font = Enum.Font.FredokaOne
	nextButton.TextScaled = true
	nextButton.TextColor3 = INK
	nextButton.Text = "Next"
	nextButton.Visible = false
	Instance.new("UICorner", nextButton).CornerRadius = UDim.new(0, 10)
	nextButton.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local role = ""
	local watchIndex = 1
	local function others(): { BasePart }
		local list = {}
		for _, p in Players:GetPlayers() do
			local root = p ~= player and p.Character and p.Character.PrimaryPart
			if root and root.Position.X > 150 then -- in the map (the lobby is near the origin)
				table.insert(list, root)
			end
		end
		return list
	end
	local function nextWatch()
		watchIndex += 1
	end
	nextButton.Activated:Connect(nextWatch)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not nextButton.Visible then
			return
		end
		if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Right or input.KeyCode == Enum.KeyCode.DPadRight then
			nextWatch()
		end
	end)

	Remotes.get("ModeState").OnClientEvent:Connect(function(s: any)
		if typeof(s) ~= "table" or s.mode ~= "HighWater" then
			return
		end
		banner.Text = tostring(s.title)
		info.Text = tostring(s.info)
		role = tostring(s.role)
		banner.BackgroundColor3 = if s.danger then SEA else CREAM
	end)

	local wasWatching = false
	RunService.RenderStepped:Connect(function()
		local on = workspace:GetAttribute("Mode") == "HighWater"
		gui.Enabled = on
		local watching = on and role == "Out" and not (player.Character and player.Character.PrimaryPart)
		spectate.Visible, nextButton.Visible = watching, watching
		if watching then
			local list = others()
			if #list > 0 then
				watchIndex = ((watchIndex - 1) % #list) + 1
				CameraController.follow = list[watchIndex]
				local who = Players:GetPlayerFromCharacter(list[watchIndex].Parent)
				spectate.Text = "The Drowner got you: watching " .. (if who then who.DisplayName else "a monkey")
			else
				CameraController.follow = nil
				spectate.Text = "The Drowner got you: spectating"
			end
		elseif wasWatching then
			CameraController.follow = nil
		end
		wasWatching = watching
	end)
end

return HighWaterHud
