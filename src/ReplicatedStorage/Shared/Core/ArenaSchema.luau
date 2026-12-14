--!strict
-- Checks a Hunt arena layout (Config/Arenas) and picks the next arena in the rotation.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")

local ArenaSchema = {}

local MIN_SPAWNS = 4
local MONSTER_GAP = 40 -- studs from the cage to every survivor spawn

local function inside(p: any, b: any): boolean
	local hx, hy, hz = b.size[1] / 2, b.size[2] / 2, b.size[3] / 2
	-- rotated blocks are checked by their largest half-width (conservative)
	if b.turn and b.turn % 180 ~= 0 then
		local r = math.max(hx, hz)
		hx, hz = r, r
	end
	return math.abs(p.X - b.at[1]) < hx and math.abs(p.Y - b.at[2]) < hy and math.abs(p.Z - b.at[3]) < hz
end

-- High Water: every map needs dry ground above the last round's tide.
local HighWater = if script then require(script.Parent.Parent.Config.HighWater) else require("../Config/HighWater")
local HighWaterRound = if script then require(script.Parent.HighWaterRound) else require("./HighWaterRound")
local MIN_DRY_SPOTS = 2

local function inBounds(p: any, size: any): boolean
	return math.abs(p.X) < size.X / 2 - 2 and math.abs(p.Z) < size.Z / 2 - 2 and p.Y >= -0.01 and p.Y < size.Y
end

function ArenaSchema.validate(a: any): (boolean, string?)
	if type(a.id) ~= "string" or type(a.name) ~= "string" then
		return false, "id and name needed"
	end
	if type(a.spawns) ~= "table" or #a.spawns < MIN_SPAWNS then
		return false, "needs at least " .. MIN_SPAWNS .. " survivor spawns"
	end
	if a.mode == "HighWater" then
		local finalTide = HighWaterRound.tideFor(HighWater, HighWater.rounds)
		for i, s in a.spawns do
			if not inBounds(s, a.size) then
				return false, "spawn " .. i .. " outside the map"
			end
			if s.Y < HighWaterRound.tideFor(HighWater, 1) + 2 then
				return false, "spawn " .. i .. " under the first tide"
			end
			for _, b in a.blocks do
				if inside(s, b) then
					return false, "spawn " .. i .. " inside a block"
				end
			end
		end
		local dry = 0
		for _, b in a.blocks do
			if not b.kind and b.at[2] + b.size[2] / 2 >= finalTide + 2 then
				dry += 1
			end
		end
		if dry < MIN_DRY_SPOTS then
			return false, "needs dry ground above the last tide"
		end
		return true, nil
	end
	if not inBounds(a.monsterSpawn, a.size) then
		return false, "monster spawn outside the map"
	end
	for i, s in a.spawns do
		if not inBounds(s, a.size) then
			return false, "spawn " .. i .. " outside the map"
		end
		local flatGap = Vec.new(s.X - a.monsterSpawn.X, 0, s.Z - a.monsterSpawn.Z).Magnitude
		if flatGap < MONSTER_GAP then
			return false, "spawn " .. i .. " too close to the monster cage"
		end
		for _, b in a.blocks do
			if inside(s, b) then
				return false, "spawn " .. i .. " inside a block"
			end
		end
	end
	for _, b in a.blocks do
		if inside(a.monsterSpawn + Vec.new(0, 1, 0), b) then
			return false, "monster cage inside a block"
		end
	end
	return true, nil
end

-- A random arena that isn't the one just played (when there's a choice).
function ArenaSchema.pickNext(ids: { string }, last: string?, rng: () -> number): string
	local choices = {}
	for _, id in ids do
		if id ~= last or #ids == 1 then
			table.insert(choices, id)
		end
	end
	return choices[math.clamp(math.floor(rng() * #choices) + 1, 1, #choices)]
end

return ArenaSchema
