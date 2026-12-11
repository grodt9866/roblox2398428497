local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local FLOOR = { min = Vec.new(-50, -1, -50), max = Vec.new(50, 0, 50) }
local REST_R = { offset = Vec.new(0.5, 0.6, 0.5), grip = false }
local REST_L = { offset = Vec.new(-0.5, 0.6, 0.5), grip = false }
local ZERO = Vec.new(0, 0, 0)

local function input(l, r, jump)
	return { left = l or REST_L, right = r or REST_R, jump = jump == true, aim = ZERO }
end
local function grip(x, y, z)
	return { offset = Vec.new(x, y, z), grip = true }
end
local MODE = { robloxLike = false }
local function world(extra, slippery)
	local boxes = { { min = FLOOR.min, max = FLOOR.max, slippery = slippery } }
	for _, b in extra or {} do
		table.insert(boxes, b)
	end
	return FakeWorld.new(boxes, MODE)
end
local function standing()
	return Core.new(Vec.new(0, Movement.bodyRadius, 0))
end

local function suite(t)
	t.test("push_down_lifts_body", function()
		local w, s = world(), standing()
		Core.step(s, input(grip(-0.5, -0.75, 0)), w, DT, Movement)
		Expect.truthy(s.left.planted, "left should plant")
		local y0 = s.root.Y
		Core.step(s, input(grip(-0.5, -1.05, 0)), w, DT, Movement)
		Expect.near(s.root.Y - y0, 0.3, 0.02)
	end)

	t.test("push_back_moves_forward", function()
		local w, s = world(), standing()
		Core.step(s, input(grip(-0.5, -0.75, 0.2)), w, DT, Movement)
		local z0 = s.root.Z
		Core.step(s, input(grip(-0.5, -0.75, -0.2)), w, DT, Movement)
		Expect.near(s.root.Z - z0, 0.4, 0.02)
	end)

	t.test("two_hands_average", function()
		local w, s = world(), standing()
		Core.step(s, input(grip(-0.5, -0.75, 0.2), grip(0.5, -0.75, 0.2)), w, DT, Movement)
		local z0 = s.root.Z
		Core.step(s, input(grip(-0.5, -0.75, -0.2), grip(0.5, -0.75, 0.0)), w, DT, Movement)
		Expect.near(s.root.Z - z0, 0.3, 0.02)
	end)

	t.test("resting_hand_no_drift", function()
		local w, s = world(), standing()
		Core.step(s, input(grip(-0.5, -0.75, 0)), w, DT, Movement)
		local r0 = s.root
		for _ = 1, 120 do
			Core.step(s, input(grip(-0.5, -0.75, 0)), w, DT, Movement)
		end
		Expect.vecNear(s.root, r0, 0.01)
	end)

	local WALL = { min = Vec.new(2, 0, -5), max = Vec.new(2.5, 10, 5) }

	t.test("hand_stops_at_wall", function()
		local w, s = world({ WALL }), standing()
		Core.step(s, input(nil, { offset = Vec.new(3, 1.1, 0), grip = false }), w, DT, Movement)
		Expect.lte(s.right.pos.X, 2 - Movement.handRadius + 0.05)
	end)

	t.test("fast_swing_does_not_tunnel", function()
		local w, s = world({ WALL }), standing()
		s.right.pos = Vec.new(1, 2, 0)
		Core.step(s, input(nil, { offset = Vec.new(6, 1.1, 0), grip = false }), w, DT, Movement)
		Expect.lte(s.right.pos.X, 2)
	end)

	local function pullAndRelease(perStep, steps)
		local w, s = world(), standing()
		local z = -0.5
		Core.step(s, input(grip(-0.5, -0.75, z)), w, DT, Movement)
		for _ = 1, steps do
			z += perStep
			Core.step(s, input(grip(-0.5, -0.75, z)), w, DT, Movement)
		end
		Core.step(s, input(), w, DT, Movement)
		return s
	end

	t.test("fling_on_release_capped", function()
		local s = pullAndRelease(0.25, 6) -- 15 studs/s pull
		local h = Vec.new(s.vel.X, 0, s.vel.Z).Magnitude
		Expect.gte(h, 15 * 1.3 - 0.5 - Movement.groundDecelFast * DT) -- one frame of ground friction
		Expect.lte(s.vel.Magnitude, 45 + 1e-3)
		local fast = Core.new(Vec.new(0, 0.9, 0))
		fast.vel = Vec.new(0, 0, -200)
		fast.wasPlanted = true
		fast.history = { Vec.new(0, 0, -200) }
		Core.step(fast, input(), FakeWorld.new({}, MODE), DT, Movement)
		local fh = Vec.new(fast.vel.X, 0, fast.vel.Z).Magnitude -- gravity may add Y after release
		Expect.lte(fh, 45 + 1e-3)
		Expect.gte(fh, 40)
	end)

	t.test("small_release_no_fling", function()
		local s = pullAndRelease(0.05, 6) -- 3 studs/s
		local h = Vec.new(s.vel.X, 0, s.vel.Z).Magnitude
		Expect.near(h, 3 - Movement.groundDecel * DT, 0.5) -- no multiplier; one frame of ground friction
	end)

	t.test("wall_climb", function()
		local w = world({ { min = Vec.new(-5, 0, 1), max = Vec.new(5, 100, 1.5) } })
		local s = standing()
		local y0 = s.root.Y
		local steps = 180
		for k = 0, steps - 1 do
			local phase = math.floor(k / 8) % 2
			local i = k % 8
			local active = grip(0, 3.0 - 0.4 * i, 1.2)
			local reaching = { offset = Vec.new(0, 3.0, 1.2), grip = false }
			if phase == 0 then
				Core.step(s, input({ offset = active.offset + Vec.new(-0.5, 0, 0), grip = true }, {
					offset = reaching.offset + Vec.new(0.5, 0, 0),
					grip = false,
				}), w, DT, Movement)
			else
				Core.step(s, input({ offset = reaching.offset + Vec.new(-0.5, 0, 0), grip = false }, {
					offset = active.offset + Vec.new(0.5, 0, 0),
					grip = true,
				}), w, DT, Movement)
			end
		end
		Expect.gte((s.root.Y - y0) / (steps * DT), 10)
	end)

	t.test("slippery_hand_builds_momentum", function()
		local w, s = world(nil, true), standing()
		Core.step(s, input(grip(-0.5, -0.75, 0.2)), w, DT, Movement)
		local z0 = s.root.Z
		Core.step(s, input(grip(-0.5, -0.75, -0.2)), w, DT, Movement)
		Expect.lte(s.root.Z - z0, 0.1) -- a push on ice barely moves you at once...
		Expect.gte(s.vel.Z, 0.5) -- ...but you start sliding that way
	end)

	t.test("gravity_when_free", function()
		local w = world()
		local s = Core.new(Vec.new(0, 50, 0))
		for _ = 1, 60 do
			Core.step(s, input(), w, DT, Movement)
		end
		Expect.gte(50 - s.root.Y, 40)
		Expect.gte(s.root.Y, Movement.bodyRadius - 0.05)
	end)

	t.test("coyote_jump", function()
		local w = world()
		local s = Core.new(Vec.new(0, 40, 0))
		s.coyote = Movement.coyoteTime
		for _ = 1, 6 do
			Core.step(s, input(), w, DT, Movement)
		end
		Core.step(s, input(nil, nil, true), w, DT, Movement)
		Expect.near(s.vel.Y, Movement.jumpSpeed, 2.5)
		local late = Core.new(Vec.new(0, 40, 0))
		late.coyote = Movement.coyoteTime
		for _ = 1, 12 do
			Core.step(late, input(), w, DT, Movement)
		end
		Core.step(late, input(nil, nil, true), w, DT, Movement)
		Expect.lte(late.vel.Y, 0)
	end)

	t.test("dt_robustness", function()
		local w = world({ { min = Vec.new(3, 0, -5), max = Vec.new(3.5, 20, 5) } })
		local s = Core.new(Vec.new(0, 5, 0))
		s.vel = Vec.new(60, 0, 0)
		local before = s.root
		Core.step(s, input(), w, 0, Movement)
		Expect.vecNear(s.root, before, 0)
		Expect.truthy(s.vel.X == s.vel.X and s.root.X == s.root.X, "no NaN")
		Core.step(s, input(), w, 0.5, Movement)
		Expect.lte(s.root.X, 3 - Movement.bodyRadius + 0.01)
		Expect.truthy(s.root.Y == s.root.Y, "no NaN")
	end)

	t.test("ceiling_contact_no_penetration", function()
		local w = world({ { min = Vec.new(-10, 4, -10), max = Vec.new(10, 5, 10) } })
		local s = standing()
		Core.step(s, input(grip(-0.5, 3.4, 0)), w, DT, Movement)
		Expect.truthy(s.left.planted, "planted on ceiling")
		for k = 1, 40 do
			Core.step(s, input(grip(-0.5, 3.4 - 0.1 * k, 0)), w, DT, Movement)
		end
		Expect.lte(s.root.Y + Movement.bodyRadius, 4 + 1e-3)
	end)

	t.test("plant_injects_no_velocity", function()
		local w, s = world(), standing()
		Core.step(s, input(grip(-0.5, -1.1, -1.0)), w, DT, Movement) -- deep plant, big penetration
		Core.step(s, input(), w, DT, Movement) -- let go at once
		Expect.lte(Vec.new(s.vel.X, 0, s.vel.Z).Magnitude, 1)
	end)

	t.test("ground_friction_stops_slide", function()
		local w, s = world(), standing()
		s.vel = Vec.new(30, 0, 0)
		local x0 = s.root.X
		for _ = 1, 60 do
			Core.step(s, input(), w, DT, Movement)
		end
		Expect.lte(Vec.new(s.vel.X, 0, s.vel.Z).Magnitude, 0.1)
		Expect.lte(s.root.X - x0, 15) -- skids at first (above run speed), then stops
	end)

	t.test("hovering_just_above_floor_still_has_friction", function()
		local w = world()
		local s = Core.new(Vec.new(0, Movement.bodyRadius + 0.06, 0)) -- a contact gap, as Roblox leaves it
		s.vel = Vec.new(20, 0, 0)
		for _ = 1, 30 do
			s.vel = Vec.new(s.vel.X, 0, s.vel.Z) -- Roblox holds it up; the core must still see the floor
			s.root = Vec.new(s.root.X, Movement.bodyRadius + 0.06, s.root.Z)
			Core.step(s, input(), w, DT, Movement)
		end
		Expect.lte(Vec.new(s.vel.X, 0, s.vel.Z).Magnitude, 0.1)
	end)

	t.test("ice_floor_glides", function()
		local w = world(nil, true)
		local s = standing()
		s.vel = Vec.new(20, 0, 0)
		for _ = 1, 30 do
			Core.step(s, input(), w, DT, Movement)
		end
		Expect.gte(Vec.new(s.vel.X, 0, s.vel.Z).Magnitude, 15) -- ice keeps your speed
	end)

	t.test("wall_jump_kicks_off_wall", function()
		local w = world({ { min = Vec.new(1, 0, -5), max = Vec.new(1.5, 20, 5) } })
		local s = Core.new(Vec.new(1 - Movement.bodyRadius - 0.05, 8, 0))
		s.vel = Vec.new(0, -10, 0)
		Core.step(s, input(nil, nil, true), w, DT, Movement)
		Expect.lte(s.vel.X, -5) -- away from the wall
		Expect.gte(s.vel.Y, 10) -- and up
	end)

	t.test("no_air_jump_without_wall", function()
		local w = world()
		local s = Core.new(Vec.new(0, 8, 0))
		s.vel = Vec.new(0, -10, 0)
		Core.step(s, input(nil, nil, true), w, DT, Movement)
		Expect.lte(s.vel.Y, 0)
	end)

	t.test("wall_jump_cooldown", function()
		local function secondJumpFires(cfg)
			local w = world({ { min = Vec.new(1, 0, -5), max = Vec.new(1.5, 20, 5) } })
			local s = Core.new(Vec.new(1 - cfg.bodyRadius - 0.05, 8, 0))
			Core.step(s, input(nil, nil, true), w, DT, cfg)
			-- back against the wall, falling, and press jump again right away
			s.root = Vec.new(1 - cfg.bodyRadius - 0.05, 8, 0)
			s.vel = Vec.new(0, -5, 0)
			Core.step(s, input(nil, nil, true), w, DT, cfg)
			return s.vel.Y > 0
		end
		Expect.truthy(not secondJumpFires(Movement), "cooldown blocks an instant second wall jump")
		local noCooldown = table.clone(Movement)
		noCooldown.wallJumpCooldown = 0
		Expect.truthy(secondJumpFires(noCooldown), "the test can see a second jump when there is no cooldown")
	end)

	t.test("wall_jumps_run_out", function()
		local w = world({ { min = Vec.new(1, 0, -5), max = Vec.new(1.5, 40, 5) } })
		local s = Core.new(Vec.new(1 - Movement.bodyRadius - 0.05, 20, 0))
		s.coyote = 0
		s.wallJumps = Movement.maxWallJumps
		for i = 1, Movement.maxWallJumps + 1 do
			s.wallTimer = 0
			s.root = Vec.new(1 - Movement.bodyRadius - 0.05, 20, 0)
			s.vel = Vec.new(0, -5, 0)
			Core.step(s, input(nil, nil, true), w, DT, Movement)
			if i <= Movement.maxWallJumps then
				Expect.gte(s.vel.Y, 10)
			else
				Expect.lte(s.vel.Y, 0) -- out of wall jumps until you land or grab
			end
		end
	end)

	t.test("landing_resets_wall", function()
		local w = world({ { min = Vec.new(1, 0, -5), max = Vec.new(1.5, 20, 5) } })
		local s = Core.new(Vec.new(1 - Movement.bodyRadius - 0.05, 10, 0))
		Core.step(s, input(nil, nil, true), w, DT, Movement)
		for _ = 1, 120 do -- fall back to the floor and stand
			Core.step(s, input(), w, DT, Movement)
		end
		s.wallJumps = 0 -- pretend they were used up; landing above should refill
		for _ = 1, 5 do
			Core.step(s, input(), w, DT, Movement)
		end
		s.root = Vec.new(1 - Movement.bodyRadius - 0.05, 10, 0)
		s.vel = Vec.new(0, -5, 0)
		s.coyote = 0
		s.wallTimer = 0
		Core.step(s, input(nil, nil, true), w, DT, Movement)
		Expect.gte(s.vel.Y, 10)
	end)

	t.test("jump_while_swinging_keeps_fling", function()
		local function release(jump)
			local s = Core.new(Vec.new(0, 20, 0))
			s.vel = Vec.new(10, 40, 0)
			s.history = { Vec.new(10, 40, 0) }
			s.wasPlanted = true
			s.coyote = Movement.coyoteTime
			Core.step(s, { left = REST_L, right = REST_R, jump = jump, aim = ZERO }, FakeWorld.new({}, MODE), DT, Movement)
			return s.vel
		end
		local letGo, jumped = release(false), release(true)
		Expect.gte(jumped.Y, letGo.Y - 1) -- jumping out of a swing is never worse than letting go
		Expect.gte(jumped.Magnitude, letGo.Magnitude - 1)
		Expect.lte(jumped.Magnitude, Movement.maxFling + 1e-3)
	end)

	t.test("jump_after_release_capped", function()
		local s = Core.new(Vec.new(0, 20, 0))
		s.vel = Vec.new(45, 0, 0)
		s.coyote = Movement.coyoteTime
		Core.step(s, input(nil, nil, true), FakeWorld.new({}, MODE), DT, Movement)
		Expect.lte(Vec.new(s.vel.X, 0, s.vel.Z).Magnitude, Movement.maxFling + 1e-3)
		local aimed = Core.new(Vec.new(0, 20, 0))
		aimed.vel = Vec.new(45, 0, 0)
		aimed.coyote = Movement.coyoteTime
		local jumpAimed = { left = REST_L, right = REST_R, jump = true, aim = Vec.new(1, 0, 0) }
		Core.step(aimed, jumpAimed, FakeWorld.new({}, MODE), DT, Movement)
		Expect.lte(Vec.new(aimed.vel.X, 0, aimed.vel.Z).Magnitude, Movement.maxFling + 1e-3)
	end)

	t.test("hand_pressed_on_thin_wall_stays", function()
		local w, s = world({ { min = Vec.new(1.6, 0, -5), max = Vec.new(1.8, 10, 5) } }), standing()
		for _ = 1, 30 do
			Core.step(s, input(nil, { offset = Vec.new(2.6, 1.1, 0), grip = false }), w, DT, Movement)
		end
		Expect.lte(s.right.pos.X, 1.6)
	end)

	t.test("jump_adds_no_speed", function()
		-- Jumping while running, looking forward or down, keeps your speed but never adds to it.
		for _, look in { Vec.new(0, 0, -1), Vec.new(0, -0.7, -0.7).Unit, Vec.new(1, 0, 0) } do
			local w, s = world(), standing()
			for _ = 1, 30 do
				Core.step(s, input(), w, DT, Movement)
			end
			s.vel = Vec.new(0, 0, -Movement.assistRunSpeed)
			local inp = input(nil, nil, true)
			inp.aim = look
			inp.noFling = true
			Core.step(s, inp, w, DT, Movement)
			local h = Vec.new(s.vel.X, 0, s.vel.Z).Magnitude
			Expect.lte(h, Movement.assistRunSpeed + 0.5)
			Expect.gte(s.vel.Y, Movement.jumpSpeed - 3)
		end
	end)

	t.test("standing_jump_goes_straight_up", function()
		local w, s = world(), standing()
		for _ = 1, 30 do
			Core.step(s, input(), w, DT, Movement)
		end
		local inp = input(nil, nil, true)
		inp.aim = Vec.new(0, 0, -1)
		Core.step(s, inp, w, DT, Movement)
		Expect.lte(Vec.new(s.vel.X, 0, s.vel.Z).Magnitude, 0.5)
	end)

	t.test("grounded_then_jump_from_rest", function()
		local w, s = world(), standing()
		for _ = 1, 30 do
			Core.step(s, input(), w, DT, Movement)
		end
		Core.step(s, input(nil, nil, true), w, DT, Movement)
		Expect.gte(s.vel.Y, Movement.jumpSpeed - 3)
	end)
end

return function(t)
	MODE.robloxLike = false
	suite(t)
	-- Same tests against a world that behaves like workspace:Spherecast.
	suite({
		test = function(name, fn)
			t.test(name .. " [robloxLike]", function()
				MODE.robloxLike = true
				local ok, err = pcall(fn)
				MODE.robloxLike = false
				if not ok then
					error(err, 0)
				end
			end)
		end,
	})
end
