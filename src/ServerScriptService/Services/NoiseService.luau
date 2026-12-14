--!strict
-- The noise system on the server (GDD §5). Movement noise comes from sampling every player's position at
-- 10 Hz (server-measured, so a client can't report itself quiet); items and machines emit events.
-- Monsters drain the queue at their own tick.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Movement = require(Shared.Config.Movement)
local Monsters = require(Shared.Config.Monsters)
local NoiseModel = require(Shared.Core.NoiseModel)
local Hearing = require(Shared.Core.Hearing)

local NoiseService = {}

local SAMPLE = 0.1
local MAX_QUEUE = 200 -- oldest noises are dropped if nobody drains (no monster this run)
local TOUCH_RADIUS = Movement.bodyRadius + 0.6 -- floor under the feet, or a surface you're hand-running on

local queues: { [string]: { Hearing.Noise } } = {} -- one per listener: Hunt sonar, the Salvage Listener
local last: { [Player]: { pos: Vector3, vel: Vector3, at: number } } = {}

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.RespectCanCollide = true

function NoiseService.emit(pos: Vector3, loudness: number, userId: number?)
	if loudness <= 0 then
		return
	end
	for _, queue in queues do
		table.insert(queue, { pos = pos, loudness = math.min(loudness, 1), userId = userId })
		if #queue > MAX_QUEUE then
			table.remove(queue, 1)
		end
	end
end

-- Everything `who` has heard since its last drain (its queue starts at the first drain).
function NoiseService.drain(who: string): { Hearing.Noise }
	local q = queues[who] or {}
	queues[who] = {}
	return q
end

local function touching(root: BasePart): boolean
	local ignore: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	for _, name in { "SalvageItems", "Monsters" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(ignore, f)
		end
	end
	overlap.FilterDescendantsInstances = ignore
	return #workspace:GetPartBoundsInRadius(root.Position, TOUCH_RADIUS, overlap) > 0
end

local function sampleAll()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character.PrimaryPart
		if root then
			local prev = last[player]
			local pos = root.Position
			if prev and now - prev.at > 0 then
				local vel = (pos - prev.pos) / (now - prev.at)
				if vel.Magnitude > Movement.maxFling * 3 then
					vel = Vector3.zero -- a respawn or snap-back, not movement
				end
				local loud = NoiseModel.movement(prev.vel, vel, touching(root :: BasePart), Monsters.noise)
				NoiseService.emit(pos, loud, player.UserId)
				last[player] = { pos = pos, vel = vel, at = now }
			else
				last[player] = { pos = pos, vel = Vector3.zero, at = now }
			end
		end
	end
end

function NoiseService.init()
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(SAMPLE)
			sampleAll()
		end
	end)
end

return NoiseService
