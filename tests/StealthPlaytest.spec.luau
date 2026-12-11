-- Simulated stealth: players moved by the real AssistDriver + LocomotionCore, heard through NoiseModel → Hearing,
-- hunted by MonsterBrain driving a straight-line mover (MonsterService uses paths; here the floor is open).
local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Monsters = require("../src/ReplicatedStorage/Shared/Config/Monsters")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local Assist = require("../src/ReplicatedStorage/Shared/Core/AssistDriver")
local NoiseModel = require("../src/ReplicatedStorage/Shared/Core/NoiseModel")
local Hearing = require("../src/ReplicatedStorage/Shared/Core/Hearing")
local Brain = require("../src/ReplicatedStorage/Shared/Core/MonsterBrain")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local ZERO = Vec.new(0, 0, 0)
local FLOOR = { min = Vec.new(-600, -1, -600), max = Vec.new(600, 0, 600) }
local L = Monsters.listener
local FAR_HUB = Vec.new(-1000, 0, 0)

-- control(t, s) -> move (flat world vector, 0..1), sprint
local function sim(o)
	local boxes = { FLOOR }
	for _, b in o.boxes or {} do
		table.insert(boxes, b)
	end
	local w = FakeWorld.new(boxes)
	local s = Core.new(o.start)
	local a = Assist.new()
	local b = Brain.new(o.patrol)
	local mPos = o.listener
	local log = { states = {}, captured = false }
	local prevVel = ZERO
	local noises = {}
	local reachable = o.reachable or function(g)
		return g.Y < 3
	end
	local t, nextSample, nextThink = 0, 0, 0
	local goal, speed = nil, 0
	while t < o.seconds do
		t += DT
		local move, sprint = o.control(t, s)
		local l, r = Assist.intents(a, s, move, DT, Movement, sprint)
		Core.step(s, { left = l, right = r, jump = false, aim = ZERO, noFling = true, move = move }, w, DT, Movement)
		if t >= nextSample then -- NoiseService samples at 10 Hz
			nextSample += 0.1
			local touching = s.grounded or s.left.planted or s.right.planted -- hand-running counts as touching
			local loud = NoiseModel.movement(prevVel, s.vel, touching, Monsters.noise)
			prevVel = s.vel
			if loud > 0 then
				table.insert(noises, { pos = s.root, loudness = loud, userId = 1 })
			end
		end
		if t >= nextThink then -- MonsterService thinks at 5 Hz
			nextThink += 0.2
			local heard = Hearing.pick(noises, mPos, L)
			noises = {}
			local ord = Brain.tick(b, t, mPos, heard, { [1] = s.root }, reachable, L, o.hub or FAR_HUB)
			log.states[ord.state] = true
			if ord.capture == 1 then
				log.captured = true
				log.capturedAt = t
				break
			end
			goal, speed = ord.goal, ord.speed
		end
		if goal then
			local d = Vec.new(goal.X - mPos.X, 0, goal.Z - mPos.Z)
			local step = math.min(d.Magnitude, speed * DT)
			if step > 1e-6 then
				mPos += d.Unit * step
			end
		end
	end
	return log, s
end

local function along(x, z)
	return function()
		return Vec.new(x, 0, z).Unit, false
	end
end

return function(t)
	-- Listener idles near the origin (patrol points close together); the player crosses 12 studs in front.
	local IDLE = { Vec.new(0, 1, 0), Vec.new(1, 1, 0) }
	local function pass(sprint)
		return sim({
			start = Vec.new(-40, Movement.bodyRadius, 12),
			listener = Vec.new(0, 1, 0),
			patrol = IDLE,
			seconds = 6,
			control = function()
				return Vec.new(1, 0, 0), sprint
			end,
		})
	end

	t.test("stealth_walker_sneaks_past", function()
		local log = pass(false)
		Expect.truthy(not log.states.Chase and not log.states.Investigate, "walking past wasn't heard")
		Expect.truthy(not log.captured, "not caught")
	end)

	t.test("stealth_sprinter_gets_chased", function()
		local log = pass(true)
		Expect.truthy(log.states.Chase == true, "sprinting past was heard and chased")
	end)

	t.test("stealth_sprinter_outruns", function()
		local log = sim({
			start = Vec.new(10, Movement.bodyRadius, 0),
			listener = Vec.new(0, 1, 0),
			patrol = IDLE,
			seconds = 10,
			control = function()
				return Vec.new(1, 0, 0), true
			end,
		})
		Expect.truthy(log.states.Chase == true, "chased")
		Expect.truthy(not log.captured, "a sprinter outruns the Listener")
	end)

	t.test("stealth_walker_caught_once_chased", function()
		local log = sim({
			start = Vec.new(8, Movement.bodyRadius, 0),
			listener = Vec.new(0, 1, 0),
			patrol = IDLE,
			seconds = 10,
			control = function(time)
				return Vec.new(1, 0, 0), time < 0.4 -- one loud burst, then walk away
			end,
		})
		Expect.truthy(log.captured, "a walker can't get away once it's on you")
	end)

	t.test("stealth_climber_escapes", function()
		local box = { min = Vec.new(-5, 0, -5), max = Vec.new(5, 12, 5) }
		local log, s = sim({
			boxes = { box },
			start = Vec.new(0, 12 + Movement.bodyRadius, 0),
			listener = Vec.new(8, 1, 0),
			patrol = { Vec.new(8, 1, 0), Vec.new(8, 1, 6) },
			seconds = 15,
			control = function(_time, st) -- sprinting back and forth across the top: loud
				return Vec.new(if st.root.X < 0 then 1 else -1, 0, 0), true
			end,
		})
		Expect.gte(s.root.Y, 12) -- still on top (the test is about the top, not falling off)
		Expect.truthy(not log.captured, "safe on top of the shelving")
		Expect.truthy(not log.states.Chase, "it can't chase what it can't reach")
	end)
end
