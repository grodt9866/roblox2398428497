--!strict
-- Samples every player's root at 10 Hz and snaps them back after repeated impossible steps
-- (rules in MovementGuardCore). Also accepts Studio-only tuning so the guard matches the client.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Movement = require(Shared.Config.Movement)
local Monsters = require(Shared.Config.Monsters)
local MovementGuardCore = require(Shared.Core.MovementGuardCore)
local Remotes = require(Shared.Net.Remotes)

local MovementGuardService = {}

local INTERVAL = 0.1
local guards: { [Player]: MovementGuardCore.Guard } = {}
local caps = { maxSpeed = Movement.maxFling, terminal = Movement.terminalFall }

local function track(player: Player, character: Model)
	local g = MovementGuardCore.new()
	guards[player] = g
	local root = character.PrimaryPart or character:WaitForChild("HumanoidRootPart", 5)
	if root and root:IsA("BasePart") then
		MovementGuardCore.reset(g, root.Position)
	end
end

-- Is there anything within hand reach of the body? (Wall runs, wall jumps and climbing all happen next to
-- something; rising with nothing near you is flying.) Players and loose loot don't count.
local SUPPORT_RADIUS = Movement.reach + Movement.bodyRadius + 1.5
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.RespectCanCollide = true

local function supported(root: BasePart): boolean
	local ignore: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local loot = workspace:FindFirstChild("SalvageItems")
	if loot then
		table.insert(ignore, loot)
	end
	overlap.FilterDescendantsInstances = ignore
	return #workspace:GetPartBoundsInRadius(root.Position, SUPPORT_RADIUS, overlap) > 0
end

local function sampleAll()
	local now = os.clock()
	for player, g in guards do
		local character = player.Character
		local root = character and character.PrimaryPart
		if character and root then
			local v = MovementGuardCore.sample(g, now, root.Position, caps, supported(root :: BasePart))
			if v.resetTo then
				warn(("[MovementGuard] %s reset (%s)"):format(player.Name, v.reason or "?"))
				character:PivotTo(CFrame.new(v.resetTo :: Vector3))
				root.AssemblyLinearVelocity = Vector3.zero
				MovementGuardCore.reset(g, v.resetTo :: Vector3)
			end
		end
	end
end

local lastTuning: { [Player]: number } = {}
local function onTuning(player: Player, values: any)
	if not RunService:IsStudio() then
		return
	end
	local now = os.clock()
	if lastTuning[player] and now - lastTuning[player] < 0.5 then -- rate limit: 2/s
		return
	end
	lastTuning[player] = now
	if typeof(values) ~= "table" then
		return
	end
	local maxFling = values.maxFling
	if typeof(maxFling) == "number" and maxFling == maxFling and maxFling >= 10 and maxFling <= 120 then
		caps.maxSpeed = maxFling
	end
	-- Listener tuning from the F2 panel (Studio only)
	local l = values.listener
	if typeof(l) == "table" then
		for key, range in { patrolSpeed = { 0, 30 }, chaseSpeed = { 0, 40 }, hearRange = { 0, 200 } } do
			local v = l[key]
			if typeof(v) == "number" and v == v and v >= range[1] and v <= range[2] then
				local listenerAny: any = Monsters.listener
				listenerAny[key] = v
			end
		end
	end
end

-- Round caps (RoundSetup guardCaps), e.g. raised for Turbo.
function MovementGuardService.setCaps(newCaps: { maxSpeed: number, terminal: number })
	caps.maxSpeed = newCaps.maxSpeed
	caps.terminal = newCaps.terminal
end

function MovementGuardService.init()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(c)
			track(player, c)
		end)
		player.CharacterRemoving:Connect(function()
			guards[player] = nil
		end)
		if player.Character then
			task.spawn(track, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		guards[p] = nil
		lastTuning[p] = nil
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= INTERVAL then
			acc = 0
			sampleAll()
		end
	end)
	Remotes.get("TuningApplied").OnServerEvent:Connect(onTuning)
end

return MovementGuardService
