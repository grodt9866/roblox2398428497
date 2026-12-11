--!strict
-- The Listener's mind (SYSTEM_ARCHITECTURE §7): a pure state machine ticked every 0.2 s by MonsterService.
-- Patrol → Investigate(noise) → Search → Patrol; Chase while a player keeps being heard; Capture → Recover.
-- It is blind: it only knows where players are once it hears them (the player list is used for capture
-- contact and for following a player it is already chasing).
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")
local Hearing = if script then require(script.Parent.Hearing) else require("./Hearing")

type Noise = Hearing.Noise
export type State = "Patrol" | "Investigate" | "Search" | "Chase" | "Recover"
export type Order = {
	state: State,
	goal: Vector3?, -- where to move (nil = stay)
	speed: number,
	capture: number?, -- userId caught this tick
	lookAt: Vector3?, -- where the horns point
}
export type Brain = {
	state: State,
	patrol: { Vector3 },
	index: number,
	goal: Vector3?,
	target: number?,
	heardAt: number,
	heardPos: Vector3?,
	targetPos: Vector3?, -- where the chased player was last tick (a big jump = respawned)
	floorY: number, -- the Listener's own floor height: searches happen down here
	searchCenter: Vector3?,
	searchUntil: number,
	wander: Vector3?,
	wanderTurn: number,
	recoverUntil: number,
	lookAt: Vector3?,
}

local GOLDEN = math.pi * (3 - math.sqrt(5)) -- spreads search points evenly around the spot

local MonsterBrain = {}

function MonsterBrain.new(patrol: { Vector3 }): Brain
	return {
		state = "Patrol",
		patrol = patrol,
		index = 1,
		goal = nil,
		target = nil,
		heardAt = -math.huge,
		heardPos = nil,
		targetPos = nil,
		floorY = 0,
		searchCenter = nil,
		searchUntil = 0,
		wander = nil,
		wanderTurn = 0,
		recoverUntil = 0,
		lookAt = nil,
	}
end

local function arrived(pos: Vector3, goal: Vector3, cfg: any): boolean
	local d = goal - pos
	return Vec.new(d.X, 0, d.Z).Magnitude <= cfg.arriveRadius
end

-- A spot at the Listener's own floor height (it can't climb: a noise from a shelf top is searched below).
local function onFloor(b: Brain, p: Vector3): Vector3
	return Vec.new(p.X, b.floorY, p.Z)
end

local function startSearch(b: Brain, now: number, center: Vector3, cfg: any)
	center = onFloor(b, center)
	b.state = "Search"
	b.target = nil
	b.targetPos = nil
	b.searchCenter = center
	b.searchUntil = now + cfg.searchSeconds
	b.wander = center
end

local function order(b: Brain, goal: Vector3?, speed: number, capture: number?): Order
	return { state = b.state, goal = goal, speed = speed, capture = capture, lookAt = b.lookAt }
end

function MonsterBrain.tick(
	b: Brain,
	now: number,
	pos: Vector3,
	heard: Noise?,
	players: { [number]: Vector3 },
	reachable: (Vector3) -> boolean,
	cfg: any,
	hub: Vector3? -- players within cfg.safeRadius of this can't be caught
): Order
	b.floorY = pos.Y
	if b.state == "Recover" then
		if now < b.recoverUntil then
			return order(b, nil, 0, nil)
		end
		b.state = "Patrol"
	end

	-- Contact: anyone this close is caught (except in the hub's safe zone).
	for id, p in players do
		local safe = hub ~= nil and (p - (hub :: Vector3)).Magnitude <= cfg.safeRadius
		if not safe and (p - pos).Magnitude <= cfg.captureRadius then
			b.state = "Recover"
			b.recoverUntil = now + cfg.recoverSeconds
			b.target = nil
			return order(b, nil, 0, id)
		end
	end

	-- Hearing.
	if heard then
		b.lookAt = heard.pos
		local id = heard.userId
		local worthChasing = id ~= nil
			and players[id] ~= nil
			and Hearing.interest(heard, pos, cfg) >= cfg.chaseInterest * heard.loudness * cfg.hearRange
		if b.state == "Chase" and id == b.target then
			b.heardAt, b.heardPos = now, heard.pos
		elseif worthChasing and reachable(players[id :: number]) then
			b.state = "Chase"
			b.target = id
			b.targetPos = players[id :: number]
			b.heardAt, b.heardPos = now, heard.pos
		elseif b.state ~= "Chase" then
			b.state = "Investigate"
			b.goal = onFloor(b, heard.pos)
		end
	end

	if b.state == "Chase" then
		local p = if b.target then players[b.target :: number] else nil
		-- it's blind: a chased player who jumped far between ticks (respawned) is gone, not tracked
		if p and b.targetPos and (p - (b.targetPos :: Vector3)).Magnitude > cfg.respawnJump then
			p = nil
		end
		b.targetPos = p
		if p == nil then
			startSearch(b, now, b.heardPos or pos, cfg) -- the player left or respawned
		elseif now - b.heardAt > cfg.chaseMemory or not reachable(p) then
			startSearch(b, now, b.heardPos or p, cfg) -- went quiet, or climbed out of reach
		else
			return order(b, p, cfg.chaseSpeed, nil)
		end
	end

	if b.state == "Investigate" then
		local g = b.goal :: Vector3
		if arrived(pos, g, cfg) or not reachable(g) then
			startSearch(b, now, g, cfg)
		else
			return order(b, g, cfg.patrolSpeed, nil)
		end
	end

	if b.state == "Search" then
		if now >= b.searchUntil then
			b.state = "Patrol"
		else
			local w = b.wander :: Vector3
			if arrived(pos, w, cfg) or not reachable(w) then
				b.wanderTurn += 1
				local a = b.wanderTurn * GOLDEN
				local r = cfg.searchRadius * (0.5 + 0.5 * ((b.wanderTurn * 0.618) % 1))
				w = (b.searchCenter :: Vector3) + Vec.new(math.cos(a) * r, 0, math.sin(a) * r)
				b.wander = w
			end
			return order(b, w, cfg.patrolSpeed, nil)
		end
	end

	-- Patrol.
	if #b.patrol == 0 then
		return order(b, nil, 0, nil)
	end
	local g = b.patrol[b.index]
	if arrived(pos, g, cfg) or not reachable(g) then
		b.index = b.index % #b.patrol + 1
		g = b.patrol[b.index]
	end
	return order(b, g, cfg.patrolSpeed, nil)
end

return MonsterBrain
