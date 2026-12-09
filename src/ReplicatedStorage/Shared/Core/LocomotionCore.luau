--!strict
-- Pure arm-locomotion physics (no Instances). Adapted from the Gorilla Locomotion idea:
-- a planted hand stays put, so moving the hand target moves the body the opposite way.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")

export type Hit = { position: Vector3, normal: Vector3, slippery: boolean } -- position = sphere CENTER at contact
export type World = { sphereCast: (from: Vector3, to: Vector3, radius: number) -> Hit? }
export type HandIntent = { offset: Vector3, grip: boolean } -- desired hand position relative to the root, world axes
-- noFling: releases give no fling multiplier (assisted running, so letting go of the stick stops you).
export type Input = { left: HandIntent, right: HandIntent, jump: boolean, aim: Vector3, noFling: boolean? }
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
	grounded: boolean,
	groundSlippery: boolean,
	wallTimer: number, -- wall-jump cooldown left
	wallJumps: number, -- wall jumps left before you must land or grab
	noGrab: number, -- after a jump, hands can't grab for this long
}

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
		grounded = false,
		groundSlippery = false,
		wallTimer = 0,
		wallJumps = math.huge, -- refilled from cfg on first ground/grab
		noGrab = 0,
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

local function substep(s: State, input: Input, world: World, h: number, cfg: any)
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
		s.wallJumps = cfg.maxWallJumps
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
		s.grounded = false
		s.coyote = cfg.coyoteTime
		return
	end

	if s.wasPlanted then
		s.wasPlanted = false
		s.history = {}
		local speed = s.vel.Magnitude
		if speed > cfg.flingThreshold and not input.noFling then
			local a = math.clamp((speed - cfg.flingThreshold) / 26, 0, 1)
			s.vel *= cfg.flingMin + (cfg.flingMax - cfg.flingMin) * a
		end
		s.vel = clampMag(s.vel, cfg.maxFling)
	end

	s.vel += cfg.gravity * h
	if s.vel.Y < -cfg.terminalFall then
		s.vel = Vec.new(s.vel.X, -cfg.terminalFall, s.vel.Z)
	end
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
	if s.grounded then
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

-- Jump off a wall you are next to while in the air. Returns true if it fired.
function LocomotionCore.tryWallJump(s: State, aim: Vector3, world: World, cfg: any): boolean
	local aimFlat = Vec.new(aim.X, 0, aim.Z)
	aimFlat = if aimFlat.Magnitude > 1e-6 then aimFlat.Unit else ZERO
	local dirs = { aimFlat, Vec.new(1, 0, 0), Vec.new(-1, 0, 0), Vec.new(0, 0, 1), Vec.new(0, 0, -1) }
	for _, d in dirs do
		if d.Magnitude > 0.5 then
			local hit = world.sphereCast(s.root, s.root + d * cfg.wallProbe, cfg.bodyRadius - SKIN)
			if hit and math.abs(hit.normal.Y) < 0.7 then
				local away = Vec.new(hit.normal.X, 0, hit.normal.Z).Unit
				local dir = (away * cfg.wallJumpPush + UP + aimFlat * 0.3).Unit
				local v = dir * cfg.wallJumpSpeed
				local flat = Vec.new(v.X, 0, v.Z)
				if flat.Magnitude > cfg.maxFling then
					flat = flat.Unit * cfg.maxFling
				end
				s.vel = Vec.new(flat.X, v.Y, flat.Z)
				s.wallTimer = cfg.wallJumpCooldown
				s.wallJumps = math.min(s.wallJumps, cfg.maxWallJumps) - 1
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
	if input.jump and s.coyote > 0 then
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
			-- Running or standing: a normal jump that keeps your run speed.
			v = Vec.new(s.vel.X, 0, s.vel.Z) + dir * cfg.jumpSpeed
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
	if input.jump and s.coyote <= 0 and not anyPlanted and s.wallTimer <= 0 and s.wallJumps > 0 then
		LocomotionCore.tryWallJump(s, input.aim, world, cfg)
	end
	for _ = 1, n do
		substep(s, input, world, h, cfg)
	end
	return s
end

return LocomotionCore
