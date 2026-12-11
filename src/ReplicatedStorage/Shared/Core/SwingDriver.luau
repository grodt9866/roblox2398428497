--!strict
-- Planted-hand control for PC, gamepad and phone: aim at a surface, plant a hand there,
-- then the stick pulls you toward it, pushes you away or swings you around it.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")
local LocomotionCore = if script then require(script.Parent.LocomotionCore) else require("./LocomotionCore")

type HandIntent = LocomotionCore.HandIntent
type State = LocomotionCore.State
type World = LocomotionCore.World

export type SwingHand = { active: boolean, anchor: Vector3?, normal: Vector3? }
export type SwingState = { L: SwingHand, R: SwingHand, move: Vector3, stick: Vector3, drive: Vector3 }

local UP = Vec.new(0, 1, 0)
local REST = Vec.new(0, -0.9, 0.3)
local PRESS = 0.05 -- how far a planted hand presses into its surface

local SwingDriver = {}

function SwingDriver.new(): SwingState
	return { L = { active = false }, R = { active = false }, move = Vec.new(0, 0, 0), stick = Vec.new(0, 0, 0), drive = Vec.new(0, 0, 0) }
end

function SwingDriver.plant(
	sw: SwingState,
	side: "L" | "R",
	s: State,
	aimFrom: Vector3,
	aimDir: Vector3,
	world: World,
	cfg: any
): boolean
	if aimDir.Magnitude < 1e-6 then
		return false
	end
	-- Only accept what the hand can actually reach from its shoulder.
	local shoulder = s.root + (if side == "L" then cfg.shoulderOffsetL else cfg.shoulderOffsetR)
	local len = cfg.reach + 1.5
	local function try(dir: Vector3)
		local hit = world.sphereCast(aimFrom, aimFrom + dir * len, cfg.handRadius)
		if hit and (hit.position - shoulder).Magnitude <= cfg.reach + cfg.gripSkin + cfg.handRadius then
			return hit
		end
		return nil
	end
	local aim = aimDir.Unit
	local hit = try(aim)
	-- Aim assist: a near miss still grabs. Search rings around the aim, nearest ring first,
	-- and take the hit closest to the shoulder.
	local assist = math.rad(cfg.plantAssist or 0)
	if not hit and assist > 0 then
		local side1 = aim:Cross(UP)
		side1 = if side1.Magnitude > 1e-3 then side1.Unit else aim:Cross(Vec.new(1, 0, 0)).Unit
		local side2 = side1:Cross(aim).Unit
		for ring = 1, 2 do
			local a = assist * ring / 2
			local best, bestDist = nil, math.huge
			for k = 0, 7 do
				local th = k * math.pi / 4
				local dir = (aim * math.cos(a) + (side1 * math.cos(th) + side2 * math.sin(th)) * math.sin(a)).Unit
				local h = try(dir)
				if h and (h.position - shoulder).Magnitude < bestDist then
					best, bestDist = h, (h.position - shoulder).Magnitude
				end
			end
			if best then
				hit = best
				break
			end
		end
	end
	if not hit then
		return false
	end
	sw[side] = { active = true, anchor = hit.position, normal = hit.normal }
	return true
end

function SwingDriver.release(sw: SwingState, side: "L" | "R")
	sw[side] = { active = false }
end

local function handIntent(h: SwingHand, hs: LocomotionCore.HandState, s: State, shoulder: Vector3, d: Vector3): HandIntent
	if not h.active or h.anchor == nil then
		return { offset = shoulder + REST, grip = false }
	end
	if hs.planted then
		-- The hand grabbed where it actually touched; that point is the anchor from now on.
		h.anchor = hs.pos
		-- Keep the target continuous with the grab (hs.grab) so grabbing itself adds no motion.
		return { offset = hs.pos - hs.grab - s.root - d, grip = true }
	end
	local anchor = h.anchor :: Vector3
	local press = if h.normal then (h.normal :: Vector3) * -PRESS else Vec.new(0, 0, 0)
	return { offset = anchor + press - s.root, grip = true } -- still reaching: no body motion yet
end

function SwingDriver.intents(
	sw: SwingState,
	s: State,
	stick: Vector3,
	camLook: Vector3,
	dt: number,
	cfg: any
): (HandIntent, HandIntent)
	-- Desired body displacement this frame, toward the anchor(s) and around them.
	local anchorSum, n = Vec.new(0, 0, 0), 0
	for _, h in { sw.L, sw.R } do
		if h.active and h.anchor then
			anchorSum += h.anchor :: Vector3
			n += 1
		end
	end
	-- Smooth the stick, so taps and direction changes ease in instead of jerking the body.
	-- It keeps easing while no hand is planted, so chaining from pole to pole keeps full speed.
	local ease = if (cfg.swingEase or 0) > 0 then math.min(1, dt / cfg.swingEase) else 1
	sw.stick += (stick - sw.stick) * ease
	local d = Vec.new(0, 0, 0)
	if n > 0 then
		local toward = anchorSum / n - s.root
		toward = if toward.Magnitude > 1e-6 then toward.Unit else Vec.new(0, 0, 0)
		-- Strafe swings around the anchor (tangent), falling back to camera-right when directly above/below it.
		local right = toward:Cross(UP)
		if right.Magnitude < 1e-3 then
			right = camLook:Cross(UP)
		end
		right = if right.Magnitude > 1e-6 then right.Unit else Vec.new(1, 0, 0)
		-- Forward pulls toward an anchor that is straight ahead; otherwise it drives along the
		-- camera look, so you can push past a pole at your side and keep a chain going.
		local flatToward = Vec.new(toward.X, 0, toward.Z)
		local flatLook = Vec.new(camLook.X, 0, camLook.Z)
		local forward = toward
		-- Climbing: a hand above you that you look up at (or one nearly overhead) always pulls. There its
		-- flat direction is tiny and noisy, and driving along the camera would push you into the wall.
		local above = (toward.Y >= cfg.climbPullY and camLook.Y >= cfg.climbLookY) or toward.Y >= 0.8
		if
			not above
			and flatLook.Magnitude > 1e-6
			and (flatToward.Magnitude < 1e-6 or flatToward.Unit:Dot(flatLook.Unit) < cfg.swingPullDot)
		then
			forward = flatLook.Unit
		end
		local dir = forward * sw.stick.Z + right * sw.stick.X
		if dir.Magnitude > 1 then
			dir = dir.Unit
		end
		d = dir * cfg.chainSpeed * dt
	end
	-- Catch: a fresh grab eases your momentum into the swing instead of stopping you dead.
	if s.left.planted or s.right.planted then
		local k = if (cfg.grabEase or 0) > 0 then math.min(1, dt / cfg.grabEase) else 1
		local target = d / dt
		sw.drive += (target - sw.drive) * k
		-- only old momentum fades: the speed you're asking for applies at once
		if target.Magnitude > 1e-6 then
			local tHat = target.Unit
			local along = sw.drive:Dot(tHat)
			if along < target.Magnitude then
				sw.drive += tHat * (target.Magnitude - along)
			end
		end
		d = sw.drive * dt
	else
		sw.drive = s.vel
	end
	sw.move = d / dt
	return handIntent(sw.L, s.left, s, cfg.shoulderOffsetL, d), handIntent(sw.R, s.right, s, cfg.shoulderOffsetR, d)
end

return SwingDriver
