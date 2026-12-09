local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Item = require("../src/ReplicatedStorage/Shared/Core/ItemCore")
local Loot = require("../src/ReplicatedStorage/Shared/Config/Loot")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local SERVER_RANGE = Movement.grabRange + 1
local Expect = require("./helpers/Expect")

local CAPS = { maxSpeed = 45, terminal = 100 }
local ORIGIN = Vec.new(0, 0, 0)

local function scrap()
	return Item.new("i1", "Scrap", ORIGIN, Loot)
end
local function artifact()
	return Item.new("a1", "Artifact", ORIGIN, Loot)
end
-- shoulder placed so the item surface is `d` studs away
local function at(it, d)
	return Vec.new(it.radius + d, 0, 0)
end

return function(t)
	t.test("grab_in_reach_ok", function()
		local it = scrap()
		Expect.gte(Movement.grabRange, 6) -- Kai: arms must reach farther for loot
		local ok = Item.tryGrab(it, 1, at(it, SERVER_RANGE - 0.1), "A", 0)
		Expect.truthy(ok, "grab ok")
		Expect.truthy(it.state == "Held" and it.owner == 1 and it.holders.A == 1, "held by 1")
	end)

	t.test("grab_out_of_reach_rejected", function()
		local it = scrap()
		local ok, why = Item.tryGrab(it, 1, at(it, SERVER_RANGE + 0.1), "A", 0)
		Expect.truthy(not ok and why == "reach", tostring(why))
	end)

	t.test("same_handle_first_wins", function()
		local it = scrap()
		Expect.truthy(Item.tryGrab(it, 1, at(it, 1), "A", 0))
		local ok, why = Item.tryGrab(it, 2, at(it, 1), "A", 0)
		Expect.truthy(not ok and why == "taken", tostring(why))
		Expect.truthy(it.owner == 1, "owner stays 1")
		local ok2, why2 = Item.tryGrab(it, 2, at(it, 1), "B", 0)
		Expect.truthy(not ok2 and why2 == "handle", "one-hand item has no B")
	end)

	t.test("artifact_second_handle_coholds", function()
		local it = artifact()
		Item.tryGrab(it, 1, at(it, 1), "A", 0)
		Expect.near(Item.carrySlow(it), 0.7, 1e-9)
		Expect.truthy(Item.tryGrab(it, 2, at(it, 1), "B", 0))
		Expect.near(Item.carrySlow(it), 1, 1e-9)
		Expect.truthy(it.owner == 1, "first holder owns")
	end)

	t.test("owner_release_passes_ownership", function()
		local it = artifact()
		Item.tryGrab(it, 1, at(it, 1), "A", 0)
		Item.tryGrab(it, 2, at(it, 1), "B", 0)
		Item.release(it, 1, 1)
		Expect.truthy(it.state == "Held" and it.owner == 2, "co-holder owns")
		Item.release(it, 2, 2)
		Expect.truthy(it.state == "World" and it.owner == nil, "dropped")
		Expect.truthy(it.releasedBy == 2 and it.releasedAt == 2, "thrower recorded")
	end)

	t.test("holder_leaves", function()
		local it = scrap()
		Item.tryGrab(it, 1, at(it, 1), "A", 0)
		Item.playerLeft(it, 1, 1)
		Expect.truthy(it.state == "World" and it.owner == nil and it.releasedBy == nil, "server-owned, no credit")
		local a = artifact()
		Item.tryGrab(a, 1, at(a, 1), "A", 0)
		Item.tryGrab(a, 2, at(a, 1), "B", 0)
		Item.playerLeft(a, 1, 1)
		Expect.truthy(a.state == "Held" and a.owner == 2 and a.holders.A == nil, "co-holder owns")
	end)

	t.test("teleport_sample_fails_path", function()
		local it = scrap()
		Item.sample(it, 0, ORIGIN, CAPS)
		Expect.truthy(Item.sample(it, 0.1, Vec.new(2, 0, 0), CAPS), "normal step")
		Expect.truthy(Item.pathOk(it, 0.1), "path fine")
		Expect.truthy(not Item.sample(it, 0.2, Vec.new(32, 0, 0), CAPS), "teleport flagged")
		Expect.truthy(not Item.pathOk(it, 0.2), "path bad")
		Expect.vecNear(it.lastValid, Vec.new(2, 0, 0), 1e-6)
		Expect.truthy(Item.pathOk(it, 2.5), "forgotten after 2 s")
	end)

	t.test("fell_out_respawns", function()
		local it = scrap()
		Item.sample(it, 0, Vec.new(0, 5, 0), CAPS)
		Expect.truthy(Item.fellOut(it, Vec.new(0, 0, 0), -40) == nil, "still in map")
		Expect.vecNear(Item.fellOut(it, Vec.new(0, -41, 0), -40) :: any, Vec.new(0, 5, 0), 1e-6)
	end)

	t.test("deposited_cannot_be_grabbed", function()
		local it = scrap()
		it.state = "Deposited"
		local ok, why = Item.tryGrab(it, 1, at(it, 1), "A", 0)
		Expect.truthy(not ok and why == "deposited", tostring(why))
	end)
	t.test("throw_while_running_credits", function()
		local it = scrap()
		Item.sample(it, 0, ORIGIN, CAPS)
		-- running at a chain swing (32) and throwing forward: the throw must still look legal
		local v = Item.throwVelocity(Vec.new(32, 0, 0), Vec.new(1, 0, 0), CAPS.maxSpeed)
		Expect.lte(Vec.new(v.X, 0, v.Z).Magnitude, CAPS.maxSpeed)
		Expect.gte(v.Y, 10)
		local pos = ORIGIN
		for i = 1, 5 do
			pos += Vec.new(v.X, 0, v.Z) * 0.1
			Expect.truthy(Item.sample(it, i * 0.1, pos, CAPS), "throw step " .. i)
		end
		Expect.truthy(Item.pathOk(it, 0.5), "path ok")
	end)

	t.test("falling_item_keeps_last_resting_spot", function()
		local it = scrap()
		local rest = Vec.new(0, 5, 0)
		for i = 0, 3 do
			Item.sample(it, i * 0.1, rest, CAPS)
		end
		-- knocked off the edge: falls under gravity 120 step by step to the kill plane
		local pos, vy, tt = rest, 0, 0.3
		while pos.Y > -45 do
			tt += 0.1
			vy = math.max(vy - 120 * 0.1, -100)
			pos += Vec.new(1, vy * 0.1, 0)
			Item.sample(it, tt, pos, CAPS)
		end
		Expect.vecNear(Item.fellOut(it, pos, -40) :: any, rest, 1e-6)
	end)

	t.test("coholder_walks_away_dropped", function()
		local a = artifact()
		Item.tryGrab(a, 1, at(a, 1), "A", 0)
		Item.tryGrab(a, 2, at(a, 1), "B", 0)
		Expect.truthy(#Item.leash(a, { [1] = at(a, 1), [2] = at(a, 5) }) == 0, "5 studs is fine for a co-holder")
		local far = Item.leash(a, { [1] = at(a, 1), [2] = at(a, 20) })
		Expect.truthy(#far == 1 and far[1] == 2, "co-holder 20 studs away dropped")
		local ownerFar = Item.leash(a, { [1] = at(a, 6), [2] = at(a, 1) })
		Expect.truthy(#ownerFar == 1 and ownerFar[1] == 1, "owner item drifting from hand dropped")
		local gone = Item.leash(a, { [2] = at(a, 1) })
		Expect.truthy(#gone == 1 and gone[1] == 1, "holder with no body dropped")
	end)
end
