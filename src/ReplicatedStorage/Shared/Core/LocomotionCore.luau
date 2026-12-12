--!strict
-- Pure arm-locomotion physics (no Instances). Adapted from the Gorilla Locomotion idea:
-- a planted hand stays put, so moving the hand target moves the body the opposite way.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")

export type Hit = { position: Vector3, normal: Vector3, slippery: boolean } -- position = sphere CENTER at contact
export type World = { sphereCast: (from: Vector3, to: Vector3, radius: number) -> Hit? }
export type HandIntent = { offset: Vector3, grip: boolean } -- desired hand position relative to the root, world axes
-- noFling: releases give no fling multiplier (assisted running, so letting go of the stick stops you).
-- move: the stick in world space (flat, 0..1); steering away from a wall ends a wall run.
export type Input = {
	left: HandIntent,
	right: HandIntent,
	jump: boolean,
	aim: Vector3,
	noFling: boolean?,
	move: Vector3?,
}
export type WallRun = { normal: Vector3, start: Vector3, time: number } -- normals: flat, pointing out of the wall
-- grab: how far the hand target was from the grab point at the moment of grabbing; only target
-- motion after that moves the body.
export type HandState = { pos: Vector3, planted: boolean, slippery: boolean, grab: Vector3 }
export type State = {
	root: Vector3,
	vel: Vector3,
	left: HandState,
	right: HandState,
	history: { Vector3 },
	coyote: number,
	wasPlanted: boolean,
	plantedFor: number, -- seconds the hands have held on (a quick tap gets no release fling)
	grounded: boolean,
	groundSlippery: boolean,
	wallTimer: number, -- wall-jump cooldown left
	wallJumps: number, -- wall jumps left before you must land or grab
	noGrab: number, -- after a jump, hands can't grab for this long
	wallRun: WallRun?, -- set while wall running
	lastRunNormal: Vector3?, -- the wall of the last wall run: no second run on it until you land or touch another
	wallRunEnd: string?, -- why the last wall run ended (for tests and tuning)
	mantle: Mantle?, -- set while climbing over a ledge
}
export type Mantle = { from: Vector3, to: Vector3, dir: Vector3, time: number }

local ZERO = Vec.new(0, 0, 0)
local UP = Vec.new(0, 1, 0)
local MAX_SUBSTEPS = 60
-- Contact gap: stop this far short of a surface, so the next cast does not start inside it
-- (workspace:Spherecast ignores parts it starts in).
local GAP = 0.03
-- Casts use a radius this much smaller, so a sphere resting exactly on a surface (or sunk in by
-- float error) does not start inside it. With GAP == SKIN, contact ends at the true radius.
local SKIN = 0.03

local function backoff(from: Vector3, contact: Vector3): Vector3
	local v = contact - from
	local m = v.Magnitude
	if m <= GAP then
		return from
	end
	return contact - v * (GAP / m)
end

local LocomotionCore = {}

local function clampMag(v: Vector3, m: number): Vector3
	local mag = v.Magnitude
	if mag > m then
		return v * (m / mag)
	end
	return v
end

function LocomotionCore.new(root: Vector3): State
	return {
		root = root,
		vel = ZERO,
		left = { pos = root, planted = false, slippery = false, grab = ZERO },
		right = { pos = root, planted = false, slippery = false, grab = ZERO },
		history = {},
		coyote = 0,
		wasPlanted = false,
		plantedFor = 0,
		grounded = false,
		groundSlippery = false,
		wallTimer = 0,
		wallJumps = math.huge, -- refilled from cfg on first ground/grab
		noGrab = 0,
		wallRun = nil,
		lastRunNormal = nil,
	}
end

-- Moves a sphere by `delta`; on contact it slides along the surface once.
-- Returns the new centre and the first hit, if any.
local function sweep(from: Vector3, delta: Vector3, radius: number, world: World): (Vector3, Hit?)
	if delta.Magnitude < 1e-9 then
		return from, nil
	end
	local hit = world.sphereCast(from, from + delta, radius - SKIN)
	if not hit then
		return from + delta, nil
	end
	local at = backoff(from, hit.position)
	local rest = from + delta - at
	local slide = rest - hit.normal * rest:Dot(hit.normal)
	if slide.Magnitude < 1e-6 then
		return at, hit
	end
	local second = world.sphereCast(at, at + slide, radius - SKIN)
	return if second then backoff(at, second.position) else at + slide, hit
end

local function sweepBody(root: Vector3, delta: Vector3, world: World, cfg: any): (Vector3, Hit?)
	return sweep(root, delta, cfg.bodyRadius, world)
end

-- Updates one hand. Returns the body correction it asks for (nil if it pushes nothing).
local function stepHand(s: State, hand: HandState, intent: HandIntent, shoulder: Vector3, world: World, cfg: any): Vector3?
	if s.noGrab > 0 then
		intent = { offset = intent.offset, grip = false }
	end
	local desired = s.root + shoulder + clampMag(intent.offset - shoulder, cfg.reach)
	if hand.planted and intent.grip then
		local correction = hand.pos - desired - hand.grab
		if hand.slippery then
			hand.pos -= correction * (1 - cfg.slipperyFactor)
			correction *= cfg.slipperyFactor
		end
		return correction
	end
	hand.planted = false
	local probe = desired
	if intent.grip then
		-- Grip skin: a gripping hand that just touches a surface still grabs it.
		local arm = desired - (s.root + shoulder)
		if arm.Magnitude > 1e-6 then
			probe = desired + arm.Unit * cfg.gripSkin
		end
	end
	local hit = world.sphereCast(hand.pos, probe, cfg.handRadius - SKIN)
	if not hit then
		hand.pos = desired
		return nil
	end
	if not intent.grip then
		hand.pos = sweep(hand.pos, desired - hand.pos, cfg.handRadius, world)
		return nil
	end
	hand.pos = backoff(hand.pos, hit.position)
	hand.grab = hand.pos - desired
	hand.planted = true
	hand.slippery = hit.slippery
	-- A fresh grab moves nothing: the body only follows hand motion after this. (Applying the
	-- penetration here turned one-frame snaps into fake speed, and letting go flung you.)
	return ZERO
end

local function averageHistory(history: { Vector3 }): Vector3
	if #history == 0 then
		return ZERO
	end
	local sum = ZERO
	for _, v in history do
		sum += v
	end
	return sum / #history
end

local function flatOf(v: Vector3): Vector3
	return Vec.new(v.X, 0, v.Z)
end

local function endWallRun(s: State, cfg: any, pop: boolean, why: string)
	s.wallRunEnd = why
	local wr = s.wallRun
	if wr and pop then
		s.vel += wr.normal * cfg.wallRunPopOff
	end
	s.wallRun = nil
end

-- Hands while wall running: the wall-side hand rides on the wall, trailing behind; the other rests.
-- Visual only (not planted), so hand physics doesn't fight the run.
local function wallRunHands(s: State, cfg: any)
	local wr = s.wallRun :: WallRun
	local n = wr.normal
	local along = flatOf(s.vel)
	along = if along.Magnitude > 1e-6 then along.Unit else ZERO
	local leftNearer = cfg.shoulderOffsetL:Dot(-n) >= cfg.shoulderOffsetR:Dot(-n)
	local wallHand, other = if leftNearer then s.left else s.right, if leftNearer then s.right else s.left
	local otherShoulder = if leftNearer then cfg.shoulderOffsetR else cfg.shoulderOffsetL
	wallHand.pos = s.root - n * (cfg.bodyRadius - cfg.handRadius) - along * 0.6 + UP * 0.4
	other.pos = s.root + otherShoulder + Vec.new(0, -0.9, 0)
	for _, hand in { s.left, s.right } do
		hand.planted = false
	end
end

local function wallRunSubstep(s: State, input: Input, world: World, h: number, cfg: any)
	local wr = s.wallRun :: WallRun
	wr.time += h
	local n = wr.normal
	local flat = flatOf(s.vel)
	local along = flat - n * flat:Dot(n)
	local move = input.move or ZERO
	if wr.time >= cfg.wallRunTime then
		endWallRun(s, cfg, true, "time") -- out of time: slide off
		return false
	end
	if along.Magnitude < cfg.wallRunExitSpeed then
		endWallRun(s, cfg, true, "slow")
		return false
	end
	if flatOf(move):Dot(n) > cfg.wallRunSteerOff then
		endWallRun(s, cfg, true, "steer") -- steered away from the wall
		return false
	end
	-- a slight drop: vertical speed eases toward -wallRunDrop
	local vy = s.vel.Y + (-cfg.wallRunDrop - s.vel.Y) * math.min(1, h * 6)
	local newRoot, hit = sweepBody(s.root, (along - n * cfg.wallRunStick + UP * vy) * h, world, cfg)
	local advanced = (newRoot - s.root):Dot(along.Unit)
	s.root = newRoot
	s.vel = along + UP * vy
	if advanced < along.Magnitude * h * 0.3 then
		-- something ahead (a ledge or a block on the wall) stopped you: let go instead of pinning you to it
		s.vel = UP * vy
		endWallRun(s, cfg, false, "blocked")
		return false
	end
	s.coyote = 0
	s.grounded = false
	local floor = world.sphereCast(s.root, s.root + Vec.new(0, -cfg.groundProbe, 0), cfg.bodyRadius - SKIN)
	if (hit and hit.normal.Y > 0.5) or (floor and floor.normal.Y > 0.5) then
		s.grounded = true
		s.vel = along
		endWallRun(s, cfg, false, "landed") -- landed (the wall may have been touched first in this step)
		return false
	end
	-- still on the wall? (it may end, or bend a little: follow it)
	local probe = world.sphereCast(s.root, s.root - n * cfg.wallProbe, cfg.bodyRadius - SKIN)
	if not probe or math.abs(probe.normal.Y) >= 0.3 then
		endWallRun(s, cfg, false, "wall gone") -- ran off the end of the wall
		return false
	end
	local pn = flatOf(probe.normal)
	if pn.Magnitude < 1e-6 or pn.Unit:Dot(wr.start) < 0.9 then
		endWallRun(s, cfg, false, "corner") -- a sharp corner (the wall's end): don't wrap around it
		return false
	end
	wr.normal = pn.Unit -- follow gentle bends
	wallRunHands(s, cfg)
	return true
end

-- Airborne hit on a steep wall: start a wall run if fast enough, at a slant, and on a fresh wall.
local function tryStartWallRun(s: State, before: Vector3, hit: Hit, cfg: any)
	if math.abs(hit.normal.Y) >= 0.3 or s.grounded then
		return
	end
	local n = flatOf(hit.normal)
	if n.Magnitude < 1e-6 then
		return
	end
	n = n.Unit
	local flat = flatOf(before)
	local speed = flat.Magnitude
	if speed < cfg.wallRunMinSpeed then
		return
	end
	if math.abs(flat.Unit:Dot(n)) > math.sin(math.rad(cfg.wallRunMaxAngle)) then
		return -- too steep: a head-on hit is a bump, not a run
	end
	local last = s.lastRunNormal
	if last and last:Dot(n) > 0.9 then
		return -- already ran on this wall since you last landed
	end
	local along = flat - n * flat:Dot(n)
	if along.Magnitude < 1e-6 then
		return
	end
	-- turn your whole speed along the wall (capped), keep only a little upward speed
	along = along.Unit * math.min(speed, cfg.maxFling)
	local vy = math.clamp(before.Y, -cfg.wallRunDrop, cfg.wallRunMaxRise)
	s.vel = along + UP * vy
	s.wallRun = { normal = n, start = n, time = 0 }
	s.lastRunNormal = n
	s.coyote = 0
end

-- In the air, turn the flat velocity toward the look direction at airTurnRate, keeping most of the speed.
local function airSteer(s: State, aim: Vector3, h: number, cfg: any)
	local look = flatOf(aim)
	local flat = flatOf(s.vel)
	local speed = flat.Magnitude
	if look.Magnitude < 0.1 or speed < 1 or cfg.airTurnRate <= 0 then
		return -- looking straight up/down, or barely moving: nothing to steer
	end
	look = look.Unit
	local dir = flat / speed
	local angle = math.acos(math.clamp(dir:Dot(look), -1, 1))
	if angle < 1e-4 then
		return
	end
	local turn = math.min(angle, math.rad(cfg.airTurnRate) * h)
	local side = look - dir * dir:Dot(look)
	side = if side.Magnitude > 1e-6 then side.Unit else UP:Cross(dir).Unit -- exactly behind: turn either way
	local newDir = dir * math.cos(turn) + side * math.sin(turn)
	local newSpeed = speed * (1 - (1 - cfg.airTurnKeep) * turn / math.pi)
	s.vel = newDir * newSpeed + UP * s.vel.Y
end

-- Climb over a ledge: pressing toward a wall whose top is within reach, with room to stand on it.
local function tryMantle(s: State, move: Vector3, world: World, cfg: any): boolean
	local m = flatOf(move)
	if m.Magnitude < 0.3 or s.wallRun then
		return false
	end
	m = m.Unit
	local r = cfg.bodyRadius - SKIN
	local wall = world.sphereCast(s.root, s.root + m * cfg.mantleReach, r)
	if not wall or math.abs(wall.normal.Y) >= 0.3 then
		return false
	end
	local inward = flatOf(wall.normal) * -1
	if inward.Magnitude < 1e-6 then
		return false
	end
	inward = inward.Unit
	-- room above you, then room over the top, then find the top surface
	local high = s.root + UP * cfg.mantleHeight
	if world.sphereCast(s.root, high, r) then
		return false
	end
	local over = high + inward * (cfg.bodyRadius * 2 + 0.2)
	if world.sphereCast(high, over, r) then
		return false -- the wall goes higher than you can climb over
	end
	local top = world.sphereCast(over, over - UP * (cfg.mantleHeight + 0.5), r)
	if not top or top.normal.Y < 0.7 then
		return false
	end
	local to = top.position + UP * SKIN
	if to.Y - s.root.Y < cfg.mantleMinRise then
		return false -- just a lip: walk or slide over it
	end
	s.mantle = { from = s.root, to = to, dir = inward, time = 0 }
	s.wallRun = nil
	s.left.planted, s.right.planted = false, false
	s.wasPlanted = false
	s.history = {}
	return true
end

-- Mantle motion: up first, then over the edge. Hands can't grab until you're on top.
local function mantleStep(s: State, dt: number, cfg: any)
	local mt = s.mantle :: Mantle
	mt.time += dt
	local k = math.min(1, mt.time / cfg.mantleTime)
	local up = math.min(1, k / 0.6) -- rise in the first 60%
	local fwd = math.clamp((k - 0.4) / 0.6, 0, 1) -- slide over in the last 60%
	local old = s.root
	local rise = mt.to.Y - mt.from.Y
	local flatFrom = Vec.new(mt.from.X, 0, mt.from.Z)
	local flatTo = Vec.new(mt.to.X, 0, mt.to.Z)
	local flat = flatFrom + (flatTo - flatFrom) * fwd
	s.root = Vec.new(flat.X, mt.from.Y + rise * up, flat.Z)
	s.vel = if dt > 0 then (s.root - old) / dt else ZERO
	s.noGrab = math.max(s.noGrab, 0.05)
	s.coyote = 0
	s.grounded = false
	if k >= 1 then
		s.mantle = nil
		s.vel = mt.dir * cfg.mantleExitSpeed
		s.grounded = true
		s.coyote = cfg.coyoteTime
		s.lastRunNormal = nil
		s.wallJumps = cfg.maxWallJumps
	end
end

local function substep(s: State, input: Input, world: World, h: number, cfg: any)
	if s.wallRun and wallRunSubstep(s, input, world, h, cfg) then
		return
	end
	local total, count, icy = ZERO, 0, true
	local cl = stepHand(s, s.left, input.left, cfg.shoulderOffsetL, world, cfg)
	if cl then
		total += cl
		count += 1
		icy = icy and s.left.slippery
	end
	local cr = stepHand(s, s.right, input.right, cfg.shoulderOffsetR, world, cfg)
	if cr then
		total += cr
		count += 1
		icy = icy and s.right.slippery
	end

	if count > 0 then
		-- Auto-run hands brush walls in mid-air: those touches must not refill jumps, or holding into a wall
		-- and mashing Jump climbs it forever (Kai, 2026-12-12). Only a floor under you, or a real swing grab, refills.
		local refill = not input.noFling
		if not refill then
			local floor = world.sphereCast(s.root, s.root + Vec.new(0, -cfg.groundProbe, 0), cfg.bodyRadius - SKIN)
			refill = floor ~= nil and floor.normal.Y > 0.5
		end
		if refill then
			s.wallJumps = cfg.maxWallJumps
		end
		local old = s.root
		local move = total / count
		if icy then
			-- On ice, hand pushes only nudge your momentum: you speed up slowly and keep sliding.
			local target = move / h
			local v = s.vel + (Vec.new(target.X, 0, target.Z) - Vec.new(s.vel.X, 0, s.vel.Z)) * cfg.iceGrip
			s.vel = Vec.new(v.X, target.Y, v.Z)
			move = s.vel * h
		end
		s.root = sweepBody(s.root, move, world, cfg)
		table.insert(s.history, (s.root - old) / h)
		while #s.history > cfg.historyFrames do
			table.remove(s.history, 1)
		end
		if not icy then
			s.vel = averageHistory(s.history)
		end
		s.wasPlanted = true
		s.plantedFor += h
		s.grounded = false
		if refill then
			s.coyote = cfg.coyoteTime
		end
		return
	end

	if s.wasPlanted then
		s.wasPlanted = false
		s.history = {}
		local speed = s.vel.Magnitude
		local held = s.plantedFor
		s.plantedFor = 0
		-- a quick tap (spam-clicking) gets no fling boost: only a real swing does
		if speed > cfg.flingThreshold and not input.noFling and held >= cfg.flingMinHold then
			local a = math.clamp((speed - cfg.flingThreshold) / 26, 0, 1)
			s.vel *= cfg.flingMin + (cfg.flingMax - cfg.flingMin) * a
		end
		s.vel = clampMag(s.vel, cfg.maxFling)
	end

	if not s.grounded and s.wallTimer <= 0 then
		airSteer(s, input.aim, h, cfg) -- (not right after a wall kick, so the kick carries you off the wall)
	end
	s.vel += cfg.gravity * h
	if s.vel.Y < -cfg.terminalFall then
		s.vel = Vec.new(s.vel.X, -cfg.terminalFall, s.vel.Z)
	end
	local before = s.vel
	local newRoot, hit = sweepBody(s.root, s.vel * h, world, cfg)
	s.root = newRoot
	s.grounded = false
	if hit then
		local into = s.vel:Dot(hit.normal)
		if into < 0 then
			s.vel -= hit.normal * into
		end
		s.grounded = hit.normal.Y > 0.5
		s.groundSlippery = hit.slippery
	end
	if not s.grounded then
		-- Roblox can hold the body a hair above the floor; look a little way down for it.
		local probe = world.sphereCast(s.root, s.root + Vec.new(0, -cfg.groundProbe, 0), cfg.bodyRadius - SKIN)
		if probe and probe.normal.Y > 0.5 then
			s.grounded = true
			s.groundSlippery = probe.slippery
		end
	end
	if hit and not s.grounded and not s.wallRun then
		tryStartWallRun(s, before, hit, cfg)
	end
	if s.grounded then
		s.lastRunNormal = nil
		s.wallJumps = cfg.maxWallJumps
		-- Ground friction: sliding on the floor with no hand planted slows to a stop.
		local flat = Vec.new(s.vel.X, 0, s.vel.Z)
		local speed = flat.Magnitude
		if speed > 0 then
			-- Fast skids (flings landing on the floor) bleed off gently; below run speed you stop quickly.
			local decel = if s.groundSlippery
				then cfg.iceDecel
				elseif speed > cfg.assistRunSpeed then cfg.groundDecelFast
				else cfg.groundDecel
			local slowed = math.max(0, speed - decel * h)
			s.vel = Vec.new(0, s.vel.Y, 0) + flat * (slowed / speed)
		end
	end
	if s.grounded then
		s.coyote = cfg.coyoteTime
	else
		s.coyote = math.max(0, s.coyote - h)
	end
end

-- Kick off a wall with outward normal `away` (flat, unit): up and away, keeping your speed along it.
local function wallKick(s: State, away: Vector3, aimFlat: Vector3, cfg: any)
	local dir = (away * cfg.wallJumpPush + UP + aimFlat * 0.3).Unit
	local v = dir * cfg.wallJumpSpeed
	local flatVel = flatOf(s.vel)
	local along = flatVel - away * flatVel:Dot(away)
	local flat = along + flatOf(v)
	if flat.Magnitude > cfg.maxFling then
		flat = flat.Unit * cfg.maxFling
	end
	s.vel = Vec.new(flat.X, v.Y, flat.Z)
	s.wallTimer = cfg.wallJumpCooldown
	s.wallJumps = math.min(s.wallJumps, cfg.maxWallJumps) - 1
	-- like a ground jump: let go, and hands can't grab for a moment (else the auto-run hand re-grabs the wall)
	s.left.planted, s.right.planted = false, false
	s.wasPlanted = false
	s.history = {}
	s.noGrab = cfg.jumpNoGrab
	if s.wallRun then
		s.wallRunEnd = "jump"
	end
	s.wallRun = nil
end

-- Jump off a wall you are next to (or running on) while in the air. Returns true if it fired.
function LocomotionCore.tryWallJump(s: State, aim: Vector3, world: World, cfg: any): boolean
	local aimFlat = Vec.new(aim.X, 0, aim.Z)
	aimFlat = if aimFlat.Magnitude > 1e-6 then aimFlat.Unit else ZERO
	local wr = s.wallRun
	if wr then
		wallKick(s, wr.normal, aimFlat, cfg)
		return true
	end
	local dirs = { aimFlat, Vec.new(1, 0, 0), Vec.new(-1, 0, 0), Vec.new(0, 0, 1), Vec.new(0, 0, -1) }
	for _, d in dirs do
		if d.Magnitude > 0.5 then
			local hit = world.sphereCast(s.root, s.root + d * cfg.wallProbe, cfg.bodyRadius - SKIN)
			if hit and math.abs(hit.normal.Y) < 0.7 then
				wallKick(s, Vec.new(hit.normal.X, 0, hit.normal.Z).Unit, aimFlat, cfg)
				return true
			end
		end
	end
	return false
end

function LocomotionCore.step(s: State, input: Input, world: World, dt: number, cfg: any): State
	if not (dt > 0) then
		return s
	end
	local n = math.min(math.ceil(dt / cfg.maxStepDt), MAX_SUBSTEPS)
	local h = dt / n
	s.noGrab = math.max(0, s.noGrab - dt)
	local anyPlanted = (s.left.planted and input.left.grip) or (s.right.planted and input.right.grip)
	local groundJumped = false
	if input.jump and s.coyote > 0 then
		groundJumped = true
		-- Jumping lets go of whatever the hands hold and keeps your speed.
		local dir = UP + input.aim * 0.5
		dir = if dir.Magnitude > 1e-6 then dir.Unit else UP
		local swingRelease = (anyPlanted or s.wasPlanted) and not input.noFling
		local v
		if swingRelease then
			-- Swinging or climbing: the release fling, plus a half jump, never worse than letting go.
			local flung = averageHistory(s.history)
			if #s.history == 0 then
				flung = s.vel
			end
			local speed = flung.Magnitude
			if speed > cfg.flingThreshold then
				local a = math.clamp((speed - cfg.flingThreshold) / 26, 0, 1)
				flung *= cfg.flingMin + (cfg.flingMax - cfg.flingMin) * a
			end
			v = clampMag(flung + dir * (cfg.jumpSpeed * 0.5), cfg.maxFling)
			if v.Magnitude < math.min(flung.Magnitude, cfg.maxFling) then
				v = clampMag(flung, cfg.maxFling)
			end
		else
			-- Running or standing: straight up, keeping your run speed but never adding to it
			-- (Kai, 2026-12-11: "jumping shouldn't make you travel faster"). Air steering turns you in the air.
			v = Vec.new(s.vel.X, cfg.jumpSpeed, s.vel.Z)
			local flat = Vec.new(v.X, 0, v.Z)
			if flat.Magnitude > cfg.maxFling then -- keep within what the server guard allows
				flat = flat.Unit * cfg.maxFling
			end
			v = Vec.new(flat.X, v.Y, flat.Z)
		end
		s.vel = v
		s.left.planted, s.right.planted = false, false
		s.wasPlanted = false
		s.history = {}
		s.noGrab = cfg.jumpNoGrab
		s.coyote = 0
		s.grounded = false
	end
	s.wallTimer = math.max(0, s.wallTimer - dt)
	-- (one press is one jump: a ground jump next to a wall doesn't also kick off it this frame)
	if input.jump and not groundJumped and s.coyote <= 0 and not anyPlanted and s.wallTimer <= 0 and s.wallJumps > 0 then
		LocomotionCore.tryWallJump(s, input.aim, world, cfg)
	end
	if s.mantle then
		mantleStep(s, dt, cfg)
		return s
	end
	local hanging = not s.grounded or anyPlanted
	if not groundJumped and hanging and input.move and tryMantle(s, input.move :: Vector3, world, cfg) then
		mantleStep(s, dt, cfg)
		return s
	end
	for _ = 1, n do
		substep(s, input, world, h, cfg)
	end
	return s
end

return LocomotionCore
