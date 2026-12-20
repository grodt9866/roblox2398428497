--!strict
-- Bot monkeys that fill empty spots in a Hunt (Kai, 2026-12-14: "if the lobby isn't full, bots fill the empty
-- spaces... I shouldn't be able to tell who's a bot"). They look like any monkey (random skin and hat, a
-- player-style name), run and hide during the head start, wander, freeze when the sonar is about to ping, and flee
-- when the monster comes close. They're only ever survivors: the monster is always a real player.
-- Each bot has a negative id so it can sit in the round's `alive` list next to real players.
-- Moved by the server along PathfindingService paths (no physics), so they never fight the movement guard.
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Cosmetics = require(Shared.Config.Cosmetics)
local Movement = require(Shared.Config.Movement)
local MonkeyRig = require(Shared.Rig.MonkeyRig)
local SkinBuilder = require(Shared.Rig.SkinBuilder)
local HatBuilder = require(Shared.Rig.HatBuilder)

local HuntBots = {}

local WALK = 13
local RUN = 21
local SCARED_AT = 32 -- studs: the monster this close and the bot runs
local ROOT_UP = Movement.bodyRadius

type Bot = {
	id: number,
	name: string,
	model: Model,
	pos: Vector3, -- feet
	facing: Vector3,
	path: { Vector3 },
	nextPath: number, -- when it may plan again
	planning: boolean,
	scale: number, -- speed scale (roar, snare...)
	scaleUntil: number,
	frozenUntil: number,
}

local bots: { [number]: Bot } = {}
local targets: { Vector3 } = {}
local stepConn: RBXScriptConnection? = nil
local monsterAt: Vector3? = nil
local sonarSoon = false

local FIRST = { "Banana", "Monkey", "Jungle", "Coco", "Swing", "Vine", "Ape", "Chimp", "Treetop", "Fuzzy", "Zippy", "Mango", "Peanut", "Bongo", "Kiwi", "Ninja", "Turbo", "Lil" }
local SECOND = { "Kid", "Man", "Jumper", "King", "Queen", "Boss", "Master", "Dude", "Gamer", "Swinger", "Zoom", "Bean", "Pro", "Star", "Chaser", "Nut" }

local function botName(): string
	local a = FIRST[math.random(1, #FIRST)]
	local b = SECOND[math.random(1, #SECOND)]
	local style = math.random(1, 4)
	if style == 1 then
		return a .. b .. math.random(1, 999)
	elseif style == 2 then
		return (a .. "_" .. b):lower() .. math.random(10, 99)
	elseif style == 3 then
		return a .. b
	end
	return "x" .. a .. b .. "x"
end

local function randomLook(): (string, string?)
	-- mostly everyday skins, now and then a fancy one, like a real server
	local furs, hats = {}, {}
	for _, it in Cosmetics.items do
		if it.kind == "fur" and (not it.crazy or math.random() < 0.15) then
			table.insert(furs, it.id)
		elseif it.kind == "hat" then
			table.insert(hats, it.id)
		end
	end
	local fur = furs[math.random(1, #furs)]
	local hat = if math.random() < 0.5 then hats[math.random(1, #hats)] else nil
	return fur, hat
end

local function build(name: string): Model
	local furId, hatId = randomLook()
	local item = Cosmetics.byId[furId]
	local fur = item and item.fur or { 122, 78, 45 }
	local face = item and item.face or { 232, 201, 160 }
	local model = MonkeyRig.build(Color3.fromRGB(fur[1], fur[2], fur[3]), Color3.fromRGB(face[1], face[2], face[3]))
	for _, c in model:GetChildren() do
		if c.Name:match("^Arm") then
			c:Destroy() -- arms are drawn by each player's own client; bots keep their hands by their sides
		end
	end
	SkinBuilder.apply(model, furId)
	if hatId then
		HatBuilder.attach(model, hatId)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		elseif d:IsA("AlignPosition") then
			d:Destroy()
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayName = name
	end
	model.Name = name
	return model
end

local function place(b: Bot)
	local look = if b.facing.Magnitude > 0.01 then b.facing else Vector3.new(0, 0, -1)
	local root = b.pos + Vector3.new(0, ROOT_UP, 0)
	b.model:PivotTo(CFrame.lookAt(root, root + look))
end

local function plan(b: Bot, goal: Vector3)
	if b.planning then
		return
	end
	b.planning = true
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 1.2, AgentHeight = 3, AgentCanJump = true })
		local ok = pcall(function()
			path:ComputeAsync(b.pos + Vector3.new(0, 1, 0), goal)
		end)
		if ok and path.Status == Enum.PathStatus.Success and bots[b.id] == b then
			local pts = {}
			for _, w in path:GetWaypoints() do
				table.insert(pts, w.Position)
			end
			b.path = pts
		else
			b.nextPath = os.clock() + 1 -- no way there: wait before trying again
		end
		b.planning = false
	end)
end

local function pickGoal(scared: boolean): Vector3?
	if #targets == 0 then
		return nil
	end
	local m = monsterAt
	if scared and m then
		-- the spot furthest from the monster (with a bit of luck, so bots don't all bunch up)
		local best, bestD = targets[1], -1
		for _, t in targets do
			local d = (t - m).Magnitude + math.random() * 15
			if d > bestD then
				best, bestD = t, d
			end
		end
		return best
	end
	local t = targets[math.random(1, #targets)]
	return t + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
end

local function step(dt: number)
	local now = os.clock()
	for _, b in bots do
		if now >= b.scaleUntil then
			b.scale = 1
		end
		local m = monsterAt
		local scared = m ~= nil and (m - b.pos).Magnitude < SCARED_AT
		if sonarSoon and not scared and now >= b.frozenUntil and math.random() < 0.02 then
			b.frozenUntil = now + 3 -- clever monkeys freeze before a sonar ping
		end
		if now < b.frozenUntil and not scared then
			continue
		end
		if now >= b.nextPath and not b.planning and (#b.path == 0 or scared) then
			b.nextPath = now + (if scared then 1.5 else 3 + math.random() * 4)
			local goal = pickGoal(scared)
			if goal then
				plan(b, goal)
			end
		end
		local nxt = b.path[1]
		if nxt then
			local to = nxt - b.pos
			local speed = (if scared then RUN else WALK) * b.scale
			local stepLen = speed * dt
			if to.Magnitude <= stepLen then
				b.pos = nxt
				table.remove(b.path, 1)
			else
				b.pos += to.Unit * stepLen
			end
			local flat = Vector3.new(to.X, 0, to.Z)
			if flat.Magnitude > 0.05 then
				b.facing = flat.Unit
			end
			place(b)
		end
	end
end

-- Fill the round with `count` bots at these spawn spots; `wanderTo` are places they may run to.
function HuntBots.spawn(count: number, spawns: { CFrame }, wanderTo: { Vector3 }): { number }
	HuntBots.clear()
	targets = wanderTo
	local ids = {}
	for i = 1, count do
		local name = botName()
		local at = spawns[((i - 1) % math.max(1, #spawns)) + 1]
		local feet = (if at then at.Position else Vector3.zero) + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3))
		local b: Bot = {
			id = -(100000 + i), -- far from Studio's test players (-1, -2...)
			name = name,
			model = build(name),
			pos = feet,
			facing = Vector3.new(0, 0, -1),
			path = {},
			nextPath = 0,
			planning = false,
			scale = 1,
			scaleUntil = 0,
			frozenUntil = 0,
		}
		place(b)
		CollectionService:AddTag(b.model, "HuntBot") -- caught monkeys can spectate bots like anyone else
		b.model.Parent = workspace
		bots[b.id] = b
		table.insert(ids, b.id)
	end
	if not stepConn then
		stepConn = RunService.Heartbeat:Connect(step)
	end
	return ids
end

function HuntBots.isBot(id: number): boolean
	return id < 0
end

function HuntBots.name(id: number): string?
	local b = bots[id]
	return b and b.name
end

function HuntBots.list(): { [number]: Bot }
	return bots
end

-- Where a bot's body is (for catches and sonar).
function HuntBots.position(id: number): Vector3?
	local b = bots[id]
	return if b then b.pos + Vector3.new(0, ROOT_UP, 0) else nil
end

function HuntBots.model(id: number): Model?
	local b = bots[id]
	return b and b.model
end

function HuntBots.slow(id: number, scale: number, seconds: number)
	local b = bots[id]
	if b then
		b.scale = scale
		b.scaleUntil = os.clock() + seconds
	end
end

-- What the bots know: where the monster is (nil before it's let out) and whether a sonar ping is coming.
function HuntBots.sense(monster: Vector3?, sonarComing: boolean)
	monsterAt = monster
	sonarSoon = sonarComing
end

function HuntBots.remove(id: number)
	local b = bots[id]
	bots[id] = nil
	if b then
		b.model:Destroy()
	end
end

function HuntBots.clear()
	for id in bots do
		HuntBots.remove(id)
	end
	if stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
	monsterAt = nil
end

return HuntBots
