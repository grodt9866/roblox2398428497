-- Wall run and wall jump physics (LocomotionCore). Runs in normal and Roblox-like cast modes.
local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local REST_R = { offset = Vec.new(0.5, 0.2, 0), grip = false }
local REST_L = { offset = Vec.new(-0.5, 0.2, 0), grip = false }
local ZERO = Vec.new(0, 0, 0)
-- A tall wall on the +X side, its face at x = 1, running along Z. High above a floor far below.
local WALL = { min = Vec.new(1, 0, -200), max = Vec.new(1.5, 60, 200) }
local WALL_OTHER = { min = Vec.new(-9.5, 0, -200), max = Vec.new(-9, 60, 200) } -- faces +X, 10 studs across
local FLOOR = { min = Vec.new(-300, -1, -300), max = Vec.new(300, 0, 300) }

local function input(jump: boolean?, move: any?)
	return { left = REST_L, right = REST_R, jump = jump == true, aim = ZERO, move = move or ZERO }
end

-- Airborne body heading at `angle` degrees into the wall (0 = along it, 90 = straight at it), along -Z.
local function launch(speed: number, angle: number, x: number?)
	local a = math.rad(angle)
	local s = Core.new(Vec.new(x or -2, 30, 0))
	s.vel = Vec.new(speed * math.sin(a), 0, -speed * math.cos(a))
	s.coyote = 0
	return s
end

local function suite(t, mode)
	local function world(boxes)
		local all = { FLOOR }
		for _, b in boxes do
			table.insert(all, b)
		end
		return FakeWorld.new(all, mode)
	end
	-- steps until the run starts (max 1 s); returns whether it did
	local function untilRun(s, w)
		for _ = 1, 60 do
			Core.step(s, input(), w, DT, Movement)
			if s.wallRun then
				return true
			end
		end
		return false
	end
	-- time the run lasts once started
	local function runTime(s, w, inp)
		local time = 0
		while s.wallRun and time < 5 do
			Core.step(s, inp or input(), w, DT, Movement)
			time += DT
		end
		return time
	end

	t.test("wall_run_blocked_ends", function()
		-- A block sticking out of the wall ahead stops the run at once instead of pinning you against it.
		local block = { min = Vec.new(-3, 0, -12), max = Vec.new(1, 60, -10) }
		local s = launch(22, 30)
		local w = world({ WALL, block })
		Expect.truthy(untilRun(s, w), "run starts")
		local stuck = 0
		for _ = 1, 60 do
			local z = s.root.Z
			Core.step(s, input(), w, DT, Movement)
			if s.wallRun and math.abs(s.root.Z - z) < 0.05 then
				stuck += 1
			end
		end
		Expect.lte(stuck, 2)
		Expect.truthy(s.wallRunEnd == "blocked", "ended: " .. tostring(s.wallRunEnd))
	end)

	t.test("wall_run_starts_on_angled_hit", function()
		local s = launch(22, 30)
		Expect.truthy(untilRun(s, world({ WALL })), "30° hit at run speed starts a wall run")
		Expect.gte(-s.vel.Z, 18) -- keeps going along the wall
		Expect.lte(math.abs(s.vel.Y), Movement.wallRunMaxRise + 0.01)
	end)

	t.test("wall_run_not_on_head_on", function()
		Expect.truthy(not untilRun(launch(22, 90), world({ WALL })), "head-on")
		Expect.truthy(not untilRun(launch(22, 70), world({ WALL })), "70° is too steep")
	end)

	t.test("wall_run_needs_speed", function()
		Expect.truthy(not untilRun(launch(8, 30), world({ WALL })), "too slow")
	end)

	t.test("wall_run_lasts_limit_then_slides_off", function()
		local s, w = launch(22, 30), world({ WALL })
		Expect.truthy(untilRun(s, w))
		local y0 = s.root.Y
		local time = runTime(s, w)
		Expect.gte(time, 1.0)
		Expect.lte(time, 1.5)
		Expect.lte(s.root.Y, y0) -- a slight drop, never a climb
		Expect.gte(s.root.Y, y0 - 8)
		Expect.lte(s.vel.X, 0) -- slid off: moving away from the wall
	end)

	t.test("wall_run_ends_on_steer_away", function()
		local s, w = launch(22, 30), world({ WALL })
		untilRun(s, w)
		Expect.lte(runTime(s, w, input(false, Vec.new(-1, 0, 0))), 0.1)
	end)

	t.test("wall_run_ends_when_slow", function()
		local s, w = launch(22, 30), world({ WALL })
		untilRun(s, w)
		s.vel = Vec.new(0, 0, -5)
		Expect.lte(runTime(s, w), 0.1)
	end)

	t.test("wall_run_ends_at_wall_end", function()
		local short = { min = Vec.new(1, 0, -6), max = Vec.new(1.5, 60, 6) }
		local s, w = launch(22, 30), world({ short })
		Expect.truthy(untilRun(s, w), "starts")
		Expect.lte(runTime(s, w), 0.9) -- ran off the end of a 12-stud wall well before the time limit
	end)

	t.test("wall_run_hand_on_wall", function()
		local s, w = launch(22, 30), world({ WALL })
		untilRun(s, w)
		Core.step(s, input(), w, DT, Movement)
		local wallHand = if s.right.pos.X > s.left.pos.X then s.right else s.left
		Expect.near(wallHand.pos.X, 1 - Movement.handRadius, 0.15) -- touching the wall face
		Expect.gte(wallHand.pos.Z, s.root.Z - 0.01) -- dragging behind (we run toward -Z, so behind is +Z)
		Expect.truthy(not wallHand.planted, "visual only, not a physics plant")
	end)

	t.test("wall_run_jump_kicks_off", function()
		local s, w = launch(22, 30), world({ WALL })
		untilRun(s, w)
		Core.step(s, input(), w, 0.3, Movement) -- past the cooldown of any earlier jump
		Core.step(s, input(true), w, DT, Movement)
		Expect.truthy(s.wallRun == nil, "jump ends the run")
		Expect.lte(s.vel.X, -10) -- away from the wall
		Expect.gte(s.vel.Y, 10) -- and up
		Expect.gte(-s.vel.Z, 12) -- keeps speed along the wall
	end)

	t.test("wall_run_once_per_wall", function()
		local s, w = launch(22, 30), world({ WALL })
		Expect.truthy(untilRun(s, w), "first run")
		runTime(s, w)
		-- back at the same wall, still airborne: no second run
		s.root = Vec.new(-2, 30, s.root.Z)
		s.vel = Vec.new(22 * 0.5, 0, -22 * 0.87)
		Expect.truthy(not untilRun(s, w), "same wall again")
	end)

	t.test("wall_run_other_wall_allowed", function()
		local s, w = launch(22, 30), world({ WALL, WALL_OTHER })
		untilRun(s, w)
		runTime(s, w)
		s.root = Vec.new(-6, 30, s.root.Z)
		s.vel = Vec.new(-22 * 0.5, 0, -22 * 0.87) -- now angled into the other wall
		Expect.truthy(untilRun(s, w), "a different wall")
	end)

	t.test("wall_run_landing_resets", function()
		local s, w = launch(22, 30), world({ WALL })
		untilRun(s, w)
		runTime(s, w)
		for _ = 1, 240 do -- fall and land
			Core.step(s, input(), w, DT, Movement)
		end
		s.root = Vec.new(-2, 30, s.root.Z)
		s.vel = Vec.new(22 * 0.5, 0, -22 * 0.87)
		s.coyote = 0
		Expect.truthy(untilRun(s, w), "after landing the same wall works again")
	end)

	t.test("wall_jump_keeps_along_speed", function()
		local s, w = Core.new(Vec.new(1 - Movement.bodyRadius - 0.05, 30, 0)), world({ WALL })
		s.vel = Vec.new(0, -2, -20) -- sliding along the wall, not wall running
		s.coyote = 0
		Core.step(s, input(true), w, DT, Movement)
		Expect.lte(s.vel.X, -10)
		Expect.gte(s.vel.Y, 10)
		Expect.gte(-s.vel.Z, 15)
		Expect.lte(Vec.new(s.vel.X, 0, s.vel.Z).Magnitude, Movement.maxFling + 1e-6)
	end)
end

return function(t)
	suite(t, nil)
	suite({
		test = function(name, fn)
			t.test(name .. " [robloxLike]", fn)
		end,
	}, { robloxLike = true })
end
