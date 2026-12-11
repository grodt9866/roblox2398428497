-- Air steering: in the air, your flat velocity turns toward where you look, keeping most of its speed.
local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local REST_R = { offset = Vec.new(0.5, 0.2, 0), grip = false }
local REST_L = { offset = Vec.new(-0.5, 0.2, 0), grip = false }

local function flat(v)
	return Vec.new(v.X, 0, v.Z)
end

-- airborne high above an empty floor, flying +X at 20, looking `aim`, for `seconds`
local function fly(aim, seconds)
	local w = FakeWorld.new({ { min = Vec.new(-500, -1, -500), max = Vec.new(500, 0, 500) } })
	local s = Core.new(Vec.new(0, 200, 0))
	s.vel = Vec.new(20, 10, 0)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		Core.step(s, { left = REST_L, right = REST_R, jump = false, aim = aim }, w, DT, Movement)
	end
	return s
end

return function(t)
	t.test("air_steer_turns_toward_look", function()
		local s = fly(Vec.new(0, 0, -1), 0.6) -- look 90° left of travel
		local f = flat(s.vel)
		Expect.gte(f.Unit:Dot(Vec.new(0, 0, -1)), 0.9) -- now heading where you look
		Expect.gte(f.Magnitude, 20 * Movement.airTurnKeep - 1e-6) -- kept most of the speed
		Expect.lte(f.Magnitude, 20 + 1e-6) -- never gains speed
	end)

	t.test("air_steer_is_gradual", function()
		local s = fly(Vec.new(0, 0, -1), 0.1)
		local f = flat(s.vel)
		Expect.gte(f.X, 10) -- still carrying a lot of the old direction after 0.1 s
		Expect.lte(f.Z, -1) -- but already turning
	end)

	t.test("air_steer_looking_up_keeps_course", function()
		local s = fly(Vec.new(0, 1, 0), 0.5)
		Expect.gte(flat(s.vel).Unit:Dot(Vec.new(1, 0, 0)), 0.999)
	end)

	t.test("air_steer_looking_back_slows_turn_keeps_speed", function()
		local s = fly(Vec.new(-1, 0, 0), 1.0) -- a full U-turn in the air
		local f = flat(s.vel)
		Expect.gte(f.Unit:Dot(Vec.new(-1, 0, 0)), 0.9)
		Expect.gte(f.Magnitude, 20 * Movement.airTurnKeep - 1e-6)
	end)
end
