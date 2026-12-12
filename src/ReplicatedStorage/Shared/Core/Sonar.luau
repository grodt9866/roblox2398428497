--!strict
-- The monster's Echo Sonar (GDD §4.2). Every pulse shows the monster roughly where each monkey is who moved or made
-- noise in the last few seconds. Monkeys who froze in time stay hidden.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")
local Hunt = if script then require(script.Parent.Parent.Config.Hunt) else require("../Config/Hunt")
local MOVE_SPEED = Hunt.sonarMoveSpeed

export type Ping = { id: number, pos: Vector3 }
export type Sonar = { lastActive: { [number]: number } }

local Sonar = {}

function Sonar.new(): Sonar
	return { lastActive = {} }
end

-- One sample for a player: flat speed (studs/s) and any noise loudness (0..1) heard at time `now`.
function Sonar.record(sn: Sonar, id: number, now: number, speed: number, loud: number)
	if speed > MOVE_SPEED or loud > 0.05 then
		sn.lastActive[id] = now
	end
end

-- `positions` lists the monkeys that can be pinged (alive survivors) by id. `rng` returns 0..1.
function Sonar.pulse(sn: Sonar, now: number, positions: { [number]: Vector3 }, rng: () -> number, cfg: any): { Ping }
	local pings: { Ping } = {}
	for id, pos in positions do
		local t = sn.lastActive[id]
		if t and now - t <= cfg.sonarWindow then
			local a = rng() * math.pi * 2
			local d = rng() * cfg.sonarJitter
			table.insert(pings, { id = id, pos = pos + Vec.new(math.cos(a) * d, 0, math.sin(a) * d) })
		end
	end
	return pings
end

function Sonar.forget(sn: Sonar, id: number)
	sn.lastActive[id] = nil
end

return Sonar
