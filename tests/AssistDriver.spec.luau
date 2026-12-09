local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local Assist = require("../src/ReplicatedStorage/Shared/Core/AssistDriver")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local ZERO = Vec.new(0, 0, 0)

local function run(moveAt: (number) -> any, seconds: number, onStep: ((number, any) -> ())?)
	local w = FakeWorld.new({ { min = Vec.new(-500, -1, -500), max = Vec.new(500, 0, 500) } })
	local s = Core.new(Vec.new(0, Movement.bodyRadius, 0))
	local a = Assist.new()
	local n = math.floor(seconds / DT + 0.5)
	for k = 1, n do
		local l, r = Assist.intents(a, s, moveAt(k * DT), DT, Movement)
		Core.step(s, { left = l, right = r, jump = false, aim = ZERO, noFling = true }, w, DT, Movement)
		if onStep then
			onStep(k * DT, s)
		end
	end
	return s
end

local function flat(v)
	return Vec.new(v.X, 0, v.Z)
end

local function runSpeed()
	local p1
	local s = run(function()
		return Vec.new(0, 0, -1)
	end, 3, function(t, st)
		if math.abs(t - 1) < 1e-6 then
			p1 = st.root
		end
	end)
	return flat(s.root - p1).Magnitude / 2
end

return function(t)
	t.test("assist_run_speed", function()
		local v = runSpeed()
		Expect.gte(v, 19)
		Expect.lte(v, 25)
	end)

	t.test("assist_idle_still", function()
		local s = run(function()
			return ZERO
		end, 2)
		Expect.lte(flat(s.root).Magnitude, 0.05)
	end)

	t.test("assist_turns", function()
		local s = run(function(time)
			return if time < 1.5 then Vec.new(0, 0, -1) else Vec.new(1, 0, 0)
		end, 3)
		Expect.gte(s.vel.X, 0.8 * flat(s.vel).Magnitude)
		Expect.gte(flat(s.vel).Magnitude, 10)
	end)

	t.test("assist_stops_quickly", function()
		local pStop
		local s = run(function(time)
			return if time < 1 then Vec.new(-1, 0, 0) else ZERO
		end, 2, function(time, st)
			if math.abs(time - 1) < 1e-6 then
				pStop = st.root
			end
		end)
		Expect.lte(flat(s.root - pStop).Magnitude, 3)
		Expect.lte(flat(s.vel).Magnitude, 0.1)
	end)

	t.test("assist_slower_than_chain", function()
		Expect.lte(runSpeed(), Movement.chainSpeed - 1)
	end)
end
