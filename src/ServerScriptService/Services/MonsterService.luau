--!strict
-- Runs the Listener during a Salvage run (SYSTEM_ARCHITECTURE §7). The pure MonsterBrain decides every
-- 0.2 s from what NoiseService heard; this module walks an anchored, server-owned model along
-- PathfindingService paths (cached; a goal's path is recomputed at most 2× a second) and handles captures.
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Monsters = require(Shared.Config.Monsters)
local MonsterBrain = require(Shared.Core.MonsterBrain)
local Hearing = require(Shared.Core.Hearing)
local Remotes = require(Shared.Net.Remotes)
local NoiseService = require(script.Parent.NoiseService)
local ItemService = require(script.Parent.ItemService)
local CharacterService = require(script.Parent.CharacterService)
local ListenerModel = require(ReplicatedStorage.Shared.Rig.ListenerModel)

local MonsterService = {}

local THINK = 0.2
local PATH_TTL = 0.5 -- a goal's path is reused this long (≤ 2 recomputes a second)
local PATH_BUDGET = 3 -- path computations per think; beyond that, unknown goals count as reachable
local GRAB_FREEZE = 2 -- seconds a caught player is held before going back to the hub
local MAX_STEP_DT = 0.25 -- a lag spike never moves the Listener more than this much time's worth

type PathEntry = { at: number, waypoints: { Vector3 }? }

local generation = 0 -- each start() bumps this; an old think loop stops when it changes
local rig: ListenerModel.Rig? = nil
local brain: MonsterBrain.Brain? = nil
local pos = Vector3.zero
local facing = Vector3.new(0, 0, -1)
local current: MonsterBrain.Order? = nil
local route: { Vector3 }? = nil
local routeIndex = 1
local routeKey = ""
local paths: { [string]: PathEntry } = {}
local budget = 0
local grabbed: { [number]: boolean } = {}
local heartbeat: RBXScriptConnection? = nil

local path = PathfindingService:CreatePath({
	AgentRadius = 2,
	AgentHeight = 5, -- the model is ~4.7 tall with its horns: never routes under the low shelf boards
	AgentCanJump = false,
	AgentCanClimb = false,
})

local function keyOf(goal: Vector3): string
	return ("%d,%d,%d"):format(math.floor(goal.X / 2), math.floor(goal.Y / 2), math.floor(goal.Z / 2))
end

-- Waypoints from the Listener to `goal`, or nil if there is no way there (e.g. on top of the shelving).
local function pathTo(goal: Vector3): ({ Vector3 }?, boolean)
	local key = keyOf(goal)
	local now = os.clock()
	local cached = paths[key]
	if cached and now - cached.at < PATH_TTL then
		return cached.waypoints, true
	end
	if budget <= 0 then
		return if cached then cached.waypoints else nil, cached ~= nil
	end
	budget -= 1
	local ok = pcall(function()
		path:ComputeAsync(pos + Vector3.new(0, 1, 0), goal)
	end)
	local wps: { Vector3 }? = nil
	if ok and path.Status == Enum.PathStatus.Success then
		local list = {}
		for _, w in path:GetWaypoints() do
			table.insert(list, w.Position)
		end
		wps = list
	end
	paths[key] = { at = now, waypoints = wps }
	return wps, true
end

local function reachable(goal: Vector3): boolean
	local wps, known = pathTo(goal)
	if not known then
		return true -- out of budget this tick: assume yes, check next tick
	end
	return wps ~= nil
end

local function livePlayers(): { [number]: Vector3 }
	local out = {}
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character.PrimaryPart
		if r and not grabbed[p.UserId] and p:GetAttribute("Mode") == "Salvage" then
			out[p.UserId] = r.Position
		end
	end
	return out
end

local function capture(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	if not player or grabbed[userId] then
		return
	end
	grabbed[userId] = true
	ItemService.dropAllFor(player)
	Remotes.get("Toast"):FireClient(player, "The Listener got you! Back to the hub...")
	local character = player.Character
	local root = character and character.PrimaryPart
	if root then
		root.Anchored = true -- held in place for a moment (the grab)
	end
	task.delay(GRAB_FREEZE, function()
		grabbed[userId] = nil
		if player.Parent == Players and player.Character == character then
			CharacterService.spawn(player)
		end
	end)
end

local function think(hub: Vector3, isActive: () -> boolean)
	local b = brain
	if not b then
		return
	end
	local noises = NoiseService.drain("Listener")
	if not isActive() then
		current = nil
		return
	end
	budget = PATH_BUDGET
	local heard = Hearing.pick(noises, pos, Monsters.listener)
	local ord = MonsterBrain.tick(b, os.clock(), pos, heard, livePlayers(), reachable, Monsters.listener, hub)
	current = ord
	if ord.capture then
		capture(ord.capture :: number)
	end
	if ord.goal then
		local key = keyOf(ord.goal :: Vector3)
		if key ~= routeKey or route == nil then
			route = pathTo(ord.goal :: Vector3)
			routeIndex = 2 -- waypoint 1 is where we stand
			routeKey = key
		end
	else
		route = nil
		routeKey = ""
	end
end

local function move(dt: number)
	local r = rig
	local ord = current
	if not r then
		return
	end
	local wps = route
	if ord and wps and ord.speed > 0 then
		local budgetDist = ord.speed * math.min(dt, MAX_STEP_DT)
		while budgetDist > 0 and routeIndex <= #wps do
			local target = wps[routeIndex]
			local d = target - pos
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude <= budgetDist then
				pos = Vector3.new(target.X, target.Y, target.Z)
				budgetDist -= flat.Magnitude
				routeIndex += 1
			else
				facing = flat.Unit
				pos += flat.Unit * budgetDist + Vector3.new(0, d.Y * budgetDist / math.max(flat.Magnitude, 1e-3), 0)
				budgetDist = 0
			end
		end
	end
	ListenerModel.pose(r, pos, facing, if ord then ord.lookAt else nil, if ord then ord.state else nil, os.clock())
end

local function warnNearby()
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character.PrimaryPart
		if root then
			local d = (root.Position - pos).Magnitude
			if d <= Monsters.listener.nearWarning then
				Remotes.get("MonsterNear"):FireClient(p, d)
			end
		end
	end
end

-- Start the Listener for one run. `isActive` says whether the run is in its Active phase.
function MonsterService.start(origin: Vector3, depot: any, isActive: () -> boolean)
	MonsterService.stop()
	generation += 1
	local mine = generation
	local s = depot.salvage
	pos = origin + s.monsterSpawn
	local patrol = {}
	for _, p in s.patrol do
		table.insert(patrol, origin + p)
	end
	brain = MonsterBrain.new(patrol)
	rig = ListenerModel.build(pos)
	paths = {}
	local hub = origin + s.hub
	heartbeat = RunService.Heartbeat:Connect(move)
	task.spawn(function()
		local nextWarn = 0
		while generation == mine do
			think(hub, isActive)
			if current ~= nil and os.clock() >= nextWarn then -- only while the run is Active
				nextWarn = os.clock() + 0.25
				warnNearby()
			end
			task.wait(THINK)
		end
	end)
end

function MonsterService.stop()
	generation += 1
	if heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
	if rig then
		rig.model:Destroy()
		rig = nil
	end
	brain, current, route = nil, nil, nil
	grabbed = {}
	NoiseService.drain("Listener")
end

return MonsterService
