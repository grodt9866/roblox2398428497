local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Monsters = require("../src/ReplicatedStorage/Shared/Config/Monsters")
local Brain = require("../src/ReplicatedStorage/Shared/Core/MonsterBrain")
local Expect = require("./helpers/Expect")

local L = Monsters.listener
local O = Vec.new(0, 0, 0)
local PATROL = { Vec.new(20, 0, 0), Vec.new(20, 0, 20), Vec.new(0, 0, 20) }
local HUB = Vec.new(-100, 0, 0)
local function yes()
	return true
end
local function no()
	return false
end
local function noise(x, z, loud, id)
	return { pos = Vec.new(x, 0, z), loudness = loud, userId = id }
end

return function(t)
	t.test("brain_patrols_when_quiet", function()
		local b = Brain.new(PATROL)
		local o = Brain.tick(b, 0, O, nil, {}, yes, L, HUB)
		Expect.truthy(o.state == "Patrol", o.state)
		Expect.vecNear(o.goal, PATROL[1], 1e-6)
		Expect.near(o.speed, L.patrolSpeed, 1e-9)
		o = Brain.tick(b, 1, PATROL[1], nil, {}, yes, L, HUB) -- arrived: next point
		Expect.vecNear(o.goal, PATROL[2], 1e-6)
	end)

	t.test("brain_noise_starts_investigate", function()
		local b = Brain.new(PATROL)
		local o = Brain.tick(b, 0, O, noise(30, 0, 0.7, nil), {}, yes, L, HUB) -- a deposit, far-ish
		Expect.truthy(o.state == "Investigate", o.state)
		Expect.vecNear(o.goal, Vec.new(30, 0, 0), 1e-6)
		Expect.vecNear(o.lookAt, Vec.new(30, 0, 0), 1e-6)
	end)

	t.test("brain_close_loud_noise_chases", function()
		local b = Brain.new(PATROL)
		local p = Vec.new(8, 0, 0)
		local o = Brain.tick(b, 0, O, noise(8, 0, 0.6, 7), { [7] = p }, yes, L, HUB)
		Expect.truthy(o.state == "Chase", o.state)
		Expect.vecNear(o.goal, p, 1e-6)
		Expect.near(o.speed, L.chaseSpeed, 1e-9)
		-- keeps following the live position while still heard
		local p2 = Vec.new(12, 0, 4)
		o = Brain.tick(b, 0.2, O, noise(12, 4, 0.6, 7), { [7] = p2 }, yes, L, HUB)
		Expect.vecNear(o.goal, p2, 1e-6)
	end)

	t.test("brain_quiet_player_lost_to_search", function()
		local b = Brain.new(PATROL)
		Brain.tick(b, 0, O, noise(8, 0, 0.6, 7), { [7] = Vec.new(8, 0, 0) }, yes, L, HUB)
		local o = Brain.tick(b, L.chaseMemory + 0.1, O, nil, { [7] = Vec.new(15, 0, 0) }, yes, L, HUB)
		Expect.truthy(o.state == "Search", o.state)
		Expect.lte((o.goal - Vec.new(8, 0, 0)).Magnitude, L.searchRadius + 1e-6) -- searches where last heard
	end)

	t.test("brain_search_times_out_to_patrol", function()
		local b = Brain.new(PATROL)
		Brain.tick(b, 0, O, noise(4, 0, 0.3, nil), {}, yes, L, HUB)
		local o = Brain.tick(b, 0.2, Vec.new(4, 0, 0), nil, {}, yes, L, HUB) -- arrived: search
		Expect.truthy(o.state == "Search", o.state)
		o = Brain.tick(b, 0.2 + L.searchSeconds + 0.1, Vec.new(4, 0, 0), nil, {}, yes, L, HUB)
		Expect.truthy(o.state == "Patrol", o.state)
	end)

	t.test("brain_capture_when_close_then_recover", function()
		local b = Brain.new(PATROL)
		local o = Brain.tick(b, 0, O, nil, { [3] = Vec.new(2, 0, 0) }, yes, L, HUB)
		Expect.truthy(o.capture == 3, "captured player 3")
		Expect.truthy(o.state == "Recover", o.state)
		o = Brain.tick(b, 1, O, nil, { [4] = Vec.new(1, 0, 0) }, yes, L, HUB)
		Expect.truthy(o.capture == nil and o.state == "Recover", "no capture while recovering")
		o = Brain.tick(b, L.recoverSeconds + 0.1, O, nil, {}, yes, L, HUB)
		Expect.truthy(o.state == "Patrol", o.state)
	end)

	t.test("brain_no_capture_in_safe_zone", function()
		local b = Brain.new(PATROL)
		local hub = Vec.new(3, 0, 0)
		local o = Brain.tick(b, 0, O, nil, { [3] = Vec.new(2, 0, 0) }, yes, L, hub)
		Expect.truthy(o.capture == nil, "safe at the hub")
	end)

	t.test("brain_target_vanishes_back_to_search", function()
		local b = Brain.new(PATROL)
		Brain.tick(b, 0, O, noise(8, 0, 0.6, 7), { [7] = Vec.new(8, 0, 0) }, yes, L, HUB)
		local o = Brain.tick(b, 0.2, O, nil, {}, yes, L, HUB) -- player 7 left
		Expect.truthy(o.state == "Search", o.state)
		Expect.truthy(o.capture == nil, "no ghost capture")
	end)

	t.test("brain_unreachable_target_gives_up", function()
		local b = Brain.new(PATROL)
		local p = Vec.new(6, 12, 0) -- on top of shelving
		local o = Brain.tick(b, 0, O, noise(6, 0, 0.6, 7), { [7] = p }, no, L, HUB)
		Expect.truthy(o.state ~= "Chase", "can't chase what it can't reach: " .. o.state)
		local t0 = 0
		for k = 1, 100 do -- 20 s of the player shouting from the top
			t0 = k * 0.2
			o = Brain.tick(b, t0, O, nil, { [7] = p }, no, L, HUB)
		end
		Expect.truthy(o.state == "Patrol" or o.state == "Search", o.state)
	end)
	t.test("brain_searches_at_floor_height_below_shelf", function()
		-- chased player climbs a 12-high shelf: the search happens on the Listener's floor, not up on the shelf
		local floorOnly = function(g)
			return g.Y < 3
		end
		local b = Brain.new(PATROL)
		Brain.tick(b, 0, O, noise(8, 0, 0.6, 7), { [7] = Vec.new(8, 0, 0) }, floorOnly, L, HUB)
		local top = Vec.new(8, 12.9, 0)
		local o = Brain.tick(b, 0.2, O, noise(8, 0, 0.6, 7), { [7] = top }, floorOnly, L, HUB)
		Expect.truthy(o.state == "Search", o.state)
		for k = 1, 10 do
			o = Brain.tick(b, 0.2 + k * 0.2, O, nil, { [7] = top }, floorOnly, L, HUB)
			Expect.truthy(o.goal ~= nil and o.goal.Y < 3, "search point on the floor")
		end
		-- a noise heard from a shelf top is investigated from the floor below it
		local b2 = Brain.new(PATROL)
		o = Brain.tick(b2, 0, O, { pos = Vec.new(20, 12.9, 0), loudness = 0.7 }, {}, floorOnly, L, HUB)
		Expect.truthy(o.state == "Investigate" and o.goal.Y < 3, "investigates below: " .. o.state)
	end)

	t.test("brain_respawned_target_not_tracked", function()
		-- a chased player who respawns far away (silently) is not followed to their spawn
		local b = Brain.new(PATROL)
		Brain.tick(b, 0, O, noise(8, 0, 0.6, 7), { [7] = Vec.new(8, 0, 0) }, yes, L, HUB)
		local o = Brain.tick(b, 0.2, O, nil, { [7] = Vec.new(-200, 0, 0) }, yes, L, HUB)
		Expect.truthy(o.state == "Search", o.state)
		Expect.lte((o.goal - Vec.new(8, 0, 0)).Magnitude, L.searchRadius + 1e-6)
	end)
end
