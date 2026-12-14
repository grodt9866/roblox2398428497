--!strict
-- The monster's attack bar (Kai, 2026-12-14: "if you're the monster you can select attacks"). Shows during a hunt
-- for the monster only: Lunge, Roar, Echo, Snare (Config/MonsterGear), each with its cooldown; higher ones unlock
-- with your level. Tap a button, or press 1-4 (F also lunges). Gamepad: Y lunge, d-pad left roar, down echo,
-- up snare. The server decides everything; this only asks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local MonsterGear = require(ReplicatedStorage.Shared.Config.MonsterGear)

local MonsterAttackHud = {}

local INK = Color3.fromRGB(40, 30, 25)
local CREAM = Color3.fromRGB(255, 246, 228)
local DANGER = Color3.fromRGB(200, 50, 50)
local LOCKED = Color3.fromRGB(120, 110, 105)

type Entry = { id: string, name: string, level: number, readyIn: number }

function MonsterAttackHud.init()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "MonsterAttackHud"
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
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -16)
	bar.Size = UDim2.fromOffset(4 * 100 + 3 * 10, 96)
	bar.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar
	bar.Parent = gui

	local entries: { Entry } = {}
	local receivedAt = 0
	local function ask(id: string)
		for _, e in entries do
			if e.id == id and e.readyIn == 0 then
				e.readyIn = 1 -- greyed until the server's next update
				Remotes.get("MonsterAttack"):FireServer(id)
			end
		end
	end

	local buttons: { [string]: TextButton } = {}
	for i, a in MonsterGear.attacks do
		local b = Instance.new("TextButton")
		b.LayoutOrder = i
		b.Size = UDim2.fromOffset(100, 96)
		b.BackgroundColor3 = DANGER
		b.TextColor3 = CREAM
		b.Font = Enum.Font.FredokaOne
		b.TextScaled = true
		b.Text = ("%d %s"):format(i, a.name)
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 14)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
		pad.Parent = b
		b.Activated:Connect(function()
			ask(a.id)
		end)
		b.Parent = bar
		buttons[a.id] = b
	end

	Remotes.get("HuntState").OnClientEvent:Connect(function(snap: any)
		if typeof(snap) ~= "table" then
			return
		end
		local list = snap.attacks
		local show = snap.role == "Monster" and snap.phase == "Hunt" and typeof(list) == "table"
		gui.Enabled = show
		if not show then
			entries = {}
			return
		end
		local fresh: { Entry } = {}
		for _, e in list do
			if typeof(e) == "table" and typeof(e.id) == "string" and typeof(e.readyIn) == "number" then
				table.insert(fresh, { id = e.id, name = tostring(e.name), level = tonumber(e.level) or 1, readyIn = e.readyIn })
			end
		end
		entries = fresh
		receivedAt = os.clock()
	end)

	RunService.RenderStepped:Connect(function()
		if not gui.Enabled then
			return
		end
		local gone = os.clock() - receivedAt
		for i, e in entries do
			local b = buttons[e.id]
			if b then
				local wait = math.max(0, e.readyIn - gone)
				if e.readyIn < 0 then
					b.Text = ("%s\nLevel %d"):format(e.name, e.level)
					b.BackgroundColor3 = LOCKED
				elseif wait > 0 then
					b.Text = ("%s\n%d"):format(e.name, math.ceil(wait))
					b.BackgroundColor3 = LOCKED
				else
					b.Text = ("%d %s"):format(i, e.name)
					b.BackgroundColor3 = DANGER
				end
				b.TextColor3 = if e.readyIn < 0 then INK else CREAM
			end
		end
	end)

	local KEYS = {
		[Enum.KeyCode.One] = "lunge",
		[Enum.KeyCode.F] = "lunge",
		[Enum.KeyCode.ButtonY] = "lunge",
		[Enum.KeyCode.Two] = "roar",
		[Enum.KeyCode.DPadLeft] = "roar",
		[Enum.KeyCode.Three] = "echo",
		[Enum.KeyCode.DPadDown] = "echo",
		[Enum.KeyCode.Four] = "snare",
		[Enum.KeyCode.DPadUp] = "snare",
	}
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not gui.Enabled then
			return
		end
		local id = KEYS[input.KeyCode]
		if id then
			ask(id)
		end
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

return MonsterAttackHud
