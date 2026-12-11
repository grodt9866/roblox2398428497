local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Monsters = require("../src/ReplicatedStorage/Shared/Config/Monsters")
local Hearing = require("../src/ReplicatedStorage/Shared/Core/Hearing")
local Expect = require("./helpers/Expect")

local L = Monsters.listener
local O = Vec.new(0, 0, 0)

local function at(x, loud, id)
	return { pos = Vec.new(x, 0, 0), loudness = loud, userId = id }
end

return function(t)
	t.test("hearing_walk_heard_only_close", function()
		Expect.gte(Hearing.interest(at(4, 0.1), O, L), 0.001)
		Expect.lte(Hearing.interest(at(8, 0.1), O, L), 0)
	end)
	t.test("hearing_sprint_heard_far", function()
		Expect.gte(Hearing.interest(at(30, 0.6), O, L), 0.001)
		Expect.lte(Hearing.interest(at(40, 0.6), O, L), 0)
	end)
	t.test("hearing_loudest_interest_wins", function()
		local near = at(5, 0.6, 1) -- interest 31
		local far = at(30, 0.7, nil) -- interest 12
		Expect.truthy(Hearing.pick({ near, far }, O, L) == near, "near sprint first")
		Expect.truthy(Hearing.pick({ far, near }, O, L) == near, "order doesn't matter")
	end)
	t.test("hearing_none_heard_nil", function()
		Expect.truthy(Hearing.pick({ at(50, 0.1) }, O, L) == nil, "nothing heard")
		Expect.truthy(Hearing.pick({}, O, L) == nil, "empty")
	end)
end
