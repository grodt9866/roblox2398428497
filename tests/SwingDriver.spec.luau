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

	t.test("plant_out_of_reach_is_noop", function()
		local d = Movement.reach + 1.5 -- just beyond reach, whatever reach is tuned to
		local far = { min = Vec.new(-5, 0, -d - 0.5), max = Vec.new(5, 10, -d) }
		local w, s, sw = FakeWorld.new({ FLOOR, far }), standing(), Swing.new()
		Expect.truthy(Swing.plant(sw, "R", s, head(s), FWD, w, Movement) == false, "too far to grab")
		Expect.truthy(not sw.R.active, "not active")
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

	t.test("plant_near_miss_still_grabs", function()
		-- Aim just beside a pole's edge: the aim assist finds it anyway.
		local pole = { min = Vec.new(0.5, 0, -2.6), max = Vec.new(1.0, 10, -2.4) }
		local w, s, sw = FakeWorld.new({ FLOOR, pole }), standing(), Swing.new()
		Expect.truthy(Swing.plant(sw, "R", s, head(s), FWD, w, Movement) == true, "near miss grabs")
		Expect.truthy(sw.R.active and sw.R.anchor ~= nil, "anchored")
	end)

	t.test("plant_assist_does_not_grab_far_off_aim", function()
		-- A pole well to the side (about 35 degrees off) is not grabbed.
		local pole = { min = Vec.new(1.6, 0, -2.6), max = Vec.new(2.0, 10, -2.4) }
		local w, s, sw = FakeWorld.new({ FLOOR, pole }), standing(), Swing.new()
		Expect.truthy(Swing.plant(sw, "R", s, head(s), FWD, w, Movement) == false, "far off aim misses")
	end)

	t.test("swing_speeds_up_smoothly", function()
		local wall = { min = Vec.new(-5, 0, -3), max = Vec.new(5, 10, -2.5) }
		local w, s, sw = FakeWorld.new({ FLOOR, wall }), standing(), Swing.new()
		Expect.truthy(Swing.plant(sw, "R", s, head(s), FWD, w, Movement), "planted")
		local right = Vec.new(1, 0, 0)
		Swing.intents(sw, s, right, FWD, DT, Movement)
		local first = sw.move.Magnitude
		Expect.truthy(first > 0 and first < Movement.chainSpeed * 0.3, "first frame is gentle: " .. first)
		for _ = 1, 40 do
			Swing.intents(sw, s, right, FWD, DT, Movement)
		end
		Expect.truthy(sw.move.Magnitude > Movement.chainSpeed * 0.95, "reaches full speed: " .. sw.move.Magnitude)
		Swing.release(sw, "R")
		Swing.intents(sw, s, right, FWD, DT, Movement)
		Expect.truthy(sw.move.Magnitude == 0, "no hands, no swing motion")
	end)

	for _, lookY in { 0.6, 0.3 } do
		t.test("climb_wall_is_smooth_look" .. lookY, function()
		-- Hand over hand up a 12-tall wall, holding W and looking up at it: steady upward speed, no stalls.
		local wall = { min = Vec.new(-8, 0, -3), max = Vec.new(8, 12, -2) }
		local w, sw = FakeWorld.new({ FLOOR, wall }), Swing.new()
		local s = Core.new(Vec.new(0, Movement.bodyRadius, -0.9))
		local look = Vec.new(0, lookY, -0.8).Unit
		local nextSide, slowest, topAt = "L", math.huge, nil
		for f = 1, 120 do
			local cur = if nextSide == "L" then "R" else "L"
			local h = sw[cur]
			if not h.active or h.anchor.Y < head(s).Y - 0.3 then
				local x = if nextSide == "L" then -0.5 else 0.5
				local aimPt = Vec.new(x, head(s).Y + 2.2, -2)
				if Swing.plant(sw, nextSide, s, head(s), (aimPt - head(s)).Unit, w, Movement) then
					if h.active then
						Swing.release(sw, cur)
					end
					nextSide = cur
				end
			end
			local l, r = Swing.intents(sw, s, Vec.new(0, 0, 1), look, DT, Movement)
			Core.step(s, { left = l, right = r, jump = false, aim = look }, w, DT, Movement)
			if f > 8 and not topAt then
				slowest = math.min(slowest, s.vel.Y)
			end
			if not topAt and s.root.Y > 10.5 then
				topAt = f * DT
			end
		end
		Expect.truthy(topAt ~= nil and topAt < 1.2, "reached the top in " .. tostring(topAt))
		Expect.gte(slowest, 10) -- never stalls on the way up
		end)
	end

	t.test("quick_tap_gives_no_fling", function()
		-- A click shorter than flingMinHold (spam-clicking) lets go without the release fling boost.
		local wall = { min = Vec.new(-40, 0, -3), max = Vec.new(40, 12, -2) }
		local w, sw = FakeWorld.new({ FLOOR, wall }), Swing.new()
		local s = Core.new(Vec.new(0, 5, -0.9))
		s.coyote = 0
		local look = Vec.new(0, 0, -1)
		Expect.truthy(Swing.plant(sw, "R", s, head(s), look, w, Movement), "grabbed")
		for _ = 1, 3 do -- 0.05 s
			tick(sw, s, w, Vec.new(1, 0, 0))
		end
		local before = s.vel.Magnitude
		Swing.release(sw, "R")
		tick(sw, s, w, ZERO)
		Expect.lte(Vec.new(s.vel.X, 0, s.vel.Z).Magnitude, before + 0.5)
	end)

	t.test("grab_mid_air_eases_momentum", function()
		-- Flying past a wall at 30 and grabbing it (stick idle): you slow over a moment, not in one frame.
		local wall = { min = Vec.new(-40, 0, -3), max = Vec.new(40, 30, -2) }
		local w, sw = FakeWorld.new({ FLOOR, wall }), Swing.new()
		local s = Core.new(Vec.new(0, 10, -0.9))
		s.vel = Vec.new(30, 0, 0)
		s.coyote = 0
		local look = Vec.new(0, 0, -1)
		Expect.truthy(Swing.plant(sw, "R", s, head(s), look, w, Movement), "grabbed")
		local steps = {} -- real distance moved each frame (s.vel is a smoothed average)
		for f = 1, 30 do
			local p = s.root
			local l, r = Swing.intents(sw, s, ZERO, look, DT, Movement)
			Core.step(s, { left = l, right = r, jump = false, aim = look }, w, DT, Movement)
			steps[f] = (s.root - p).Magnitude
		end
		Expect.gte(steps[3], 30 * DT * 0.6) -- just after the catch you're still carried along
		Expect.lte(steps[30], 0.05) -- but the hand does hold you after half a second
	end)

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
		local zWarm = s.root.Z
		for frame = 1, 240 do
			if frame == 31 then
				zWarm = s.root.Z -- sustained speed: skip the 0.5 s standing start
			end
			for _, side in { "L", "R" } do
				local h = sw[side]
				local gap = h.active and Vec.new(h.anchor.X - s.root.X, 0, h.anchor.Z - s.root.Z).Magnitude
				if h.active and (gap < 1.2 or h.anchor.Z > s.root.Z - 0.3) then -- let go before arriving
					Swing.release(sw, side)
				end
			end
			while poles[nextPole].Z > s.root.Z - 1.4 do
				nextPole += 1
			end
			local c = poles[nextPole]
			local side = if c.X > 0 then "R" else "L"
			-- The free hand grabs the next pole while the other still holds, once it is about 3 studs
			-- away (grabbing at the very edge of a longer reach pulls the body sideways off the line).
			if not sw[side].active and (c - head(s)).Magnitude <= 3.2 then
				Swing.plant(sw, side, s, head(s), (c - head(s)).Unit, w, Movement)
			end
			tick(sw, s, w, Vec.new(0, 0, 1))
		end
		Expect.gte((zWarm - s.root.Z) / 3.5, 27.5) -- plan said 28; see ledger ruling
		Expect.gte((z0 - s.root.Z) / 4, 26) -- including the start
	end)
end
