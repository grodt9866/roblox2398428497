--!strict
-- Hunt round HUD (Phase 3c): phase banner and timer, your role, monkeys left, the monkeys' Decoy (G, d-pad up, or the touch button), the monster's Lunge (F, gamepad Y, or
-- the touch button) and its sonar pings (drawn in the world, only on the monster's screen), and spectating after you
-- are caught. Fonts: Fredoka for headings, Builder Sans for text (ART_DIRECTION).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Hunt = require(ReplicatedStorage.Shared.Config.Hunt)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local CameraController = require(script.Parent.CameraController)
local LocomotionController = require(script.Parent.LocomotionController)
local TouchControls = require(script.Parent.TouchControls)

local HuntHud = {}

local INK = Color3.fromRGB(43, 29, 22)
local CREAM = Color3.fromRGB(255, 250, 240)
local DANGER = Color3.fromRGB(200, 40, 40)

local player = Players.LocalPlayer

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

type Snapshot = {
	phase: string,
	secondsLeft: number,
	role: string,
	survivors: number,
	players: number,
	minPlayers: number,
	monsterName: string,
	winner: string,
	sonarIn: number,
}

function HuntHud.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "HuntHud"
	gui.ResetOnSpawn = false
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

	local banner = label(gui, Enum.Font.FredokaOne, UDim2.fromOffset(420, 40), UDim2.new(0.5, 0, 0, 8))
	local info = label(gui, Enum.Font.BuilderSans, UDim2.fromOffset(360, 30), UDim2.new(0.5, 0, 0, 54))
	local spectate = label(gui, Enum.Font.BuilderSans, UDim2.fromOffset(460, 30), UDim2.new(0.5, 0, 1, -110))
	spectate.Visible = false

	local lungeButton = Instance.new("TextButton")
	lungeButton.Size = UDim2.fromOffset(96, 96)
	lungeButton.Position = UDim2.new(1, -230, 1, -230)
	lungeButton.BackgroundColor3 = DANGER
	lungeButton.TextColor3 = CREAM
	lungeButton.Font = Enum.Font.FredokaOne
	lungeButton.TextScaled = true
	lungeButton.Text = "Lunge"
	lungeButton.Visible = false
	Instance.new("UICorner", lungeButton).CornerRadius = UDim.new(1, 0)
	lungeButton.Parent = gui

	local decoyButton = Instance.new("TextButton")
	decoyButton.Size = UDim2.fromOffset(96, 96)
	decoyButton.Position = UDim2.new(1, -230, 1, -230)
	decoyButton.BackgroundColor3 = Color3.fromRGB(255, 214, 80)
	decoyButton.TextColor3 = INK
	decoyButton.Font = Enum.Font.FredokaOne
	decoyButton.TextScaled = true
	decoyButton.Text = "Decoy"
	decoyButton.Visible = false
	Instance.new("UICorner", decoyButton).CornerRadius = UDim.new(1, 0)
	decoyButton.Parent = gui

	local nextButton = Instance.new("TextButton")
	nextButton.Size = UDim2.fromOffset(150, 72)
	nextButton.Position = UDim2.new(0.5, -75, 1, -76)
	nextButton.BackgroundColor3 = CREAM
	nextButton.TextColor3 = INK
	nextButton.Font = Enum.Font.FredokaOne
	nextButton.TextScaled = true
	nextButton.Text = "Watch next"
	nextButton.Visible = false
	Instance.new("UICorner", nextButton).CornerRadius = UDim.new(0, 12)
	nextButton.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local state: Snapshot? = nil
	local lastLunge = -math.huge
	local function askLunge()
		if state and state.role == "Monster" and state.phase == "Hunt" and os.clock() - lastLunge >= Hunt.lungeCooldown then
			lastLunge = os.clock()
			Remotes.get("Lunge"):FireServer()
		end
	end
	lungeButton.Activated:Connect(askLunge)
	local decoyReadyAt = 0
	local function askDecoy()
		if state and state.role == "Survivor" and state.phase == "Hunt" and os.clock() >= decoyReadyAt then
			decoyReadyAt = os.clock() + 1 -- until the server confirms
			Remotes.get("Decoy"):FireServer()
		end
	end
	decoyButton.Activated:Connect(askDecoy)
	Remotes.get("Decoy").OnClientEvent:Connect(function(cooldown: any)
		if typeof(cooldown) == "number" and cooldown >= 0 and cooldown <= 120 then
			decoyReadyAt = os.clock() + cooldown
		end
	end)
	Remotes.get("Lunge").OnClientEvent:Connect(function(windup: any, speed: any)
		if typeof(windup) == "number" and windup >= 0 and windup <= 2 then
			lastLunge = os.clock()
			local sp = if typeof(speed) == "number" and speed >= 20 and speed <= 45 then speed else nil
			LocomotionController.lunge(windup, sp)
		end
	end)

	-- spectating: cycle through the monkeys still free
	local watchIndex = 1
	local function survivors(): { BasePart }
		local list = {}
		for _, p in Players:GetPlayers() do
			local r = p.Character and p.Character.PrimaryPart
			if r and p:GetAttribute("HuntRole") == "Survivor" then
				table.insert(list, r)
			end
		end
		for _, m in CollectionService:GetTagged("HuntBot") do
			if m:IsA("Model") and m.PrimaryPart then
				table.insert(list, m.PrimaryPart)
			end
		end
		return list
	end
	local function watchNext()
		watchIndex += 1
	end
	nextButton.Activated:Connect(watchNext)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.DPadUp then
			askDecoy()
		elseif input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Right or input.KeyCode == Enum.KeyCode.DPadRight then
			watchNext()
		end
	end)

	-- sonar pings: tall red columns in the world, only on the monster's screen, fading out
	local pingFolder = Instance.new("Folder")
	pingFolder.Name = "SonarPings"
	pingFolder.Parent = workspace
	local pings: { { part: BasePart, born: number } } = {}
	Remotes.get("SonarPing").OnClientEvent:Connect(function(list: any)
		if typeof(list) ~= "table" or #list > 20 then
			return
		end
		for _, pos in list do
			if typeof(pos) == "Vector3" then
				local p = Instance.new("Part")
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Shape = Enum.PartType.Cylinder
				p.Size = Vector3.new(40, 3, 3)
				p.CFrame = CFrame.new(pos + Vector3.new(0, 18, 0)) * CFrame.Angles(0, 0, math.rad(90))
				p.Material = Enum.Material.Neon
				p.Color = DANGER
				p.Transparency = 0.3
				p.Parent = pingFolder
				table.insert(pings, { part = p, born = os.clock() })
			end
		end
	end)

	Remotes.get("HuntState").OnClientEvent:Connect(function(snap: any)
		if typeof(snap) == "table" and typeof(snap.phase) == "string" and typeof(snap.secondsLeft) == "number" then
			state = snap :: Snapshot
		end
	end)

	-- the monster doesn't see its own big body from the inside
	local function hideOwnBody()
		local folder = workspace:FindFirstChild("Monsters")
		local mine = folder and folder:FindFirstChild("Monster_" .. player.Name)
		if mine then
			for _, d in mine:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = 1
				end
			end
		end
	end

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for i = #pings, 1, -1 do
			local age = now - pings[i].born
			if age >= Hunt.sonarShow then
				pings[i].part:Destroy()
				table.remove(pings, i)
			else
				pings[i].part.Transparency = 0.3 + 0.7 * (age / Hunt.sonarShow)
			end
		end

		-- only for players who picked Hunt (the other modes have their own banners)
		gui.Enabled = player:GetAttribute("Mode") == "Hunt"
		local s = state
		if not s then
			banner.Text = "Hunt"
			info.Text = "Connecting..."
			return
		end
		local monster = s.role == "Monster"
		local running = s.phase == "HeadStart" or s.phase == "Hunt"
		if s.phase == "Waiting" then
			banner.Text = "Hunt: waiting for players"
			info.Text = ("%d / %d players picked Hunt"):format(s.players, s.minPlayers)
		elseif s.phase == "Intermission" then
			banner.Text = "Next Hunt in " .. fmtTime(s.secondsLeft)
			info.Text = "One of you will be the monster..."
		elseif s.phase == "HeadStart" then
			banner.Text = if monster
				then "You are the MONSTER! Out in " .. fmtTime(s.secondsLeft)
				else s.monsterName .. " is the monster! Hide: " .. fmtTime(s.secondsLeft)
			local arena = workspace:GetAttribute("HuntArena")
			info.Text = (if typeof(arena) == "string" then arena .. ": " else "")
				.. (if monster then "catch every monkey in 2:00" else "survive 2:00 (G throws a decoy noise)")
		elseif s.phase == "Hunt" then
			banner.Text = (if monster then "Click to grab them! " else "Survive! ") .. fmtTime(s.secondsLeft)
			local sonar = if s.sonarIn >= 0 and s.sonarIn <= 3
				then (if monster then " · sonar in " else " · SONAR in ") .. s.sonarIn .. (if monster then "" else ": freeze!")
				else ""
			info.Text = ("%d monkeys left"):format(s.survivors) .. sonar
		elseif s.phase == "Results" then
			banner.Text = if s.winner == "Monster" then "The monster wins!" else "The monkeys win!"
			info.Text = "Back to the lobby in " .. fmtTime(s.secondsLeft)
		end
		banner.BackgroundColor3 = if monster and running then DANGER else CREAM
		banner.TextColor3 = if monster and running then CREAM else INK

		lungeButton.Visible = false -- the monster's attack bar (MonsterAttackHud) does this now
		decoyButton.Visible = s.role == "Survivor" and s.phase == "Hunt" and TouchControls.enabled
		decoyButton.Text = if now < decoyReadyAt then tostring(math.ceil(decoyReadyAt - now)) else "Decoy"
		lungeButton.Text = if now - lastLunge < Hunt.lungeCooldown
			then tostring(math.ceil(Hunt.lungeCooldown - (now - lastLunge)))
			else "Lunge"
		if monster and running then
			hideOwnBody()
		end

		-- spectating after you are caught (or when you joined mid-round)
		local watching = s.role == "Spectator" and running and not (player.Character and player.Character.PrimaryPart)
		spectate.Visible = watching
		nextButton.Visible = watching
		if watching then
			local list = survivors()
			if #list > 0 then
				watchIndex = ((watchIndex - 1) % #list) + 1
				CameraController.follow = list[watchIndex]
				local who = Players:GetPlayerFromCharacter(list[watchIndex].Parent)
				spectate.Text = "You were caught: watching " .. (if who then who.DisplayName else "a monkey") .. " (E / Next)"
			else
				CameraController.follow = nil
				spectate.Text = "You were caught: spectating"
			end
		else
			CameraController.follow = nil
		end
	end)
end

return HuntHud
