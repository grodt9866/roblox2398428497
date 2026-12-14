--!strict
-- Party and friends (Kai, 2026-12-14). A "Party" button (top right, any time you're not in a game) opens a panel:
-- your party, everyone in this server with an Invite button (your Roblox friends listed first with a star),
-- "Invite friends" (Roblox's own game-invite window) and "Leave party". Party invites pop up with Join / No.
-- The party leader's mode pick takes the whole party. The server decides everything (PartyService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local CameraController = require(script.Parent.CameraController)

local PartyHud = {}

local INK = Color3.fromRGB(43, 29, 22)
local CREAM = Color3.fromRGB(255, 250, 240)
local BANANA = Color3.fromRGB(255, 214, 80)
local GREEN = Color3.fromRGB(120, 210, 120)
local GREY = Color3.fromRGB(210, 200, 185)

type Who = { id: number, name: string }
type Snapshot = { leader: number, members: { Who }, invites: { Who } }

local function button(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.TextColor3 = INK
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = text
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	pad.Parent = b
	b.Parent = parent
	return b
end

local function label(parent: Instance, text: string, size: UDim2, pos: UDim2): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.BuilderSans
	l.TextScaled = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = INK
	l.Text = text
	l.Parent = parent
	return l
end

function PartyHud.init()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "PartyHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 8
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

	local openBtn = button(gui, "Party", UDim2.fromOffset(150, 60), UDim2.new(1, -162, 0, 12), BANANA)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(460, 520)
	panel.BackgroundColor3 = CREAM
	panel.Visible = false
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
	panel.Parent = gui
	local title = label(panel, "Party", UDim2.new(1, -90, 0, 44), UDim2.fromOffset(16, 10))
	title.Font = Enum.Font.FredokaOne
	local close = button(panel, "X", UDim2.fromOffset(56, 44), UDim2.new(1, -68, 0, 10), GREY)
	local friendsBtn = button(panel, "Invite friends to the game", UDim2.new(0.62, -20, 0, 52), UDim2.fromOffset(16, 62), GREEN)
	local leaveBtn = button(panel, "Leave party", UDim2.new(0.38, -12, 0, 52), UDim2.new(0.62, 0, 0, 62), GREY)
	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -32, 1, -136)
	list.Position = UDim2.fromOffset(16, 124)
	list.BackgroundTransparency = 1
	list.ScrollBarThickness = 8
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	list.Parent = panel

	-- the invite pop-up
	local popup = Instance.new("Frame")
	popup.AnchorPoint = Vector2.new(0.5, 0)
	popup.Position = UDim2.new(0.5, 0, 0, 64)
	popup.Size = UDim2.fromOffset(420, 110)
	popup.BackgroundColor3 = CREAM
	popup.Visible = false
	Instance.new("UICorner", popup).CornerRadius = UDim.new(0, 14)
	popup.Parent = gui
	local popText = label(popup, "", UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 8))
	local joinBtn = button(popup, "Join", UDim2.new(0.5, -18, 0, 50), UDim2.fromOffset(12, 52), GREEN)
	local noBtn = button(popup, "No", UDim2.new(0.5, -18, 0, 50), UDim2.new(0.5, 6, 0, 52), GREY)

	local snap: Snapshot? = nil
	local friends: { [number]: boolean } = {}
	local asked: { [number]: boolean } = {}
	local dismissed: { [number]: boolean } = {}

	local function setOpen(on: boolean)
		panel.Visible = on
		CameraController.mouseFree = on
	end

	local rebuild: () -> () = function() end
	local function checkFriend(p: Player)
		if asked[p.UserId] then
			return
		end
		asked[p.UserId] = true
		task.spawn(function()
			local ok, yes = pcall(function()
				return player:IsFriendsWith(p.UserId)
			end)
			friends[p.UserId] = ok and yes == true
			rebuild()
		end)
	end

	rebuild = function()
		for _, c in list:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		local s = snap
		local inParty: { [number]: boolean } = {}
		local order = 0
		local function row(text: string, action: string?, color: Color3?, fn: (() -> ())?)
			order += 1
			local f = Instance.new("Frame")
			f.LayoutOrder = order
			f.Size = UDim2.new(1, -10, 0, 50)
			f.BackgroundColor3 = Color3.fromRGB(245, 236, 220)
			Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
			label(f, text, UDim2.new(1, -150, 1, -10), UDim2.fromOffset(10, 5))
			if action and fn then
				button(f, action, UDim2.fromOffset(130, 40), UDim2.new(1, -136, 0, 5), color or BANANA).Activated:Connect(fn)
			end
			f.Parent = list
		end
		if s then
			for _, m in s.members do
				inParty[m.id] = true
			end
			local count = #s.members
			title.Text = if count > 1 then ("Party (%d/4)"):format(count) else "Party"
			if count > 1 then
				for _, m in s.members do
					row((if m.id == s.leader then "Leader: " else "") .. m.name .. (if m.id == player.UserId then " (you)" else ""))
				end
			end
			leaveBtn.Visible = count > 1
			openBtn.Text = if count > 1 then ("Party (%d)"):format(count) else "Party"
		end
		local others: { Player } = {}
		for _, p in Players:GetPlayers() do
			if p ~= player and not inParty[p.UserId] then
				table.insert(others, p)
				checkFriend(p)
			end
		end
		table.sort(others, function(a, b)
			local fa, fb = friends[a.UserId] == true, friends[b.UserId] == true
			if fa ~= fb then
				return fa
			end
			return a.DisplayName < b.DisplayName
		end)
		if #others == 0 then
			row("Nobody else is here yet. Invite your friends!")
		end
		for _, p in others do
			row((if friends[p.UserId] then "★ " else "") .. p.DisplayName, "Invite", BANANA, function()
				Remotes.get("PartyInvite"):FireServer(p.UserId)
			end)
		end
	end

	local function showPopup()
		local s = snap
		if not s then
			popup.Visible = false
			return
		end
		for _, inv in s.invites do
			if not dismissed[inv.id] then
				popText.Text = inv.name .. " invited you to their party"
				popup.Visible = true
				popup:SetAttribute("From", inv.id)
				return
			end
		end
		popup.Visible = false
	end
	joinBtn.Activated:Connect(function()
		local from = popup:GetAttribute("From")
		if typeof(from) == "number" then
			dismissed[from] = true
			Remotes.get("PartyRespond"):FireServer(from, true)
		end
		showPopup()
	end)
	noBtn.Activated:Connect(function()
		local from = popup:GetAttribute("From")
		if typeof(from) == "number" then
			dismissed[from] = true
			Remotes.get("PartyRespond"):FireServer(from, false)
		end
		showPopup()
	end)

	Remotes.get("PartyState").OnClientEvent:Connect(function(s: any)
		if typeof(s) ~= "table" or typeof(s.members) ~= "table" or typeof(s.invites) ~= "table" then
			return
		end
		local live: { [number]: boolean } = {}
		for _, inv in s.invites do
			live[inv.id] = true
		end
		for id in dismissed do
			if not live[id] then
				dismissed[id] = nil -- a fresh invite from them can show again
			end
		end
		snap = s :: Snapshot
		rebuild()
		showPopup()
	end)
	Players.PlayerAdded:Connect(rebuild)
	Players.PlayerRemoving:Connect(function()
		task.defer(rebuild)
	end)

	openBtn.Activated:Connect(function()
		rebuild()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	leaveBtn.Activated:Connect(function()
		Remotes.get("PartyLeave"):FireServer()
	end)
	friendsBtn.Activated:Connect(function()
		task.spawn(function()
			local ok, can = pcall(function()
				return SocialService:CanSendGameInviteAsync(player)
			end)
			if ok and can then
				pcall(function()
					SocialService:PromptGameInvite(player)
				end)
			else
				friendsBtn.Text = "Invites aren't available here"
				task.delay(3, function()
					friendsBtn.Text = "Invite friends to the game"
				end)
			end
		end)
	end)

	-- the Party button hides while you're playing a game
	local function onPlaying()
		local playing = player:GetAttribute("InGame") == true
		openBtn.Visible = not playing
		if playing then
			setOpen(false)
		end
	end
	player:GetAttributeChangedSignal("InGame"):Connect(onPlaying)
	onPlaying()
	rebuild()
	gui.Parent = player:WaitForChild("PlayerGui")
end

return PartyHud
