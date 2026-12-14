--!strict
-- The starting page: the game's name, then pick your mode (Hunt / Salvage / High Water: each card has its own
-- PLAY button), plus Shop / How to play / Settings, over a slow camera circle of the lobby. Picking a mode tells
-- the server; that mode's next game takes you. "Change mode" (lobby menu) brings this page back.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Modes = require(ReplicatedStorage.Shared.Config.Modes)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local CameraController = require(script.Parent.CameraController)
local LocomotionController = require(script.Parent.LocomotionController)
local MenuHud = require(script.Parent.MenuHud)

local TitleScreen = {}

local INK = Color3.fromRGB(43, 29, 22)
local CREAM = Color3.fromRGB(255, 250, 240)
local BANANA = Color3.fromRGB(255, 214, 80)
local LEAF = Color3.fromRGB(120, 200, 130)

-- Working title: the real name is Kai's call (CLAUDE.md "Open questions").
local GAME_NAME = "PROJECT SIMIAN"
local TAGLINE = "Fast little monkeys. Bright places. Gross monsters."

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function text(parent: Instance, t: string, font: Enum.Font, size: UDim2, pos: UDim2, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Font = font
	l.TextScaled = true
	l.TextWrapped = true
	l.TextColor3 = color
	l.Text = t
	l.Parent = parent
	return l
end

local function button(parent: Instance, t: string, size: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.BackgroundColor3 = color
	b.TextColor3 = INK
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = t
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = b
	local pad = Instance.new("UIPadding", b)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	b.Parent = parent
	return b
end

function TitleScreen.init()
	local player = Players.LocalPlayer
	local playButtons: { TextButton } = {}
	local pick: (string) -> () = function() end
	local gui = Instance.new("ScreenGui")
	gui.Name = "TitleScreen"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4 -- the menus (5) open on top of it
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function rescale()
		local cam = workspace.CurrentCamera
		local h = if cam then cam.ViewportSize.Y else 720
		scale.Scale = math.clamp(h / 720, 0.6, 1.4)
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	-- a soft wash over the lobby so the text reads
	local wash = Instance.new("Frame")
	wash.Size = UDim2.fromScale(1, 1)
	wash.BackgroundColor3 = Color3.fromRGB(255, 236, 200)
	wash.BackgroundTransparency = 0.45
	wash.BorderSizePixel = 0
	wash.Parent = gui
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.5, 0.7),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	grad.Parent = wash

	local col = Instance.new("Frame")
	col.BackgroundTransparency = 1
	col.Size = UDim2.fromOffset(900, 700)
	col.Position = UDim2.fromScale(0.5, 0.5)
	col.AnchorPoint = Vector2.new(0.5, 0.5)
	col.Parent = gui

	local title = text(col, GAME_NAME, Enum.Font.FredokaOne, UDim2.fromOffset(820, 110), UDim2.new(0.5, 0, 0, 20), BANANA)
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = 5
	stroke.Parent = title
	text(col, TAGLINE, Enum.Font.FredokaOne, UDim2.fromOffset(700, 36), UDim2.new(0.5, 0, 0, 132), INK)

	-- the three modes
	local cards = Instance.new("Frame")
	cards.BackgroundTransparency = 1
	cards.Size = UDim2.fromOffset(860, 240)
	cards.Position = UDim2.new(0.5, 0, 0, 190)
	cards.AnchorPoint = Vector2.new(0.5, 0)
	cards.Parent = col
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 16)
	layout.Parent = cards
	for _, m in Modes.list do
		local c = Instance.new("Frame")
		c.Size = UDim2.fromOffset(270, 210)
		c.BackgroundColor3 = CREAM
		Instance.new("UICorner", c).CornerRadius = UDim.new(0, 16)
		local s = Instance.new("UIStroke")
		s.Color = rgb(m.color)
		s.Thickness = 4
		s.Parent = c
		local head = text(c, m.name, Enum.Font.FredokaOne, UDim2.new(1, -20, 0, 44), UDim2.new(0.5, 0, 0, 10), INK)
		head.BackgroundTransparency = 0
		head.BackgroundColor3 = rgb(m.color)
		Instance.new("UICorner", head).CornerRadius = UDim.new(0, 10)
		text(c, m.blurb, Enum.Font.BuilderSans, UDim2.new(1, -24, 0, 80), UDim2.new(0.5, 0, 0, 62), INK)
		local players = if m.minPlayers > 1 then ("%d+ players"):format(m.minPlayers) else "1+ players"
		text(c, players, Enum.Font.BuilderSansBold, UDim2.new(1, -24, 0, 22), UDim2.new(0.5, 0, 0, 142), INK)
		local play = button(c, "PLAY", UDim2.fromOffset(200, 56), UDim2.new(0.5, 0, 1, -28), LEAF)
		play.Activated:Connect(function()
			pick(m.id)
		end)
		table.insert(playButtons, play)
		c.Parent = cards
	end

	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromOffset(660, 64)
	row.Position = UDim2.new(0.5, 0, 0, 470)
	row.AnchorPoint = Vector2.new(0.5, 0)
	row.Parent = col
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowLayout.Padding = UDim.new(0, 14)
	rowLayout.Parent = row
	local shop = button(row, "Shop", UDim2.fromOffset(200, 60), UDim2.new(), BANANA)
	local help = button(row, "How to play", UDim2.fromOffset(200, 60), UDim2.new(), CREAM)
	local settings = button(row, "Settings", UDim2.fromOffset(200, 60), UDim2.new(), CREAM)
	local hint = text(
		col,
		"Pick a mode to play · Keys 1 / 2 / 3 · Gamepad: move with the d-pad, (A) to pick",
		Enum.Font.BuilderSans,
		UDim2.fromOffset(700, 26),
		UDim2.new(0.5, 0, 0, 548),
		INK
	)
	hint.TextTransparency = 0.2

	gui.Parent = player:WaitForChild("PlayerGui")

	local function show()
		gui.Enabled = true
		CameraController.titleOrbit = true
		LocomotionController.paused = true
		MenuHud.titleUp = true
		MenuHud.refresh()
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = playButtons[1]
		end
	end
	local function hide()
		gui.Enabled = false
		CameraController.titleOrbit = false
		LocomotionController.paused = false
		MenuHud.titleUp = false
		MenuHud.refresh()
		GuiService.SelectedObject = nil
	end
	pick = function(mode: string)
		if not gui.Enabled then
			return
		end
		Remotes.get("PickMode"):FireServer(mode)
		hide()
	end
	MenuHud.onChangeMode = show
	-- your party leader picked a mode for you: into the lobby with them
	player:GetAttributeChangedSignal("Mode"):Connect(function()
		if gui.Enabled and player:GetAttribute("Mode") ~= nil then
			hide()
		end
	end)
	shop.Activated:Connect(function()
		MenuHud.open("shop")
	end)
	help.Activated:Connect(function()
		MenuHud.open("help")
	end)
	settings.Activated:Connect(function()
		MenuHud.open("settings")
	end)
	local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }
	UserInputService.InputBegan:Connect(function(input, processed)
		if not gui.Enabled or processed then
			return
		end
		local k = table.find(KEYS, input.KeyCode)
		if k and Modes.list[k] then
			pick(Modes.list[k].id)
		end
	end)
	show()
end

return TitleScreen
