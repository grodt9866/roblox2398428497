--!strict
-- Salvage HUD: run timer, team banana pool and your share, deposit toasts, extract vote, carry indicator.
-- Fredoka for headings, Builder Sans for text (ART_DIRECTION). Everything scales through UIScale;
-- the vote button is at least 72 px tall for thumbs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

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
	local bananas =
		label(gui, "Bananas", Enum.Font.BuilderSans, UDim2.fromOffset(260, 40), UDim2.new(0.5, -130, 0, 62))
	bananas.BackgroundColor3 = BANANA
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

	gui.Parent = player:WaitForChild("PlayerGui")

	Remotes.get("RunState").OnClientEvent:Connect(function(s: any)
		if typeof(s) ~= "table" then
			return
		end
		local phase, left = tostring(s.phase), tonumber(s.secondsLeft) or 0
		local muts = if typeof(s.mutators) == "table" and #s.mutators > 0
			then "  [" .. table.concat(s.mutators, ", ") .. "]"
			else ""
		if phase == "Lobby" then
			timer.Text = "Next run in " .. fmtTime(left)
		elseif phase == "Intro" then
			timer.Text = "Get ready! " .. fmtTime(left) .. muts
		elseif phase == "Active" then
			timer.Text = fmtTime(left) .. muts
		else
			timer.Text = "Run over!"
		end
		bananas.Visible = phase ~= "Lobby"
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
