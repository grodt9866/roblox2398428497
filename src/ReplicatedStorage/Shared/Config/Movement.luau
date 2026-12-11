--!strict
-- Movement tuning (GDD §3). Every movement number lives here.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")

local Movement = {
	reach = 3.5, -- studs from the shoulder (Kai: 2.2 -> 3 on 2026-12-09, -> 3.5 on 2026-12-11)
	plantAssist = 12, -- degrees: aiming this close beside a surface still grabs it (0 = exact aim only)
	grabRange = 6, -- loot pickup: studs from the shoulder to the item surface (server allows +1 for lag)
	shoulderOffsetL = Vec.new(-0.5, 1.1, 0), -- relative to the root
	shoulderOffsetR = Vec.new(0.5, 1.1, 0),
	handRadius = 0.2,
	gripSkin = 0.15, -- a gripping hand this close to a surface grabs it
	bodyRadius = 0.9,
	flingMin = 1.3,
	flingMax = 1.6,
	flingThreshold = 6, -- studs/s; below this a release gets no multiplier
	flingMinHold = 0.08, -- seconds a hand must hold on for its release to fling (spam-clicking gets no boost)
	grabEase = 0.1, -- seconds a fresh grab takes to soak up your momentum (0 = stop dead on grab)
	maxFling = 45, -- studs/s, hard cap
	chainSpeed = 32,
	swingEase = 0.08, -- seconds: how fast the swing stick eases in (smaller = snappier)
	assistRunSpeed = 21, -- studs/s sprint (hold Shift / click left stick / phone Sprint) (Kai: 22 too fast, then 19; "a little faster" -> 21, 2026-12-11)
	walkSpeed = 13, -- studs/s normal walk, no sprint (Kai, 2026-12-11)
	coyoteTime = 0.12,
	jumpSpeed = 26,
	gravity = Vec.new(0, -120, 0),
	groundDecel = 150, -- studs/s² of ground friction (no hand planted) below assistRunSpeed
	groundDecelFast = 60, -- gentler friction above it, so landed flings skid instead of stopping dead
	iceDecel = 4, -- friction on slippery floors: you glide
	iceGrip = 0.04, -- per physics step, how much a hand push on ice changes your velocity
	jumpNoGrab = 0.15, -- seconds after a jump when hands can't grab (so running hands don't cancel it)
	groundProbe = 0.15, -- how far below the body still counts as standing
	-- Air steering: in the air your movement turns toward where you look, keeping most of its speed.
	airTurnRate = 300, -- degrees/s your flight direction can turn toward your view (0 = no air steering)
	airTurnKeep = 0.85, -- share of speed kept after a full U-turn in the air (smaller turns lose less)
	-- Wall jump: press Jump while touching a wall in the air (or while wall running).
	wallProbe = 0.4, -- studs: how close a wall must be to jump off it (or to keep wall running)
	wallJumpSpeed = 30, -- studs/s: strength of the kick off the wall
	wallJumpPush = 0.7, -- how much of the kick goes away from the wall (1 = as much as up, 0 = straight up)
	wallJumpCooldown = 0.25, -- seconds between wall jumps, so mashing Jump on one wall can't fly you up
	maxWallJumps = 6, -- wall jumps per air time; refilled by landing or grabbing (6 = enough for the chimney)
	-- Wall run: hit a wall at a slant while airborne and fast, and you run along it.
	wallRunMinSpeed = 14, -- studs/s of horizontal speed needed to start (full run is 19; jumping adds no speed)
	wallRunMaxAngle = 50, -- degrees: steepest hit that still starts a run (0 = skimming the wall, 90 = head-on)
	wallRunTime = 1.25, -- seconds: longest wall run, then you slide off
	wallRunDrop = 2.5, -- studs/s you sink while wall running (a slight drop)
	wallRunMaxRise = 4, -- studs/s: upward speed kept when a run starts (so you can't launch up walls)
	wallRunExitSpeed = 9, -- studs/s: slower than this along the wall and the run ends
	wallRunSteerOff = 0.5, -- stick pointing this much away from the wall (0..1) ends the run
	wallRunStick = 2, -- studs/s pressing into the wall to stay on it
	wallRunPopOff = 6, -- studs/s push away from the wall when a run ends on its own
	-- Mantle (automatic climb-over): press toward a wall whose top is within reach and you climb onto it.
	mantleHeight = 3.2, -- studs: highest you can climb over (body centre rise; hanging from a top edge is ~1)
	mantleMinRise = 0.6, -- studs: lower than this is just a lip you walk over
	mantleReach = 0.5, -- studs: how close the wall must be
	mantleTime = 0.3, -- seconds the climb-over takes
	mantleExitSpeed = 6, -- studs/s forward when you land on top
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
	climbPullY = 0.3, -- climbing: forward always pulls toward a hand this far above you (0..1, 1 = straight up)...
	climbLookY = 0.2, -- ...while you look up at least this much (0 = level). A hand nearly overhead always pulls.
	assistSpeedScale = 1.2, -- the plant frame of each stroke moves nothing; this compensates
}

return Movement
