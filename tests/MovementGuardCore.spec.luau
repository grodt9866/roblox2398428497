local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Guard = require("../src/ReplicatedStorage/Shared/Core/MovementGuardCore")
local Expect = require("./helpers/Expect")

local CAPS = { maxSpeed = 45, terminal = 100 }

local function run(g, from, vel, seconds, t0, caps)
	local bad = 0
	local t, pos = t0 or 0, from
	for _ = 1, math.floor(seconds / 0.1 + 0.5) do
		t += 0.1
		pos += vel * 0.1
		if not Guard.sample(g, t, pos, caps or CAPS).ok then
			bad += 1
		end
	end
	return bad, t, pos
end

return function(t)
	t.test("legit_max_fling_ok", function()
		local g = Guard.new()
		Guard.sample(g, 0, Vec.new(0, 5, 0), CAPS)
		Expect.near(run(g, Vec.new(0, 5, 0), Vec.new(45, 0, 0), 2), 0, 0)
	end)

	t.test("teleport_flagged", function()
		local g = Guard.new()
		Guard.sample(g, 0, Vec.new(0, 0, 0), CAPS)
		local v1 = Guard.sample(g, 0.1, Vec.new(30, 0, 0), CAPS)
		Expect.truthy(v1.ok == false, "teleport flagged")
		Expect.truthy(v1.resetTo == nil, "no reset yet")
		Guard.sample(g, 0.2, Vec.new(30, 0, 0), CAPS)
		local v3 = Guard.sample(g, 0.3, Vec.new(30, 0, 0), CAPS)
		Expect.truthy(v3.resetTo ~= nil, "third violation resets")
		Expect.vecNear(v3.resetTo, Vec.new(0, 0, 0), 1e-6)
	end)

	t.test("long_fall_ok", function()
		local g = Guard.new()
		local now, pos, vy = 0, Vec.new(0, 200, 0), 0
		Guard.sample(g, now, pos, CAPS)
		local bad = 0
		while pos.Y > 0 do
			for _ = 1, 6 do -- 60 Hz physics between 10 Hz samples
				vy = math.max(vy - 120 / 60, -100)
				pos += Vec.new(0, vy / 60, 0)
			end
			now += 0.1
			if not Guard.sample(g, now, pos, CAPS).ok then
				bad += 1
			end
		end
		Expect.near(bad, 0, 0)
	end)

	t.test("suspicion_decays", function()
		local g = Guard.new()
		Guard.sample(g, 0, Vec.new(0, 0, 0), CAPS)
		Guard.sample(g, 0.1, Vec.new(30, 0, 0), CAPS)
		local _, tEnd, pos = run(g, Vec.new(0, 0, 0), Vec.new(0, 0, 0), 10, 0.1)
		local v = Guard.sample(g, tEnd + 0.1, pos, CAPS)
		Expect.near(v.suspicion, 0, 1e-9)
	end)

	t.test("reset_clears_history", function()
		local g = Guard.new()
		Guard.sample(g, 0, Vec.new(0, 0, 0), CAPS)
		Guard.sample(g, 0.1, Vec.new(30, 0, 0), CAPS)
		Guard.reset(g, Vec.new(500, 0, 0))
		local v = Guard.sample(g, 0.2, Vec.new(501, 0, 0), CAPS)
		Expect.truthy(v.ok, "accepted after reset")
		Expect.near(v.suspicion, 0, 1e-9)
	end)

	t.test("turbo_caps_respected", function()
		local g = Guard.new()
		local caps = { maxSpeed = 56.25, terminal = 100 }
		Guard.sample(g, 0, Vec.new(0, 5, 0), caps)
		Expect.near(run(g, Vec.new(0, 5, 0), Vec.new(55, 0, 0), 2, 0, caps), 0, 0)
	end)
	t.test("flying_flagged", function()
		-- rising steadily (under the speed cap) with nothing nearby to push off: a fly hack
		local g = Guard.new()
		local flagged = false
		for k = 0, 20 do
			local v = Guard.sample(g, k * 0.1, Vec.new(0, 10 + k * 2.5, 0), CAPS, k == 0)
			if not v.ok and v.reason == "flying" then
				flagged = true
			end
		end
		Expect.truthy(flagged, "flying flagged")
	end)

	t.test("legit_launch_rise_ok", function()
		-- launched straight up at max fling speed from a wall, then free flight: never flagged
		local g = Guard.new()
		local y, vy = 10, CAPS.maxSpeed
		for k = 0, 11 do -- up and back down, staying under the terminal fall speed
			local v = Guard.sample(g, k * 0.1, Vec.new(0, y, 0), CAPS, k == 0)
			Expect.truthy(v.ok, "step " .. k .. " " .. tostring(v.reason))
			y += vy * 0.1 - 60 * 0.01
			vy -= 120 * 0.1
		end
	end)

	t.test("supported_climb_ok", function()
		-- climbing a wall with hands for a long time: always near a surface, never flagged
		local g = Guard.new()
		for k = 0, 100 do
			Expect.truthy(Guard.sample(g, k * 0.1, Vec.new(0, 5 + k * 1.4, 0), CAPS, true).ok, "climb")
		end
	end)
end
