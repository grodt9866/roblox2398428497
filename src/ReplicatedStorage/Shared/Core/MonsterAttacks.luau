--!strict
-- The monster's attack cooldowns (pure: the server runs this, HuntService does the effects).
local MonsterGear = if script then require(script.Parent.Parent.Config.MonsterGear) else require("../Config/MonsterGear")

export type State = { level: number, stats: MonsterGear.Stats, lastUsed: { [string]: number } }

local MonsterAttacks = {}

function MonsterAttacks.new(level: number, weaponId: string?): State
	return { level = level, stats = MonsterGear.stats(weaponId), lastUsed = {} }
end

function MonsterAttacks.cooldown(s: State, id: string): number
	local a = MonsterGear.attackById[id]
	if not a then
		return math.huge
	end
	return if id == "lunge" then s.stats.lungeCooldown else a.cooldown
end

-- Seconds until this attack can be used (0 = ready); math.huge if it's locked or unknown.
function MonsterAttacks.readyIn(s: State, id: string, now: number): number
	local a = MonsterGear.attackById[id]
	if not a or s.level < a.level then
		return math.huge
	end
	local last = s.lastUsed[id]
	if not last then
		return 0
	end
	return math.max(0, MonsterAttacks.cooldown(s, id) - (now - last))
end

-- Try to use an attack; true if it fires (and starts its cooldown).
function MonsterAttacks.use(s: State, id: string, now: number): boolean
	if MonsterAttacks.readyIn(s, id, now) > 0 then
		return false
	end
	s.lastUsed[id] = now
	return true
end

return MonsterAttacks
