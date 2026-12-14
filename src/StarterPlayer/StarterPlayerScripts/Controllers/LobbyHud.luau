--!strict
-- The lobby: vote for the next mode (keys 1 / 2 / 3, d-pad left / right, or tap a card). Shows the vote count for
-- each mode and the time left. While a game is on and you're not in it, a banner says what's being played.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Modes = require(ReplicatedStorage.Shared.Config.Modes)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local LobbyHud = {}

local INK = Color3.fromRGB(43, 29, 22)
local CREAM = Color3.fromRGB(255, 250, 240)
local GREY = Color3.fromRGB(205, 198, 188)
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

type State = {
	phase: string,
	secondsLeft: number,
	counts: { [string]: number },
	available: { string },
	myVote: string,
	mode: string,
	ready: number,
}

function LobbyHud.init()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "LobbyHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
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

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromOffset(600, 150)
	panel.Position = UDim2.new(0.5, 0, 0, 8)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.BackgroundColor3 = CREAM
	panel.BackgroundTransparency = 0.1
	panel.Visible = false
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
	panel.Parent = gui
	local head = Instance.new("TextLabel")
	head.BackgroundTransparency = 1
	head.Size = UDim2.new(1, -20, 0, 34)
	head.Position = UDim2.fromOffset(10, 6)
	head.Font = Enum.Font.FredokaOne
	head.TextScaled = true
	head.TextColor3 = INK
	head.Parent = panel

	local cards: { [string]: TextButton } = {}
	for i, m in Modes.list do
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(180, 92)
		b.Position = UDim2.fromOffset(15 + (i - 1) * 195, 48)
		b.BackgroundColor3 = rgb(m.color)
		b.TextColor3 = INK
		b.Font = Enum.Font.FredokaOne
		b.TextScaled = true
		b.TextWrapped = true
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = 0
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = b
		local pad = Instance.new("UIPadding", b)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
		b.Parent = panel
		b.Activated:Connect(function()
			Remotes.get("VoteMode"):FireServer(m.id)
		end)
		cards[m.id] = b
	end

	local waiting = Instance.new("TextLabel")
	waiting.Size = UDim2.fromOffset(560, 40)
	waiting.Position = UDim2.new(0.5, 0, 0, 8)
	waiting.AnchorPoint = Vector2.new(0.5, 0)
	waiting.BackgroundColor3 = CREAM
	waiting.BackgroundTransparency = 0.15
	waiting.Font = Enum.Font.FredokaOne
	waiting.TextScaled = true
	waiting.TextColor3 = INK
	waiting.Visible = false
	Instance.new("UICorner", waiting).CornerRadius = UDim.new(0, 10)
	waiting.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local state: State? = nil
	local function render()
		local s = state
		local isReady = player:GetAttribute("Ready") == true
		if not s or not isReady then
			panel.Visible, waiting.Visible = false, false
			return
		end
		local voting = s.phase == "Vote"
		panel.Visible = voting
		waiting.Visible = not voting and player:GetAttribute("InGame") ~= true
		if voting then
			head.Text = ("Vote for the next game · %d"):format(s.secondsLeft)
			for i, m in Modes.list do
				local b = cards[m.id]
				local open = table.find(s.available, m.id) ~= nil
				local n = s.counts[m.id] or 0
				b.Text = ("[%d] %s\n%s"):format(
					i,
					m.name,
					if open then (n .. (if n == 1 then " vote" else " votes")) else ("needs %d players"):format(m.minPlayers)
				)
				b.BackgroundColor3 = if open then rgb(m.color) else GREY
				local stroke = b:FindFirstChildOfClass("UIStroke") :: UIStroke
				stroke.Thickness = if s.myVote == m.id then 4 else 0
			end
		else
			local m = Modes.byId[s.mode]
			waiting.Text = ("Playing %s now · you'll join the next game"):format(if m then m.name else "a game")
		end
	end
	Remotes.get("LobbyState").OnClientEvent:Connect(function(snap: any)
		if typeof(snap) == "table" and typeof(snap.phase) == "string" and typeof(snap.available) == "table" then
			state = snap :: State
			render()
		end
	end)
	player:GetAttributeChangedSignal("Ready"):Connect(render)
	player:GetAttributeChangedSignal("InGame"):Connect(render)

	-- keyboard 1/2/3; gamepad d-pad left/right steps through the modes that can run
	UserInputService.InputBegan:Connect(function(input, processed)
		local s = state
		if processed or not s or s.phase ~= "Vote" or player:GetAttribute("Ready") ~= true then
			return
		end
		local pick = table.find(KEYS, input.KeyCode)
		if pick and Modes.list[pick] then
			Remotes.get("VoteMode"):FireServer(Modes.list[pick].id)
		elseif input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.DPadRight then
			local list = s.available
			if #list > 0 then
				local at = table.find(list, s.myVote) or 0
				local step = if input.KeyCode == Enum.KeyCode.DPadRight then 1 else -1
				local nextAt = ((at - 1 + step) % #list) + 1
				if at == 0 then
					nextAt = 1
				end
				Remotes.get("VoteMode"):FireServer(list[nextAt])
			end
		end
	end)
end

return LobbyHud
