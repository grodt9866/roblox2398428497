local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Item = require("../src/ReplicatedStorage/Shared/Core/ItemCore")
local Recycler = require("../src/ReplicatedStorage/Shared/Core/RecyclerCore")
local Loot = require("../src/ReplicatedStorage/Shared/Config/Loot")
local PlayerData = require("../src/ServerScriptService/Services/PlayerDataStub")
local Expect = require("./helpers/Expect")

local CAPS = { maxSpeed = 45, terminal = 100 }
local HOPPER = Vec.new(0, 0, 0)
local NEAR = Vec.new(1, 0, 0)

local function held(tier, users)
	local it = Item.new("x", tier, NEAR, Loot)
	for i, u in users do
		Item.tryGrab(it, u, NEAR, if i == 1 then "A" else "B", 0)
	end
	Item.sample(it, 0, NEAR, CAPS)
	return it
end

local function thrown(byUser, releasedAt)
	local it = held("Gold", { byUser })
	Item.release(it, byUser, releasedAt)
	return it
end

return function(t)
	t.test("held_near_hopper_credits", function()
		local it = held("Gold", { 1 })
		local d = Recycler.decide(it, { [1] = Vec.new(5, 0, 0) }, HOPPER, 1)
		Expect.truthy(d.ok, d.reason)
		Expect.near((d.credits :: any)[1], 20, 0)
		Expect.truthy(it.state == "Deposited", "deposited")
	end)

	t.test("co_carry_splits", function()
		local it = held("Artifact", { 1, 2 })
		local d = Recycler.decide(it, { [1] = NEAR, [2] = NEAR }, HOPPER, 1)
		Expect.truthy(d.ok, d.reason)
		Expect.near((d.credits :: any)[1], 100, 0)
		Expect.near((d.credits :: any)[2], 100, 0)
	end)

	t.test("deposit_once", function()
		local it = held("Gold", { 1 })
		Expect.truthy(Recycler.decide(it, { [1] = NEAR }, HOPPER, 1).ok, "first")
		local d = Recycler.decide(it, { [1] = NEAR }, HOPPER, 1)
		Expect.truthy(not d.ok and d.reason == "deposited", tostring(d.reason))
	end)

	t.test("throw_from_far_rejected", function()
		local it = thrown(1, 9)
		local d = Recycler.decide(it, { [1] = Vec.new(20, 0, 0) }, HOPPER, 10)
		Expect.truthy(not d.ok, "far thrower rejected")
		Expect.truthy(d.returnTo ~= nil, "item goes back")
		Expect.truthy(it.state == "World", "not deposited")
	end)

	t.test("throw_in_time_credits", function()
		local it = thrown(1, 8)
		local d = Recycler.decide(it, { [1] = Vec.new(8, 0, 0) }, HOPPER, 10)
		Expect.truthy(d.ok, d.reason)
		Expect.near((d.credits :: any)[1], 20, 0)
	end)

	t.test("stale_release_rejected", function()
		local it = thrown(1, 6)
		Expect.truthy(not Recycler.decide(it, { [1] = NEAR }, HOPPER, 10).ok, "4 s old throw")
	end)

	t.test("bad_path_rejected", function()
		local it = held("Gold", { 1 })
		Item.sample(it, 0.1, Vec.new(40, 0, 0), CAPS)
		local d = Recycler.decide(it, { [1] = NEAR }, HOPPER, 0.2)
		Expect.truthy(not d.ok and d.reason == "path", tostring(d.reason))
	end)

	t.test("stub_update_persists", function()
		PlayerData.update(77, function(data)
			data.bananas += 20
		end)
		Expect.near(PlayerData.get(77).bananas, 20, 0)
	end)
end
