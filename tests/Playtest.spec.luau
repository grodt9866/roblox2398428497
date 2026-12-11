-- Automated playtests: a simulated player (real AssistDriver hands + LocomotionCore) in the test-gym sections
-- from Config/GymLayout, the same geometry GymBuilder builds in Roblox. Every run is also fed to the server
-- movement guard at 10 Hz, which must flag none of these legit moves.
local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Layout = require("../src/ReplicatedStorage/Shared/Config/GymLayout")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local Assist = require("../src/ReplicatedStorage/Shared/Core/AssistDriver")
local Guard = require("../src/ReplicatedStorage/Shared/Core/MovementGuardCore")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local DEBUG_CHAIN = false
local ZERO = Vec.new(0, 0, 0)
local FLOOR = { min = Vec.new(-300, -1, -300), max = Vec.new(300, 0, 300) }
local SUPPORT = Movement.reach + Movement.bodyRadius + 1.5 -- what the server counts as "near a surface"

local function boxesOf(section)
	local out = { FLOOR }
	for _, b in section.boxes do
		table.insert(out, { min = b.min, max = b.max })
	end
	return out
end

local function nearSurface(boxes, p)
	for _, b in boxes do
		local c = Vec.new(
			math.clamp(p.X, b.min.X, b.max.X),
			math.clamp(p.Y, b.min.Y, b.max.Y),
			math.clamp(p.Z, b.min.Z, b.max.Z)
		)
		if (p - c).Magnitude <= SUPPORT then
			return true
		end
	end
	return false
end

-- controls(t, s) -> { move = Vector3 (flat, 0..1), jump = boolean, aim = Vector3 }
local function play(boxes, start, seconds, controls, mode, setup)
	local w = FakeWorld.new(boxes, mode)
	local s = Core.new(start)
	local a = Assist.new()
	if setup then
		setup(s)
	end
	local g = Guard.new()
	local log = { runs = {}, wallJumps = 0, maxY = start.Y, flags = {} }
	local runStart = nil
	local nextSample = 0
	local t = 0
	while t < seconds do
		t += DT
		local c = controls(t, s)
		local l, r = Assist.intents(a, s, c.move or ZERO, DT, Movement)
		local timer = s.wallTimer
		Core.step(
			s,
			{ left = l, right = r, jump = c.jump == true, aim = c.aim or ZERO, noFling = true, move = c.move },
			w,
			DT,
			Movement
		)
		if s.wallTimer > timer + 1e-6 then
			log.wallJumps += 1
		end
		if s.wallRun and not runStart then
			runStart = t
		elseif not s.wallRun and runStart then
			table.insert(log.runs, { start = runStart, length = t - runStart, endedOnGround = s.grounded, why = s.wallRunEnd })
			runStart = nil
		end
		log.maxY = math.max(log.maxY, s.root.Y)
		if t >= nextSample then
			nextSample += 0.1
			local v = Guard.sample(g, t, s.root, { maxSpeed = Movement.maxFling, terminal = Movement.terminalFall }, nearSurface(boxes, s.root))
			if not v.ok then
				table.insert(log.flags, ("%.1fs %s"):format(t, tostring(v.reason)))
			end
		end
	end
	if runStart then
		table.insert(log.runs, { start = runStart, length = t - runStart, endedOnGround = false })
	end
	return s, log
end

-- a person mashing Jump: one press every 0.1 s
local function mash(t)
	return math.floor(t / DT + 0.5) % 6 == 0
end

local function dir(deg)
	-- heading along +X, turned `deg` degrees toward the north wall (-Z)
	local a = math.rad(deg)
	return Vec.new(math.cos(a), 0, -math.sin(a))
end

local function noFlags(log)
	Expect.truthy(#log.flags == 0, "guard flagged a legit move: " .. table.concat(log.flags, ", "))
end

local function suite(t, mode)
	local lane = Layout.wallRunLane
	local laneBoxes = boxesOf(lane)
	local edge = lane.gaps[1][1] -- x of the first pit's edge

	-- Run down the start deck, jump at the edge while turning `angle` toward the wall.
	local function laneRun(stick, angle, extraSpeed)
		local jumped = false
		return play(laneBoxes, lane.start, 4, function(_t, s)
			local turn = s.root.X > edge - 5 -- start angling toward the wall a few steps before the edge
			local jump = false
			if not jumped and s.root.X > edge - 1.2 then
				jumped, jump = true, true
			end
			return { move = (if turn then dir(angle) else dir(0)) * stick, jump = jump, aim = dir(angle) }
		end, mode, function(s)
			if extraSpeed then -- already flinging along the lane at this speed when reaching the edge
				s.root = Vec.new(edge - 2, lane.deck + 0.9, s.root.Z)
				s.vel = Vec.new(extraSpeed, 0, 0)
			end
		end)
	end

	for _, case in { { 1, 15 }, { 1, 25 }, { 1, 35 }, { 0.8, 25 }, { 1, 25, 32 }, { 1, 35, 40 } } do
		local stick, angle, fast = case[1], case[2], case[3]
		local label = ("lane_wall_run_stick%.1f_%d°%s"):format(stick, angle, if fast then "_fling" .. fast else "")
		t.test(label, function()
			local s, log = laneRun(stick, angle, fast)
			if angle < 25 and #log.runs == 0 then
				-- a 15° skim from mid-lane lands before reaching the wall (jumping adds no speed): fine
				noFlags(log)
				return
			end
			Expect.truthy(#log.runs >= 1, "a wall run starts")
			local run = log.runs[1]
			-- a 15° skim meets the wall late and low, so it may run into the far deck's side ("blocked")
			if run.why ~= "landed" and not (angle < 25 and run.why == "blocked") then
				Expect.truthy(run.length >= 1.0, ("run lasted %.2fs, ended: %s"):format(run.length, tostring(run.why)))
			end
			Expect.lte(run.length, 1.5)
			if angle >= 25 then
				Expect.gte(s.root.X, lane.gaps[1][2]) -- cleared the first pit (a 15° skim meets the wall too late and low)
			end
			noFlags(log)
		end)
	end

	t.test("lane_too_slow_no_wall_run", function()
		-- a slow jog (30% stick) plus the jump stays under wallRunMinSpeed: you bump the wall and fall into the pit
		local _, log = laneRun(0.3, 25)
		Expect.truthy(#log.runs == 0, "too slow to wall run")
		noFlags(log)
	end)

	t.test("lane_head_on_no_wall_run", function()
		local jumped = false
		local _, log = play(laneBoxes, lane.start + Vec.new(14, 0, 0), 2, function(_t, s)
			local jump = not jumped and s.root.Z < lane.start.Z - 1
			jumped = jumped or jump
			return { move = Vec.new(0, 0, -1), jump = jump, aim = Vec.new(0, 0, -1) }
		end, mode)
		Expect.truthy(#log.runs == 0, "running straight at the wall must not wall run")
		noFlags(log)
	end)

	t.test("lane_chain_across_long_gap", function()
		-- From the mid deck: wall run on the north wall, jump across to the south wall, run again, land on the end deck.
		local mid = lane.gaps[2][1]
		local phase = "run"
		local landedOnEnd = false
		local _, log = play(laneBoxes, Vec.new(lane.gaps[1][2] + 1, lane.deck + 0.9, lane.start.Z), 5, function(_t, st)
			local jump = false
			local move = dir(0)
			if phase == "run" and st.root.X > mid - 3 then
				move = dir(25) -- steer toward the north wall just before the edge
			end
			if phase == "run" and st.root.X > mid - 1.2 then
				phase, jump, move = "first", true, dir(25)
			elseif phase == "first" then
				move = dir(25)
				if st.wallRun and st.wallRun.time > 0.25 then
					phase, jump, move = "second", true, dir(-25)
				end
			elseif phase == "second" then
				move = dir(-25)
				local deck = lane.boxes[3]
				if st.grounded and st.root.X > deck.min.X and math.abs(st.root.Y - (lane.deck + 0.9)) < 0.3 then
					landedOnEnd = true
				end
			end
			if DEBUG_CHAIN and math.floor(_t * 60 + 0.5) % 6 == 0 then
				print(phase, string.format("x%.1f y%.1f z%.1f v(%.1f %.1f %.1f) g%s run%s end%s", st.root.X, st.root.Y, st.root.Z, st.vel.X, st.vel.Y, st.vel.Z, tostring(st.grounded), tostring(st.wallRun ~= nil), tostring(st.wallRunEnd)))
			end
			return { move = move, jump = jump, aim = move }
		end, mode)
		Expect.gte(#log.runs, 2)
		Expect.truthy(landedOnEnd, "landed on the end deck after the long pit")
		noFlags(log)
	end)

	local chim = Layout.chimney
	local chimBoxes = boxesOf(chim)

	t.test("chimney_climb_in_4_to_5_bounces", function()
		-- Looking straight up, pressing Jump the moment a wall is touched; steer toward wall A's top at the end.
		local onTop = nil
		local _, log = play(chimBoxes, chim.start, 6, function(tt, st)
			local high = st.root.Y > chim.height - 0.5
			if not onTop and st.grounded and st.root.Y > chim.height then
				onTop = tt
			end
			return { move = if high then Vec.new(-1, 0, 0) else ZERO, jump = mash(tt), aim = Vec.new(0, 1, 0) }
		end, mode)
		Expect.truthy(onTop ~= nil, ("reached the top deck (best height %.1f)"):format(log.maxY - 0.9))
		Expect.gte(log.wallJumps, 4)
		Expect.lte(log.wallJumps, 5)
		noFlags(log)
	end)

	t.test("chimney_too_hard_with_3_bounces", function()
		local cfg = table.clone(Movement)
		cfg.maxWallJumps = 3
		local w = FakeWorld.new(chimBoxes, mode)
		local s = Core.new(chim.start)
		local best = 0
		for k = 1, 360 do
			local high = s.root.Y > chim.height - 0.5
			Core.step(s, {
				left = { offset = cfg.shoulderOffsetL, grip = false },
				right = { offset = cfg.shoulderOffsetR, grip = false },
				jump = k % 6 == 0,
				aim = Vec.new(0, 1, 0),
				move = if high then Vec.new(-1, 0, 0) else ZERO,
			}, w, DT, cfg)
			best = math.max(best, s.root.Y)
		end
		Expect.lte(best - 0.9, chim.height) -- 3 bounces can't get your feet over the top
	end)

	t.test("spam_jump_one_wall_cant_climb", function()
		-- Mashing Jump against one wall, stick pushed into it, for 6 seconds.
		local wallOnly = { FLOOR, { min = chim.boxes[1].min, max = chim.boxes[1].max + Vec.new(0, 40, 0) } }
		local _, log = play(wallOnly, chim.start, 6, function(tt)
			return { move = Vec.new(-1, 0, 0), jump = mash(tt), aim = Vec.new(-1, 0, 0) }
		end, mode)
		Expect.lte(log.maxY - 0.9, chim.height - 1) -- one wall alone never gets you as high as the chimney does
		noFlags(log)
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
