--!strict
-- Movement tuning (GDD §3). Every movement number lives here.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")

local Movement = {
	reach = 3, -- studs from the shoulder (Kai raised it from 2.2 on 2026-12-09)
	grabRange = 6, -- loot pickup: studs from the shoulder to the item surface (server allows +1 for lag)
	shoulderOffsetL = Vec.new(-0.5, 1.1, 0), -- relative to the root
	shoulderOffsetR = Vec.new(0.5, 1.1, 0),
	handRadius = 0.2,
	gripSkin = 0.15, -- a gripping hand this close to a surface grabs it
	bodyRadius = 0.9,
	flingMin = 1.3,
	flingMax = 1.6,
	flingThreshold = 6, -- studs/s; below this a release gets no multiplier
	maxFling = 45, -- studs/s, hard cap
	chainSpeed = 32,
	assistRunSpeed = 22,
	climbSpeed = 14,
	coyoteTime = 0.12,
	jumpSpeed = 26,
	gravity = Vec.new(0, -120, 0),
	groundDecel = 150, -- studs/s² of ground friction (no hand planted) below assistRunSpeed
	groundDecelFast = 60, -- gentler friction above it, so landed flings skid instead of stopping dead
	iceDecel = 4, -- friction on slippery floors: you glide
	iceGrip = 0.04, -- per physics step, how much a hand push on ice changes your velocity
	jumpNoGrab = 0.15, -- seconds after a jump when hands can't grab (so running hands don't cancel it)
	groundProbe = 0.15, -- how far below the body still counts as standing
	wallProbe = 0.4, -- how close a wall must be to jump off it
	wallJumpSpeed = 30,
	wallJumpPush = 0.9, -- how much of a wall jump pushes away from the wall (vs up)
	wallJumpCooldown = 0.25,
	maxWallJumps = 3, -- wall jumps per air time; refilled by landing or grabbing (Kai chose option a)
	terminalFall = 100, -- studs/s, matches the server guard's terminal
	historyFrames = 6,
	maxStepDt = 1 / 60,
	slipperyFactor = 0.6, -- share of a hand push that grips on ice (the rest slips)
	-- Assist (auto knuckle-run): planted hand strokes from +assistStroke to -assistStroke along the move direction.
	assistStroke = 1.0,
	assistHandDrop = -1.85, -- hand height relative to the shoulder while planted
	assistLift = 0.4, -- free hand carried this much higher on its way forward
	assistTurnDot = 0.9, -- below this, a direction change starts a fresh stroke
	swingPullDot = 0.9, -- forward pulls toward the anchor only when it is this close to straight ahead
	assistSpeedScale = 1.2, -- the plant frame of each stroke moves nothing; this compensates
}

return Movement
