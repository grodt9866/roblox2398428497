--!strict
-- The monster's Echo Sonar (GDD §4.2). Every pulse shows the monster roughly where each monkey is who moved or made
-- noise in the last few seconds. Monkeys who froze in time stay hidden.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")
local Hunt = if script then require(script.Parent.Parent.Config.Hunt) else require("../Config/Hunt")
local MOVE_SPEED = Hunt.sonarMoveSpeed

export type Ping = { id: number, pos: Vector3 }
export type Sonar = { lastActive: { [number]: number }, decoys: { { pos: Vector3, at: number } } }

local Sonar = {}

function Sonar.new(): Sonar
	return { lastActive = {}, decoys = {} }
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
	for i = #sn.decoys, 1, -1 do
		local d = sn.decoys[i]
		if now - d.at <= cfg.sonarWindow then
			table.insert(pings, { id = 0, pos = d.pos })
		else
			table.remove(sn.decoys, i)
		end
	end
	return pings
end

-- A monkey threw a decoy: a fake noise that shows on the next pulse (id 0) if it's recent enough.
function Sonar.decoy(sn: Sonar, pos: Vector3, now: number)
	table.insert(sn.decoys, { pos = pos, at = now })
	if #sn.decoys > 20 then
		table.remove(sn.decoys, 1)
	end
end

function Sonar.forget(sn: Sonar, id: number)
	sn.lastActive[id] = nil
end

return Sonar
