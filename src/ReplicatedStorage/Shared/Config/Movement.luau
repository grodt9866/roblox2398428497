--!strict
-- Movement tuning (GDD §3). Every movement number lives here.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")

local Movement = {
	reach = 2.2, -- studs from the shoulder
	shoulderOffsetL = Vec.new(-0.5, 1.1, 0), -- relative to the root
	shoulderOffsetR = Vec.new(0.5, 1.1, 0),
	handRadius = 0.2,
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
	historyFrames = 6,
	maxStepDt = 1 / 60,
	slipperyFactor = 0.35,
}

return Movement
