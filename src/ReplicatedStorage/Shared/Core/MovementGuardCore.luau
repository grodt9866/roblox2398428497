--!strict
-- Pure server-side movement check (ARCH §4). The server samples each Root at ~10 Hz and
-- flags steps no legitimate movement could make. Three strikes snap the player back.
export type Caps = { maxSpeed: number, terminal: number }
export type Verdict = { ok: boolean, reason: string?, suspicion: number, resetTo: Vector3? }
export type Guard = {
	last: Vector3?, -- last accepted position
	lastT: number,
	sampleT: number, -- time of the previous sample, accepted or not (for decay)
	prevFall: number, -- downward speed over the last accepted interval
	suspicion: number,
	supportY: number, -- height of the last sample taken near a surface (hands could push off it)
}

local MARGIN = 5 -- studs/s of slack for jitter
local GRAVITY = 120
local DECAY = 0.2 -- suspicion per second
local STRIKES = 3
-- Flying check: with nothing within hand reach, you can only coast upward as far as your launch speed allows
-- (v² / 2g), plus this slack. Wall jumps and wall runs happen next to walls, so they are never limited by it.
local AIR_SLACK = 3

local MovementGuardCore = {}

-- Could anything legitimate move by d in dt? Shared with item path checks (ItemCore).
function MovementGuardCore.stepOk(d: Vector3, dt: number, prevFall: number, caps: Caps): (boolean, string?)
	local horiz = math.sqrt(d.X * d.X + d.Z * d.Z)
	local fall = math.min(prevFall + GRAVITY * dt, caps.terminal)
	if horiz > (caps.maxSpeed + MARGIN) * dt then
		return false, "horizontal"
	elseif d.Y > (caps.maxSpeed + MARGIN) * dt then
		return false, "upward"
	elseif -d.Y > (fall + MARGIN) * dt then
		return false, "downward"
	end
	return true, nil
end

function MovementGuardCore.new(): Guard
	return { last = nil, lastT = 0, sampleT = 0, prevFall = 0, suspicion = 0, supportY = -math.huge }
end

function MovementGuardCore.reset(g: Guard, pos: Vector3)
	g.last = pos
	g.prevFall = 0
	g.suspicion = 0
	g.lastT = -math.huge -- the next sample starts the clock from this baseline
	g.supportY = pos.Y
end

-- supported: the server found a surface within hand reach of the body (nil = unknown, treated as yes).
function MovementGuardCore.sample(g: Guard, t: number, pos: Vector3, caps: Caps, supported: boolean?): Verdict
	local last = g.last
	if last == nil or g.lastT == -math.huge then
		g.last, g.lastT, g.sampleT = pos, t, t
		g.supportY = pos.Y
		return { ok = true, suspicion = g.suspicion }
	end
	if supported ~= false then
		g.supportY = pos.Y
	end
	local dt = t - g.lastT
	if not (dt > 0) then
		return { ok = true, suspicion = g.suspicion }
	end

	local d = pos - last
	local _, reason = MovementGuardCore.stepOk(d, dt, g.prevFall, caps)
	if reason == nil and supported == false then
		local maxRise = caps.maxSpeed * caps.maxSpeed / (2 * GRAVITY) + AIR_SLACK
		if pos.Y - g.supportY > maxRise then
			reason = "flying"
		end
	end

	if reason == nil then
		g.suspicion = math.max(0, g.suspicion - DECAY * (t - g.sampleT))
		g.prevFall = math.max(0, -d.Y / dt)
		g.last, g.lastT, g.sampleT = pos, t, t
		return { ok = true, suspicion = g.suspicion }
	end

	g.suspicion += 1
	g.sampleT = t
	local verdict: Verdict = { ok = false, reason = reason, suspicion = g.suspicion }
	if g.suspicion >= STRIKES then
		verdict.resetTo = last
		g.suspicion = 0
		g.lastT = t
		g.prevFall = 0
	end
	return verdict
end

return MovementGuardCore
