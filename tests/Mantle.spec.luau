-- Automatic climb over a ledge (mantle), in LocomotionCore. Runs in normal and Roblox-like cast modes.
local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local Guard = require("../src/ReplicatedStorage/Shared/Core/MovementGuardCore")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local ZERO = Vec.new(0, 0, 0)
local REST_R = { offset = Vec.new(0.5, 0.2, 0), grip = false }
local REST_L = { offset = Vec.new(-0.5, 0.2, 0), grip = false }
local FLOOR = { min = Vec.new(-50, -1, -50), max = Vec.new(50, 0, 50) }
local WALL = { min = Vec.new(-8, 0, -6), max = Vec.new(8, 12, -2) } -- top at y 12, face at z -2, 4 deep
local IN = Vec.new(0, 0, -1) -- toward the wall
local CAPS = { maxSpeed = Movement.maxFling, terminal = Movement.terminalFall }

local function suite(t, mode)
	local function world(extra)
		local boxes = { FLOOR, WALL }
		for _, b in extra or {} do
			table.insert(boxes, b)
		end
		return FakeWorld.new(boxes, mode)
	end
	-- runs `seconds`, holding `move`; returns the state and whether the guard ever flagged it
	local function run(s, w, move, seconds, jumpFirst)
		local g = Guard.new()
		local flagged = nil
		local time, nextSample = 0, 0
		while time < seconds do
			Core.step(s, {
				left = REST_L,
				right = REST_R,
				jump = jumpFirst == true and time == 0,
				aim = IN,
				move = move,
			}, w, DT, Movement)
			time += DT
			if time >= nextSample then
				nextSample += 0.1
				local v = Guard.sample(g, time, s.root, CAPS, true)
				if not v.ok then
					flagged = v.reason
				end
			end
		end
		return s, flagged
	end
	local function hanging(y)
		local s = Core.new(Vec.new(0, y, -2 + Movement.bodyRadius + 0.05))
		s.coyote = 0
		s.grounded = false
		return s
	end

	t.test("mantle_from_top_of_climb", function()
		local s, flagged = run(hanging(11.6), world(), IN, 0.6)
		Expect.truthy(s.grounded, "standing after the climb-over")
		Expect.near(s.root.Y, 12 + Movement.bodyRadius, 0.15)
		Expect.lte(s.root.Z, -2.5) -- over the edge, on top of the wall
		Expect.truthy(flagged == nil, "guard flagged: " .. tostring(flagged))
	end)

	t.test("mantle_needs_move_toward_wall", function()
		local s = run(hanging(11.6), world(), ZERO, 0.4)
		Expect.lte(s.root.Y, 11.6) -- no input: you just drop
	end)

	t.test("mantle_not_from_too_low", function()
		local s = run(hanging(7), world(), IN, 0.3)
		Expect.lte(s.root.Y, 7.1) -- the top is out of reach: no magic climb
	end)

	t.test("mantle_blocked_by_ceiling", function()
		local ceiling = { min = Vec.new(-8, 13.2, -6), max = Vec.new(8, 14, 2) }
		local s = run(hanging(11.6), world({ ceiling }), IN, 0.4)
		Expect.lte(s.root.Y, 12) -- no room to stand on top
	end)

	t.test("mantle_jump_onto_crate", function()
		local crate = { min = Vec.new(-2, 0, -12), max = Vec.new(2, 2.5, -10) }
		local w = FakeWorld.new({ FLOOR, crate }, mode)
		local s = Core.new(Vec.new(0, Movement.bodyRadius, -10 + Movement.bodyRadius + 0.1))
		for _ = 1, 10 do
			Core.step(s, { left = REST_L, right = REST_R, jump = false, aim = IN, move = ZERO }, w, DT, Movement)
		end
		local _, flagged = run(s, w, IN, 0.8, true)
		Expect.truthy(s.grounded, "standing")
		Expect.near(s.root.Y, 2.5 + Movement.bodyRadius, 0.15)
		Expect.truthy(flagged == nil, "guard flagged: " .. tostring(flagged))
	end)

	t.test("no_mantle_up_small_lip_while_walking", function()
		-- standing against a low lip on the ground doesn't trigger a climb-over animation
		local lip = { min = Vec.new(-2, 0, -12), max = Vec.new(2, 0.3, -1) }
		local w = FakeWorld.new({ FLOOR, lip }, mode)
		local s = Core.new(Vec.new(0, Movement.bodyRadius, -0.1))
		for _ = 1, 10 do
			Core.step(s, { left = REST_L, right = REST_R, jump = false, aim = IN, move = IN }, w, DT, Movement)
		end
		Expect.truthy(s.mantle == nil, "no mantle on a tiny lip")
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
