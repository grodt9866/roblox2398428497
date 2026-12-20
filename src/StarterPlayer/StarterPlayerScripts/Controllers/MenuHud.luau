--!strict
-- Lobby menus (v1): Shop (cosmetics for bananas), How to play (shown automatically the first time), Settings
-- (third person, look sensitivity). Your banana count shows on the Shop button. The server owns all of it: this
-- only shows the Profile snapshot and sends requests. The mouse is freed while a menu is open.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local MonsterGear = require(ReplicatedStorage.Shared.Config.MonsterGear)
local Progression = require(ReplicatedStorage.Shared.Core.Progression)
local MonkeyRig = require(ReplicatedStorage.Shared.Rig.MonkeyRig)
local HatBuilder = require(ReplicatedStorage.Shared.Rig.HatBuilder)
local SkinBuilder = require(ReplicatedStorage.Shared.Rig.SkinBuilder)
local ListenerModel = require(ReplicatedStorage.Shared.Rig.ListenerModel)
local Store = require(ReplicatedStorage.Shared.Config.Store)
local MonkeyAbilities = require(ReplicatedStorage.Shared.Config.MonkeyAbilities)
local MarketplaceService = game:GetService("MarketplaceService")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local CameraController = require(script.Parent.CameraController)

local MenuHud = {
	titleUp = true, -- the title screen hides the side buttons
}
local openByName: { [string]: () -> () } = {}
local refreshButtons: () -> () = function() end

-- Open a menu from elsewhere (the title screen): "shop", "help" or "settings".
function MenuHud.open(name: string)
	local f = openByName[name]
	if f then
		f()
	end
end

-- Set by the title screen: show it again so you can pick another mode.
MenuHud.onChangeMode = function() end

-- Call when titleUp changes.
function MenuHud.refresh()
	refreshButtons()
end

local INK = Color3.fromRGB(43, 29, 22)
local CREAM = Color3.fromRGB(255, 250, 240)
local BANANA = Color3.fromRGB(255, 214, 80)
local GREEN = Color3.fromRGB(120, 200, 130)

local player = Players.LocalPlayer

local HOW_TO_PLAY = table.concat({
	"GAME MODES (vote in the lobby: 1 / 2 / 3, d-pad, or tap)",
	"HUNT: one player is the MONSTER. Monkeys: stay free for 2:00. Monster: GRAB every monkey (click or pull a trigger when one is right in front of you).",
	"SALVAGE: grab loot (E) and throw it in the Recycler. Sneak: the Listener hears running.",
	"HIGH WATER: 7 rounds. The tide rises each round: climb high, ride floating crates, stay dry.",
	"",
	"MOVING",
	"W A S D run on your hands. Hold Shift (or click the left stick) to sprint: sprinting is loud!",
	"Left / right mouse (or the triggers) grab with each hand. Look where you want to go and pull to swing.",
	"Space jumps. Jump while holding a wall to kick off it. Run along walls and climb over ledges.",
	"",
	"THE MONSTER",
	"F (or Y) lunges after a short crouch. Every 20 s its sonar shows monkeys who moved or made noise.",
	"Monkeys: when you see \"SONAR in 3\", freeze to stay hidden! G (or d-pad up) throws a decoy noise.",
	"Don't want to be the monster? Turn it off in Settings.",
	"",
	"Earn bananas and XP every game. XP levels you up: Sprout, Climber, Swinger, Canopy, Treetop, Jungle Legend.",
	"Spend bananas in the Shop: monkey skins and hats, and skins and weapons for when you're the monster.",
	"Monkeys can buy one ability in the Shop (Abilities tab) and use it in Hunt with R.",
	"As the monster, pick an attack from the bar: 1 Lunge, 2 Roar (slows monkeys), 3 Echo (sonar now), 4 Snare (trap).",
}, "\n")

type Profile = {
	bananas: number,
	wins: number,
	xp: number?,
	owned: { [string]: boolean },
	equipped: { [string]: string },
	seenTutorial: boolean,
	settings: { thirdPerson: boolean, sensitivity: number },
}

local function button(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.TextColor3 = INK
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = text
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
	local pad = Instance.new("UIPadding", b)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
	b.Parent = parent
	return b
end

local function panel(parent: Instance, title: string): (Frame, TextButton)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(560, 420)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = CREAM
	f.Visible = false
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 16)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -100, 0, 44)
	t.Position = UDim2.fromOffset(16, 8)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextColor3 = INK
	t.Text = title
	t.Parent = f
	local close = button(f, "X", UDim2.fromOffset(56, 56), UDim2.new(1, -64, 0, 8), Color3.fromRGB(240, 120, 110))
	f.Parent = parent
	return f, close
end

function MenuHud.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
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

	-- side buttons (72 px tall for thumbs)
	local shopBtn = button(gui, "Shop", UDim2.fromOffset(150, 72), UDim2.new(0, 12, 0.5, -120), BANANA)
	local helpBtn = button(gui, "How to play", UDim2.fromOffset(150, 72), UDim2.new(0, 12, 0.5, -40), CREAM)
	local setBtn = button(gui, "Settings", UDim2.fromOffset(150, 72), UDim2.new(0, 12, 0.5, 40), CREAM)
	local modeBtn = button(gui, "Change mode", UDim2.fromOffset(150, 72), UDim2.new(0, 12, 0.5, 120), CREAM)
	modeBtn.Activated:Connect(function()
		if player:GetAttribute("InGame") then
			return
		end
		Remotes.get("LeaveMode"):FireServer()
		MenuHud.onChangeMode()
	end)

	-- your level and rank, with an XP bar (top of the screen in the lobby)
	local rankBar = Instance.new("Frame")
	rankBar.AnchorPoint = Vector2.new(0.5, 0)
	rankBar.Position = UDim2.new(0.5, 0, 0, 8)
	rankBar.Size = UDim2.fromOffset(300, 44)
	rankBar.BackgroundColor3 = CREAM
	Instance.new("UICorner", rankBar).CornerRadius = UDim.new(0, 10)
	local fill = Instance.new("Frame")
	fill.Position = UDim2.fromOffset(6, 30)
	fill.Size = UDim2.new(0, 0, 0, 8)
	fill.BorderSizePixel = 0
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	fill.Parent = rankBar
	local rankText = Instance.new("TextLabel")
	rankText.Size = UDim2.new(1, -12, 0, 26)
	rankText.Position = UDim2.fromOffset(6, 2)
	rankText.BackgroundTransparency = 1
	rankText.Font = Enum.Font.FredokaOne
	rankText.TextScaled = true
	rankText.TextColor3 = INK
	rankText.Text = "Level 1: Sprout"
	rankText.Parent = rankBar
	rankBar.Parent = gui

	local profile: Profile? = nil
	local open: Frame? = nil
	local function show(f: Frame?)
		if open then
			open.Visible = false
		end
		open = f
		if f then
			f.Visible = true
		end
		CameraController.mouseFree = f ~= nil
	end

	-- How to play
	local help, helpClose = panel(gui, "How to play")
	local helpText = Instance.new("TextLabel")
	helpText.Size = UDim2.new(1, -32, 1, -76)
	helpText.Position = UDim2.fromOffset(16, 64)
	helpText.BackgroundTransparency = 1
	helpText.Font = Enum.Font.BuilderSans
	helpText.TextScaled = true
	helpText.TextWrapped = true
	helpText.TextXAlignment = Enum.TextXAlignment.Left
	helpText.TextYAlignment = Enum.TextYAlignment.Top
	helpText.TextColor3 = INK
	helpText.Text = HOW_TO_PLAY
	helpText.Parent = help
	local tutorialSent = false
	helpClose.Activated:Connect(function()
		show(nil)
		if profile and not profile.seenTutorial and not tutorialSent then
			tutorialSent = true
			Remotes.get("TutorialSeen"):FireServer()
		end
	end)
	helpBtn.Activated:Connect(function()
		show(if open == help then nil else help)
	end)

	-- Shop
	local shop, shopClose = panel(gui, "Shop")
	shop.Size = UDim2.fromOffset(580, 560)
	-- two tabs (Kai, 2026-12-14): Monkey (skins, hats) and Monster (skins, weapons)
	local monkeyTab = button(shop, "Monkey", UDim2.new(0.25, -14, 0, 48), UDim2.fromOffset(16, 62), BANANA)
	local monsterTab = button(shop, "Monster", UDim2.new(0.25, -14, 0, 48), UDim2.new(0.25, 4, 0, 62), CREAM)
	local abilityTab = button(shop, "Abilities", UDim2.new(0.25, -14, 0, 48), UDim2.new(0.5, -6, 0, 62), CREAM)
	local bananaTab = button(shop, "Get Bananas", UDim2.new(0.25, -14, 0, 48), UDim2.new(0.75, -16, 0, 62), CREAM)
	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -32, 1, -128)
	list.Position = UDim2.fromOffset(16, 118)
	list.BackgroundTransparency = 1
	list.ScrollBarThickness = 8
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(170, 250)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	list.Parent = shop
	local cards: { [string]: { status: TextButton } } = {}
	-- monkey skins and hats first, then the monster's skins and weapons
	local all: { any } = {}
	local itemById: { [string]: any } = {}
	for _, it in Cosmetics.items do
		table.insert(all, it)
	end
	for _, it in MonsterGear.items do
		table.insert(all, it)
	end
	for _, it in MonkeyAbilities.list do
		table.insert(all, it)
	end
	for _, it in all do
		itemById[it.id] = it
	end
	local KIND_LABEL = { fur = "Monkey skin", hat = "Monkey hat", mskin = "Monster skin", mweapon = "Monster weapon", ability = "Monkey ability (Hunt)" }
	local function isMonster(item: any): boolean
		return item.kind == "mskin" or item.kind == "mweapon"
	end
	local previews: { [Frame]: () -> () } = {}
	local function buildPreview(view: ViewportFrame, item: any)
		if item.kind == "ability" then
			local icon = Instance.new("TextLabel")
			icon.Size = UDim2.fromScale(1, 1)
			icon.BackgroundTransparency = 1
			icon.TextScaled = true
			icon.Font = Enum.Font.FredokaOne
			icon.Text = item.icon
			icon.Parent = view
			return
		end
		local world = Instance.new("WorldModel")
		world.Parent = view
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		cam.Parent = view
		view.CurrentCamera = cam
		if isMonster(item) then
			local skin = if item.kind == "mskin" then item else MonsterGear.byId[MonsterGear.defaultSkin]
			local rig = ListenerModel.build(Vector3.zero, {
				hide = skin.hide,
				bone = skin.bone,
				glow = skin.glow,
				weapon = if item.kind == "mweapon" then item.id else nil,
			}, world)
			ListenerModel.pose(rig, Vector3.zero, Vector3.new(0, 0, -1), nil, "Chase", 0.3)
			cam.CFrame = CFrame.lookAt(Vector3.new(13, 9, -16), Vector3.new(0, 4.5, -3))
		else
			local fur = if item.kind == "fur" then item else Cosmetics.byId[Cosmetics.defaultFur]
			local model = MonkeyRig.build(Color3.fromRGB(fur.fur[1], fur.fur[2], fur.fur[3]), Color3.fromRGB(fur.face[1], fur.face[2], fur.face[3]))
			for _, c in model:GetChildren() do
				if c:IsA("Humanoid") or c.Name:match("^Arm") then
					c:Destroy()
				end
			end
			SkinBuilder.apply(model, fur.id)
			if item.kind == "hat" then
				HatBuilder.attach(model, item.id)
			end
			local root = model.PrimaryPart :: BasePart
			for i, side in { "L", "R" } do
				local hand = model:FindFirstChild("Hand" .. side)
				if hand and hand:IsA("BasePart") then
					hand.CFrame = root.CFrame * CFrame.new((i * 2 - 3) * 0.75, 0.1, -0.2)
				end
			end
			model.Parent = world
			local at = root.Position + Vector3.new(0, 0.9, 0)
			cam.CFrame = CFrame.lookAt(at + Vector3.new(2.4, 1.0, -4.4), at)
		end
	end
	local tab = "Monkey"
	local built: { [Frame]: boolean } = {}
	local function showTab(name: string)
		tab = name
		monkeyTab.BackgroundColor3 = if name == "Monkey" then BANANA else CREAM
		monsterTab.BackgroundColor3 = if name == "Monster" then BANANA else CREAM
		bananaTab.BackgroundColor3 = if name == "Bananas" then BANANA else CREAM
		abilityTab.BackgroundColor3 = if name == "Abilities" then BANANA else CREAM
		for _, card in list:GetChildren() do
			if card:IsA("Frame") then
				card.Visible = card:GetAttribute("Tab") == name
			end
		end
		for card, make in previews do
			local on = card:GetAttribute("Tab") == name
			if on and not built[card] then
				built[card] = true
				local ok, err = pcall(make)
				if not ok then
					warn("[Shop] preview: " .. tostring(err))
				end
			end
		end
		list.CanvasPosition = Vector2.zero
	end
	monkeyTab.Activated:Connect(function()
		showTab("Monkey")
	end)
	monsterTab.Activated:Connect(function()
		showTab("Monster")
	end)
	abilityTab.Activated:Connect(function()
		showTab("Abilities")
	end)
	bananaTab.Activated:Connect(function()
		showTab("Bananas")
	end)
	for i, item in all do
		local card = Instance.new("Frame")
		card.LayoutOrder = i
		card.BackgroundColor3 = Color3.fromRGB(245, 236, 220)
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
		-- a sample picture: a little 3D preview, built the first time its tab is shown
		local view = Instance.new("ViewportFrame")
		view.Size = UDim2.new(1, -16, 0, 120)
		view.Position = UDim2.fromOffset(8, 8)
		view.BackgroundColor3 = if isMonster(item) then Color3.fromRGB(70, 66, 64) else Color3.fromRGB(190, 225, 245)
		view.Ambient = Color3.fromRGB(170, 170, 170)
		view.LightColor = Color3.fromRGB(255, 250, 240)
		view.LightDirection = Vector3.new(-1, -1, 1)
		Instance.new("UICorner", view).CornerRadius = UDim.new(0, 8)
		view.Parent = card
		local name = Instance.new("TextLabel")
		name.Size = UDim2.new(1, -16, 0, 26)
		name.Position = UDim2.fromOffset(8, 132)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.BuilderSans
		name.TextScaled = true
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = INK
		name.Text = item.name
		name.Parent = card
		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -16, 0, 40)
		desc.Position = UDim2.fromOffset(8, 158)
		desc.BackgroundTransparency = 1
		desc.Font = Enum.Font.BuilderSans
		desc.TextScaled = true
		desc.TextWrapped = true
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextColor3 = Color3.fromRGB(110, 95, 85)
		desc.Text = KIND_LABEL[item.kind] .. (if item.blurb then ": " .. item.blurb else "")
		desc.Parent = card
		card:SetAttribute(
			"Tab",
			if item.kind == "ability" then "Abilities" elseif isMonster(item) then "Monster" else "Monkey"
		)
		if item.crazy then
			local tag = Instance.new("TextLabel")
			tag.Size = UDim2.fromOffset(74, 24)
			tag.Position = UDim2.fromOffset(12, 12)
			tag.BackgroundColor3 = Color3.fromRGB(230, 40, 90)
			tag.TextColor3 = CREAM
			tag.Font = Enum.Font.FredokaOne
			tag.TextScaled = true
			tag.Text = "CRAZY"
			tag.ZIndex = 3
			Instance.new("UICorner", tag).CornerRadius = UDim.new(0, 6)
			tag.Parent = card
		end
		previews[card] = function()
			buildPreview(view, item)
		end
		local status = button(card, "", UDim2.new(1, -16, 0, 42), UDim2.fromOffset(8, 202), BANANA)
		status.Activated:Connect(function()
			local p = profile
			if not p then
				return
			end
			if not p.owned[item.id] then
				Remotes.get("ShopBuy"):FireServer(item.id)
			elseif item.kind == "hat" and p.equipped.hat == item.id then
				Remotes.get("ShopEquip"):FireServer("none") -- take the hat off
			else
				Remotes.get("ShopEquip"):FireServer(item.id)
			end
		end)
		card.Parent = list
		cards[item.id] = { status = status }
	end
	-- banana packs for Robux (Config/Store, StoreService)
	for i, pack in Store.packs do
		local card = Instance.new("Frame")
		card.LayoutOrder = 1000 + i
		card.BackgroundColor3 = Color3.fromRGB(245, 236, 220)
		card:SetAttribute("Tab", "Bananas")
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
		local pic = Instance.new("TextLabel")
		pic.Size = UDim2.new(1, -16, 0, 120)
		pic.Position = UDim2.fromOffset(8, 8)
		pic.BackgroundColor3 = Color3.fromRGB(255, 230, 140)
		pic.Font = Enum.Font.FredokaOne
		pic.TextScaled = true
		pic.TextColor3 = INK
		pic.Text = string.rep("🍌", math.min(i + 1, 5)) .. "\n" .. pack.bananas
		Instance.new("UICorner", pic).CornerRadius = UDim.new(0, 8)
		pic.Parent = card
		local name = Instance.new("TextLabel")
		name.Size = UDim2.new(1, -16, 0, 30)
		name.Position = UDim2.fromOffset(8, 140)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.BuilderSans
		name.TextScaled = true
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = INK
		name.Text = ("%s: %d bananas"):format(pack.name, pack.bananas)
		name.Parent = card
		local buy = button(card, ("R$ %d"):format(pack.robux), UDim2.new(1, -16, 0, 54), UDim2.fromOffset(8, 186), GREEN)
		buy.Activated:Connect(function()
			if pack.productId == 0 then
				buy.Text = "Coming soon"
				task.delay(2, function()
					buy.Text = ("R$ %d"):format(pack.robux)
				end)
				return
			end
			MarketplaceService:PromptProductPurchase(player, pack.productId)
		end)
		card.Parent = list
	end
	shopClose.Activated:Connect(function()
		show(nil)
	end)
	shopBtn.Activated:Connect(function()
		if open ~= shop then
			showTab(tab)
		end
		show(if open == shop then nil else shop)
	end)

	-- Settings
	local settings, setClose = panel(gui, "Settings")
	local thirdBtn = button(settings, "", UDim2.fromOffset(400, 64), UDim2.fromOffset(16, 80), CREAM)
	local sensLabel = button(settings, "", UDim2.fromOffset(260, 64), UDim2.fromOffset(86, 170), CREAM)
	sensLabel.AutoButtonColor = false
	local minus = button(settings, "-", UDim2.fromOffset(64, 64), UDim2.fromOffset(16, 170), BANANA)
	local plus = button(settings, "+", UDim2.fromOffset(64, 64), UDim2.fromOffset(352, 170), BANANA)
	local monsterBtn = button(settings, "", UDim2.fromOffset(400, 64), UDim2.fromOffset(16, 260), CREAM)
	local noMonster = false
	local function refreshSettings()
		thirdBtn.Text = "Camera: " .. (if CameraController.thirdPerson then "behind you" else "first person")
		sensLabel.Text = ("Look speed: %.1f"):format(CameraController.sensitivity)
		monsterBtn.Text = "Can be the monster: " .. (if noMonster then "NO" else "YES")
	end
	local function saveSettings()
		refreshSettings()
		Remotes.get("SaveSettings"):FireServer({
			thirdPerson = CameraController.thirdPerson,
			sensitivity = CameraController.sensitivity,
			noMonster = noMonster,
		})
	end
	monsterBtn.Activated:Connect(function()
		noMonster = not noMonster
		saveSettings()
	end)
	thirdBtn.Activated:Connect(function()
		CameraController.thirdPerson = not CameraController.thirdPerson
		saveSettings()
	end)
	minus.Activated:Connect(function()
		CameraController.sensitivity = math.max(0.3, math.floor(CameraController.sensitivity * 10 - 1 + 0.5) / 10)
		saveSettings()
	end)
	plus.Activated:Connect(function()
		CameraController.sensitivity = math.min(2, math.floor(CameraController.sensitivity * 10 + 1 + 0.5) / 10)
		saveSettings()
	end)
	setClose.Activated:Connect(function()
		show(nil)
	end)
	setBtn.Activated:Connect(function()
		show(if open == settings then nil else settings)
	end)
	refreshSettings()

	-- menus are for the lobby: hidden while you're playing a game (and behind the title screen's own buttons)
	local function onRole()
		local role = player:GetAttribute("HuntRole")
		local playing = role == "Monster" or role == "Survivor" or player:GetAttribute("InGame") == true
		local side = not playing and not MenuHud.titleUp
		shopBtn.Visible, helpBtn.Visible, setBtn.Visible, modeBtn.Visible = side, side, side, side
		rankBar.Visible = side
		if playing then
			show(nil)
		end
	end
	player:GetAttributeChangedSignal("HuntRole"):Connect(onRole)
	player:GetAttributeChangedSignal("InGame"):Connect(onRole)
	refreshButtons = onRole
	openByName.help = function()
		show(help)
	end
	openByName.settings = function()
		show(settings)
	end
	openByName.shop = function()
		showTab(tab)
		show(shop)
	end
	onRole()

	-- Escape-free close: Backspace / B button closes the open menu
	UserInputService.InputBegan:Connect(function(input)
		if open and (input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.ButtonB) then
			show(nil)
		end
	end)

	local firstProfile = true
	Remotes.get("Profile").OnClientEvent:Connect(function(snap: any)
		if typeof(snap) ~= "table" or typeof(snap.bananas) ~= "number" or typeof(snap.owned) ~= "table" then
			return
		end
		local p = snap :: Profile
		profile = p
		shopBtn.Text = ("Shop  %d bananas"):format(p.bananas)
		local level, into, need = Progression.level(p.xp or 0)
		local rank = Progression.rank(level)
		rankText.Text = ("Level %d: %s   %d / %d XP"):format(level, rank.name, into, need)
		fill.BackgroundColor3 = Color3.fromRGB(rank.color[1], rank.color[2], rank.color[3])
		fill.Size = UDim2.new(math.clamp(into / need, 0, 1), -12, 0, 8)
		for id, c in cards do
			local item = itemById[id]
			if not p.owned[id] and item.level and level < item.level then
				c.status.Text = ("Level %d"):format(item.level)
				c.status.BackgroundColor3 = Color3.fromRGB(210, 200, 185)
			elseif not p.owned[id] then
				c.status.Text = ("Buy: %d"):format(item.price)
				c.status.BackgroundColor3 = if p.bananas >= item.price then BANANA else Color3.fromRGB(210, 200, 185)
			elseif p.equipped[item.kind] == id then
				c.status.Text = if item.kind == "hat" then "Wearing (tap to remove)" else "Wearing"
				c.status.BackgroundColor3 = GREEN
			else
				c.status.Text = if item.kind == "mweapon" or item.kind == "ability" then "Equip" else "Wear"
				c.status.BackgroundColor3 = CREAM
			end
		end
		if firstProfile then
			firstProfile = false
			if typeof(p.settings) == "table" then
				CameraController.thirdPerson = p.settings.thirdPerson == true
				noMonster = (p.settings :: any).noMonster == true
				if typeof(p.settings.sensitivity) == "number" then
					CameraController.sensitivity = math.clamp(p.settings.sensitivity, 0.3, 2)
				end
				refreshSettings()
			end
			if not p.seenTutorial then
				show(help)
			end
		end
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

return MenuHud
