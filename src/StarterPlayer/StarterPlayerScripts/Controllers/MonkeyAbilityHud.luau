--!strict
-- The monkey's ability button (Config/MonkeyAbilities): shows during a hunt if you're a monkey with an ability
-- equipped. Press R, gamepad d-pad left, or tap it. Lucky Banana is passive: it just shows ready / used.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local MonkeyAbilityHud = {}

local INK = Color3.fromRGB(43, 29, 22)
local READY = Color3.fromRGB(120, 200, 130)
local WAIT = Color3.fromRGB(210, 200, 185)

function MonkeyAbilityHud.init()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "MonkeyAbilityHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Enabled = false
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function rescale()
		local cam = workspace.CurrentCamera
		local h = if cam then cam.ViewportSize.Y else 720
		scale.Scale = math.clamp(h / 720, 0.7, 1.4)
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Position = UDim2.new(0.5, 0, 1, -16)
	b.Size = UDim2.fromOffset(220, 80)
	b.BackgroundColor3 = READY
	b.TextColor3 = INK
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 14)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = b
	b.Parent = gui

	local info: any = nil
	local receivedAt = 0
	local function use()
		if info and not info.passive and info.readyIn == 0 then
			info.readyIn = 1 -- greyed until the server's next update
			Remotes.get("UseAbility"):FireServer()
		end
	end
	b.Activated:Connect(use)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and gui.Enabled and (input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.DPadLeft) then
			use()
		end
	end)

	Remotes.get("HuntState").OnClientEvent:Connect(function(snap: any)
		if typeof(snap) ~= "table" then
			return
		end
		local a = snap.ability
		local show = snap.role == "Survivor" and snap.phase == "Hunt" and typeof(a) == "table" and typeof(a.readyIn) == "number"
		gui.Enabled = show
		info = if show then a else nil
		receivedAt = os.clock()
	end)

	RunService.RenderStepped:Connect(function()
		if not gui.Enabled or not info then
			return
		end
		local icon = tostring(info.icon or "")
		local name = tostring(info.name or "")
		if info.passive then
			b.Text = icon .. " " .. name .. (if info.readyIn < 0 then ": used" else ": ready")
			b.BackgroundColor3 = if info.readyIn < 0 then WAIT else READY
			return
		end
		local wait = math.max(0, info.readyIn - (os.clock() - receivedAt))
		if wait > 0 then
			b.Text = ("%s %s %d"):format(icon, name, math.ceil(wait))
			b.BackgroundColor3 = WAIT
		else
			b.Text = ("%s %s (R)"):format(icon, name)
			b.BackgroundColor3 = READY
		end
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

return MonkeyAbilityHud
