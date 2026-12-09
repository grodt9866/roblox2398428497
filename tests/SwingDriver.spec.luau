local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local Swing = require("../src/ReplicatedStorage/Shared/Core/SwingDriver")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local ZERO = Vec.new(0, 0, 0)
local FWD = Vec.new(0, 0, -1)
local FLOOR = { min = Vec.new(-50, -1, -500), max = Vec.new(50, 0, 50) }

local function head(s)
	return s.root + Vec.new(0, 1.1, 0)
end

local function tick(sw, s, w, stick)
	local l, r = Swing.intents(sw, s, stick, FWD, DT, Movement)
	Core.step(s, { left = l, right = r, jump = false, aim = ZERO }, w, DT, Movement)
end

local function standing()
	return Core.new(Vec.new(0, Movement.bodyRadius, 0))
end

return function(t)
	t.test("plant_on_miss_is_noop", function()
		local w, s, sw = FakeWorld.new({ FLOOR }), standing(), Swing.new()
		local ok = Swing.plant(sw, "R", s, head(s), FWD, w, Movement)
		Expect.truthy(ok == false, "miss returns false")
		Expect.truthy(not sw.L.active and not sw.R.active and sw.R.anchor == nil, "state unchanged")
	end)

	local WALL = { min = Vec.new(-5, 0, -2.5), max = Vec.new(5, 10, -2) }

	local function anchorDist(stickZ)
		local w, s, sw = FakeWorld.new({ FLOOR, WALL }), standing(), Swing.new()
		Expect.truthy(Swing.plant(sw, "R", s, head(s), FWD, w, Movement), "plant hits wall")
		tick(sw, s, w, ZERO)
		local d0 = (s.root - sw.R.anchor).Magnitude
		for _ = 1, 30 do
			tick(sw, s, w, Vec.new(0, 0, stickZ))
		end
		return d0, (s.root - sw.R.anchor).Magnitude
	end

	t.test("pull_toward_anchor", function()
		local d0, d1 = anchorDist(1)
		Expect.gte(d0 - d1, 1.2)
	end)

	t.test("push_away", function()
		local d0, d1 = anchorDist(-1)
		Expect.gte(d1 - d0, 0.3)
	end)

	t.test("swing_release_fling", function()
		local pole = { min = Vec.new(1.5, 0, -1.25), max = Vec.new(2, 10, -0.75) }
		local w, s, sw = FakeWorld.new({ FLOOR, pole }), standing(), Swing.new()
		local aim = ((Vec.new(1.75, 2, -1) - head(s)).Unit)
		Expect.truthy(Swing.plant(sw, "R", s, head(s), aim, w, Movement), "plant hits pole")
		for _ = 1, 10 do -- a quarter orbit; a full 0.4 s orbit wraps the body into the pole
			tick(sw, s, w, Vec.new(-1, 0, 0))
		end
		Swing.release(sw, "R")
		tick(sw, s, w, ZERO)
		local h = Vec.new(s.vel.X, 0, s.vel.Z).Magnitude
		Expect.gte(h, 30)
		Expect.lte(h, 45 + 1e-3)
	end)

	t.test("chain_sustains_speed", function()
		local boxes = { FLOOR }
		local poles = {}
		for k = 1, 80 do
			local x = if k % 2 == 0 then 1.75 else -1.75
			local c = Vec.new(x, 2, -3 * k)
			table.insert(poles, c)
			table.insert(boxes, { min = c - Vec.new(0.25, 2, 0.25), max = c + Vec.new(0.25, 8, 0.25) })
		end
		local w, s, sw = FakeWorld.new(boxes), Core.new(Vec.new(0, Movement.bodyRadius, -1)), Swing.new()
		local nextPole = 1
		local z0 = s.root.Z
		for _ = 1, 240 do
			for _, side in { "L", "R" } do
				local h = sw[side]
				local gap = h.active and Vec.new(h.anchor.X - s.root.X, 0, h.anchor.Z - s.root.Z).Magnitude
				if h.active and (gap < 1.2 or h.anchor.Z > s.root.Z - 0.3) then -- let go before arriving
					Swing.release(sw, side)
				end
			end
			if not sw.L.active and not sw.R.active then
				while poles[nextPole].Z > s.root.Z - 1.4 do
					nextPole += 1
				end
				local c = poles[nextPole]
				if c.Z > s.root.Z - 3.2 then -- the hand reaches out and grabs once it touches
					local side = if c.X > 0 then "R" else "L"
					Swing.plant(sw, side, s, head(s), (c - head(s)).Unit, w, Movement)
				end
			end
			tick(sw, s, w, Vec.new(0, 0, 1))
		end
		Expect.gte((z0 - s.root.Z) / 4, 28)
	end)
end
