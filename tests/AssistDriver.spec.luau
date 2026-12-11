local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local Assist = require("../src/ReplicatedStorage/Shared/Core/AssistDriver")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local ZERO = Vec.new(0, 0, 0)

local function run(
	moveAt: (number) -> any,
	seconds: number,
	onStep: ((number, any) -> ())?,
	opts: { jumpAt: { number }?, boxes: { any }?, slippery: boolean?, walk: boolean? }?
)
	local o = opts or {}
	local boxes = { { min = Vec.new(-500, -1, -500), max = Vec.new(500, 0, 500), slippery = o.slippery } }
	for _, b in o.boxes or {} do
		table.insert(boxes, b)
	end
	local w = FakeWorld.new(boxes)
	local s = Core.new(Vec.new(0, Movement.bodyRadius, 0))
	local a = Assist.new()
	local n = math.floor(seconds / DT + 0.5)
	for k = 1, n do
		local l, r = Assist.intents(a, s, moveAt(k * DT), DT, Movement, not o.walk)
		local jump = false
		for _, jt in o.jumpAt or {} do
			if math.abs(k * DT - jt) < DT / 2 then
				jump = true
			end
		end
		Core.step(s, { left = l, right = r, jump = jump, aim = ZERO, noFling = true }, w, DT, Movement)
		if onStep then
			onStep(k * DT, s)
		end
	end
	return s
end

local function flat(v)
	return Vec.new(v.X, 0, v.Z)
end

local function runSpeed(walk: boolean?)
	local p1
	local s = run(function()
		return Vec.new(0, 0, -1)
	end, 3, function(t, st)
		if math.abs(t - 1) < 1e-6 then
			p1 = st.root
		end
	end, { walk = walk })
	return flat(s.root - p1).Magnitude / 2
end

return function(t)
	t.test("assist_run_speed", function()
		local v = runSpeed()
		Expect.gte(v, 19)
		Expect.lte(v, 25)
	end)

	t.test("walk_is_slower_than_sprint", function()
		local walk, sprint = runSpeed(true), runSpeed(false)
		Expect.near(walk, Movement.walkSpeed, 1.5)
		Expect.near(sprint, Movement.assistRunSpeed, 2)
		Expect.lte(walk, sprint - 5)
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

	t.test("sprint_jump", function()
		local yStart, vAt, yMax = nil, nil, -math.huge
		run(function()
			return Vec.new(1, 0, 0)
		end, 1.3, function(time, st)
			if math.abs(time - 1) < 1e-6 then
				yStart = st.root.Y
			end
			if math.abs(time - 1 - DT) < 1e-6 then
				vAt = st.vel
			end
			yMax = math.max(yMax, st.root.Y)
		end, { jumpAt = { 1 } })
		Expect.gte(vAt.Y, Movement.jumpSpeed - 4)
		Expect.gte(flat(vAt).Magnitude, 15) -- keeps the run speed
		Expect.gte(yMax - yStart, 2) -- a full jump (peak ≈ jumpSpeed²/2g ≈ 2.8)
	end)

	t.test("ice_run_glides", function()
		local pStop
		local s = run(function(time)
			return if time < 1.5 then Vec.new(1, 0, 0) else ZERO
		end, 2, function(time, st)
			if math.abs(time - 1.5) < 1e-6 then
				pStop = st.root
			end
		end, { slippery = true })
		Expect.gte(flat(s.root - pStop).Magnitude, 4) -- slides on after letting go (normal floor stops in ~0.15)
	end)

	t.test("run_jump_into_wall_then_wall_jump", function()
		-- placed where a runner at assistRunSpeed meets it during the second jump
		local x = 14 * Movement.assistRunSpeed / 22
		local wall = { min = Vec.new(x, 0, -10), max = Vec.new(x + 0.5, 30, 10) }
		local vAfter
		run(function(time)
			return if time < 0.85 then Vec.new(1, 0, 0) else ZERO
		end, 1.2, function(time, st)
			if math.abs(time - 0.8) < 1e-6 then
				Expect.gte(st.root.Y, Movement.bodyRadius + 1) -- airborne when pressing jump at the wall
			end
			if math.abs(time - 0.8 - DT) < 1e-6 then
				vAfter = st.vel
			end
		end, { jumpAt = { 0.55, 0.8 }, boxes = { wall } })
		Expect.lte(vAfter.X, -5) -- kicked back off the wall
		Expect.gte(vAfter.Y, 10)
	end)

	t.test("assist_slower_than_chain", function()
		Expect.lte(runSpeed(), Movement.chainSpeed - 1)
	end)
end
