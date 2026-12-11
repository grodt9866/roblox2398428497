--!strict
-- How hands and arms are drawn (not physics): planted hands exactly where they hold,
-- free hands glide to their target instead of teleporting, arms always slightly bent.
local HandVisual = {}

local GLIDE_RATE = 30 -- per second: how quickly a free hand catches up with its target
local SNAP_DISTANCE = 6 -- farther than this (respawn, snap-back): just jump there
local MIN_SEGMENT = 0.62 -- the arm's own upper/lower length (look-samples concept)
local BEND = 0.575 -- each segment is this share of the shoulder-to-hand distance (> 0.5 keeps a bend)

function HandVisual.follow(current: Vector3, target: Vector3, planted: boolean, dt: number): Vector3
	if planted or (target - current).Magnitude > SNAP_DISTANCE then
		return target
	end
	return current + (target - current) * (1 - math.exp(-GLIDE_RATE * dt))
end

function HandVisual.armSegment(distance: number): number
	return math.max(MIN_SEGMENT, distance * BEND)
end

return HandVisual
